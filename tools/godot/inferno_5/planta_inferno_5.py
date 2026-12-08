"""O INFERNO 5 — a planta.

Pedido de 2026-12-07: um mapa FECHADO, de corredores, "tipo os Doom de 2016
pra frente" com o terror do Doom 3 e o interior do BioShock; nada de mapa
linear: caminhos que se cruzam, becos com item, desafios. Entra-se pela red
valve escondida no fundo da capela do cemiterio.

==============================================================================
O LUGAR — A CATEDRAL DAS ENTRANHAS

Uma catedral gotica que o inferno digeriu pela metade: pedra negra, ferro
enferrujado aparafusado por cima, carne crescendo pelas juntas, sangue
correndo em canaleta. O orgao no alto do coro ainda toca sozinho.

                               N (-Z)
              [RELICARIO]   [ CORO DO ORGAO ]  selo 3
                    |              |
   +-----------------------------C_NORTE------------------------------+
   |                                                                  |
[CISTERNA]  selo 1           [ SANTUARIO ]  <- saida             [GALERIA DOS
 de sangue                      |  (portao dos tres selos)        ENFORCADOS]
   |                            |                                     |
 C_CELAS --[celas]        [ NAVE DAS CORRENTES ] ------------- C_FORNALHA --[deposito]
   |       ---------------- (o centro) ---------------------          |
[OSSUARIO]                      |                               [FORNALHA] selo 2
   |                       [ANTECAMARA]                               |
   +---------C_OESTE------------+-------------C_LESTE-----------------+
                                |
                          C_SUL --[sacristia]
                                |
                          [VESTIBULO]  <- a red valve da chegada
                               S (+Z)

  - A NAVE e' o meio: tres portas (antecamara, ala oeste, ala leste) e o
    PORTAO DOS TRES SELOS no fundo norte, que guarda o santuario.
  - Os SELOS estao nas tres pontas: cisterna (noroeste), fornalha (leste) e o
    coro do orgao (norte). Em cada uma, entrar fecha as grades e o lugar
    cospe inimigos — a EMBOSCADA. Limpou, as grades abrem e o selo pode ser
    rompido. Os tres rompidos, o portao da nave sobe.
  - Duas voltas inteiras: oeste (ossuario -> celas -> cisterna -> norte) e
    leste (fornalha -> galeria -> norte), e a nave corta as duas ao meio.
    Qualquer ordem serve.
  - Becos com recompensa: sacristia, celas, relicario e deposito.

Medidas: corredor 4 m de largura e 4,2 de pe-direito (a camera de terceira
pessoa precisa de 2,6 no minimo e de largura pra ficar atras do jogador na
curva — ver o porao); salas de 6,5 a 14 m de altura.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import masmorra as MA  # noqa: E402

PE_CORREDOR = 4.2

# ==========================================================================
# SALAS E CORREDORES — corredores primeiro (a sala desenhada depois ganha a
# celula da boca do corredor).
# ==========================================================================

CORREDORES = [
    # nome,            x0,   z0,   x1,   z1,  teto,        tema
    ("c_sul",          63.0, 96.0, 67.0, 114.0, PE_CORREDOR, "pedra"),
    ("c_sacristia",    66.0, 102.0, 73.0, 105.0, 3.6,        "pedra"),
    ("c_nave",         62.0, 78.0, 68.0, 88.0, 5.0,          "pedra"),
    ("c_oeste",        32.0, 90.0, 54.0, 94.0, PE_CORREDOR, "pedra"),
    ("c_leste",        76.0, 90.0, 98.0, 94.0, PE_CORREDOR, "ferro"),
    ("c_celas",        20.0, 40.0, 24.0, 80.0, PE_CORREDOR, "pedra"),
    ("c_nave_oeste",   22.0, 60.0, 46.0, 64.0, PE_CORREDOR, "pedra"),
    ("c_nave_leste",   84.0, 60.0, 108.0, 64.0, PE_CORREDOR, "ferro"),
    ("c_fornalha",     106.0, 40.0, 110.0, 68.0, PE_CORREDOR, "ferro"),
    ("c_portao",       62.0, 34.0, 68.0, 48.0, 6.0,          "carne"),
    ("c_norte",        30.0, 4.0, 100.0, 8.0, PE_CORREDOR,  "pedra"),
    ("c_norte_oeste",  30.0, 4.0, 34.0, 16.0, PE_CORREDOR,  "pedra"),
    ("c_norte_leste",  96.0, 4.0, 100.0, 16.0, PE_CORREDOR, "ferro"),
    ("c_coro",         63.0, 0.0, 67.0, 6.0, 5.0,            "pedra"),
    ("c_relicario",    88.0, 0.0, 91.0, 6.0, 3.6,            "pedra"),
]

SALAS = [
    # nome,        x0,    z0,    x1,    z1,   teto,  tema,     cantos, chao
    ("vestibulo",  56.0,  112.0, 74.0,  126.0, 6.0,  "pedra",   2.0, None),
    ("sacristia",  72.0,  99.0,  80.0,  108.0, 4.5,  "osso",    1.0, None),
    ("antecamara", 52.0,  86.0,  78.0,  98.0,  7.0,  "pedra",   2.0, None),
    ("nave",       44.0,  46.0,  86.0,  80.0,  12.0, "pedra",   4.0, None),
    ("ossuario",   14.0,  78.0,  34.0,  100.0, 6.5,  "osso",    3.0, None),
    ("cela_1",     13.0,  52.0,  20.0,  57.0,  3.6,  "pedra",   0.0, None),
    ("cela_2",     13.0,  64.0,  20.0,  69.0,  3.6,  "pedra",   0.0, None),
    ("cisterna",   6.0,   14.0,  38.0,  42.0,  8.0,  "carne",   4.0, "sangue"),
    ("coro",       52.0,  -22.0, 78.0,  2.0,   14.0, "orgao",   3.0, None),
    ("relicario",  86.0,  -6.0,  94.0,  2.0,   4.5,  "osso",    1.0, None),
    ("galeria",    92.0,  14.0,  124.0, 42.0,  9.0,  "ferro",   4.0, None),
    ("deposito",   110.0, 50.0,  118.0, 58.0,  4.0,  "ferro",   0.0, None),
    ("fornalha",   96.0,  66.0,  122.0, 100.0, 9.0,  "fornalha", 3.0, None),
    ("santuario",  50.0,  12.0,  80.0,  36.0,  10.0, "carne",   3.0, None),
]

# Pilares com colisao (x, z, meia-largura). Na nave sao a COBERTURA: duas
# fileiras de tres, com o meio livre pra briga. Na galeria seguram as
# correntes dos enforcados; na fornalha, as tremonhas.
PILARES = [
    (52.0, 54.0, 1.1), (52.0, 63.0, 1.1), (52.0, 72.0, 1.1),
    (78.0, 54.0, 1.1), (78.0, 63.0, 1.1), (78.0, 72.0, 1.1),
    (100.0, 24.0, 0.9), (116.0, 24.0, 0.9), (100.0, 34.0, 0.9), (116.0, 34.0, 0.9),
    (104.0, 76.0, 1.0), (114.0, 76.0, 1.0), (104.0, 90.0, 1.0), (114.0, 90.0, 1.0),
    (60.0, 20.0, 0.9), (70.0, 20.0, 0.9), (60.0, 30.0, 0.9), (70.0, 30.0, 0.9),
    (20.0, 86.0, 0.8), (28.0, 86.0, 0.8), (20.0, 93.0, 0.8), (28.0, 93.0, 0.8),
]

# ==========================================================================
# AS PECAS DO JOGO
# ==========================================================================

# As duas red valves (`porta_red_valve.tscn`, +Z local = a frente). Giro em
# Y do no': 0 = olha pro +Z (sul), PI = olha pro -Z (norte).
RED_VALVE_ENTRADA = {"x": 65.0, "z": 126.0, "giro": math.pi}     # parede sul do vestibulo
RED_VALVE_SAIDA = {"x": 65.0, "z": 12.0, "giro": 0.0}            # parede norte do santuario

# Os tres selos: altar de ferro com o sigilo aceso. `sala` e' a da emboscada.
SELOS = [
    {"id": "selo_cisterna", "x": 10.5, "z": 28.0, "sala": "cisterna", "olha": (1.0, 0.0)},
    {"id": "selo_fornalha", "x": 118.0, "z": 83.0, "sala": "fornalha", "olha": (-1.0, 0.0)},
    {"id": "selo_coro", "x": 65.0, "z": -15.0, "sala": "coro", "olha": (0.0, 1.0)},
]

# As grades que descem nas emboscadas, uma por boca de sala.
# (eixo da grade, coordenada do plano, a0, a1): "x" = a grade corre em X no
# plano z; "z" = corre em Z no plano x.
GRADES = {
    "cisterna": [("x", 43.0, 20.0, 24.0), ("x", 13.0, 30.0, 34.0)],
    "fornalha": [("x", 65.0, 106.0, 110.0), ("z", 95.0, 90.0, 94.0)],
    "coro": [("x", 2.6, 63.0, 67.0)],
}
# Quantos inimigos cada emboscada cospe (alem dos lekrosos), por capitulo
# minimo 3. Vem em ondas de dois.
EMBOSCADA_ONDAS = {"cisterna": 2, "fornalha": 2, "coro": 3}

# O portao dos tres selos: no corredor do santuario.
PORTAO = ("x", 45.0, 62.0, 68.0)

# ==========================================================================
# INIMIGOS, LEKROSOS E ITENS — posicoes postas a mao, salas inteiras
# ==========================================================================

# Inimigos comuns (o tipo sai do capitulo no jogo). Nascem por PROXIMIDADE
# (ver `inferno_5.gd`): o .glb da criatura pesa, e um mapa fechado esconde
# quem esta' na sala do lado.
INIMIGOS = [
    ("antecamara", 58.0, 90.0), ("nave", 56.0, 58.0), ("nave", 74.0, 68.0),
    ("nave", 65.0, 52.0), ("ossuario", 24.0, 82.0), ("c_celas", 22.0, 50.0),
    ("galeria", 108.0, 20.0), ("galeria", 108.0, 38.0), ("galeria", 120.0, 30.0),
    ("c_norte", 48.0, 6.0), ("c_norte", 84.0, 6.0), ("deposito", 114.0, 54.0),
    ("c_nave_leste", 96.0, 62.0), ("c_oeste", 42.0, 92.0),
]

# Lekrosos: id, sala, posicao, ronda (corredor que ele patrulha).
LEKROSOS = [
    ("i5_lek_1", 65.0, 104.0, [(65.0, 99.0), (65.0, 110.0)]),
    ("i5_lek_2", 18.0, 96.0, [(18.0, 82.0), (30.0, 96.0)]),
    ("i5_lek_3", 16.0, 54.5, []),
    ("i5_lek_4", 16.0, 66.5, []),
    ("i5_lek_5", 38.0, 62.0, [(26.0, 62.0), (42.0, 62.0)]),
    ("i5_lek_6", 108.0, 52.0, [(108.0, 44.0), (108.0, 64.0)]),
    ("i5_lek_7", 90.0, -2.0, []),
    ("i5_lek_8", 76.0, 6.0, [(40.0, 6.0), (92.0, 6.0)]),
    ("i5_lek_9", 86.0, 92.0, [(80.0, 92.0), (94.0, 92.0)]),
    ("i5_lek_10", 76.0, 92.0, []),
]

# Itens: (sala, x, z, tipo). Tipo "municao" gira entre as armas que ele tem
# (no jogo); "seringa" = sangue; "seringa_magia".
ITENS = [
    # vestibulo e caminho
    ("vestibulo", 70.0, 122.0, "municao"),
    ("c_sul", 64.2, 100.0, "seringa"),
    # sacristia (beco): o primeiro premio
    # (2026-12-07: itens espalhados — sala pequena leva dois, em quinas
    # opostas; nunca dois a menos de ~7 m)
    ("sacristia", 73.5, 100.5, "municao"), ("sacristia", 78.5, 106.5, "seringa_magia"),
    # antecamara
    ("antecamara", 54.5, 88.5, "municao"), ("antecamara", 68.0, 92.0, "seringa"),
    # ala oeste
    ("c_oeste", 36.0, 91.0, "municao"),
    ("ossuario", 16.5, 98.0, "seringa"), ("ossuario", 31.5, 80.5, "municao"),
    ("ossuario", 24.0, 98.0, "municao"),
    ("cela_1", 15.0, 54.5, "seringa"),
    ("cela_2", 15.0, 66.5, "municao"),
    ("c_nave_oeste", 32.0, 61.0, "municao"),
    # cisterna
    ("cisterna", 12.0, 18.0, "seringa"), ("cisterna", 34.0, 38.0, "municao"),
    ("cisterna", 34.0, 18.0, "municao"),
    # norte
    ("c_norte", 40.0, 5.0, "municao"), ("c_norte", 58.0, 7.0, "seringa"),
    ("relicario", 87.5, -4.5, "municao"), ("relicario", 92.5, 0.5, "seringa_magia"),
    ("coro", 55.0, -19.0, "municao"), ("coro", 75.0, -19.0, "seringa"),
    # ala leste
    ("galeria", 95.0, 17.0, "municao"), ("galeria", 121.0, 39.0, "seringa"),
    ("galeria", 121.0, 17.0, "municao"),
    ("c_fornalha", 107.0, 46.0, "municao"),
    ("deposito", 111.5, 51.5, "municao"), ("deposito", 116.5, 56.5, "seringa"),
    ("fornalha", 99.0, 69.0, "municao"), ("fornalha", 119.0, 97.0, "seringa"),
    ("fornalha", 99.0, 97.0, "municao"),
    ("c_leste", 90.0, 93.0, "municao"),
    # nave (a cobertura dos pilares)
    ("nave", 50.0, 54.0, "municao"), ("nave", 80.0, 72.0, "municao"),
    ("nave", 80.0, 54.0, "seringa"), ("nave", 50.0, 72.0, "municao"),
    ("c_nave_leste", 88.0, 63.0, "municao"),
    # o santuario: o premio de quem rompeu os tres selos
    ("santuario", 56.0, 15.0, "seringa"), ("santuario", 74.0, 15.0, "seringa"),
    ("santuario", 56.0, 33.0, "municao"), ("santuario", 74.0, 33.0, "municao"),
    ("santuario", 65.0, 26.0, "seringa_magia"),
]

# Onde o terror acontece de longe: fundos de corredor em que um par de olhos
# acende, e as salas em que a luz cai de vez em quando.
OLHOS = [(65.0, 98.0), (22.0, 44.0), (34.0, 6.0), (96.0, 6.0), (108.0, 44.0),
         (24.0, 62.0), (106.0, 62.0), (42.0, 92.0), (88.0, 92.0)]


def montar():
    p = MA.Planta()
    for (nome, x0, z0, x1, z1, teto, tema) in CORREDORES:
        p.corredor(nome, x0, z0, x1, z1, teto, tema)
    for (nome, x0, z0, x1, z1, teto, tema, cantos, chao) in SALAS:
        p.sala(nome, x0, z0, x1, z1, teto, tema, cantos=cantos, chao=chao)
    for (x, z, r) in PILARES:
        p.bloquear(x - r, z - r, x + r, z + r, folga=0.5)
    for s in SELOS:
        p.bloquear(s["x"] - 1.0, s["z"] - 1.0, s["x"] + 1.0, s["z"] + 1.0, folga=0.3)
    return p


def sala_de(planta, x, z):
    c = planta.celula(x, z)
    return c["sala"] if c else ""


def conferir(planta=None):
    planta = planta or montar()
    erros = []
    partes = MA.ilhas(set(planta.celulas))
    if len(partes) > 1:
        erros.append("planta em %d pedacos (%s)" % (len(partes), ", ".join(str(len(x)) for x in partes)))
    nav = planta.navegaveis()
    partes_nav = MA.ilhas(nav)
    if len(partes_nav) > 1:
        for extra in partes_nav[1:]:
            a = next(iter(extra))
            erros.append("navmesh partido: ilha de %d perto de x=%.1f z=%.1f" % (len(extra), a[0] + 0.5, a[1] + 0.5))
    principal = partes_nav[0] if partes_nav else set()

    def no_nav(x, z, nome):
        if (int(math.floor(x)), int(math.floor(z))) not in principal:
            erros.append("%s em (%.1f, %.1f) fora do navmesh" % (nome, x, z))

    for (sala, x, z) in INIMIGOS:
        no_nav(x, z, "inimigo de " + sala)
    for (ident, x, z, ronda) in LEKROSOS:
        no_nav(x, z, ident)
        for (rx, rz) in ronda:
            no_nav(rx, rz, ident + " (ronda)")
    for i, (sala, x, z, tipo) in enumerate(ITENS):
        for (s2, x2, z2, _t2) in ITENS[i + 1:]:
            if math.hypot(x - x2, z - z2) < 6.5:
                erros.append("itens colados: %s (%.1f, %.1f) e %s (%.1f, %.1f)" % (sala, x, z, s2, x2, z2))
    for (sala, x, z, tipo) in ITENS:
        if not planta.aberta(x, z):
            erros.append("item de %s em (%.1f, %.1f) fora da planta" % (sala, x, z))
        elif sala_de(planta, x, z) != sala:
            erros.append("item marcado em %s caiu em %s (%.1f, %.1f)" % (sala, sala_de(planta, x, z), x, z))
    for s in SELOS:
        if sala_de(planta, s["x"], s["z"]) != s["sala"]:
            erros.append("%s fora da sala %s" % (s["id"], s["sala"]))
    for (x, z) in OLHOS:
        if not planta.aberta(x, z):
            erros.append("olhos em (%.1f, %.1f) fora da planta" % (x, z))
    # a frente das red valves tem de ser chao
    for (nome, rv) in (("entrada", RED_VALVE_ENTRADA), ("saida", RED_VALVE_SAIDA)):
        fz = 3.2 if abs(rv["giro"]) < 0.1 else -3.2
        if not planta.aberta(rv["x"], rv["z"] + fz):
            erros.append("a chegada da red valve de %s cai fora" % nome)
    return erros


if __name__ == "__main__":
    pl = montar()
    x0, z0, x1, z1 = pl.limites()
    print("== inferno 5 ==")
    print("  %d celulas abertas, recorte x %.0f..%.0f z %.0f..%.0f" % (len(pl.celulas), x0, x1, z0, z1))
    print("  %d salas, %d faces de parede, %d navegaveis"
          % (len(pl.salas), len(pl.faces_de_parede()), len(pl.navegaveis())))
    erros = conferir(pl)
    for e in erros:
        print("  !! " + e)
    if not erros:
        print("  planta ok")
