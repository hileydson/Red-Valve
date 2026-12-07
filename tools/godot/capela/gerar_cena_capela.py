"""Monta a CAPELA DOS OSSOS por dentro: a capela grande do fundo do cemiterio.

    tools/godot/inferno_5/construir.sh        (gera a capela e o inferno 5)

Saidas:
    red-valve/assets/3d_model/stages/capela/capela_estrutura.gltf (+ .bin)
    red-valve/scenes/stages/capela/capela.tscn

Usa a mesma grade de celulas e as mesmas pecas do inferno 5
(`tools/godot/inferno_5/masmorra.py`, `gerar_cena_inferno_5.py`): pedra
negra, ossuario, vela. O comportamento (porta de volta pro cemiterio,
lekrosos, a red valve que so' aparece com o amuleto) e' do
`scripts/stages/capela/capela.gd`.

==============================================================================
A PLANTA (z negativo = fundo, norte; a porta fica no sul)

        [ fundo — a RED VALVE na parede ]        z -19..-14,4
        ==== RETABULO ====  (vao de 2 m de cada lado)
        [ presbiterio: altar ]                   z -14..-8
   [cap]  [        nave com bancos       ]  [cap]   z -8..8
   [cap]  [  colunas em duas fileiras    ]  [cap]
                 [ vestibulo ]                   z 8..11
                   (porta)

A red valve fica ATRAS do retabulo, no fundo: da nave so' se ve o brilho
vermelho vazando pelos dois vaos. Os vaos tem 2 m — a capsula do Maycow
normal tem 1,35 m e trava em porta de menos de 1,6.
"""

import math
import os
import random
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
I5 = os.path.join(AQUI, os.pardir, "inferno_5")
sys.path.insert(0, I5)
sys.dont_write_bytecode = True

import gerar_cena_inferno_5 as I  # noqa: E402
import masmorra as MA  # noqa: E402
import pecas_gothicas as G  # noqa: E402

C = I.C

DIR_MODELO = os.path.join(C.BASE, "assets", "3d_model", "stages", "capela")
RES_MODELO = "res://assets/3d_model/stages/capela"
SAIDA_CENA = os.path.join(C.BASE, "scenes", "stages", "capela", "capela.tscn")

TETO_NAVE = 11.0
RED_VALVE = (0.0, -19.0)          # parede do fundo, olhando pro +Z
RETABULO = (-4.0, 4.0, -14.4, -13.9)
PORTA = (0.0, 10.6)               # a porta de saida, no fim do vestibulo
SPAWN = (0.0, 1.05, 8.6)

COLUNAS = [(x, z) for x in (-5.5, 5.5) for z in (-5.0, 0.0, 5.0)]

LEKROSOS = [
    ("capela_lek_1", -0.5, -3.0, [(-0.5, 2.0), (-0.5, -6.0)]),
    ("capela_lek_2", 10.5, -3.5, []),
    ("capela_lek_3", -10.5, 4.5, []),
    ("capela_lek_4", 3.0, -11.0, [(-4.0, -11.0), (4.0, -11.0)]),
]
ITENS = [
    ("capela_municao_1", -10.8, -5.0, "municao"),
    ("capela_seringa_1", 10.8, 6.0, "seringa"),
    ("capela_municao_2", 4.6, -17.6, "municao"),
]


def planta():
    p = MA.Planta()
    p.corredor("vestibulo", -3.0, 7.0, 3.0, 11.0, 5.0, "pedra")
    for (x0, x1) in ((-12.0, -8.0), (8.0, 12.0)):
        for (z0, z1) in ((-6.5, -1.5), (2.5, 7.5)):
            p.corredor("capela_lateral", x0, z0, x1, z1, 5.5, "osso")
    p.sala("nave", -8.0, -8.0, 8.0, 8.0, TETO_NAVE, "pedra", cantos=0.0)
    p.sala("presbiterio", -6.0, -14.4, 6.0, -8.0, 9.0, "osso", cantos=0.0)
    p.sala("fundo", -6.0, -19.0, 6.0, -14.4, 6.0, "carne", cantos=1.0)
    for (x, z) in COLUNAS:
        p.bloquear(x - 0.55, z - 0.55, x + 0.55, z + 0.55, folga=0.4)
    x0, x1, z0, z1 = RETABULO
    p.bloquear(x0, z0, x1, z1, folga=0.4)
    p.bloquear(-2.0, -11.6, 2.0, -9.6, folga=0.4)       # altar
    return p


def decorar(o):
    d = random.Random("capela")
    # colunas
    for (x, z) in COLUNAS:
        o.caixa("i5_pedra", x - 0.55, x + 0.55, 0.0, TETO_NAVE, z - 0.55, z + 0.55, 2.0, colide=True)
        o.caixa("i5_pedra_esc", x - 0.8, x + 0.8, 0.0, 0.5, z - 0.8, z + 0.8, 1.2)
        o.caixa("i5_pedra_esc", x - 0.8, x + 0.8, TETO_NAVE - 1.6, TETO_NAVE - 1.2, z - 0.8, z + 0.8, 1.2)
    # nervuras do teto de coluna a coluna (arco ogival atravessando a nave)
    for z in (-5.0, 0.0, 5.0):
        G.arco_gotico(o.obj(0.0, z), "i5_pedra_esc", (0.0, z), "z", 8.0, TETO_NAVE - 3.2, 2.6, 0.34, 0.4)
    # os bancos: duas fileiras, alguns tombados, alguns faltando
    for (k, z) in enumerate((-5.6, -3.8, -2.0, -0.2, 1.6, 3.4, 5.2)):
        for (xa, xb) in ((-4.2, -1.8), (1.8, 4.2)):
            if d.random() < 0.18:
                continue
            tomb = d.random() < 0.2
            if tomb:
                # deitado de costas no chao
                o.caixa("i5_madeira", xa, xb, 0.0, 0.12, z - 0.1, z + 0.75, 1.2, colide=True)
            else:
                o.caixa("i5_madeira", xa, xb, 0.42, 0.5, z - 0.25, z + 0.25, 1.2, colide=True)
                o.caixa("i5_madeira", xa, xb, 0.5, 1.05, z + 0.22, z + 0.3, 1.2, colide=True)
                for x in (xa + 0.1, xb - 0.1):
                    o.caixa("i5_madeira", x - 0.05, x + 0.05, 0.0, 0.42, z - 0.25, z + 0.25, 0.6)
            o.planta.bloquear(xa, z - 0.25, xb, z + 0.3, folga=0.15)
    # o tapete do corredor central, vermelho-escuro, puido
    o.caixa("i5_pano", -0.8, 0.8, 0.0, 0.015, -8.0, 8.0, 1.0)
    o.caixa("i5_sangue", -0.35, 0.25, 0.015, 0.02, -6.5, 2.0, 1.0)
    # o altar
    o.caixa("i5_pedra_esc", -2.0, 2.0, 0.0, 1.05, -11.6, -9.6, 1.2, colide=True)
    o.caixa("i5_pano", -2.1, 2.1, 1.05, 1.1, -11.7, -9.5, 1.0)
    o.caixa("i5_pano", -2.1, -2.0, 0.3, 1.1, -11.7, -9.5, 1.0)
    o.caixa("i5_pano", 2.0, 2.1, 0.3, 1.1, -11.7, -9.5, 1.0)
    # cruz de ossos invertida em cima do altar
    o.caixa("i5_osso", -0.08, 0.08, 1.1, 2.6, -10.7, -10.5, 0.5)
    o.caixa("i5_osso", -0.5, 0.5, 1.45, 1.6, -10.7, -10.5, 0.5)
    o.caixa("i5_cranio", -0.14, 0.14, 2.6, 2.9, -10.75, -10.45, 0.5)
    I.velas(o, "altar_velas_e", -1.6, -10.6, 6, y=1.1, raio=0.3, luz=False)
    I.velas(o, "altar_velas_d", 1.6, -10.6, 6, y=1.1, raio=0.3, luz=False)
    o.luz("altar_velas", (0.0, 2.0, -10.0), 7.0, 1.6, I.COR_VELA, "vela", 0.6)
    # o RETABULO: parede alta de madeira e osso, com nichos de cranios. E'
    # ele que esconde o fundo — e a red valve.
    x0, x1, z0, z1 = RETABULO
    o.caixa("i5_madeira", x0, x1, 0.0, 7.2, z0, z1, 1.4, colide=True)
    for (k, x) in enumerate((-3.0, -1.5, 0.0, 1.5, 3.0)):
        alto = 6.4 if k == 2 else 5.2
        o.caixa("i5_escuro", x - 0.5, x + 0.5, 1.6, alto, z1, z1 + 0.04, 0.5)
        o.caixa("i5_osso", x - 0.6, x + 0.6, alto, alto + 0.18, z1, z1 + 0.18, 0.5)
        for y in (2.0, 2.8, 3.6, 4.4):
            if y + 0.3 < alto:
                o.caixa("i5_cranio", x - 0.13, x + 0.13, y, y + 0.24, z1 + 0.04, z1 + 0.28, 0.5)
    G.viga(o.obj(0.0, z1), "i5_madeira", (x0, 7.2, (z0 + z1) * 0.5), (0.0, 8.6, (z0 + z1) * 0.5),
           0.4, z1 - z0, (0, 0, 1))
    G.viga(o.obj(0.0, z1), "i5_madeira", (0.0, 8.6, (z0 + z1) * 0.5), (x1, 7.2, (z0 + z1) * 0.5),
           0.4, z1 - z0, (0, 0, 1))
    # o fundo: carne crescendo pela pedra, a red valve no meio da parede e
    # uma pilha de ossos de quem tentou antes
    for _ in range(14):
        x, z = d.uniform(-5.4, 5.4), d.uniform(-18.6, -15.2)
        if abs(x) < 2.0 and z < -16.0:
            continue
        o.caixa("i5_osso", x - 0.3, x + 0.3, 0.0, 0.07, z - 0.05, z + 0.05, 0.5)
    # capelas laterais: prateleiras de cranios ja' vem das paredes "osso";
    # um ossario empilhado e velas no chao de cada uma
    for (x, z) in ((-10.0, -4.0), (-10.0, 5.0), (10.0, -4.0), (10.0, 5.0)):
        I.velas(o, "lateral_%d_%d" % (x, z), x, z, 8, raio=0.9, luz=False)
    for x in (-10.0, 10.0):
        o.luz("laterais_%d" % x, (x, 1.4, 0.5), 8.0, 1.3, I.COR_VELA, "vela", 0.6)
    # o lustre de ossos no meio da nave
    I.lustre_de_ossos(o, "nave_lustre", 0.0, 0.0, TETO_NAVE, 6.8)
    # a rosacea em cima da porta (parede sul da nave, z = 8)
    o.caixa("i5_vitral", -2.2, 2.2, 6.2, 9.4, 7.9, 7.96, 1.0)
    G.arco_gotico(o.obj(0.0, 7.9), "i5_pedra_esc", (0.0, 7.88), "x", 2.4, 8.2, 1.3, 0.22, 0.2)
    # porta (folha de madeira, fechada atras do jogador)
    o.caixa("i5_madeira", -1.4, 1.4, 0.0, 3.4, 10.85, 11.0, 1.2)
    o.caixa("i5_ferro", -1.45, 1.45, 3.3, 3.5, 10.8, 11.0, 1.0)
    # luz
    o.luz("rosacea", (0.0, 7.5, 6.8), 9.0, 0.9, I.COR_SANGUE, "pulso", 0.6)
    for (x, z) in ((-7.4, 0.5), (7.4, 0.5)):
        I.arandela(o, "aran_%d_%d" % (x, z), x, z, "z", -8.0 if x < 0 else 8.0, -1 if x < 0 else 1,
                   piscar="vela", energia=1.4)


def escrever_cena(o, nav):
    c = C.Cena()
    id_player = c.externo("PackedScene", "res://scenes/player/player.tscn")
    id_pause = c.externo("PackedScene", "res://scenes/configs/pause.tscn")
    id_fade = c.externo("PackedScene", "res://scenes/configs/fade.tscn")
    id_script = c.externo("Script", "res://scripts/stages/capela/capela.gd")
    id_estrutura = c.externo("PackedScene", RES_MODELO + "/capela_estrutura.gltf")
    id_rv = c.externo("PackedScene", "res://scenes/effects/porta_red_valve.tscn")
    s_vento = c.externo("AudioStream", "res://assets/sounds/cenarios/vento_frio.ogg")
    s_sussurro = c.externo("AudioStream", "res://assets/sounds/igreja/sussurro_culto.ogg")

    c.recurso("ambiente", "Environment", [
        "background_mode = 1",
        "background_color = Color(0.01, 0.01, 0.012, 1)",
        "ambient_light_source = 2",
        "ambient_light_color = Color(0.30, 0.26, 0.26, 1)",
        "ambient_light_energy = 0.55",
        "reflected_light_source = 0",
        "tonemap_mode = 3",
        "tonemap_exposure = 1.6",
        "tonemap_white = 6.0",
        "glow_enabled = true",
        "glow_intensity = 0.6",
        "glow_bloom = 0.15",
        "glow_blend_mode = 1",
        "glow_hdr_threshold = 0.9",
        "fog_enabled = true",
        "fog_mode = 0",
        "fog_light_color = Color(0.10, 0.09, 0.10, 1)",
        "fog_light_energy = 0.7",
        "fog_density = 0.03",
        "fog_sky_affect = 0.0",
        "adjustment_enabled = true",
        "adjustment_contrast = 1.12",
        "adjustment_saturation = 0.75",
    ])
    I._navmesh(c, nav)
    c.no("capela", tipo="Node3D", props=[("script", 'ExtResource("%s")' % id_script),
                                         ("maycow_normal", "true"),
                                         ("salvar_ao_entrar", "true"),
                                         ("nevoa_do_player", '"minima"')])
    c.no("WorldEnvironment", tipo="WorldEnvironment", pai=".",
         props=[("environment", 'SubResource("ambiente")')])
    c.no("Pause", pai=".", instancia=id_pause)
    c.no("fade", pai=".", instancia=id_fade)
    c.no("Player", pai=".", instancia=id_player, props=[("transform", C.transform_pos(SPAWN, 0.0))])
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
                    ("omni_attenuation", "1.4")],
             metas=metas)
    # a red valve, atras do retabulo. Comeca ESCONDIDA: o script so' a mostra
    # com o amuleto no pescoco (`capela.gd`).
    c.no("red_valve", pai=".", instancia=id_rv,
         props=[("transform", C.transform_pos((RED_VALVE[0], 0.0, RED_VALVE[1]), 0.0)),
                ("visible", "false"),
                ("cena_destino", '"res://scenes/stages/inferno_5/inferno_5.tscn"'),
                ("ponto_destino", '"red_valve_entrada"'),
                ("com_prompt", "true")])
    # a porta de saida (prompt "Sair da capela?")
    ident = c.forma(3.2, 2.6, 1.6)
    c.no("porta", tipo="Area3D", pai=".",
         props=[("transform", C.transform_pos((PORTA[0], 1.3, PORTA[1] - 0.9))),
                ("collision_layer", "0"), ("monitorable", "false")])
    c.no("forma", tipo="CollisionShape3D", pai="porta", props=[("shape", 'SubResource("%s")' % ident)])
    # lekrosos e itens (o script espalha; aqui so' os marcadores)
    c.no("lekrosos", tipo="Node3D", pai=".")
    for (ident_l, x, z, ronda) in LEKROSOS:
        c.no(ident_l, tipo="Marker3D", pai="lekrosos",
             props=[("transform", C.transform_pos((x, 1.0, z)))],
             metas=[("ronda", "[%s]" % ", ".join("Vector3(%.2f, 0, %.2f)" % r for r in ronda))])
    c.no("itens", tipo="Node3D", pai=".")
    for (ident_i, x, z, tipo) in ITENS:
        c.no(ident_i, tipo="Marker3D", pai="itens",
             props=[("transform", C.transform_pos((x, 2.0, z)))], metas=[("tipo", '"%s"' % tipo)])
    c.no("NavigationRegion3D", tipo="NavigationRegion3D", pai=".",
         props=[("navigation_mesh", 'SubResource("navmesh")'), ("navigation_layers", "5")])
    c.no("sons", tipo="Node3D", pai=".")
    c.no("vento", tipo="AudioStreamPlayer", pai="sons",
         props=[("stream", 'ExtResource("%s")' % s_vento), ("volume_db", "-22.0"), ("autoplay", "true")])
    c.no("sussurro", tipo="AudioStreamPlayer3D", pai="sons",
         props=[("transform", C.transform_pos((0.0, 1.6, -16.5))),
                ("stream", 'ExtResource("%s")' % s_sussurro), ("volume_db", "-16.0"),
                ("unit_size", "3.0"), ("max_distance", "16.0"), ("autoplay", "true")])
    c.gravar(SAIDA_CENA)
    print("  %d nos" % sum(1 for l in c.linhas if l.startswith("[node ")))


def gerar():
    pl0 = planta()
    print("== capela ==")
    print("  %d celulas" % len(pl0.celulas))
    o = None
    for tamanho in (14.0, 10.0, 8.0):
        pl = planta()
        o = I.Obra(pl, tamanho)
        I.estrutura(o)
        I.detalhes_de_parede(o)
        decorar(o)
        omni, _s, onde = C.contar_luzes(o.cena, o.luzes)
        print("  setor de %.0f m: pior malha ve %d omni (%s)" % (tamanho, omni, onde))
        if omni <= C.LIMITE_LUZ:
            break
    os.makedirs(DIR_MODELO, exist_ok=True)
    tris = o.cena.salvar(os.path.join(DIR_MODELO, "capela_estrutura.gltf"))
    print("  %d triangulos, %d caixas de colisao, %d luzes" % (tris, len(o.col), len(o.luzes)))
    navs = o.planta.navegaveis()
    ilhas = MA.ilhas(navs)
    print("  navmesh: %d celulas, %d ilha(s) solta(s) %s" % (len(ilhas[0]), len(ilhas) - 1,
                                                          [len(i) for i in ilhas[1:]]))
    for (ident, x, z, _r) in LEKROSOS:
        if (int(math.floor(x)), int(math.floor(z))) not in ilhas[0]:
            print("  !! %s fora do navmesh" % ident)
    for (ident, x, z, _t) in ITENS:
        if not o.planta.aberta(x, z):
            print("  !! %s fora da planta" % ident)
    nav = MA.navmesh(navs, I.NAV_Y)
    escrever_cena(o, nav)
    print("  " + SAIDA_CENA)


if __name__ == "__main__":
    gerar()
