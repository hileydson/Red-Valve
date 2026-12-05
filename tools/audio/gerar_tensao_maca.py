# -*- coding: utf-8 -*-
"""A TENSAO DA MACA (Capitulo 2, hospital): o som de "tensao total" que entra
no corte pro Jonny deitado na maca e segue enquanto o hospital e' tomado pela
escuridao — para quando a Drizzi comeca a falar (`capitulo_2_hospital.gd`).

    python3 tools/audio/gerar_tensao_maca.py

Sintetizado do zero com numpy (nada baixado), deterministico (semente fixa).
Laco perfeito de 32 s: toda frequencia, tremolo e batida fecha um numero
inteiro de ciclos no laco.

Camadas:
- grave de baixo (36 Hz) que pulsa e incha;
- cluster de cordas dissonante (Mi, Fa, La#, Si em tremolo de arco a 8 Hz),
  abafado, crescendo e recuando em ondas de 8 s;
- dois apitos agudos quase iguais (o batimento entre eles arranha);
- coracao acelerado (120 bpm, tum-TUM);
- um estalo metalico seco a cada 4 s, como relogio de parede.

Grava red-valve/assets/sounds/musicas/tensao_maca.ogg. Precisa de ffmpeg.
"""

import os
import subprocess

import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SAIDA = os.path.join(RAIZ, "red-valve/assets/sounds/musicas/tensao_maca.ogg")
SR = 44100
LACO = 32.0
N = int(LACO * SR)
T = np.arange(N) / SR
rng = np.random.default_rng(2602)


def f_laco(f):
    """A frequencia mais perto que fecha ciclos inteiros no laco."""
    return round(f * LACO) / LACO


def seno(f, fase=0.0):
    return np.sin(2 * np.pi * f_laco(f) * T + fase)


def serra(f, harm=14, fase=0.0):
    """Serra por soma de harmonicos (sem aliasing), abafada nos agudos."""
    x = np.zeros(N)
    for h in range(1, harm + 1):
        x += np.sin(2 * np.pi * f_laco(f * h) * T + fase * h) / h * np.exp(-h * 0.12)
    return x


def passa_baixa_circular(x, corte):
    """Um polo, aplicado duas voltas pra costura do laco nao estalar."""
    a = np.exp(-2 * np.pi * corte / SR)
    y = np.empty_like(x)
    acc = 0.0
    for _volta in range(2):
        for i in range(len(x)):
            acc = (1 - a) * x[i] + a * acc
            y[i] = acc
    return y


def nota(n):
    """Midi -> Hz."""
    return 440.0 * 2 ** ((n - 69) / 12.0)


def grave():
    pulso = 0.6 + 0.4 * (0.5 + 0.5 * seno(1.0 / 4.0, -np.pi / 2))
    x = (seno(36.0) + 0.45 * seno(72.0) + 0.2 * seno(54.0)) * pulso
    return x * 0.55


def cordas():
    out = np.zeros(N)
    for i, n in enumerate((40, 41, 46, 47, 52, 53)):     # Mi2 Fa2 La#2 Si2 Mi3 Fa3
        for d in (-0.18, 0.0, 0.21):                     # tres arcos desafinados
            f = nota(n) * 2 ** (d / 12.0)
            out += serra(f, 12, rng.uniform(0, 2 * np.pi)) * (0.9 if n < 50 else 0.55)
    trem = 0.62 + 0.38 * np.abs(seno(8.0))               # tremolo de arco
    onda = 0.55 + 0.45 * (0.5 + 0.5 * seno(1.0 / 8.0, -np.pi / 2))
    out = out * trem * onda
    return passa_baixa_circular(out / np.max(np.abs(out)), 1600.0) * 0.9


def apitos():
    x = seno(2217.0) + seno(2231.0) * 0.9 + 0.4 * seno(3320.0)
    return x * (0.5 + 0.5 * seno(1.0 / 16.0, np.pi)) * 0.05


def coracao():
    x = np.zeros(N)
    batida = 0.5                                         # 120 bpm
    tum = np.arange(int(0.18 * SR)) / SR
    def golpe(f, forca):
        return np.sin(2 * np.pi * f * tum * (1 - tum * 1.6)) * np.exp(-tum * 26) * forca
    a, b = golpe(58.0, 0.7), golpe(52.0, 1.0)
    t = 0.0
    while t < LACO - 1e-6:
        for (atraso, g) in ((0.0, a), (0.16, b)):
            i = int((t + atraso) * SR)
            fim = i + len(g)
            if fim <= N:
                x[i:fim] += g
            else:                                        # dobra pro comeco
                x[i:] += g[: N - i]
                x[: fim - N] += g[N - i:]
        t += batida
    return x * 0.85


def relogio():
    x = np.zeros(N)
    clique = rng.standard_normal(int(0.03 * SR)) * np.exp(-np.arange(int(0.03 * SR)) / SR * 220)
    tinido = np.sin(2 * np.pi * 3100 * np.arange(int(0.25 * SR)) / SR) \
        * np.exp(-np.arange(int(0.25 * SR)) / SR * 18) * 0.25
    for k in range(int(LACO / 4.0)):
        i = int((k * 4.0 + 1.0) * SR)
        x[i:i + len(clique)] += clique * 0.5
        x[i:i + len(tinido)] += tinido
    return x * 0.35


def main():
    mono = grave() + cordas() + apitos() + coracao() + relogio()
    # estereo: as cordas abrem, o resto no meio (um atraso curto no direito)
    atraso = int(0.011 * SR)
    esq = mono
    dir_ = np.roll(mono, atraso) * 0.96 + mono * 0.04
    dados = np.stack([esq, dir_], axis=1)
    dados = np.tanh(dados / np.max(np.abs(dados)) * 1.4)  # um pouco de saturacao
    dados = (dados / np.max(np.abs(dados)) * 0.9).astype(np.float32)
    os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR),
         "-i", "-", "-c:a", "libvorbis", "-q:a", "5", SAIDA],
        input=dados.tobytes(), check=True)
    print("  tensao_maca.ogg  %.1f s" % LACO)


if __name__ == "__main__":
    main()
