"""Gera assets/videos/godot/godot.ogv (sem som): símbolo da Godot em preto e branco no centro
entra num fade in lento, depois "Godot Engine" embaixo; os dois saem juntos num fade out lento.

Uso (na pasta red-valve):  python3 tools/intros/gerar_intro_godot.py [--previa]
"""
import os, sys, tempfile
import numpy as np
import cairo
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from comum import *

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SAIDA = os.path.join(RAIZ, "assets/videos/godot/godot.ogv")
FONTE = os.path.join(RAIZ, "assets/fonts/Montserrat-ExtraBold.ttf")

DUR = 8.4
T_LOGO = (0.3, 2.3)            # fade in lento do símbolo
T_FRASE = (2.3, 4.1)           # depois o fade in da frase
T_FADE = (5.6, 7.8)            # os dois saem juntos

# Símbolo oficial (o mesmo do icon.svg do projeto), em tons de cinza.
CORPO = ("m105 673 152 14q12 1 15 14l4 67 132 10 8-61q2-11 15-15h162q13 4 15 15l8 61 132-10 4-67q3-13 15-14"
         "l152-14V427q30-39 56-81-35-59-83-108-43 20-82 47-40-37-88-64 7-51 8-102-59-28-123-42-26 43-46 89"
         "-49-7-98 0-20-46-46-89-64 14-123 42 1 51 8 102-48 27-88 64-39-27-82-47-48 49-83 108 26 42 56 81z"
         "m0 33v39c0 276 813 276 814 0v-39l-134 12-5 69q-2 10-14 13l-162 11q-12 0-16-11l-10-65H446l-10 65"
         "q-4 11-16 11l-162-11q-12-3-14-13l-5-69z")
QUEIXO = "M105 673v33q407 354 814 0v-33z"
NARIZ = "M483 600c0 34 58 34 58 0v-86c0-34-58-34-58 0z"

LOGO_TAM = 250                 # altura do símbolo em px
LOGO_CY = 493
TXT_TAM = 66
TXT_BASE = 701
ESPAC = 40                     # espaçamento extra entre letras (unidades da fonte)


def desenhar_logo(ctx, alpha, escala):
    s = LOGO_TAM / 1024 * escala
    ctx.save()
    ctx.translate(W / 2, LOGO_CY); ctx.scale(s, s); ctx.translate(-512, -512)
    ctx.push_group()
    ctx.set_source_rgb(1, 1, 1); svg_path(ctx, QUEIXO); ctx.fill()
    ctx.set_source_rgb(0.80, 0.80, 0.80); svg_path(ctx, CORPO); ctx.fill()
    ctx.set_source_rgb(1, 1, 1); svg_path(ctx, NARIZ); ctx.fill()
    for cx in (299, 725):
        ctx.arc(cx, 526, 90, 0, 2 * math.pi); ctx.fill()
    ctx.set_source_rgb(0.07, 0.07, 0.07)
    for cx in (307, 717):
        ctx.arc(cx, 532, 60, 0, 2 * math.pi); ctx.fill()
    ctx.pop_group_to_source()
    ctx.paint_with_alpha(alpha)
    ctx.restore()


def preparar_letras(fonte):
    texto = "Godot Engine"
    esc = TXT_TAM / fonte.upm
    x = W / 2 - fonte.largura(texto, ESPAC) * esc / 2
    letras = []
    for ch in texto:
        if ch != " ":
            letras.append({"ch": ch, "x": x})
        x += (fonte.avanco(ch) + ESPAC) * esc
    return letras


def quadro(ctx, fonte, letras, t):
    ctx.set_source_rgb(0, 0, 0); ctx.paint()
    sai = 1 - ease_in_out(fase(t, *T_FADE))
    a = ease_in_out(fase(t, *T_LOGO)) * sai
    if a <= 0: return
    desenhar_logo(ctx, a, 1.0)
    af = ease_in_out(fase(t, *T_FRASE)) * sai
    if af <= 0: return
    ctx.set_source_rgba(1, 1, 1, af)
    for l in letras:
        fonte.glifo(ctx, l["ch"], l["x"], TXT_BASE, TXT_TAM)
        ctx.fill()


def main():
    fonte = Fonte(FONTE)
    letras = preparar_letras(fonte)
    surf, ctx = nova_tela()
    if "--previa" in sys.argv:
        tempos = [float(v) for v in sys.argv[sys.argv.index("--previa") + 1:]] or [0.8, 2.0, 2.8, 3.6, 5.0]
        for t in tempos:
            quadro(ctx, fonte, letras, t)
            surf.write_to_png(os.path.join(tempfile.gettempdir(), f"previa_godot_{t:.2f}.png"))
        return
    g = Gravador(SAIDA)
    for i in range(int(DUR * FPS)):
        quadro(ctx, fonte, letras, i / FPS); g.quadro(surf)
    g.fechar()
    print("ok", SAIDA)


if __name__ == "__main__":
    main()
