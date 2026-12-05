# -*- coding: utf-8 -*-
"""Rig das CRIATURAS (Bizentty, Rukist, Barat, Brutoy, Taran): scan estatico
-> malha decimada + esqueleto + pesos + mascara de FLEXIBILIDADE.

Roda DENTRO do Blender, chamado pelo `montar.py` desta pasta.

Os cinco sao scans do mesmo gerador dos lekrosos (um .glb, uma malha, tres
texturas: cor, metal/aspereza, normal), mas NAO sao gente: inseto de seis
patas, bola de vinhas com patas de aranha, rei-polvo sem pernas... Por isso o
esqueleto nao e' o humanoide do `rig_lib.py`: cada criatura diz os ossos que
tem (`ossos` no `criaturas.py`), medidos em render ortografico com grade
(espaco do .glb importado: Z pra cima, frente no -Y, +X e' a ESQUERDA do
bicho). O que vem com ".L" ganha o ".R" espelhado.

OS PESOS saem do proxy de voxel do `rig_lib.pesar` (bone heat numa copia
fechada da malha, transferido pro scan). Onde isso nao basta — pata fina que
o voxel solta do corpo, garra encostada na perna — a criatura lista ossos em
`forcar`: o vertice que esta' dentro da capsula do osso e cujo osso mais
perto e' ele recebe o peso so' dele (com a junta misturada com o pai).

A FLEXIBILIDADE e' o que deixa tentaculo, vinha, espinho e membrana de asa
SE MEXENDO sem osso nenhum: o shader das criaturas
(`shaders/enemies/criatura.gdshader`) balanca cada vertice pelo quanto ele e'
"ponta". Aqui se mede isso na malha: a espessura local (raio pra dentro da
superficie) diz o que e' fino; a distancia GEODESICA (pela malha) do que e'
fino ate' o que e' grosso diz o quao longe da raiz ele esta'. Gravado como
cor de vertice: R = RIGIDEZ (1 - flex). Invertido de proposito: malha sem
cor nenhuma chega no Godot com COLOR = branco, e branco aqui e' "parado".
"""

import heapq
import math
import os

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils import kdtree

import sys
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(AQUI), "igreja_dona_nice"))
import rig_lib as R  # noqa: E402


# ------------------------------------------------------------------ malha

def preparar(caminho, altura, tris, centro=(0.0, 0.0)):
    """Importa, solda a costura de UV, decima e poe na escala do jogo.

    Devolve (malha, conv): `conv(p)` leva um ponto do espaco do .glb
    importado pro espaco final (metros, chao em z 0, `centro` na origem)."""
    R.limpar_cena()
    malha = R.importar_malha(caminho)
    bm = bmesh.new()
    bm.from_mesh(malha.data)
    antes = len(bm.verts)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    print("  soldados %d vertices de costura" % (antes - len(bm.verts)))
    bm.to_mesh(malha.data)
    bm.free()
    print("  decimada para %d tris" % R.decimar(malha, tris))
    zs = [v.co.z for v in malha.data.vertices]
    z0, z1 = min(zs), max(zs)
    s = altura / (z1 - z0)
    cx, cy = centro
    for v in malha.data.vertices:
        v.co = Vector(((v.co.x - cx) * s, (v.co.y - cy) * s, (v.co.z - z0) * s))
    malha.data.update()

    def conv(p):
        return Vector(((p[0] - cx) * s, (p[1] - cy) * s, (p[2] - z0) * s))

    print("  escala %.3f (altura %.2f m)" % (s, altura))
    return malha, conv, s


def espelhar(ossos, exceto=()):
    """Completa os ossos .R a partir dos .L (x negado), quando nao vierem.
    `exceto`: prefixos que so' existem de um lado (a garra do Brutoy)."""
    nomes = {o[0] for o in ossos}
    saida = list(ossos)
    for (nome, pai, a, b) in ossos:
        if any(nome.startswith(e) for e in exceto):
            continue
        if nome.endswith(".L") and nome[:-2] + ".R" not in nomes:
            pai_r = pai[:-2] + ".R" if pai and pai.endswith(".L") else pai
            saida.append((nome[:-2] + ".R", pai_r, (-a[0], a[1], a[2]), (-b[0], b[1], b[2])))
    return saida


def refinar(malha, pontos, raio):
    """Puxa cada ponto pro centro da carne em volta dele (media dos vertices a
    menos de `raio`). Medida de grade erra 2-3 cm; dentro da pata fina isso e'
    o osso fora da carne."""
    kd = kdtree.KDTree(len(malha.data.vertices))
    for i, v in enumerate(malha.data.vertices):
        kd.insert(v.co, i)
    kd.balance()
    saida = []
    for p in pontos:
        perto = kd.find_range(p, raio)
        if len(perto) < 6:
            saida.append(p)
            continue
        c = Vector()
        for (co, _i, _d) in perto:
            c += co
        saida.append(c / len(perto))
    return saida


def esqueleto(nome, ossos, conv, malha=None, refino=None):
    """`ossos`: [(nome, pai, cabeca, cauda)] no espaco do .glb. Cria tambem o
    `root` no chao, embaixo da origem (todo osso sem pai vira filho dele)."""
    refino = refino or {}
    dados = bpy.data.armatures.new(nome)
    obj = bpy.data.objects.new(nome, dados)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    dados.display_type = 'STICK'
    bpy.ops.object.mode_set(mode='EDIT')
    root = dados.edit_bones.new("root")
    root.head = Vector((0, 0, 0))
    root.tail = Vector((0, 0.15, 0))
    root.use_deform = False
    # a junta refinada vale pra todo osso que usa o MESMO ponto (a cauda da
    # coxa e' a cabeca da canela)
    movidos = {}
    if malha is not None:
        for (n, pai, a, b) in ossos:
            if n in refino:
                for q, r in zip((a, b), refinar(malha, [conv(a), conv(b)], refino[n])):
                    movidos.setdefault(tuple(round(c, 4) for c in q), r)
    for (n, pai, a, b) in ossos:
        ca = movidos.get(tuple(round(c, 4) for c in a), conv(a))
        cb = movidos.get(tuple(round(c, 4) for c in b), conv(b))
        eb = dados.edit_bones.new(n)
        eb.head = ca
        eb.tail = cb
        eb.parent = dados.edit_bones[pai] if pai else root
        eb.use_connect = False
        eb.align_roll(Vector((0, 0, 1)) if abs((cb - ca).normalized().z) < 0.9 else Vector((0, -1, 0)))
        eb.use_deform = True
    bpy.ops.object.mode_set(mode='OBJECT')
    return obj


# ------------------------------------------------------------------ pesos

def _dist_seg(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (a + ab * t - p).length, t


def forcar(malha, arm, ossos, raio, junta=0.18):
    """Vertice dentro da capsula (`raio`) de um osso da lista e cujo osso mais
    perto (de TODOS) e' esse: peso so' dele, misturado com o pai no primeiro
    trecho (`junta`). Conserta pata/garra que o voxel soltou do corpo."""
    segs = {}
    pais = {}
    for b in arm.data.bones:
        if b.use_deform:
            segs[b.name] = (arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local)
            pais[b.name] = b.parent.name if b.parent and b.parent.use_deform else None
    grupos = {g.name: g for g in malha.vertex_groups}
    trocados = 0
    for v in malha.data.vertices:
        p = malha.matrix_world @ v.co
        melhor, dmin, tmin = None, 1e9, 0.0
        for n, (a, b) in segs.items():
            d, t = _dist_seg(p, a, b)
            if d < dmin:
                melhor, dmin, tmin = n, d, t
        if melhor not in ossos or dmin > ossos[melhor] * raio:
            continue
        for g in v.groups:
            malha.vertex_groups[g.group].remove([v.index])
        pai = pais.get(melhor)
        if pai and tmin < junta:
            w = 0.5 + 0.5 * (tmin / junta)
            grupos[melhor].add([v.index], w, 'REPLACE')
            grupos[pai].add([v.index], 1.0 - w, 'REPLACE')
        else:
            grupos[melhor].add([v.index], 1.0, 'REPLACE')
        trocados += 1
    print("  forcados: %d vertices em %s" % (trocados, ", ".join(sorted(ossos))))


# ------------------------------------------------------------- flexibilidade

def flexibilidade(malha, fino, comprimento, zonas=(), nome="rigidez", rigidos=()):
    """Mascara de balanco (ver cabecalho). `fino`: espessura (m) abaixo da qual
    a carne e' "fina"; `comprimento`: distancia geodesica (m) em que a ponta
    chega ao balanco inteiro. `zonas`: [(centro, raio, fator)] multiplicam o
    flex dentro da esfera (0 = parado ali)."""
    me = malha.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.verts.ensure_lookup_table()
    bm.normal_update()
    arvore = BVHTree.FromBMesh(bm)
    esp = []
    for v in bm.verts:
        n = v.normal
        if n.length < 1e-6:
            esp.append(1.0)
            continue
        o = v.co - n * 0.002
        hit = arvore.ray_cast(o, -n, 1.0)
        esp.append(hit[3] if hit[0] is not None else 0.0)
    grosso = [e >= fino for e in esp]
    # Dijkstra a partir de todo vertice grosso
    dist = [math.inf] * len(bm.verts)
    fila = []
    for v in bm.verts:
        if grosso[v.index]:
            dist[v.index] = 0.0
            fila.append((0.0, v.index))
    heapq.heapify(fila)
    while fila:
        d, i = heapq.heappop(fila)
        if d > dist[i]:
            continue
        v = bm.verts[i]
        for e in v.link_edges:
            o = e.other_vert(v)
            nd = d + e.calc_length()
            if nd < dist[o.index]:
                dist[o.index] = nd
                heapq.heappush(fila, (nd, o.index))
    nomes = {g.index: g.name for g in malha.vertex_groups}
    dono = {}
    for v in me.vertices:
        if v.groups:
            dono[v.index] = nomes[max(v.groups, key=lambda g: g.weight).group]
    flex = []
    for v in bm.verts:
        if rigidos and any(dono.get(v.index, "").startswith(r) for r in rigidos):
            flex.append(0.0)
            continue
        d = dist[v.index]
        f = 1.0 if d == math.inf else min(1.0, d / comprimento)
        f = f * f * (3.0 - 2.0 * f)
        for (c, r, k) in zonas:
            dd = (v.co - Vector(c)).length
            if dd < r:
                f *= k + (1.0 - k) * (dd / r) ** 2
        flex.append(max(0.0, min(1.0, f)))
    bm.free()
    if nome in me.color_attributes:
        me.color_attributes.remove(me.color_attributes[nome])
    attr = me.color_attributes.new(nome, 'FLOAT_COLOR', 'POINT')
    for i, f in enumerate(flex):
        attr.data[i].color = (1.0 - f, 1.0 - f, 1.0 - f, 1.0)
    me.color_attributes.active_color = attr
    me.color_attributes.render_color_index = me.color_attributes.find(nome)
    n_flex = sum(1 for f in flex if f > 0.05)
    print("  flex: %d de %d vertices balancam" % (n_flex, len(flex)))
    return flex


# ------------------------------------------------------------------ saida

def exportar(caminho, arm, malha):
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True)
    malha.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(
        filepath=caminho, export_format='GLB', use_selection=True,
        export_apply=False, export_yup=True, export_animations=False,
        export_skins=True, export_def_bones=False, export_image_format='AUTO',
        export_vertex_color='ACTIVE', export_all_vertex_colors=False)
    print("== exportado", caminho)


def juntas_visiveis(arm, raio=0.025):
    """Esferas vermelhas nas juntas (pra conferir o esqueleto em render)."""
    feitas = []
    mat = bpy.data.materials.new("junta")
    mat.diffuse_color = (1, 0.05, 0.05, 1)
    for b in arm.data.bones:
        for p in (b.head_local, b.tail_local):
            bpy.ops.mesh.primitive_uv_sphere_add(radius=raio, location=arm.matrix_world @ p,
                                                 segments=8, ring_count=6)
            o = bpy.context.active_object
            o.data.materials.append(mat)
            o.show_in_front = True
            feitas.append(o)
    return feitas


def fotos(prefixo, malha, vistas=("F", "L", "T", "P")):
    """Renders ortograficos (workbench) pra conferir esqueleto e pose,
    enquadrados na malha DEFORMADA."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = malha.evaluated_get(dg)
    pts = [malha.matrix_world @ v.co for v in ev.to_mesh().vertices]
    ev.to_mesh_clear()
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    meio = (lo + hi) * 0.5
    tam = max(hi - lo) * 1.08
    alvo_z = meio.z
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'
    sc.display.shading.color_type = 'MATERIAL'
    sc.render.resolution_x = 800
    sc.render.resolution_y = 800
    cd = bpy.data.cameras.new("foto")
    cd.type = 'ORTHO'
    cd.ortho_scale = tam
    cam = bpy.data.objects.new("foto", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    mx, my = meio.x, meio.y
    pos = {"F": ((mx, -20, alvo_z), (math.pi / 2, 0, 0)),
           "L": ((20, my, alvo_z), (math.pi / 2, 0, math.pi / 2)),
           "T": ((mx, my, 20), (0, 0, 0)),
           "P": ((mx + 14, my - 14, alvo_z + 9.3), (math.radians(62), 0, math.radians(45)))}
    for k in vistas:
        cam.location, cam.rotation_euler = pos[k]
        sc.render.filepath = "%s_%s.png" % (prefixo, k)
        bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)
