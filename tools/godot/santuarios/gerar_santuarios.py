"""Monta os TRÊS SANTUÁRIOS DAS AURAS: geometria (.gltf), cena (.tscn) e os
dados do jogo (.json) de cada um.

    tools/godot/santuarios/construir.sh        (gera e importa)

Saídas, por santuário (<id> = forja, torre, poco):
    red-valve/assets/3d_model/stages/santuarios/<id>_estrutura.gltf (+ .bin)
    red-valve/assets/3d_model/stages/santuarios/<id>_dados.json
    red-valve/scenes/stages/santuarios/<cena>.tscn

As plantas estão em `plantas.py`; a grade com andares, em `andares.py`. O
comportamento (selos, emboscada, portão, elevador, impulsor, chão que queima,
o púlpito da aura e os portais pequenos) é do
`scripts/stages/santuarios/santuario.gd`, que herda o do inferno 5 e lê o
.json. Luz, prop e navmesh mexidos no editor somem na próxima geração.
"""

import json
import math
import os
import random
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.path.append(os.path.join(AQUI, os.pardir, "escola"))
sys.path.append(os.path.join(AQUI, os.pardir, "inferno_5"))
sys.dont_write_bytecode = True

import comum as C  # noqa: E402
import gltf  # noqa: E402
import pecas_gothicas as G  # noqa: E402
import andares as A  # noqa: E402
import plantas as PL  # noqa: E402

from gltf import Material  # noqa: E402

DIR_MODELO = os.path.join(C.BASE, "assets", "3d_model", "stages", "santuarios")
RES_MODELO = "res://assets/3d_model/stages/santuarios"
DIR_CENA = os.path.join(C.BASE, "scenes", "stages", "santuarios")

ESP_PAREDE = 0.9
ESP_LAJE = 0.6
ESP_RAMPA = 0.5

# ==========================================================================
# MATERIAIS — três lugares que não se parecem com o inferno 5 nem entre si:
# a forja (basalto, ferro, escória, brasa), a torre (aço, concreto, o azul do
# raio) e o poço (gelo, rocha azulada, cristal).
# ==========================================================================
MATS = [
    # forja
    Material("sa_basalto", (0.30, 0.27, 0.26), 0.0, 0.95, textura="rock_wall_08", uv_escala=2.6),
    Material("sa_basalto_chao", (0.32, 0.28, 0.26), 0.0, 0.9, textura="rocky_trail_02", uv_escala=3.0),
    Material("sa_ferro", (0.46, 0.33, 0.25), 0.6, 0.7, textura="rusty_metal_02", uv_escala=1.8),
    Material("sa_grelha", (0.42, 0.32, 0.25), 0.5, 0.75, textura="rusty_metal_grid", uv_escala=1.4),
    Material("sa_escoria", (0.24, 0.18, 0.16), 0.0, 0.95, textura="mud_cracked_dry_03", uv_escala=2.4),
    Material("sa_tijolo_forno", (0.40, 0.22, 0.16), 0.0, 0.95, textura="brick_wall_02", uv_escala=2.2),
    Material("sa_lava", (1.0, 0.36, 0.06), 0.0, 0.5, textura="mud_cracked_dry_03", uv_escala=2.0,
             emissivo=(1.0, 0.32, 0.04)),
    Material("sa_brasa", (1.0, 0.5, 0.12), 0.0, 0.6, emissivo=(1.0, 0.45, 0.10)),
    # torre
    Material("sa_aco", (0.42, 0.44, 0.48), 0.7, 0.45, textura="metal_plate", uv_escala=2.2),
    Material("sa_aco_chao", (0.36, 0.38, 0.42), 0.6, 0.6, textura="rusty_metal_grid", uv_escala=1.2),
    Material("sa_concreto", (0.44, 0.45, 0.47), 0.0, 0.9, textura="brushed_concrete_03", uv_escala=3.0),
    Material("sa_concreto_chao", (0.40, 0.40, 0.42), 0.0, 0.85, textura="concrete_floor_worn_001", uv_escala=3.0),
    Material("sa_raio_parede", (0.18, 0.20, 0.30), 0.5, 0.5, textura="metal_plate", uv_escala=2.0),
    Material("sa_bobina", (0.70, 0.52, 0.30), 0.9, 0.3, textura="metal_plate", uv_escala=0.8),
    Material("sa_raio", (0.55, 0.85, 1.0), 0.0, 0.3, emissivo=(0.45, 0.80, 1.0)),
    Material("sa_luz_raio", (1.0, 0.95, 0.6), 0.0, 0.4, emissivo=(1.0, 0.92, 0.55)),
    # poço
    Material("sa_gelo", (0.62, 0.78, 0.90), 0.1, 0.25, textura="blue_plaster_weathered", uv_escala=3.0),
    Material("sa_gelo_chao", (0.70, 0.82, 0.92), 0.1, 0.2, textura="white", uv_escala=2.5),
    Material("sa_rocha_gelo", (0.34, 0.40, 0.48), 0.0, 0.85, textura="rock_wall_08", uv_escala=2.6),
    Material("sa_neve", (0.86, 0.90, 0.95), 0.0, 0.9, textura="white", uv_escala=3.0),
    Material("sa_lago", (0.40, 0.62, 0.78), 0.2, 0.08, textura="blue_plaster_weathered", uv_escala=4.0),
    Material("sa_cristal", (0.55, 0.85, 1.0), 0.2, 0.15, emissivo=(0.30, 0.62, 0.90)),
    Material("sa_osso_gelado", (0.80, 0.84, 0.86), 0.0, 0.8),
    # comuns
    Material("sa_escuro", (0.012, 0.012, 0.014), 0.0, 0.95),
]

PAREDE = {"basalto": "sa_basalto", "ferro": "sa_ferro", "escoria": "sa_escoria", "brasa": "sa_tijolo_forno",
          "aco": "sa_aco", "concreto": "sa_concreto", "raio": "sa_raio_parede",
          "gelo": "sa_gelo", "rocha_gelo": "sa_rocha_gelo", "cristal": "sa_gelo"}
CHAO = {"basalto": "sa_basalto_chao", "ferro": "sa_grelha", "escoria": "sa_escoria", "brasa": "sa_basalto_chao",
        "lava": "sa_lava",
        "aco": "sa_aco_chao", "concreto": "sa_concreto_chao", "raio": "sa_aco_chao",
        "gelo": "sa_gelo_chao", "rocha_gelo": "sa_neve", "cristal": "sa_gelo_chao", "lago": "sa_lago"}
TETO = {"basalto": "sa_basalto", "ferro": "sa_ferro", "escoria": "sa_escoria", "brasa": "sa_basalto",
        "aco": "sa_aco", "concreto": "sa_concreto", "raio": "sa_raio_parede",
        "gelo": "sa_rocha_gelo", "rocha_gelo": "sa_rocha_gelo", "cristal": "sa_gelo"}

# a cor da luz de cada tema (sala) e a do corredor
LUZ = {
    "forja": {"sala": (1.0, 0.46, 0.16, 1), "corredor": (1.0, 0.36, 0.12, 1), "brasa": (1.0, 0.52, 0.18, 1)},
    "torre": {"sala": (0.62, 0.80, 1.0, 1), "corredor": (0.80, 0.88, 1.0, 1), "brasa": (1.0, 0.95, 0.62, 1)},
    "poco": {"sala": (0.58, 0.80, 1.0, 1), "corredor": (0.66, 0.84, 1.0, 1), "brasa": (0.70, 0.95, 1.0, 1)},
}
AMBIENTE = {
    "forja": {"fundo": (0.02, 0.008, 0.004), "amb": (0.40, 0.22, 0.14), "energia": 1.2,
              "nevoa": (0.34, 0.14, 0.06), "densidade": 0.018, "satura": 0.92},
    "torre": {"fundo": (0.006, 0.01, 0.02), "amb": (0.34, 0.40, 0.52), "energia": 2.0,
              "nevoa": (0.10, 0.14, 0.24), "densidade": 0.016, "satura": 0.86},
    "poco": {"fundo": (0.01, 0.02, 0.03), "amb": (0.30, 0.40, 0.50), "energia": 1.35,
             "nevoa": (0.40, 0.52, 0.64), "densidade": 0.022, "satura": 0.8},
}


class Obra:
    def __init__(self, planta, tamanho, chave):
        self.planta = planta
        self.chave = chave
        self.cena = gltf.Cena("../../../images/textures/polyhaven")
        for m in MATS:
            self.cena.material(m)
        self.setores = C.Setores(self.cena, tamanho, prefixo="sa_" + chave)
        self.col = []
        self.col_inclinada = []      # (centro, eixos x/y/z, tamanho)
        self.luzes = []

    def caixa(self, mat, x0, x1, y0, y1, z0, z1, uv=2.0, colide=False):
        x0, x1 = sorted((x0, x1))
        z0, z1 = sorted((z0, z1))
        y0, y1 = sorted((y0, y1))
        if x1 - x0 < 1e-4 or y1 - y0 < 1e-4 or z1 - z0 < 1e-4:
            return
        self.setores.caixa(mat, x0, x1, y0, y1, z0, z1, uv)
        if colide:
            self.col.append((x0, x1, y0, y1, z0, z1))

    def obj(self, x, z):
        t = self.setores.tamanho
        return self.setores._objeto(int(x // t), int(z // t))

    def viga(self, mat, a, b, larg, esp, lateral, uv=1.5):
        mx, mz = (a[0] + b[0]) * 0.5, (a[2] + b[2]) * 0.5
        G.viga(self.obj(mx, mz), mat, a, b, larg, esp, lateral, uv)

    def luz(self, nome, pos, alcance, energia, cor, piscar="", fog=0.4):
        self.luzes.append({"nome": nome, "tipo": "OmniLight3D", "pos": pos,
                           "alcance": alcance, "energia": energia, "cor": cor,
                           "piscar": piscar, "fog": fog})


# ==========================================================================
# ESTRUTURA
# ==========================================================================
def estrutura(o):
    pl = o.planta
    # chão plano
    for (i0, i1, j, (piso, chao)) in pl.corridas3():
        o.caixa(CHAO[chao], i0, i1, piso - ESP_LAJE, piso, j, j + 1, 2.6)
        o.col.append((i0, i1, piso - 0.45, piso, j, j + 1))
    # teto
    for (i0, i1, j, (teto, tema)) in pl.corridas_de_teto():
        o.caixa(TETO[tema], i0, i1, teto, teto + ESP_LAJE, j, j + 1, 3.0)
        o.col.append((i0, i1, teto, teto + 0.45, j, j + 1))
    # paredes, crescendo PRA FORA
    d = random.Random("santuario/%s/parede" % o.chave)
    for (eixo, coord, a0, a1, y0, y1, sentido, tema) in pl.faces_de_parede3():
        esp = ESP_PAREDE * d.uniform(0.9, 1.4)
        c0, c1 = sorted((coord, coord + sentido * esp))
        if eixo == "x":
            o.caixa(PAREDE[tema], a0, a1, y0 - ESP_LAJE, y1 + ESP_LAJE, c0, c1, 2.6)
            o.col.append((a0, a1, y0 - 0.45, y1 + 0.45, c0, c1))
        else:
            o.caixa(PAREDE[tema], c0, c1, y0 - ESP_LAJE, y1 + ESP_LAJE, a0, a1, 2.6)
            o.col.append((c0, c1, y0 - 0.45, y1 + 0.45, a0, a1))
    # o penhasco entre dois andares (a face do degrau) — com colisão: é parede
    for (eixo, coord, a0, a1, y0, y1, tema) in pl.penhascos():
        if eixo == "x":
            o.caixa(PAREDE[tema], a0, a1, y0 - 0.1, y1, coord - 0.15, coord + 0.15, 2.6, colide=True)
        else:
            o.caixa(PAREDE[tema], coord - 0.15, coord + 0.15, y0 - 0.1, y1, a0, a1, 2.6, colide=True)
    # o vão entre dois tetos
    for (eixo, coord, a0, a1, y0, y1, tema) in pl.degraus_de_teto3():
        if eixo == "x":
            o.caixa(PAREDE[tema], a0, a1, y0, y1 + 0.1, coord - 0.3, coord + 0.3, 2.6)
        else:
            o.caixa(PAREDE[tema], coord - 0.3, coord + 0.3, y0, y1 + 0.1, a0, a1, 2.6)
    # as rampas: laje inclinada (malha) + caixa girada (colisão)
    for r in pl.rampas:
        rampa(o, r)


def rampa(o, r):
    tema = o.planta.celulas[(int(math.floor(r["x0"])), int(math.floor(r["z0"])))]["chao"]
    mat = CHAO.get(tema, "sa_ferro")
    if r["eixo"] == "x":
        a = (r["x0"], r["y0"] - ESP_RAMPA * 0.5, (r["z0"] + r["z1"]) * 0.5)
        b = (r["x1"], r["y1"] - ESP_RAMPA * 0.5, (r["z0"] + r["z1"]) * 0.5)
        larg = r["z1"] - r["z0"]
        lateral_plana = (0.0, 0.0, 1.0)
    else:
        a = ((r["x0"] + r["x1"]) * 0.5, r["y0"] - ESP_RAMPA * 0.5, r["z0"])
        b = ((r["x0"] + r["x1"]) * 0.5, r["y1"] - ESP_RAMPA * 0.5, r["z1"])
        larg = r["x1"] - r["x0"]
        lateral_plana = (1.0, 0.0, 0.0)
    d = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
    comp = math.sqrt(d[0] ** 2 + d[1] ** 2 + d[2] ** 2)
    eixo_d = (d[0] / comp, d[1] / comp, d[2] / comp)
    # normal da laje = lateral x direção (pra cima)
    lx, ly, lz = lateral_plana
    n = (ly * eixo_d[2] - lz * eixo_d[1], lz * eixo_d[0] - lx * eixo_d[2], lx * eixo_d[1] - ly * eixo_d[0])
    if n[1] < 0:
        n = (-n[0], -n[1], -n[2])
    # a malha: uma viga com a espessura na direção da normal (estica um palmo
    # pra dentro do patamar, senão a junta abre fresta)
    ext = 0.15
    a2 = (a[0] - eixo_d[0] * ext, a[1] - eixo_d[1] * ext, a[2] - eixo_d[2] * ext)
    b2 = (b[0] + eixo_d[0] * ext, b[1] + eixo_d[1] * ext, b[2] + eixo_d[2] * ext)
    o.viga(mat, a2, b2, larg, ESP_RAMPA, n, 2.4)
    # colisão: caixa com X = lateral, Y = normal, Z = direção
    centro = ((a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5, (a[2] + b[2]) * 0.5)
    o.col_inclinada.append((centro, lateral_plana, n, eixo_d, (larg, ESP_RAMPA, comp + 2 * ext)))
    # faixas de aviso nas pontas (só cor)
    for (p, lado) in ((a, -1), (b, 1)):
        pass


# ==========================================================================
# DECORAÇÃO E LUZ — por santuário
# ==========================================================================
## salas que a decoração já ilumina
SEM_LUZ_AUTOMATICA = {"forja": ("altar",), "torre": ("bobinas",), "poco": ("santuario",)}


def luzes_automaticas(o):
    """Uma luz por canto de sala grande, uma no meio de sala pequena e as do
    corredor a cada 8 m. As cores são do lugar."""
    pl = o.planta
    cores = LUZ[o.chave]
    for nome, s in pl.salas.items():
        if nome in SEM_LUZ_AUTOMATICA.get(o.chave, ()):
            continue
        w, h = s["x1"] - s["x0"], s["z1"] - s["z0"]
        piso = s.get("y0", 0.0)
        teto = s["teto"]
        y = piso + min(teto - piso - 0.8, 4.2)
        pontos = []
        if w * h > 320:
            for fx in (0.25, 0.75):
                for fz in (0.25, 0.75):
                    pontos.append((s["x0"] + w * fx, s["z0"] + h * fz))
        else:
            pontos.append((s["x0"] + w * 0.5, s["z0"] + h * 0.5))
        for k, (x, z) in enumerate(pontos):
            c = pl.celula(x, z)
            if c is None:
                continue
            yy = (pl.piso_em(x, z) or piso) + min(c["teto"] - c["piso"] - 0.8, 4.2)
            alcance = min(12.0, max(7.0, min(w, h) * 0.45))
            o.luz("%s_%d" % (nome, k), (x, yy, z), alcance, 2.0, cores["sala"],
                  piscar="vela" if k == 0 else "")
    # corredores: uma a cada 8 m pelas células de corredor (as que não são sala)
    vistos = set()
    for (i, j), info in sorted(pl.celulas.items()):
        if info["sala"] in pl.salas or (i // 12, j // 12) in vistos:
            continue
        # galeria, patamar e rampa dentro de sala alta: a luz da sala já pega
        if info["teto"] - info["piso"] > 8.0:
            continue
        vistos.add((i // 12, j // 12))
        x, z = i + 0.5, j + 0.5
        y = pl.piso_em(x, z) + min(info["teto"] - info["piso"] - 0.6, 3.4)
        o.luz("c_%d_%d" % (i, j), (x, y, z), 6.0, 1.4, cores["corredor"], piscar="vela")


def deco_forja(o):
    pl = o.planta
    # o cadinho gigante no meio do salão: tambor de ferro com a boca de brasa
    cx, cz = 48.0, 58.0
    o.caixa("sa_tijolo_forno", 44.5, 51.5, 0.0, 3.0, 54.5, 61.5, 2.0, colide=True)
    o.caixa("sa_ferro", 45.0, 51.0, 3.0, 6.5, 55.0, 61.0, 1.5, colide=True)
    o.caixa("sa_brasa", 45.6, 50.4, 6.5, 6.7, 55.6, 60.4, 1.0)
    o.luz("cadinho_boca", (cx, 8.0, cz), 11.0, 3.2, LUZ["forja"]["brasa"], piscar="vela")
    # as correntes que seguram o cadinho no teto
    for (x, z) in ((45.0, 55.0), (51.0, 55.0), (45.0, 61.0), (51.0, 61.0)):
        G.corrente(o.obj(x, z), "sa_ferro", (x, 14.0, z), 7.5)
    # colunas de ferro do salão (cobertura)
    for (x, z) in ((34.0, 52.0), (62.0, 52.0), (34.0, 66.0), (62.0, 66.0)):
        o.caixa("sa_ferro", x - 0.8, x + 0.8, 0.0, 14.0, z - 0.8, z + 0.8, 1.6, colide=True)
        pl.bloquear(x - 0.8, z - 0.8, x + 0.8, z + 0.8, folga=0.5)
    # o brilho dos canais de brasa (a laje de lava já é emissiva) e a luz deles
    for (x0, x1) in ((30, 44), (52, 66)):
        o.luz("canal_%d" % x0, ((x0 + x1) * 0.5, 0.8, 47.0), 7.0, 2.4, LUZ["forja"]["brasa"], piscar="vela")
    # o fosso: poças de escória acesa e a luz baixa
    for (x, z) in ((-6.0, 50.0), (4.0, 66.0), (-10.0, 66.0)):
        o.caixa("sa_lava", x - 1.6, x + 1.6, -4.0, -3.94, z - 1.2, z + 1.2, 2.0)
        o.luz("fosso_poca_%d" % int(x), (x, -3.0, z), 5.5, 2.0, LUZ["forja"]["brasa"], piscar="vela")
    # os foles: caixas de couro (madeira escura) com bocas de ferro
    for (x, z) in ((10.0, 20.0), (26.0, 12.0), (20.0, 26.0)):
        o.caixa("sa_ferro", x - 1.4, x + 1.4, 2.0, 4.6, z - 1.0, z + 1.0, 1.4, colide=True)
        pl.bloquear(x - 1.4, z - 1.0, x + 1.4, z + 1.0, folga=0.5)
    # a passarela: bigornas e o parapeito de grade pro salão (não tem; aqui é parede)
    for (x, z) in ((80.0, 42.0), (88.0, 46.0), (80.0, 60.0)):
        o.caixa("sa_escuro", x - 0.9, x + 0.9, 5.0, 5.9, z - 0.5, z + 0.5, 1.0, colide=True)
        o.caixa("sa_ferro", x - 1.2, x + 1.2, 5.9, 6.3, z - 0.6, z + 0.6, 1.0, colide=True)
        pl.bloquear(x - 1.2, z - 0.6, x + 1.2, z + 0.6, folga=0.5)
    # o altar: braseiros e a brasa
    for (x, z) in ((40.0, 12.0), (56.0, 12.0), (40.0, 26.0), (56.0, 26.0)):
        o.caixa("sa_tijolo_forno", x - 0.7, x + 0.7, 0.0, 1.2, z - 0.7, z + 0.7, 1.0, colide=True)
        o.caixa("sa_brasa", x - 0.5, x + 0.5, 1.2, 1.35, z - 0.5, z + 0.5, 1.0)
        o.luz("altar_%d_%d" % (int(x), int(z)), (x, 2.2, z), 6.0, 2.2, LUZ["forja"]["brasa"], piscar="vela")
    # o elevador e o impulsor ganham luz própria (script); a base do impulsor, um poço de brasa
    o.luz("base_impulsor_luz", (-1.0, -1.0, 19.0), 10.0, 2.0, LUZ["forja"]["brasa"])


def deco_torre(o):
    pl = o.planta
    # bobinas de tesla: base de concreto, coluna de cobre, esfera azul acesa
    bobinas = [(40.0, 18.0, 6.0), (56.0, 18.0, 6.0), (40.0, 28.0, 6.0), (56.0, 28.0, 6.0),
               (76.0, 62.0, 0.0), (86.0, 72.0, 0.0), (70.0, 16.0, 12.0), (70.0, 30.0, 12.0)]
    for k, (x, z, y) in enumerate(bobinas):
        o.caixa("sa_concreto", x - 1.0, x + 1.0, y, y + 0.8, z - 1.0, z + 1.0, 1.0, colide=True)
        o.caixa("sa_bobina", x - 0.35, x + 0.35, y + 0.8, y + 4.2, z - 0.35, z + 0.35, 0.8, colide=True)
        for anel in range(5):
            yy = y + 1.2 + anel * 0.6
            o.caixa("sa_bobina", x - 0.6, x + 0.6, yy, yy + 0.12, z - 0.6, z + 0.6, 0.8)
        o.caixa("sa_raio", x - 0.55, x + 0.55, y + 4.2, y + 5.1, z - 0.55, z + 0.55, 0.8)
        o.luz("bobina_%d" % k, (x, y + 4.8, z), 5.5, 2.6, LUZ["torre"]["sala"], piscar="vela")
    # os cabos do átrio: vigas inclinadas da galeria pro chão (efeito de grade)
    for k in range(6):
        x = 38.0 + k * 4.0
        o.viga("sa_aco", (x, 23.0, 47.0), (x, 23.0, 78.0), 0.3, 0.6, (1.0, 0.0, 0.0), 1.2)
    # o pára-raios no meio do átrio: um mastro até o teto, aceso
    o.caixa("sa_aco", 47.4, 48.6, 0.0, 1.0, 66.4, 67.6, 1.0, colide=True)
    o.caixa("sa_bobina", 47.8, 48.2, 1.0, 23.0, 66.8, 67.2, 0.8)
    for y in (6.0, 12.0, 18.0):
        o.caixa("sa_raio", 47.4, 48.6, y, y + 0.4, 66.4, 67.6, 0.8)
    o.luz("pararaios", (48.0, 12.0, 67.0), 11.0, 2.4, LUZ["torre"]["brasa"], piscar="vela")
    pl.bloquear(47.4, 66.4, 48.6, 67.6, folga=0.5)
    # a coroa: o chão aceso em faixas
    for z in (16.0, 23.0, 30.0):
        o.caixa("sa_raio", 68.0, 89.0, 12.0, 12.04, z - 0.2, z + 0.2, 1.0)


def deco_poco(o):
    pl = o.planta
    # colunas de gelo da galeria
    for (x, z) in ((36.0, 42.0), (60.0, 42.0), (36.0, 58.0), (60.0, 58.0)):
        o.caixa("sa_gelo", x - 1.0, x + 1.0, -5.0, 4.0, z - 1.0, z + 1.0, 1.4, colide=True)
        o.caixa("sa_cristal", x - 1.15, x + 1.15, -5.0, -4.3, z - 1.15, z + 1.15, 1.0)
    # estalactites (do teto ao chão nas que bloqueiam; as outras penduradas)
    d = random.Random("poco/estalactite")
    for (x, z) in ((16.0, 88.0), (22.0, 96.0), (14.0, 98.0)):
        o.caixa("sa_gelo", x - 0.7, x + 0.7, 0.0, 10.0, z - 0.7, z + 0.7, 1.2, colide=True)
    for k in range(26):
        x = d.uniform(10.0, 28.0)
        z = d.uniform(82.0, 100.0)
        alto = d.uniform(1.2, 3.6)
        o.caixa("sa_gelo", x - 0.25, x + 0.25, 10.0 - alto, 10.0, z - 0.25, z + 0.25, 1.0)
    for k in range(18):
        x = d.uniform(30.0, 66.0)
        z = d.uniform(36.0, 64.0)
        alto = d.uniform(0.8, 2.6)
        o.caixa("sa_gelo", x - 0.2, x + 0.2, 4.0 - alto, 4.0, z - 0.2, z + 0.2, 1.0)
    # o lago: blocos de gelo boiando e ossos presos
    for (x, z, w) in ((80.0, 44.0, 1.6), (88.0, 58.0, 2.0), (84.0, 50.0, 1.2)):
        o.caixa("sa_gelo", x - w, x + w, -5.0, -4.2, z - w * 0.7, z + w * 0.7, 1.0, colide=True)
        pl.bloquear(x - w, z - w * 0.7, x + w, z + w * 0.7, folga=0.4)
    # cristais do santuário
    for (x, z) in ((42.0, 12.0), (54.0, 12.0), (42.0, 24.0), (54.0, 24.0)):
        o.viga("sa_cristal", (x, -10.0, z), (x + 0.4, -6.5, z - 0.3), 0.8, 0.8, (1.0, 0.0, 0.0), 1.0)
        o.luz("cristal_%d_%d" % (int(x), int(z)), (x, -7.0, z), 6.0, 2.2, LUZ["poco"]["brasa"])
    # a cripta: lápides de gelo
    for (x, z) in ((10.0, 40.0), (16.0, 40.0), (22.0, 40.0), (10.0, 52.0), (16.0, 52.0), (22.0, 52.0)):
        o.caixa("sa_rocha_gelo", x - 0.9, x + 0.9, -10.0, -9.4, z - 0.5, z + 0.5, 1.0, colide=True)
        o.caixa("sa_osso_gelado", x - 0.7, x + 0.7, -9.4, -9.2, z - 0.35, z + 0.35, 1.0)
        pl.bloquear(x - 0.9, z - 0.5, x + 0.9, z + 0.5, folga=0.4)


DECO = {"forja": deco_forja, "torre": deco_torre, "poco": deco_poco}


def montar(meta, planta_f, tamanho):
    pl = planta_f(A.Planta3)
    o = Obra(pl, tamanho, meta["id"])
    DECO[meta["id"]](o)       # antes da estrutura: bloqueia o navmesh dos pés
    estrutura(o)
    luzes_automaticas(o)
    return o


# ==========================================================================
# DADOS DO JOGO (o .json que o santuario.gd lê)
# ==========================================================================
def dados(o, meta, boas):
    pl = o.planta
    salas = {}
    for nome, s in pl.salas.items():
        salas[nome] = {"x0": s["x0"], "z0": s["z0"], "x1": s["x1"], "z1": s["z1"], "teto": s["teto"],
                       "y0": s.get("y0", 0.0), "y1": s.get("y1", s["teto"])}
    navegaveis = set()
    for ilha in boas:
        navegaveis |= ilha

    def pontos_da_emboscada(sala):
        s = pl.salas[sala]
        d = random.Random("emboscada/%s/%s" % (meta["id"], sala))
        saida = []
        tentativas = 0
        while len(saida) < 8 and tentativas < 600:
            tentativas += 1
            x = d.uniform(s["x0"] + 2.5, s["x1"] - 2.5)
            z = d.uniform(s["z0"] + 2.5, s["z1"] - 2.5)
            cel = (int(math.floor(x)), int(math.floor(z)))
            if cel not in navegaveis or pl.celulas[cel]["sala"] != sala:
                continue
            if any((x - a) ** 2 + (z - b) ** 2 < 16 for (a, b, _y) in saida):
                continue
            saida.append((round(x, 2), round(z, 2), round(pl.piso_em(x, z), 2)))
        return saida

    return {
        "nota": "gerado por tools/godot/santuarios/gerar_santuarios.py — nao editar",
        "id": meta["id"],
        "aura": meta["aura"],
        "salas": salas,
        "selos": meta["selos"],
        "grades": meta["grades"],
        "emboscada_ondas": meta["ondas"],
        "emboscada_pontos": {k: pontos_da_emboscada(k) for k in meta["grades"]},
        "portao": meta["portao"],
        "sigilos": meta["sigilos"],
        "centro_sigilos": meta["centro_sigilos"],
        "inimigos": [{"sala": s, "x": x, "z": z, "y": y} for (s, x, z, y) in meta["inimigos"]],
        "lekrosos": [{"id": i, "x": x, "z": z, "y": y, "ronda": ronda} for (i, x, z, y, ronda) in meta["lekrosos"]],
        "itens": [{"sala": s, "x": x, "z": z, "y": y, "tipo": t} for (s, x, z, y, t) in meta["itens"]],
        "olhos": [[x, z, y] for (x, z, y) in meta["olhos"]],
        "luzes_por_sala": _luzes_por_sala(o),
        "chegada": meta["chegada"],
        "portal_altar": meta["portal_altar"],
        "volta": meta["volta"],
        "pulpito": meta["pulpito"],
        "elevadores": meta["elevadores"],
        "impulsores": meta["impulsores"],
        "danos": meta["danos"],
    }


def _luzes_por_sala(o):
    saida = {}
    for luz in o.luzes:
        x, _y, z = luz["pos"]
        c = o.planta.celula(x, z)
        if c is None:
            continue
        saida.setdefault(c["sala"], []).append(luz["nome"])
    return saida


# ==========================================================================
# A CENA
# ==========================================================================
def escrever_cena(o, meta, nav):
    chave = meta["id"]
    c = C.Cena()
    id_player = c.externo("PackedScene", "res://scenes/player/player.tscn")
    id_pause = c.externo("PackedScene", "res://scenes/configs/pause.tscn")
    id_fade = c.externo("PackedScene", "res://scenes/configs/fade.tscn")
    id_script = c.externo("Script", "res://scripts/stages/santuarios/santuario.gd")
    id_estrutura = c.externo("PackedScene", RES_MODELO + "/%s_estrutura.gltf" % chave)
    s_drone = c.externo("AudioStream", "res://assets/sounds/cenarios/drone_inferno.ogg")
    s_fantasma = c.externo("AudioStream", "res://assets/sounds/escola/atmosfera_fantasma.ogg")
    s_lugar = c.externo("AudioStream", {"forja": "res://assets/sounds/cenarios/lava.ogg",
                                        "torre": "res://assets/sounds/escola/zumbido_eletrico.ogg",
                                        "poco": "res://assets/sounds/escola/goteira_porao.ogg"}[chave])
    s_sussurro = c.externo("AudioStream", "res://assets/sounds/igreja/sussurro_culto.ogg")
    s_grito = c.externo("AudioStream", "res://assets/sounds/igreja/grito_monstro.ogg")

    _ambiente(c, AMBIENTE[chave])
    _navmesh(c, nav)
    _particulas(c, chave)

    c.no(chave, tipo="Node3D", props=[
        ("script", 'ExtResource("%s")' % id_script),
        ("maycow_normal", "false"),
        ("salvar_ao_entrar", "true"),
        ("nevoa_do_player", '"minima"'),
        ("dados_json", '"%s/%s_dados.json"' % (RES_MODELO, chave)),
    ])
    c.no("WorldEnvironment", tipo="WorldEnvironment", pai=".",
         props=[("environment", 'SubResource("ambiente")')])
    c.no("Pause", pai=".", instancia=id_pause)
    c.no("fade", pai=".", instancia=id_fade)
    px, py, pz = meta["player"]
    c.no("Player", pai=".", instancia=id_player,
         props=[("transform", C.transform_pos((px, py, pz), 0.0))])
    c.no("estrutura", pai=".", instancia=id_estrutura)
    C.emitir_colisoes(c, o.col)
    # as rampas: caixas giradas
    c.no("colisao_rampas", tipo="StaticBody3D", pai=".",
         props=[("collision_layer", "2"), ("collision_mask", "0")])
    for k, (centro, ex, ey, ez, tam) in enumerate(o.col_inclinada):
        ident = c.forma(tam[0], tam[1], tam[2])
        c.no("r%d" % k, tipo="CollisionShape3D", pai="colisao_rampas",
             props=[("transform", C._matriz(ex, ey, ez, centro)), ("shape", 'SubResource("%s")' % ident)])

    c.no("luzes", tipo="Node3D", pai=".")
    for luz in o.luzes:
        metas = [("piscar", '"%s"' % luz["piscar"])] if luz["piscar"] else []
        c.no(luz["nome"], tipo="OmniLight3D", pai="luzes",
             props=[("transform", C.transform_pos(luz["pos"])),
                    ("light_color", C.cor(luz["cor"])),
                    ("light_energy", "%.3f" % luz["energia"]),
                    ("light_volumetric_fog_energy", "%.2f" % luz["fog"]),
                    ("shadow_enabled", "false"),
                    ("omni_range", "%.2f" % luz["alcance"]),
                    ("omni_attenuation", "1.4"),
                    ("distance_fade_enabled", "true"),
                    ("distance_fade_begin", "34.0"),
                    ("distance_fade_length", "10.0")],
             metas=metas)

    c.no("NavigationRegion3D", tipo="NavigationRegion3D", pai=".",
         props=[("navigation_mesh", 'SubResource("navmesh")'), ("navigation_layers", "5")])

    c.no("sons", tipo="Node3D", pai=".")
    c.no("drone", tipo="AudioStreamPlayer", pai="sons",
         props=[("stream", 'ExtResource("%s")' % s_drone), ("volume_db", "-16.0"), ("autoplay", "true")])
    c.no("atmosfera", tipo="AudioStreamPlayer", pai="sons",
         props=[("stream", 'ExtResource("%s")' % s_fantasma), ("volume_db", "-20.0"), ("autoplay", "true")])
    sel = meta["selos"]
    for k, s in enumerate(sel):
        c.no("lugar_%d" % k, tipo="AudioStreamPlayer3D", pai="sons",
             props=[("transform", C.transform_pos((s["x"], s["y"] + 2.0, s["z"]))),
                    ("stream", 'ExtResource("%s")' % s_lugar),
                    ("volume_db", "-6.0"), ("unit_size", "5.0"), ("max_distance", "26.0"), ("autoplay", "true")])
    c.no("sussurro", tipo="AudioStreamPlayer3D", pai="sons",
         props=[("stream", 'ExtResource("%s")' % s_sussurro), ("volume_db", "-11.0"),
                ("unit_size", "5.0"), ("max_distance", "24.0")])
    c.no("grito", tipo="AudioStreamPlayer3D", pai="sons",
         props=[("stream", 'ExtResource("%s")' % s_grito), ("volume_db", "-9.0"),
                ("unit_size", "6.0"), ("max_distance", "60.0")])
    c.no("ar", tipo="GPUParticles3D", pai=".", grupos=["segue_camera"],
         props=[("transform", C.transform_pos((px, py + 1.5, pz))),
                ("amount", "240"), ("lifetime", "8.0"), ("preprocess", "5.0"),
                ("visibility_aabb", "AABB(-22, -6, -22, 44, 16, 44)"),
                ("process_material", 'SubResource("ar_proc")'),
                ("draw_pass_1", 'SubResource("ar_quad")')])
    caminho = os.path.join(DIR_CENA, os.path.basename(meta["cena"]))
    os.makedirs(DIR_CENA, exist_ok=True)
    c.gravar(caminho)
    print("  %s: %d nós" % (caminho, sum(1 for l in c.linhas if l.startswith("[node "))))


def _ambiente(c, a):
    c.recurso("ambiente", "Environment", [
        "background_mode = 1",
        "background_color = Color(%.3f, %.3f, %.3f, 1)" % a["fundo"],
        "ambient_light_source = 2",
        "ambient_light_color = Color(%.3f, %.3f, %.3f, 1)" % a["amb"],
        "ambient_light_energy = %.2f" % a["energia"],
        "reflected_light_source = 0",
        "tonemap_mode = 3",
        "tonemap_exposure = 1.8",
        "tonemap_white = 6.0",
        "glow_enabled = true",
        "glow_intensity = 0.75",
        "glow_strength = 1.15",
        "glow_bloom = 0.2",
        "glow_blend_mode = 1",
        "glow_hdr_threshold = 0.9",
        "fog_enabled = true",
        "fog_mode = 0",
        "fog_light_color = Color(%.3f, %.3f, %.3f, 1)" % a["nevoa"],
        "fog_light_energy = 0.8",
        "fog_density = %.3f" % a["densidade"],
        "fog_aerial_perspective = 0.2",
        "fog_sky_affect = 0.0",
        "adjustment_enabled = true",
        "adjustment_brightness = 1.0",
        "adjustment_contrast = 1.14",
        "adjustment_saturation = %.2f" % a["satura"],
    ])


def _navmesh(c, nav):
    vertices, poligonos = nav
    pv = ", ".join("%.2f, %.2f, %.2f" % tuple(v) for v in vertices)
    pp = ", ".join("PackedInt32Array(%s)" % ", ".join(str(k) for k in pol) for pol in poligonos)
    c.recurso("navmesh", "NavigationMesh", [
        "vertices = PackedVector3Array(%s)" % pv,
        "polygons = [%s]" % pp,
        "cell_size = 0.25",
        "cell_height = 0.25",
        "agent_radius = 0.5",
    ])


def _particulas(c, chave):
    cor_ar = {"forja": "Color(1.0, 0.45, 0.14, 0.85)", "torre": "Color(0.7, 0.85, 1.0, 0.6)",
              "poco": "Color(0.92, 0.96, 1.0, 0.8)"}[chave]
    queda = {"forja": "Vector3(0, 0.12, 0)", "torre": "Vector3(0.05, 0.0, 0.02)",
             "poco": "Vector3(0.05, -0.35, 0.02)"}[chave]
    c.recurso("ar_mat", "StandardMaterial3D", [
        "transparency = 1", "blend_mode = 1" if chave != "poco" else "blend_mode = 0", "shading_mode = 0",
        "albedo_color = %s" % cor_ar,
        "billboard_mode = 3", "billboard_keep_scale = true",
        "particles_anim_h_frames = 1", "particles_anim_v_frames = 1",
    ])
    c.recurso("ar_quad", "QuadMesh", ['material = SubResource("ar_mat")',
                                      "size = Vector2(0.04, 0.04)" if chave != "poco" else "size = Vector2(0.06, 0.06)"])
    c.recurso("ar_proc", "ParticleProcessMaterial", [
        "emission_shape = 3", "emission_box_extents = Vector3(20.0, 5.0, 20.0)",
        "direction = Vector3(0, -1, 0)", "spread = 60.0",
        "initial_velocity_min = 0.05", "initial_velocity_max = 0.3",
        "gravity = %s" % queda,
        "scale_min = 0.5", "scale_max = 1.6",
        "turbulence_enabled = true", "turbulence_noise_strength = 0.6",
    ])


# ==========================================================================
# GERAÇÃO
# ==========================================================================
def gerar(quais=None):
    os.makedirs(DIR_MODELO, exist_ok=True)
    for meta, planta_f in PL.SANTUARIOS:
        if quais and meta["id"] not in quais:
            continue
        print("== %s ==" % meta["id"])
        escolhido = None
        for tamanho in (24.0, 18.0, 14.0, 12.0, 10.0, 8.0):
            o = montar(meta, planta_f, tamanho)
            omni, spot, onde = C.contar_luzes(o.cena, o.luzes)
            escolhido = o
            if omni <= C.LIMITE_LUZ and spot <= C.LIMITE_LUZ:
                break
        o = escolhido
        print("  setor de %.0f m: pior malha vê %d omni" % (o.setores.tamanho, omni))
        tris = o.cena.salvar(os.path.join(DIR_MODELO, "%s_estrutura.gltf" % meta["id"]))
        print("  %d triângulos, %d caixas, %d rampas, %d luzes" % (tris, len(o.col), len(o.col_inclinada), len(o.luzes)))
        celulas = o.planta.navegaveis3()
        vertices, poligonos, perdidas, boas = o.planta.navmesh3(celulas)
        print("  navmesh: %d vértices, %d polígonos, %d ilha(s) boa(s) (%s), %d pequena(s) fora"
              % (len(vertices), len(poligonos), len(boas), ", ".join(str(len(b)) for b in boas), len(perdidas)))
        json.dump(dados(o, meta, boas), open(os.path.join(DIR_MODELO, "%s_dados.json" % meta["id"]), "w",
                                             encoding="utf-8"), indent=1, ensure_ascii=False)
        escrever_cena(o, meta, (vertices, poligonos))


if __name__ == "__main__":
    gerar(sys.argv[1:])
