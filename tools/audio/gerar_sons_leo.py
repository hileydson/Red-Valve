# -*- coding: utf-8 -*-
"""Os sons do LEO WEAKY, o chefe da arena 2 (Capitulo 4).

    python3 tools/audio/gerar_sons_leo.py

Grava .ogg em red-valve/assets/sounds/leo_weak/, com o CREDITOS.txt.

Ele e' o contrario do Pastor: magro, comprido, curvado, pula de um lado pro
outro. A voz e' FINA — guincho, chiado entre os dentes, a risada de quem
perdeu a cabeca do outro lado. Nada baixado: tudo sai de sons que o jogo ja'
tem (os gritos e risadas dos inimigos, a voz do Pastor levada pra cima, o
fogo do Capitulo 4), mexidos aqui.

- leo_guincho_1..3   o grito de bicho (ataque, provocacao, mudanca de fase)
- leo_esforco_1..4   o chiado curto de cada garrada e de cada pulo
- leo_dor_1..4       o ganido de quem levou tiro
- leo_riso_1..2      a risada aguda, entrecortada (quando acerta, quando foge)
- leo_morte          o guincho que vai morrendo e o gorgolejo
- garra_vento        as unhas cortando o ar (sintetizado)
- garra_carne        as unhas entrando na carne
- pouso              ele caindo de um pulo: baque seco e pedrinha
- labareda           a Boca subindo nas maos dele: o rugido do fogo

Deterministico. Precisa de ffmpeg e numpy.
"""

import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.dont_write_bytecode = True
import gerar_sons_igreja as ig  # noqa: E402
import gerar_sons_amuleto_quebrado as aq  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(AQUI))
SONS = os.path.join(RAIZ, "red-valve/assets/sounds")
SAIDA = os.path.join(SONS, "leo_weak")
SR = ig.SR

tom = ig.tom
por = ig.por
fade = ig.fade
normal = ig.normal
silencio = ig.silencio
passa_baixa = ig.passa_baixa
passa_alta = aq.passa_alta
envelope = aq.envelope
cortar = aq.cortar
reverb = aq.reverb
forcar = aq._forcar

FONTES = {
    "grito": "enemies/seco_scream.mp3",
    "sorriso": "enemies/scary_smile.mp3",
    "ataque": "enemies/inimigo_1_voice_attack.mp3",
    "rosnado": "enemies/growl_2.mp3",
    "menina": "enemies/zombies/zombie_girl_attack.mp3",
    "zumbi_morte": "enemies/zombies/zombie_dead.mp3",
    "fogo": "capitulo_4/fogo_rugindo.ogg",
    "erupcao": "capitulo_4/erupcao_fogo.ogg",
}


def ler(qual):
    """Um som do jogo (`FONTES` ou caminho em assets/sounds), mono 44,1 kHz."""
    return cortar(normal(ig.ler(os.path.join(SONS, FONTES.get(qual, qual)))))


def gravar(nome, x):
    os.makedirs(SAIDA, exist_ok=True)
    antigo = ig.SAIDA
    ig.SAIDA = SAIDA
    try:
        ig.gravar(nome, x)
    finally:
        ig.SAIDA = antigo


def fino(x, fator, chiado=0.25, semente=0):
    """A voz dele: o som no tom pedido (acima), sem o grave, com um chiado de
    garganta por cima (ruido que segue o envelope da propria voz)."""
    sorte = np.random.default_rng(semente)
    y = passa_alta(tom(x, fator), 260)
    env = np.abs(y)
    env = np.convolve(env, np.ones(400) / 400, mode="same")
    ar = passa_alta(sorte.standard_normal(len(y)).astype(np.float32), 2500) * env
    return forcar(normal(y + normal(ar) * chiado), 1.6)


def trecho(x, ini, dur):
    return x[int(ini * SR): int((ini + dur) * SR) if dur else None]


def guinchos():
    fontes = [("grito", 1.22, 0.0, 1.9), ("grito", 1.38, 2.2, 1.6), ("pastor/pastor_rugido_2.ogg", 1.75, 0.0, 2.0)]
    for i, (f, fator, ini, dur) in enumerate(fontes):
        sorte = np.random.default_rng(7300 + i)
        y = fino(trecho(ler(f), ini, dur), fator, 0.35, 7310 + i)
        y = reverb(fade(normal(y), 0.003, 0.35), 1.1, 0.25, sorte)
        gravar("leo_guincho_%d.ogg" % (i + 1), fade(cortar(y, 0.002), 0.002, 0.4))


def esforcos():
    fontes = [("ataque", 1.35, 0.0, 0.5), ("pastor/pastor_esforco_2.ogg", 1.7, 0.0, 0.45),
              ("menina", 1.1, 0.0, 0.45), ("pastor/pastor_esforco_4.ogg", 1.85, 0.0, 0.4)]
    for i, (f, fator, ini, dur) in enumerate(fontes):
        sorte = np.random.default_rng(7400 + i)
        y = fino(trecho(ler(f), ini, dur), fator, 0.5, 7410 + i)
        y = reverb(fade(normal(y), 0.002, 0.12), 0.4, 0.12, sorte)
        gravar("leo_esforco_%d.ogg" % (i + 1), fade(cortar(y, 0.002), 0.002, 0.15))


def dores():
    fontes = [("pastor/pastor_dor_1.ogg", 1.6), ("pastor/pastor_dor_3.ogg", 1.75),
              ("menina", 1.25), ("grito", 1.5)]
    for i, (f, fator) in enumerate(fontes):
        sorte = np.random.default_rng(7500 + i)
        x = ler(f)
        x = trecho(x, 0.0, 0.8 if f == "grito" else 0.0)
        y = fino(x, fator, 0.3, 7510 + i)
        y = reverb(fade(normal(y), 0.002, 0.2), 0.6, 0.16, sorte)
        gravar("leo_dor_%d.ogg" % (i + 1), fade(cortar(y, 0.002), 0.002, 0.2))


def risos():
    """O primeiro e' a risada do `scary_smile` levada pra cima, o segundo a do
    Pastor ainda mais aguda e picada (tremolo rapido)."""
    sorte = np.random.default_rng(7600)
    y = fino(trecho(ler("sorriso"), 0.0, 2.6), 1.3, 0.3, 7601)
    gravar("leo_riso_1.ogg", fade(reverb(normal(y), 0.8, 0.2, sorte), 0.01, 0.4))
    x = fino(ler("pastor/pastor_riso_1.ogg"), 1.8, 0.4, 7602)
    t = np.arange(len(x)) / SR
    trem = np.clip(np.sin(2 * np.pi * 8.5 * t), 0.0, 1.0) ** 0.5
    y = normal(x * (0.35 + 0.65 * trem))
    gravar("leo_riso_2.ogg", fade(reverb(y, 0.7, 0.2, sorte), 0.01, 0.3))


def morte():
    sorte = np.random.default_rng(7700)
    a = fino(trecho(ler("grito"), 0.0, 3.0), 1.15, 0.3, 7701)
    n = len(a)
    a = a * np.linspace(1.0, 0.25, n).astype(np.float32)
    a = tom(a, 1.0)
    b = fino(ler("zumbi_morte"), 1.25, 0.2, 7702)
    gorgolejo = passa_baixa(tom(ler("pastor/pastor_morte.ogg"), 1.35), 3500)
    y = silencio(6.0)
    por(y, a, 0.0, 1.0)
    por(y, b, 1.9, 0.7)
    por(y, trecho(gorgolejo, 2.0, 2.5), 2.6, 0.4)
    y = reverb(y, 2.0, 0.3, sorte)
    gravar("leo_morte.ogg", fade(cortar(y, 0.002), 0.002, 1.2))


def garra_vento():
    """As unhas passando: ruido agudo com o filtro subindo e descendo bem
    rapido (o 'fsst'), mais fino e mais curto que o machado do Pastor."""
    sorte = np.random.default_rng(7800)
    dur = 0.3
    n = int(dur * SR)
    r = sorte.standard_normal(n).astype(np.float32)
    partes = []
    cortes = np.concatenate([np.linspace(1200, 6500, 8), np.linspace(6500, 1500, 8)])
    for j, c in enumerate(cortes):
        a, b = j * n // len(cortes), (j + 1) * n // len(cortes)
        partes.append(passa_alta(passa_baixa(r[a:b], c), 600))
    y = np.concatenate(partes)
    t = np.arange(len(y)) / SR
    y = y * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.2
    gravar("garra_vento.ogg", fade(normal(y) * 0.85, 0.003, 0.04))


def garra_carne():
    sorte = np.random.default_rng(7900)
    carne = tom(ler("pastor/machado_carne.ogg"), 1.3)
    rasgo = passa_alta(sorte.standard_normal(int(0.25 * SR)).astype(np.float32), 1800)
    rasgo *= envelope(len(rasgo), 0.002, 0.12)
    y = silencio(1.0)
    por(y, carne, 0.0, 1.0)
    por(y, rasgo, 0.0, 0.35)
    gravar("garra_carne.ogg", fade(reverb(y, 0.4, 0.1, sorte), 0.0005, 0.2))


def pouso():
    sorte = np.random.default_rng(8000)
    pancada = tom(ler("pastor/chao_pancada.ogg"), 1.3)
    y = silencio(1.6)
    por(y, trecho(pancada, 0.0, 1.4), 0.0, 0.9)
    por(y, aq._baque(0.35, 95.0, 40.0), 0.0, 0.7)
    gravar("pouso.ogg", fade(reverb(y, 0.6, 0.15, sorte), 0.0005, 0.4))


def labareda():
    """A Boca vindo pras maos dele: o rugido do fogo crescendo (1,4 s), o
    estouro quando ele baixa os bracos, e a cauda das chamas."""
    sorte = np.random.default_rng(8100)
    fogo = ler("fogo")
    erup = ler("erupcao")
    dur = 5.0
    y = silencio(dur)
    sobe = trecho(fogo, 0.5, 3.5) * np.linspace(0.15, 1.0, int(3.5 * SR)).astype(np.float32)
    por(y, sobe, 0.0, 0.8)
    por(y, tom(erup, 0.85), 1.3, 1.0)
    por(y, aq._baque(1.0, 60.0, 30.0), 1.35, 0.8)
    por(y, trecho(fogo, 3.0, 3.6), 1.4, 0.6)
    y = forcar(normal(y), 1.4)
    gravar("labareda.ogg", fade(reverb(y, 1.6, 0.25, sorte), 0.01, 1.0))


def creditos():
    linhas = [
        "Sons do Leo Weaky, o chefe da arena 2 (Capitulo 4).",
        "Compostos por tools/audio/gerar_sons_leo.py a partir de sons que o jogo",
        "ja tinha (nada baixado):",
        "",
    ]
    for f in sorted(set(FONTES.values())):
        linhas.append("  assets/sounds/" + f)
    linhas += [
        "  assets/sounds/pastor/*  (a voz do Pastor, levada pra cima; ver o CREDITOS.txt de la)",
        "",
        "O vento da garra e os baques sao sintetizados.",
    ]
    with open(os.path.join(SAIDA, "CREDITOS.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(linhas) + "\n")


if __name__ == "__main__":
    guinchos()
    esforcos()
    dores()
    risos()
    morte()
    garra_vento()
    garra_carne()
    pouso()
    labareda()
    creditos()
