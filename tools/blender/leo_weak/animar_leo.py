# -*- coding: utf-8 -*-
"""Clipes do Leo Weaky (o chefe da arena 2) e o .glb do jogo.

    blender -b Red-Valve-Blender/leo_weak/leo_weak.blend \\
        -P tools/blender/leo_weak/animar_leo.py

Abre o .blend do `montar_leo.py`, grava as acoes NELE e exporta malha +
esqueleto + clipes:
    red-valve/assets/3d_model/enemies/leo_weak/leo_weak_rig.glb

O scan ja' vem CURVADO (corcunda, joelho dobrado, braco comprido pendurado
ate' a canela): o repouso dele E' a pose de bicho. Por isso quase tudo aqui e'
feito a mao a partir do REPOUSO, girando ossos (`P`): o que sai de captura
(andar, correr, morrer) ganha a corcunda de volta por cima, senao o retarget
o endireitava como gente.

Clipes (o jogo le' os nomes; os "laco" ficam em laco no Godot):

  parado      laco — o repouso respirando, a cabeca dando tranco de bicho
  andar       laco — o andar de zumbi (zombie.glb) com a corcunda
  correr      laco — a corrida do Maycow (Running) curvado
  agachar     o preparo do pulo: afunda e joga os bracos pra tras (0,32 s)
  no_ar       laco — encolhido no ar, bracos abertos
  pousar      a queda: afunda fundo com uma mao no chao e volta (0,7 s)
  garra_d     a garrada da direita: arma (0,22) e rasga (0,34) (0,75 s)
  garra_e     o espelho, com a esquerda
  bote        o salto em cima: o corpo estica, as duas garras na frente
  arremesso   a bola de fogo: puxa a mao pra tras e lanca (sai aos 0,42 s)
  invocar     os dois bracos sobem devagar acima da cabeca (1,0 s)
  invocando   laco — segurando o fogo la' em cima, tremendo
  liberar     os bracos descem com tudo (0,45 s)
  rugido      o peito abre, os bracos abrem, a cabeca sobe e treme (1,8 s)
  empoleirado laco — agachado no alto, as maos na beira (a intro)
  dano        o tranco de um tiro (0,4 s)
  cambalear   levou demais: recua torto e se recompoe (1,3 s)
  morrer      cai e fica no chao (a morte do zombie.glb)
"""

import math
import os
import sys

import bpy
from mathutils import Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(AQUI), "igreja_dona_nice"))
sys.path.insert(0, os.path.join(os.path.dirname(AQUI), "lekrosos"))
import anim_comum as A  # noqa: E402
import retarget_lib as RT  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(AQUI)))
MODELOS = os.path.join(RAIZ, "red-valve/assets/3d_model")
DESTINO = os.path.join(MODELOS, "enemies/leo_weak/leo_weak_rig.glb")
DADOS_GD = os.path.join(RAIZ, "red-valve/scripts/enemies/leo_weak/leo_weak_dados.gd")

FONTES = {
    "zombie": "enemies/zombie.glb",
    "maycow_lopes": "player/Maycow Lopes/maycow_lopes.glb",
}

LADO = Vector((1, 0, 0))     # a esquerda dele: + inclina pra FRENTE o que aponta pra cima
FRENTE = Vector((0, -1, 0))  # + leva o topo pra DIREITA dele; braco esq. pendurado abre pra fora
CIMA = Vector((0, 0, 1))     # + vira pra ESQUERDA dele
PES = ("toe.L", "toe.R", "foot.L", "foot.R")


def _acao(acoes, nome):
    if nome in acoes:
        return acoes[nome]
    for k, a in acoes.items():
        if k.split(".")[0] == nome:
            return a
    raise KeyError(nome)


class Poses:
    def __init__(self, rig):
        self.rig = rig
        self.rest = RT.pose_por_direcoes(rig.alvo, {})

    def P(self, *giros):
        """O repouso com giros de mundo [(papel, eixo, graus)], na ordem."""
        q = dict(self.rest)
        for papel, eixo, graus in giros:
            A.girar(self.rig, q, papel, A.em_torno(eixo, graus))
        return q

    def chao(self, q, folga=0.0, dz=0.0):
        return self.rig.assentar(q, apoios=PES, folga=folga, dz=dz)

    def ar(self, dz=0.0):
        """Quadril na altura de repouso (no ar o jogo e' quem sobe o corpo)."""
        return self.rig.quadril_rest() + Vector((0, 0, dz))


def lados(papel_l, eixo, graus):
    """O mesmo giro nos dois lados, espelhado (FRENTE e CIMA trocam de sinal)."""
    papel_r = papel_l[:-2] + ".R"
    s = 1.0 if eixo is LADO else -1.0
    return [(papel_l, eixo, graus), (papel_r, eixo, graus * s)]


def clipes(rig, fontes):
    zb, a_zb = fontes["zombie"]
    ml, a_ml = fontes["maycow_lopes"]
    po = Poses(rig)
    P = po.P

    # ---------------------------------------------------------------- parado
    q0 = P()
    p0 = po.chao(q0)
    q0b = P(("spine", LADO, -3), ("neck", LADO, -4),
            *lados("upper_arm.L", FRENTE, 3))       # o peito sobe (respira)

    def bicho(semente, graus, freq=7.0):
        def f(t, q, pos):
            A.tremor(rig, q, ["neck", "head"], graus, semente, t, freq=freq)
            A.tremor(rig, q, ["hand.L", "hand.R", "fingers.L", "fingers.R"], graus * 1.6,
                     semente + 3, t, freq=freq * 1.7)
            # o tranco de bicho: a cabeca vira de repente e volta
            k = max(0.0, math.sin(t * 1.3 + semente)) ** 12
            A.girar(rig, q, "neck", A.em_torno(CIMA, 22.0 * k))
            return pos
        return f

    A.sequencia(rig, "parado", [(0.0, q0, p0), (1.3, q0b, p0), (2.6, q0, p0)],
                laco=True, extra=bicho(5, 2.5))

    # ------------------------------------------------- andar / correr (captura)
    def corcunda(graus_costas, graus_pescoco, semente, braco=-12.0):
        def f(t, q, pos):
            A.girar(rig, q, "spine", A.em_torno(LADO, graus_costas))
            A.girar(rig, q, "neck", A.em_torno(LADO, graus_pescoco))
            # curvar as costas joga o braco pendurado pra TRAS junto: os bracos
            # voltam pro balanco da captura (e um tanto a' frente, de bicho)
            for b in ("upper_arm.L", "upper_arm.R"):
                A.girar(rig, q, b, A.em_torno(LADO, -graus_costas + braco))
            A.tremor(rig, q, ["head"], 3.0, semente, t / A.FPS, freq=8.0)
            return pos
        return f

    A.retarget(rig, zb, _acao(a_zb, "Idle_11"), "andar", laco=True, velocidade=1.0,
               ajustes=corcunda(26.0, 30.0, 11))
    A.retarget(rig, ml, _acao(a_ml, "Running"), "correr", laco=True,
               velocidade=1.0, ajustes=corcunda(34.0, 22.0, 13, braco=14.0))
    A.retarget(rig, zb, _acao(a_zb, "Weapon_Combo_2"), "morrer")

    # ------------------------------------------------------------- os pulos
    q_ag = P(("spine", LADO, 22), ("neck", LADO, -22),
             *lados("thigh.L", LADO, -42), *lados("shin.L", LADO, 74), *lados("foot.L", LADO, -32),
             *lados("upper_arm.L", LADO, 48), *lados("upper_arm.L", FRENTE, 14),
             *lados("forearm.L", LADO, -18))
    p_ag = po.chao(q_ag)
    q_est = P(("spine", LADO, -14), ("neck", LADO, -10),
              *lados("thigh.L", LADO, 12), *lados("foot.L", LADO, 38),
              *lados("upper_arm.L", LADO, -105), *lados("forearm.L", LADO, -10))
    p_est = po.ar(0.08)
    A.sequencia(rig, "agachar", [(0.0, q0, p0), (0.22, q_ag, p_ag), (0.32, q_ag, p_ag)])

    q_ar = P(("spine", LADO, 12), ("neck", LADO, -18),
             *lados("thigh.L", LADO, -78), *lados("shin.L", LADO, 96), *lados("foot.L", LADO, -10),
             *lados("upper_arm.L", FRENTE, 58), *lados("upper_arm.L", LADO, -25),
             *lados("forearm.L", LADO, -35))
    q_ar2 = P(("spine", LADO, 8), ("neck", LADO, -22),
              *lados("thigh.L", LADO, -70), *lados("shin.L", LADO, 88), *lados("foot.L", LADO, -6),
              *lados("upper_arm.L", FRENTE, 66), *lados("upper_arm.L", LADO, -32),
              *lados("forearm.L", LADO, -28))
    A.sequencia(rig, "no_ar", [(0.0, q_est, p_est), (0.18, q_ar, po.ar(0.15)),
                               (0.6, q_ar2, po.ar(0.15)), (1.0, q_ar, po.ar(0.15))],
                laco=False, extra=bicho(7, 2.0))

    q_po = P(("spine", LADO, 40), ("neck", LADO, -32),
             *lados("thigh.L", LADO, -58), *lados("shin.L", LADO, 100), *lados("foot.L", LADO, -42),
             ("upper_arm.R", LADO, -40), ("forearm.R", LADO, 12),
             ("upper_arm.L", FRENTE, 55), ("upper_arm.L", LADO, 15))
    p_po = po.chao(q_po)
    A.sequencia(rig, "pousar", [(0.0, q_ar, po.ar(0.0)), (0.08, q_po, p_po), (0.3, q_po, p_po),
                                (0.7, q0, p0)], extra=bicho(9, 3.0))

    # ------------------------------------------------------------- as garras
    def garra(lado):
        L = lado
        s = 1.0 if L == "L" else -1.0       # FRENTE/CIMA espelham
        arma = P(("spine", CIMA, 26 * s), ("spine", LADO, -6),
                 ("upper_arm." + L, LADO, -150), ("upper_arm." + L, FRENTE, 35 * s),
                 ("forearm." + L, LADO, -45), ("hand." + L, LADO, -20),
                 ("thigh." + L, LADO, 10))
        rasga = P(("spine", CIMA, -34 * s), ("spine", LADO, 26), ("neck", LADO, -14),
                  ("upper_arm." + L, LADO, -55), ("upper_arm." + L, FRENTE, -48 * s),
                  ("forearm." + L, LADO, -8), ("hand." + L, LADO, 20),
                  ("thigh." + ("R" if L == "L" else "L"), LADO, -20))
        return arma, rasga

    for L, nome in (("R", "garra_d"), ("L", "garra_e")):
        arma, rasga = garra(L)
        A.sequencia(rig, nome, [(0.0, q0, p0), (0.22, arma, po.chao(arma)),
                                (0.34, rasga, po.chao(rasga)), (0.46, rasga, po.chao(rasga)),
                                (0.75, q0, p0)], extra=bicho(13, 2.0))

    q_bo = P(("spine", LADO, 38), ("neck", LADO, -38),
             *lados("upper_arm.L", LADO, -98), *lados("upper_arm.L", FRENTE, 18),
             *lados("forearm.L", LADO, -14), *lados("hand.L", LADO, -25),
             ("thigh.L", LADO, 25), ("shin.L", LADO, 30), ("thigh.R", LADO, -20), ("shin.R", LADO, 40))
    A.sequencia(rig, "bote", [(0.0, q_ag, p_ag), (0.12, q_est, p_est), (0.32, q_bo, po.ar(0.1)),
                              (0.7, q_bo, po.ar(0.1))], extra=bicho(15, 2.0))

    # ------------------------------------------------------------- o fogo
    q_pu = P(("spine", CIMA, -32), ("spine", LADO, -8),
             ("upper_arm.R", LADO, 55), ("upper_arm.R", FRENTE, -50),
             ("forearm.R", LADO, -100), ("hand.R", LADO, -30),
             ("upper_arm.L", LADO, -45), ("upper_arm.L", FRENTE, 25))
    q_la = P(("spine", CIMA, 26), ("spine", LADO, 24), ("neck", LADO, -18),
             ("upper_arm.R", LADO, -105), ("upper_arm.R", FRENTE, 10),
             ("forearm.R", LADO, -5), ("hand.R", LADO, 15),
             ("upper_arm.L", LADO, 30), ("upper_arm.L", FRENTE, 30))
    A.sequencia(rig, "arremesso", [(0.0, q0, p0), (0.3, q_pu, po.chao(q_pu)),
                                   (0.42, q_la, po.chao(q_la)), (0.55, q_la, po.chao(q_la)),
                                   (0.95, q0, p0)], extra=bicho(17, 2.0))

    q_in = P(("spine", LADO, -26), ("upper_chest", LADO, -10), ("neck", LADO, -40),
             *lados("upper_arm.L", LADO, -168), *lados("upper_arm.L", FRENTE, 22),
             *lados("forearm.L", LADO, -12), *lados("hand.L", LADO, -25),
             *lados("thigh.L", LADO, -12), *lados("shin.L", LADO, 20))
    p_in = po.chao(q_in)
    q_in2 = P(("spine", LADO, -30), ("upper_chest", LADO, -12), ("neck", LADO, -46),
              *lados("upper_arm.L", LADO, -172), *lados("upper_arm.L", FRENTE, 30),
              *lados("forearm.L", LADO, -20), *lados("hand.L", LADO, -35),
              *lados("thigh.L", LADO, -16), *lados("shin.L", LADO, 26))
    A.sequencia(rig, "invocar", [(0.0, q0, p0), (0.45, P(("spine", LADO, -10),
                *lados("upper_arm.L", LADO, -90), *lados("upper_arm.L", FRENTE, 30)), p0),
                (1.0, q_in, p_in)], extra=bicho(19, 1.5))

    def treme_forte(t, q, pos):
        A.tremor(rig, q, ["upper_arm.L", "upper_arm.R", "spine", "neck"], 2.5, 21, t, freq=13.0)
        A.tremor(rig, q, ["hand.L", "hand.R", "fingers.L", "fingers.R"], 7.0, 23, t, freq=17.0)
        return pos
    A.sequencia(rig, "invocando", [(0.0, q_in, p_in), (0.5, q_in2, po.chao(q_in2)),
                                   (1.0, q_in, p_in)], laco=True, extra=treme_forte)
    q_li = P(("spine", LADO, 42), ("neck", LADO, -30),
             *lados("upper_arm.L", LADO, -62), *lados("upper_arm.L", FRENTE, 34),
             *lados("hand.L", LADO, 30),
             *lados("thigh.L", LADO, -40), *lados("shin.L", LADO, 70), *lados("foot.L", LADO, -30))
    A.sequencia(rig, "liberar", [(0.0, q_in, p_in), (0.14, q_li, po.chao(q_li)),
                                 (0.45, q_li, po.chao(q_li))])

    q_ru = P(("spine", LADO, -16), ("upper_chest", LADO, -10), ("neck", LADO, -30),
             *lados("upper_arm.L", FRENTE, 72), *lados("upper_arm.L", LADO, -30),
             *lados("forearm.L", LADO, -40), *lados("hand.L", LADO, -30),
             *lados("thigh.L", LADO, -10), *lados("shin.L", LADO, 18))
    p_ru = po.chao(q_ru)

    def ruge(t, q, pos):
        if 0.35 < t < 1.5:
            A.tremor(rig, q, ["neck", "head", "upper_chest"], 4.0, 25, t, freq=19.0)
            A.tremor(rig, q, ["hand.L", "hand.R", "fingers.L", "fingers.R"], 9.0, 27, t, freq=21.0)
        return pos
    A.sequencia(rig, "rugido", [(0.0, q0, p0), (0.35, q_ru, p_ru), (1.5, q_ru, p_ru),
                                (1.8, q0, p0)], extra=ruge)

    q_em = P(("spine", LADO, 30), ("neck", LADO, -30),
             *lados("thigh.L", LADO, -62), *lados("shin.L", LADO, 112), *lados("foot.L", LADO, -48),
             *lados("upper_arm.L", LADO, -38), *lados("upper_arm.L", FRENTE, -6))
    p_em = po.chao(q_em)
    q_em2 = P(("spine", LADO, 34), ("neck", LADO, -26), ("neck", CIMA, 18),
              *lados("thigh.L", LADO, -62), *lados("shin.L", LADO, 112), *lados("foot.L", LADO, -48),
              *lados("upper_arm.L", LADO, -42), *lados("upper_arm.L", FRENTE, -6))
    A.sequencia(rig, "empoleirado", [(0.0, q_em, p_em), (1.4, q_em2, po.chao(q_em2)),
                                     (2.8, q_em, p_em)], laco=True, extra=bicho(29, 2.0))

    # ------------------------------------------------------------- a dor
    q_da = P(("spine", LADO, -18), ("neck", LADO, 14), ("spine", CIMA, 8),
             *lados("upper_arm.L", LADO, -20), *lados("forearm.L", LADO, -25))
    A.sequencia(rig, "dano", [(0.0, q0, p0), (0.08, q_da, po.chao(q_da)), (0.4, q0, p0)])
    q_c1 = P(("spine", LADO, -26), ("spine", CIMA, 22), ("neck", LADO, 18),
             ("upper_arm.L", FRENTE, 60), ("upper_arm.R", FRENTE, -35), ("upper_arm.R", LADO, -40),
             ("thigh.R", LADO, 30), ("shin.R", LADO, 20))
    q_c2 = P(("spine", LADO, 30), ("spine", CIMA, -14), ("neck", LADO, -10),
             *lados("upper_arm.L", LADO, -30), ("thigh.L", LADO, -35), ("shin.L", LADO, 50))
    A.sequencia(rig, "cambalear", [(0.0, q0, p0), (0.15, q_c1, po.chao(q_c1)),
                                   (0.55, q_c2, po.chao(q_c2)), (0.85, q_c1, po.chao(q_c1)),
                                   (1.3, q0, p0)], extra=bicho(31, 4.0))


def passada(rig, acao, ossos=("toe.L", "toe.R")):
    """Velocidade do pe' de apoio (m/s), como no lekrosos/animar.py."""
    arm = rig.arm
    arm.animation_data.action = acao
    if acao.slots:
        arm.animation_data.action_slot = acao.slots[0]
    f0, f1 = (int(x) for x in acao.frame_range)
    cena = bpy.context.scene
    ant = {}
    vels = []
    for f in range(f0, f1 + 1):
        cena.frame_set(f)
        for o in ossos:
            p = arm.matrix_world @ arm.pose.bones[o].head
            if o in ant and p.z < 0.06:
                vels.append((p.y - ant[o].y) * A.FPS)
            ant[o] = p
    if not vels:
        return 0.0
    vels.sort()
    return vels[len(vels) // 2]


def main():
    bpy.context.scene.render.fps = A.FPS
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    antes = set(bpy.data.actions)
    fontes = {n: RT.importar_fonte(os.path.join(MODELOS, FONTES[n])) for n in FONTES}
    rig = A.Rig(arm, fontes["maycow_lopes"][0])
    clipes(rig, fontes)

    novas = [a for a in bpy.data.actions if a.use_fake_user and a not in antes]
    for arm_f, acoes in fontes.values():
        for filho in list(arm_f.children):
            bpy.data.objects.remove(filho, do_unlink=True)
        bpy.data.objects.remove(arm_f, do_unlink=True)
    for a in list(bpy.data.actions):
        if a not in novas:
            bpy.data.actions.remove(a)
    sys.path.insert(0, os.path.join(os.path.dirname(AQUI), "lekrosos"))
    bpy.data.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)

    passadas = {}
    for n in ("andar", "correr"):
        passadas[n] = abs(passada(rig, bpy.data.actions[n]))
        print("PASSADA %s %.3f m/s" % (n, passadas[n]))
    os.makedirs(os.path.dirname(DADOS_GD), exist_ok=True)
    with open(DADOS_GD, "w", encoding="utf-8") as f:
        f.write("extends RefCounted\n\n## GERADO por tools/blender/leo_weak/animar_leo.py: nao editar.\n"
                "## Metros por segundo do pe' de apoio em cada clipe de andar (a velocidade\n"
                "## do corpo casa com a do clipe, sem o pe' patinar).\n")
        f.write("const PASSADA := {%s}\n" % ", ".join('"%s": %.3f' % kv for kv in passadas.items()))
    for a in sorted(novas, key=lambda a: a.name):
        print("CLIPE %-12s %5.2f s laco=%s" % (a.name, (a.frame_range[1] - a.frame_range[0]) / A.FPS,
                                               bool(a.get("laco", False))))

    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.location = (0, 0, 0)
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.scale = (1, 1, 1)
    bpy.ops.wm.save_mainfile()

    objs = [arm] + [o for o in arm.children_recursive if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.hide_set(False)
        o.hide_render = False
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=DESTINO, export_format='GLB', use_selection=True,
        export_yup=True, export_animations=True, export_animation_mode='ACTIONS',
        export_force_sampling=True, export_skins=True, export_def_bones=False,
        export_reset_pose_bones=True, export_image_format='AUTO')
    print("== exportado", DESTINO)


main()
