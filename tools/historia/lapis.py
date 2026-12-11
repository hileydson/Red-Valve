# -*- coding: utf-8 -*-
"""A pena e o nanquim do livro de história (2026-12-10; refeito no mesmo dia).

A primeira versão era caderno de criança (giz de cera colorido). Agora a
página é GRAVURA: contorno de pena com a largura mudando com a direção do
traço, AGUADA de sépia/nanquim no lugar da cor (as cores saem quase sem
saturação; só o vermelho de sangue e as brasas guardam a cor) e HACHURA por
cima — quanto mais escuro o tom, mais camadas cruzadas. No fim a moldura se
fecha numa vinheta de breu. Tudo é gravado como uma lista de operações; no
fim saem três coisas:

  - cores (RGBA): só o colorido;
  - tracos (RGB): R = o contorno (cobertura), G = QUANDO cada pedaço do
    contorno é desenhado, B = QUANDO cada pedaço da cor é pintado (0..1).

O shader do livro (`shaders/ui/pagina_do_livro.gdshader`) usa G e B para
"desenhar" a página na frente do jogador: primeiro o traço correndo pelas
linhas na ordem em que foram feitas, depois o giz enchendo as formas.

Sem dependência além de numpy e pycairo. Tudo determinístico (semente por
página).
"""

import math
import random

import cairo
import numpy as np

W, H = 600, 800
QUADRO = 26          # a margem de papel (o mesmo `M` das figuras)
TINTA = (0.05, 0.035, 0.03)


# ------------------------------------------------------------------ util
def _achatar(caminho):
    """Constrói o caminho num contexto descartável e devolve as polilinhas."""
    sup = cairo.ImageSurface(cairo.FORMAT_A8, 4, 4)
    ctx = cairo.Context(sup)
    ctx.set_tolerance(0.3)
    caminho(ctx)
    polis, atual = [], []
    for tipo, pts in ctx.copy_path_flat():
        if tipo == cairo.PATH_MOVE_TO:
            if len(atual) > 1:
                polis.append(atual)
            atual = [pts]
        elif tipo == cairo.PATH_LINE_TO:
            atual.append(pts)
        elif tipo == cairo.PATH_CLOSE_PATH and atual:
            atual.append(atual[0])
            polis.append(atual)
            atual = []
    if len(atual) > 1:
        polis.append(atual)
    return polis


def _reamostrar(poli, passo=4.0):
    out = [poli[0]]
    for a, b in zip(poli, poli[1:]):
        d = math.dist(a, b)
        n = max(1, int(d / passo))
        for k in range(1, n + 1):
            out.append((a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n))
    return out


def _tremer(poli, rng, amp=1.3):
    """Mão de gente: desloca os pontos por um ruído suave ao longo do traço."""
    poli = _reamostrar(poli)
    fases = [rng.uniform(0, 6.3) for _ in range(4)]
    freq = [rng.uniform(0.02, 0.05), rng.uniform(0.07, 0.12), rng.uniform(0.15, 0.25), 0.4]
    out = []
    s = 0.0
    for i, p in enumerate(poli):
        if i:
            s += math.dist(p, poli[i - 1])
        dx = sum(math.sin(s * f + ph) for f, ph in zip(freq, fases)) / 4.0
        dy = sum(math.cos(s * f * 1.13 + ph) for f, ph in zip(freq, fases)) / 4.0
        out.append((p[0] + dx * amp, p[1] + dy * amp))
    return out


def _poligono(ctx, polis):
    for p in polis:
        ctx.move_to(*p[0])
        for q in p[1:]:
            ctx.line_to(*q)
        ctx.close_path()


def comprimento(poli):
    return sum(math.dist(a, b) for a, b in zip(poli, poli[1:]))


# ------------------------------------------------------------------ cores
def cor(hexa):
    hexa = hexa.lstrip("#")
    return tuple(int(hexa[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def clarear(c, k):
    return tuple(min(1.0, v + (1 - v) * k) for v in c)


def escurecer(c, k):
    return tuple(max(0.0, v * (1 - k)) for v in c)


def luminancia(c):
    return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


def tom(c):
    """A cor da forma vira aguada: sépia escurecida. O vermelho (sangue) e as
    brasas/luzes muito saturadas guardam parte da cor."""
    r, g, b = c
    lum = luminancia(c)
    mx, mn = max(c), min(c)
    sat = 0.0 if mx <= 0 else (mx - mn) / mx
    vermelho = r > 0.3 and r > g * 1.7 and r > b * 1.7
    quente = r > 0.6 and g > 0.35 and b < g * 0.6          # fogo, luz de vela
    # sépia: a aguada abre os tons (a escuridão vem da hachura por cima)
    v = min(1.0, lum ** 0.7 * 1.12)
    sepia = (v * 0.98 + 0.02, v * 0.86 + 0.015, v * 0.7 + 0.01)
    if vermelho:
        guarda = 0.85
    elif quente:
        guarda = 0.45
    else:
        guarda = 0.12 * sat
    return tuple(max(0.0, min(1.0, a * (1 - guarda) + bb * guarda * (0.8 if vermelho else 1.0)))
                 for a, bb in zip(sepia, c))


# ------------------------------------------------------------------ página
class Pagina:
    def __init__(self, semente):
        self.rng = random.Random(semente)
        self.ops = []          # ("cor", polis, cor, angulo, contorno?) / ("linha", polis, largura)

    # ---------------------------------------------------------- primitivas
    def forma(self, caminho, c, contorno=True, largura=3.0, angulo=None, tremer=True, alfa=0.94):
        """Uma forma em aguada (e contornada). `caminho(ctx)` constrói o path."""
        polis = _achatar(caminho)
        if not polis:
            return
        if tremer:
            polis = [_tremer(p, self.rng, 0.55) for p in polis]
        if angulo is None:
            angulo = self.rng.choice([-0.95, -0.8, 0.8, 0.95])
        self.ops.append(("cor", polis, c, angulo, alfa, contorno))
        if contorno:
            self.ops.append(("linha", polis, largura * 0.72))

    def so_cor(self, caminho, c, angulo=None, alfa=0.94):
        self.forma(caminho, c, contorno=False, angulo=angulo, alfa=alfa)

    def treva(self, caminho, forca=0.55, angulo=None):
        """Sombra: só hachura e um véu de nanquim por cima do que já existe."""
        self.forma(caminho, (0.0, 0.0, 0.0), contorno=False, angulo=angulo, alfa=forca)

    def linha(self, pontos, largura=3.0, tremer=True):
        polis = [list(pontos)]
        if tremer:
            polis = [_tremer(polis[0], self.rng, 0.5)]
        self.ops.append(("linha", polis, largura * 0.72))

    def curva(self, caminho, largura=3.0):
        polis = _achatar(caminho)
        polis = [_tremer(p, self.rng, 0.5) for p in polis]
        self.ops.append(("linha", polis, largura * 0.72))

    # ---------------------------------------------------------- atalhos
    def ret(self, x, y, w, h, c, **kw):
        self.forma(lambda ctx: ctx.rectangle(x, y, w, h), c, **kw)

    def ret_redondo(self, x, y, w, h, r, c, **kw):
        def cam(ctx):
            ctx.new_sub_path()
            ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
            ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
            ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
            ctx.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
            ctx.close_path()
        self.forma(cam, c, **kw)

    def elipse(self, x, y, rx, ry, c, **kw):
        def cam(ctx):
            ctx.save()
            ctx.translate(x, y)
            ctx.scale(rx, ry)
            ctx.arc(0, 0, 1, 0, 2 * math.pi)
            ctx.restore()
            ctx.close_path()
        self.forma(cam, c, **kw)

    def circulo(self, x, y, r, c, **kw):
        self.elipse(x, y, r, r, c, **kw)

    def poli(self, pts, c, **kw):
        def cam(ctx):
            ctx.move_to(*pts[0])
            for p in pts[1:]:
                ctx.line_to(*p)
            ctx.close_path()
        self.forma(cam, c, **kw)

    def suave(self, pts, c, fechada=True, **kw):
        """Polígono com cantos arredondados por curvas (catmull simples)."""
        def cam(ctx):
            n = len(pts)
            ctx.move_to(*pts[0])
            for i in range(n if fechada else n - 1):
                p0, p1 = pts[i - 1] if (fechada or i) else pts[0], pts[i]
                p2, p3 = pts[(i + 1) % n], pts[(i + 2) % n] if (fechada or i + 2 < n) else pts[(i + 1) % n]
                c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
                c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
                ctx.curve_to(*c1, *c2, *p2)
            if fechada:
                ctx.close_path()
        if fechada:
            self.forma(cam, c, **kw)
        else:
            self.curva(cam, kw.get("largura", 3.0))

    # ---------------------------------------------------------- render
    def render(self):
        cores = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
        linhas = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
        t_lin = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
        t_cor = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
        rng = random.Random(self.rng.random())

        # tudo fica dentro do quadro da ilustração (a margem é papel)
        quadro = (QUADRO, QUADRO, W - 2 * QUADRO, H - 2 * QUADRO)

        # ---- a aguada e a hachura
        cc = cairo.Context(cores)
        cc.rectangle(*quadro)
        cc.clip()
        cc.set_line_cap(cairo.LINE_CAP_ROUND)
        for op in self.ops:
            if op[0] != "cor":
                continue
            _, polis, c, ang, alfa, borda = op
            treva = c == (0.0, 0.0, 0.0)
            t = TINTA if treva else tom(c)
            escuro = 1.0 - luminancia(t) if not treva else 0.35 + alfa * 0.6
            cc.save()
            _poligono(cc, polis)
            cc.clip()
            cc.set_source_rgba(*t, alfa * (0.45 if treva else 1.0))
            cc.paint()
            # a hachura: uma camada por degrau de escuro, cada uma cruzando a outra
            x0, y0, x1, y1 = cc.clip_extents()
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            raio = math.hypot(x1 - x0, y1 - y0) / 2 + 4
            camadas = [a for a, lim in ((ang, 0.22), (ang + 1.15, 0.48), (ang - 0.55, 0.7), (ang + 0.5, 0.86))
                       if escuro > lim]
            for a in camadas:
                dx, dy = math.cos(a), math.sin(a)
                nx, ny = -dy, dx
                passo = 4.2 - min(1.6, escuro * 1.6)
                k = -raio + rng.uniform(0, passo)
                while k < raio:
                    px, py = cx + nx * k, cy + ny * k
                    cc.move_to(px - dx * raio + rng.uniform(-2, 2), py - dy * raio)
                    cc.line_to(px + dx * raio, py + dy * raio + rng.uniform(-2, 2))
                    cc.set_source_rgba(*TINTA, rng.uniform(0.35, 0.6) * (0.8 if treva else 1.0))
                    cc.set_line_width(rng.uniform(0.55, 0.95))
                    cc.stroke()
                    k += passo * rng.uniform(0.85, 1.15)
            # a sombra que se junta na beira por dentro (só nas formas contornadas:
            # nas faixas do céu ela virava risco atravessando a página)
            if borda:
                _poligono(cc, polis)
                cc.set_source_rgba(*TINTA, 0.3)
                cc.set_line_width(6)
                cc.stroke()
            cc.restore()
        # a vinheta: o quadro se fecha em breu
        x, y, w, h = quadro
        g = cairo.RadialGradient(W / 2, H * 0.46, min(w, h) * 0.3, W / 2, H * 0.46, math.hypot(w, h) * 0.56)
        g.add_color_stop_rgba(0, *TINTA, 0.0)
        g.add_color_stop_rgba(0.65, *TINTA, 0.18)
        g.add_color_stop_rgba(1, *TINTA, 0.78)
        cc.rectangle(*quadro)
        cc.set_source(g)
        cc.fill()
        # respingos de nanquim
        for _ in range(26):
            px, py = rng.uniform(x, x + w), rng.uniform(y, y + h)
            cc.arc(px, py, rng.uniform(0.6, 2.2), 0, 2 * math.pi)
            cc.set_source_rgba(*TINTA, rng.uniform(0.3, 0.7))
            cc.fill()

        # ---- o contorno: pena de ponta chata (fina na diagonal, grossa no outro sentido)
        cl = cairo.Context(linhas)
        cl.rectangle(QUADRO - 2, QUADRO - 2, W - 2 * QUADRO + 4, H - 2 * QUADRO + 4)
        cl.clip()
        cl.set_line_cap(cairo.LINE_CAP_ROUND)
        cl.set_line_join(cairo.LINE_JOIN_ROUND)
        cl.set_source_rgba(*TINTA, 0.95)
        for op in self.ops:
            if op[0] == "cor":
                # forma opaca na frente apaga o traço do que ficou atrás dela
                if op[4] >= 0.8 and op[2] != (0.0, 0.0, 0.0):
                    cl.save()
                    _poligono(cl, op[1])
                    cl.set_operator(cairo.OPERATOR_CLEAR)
                    cl.fill()
                    cl.restore()
                continue
            _, polis, larg = op
            for p in polis:
                n = len(p)
                for i, (a, b) in enumerate(zip(p, p[1:])):
                    d = math.atan2(b[1] - a[1], b[0] - a[0])
                    pena = 0.45 + 0.85 * abs(math.sin(d - 0.7))
                    # a pena chega e sai fina
                    ponta = min(1.0, (i + 1) / 4.0, (n - i) / 4.0)
                    cl.set_line_width(max(0.5, larg * pena * (0.45 + 0.55 * ponta)))
                    cl.move_to(*a)
                    cl.line_to(*b)
                    cl.stroke()

        # ---- quando cada pedaço do contorno é desenhado
        segs = []
        total = 0.0
        for op in self.ops:
            if op[0] != "linha":
                continue
            for p in op[1]:
                for a, b in zip(p, p[1:]):
                    d = math.dist(a, b)
                    segs.append((total, a, b, op[2]))
                    total += d
        ct = cairo.Context(t_lin)
        ct.set_source_rgb(1, 1, 1)
        ct.paint()
        ct.set_antialias(cairo.ANTIALIAS_NONE)
        ct.set_line_cap(cairo.LINE_CAP_ROUND)
        for t0, a, b, larg in reversed(segs):
            v = t0 / max(total, 1.0)
            ct.set_source_rgb(v, v, v)
            ct.set_line_width(larg + 4)
            ct.move_to(*a)
            ct.line_to(*b)
            ct.stroke()

        # ---- quando cada pedaço da cor é pintado (faixas na direção do giz)
        pesos = []
        for op in self.ops:
            if op[0] == "cor":
                xs = [q[0] for p in op[1] for q in p]
                ys = [q[1] for p in op[1] for q in p]
                area = max(1.0, (max(xs) - min(xs)) * (max(ys) - min(ys)))
                pesos.append(math.sqrt(area))
        soma = sum(pesos) or 1.0
        cf = cairo.Context(t_cor)
        cf.set_source_rgb(1, 1, 1)
        cf.paint()
        cf.set_antialias(cairo.ANTIALIAS_NONE)
        inicio = 0.0
        faixas = []
        i = 0
        for op in self.ops:
            if op[0] != "cor":
                continue
            dur = pesos[i] / soma
            faixas.append((inicio, dur, op))
            inicio += dur
            i += 1
        for t0, dur, op in reversed(faixas):
            _, polis, _c, ang, _alfa, _borda = op
            cf.save()
            _poligono(cf, polis)
            cf.clip()
            x0, y0, x1, y1 = cf.clip_extents()
            dx, dy = math.cos(ang), math.sin(ang)
            nx, ny = -dy, dx
            cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            raio = math.hypot(x1 - x0, y1 - y0) / 2 + 6
            n = max(1, int(2 * raio / 7))
            for j in reversed(range(n)):
                k = -raio + j * 7
                v = t0 + dur * j / n
                cf.set_source_rgb(v, v, v)
                cf.set_line_width(10)
                px, py = cx + nx * k, cy + ny * k
                cf.move_to(px - dx * raio, py - dy * raio)
                cf.line_to(px + dx * raio, py + dy * raio)
                cf.stroke()
            cf.restore()

        return cores, linhas, t_lin, t_cor


def gravar(pagina, caminho_cores, caminho_tracos):
    cores, linhas, t_lin, t_cor = pagina.render()
    cores.write_to_png(caminho_cores)
    a = np.ndarray((H, W, 4), np.uint8, linhas.get_data())[..., 3]
    g = np.ndarray((H, W, 4), np.uint8, t_lin.get_data())[..., 2]
    b = np.ndarray((H, W, 4), np.uint8, t_cor.get_data())[..., 2]
    rgb = np.stack([a, g, b], axis=-1).copy()
    sup = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
    dst = np.ndarray((H, W, 4), np.uint8, sup.get_data())
    dst[..., 2] = rgb[..., 0]   # cairo guarda BGRA: [2] é o R
    dst[..., 1] = rgb[..., 1]
    dst[..., 0] = rgb[..., 2]
    sup.mark_dirty()
    sup.write_to_png(caminho_tracos)


def previa(pagina, caminho, papel=(0.80, 0.74, 0.61)):
    """A página pronta como o jogador a vê no fim (pra conferir)."""
    cores, linhas, _a, _b = pagina.render()
    sup = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
    ctx = cairo.Context(sup)
    ctx.set_source_rgb(*papel)
    ctx.paint()
    ctx.set_source_surface(cores)
    ctx.paint()
    ctx.set_source_surface(linhas)
    ctx.paint()
    sup.write_to_png(caminho)
