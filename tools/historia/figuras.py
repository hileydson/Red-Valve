# -*- coding: utf-8 -*-
"""Personagens, lugares e objetos do livro de história, desenhados com a
caixa de lápis (`lapis.py`). Coordenadas da página (600x800, y pra baixo);
personagem = (x do meio, y dos pés, altura)."""

import math

from lapis import W, H, cor, clarear, escurecer

M = 26                       # a margem de papel em volta do desenho
PELE = cor("e2b48c")
PELE_SOMBRA = cor("c8946c")
CABELO_MAYCOW = cor("2b1d14")
CAMISA_MAYCOW = cor("4e6a3c")
JEANS = cor("3c5a86")
SAPATO = cor("2a2522")
BRANCO = cor("f4f1ea")
PRETO = cor("1c1716")
VERMELHO = cor("c0201c")
SANGUE = cor("8e0f12")
ROXO = cor("8a46d6")
AMARELO = cor("f2c230")
LARANJA = cor("ee7a22")


# ======================================================================
# LUGARES
# ======================================================================
def ceu(p, c_topo, c_base, ate=520, faixas=5):
    """Céu em faixas de giz, do topo à linha do horizonte."""
    alt = (ate - M) / faixas
    for i in range(faixas):
        k = i / max(1, faixas - 1)
        c = tuple(a + (b - a) * k for a, b in zip(c_topo, c_base))
        y = M + i * alt
        p.so_cor(lambda ctx, y=y: ctx.rectangle(M, y - 1, W - 2 * M, alt + 2), c, angulo=0.12)


def moldura(p):
    """O contorno da ilustração (a página tem margem de papel)."""
    p.linha([(M, M), (W - M, M), (W - M, H - M), (M, H - M), (M, M)], 3.4)


def chao(p, y, c, ate=None):
    p.forma(lambda ctx: ctx.rectangle(M, y, W - 2 * M, (ate or H - M) - y), c, contorno=False)
    p.linha([(M, y), (W * 0.3, y + 4), (W * 0.65, y - 3), (W - M, y + 2)], 2.6)


def estrelas(p, n=14, topo=M + 20, base=330):
    for i in range(n):
        x = p.rng.uniform(M + 20, W - M - 20)
        y = p.rng.uniform(topo, base)
        r = p.rng.uniform(2.5, 4.5)
        p.poli([(x, y - r * 2), (x + r * 0.5, y - r * 0.5), (x + r * 2, y), (x + r * 0.5, y + r * 0.5),
                (x, y + r * 2), (x - r * 0.5, y + r * 0.5), (x - r * 2, y), (x - r * 0.5, y - r * 0.5)],
               cor("fff2a8"), largura=1.4)


def lua(p, x, y, r, c=cor("f3ecc8")):
    p.circulo(x, y, r, c, largura=2.6)
    p.circulo(x - r * 0.3, y - r * 0.2, r * 0.18, escurecer(c, 0.12), contorno=False)
    p.circulo(x + r * 0.25, y + r * 0.3, r * 0.12, escurecer(c, 0.12), contorno=False)


def casa(p, x, y, w, h, c, telhado=cor("7a3b2a"), janelas=True, acesa=True):
    p.ret(x, y - h, w, h, c)
    p.poli([(x - 8, y - h), (x + w / 2, y - h - h * 0.45), (x + w + 8, y - h)], telhado)
    if janelas:
        jw = w * 0.24
        luz = cor("ffd86b") if acesa else cor("3a3f55")
        for jx in (x + w * 0.16, x + w * 0.6):
            p.ret(jx, y - h * 0.72, jw, jw, luz, largura=2.2)
            p.linha([(jx + jw / 2, y - h * 0.72), (jx + jw / 2, y - h * 0.72 + jw)], 1.6)
        p.ret(x + w * 0.4, y - h * 0.38, w * 0.2, h * 0.38, escurecer(c, 0.35), largura=2.2)


def poste(p, x, y, h=170):
    p.ret(x - 3, y - h, 6, h, cor("3a3a40"), largura=2)
    p.forma(lambda ctx: (ctx.move_to(x - 3, y - h), ctx.curve_to(x - 3, y - h - 30, x + 30, y - h - 30, x + 34, y - h - 10)),
            cor("3a3a40"), contorno=False)
    p.curva(lambda ctx: (ctx.move_to(x, y - h), ctx.curve_to(x, y - h - 28, x + 30, y - h - 28, x + 34, y - h - 8)), 3)
    p.elipse(x + 34, y - h - 2, 9, 7, cor("ffe07a"), largura=2)
    p.poli([(x + 34, y - h + 4), (x + 4, y), (x + 64, y)], clarear(cor("ffe07a"), 0.5), contorno=False)


def cidade_noite(p, horizonte=560, chuva=False, ceu_c=(cor("1b2147"), cor("4a3c6e"))):
    ceu(p, ceu_c[0], ceu_c[1], ate=horizonte)
    estrelas(p, 10, base=horizonte - 220)
    lua(p, 470, 120, 36)
    xs = [M, 120, 220, 320, 420, 500]
    cores_casa = [cor("8c6f5a"), cor("6f7c8a"), cor("9a7a5e"), cor("7f6a7c"), cor("8a8a6a"), cor("6a6f86")]
    for i, x in enumerate(xs):
        w = 96 if i < 5 else W - M - x
        h = p.rng.uniform(130, 200)
        casa(p, x, horizonte, w, h, cores_casa[i])
    chao(p, horizonte, cor("4a4a52"))
    p.linha([(M + 30, horizonte + 90), (W - M - 30, horizonte + 90)], 2)
    if chuva:
        for i in range(36):
            x = p.rng.uniform(M + 10, W - M - 10)
            y = p.rng.uniform(M + 10, H - M - 40)
            p.linha([(x, y), (x - 6, y + 22)], 1.4, tremer=False)


def igreja(p, x, y, s=1.0, c=cor("b9a98e"), escura=False):
    w, h = 220 * s, 200 * s
    if escura:
        c = escurecer(c, 0.4)
    p.ret(x - w / 2, y - h, w, h, c)
    p.poli([(x - w / 2 - 10 * s, y - h), (x, y - h - 70 * s), (x + w / 2 + 10 * s, y - h)], cor("6e4030"))
    tw = 70 * s
    p.ret(x - tw / 2, y - h - 150 * s, tw, 150 * s, clarear(c, 0.08))
    p.poli([(x - tw / 2 - 6 * s, y - h - 150 * s), (x, y - h - 230 * s), (x + tw / 2 + 6 * s, y - h - 150 * s)], cor("6e4030"))
    p.ret(x - 3 * s, y - h - 280 * s, 6 * s, 52 * s, cor("4a3a2a"), largura=2)
    p.ret(x - 18 * s, y - h - 264 * s, 36 * s, 6 * s, cor("4a3a2a"), largura=2)
    # vitral redondo e porta em arco
    p.circulo(x, y - h - 100 * s, 20 * s, cor("d6507a"), largura=2.4)
    p.linha([(x - 20 * s, y - h - 100 * s), (x + 20 * s, y - h - 100 * s)], 1.6)
    p.linha([(x, y - h - 120 * s), (x, y - h - 80 * s)], 1.6)
    def porta(ctx):
        ctx.move_to(x - 30 * s, y)
        ctx.line_to(x - 30 * s, y - 70 * s)
        ctx.arc(x, y - 70 * s, 30 * s, math.pi, 2 * math.pi)
        ctx.line_to(x + 30 * s, y)
        ctx.close_path()
    p.forma(porta, cor("5a3420"))
    for jx in (x - w * 0.36, x + w * 0.26):
        def jan(ctx, jx=jx):
            ctx.move_to(jx, y - h * 0.3)
            ctx.line_to(jx, y - h * 0.62)
            ctx.arc(jx + 12 * s, y - h * 0.62, 12 * s, math.pi, 2 * math.pi)
            ctx.line_to(jx + 24 * s, y - h * 0.3)
            ctx.close_path()
        p.forma(jan, cor("7a3a9a") if not escura else cor("8a1a1a"), largura=2.2)


def escola(p, x, y, s=1.0, c=cor("d8b26a"), escura=False):
    w, h = 400 * s, 210 * s
    if escura:
        c = cor("5a3a3a")
    p.ret(x - w / 2, y - h, w, h, c)
    p.ret(x - 70 * s, y - h - 60 * s, 140 * s, 60 * s, clarear(c, 0.1))
    p.circulo(x, y - h - 30 * s, 22 * s, BRANCO, largura=2.4)
    p.linha([(x, y - h - 30 * s), (x, y - h - 46 * s)], 2)
    p.linha([(x, y - h - 30 * s), (x + 12 * s, y - h - 26 * s)], 2)
    p.ret(x + 120 * s, y - h - 110 * s, 4 * s, 110 * s, cor("555555"), largura=1.6)
    p.poli([(x + 124 * s, y - h - 110 * s), (x + 174 * s, y - h - 96 * s), (x + 124 * s, y - h - 82 * s)],
           cor("2a8a3a") if not escura else SANGUE, largura=2)
    luz = cor("9ad0ea") if not escura else cor("c02a1a")
    for i in range(6):
        jx = x - w / 2 + 22 * s + i * 64 * s
        if abs(jx + 20 * s - x) < 40 * s:
            continue
        for jy in (y - h * 0.82, y - h * 0.45):
            p.ret(jx, jy, 40 * s, 34 * s, luz, largura=2)
    p.ret(x - 34 * s, y - 80 * s, 68 * s, 80 * s, cor("6a3a20"))


def hospital(p, x, y, s=1.0, escuro=False):
    c = cor("e8e6e0") if not escuro else cor("5e6a6e")
    w, h = 360 * s, 260 * s
    p.ret(x - w / 2, y - h, w, h, c)
    p.ret(x - 32 * s, y - h - 70 * s, 64 * s, 64 * s, BRANCO, largura=2.4)
    p.ret(x - 8 * s, y - h - 60 * s, 16 * s, 44 * s, VERMELHO, largura=1.6)
    p.ret(x - 22 * s, y - h - 46 * s, 44 * s, 16 * s, VERMELHO, largura=1.6)
    luz = cor("bfe6f2") if not escuro else cor("2a3540")
    for fila in range(3):
        for i in range(5):
            jx = x - w / 2 + 24 * s + i * 68 * s
            p.ret(jx, y - h + 24 * s + fila * 70 * s, 42 * s, 40 * s, luz, largura=1.8)
    p.ret(x - 40 * s, y - 70 * s, 80 * s, 70 * s, cor("8ab4c8") if not escuro else cor("1a2228"))


def arvore(p, x, y, h=200, c=cor("2f6a32"), escura=False):
    if escura:
        c = cor("1d3a24")
    p.poli([(x - 8, y), (x - 6, y - h * 0.45), (x + 6, y - h * 0.45), (x + 8, y)], cor("5a3a22"), largura=2.2)
    for k, (dx, dy, r) in enumerate(((0, 0.62, 0.3), (-0.2, 0.5, 0.22), (0.2, 0.52, 0.24), (0, 0.82, 0.22))):
        p.circulo(x + dx * h, y - dy * h, r * h, clarear(c, 0.05 * k), largura=2.4)


def pinheiro(p, x, y, h=220, c=cor("244a2c")):
    p.ret(x - 6, y - h * 0.2, 12, h * 0.2, cor("4a3020"), largura=2)
    for k in range(3):
        base = y - h * 0.15 - k * h * 0.25
        larg = h * (0.34 - k * 0.08)
        p.poli([(x - larg, base), (x, base - h * 0.42), (x + larg, base)], clarear(c, k * 0.06), largura=2.4)


def lapide(p, x, y, s=1.0, c=cor("8f8f8a")):
    def cam(ctx):
        ctx.move_to(x - 26 * s, y)
        ctx.line_to(x - 26 * s, y - 50 * s)
        ctx.arc(x, y - 50 * s, 26 * s, math.pi, 2 * math.pi)
        ctx.line_to(x + 26 * s, y)
        ctx.close_path()
    p.forma(cam, c, largura=2.6)
    p.linha([(x, y - 62 * s), (x, y - 34 * s)], 2)
    p.linha([(x - 10 * s, y - 54 * s), (x + 10 * s, y - 54 * s)], 2)


def nevoa(p, y, c=cor("c8c8d8"), n=4):
    for i in range(n):
        x = M + 40 + i * (W - 2 * M - 80) / max(1, n - 1)
        p.elipse(x, y + p.rng.uniform(-14, 14), 120, 26, c, contorno=False)


def lava(p, y, ate=None):
    p.forma(lambda ctx: ctx.rectangle(M, y, W - 2 * M, (ate or H - M) - y), cor("e8501a"), contorno=False)
    for i in range(8):
        x = p.rng.uniform(M + 20, W - M - 40)
        yy = p.rng.uniform(y + 10, (ate or H - M) - 20)
        p.elipse(x, yy, p.rng.uniform(18, 40), p.rng.uniform(5, 9), cor("ffc83a"), contorno=False)
    p.linha([(M, y), (W * 0.4, y + 6), (W - M, y - 2)], 2.4)


def ceu_inferno(p, ate=480):
    ceu(p, cor("3a0e0e"), cor("e0541c"), ate=ate)


def montanhas(p, y, c=cor("3a1e1e"), alturas=(160, 230, 140, 260, 180)):
    n = len(alturas)
    pts = [(M, y)]
    for i, a in enumerate(alturas):
        x = M + (i + 0.5) * (W - 2 * M) / n
        pts.append((x - 30, y - a * 0.6))
        pts.append((x, y - a))
        pts.append((x + 30, y - a * 0.55))
    pts.append((W - M, y))
    p.poli(pts, c, largura=2.6)


def espinho(p, x, y, h, c=cor("2a1212")):
    p.poli([(x - h * 0.12, y), (x - h * 0.03, y - h), (x + h * 0.04, y - h * 0.98), (x + h * 0.13, y)], c, largura=2.4)


def catedral_negra(p, x, y, s=1.0):
    c = cor("2a2430")
    p.ret(x - 110 * s, y - 220 * s, 220 * s, 220 * s, c)
    for dx in (-110, 70):
        p.ret(x + dx * s, y - 340 * s, 40 * s, 340 * s, escurecer(c, 0.1))
        p.poli([(x + dx * s - 4 * s, y - 340 * s), (x + dx * s + 20 * s, y - 420 * s), (x + dx * s + 44 * s, y - 340 * s)], c)
    def roseta(ctx):
        ctx.arc(x, y - 150 * s, 36 * s, 0, 2 * math.pi)
    p.forma(roseta, cor("b02a2a"), largura=2.4)
    for k in range(8):
        a = k * math.pi / 4
        p.linha([(x, y - 150 * s), (x + math.cos(a) * 36 * s, y - 150 * s + math.sin(a) * 36 * s)], 1.4)
    def porta(ctx):
        ctx.move_to(x - 34 * s, y)
        ctx.line_to(x - 34 * s, y - 60 * s)
        ctx.line_to(x, y - 104 * s)
        ctx.line_to(x + 34 * s, y - 60 * s)
        ctx.line_to(x + 34 * s, y)
        ctx.close_path()
    p.forma(porta, cor("140e10"))


def portal(p, x, y, r, c=ROXO, selado=False):
    for k in range(5):
        rr = r * (1 - k * 0.18)
        p.elipse(x, y, rr * 0.7, rr, clarear(c, k * 0.15), largura=2.2 if k == 0 else 1.6, contorno=(k < 2))
    for k in range(3):
        a0 = k * 2.1
        p.curva(lambda ctx, a0=a0: (ctx.move_to(x + math.cos(a0) * r * 0.6, y + math.sin(a0) * r * 0.8),
                                     ctx.curve_to(x, y - r * 0.2, x + r * 0.1, y + r * 0.1, x, y)), 2)
    if selado:
        for k in range(4):
            a = k * math.pi / 2 + 0.3
            p.linha([(x + math.cos(a) * r * 0.9, y + math.sin(a) * r * 1.1),
                     (x - math.cos(a) * r * 0.9, y - math.sin(a) * r * 1.1)], 2.2)
        p.circulo(x, y, r * 0.28, cor("ffd84a"), largura=2.4)


def arena(p, y=560, ceu_c=(cor("2a0a2a"), cor("c04020"))):
    ceu(p, ceu_c[0], ceu_c[1], ate=y)
    # o furacão girando no fundo
    for k in range(6):
        rx = 200 - k * 26
        p.elipse(W / 2, y - 220 + k * 30, rx, 26, clarear(cor("6a3a6a"), k * 0.08), largura=1.8)
    p.forma(lambda ctx: ctx.rectangle(M, y - 70, W - 2 * M, 70), cor("6a5a4a"), contorno=True, largura=2.4)
    for i in range(8):
        x = M + 10 + i * 70
        p.ret(x, y - 70, 30, 40, cor("4a3a2e"), largura=1.8)
    chao(p, y, cor("8a6a48"))
    p.elipse(W / 2, y + 110, 220, 60, cor("a08060"), largura=2.2)


def oficina(p):
    ceu(p, cor("3a3530"), cor("5a5048"), ate=560, faixas=3)
    p.ret(M, 140, W - 2 * M, 30, cor("4a4038"), largura=2)
    for i in range(6):
        x = 70 + i * 80
        p.linha([(x, 170), (x, 200)], 2)
        p.ret(x - 10, 200, 20, 30, cor("8a8a8a"), largura=1.8)
    p.ret(M + 20, 380, 220, 120, cor("6a4a30"))
    p.ret(M + 20, 370, 220, 16, cor("8a6a48"))
    chao(p, 560, cor("4a4744"))
    # o carro sem rodas no fundo
    p.suave([(330, 520), (340, 450), (420, 420), (520, 430), (560, 470), (560, 520)], cor("8a2a24"))
    p.circulo(380, 525, 26, PRETO, largura=2.4)
    p.circulo(510, 525, 26, PRETO, largura=2.4)


# ======================================================================
# OBJETOS
# ======================================================================
def amuleto(p, x, y, r=26, aura=None):
    if aura is not None:
        for k in range(3):
            p.circulo(x, y, r * (2.4 - k * 0.45), clarear(aura, 0.2 + k * 0.2), contorno=False)
        for k in range(8):
            a = k * math.pi / 4 + 0.2
            p.poli([(x + math.cos(a - 0.15) * r * 1.3, y + math.sin(a - 0.15) * r * 1.3),
                    (x + math.cos(a) * r * 2.6, y + math.sin(a) * r * 2.6),
                    (x + math.cos(a + 0.15) * r * 1.3, y + math.sin(a + 0.15) * r * 1.3)],
                   clarear(aura, 0.4), contorno=False)
    p.linha([(x - r * 0.9, y - r * 2.2), (x, y - r), (x + r * 0.9, y - r * 2.2)], 1.6)
    pts = []
    for k in range(12):
        a = k * math.pi / 6
        rr = r if k % 2 == 0 else r * 0.72
        pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
    p.poli(pts, cor("b48a3a"), largura=2.4)
    p.circulo(x, y, r * 0.42, cor("9a1a2a") if aura is None else aura, largura=2)


def red_valve(p, x, y, r=60):
    p.ret(x - r * 1.6, y - 10, r * 3.2, 20, cor("6a6a6a"), largura=2.4)
    p.ret(x - 10, y, 20, r * 1.2, cor("6a6a6a"), largura=2.4)
    p.circulo(x, y, r, VERMELHO, largura=3)
    p.circulo(x, y, r * 0.72, cor("f4e8d8"), contorno=True, largura=2)
    for k in range(5):
        a = k * 2 * math.pi / 5 - math.pi / 2
        p.poli([(x + math.cos(a - 0.2) * r * 0.2, y + math.sin(a - 0.2) * r * 0.2),
                (x + math.cos(a - 0.12) * r * 0.85, y + math.sin(a - 0.12) * r * 0.85),
                (x + math.cos(a + 0.12) * r * 0.85, y + math.sin(a + 0.12) * r * 0.85),
                (x + math.cos(a + 0.2) * r * 0.2, y + math.sin(a + 0.2) * r * 0.2)], VERMELHO, largura=2)
    p.circulo(x, y, r * 0.22, escurecer(VERMELHO, 0.3), largura=2)


def cogblade(p, x, y, r=50, ang=0.0, c=cor("c8ccd2")):
    def lamina(ctx):
        ctx.save()
        ctx.translate(x, y)
        ctx.rotate(ang)
        ctx.arc(0, 0, r, -2.4, 0.9)
        ctx.arc_negative(r * 0.25, -r * 0.1, r * 0.72, 0.9, -2.4)
        ctx.restore()
        ctx.close_path()
    p.forma(lamina, c, largura=2.6)
    for k in range(7):
        a = ang - 2.3 + k * 0.5
        p.ret(x + math.cos(a) * r - 4, y + math.sin(a) * r - 4, 8, 8, cor("9aa0a8"), largura=1.4)
    p.circulo(x, y, r * 0.2, cor("8a6a3a"), largura=2)


def chama(p, x, y, h, c=ROXO):
    def fogo(ctx, k):
        w = h * (0.45 - k * 0.12)
        hh = h * (1 - k * 0.25)
        ctx.move_to(x, y)
        ctx.curve_to(x - w * 1.2, y - hh * 0.2, x - w * 0.6, y - hh * 0.6, x - w * 0.1, y - hh)
        ctx.curve_to(x + w * 0.1, y - hh * 0.7, x + w * 0.7, y - hh * 0.75, x + w * 0.5, y - hh * 0.45)
        ctx.curve_to(x + w * 1.2, y - hh * 0.25, x + w * 0.6, y, x, y)
        ctx.close_path()
    for k in range(3):
        p.forma(lambda ctx, k=k: fogo(ctx, k), clarear(c, k * 0.3), largura=2.4 if k == 0 else 1.6, contorno=(k == 0))


def pulpito(p, x, y, chama_c=None):
    p.poli([(x - 40, y), (x - 30, y - 90), (x + 30, y - 90), (x + 40, y)], cor("5a4030"))
    p.ret(x - 50, y - 104, 100, 16, cor("7a5a40"))
    if chama_c is not None:
        chama(p, x, y - 104, 90, chama_c)


def telefone(p, x, y, s=1.0):
    p.ret_redondo(x - 50 * s, y - 40 * s, 100 * s, 40 * s, 8 * s, cor("2a2a2a"))
    p.suave([(x - 60 * s, y - 50 * s), (x - 40 * s, y - 70 * s), (x + 40 * s, y - 70 * s), (x + 60 * s, y - 50 * s),
             (x + 40 * s, y - 44 * s), (x - 40 * s, y - 44 * s)], cor("3a3a3a"))
    p.circulo(x, y - 20 * s, 12 * s, cor("d0d0d0"), largura=1.8)


def livro_fechado(p, x, y, w=90, h=120, c=cor("7a2a20")):
    p.ret(x - w / 2, y - h, w, h, c)
    p.ret(x - w / 2 + 8, y - h + 14, w - 16, 18, cor("e0c070"), largura=1.6)


def carta(p, x, y, w=110, h=80, ang=0.0):
    pts = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
    rot = [(x + px * math.cos(ang) - py * math.sin(ang), y + px * math.sin(ang) + py * math.cos(ang)) for px, py in pts]
    p.poli(rot, cor("efe6cf"), largura=2.2)
    for k in range(4):
        yy = -h / 2 + 18 + k * 14
        a = (x + (-w / 2 + 12) * math.cos(ang) - yy * math.sin(ang), y + (-w / 2 + 12) * math.sin(ang) + yy * math.cos(ang))
        b = (x + (w / 2 - 14) * math.cos(ang) - yy * math.sin(ang), y + (w / 2 - 14) * math.sin(ang) + yy * math.cos(ang))
        p.linha([a, b], 1.2)


def chave(p, x, y, s=1.0, c=cor("d0a840")):
    p.circulo(x, y, 16 * s, c, largura=2.2)
    p.circulo(x, y, 6 * s, cor("f4ecd8"), largura=1.6)
    p.ret(x + 14 * s, y - 4 * s, 56 * s, 8 * s, c, largura=2)
    p.ret(x + 52 * s, y + 4 * s, 8 * s, 12 * s, c, largura=1.6)
    p.ret(x + 62 * s, y + 4 * s, 6 * s, 9 * s, c, largura=1.6)


def maca(p, x, y, w=260):
    p.ret(x - w / 2, y - 70, w, 18, cor("d8dde0"))
    p.ret(x - w / 2, y - 84, w, 14, BRANCO, largura=2)
    for dx in (-w / 2 + 16, w / 2 - 22):
        p.ret(x + dx, y - 52, 6, 46, cor("8a8f94"), largura=1.6)
        p.circulo(x + dx + 3, y - 4, 7, PRETO, largura=1.6)


def pentagrama(p, x, y, r, c=SANGUE):
    p.circulo(x, y, r, clarear(c, 0.55), largura=2.4)
    pts = []
    for k in range(5):
        a = -math.pi / 2 + k * 4 * math.pi / 5
        pts.append((x + math.cos(a) * r * 0.92, y + math.sin(a) * r * 0.92 * 0.45 / 0.45))
    p.linha(pts + [pts[0]], 2.4)


def raio(p, x, y, h, c=cor("ffe85a")):
    pts = [(x, y), (x + h * 0.12, y + h * 0.35), (x - h * 0.02, y + h * 0.4), (x + h * 0.1, y + h),
           (x - h * 0.14, y + h * 0.48), (x, y + h * 0.44), (x - h * 0.1, y)]
    p.poli(pts, c, largura=2.4)


def gotas(p, x, y, n=6, c=SANGUE, espalha=40):
    for i in range(n):
        gx = x + p.rng.uniform(-espalha, espalha)
        gy = y + p.rng.uniform(-espalha * 0.5, espalha * 0.5)
        r = p.rng.uniform(4, 9)
        def g(ctx, gx=gx, gy=gy, r=r):
            ctx.move_to(gx, gy - r * 2)
            ctx.curve_to(gx + r, gy - r * 0.6, gx + r, gy + r, gx, gy + r)
            ctx.curve_to(gx - r, gy + r, gx - r, gy - r * 0.6, gx, gy - r * 2)
            ctx.close_path()
        p.forma(g, c, largura=1.6)


# ======================================================================
# GENTE
# ======================================================================
def _cabeca(p, x, y, r, pele, cabelo, olhos=PRETO, boca="reta", cabelo_tipo="curto", oculos=False, olho_brilho=None):
    if cabelo_tipo == "longo":
        p.suave([(x - r * 1.15, y - r * 0.2), (x - r * 1.05, y + r * 1.9), (x + r * 1.05, y + r * 1.9),
                 (x + r * 1.15, y - r * 0.2), (x, y - r * 1.2)], cabelo)
    p.circulo(x, y, r, pele, largura=2.6)
    if cabelo_tipo in ("curto", "longo"):
        def cab(ctx):
            ctx.arc(x, y, r * 1.04, math.pi * 1.05, math.pi * 1.95)
            ctx.curve_to(x + r * 0.7, y - r * 0.55, x - r * 0.2, y - r * 0.35, x - r * 1.02, y - r * 0.2)
            ctx.close_path()
        p.forma(cab, cabelo, largura=2.2)
    elif cabelo_tipo == "coque":
        p.circulo(x, y - r * 1.15, r * 0.42, cabelo, largura=2.2)
        def cab(ctx):
            ctx.arc(x, y, r * 1.04, math.pi * 1.0, math.pi * 2.0)
            ctx.curve_to(x + r * 0.6, y - r * 0.4, x - r * 0.6, y - r * 0.4, x - r * 1.04, y)
            ctx.close_path()
        p.forma(cab, cabelo, largura=2.2)
    elif cabelo_tipo == "ralo":
        for k in range(7):
            a = math.pi * (1.1 + k * 0.12)
            p.linha([(x + math.cos(a) * r, y + math.sin(a) * r),
                     (x + math.cos(a) * r * 1.2, y + math.sin(a) * r * 0.4 + r * 1.4)], 1.6)
    ey = y - r * 0.05
    for ex in (x - r * 0.38, x + r * 0.38):
        if olho_brilho is not None:
            p.circulo(ex, ey, r * 0.2, olho_brilho, largura=1.4)
        p.circulo(ex, ey, r * 0.09, olhos, contorno=False)
    if oculos:
        for ex in (x - r * 0.38, x + r * 0.38):
            p.circulo(ex, ey, r * 0.27, clarear(cor("cfe8f0"), 0.4), largura=1.8)
        p.linha([(x - r * 0.12, ey), (x + r * 0.12, ey)], 1.4)
    if boca == "reta":
        p.linha([(x - r * 0.25, y + r * 0.45), (x + r * 0.25, y + r * 0.45)], 1.8)
    elif boca == "sorriso":
        p.curva(lambda ctx: (ctx.move_to(x - r * 0.3, y + r * 0.38),
                             ctx.curve_to(x - r * 0.1, y + r * 0.62, x + r * 0.1, y + r * 0.62, x + r * 0.3, y + r * 0.38)), 1.8)
    elif boca == "grito":
        p.elipse(x, y + r * 0.5, r * 0.22, r * 0.3, PRETO, largura=1.6)
    elif boca == "triste":
        p.curva(lambda ctx: (ctx.move_to(x - r * 0.28, y + r * 0.58),
                             ctx.curve_to(x - r * 0.1, y + r * 0.4, x + r * 0.1, y + r * 0.4, x + r * 0.28, y + r * 0.58)), 1.8)
    elif boca == "dentes":
        p.ret(x - r * 0.4, y + r * 0.32, r * 0.8, r * 0.34, PRETO, largura=1.6)
        for k in range(5):
            dx = x - r * 0.36 + k * r * 0.18
            p.poli([(dx, y + r * 0.32), (dx + r * 0.09, y + r * 0.5), (dx + r * 0.18, y + r * 0.32)], BRANCO, largura=1)


def _braco(p, ombro, mao, larg, c_manga, pele=PELE, manga=0.55):
    ox, oy = ombro
    mx, my = mao
    cx, cy = ox + (mx - ox) * manga, oy + (my - oy) * manga
    # manga (cor) e antebraço (pele) como faixas grossas
    def faixa(ctx, a, b, w):
        ang = math.atan2(b[1] - a[1], b[0] - a[0]) + math.pi / 2
        dx, dy = math.cos(ang) * w / 2, math.sin(ang) * w / 2
        ctx.move_to(a[0] + dx, a[1] + dy)
        ctx.line_to(b[0] + dx, b[1] + dy)
        ctx.line_to(b[0] - dx, b[1] - dy)
        ctx.line_to(a[0] - dx, a[1] - dy)
        ctx.close_path()
    p.forma(lambda ctx: faixa(ctx, (ox, oy), (cx, cy), larg), c_manga, largura=2.2)
    p.forma(lambda ctx: faixa(ctx, (cx, cy), (mx, my), larg * 0.8), pele, largura=2.2)
    p.circulo(mx, my, larg * 0.55, pele, largura=2)


def pessoa(p, x, y, h, camisa, calca, pele=PELE, cabelo=CABELO_MAYCOW, cabelo_tipo="curto", boca="reta",
           maos=("baixo", "baixo"), vestido=False, oculos=False, olhos=PRETO, olho_brilho=None,
           sapato=SAPATO, crianca=False, veias=False):
    """Uma pessoa de frente. `maos` = (esquerda da tela, direita da tela):
    "baixo", "cima", "frente" ou um ponto (x, y) da mão."""
    r = h * (0.13 if crianca else 0.1)
    cab_y = y - h + r
    ombro_y = y - h + r * 2.25
    quadril_y = y - h * (0.42 if crianca else 0.46)
    larg = h * (0.2 if crianca else 0.19)
    perna = larg * 0.42
    # pernas
    if not vestido:
        for lado in (-1, 1):
            p.poli([(x + lado * larg * 0.06, quadril_y), (x + lado * larg * 0.48, quadril_y),
                    (x + lado * larg * 0.44, y - 6), (x + lado * larg * 0.08, y - 6)], calca, largura=2.4)
    else:
        for lado in (-1, 1):
            p.ret(x + lado * larg * 0.24 - perna * 0.3, y - h * 0.2, perna * 0.6, h * 0.2 - 6, pele, largura=2)
    for lado in (-1, 1):
        p.elipse(x + lado * larg * 0.3, y - 4, larg * 0.26, 7, sapato, largura=2)
    # tronco
    if vestido:
        p.poli([(x - larg * 0.5, ombro_y), (x + larg * 0.5, ombro_y), (x + larg * 0.85, y - h * 0.2),
                (x - larg * 0.85, y - h * 0.2)], camisa, largura=2.6)
    else:
        p.ret_redondo(x - larg / 2, ombro_y, larg, quadril_y - ombro_y + 6, larg * 0.18, camisa, largura=2.6)
    # braços
    for lado, modo in zip((-1, 1), maos):
        ombro = (x + lado * larg * 0.48, ombro_y + larg * 0.12)
        if modo == "baixo":
            mao = (x + lado * larg * 0.68, quadril_y + h * 0.04)
        elif modo == "cima":
            mao = (x + lado * larg * 0.95, ombro_y - h * 0.3)
        elif modo == "frente":
            mao = (x + lado * larg * 1.25, ombro_y + h * 0.12)
        else:
            mao = modo
        _braco(p, ombro, mao, larg * 0.3, camisa, pele)
    # pescoço e cabeça
    p.ret(x - r * 0.3, cab_y + r * 0.8, r * 0.6, r * 0.6, pele, largura=2)
    _cabeca(p, x, cab_y, r, pele, cabelo, olhos, boca, cabelo_tipo, oculos, olho_brilho)
    if veias:
        for k in range(5):
            vx = x + p.rng.uniform(-larg * 0.4, larg * 0.4)
            vy = ombro_y + p.rng.uniform(0, h * 0.3)
            p.linha([(vx, vy), (vx + p.rng.uniform(-14, 14), vy + 16), (vx + p.rng.uniform(-14, 14), vy + 30)], 1.4)
    return {"cabeca": (x, cab_y), "r": r, "ombro_y": ombro_y, "larg": larg}


def maycow(p, x, y, h, maos=("baixo", "baixo"), boca="reta", parasita=False, braco_fogo=False):
    pele = PELE if not parasita else cor("c9a49a")
    d = pessoa(p, x, y, h, CAMISA_MAYCOW, JEANS, pele=pele, maos=maos, boca=boca,
               olho_brilho=cor("ff3a2a") if parasita else None, veias=parasita)
    if parasita:
        cx, cy = d["cabeca"]
        for k in range(6):
            a = -math.pi / 2 + (k - 2.5) * 0.35
            p.linha([(cx + math.cos(a) * d["r"] * 1.25, cy + math.sin(a) * d["r"] * 1.25),
                     (cx + math.cos(a) * d["r"] * 1.75, cy + math.sin(a) * d["r"] * 1.75)], 2)
    if braco_fogo:
        mx = x - d["larg"] * 0.95
        chama(p, mx, d["ombro_y"] + h * 0.05, h * 0.38, LARANJA)
    return d


def jonny(p, x, y, h, maos=("baixo", "baixo"), boca="reta", deitado=False):
    if deitado:
        # deitado de lado: corpo na horizontal
        p.ret_redondo(x - h * 0.4, y - h * 0.16, h * 0.55, h * 0.15, 10, BRANCO)
        p.ret_redondo(x + h * 0.15, y - h * 0.15, h * 0.4, h * 0.12, 8, cor("5a6a8a"))
        p.circulo(x - h * 0.5, y - h * 0.12, h * 0.12, PELE, largura=2.4)
        def cab(ctx):
            ctx.arc(x - h * 0.5, y - h * 0.12, h * 0.125, math.pi * 0.6, math.pi * 1.5)
            ctx.close_path()
        p.forma(cab, PRETO, largura=2)
        p.linha([(x - h * 0.47, y - h * 0.14), (x - h * 0.43, y - h * 0.13)], 1.6)
        return
    pessoa(p, x, y, h, BRANCO, cor("5a6a8a"), cabelo=PRETO, maos=maos, boca=boca, crianca=True)


def jimmy(p, x, y, h, maos=("baixo", "baixo"), boca="sorriso"):
    pessoa(p, x, y, h, cor("c03a2a"), cor("5a4a3a"), cabelo=cor("7a4a22"), maos=maos, boca=boca, crianca=True)


def dona_nice(p, x, y, h, maos=("baixo", "baixo"), boca="sorriso"):
    pessoa(p, x, y, h, cor("8a5ea8"), cor("8a5ea8"), cabelo=cor("cfcfd2"), cabelo_tipo="coque", maos=maos,
           boca=boca, vestido=True, oculos=True, sapato=cor("4a2a2a"))


def nice_monstro(p, x, y, h, maos=("cima", "cima"), gigante=False, sem_perna=False):
    pele = cor("bfb6a6")
    r = h * 0.09
    larg = h * 0.17
    ombro_y = y - h + r * 2.3
    if not sem_perna:
        for lado in (-1, 1):
            p.poli([(x + lado * larg * 0.1, y - h * 0.45), (x + lado * larg * 0.42, y - h * 0.45),
                    (x + lado * larg * 0.36, y), (x + lado * larg * 0.14, y)], pele, largura=2.4)
    else:
        p.poli([(x + larg * 0.1, y - h * 0.45), (x + larg * 0.42, y - h * 0.45),
                (x + larg * 0.36, y), (x + larg * 0.14, y)], pele, largura=2.4)
        p.circulo(x - larg * 0.26, y - h * 0.44, larg * 0.16, SANGUE, largura=2)
    p.poli([(x - larg * 0.55, ombro_y), (x + larg * 0.55, ombro_y), (x + larg * 0.75, y - h * 0.4),
            (x - larg * 0.75, y - h * 0.4)], cor("5e4a6e"), largura=2.6)
    for lado, modo in zip((-1, 1), maos):
        ombro = (x + lado * larg * 0.5, ombro_y + 6)
        if modo == "cima":
            mao = (x + lado * larg * 1.6, ombro_y - h * 0.32)
        elif modo == "baixo":
            mao = (x + lado * larg * 1.0, y - h * 0.25)
        else:
            mao = modo
        _braco(p, ombro, mao, larg * 0.22, pele, pele, manga=0.5)
        for k in range(3):
            a = math.atan2(mao[1] - ombro[1], mao[0] - ombro[0]) + (k - 1) * 0.4
            p.linha([mao, (mao[0] + math.cos(a) * 18, mao[1] + math.sin(a) * 18)], 2)
    p.ret(x - r * 0.3, y - h + r * 1.7, r * 0.6, r * 0.7, pele, largura=2)
    _cabeca(p, x, y - h + r, r, pele, cor("d8d8d8"), PRETO, "dentes", "ralo", olho_brilho=PRETO)
    for k in range(6):
        vx = x + p.rng.uniform(-larg * 0.5, larg * 0.5)
        vy = ombro_y + p.rng.uniform(0, h * 0.3)
        p.linha([(vx, vy), (vx + p.rng.uniform(-12, 12), vy + 18)], 1.4)
    if gigante:
        for k in range(4):
            p.linha([(x - larg + k * larg * 0.6, y + 10), (x - larg + k * larg * 0.6 + 6, y + 40)], 1.6)


def drizzi(p, x, y, h, maos=("baixo", "baixo"), boca="triste"):
    pessoa(p, x, y, h, cor("2a4a3a"), cor("2a4a3a"), cabelo=cor("8a2a1a"), cabelo_tipo="longo", maos=maos,
           boca=boca, vestido=True, sapato=PRETO)


def drizzi_monstro(p, x, y, h):
    terra = cor("6a4a2e")
    p.suave([(x - h * 0.3, y), (x - h * 0.22, y - h * 0.55), (x - h * 0.08, y - h * 0.85), (x + h * 0.12, y - h * 0.85),
             (x + h * 0.26, y - h * 0.55), (x + h * 0.32, y)], terra)
    p.circulo(x, y - h * 0.9, h * 0.11, escurecer(terra, 0.15), largura=2.4)
    for ex in (x - h * 0.04, x + h * 0.04):
        p.circulo(ex, y - h * 0.9, h * 0.022, cor("ffd84a"), largura=1.2)
    for k in range(7):
        rx = x + p.rng.uniform(-h * 0.25, h * 0.25)
        ry = y - p.rng.uniform(h * 0.1, h * 0.7)
        p.linha([(rx, ry), (rx + p.rng.uniform(-12, 12), ry + 14), (rx + p.rng.uniform(-10, 10), ry + 26)], 1.6)
    for lado in (-1, 1):
        _braco(p, (x + lado * h * 0.18, y - h * 0.7), (x + lado * h * 0.42, y - h * 0.95), h * 0.06, terra, terra)


def grizzolito(p, x, y, h, c=cor("7a5236")):
    p.elipse(x, y - h * 0.42, h * 0.42, h * 0.42, c)
    p.elipse(x, y - h * 0.36, h * 0.26, h * 0.26, clarear(c, 0.3), contorno=False)
    p.circulo(x, y - h * 0.86, h * 0.2, c)
    for lado in (-1, 1):
        p.circulo(x + lado * h * 0.15, y - h * 1.02, h * 0.07, c)
        p.circulo(x + lado * h * 0.08, y - h * 0.9, h * 0.035, cor("ffd84a"), largura=1.6)
        p.elipse(x + lado * h * 0.42, y - h * 0.5, h * 0.12, h * 0.2, c)
        for k in range(3):
            p.linha([(x + lado * h * (0.44 + k * 0.04), y - h * 0.34), (x + lado * h * (0.48 + k * 0.04), y - h * 0.26)], 2)
    p.ret(x - h * 0.1, y - h * 0.8, h * 0.2, h * 0.06, PRETO, largura=1.4)
    for k in range(4):
        dx = x - h * 0.09 + k * h * 0.06
        p.poli([(dx, y - h * 0.8), (dx + h * 0.025, y - h * 0.75), (dx + h * 0.05, y - h * 0.8)], BRANCO, largura=1)
    for lado in (-1, 1):
        p.elipse(x + lado * h * 0.22, y - h * 0.04, h * 0.14, h * 0.06, escurecer(c, 0.2))


def leo(p, x, y, h):
    c = cor("6e7a5e")
    p.suave([(x - h * 0.25, y), (x - h * 0.3, y - h * 0.5), (x - h * 0.18, y - h * 0.82), (x + h * 0.2, y - h * 0.82),
             (x + h * 0.28, y - h * 0.5), (x + h * 0.22, y)], c)
    p.circulo(x - h * 0.02, y - h * 0.9, h * 0.1, c)
    for ex in (x - h * 0.05, x + h * 0.02):
        p.circulo(ex, y - h * 0.91, h * 0.02, cor("ff4a2a"), largura=1.2)
    # o braço direito enorme
    p.suave([(x + h * 0.18, y - h * 0.78), (x + h * 0.5, y - h * 0.7), (x + h * 0.62, y - h * 0.35),
             (x + h * 0.58, y - h * 0.08), (x + h * 0.36, y - h * 0.12), (x + h * 0.3, y - h * 0.5)], escurecer(c, 0.1))
    p.elipse(x + h * 0.5, y - h * 0.08, h * 0.14, h * 0.1, escurecer(c, 0.2))
    _braco(p, (x - h * 0.22, y - h * 0.72), (x - h * 0.34, y - h * 0.42), h * 0.05, c, c)
    chama(p, x - h * 0.02, y - h * 0.98, h * 0.18, LARANJA)


def pastor(p, x, y, h):
    p.poli([(x - h * 0.12, y - h * 0.82), (x + h * 0.12, y - h * 0.82), (x + h * 0.24, y), (x - h * 0.24, y)], PRETO)
    p.ret(x - h * 0.05, y - h * 0.82, h * 0.1, h * 0.05, BRANCO, largura=1.6)
    p.circulo(x, y - h * 0.9, h * 0.08, cor("d8cfc0"))
    for ex in (x - h * 0.03, x + h * 0.03):
        p.circulo(ex, y - h * 0.91, h * 0.02, PRETO, contorno=False)
        chama(p, ex, y - h * 0.9, h * 0.06, LARANJA)
    for lado in (-1, 1):
        _braco(p, (x + lado * h * 0.1, y - h * 0.78), (x + lado * h * 0.32, y - h * 0.98), h * 0.035, PRETO, cor("d8cfc0"))
    p.ret(x - h * 0.42, y - h * 1.06, h * 0.84, h * 0.02, cor("8a6a3a"), largura=1.4)


def lekroso(p, x, y, h, c=cor("7a8a6a")):
    pessoa(p, x, y, h, cor("5a5048"), cor("4a4038"), pele=c, cabelo=cor("3a3530"), cabelo_tipo="ralo",
           maos=("frente", "frente"), boca="dentes", olhos=cor("f0e0a0"))


def sombra(p, x, y, h):
    p.suave([(x - h * 0.18, y), (x - h * 0.2, y - h * 0.6), (x - h * 0.1, y - h * 0.88), (x + h * 0.1, y - h * 0.88),
             (x + h * 0.2, y - h * 0.6), (x + h * 0.18, y)], cor("16141c"))
    for ex in (x - h * 0.05, x + h * 0.05):
        p.circulo(ex, y - h * 0.78, h * 0.022, BRANCO, contorno=False)


def gargula(p, x, y, s=1.0):
    c = cor("6a6a72")
    for lado in (-1, 1):
        p.poli([(x, y - 20 * s), (x + lado * 90 * s, y - 70 * s), (x + lado * 70 * s, y - 30 * s),
                (x + lado * 100 * s, y - 10 * s), (x + lado * 40 * s, y)], escurecer(c, 0.15))
    p.elipse(x, y, 26 * s, 34 * s, c)
    p.circulo(x, y - 40 * s, 16 * s, c)
    for lado in (-1, 1):
        p.poli([(x + lado * 8 * s, y - 52 * s), (x + lado * 18 * s, y - 70 * s), (x + lado * 16 * s, y - 48 * s)], c, largura=1.6)
        p.circulo(x + lado * 6 * s, y - 42 * s, 3 * s, cor("ff5a2a"), contorno=False)
