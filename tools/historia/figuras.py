# -*- coding: utf-8 -*-
"""Personagens, lugares e objetos do livro de história, desenhados com a
pena (`lapis.py`). Coordenadas da página (600x800, y pra baixo);
personagem = (x do meio, y dos pés, altura).

Refeito em 2026-12-10: o traço era de criança (cabeça redonda, olho de
bolinha, sorriso). Agora a gente tem proporção de adulto (cabeça de ~1/8 da
altura, ombro largo, braço comprido com cotovelo), o rosto fica na sombra
(órbita escura, nada de sorriso) e o mundo é de gravura lovecraftiana: casas
tortas com janela apagada, céu de nuvem pesada, tentáculos e o olho antigo
por trás das nuvens."""

import math

from lapis import W, H, cor, clarear, escurecer

M = 26                       # a margem de papel em volta do desenho
PELE = cor("c9a88a")
PELE_SOMBRA = cor("8a6a54")
CABELO_MAYCOW = cor("1a1310")
CAMISA_MAYCOW = cor("3a4232")
JEANS = cor("2c3444")
SAPATO = cor("161210")
BRANCO = cor("d8d2c4")
PRETO = cor("120e0d")
VERMELHO = cor("a01412")
SANGUE = cor("6e0a0c")
ROXO = cor("5a3a7a")
AMARELO = cor("e0b040")
LARANJA = cor("e06a1a")
BRASA = cor("ff8a2a")


# ======================================================================
# LUGARES
# ======================================================================
def ceu(p, c_topo, c_base, ate=520, faixas=5):
    """Céu em faixas de aguada, do topo à linha do horizonte."""
    alt = (ate - M) / faixas
    for i in range(faixas):
        k = i / max(1, faixas - 1)
        c = tuple(a + (b - a) * k for a, b in zip(c_topo, c_base))
        y = M + i * alt
        p.so_cor(lambda ctx, y=y: ctx.rectangle(M, y - 1, W - 2 * M, alt + 2), c, angulo=0.1)


def nuvens(p, y, n=5, c=cor("2a2630"), espessura=60):
    """Nuvem pesada, em rolos que se sobrepõem, com a barriga em sombra."""
    for i in range(n):
        x = M + (i + 0.5) * (W - 2 * M) / n + p.rng.uniform(-30, 30)
        yy = y + p.rng.uniform(-20, 20)
        rx = p.rng.uniform(110, 160)
        p.elipse(x, yy, rx, espessura * p.rng.uniform(0.6, 1.0), c, largura=1.6)
        p.treva(lambda ctx, x=x, yy=yy, rx=rx: (ctx.save(), ctx.translate(x, yy + espessura * 0.3),
                                                 ctx.scale(rx * 0.9, espessura * 0.35), ctx.arc(0, 0, 1, 0, 6.29),
                                                 ctx.restore()), 0.5)


def moldura(p):
    """O contorno da ilustração (a página tem margem de papel)."""
    p.linha([(M, M), (W - M, M), (W - M, H - M), (M, H - M), (M, M)], 3.4, tremer=False)
    p.linha([(M + 6, M + 6), (W - M - 6, M + 6), (W - M - 6, H - M - 6), (M + 6, H - M - 6), (M + 6, M + 6)],
            1.2, tremer=False)


def chao(p, y, c, ate=None):
    p.forma(lambda ctx: ctx.rectangle(M, y, W - 2 * M, (ate or H - M) - y), c, contorno=False)
    p.linha([(M, y), (W * 0.3, y + 4), (W * 0.65, y - 3), (W - M, y + 2)], 2.6)
    # a sombra que sobe do pé da página
    p.treva(lambda ctx: ctx.rectangle(M, y + (((ate or H - M) - y) * 0.45), W - 2 * M, ((ate or H - M) - y) * 0.55), 0.45)


def estrelas(p, n=6, topo=M + 20, base=330):
    for i in range(n):
        x = p.rng.uniform(M + 20, W - M - 20)
        y = p.rng.uniform(topo, base)
        p.circulo(x, y, p.rng.uniform(1.0, 1.8), cor("d8d0b8"), contorno=False)


def lua(p, x, y, r, c=cor("d8d0b0")):
    p.circulo(x, y, r * 1.6, escurecer(c, 0.55), contorno=False, alfa=0.35)
    p.circulo(x, y, r, c, largura=1.8)
    p.treva(lambda ctx: (ctx.arc(x + r * 0.35, y + r * 0.1, r * 0.85, 0, 6.29)), 0.35)


def olho_antigo(p, x, y, r, c=cor("8a7a50")):
    """O olho por trás das nuvens: amêndoa enorme, pupila de fenda, veias."""
    def amendoa(ctx, k=1.0):
        ctx.move_to(x - r * 1.6 * k, y)
        ctx.curve_to(x - r * 0.6 * k, y - r * 0.95 * k, x + r * 0.6 * k, y - r * 0.95 * k, x + r * 1.6 * k, y)
        ctx.curve_to(x + r * 0.6 * k, y + r * 0.95 * k, x - r * 0.6 * k, y + r * 0.95 * k, x - r * 1.6 * k, y)
        ctx.close_path()
    p.forma(lambda ctx: amendoa(ctx, 1.12), cor("1a1418"), largura=2.4)
    p.forma(amendoa, c, largura=2.0)
    p.circulo(x, y, r * 0.62, cor("a8541a"), largura=1.6)
    p.forma(lambda ctx: (ctx.move_to(x, y - r * 0.6), ctx.curve_to(x + r * 0.16, y - r * 0.2, x + r * 0.16, y + r * 0.2, x, y + r * 0.6),
                         ctx.curve_to(x - r * 0.16, y + r * 0.2, x - r * 0.16, y - r * 0.2, x, y - r * 0.6), ctx.close_path()),
            PRETO, largura=1.4)
    for k in range(9):
        a = p.rng.uniform(0, 2 * math.pi)
        r0 = r * 0.7
        pts = [(x + math.cos(a) * r0, y + math.sin(a) * r0 * 0.55)]
        for j in range(3):
            a += p.rng.uniform(-0.3, 0.3)
            r0 += r * 0.25
            pts.append((x + math.cos(a) * r0, y + math.sin(a) * r0 * 0.55))
        p.linha(pts, 0.9)


def tentaculo(p, base, ponta, larg=26, curva=0.5, c=cor("3a2c34"), ventosas=True):
    """Um tentáculo afinando da base à ponta, com uma curva em S."""
    bx, by = base
    tx, ty = ponta
    dx, dy = tx - bx, ty - by
    comp = math.hypot(dx, dy) or 1.0
    nx, ny = -dy / comp, dx / comp
    pts_c = []
    n = 18
    for i in range(n + 1):
        t = i / n
        onda = math.sin(t * math.pi * 1.6) * curva * comp * 0.25
        pts_c.append((bx + dx * t + nx * onda, by + dy * t + ny * onda, larg * (1 - t) ** 0.9 + 1.2))
    esq = [(px + nx * w / 2, py + ny * w / 2) for px, py, w in pts_c]
    dir_ = [(px - nx * w / 2, py - ny * w / 2) for px, py, w in pts_c]
    contorno = esq + list(reversed(dir_))

    def cam(ctx):
        ctx.move_to(*contorno[0])
        for q in contorno[1:]:
            ctx.line_to(*q)
        ctx.close_path()
    p.forma(cam, c, largura=2.0)
    p.treva(lambda ctx: (ctx.move_to(*dir_[0]), [ctx.line_to(*q) for q in dir_[1:]],
                         [ctx.line_to(px, py) for px, py, _w in reversed(pts_c)], ctx.close_path()), 0.5)
    if ventosas:
        for i in range(2, n - 3, 2):
            px, py, w = pts_c[i]
            p.circulo(px - nx * w * 0.22, py - ny * w * 0.22, max(1.5, w * 0.16), clarear(c, 0.25), largura=0.9)


def casa(p, x, y, w, h, c, telhado=cor("2a1c18"), janelas=True, acesa=False):
    torto = p.rng.uniform(-7, 7)
    p.poli([(x, y), (x + torto * 0.3, y - h), (x + w + torto * 0.3, y - h), (x + w, y)], c, largura=2.2)
    p.poli([(x - 8 + torto * 0.3, y - h), (x + w / 2 + torto, y - h - h * 0.55), (x + w + 8 + torto * 0.3, y - h)],
           telhado, largura=2.2)
    if janelas:
        jw = w * 0.2
        for i, jx in enumerate((x + w * 0.16, x + w * 0.62)):
            luz = cor("c89a40") if (acesa and i == 0) else cor("0e0c10")
            p.ret(jx, y - h * 0.74, jw, jw * 1.4, luz, largura=1.4)
            p.linha([(jx + jw / 2, y - h * 0.74), (jx + jw / 2, y - h * 0.74 + jw * 1.4)], 1.0)
        p.ret(x + w * 0.4, y - h * 0.36, w * 0.2, h * 0.36, PRETO, largura=1.6)
    # a fachada se perde no escuro do lado direito
    p.treva(lambda ctx: ctx.rectangle(x + w * 0.55, y - h, w * 0.45, h), 0.4)


def poste(p, x, y, h=170):
    p.ret(x - 3, y - h, 6, h, cor("1e1c20"), largura=1.6)
    p.curva(lambda ctx: (ctx.move_to(x, y - h), ctx.curve_to(x, y - h - 28, x + 30, y - h - 28, x + 34, y - h - 8)), 2.2)
    p.elipse(x + 34, y - h - 2, 7, 5, cor("c8a050"), largura=1.4)
    p.poli([(x + 34, y - h + 4), (x - 4, y), (x + 72, y)], cor("8a7040"), contorno=False, alfa=0.25)


def cidade_noite(p, horizonte=560, chuva=False, ceu_c=(cor("14121a"), cor("3a3238")), olho=False):
    ceu(p, ceu_c[0], ceu_c[1], ate=horizonte)
    lua(p, 470, 130, 34)
    if olho:
        olho_antigo(p, 250, 190, 70)
    nuvens(p, 110, 4, espessura=50)
    nuvens(p, 260, 3, c=cor("1e1a22"), espessura=40)
    xs = [M, 120, 220, 320, 420, 500]
    cores_casa = [cor("4a4038"), cor("3a3c40"), cor("4a4234"), cor("3e3640"), cor("44443a"), cor("383a44")]
    for i, x in enumerate(xs):
        w = 96 if i < 5 else W - M - x
        h = p.rng.uniform(150, 230)
        casa(p, x, horizonte, w, h, cores_casa[i], acesa=(i == 2))
    chao(p, horizonte, cor("26242a"))
    if chuva:
        for i in range(70):
            x = p.rng.uniform(M + 10, W - M - 10)
            y = p.rng.uniform(M + 10, H - M - 40)
            p.linha([(x, y), (x - 5, y + 26)], 0.9, tremer=False)


def igreja(p, x, y, s=1.0, c=cor("6a6050"), escura=False):
    w, h = 220 * s, 220 * s
    if escura:
        c = escurecer(c, 0.45)
    p.ret(x - w / 2, y - h, w, h, c)
    p.poli([(x - w / 2 - 10 * s, y - h), (x, y - h - 90 * s), (x + w / 2 + 10 * s, y - h)], cor("221614"))
    tw = 62 * s
    p.ret(x - tw / 2, y - h - 190 * s, tw, 190 * s, clarear(c, 0.05))
    p.poli([(x - tw / 2 - 6 * s, y - h - 190 * s), (x, y - h - 320 * s), (x + tw / 2 + 6 * s, y - h - 190 * s)], cor("221614"))
    p.ret(x - 3 * s, y - h - 360 * s, 6 * s, 44 * s, PRETO, largura=1.6)
    p.ret(x - 15 * s, y - h - 348 * s, 30 * s, 5 * s, PRETO, largura=1.6)
    p.circulo(x, y - h - 120 * s, 18 * s, cor("6a1414") if escura else cor("4a2030"), largura=1.8)
    for k in range(6):
        a = k * math.pi / 3
        p.linha([(x, y - h - 120 * s), (x + math.cos(a) * 18 * s, y - h - 120 * s + math.sin(a) * 18 * s)], 0.9)

    def porta(ctx):
        ctx.move_to(x - 28 * s, y)
        ctx.line_to(x - 28 * s, y - 70 * s)
        ctx.line_to(x, y - 110 * s)
        ctx.line_to(x + 28 * s, y - 70 * s)
        ctx.line_to(x + 28 * s, y)
        ctx.close_path()
    p.forma(porta, PRETO)
    for jx in (x - w * 0.38, x + w * 0.28):
        def jan(ctx, jx=jx):
            ctx.move_to(jx, y - h * 0.3)
            ctx.line_to(jx, y - h * 0.66)
            ctx.line_to(jx + 10 * s, y - h * 0.78)
            ctx.line_to(jx + 20 * s, y - h * 0.66)
            ctx.line_to(jx + 20 * s, y - h * 0.3)
            ctx.close_path()
        p.forma(jan, cor("140c10") if not escura else cor("5a0e0e"), largura=1.8)
    p.treva(lambda ctx: ctx.rectangle(x + w * 0.1, y - h - 190 * s, w * 0.4, h + 190 * s), 0.45)


def escola(p, x, y, s=1.0, c=cor("5a5040"), escura=False):
    w, h = 400 * s, 220 * s
    if escura:
        c = cor("2a1c1c")
    p.ret(x - w / 2, y - h, w, h, c)
    p.ret(x - 70 * s, y - h - 70 * s, 140 * s, 70 * s, clarear(c, 0.05))
    p.circulo(x, y - h - 34 * s, 22 * s, cor("8a8070"), largura=1.8)
    p.linha([(x, y - h - 34 * s), (x, y - h - 50 * s)], 1.4)
    p.linha([(x, y - h - 34 * s), (x + 10 * s, y - h - 24 * s)], 1.4)
    luz = cor("100e12") if not escura else cor("7a1810")
    for i in range(6):
        jx = x - w / 2 + 22 * s + i * 64 * s
        if abs(jx + 20 * s - x) < 40 * s:
            continue
        for jy in (y - h * 0.82, y - h * 0.45):
            p.ret(jx, jy, 40 * s, 40 * s, luz, largura=1.4)
            p.linha([(jx + 20 * s, jy), (jx + 20 * s, jy + 40 * s)], 0.9)
    p.ret(x - 34 * s, y - 84 * s, 68 * s, 84 * s, PRETO)
    p.treva(lambda ctx: ctx.rectangle(x + w * 0.05, y - h, w * 0.45, h), 0.4)


def hospital(p, x, y, s=1.0, escuro=False):
    c = cor("7a7870") if not escuro else cor("2e3234")
    w, h = 360 * s, 260 * s
    p.ret(x - w / 2, y - h, w, h, c)
    p.ret(x - 8 * s, y - h - 60 * s, 16 * s, 44 * s, VERMELHO, largura=1.4)
    p.ret(x - 22 * s, y - h - 46 * s, 44 * s, 16 * s, VERMELHO, largura=1.4)
    for fila in range(3):
        for i in range(5):
            jx = x - w / 2 + 24 * s + i * 68 * s
            luz = cor("0e1012") if (fila + i) % 4 else cor("6a7a70")
            p.ret(jx, y - h + 24 * s + fila * 70 * s, 42 * s, 40 * s, luz, largura=1.4)
    p.ret(x - 40 * s, y - 70 * s, 80 * s, 70 * s, PRETO)
    p.treva(lambda ctx: ctx.rectangle(x, y - h, w / 2, h), 0.4)


def arvore_morta(p, x, y, h=260):
    """Tronco seco com galhos em garra."""
    p.poli([(x - 12, y), (x - 5, y - h * 0.6), (x + 5, y - h * 0.6), (x + 12, y)], cor("1e1814"), largura=1.6)

    def galho(x0, y0, ang, comp, larg, nivel):
        x1 = x0 + math.cos(ang) * comp
        y1 = y0 + math.sin(ang) * comp
        p.linha([(x0, y0), ((x0 + x1) / 2 + p.rng.uniform(-6, 6), (y0 + y1) / 2), (x1, y1)], larg)
        if nivel > 0:
            for d in (-0.5, 0.45):
                galho(x1, y1, ang + d + p.rng.uniform(-0.2, 0.2), comp * 0.62, larg * 0.65, nivel - 1)
    for a in (-1.9, -1.4, -1.1):
        galho(x, y - h * 0.58, a, h * 0.3, 3.2, 3)


def pinheiro(p, x, y, h=220, c=cor("141a16")):
    p.ret(x - 5, y - h * 0.2, 10, h * 0.2, cor("1a1410"), largura=1.4)
    for k in range(4):
        base = y - h * 0.12 - k * h * 0.2
        larg = h * (0.3 - k * 0.06)
        p.poli([(x - larg, base), (x - larg * 0.2, base - h * 0.12), (x, base - h * 0.36), (x + larg * 0.25, base - h * 0.14),
                (x + larg, base)], c, largura=1.6)


def lapide(p, x, y, s=1.0, c=cor("5a5a56"), inclina=0.0):
    def cam(ctx):
        ctx.save()
        ctx.translate(x, y)
        ctx.rotate(inclina)
        ctx.move_to(-24 * s, 0)
        ctx.line_to(-24 * s, -56 * s)
        ctx.arc(0, -56 * s, 24 * s, math.pi, 2 * math.pi)
        ctx.line_to(24 * s, 0)
        ctx.close_path()
        ctx.restore()
    p.forma(cam, c, largura=2.0)
    p.treva(lambda ctx: (ctx.save(), ctx.translate(x, y), ctx.rotate(inclina), ctx.rectangle(4 * s, -80 * s, 20 * s, 80 * s),
                         ctx.restore()), 0.5)


def nevoa(p, y, c=cor("8a8a90"), n=4):
    for i in range(n):
        x = M + 40 + i * (W - 2 * M - 80) / max(1, n - 1)
        p.elipse(x, y + p.rng.uniform(-14, 14), 140, 22, c, contorno=False, alfa=0.45)


def lava(p, y, ate=None):
    p.forma(lambda ctx: ctx.rectangle(M, y, W - 2 * M, (ate or H - M) - y), cor("8a2a0e"), contorno=False)
    for i in range(10):
        x = p.rng.uniform(M + 20, W - M - 40)
        yy = p.rng.uniform(y + 10, (ate or H - M) - 20)
        p.elipse(x, yy, p.rng.uniform(18, 46), p.rng.uniform(3, 6), BRASA, contorno=False)
    p.linha([(M, y), (W * 0.4, y + 6), (W - M, y - 2)], 2.0)


def ceu_inferno(p, ate=480):
    ceu(p, cor("0e0606"), cor("6a1a0e"), ate=ate)
    nuvens(p, 140, 4, c=cor("1e0e0c"), espessura=55)


def montanhas(p, y, c=cor("1a0e0e"), alturas=(160, 230, 140, 260, 180)):
    n = len(alturas)
    pts = [(M, y)]
    for i, a in enumerate(alturas):
        x = M + (i + 0.5) * (W - 2 * M) / n
        pts.append((x - 30, y - a * 0.6))
        pts.append((x - 6, y - a * 0.92))
        pts.append((x, y - a))
        pts.append((x + 30, y - a * 0.55))
    pts.append((W - M, y))
    p.poli(pts, c, largura=2.0)


def espinho(p, x, y, h, c=cor("140a0a")):
    p.poli([(x - h * 0.1, y), (x - h * 0.05, y - h * 0.5), (x - h * 0.01, y - h), (x + h * 0.04, y - h * 0.55), (x + h * 0.11, y)],
           c, largura=1.8)


def catedral_negra(p, x, y, s=1.0):
    c = cor("16121a")
    p.ret(x - 110 * s, y - 220 * s, 220 * s, 220 * s, c)
    for dx in (-110, 70):
        p.ret(x + dx * s, y - 360 * s, 40 * s, 360 * s, escurecer(c, 0.1))
        p.poli([(x + dx * s - 4 * s, y - 360 * s), (x + dx * s + 20 * s, y - 470 * s), (x + dx * s + 44 * s, y - 360 * s)], c)
    p.circulo(x, y - 150 * s, 36 * s, cor("6a1010"), largura=2.0)
    for k in range(8):
        a = k * math.pi / 4
        p.linha([(x, y - 150 * s), (x + math.cos(a) * 36 * s, y - 150 * s + math.sin(a) * 36 * s)], 1.0)


def portal(p, x, y, r, c=ROXO, selado=False):
    for k in range(5):
        rr = r * (1 - k * 0.18)
        p.elipse(x, y, rr * 0.7, rr, clarear(c, k * 0.12), largura=1.8 if k == 0 else 1.2, contorno=(k < 2))
    for k in range(5):
        a0 = k * 1.26
        p.curva(lambda ctx, a0=a0: (ctx.move_to(x + math.cos(a0) * r * 0.6, y + math.sin(a0) * r * 0.85),
                                     ctx.curve_to(x, y - r * 0.2, x + r * 0.1, y + r * 0.1, x, y)), 1.2)


def arena(p, y=560, ceu_c=(cor("120610"), cor("5a1a10"))):
    ceu(p, ceu_c[0], ceu_c[1], ate=y)
    # o redemoinho no céu, como uma garganta
    for k in range(7):
        rx = 230 - k * 28
        p.elipse(W / 2, y - 250 + k * 26, rx, 30 - k * 2, clarear(cor("2a1424"), k * 0.05), largura=1.4)
    for k in range(4):
        a = -math.pi * 0.85 + k * 0.5
        tentaculo(p, (W / 2 + math.cos(a) * 60, y - 230), (W / 2 + math.cos(a) * 240, y - 120 + k * 20), 22, 0.6)
    p.forma(lambda ctx: ctx.rectangle(M, y - 70, W - 2 * M, 70), cor("2e2620"), contorno=True, largura=2.0)
    for i in range(8):
        x = M + 10 + i * 70
        p.ret(x, y - 70, 30, 40, PRETO, largura=1.4)
    chao(p, y, cor("3a2e24"))


def oficina(p):
    ceu(p, cor("141210"), cor("2a2622"), ate=560, faixas=3)
    p.ret(M, 140, W - 2 * M, 30, cor("1e1a16"), largura=1.6)
    for i in range(6):
        x = 70 + i * 80
        p.linha([(x, 170), (x, 210)], 1.4)
        p.ret(x - 8, 210, 16, 26, cor("4a4840"), largura=1.4)
    p.ret(M + 20, 380, 220, 120, cor("2e2218"))
    chao(p, 560, cor("201e1c"))
    p.elipse(170, 180, 60, 40, cor("8a7040"), contorno=False, alfa=0.3)   # a única lâmpada


# ======================================================================
# OBJETOS
# ======================================================================
def amuleto(p, x, y, r=26, aura=None, quebrado=False):
    if aura is not None:
        for k in range(3):
            p.circulo(x, y, r * (2.4 - k * 0.45), aura, contorno=False, alfa=0.25 + k * 0.12)
    p.linha([(x - r * 0.9, y - r * 2.2), (x, y - r), (x + r * 0.9, y - r * 2.2)], 1.2)
    pts = []
    for k in range(12):
        a = k * math.pi / 6
        rr = r if k % 2 == 0 else r * 0.72
        pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
    p.poli(pts, cor("7a6030"), largura=1.8)
    p.circulo(x, y, r * 0.42, cor("6a0e18") if aura is None else aura, largura=1.4)
    if quebrado:
        p.linha([(x - r, y - r * 0.4), (x - r * 0.2, y), (x + r * 0.1, y - r * 0.3), (x + r, y + r * 0.5)], 2.2)


def red_valve(p, x, y, r=60):
    p.ret(x - r * 2.4, y - 12, r * 4.8, 24, cor("2a2826"), largura=2.0)
    p.ret(x - 12, y, 24, r * 2.2, cor("2a2826"), largura=2.0)
    p.circulo(x, y, r, VERMELHO, largura=2.4)
    p.circulo(x, y, r * 0.72, cor("1a0808"), contorno=True, largura=1.6)
    for k in range(5):
        a = k * 2 * math.pi / 5 - math.pi / 2
        p.poli([(x + math.cos(a - 0.2) * r * 0.2, y + math.sin(a - 0.2) * r * 0.2),
                (x + math.cos(a - 0.12) * r * 0.85, y + math.sin(a - 0.12) * r * 0.85),
                (x + math.cos(a + 0.12) * r * 0.85, y + math.sin(a + 0.12) * r * 0.85),
                (x + math.cos(a + 0.2) * r * 0.2, y + math.sin(a + 0.2) * r * 0.2)], VERMELHO, largura=1.6)
    p.circulo(x, y, r * 0.22, escurecer(VERMELHO, 0.4), largura=1.6)


def cogblade(p, x, y, r=50, ang=0.0, c=cor("8a8c90")):
    def lamina(ctx):
        ctx.save()
        ctx.translate(x, y)
        ctx.rotate(ang)
        ctx.arc(0, 0, r, -2.4, 0.9)
        ctx.arc_negative(r * 0.25, -r * 0.1, r * 0.72, 0.9, -2.4)
        ctx.restore()
        ctx.close_path()
    p.forma(lamina, c, largura=2.0)
    for k in range(7):
        a = ang - 2.3 + k * 0.5
        p.poli([(x + math.cos(a - 0.08) * r, y + math.sin(a - 0.08) * r),
                (x + math.cos(a) * r * 1.18, y + math.sin(a) * r * 1.18),
                (x + math.cos(a + 0.08) * r, y + math.sin(a + 0.08) * r)], cor("5a5c60"), largura=1.0)
    p.circulo(x, y, r * 0.2, cor("3a2a1a"), largura=1.6)


def chama(p, x, y, h, c=LARANJA):
    def fogo(ctx, k):
        w = h * (0.4 - k * 0.11)
        hh = h * (1 - k * 0.25)
        ctx.move_to(x, y)
        ctx.curve_to(x - w * 1.2, y - hh * 0.2, x - w * 0.5, y - hh * 0.6, x - w * 0.15, y - hh)
        ctx.curve_to(x + w * 0.05, y - hh * 0.7, x + w * 0.7, y - hh * 0.8, x + w * 0.45, y - hh * 0.45)
        ctx.curve_to(x + w * 1.2, y - hh * 0.25, x + w * 0.6, y, x, y)
        ctx.close_path()
    for k in range(3):
        p.forma(lambda ctx, k=k: fogo(ctx, k), clarear(c, k * 0.3), largura=1.8 if k == 0 else 1.2, contorno=(k == 0))


def pulpito(p, x, y, chama_c=None):
    p.poli([(x - 40, y), (x - 30, y - 90), (x + 30, y - 90), (x + 40, y)], cor("2a1e16"))
    p.ret(x - 50, y - 104, 100, 16, cor("3a2a1e"))
    if chama_c is not None:
        chama(p, x, y - 104, 90, chama_c)


def telefone(p, x, y, s=1.0):
    p.ret_redondo(x - 50 * s, y - 40 * s, 100 * s, 40 * s, 6 * s, cor("161414"))
    p.suave([(x - 60 * s, y - 50 * s), (x - 40 * s, y - 68 * s), (x + 40 * s, y - 68 * s), (x + 60 * s, y - 50 * s),
             (x + 40 * s, y - 44 * s), (x - 40 * s, y - 44 * s)], cor("1e1c1c"))
    p.circulo(x, y - 20 * s, 12 * s, cor("6a6660"), largura=1.4)


def livro_aberto(p, x, y, w=160, h=60):
    p.poli([(x - w, y), (x, y - h * 0.3), (x + w, y), (x + w, y - h), (x, y - h * 1.3), (x - w, y - h)], cor("b8a888"))
    p.linha([(x, y - h * 0.3), (x, y - h * 1.3)], 1.4)
    for k in range(5):
        p.linha([(x - w + 14, y - h + 10 + k * 9), (x - 12, y - h * 1.22 + 10 + k * 9)], 0.8)
        p.linha([(x + 12, y - h * 1.22 + 10 + k * 9), (x + w - 14, y - h + 10 + k * 9)], 0.8)


def vela(p, x, y, h=50):
    p.ret(x - 6, y - h, 12, h, cor("b0a080"), largura=1.4)
    chama(p, x, y - h, 26, AMARELO)
    p.circulo(x, y - h - 10, 70, cor("c09040"), contorno=False, alfa=0.18)


def maca(p, x, y, w=260):
    p.ret(x - w / 2, y - 70, w, 18, cor("6a6e70"))
    p.ret(x - w / 2, y - 84, w, 14, cor("a8a69e"), largura=1.6)
    for dx in (-w / 2 + 16, w / 2 - 22):
        p.ret(x + dx, y - 52, 6, 46, cor("3a3e40"), largura=1.4)
        p.circulo(x + dx + 3, y - 4, 7, PRETO, largura=1.4)


def pentagrama(p, x, y, r, c=SANGUE, achatado=0.42):
    p.elipse(x, y, r, r * achatado, c, largura=2.0, alfa=0.6)
    pts = []
    for k in range(5):
        a = -math.pi / 2 + k * 4 * math.pi / 5
        pts.append((x + math.cos(a) * r * 0.92, y + math.sin(a) * r * 0.92 * achatado))
    p.linha(pts + [pts[0]], 2.0)


def raio(p, x, y, h, c=cor("d8d0b0")):
    pts = [(x, y), (x + h * 0.12, y + h * 0.35), (x - h * 0.02, y + h * 0.4), (x + h * 0.1, y + h),
           (x - h * 0.14, y + h * 0.48), (x, y + h * 0.44), (x - h * 0.1, y)]
    p.poli(pts, c, largura=1.8)


def gotas(p, x, y, n=6, c=SANGUE, espalha=40):
    for i in range(n):
        gx = x + p.rng.uniform(-espalha, espalha)
        gy = y + p.rng.uniform(-espalha * 0.5, espalha * 0.5)
        r = p.rng.uniform(3, 7)

        def g(ctx, gx=gx, gy=gy, r=r):
            ctx.move_to(gx, gy - r * 2)
            ctx.curve_to(gx + r, gy - r * 0.6, gx + r, gy + r, gx, gy + r)
            ctx.curve_to(gx - r, gy + r, gx - r, gy - r * 0.6, gx, gy - r * 2)
            ctx.close_path()
        p.forma(g, c, largura=1.2)


def poca(p, x, y, rx, ry, c=SANGUE):
    pts = []
    for k in range(14):
        a = k * 2 * math.pi / 14
        f = p.rng.uniform(0.7, 1.15)
        pts.append((x + math.cos(a) * rx * f, y + math.sin(a) * ry * f))
    p.suave(pts, c, largura=1.4)


# ======================================================================
# GENTE
# ======================================================================
def _faixa(a, b, wa, wb):
    """Quadrilátero de a até b, largo wa em a e wb em b."""
    ang = math.atan2(b[1] - a[1], b[0] - a[0]) + math.pi / 2
    ca, sa = math.cos(ang), math.sin(ang)

    def cam(ctx):
        ctx.move_to(a[0] + ca * wa / 2, a[1] + sa * wa / 2)
        ctx.line_to(b[0] + ca * wb / 2, b[1] + sa * wb / 2)
        ctx.line_to(b[0] - ca * wb / 2, b[1] - sa * wb / 2)
        ctx.line_to(a[0] - ca * wa / 2, a[1] - sa * wa / 2)
        ctx.close_path()
    return cam


def _cabeca(p, x, y, r, pele, cabelo, olhos=PRETO, boca="reta", cabelo_tipo="curto", oculos=False, olho_brilho=None):
    """Cabeça de adulto: oval com queixo, rosto meio na sombra, órbitas
    fundas. Sem sorriso: `boca` só vale "grito" (a boca aberta escura) ou
    uma linha seca."""
    if cabelo_tipo == "longo":
        p.suave([(x - r * 1.0, y - r * 0.4), (x - r * 1.15, y + r * 2.6), (x - r * 0.2, y + r * 2.2), (x + r * 0.3, y + r * 2.4),
                 (x + r * 1.15, y + r * 2.6), (x + r * 1.0, y - r * 0.4), (x, y - r * 1.15)], cabelo, largura=1.6)
    face = [(x - r * 0.82, y - r * 0.2), (x - r * 0.78, y + r * 0.45), (x - r * 0.4, y + r * 1.0), (x, y + r * 1.15),
            (x + r * 0.4, y + r * 1.0), (x + r * 0.78, y + r * 0.45), (x + r * 0.82, y - r * 0.2), (x + r * 0.5, y - r * 0.95),
            (x - r * 0.5, y - r * 0.95)]
    p.suave(face, pele, largura=1.9)
    # metade do rosto na sombra
    p.treva(lambda ctx: (ctx.move_to(x + r * 0.05, y - r), ctx.line_to(x + r * 0.9, y - r), ctx.line_to(x + r * 0.9, y + r * 1.2),
                         ctx.line_to(x + r * 0.05, y + r * 1.2), ctx.close_path()), 0.55)
    if cabelo_tipo in ("curto", "longo"):
        def cab(ctx):
            ctx.move_to(x - r * 0.88, y + r * 0.05)
            ctx.curve_to(x - r * 1.0, y - r * 1.2, x + r * 1.0, y - r * 1.35, x + r * 0.9, y + r * 0.05)
            ctx.curve_to(x + r * 0.6, y - r * 0.55, x - r * 0.1, y - r * 0.75, x - r * 0.88, y + r * 0.05)
            ctx.close_path()
        p.forma(cab, cabelo, largura=1.6)
    elif cabelo_tipo == "coque":
        p.circulo(x, y - r * 1.15, r * 0.4, cabelo, largura=1.6)

        def cab(ctx):
            ctx.move_to(x - r * 0.86, y)
            ctx.curve_to(x - r * 0.9, y - r * 1.2, x + r * 0.9, y - r * 1.2, x + r * 0.86, y)
            ctx.curve_to(x + r * 0.5, y - r * 0.6, x - r * 0.5, y - r * 0.6, x - r * 0.86, y)
            ctx.close_path()
        p.forma(cab, cabelo, largura=1.6)
    elif cabelo_tipo == "ralo":
        for k in range(6):
            a = math.pi * (1.1 + k * 0.15)
            p.linha([(x + math.cos(a) * r * 0.85, y + math.sin(a) * r * 0.9),
                     (x + math.cos(a) * r * 1.1, y + math.sin(a) * r * 0.3 + r * 1.2)], 0.9)
    # órbitas fundas (o olho em si quase não se vê)
    ey = y + r * 0.05
    for ex in (x - r * 0.36, x + r * 0.36):
        p.elipse(ex, ey, r * 0.24, r * 0.13, escurecer(pele, 0.75), contorno=False)
        if olho_brilho is not None:
            p.circulo(ex, ey, r * 0.08, olho_brilho, contorno=False)
        elif olhos != PRETO:
            p.circulo(ex, ey, r * 0.07, olhos, contorno=False)
    p.linha([(x - r * 0.6, ey - r * 0.2), (x - r * 0.15, ey - r * 0.14)], 1.1)    # sobrancelha
    p.linha([(x + r * 0.15, ey - r * 0.14), (x + r * 0.6, ey - r * 0.2)], 1.1)
    p.linha([(x, ey + r * 0.05), (x - r * 0.08, ey + r * 0.42), (x + r * 0.06, ey + r * 0.46)], 1.0)   # nariz
    if oculos:
        for ex in (x - r * 0.36, x + r * 0.36):
            p.elipse(ex, ey, r * 0.27, r * 0.2, cor("6a6a66"), largura=1.2, alfa=0.35)
        p.linha([(x - r * 0.1, ey), (x + r * 0.1, ey)], 1.0)
    if boca == "grito":
        p.elipse(x, y + r * 0.78, r * 0.16, r * 0.26, PRETO, largura=1.2)
    elif boca == "dentes":
        p.ret(x - r * 0.38, y + r * 0.62, r * 0.76, r * 0.3, PRETO, largura=1.2)
        for k in range(6):
            dx = x - r * 0.36 + k * r * 0.13
            p.poli([(dx, y + r * 0.62), (dx + r * 0.06, y + r * 0.82), (dx + r * 0.12, y + r * 0.62)], BRANCO, largura=0.7)
    else:
        p.linha([(x - r * 0.24, y + r * 0.74), (x + r * 0.22, y + r * 0.76)], 1.1)


def _braco(p, ombro, mao, larg, c_manga, pele=PELE, manga=0.92):
    """Braço comprido de adulto: dobra no cotovelo (pra fora), manga quase até
    o punho e a mão pequena e comprida."""
    ox, oy = ombro
    mx, my = mao
    dx, dy = mx - ox, my - oy
    comp = math.hypot(dx, dy) or 1.0
    # o cotovelo sai um pouco pro lado de fora
    fora = 1 if mx >= ox else -1
    cot = (ox + dx * 0.5 + fora * comp * 0.06, oy + dy * 0.5 + comp * 0.03)
    p.forma(_faixa(ombro, cot, larg, larg * 0.85), c_manga, largura=1.7)
    punho = (cot[0] + (mx - cot[0]) * manga, cot[1] + (my - cot[1]) * manga)
    p.forma(_faixa(cot, punho, larg * 0.85, larg * 0.7), c_manga, largura=1.7)
    p.forma(_faixa(punho, mao, larg * 0.55, larg * 0.45), pele, largura=1.4)
    p.elipse(mx, my, larg * 0.32, larg * 0.42, pele, largura=1.3)


def pessoa(p, x, y, h, camisa, calca, pele=PELE, cabelo=CABELO_MAYCOW, cabelo_tipo="curto", boca="reta",
           maos=("baixo", "baixo"), vestido=False, oculos=False, olhos=PRETO, olho_brilho=None,
           sapato=SAPATO, crianca=False, veias=False):
    """Uma pessoa de frente, em proporção de gente. `maos` = (esquerda da tela,
    direita da tela): "baixo", "cima", "frente" ou um ponto (x, y) da mão."""
    r = h * (0.085 if crianca else 0.062)
    cab_y = y - h + r * 1.05
    ombro_y = cab_y + r * 1.95
    quadril_y = y - h * (0.44 if crianca else 0.48)
    larg = h * (0.2 if crianca else 0.235)
    cintura = larg * 0.72
    # pernas (coxa, joelho, canela)
    if not vestido:
        for lado in (-1, 1):
            q = (x + lado * cintura * 0.26, quadril_y)
            j = (x + lado * cintura * 0.3, y - h * 0.24)
            t = (x + lado * cintura * 0.3, y - 6)
            p.forma(_faixa(q, j, cintura * 0.48, cintura * 0.34), calca, largura=1.8)
            p.forma(_faixa(j, t, cintura * 0.34, cintura * 0.26), calca, largura=1.8)
    else:
        for lado in (-1, 1):
            p.forma(_faixa((x + lado * larg * 0.18, y - h * 0.22), (x + lado * larg * 0.18, y - 6), larg * 0.16, larg * 0.12),
                    pele, largura=1.4)
    for lado in (-1, 1):
        p.elipse(x + lado * cintura * 0.32 + lado * 6, y - 4, larg * 0.2, 6, sapato, largura=1.6)
    # tronco: ombro largo afinando na cintura
    if vestido:
        p.poli([(x - larg * 0.5, ombro_y), (x + larg * 0.5, ombro_y), (x + larg * 0.36, quadril_y),
                (x + larg * 0.72, y - h * 0.2), (x - larg * 0.72, y - h * 0.2), (x - larg * 0.36, quadril_y)],
               camisa, largura=2.0)
    else:
        p.poli([(x - larg * 0.5, ombro_y + r * 0.2), (x - larg * 0.4, ombro_y - r * 0.15), (x + larg * 0.4, ombro_y - r * 0.15),
                (x + larg * 0.5, ombro_y + r * 0.2), (x + cintura * 0.5, quadril_y + 8), (x - cintura * 0.5, quadril_y + 8)],
               camisa, largura=2.0)
        p.linha([(x, ombro_y), (x + 2, quadril_y + 6)], 0.9)                       # a abertura da camisa
    # o lado de lá do corpo na sombra
    p.treva(lambda ctx: ctx.rectangle(x + larg * 0.05, ombro_y - r * 0.2, larg * 0.6, y - ombro_y), 0.45)
    # braços
    for lado, modo in zip((-1, 1), maos):
        ombro = (x + lado * larg * 0.44, ombro_y + r * 0.3)
        if modo == "baixo":
            mao = (x + lado * larg * 0.6, quadril_y + h * 0.06)
        elif modo == "cima":
            mao = (x + lado * larg * 0.9, ombro_y - h * 0.3)
        elif modo == "frente":
            mao = (x + lado * larg * 1.1, ombro_y + h * 0.16)
        else:
            mao = modo
        _braco(p, ombro, mao, larg * 0.24, camisa, pele)
    # pescoço e cabeça
    p.forma(_faixa((x, cab_y + r * 0.8), (x, ombro_y), r * 0.6, r * 0.75), pele, largura=1.4)
    _cabeca(p, x, cab_y, r, pele, cabelo, olhos, boca, cabelo_tipo, oculos, olho_brilho)
    if veias:
        for k in range(7):
            vx = x + p.rng.uniform(-larg * 0.4, larg * 0.4)
            vy = ombro_y + p.rng.uniform(0, h * 0.3)
            p.linha([(vx, vy), (vx + p.rng.uniform(-12, 12), vy + 14), (vx + p.rng.uniform(-12, 12), vy + 30)], 0.9)
    return {"cabeca": (x, cab_y), "r": r, "ombro_y": ombro_y, "larg": larg}


def maycow(p, x, y, h, maos=("baixo", "baixo"), boca="reta", parasita=False, braco_fogo=False):
    pele = PELE if not parasita else cor("8a7a74")
    d = pessoa(p, x, y, h, CAMISA_MAYCOW, JEANS, pele=pele, maos=maos, boca=boca,
               olho_brilho=cor("ff2a1a") if parasita else None, veias=parasita)
    if parasita:
        # o parasita: veias saindo da gola e subindo pelo pescoço
        cx, cy = d["cabeca"]
        for k in range(5):
            ox = cx + (k - 2) * d["r"] * 0.3
            p.linha([(ox, d["ombro_y"]), (ox + p.rng.uniform(-6, 6), cy + d["r"] * 0.9),
                     (ox + p.rng.uniform(-8, 8), cy + d["r"] * 0.3)], 1.0)
    if braco_fogo:
        mx = x - d["larg"] * 0.95
        chama(p, mx, d["ombro_y"] + h * 0.1, h * 0.42, LARANJA)
    return d


def jonny(p, x, y, h, maos=("baixo", "baixo"), boca="reta", deitado=False):
    if deitado:
        r = h * 0.09
        p.forma(_faixa((x - h * 0.36, y - h * 0.1), (x + h * 0.5, y - h * 0.08), h * 0.15, h * 0.1), cor("a8a69e"), largura=1.6)
        p.suave([(x - h * 0.6, y - h * 0.12), (x - h * 0.5, y - h * 0.22), (x - h * 0.38, y - h * 0.15), (x - h * 0.4, y - h * 0.06),
                 (x - h * 0.55, y - h * 0.04)], PELE, largura=1.6)
        p.treva(lambda ctx: ctx.rectangle(x - h * 0.62, y - h * 0.13, h * 0.26, h * 0.1), 0.5)
        p.linha([(x - h * 0.52, y - h * 0.14), (x - h * 0.47, y - h * 0.14)], 1.0)
        return
    pessoa(p, x, y, h, cor("a8a69e"), cor("2c3444"), cabelo=PRETO, maos=maos, boca=boca, crianca=True)


def jimmy(p, x, y, h, maos=("baixo", "baixo"), boca="reta"):
    pessoa(p, x, y, h, cor("5a1a14"), cor("2a2420"), cabelo=cor("3a2414"), maos=maos, boca=boca, crianca=True)


def dona_nice(p, x, y, h, maos=("baixo", "baixo"), boca="reta"):
    pessoa(p, x, y, h, cor("3a2a44"), cor("3a2a44"), cabelo=cor("8a8a86"), cabelo_tipo="coque", maos=maos,
           boca=boca, vestido=True, oculos=True, sapato=cor("1a1010"))


def nice_monstro(p, x, y, h, maos=("cima", "cima"), gigante=False, sem_perna=False):
    pele = cor("8a8274")
    r = h * 0.07
    larg = h * 0.2
    ombro_y = y - h + r * 2.4
    pernas = (1,) if sem_perna else (-1, 1)
    for lado in pernas:
        p.forma(_faixa((x + lado * larg * 0.2, y - h * 0.45), (x + lado * larg * 0.3, y), larg * 0.2, larg * 0.12), pele, largura=1.6)
    if sem_perna:
        poca(p, x - larg * 0.3, y - h * 0.44, larg * 0.16, larg * 0.1)
    p.poli([(x - larg * 0.55, ombro_y), (x + larg * 0.55, ombro_y), (x + larg * 0.8, y - h * 0.4),
            (x - larg * 0.8, y - h * 0.4)], cor("2a2030"), largura=2.0)
    for lado, modo in zip((-1, 1), maos):
        ombro = (x + lado * larg * 0.5, ombro_y + 6)
        if modo == "cima":
            mao = (x + lado * larg * 1.7, ombro_y - h * 0.34)
        elif modo == "baixo":
            mao = (x + lado * larg * 1.0, y - h * 0.22)
        else:
            mao = modo
        _braco(p, ombro, mao, larg * 0.18, pele, pele)
        for k in range(4):
            a = math.atan2(mao[1] - ombro[1], mao[0] - ombro[0]) + (k - 1.5) * 0.3
            p.linha([mao, (mao[0] + math.cos(a) * 26, mao[1] + math.sin(a) * 26)], 1.4)
    _cabeca(p, x, y - h + r, r, pele, cor("a8a8a2"), PRETO, "dentes", "ralo", olho_brilho=cor("e8d8a0"))
    for k in range(8):
        vx = x + p.rng.uniform(-larg * 0.5, larg * 0.5)
        vy = ombro_y + p.rng.uniform(0, h * 0.3)
        p.linha([(vx, vy), (vx + p.rng.uniform(-12, 12), vy + 18)], 0.9)


def drizzi(p, x, y, h, maos=("baixo", "baixo"), boca="reta"):
    pessoa(p, x, y, h, cor("1e2a22"), cor("1e2a22"), cabelo=cor("4a120a"), cabelo_tipo="longo", maos=maos,
           boca=boca, vestido=True, sapato=PRETO)


def drizzi_monstro(p, x, y, h):
    terra = cor("2e2218")
    p.suave([(x - h * 0.32, y), (x - h * 0.24, y - h * 0.55), (x - h * 0.1, y - h * 0.82), (x - h * 0.02, y - h * 0.98),
             (x + h * 0.12, y - h * 0.84), (x + h * 0.28, y - h * 0.55), (x + h * 0.34, y)], terra)
    for ex in (x - h * 0.04, x + h * 0.05):
        p.circulo(ex, y - h * 0.86, h * 0.014, cor("e8c840"), contorno=False)
    p.elipse(x, y - h * 0.76, h * 0.05, h * 0.07, PRETO, largura=1.2)                 # a boca cheia de terra
    for k in range(9):
        rx = x + p.rng.uniform(-h * 0.25, h * 0.25)
        ry = y - p.rng.uniform(h * 0.1, h * 0.7)
        p.linha([(rx, ry), (rx + p.rng.uniform(-12, 12), ry + 14), (rx + p.rng.uniform(-10, 10), ry + 26)], 1.0)
    for lado in (-1, 1):
        tentaculo(p, (x + lado * h * 0.2, y - h * 0.62), (x + lado * h * 0.52, y - h * 1.0), h * 0.07, 0.8 * lado,
                  c=terra, ventosas=False)


def grizzolito(p, x, y, h, c=cor("3a2818")):
    p.suave([(x - h * 0.42, y), (x - h * 0.46, y - h * 0.5), (x - h * 0.3, y - h * 0.78), (x + h * 0.3, y - h * 0.78),
             (x + h * 0.46, y - h * 0.5), (x + h * 0.42, y)], c)
    p.circulo(x, y - h * 0.86, h * 0.16, c)
    for lado in (-1, 1):
        p.poli([(x + lado * h * 0.1, y - h * 0.98), (x + lado * h * 0.2, y - h * 1.12), (x + lado * h * 0.16, y - h * 0.94)], c)
        p.circulo(x + lado * h * 0.06, y - h * 0.88, h * 0.022, cor("e8c840"), contorno=False)
        _braco(p, (x + lado * h * 0.36, y - h * 0.68), (x + lado * h * 0.55, y - h * 0.2), h * 0.12, c, c)
        for k in range(4):
            bx = x + lado * h * 0.55
            p.linha([(bx + (k - 1.5) * 6, y - h * 0.16), (bx + (k - 1.5) * 8 + lado * 4, y - h * 0.06)], 1.6)
    p.ret(x - h * 0.08, y - h * 0.8, h * 0.16, h * 0.05, PRETO, largura=1.2)
    for k in range(5):
        dx = x - h * 0.075 + k * h * 0.032
        p.poli([(dx, y - h * 0.8), (dx + h * 0.016, y - h * 0.765), (dx + h * 0.032, y - h * 0.8)], BRANCO, largura=0.7)
    p.treva(lambda ctx: ctx.rectangle(x, y - h, h * 0.5, h), 0.5)


def leo(p, x, y, h):
    c = cor("343a2c")
    p.suave([(x - h * 0.25, y), (x - h * 0.3, y - h * 0.5), (x - h * 0.18, y - h * 0.82), (x + h * 0.2, y - h * 0.82),
             (x + h * 0.28, y - h * 0.5), (x + h * 0.22, y)], c)
    p.circulo(x - h * 0.02, y - h * 0.9, h * 0.08, c)
    for ex in (x - h * 0.04, x + h * 0.01):
        p.circulo(ex, y - h * 0.91, h * 0.012, cor("ff3a1a"), contorno=False)
    # o braço direito enorme
    p.suave([(x + h * 0.18, y - h * 0.78), (x + h * 0.5, y - h * 0.7), (x + h * 0.62, y - h * 0.35),
             (x + h * 0.58, y - h * 0.08), (x + h * 0.36, y - h * 0.12), (x + h * 0.3, y - h * 0.5)], escurecer(c, 0.1))
    for k in range(5):
        p.linha([(x + h * (0.4 + k * 0.04), y - h * 0.1), (x + h * (0.42 + k * 0.05), y + 4)], 1.6)
    _braco(p, (x - h * 0.22, y - h * 0.72), (x - h * 0.34, y - h * 0.42), h * 0.05, c, c)
    chama(p, x - h * 0.02, y - h * 0.98, h * 0.18, LARANJA)
    p.treva(lambda ctx: ctx.rectangle(x, y - h, h * 0.7, h), 0.45)


def pastor(p, x, y, h):
    p.poli([(x - h * 0.1, y - h * 0.84), (x + h * 0.1, y - h * 0.84), (x + h * 0.26, y), (x - h * 0.26, y)], PRETO)
    p.ret(x - h * 0.04, y - h * 0.84, h * 0.08, h * 0.04, BRANCO, largura=1.2)
    p.suave([(x - h * 0.06, y - h * 0.88), (x - h * 0.07, y - h * 0.96), (x, y - h * 1.0), (x + h * 0.07, y - h * 0.96),
             (x + h * 0.06, y - h * 0.88), (x, y - h * 0.84)], cor("8a8478"))
    for ex in (x - h * 0.025, x + h * 0.025):
        p.circulo(ex, y - h * 0.93, h * 0.014, PRETO, contorno=False)
        chama(p, ex, y - h * 0.92, h * 0.05, LARANJA)
    for lado in (-1, 1):
        _braco(p, (x + lado * h * 0.09, y - h * 0.8), (x + lado * h * 0.34, y - h * 1.02), h * 0.035, PRETO, cor("8a8478"))
    # da barra da batina saem os tentáculos
    for k in range(5):
        bx = x - h * 0.22 + k * h * 0.11
        tentaculo(p, (bx, y - 4), (bx + (k - 2) * h * 0.18, y + h * 0.08), h * 0.05, 0.5, c=cor("1a1218"), ventosas=False)


def lekroso(p, x, y, h, c=cor("4a5240")):
    pessoa(p, x, y, h, cor("2a2620"), cor("1e1a16"), pele=c, cabelo=cor("1a1814"), cabelo_tipo="ralo",
           maos=("frente", "frente"), boca="dentes", olhos=cor("d8c880"))


def sombra(p, x, y, h):
    """A gente-sombra: alta demais, magra demais, sem rosto."""
    p.poli([(x - h * 0.05, y), (x - h * 0.07, y - h * 0.45), (x - h * 0.1, y - h * 0.8), (x - h * 0.07, y - h * 0.88),
            (x - h * 0.03, y - h * 0.97), (x + h * 0.03, y - h * 0.97), (x + h * 0.07, y - h * 0.88), (x + h * 0.1, y - h * 0.8),
            (x + h * 0.07, y - h * 0.45), (x + h * 0.05, y)], cor("0c0a0e"), largura=1.4)
    for lado in (-1, 1):
        p.forma(_faixa((x + lado * h * 0.09, y - h * 0.8), (x + lado * h * 0.13, y - h * 0.28), h * 0.03, h * 0.015),
                cor("0c0a0e"), largura=1.2)
        for k in range(3):                                                # dedos compridos demais
            p.linha([(x + lado * h * 0.13, y - h * 0.28), (x + lado * h * (0.12 + k * 0.015), y - h * 0.2)], 0.9)


def gargula(p, x, y, s=1.0):
    c = cor("2a2a2e")
    for lado in (-1, 1):
        p.poli([(x, y - 20 * s), (x + lado * 60 * s, y - 80 * s), (x + lado * 110 * s, y - 90 * s), (x + lado * 90 * s, y - 50 * s),
                (x + lado * 120 * s, y - 20 * s), (x + lado * 80 * s, y - 10 * s), (x + lado * 40 * s, y)], escurecer(c, 0.15))
    p.elipse(x, y, 22 * s, 36 * s, c)
    p.circulo(x, y - 42 * s, 13 * s, c)
    for lado in (-1, 1):
        p.poli([(x + lado * 6 * s, y - 52 * s), (x + lado * 16 * s, y - 72 * s), (x + lado * 14 * s, y - 48 * s)], c, largura=1.2)
        p.circulo(x + lado * 5 * s, y - 43 * s, 2.2 * s, cor("ff3a1a"), contorno=False)
