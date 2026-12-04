# -*- coding: utf-8 -*-
"""O AMULETO MEIO QUEBRADO (Capitulo 5 em diante).

    blender -b --python tools/blender/amuleto/quebrar_amuleto.py

Le o amuleto inteiro (amuleto_power.glb), arranca o quarto de cima a direita
com uma borda de quebra irregular, abre rachaduras que saem da quebra e
escurece o metal (queimado). Grava amuleto_quebrado.glb ao lado do original.

O disco do amuleto, no Blender, fica no plano XZ (frente pro -Y/+Y), raio
~0,95. Ida e volta pelo glTF com export_yup padrao: o arquivo chega no Godot
virado igual ao original.
"""

import os

import bpy
import bmesh
from mathutils import Vector

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
PASTA = os.path.join(RAIZ, "red-valve/assets/3d_model/player/Maycow Lopes")
ENTRADA = os.path.join(PASTA, "amuleto_power.glb")
SAIDA = os.path.join(PASTA, "amuleto_quebrado.glb")

## A linha da quebra (x, z), de fora (direita) pra fora (cima), passando
## perto do centro. Tudo que fica acima/à direita dela sai.
QUEBRA = [(1.4, -0.14), (0.93, -0.12), (0.80, -0.03), (0.69, -0.13), (0.55, -0.02), (0.42, -0.09),
          (0.31, 0.04), (0.22, -0.01), (0.12, 0.13), (0.17, 0.27), (0.06, 0.38), (0.12, 0.52),
          (0.03, 0.64), (0.09, 0.78), (0.06, 0.90), (0.06, 1.4)]
## Lascas menores na borda (poligonos fechados, x/z).
LASCAS = [
    [(-0.98, -0.20), (-0.80, -0.26), (-0.84, -0.38), (-0.74, -0.47), (-1.05, -0.55)],
    [(0.30, -0.98), (0.36, -0.84), (0.47, -0.86), (0.52, -0.78), (0.62, -0.95)],
]
## Rachaduras: polilinhas finas que atravessam a espessura.
RACHAS = [
    ([(0.31, 0.04), (0.12, -0.10), (-0.04, -0.08), (-0.22, -0.26), (-0.36, -0.28), (-0.52, -0.48)], 0.022),
    ([(0.55, -0.02), (0.48, -0.20), (0.54, -0.36), (0.42, -0.52), (0.48, -0.70)], 0.018),
    ([(0.06, 0.38), (-0.12, 0.42), (-0.24, 0.58), (-0.42, 0.62)], 0.016),
    ([(-0.04, -0.08), (-0.06, -0.30), (0.04, -0.48)], 0.012),
]
ESCURECER = (0.5, 0.45, 0.42)


def material_fratura():
    m = bpy.data.materials.new("fratura")
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.05, 0.035, 0.03, 1.0)
    bsdf.inputs["Metallic"].default_value = 0.6
    bsdf.inputs["Roughness"].default_value = 0.85
    return m


def prisma(nome, pontos, mat, meio=1.0):
    """Poligono (x, z) extrudado em Y de -meio a +meio."""
    me = bpy.data.meshes.new(nome)
    bm = bmesh.new()
    frente = [bm.verts.new((x, -meio, z)) for x, z in pontos]
    tras = [bm.verts.new((x, meio, z)) for x, z in pontos]
    bm.faces.new(frente)
    bm.faces.new(list(reversed(tras)))
    n = len(pontos)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([frente[i], frente[j], tras[j], tras[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # ngon côncavo atrapalha o boolean exato: vai em triângulos
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def fita(pontos, largura):
    """Contorno de uma polilinha engrossada (pra virar prisma)."""
    esq, dir_ = [], []
    for i, (x, z) in enumerate(pontos):
        a = Vector(pontos[max(i - 1, 0)])
        b = Vector(pontos[min(i + 1, len(pontos) - 1)])
        d = (b - a).normalized()
        nrm = Vector((-d.y, d.x)) * (largura * (1.0 - 0.6 * i / max(len(pontos) - 1, 1)) * 0.5)
        esq.append((x + nrm.x, z + nrm.y))
        dir_.append((x - nrm.x, z - nrm.y))
    return esq + list(reversed(dir_))


def cortar(alvo, cortador):
    mod = alvo.modifiers.new("corte", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.solver = "EXACT"
    mod.object = cortador
    bpy.context.view_layer.objects.active = alvo
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(cortador, do_unlink=True)


def escurecer(mat):
    """Queimado: a textura de cor multiplicada por ESCURECER (o glTF não leva
    nó de mistura, então vai na própria imagem — cópia, embutida no .glb)."""
    import numpy as np
    for no in mat.node_tree.nodes:
        if no.type != "TEX_IMAGE" or no.image is None:
            continue
        ligado = any(l.to_socket.name == "Base Color" for l in no.outputs[0].links)
        if not ligado:
            continue
        img = no.image.copy()
        img.name = "amuleto_quebrado_cor"
        px = np.empty(len(img.pixels), dtype=np.float32)
        img.pixels.foreach_get(px)
        px = px.reshape(-1, 4)
        px[:, 0] *= ESCURECER[0]
        px[:, 1] *= ESCURECER[1]
        px[:, 2] *= ESCURECER[2]
        img.pixels.foreach_set(px.ravel())
        img.update()
        img.pack()
        no.image = img


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=ENTRADA)
    amuleto = [o for o in bpy.data.objects if o.type == "MESH"][0]
    fratura = material_fratura()
    for mat in amuleto.data.materials:
        escurecer(mat)

    # a quebra grande: a linha + os cantos de fora
    cortar(amuleto, prisma("quebra", QUEBRA + [(1.4, 1.4)], fratura))
    for i, l in enumerate(LASCAS):
        cortar(amuleto, prisma("lasca_%d" % i, l, fratura))
    for i, (pts, larg) in enumerate(RACHAS):
        cortar(amuleto, prisma("racha_%d" % i, fita(pts, larg), fratura))

    # sobra de cortador (as faces de y = ±1 que o boolean às vezes deixa)
    bm = bmesh.new()
    bm.from_mesh(amuleto.data)
    sobra = [v for v in bm.verts if abs(v.co.y) > 0.3]
    bmesh.ops.delete(bm, geom=sobra, context="VERTS")
    # ilhas soltas pequenas (lascas que o corte deixou voando)
    ilhas = []
    vistos = set()
    for v in bm.verts:
        if v.index in vistos:
            continue
        pilha, ilha = [v], []
        vistos.add(v.index)
        while pilha:
            a_ = pilha.pop()
            ilha.append(a_)
            for e in a_.link_edges:
                o_ = e.other_vert(a_)
                if o_.index not in vistos:
                    vistos.add(o_.index)
                    pilha.append(o_)
        ilhas.append(ilha)
    bm.verts.index_update()
    for ilha in ilhas:
        if len(ilha) < 400:
            bmesh.ops.delete(bm, geom=ilha, context="VERTS")
    bm.to_mesh(amuleto.data)
    bm.free()
    import numpy as np
    co = np.array([v.co[:] for v in amuleto.data.vertices])
    print("CONFERE y", co[:, 1].min().round(2), co[:, 1].max().round(2))
    print("CONFERE quadrante removido:", int(np.sum((co[:, 0] > 0.3) & (co[:, 2] > 0.1))), "vertices sobrando")
    bpy.ops.object.select_all(action="DESELECT")
    amuleto.select_set(True)
    bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", use_selection=True)
    print("SAIU", SAIDA, "tris", sum(len(p.vertices) - 2 for p in amuleto.data.polygons))


main()
