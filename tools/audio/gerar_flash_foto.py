"""O flash de foto do corte da corrida ate o hospital (Cap. 5, 2026-12-07),
sintetizado (numpy): o clique do obturador, o estalo do flash e o assobio do
capacitor recarregando.

    python3 gerar_flash_foto.py <pasta_de_sons>   ->  flash_foto.ogg

(A musica do reencontro na jaula e' a `capitulo_5/reencontro.ogg`, a CC0 dos
creditos — ver o CREDITOS.txt de la'.)
"""

import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
rng = np.random.default_rng(2207)


def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


N = {"C": 0, "C#": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "G": 7,
     "G#": 8, "Ab": 8, "A": 9, "Bb": 10, "B": 11}


def nota(s):
    return 12 * (int(s[-1]) + 1) + N[s[:-1]]


def gravar(mix, saida):
    pcm = (np.clip(mix, -1, 1).T * 32767).astype(np.int16)
    wav = saida.replace(".ogg", ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "6", saida],
                   check=True)
    os.remove(wav)


def reverb(x, segundos=2.6, brilho=8):
    n = int(segundos * SR)
    t = np.arange(n) / SR
    saida = np.zeros_like(x)
    for c in range(2):
        ir = rng.normal(0, 1, n) * np.exp(-t * (6.9 / segundos))
        ir = np.convolve(ir, np.ones(brilho) / brilho, mode="same")
        ir /= np.sqrt(np.sum(ir ** 2))
        m = x.shape[1] + n
        tam = 1 << (m - 1).bit_length()
        y = np.fft.irfft(np.fft.rfft(x[c].astype(np.float64), tam) * np.fft.rfft(ir, tam), tam)[: x.shape[1]]
        saida[c] = y.astype(np.float32)
    return saida


# ---------------------------------------------------------------- flash

def flash_foto(saida):
    total = 1.1
    n = int(total * SR)
    t = np.arange(n) / SR
    s = np.zeros(n, dtype=np.float32)
    # o obturador: dois cliques secos (abre e fecha), ruido curto filtrado
    for ini, forca in ((0.0, 1.0), (0.045, 0.7)):
        i0 = int(ini * SR)
        m = int(0.03 * SR)
        clique = rng.normal(0, 1, m) * np.exp(-np.arange(m) / SR * 260.0) * forca
        clique = np.convolve(clique, np.ones(3) / 3.0, mode="same")
        s[i0:i0 + m] += clique.astype(np.float32)
    # o estalo do flash: um "pop" grave e curto
    pop = np.sin(2 * np.pi * 160 * t) * np.exp(-t * 55.0) * 0.5
    s += pop.astype(np.float32)
    # o capacitor recarregando: assobio subindo e sumindo
    i0 = int(0.12 * SR)
    tt = t[: n - i0]
    freq = 2200 + 4600 * (1 - np.exp(-tt * 3.2))
    fase = 2 * np.pi * np.cumsum(freq) / SR
    env = np.minimum(tt / 0.05, 1.0) * np.exp(-tt * 3.0) * 0.1
    s[i0:] += (np.sin(fase) * env).astype(np.float32)
    est = np.stack([s, s])
    est += reverb(est, 0.35, 3) * 0.25
    est /= np.max(np.abs(est)) / 0.85
    gravar(est, saida)
    print("flash -> %s" % saida)


if __name__ == "__main__":
    flash_foto(os.path.join(sys.argv[1], "flash_foto.ogg"))
