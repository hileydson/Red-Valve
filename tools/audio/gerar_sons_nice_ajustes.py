# -*- coding: utf-8 -*-
"""Os sons dos ajustes da Dona Nice (2026-12-09).

    python3 tools/audio/gerar_sons_nice_ajustes.py

Nada baixado: o que não é sintetizado aqui do zero sai dos .ogg que o
projeto já tem em red-valve/assets/sounds/igreja (todos CC0, ver o
CREDITOS.txt de lá). Determinístico (semente fixa).

- igreja/suspense_praca.ogg — o começo da cena da praça (Cap. 2): um grave
  que incha, cordas dissonantes subindo em cluster e um apito agudo que
  arranha; termina sumindo.
- musicas/luta_nice_esquisita.ogg — a trilha da luta com a Dona Nice: um
  instrumental ESQUISITO em laço perfeito de 48 s — caixinha de música
  desafinada em tons inteiros com a fita "derretendo" (wow), serrote
  arqueado em glissando, piano preparado (cordas abafadas e batidas), um
  cello invertido que incha e corta, e um grave que pulsa fora do tempo.
- igreja/vomito_grito.ogg — o som esquisito antes do vômito: o grito dela
  puxado pra baixo, com garganta borbulhando (modulação em anel) e um
  gorgolejo subindo.
- igreja/vomito_jorro.ogg — o vômito: o engasgo (ânsia), o jorro de líquido
  grosso que dura o ataque e os respingos no chão.

Precisa de ffmpeg e numpy.
"""

import os
import subprocess

import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SONS = os.path.join(RAIZ, "red-valve/assets/sounds")
SR = 44100
rng = np.random.default_rng(912)


# ---------------------------------------------------------------- arquivos
def ler(rel):
    """Um .ogg do projeto em float32 mono 44,1 kHz."""
    bruto = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", os.path.join(SONS, rel), "-f", "f32le", "-ac", "1",
         "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(bruto, dtype=np.float32).copy()


def gravar(rel, esq, dir=None):
    if dir is not None:
        dados = np.stack([esq, dir], axis=1)
        canais = 2
    else:
        dados = esq
        canais = 1
    pico = np.max(np.abs(dados)) or 1.0
    dados = (dados / pico * 0.92).astype(np.float32)
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", str(canais), "-ar", str(SR),
         "-i", "-", "-c:a", "libvorbis", "-q:a", "5", os.path.join(SONS, rel)],
        input=dados.tobytes(), check=True)
    print("  %-36s %6.2f s" % (rel, len(esq) / SR))


# ---------------------------------------------------------------- dsp
def tom(x, fator):
    n = int(len(x) / fator)
    return np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x).astype(np.float32)


def por(base, x, t, ganho=1.0):
    i = int(t * SR)
    fim = min(len(base), i + len(x))
    if fim > i:
        base[i:fim] += x[:fim - i] * ganho
    return base


def fade(x, ini=0.01, fim=0.05):
    x = x.copy()
    a, b = int(ini * SR), int(fim * SR)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def filtro(x, baixo=0.0, alto=20000.0, circular=False):
    """Passa-faixa por FFT (circular = o laço não ganha emenda)."""
    n = len(x) if circular else 1 << (len(x) * 2 - 1).bit_length()
    f = np.fft.rfftfreq(n, 1.0 / SR)
    ganho = ((f >= baixo) & (f <= alto)).astype(np.float32)
    # bordas macias (1/8 de oitava)
    ganho = np.convolve(ganho, np.ones(9) / 9.0, mode="same")
    y = np.fft.irfft(np.fft.rfft(x, n) * ganho, n)
    return y[:len(x)].astype(np.float32)


def reverb(x, segundos=2.6, mistura=0.4, circular=False):
    n = int(segundos * SR)
    t = np.arange(n) / SR
    ir = rng.standard_normal(n).astype(np.float32) * np.exp(-t * 6.9 / segundos)
    ir = filtro(ir, 0.0, 4500.0)
    ir /= np.sqrt(np.sum(ir ** 2))
    if circular:
        tam = len(x)
        ir2 = np.zeros(tam, dtype=np.float32)
        ir2[:min(n, tam)] = ir[:min(n, tam)]
        molhado = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir2), tam)
        return (x * (1 - mistura) + molhado * mistura * 3.0).astype(np.float32)
    tam = len(x) + n
    tam2 = 1 << (tam - 1).bit_length()
    molhado = np.fft.irfft(np.fft.rfft(x, tam2) * np.fft.rfft(ir, tam2), tam2)[:tam]
    seco = np.concatenate([x, np.zeros(n, dtype=np.float32)])
    return (seco * (1 - mistura) + molhado * mistura * 3.0).astype(np.float32)


def normal(x):
    return (x / (np.max(np.abs(x)) or 1.0)).astype(np.float32)


def envelope(n, ataque, queda):
    t = np.arange(n) / SR
    e = np.minimum(t / max(ataque, 1e-4), 1.0) * np.exp(-np.maximum(t - ataque, 0.0) / max(queda, 1e-4))
    return e.astype(np.float32)


# ============================================================ suspense
def suspense_praca():
    dur = 9.0
    n = int(dur * SR)
    t = np.arange(n) / SR
    incha = np.clip(t / 5.5, 0.0, 1.0) ** 1.6 * np.clip((dur - t) / 2.2, 0.0, 1.0)
    grave = (np.sin(2 * np.pi * 41.0 * t) + 0.5 * np.sin(2 * np.pi * 61.7 * t)) * incha
    grave *= 0.75 + 0.25 * np.sin(2 * np.pi * 0.7 * t)
    # cluster de cordas que sobe meio tom no fim
    cordas = np.zeros(n, dtype=np.float64)
    for f0 in [164.8, 174.6, 233.1, 246.9, 349.2]:
        sobe = f0 * (1.0 + 0.06 * np.clip((t - 4.0) / 4.0, 0.0, 1.0))
        fase = 2 * np.pi * np.cumsum(sobe) / SR
        arco = 0.6 + 0.4 * np.sin(2 * np.pi * (7.0 + rng.random()) * t)
        for h, a in [(1, 1.0), (2, 0.45), (3, 0.25), (4, 0.12)]:
            cordas += np.sin(fase * h + rng.random() * 6.28) * a * arco
    cordas *= np.clip((t - 0.8) / 6.0, 0.0, 1.0) ** 1.3 * np.clip((dur - t) / 1.8, 0.0, 1.0)
    apito = np.sin(2 * np.pi * 2093.0 * t) + np.sin(2 * np.pi * 2101.5 * t)
    apito *= np.clip((t - 3.5) / 4.0, 0.0, 1.0) ** 2 * np.clip((dur - t) / 1.5, 0.0, 1.0) * 0.08
    ar = filtro(rng.standard_normal(n).astype(np.float32), 200.0, 900.0) * incha * 0.25
    x = normal(grave).astype(np.float32) * 0.9 + normal(cordas).astype(np.float32) * 0.45 \
        + apito.astype(np.float32) + ar
    x = reverb(x.astype(np.float32), 3.5, 0.5)
    x = fade(x, 0.4, 2.5)
    gravar("igreja/suspense_praca.ogg", x)


# ============================================================ a trilha da luta
LACO = 48.0
N = int(LACO * SR)
T = np.arange(N) / SR


def f_laco(f):
    return max(round(f * LACO), 1) / LACO


def nota_caixinha(freq, dur=1.6):
    n = int(dur * SR)
    t = np.arange(n) / SR
    # timbre de lâmina metálica: parciais inarmônicos
    x = np.zeros(n)
    for razao, a, q in [(1.0, 1.0, 1.4), (2.76, 0.5, 0.6), (5.40, 0.28, 0.3), (8.93, 0.12, 0.15)]:
        x += np.sin(2 * np.pi * freq * razao * t) * a * np.exp(-t / q)
    x *= np.minimum(t / 0.002, 1.0)
    return x.astype(np.float32)


def piano_preparado(freq, dur=1.2):
    n = int(dur * SR)
    t = np.arange(n) / SR
    # corda abafada (parafuso na corda): batida curta, parciais desafinados
    x = np.zeros(n)
    for razao, a in [(1.0, 1.0), (2.03, 0.6), (3.11, 0.4), (4.27, 0.25), (6.6, 0.15)]:
        x += np.sin(2 * np.pi * freq * razao * t + rng.random() * 6.28) * a
    x *= np.exp(-t / 0.18)
    batida = rng.standard_normal(n) * np.exp(-t / 0.012) * 0.6
    return (x + batida).astype(np.float32)


def luta_nice():
    pista = np.zeros(N, dtype=np.float32)
    # 1. o grave que pulsa fora do tempo (5 pulsos em 8 s, laço fecha)
    g = f_laco(36.0)
    pulso = 0.5 + 0.5 * np.sin(2 * np.pi * f_laco(5.0 / 8.0) * T) ** 8
    pista += (np.sin(2 * np.pi * g * T) + 0.4 * np.sin(2 * np.pi * g * 1.5 * T)).astype(np.float32) * pulso.astype(np.float32) * 0.55

    # 2. a caixinha de música desafinada (tons inteiros), com a fita derretendo
    escala = [523.25, 587.33, 659.26, 739.99, 830.61, 932.33]
    caixinha = np.zeros(N + SR * 2, dtype=np.float32)
    tempo = 0.0
    frase = [0, 2, 1, 4, 3, 5, 4, 1, 0, 3, 2, 5]
    i = 0
    while tempo < LACO - 0.5:
        nota = escala[frase[i % len(frase)]] * (0.5 if (i // 12) % 2 else 1.0)
        nota *= 1.0 + rng.uniform(-0.012, 0.012)   # cada lâmina desafinada
        por(caixinha, nota_caixinha(nota), tempo, 0.5 if i % 3 else 0.75)
        tempo += [0.5, 0.5, 0.75, 0.25, 1.0][i % 5]
        i += 1
    # a cauda que passa do fim volta pro começo (laço sem emenda)
    caixinha[:SR * 2] += caixinha[N:N + SR * 2]
    caixinha = caixinha[:N]
    # wow de fita: lê a pista com o tempo balançando
    wow = 0.012 * np.sin(2 * np.pi * f_laco(0.37) * T) + 0.006 * np.sin(2 * np.pi * f_laco(1.3) * T)
    idx = (np.arange(N) + np.cumsum(wow) * SR * 0.02) % N
    caixinha = np.interp(idx, np.arange(N), caixinha, period=N).astype(np.float32)
    pista += filtro(caixinha, 300.0, 6000.0, circular=True) * 0.42

    # 3. o serrote arqueado: glissandos lentos e chorosos
    serrote = np.zeros(N)
    for ini, de, ate, dur in [(2.0, 880.0, 620.0, 5.5), (13.0, 700.0, 980.0, 6.0),
                              (25.0, 1040.0, 560.0, 7.0), (37.5, 660.0, 840.0, 6.5)]:
        n = int(dur * SR)
        t = np.arange(n) / SR
        f = de * (ate / de) ** (t / dur) * (1.0 + 0.012 * np.sin(2 * np.pi * 5.2 * t))
        fase = 2 * np.pi * np.cumsum(f) / SR
        nota = (np.sin(fase) + 0.12 * np.sin(fase * 2)) * np.sin(np.pi * t / dur) ** 1.5
        i0 = int(ini * SR)
        fim = min(N, i0 + n)
        serrote[i0:fim] += nota[:fim - i0]
    pista += serrote.astype(np.float32) * 0.22

    # 4. piano preparado: batidas soltas, sem compasso que se pegue
    for k in range(26):
        tt = (k * 1.847 + rng.uniform(0, 0.3)) % (LACO - 1.3)
        f = [73.4, 77.8, 110.0, 116.5, 155.6][k % 5]
        por(pista, piano_preparado(f), tt, 0.5 if k % 4 else 0.85)

    # 5. o cello invertido que incha e corta seco
    for ini in [6.0, 18.0, 30.0, 42.0]:
        dur = 3.2
        n = int(dur * SR)
        t = np.arange(n) / SR
        f = [98.0, 92.5, 103.8, 87.3][int(ini) // 12 % 4]
        x = np.zeros(n)
        for h, a in [(1, 1.0), (2, 0.6), (3, 0.4), (5, 0.2)]:
            x += np.sin(2 * np.pi * f * h * t) * a
        x *= (t / dur) ** 3   # incha (o "invertido")
        x *= 0.7 + 0.3 * np.sin(2 * np.pi * 6.0 * t)
        i0 = int(ini * SR)
        fim = min(N, i0 + n)
        pista[i0:fim] += x[:fim - i0].astype(np.float32) * 0.32

    # 6. o ar da nave por baixo
    ar = filtro(rng.standard_normal(N).astype(np.float32), 120.0, 700.0, circular=True)
    pista += ar * (0.12 + 0.06 * np.sin(2 * np.pi * f_laco(0.25) * T)).astype(np.float32)

    pista = reverb(pista, 3.0, 0.38, circular=True)
    # estéreo: a caixinha e o serrote abrem pros lados
    lado = filtro(pista, 500.0, 9000.0, circular=True)
    esq = pista + lado * 0.25 * np.sin(2 * np.pi * f_laco(0.11) * T).astype(np.float32)
    dir = pista - lado * 0.25 * np.sin(2 * np.pi * f_laco(0.11) * T).astype(np.float32)
    gravar("musicas/luta_nice_esquisita.ogg", esq.astype(np.float32), dir.astype(np.float32))


# ============================================================ o vômito
def vomito_grito():
    grito = normal(ler("igreja/grito_monstro.ogg"))[: int(2.6 * SR)]
    grave = tom(grito, 0.62)[: int(2.4 * SR)]
    n = len(grave)
    t = np.arange(n) / SR
    # garganta borbulhando: anel numa frequência que treme
    anel = np.sin(2 * np.pi * np.cumsum(38.0 + 22.0 * np.sin(2 * np.pi * 3.1 * t)) / SR)
    x = grave * (0.55 + 0.45 * anel)
    baba = normal(ler("igreja/baba.ogg"))
    gorgolejo = tom(baba, 0.8)[:n]
    gorgolejo = np.pad(gorgolejo, (0, n - len(gorgolejo)))
    x = x + gorgolejo * np.clip(t / 1.6, 0.0, 1.0) * 0.7
    x = np.tanh(x * 2.2) * envelope(n, 0.05, 1.6)
    x = reverb(filtro(x.astype(np.float32), 60.0, 7000.0), 1.6, 0.3)
    gravar("igreja/vomito_grito.ogg", fade(x, 0.02, 0.4))


def vomito_jorro():
    dur = 2.8
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.zeros(n, dtype=np.float32)
    # 1. a ânsia: dois engasgos curtos e o terceiro que abre
    cuspe = normal(ler("igreja/cuspe.ogg"))
    for i, (tt, f) in enumerate([(0.0, 0.7), (0.22, 0.75), (0.42, 0.6)]):
        pedaco = tom(cuspe, f)[: int(0.35 * SR)]
        por(x, fade(pedaco, 0.005, 0.1), tt, 0.6 + 0.3 * i)
    # 2. o jorro: ruído grosso com gorgolejo, do 0,45 s ao fim
    ruido = rng.standard_normal(n).astype(np.float32)
    jorro = filtro(ruido, 120.0, 1800.0)
    bolhas = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * np.cumsum(9.0 + 6.0 * rng.random(n)) / SR))
    corpo = np.clip((t - 0.45) / 0.12, 0.0, 1.0) * np.clip((dur - t) / 0.7, 0.0, 1.0)
    x += (jorro * bolhas * corpo).astype(np.float32) * 0.9
    gosma = normal(ler("igreja/gosma_cai.ogg"))
    baba = normal(ler("igreja/baba.ogg"))
    por(x, tom(baba, 0.7)[: int(2.2 * SR)], 0.5, 0.7)
    # 3. os respingos no chão
    for k in range(7):
        por(x, tom(gosma, rng.uniform(0.8, 1.2)), 0.7 + k * 0.28 + rng.uniform(0, 0.08), 0.45)
    x = np.tanh(x * 1.6)
    x = reverb(x.astype(np.float32), 1.2, 0.25)
    gravar("igreja/vomito_jorro.ogg", fade(x, 0.005, 0.4))


if __name__ == "__main__":
    suspense_praca()
    luta_nice()
    vomito_grito()
    vomito_jorro()
