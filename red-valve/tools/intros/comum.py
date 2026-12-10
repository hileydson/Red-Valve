"""Utilitários compartilhados pelos geradores das intros (cairo -> ffmpeg/theora)."""
import math, re, subprocess, wave
import numpy as np
import cairo
from fontTools.ttLib import TTFont
from fontTools.pens.basePen import BasePen

W, H, FPS = 1920, 1080, 30
SR = 44100


# ---------------------------------------------------------------- easing
def clamp(x, a=0.0, b=1.0):
    return max(a, min(b, x))

def fase(t, t0, t1):
    return clamp((t - t0) / (t1 - t0)) if t1 > t0 else float(t >= t0)

def ease_out(x):
    return 1 - (1 - x) ** 3

def ease_in_out(x):
    return x * x * (3 - 2 * x)

def ease_back(x, s=1.9):
    x -= 1
    return x * x * ((s + 1) * x + s) + 1


# ---------------------------------------------------------------- svg path
def svg_path(ctx, d):
    tok = re.findall(r"[MmVvHhLlQqCcZz]|-?\d*\.?\d+(?:e-?\d+)?", d)
    i, cmd = 0, None
    x = y = sx = sy = 0.0
    def num():
        nonlocal i
        v = float(tok[i]); i += 1; return v
    while i < len(tok):
        if re.match(r"[A-Za-z]", tok[i]):
            cmd = tok[i]; i += 1
            if cmd in "Zz":
                ctx.close_path(); x, y = sx, sy; continue
        rel = cmd.islower(); c = cmd.upper()
        ox, oy = (x, y) if rel else (0, 0)
        if c == "M":
            x, y = ox + num(), oy + num(); ctx.move_to(x, y); sx, sy = x, y
            cmd = "l" if rel else "L"
        elif c == "L":
            x, y = ox + num(), oy + num(); ctx.line_to(x, y)
        elif c == "H":
            x = ox + num(); ctx.line_to(x, y)
        elif c == "V":
            y = oy + num(); ctx.line_to(x, y)
        elif c == "Q":
            qx, qy, ex, ey = ox + num(), oy + num(), ox + num(), oy + num()
            ctx.curve_to(x + 2 / 3 * (qx - x), y + 2 / 3 * (qy - y),
                         ex + 2 / 3 * (qx - ex), ey + 2 / 3 * (qy - ey), ex, ey)
            x, y = ex, ey
        elif c == "C":
            a, b, cc, dd, ex, ey = [num() for _ in range(6)]
            ctx.curve_to(ox + a, oy + b, ox + cc, oy + dd, ox + ex, oy + ey)
            x, y = ox + ex, oy + ey


# ---------------------------------------------------------------- fontes
class _CairoPen(BasePen):
    def __init__(self, gs, ctx):
        super().__init__(gs); self.ctx = ctx
    def _moveTo(self, p): self.ctx.move_to(*p)
    def _lineTo(self, p): self.ctx.line_to(*p)
    def _curveToOne(self, a, b, c): self.ctx.curve_to(*a, *b, *c)
    def _closePath(self): self.ctx.close_path()


class Fonte:
    def __init__(self, caminho):
        self.f = TTFont(caminho)
        self.gs = self.f.getGlyphSet()
        self.cmap = self.f.getBestCmap()
        self.upm = self.f["head"].unitsPerEm
        self.hmtx = self.f["hmtx"]

    def avanco(self, ch):
        return self.hmtx[self.cmap[ord(ch)]][0]

    def largura(self, texto, espac=0):
        return sum(self.avanco(c) for c in texto) + espac * (len(texto) - 1)

    def glifo(self, ctx, ch, x, y, tam):
        """Constrói no ctx o contorno de ch com a linha de base em (x, y)."""
        s = tam / self.upm
        ctx.save(); ctx.translate(x, y); ctx.scale(s, -s)
        ctx.new_path()
        self.gs[self.cmap[ord(ch)]].draw(_CairoPen(self.gs, ctx))
        ctx.restore()

    def polilinhas(self, ch, x, y, tam):
        """Contorno achatado em polilinhas (coordenadas de tela) para o efeito de traçar."""
        surf = cairo.ImageSurface(cairo.FORMAT_A8, 4, 4)
        ctx = cairo.Context(surf); ctx.set_tolerance(0.15)
        self.glifo(ctx, ch, x, y, tam)
        polis, atual = [], []
        for tipo, pts in ctx.copy_path_flat():
            if tipo == cairo.PATH_MOVE_TO:
                if len(atual) > 1: polis.append(atual)
                atual = [pts]
            elif tipo == cairo.PATH_LINE_TO:
                atual.append(pts)
            elif tipo == cairo.PATH_CLOSE_PATH and atual:
                atual.append(atual[0])
        if len(atual) > 1: polis.append(atual)
        return polis


def comprimento(poli):
    return sum(math.dist(poli[k], poli[k + 1]) for k in range(len(poli) - 1))


def tracar_parcial(ctx, polis, frac):
    """Desenha a fração frac (0..1) do comprimento total, contorno por contorno,
    todos ao mesmo tempo (cada contorno anda na mesma proporção) - parece mão."""
    if frac <= 0: return None
    ponta = None
    for p in polis:
        tot = comprimento(p); alvo = tot * frac; acc = 0.0
        ctx.move_to(*p[0])
        for k in range(len(p) - 1):
            seg = math.dist(p[k], p[k + 1])
            if acc + seg >= alvo:
                u = (alvo - acc) / seg if seg else 0
                q = (p[k][0] + (p[k + 1][0] - p[k][0]) * u, p[k][1] + (p[k + 1][1] - p[k][1]) * u)
                ctx.line_to(*q); ponta = q; break
            ctx.line_to(*p[k + 1]); acc += seg
        else:
            ponta = p[-1]
    return ponta


# ---------------------------------------------------------------- vídeo
class Gravador:
    def __init__(self, saida_video):
        self.saida = saida_video
        self.p = subprocess.Popen(
            ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "bgra",
             "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-an",
             "-c:v", "libtheora", "-q:v", "9", "-pix_fmt", "yuv420p", self.saida],
            stdin=subprocess.PIPE)

    def quadro(self, surf):
        surf.flush()
        self.p.stdin.write(bytes(surf.get_data()))

    def fechar(self):
        self.p.stdin.close(); self.p.wait()


def nova_tela():
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    ctx = cairo.Context(surf)
    ctx.set_source_rgb(0, 0, 0); ctx.paint()
    return surf, ctx


def gravar_wav(caminho, estereo):
    pico = np.max(np.abs(estereo)) or 1.0
    estereo = estereo / pico * 0.7
    dados = (np.clip(estereo, -1, 1) * 32767).astype("<i2")
    with wave.open(caminho, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(dados.tobytes())


def juntar(video, wav, saida):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", video, "-i", wav,
                    "-c:v", "copy", "-c:a", "libvorbis", "-q:a", "5", saida], check=True)


# ---------------------------------------------------------------- áudio
def env(n, ataque, decai):
    t = np.arange(n) / SR
    return np.minimum(t / max(ataque, 1e-4), 1.0) * np.exp(-t / decai)

def ruido_filtrado(n, corte_baixo, corte_alto, rng):
    r = rng.standard_normal(n)
    F = np.fft.rfft(r); f = np.fft.rfftfreq(n, 1 / SR)
    F[(f < corte_baixo) | (f > corte_alto)] = 0
    return np.fft.irfft(F, n)

def somar(buf, sinal, t, pan=0.0):
    i = int(t * SR)
    j = min(len(buf), i + len(sinal))
    if j <= i: return
    l = math.cos((pan + 1) * math.pi / 4); r = math.sin((pan + 1) * math.pi / 4)
    buf[i:j, 0] += sinal[: j - i] * l
    buf[i:j, 1] += sinal[: j - i] * r

def sino(freq, dur, decai=0.6, brilho=0.35):
    n = int(dur * SR); t = np.arange(n) / SR
    s = (np.sin(2 * np.pi * freq * t) + brilho * np.sin(2 * np.pi * freq * 2.01 * t)
         + 0.12 * np.sin(2 * np.pi * freq * 3.98 * t) * np.exp(-t / 0.08))
    return s * env(n, 0.004, decai)

def risco_lapis(dur, rng, intensidade=1.0):
    n = int(dur * SR); t = np.arange(n) / SR
    r = ruido_filtrado(n, 1800, 7000, rng)
    r /= np.max(np.abs(r)) + 1e-9
    # micro-variação de pressão do lápis
    mod = 0.55 + 0.45 * np.sin(2 * np.pi * (11 + 5 * rng.random()) * t + rng.random() * 6) ** 2
    borda = np.minimum(1, np.minimum(t / 0.03, (dur - t) / 0.06).clip(0))
    return r * mod * borda * 0.18 * intensidade

def reverb(buf, mistura=0.25):
    out = buf.copy()
    for atraso, g in ((0.031, 0.5), (0.047, 0.42), (0.071, 0.34), (0.113, 0.25), (0.167, 0.18), (0.241, 0.12)):
        d = int(atraso * SR)
        out[d:, 0] += buf[:-d, 1] * g * mistura
        out[d:, 1] += buf[:-d, 0] * g * mistura
    return out
