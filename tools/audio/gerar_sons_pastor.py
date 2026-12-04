# -*- coding: utf-8 -*-
"""Os sons do PASTOR SECO, o ultimo chefe (arena 3, Capitulo 5).

    python3 tools/audio/gerar_sons_pastor.py

Grava .ogg em red-valve/assets/sounds/pastor/, com o CREDITOS.txt.

A VOZ e de um corpo grande (maior que o Maycow, nao gigante): tudo dos
pacotes CC0 do OpenGameArt (os mesmos da igreja, no cache que
`gerar_sons_igreja.py` baixa), mais grave e mais grosso.

- pastor_rugido_1..3   o rugido de quem ataca/ muda de fase
- pastor_esforco_1..4  o "hah!" curto de cada machadada
- pastor_dor_1..4      o urro de quem levou tiro
- pastor_riso_1..2     a risada baixa, entre os dentes (depois do agarrao)
- pastor_morte         o urro longo e o gorgolejo do fim
- machado_vento        o machado cortando o ar (sintetizado)
- machado_carne        o machado entrando na carne
- chao_pancada         o machado/o corpo batendo no chao: baque, pedra quebrando
- bola_de_fogo         a bola saindo da mao
- escudo               a bolha de sangue subindo
- taca_quebra          a taca de metal batendo no chao e o vidro do sangue

Deterministico (cada som tem a propria semente). Precisa de ffmpeg e numpy.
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
SAIDA = os.path.join(RAIZ, "red-valve/assets/sounds/pastor")
SR = ig.SR

ler = ig.ler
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

USADOS = ["80-CC0-creature-SFX_0.zip", "monster_roar.wav", "deep_breaks.zip",
          "squish_01_0.mp3", "squish_03.mp3", "sfx_breaking_and_falling.zip"]
CRIATURA = "80-CC0-creature-SFX_0/%s.ogg"
QUEBRA = "sfx_breaking_and_falling/%s.ogg"


def gravar(nome, x):
    os.makedirs(SAIDA, exist_ok=True)
    antigo = ig.SAIDA
    ig.SAIDA = SAIDA
    try:
        ig.gravar(nome, x)
    finally:
        ig.SAIDA = antigo


def grosso(x, fator, sub=0.45, drive=2.2):
    """Mais grave e mais corpo: o som no tom pedido, uma oitava abaixo por
    baixo, e uma saturacao leve que junta os dois."""
    a = tom(x, fator)
    b = tom(x, fator * 0.5)
    n = max(len(a), len(b))
    y = np.zeros(n, np.float32)
    y[:len(a)] += a
    y[:len(b)] += passa_baixa(b, 900) * sub
    return forcar(normal(y), drive)


def voz(fonte, fator, ini, dur, semente, sala=0.6, mistura=0.18, sub=0.45):
    sorte = np.random.default_rng(semente)
    x = cortar(normal(ler(fonte)))
    x = x[int(ini * SR): int((ini + dur) * SR) if dur else None]
    y = grosso(x, fator, sub)
    y = passa_baixa(y, 5200)
    y = fade(normal(y), 0.004, 0.12)
    return reverb(y, sala, mistura, sorte)


def rugidos():
    fontes = [("monster_roar.wav", 0.82, 0.0, 2.6), (CRIATURA % "roar_01", 0.6, 0.0, 0),
              (CRIATURA % "roar_03", 0.62, 0.0, 0)]
    for i, (f, fator, ini, dur) in enumerate(fontes):
        y = voz(f, fator, ini, dur, 6100 + i, 1.4, 0.28, 0.6)
        gravar("pastor_rugido_%d.ogg" % (i + 1), fade(cortar(y, 0.002), 0.002, 0.5))


def esforcos():
    fontes = [("grunt_04", 0.58), ("grunt_05", 0.55), ("monster_02", 0.62), ("troll_01", 0.58)]
    for i, (nome, fator) in enumerate(fontes):
        y = voz(CRIATURA % nome, fator, 0.0, 0.55, 6200 + i, 0.5, 0.15)
        gravar("pastor_esforco_%d.ogg" % (i + 1), fade(cortar(y, 0.002), 0.002, 0.2))


def dores():
    fontes = [("hurt_02", 0.5), ("hurt_03", 0.52), ("hurt_04", 0.48), ("monster_04", 0.6)]
    for i, (nome, fator) in enumerate(fontes):
        y = voz(CRIATURA % nome, fator, 0.0, 0.0, 6300 + i, 0.7, 0.2)
        gravar("pastor_dor_%d.ogg" % (i + 1), fade(cortar(y, 0.002), 0.002, 0.25))


def risos():
    """A risada baixa: um grunhido cortado em 'heh, heh, heh' (tremolo de
    ~5 Hz que fecha a boca entre um e outro)."""
    for i, (nome, fator, ritmo) in enumerate([("troll_02", 0.55, 5.2), ("monster_06", 0.6, 4.4)]):
        sorte = np.random.default_rng(6400 + i)
        x = cortar(normal(ler(CRIATURA % nome)))
        base = grosso(x, fator, 0.5, 1.8)
        n = int(1.6 * SR)
        laco = np.resize(base, n)
        t = np.arange(n) / SR
        trem = np.clip(np.sin(2 * np.pi * ritmo * t), 0.0, 1.0) ** 0.6
        y = laco * trem * np.exp(-t / 1.4)
        y = fade(normal(passa_baixa(y, 3800)), 0.01, 0.3)
        gravar("pastor_riso_%d.ogg" % (i + 1), reverb(y, 0.8, 0.22, sorte))


def morte():
    sorte = np.random.default_rng(6500)
    a = voz("monster_roar.wav", 0.7, 0.0, 0.0, 6501, 2.2, 0.35, 0.7)
    b = voz(CRIATURA % "monster_07", 0.5, 0.0, 0.0, 6502, 1.6, 0.3)
    gorgolejo = tom(cortar(normal(ler("squish_03.mp3"))), 0.6)
    y = silencio(6.5)
    por(y, a, 0.0, 1.0)
    por(y, b, 1.6, 0.8)
    por(y, passa_baixa(gorgolejo, 2500), 2.4, 0.5)
    y = reverb(y, 2.4, 0.3, sorte)
    gravar("pastor_morte.ogg", fade(cortar(y, 0.002), 0.002, 1.5))


def machado_vento():
    """O machado grande passando: ruido com o filtro varrendo pra cima e pra
    baixo (o 'vuush'), mais grave que uma espada."""
    sorte = np.random.default_rng(6600)
    dur = 0.55
    n = int(dur * SR)
    r = sorte.standard_normal(n).astype(np.float32)
    partes = []
    cortes = np.concatenate([np.linspace(300, 2400, 10), np.linspace(2400, 400, 10)])
    for j, c in enumerate(cortes):
        a, b = j * n // len(cortes), (j + 1) * n // len(cortes)
        partes.append(passa_alta(passa_baixa(r[a:b], c), 120))
    y = np.concatenate(partes)
    t = np.arange(len(y)) / SR
    y = y * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.5
    gravar("machado_vento.ogg", fade(normal(y) * 0.9, 0.005, 0.05))


def machado_carne():
    sorte = np.random.default_rng(6700)
    squish = cortar(normal(ler("squish_01_0.mp3")))
    osso = cortar(normal(ler("deep_breaks/" + sorted(os.listdir(os.path.join(ig.CACHE, "deep_breaks")))[0])))
    y = silencio(1.2)
    por(y, tom(squish, 0.75), 0.0, 1.0)
    por(y, tom(osso, 0.8), 0.01, 0.55)
    por(y, aq._baque(0.4, 110.0, 50.0), 0.0, 0.6)
    y = reverb(y, 0.5, 0.12, sorte)
    gravar("machado_carne.ogg", fade(cortar(y, 0.002), 0.0005, 0.2))


def chao_pancada():
    sorte = np.random.default_rng(6800)
    pedra = cortar(normal(ler(QUEBRA % "bfh1_rock_breaking_02")))
    queda = cortar(normal(ler(QUEBRA % "bfh1_rock_falling_03")))
    y = silencio(3.2)
    por(y, aq._baque(1.2, 75.0, 28.0), 0.0, 1.0)
    por(y, tom(pedra, 0.7), 0.0, 0.8)
    por(y, tom(queda, 0.8), 0.15, 0.4)
    ruido = passa_baixa(sorte.standard_normal(int(1.5 * SR)).astype(np.float32), 300)
    por(y, ruido * envelope(len(ruido), 0.01, 0.5), 0.0, 0.6)
    y = reverb(y, 1.4, 0.25, sorte)
    gravar("chao_pancada.ogg", fade(cortar(y, 0.002), 0.0005, 0.6))


def bola_de_fogo():
    sorte = np.random.default_rng(6900)
    dur = 1.2
    n = int(dur * SR)
    r = sorte.standard_normal(n).astype(np.float32)
    partes = []
    for j, c in enumerate(np.linspace(200, 3200, 14)):
        a, b = j * n // 14, (j + 1) * n // 14
        partes.append(passa_baixa(r[a:b], c))
    fuf = np.concatenate(partes) * envelope(n, 0.05, 0.4)
    est = np.zeros(n, np.float32)
    for _k in range(30):
        quando = sorte.uniform(0.05, dur - 0.1)
        m = int(sorte.uniform(0.003, 0.01) * SR)
        e = sorte.standard_normal(m).astype(np.float32) * envelope(m, 0.0005, 0.003)
        por(est, passa_alta(e, 1500), quando, sorte.uniform(0.2, 0.6))
    y = silencio(dur + 0.5)
    por(y, fuf, 0.0, 1.0)
    por(y, est, 0.0, 0.5)
    por(y, aq._baque(0.5, 90.0, 45.0), 0.0, 0.4)
    gravar("bola_de_fogo.ogg", fade(reverb(y, 0.6, 0.15, sorte), 0.002, 0.3))


def escudo():
    """A bolha subindo: um acorde grave com batimento (coro), o ar puxado e
    um brilho por cima, que some devagar."""
    sorte = np.random.default_rng(7000)
    dur = 2.4
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n, np.float32)
    for f, a in [(55.0, 1.0), (82.4, 0.7), (110.0, 0.5), (164.8, 0.3)]:
        for d in (-0.6, 0.0, 0.7):
            y += a * np.sin(2 * np.pi * (f + d) * t).astype(np.float32)
    ar = passa_baixa(sorte.standard_normal(n).astype(np.float32), 1800)
    y = normal(y) * 0.7 + normal(ar) * 0.25 * np.clip(1.0 - t / 0.8, 0, 1)
    y *= np.minimum(t / 0.25, 1.0) * np.exp(-np.clip(t - 1.2, 0, None) / 0.6)
    y = forcar(normal(y), 1.6)
    gravar("escudo.ogg", fade(reverb(y, 1.2, 0.3, sorte), 0.005, 0.4))


def taca_quebra():
    sorte = np.random.default_rng(7100)
    metal = cortar(normal(ler(QUEBRA % "bfh1_metal_hit_04")))
    metal2 = cortar(normal(ler(QUEBRA % "bfh1_metal_falling_02")))
    vidro = cortar(normal(ler(QUEBRA % "bfh1_glass_breaking_03")))
    liquido = cortar(normal(ler("squish_05.mp3")))
    y = silencio(3.0)
    por(y, tom(metal, 1.05), 0.0, 0.9)
    por(y, tom(vidro, 0.9), 0.01, 0.6)
    por(y, tom(metal2, 1.0), 0.18, 0.45)
    por(y, passa_baixa(tom(liquido, 0.8), 3000), 0.04, 0.35)
    y = reverb(y, 1.6, 0.3, sorte)
    gravar("taca_quebra.ogg", fade(cortar(y, 0.002), 0.0005, 0.6))


def creditos():
    linhas = [
        "Sons do Pastor Seco, o ultimo chefe (arena 3, Capitulo 5).",
        "Compostos por tools/audio/gerar_sons_pastor.py.",
        "",
        "A voz, as pancadas, a carne e a taca saem de pacotes CC0 (dominio publico)",
        "do OpenGameArt:",
        "",
    ]
    for arq in USADOS:
        pag, titulo = ig.PACOTES[arq]
        linhas.append("  \"%s\"  https://opengameart.org/content/%s" % (titulo, pag))
    linhas += ["", "O vento do machado, a bola de fogo, o escudo e os baques sao sintetizados."]
    with open(os.path.join(SAIDA, "CREDITOS.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(linhas) + "\n")


if __name__ == "__main__":
    ig.baixar()
    rugidos()
    esforcos()
    dores()
    risos()
    morte()
    machado_vento()
    machado_carne()
    chao_pancada()
    bola_de_fogo()
    escudo()
    taca_quebra()
    creditos()
