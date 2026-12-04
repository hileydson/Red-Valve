# -*- coding: utf-8 -*-
"""Rig do Leo Weak (o chefe da arena 2): malha + esqueleto + pesos.

    blender -b --factory-startup -P tools/blender/leo_weak/montar_leo.py

Le':   red-valve/assets/3d_model/enemies/leo_weak/leo_weak.glb   (scan, sem rig)
Salva: Red-Valve-Blender/leo_weak/leo_weak.blend                  (fonte)

O scan e' do MESMO gerador dos lekrosos (1,9 m, centrado, Z pra cima, frente
no -Y, bracos caidos): o esqueleto sai medido na malha pelo
`lekrosos/pontos_auto.py` e os pesos pelo proxy de voxel do `rig_lib.py`,
igual ao `lekrosos/montar_lekroso.py`. Sem desmembramento: o chefe nao perde
pedaco, so' sangra (ver `scripts/enemies/leo_weak/`).

Depois deste: `animar_leo.py` (clipes e o .glb do jogo).
"""

import os
import sys

import bmesh
from mathutils import Vector, kdtree

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(AQUI), "igreja_dona_nice"))
import rig_lib as R  # noqa: E402

sys.path.insert(0, os.path.join(os.path.dirname(AQUI), "lekrosos"))
import pontos_auto  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(AQUI)))
SCAN = os.path.join(RAIZ, "red-valve/assets/3d_model/enemies/leo_weak/leo_weak.glb")
BLENDS = os.path.join(os.path.dirname(RAIZ), "Red-Valve-Blender")

ALTURA = 1.9
VOXEL = 0.012
TRIS = 40000

# O braco dele e' MUITO mais comprido que o de lekroso (a ponta dos dedos
# passa do joelho): as fracoes do pontos_auto poem o pulso e a ponta 10 cm
# altos. Medido por fatia da malha (o braco se solta do tronco abaixo de
# z 0,42; a mao comeca onde a fatia engorda, em z -0,35). Espaco do .glb.
AJUSTES = {
    "hand.L": (0.44, -0.17, -0.34),
    "fingers_tip.L": (0.44, -0.15, -0.66),
    "thumb.L": (0.40, -0.22, -0.42),
    "thumb_tip.L": (0.39, -0.25, -0.53),
    # O scan NAO e' simetrico: o braco direito pende pra TRAS (o cotovelo
    # 30 cm atras do esquerdo) e a mao desce mais, ate' quase o joelho.
    # Espelhado do esquerdo, o esqueleto do braco direito ficava fora da
    # carne e a mao saia pesada na canela. Medido pelas fatias do lado -X.
    "forearm.R": (-0.40, 0.23, 0.12),
    "hand.R": (-0.47, 0.07, -0.45),
    "fingers_tip.R": (-0.42, 0.09, -0.76),
    "thumb.R": (-0.43, 0.03, -0.52),
    "thumb_tip.R": (-0.41, 0.01, -0.62),
}


def _dist_segmento(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (a + ab * t - p).length


def consertar_mao_na_perna(malha, arm):
    """As maos dele ficam curvadas encostadas nos joelhos: no proxy de voxel a
    mao e a perna viram uma peca so' e a mao saia pesada na CANELA (o braco
    erguido deixava a mao pendurada no joelho). Vertice pesado em osso de
    perna que esta' mais perto dos ossos do braco que dos da perna passa pro
    osso do braco mais perto (dois, misturados pela distancia)."""
    mundo = malha.matrix_world
    segs = {}
    for b in arm.data.bones:
        segs[b.name] = (arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local)
    grupos = {g.name: g for g in malha.vertex_groups}
    nomes = {g.index: g.name for g in malha.vertex_groups}
    trocados = 0
    for L in ("L", "R"):
        perna = [n + "." + L for n in ("thigh", "shin", "foot", "toe")]
        braco = [n + "." + L for n in ("forearm", "hand", "fingers", "thumb")]
        braco = [n for n in braco if n in segs and n in grupos]
        for v in malha.data.vertices:
            if not v.groups:
                continue
            g = max(v.groups, key=lambda g: g.weight)
            if nomes[g.group] not in perna:
                continue
            p = mundo @ v.co
            d_perna = min(_dist_segmento(p, *segs[n]) for n in perna if n in segs)
            ds = sorted((_dist_segmento(p, *segs[n]), n) for n in braco)
            if not ds or ds[0][0] >= d_perna:
                continue
            for gg in list(v.groups):
                malha.vertex_groups[gg.group].remove([v.index])
            d1, n1 = ds[0]
            if len(ds) > 1 and ds[1][0] < d1 * 1.6:
                d2, n2 = ds[1]
                w1 = d2 / (d1 + d2)
                grupos[n1].add([v.index], w1, 'REPLACE')
                grupos[n2].add([v.index], 1.0 - w1, 'REPLACE')
            else:
                grupos[n1].add([v.index], 1.0, 'REPLACE')
            trocados += 1
    print("  mao na perna: %d vertices passaram pro braco" % trocados)


def devolver_corpo_do_braco(malha, arm):
    """O contrario do `consertar_mao_na_perna`: o braco direito pende pra tras
    encostado na nadega, e o proxy deu a pele de tras da coxa pro ANTEBRACO —
    erguendo o braco, a coxa ia junto num lencol. Do cotovelo pra baixo o
    braco dele fica sempre por fora da perna (|x| >= 0,40 m); vertice do
    antebraco/mao dentro da coluna do corpo (|x| < 0,34) volta pro osso do
    corpo mais perto."""
    braco = ("forearm", "hand", "fingers", "thumb")
    mundo = malha.matrix_world
    segs = {b.name: (arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local)
            for b in arm.data.bones}
    corpo = [n for n in segs if n.split(".")[0] in ("hips", "spine", "chest", "thigh", "shin")]
    grupos = {g.name: g for g in malha.vertex_groups}
    nomes = {g.index: g.name for g in malha.vertex_groups}
    trocados = 0
    for v in malha.data.vertices:
        if not v.groups:
            continue
        g = max(v.groups, key=lambda g: g.weight)
        if nomes[g.group].split(".")[0] not in braco:
            continue
        p = mundo @ v.co
        if abs(p.x) >= 0.34:
            continue
        ds = sorted((_dist_segmento(p, *segs[n]), n) for n in corpo if n in grupos)
        for gg in list(v.groups):
            malha.vertex_groups[gg.group].remove([v.index])
        d1, n1 = ds[0]
        d2, n2 = ds[1]
        w1 = d2 / (d1 + d2)
        grupos[n1].add([v.index], w1, 'REPLACE')
        grupos[n2].add([v.index], 1.0 - w1, 'REPLACE')
        trocados += 1
    print("  corpo devolvido do braco: %d vertices" % trocados)


def limpar_pesos_cruzados(malha):
    """O proxy de voxel espalha o peso por contato: a tanga e o joelho ficavam
    com um tanto do antebraco/mao direita, e a mao com um tanto da perna. Com
    o braco erguido cada vertice desses parava no meio do caminho e a mistura
    virava um lencol esticado da mao ate' o quadril. Quem e' do braco (do
    antebraco pra baixo) fica so' com osso do braco; quem nao e', perde o
    antebraco, a mao e os dedos. Depois normaliza."""
    braco = ("forearm", "hand", "fingers", "thumb")
    cadeia = ("upper_arm",) + braco
    base = {g.index: g.name.split(".")[0] for g in malha.vertex_groups}
    limpos = 0
    for v in malha.data.vertices:
        if not v.groups:
            continue
        dono = base[max(v.groups, key=lambda g: g.weight).group]
        do_braco = dono in braco
        tirar = []
        for g in v.groups:
            b = base[g.group]
            if do_braco and b not in cadeia:
                tirar.append(g.group)
            elif not do_braco and b in braco:
                tirar.append(g.group)
        if not tirar:
            continue
        for gi in tirar:
            malha.vertex_groups[gi].remove([v.index])
        total = sum(g.weight for g in v.groups)
        if total > 1e-6:
            for g in v.groups:
                g.weight /= total
        limpos += 1
    print("  pesos cruzados limpos em %d vertices" % limpos)


def soltar_mao_da_perna(malha):
    """No scan a mao ENCOSTA no joelho e o cotovelo direito na nadega, e a
    malha e' contigua nesses pontos: com o braco num osso e a perna noutro,
    as faces do contato esticavam um fio da mao ate' a coxa quando o braco
    subia. Apaga as faces que ligam o braco a perna/quadril (poucas, e
    escondidas no contato do repouso)."""
    cadeia = ("upper_arm", "forearm", "hand", "fingers", "thumb")
    baixo = ("hips", "thigh", "shin", "foot", "toe")
    nomes = {g.index: g.name.split(".")[0] for g in malha.vertex_groups}
    dono = {}
    for v in malha.data.vertices:
        if v.groups:
            dono[v.index] = nomes[max(v.groups, key=lambda g: g.weight).group]
    bm = bmesh.new()
    bm.from_mesh(malha.data)
    apagar = []
    for f in bm.faces:
        ds = {dono.get(v.index, "") for v in f.verts}
        if ds & set(cadeia) and ds & set(baixo):
            apagar.append(f)
    bmesh.ops.delete(bm, geom=apagar, context='FACES_ONLY')
    bm.to_mesh(malha.data)
    bm.free()
    print("  mao solta da perna: %d faces de contato apagadas" % len(apagar))


def main():
    R.limpar_cena()
    malha = R.importar_malha(SCAN)
    malha.name = "leo_weak_malha"
    vs = [tuple(malha.matrix_world @ v.co) for v in malha.data.vertices]
    medidos = pontos_auto.medir(vs)
    medidos.update(AJUSTES)
    pontos = R.espelhar(medidos)
    print("  pontos medidos na malha (pontos_auto)")
    for k in sorted(pontos):
        if k.endswith(".L") or "." not in k:
            print("   %-14s %s" % (k, tuple(round(c, 3) for c in pontos[k])))
    # costura de UV duplicada: soldar antes de decimar (ver montar_lekroso.py)
    bm = bmesh.new()
    bm.from_mesh(malha.data)
    antes = len(bm.verts)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    print("  soldados %d vertices de costura" % (antes - len(bm.verts)))
    bm.to_mesh(malha.data)
    bm.free()
    print("  decimada para %d tris" % R.decimar(malha, TRIS))
    pontos, _ = R.normalizar_escala(malha, ALTURA, dict(pontos))
    arm = R.criar_esqueleto("leo_weak_rig", pontos)
    R.pesar(malha, arm, voxel=VOXEL)
    consertar_mao_na_perna(malha, arm)
    devolver_corpo_do_braco(malha, arm)
    limpar_pesos_cruzados(malha)
    soltar_mao_da_perna(malha)
    saida = os.path.join(BLENDS, "leo_weak", "leo_weak.blend")
    os.makedirs(os.path.dirname(saida), exist_ok=True)
    R.salvar(saida)
    print("== salvo", saida)


main()
