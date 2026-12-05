# -*- coding: utf-8 -*-
"""As medidas de cada criatura (lidas pelo `montar.py`).

Pontos no espaco do .glb IMPORTADO no Blender (Z pra cima, frente no -Y, +X
e' a ESQUERDA do bicho), medidos em render ortografico com grade de 10 cm
(Red-Valve-Blender/_analise_novos/<nome>_g{F,L,T}_grade.png). Os ".L" ganham
o ".R" espelhado. `refino`: raio (no espaco FINAL, metros) em que a junta e'
puxada pro centro da carne.

    altura   altura final em metros (a malha inteira, do pe' ao topo)
    centro   (x, y) do .glb que vira a origem (o meio do corpo, nao da caixa)
    forcar   {osso: raio da capsula em m} (ver criatura_lib.forcar)
    flex     espessura fina (m), comprimento ate' o balanco cheio (m) e zonas
"""

ENEMIES = "red-valve/assets/3d_model/enemies"

CRIATURAS = {
    # ------------------------------------------------------------ BIZENTTY
    # Isopode blindado do tamanho de um bezerro: cabeca numa gaiola de osso
    # com luz azul dentro, asas de morcego nas costas e seis patas. Frente no
    # -Y; o corpo desce da cabeca (alta) pra cauda (baixa).
    "bizentty": {
        "arquivo": ENEMIES + "/bizentty.glb",
        "altura": 1.45,
        "tris": 40000,
        "voxel": 0.012,
        "centro": (0.0, 0.0),
        "ossos": [
            ("torax", None, (0.0, -0.08, 0.02), (0.0, -0.34, 0.10)),
            ("cabeca", "torax", (0.0, -0.34, 0.10), (0.0, -0.66, 0.12)),
            ("abdomen_1", "torax", (0.0, -0.08, 0.02), (0.0, 0.26, -0.07)),
            ("abdomen_2", "abdomen_1", (0.0, 0.26, -0.07), (0.0, 0.64, -0.19)),
            ("asa_1.L", "torax", (0.20, -0.22, 0.22), (0.55, -0.20, 0.45)),
            ("asa_2.L", "asa_1.L", (0.55, -0.20, 0.45), (0.95, -0.20, 0.50)),
            ("pata_f1.L", "torax", (0.14, -0.38, -0.12), (0.30, -0.50, -0.12)),
            ("pata_f2.L", "pata_f1.L", (0.30, -0.50, -0.12), (0.37, -0.60, -0.50)),
            ("pata_m1.L", "torax", (0.18, -0.06, -0.15), (0.50, -0.06, -0.12)),
            ("pata_m2.L", "pata_m1.L", (0.50, -0.06, -0.12), (0.64, -0.06, -0.55)),
            ("pata_t1.L", "abdomen_1", (0.16, 0.30, -0.20), (0.38, 0.42, -0.15)),
            ("pata_t2.L", "pata_t1.L", (0.38, 0.42, -0.15), (0.42, 0.50, -0.53)),
        ],
        "refino": {},
        "forcar": {},
        "flex": {"fino": 0.035, "comprimento": 0.30, "zonas": []},
        "pose_teste": {
            "pata_f1.L": [((0, -1, 0), 35)], "pata_m1.R": [((0, 1, 0), 30)],
            "pata_t2.L": [((0, -1, 0), 40)],
            "asa_1.L": [((0, -1, 0), 40)], "asa_1.R": [((0, 1, 0), -30)],
            "cabeca": [((1, 0, 0), 25)], "abdomen_2": [((1, 0, 0), -40)],
        },
    },
}

# ------------------------------------------------------------------ RUKIST
# Demonio bipede de perna invertida (digitigrado), cabeca de tentaculos, asas
# de morcego. A direita (-X) segura a LAMINA serrilhada e ainda tem garras; a
# esquerda e' so' garra, comprida. Inclinado pra frente, pes pra tras do
# tronco (o centro do corpo nao e' o da caixa). NAO e' simetrico: tudo medido.
CRIATURAS["rukist"] = {
    "arquivo": ENEMIES + "/rukist.glb",
    "altura": 2.2,
    "tris": 40000,
    "voxel": 0.014,
    "centro": (0.15, 0.18),
    "ossos": [
        ("quadril", None, (0.12, 0.15, -0.13), (0.12, 0.10, 0.05)),
        ("peito", "quadril", (0.12, 0.10, 0.05), (0.12, 0.02, 0.28)),
        ("pescoco", "peito", (0.12, 0.02, 0.28), (0.12, -0.12, 0.33)),
        ("cabeca", "pescoco", (0.12, -0.12, 0.33), (0.12, -0.38, 0.28)),
        ("braco.R", "peito", (-0.15, 0.12, 0.22), (-0.45, 0.15, 0.13)),
        ("antebraco.R", "braco.R", (-0.45, 0.15, 0.13), (-0.66, 0.17, 0.05)),
        ("garra.R", "antebraco.R", (-0.66, 0.17, 0.05), (-0.80, 0.15, 0.00)),
        ("espada.R", "antebraco.R", (-0.50, 0.10, -0.08), (-0.93, -0.36, -0.47)),
        ("braco.L", "peito", (0.33, 0.15, 0.20), (0.62, 0.12, 0.08)),
        ("antebraco.L", "braco.L", (0.62, 0.12, 0.08), (0.77, 0.02, -0.22)),
        ("garra.L", "antebraco.L", (0.77, 0.02, -0.22), (0.84, -0.05, -0.44)),
        ("coxa.R", "quadril", (-0.05, 0.15, -0.15), (-0.12, -0.02, -0.31)),
        ("canela.R", "coxa.R", (-0.12, -0.02, -0.31), (-0.16, 0.12, -0.48)),
        ("pe.R", "canela.R", (-0.16, 0.12, -0.48), (-0.16, -0.05, -0.60)),
        ("coxa.L", "quadril", (0.28, 0.20, -0.15), (0.33, 0.12, -0.31)),
        ("canela.L", "coxa.L", (0.33, 0.12, -0.31), (0.44, 0.45, -0.48)),
        ("pe.L", "canela.L", (0.44, 0.45, -0.48), (0.46, 0.30, -0.60)),
        ("asa_1.L", "peito", (0.25, 0.30, 0.36), (0.57, 0.35, 0.46)),
        ("asa_2.L", "asa_1.L", (0.57, 0.35, 0.46), (0.89, 0.40, 0.44)),
        ("asa_1.R", "peito", (-0.02, 0.30, 0.36), (-0.37, 0.35, 0.46)),
        ("asa_2.R", "asa_1.R", (-0.37, 0.35, 0.46), (-0.58, 0.40, 0.45)),
    ],
    "refino": {"coxa.R": 0.07, "coxa.L": 0.07, "canela.R": 0.06, "canela.L": 0.06},
    "forcar": {"espada.R": 0.10},
    "flex": {"fino": 0.045, "comprimento": 0.40, "rigidos": ["espada", "garra"]},
    "pose_teste": {
        "braco.R": [((0, -1, 0), -40)], "antebraco.R": [((1, 0, 0), 50)],
        "coxa.L": [((1, 0, 0), 35)], "canela.L": [((1, 0, 0), -40)],
        "asa_1.L": [((0, -1, 0), 35)], "cabeca": [((0, 0, 1), 30)],
    },
}

# ------------------------------------------------------------------- BARAT
# Uma bola de vinhas com espinho (e carne e olhos por dentro), um rosto de um
# olho so' e boca aberta na frente, sobre uma cintura fina e SEIS patas de
# aranha. Braco direito com o CUTELO, esquerdo de garra. Correntes penduradas.
CRIATURAS["barat"] = {
    "arquivo": ENEMIES + "/barat.glb",
    "sem_espelho": ["garra"],
    "altura": 2.2,
    "tris": 42000,
    "voxel": 0.014,
    "centro": (0.0, -0.05),
    "ossos": [
        ("pelve", None, (0.0, -0.05, -0.48), (0.0, -0.05, -0.22)),
        ("cintura", "pelve", (0.0, -0.05, -0.22), (0.0, -0.10, 0.05)),
        ("orbe", "cintura", (0.0, -0.10, 0.05), (0.0, -0.15, 0.60)),
        ("rosto", "orbe", (0.0, -0.30, 0.30), (0.0, -0.64, 0.32)),
        ("braco.R", "cintura", (-0.30, -0.05, 0.05), (-0.44, -0.05, -0.13)),
        ("antebraco.R", "braco.R", (-0.44, -0.05, -0.13), (-0.47, -0.05, -0.24)),
        ("cutelo.R", "antebraco.R", (-0.47, -0.05, -0.24), (-0.81, 0.00, -0.48)),
        ("braco.L", "cintura", (0.30, -0.05, 0.05), (0.60, 0.00, -0.22)),
        ("antebraco.L", "braco.L", (0.60, 0.00, -0.22), (0.73, 0.00, -0.37)),
        ("garra.L", "antebraco.L", (0.73, 0.00, -0.37), (0.78, -0.05, -0.47)),
        ("pata_f1.L", "pelve", (0.10, -0.20, -0.48), (0.36, -0.58, -0.25)),
        ("pata_f2.L", "pata_f1.L", (0.36, -0.58, -0.25), (0.41, -0.667, -0.77)),
        ("pata_m1.L", "pelve", (0.12, 0.00, -0.50), (0.47, 0.15, -0.25)),
        ("pata_m2.L", "pata_m1.L", (0.47, 0.15, -0.25), (0.555, 0.17, -0.77)),
        ("pata_t1.L", "pelve", (0.10, 0.15, -0.50), (0.35, 0.45, -0.25)),
        ("pata_t2.L", "pata_t1.L", (0.35, 0.45, -0.25), (0.41, 0.51, -0.77)),
    ],
    "refino": {"pata_f1.L": 0.06, "pata_m1.L": 0.06, "pata_t1.L": 0.06,
               "pata_f1.R": 0.06, "pata_m1.R": 0.06, "pata_t1.R": 0.06,
               "braco.L": 0.06, "antebraco.L": 0.06, "braco.R": 0.06, "antebraco.R": 0.06},
    "forcar": {"cutelo.R": 0.12, "pata_f2.L": 0.07, "pata_m2.L": 0.07, "pata_t2.L": 0.07,
               "pata_f2.R": 0.07, "pata_m2.R": 0.07, "pata_t2.R": 0.07},
    "flex": {"fino": 0.05, "comprimento": 0.55, "rigidos": ["cutelo", "pata", "garra", "antebraco"]},
    "pose_teste": {
        "pata_f1.L": [((0, -1, 0), 35)], "pata_m1.R": [((0, 1, 0), 30)],
        "braco.R": [((0, -1, 0), -50)], "orbe": [((1, 0, 0), 20)],
    },
}

# ------------------------------------------------------------------- BRUTOY
# Brutamontes de armadura com cascos de bode, costelas pra fora, mascara de
# gas no rosto e uma AUREOLA de ossos e pregos fincados nas costas. A direita
# segura um SERROTE do tamanho de um homem; a esquerda e' garra. Pes abertos.
CRIATURAS["brutoy"] = {
    "arquivo": ENEMIES + "/brutoy.glb",
    "sem_espelho": ["garra"],
    "altura": 2.5,
    "tris": 42000,
    "voxel": 0.02,
    "centro": (0.22, 0.0),
    "ossos": [
        ("quadril", None, (0.20, 0.05, -0.13), (0.20, 0.00, 0.08)),
        ("peito", "quadril", (0.20, 0.00, 0.08), (0.18, -0.12, 0.30)),
        ("cabeca", "peito", (0.16, -0.20, 0.32), (0.15, -0.42, 0.42)),
        ("braco.R", "peito", (-0.10, -0.05, 0.30), (-0.35, -0.08, 0.13)),
        ("antebraco.R", "braco.R", (-0.35, -0.08, 0.13), (-0.44, -0.15, -0.13)),
        ("serra.R", "antebraco.R", (-0.44, -0.18, -0.12), (-0.92, -0.60, 0.47)),
        ("braco.L", "peito", (0.50, -0.05, 0.30), (0.73, 0.00, 0.15)),
        ("antebraco.L", "braco.L", (0.73, 0.00, 0.15), (0.79, -0.02, -0.20)),
        ("garra.L", "antebraco.L", (0.79, -0.02, -0.20), (0.82, -0.08, -0.36)),
        ("coxa.R", "quadril", (-0.07, 0.05, -0.15), (-0.13, -0.15, -0.40)),
        ("canela.R", "coxa.R", (-0.13, -0.15, -0.40), (-0.17, 0.05, -0.65)),
        ("pe.R", "canela.R", (-0.17, 0.05, -0.65), (-0.18, -0.05, -0.80)),
        ("coxa.L", "quadril", (0.44, 0.05, -0.15), (0.55, -0.15, -0.40)),
        ("canela.L", "coxa.L", (0.55, -0.15, -0.40), (0.60, 0.05, -0.65)),
        ("pe.L", "canela.L", (0.60, 0.05, -0.65), (0.63, -0.03, -0.80)),
    ],
    "refino": {"coxa.R": 0.08, "coxa.L": 0.08, "canela.R": 0.07, "canela.L": 0.07,
               "antebraco.L": 0.07},
    "forcar": {"serra.R": 0.14},
    "flex": {"fino": 0.04, "comprimento": 0.40, "rigidos": ["serra", "garra", "pe"]},
    "pose_teste": {
        "braco.R": [((0, -1, 0), -60)], "antebraco.R": [((1, 0, 0), 40)],
        "coxa.L": [((1, 0, 0), 40)], "canela.L": [((1, 0, 0), -50)],
        "cabeca": [((1, 0, 0), -20)],
    },
}

# -------------------------------------------------------------------- TARAN
# O rei-polvo: coroa de ferro, rosto de polvo com barba de tentaculos, asas,
# bracos compridos de garras-lamina e, no lugar das pernas, uma MASSA DE
# TENTACULOS que se arrasta. Nao anda: desliza. Os tentaculos da base e do
# rosto balancam pelo shader (flex); o corpo, asas e bracos sao ossos.
CRIATURAS["taran"] = {
    "arquivo": ENEMIES + "/taran.glb",
    "altura": 2.8,
    "tris": 44000,
    "voxel": 0.018,
    "centro": (0.1, 0.05),
    "ossos": [
        ("base", None, (0.10, 0.05, -0.60), (0.10, 0.05, -0.30)),
        ("tronco", "base", (0.10, 0.05, -0.30), (0.10, 0.02, 0.05)),
        ("peito", "tronco", (0.10, 0.02, 0.05), (0.05, -0.05, 0.28)),
        ("cabeca", "peito", (-0.05, -0.15, 0.30), (-0.12, -0.45, 0.35)),
        ("braco.R", "peito", (-0.18, -0.10, 0.22), (-0.48, -0.30, -0.05)),
        ("antebraco.R", "braco.R", (-0.48, -0.30, -0.05), (-0.63, -0.42, -0.22)),
        ("garra.R", "antebraco.R", (-0.63, -0.42, -0.22), (-0.84, -0.44, -0.55)),
        ("braco.L", "peito", (0.30, -0.05, 0.22), (0.45, -0.25, 0.05)),
        ("antebraco.L", "braco.L", (0.45, -0.25, 0.05), (0.48, -0.40, -0.15)),
        ("garra.L", "antebraco.L", (0.48, -0.40, -0.15), (0.55, -0.50, -0.35)),
        ("asa_1.L", "peito", (0.30, 0.25, 0.32), (0.55, 0.30, 0.57)),
        ("asa_2.L", "asa_1.L", (0.55, 0.30, 0.57), (0.94, 0.35, 0.44)),
        ("asa_1.R", "peito", (-0.10, 0.25, 0.32), (-0.44, 0.30, 0.52)),
        ("asa_2.R", "asa_1.R", (-0.44, 0.30, 0.52), (-0.74, 0.35, 0.37)),
    ],
    "refino": {"braco.L": 0.09, "antebraco.L": 0.08, "braco.R": 0.09, "antebraco.R": 0.08},
    "forcar": {},
    "flex": {"fino": 0.09, "comprimento": 0.65, "rigidos": ["garra", "asa"]},
    "pose_teste": {
        "braco.R": [((0, -1, 0), -40)], "antebraco.R": [((1, 0, 0), 40)],
        "asa_1.L": [((0, -1, 0), 35)], "asa_1.R": [((0, 1, 0), 35)],
        "cabeca": [((1, 0, 0), 25)], "tronco": [((0, 0, 1), 15)],
    },
}
