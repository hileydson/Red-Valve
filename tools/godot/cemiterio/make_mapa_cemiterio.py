# -*- coding: utf-8 -*-
"""Mapa visto de cima do CEMITERIO, para o minimapa e a aba MAPA.

    python3 tools/godot/cemiterio/make_mapa_cemiterio.py     (precisa de Pillow)

Saidas:
    red-valve/assets/3d_model/stages/cemiterio/textures/T_cemiteriomap.png
    red-valve/assets/3d_model/stages/cemiterio/cemiteriomap.json

Rode DEPOIS do Blender sempre que a planta do cemiterio mudar.

Mesmo raciocinio do mapa dos infernos (`tools/godot/inferno/make_mapa_inferno.py`):
desenhado a partir dos DADOS, e nao um render de cima — com a nevoa de Silent
Hill do lugar, um render seria cinza liso. De onde vem cada coisa:

  - o chao ANDAVEL: o navmesh que o proprio gerador do Blender gravou no
    `cemiterio_pontos.json` (as fileiras de tumulo ficam de fora dele, entao o
    que sobra escuro entre os corredores SAO os tumulos);
  - os caminhos (avenida, travessas, praca e a ronda): a mesma `no_caminho`
    do gerador, importada daqui;
  - capela, mausoleus, muro e portao: as mesmas medidas do gerador.

Sem nevoa no mapa: a prancha nasce toda acesa, como a dos infernos.
"""
import importlib.util
import json
import math
import os
import sys
import types

sys.dont_write_bytecode = True

from PIL import Image, ImageDraw, ImageFilter  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(AQUI, os.pardir, os.pardir, os.pardir))
PASTA = os.path.join(REPO, "red-valve", "assets", "3d_model", "stages", "cemiterio")
PONTOS = os.path.join(PASTA, "cemiterio_pontos.json")
PNG = os.path.join(PASTA, "textures", "T_cemiteriomap.png")
JSON = os.path.join(PASTA, "cemiteriomap.json")
GERADOR = os.path.join(REPO, "tools", "blender", "cemiterio", "gerar_cemiterio.py")

RES = 1024
SS = 2
MARGEM = 8.0

COR = {
    "fundo": (24, 26, 28),
    "terra": (52, 54, 52),          # entre os tumulos (fora do navmesh)
    "andavel": (88, 90, 86),
    "caminho": (150, 146, 136),
    "caminho_brd": (18, 18, 20),
    "praca": (166, 162, 152),
    "muro": (12, 12, 14),
    "predio": (36, 34, 38),
    "predio_brd": (6, 6, 8),
    "anjo": (190, 186, 176),
    "portao": (120, 210, 140),
}


def _gerador():
    """So' as constantes e a `no_caminho` do gerador: o `bpy` e a base dos
    cenarios entram como modulos vazios."""
    for nome in ("bpy", "bmesh", "mathutils", "base"):
        if nome not in sys.modules:
            falso = types.ModuleType(nome)
            falso.__getattr__ = lambda _n: (lambda *a, **k: None)
            falso.Cena = type("Cena", (), {})
            sys.modules[nome] = falso
    spec = importlib.util.spec_from_file_location("gerar_cemiterio", GERADOR)
    g = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(g)
    return g


def gerar():
    g = _gerador()
    pontos = json.load(open(PONTOS, encoding="utf-8"))
    # recorte quadrado: o muro inteiro e um pouco de fora
    meio = max(g.MX, g.MZ) + MARGEM
    x0, z0, tam = -meio, -meio, 2.0 * meio
    px_m = RES * SS / tam

    def para_px(x, z):
        return ((x - x0) * px_m, (z - z0) * px_m)

    img = Image.new("RGB", (RES * SS, RES * SS), COR["fundo"])
    d = ImageDraw.Draw(img)

    # dentro do muro: terra (os campos de tumulo)
    d.rectangle([para_px(-g.MX, -g.MZ), para_px(g.MX, g.MZ)], fill=COR["terra"])

    # o andavel (navmesh)
    nav = pontos["navmesh"]
    vs = nav["v"]
    for poli in nav["p"]:
        d.polygon([para_px(vs[i][0], vs[i][2]) for i in poli], fill=COR["andavel"])

    # caminhos, celula a celula (meio metro), com contorno escuro
    passo = 0.5
    cam = Image.new("L", img.size, 0)
    dc = ImageDraw.Draw(cam)
    n = int(2 * g.MX / passo)
    m = int(2 * g.MZ / passo)
    for i in range(n):
        for k in range(m):
            x = -g.MX + (i + 0.5) * passo
            z = -g.MZ + (k + 0.5) * passo
            if g.no_caminho(x, z):
                a = para_px(x - passo / 2, z - passo / 2)
                b = para_px(x + passo / 2, z + passo / 2)
                dc.rectangle([a, b], fill=255)
    borda = cam.filter(ImageFilter.MaxFilter(7))
    img.paste(COR["caminho_brd"], mask=borda)
    img.paste(COR["caminho"], mask=cam)

    # a praca dos anjos, mais clara, e os oito anjos em volta
    r = g.R_PRACA
    c0, c1 = para_px(-r, -r), para_px(r, r)
    d.ellipse([c0, c1], fill=COR["praca"], outline=COR["caminho_brd"], width=int(px_m * 0.4))
    for k in range(8):
        ang = k * math.tau / 8
        ax, az = math.sin(ang) * (r + 0.6), math.cos(ang) * (r + 0.6)
        p = para_px(ax, az)
        rr = px_m * 0.9
        d.ellipse([p[0] - rr, p[1] - rr, p[0] + rr, p[1] + rr], fill=COR["anjo"], outline=COR["predio_brd"])

    # capela (fachada em CAPELA_Z, 22 x 14 m)
    w, prof = 11.0, 14.0
    d.rectangle([para_px(-w, g.CAPELA_Z - prof), para_px(w, g.CAPELA_Z)],
                fill=COR["predio"], outline=COR["predio_brd"], width=int(px_m * 0.5))

    # mausoleus (as mesmas posicoes do gerador; 6,2 x 8,4 m com o degrau)
    for (mx, mz, giro) in ((-38.0, -34.0, 0.0), (38.0, -34.0, 0.0), (-40.0, 30.0, math.pi),
                           (40.0, 30.0, math.pi), (-22.0, 44.0, math.pi / 2),
                           (24.0, -48.0, -math.pi / 2), (-24.0, -48.0, math.pi / 2)):
        hw, hp = 3.1, 4.2
        ca, sa = math.cos(giro), math.sin(giro)
        cantos = []
        for lx, lz in ((-hw, -hp), (hw, -hp), (hw, hp), (-hw, hp)):
            cantos.append(para_px(mx + lx * ca + lz * sa, mz - lx * sa + lz * ca))
        d.polygon(cantos, fill=COR["predio"], outline=COR["predio_brd"])

    # o muro
    esp = max(2, int(px_m * 0.9))
    d.rectangle([para_px(-g.MX, -g.MZ), para_px(g.MX, g.MZ)], outline=COR["muro"], width=esp)
    # o vao do portao (sul), na cor da saida
    a = para_px(-6.2, g.MZ - 0.6)
    b = para_px(6.2, g.MZ + 0.6)
    d.rectangle([a, b], fill=COR["portao"])

    img = img.resize((RES, RES), Image.LANCZOS)
    os.makedirs(os.path.dirname(PNG), exist_ok=True)
    img.save(PNG)

    dados = {
        "nota": "recorte do cemiterio coberto por T_cemiteriomap.png; gerado por "
                "tools/godot/cemiterio/make_mapa_cemiterio.py",
        "mundo_x0": round(x0, 2), "mundo_z0": round(z0, 2),
        "tamanho_m": round(tam, 2), "resolucao": RES,
        "pontos": [
            {"id": "portao", "chave": "MAP_POI_CEM_PORTAO", "tipo": "saida", "x": 0.0, "z": 59.6},
            {"id": "praca", "chave": "MAP_POI_CEM_PRACA", "tipo": "marco", "x": 0.0, "z": 0.0},
            {"id": "capela", "chave": "MAP_POI_CEM_CAPELA", "tipo": "marco", "x": 0.0,
             "z": round(g.CAPELA_Z - prof * 0.5, 2)},
        ],
    }
    with open(JSON, "w", encoding="utf-8") as fp:
        json.dump(dados, fp, indent=1, ensure_ascii=False)
    print("gravado:", PNG)
    print("gravado:", JSON)


if __name__ == "__main__":
    gerar()
