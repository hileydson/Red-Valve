"""Gera assets/videos/intro/intro_pacoca_producoes.ogv: versão minimalista da intro antiga
(intro_pacoca_producoes_old.ogv) em fundo preto. O traço do porquinho é tirado do próprio
vídeo antigo (fonte/porquinho_intro_antiga.png), se desenha sozinho, ergue a paçoca e o
nome entra letra por letra.

Uso (na pasta red-valve):  python3 tools/intros/gerar_intro_pacoca.py [--previa t1 t2 ...]
"""
import os, sys, tempfile
from collections import deque
import numpy as np
import cv2
import cairo
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", ".."))
SAIDA = os.path.join(RAIZ, "assets/videos/intro/intro_pacoca_producoes.ogv")
FONTE_NOME = os.path.join(RAIZ, "assets/fonts/PermanentMarker-Regular.ttf")
FONTE_SUB = os.path.join(RAIZ, "assets/fonts/Montserrat-ExtraBold.ttf")
QUADRO_ANTIGO = os.path.join(AQUI, "fonte/porquinho_intro_antiga.png")

DUR = 7.4
T_DESENHO = (0.35, 2.55)       # porquinho se desenhando
T_OLHOS = 2.35
T_PACOCA = 2.75                # paçoca sobe na mão
T_NOME = 3.35                  # primeira letra de PAÇOCA
PASSO_NOME = 0.11
T_SUB = 4.35                   # "produções"
T_PISCA = 5.15
T_FADE = (6.3, 7.1)

REDUCAO = 0.8                  # tamanho final da composição
CENTRO_Y = 528                 # meio vertical da composição (porquinho até "produções")

ROSA = (0.96, 0.58, 0.66)
CREME = (0.97, 0.93, 0.83)
OURO = (0.98, 0.76, 0.22)

RECORTE = (740, 250, 1240, 780)  # x0, y0, x1, y1 no quadro de 1920x1080
ESCALA = 1.08
PIG_X0 = int(W / 2 - 240 * ESCALA)
PIG_Y0 = 95


# ------------------------------------------------------------------ traço do porquinho
def extrair_traco():
    im = cv2.imread(QUADRO_ANTIGO).astype(np.float32)
    x0, y0, x1, y1 = RECORTE
    c = im[y0:y1, x0:x1]
    B, G, R = c[..., 0], c[..., 1], c[..., 2]
    vermelho = R - (G + B) / 2
    lum = 0.3 * R + 0.59 * G + 0.11 * B
    linha = np.clip((vermelho - 34) / 28, 0, 1)
    escuro = np.clip((110 - lum) / 45, 0, 1)
    # no focinho o recheio rosado vira borrão: lá o corte é mais alto (só contorno e narinas)
    linha[130:270, 170:300] = np.clip((vermelho[130:270, 170:300] - 50) / 28, 0, 1)
    # a paçoca borrada do vídeo antigo (canto superior direito) sai; ela é redesenhada
    linha[:150, 300:] = 0
    novo = (int(c.shape[1] * ESCALA), int(c.shape[0] * ESCALA))
    linha = cv2.resize(linha, novo, interpolation=cv2.INTER_CUBIC).clip(0, 1)
    linha = np.maximum(linha, cv2.dilate(linha, np.ones((3, 3), np.uint8)) * 0.85)
    escuro = cv2.resize(escuro, novo, interpolation=cv2.INTER_CUBIC).clip(0, 1)
    # tira poeira de compressão
    n, rot, est, _ = cv2.connectedComponentsWithStats((linha > 0.35).astype(np.uint8), connectivity=8)
    for k in range(1, n):
        if est[k, cv2.CC_STAT_AREA] < 25:
            linha[rot == k] = 0
    return linha, escuro


def ordem_de_desenho(mascara):
    """Tempo (0..1) em que cada pixel do traço aparece: distância geodésica ao longo da linha,
    componente por componente, os maiores primeiro."""
    bin_ = (mascara > 0.2).astype(np.uint8)
    n, rot, est, _ = cv2.connectedComponentsWithStats(bin_, connectivity=8)
    tempo = np.full(mascara.shape, np.inf, np.float32)
    comps = sorted(range(1, n), key=lambda k: -est[k, cv2.CC_STAT_AREA])
    total = sum(est[k, cv2.CC_STAT_AREA] for k in comps)
    inicio = 0.0
    for idx, k in enumerate(comps):
        ys, xs = np.nonzero(rot == k)
        s = np.argmin(ys * 4 + xs)           # começa pelo ponto mais alto
        dist = {(ys[s], xs[s]): 0}
        fila = deque([(ys[s], xs[s])])
        while fila:
            y, x = fila.popleft(); d = dist[(y, x)]
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    q = (y + dy, x + dx)
                    if 0 <= q[0] < rot.shape[0] and 0 <= q[1] < rot.shape[1] and rot[q] == k and q not in dist:
                        dist[q] = d + 1; fila.append(q)
        dmax = max(dist.values()) or 1
        fatia = 0.55 if idx == 0 else 0.45 * est[k, cv2.CC_STAT_AREA] / max(1, total - est[comps[0], cv2.CC_STAT_AREA]) * 2.2
        fatia = min(fatia, 0.55)
        ini = 0.0 if idx == 0 else 0.12 + 0.5 * (idx - 1) / max(1, len(comps) - 1)
        for (y, x), d in dist.items():
            tempo[y, x] = ini + fatia * (d / dmax)
    tempo /= np.nanmax(tempo[np.isfinite(tempo)])
    # pixels de borda suave (abaixo do limiar) herdam o tempo do vizinho mais cedo
    viz = cv2.erode(np.where(np.isfinite(tempo), tempo, 9).astype(np.float32), np.ones((5, 5), np.uint8))
    tempo = np.where(np.isfinite(tempo), tempo, viz)
    return tempo


def separar_olhos(escuro):
    """Pupilas piscam; sobrancelhas ficam."""
    n, rot, est, _ = cv2.connectedComponentsWithStats((escuro > 0.3).astype(np.uint8), connectivity=8)
    pupilas = np.zeros_like(escuro)
    for k in range(1, n):
        w, h = est[k, cv2.CC_STAT_WIDTH], est[k, cv2.CC_STAT_HEIGHT]
        if max(w, h) < 22:
            pupilas[cv2.dilate((rot == k).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0] = 1
    pupilas *= escuro
    return escuro - pupilas, pupilas


# ------------------------------------------------------------------ composição
class Cena:
    def __init__(self):
        self.linha, escuro = extrair_traco()
        self.tempo = ordem_de_desenho(self.linha)
        self.sobrancelha, self.pupila = separar_olhos(escuro)
        self.h, self.w = self.linha.shape
        self.fn = Fonte(FONTE_NOME)
        self.fs = Fonte(FONTE_SUB)
        # mão erguida (fim do braço no traço antigo) em coordenadas de tela
        self.mao = (PIG_X0 + 412 * ESCALA, PIG_Y0 + 202 * ESCALA)
        tam = 158
        esc = tam / self.fn.upm
        texto = "PAÇOCA"
        x = W / 2 - self.fn.largura(texto, 20) * esc / 2
        self.letras = []
        for k, ch in enumerate(texto):
            self.letras.append({"ch": ch, "x": x, "t0": T_NOME + k * PASSO_NOME, "tam": tam})
            x += (self.fn.avanco(ch) + 20) * esc
        self.base_nome = 860

    # -- porquinho (numpy direto no buffer do cairo)
    def porquinho(self, surf, t):
        prog = fase(t, *T_DESENHO)
        if prog <= 0: return
        surf.flush()
        buf = np.ndarray((H, W, 4), np.uint8, surf.get_data())
        reg = buf[PIG_Y0:PIG_Y0 + self.h, PIG_X0:PIG_X0 + self.w].astype(np.float32)
        frente = prog * 1.08
        vis = np.clip((frente - self.tempo) / 0.035, 0, 1)
        a = self.linha * vis
        # ponta que acabou de ser desenhada brilha um pouco
        brilho = np.clip(1 - np.abs(frente - self.tempo) / 0.03, 0, 1) * self.linha * (prog < 1)
        cor = np.array(ROSA[::-1]) * 255
        reg[..., :3] = reg[..., :3] * (1 - a[..., None]) + cor * a[..., None]
        reg[..., :3] = np.minimum(255, reg[..., :3] + brilho[..., None] * 90)
        ao = ease_out(fase(t, T_OLHOS, T_OLHOS + 0.35))
        if ao > 0:
            pis = 1.0
            dt = t - T_PISCA
            if 0 <= dt < 0.16: pis = 0.0
            olho = (self.sobrancelha + self.pupila * pis) * ao
            creme = np.array(CREME[::-1]) * 255
            reg[..., :3] = reg[..., :3] * (1 - olho[..., None]) + creme * olho[..., None]
        buf[PIG_Y0:PIG_Y0 + self.h, PIG_X0:PIG_X0 + self.w] = reg.clip(0, 255).astype(np.uint8)
        surf.mark_dirty()

    # -- paçoca rolha na mão erguida
    def pacoca(self, ctx, t):
        p = fase(t, T_PACOCA, T_PACOCA + 0.45)
        if p <= 0: return
        e = ease_back(p, 2.4)
        cx, cy = self.mao
        cy -= 44 * e
        ctx.save(); ctx.translate(cx, cy); ctx.rotate(0.12); ctx.scale(e, e)
        larg, alt, oval = 30, 74, 10
        ctx.set_line_width(5); ctx.set_line_join(cairo.LINE_JOIN_ROUND); ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.set_source_rgba(*OURO, min(1, p * 2))
        ctx.save(); ctx.translate(0, -alt / 2); ctx.scale(1, oval / larg); ctx.arc(0, 0, larg, 0, 2 * math.pi); ctx.restore()
        ctx.stroke()
        ctx.move_to(-larg, -alt / 2); ctx.line_to(-larg * 0.9, alt / 2)
        ctx.move_to(larg, -alt / 2); ctx.line_to(larg * 0.9, alt / 2)
        ctx.stroke()
        ctx.save(); ctx.translate(0, alt / 2); ctx.scale(1, oval / larg); ctx.arc(0, 0, larg * 0.9, 0, math.pi); ctx.restore()
        ctx.stroke()
        # mãozinha segurando a base (traço rosa, como o resto do porquinho)
        ctx.set_source_rgba(*ROSA, min(1, p * 2)); ctx.set_line_width(4.5)
        ctx.save(); ctx.translate(0, alt / 2 + 4); ctx.scale(1, 0.55)
        ctx.arc(0, 0, larg * 1.05, 0.15, math.pi - 0.15); ctx.restore(); ctx.stroke()
        ctx.set_source_rgba(*OURO, min(1, p * 2))
        # farelinhos
        for fx, fy in ((-12, -8), (9, 6), (-4, 20), (13, -20), (-14, 30)):
            ctx.arc(fx, fy, 2.6, 0, 2 * math.pi); ctx.fill()
        ctx.restore()
        # brilho de "tcharam" ao redor
        b = fase(t, T_PACOCA + 0.25, T_PACOCA + 0.75)
        if 0 < b < 1:
            ctx.set_source_rgba(*OURO, 1 - b); ctx.set_line_width(4)
            for ang in (-2.3, -1.55, -0.8, -0.1):
                r0, r1 = 62 + 30 * b, 80 + 38 * b
                ctx.move_to(cx + math.cos(ang) * r0, cy + math.sin(ang) * r0)
                ctx.line_to(cx + math.cos(ang) * r1, cy + math.sin(ang) * r1)
            ctx.stroke()

    def nome(self, ctx, t):
        for l in self.letras:
            p = fase(t, l["t0"], l["t0"] + 0.42)
            if p <= 0: continue
            e = ease_back(p, 2.2)
            dy = (1 - e) * -70
            esc = 0.6 + 0.4 * e
            larg = self.fn.avanco(l["ch"]) * l["tam"] / self.fn.upm
            ctx.save()
            ctx.translate(l["x"] + larg / 2, self.base_nome + dy)
            ctx.rotate((1 - e) * (0.25 if "PAÇOCA".index(l["ch"]) % 2 else -0.25))
            ctx.scale(esc, esc)
            self.fn.glifo(ctx, l["ch"], -larg / 2, 0, l["tam"])
            ctx.set_source_rgba(*OURO, min(1, p * 3)); ctx.fill()
            ctx.restore()
        s = ease_out(fase(t, T_SUB, T_SUB + 0.8))
        if s > 0:
            texto = "PRODUÇÕES"; tam = 30
            esp = 260 + 380 * s
            esc = tam / self.fs.upm
            x = W / 2 - self.fs.largura(texto, esp) * esc / 2
            for ch in texto:
                self.fs.glifo(ctx, ch, x, self.base_nome + 92, tam)
                ctx.set_source_rgba(*CREME, 0.85 * s); ctx.fill()
                x += (self.fs.avanco(ch) + esp) * esc

    def quadro(self, surf, ctx, t):
        # a cena é montada em tamanho cheio numa tela de apoio e entra reduzida no centro
        if not hasattr(self, "_apoio"):
            self._apoio, self._actx = nova_tela()
        apoio, actx = self._apoio, self._actx
        actx.set_source_rgb(0, 0, 0); actx.paint()
        self.porquinho(apoio, t)
        self.pacoca(actx, t)
        self.nome(actx, t)
        ctx.set_source_rgb(0, 0, 0); ctx.paint()
        ctx.save()
        ctx.translate(W / 2, H / 2); ctx.scale(REDUCAO, REDUCAO); ctx.translate(-W / 2, -CENTRO_Y)
        ctx.set_source_surface(apoio, 0, 0)
        ctx.get_source().set_filter(cairo.FILTER_BEST)
        ctx.paint()
        ctx.restore()
        f = ease_in_out(fase(t, *T_FADE))
        if f > 0:
            ctx.set_source_rgba(0, 0, 0, f); ctx.paint()

    # ------------------------------------------------------------------ som
    def audio(self):
        rng = np.random.default_rng(3)
        buf = np.zeros((int(DUR * SR), 2))
        d = T_DESENHO[1] - T_DESENHO[0]
        # lápis em três gestos
        for k, (ini, dur) in enumerate(((0.0, 0.85), (0.8, 0.7), (1.45, 0.75))):
            somar(buf, risco_lapis(dur, rng, 1.0), T_DESENHO[0] + ini * d / 2.2, (-0.3, 0.2, -0.1)[k])
        # "plop" da paçoca subindo
        n = int(0.25 * SR); tt = np.arange(n) / SR
        plop = np.sin(2 * np.pi * (300 + 900 * np.exp(-tt / 0.03)) * tt) * env(n, 0.002, 0.07)
        somar(buf, plop * 0.5, T_PACOCA + 0.05, 0.3)
        somar(buf, sino(1568, 0.9, 0.35, 0.1) * 0.12, T_PACOCA + 0.3, 0.4)
        # uma nota por letra (pentatônica subindo)
        notas = (523.3, 587.3, 659.3, 784.0, 880.0, 1046.5)
        for l, f in zip(self.letras, notas):
            somar(buf, sino(f, 1.2, 0.28, 0.3) * 0.32, l["t0"] + 0.12, (l["x"] - W / 2) / W)
        # acorde quando entra o "produções"
        for f, a in ((261.6, 0.2), (392.0, 0.15), (523.3, 0.12), (659.3, 0.08)):
            somar(buf, sino(f, 2.6, 1.0, 0.15) * a, T_SUB)
        # piscadinha
        n = int(0.08 * SR); tt = np.arange(n) / SR
        somar(buf, np.sin(2 * np.pi * 2100 * tt) * env(n, 0.001, 0.015) * 0.08, T_PISCA)
        buf = reverb(buf, 0.3)
        tt = np.arange(len(buf)) / SR
        buf *= np.clip((T_FADE[1] - tt) / (T_FADE[1] - T_FADE[0]), 0, 1)[:, None]
        return buf


def main():
    cena = Cena()
    surf, ctx = nova_tela()
    if "--previa" in sys.argv:
        tempos = [float(v) for v in sys.argv[sys.argv.index("--previa") + 1:]] or [1.2, 2.2, 3.1, 3.8, 5.5]
        for t in tempos:
            cena.quadro(surf, ctx, t)
            surf.write_to_png(os.path.join(tempfile.gettempdir(), f"previa_pacoca_{t:.2f}.png"))
        return
    tmp = tempfile.mkdtemp()
    v = os.path.join(tmp, "v.ogv"); a = os.path.join(tmp, "a.wav")
    g = Gravador(v)
    for i in range(int(DUR * FPS)):
        cena.quadro(surf, ctx, i / FPS); g.quadro(surf)
    g.fechar()
    gravar_wav(a, cena.audio())
    juntar(v, a, SAIDA)
    print("ok", SAIDA)


if __name__ == "__main__":
    main()
