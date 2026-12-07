"""Monta o INFERNO 5: geometria (.gltf), cena (.tscn), dados do jogo (.json)
e o mapa (planta do menu + minimapa).

    tools/godot/inferno_5/construir.sh        (gera e importa)

Saidas:
    red-valve/assets/3d_model/stages/inferno_5/inferno_5_estrutura.gltf (+ .bin)
    red-valve/assets/3d_model/stages/inferno_5/inferno_5_dados.json
    red-valve/assets/3d_model/stages/inferno_5/inferno5map.json
    red-valve/assets/3d_model/stages/inferno_5/textures/T_inferno5map.png
    red-valve/scenes/stages/inferno_5/inferno_5.tscn
    red-valve/scenes/ui/minimap_inferno_5.tscn

A planta (salas, corredores, pilares, selos, grades, inimigos, itens) esta'
em `planta_inferno_5.py`; a grade de celulas, em `masmorra.py`. Daqui sai
TUDO o que se ve: luz, prop e navmesh mexidos no editor somem na proxima
geracao. O comportamento (emboscada, selos, portao, terror) e' do
`scripts/stages/inferno_5/inferno_5.gd`, que le o .json.

==============================================================================
A LUZ (Doom 3, nao Doom 2016)

O escuro e' o assunto, mas o Maycow parasita nao tem lanterna: entao o
escuro aqui e' de POCAS. Cada sala tem a sua fonte (braseiro, vela, a boca
da fornalha, o vitral vermelho), e entre elas o corredor cai pro ambiente
baixo. As arandelas do corredor sao vermelhas e algumas falham — o script
apaga sala inteira de vez em quando. Nenhuma luz tem sombra (renderer
mobile), e cada malha ve no maximo 8 omni (o setor encolhe ate' caber).
"""

import json
import math
import os
import random
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.path.append(os.path.join(AQUI, os.pardir, "escola"))
sys.dont_write_bytecode = True

import comum as C  # noqa: E402
import gltf  # noqa: E402
import masmorra as MA  # noqa: E402
import pecas_gothicas as G  # noqa: E402
import planta_inferno_5 as P  # noqa: E402

from gltf import Material  # noqa: E402

DIR_MODELO = os.path.join(C.BASE, "assets", "3d_model", "stages", "inferno_5")
DIR_TEX = os.path.join(DIR_MODELO, "textures")
RES_MODELO = "res://assets/3d_model/stages/inferno_5"
SAIDA_CENA = os.path.join(C.BASE, "scenes", "stages", "inferno_5", "inferno_5.tscn")
SAIDA_MINIMAPA = os.path.join(C.BASE, "scenes", "ui", "minimap_inferno_5.tscn")

ESP_PAREDE = 0.9
ESP_LAJE = 0.6
NAV_Y = 0.06

# ==========================================================================
# MATERIAIS — pedra negra, ferro, carne. O escuro vem do AMBIENTE baixo, nao
# de albedo baixo: pedra a 0,2 nao devolve luz nenhuma da arandela e vira
# buraco (a licao do inferno 3).
# ==========================================================================

MATS = [
    Material("i5_pedra", (0.40, 0.37, 0.36), 0.0, 0.95, textura="grey_cartago_01", uv_escala=3.0),
    Material("i5_pedra_esc", (0.24, 0.22, 0.22), 0.0, 0.95, textura="rock_wall_08", uv_escala=2.4),
    Material("i5_lajota", (0.36, 0.33, 0.31), 0.0, 0.9, textura="large_grey_tiles", uv_escala=2.6),
    Material("i5_teto", (0.22, 0.20, 0.19), 0.0, 1.0, textura="rock_wall_08", uv_escala=3.4),
    Material("i5_tijolo", (0.42, 0.26, 0.22), 0.0, 0.95, textura="brick_wall_02", uv_escala=2.4),
    Material("i5_tijolo_queimado", (0.30, 0.18, 0.14), 0.0, 0.95, textura="brick_wall_02", uv_escala=2.0),
    Material("i5_chapa", (0.40, 0.36, 0.34), 0.65, 0.55, textura="metal_plate", uv_escala=2.2),
    Material("i5_ferro", (0.46, 0.32, 0.24), 0.6, 0.7, textura="rusty_metal_02", uv_escala=1.6),
    Material("i5_grade_chao", (0.40, 0.31, 0.24), 0.5, 0.75, textura="rusty_metal_grid", uv_escala=1.4),
    Material("i5_ferro_chao", (0.34, 0.27, 0.22), 0.5, 0.8, textura="rusty_metal_02", uv_escala=2.4),
    Material("i5_osso_parede", (0.62, 0.56, 0.46), 0.0, 0.95, textura="rock_wall_08", uv_escala=2.0),
    Material("i5_osso", (0.80, 0.74, 0.62), 0.0, 0.85),
    Material("i5_cranio", (0.74, 0.68, 0.56), 0.0, 0.8),
    Material("i5_carne", (0.52, 0.12, 0.10), 0.0, 0.45, textura="brown_mud_02", uv_escala=2.2),
    Material("i5_carne_chao", (0.40, 0.08, 0.07), 0.0, 0.35, textura="brown_mud_02", uv_escala=2.6),
    Material("i5_veia", (0.9, 0.12, 0.06), 0.0, 0.4, emissivo=(0.85, 0.08, 0.03)),
    Material("i5_sangue", (0.24, 0.015, 0.015), 0.0, 0.12),
    Material("i5_brasa", (1.0, 0.45, 0.10), 0.0, 0.6, emissivo=(1.0, 0.42, 0.08)),
    Material("i5_chama", (1.0, 0.72, 0.32), 0.0, 0.6, emissivo=(1.0, 0.62, 0.22)),
    Material("i5_vela", (0.82, 0.76, 0.60), 0.0, 0.7),
    Material("i5_vitral", (0.55, 0.04, 0.04), 0.0, 0.3, emissivo=(0.62, 0.03, 0.02)),
    Material("i5_vitral_roxo", (0.30, 0.04, 0.30), 0.0, 0.3, emissivo=(0.34, 0.03, 0.30)),
    Material("i5_lampada", (1.0, 0.16, 0.10), 0.0, 0.5, emissivo=(1.0, 0.10, 0.06)),
    Material("i5_madeira", (0.30, 0.22, 0.16), 0.0, 0.9, textura="dark_wooden_planks", uv_escala=1.4),
    Material("i5_tubo", (0.62, 0.46, 0.24), 0.85, 0.35, textura="metal_plate", uv_escala=1.2),
    Material("i5_pano", (0.24, 0.20, 0.16), 0.0, 1.0),
    Material("i5_escuro", (0.012, 0.010, 0.010), 0.0, 0.95),
]

PAREDE = {"pedra": "i5_pedra", "osso": "i5_osso_parede", "carne": "i5_carne",
          "ferro": "i5_chapa", "orgao": "i5_tijolo", "fornalha": "i5_tijolo_queimado"}
CHAO = {"pedra": "i5_lajota", "osso": "i5_lajota", "carne": "i5_carne_chao",
        "ferro": "i5_grade_chao", "orgao": "i5_lajota", "fornalha": "i5_ferro_chao",
        "sangue": "i5_sangue"}
TETO = {"pedra": "i5_teto", "osso": "i5_teto", "carne": "i5_carne", "ferro": "i5_chapa",
        "orgao": "i5_teto", "fornalha": "i5_teto"}
RODAPE = {"pedra": "i5_pedra_esc", "osso": "i5_pedra_esc", "carne": "i5_carne",
          "ferro": "i5_ferro", "orgao": "i5_pedra_esc", "fornalha": "i5_ferro"}
PILASTRA = {"pedra": "i5_pedra_esc", "osso": "i5_osso_parede", "carne": "i5_osso",
            "ferro": "i5_ferro", "orgao": "i5_pedra_esc", "fornalha": "i5_ferro"}

COR_ARANDELA = (1.0, 0.34, 0.16, 1)
COR_VELA = (1.0, 0.62, 0.30, 1)
COR_BRASA = (1.0, 0.40, 0.10, 1)
COR_SANGUE = (0.95, 0.10, 0.06, 1)
COR_ROXA = (0.62, 0.16, 0.85, 1)


# ==========================================================================
# ajuda
# ==========================================================================

class Obra:
    """O que o gerador vai juntando: setores, colisao, luzes."""

    def __init__(self, planta, tamanho):
        self.planta = planta
        self.cena = gltf.Cena("../../../images/textures/polyhaven")
        for m in MATS:
            self.cena.material(m)
        self.setores = C.Setores(self.cena, tamanho, prefixo="i5")
        self.col = []
        self.luzes = []

    def caixa(self, mat, x0, x1, y0, y1, z0, z1, uv=2.0, colide=False):
        x0, x1 = sorted((x0, x1))
        z0, z1 = sorted((z0, z1))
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


def _face_interna(eixo, coord, sentido, a, b, prot):
    """Faixa colada na parede, avancando `prot` pro lado ABERTO."""
    c0, c1 = sorted((coord, coord - sentido * prot))
    if eixo == "x":
        return (a, b, c0, c1)
    return (c0, c1, a, b)


# ==========================================================================
# ESTRUTURA
# ==========================================================================

def estrutura(o):
    pl = o.planta
    # chao
    for (i0, i1, j, chao) in pl.corridas(lambda c: c["chao"]):
        mat = CHAO[chao]
        o.caixa(mat, i0, i1, -ESP_LAJE, 0.0, j, j + 1, 2.6)
        o.col.append((i0, i1, -0.45, 0.0, j, j + 1))
    # teto
    for (i0, i1, j, chave) in pl.corridas(lambda c: (c["teto"], c["tema"])):
        teto, tema = chave
        o.caixa(TETO[tema], i0, i1, teto, teto + ESP_LAJE, j, j + 1, 3.0)
        o.col.append((i0, i1, teto, teto + 0.45, j, j + 1))
    # paredes, crescendo PRA FORA
    d = random.Random("inferno5/parede")
    for (eixo, coord, a0, a1, teto, sentido, tema) in pl.faces_de_parede():
        esp = ESP_PAREDE * d.uniform(0.9, 1.4)
        c0, c1 = sorted((coord, coord + sentido * esp))
        if eixo == "x":
            o.caixa(PAREDE[tema], a0, a1, -ESP_LAJE, teto + ESP_LAJE, c0, c1, 2.6)
            o.col.append((a0, a1, -0.45, teto + 0.45, c0, c1))
        else:
            o.caixa(PAREDE[tema], c0, c1, -ESP_LAJE, teto + ESP_LAJE, a0, a1, 2.6)
            o.col.append((c0, c1, -0.45, teto + 0.45, a0, a1))
    # o vao entre teto baixo e teto alto (a boca do corredor na nave)
    for (eixo, coord, a0, a1, y0, y1, tema) in pl.degraus_de_teto():
        if eixo == "x":
            o.caixa(PAREDE[tema], a0, a1, y0, y1 + 0.1, coord - 0.3, coord + 0.3, 2.6)
        else:
            o.caixa(PAREDE[tema], coord - 0.3, coord + 0.3, y0, y1 + 0.1, a0, a1, 2.6)


def detalhes_de_parede(o):
    """Rodape, cornija e pilastra: o que tira a cara de caixa. Nenhum tem
    colisao (avancam no maximo 30 cm)."""
    pl = o.planta
    d = random.Random("inferno5/detalhe")
    for (eixo, coord, a0, a1, teto, sentido, tema) in pl.faces_de_parede():
        comp = a1 - a0
        x0, x1, z0, z1 = _face_interna(eixo, coord, sentido, a0, a1, 0.14)
        o.caixa(RODAPE[tema], x0, x1, 0.0, 0.55, z0, z1, 1.6)
        x0, x1, z0, z1 = _face_interna(eixo, coord, sentido, a0, a1, 0.28)
        o.caixa(RODAPE[tema], x0, x1, teto - 0.45, teto, z0, z1, 1.6)
        if teto >= 5.0 and comp >= 3.0:
            n = int(comp // 4.0)
            for k in range(n):
                t = a0 + (k + 0.5) * comp / max(n, 1)
                px0, px1, pz0, pz1 = _face_interna(eixo, coord, sentido, t - 0.3, t + 0.3, 0.32)
                o.caixa(PILASTRA[tema], px0, px1, 0.0, teto, pz0, pz1, 1.4)
                # vitral entre as pilastras nas salas altas
                if teto >= 9.0 and k + 1 < n and d.random() < 0.55:
                    tv = a0 + (k + 1.0) * comp / max(n, 1)
                    _vitral(o, eixo, coord, sentido, tv, teto, d)
        if tema == "carne":
            for _ in range(int(comp * 0.5)):
                t = d.uniform(a0 + 0.3, a1 - 0.3)
                h0 = d.uniform(0.0, teto * 0.4)
                h1 = min(teto, h0 + d.uniform(1.0, teto * 0.7))
                vx0, vx1, vz0, vz1 = _face_interna(eixo, coord, sentido, t - 0.05, t + 0.05, 0.05)
                o.caixa("i5_veia", vx0, vx1, h0, h1, vz0, vz1, 1.0)
        elif tema in ("ferro", "fornalha"):
            # dois canos correndo a parede inteira
            for (y, g) in ((2.8, 0.18), (3.25, 0.12)):
                if y + g < teto - 0.5:
                    cx0, cx1, cz0, cz1 = _face_interna(eixo, coord, sentido, a0, a1, 0.35)
                    if eixo == "x":
                        cz0 = cz1 - g if sentido < 0 else cz0
                        cz1 = cz0 + g
                    else:
                        cx0 = cx1 - g if sentido < 0 else cx0
                        cx1 = cx0 + g
                    o.caixa("i5_ferro", cx0, cx1, y, y + g, cz0, cz1, 1.0)
        elif tema == "osso" and comp >= 2.0:
            _prateleiras_de_cranios(o, eixo, coord, sentido, a0, a1, teto, d)


def _vitral(o, eixo, coord, sentido, t, teto, d):
    """Janela ogival acesa de vermelho (o inferno do lado de fora)."""
    base, topo = 3.0, min(teto - 1.4, 8.2)
    larg = 1.1
    x0, x1, z0, z1 = _face_interna(eixo, coord, sentido, t - larg * 0.5, t + larg * 0.5, 0.06)
    mat = "i5_vitral" if d.random() < 0.8 else "i5_vitral_roxo"
    o.caixa(mat, x0, x1, base, topo, z0, z1, 1.0)
    # moldura e a ponta
    fx0, fx1, fz0, fz1 = _face_interna(eixo, coord, sentido, t - larg * 0.5 - 0.18, t - larg * 0.5, 0.16)
    o.caixa("i5_pedra_esc", fx0, fx1, base, topo, fz0, fz1, 1.0)
    fx0, fx1, fz0, fz1 = _face_interna(eixo, coord, sentido, t + larg * 0.5, t + larg * 0.5 + 0.18, 0.16)
    o.caixa("i5_pedra_esc", fx0, fx1, base, topo, fz0, fz1, 1.0)
    prof = -sentido * 0.08
    for s in (-1.0, 1.0):
        if eixo == "x":
            a = (t + s * (larg * 0.5 + 0.09), topo, coord + prof)
            b = (t, topo + 1.0, coord + prof)
            lat = (0.0, 0.0, 1.0)
        else:
            a = (coord + prof, topo, t + s * (larg * 0.5 + 0.09))
            b = (coord + prof, topo + 1.0, t)
            lat = (1.0, 0.0, 0.0)
        o.viga("i5_pedra_esc", a, b, 0.2, 0.16, lat)
    # caixilho em cruz
    if eixo == "x":
        o.caixa("i5_pedra_esc", t - 0.05, t + 0.05, base, topo, min(z0, z1) - 0.03, max(z0, z1) + 0.03, 1.0)
    else:
        o.caixa("i5_pedra_esc", min(x0, x1) - 0.03, max(x0, x1) + 0.03, base, topo, t - 0.05, t + 0.05, 1.0)


def _prateleiras_de_cranios(o, eixo, coord, sentido, a0, a1, teto, d):
    for y in (1.0, 1.75, 2.5):
        if y > teto - 1.0:
            break
        x0, x1, z0, z1 = _face_interna(eixo, coord, sentido, a0 + 0.2, a1 - 0.2, 0.36)
        o.caixa("i5_pedra_esc", x0, x1, y - 0.06, y, z0, z1, 1.0)
        t = a0 + 0.35
        while t < a1 - 0.35:
            if d.random() < 0.85:
                s = d.uniform(0.15, 0.21)
                cx0, cx1, cz0, cz1 = _face_interna(eixo, coord, sentido, t - s * 0.5, t + s * 0.5, 0.06 + s)
                o.caixa("i5_cranio", cx0, cx1, y, y + s * 0.95, cz0, cz1, 0.5)
                # as orbitas: dois furos escuros na face de fora
                ox = -sentido * (0.06 + s + 0.005)
                for e in (-0.045, 0.045):
                    if eixo == "x":
                        o.caixa("i5_escuro", t + e - 0.025, t + e + 0.025, y + s * 0.5, y + s * 0.65,
                                coord + ox - 0.006, coord + ox + 0.006, 0.5)
                    else:
                        o.caixa("i5_escuro", coord + ox - 0.006, coord + ox + 0.006, y + s * 0.5,
                                y + s * 0.65, t + e - 0.025, t + e + 0.025, 0.5)
            t += d.uniform(0.24, 0.34)


def nervuras_dos_corredores(o):
    """Arco ogival a cada 5 m dos corredores: o ritmo de quem anda, e a
    leitura de "catedral" mesmo no corredor baixo."""
    pl = o.planta
    n = 0
    for (nome, x0, z0, x1, z1, teto, tema) in P.CORREDORES:
        eixo = "x" if (x1 - x0) >= (z1 - z0) else "z"
        comp = (x1 - x0) if eixo == "x" else (z1 - z0)
        if comp < 7.0:
            continue
        meia = ((z1 - z0) if eixo == "x" else (x1 - x0)) * 0.5
        mat = "i5_ferro" if tema == "ferro" else ("i5_osso" if tema == "carne" else "i5_pedra_esc")
        t = 2.5
        while t < comp - 2.0:
            if eixo == "x":
                cx, cz = x0 + t, (z0 + z1) * 0.5
            else:
                cx, cz = (x0 + x1) * 0.5, z0 + t
            c = pl.celula(cx, cz)
            # so' onde o corredor e' corredor dos dois lados (nao na boca da sala)
            ok = c is not None and c["sala"] == nome
            for s in (-meia + 0.3, meia - 0.3):
                q = pl.celula(cx + (0 if eixo == "x" else s), cz + (s if eixo == "x" else 0))
                ok = ok and q is not None and q["sala"] == nome
            if ok:
                G.arco_gotico(o.obj(cx, cz), mat, (cx, cz), eixo, meia, teto - 1.25, 1.0, 0.26, 0.34)
                n += 1
            t += 5.0
    return n


def pilares(o):
    for (x, z, r) in P.PILARES:
        c = o.planta.celula(x, z)
        teto = c["teto"] if c else 8.0
        tema = c["tema"] if c else "pedra"
        mat = "i5_ferro" if tema in ("ferro", "fornalha") else ("i5_osso" if tema == "carne" else "i5_pedra")
        o.caixa(mat, x - r, x + r, 0.0, teto, z - r, z + r, 2.0, colide=True)
        # base e capitel
        for (y0, y1, extra) in ((0.0, 0.6, 0.22), (teto - 1.2, teto - 0.7, 0.3)):
            o.caixa("i5_pedra_esc", x - r - extra, x + r + extra, y0, y1, z - r - extra, z + r + extra, 1.4)
        if tema == "osso":
            # cranios em volta do fuste
            d = random.Random("pilar_%d_%d" % (x, z))
            for y in (1.2, 1.6, 2.0, 2.4):
                for (dx, dz) in ((r + 0.08, 0), (-r - 0.08, 0), (0, r + 0.08), (0, -r - 0.08)):
                    if d.random() < 0.7:
                        o.caixa("i5_cranio", x + dx - 0.09, x + dx + 0.09, y, y + 0.17,
                                z + dz - 0.09, z + dz + 0.09, 0.5)


# ==========================================================================
# LUMINARIAS (geometria + luz)
# ==========================================================================

def arandela(o, nome, x, z, eixo, coord, sentido, cor=COR_ARANDELA, y=2.6, piscar="vela", energia=1.6):
    """Suporte de ferro na parede com a chama em cima."""
    x0, x1, z0, z1 = _face_interna(eixo, coord, sentido, (x if eixo == "x" else z) - 0.1,
                                   (x if eixo == "x" else z) + 0.1, 0.32)
    o.caixa("i5_ferro", x0, x1, y - 0.25, y - 0.1, z0, z1, 0.6)
    fx = x if eixo == "x" else coord - sentido * 0.28
    fz = coord - sentido * 0.28 if eixo == "x" else z
    o.caixa("i5_ferro", fx - 0.12, fx + 0.12, y - 0.1, y, fz - 0.12, fz + 0.12, 0.6)
    o.caixa("i5_chama", fx - 0.05, fx + 0.05, y, y + 0.22, fz - 0.05, fz + 0.05, 0.5)
    o.luz(nome, (fx, y + 0.35, fz), 7.0, energia * 1.7, cor, piscar, 0.8)


def braseiro(o, nome, x, z, energia=2.4, alcance=10.0):
    o.caixa("i5_ferro", x - 0.55, x + 0.55, 0.75, 1.0, z - 0.55, z + 0.55, 0.8, colide=True)
    for (dx, dz) in ((-0.4, -0.4), (0.4, -0.4), (0.4, 0.4), (-0.4, 0.4)):
        o.caixa("i5_ferro", x + dx - 0.05, x + dx + 0.05, 0.0, 0.8, z + dz - 0.05, z + dz + 0.05, 0.5)
    o.caixa("i5_brasa", x - 0.45, x + 0.45, 1.0, 1.12, z - 0.45, z + 0.45, 0.6)
    o.planta.bloquear(x - 0.55, z - 0.55, x + 0.55, z + 0.55, folga=0.3)
    o.luz(nome, (x, 1.8, z), alcance * 1.1, energia * 1.6, COR_BRASA, "", 0.9)


def velas(o, nome, x, z, quantas=7, d=None, energia=1.0, raio=0.5, y=0.0, luz=True):
    d = d or random.Random(nome)
    for _ in range(quantas):
        a = d.uniform(0, math.tau)
        r = d.uniform(0.0, raio)
        h = d.uniform(0.12, 0.45)
        px, pz = x + math.cos(a) * r, z + math.sin(a) * r
        o.caixa("i5_vela", px - 0.035, px + 0.035, y, y + h, pz - 0.035, pz + 0.035, 0.3)
        o.caixa("i5_chama", px - 0.015, px + 0.015, y + h, y + h + 0.06, pz - 0.015, pz + 0.015, 0.3)
    if luz:
        o.luz(nome, (x, y + 0.9, z), 5.5, energia * 1.6, COR_VELA, "vela", 0.6)


def lampada_vermelha(o, nome, x, z, teto, energia=1.6, alcance=8.0):
    """A luz de emergencia da ala de ferro: cupula vermelha com grade."""
    y = teto - 0.3
    o.caixa("i5_ferro", x - 0.25, x + 0.25, y, teto, z - 0.25, z + 0.25, 0.5)
    o.caixa("i5_lampada", x - 0.16, x + 0.16, y - 0.3, y, z - 0.16, z + 0.16, 0.5)
    for (dx, dz) in ((-0.19, 0), (0.19, 0), (0, -0.19), (0, 0.19)):
        o.caixa("i5_ferro", x + dx - 0.02, x + dx + 0.02, y - 0.34, y, z + dz - 0.02, z + dz + 0.02, 0.5)
    o.luz(nome, (x, y - 0.6, z), alcance, energia * 1.6, COR_SANGUE, "falha", 0.9)


def lustre_de_ossos(o, nome, x, z, teto, altura=6.5):
    """O lustre da nave: um aro de ossos pendurado por quatro correntes, com
    velas em cima."""
    y = altura
    raio = 2.2
    obj = o.obj(x, z)
    for k in range(10):
        a0 = math.tau * k / 10.0
        a1 = math.tau * (k + 1) / 10.0
        p0 = (x + math.cos(a0) * raio, y, z + math.sin(a0) * raio)
        p1 = (x + math.cos(a1) * raio, y, z + math.sin(a1) * raio)
        G.viga(obj, "i5_osso", p0, p1, 0.22, 0.22, (0, 1, 0))
        o.caixa("i5_cranio", p0[0] - 0.12, p0[0] + 0.12, y - 0.34, y - 0.12, p0[2] - 0.12, p0[2] + 0.12, 0.5)
        velas(o, nome + "_v%d" % k, (p0[0] + p1[0]) * 0.5, (p0[2] + p1[2]) * 0.5, 1,
              random.Random(nome + str(k)), y=y + 0.11, raio=0.0, luz=False)
    for k in range(4):
        a = math.tau * k / 4.0 + 0.4
        G.corrente(obj, "i5_ferro", (x + math.cos(a) * raio * 0.9, teto, z + math.sin(a) * raio * 0.9),
                   teto - y)
    o.luz(nome, (x, y + 0.5, z), 15.0, 3.6, COR_VELA, "vela", 1.0)


# ==========================================================================
# AS SALAS
# ==========================================================================

def sala_vestibulo(o):
    # a chegada: duas estatuas encapuzadas guardando a red valve e velas no chao
    for x in (59.5, 70.5):
        o.caixa("i5_pedra_esc", x - 0.7, x + 0.7, 0.0, 0.9, 122.6, 124.4, 1.0, colide=True)
        o.caixa("i5_pedra", x - 0.45, x + 0.45, 0.9, 3.0, 123.0, 124.0, 1.0)
        o.caixa("i5_pedra", x - 0.32, x + 0.32, 3.0, 3.55, 123.15, 123.9, 1.0)
        o.caixa("i5_escuro", x - 0.22, x + 0.22, 3.05, 3.4, 123.08, 123.16, 1.0)
        o.planta.bloquear(x - 0.7, 122.6, x + 0.7, 124.4, folga=0.3)
        velas(o, "vest_velas_%d" % int(x), x, 121.6, 9, energia=1.3)
    braseiro(o, "vest_braseiro", 65.0, 115.5, energia=2.0, alcance=9.0)
    o.luz("vest_valve", (65.0, 3.4, 124.6), 6.0, 0.9, COR_SANGUE, "pulso", 0.6)


def sala_sacristia(o):
    # armarios encostados, mesa com livros, um corpo encolhido
    o.caixa("i5_madeira", 72.6, 73.4, 0.0, 2.4, 100.0, 107.0, 1.2, colide=True)
    o.caixa("i5_madeira", 75.6, 77.8, 0.75, 0.85, 103.0, 104.6, 1.2, colide=True)
    for (dx, dz) in ((75.7, 103.1), (77.7, 103.1), (75.7, 104.5), (77.7, 104.5)):
        o.caixa("i5_madeira", dx - 0.05, dx + 0.05, 0.0, 0.75, dz - 0.05, dz + 0.05, 0.6)
    o.caixa("i5_pano", 76.0, 77.0, 0.85, 0.93, 103.3, 104.0, 0.5)
    o.planta.bloquear(72.6, 100.0, 73.4, 107.0, folga=0.3)
    o.planta.bloquear(75.6, 103.0, 77.8, 104.6, folga=0.3)
    velas(o, "sacristia_velas", 77.0, 103.8, 5, y=0.85, raio=0.4, energia=1.4)


def sala_antecamara(o):
    for x in (56.0, 74.0):
        braseiro(o, "ante_braseiro_%d" % int(x), x, 92.0, energia=2.6, alcance=11.0)
    # estandartes rasgados nas paredes leste/oeste
    d = random.Random("ante")
    for (x, s) in ((52.0, 1), (78.0, -1)):
        for z in (89.5, 94.5):
            o.caixa("i5_pano", x + s * 0.2 - 0.03, x + s * 0.2 + 0.03, 2.0, 5.8, z - 0.7, z + 0.7, 1.0)
            o.caixa("i5_veia", x + s * 0.24 - 0.01, x + s * 0.24 + 0.01, 3.4, 4.4, z - 0.12, z + 0.12, 1.0)
    _ = d


def sala_nave(o):
    pl = o.planta
    teto = 12.0
    # nervuras do teto entre os pilares (duas fileiras) e de pilar a pilar
    obj = o.obj(65.0, 63.0)
    for z in (54.0, 63.0, 72.0):
        G.viga(obj, "i5_pedra_esc", (52.0, teto - 1.0, z), (65.0, teto - 0.1, z), 0.4, 0.5, (0, 0, 1))
        G.viga(obj, "i5_pedra_esc", (65.0, teto - 0.1, z), (78.0, teto - 1.0, z), 0.4, 0.5, (0, 0, 1))
    for x in (52.0, 78.0):
        G.viga(obj, "i5_pedra_esc", (x, teto - 1.0, 54.0), (x, teto - 1.0, 72.0), 0.4, 0.5, (1, 0, 0))
    # a canaleta de sangue do meio: do portao ate' a antecamara
    o.caixa("i5_pedra_esc", 64.2, 65.8, 0.0, 0.03, 47.0, 79.5, 1.0)
    o.caixa("i5_sangue", 64.45, 65.55, 0.03, 0.045, 47.0, 79.5, 1.0)
    # o portao dos tres selos: arco grande na parede norte, com os tres
    # sigilos apagados em cima (o script acende cada um)
    for x in (61.4, 68.6):
        o.caixa("i5_pedra_esc", x - 0.6, x + 0.6, 0.0, 7.5, 45.6, 46.6, 1.2)
    o.caixa("i5_pedra_esc", 60.8, 69.2, 7.5, 8.6, 45.6, 46.6, 1.2)
    o.caixa("i5_carne", 60.8, 69.2, 6.0, 7.5, 45.75, 45.9, 1.0)
    # o lustre de ossos
    lustre_de_ossos(o, "nave_lustre", 65.0, 63.0, teto, 7.0)
    # correntes soltas do teto
    d = random.Random("nave_correntes")
    for _ in range(9):
        x, z = d.uniform(48, 82), d.uniform(50, 77)
        if abs(x - 52) < 2 or abs(x - 78) < 2:
            continue
        G.corrente(o.obj(x, z), "i5_ferro", (x, teto, z), d.uniform(2.5, 6.0))
    for (x, z) in ((47.5, 50.0), (82.5, 50.0), (47.5, 76.0), (82.5, 76.0)):
        braseiro(o, "nave_braseiro_%d_%d" % (x, z), x, z, energia=2.2, alcance=11.0)
    _ = pl


def sala_ossuario(o):
    d = random.Random("ossuario")
    # montes de ossos (sem colisao, baixos) e uma pira de cranios no meio
    for _ in range(26):
        x, z = d.uniform(16, 32), d.uniform(80, 98)
        if not o.planta.aberta(x, z) or (abs(x - 24) < 2.2 and abs(z - 89.5) < 2.2):
            continue
        for _k in range(d.randint(3, 7)):
            px, pz = x + d.uniform(-0.5, 0.5), z + d.uniform(-0.5, 0.5)
            comp = d.uniform(0.3, 0.6)
            a = d.uniform(0, math.pi)
            G.viga(o.obj(px, pz), "i5_osso", (px - math.cos(a) * comp * 0.5, 0.04, pz - math.sin(a) * comp * 0.5),
                   (px + math.cos(a) * comp * 0.5, 0.06, pz + math.sin(a) * comp * 0.5), 0.06, 0.06, (0, 1, 0))
        if d.random() < 0.5:
            o.caixa("i5_cranio", x - 0.1, x + 0.1, 0.0, 0.18, z - 0.1, z + 0.1, 0.5)
    # pira
    for (k, y) in enumerate((0.0, 0.18, 0.36, 0.54, 0.72)):
        r = 1.0 - k * 0.18
        a = 0.0
        while a < math.tau:
            px, pz = 24.0 + math.cos(a) * r, 89.5 + math.sin(a) * r
            o.caixa("i5_cranio", px - 0.1, px + 0.1, y, y + 0.18, pz - 0.1, pz + 0.1, 0.5)
            a += 0.42 / max(r, 0.3)
    o.col.append((22.8, 25.2, 0.0, 0.9, 88.3, 90.7))
    o.planta.bloquear(22.8, 88.3, 25.2, 90.7, folga=0.3)
    velas(o, "ossuario_pira", 24.0, 89.5, 12, raio=1.6, energia=1.8)
    for (x, z) in ((16.0, 80.5), (32.0, 97.5)):
        velas(o, "ossuario_velas_%d" % int(x), x, z, 6, energia=1.1)


def salas_celas(o):
    for (nome, z0, z1) in (("cela_1", 52.0, 57.0), ("cela_2", 64.0, 69.0)):
        # grade da cela, meio aberta, na boca (x = 20)
        for k in range(7):
            z = z0 + 0.4 + k * 0.7
            if k in (3, 4):
                continue
            o.caixa("i5_ferro", 19.85, 20.0, 0.0, 3.6, z - 0.03, z + 0.03, 0.5, colide=False)
        o.caixa("i5_ferro", 19.8, 20.05, 3.3, 3.45, z0 + 0.2, z1 - 0.2, 0.5)
        # grilhoes na parede do fundo e um corpo sentado
        for zz in (z0 + 1.6, z1 - 1.6):
            G.corrente(o.obj(13.2, zz), "i5_ferro", (13.15, 2.4, zz), 0.9)
        o.caixa("i5_pano", 13.2, 14.0, 0.0, 0.9, (z0 + z1) * 0.5 - 0.35, (z0 + z1) * 0.5 + 0.35, 0.6)
        o.caixa("i5_cranio", 13.4, 13.75, 0.9, 1.2, (z0 + z1) * 0.5 - 0.16, (z0 + z1) * 0.5 + 0.16, 0.5)
    o.luz("celas_luz", (21.5, 3.2, 61.0), 7.0, 1.0, COR_SANGUE, "falha", 0.6)


def sala_cisterna(o):
    d = random.Random("cisterna")
    teto = 8.0
    # ganchos de acougue com carcacas penduradas
    for _ in range(14):
        x, z = d.uniform(10, 34), d.uniform(17, 39)
        if not o.planta.aberta(x, z) or (x < 14 and abs(z - 28) < 4):
            continue
        comp = d.uniform(2.0, 3.5)
        G.corrente(o.obj(x, z), "i5_ferro", (x, teto, z), comp)
        y = teto - comp
        o.caixa("i5_carne", x - 0.28, x + 0.28, y - 1.6, y, z - 0.2, z + 0.2, 0.8)
        o.caixa("i5_osso", x - 0.32, x + 0.32, y - 0.6, y - 0.5, z - 0.05, z + 0.05, 0.5)
    # canos que pingam sangue nas paredes
    for (x, z) in ((7.0, 22.0), (7.0, 34.0), (37.0, 22.0), (37.0, 34.0)):
        o.caixa("i5_ferro", x - 0.25, x + 0.25, 2.0, teto, z - 0.25, z + 0.25, 1.0)
        o.caixa("i5_ferro", x - 0.35, x + 0.35, 1.8, 2.1, z - 0.35, z + 0.35, 1.0)
        o.caixa("i5_sangue", x - 0.06, x + 0.06, 0.0, 1.8, z - 0.06, z + 0.06, 0.5)
    altar_do_selo(o, P.SELOS[0])
    for (x, z) in ((14.0, 20.0), (14.0, 36.0), (32.0, 28.0)):
        braseiro(o, "cisterna_braseiro_%d_%d" % (x, z), x, z, energia=2.0, alcance=10.0)


def sala_coro(o):
    """O coro: o ORGAO na parede norte (os tubos de latao subindo ate' o
    teto), o console, os bancos do coro e a rosacea vermelha em cima."""
    teto = 14.0
    d = random.Random("orgao")
    x = 54.0
    while x < 76.0:
        larg = d.uniform(0.28, 0.5)
        meio = abs(x - 65.0)
        alto = 12.5 - meio * 0.42 + d.uniform(-0.6, 0.6)
        o.caixa("i5_tubo", x, x + larg, 2.2, alto, -21.6, -21.6 + larg, 1.0)
        o.caixa("i5_escuro", x + larg * 0.25, x + larg * 0.75, 2.6, 2.75, -21.62 + larg, -21.6 + larg + 0.01, 0.5)
        x += larg + 0.06
    o.caixa("i5_madeira", 54.0, 76.0, 0.0, 2.2, -21.9, -20.6, 1.4, colide=True)
    # console
    o.caixa("i5_madeira", 62.8, 67.2, 0.0, 1.2, -19.6, -18.4, 1.2, colide=True)
    o.caixa("i5_osso", 63.0, 67.0, 1.2, 1.28, -19.4, -18.7, 0.5)
    o.planta.bloquear(54.0, -21.9, 76.0, -20.6, folga=0.4)
    o.planta.bloquear(62.8, -19.6, 67.2, -18.4, folga=0.3)
    # rosacea em cima do orgao
    G.arco_gotico(o.obj(65.0, -21.8), "i5_pedra_esc", (65.0, -21.85), "x", 3.4, 12.6, 1.2, 0.3, 0.2)
    o.caixa("i5_vitral", 62.4, 67.6, 12.6, 13.6, -21.95, -21.85, 1.0)
    # bancos do coro, de frente pro orgao
    for z in (-10.0, -7.0, -4.0):
        for (xa, xb) in ((55.0, 60.0), (70.0, 75.0)):
            o.caixa("i5_madeira", xa, xb, 0.42, 0.5, z - 0.3, z + 0.3, 1.2, colide=True)
            o.caixa("i5_madeira", xa, xb, 0.5, 1.1, z + 0.25, z + 0.33, 1.2)
            o.planta.bloquear(xa, z - 0.3, xb, z + 0.33, folga=0.2)
    altar_do_selo(o, P.SELOS[2])
    for (x, z) in ((54.5, -15.0), (75.5, -15.0)):
        braseiro(o, "coro_braseiro_%d" % int(x), x, z, energia=2.2, alcance=11.0)
    o.luz("coro_orgao", (65.0, 9.0, -19.5), 12.0, 1.8, COR_SANGUE, "pulso", 0.8)


def sala_relicario(o):
    for x in (86.5, 93.5):
        for y in (0.9, 1.7, 2.5):
            o.caixa("i5_madeira", x - 0.3, x + 0.3, y - 0.05, y, -5.6, 1.6, 1.0)
            for z in (-5.0, -3.6, -2.2, -0.8, 0.6):
                o.caixa("i5_cranio", x - 0.12, x + 0.12, y, y + 0.22, z - 0.12, z + 0.12, 0.5)
    velas(o, "relicario_velas", 90.0, -3.0, 9, raio=0.8, energia=1.2)


def sala_galeria(o):
    """Os enforcados: corpos enrolados em pano, de cabeca pra baixo, em
    correntes entre os pilares; uma passarela de ferro em volta, no alto
    (enfeite, sem acesso), e luz de emergencia vermelha."""
    teto = 9.0
    d = random.Random("galeria")
    for _ in range(16):
        x, z = d.uniform(96, 121), d.uniform(17, 39)
        if any(abs(x - px) < 1.6 and abs(z - pz) < 1.6 for (px, pz, _r) in P.PILARES):
            continue
        comp = d.uniform(1.5, 3.4)
        G.corrente(o.obj(x, z), "i5_ferro", (x, teto, z), comp)
        y = teto - comp
        o.caixa("i5_pano", x - 0.22, x + 0.22, y - 1.75, y, z - 0.18, z + 0.18, 0.8)
        o.caixa("i5_carne", x - 0.13, x + 0.13, y - 2.0, y - 1.75, z - 0.13, z + 0.13, 0.5)
    # passarela (sem colisao: ninguem sobe)
    for (x0, x1, z0, z1) in ((93.0, 123.0, 14.6, 16.0), (93.0, 123.0, 40.0, 41.4)):
        o.caixa("i5_grade_chao", x0, x1, 5.0, 5.15, z0, z1, 1.0)
        zz = z1 if z0 < 20 else z0
        o.caixa("i5_ferro", x0, x1, 6.0, 6.08, zz - 0.04, zz + 0.04, 1.0)
        x = x0 + 1.0
        while x < x1:
            o.caixa("i5_ferro", x - 0.04, x + 0.04, 5.15, 6.0, zz - 0.04, zz + 0.04, 0.5)
            x += 1.5
    for (x, z) in ((100.0, 29.0), (116.0, 29.0), (108.0, 18.0), (108.0, 38.0)):
        lampada_vermelha(o, "galeria_lamp_%d_%d" % (x, z), x, z, teto, energia=1.8, alcance=10.0)


def sala_deposito(o):
    d = random.Random("deposito")
    for (x, z) in ((111.4, 57.0), (117.0, 57.2), (117.2, 51.0)):
        s = d.uniform(0.9, 1.2)
        o.caixa("i5_madeira", x - s * 0.5, x + s * 0.5, 0.0, s, z - s * 0.5, z + s * 0.5, 1.0, colide=True)
        o.planta.bloquear(x - s * 0.5, z - s * 0.5, x + s * 0.5, z + s * 0.5, folga=0.3)
    lampada_vermelha(o, "deposito_lamp", 114.0, 54.0, 4.0, energia=1.3, alcance=7.0)


def sala_fornalha(o):
    """A fornalha: a boca acesa na parede leste, calhas de brasa correndo as
    paredes, tremonhas penduradas e o selo no meio do calor."""
    teto = 9.0
    # a boca da fornalha (parede leste, x = 122)
    o.caixa("i5_ferro", 120.6, 122.0, 0.0, 6.2, 78.5, 87.5, 1.4)
    o.caixa("i5_brasa", 120.4, 120.6, 0.8, 4.6, 80.0, 86.0, 1.0)
    for z in (80.4, 81.6, 82.8, 84.0, 85.2):
        o.caixa("i5_ferro", 120.2, 120.4, 0.8, 4.6, z - 0.06, z + 0.06, 0.5)
    o.luz("fornalha_boca", (118.6, 2.6, 83.0), 14.0, 3.4, COR_BRASA, "pulso", 1.2)
    # calhas de brasa nas paredes norte e sul
    for (z0, z1) in ((66.6, 67.4), (98.6, 99.4)):
        o.caixa("i5_ferro", 98.0, 120.0, 0.0, 0.5, z0 - 0.15, z1 + 0.15, 1.0, colide=True)
        o.caixa("i5_brasa", 98.2, 119.8, 0.5, 0.56, z0, z1, 1.0)
        for x in (102.0, 110.0, 118.0):
            o.luz("fornalha_calha_%d_%d" % (x, z0), (x, 1.2, (z0 + z1) * 0.5), 7.0, 1.6, COR_BRASA, "vela", 0.9)
    # tremonhas penduradas
    for (x, z) in ((104.0, 83.0), (114.0, 83.0)):
        G.corrente(o.obj(x, z), "i5_ferro", (x, teto, z), 2.2)
        o.caixa("i5_ferro", x - 1.0, x + 1.0, 4.6, 6.8, z - 1.0, z + 1.0, 1.0)
        o.caixa("i5_brasa", x - 0.3, x + 0.3, 4.4, 4.6, z - 0.3, z + 0.3, 0.5)
    altar_do_selo(o, P.SELOS[1])


def sala_santuario(o):
    """O santuario: um ventre de pedra e carne com COSTELAS gigantes
    arqueando de uma parede a' outra, e o coracao no altar."""
    for z in (16.0, 21.0, 26.0, 31.0):
        G.costela(o.obj(65.0, z), "i5_osso", (50.6, 0.0, z), (79.4, 0.0, z), 9.6, 0.55, 9)
    # altar com o coracao
    o.caixa("i5_pedra_esc", 63.0, 67.0, 0.0, 1.0, 24.0, 28.0, 1.2, colide=True)
    o.caixa("i5_carne", 64.1, 65.9, 1.0, 2.5, 25.1, 26.9, 0.8)
    for k in range(6):
        a = k * math.tau / 6.0
        o.viga("i5_veia", (65.0, 1.8, 26.0), (65.0 + math.cos(a) * 2.2, 0.02, 26.0 + math.sin(a) * 2.2),
               0.08, 0.08, (0, 1, 0))
    o.planta.bloquear(63.0, 24.0, 67.0, 28.0, folga=0.3)
    o.luz("santuario_coracao", (65.0, 3.2, 26.0), 13.0, 2.4, COR_SANGUE, "pulso", 1.0)
    for (x, z) in ((53.0, 14.5), (77.0, 14.5), (53.0, 34.0), (77.0, 34.0)):
        velas(o, "santuario_velas_%d_%d" % (x, z), x, z, 8, energia=1.2)
    o.luz("santuario_valve", (65.0, 3.4, 13.4), 6.0, 0.9, COR_SANGUE, "pulso", 0.6)


def altar_do_selo(o, selo):
    """O pedestal do selo (o sigilo aceso em cima e' do script)."""
    x, z = selo["x"], selo["z"]
    o.caixa("i5_ferro", x - 0.8, x + 0.8, 0.0, 0.35, z - 0.8, z + 0.8, 1.0, colide=True)
    o.caixa("i5_pedra_esc", x - 0.55, x + 0.55, 0.35, 1.05, z - 0.55, z + 0.55, 1.0, colide=True)
    o.caixa("i5_ferro", x - 0.7, x + 0.7, 1.05, 1.15, z - 0.7, z + 0.7, 1.0, colide=True)
    for (dx, dz) in ((-0.7, -0.7), (0.7, -0.7), (0.7, 0.7), (-0.7, 0.7)):
        o.caixa("i5_osso", x + dx - 0.07, x + dx + 0.07, 1.15, 1.9, z + dz - 0.07, z + dz + 0.07, 0.5)
        o.caixa("i5_chama", x + dx - 0.04, x + dx + 0.04, 1.9, 2.02, z + dz - 0.04, z + dz + 0.04, 0.5)


def luzes_dos_corredores(o):
    """Arandela vermelha a cada 8 m, alternando as paredes. Uma em cada
    quatro FALHA (`piscar` = "falha")."""
    n = 0
    for (nome, x0, z0, x1, z1, teto, tema) in P.CORREDORES:
        eixo = "x" if (x1 - x0) >= (z1 - z0) else "z"
        comp = (x1 - x0) if eixo == "x" else (z1 - z0)
        if comp < 6.0:
            continue
        t = 3.5
        lado = 0
        while t < comp - 2.0:
            if eixo == "x":
                x = x0 + t
                coord, sentido = (z0, -1) if lado % 2 == 0 else (z1, 1)
                c = o.planta.celula(x, (z0 + z1) * 0.5)
                ok = c is not None and c["sala"] == nome and o.planta.celula(x, coord - sentido * 0.5) is not None \
                    and o.planta.celula(x, coord + sentido * 0.5) is None
                if ok:
                    if tema == "ferro":
                        lampada_vermelha(o, "%s_lamp_%d" % (nome, n), x, (z0 + z1) * 0.5, teto, 1.3, 7.0)
                    else:
                        arandela(o, "%s_aran_%d" % (nome, n), x, 0.0, "x", coord, sentido,
                                 piscar="falha" if n % 4 == 3 else "vela")
            else:
                z = z0 + t
                coord, sentido = (x0, -1) if lado % 2 == 0 else (x1, 1)
                c = o.planta.celula((x0 + x1) * 0.5, z)
                ok = c is not None and c["sala"] == nome and o.planta.celula(coord - sentido * 0.5, z) is not None \
                    and o.planta.celula(coord + sentido * 0.5, z) is None
                if ok:
                    if tema == "ferro":
                        lampada_vermelha(o, "%s_lamp_%d" % (nome, n), (x0 + x1) * 0.5, z, teto, 1.3, 7.0)
                    else:
                        arandela(o, "%s_aran_%d" % (nome, n), 0.0, z, "z", coord, sentido,
                                 piscar="falha" if n % 4 == 3 else "vela")
            n += 1
            lado += 1
            t += 8.0


def montar(tamanho):
    pl = P.montar()
    o = Obra(pl, tamanho)
    estrutura(o)
    detalhes_de_parede(o)
    nervuras_dos_corredores(o)
    pilares(o)
    sala_vestibulo(o)
    sala_sacristia(o)
    sala_antecamara(o)
    sala_nave(o)
    sala_ossuario(o)
    salas_celas(o)
    sala_cisterna(o)
    sala_coro(o)
    sala_relicario(o)
    sala_galeria(o)
    sala_deposito(o)
    sala_fornalha(o)
    sala_santuario(o)
    luzes_dos_corredores(o)
    return o


# ==========================================================================
# DADOS DO JOGO (o .json que o inferno_5.gd le)
# ==========================================================================

def dados(o):
    pl = o.planta
    salas = {}
    for nome, s in pl.salas.items():
        salas[nome] = {"x0": s["x0"], "z0": s["z0"], "x1": s["x1"], "z1": s["z1"], "teto": s["teto"]}
    nav = pl.navegaveis()
    principal = MA.ilhas(nav)[0]

    def pontos_da_emboscada(sala):
        s = pl.salas[sala]
        d = random.Random("emboscada/" + sala)
        saida = []
        tentativas = 0
        while len(saida) < 8 and tentativas < 400:
            tentativas += 1
            x = d.uniform(s["x0"] + 3, s["x1"] - 3)
            z = d.uniform(s["z0"] + 3, s["z1"] - 3)
            if (int(math.floor(x)), int(math.floor(z))) not in principal:
                continue
            if any((x - a) ** 2 + (z - b) ** 2 < 16 for (a, b) in saida):
                continue
            saida.append((round(x, 2), round(z, 2)))
        return saida

    return {
        "nota": "gerado por tools/godot/inferno_5/gerar_cena_inferno_5.py — nao editar",
        "salas": salas,
        "selos": P.SELOS,
        "grades": {k: [list(g) for g in v] for k, v in P.GRADES.items()},
        "emboscada_ondas": P.EMBOSCADA_ONDAS,
        "emboscada_pontos": {k: pontos_da_emboscada(k) for k in P.GRADES},
        "portao": list(P.PORTAO),
        "inimigos": [{"sala": s, "x": x, "z": z} for (s, x, z) in P.INIMIGOS],
        "lekrosos": [{"id": i, "x": x, "z": z, "ronda": [list(r) for r in ronda]}
                     for (i, x, z, ronda) in P.LEKROSOS],
        "itens": [{"sala": s, "x": x, "z": z, "tipo": t} for (s, x, z, t) in P.ITENS],
        "olhos": [list(p) for p in P.OLHOS],
        "luzes_por_sala": _luzes_por_sala(o),
    }


def _luzes_por_sala(o):
    """Nome das luzes de cada sala: o script apaga uma sala inteira no susto."""
    saida = {}
    for luz in o.luzes:
        x, _y, z = luz["pos"]
        c = o.planta.celula(x, z)
        if c is None:
            continue
        saida.setdefault(c["sala"], []).append(luz["nome"])
    return saida


# ==========================================================================
# O MAPA (prancha do menu e minimapa)
# ==========================================================================

C_FORA = (12, 9, 9)
C_CORREDOR = (112, 84, 72)
C_SALA = (138, 104, 88)
C_SALA_BRD = (40, 22, 20)
C_SELO = (210, 60, 40)
C_RV = (220, 40, 30)
RES = 2048
SS = 2


def mapa(o):
    from PIL import Image, ImageDraw
    pl = o.planta
    x0, z0, x1, z1 = pl.limites()
    x0, z0, x1, z1 = x0 - 6, z0 - 6, x1 + 6, z1 + 6
    cx, cz = (x0 + x1) * 0.5, (z0 + z1) * 0.5
    meio = max(x1 - x0, z1 - z0) * 0.5
    X0, Z0, TAM = cx - meio, cz - meio, meio * 2.0
    N = RES * SS
    ppm = N / TAM

    def p(x, z):
        return ((x - X0) * ppm, (z - Z0) * ppm)

    img = Image.new("RGB", (N, N), C_FORA)
    dr = ImageDraw.Draw(img)
    borda = max(1, int(0.5 * ppm))
    # contorno: as celulas abertas, engordadas, na cor da borda
    for (i0, i1, j, _k) in pl.corridas(lambda c: 0):
        a = p(i0 - 0.5, j - 0.5)
        b = p(i1 + 0.5, j + 1.5)
        dr.rectangle([a, b], fill=C_SALA_BRD)
    for (i0, i1, j, sala) in pl.corridas(lambda c: c["sala"]):
        cor = C_SALA if sala in pl.salas else C_CORREDOR
        dr.rectangle([p(i0, j), p(i1, j + 1)], fill=cor)
    for (x, z, r) in P.PILARES:
        dr.rectangle([p(x - r, z - r), p(x + r, z + r)], fill=C_SALA_BRD)
    for s in P.SELOS:
        r = 1.2
        dr.ellipse([p(s["x"] - r, s["z"] - r), p(s["x"] + r, s["z"] + r)], fill=C_SELO,
                   outline=C_SALA_BRD, width=borda)
    for rv in (P.RED_VALVE_ENTRADA, P.RED_VALVE_SAIDA):
        dr.rectangle([p(rv["x"] - 1.0, rv["z"] - 0.5), p(rv["x"] + 1.0, rv["z"] + 0.5)], fill=C_RV)
    # o portao: uma barra atravessada
    _e, zp, xa, xb = P.PORTAO
    dr.rectangle([p(xa, zp - 0.4), p(xb, zp + 0.4)], fill=C_SELO)
    img = img.resize((RES, RES), Image.LANCZOS)
    os.makedirs(DIR_TEX, exist_ok=True)
    png = os.path.join(DIR_TEX, "T_inferno5map.png")
    img.save(png)

    zonas = []
    for nome, s in pl.salas.items():
        zonas.append({"id": nome, "tipo": "sala", "x0": s["x0"], "z0": s["z0"], "x1": s["x1"], "z1": s["z1"]})
    for (nome, a, b, c, d, _t, _tema) in P.CORREDORES:
        zonas.append({"id": nome, "tipo": "corredor", "x0": a, "z0": b, "x1": c, "z1": d})
    pontos = [
        {"id": "red_valve_entrada", "chave": "MAP_POI_I5_ENTRADA", "tipo": "local",
         "x": P.RED_VALVE_ENTRADA["x"], "z": P.RED_VALVE_ENTRADA["z"] - 1.5},
        {"id": "red_valve_saida", "chave": "MAP_POI_I5_SAIDA", "tipo": "saida",
         "x": P.RED_VALVE_SAIDA["x"], "z": P.RED_VALVE_SAIDA["z"] + 1.5},
        {"id": "nave", "chave": "MAP_POI_I5_NAVE", "tipo": "marco", "x": 65.0, "z": 63.0},
    ]
    for s in P.SELOS:
        pontos.append({"id": s["id"], "chave": "MAP_POI_I5_SELO", "tipo": "marco", "x": s["x"], "z": s["z"]})
    meta = {
        "nota": "planta do inferno 5, coberta por T_inferno5map.png; gerado por "
                "tools/godot/inferno_5/gerar_cena_inferno_5.py",
        "nome": "MAP_NOME_INFERNO_5",
        "mundo_x0": round(X0, 2), "mundo_z0": round(Z0, 2),
        "tamanho_m": round(TAM, 2), "resolucao": RES,
        "nevoa": {"resolucao": 256, "raio_m": 7.0, "margem_m": 1.0},
        "zonas": zonas,
        "pontos": pontos,
    }
    js = os.path.join(DIR_MODELO, "inferno5map.json")
    json.dump(meta, open(js, "w", encoding="utf-8"), indent=1)

    c = C.Cena()
    id_mini = c.externo("PackedScene", "res://scenes/ui/minimap.tscn")
    id_tex = c.externo("Texture2D", RES_MODELO + "/textures/T_inferno5map.png")
    c.no("Minimap", instancia=id_mini, props=[
        ("dados_json", '"%s/inferno5map.json"' % RES_MODELO),
        ("textura_mapa", 'ExtResource("%s")' % id_tex),
        ("margem_px", "Vector2(26, 162)"),
        ("so_maycow_normal", "false"),
        ("pontos_no_minimapa", "true"),
        ("alcance_m", "46.0"),
        ("zoom_min_m", "26.0"),
        ("zoom_max_m", "170.0"),
        ("zoom_inicial_m", "70.0"),
        ("grade_m", "10.0"),
    ])
    c.gravar(SAIDA_MINIMAPA)
    return png, js


# ==========================================================================
# A CENA
# ==========================================================================

def escrever_cena(o, nav):
    c = C.Cena()
    id_player = c.externo("PackedScene", "res://scenes/player/player.tscn")
    id_pause = c.externo("PackedScene", "res://scenes/configs/pause.tscn")
    id_fade = c.externo("PackedScene", "res://scenes/configs/fade.tscn")
    id_mini = c.externo("PackedScene", "res://scenes/ui/minimap_inferno_5.tscn")
    id_script = c.externo("Script", "res://scripts/stages/inferno_5/inferno_5.gd")
    id_estrutura = c.externo("PackedScene", RES_MODELO + "/inferno_5_estrutura.gltf")
    id_rv = c.externo("PackedScene", "res://scenes/effects/porta_red_valve.tscn")
    s_drone = c.externo("AudioStream", "res://assets/sounds/cenarios/drone_inferno.ogg")
    s_fantasma = c.externo("AudioStream", "res://assets/sounds/escola/atmosfera_fantasma.ogg")
    s_gota = c.externo("AudioStream", "res://assets/sounds/escola/goteira_porao.ogg")
    s_lava = c.externo("AudioStream", "res://assets/sounds/cenarios/lava.ogg")
    s_zumbido = c.externo("AudioStream", "res://assets/sounds/escola/zumbido_eletrico.ogg")
    s_batimento = c.externo("AudioStream", "res://assets/sounds/igreja/batimento_lento.ogg")
    s_sussurro = c.externo("AudioStream", "res://assets/sounds/igreja/sussurro_culto.ogg")
    s_grito = c.externo("AudioStream", "res://assets/sounds/igreja/grito_monstro.ogg")

    _ambiente(c)
    _navmesh(c, nav)
    _particulas(c)

    c.no("inferno_5", tipo="Node3D", props=[
        ("script", 'ExtResource("%s")' % id_script),
        ("maycow_normal", "false"),
        ("salvar_ao_entrar", "true"),
        ("nevoa_do_player", '"minima"'),
        ("dados_json", '"%s/inferno_5_dados.json"' % RES_MODELO),
    ])
    c.no("WorldEnvironment", tipo="WorldEnvironment", pai=".",
         props=[("environment", 'SubResource("ambiente")')])
    c.no("Pause", pai=".", instancia=id_pause)
    c.no("fade", pai=".", instancia=id_fade)
    c.no("minimapa", pai=".", instancia=id_mini)
    c.no("Player", pai=".", instancia=id_player,
         props=[("transform", C.transform_pos((65.0, 1.05, 119.0), 0.0))])
    c.no("estrutura", pai=".", instancia=id_estrutura)
    C.emitir_colisoes(c, o.col)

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

    # as duas red valves (o nome do no' e' o ponto de chegada)
    for (nome, rv) in (("red_valve_entrada", P.RED_VALVE_ENTRADA), ("red_valve_saida", P.RED_VALVE_SAIDA)):
        c.no(nome, pai=".", instancia=id_rv,
             props=[("transform", C.transform_pos((rv["x"], 0.0, rv["z"]), rv["giro"])),
                    ("cena_destino", '"res://scenes/stages/capela/capela.tscn"'),
                    ("ponto_destino", '"red_valve"'),
                    ("com_prompt", "true")])

    c.no("NavigationRegion3D", tipo="NavigationRegion3D", pai=".",
         props=[("navigation_mesh", 'SubResource("navmesh")'), ("navigation_layers", "5")])

    # sons de lugar
    c.no("sons", tipo="Node3D", pai=".")
    c.no("drone", tipo="AudioStreamPlayer", pai="sons",
         props=[("stream", 'ExtResource("%s")' % s_drone), ("volume_db", "-15.0"), ("autoplay", "true")])
    c.no("atmosfera", tipo="AudioStreamPlayer", pai="sons",
         props=[("stream", 'ExtResource("%s")' % s_fantasma), ("volume_db", "-19.0"), ("autoplay", "true")])
    for (nome, stream, pos, vol, unit, maxd) in (
            ("gota_cisterna", s_gota, (22.0, 3.0, 28.0), -6.0, 4.0, 22.0),
            ("gota_celas", s_gota, (17.0, 2.5, 60.0), -9.0, 3.0, 14.0),
            ("fornalha", s_lava, (116.0, 2.0, 83.0), -2.0, 6.0, 30.0),
            ("zumbido_galeria", s_zumbido, (108.0, 6.0, 29.0), -14.0, 4.0, 18.0),
            ("zumbido_deposito", s_zumbido, (114.0, 3.0, 54.0), -14.0, 3.0, 12.0),
            ("coracao", s_batimento, (65.0, 2.0, 26.0), -3.0, 5.0, 30.0)):
        c.no(nome, tipo="AudioStreamPlayer3D", pai="sons",
             props=[("transform", C.transform_pos(pos)), ("stream", 'ExtResource("%s")' % stream),
                    ("volume_db", "%.1f" % vol), ("unit_size", "%.1f" % unit),
                    ("max_distance", "%.1f" % maxd), ("autoplay", "true")])
    c.no("sussurro", tipo="AudioStreamPlayer3D", pai="sons",
         props=[("stream", 'ExtResource("%s")' % s_sussurro), ("volume_db", "-10.0"),
                ("unit_size", "5.0"), ("max_distance", "24.0")])
    c.no("grito", tipo="AudioStreamPlayer3D", pai="sons",
         props=[("stream", 'ExtResource("%s")' % s_grito), ("volume_db", "-8.0"),
                ("unit_size", "6.0"), ("max_distance", "60.0")])

    c.no("cinza", tipo="GPUParticles3D", pai=".", grupos=["segue_camera"],
         props=[("transform", C.transform_pos((65.0, 2.5, 100.0))),
                ("amount", "260"), ("lifetime", "9.0"), ("preprocess", "6.0"),
                ("visibility_aabb", "AABB(-22, -4, -22, 44, 12, 44)"),
                ("process_material", 'SubResource("cinza_proc")'),
                ("draw_pass_1", 'SubResource("cinza_quad")')])
    c.no("brasas", tipo="GPUParticles3D", pai=".", grupos=["segue_camera"],
         props=[("transform", C.transform_pos((65.0, 0.6, 100.0))),
                ("amount", "70"), ("lifetime", "6.0"), ("preprocess", "4.0"),
                ("visibility_aabb", "AABB(-20, -2, -20, 40, 10, 40)"),
                ("process_material", 'SubResource("brasa_proc")'),
                ("draw_pass_1", 'SubResource("brasa_quad")')])
    c.gravar(SAIDA_CENA)
    print("  %d nos, %d sub-recursos" % (sum(1 for l in c.linhas if l.startswith("[node ")), len(c.sub)))


def _ambiente(c):
    c.recurso("ambiente", "Environment", [
        "background_mode = 1",
        "background_color = Color(0.01, 0.004, 0.004, 1)",
        "ambient_light_source = 2",
        # um vermelho-sangue muito escuro: sem as luzes da sala a pedra fica
        # na silhueta, e o vermelho e' o que diz onde se esta'
        "ambient_light_color = Color(0.34, 0.17, 0.15, 1)",
        "ambient_light_energy = 1.25",
        "reflected_light_source = 0",
        "tonemap_mode = 3",
        "tonemap_exposure = 1.85",
        "tonemap_white = 6.0",
        "glow_enabled = true",
        "glow_intensity = 0.7",
        "glow_strength = 1.15",
        "glow_bloom = 0.18",
        "glow_blend_mode = 1",
        "glow_hdr_threshold = 0.9",
        "fog_enabled = true",
        "fog_mode = 0",
        "fog_light_color = Color(0.30, 0.10, 0.08, 1)",
        "fog_light_energy = 0.8",
        "fog_density = 0.022",
        "fog_aerial_perspective = 0.2",
        "fog_sky_affect = 0.0",
        "adjustment_enabled = true",
        "adjustment_brightness = 1.0",
        "adjustment_contrast = 1.16",
        "adjustment_saturation = 0.82",
    ])


def _navmesh(c, nav):
    vertices, poligonos, _perdidas = nav
    pv = ", ".join("%.2f, %.2f, %.2f" % tuple(v) for v in vertices)
    pp = ", ".join("PackedInt32Array(%s)" % ", ".join(str(k) for k in pol) for pol in poligonos)
    c.recurso("navmesh", "NavigationMesh", [
        "vertices = PackedVector3Array(%s)" % pv,
        "polygons = [%s]" % pp,
        "cell_size = 0.25",
        "agent_radius = 0.5",
    ])


def _particulas(c):
    c.recurso("cinza_mat", "StandardMaterial3D", [
        "transparency = 1", "shading_mode = 0",
        "albedo_color = Color(0.42, 0.36, 0.34, 0.5)",
        "billboard_mode = 3", "billboard_keep_scale = true",
        "particles_anim_h_frames = 1", "particles_anim_v_frames = 1",
    ])
    c.recurso("cinza_quad", "QuadMesh", ['material = SubResource("cinza_mat")', "size = Vector2(0.04, 0.04)"])
    c.recurso("cinza_proc", "ParticleProcessMaterial", [
        "emission_shape = 3", "emission_box_extents = Vector3(20.0, 3.0, 20.0)",
        "direction = Vector3(0, -1, 0)", "spread = 60.0",
        "initial_velocity_min = 0.05", "initial_velocity_max = 0.25",
        "gravity = Vector3(0.05, -0.08, 0.02)",
        "scale_min = 0.5", "scale_max = 1.6",
        "turbulence_enabled = true", "turbulence_noise_strength = 0.4",
    ])
    c.recurso("brasa_mat", "StandardMaterial3D", [
        "transparency = 1", "blend_mode = 1", "shading_mode = 0",
        "albedo_color = Color(1.0, 0.42, 0.12, 0.9)",
        "billboard_mode = 3", "billboard_keep_scale = true",
        "particles_anim_h_frames = 1", "particles_anim_v_frames = 1",
    ])
    c.recurso("brasa_quad", "QuadMesh", ['material = SubResource("brasa_mat")', "size = Vector2(0.035, 0.035)"])
    c.recurso("brasa_proc", "ParticleProcessMaterial", [
        "emission_shape = 3", "emission_box_extents = Vector3(18.0, 0.4, 18.0)",
        "direction = Vector3(0, 1, 0)", "spread = 25.0",
        "initial_velocity_min = 0.3", "initial_velocity_max = 0.9",
        "gravity = Vector3(0, 0.1, 0)",
        "scale_min = 0.6", "scale_max = 1.4",
        "turbulence_enabled = true", "turbulence_noise_strength = 0.8",
    ])


# ==========================================================================
# GERACAO
# ==========================================================================

def gerar():
    erros = P.conferir()
    for e in erros:
        print("  !! " + e)
    if erros:
        raise SystemExit("planta com erro")

    print("== estrutura ==")
    escolhido = None
    for tamanho in (24.0, 18.0, 14.0, 12.0, 10.0, 8.0):
        o = montar(tamanho)
        omni, spot, onde = C.contar_luzes(o.cena, o.luzes)
        print("  setor de %.0f m: pior malha ve %d omni (%s)" % (tamanho, omni, onde))
        escolhido = o
        if omni <= C.LIMITE_LUZ and spot <= C.LIMITE_LUZ:
            break
    o = escolhido
    os.makedirs(DIR_MODELO, exist_ok=True)
    tris = o.cena.salvar(os.path.join(DIR_MODELO, "inferno_5_estrutura.gltf"))
    vivos = [ob for ob in o.cena.objetos if not ob.vazio()]
    print("  %d objetos, %d triangulos, %d caixas de colisao, %d luzes"
          % (len(vivos), tris, len(o.col), len(o.luzes)))

    print("== navmesh ==")
    nav = MA.navmesh(o.planta.navegaveis(), NAV_Y)
    print("  %d vertices, %d poligonos, %d ilha(s) descartada(s)" % (len(nav[0]), len(nav[1]), len(nav[2])))

    print("== dados ==")
    caminho = os.path.join(DIR_MODELO, "inferno_5_dados.json")
    json.dump(dados(o), open(caminho, "w", encoding="utf-8"), indent=1)
    print("  " + caminho)

    print("== mapa ==")
    for arq in mapa(o):
        print("  " + arq)

    print("== cena ==")
    escrever_cena(o, nav)
    print("  " + SAIDA_CENA)


if __name__ == "__main__":
    gerar()
