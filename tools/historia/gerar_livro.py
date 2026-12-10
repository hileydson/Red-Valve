# -*- coding: utf-8 -*-
"""O LIVRO DE HISTÓRIA (2026-12-10): uma ilustração por evento da história
(`Eventos.CATALOGO`, a mesma ordem), desenhada como caderno de criança.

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

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SAIDA = os.path.join(RAIZ, "red-valve/assets/images/historia")

PAGINAS = []


def pagina(evento):
    def deco(f):
        PAGINAS.append((evento, f))
        return f
    return deco


# ============================================================ PRÓLOGO
@pagina("prologo_telefone")
def _(p):
    ceu(p, cor("2a2238"), cor("4a3a4a"), ate=560, faixas=3)
    p.ret(M + 30, 120, 180, 220, cor("1e2a48"))                       # janela à noite
    p.linha([(M + 120, 120), (M + 120, 340)], 2)
    p.linha([(M + 30, 230), (M + 210, 230)], 2)
    lua(p, M + 80, 170, 22)
    p.ret(330, 420, 220, 140, cor("7a5236"))                         # a mesinha
    telefone(p, 440, 420, 1.0)
    for k in range(3):                                                # o toque
        p.curva(lambda ctx, k=k: ctx.arc(440, 350, 40 + k * 22, -2.4, -0.7), 2.4)
    chao(p, 560, cor("5a4038"))
    maycow(p, 220, 700, 330, maos=("baixo", (330, 430)), boca="reta")
    moldura(p)


@pagina("prologo_intro_cidade")
def _(p):
    cidade_noite(p, 540, chuva=True)
    for x in (130, 260, 470):
        sombra(p, x, 720, 170)
    maycow(p, 360, 740, 300, maos=("baixo", "baixo"))
    moldura(p)


@pagina("prologo_arena_intro")
def _(p):
    arena(p)
    maycow(p, 180, 720, 280, maos=("baixo", (250, 520)), parasita=True)
    cogblade(p, 270, 510, 46, 0.4)
    from figuras import grizzolito as _g  # noqa
    lekroso(p, 440, 720, 260)
    moldura(p)


@pagina("prologo_concluido")
def _(p):
    cidade_noite(p, 560, ceu_c=(cor("2a3a5a"), cor("e8a060")))
    p.circulo(300, 560, 90, cor("ffd070"), contorno=False)
    maycow(p, 300, 740, 300, maos=("baixo", "baixo"), boca="sorriso")
    amuleto(p, 300, 470, 20)
    moldura(p)


# ============================================================ CAPÍTULO 1
@pagina("cap1_tutorial_amuleto")
def _(p):
    cidade_noite(p, 560)
    maycow(p, 200, 740, 300, maos=("baixo", (300, 400)))
    amuleto(p, 320, 390, 30, aura=ROXO)
    for x in (430, 520):
        sombra(p, x, 720, 160)
    moldura(p)


@pagina("cap1_diario_jimmy")
def _(p):
    ceu(p, cor("5a4a3a"), cor("8a7058"), ate=520, faixas=3)
    p.ret(M + 40, 140, 160, 200, cor("8ac0e0"))
    p.linha([(M + 120, 140), (M + 120, 340)], 2)
    p.ret(80, 420, 440, 40, cor("8a5a36"))
    p.ret(100, 460, 20, 200, cor("6a4024"))
    p.ret(480, 460, 20, 200, cor("6a4024"))
    p.poli([(220, 420), (300, 400), (380, 420), (380, 360), (300, 340), (220, 360)], BRANCO)
    p.linha([(300, 340), (300, 400)], 2)
    for k in range(4):
        p.linha([(235, 368 + k * 12), (290, 352 + k * 12)], 1.2)
        p.linha([(310, 352 + k * 12), (365, 368 + k * 12)], 1.2)
    chao(p, 660, cor("6a4a3a"))
    maycow(p, 470, 760, 260, maos=("frente", "baixo"))
    moldura(p)


@pagina("cap1_escola_adultos")
def _(p):
    ceu(p, cor("e8a060"), cor("f4d090"), ate=560)
    escola(p, 300, 560, 1.0)
    chao(p, 560, cor("8a8a7a"))
    for x, h in ((140, 250), (230, 270), (420, 260)):
        pessoa(p, x, 740, h, cor("5a6a8a"), cor("3a3a3a"), cabelo=cor("4a3a2a"), boca="reta")
    maycow(p, 500, 760, 230)
    moldura(p)


@pagina("cap1_falou_do_jonny")
def _(p):
    ceu(p, cor("dfe8d0"), cor("cfd8c0"), ate=600, faixas=3)
    p.ret(M + 40, 90, W - 2 * M - 80, 200, cor("2e4a38"))             # o quadro negro
    p.linha([(110, 150), (260, 150)], 2)
    p.linha([(110, 200), (330, 200)], 2)
    chao(p, 600, cor("9a7a5a"))
    pessoa(p, 170, 740, 290, cor("a04a6a"), cor("3a3a3a"), cabelo=cor("2a1a14"), cabelo_tipo="longo",
           vestido=True, maos=("baixo", (250, 470)), boca="triste")
    maycow(p, 430, 750, 300, boca="triste")
    dona_nice(p, 520, 270, 110, maos=("baixo", "baixo"))              # a lembrança: ela levou o Jonny
    jonny(p, 470, 270, 80)
    moldura(p)


@pagina("cap1_escola_transformada")
def _(p):
    ceu(p, cor("1a0606"), cor("8a1a10"), ate=560)
    escola(p, 300, 560, 1.0, escura=True)
    raio(p, 300, M + 10, 240)
    chao(p, 560, cor("3a2a2a"))
    maycow(p, 160, 760, 260, maos=("cima", "baixo"), boca="grito")
    grizzolito(p, 430, 760, 260)
    moldura(p)


@pagina("cap1_grizzolito_derrotado")
def _(p):
    arena(p, ceu_c=(cor("1a0a1a"), cor("a03020")))
    p.forma(lambda ctx: ctx.rectangle(M, 640, W - 2 * M, 30), SANGUE, contorno=False)
    p.elipse(380, 680, 150, 50, cor("7a5236"))                         # ele caído
    p.circulo(500, 660, 40, cor("7a5236"))
    p.linha([(485, 650), (495, 660)], 2)
    p.linha([(495, 650), (485, 660)], 2)
    maycow(p, 170, 740, 290, maos=("baixo", (240, 440)), parasita=True)
    cogblade(p, 260, 430, 40, -0.6)
    moldura(p)


@pagina("cap1_escola_presa")
def _(p):
    ceu(p, cor("1a0606"), cor("5a1a14"), ate=560)
    escola(p, 300, 560, 0.8, escura=True)
    chao(p, 560, cor("3a2a2a"))
    for k in range(9):                                                  # o portão fechado
        x = M + 40 + k * 60
        p.ret(x, 470, 10, 300, cor("3a3a3a"), largura=2)
    p.ret(M + 30, 470, W - 2 * M - 60, 14, cor("4a4a4a"))
    p.ret(M + 30, 640, W - 2 * M - 60, 14, cor("4a4a4a"))
    maycow(p, 300, 760, 260, maos=("cima", "cima"), boca="grito")
    moldura(p)


@pagina("cap1_red_valve")
def _(p):
    ceu(p, cor("2a2622"), cor("3a3430"), ate=600, faixas=3)
    for k in range(5):
        p.ret(M + 10 + k * 110, 130, 90, 30, cor("4a4440"), largura=1.6)
    red_valve(p, 330, 330, 90)
    for k in range(6):
        a = k * math.pi / 3
        p.linha([(330 + math.cos(a) * 110, 330 + math.sin(a) * 110),
                 (330 + math.cos(a) * 150, 330 + math.sin(a) * 150)], 2.4)
    chao(p, 600, cor("3a3633"))
    maycow(p, 160, 760, 270, maos=("baixo", (250, 340)))
    moldura(p)


@pagina("cap1_aura_amuleto")
def _(p):
    ceu_inferno(p, 520)
    montanhas(p, 520)
    chao(p, 520, cor("4a2a22"))
    pulpito(p, 420, 700, ROXO)
    maycow(p, 200, 760, 280, maos=("baixo", (300, 470)), parasita=True)
    amuleto(p, 305, 455, 22, aura=ROXO)
    moldura(p)


@pagina("cap1_inferno_4_mirante")
def _(p):
    ceu_inferno(p, 430)
    montanhas(p, 430, cor("2a1010"), (120, 200, 90, 220, 140))
    lava(p, 430, 560)
    for x in (120, 480):
        espinho(p, x, 560, 150)
    p.poli([(M, 800 - M), (M, 620), (160, 580), (440, 580), (W - M, 620), (W - M, 800 - M)], cor("3a2622"))
    for x in (200, 400):
        p.ret(x - 10, 540, 20, 50, cor("5a4030"), largura=2)
        chama(p, x, 545, 60, LARANJA)
    gargula(p, 330, 230, 1.0)
    maycow(p, 300, 740, 170, parasita=True)
    moldura(p)


@pagina("cap1_inferno_4_limite")
def _(p):
    ceu_inferno(p, 520)
    chao(p, 520, cor("4a2a22"))
    portal(p, 400, 400, 130, ROXO)
    for k in range(5):
        p.linha([(300, 300 + k * 40), (230, 310 + k * 40)], 2.4)
    maycow(p, 190, 760, 270, maos=("frente", "baixo"), boca="triste", parasita=True)
    moldura(p)


@pagina("cap1_portao_patio")
def _(p):
    ceu(p, cor("1a0606"), cor("5a1a14"), ate=560)
    chao(p, 560, cor("3a2a2a"))
    for k in range(4):
        x = M + 40 + k * 60
        p.ret(x, 400, 10, 300, cor("3a3a3a"), largura=2)
    for k in range(4):                                                  # o portão abrindo
        x = 380 + k * 50
        p.ret(x, 400 + k * 8, 10, 300 - k * 16, cor("3a3a3a"), largura=2)
    chave(p, 300, 430, 1.4)
    maycow(p, 300, 760, 250, maos=((280, 440), "baixo"))
    moldura(p)


@pagina("cap1_concluido")
def _(p):
    cidade_noite(p, 560, ceu_c=(cor("2a2a5a"), cor("7a5a8a")))
    escola(p, 160, 560, 0.45, escura=True)
    maycow(p, 380, 760, 290, maos=("baixo", "baixo"))
    p.linha([(300, 680), (230, 690)], 2)
    p.linha([(300, 700), (240, 715)], 2)
    moldura(p)


# ============================================================ CAPÍTULO 2
@pagina("cap2_nice_entra_igreja")
def _(p):
    ceu(p, cor("2a2a4a"), cor("6a5a7a"), ate=560)
    igreja(p, 380, 560, 0.85)
    chao(p, 560, cor("6a6a6a"))
    dona_nice(p, 330, 720, 200, maos=("baixo", (360, 640)))
    jonny(p, 380, 720, 140, maos=((360, 640), "baixo"))
    maycow(p, 130, 760, 260, maos=("frente", "baixo"))
    moldura(p)


@pagina("cap2_carta_nice")
def _(p):
    ceu(p, cor("3a2a2a"), cor("5a3a34"), ate=560, faixas=3)
    for k in range(5):
        x = 120 + k * 90
        p.ret(x - 6, 360, 12, 40, cor("efe6cf"), largura=1.6)
        chama(p, x, 360, 30, AMARELO)
    p.ret(110, 420, 380, 50, cor("6a6a6a"))
    p.ret(140, 470, 320, 120, cor("5a5a5a"))
    carta(p, 300, 430, 140, 90, -0.1)
    pentagrama(p, 300, 230, 90)
    chao(p, 590, cor("3a2a2a"))
    maycow(p, 480, 760, 240, maos=("frente", "baixo"))
    moldura(p)


@pagina("cap2_igreja_destrancada")
def _(p):
    ceu(p, cor("1e1e3a"), cor("4a3a5a"), ate=560)
    igreja(p, 330, 560, 1.0)
    chao(p, 560, cor("5a5a5a"))
    chave(p, 300, 520, 1.2)
    maycow(p, 180, 760, 260, maos=("baixo", (290, 520)))
    moldura(p)


@pagina("cap2_dona_nice_derrotada")
def _(p):
    ceu(p, cor("2a1a2a"), cor("4a2a34"), ate=600, faixas=3)
    for x in (110, 490):
        p.ret(x - 20, 120, 40, 480, cor("5a4a44"))
    p.circulo(300, 200, 60, cor("c04a7a"), largura=2.6)
    chao(p, 600, cor("4a3a34"))
    pentagrama(p, 300, 690, 120)
    p.elipse(330, 640, 170, 40, cor("bfb6a6"))                         # ela caída
    p.circulo(470, 620, 30, cor("bfb6a6"))
    gotas(p, 300, 650, 8)
    maycow(p, 150, 760, 300, maos=("baixo", (240, 470)), boca="reta")
    p.ret(236, 455, 40, 14, cor("3a3a3a"), largura=1.8)                 # a pistola
    moldura(p)


@pagina("cap2_jonny_na_maca")
def _(p):
    ceu(p, cor("cfe0e4"), cor("e8eef0"), ate=600, faixas=3)
    p.ret(M + 30, 100, 160, 120, cor("bfe6f2"))
    p.circulo(450, 160, 50, cor("f4f0c0"), largura=2.4)                 # a luz da cirurgia
    chao(p, 600, cor("b0c0c4"))
    maca(p, 320, 660, 300)
    jonny(p, 330, 576, 220, deitado=True)
    maycow(p, 120, 760, 280, boca="triste")
    moldura(p)


@pagina("cap2_drizzi")
def _(p):
    p.so_cor(lambda ctx: ctx.rectangle(M, M, W - 2 * M, H - 2 * M), cor("141018"))
    for k in range(10):
        p.circulo(p.rng.uniform(M + 30, W - M - 30), p.rng.uniform(M + 30, H - M - 30), 3, cor("5a4a6a"), contorno=False)
    drizzi(p, 380, 720, 360, maos=("frente", "baixo"))
    maycow(p, 150, 760, 260)
    moldura(p)


@pagina("cap2_concluido")
def _(p):
    ceu(p, cor("1a2a3a"), cor("3a4a5a"), ate=560)
    hospital(p, 300, 560, 0.9, escuro=True)
    chao(p, 560, cor("3a4044"))
    maycow(p, 300, 760, 230, maos=("baixo", "baixo"))
    moldura(p)


# ============================================================ CAPÍTULO 3
@pagina("cap3_floresta")
def _(p):
    ceu(p, cor("101a14"), cor("2a3a2a"), ate=600)
    for x, h in ((70, 300), (170, 360), (430, 340), (540, 300), (300, 260)):
        pinheiro(p, x, 620, h)
    chao(p, 600, cor("2a3a22"))
    nevoa(p, 620, cor("6a7a72"))
    maycow(p, 300, 760, 230)
    moldura(p)


@pagina("cap3_cemiterio")
def _(p):
    ceu(p, cor("2a2a34"), cor("6a6a74"), ate=560)
    igreja(p, 450, 560, 0.5, c=cor("8a8a86"))
    chao(p, 560, cor("3e423a"))
    for x, y in ((90, 640), (190, 620), (300, 650), (400, 630), (510, 650)):
        lapide(p, x, y, 1.0)
    nevoa(p, 660, cor("b8bcc8"))
    maycow(p, 220, 770, 230)
    moldura(p)


@pagina("cap3_drizzi_encontro")
def _(p):
    ceu(p, cor("1a1a24"), cor("4a4a54"), ate=560)
    chao(p, 560, cor("4a3a2a"))
    for x in (100, 500):
        lapide(p, x, 620, 1.1)
    drizzi(p, 260, 720, 260, maos=("cima", "cima"), boca="grito")
    drizzi_monstro(p, 450, 760, 280)
    for k in range(6):
        p.elipse(330 + k * 30, 740 + p.rng.uniform(-10, 10), 24, 8, cor("5a3a22"))
    moldura(p)


@pagina("cap3_drizzi_derrotada")
def _(p):
    ceu(p, cor("2a2a3a"), cor("8a7a8a"), ate=560)
    chao(p, 560, cor("4a3a2a"))
    lapide(p, 470, 600, 1.2)
    # ela nos braços dele, se desfazendo no ar
    maycow(p, 260, 760, 300, maos=((210, 560), (330, 560)), boca="triste")
    p.poli([(190, 560), (360, 540), (370, 570), (200, 590)], cor("2a4a3a"))
    p.circulo(180, 555, 24, PELE)
    for k in range(16):
        x = p.rng.uniform(200, 420)
        y = p.rng.uniform(380, 540)
        p.circulo(x, y, p.rng.uniform(3, 6), cor("c8b8d8"), contorno=False)
    moldura(p)


@pagina("cap3_poder_cut")
def _(p):
    ceu(p, cor("1a1a24"), cor("3a3a44"), ate=560)
    chao(p, 560, cor("3a3a34"))
    pentagrama(p, 360, 680, 130, VERMELHO)
    pulpito(p, 360, 640, VERMELHO)
    maycow(p, 150, 760, 260, maos=("baixo", (240, 500)), parasita=True)
    moldura(p)


@pagina("cap3_concluido")
def _(p):
    ceu(p, cor("3a3a4a"), cor("a08a7a"), ate=560)
    chao(p, 560, cor("4a4a3e"))
    for k in range(7):
        x = M + 30 + k * 80
        p.ret(x, 420, 10, 220, cor("2a2a2a"), largura=2)
    p.ret(M + 20, 420, W - 2 * M - 40, 12, cor("2a2a2a"))
    maycow(p, 300, 760, 230)
    moldura(p)


# ============================================================ CAPÍTULO 4
@pagina("cap4_portal_inferno_4")
def _(p):
    ceu_inferno(p, 520)
    chao(p, 520, cor("4a2a22"))
    portal(p, 400, 380, 130, ROXO, selado=False)
    for k in range(14):
        x = p.rng.uniform(220, 360)
        y = p.rng.uniform(420, 640)
        p.ret(x, y, 12, 8, cor("9a6a3a"), largura=1.4)                   # os iron rusks voando
    maycow(p, 180, 760, 260, maos=("frente", "baixo"), parasita=True)
    moldura(p)


@pagina("cap4_portal_inferno_3")
def _(p):
    ceu(p, cor("0a0a12"), cor("2a2030"), ate=560)
    catedral_negra(p, 300, 560, 1.0)
    chao(p, 560, cor("2a2630"))
    portal(p, 300, 470, 70, cor("c03a3a"))
    maycow(p, 130, 760, 230, parasita=True)
    moldura(p)


@pagina("cap4_poder_slain")
def _(p):
    ceu(p, cor("0a0a12"), cor("2a2a3a"), ate=560)
    for x, w, h in ((M, 120, 300), (420, 154, 340)):
        p.ret(x, 560 - h, w, h, cor("2a2834"))
    chao(p, 560, cor("2a2630"))
    p.poli([(330, M + 10), (260, 640), (420, 640)], clarear(cor("f4f4ff"), 0.2), contorno=False)
    pulpito(p, 340, 650, cor("f4f6ff"))
    maycow(p, 150, 760, 250, maos=("baixo", (240, 520)), parasita=True)
    moldura(p)


@pagina("cap4_arena_2")
def _(p):
    arena(p, ceu_c=(cor("2a0a0a"), cor("e05a1a")))
    for x in (120, 480):
        chama(p, x, 600, 160, LARANJA)
    leo(p, 400, 740, 330)
    maycow(p, 150, 760, 250, maos=("baixo", (220, 480)), parasita=True)
    cogblade(p, 230, 470, 36, 0.3)
    moldura(p)


@pagina("cap4_concluido")
def _(p):
    ceu(p, cor("2a1a2a"), cor("4a2a34"), ate=600, faixas=3)
    for x in (110, 490):
        p.ret(x - 20, 120, 40, 480, cor("5a4a44"))
    chao(p, 600, cor("4a3a34"))
    pentagrama(p, 300, 690, 150, VERMELHO)
    p.elipse(300, 680, 130, 34, CAMISA_MAYCOW)                           # ele deitado no pentagrama
    p.circulo(160, 670, 30, PELE)
    for k in range(4):                                                    # os flashes dela
        dona_nice(p, 160 + k * 100, 360, 130, maos=("cima", "cima"), boca="grito")
    moldura(p)


# ============================================================ CAPÍTULO 5
@pagina("cap5_saiu_igreja")
def _(p):
    cidade_noite(p, 560, chuva=True, ceu_c=(cor("141a2a"), cor("3a4050")))
    igreja(p, 160, 560, 0.55)
    maycow(p, 400, 760, 280, boca="triste")
    moldura(p)


@pagina("cap5_amaldicoado")
def _(p):
    cidade_noite(p, 560, chuva=True, ceu_c=(cor("141a2a"), cor("3a4050")))
    maycow(p, 320, 760, 300, maos=("frente", "baixo"), braco_fogo=True, boca="grito")
    for k in range(5):                                                    # o amuleto quebrado no chão
        x = 200 + k * 26
        p.poli([(x, 760), (x + 14, 744), (x + 22, 762)], cor("b48a3a"), largura=1.6)
    moldura(p)


@pagina("cap5_red_valve_oficina")
def _(p):
    oficina(p)
    red_valve(p, 440, 300, 70)
    maycow(p, 220, 760, 280, maos=("baixo", (330, 320)), parasita=True)
    moldura(p)


@pagina("cap5_poder_fire_cross")
def _(p):
    ceu_inferno(p, 480)
    lava(p, 480, 560)
    chao(p, 560, cor("4a2a22"))
    pulpito(p, 380, 700, AMARELO)
    p.ret(372, 470, 16, 120, AMARELO, largura=2)                         # a cruz de fogo
    p.ret(330, 500, 100, 16, AMARELO, largura=2)
    maycow(p, 170, 760, 260, maos=("baixo", (260, 520)), parasita=True)
    moldura(p)


@pagina("cap5_portal_inferno_1")
def _(p):
    ceu_inferno(p, 480)
    lava(p, 480, 600)
    chao(p, 600, cor("4a2a22"))
    portal(p, 410, 400, 120, LARANJA)
    for k in range(10):
        x = p.rng.uniform(220, 360)
        y = p.rng.uniform(420, 640)
        p.ret(x, y, 12, 8, cor("9a6a3a"), largura=1.4)
    maycow(p, 180, 760, 260, maos=("frente", "baixo"), parasita=True)
    moldura(p)


@pagina("cap5_portal_inferno_2")
def _(p):
    ceu_inferno(p, 420)
    for k in range(4):                                                    # o funil do abismo
        rx = 260 - k * 50
        p.elipse(300, 470 + k * 50, rx, 40 - k * 6, clarear(cor("4a2a22"), k * 0.08), largura=2.2)
    p.ret(290, 120, 20, 300, cor("2a1a1a"))                               # a agulha
    portal(p, 300, 140, 50, LARANJA)
    maycow(p, 120, 760, 230, parasita=True)
    moldura(p)


@pagina("cap5_jimmy_resgatado")
def _(p):
    arena(p, ceu_c=(cor("1a0a1a"), cor("8a2a2a")))
    pastor(p, 470, 600, 220)
    for k in range(6):                                                    # a jaula aberta
        p.ret(110 + k * 30, 470, 8, 200, cor("4a4a4a"), largura=1.8)
    p.ret(100, 460, 180, 14, cor("4a4a4a"))
    jimmy(p, 300, 740, 200, maos=((330, 610), "baixo"))
    maycow(p, 400, 760, 280, maos=((340, 610), "baixo"), parasita=True)
    moldura(p)


@pagina("cap5_conversa_oficina")
def _(p):
    oficina(p)
    maycow(p, 200, 760, 290, maos=("frente", "baixo"), parasita=True)
    jimmy(p, 420, 760, 200, boca="triste")
    p.suave([(240, 250), (520, 250), (540, 360), (290, 360), (250, 400), (260, 340)], BRANCO)   # o balão
    amuleto(p, 320, 300, 18)
    dona_nice(p, 440, 352, 90)
    moldura(p)


@pagina("cap5_fim")
def _(p):
    ceu(p, cor("cfe0e4"), cor("f4f0e0"), ate=600, faixas=3)
    p.circulo(300, 180, 110, cor("fff0b0"), contorno=False)
    chao(p, 600, cor("b0c0c4"))
    maycow(p, 160, 760, 280, boca="sorriso")
    jimmy(p, 300, 760, 200, maos=("baixo", (360, 640)), boca="sorriso")
    jonny(p, 410, 760, 190, maos=((360, 640), "baixo"), boca="sorriso")
    for k in range(5):
        x = 120 + k * 90
        p.poli([(x, 260), (x + 8, 240), (x + 16, 260), (x + 8, 274)], cor("e04a6a"), largura=1.6)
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
