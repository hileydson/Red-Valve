# -*- coding: utf-8 -*-
"""Monta uma criatura: scan -> malha leve + esqueleto + pesos + flex -> .glb.

    blender -b --factory-startup -P tools/blender/criaturas/montar.py -- <nome> [pontos]

`pontos`: so' o esqueleto em cima da malha, com esferas nas juntas, em quatro
fotos (frente, lado, cima, 3/4) — pra conferir as medidas antes de pesar.
Sem ele: tudo, e mais as fotos de uma pose de teste (`pose_teste`).

Le':   <criaturas.py>[nome]["arquivo"]                       (scan, sem rig)
Salva: Red-Valve-Blender/criaturas/<nome>/<nome>.blend        (fonte)
       red-valve/assets/3d_model/enemies/<nome>/<nome>_rig.glb (o do jogo)
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import criatura_lib as C  # noqa: E402
import criaturas  # noqa: E402
sys.path.insert(0, os.path.join(os.path.dirname(AQUI), "igreja_dona_nice"))
import rig_lib as R  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(AQUI)))
BLENDS = os.path.join(os.path.dirname(RAIZ), "Red-Valve-Blender", "criaturas")


def pose(arm, giros):
    """`giros`: {osso: [(eixo_modelo, graus), ...]} — o mesmo jeito do jogo
    (`criatura_pose.gd`): giro em volta de um eixo do MODELO no repouso."""
    for nome, lista in giros.items():
        pb = arm.pose.bones.get(nome)
        if pb is None:
            continue
        rest = pb.bone.matrix_local.to_3x3()
        q = Matrix.Identity(3)
        for (eixo, graus) in lista:
            q = Matrix.Rotation(math.radians(graus), 3, Vector(eixo)) @ q
        local = rest.inverted() @ q @ rest
        pb.rotation_mode = 'QUATERNION'
        pb.rotation_quaternion = local.to_quaternion()
    bpy.context.view_layer.update()


def so_pose(nome):
    """Abre o .blend ja' montado e so' fotografa a pose de teste."""
    cfg = criaturas.CRIATURAS[nome]
    pasta = os.path.join(BLENDS, nome)
    arm = bpy.data.objects[nome + "_rig"]
    malha = bpy.data.objects[nome + "_malha"]
    pose(arm, cfg["pose_teste"])
    C.fotos(os.path.join(pasta, "pose"), malha, ("F", "L", "P"))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    nome = args[0]
    if len(args) > 1 and args[1] == "pose":
        so_pose(nome)
        return
    so_pontos = len(args) > 1 and args[1] == "pontos"
    cfg = criaturas.CRIATURAS[nome]
    malha, conv, _s = C.preparar(os.path.join(RAIZ, cfg["arquivo"]), cfg["altura"], cfg["tris"],
                                 cfg.get("centro", (0.0, 0.0)))
    malha.name = nome + "_malha"
    ossos = C.espelhar(cfg["ossos"], tuple(cfg.get("sem_espelho", ())))
    arm = C.esqueleto(nome + "_rig", ossos, conv, malha, cfg.get("refino", {}))
    pasta = os.path.join(BLENDS, nome)
    os.makedirs(pasta, exist_ok=True)
    alt = cfg["altura"]
    if so_pontos:
        C.juntas_visiveis(arm, 0.018 * alt)
        C.fotos(os.path.join(pasta, "pontos"), malha)
        print("== fotos dos pontos em", pasta)
        return
    R.pesar(malha, arm, voxel=cfg.get("voxel", 0.012))
    if cfg.get("forcar"):
        C.forcar(malha, arm, cfg["forcar"], 1.0)
    fx = cfg.get("flex", {})
    C.flexibilidade(malha, fx.get("fino", 0.03), fx.get("comprimento", 0.3),
                    [(conv(c), r, k) for (c, r, k) in fx.get("zonas", [])],
                    rigidos=tuple(fx.get("rigidos", ())))
    R.salvar(os.path.join(pasta, nome + ".blend"))
    C.exportar(os.path.join(RAIZ, criaturas.ENEMIES, nome, nome + "_rig.glb"), arm, malha)
    if cfg.get("pose_teste"):
        pose(arm, cfg["pose_teste"])
        C.fotos(os.path.join(pasta, "pose"), malha, ("F", "L", "P"))
        print("== fotos da pose em", pasta)


main()
