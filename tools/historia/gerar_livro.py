# -*- coding: utf-8 -*-
"""O LIVRO DE HISTÓRIA (2026-12-10): uma ilustração por evento da história
(`Eventos.CATALOGO`, a mesma ordem) dos pontos que importam, em gravura de
pena e nanquim — o tom é de livro antigo amaldiçoado, não de caderno.

    python3 tools/historia/gerar_livro.py            # todas as páginas
    python3 tools/historia/gerar_livro.py --previa 0 12 30   # só as prévias

Sai em red-valve/assets/images/historia/: `pagina_NN.png` (as cores),
`pagina_NN_tracos.png` (contorno + a ordem do desenho, ver `lapis.py`) e
`paginas.json` (página -> id do evento). As prévias (página pronta no papel)
vão pra pasta do TMPDIR.
"""

import json
import math
import os
import sys
import tempfile

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from lapis import Pagina, W, H, cor, clarear, escurecer, gravar, previa   # noqa: E402
from figuras import *                                                     # noqa: E402,F401,F403
from figuras import _faixa                                                 # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SAIDA = os.path.join(RAIZ, "red-valve/assets/images/historia")

PAGINAS = []


def pagina(evento):
    def deco(f):
        PAGINAS.append((evento, f))
        return f
    return deco


# Só os pontos que mudam a história (2026-12-10): reviravoltas, chefes, as
# descidas e as perdas. Passagens de ida e volta, portais pagos, poderes e os
# "capítulo concluído" ficaram de fora — o livro tinha 44 páginas e contava
# coisa demais. O painel só mostra a página de um evento que já aconteceu, então
# evento sem página aqui simplesmente não aparece no livro.

# ============================================================ PRÓLOGO
@pagina("prologo_telefone")
def _(p):
    ceu(p, cor("0e0c10"), cor("1e1a1c"), ate=560, faixas=3)
    p.ret(M + 30, 110, 190, 250, cor("1a1c26"))                       # a janela: a noite lá fora
    lua(p, M + 90, 170, 26)
    p.linha([(M + 125, 110), (M + 125, 360)], 2.4)
    p.linha([(M + 30, 235), (M + 220, 235)], 2.4)
    p.forma(lambda ctx: (ctx.move_to(M + 30, 360), ctx.line_to(M + 220, 360), ctx.line_to(430, 780), ctx.line_to(160, 780),
                         ctx.close_path()), cor("4a4436"), contorno=False, alfa=0.35)   # o luar no chão
    p.ret(340, 430, 210, 130, cor("2a1c14"))                          # a mesinha
    telefone(p, 445, 430, 1.0)
    for k in range(3):                                                # o toque
        p.curva(lambda ctx, k=k: ctx.arc(445, 360, 34 + k * 20, -2.5, -0.65), 1.4)
    chao(p, 560, cor("1e1814"))
    maycow(p, 230, 740, 340, maos=("baixo", (340, 440)))
    p.linha([(230, 740), (560, 790)], 6)                              # a sombra comprida dele
    moldura(p)


@pagina("prologo_intro_cidade")
def _(p):
    cidade_noite(p, 540, chuva=True, olho=True)
    for x, hh in ((110, 300), (220, 260), (480, 320)):
        sombra(p, x, 730, hh)
    maycow(p, 350, 750, 300, maos=("baixo", "baixo"))
    moldura(p)


@pagina("prologo_arena_intro")
def _(p):
    arena(p)
    maycow(p, 190, 730, 300, maos=("baixo", (270, 500)), parasita=True)
    cogblade(p, 290, 490, 44, 0.4)
    lekroso(p, 440, 740, 290)
    gotas(p, 360, 640, 8)
    moldura(p)


# ============================================================ CAPÍTULO 1
@pagina("cap1_diario_jimmy")
def _(p):
    ceu(p, cor("100c0a"), cor("1e1814"), ate=680, faixas=3)
    p.ret(60, 440, 480, 36, cor("2a1c12"))                             # a mesa
    p.ret(80, 476, 18, 220, cor("1e140e"))
    p.ret(500, 476, 18, 220, cor("1e140e"))
    livro_aberto(p, 270, 440, 120, 50)
    vela(p, 450, 440, 60)
    p.treva(lambda ctx: ctx.rectangle(M, M, W - 2 * M, 300), 0.6)
    chao(p, 680, cor("1a1410"))
    maycow(p, 150, 770, 360, maos=("baixo", (230, 420)))
    moldura(p)


@pagina("cap1_escola_transformada")
def _(p):
    ceu(p, cor("0a0404"), cor("4a0e0a"), ate=560)
    escola(p, 300, 560, 1.0, escura=True)
    for k, (bx, by) in enumerate(((150, 430), (260, 430), (420, 470), (470, 430))):
        tentaculo(p, (bx + 20, by + 20), (bx + 20 + (k - 1.5) * 60, by - 200 + k * 20), 24, 0.7)   # saindo das janelas
    raio(p, 330, M + 10, 220)
    chao(p, 560, cor("1e1414"))
    maycow(p, 150, 760, 280, maos=("cima", "baixo"), boca="grito")
    grizzolito(p, 430, 770, 300)
    moldura(p)


@pagina("cap1_grizzolito_derrotado")
def _(p):
    arena(p, ceu_c=(cor("0e0610"), cor("4a1410")))
    poca(p, 380, 690, 200, 40)
    p.suave([(240, 690), (300, 640), (420, 630), (520, 660), (500, 700), (300, 712)], cor("3a2818"))   # ele caído
    p.circulo(530, 660, 36, cor("3a2818"))
    p.linha([(518, 650), (528, 662)], 1.6)
    p.linha([(528, 650), (518, 662)], 1.6)
    maycow(p, 170, 740, 320, maos=("baixo", (250, 450)), parasita=True)
    cogblade(p, 270, 440, 40, -0.6)
    gotas(p, 280, 500, 6)
    moldura(p)


@pagina("cap1_red_valve")
def _(p):
    ceu(p, cor("0e0c0c"), cor("1a1616"), ate=600, faixas=3)
    for k in range(4):                                                  # os canos do porão
        y = 110 + k * 26
        p.ret(M, y, W - 2 * M, 14, cor("2a2826"), largura=1.4)
    red_valve(p, 340, 340, 100)
    for k in range(5):                                                  # escorrendo da válvula
        x = 300 + k * 22
        p.linha([(x, 440), (x + 2, 470 + k * 18)], 2.2)
        gotas(p, x + 2, 480 + k * 18, 1, espalha=2)
    p.circulo(340, 340, 170, VERMELHO, contorno=False, alfa=0.15)
    chao(p, 600, cor("161414"))
    maycow(p, 150, 770, 320, maos=("baixo", (250, 360)))
    moldura(p)


@pagina("cap1_inferno_4_mirante")
def _(p):
    ceu_inferno(p, 430)
    olho_antigo(p, 220, 210, 74, c=cor("6a2a14"))
    montanhas(p, 430, cor("120808"), (120, 200, 90, 220, 140))
    lava(p, 430, 620)
    for x in (110, 490):
        espinho(p, x, 560, 170)
    p.poli([(M, 800 - M), (M, 620), (160, 580), (440, 580), (W - M, 620), (W - M, 800 - M)], cor("1a1210"))
    gargula(p, 470, 380, 0.8)
    maycow(p, 300, 740, 180, parasita=True)
    moldura(p)


# ============================================================ CAPÍTULO 2
@pagina("cap2_nice_entra_igreja")
def _(p):
    ceu(p, cor("0c0a10"), cor("2a2430"), ate=560)
    nuvens(p, 120, 4)
    igreja(p, 390, 560, 0.85)
    chao(p, 560, cor("201e20"))
    dona_nice(p, 360, 700, 230, maos=("baixo", (400, 600)))
    jonny(p, 420, 700, 150, maos=((400, 600), "baixo"))
    maycow(p, 120, 770, 320, maos=("frente", "baixo"))
    moldura(p)


@pagina("cap2_dona_nice_derrotada")
def _(p):
    ceu(p, cor("100a0e"), cor("201418"), ate=600, faixas=3)
    for x in (100, 500):                                                # as colunas da igreja
        p.ret(x - 22, 100, 44, 500, cor("2a2420"))
    p.circulo(300, 200, 60, cor("5a1018"), largura=2.0)                  # o vitral
    for k in range(8):
        a = k * math.pi / 4
        p.linha([(300, 200), (300 + math.cos(a) * 60, 200 + math.sin(a) * 60)], 1.0)
    chao(p, 600, cor("1a1414"))
    pentagrama(p, 300, 690, 170)
    poca(p, 370, 704, 150, 28)
    nice_monstro(p, 390, 700, 230, maos=("baixo", "baixo"), sem_perna=True)   # ela de joelhos, sem a perna
    maycow(p, 150, 770, 330, maos=("baixo", (250, 470)), boca="reta")
    p.ret(244, 460, 40, 12, PRETO, largura=1.4)                          # a pistola
    moldura(p)


@pagina("cap2_jonny_na_maca")
def _(p):
    ceu(p, cor("141616"), cor("222624"), ate=600, faixas=3)
    p.elipse(340, 150, 90, 30, cor("8a9488"), largura=1.6)               # a luz da cirurgia
    p.forma(lambda ctx: (ctx.move_to(260, 160), ctx.line_to(420, 160), ctx.line_to(500, 620), ctx.line_to(170, 620),
                         ctx.close_path()), cor("6a7468"), contorno=False, alfa=0.3)
    chao(p, 600, cor("1a1e1c"))
    maca(p, 340, 660, 320)
    jonny(p, 360, 576, 260, deitado=True)
    poca(p, 300, 700, 60, 10)
    maycow(p, 110, 770, 330, boca="reta")
    moldura(p)


@pagina("cap2_drizzi")
def _(p):
    p.so_cor(lambda ctx: ctx.rectangle(M, M, W - 2 * M, H - 2 * M), cor("08060a"))
    for k in range(5):                                                   # o breu tem braços
        a = p.rng.uniform(0, 2 * math.pi)
        tentaculo(p, (300 + math.cos(a) * 400, 400 + math.sin(a) * 420), (300 + math.cos(a) * 180, 400 + math.sin(a) * 200),
                  40, 0.6, c=cor("140e14"))
    drizzi(p, 390, 730, 400, maos=("frente", "baixo"))
    maycow(p, 150, 770, 300)
    moldura(p)


# ============================================================ CAPÍTULO 3
@pagina("cap3_drizzi_encontro")
def _(p):
    ceu(p, cor("0a0a0e"), cor("26242a"), ate=560)
    nuvens(p, 140, 4)
    for x in (80, 520):
        arvore_morta(p, x, 600, 360)
    chao(p, 560, cor("1e1810"))
    for x, inc in ((110, -0.15), (500, 0.12)):
        lapide(p, x, 640, 1.1, inclina=inc)
    drizzi(p, 230, 730, 300, maos=("cima", "cima"), boca="grito")
    drizzi_monstro(p, 430, 770, 330)
    for k in range(6):
        p.elipse(330 + k * 30, 750 + p.rng.uniform(-10, 10), 24, 8, cor("2a1c10"))
    moldura(p)


@pagina("cap3_drizzi_derrotada")
def _(p):
    ceu(p, cor("0e0e12"), cor("3a3436"), ate=560)
    nevoa(p, 520)
    chao(p, 560, cor("1e1810"))
    lapide(p, 480, 610, 1.3, inclina=0.08)
    # ela nos braços dele, se desfazendo no ar
    maycow(p, 270, 770, 330, maos=((200, 560), (340, 560)), boca="reta")
    p.poli([(170, 556), (370, 536), (380, 568), (180, 592)], cor("1e2a22"))
    p.circulo(166, 552, 22, PELE)
    p.treva(lambda ctx: ctx.arc(170, 556, 22, 0, 6.29), 0.4)
    for k in range(30):
        x = p.rng.uniform(220, 460)
        y = p.rng.uniform(320, 540)
        p.circulo(x, y, p.rng.uniform(1.5, 4), cor("9a9086"), contorno=False)
    moldura(p)


# ============================================================ CAPÍTULO 4
@pagina("cap4_arena_2")
def _(p):
    arena(p, ceu_c=(cor("120604"), cor("6a200a")))
    for x in (110, 490):
        chama(p, x, 600, 180, LARANJA)
    leo(p, 400, 750, 360)
    maycow(p, 150, 770, 290, maos=("baixo", (230, 480)), parasita=True)
    cogblade(p, 240, 470, 36, 0.3)
    moldura(p)


@pagina("cap4_concluido")
def _(p):
    ceu(p, cor("0e080a"), cor("1e1416"), ate=600, faixas=3)
    for x in (100, 500):
        p.ret(x - 22, 100, 44, 500, cor("2a2420"))
    chao(p, 600, cor("1a1414"))
    pentagrama(p, 300, 690, 190, VERMELHO)
    p.forma(_faixa((180, 676), (420, 690), 44, 36), CAMISA_MAYCOW)           # ele deitado no pentagrama
    p.circulo(160, 672, 26, PELE)
    for k in range(3):                                                    # os flashes dela, no escuro
        x = 150 + k * 150
        p.circulo(x, 330, 110, cor("2a0a0e"), contorno=False, alfa=0.5)
        dona_nice(p, x, 430, 200 - k * 20, maos=("cima", "cima"), boca="grito")
    moldura(p)


# ============================================================ CAPÍTULO 5
@pagina("cap5_amaldicoado")
def _(p):
    cidade_noite(p, 560, chuva=True, ceu_c=(cor("0a0c12"), cor("1e2228")))
    maycow(p, 320, 770, 340, maos=("frente", "baixo"), braco_fogo=True, boca="grito")
    amuleto(p, 230, 750, 18, quebrado=True)
    for k in range(4):                                                    # os cacos
        x = 170 + k * 34
        p.poli([(x, 772), (x + 12, 758), (x + 20, 774)], cor("7a6030"), largura=1.2)
    moldura(p)


@pagina("cap5_jimmy_resgatado")
def _(p):
    arena(p, ceu_c=(cor("0a0408"), cor("3a0e10")))
    pastor(p, 470, 590, 240)
    for k in range(6):                                                    # a jaula aberta
        p.ret(100 + k * 30, 460, 7, 210, PRETO, largura=1.4)
    p.ret(90, 450, 190, 12, PRETO)
    jimmy(p, 300, 750, 230, maos=((340, 600), "baixo"))
    maycow(p, 410, 770, 320, maos=((350, 600), "baixo"), parasita=True)
    moldura(p)


@pagina("cap5_fim")
def _(p):
    ceu(p, cor("1a1c1c"), cor("4a4a42"), ate=600, faixas=3)
    p.ret(200, 120, 200, 480, cor("6a6a5a"))                              # a porta da cirurgia aberta, a luz
    p.forma(lambda ctx: (ctx.move_to(200, 600), ctx.line_to(400, 600), ctx.line_to(540, 780), ctx.line_to(60, 780),
                         ctx.close_path()), cor("8a8a76"), contorno=False, alfa=0.35)
    chao(p, 600, cor("1e201e"))
    maycow(p, 150, 770, 330)
    jimmy(p, 300, 770, 240, maos=("baixo", (360, 640)))
    jonny(p, 410, 770, 230, maos=((360, 640), "baixo"))
    moldura(p)


# ============================================================ saída
def main():
    os.makedirs(SAIDA, exist_ok=True)
    if "--previa" in sys.argv:
        quais = [int(v) for v in sys.argv[sys.argv.index("--previa") + 1:]]
        for i in quais:
            ev, f = PAGINAS[i]
            p = Pagina(1000 + i)
            f(p)
            previa(p, os.path.join(tempfile.gettempdir(), "livro_%02d.png" % i))
        return
    indice = []
    for i, (ev, f) in enumerate(PAGINAS):
        p = Pagina(1000 + i)
        f(p)
        gravar(p, os.path.join(SAIDA, "pagina_%02d.png" % i), os.path.join(SAIDA, "pagina_%02d_tracos.png" % i))
        indice.append(ev)
        print("  pagina %02d  %s" % (i, ev))
    with open(os.path.join(SAIDA, "paginas.json"), "w") as f:
        json.dump(indice, f, indent=1)


if __name__ == "__main__":
    main()
