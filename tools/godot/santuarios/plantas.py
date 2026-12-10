"""As plantas dos TRÊS SANTUÁRIOS DAS AURAS (2026-12-10).

Pedido: três mapas fechados com a mesma ideia do inferno 5 (três selos com
emboscada, o portão que só abre com os três, o prêmio no fim — aqui o
PÚLPITO com uma aura nova), mas cada um num lugar completamente diferente e
"mais criativo ainda", com mais de um andar, rampa, coisa que impulsiona pra
cima, "coisas que remetem a mapas de Doom". Entra-se por um portal PEQUENO no
meio de um inferno; um portal pequeno igual leva de volta (o da chegada e o
do altar).

    FORJA AFOGADA (aura de fogo)   inferno 1   andares -4, 0, +2, +5
    TORRE DO RAIO (aura de luz)    inferno 3   andares 0, +6, +12
    POÇO GELADO   (aura de gelo)   inferno 4   andares 0, -5, -10

Coordenadas em metros (x pra leste, z pra SUL, y pra cima). Corredores
primeiro, salas depois (quem vem depois ganha a célula).
"""

import math

PE = 4.2          # pé-direito dos corredores


# ==========================================================================
# A FORJA AFOGADA — aura de fogo (portal no meio do inferno 1)
#
#                 [BASE DO IMPULSOR]-4 ==(impulsor)==> [CÂMARA DOS FOLES]+2  selo 3
#                        |                              [ALTAR DA BRASA] 0
#                   c_escoria -4                          |portão|
#                        |                    rampa +2->0 |
#   [CELA]  -  [FOSSO DAS ESCÓRIAS]-4 <=rampa= [SALÃO DO CADINHO] 0 ==elevador==> [PASSARELA]+5 selo 2
#   selo 1          (o fundo)                    |                                   ||rampa +5->0
#                                           c_chegada                              c_volta
#                                       [CHEGADA] 0 ----------------------------------+
#
# O salão tem dois canais de BRASA no chão (queimam quem pisa) com uma ponte
# no meio, de frente pro portão; o cadinho gigante no centro.
# ==========================================================================
def forja(P):
    p = P()
    # corredores e rampas
    p.corredor3("c_chegada", 46, 74, 50, 86, 0.0, PE, "basalto")
    p.corredor3("c_portao", 44, 30, 52, 40, 0.0, 6.0, "ferro")
    p.rampa("r_fosso", 10, 54, 26, 58, "x", -4.0, 0.0, PE, "basalto")
    p.corredor3("c_escoria", -4, 24, 0, 44, -4.0, PE, "escoria")
    p.rampa("r_foles", 28, 30, 32, 38, "z", 2.0, 0.0, PE, "ferro")
    p.corredor3("c_foles", 28, 38, 32, 40, 0.0, PE, "ferro")
    p.rampa("r_bigornas", 82, 70, 86, 90, "z", 5.0, 0.0, PE, "ferro")
    p.corredor3("c_volta", 56, 90, 86, 94, 0.0, PE, "basalto")
    p.poco("poco_elevador", 70, 50, 74, 54, 0.0, 5.0, 13.0, "ferro")
    # salas
    p.sala3("chegada", 40, 86, 56, 100, 0.0, 6.5, "basalto", cantos=2.0)
    p.sala3("deposito", 30, 88, 40, 96, 0.0, 4.5, "ferro")
    p.sala3("cadinho", 26, 40, 70, 74, 0.0, 14.0, "basalto", cantos=4.0)
    p.sala3("fosso", -14, 44, 10, 70, -4.0, 5.0, "escoria", cantos=3.0)
    p.sala3("cela", -6, 70, 2, 78, -4.0, -0.2, "escoria")
    p.sala3("base_impulsor", -8, 14, 4, 24, -4.0, 8.0, "escoria", cantos=1.0)
    p.sala3("foles", 4, 8, 34, 30, 2.0, 12.0, "ferro", cantos=3.0)
    p.sala3("passarela", 74, 36, 96, 70, 5.0, 13.0, "ferro", cantos=3.0)
    p.sala3("altar", 36, 8, 60, 30, 0.0, 12.0, "brasa", cantos=3.0)
    # os canais de brasa do salão (chão que queima; a ponte no meio)
    for (x0, x1) in ((30, 44), (52, 66)):
        for i in range(x0, x1):
            for j in (46, 47):
                c = p.celulas.get((i, j))
                if c:
                    c["chao"] = "lava"
    # o cadinho no meio do salão e as colunas
    p.bloquear(44, 54, 52, 62, folga=0.6)
    return p


FORJA = {
    "id": "forja",
    "aura": "fogo",
    "cena": "res://scenes/stages/santuarios/forja_afogada.tscn",
    "nome_mapa": "MAP_NOME_FORJA",
    "volta": {"cena": "res://scenes/stages/inferno/inferno.tscn", "ponto": "portal_santuario/chegada"},
    "chegada": {"x": 48.0, "y": 0.0, "z": 97.5, "frente": [0.0, -1.0]},
    "portal_altar": {"x": 48.0, "y": 0.0, "z": 10.0, "frente": [0.0, 1.0]},
    "pulpito": [48.0, 0.0, 16.0],
    "player": [48.0, 1.05, 93.0],
    "selos": [
        {"id": "selo_fosso", "x": -10.0, "z": 57.0, "y": -4.0, "sala": "fosso", "olha": [1.0, 0.0]},
        {"id": "selo_passarela", "x": 92.0, "z": 53.0, "y": 5.0, "sala": "passarela", "olha": [-1.0, 0.0]},
        {"id": "selo_foles", "x": 10.0, "z": 12.0, "y": 2.0, "sala": "foles", "olha": [0.0, 1.0]},
    ],
    "grades": {
        "fosso": [["z", 10.0, 54.0, 58.0, -4.0], ["x", 44.0, -4.0, 0.0, -4.0], ["x", 70.0, -6.0, 2.0, -4.0]],
        "passarela": [["z", 74.0, 50.0, 54.0, 5.0], ["x", 70.0, 82.0, 86.0, 5.0]],
        "foles": [["z", 4.0, 14.0, 24.0, 2.0], ["x", 30.0, 28.0, 32.0, 2.0]],
    },
    "ondas": {"fosso": 2, "passarela": 2, "foles": 3},
    "portao": ["x", 38.0, 44.0, 52.0, 0.0],
    "sigilos": [[46.2, 6.8, 40.3], [48.0, 6.8, 40.3], [49.8, 6.8, 40.3]],
    "centro_sigilos": [48.0, 6.8, 40.3],
    "elevadores": [{"nome": "elevador", "x0": 70.0, "z0": 50.0, "x1": 74.0, "z1": 54.0, "y0": 0.0, "y1": 5.0}],
    "impulsores": [{"nome": "impulsor", "x": -1.0, "y": -4.0, "z": 19.0, "ate": [9.0, 2.0, 19.0], "altura": 3.0}],
    "danos": [{"x0": 30.0, "z0": 46.0, "x1": 44.0, "z1": 48.0, "y": 0.0, "dano": 6},
              {"x0": 52.0, "z0": 46.0, "x1": 66.0, "z1": 48.0, "y": 0.0, "dano": 6}],
    "inimigos": [("cadinho", 34.0, 66.0, 0.0), ("cadinho", 62.0, 60.0, 0.0), ("cadinho", 40.0, 50.0, 0.0),
                 ("fosso", -2.0, 50.0, -4.0), ("fosso", 0.0, 64.0, -4.0),
                 ("passarela", 82.0, 44.0, 5.0), ("passarela", 88.0, 64.0, 5.0),
                 ("foles", 20.0, 16.0, 2.0), ("foles", 26.0, 24.0, 2.0),
                 ("c_volta", 70.0, 92.0, 0.0), ("c_escoria", -2.0, 32.0, -4.0)],
    "lekrosos": [("sa_forja_lek_1", 34.0, 92.0, 0.0, []), ("sa_forja_lek_2", -2.0, 74.0, -4.0, [])],
    "itens": [("chegada", 54.0, 96.0, 0.0, "municao"), ("deposito", 32.0, 90.0, 0.0, "municao"),
              ("deposito", 38.0, 94.0, 0.0, "seringa"), ("cela", -4.0, 76.0, -4.0, "seringa_magia"),
              ("cela", 0.0, 76.0, -4.0, "municao"), ("passarela", 94.0, 40.0, 5.0, "municao"),
              ("foles", 6.0, 28.0, 2.0, "seringa"), ("cadinho", 68.0, 72.0, 0.0, "municao"),
              ("base_impulsor", -6.0, 16.0, -4.0, "municao")],
    "olhos": [(-2.0, 26.0, -4.0), (84.0, 88.0, 0.0), (48.0, 76.0, 0.0), (30.0, 39.0, 0.0), (-12.0, 46.0, -4.0)],
    "musica": "res://assets/sounds/musicas/orgao_gotico.ogg",
}


# ==========================================================================
# A TORRE DO RAIO — aura de luz (portal no meio do inferno 3)
#
#              [BOBINAS]+6 ==elevador==> |portão| [COROA DA TORRE]+12 (o altar)
#                  |  selo 2
#              c_bobinas +6
#   galeria +6 ================================= patamar +6
#      |                                              || rampa +6 -> 0 (aberta pro átrio)
#   [GERADORES]0 - c - [   ÁTRIO   0   (impulsor pra galeria)  ]       [SUBESTAÇÃO]0 selo 3
#    selo 1                       |                                     | c_sub2
#     |                       c_chegada                                 |
#   c_geradores -- c_sul ---- [CHEGADA] 0 ------------ c_sub -----------+
#
# O átrio é um poço de 24 m de altura: a galeria corre em volta lá em cima e
# a rampa sobe pela parede leste sem parapeito (cai-se dela). O impulsor no
# meio do átrio joga o Maycow direto na galeria do oeste.
# ==========================================================================
def torre(P):
    p = P()
    p.corredor3("c_chegada", 46, 80, 50, 86, 0.0, PE, "aco")
    p.corredor3("c_sul", 20, 86, 40, 90, 0.0, PE, "concreto")
    p.corredor3("c_geradores", 20, 76, 24, 86, 0.0, PE, "concreto")
    p.corredor3("c_ger_atrio", 28, 64, 30, 68, 0.0, PE, "aco")
    p.corredor3("c_sub", 56, 90, 74, 94, 0.0, PE, "concreto")
    p.corredor3("c_sub2", 70, 80, 74, 90, 0.0, PE, "concreto")
    p.corredor3("c_bobinas", 46, 34, 50, 44, 6.0, PE, "aco")
    p.poco("poco_elevador", 62, 20, 66, 26, 6.0, 12.0, 22.0, "aco")
    p.sala3("chegada", 40, 86, 56, 104, 0.0, 7.0, "concreto", cantos=2.0)
    p.sala3("geradores", 10, 56, 28, 76, 0.0, 9.0, "concreto", cantos=2.0)
    p.sala3("atrio", 30, 44, 66, 80, 0.0, 24.0, "aco", cantos=3.0)
    # a galeria lá em cima (+6) e o patamar onde a rampa chega
    p.sala3("galeria_oeste", 30, 44, 36, 56, 6.0, 24.0, "aco", corredor=True)
    p.sala3("galeria_norte", 30, 44, 66, 50, 6.0, 24.0, "aco", corredor=True)
    p.sala3("patamar", 60, 50, 66, 56, 6.0, 24.0, "aco", corredor=True)
    p.rampa("r_espiral", 62, 56, 66, 80, "z", 6.0, 0.0, 18.0, "aco")
    p.sala3("subestacao", 70, 54, 92, 80, 0.0, 10.0, "concreto", cantos=2.0)
    p.sala3("bobinas", 34, 12, 62, 34, 6.0, 18.0, "aco", cantos=3.0)
    p.sala3("coroa", 66, 12, 90, 34, 12.0, 22.0, "raio", cantos=3.0)
    # as bobinas de tesla (pé no chão: tira do navmesh)
    for (x, z) in ((40.0, 18.0), (56.0, 18.0), (40.0, 28.0), (56.0, 28.0)):
        p.bloquear(x - 1, z - 1, x + 1, z + 1, folga=0.5)
    for (x, z) in ((76.0, 62.0), (86.0, 72.0)):
        p.bloquear(x - 1, z - 1, x + 1, z + 1, folga=0.5)
    return p


TORRE = {
    "id": "torre",
    "aura": "luz",
    "cena": "res://scenes/stages/santuarios/torre_do_raio.tscn",
    "nome_mapa": "MAP_NOME_TORRE",
    "volta": {"cena": "res://scenes/stages/inferno_3/inferno_3.tscn", "ponto": "portal_santuario/chegada"},
    "chegada": {"x": 48.0, "y": 0.0, "z": 101.5, "frente": [0.0, -1.0]},
    "portal_altar": {"x": 87.5, "y": 12.0, "z": 23.0, "frente": [-1.0, 0.0]},
    "pulpito": [80.0, 12.0, 23.0],
    "player": [48.0, 1.05, 97.0],
    "selos": [
        {"id": "selo_geradores", "x": 13.0, "z": 66.0, "y": 0.0, "sala": "geradores", "olha": [1.0, 0.0]},
        {"id": "selo_bobinas", "x": 48.0, "z": 15.0, "y": 6.0, "sala": "bobinas", "olha": [0.0, 1.0]},
        {"id": "selo_subestacao", "x": 89.0, "z": 67.0, "y": 0.0, "sala": "subestacao", "olha": [-1.0, 0.0]},
    ],
    "grades": {
        "geradores": [["z", 28.0, 64.0, 68.0, 0.0], ["x", 76.0, 20.0, 24.0, 0.0]],
        "bobinas": [["x", 34.0, 46.0, 50.0, 6.0], ["z", 62.0, 20.0, 26.0, 6.0]],
        "subestacao": [["x", 80.0, 70.0, 74.0, 0.0]],
    },
    "ondas": {"geradores": 2, "bobinas": 3, "subestacao": 2},
    "portao": ["z", 66.0, 20.0, 26.0, 12.0],
    "sigilos": [[65.8, 17.0, 21.2, -1.5708], [65.8, 17.0, 23.0, -1.5708], [65.8, 17.0, 24.8, -1.5708]],
    "centro_sigilos": [65.8, 17.0, 23.0],
    "elevadores": [{"nome": "elevador", "x0": 62.0, "z0": 20.0, "x1": 66.0, "z1": 26.0, "y0": 6.0, "y1": 12.0}],
    "impulsores": [{"nome": "impulsor", "x": 42.0, "y": 0.0, "z": 60.0, "ate": [33.0, 6.0, 52.0], "altura": 3.0}],
    "danos": [],
    "inimigos": [("atrio", 40.0, 70.0, 0.0), ("atrio", 56.0, 64.0, 0.0), ("atrio", 48.0, 54.0, 0.0),
                 ("geradores", 18.0, 62.0, 0.0), ("geradores", 20.0, 72.0, 0.0),
                 ("subestacao", 80.0, 60.0, 0.0), ("subestacao", 84.0, 76.0, 0.0),
                 ("bobinas", 44.0, 24.0, 6.0), ("bobinas", 54.0, 22.0, 6.0),
                 ("galeria_norte", 52.0, 47.0, 6.0), ("c_sul", 28.0, 88.0, 0.0)],
    "lekrosos": [("sa_torre_lek_1", 22.0, 82.0, 0.0, []), ("sa_torre_lek_2", 34.0, 47.0, 6.0, [])],
    "itens": [("chegada", 54.0, 102.0, 0.0, "municao"), ("chegada", 42.0, 88.0, 0.0, "seringa"),
              ("geradores", 12.0, 58.0, 0.0, "municao"), ("subestacao", 90.0, 56.0, 0.0, "seringa_magia"),
              ("galeria_oeste", 32.0, 46.0, 6.0, "municao"), ("bobinas", 36.0, 14.0, 6.0, "seringa"),
              ("patamar", 64.0, 52.0, 6.0, "municao"), ("atrio", 64.0, 78.0, 0.0, "municao")],
    "olhos": [(22.0, 84.0, 0.0), (48.0, 36.0, 6.0), (68.0, 68.0, 0.0), (29.0, 66.0, 0.0)],
    "musica": "res://assets/sounds/musicas/orgao_gotico.ogg",
}


# ==========================================================================
# O POÇO GELADO — aura de gelo (portal no meio do inferno 4)
#
#  [ESTALACTITES]0 selo 1 - c - [CHEGADA] 0
#                                  || rampa 0 -> -5
#   [CRIPTA]-10 <-(cai)- [  GALERIA CONGELADA  -5  ] - c - [LAGO CONGELADO]-5 selo 2
#    selo 3  =(gêiser)=>      |elevador -5 -> -10|
#                         |portão| [SANTUÁRIO DO GELO] -10 (o altar)
#
# Desce-se o tempo todo. A cripta fica 5 m abaixo da galeria, colada nela: o
# jeito de entrar é CAIR; o de sair é o gêiser de ar gelado que joga o Maycow
# de volta pra galeria. O elevador do fundo leva ao portão do santuário.
# ==========================================================================
def poco(P):
    p = P()
    p.corredor3("c_estal", 30, 90, 40, 94, 0.0, PE, "gelo")
    p.rampa("r_descida", 46, 66, 50, 86, "z", -5.0, 0.0, PE, "gelo")
    p.corredor3("c_lago", 68, 48, 72, 52, -5.0, PE, "gelo")
    p.poco("poco_elevador", 44, 28, 50, 34, -10.0, -5.0, 4.0, "gelo")
    p.sala3("chegada", 40, 86, 56, 100, 0.0, 6.5, "rocha_gelo", cantos=2.0)
    p.sala3("estalactites", 8, 80, 30, 102, 0.0, 10.0, "rocha_gelo", cantos=3.0)
    p.sala3("galeria", 28, 34, 68, 66, -5.0, 4.0, "gelo", cantos=3.0)
    p.sala3("lago", 72, 36, 96, 66, -5.0, 2.0, "gelo", cantos=3.0, chao="lago")
    p.sala3("cripta", 4, 34, 28, 58, -10.0, -2.0, "rocha_gelo", cantos=2.0)
    p.sala3("santuario", 38, 8, 58, 28, -10.0, 2.0, "cristal", cantos=3.0)
    # colunas de gelo da galeria e as estalactites que chegam ao chão
    for (x, z) in ((36.0, 42.0), (60.0, 42.0), (36.0, 58.0), (60.0, 58.0)):
        p.bloquear(x - 1, z - 1, x + 1, z + 1, folga=0.5)
    for (x, z) in ((16.0, 88.0), (22.0, 96.0), (14.0, 98.0)):
        p.bloquear(x - 0.8, z - 0.8, x + 0.8, z + 0.8, folga=0.5)
    return p


POCO = {
    "id": "poco",
    "aura": "gelo",
    "cena": "res://scenes/stages/santuarios/poco_gelado.tscn",
    "nome_mapa": "MAP_NOME_POCO",
    "volta": {"cena": "res://scenes/stages/inferno_4/inferno_4.tscn", "ponto": "portal_santuario/chegada"},
    "chegada": {"x": 48.0, "y": 0.0, "z": 97.5, "frente": [0.0, -1.0]},
    "portal_altar": {"x": 48.0, "y": -10.0, "z": 10.0, "frente": [0.0, 1.0]},
    "pulpito": [48.0, -10.0, 16.0],
    "player": [48.0, 1.05, 93.0],
    "selos": [
        {"id": "selo_estalactites", "x": 11.0, "z": 91.0, "y": 0.0, "sala": "estalactites", "olha": [1.0, 0.0]},
        {"id": "selo_lago", "x": 92.0, "z": 51.0, "y": -5.0, "sala": "lago", "olha": [-1.0, 0.0]},
        {"id": "selo_cripta", "x": 8.0, "z": 46.0, "y": -10.0, "sala": "cripta", "olha": [1.0, 0.0]},
    ],
    "grades": {
        "estalactites": [["z", 30.0, 90.0, 94.0, 0.0]],
        "lago": [["z", 72.0, 48.0, 52.0, -5.0]],
        "cripta": [],
    },
    "ondas": {"estalactites": 2, "lago": 2, "cripta": 3},
    "portao": ["x", 28.0, 44.0, 50.0, -10.0],
    "sigilos": [[45.2, -1.0, 34.3], [47.0, -1.0, 34.3], [48.8, -1.0, 34.3]],
    "centro_sigilos": [47.0, -1.0, 34.3],
    "elevadores": [{"nome": "elevador", "x0": 44.0, "z0": 28.0, "x1": 50.0, "z1": 34.0, "y0": -10.0, "y1": -5.0}],
    "impulsores": [{"nome": "geiser", "x": 24.0, "y": -10.0, "z": 44.0, "ate": [31.0, -5.0, 44.0], "altura": 1.0}],
    "danos": [],
    "inimigos": [("galeria", 40.0, 50.0, -5.0), ("galeria", 56.0, 46.0, -5.0), ("galeria", 50.0, 60.0, -5.0),
                 ("estalactites", 18.0, 84.0, 0.0), ("estalactites", 24.0, 100.0, 0.0),
                 ("lago", 80.0, 44.0, -5.0), ("lago", 86.0, 60.0, -5.0),
                 ("cripta", 12.0, 40.0, -10.0), ("cripta", 18.0, 52.0, -10.0),
                 ("chegada", 44.0, 90.0, 0.0)],
    "lekrosos": [("sa_poco_lek_1", 34.0, 92.0, 0.0, []), ("sa_poco_lek_2", 64.0, 62.0, -5.0, [])],
    "itens": [("chegada", 54.0, 96.0, 0.0, "municao"), ("estalactites", 10.0, 100.0, 0.0, "seringa"),
              ("estalactites", 26.0, 82.0, 0.0, "municao"), ("galeria", 30.0, 64.0, -5.0, "municao"),
              ("lago", 94.0, 38.0, -5.0, "seringa_magia"), ("cripta", 6.0, 56.0, -10.0, "municao"),
              ("cripta", 26.0, 36.0, -10.0, "seringa"), ("galeria", 66.0, 36.0, -5.0, "municao")],
    "olhos": [(35.0, 92.0, 0.0), (70.0, 50.0, -5.0), (48.0, 68.0, -2.0), (6.0, 36.0, -10.0)],
    "musica": "res://assets/sounds/musicas/orgao_gotico.ogg",
}

SANTUARIOS = [(FORJA, forja), (TORRE, torre), (POCO, poco)]
