# -*- coding: utf-8 -*-
"""Os sons do livro de história do menu (2026-12-10), sintetizados do zero.

    python3 tools/audio/gerar_sons_livro.py

- livro_pagina.ogg: a folha virando (ruído de papel com o "flap" do meio).
- livro_lapis.ogg:  o lápis rabiscando rápido a página (riscos curtos).
- livro_abrir.ogg:  o livro abrindo (o baque da capa + duas folhas).
Grava em red-valve/assets/sounds/menu_itens/.
"""

import os
import subprocess

import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SAIDA = os.path.join(RAIZ, "red-valve/assets/sounds/menu_itens")
SR = 44100
rng = np.random.default_rng(77)


def banda(n, baixo, alto):
    r = rng.standard_normal(n)
    F = np.fft.rfft(r)
    f = np.fft.rfftfreq(n, 1 / SR)
    F[(f < baixo) | (f > alto)] = 0
    x = np.fft.irfft(F, n)
    return x / (np.max(np.abs(x)) + 1e-9)


def gravar(nome, x):
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.8
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", os.path.join(SAIDA, nome)],
                   input=x.astype(np.float32).tobytes(), check=True)
    print("  %-18s %.2f s" % (nome, len(x) / SR))


def folha(dur=0.55):
    n = int(dur * SR)
    t = np.arange(n) / SR
    corpo = banda(n, 900, 9000)
    env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.6
    # o tremular da folha no ar
    trem = 0.65 + 0.35 * np.sin(2 * np.pi * (18 + 30 * t / dur) * t) ** 2
    flap = banda(n, 120, 700) * np.exp(-((t - dur * 0.62) / 0.03) ** 2) * 0.9
    return corpo * env * trem * 0.6 + flap


def lapis(dur=0.9):
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    pos = 0.0
    while pos < dur - 0.06:
        d = rng.uniform(0.05, 0.13)
        i, j = int(pos * SR), int(min(dur, pos + d) * SR)
        m = j - i
        tt = np.arange(m) / SR
        risco = banda(m, 2200, 8000) * np.sin(np.pi * tt / (m / SR)) ** 0.8
        risco *= 0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(25, 45) * tt) ** 2
        x[i:j] += risco * rng.uniform(0.5, 1.0)
        pos += d + rng.uniform(0.01, 0.05)
    return x * np.minimum(1, (dur - t) / 0.08)


def abrir():
    n = int(0.25 * SR)
    t = np.arange(n) / SR
    baque = banda(n, 60, 400) * np.exp(-t / 0.05)
    x = np.zeros(int(1.0 * SR))
    x[:n] += baque * 1.2
    for k, ini in enumerate((0.12, 0.34)):
        f = folha(0.45) * (0.8 - k * 0.25)
        i = int(ini * SR)
        x[i:i + len(f)] += f[:len(x) - i]
    return x


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    gravar("livro_pagina.ogg", folha())
    gravar("livro_lapis.ogg", lapis())
    gravar("livro_abrir.ogg", abrir())
