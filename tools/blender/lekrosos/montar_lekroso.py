# -*- coding: utf-8 -*-
"""Rig de um lekroso: malha + esqueleto + pesos.

    blender -b --factory-startup -P tools/blender/lekrosos/montar_lekroso.py -- lekroso_N

Le':   red-valve/assets/3d_model/enemies/lekrosos/lekroso_N.glb   (scan, sem rig)
Salva: Red-Valve-Blender/lekrosos/lekroso_N.blend                  (fonte)

LEKROSO NOVO: nao precisa escrever nada aqui. Sem entrada em PERSONAGENS, os
pontos do esqueleto sao MEDIDOS NA MALHA (`pontos_auto.py`, validado contra
o Lekroso 1 com diferenca de ate' ~3 cm por ponto) e o resto usa o PADRAO
abaixo. So' entra em PERSONAGENS quem foge do molde (outra altura, braco
colado no corpo, pose diferente).

Mesmo caminho do Grizzolito e das malhas de scan da igreja: o esqueleto sai
de PONTOS MEDIDOS e os pesos de um proxy de voxel (ver `rig_lib.py` em
`tools/blender/igreja_dona_nice/`). Os pontos foram medidos em render
ortografico com grade de 5 cm (frente e lado, coordenadas do .glb importado:
Z pra cima, frente no -Y, +X e' a ESQUERDA do personagem).

O lekroso esta' em pose relaxada de zumbi: bracos pendurados um pouco a'
frente do corpo, cabeca projetada pra frente do pescoco e pes abertos. O
scan tem 116 mil triangulos — decimado pra 36 mil (o renderer e' o mobile, e
o desmembramento ainda soma as pecas por cima).

Depois deste: `cortar.py` (pecas, feridas e cotos) e `animar.py` (clipes),
na ordem do `construir.sh`. RODAR DE NOVO SOBRESCREVE o .blend.
"""

import os
import sys

import bmesh
import bpy

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(AQUI), "igreja_dona_nice"))
import rig_lib as R  # noqa: E402

sys.path.insert(0, AQUI)
import pontos_auto  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(AQUI)))
LEKROSOS = os.path.join(RAIZ, "red-valve/assets/3d_model/enemies/lekrosos")
BLENDS = os.path.join(os.path.dirname(RAIZ), "Red-Valve-Blender")

# O que todo lekroso usa quando nao diz outra coisa.
PADRAO = {"altura": 1.88, "voxel": 0.012, "tris": 36000}

PERSONAGENS = {
    # 1,88 m, bracos pendurados a' frente, cabeca pra frente do pescoco.
    "lekroso_1": {
        "arquivo": "lekroso_1.glb",
        "altura": 1.88, "voxel": 0.012, "tris": 36000,
        "pontos": R.espelhar({
            "hips": (0.0, 0.06, -0.04), "spine": (0.0, 0.06, 0.10),
            "chest": (0.0, 0.05, 0.26), "upper_chest": (0.0, 0.03, 0.42),
            "neck": (0.0, -0.01, 0.62), "head": (0.0, -0.10, 0.72),
            "head_top": (0.0, -0.14, 0.94),
            "shoulder.L": (0.05, 0.02, 0.57), "upper_arm.L": (0.21, 0.03, 0.54),
            "forearm.L": (0.31, 0.01, 0.23), "hand.L": (0.375, -0.07, 0.0),
            "fingers_tip.L": (0.37, -0.11, -0.20),
            "thumb.L": (0.35, -0.10, -0.04), "thumb_tip.L": (0.33, -0.15, -0.12),
            # joelho e tornozelo no MEIO da perna (medido por fatia da malha:
            # na frente da rotula o eixo da canela ficava rente a' pele)
            "thigh.L": (0.10, 0.085, -0.08), "shin.L": (0.14, 0.035, -0.46),
            "foot.L": (0.18, 0.125, -0.86), "toe.L": (0.19, -0.04, -0.92),
            "toe_tip.L": (0.20, -0.14, -0.94),
        }),
    },
}


# ==============================================================================
# OS BRACOS SOLTOS DO CORPO (2026-12-06: "varios lekrosos estao com o braco
# colado no corpo, e ao levantar o braco a camisa estica junto, como se fosse
# uma coisa so'")
#
# O proxy de voxel junta o braco pendurado e a jaqueta aberta do lado dele num
# volume so', e o bone heat da' peso de braco pra jaqueta inteira: erguendo o
# braco, ela abria em "asa de morcego" ate' o quadril (lekroso 3, 5 e 7).
#
# Aqui, depois dos pesos, cada vertice com peso de braco passa por um teste
# geometrico: e' SUPERFICIE DO BRACO se esta' a ate' ~1 raio do eixo do osso
# mais perto (o braco fica a 5-7 cm do eixo; a jaqueta do lado do tronco, a
# 10-30 cm). O raio de cada osso e' medido pelo lado de FORA do braco, o que
# nao encosta no tronco. O ombro (uma esfera em volta da articulacao) fica como
# estava, pra dobra continuar macia. Depois a malha e' RASGADA na divisa: cada
# face vai inteira pro lado da maioria dos vertices dela, e os vertices da
# divisa sao duplicados (um pro braco, um pro tronco) — sem isso as faces que o
# scan tem entre a manga e a lateral da jaqueta viravam laminas esticadas.
# ==============================================================================

from mathutils import Vector  # noqa: E402
from mathutils.geometry import intersect_point_line  # noqa: E402

PECAS_DO_BRACO = ("upper_arm", "forearm", "hand", "fingers", "thumb")
TRONCO = ("hips", "spine", "chest", "upper_chest")


def _no_segmento(p, a, b):
    c, t = intersect_point_line(p, a, b)
    if t < 0.0:
        c = a
    elif t > 1.0:
        c = b
    return c


def _tampar_costura(bm, fl, na_costura, mm, ossos, dl):
    """Fecha os dois lados do rasgo (o scan nao tem superficie embaixo do
    braco: erguido, abria um buraco escuro na lateral). Cada trecho de borda
    nova ganha um leque de triangulos ate' um ponto no meio dele, empurrado
    pra dentro do corpo (ou do braco); o ponto leva o peso do vertice de borda
    mais perto e a textura da media da borda."""
    inv = mm.inverted()
    uv = bm.loops.layers.uv.active
    bordas = [e for e in bm.edges if e.is_boundary
              and all(tuple(round(c, 5) for c in v.co) in na_costura for v in e.verts)]
    # trechos ligados, separados pelo lado (o da unica face de cada aresta)
    sobra = set(bordas)
    trechos = []
    while sobra:
        e0 = sobra.pop()
        lado = e0.link_faces[0][fl]
        grupo = [e0]
        pilha = [e0]
        while pilha:
            e = pilha.pop()
            for v in e.verts:
                for e2 in v.link_edges:
                    if e2 in sobra and e2.link_faces[0][fl] == lado:
                        sobra.discard(e2)
                        grupo.append(e2)
                        pilha.append(e2)
        trechos.append((lado, grupo))
    novas = []
    for lado, grupo in trechos:
        if len(grupo) < 3:
            continue
        vs = {v for e in grupo for v in e.verts}
        meio = Vector((0.0, 0.0, 0.0))
        for v in vs:
            meio += v.co
        meio /= len(vs)
        mundo = mm @ meio
        if lado == 0:
            # pro tronco: pra dentro, na direcao do eixo do corpo
            alvo = mundo.copy()
            alvo.x *= 0.7
        else:
            sufixo = ".L" if lado == 1 else ".R"
            melhor = None
            for nome, (a, b) in ossos.items():
                if nome.endswith(sufixo):
                    c = _no_segmento(mundo, a, b)
                    if melhor is None or (mundo - c).length < (mundo - melhor).length:
                        melhor = c
            alvo = mundo.lerp(melhor, 0.5)
        centro = bm.verts.new(inv @ alvo)
        perto = min(vs, key=lambda v: (v.co - meio).length)
        centro[dl].clear()
        for g, w in perto[dl].items():
            centro[dl][g] = w
        uv_meio = None
        if uv is not None:
            soma = None
            n = 0
            for v in vs:
                for lp in v.link_loops:
                    soma = lp[uv].uv.copy() if soma is None else soma + lp[uv].uv
                    n += 1
            uv_meio = soma / n if n else None
        for e in grupo:
            face_viz = e.link_faces[0]
            try:
                f = bm.faces.new((e.verts[1], e.verts[0], centro))
            except ValueError:
                continue
            f.material_index = face_viz.material_index
            f[fl] = lado
            if uv is not None:
                for lp in f.loops:
                    if lp.vert is centro:
                        if uv_meio is not None:
                            lp[uv].uv = uv_meio
                    else:
                        viz = [l2 for l2 in lp.vert.link_loops if l2.face is not f]
                        if viz:
                            lp[uv].uv = viz[0][uv].uv
            novas.append(f)
    if novas:
        bmesh.ops.recalc_face_normals(bm, faces=novas)
    print("  costura: %d trechos tampados, %d triangulos" % (
        sum(1 for _l, g in trechos if len(g) >= 3), len(novas)))


def limpar_bracos(malha, arm, altura):
    k = altura / 1.88
    mw = arm.matrix_world
    mm = malha.matrix_world
    nomes = {g.index: g.name for g in malha.vertex_groups}
    idx = {g.name: g.index for g in malha.vertex_groups}

    def do_braco(nome):
        for peca in PECAS_DO_BRACO:
            for lado in "LR":
                if nome == peca + "." + lado:
                    return lado
        return None

    ossos = {}
    for lado in "LR":
        for peca in PECAS_DO_BRACO:
            nome = peca + "." + lado
            if nome in arm.data.bones:
                b = arm.data.bones[nome]
                ossos[nome] = (mw @ b.head_local, mw @ b.tail_local)
    tronco = {n: (mw @ arm.data.bones[n].head_local, mw @ arm.data.bones[n].tail_local)
              for n in TRONCO if n in arm.data.bones}
    ombro = {lado: mw @ arm.data.bones["upper_arm." + lado].head_local for lado in "LR"}

    bm = bmesh.new()
    bm.from_mesh(malha.data)
    bm.normal_update()
    dl = bm.verts.layers.deform.verify()
    bm.verts.ensure_lookup_table()

    # raio de cada osso (com a manga): medido pelo lado de FORA do braco — o
    # que nao encosta no tronco —, nos vertices de peso daquele lado do corpo
    # que ficam no meio do comprimento do osso
    dists = {n: [] for n in ossos}
    for v in bm.verts:
        p = mm @ v.co
        lado = "L" if p.x > 0 else "R"
        sinal = 1.0 if lado == "L" else -1.0
        for nome, (a, b) in ossos.items():
            if not nome.endswith("." + lado):
                continue
            c, t = intersect_point_line(p, a, b)
            if t < 0.15 or t > 0.85:
                continue
            d = p - c
            if d.length < 1e-5 or d.length > 0.25 * k:
                continue
            if d.x * sinal > 0.6 * d.length:
                dists[nome].append(d.length)
    raio = {}
    for n, ds in dists.items():
        ds.sort()
        r = ds[int(len(ds) * 0.9)] if len(ds) > 12 else 0.09 * k
        raio[n] = min(max(r, 0.06 * k), 0.17 * k) * 1.4

    def osso_mais_perto(p, lado):
        perto = None
        for nome, (a, b) in ossos.items():
            if nome.endswith("." + lado):
                c = _no_segmento(p, a, b)
                d = (p - c).length
                if perto is None or d < perto[0]:
                    perto = (d, c, nome)
        return perto

    # 1. cada vertice: e' do braco (lado) ou do tronco ("")? o ombro e' neutro
    classe = {}
    neutro = set()
    for v in bm.verts:
        braco = {}
        for g, w in v[dl].items():
            lado = do_braco(nomes.get(g, ""))
            if lado and w > 0.0:
                braco[lado] = braco.get(lado, 0.0) + w
        if not braco:
            classe[v.index] = ""
            continue
        lado = max(braco, key=braco.get)
        p = mm @ v.co
        if (p - ombro[lado]).length < 0.13 * k:
            neutro.add(v.index)
            classe[v.index] = lado if braco[lado] >= 0.5 else ""
            continue
        # so' a distancia ao eixo: a normal do scan vem invertida em pedacos
        # (a manga inteira ficava pra tras com o teste da normal)
        d, _c, nome = osso_mais_perto(p, lado)
        classe[v.index] = lado if d <= raio[nome] else ""

    # 2. cada face vai inteira pro lado da maioria
    face_lado = {}
    for f in bm.faces:
        votos = {}
        for v in f.verts:
            votos[classe[v.index]] = votos.get(classe[v.index], 0) + 1
        face_lado[f.index] = max(votos, key=lambda c: (votos[c], c != ""))
    fl = bm.faces.layers.int.new("lado_braco")
    codigo = {"": 0, "L": 1, "R": 2}
    for f in bm.faces:
        f[fl] = codigo[face_lado[f.index]]

    # 3. rasga a malha na divisa (fora do ombro): cada lado leva os seus vertices
    costura = [e for e in bm.edges if len(e.link_faces) == 2
               and e.link_faces[0][fl] != e.link_faces[1][fl]
               and not (e.verts[0].index in neutro and e.verts[1].index in neutro)]
    na_costura = {tuple(round(c, 5) for c in v.co) for e in costura for v in e.verts}
    if costura:
        bmesh.ops.split_edges(bm, edges=costura)
        _tampar_costura(bm, fl, na_costura, mm, ossos, dl)

    # 4. o peso de cada vertice segue o lado das faces dele
    lado_de = {1: "L", 2: "R"}
    soltos = presos = 0
    for v in bm.verts:
        lados = {f[fl] for f in v.link_faces}
        if len(lados) != 1:
            continue
        lado_f = lado_de.get(lados.pop(), "")
        p = mm @ v.co
        perto_do_ombro = any((p - o).length < 0.13 * k for o in ombro.values())
        if perto_do_ombro:
            continue
        pesos = v[dl]
        braco_aqui = [g for g in list(pesos.keys()) if do_braco(nomes.get(g, ""))]
        if lado_f == "":
            if braco_aqui:
                for g in braco_aqui:
                    del pesos[g]
                soltos += 1
                if sum(pesos.values()) < 1e-4:
                    melhor = min(tronco.items(), key=lambda it: (p - _no_segmento(p, it[1][0], it[1][1])).length)[0]
                    pesos[idx[melhor]] = 1.0
                    presos += 1
        elif not any(do_braco(nomes.get(g, "")) == lado_f for g in pesos.keys()):
            # face do braco com vertice que nao tinha peso dele: segue o osso mais perto
            _d, _c, nome = osso_mais_perto(p, lado_f)
            for g in list(pesos.keys()):
                del pesos[g]
            pesos[idx[nome]] = 1.0
        else:
            # do braco, longe do ombro: so' o braco manda (com meio peso no
            # quadril ele ficava a meio caminho e a face virava espeto)
            for g in list(pesos.keys()):
                if do_braco(nomes.get(g, "")) != lado_f:
                    del pesos[g]
    bm.faces.layers.int.remove(fl)
    bm.to_mesh(malha.data)
    bm.free()
    bpy.context.view_layer.objects.active = malha
    bpy.ops.object.mode_set(mode='WEIGHT_PAINT')
    bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL', lock_active=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    print("  bracos: costura de %d arestas; %d vertices devolvidos ao tronco (%d sem outro peso); raios %s" % (
        len(costura), soltos, presos,
        ", ".join("%s %.3f" % (n, r) for n, r in sorted(raio.items()) if n.endswith(".L"))))


def main():
    nome = sys.argv[sys.argv.index("--") + 1]
    cfg = dict(PADRAO, arquivo=nome + ".glb")
    cfg.update(PERSONAGENS.get(nome, {}))
    R.limpar_cena()
    malha = R.importar_malha(os.path.join(LEKROSOS, cfg["arquivo"]))
    malha.name = nome + "_malha"
    if "pontos" not in cfg:
        vs = [tuple(malha.matrix_world @ v.co) for v in malha.data.vertices]
        cfg["pontos"] = R.espelhar(pontos_auto.medir(vs))
        print("  pontos medidos na malha (pontos_auto)")
    # O glTF chega com o vertice DUPLICADO em toda costura de UV, e a
    # decimacao mexe nas duas bordas de cada costura sem saber que eram a
    # mesma: sobravam frestas pela roupa inteira (e o desmembramento poe
    # carne la dentro, que aparecia por elas). Soldar antes: no Blender o UV
    # e' do canto da face, nao do vertice, entao nada se perde.
    bm = bmesh.new()
    bm.from_mesh(malha.data)
    antes = len(bm.verts)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    print("  soldados %d vertices de costura" % (antes - len(bm.verts)))
    bm.to_mesh(malha.data)
    bm.free()
    if cfg["tris"]:
        print("  decimada para %d tris" % R.decimar(malha, cfg["tris"]))
    pontos, _ = R.normalizar_escala(malha, cfg["altura"], dict(cfg["pontos"]))
    arm = R.criar_esqueleto(nome + "_rig", pontos)
    R.pesar(malha, arm, voxel=cfg["voxel"] * cfg["altura"] / 1.9)
    limpar_bracos(malha, arm, cfg["altura"])
    saida = os.path.join(BLENDS, "lekrosos", nome + ".blend")
    os.makedirs(os.path.dirname(saida), exist_ok=True)
    R.salvar(saida)
    print("== salvo", saida)


main()
