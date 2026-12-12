"""Instrumentos sintetizados das trilhas dos trailers (braam, tambor, riser,
coro, sino...). Usado por trilha_cinematico.py e montar_gameplay.py."""
import numpy as np, subprocess, sys, os

SR = 44100
DUR = 85.0
N = int(SR * DUR)
rng = np.random.default_rng(7)

def t_(dur): return np.arange(int(SR * dur)) / SR

def hz(nota):
    nomes = {'C':-9,'C#':-8,'D':-7,'D#':-6,'E':-5,'F':-4,'F#':-3,'G':-2,'G#':-1,'A':0,'A#':1,'B':2}
    n, o = nota[:-1], int(nota[-1])
    return 440.0 * 2 ** ((nomes[n] + (o - 4) * 12) / 12)

class Pista:
    def __init__(self): self.l = np.zeros(N); self.r = np.zeros(N)
    def add(self, t0, sig, g=1.0, pan=0.0):
        i = int(t0 * SR)
        if sig.ndim == 1: sl, sr = sig, sig
        else: sl, sr = sig[0], sig[1]
        a = min(len(sl), N - i)
        if a <= 0: return
        gl = g * np.sqrt(0.5 * (1 - pan)); gr = g * np.sqrt(0.5 * (1 + pan))
        self.l[i:i+a] += sl[:a] * gl * 1.414
        self.r[i:i+a] += sr[:a] * gr * 1.414

def fft_filtro(x, lo=None, hi=None, ordem=2):
    n = len(x); X = np.fft.rfft(x); f = np.fft.rfftfreq(n, 1/SR)
    h = np.ones_like(f)
    if hi: h *= 1 / np.sqrt(1 + (f / hi) ** (2 * ordem))
    if lo: h *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * ordem))
    return np.fft.irfft(X * h, n)

def saw(f, t, fase=0.0):
    return 2 * ((f * t + fase) % 1.0) - 1

def env_adsr(n, a, d, s, r):
    e = np.ones(n) * s
    na, nd, nr = int(a*SR), int(d*SR), int(r*SR)
    na = min(na, n); e[:na] = np.linspace(0, 1, na)
    nd = min(nd, n - na); e[na:na+nd] = np.linspace(1, s, nd)
    if nr > 0 and nr < n: e[-nr:] *= np.linspace(1, 0, nr)
    return e

def reverb_ir(dur=3.5, decay=3.0, seed=1):
    r = np.random.default_rng(seed)
    t = t_(dur)
    e = np.exp(-t * (6.9 / decay))
    l = r.standard_normal(len(t)) * e; rr = r.standard_normal(len(t)) * e
    l = fft_filtro(l, hi=6000); rr = fft_filtro(rr, hi=6000)
    l[:int(0.012*SR)] *= np.linspace(0, 1, int(0.012*SR)); rr[:int(0.012*SR)] *= np.linspace(0, 1, int(0.012*SR))
    return l / np.sqrt(np.sum(l**2)), rr / np.sqrt(np.sum(rr**2))

def convolver(x, ir):
    n = len(x) + len(ir) - 1
    m = 1 << int(np.ceil(np.log2(n)))
    y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)[:len(x)]
    return y

# ---------------------------------------------------------------- instrumentos

def braam(dur=4.0, raiz='D1', forca=1.0):
    t = t_(dur)
    f0 = hz(raiz)
    sig = np.zeros(len(t))
    for mult, g in [(1, 1.0), (2, 0.8), (3, 0.5), (4, 0.45), (6, 0.25)]:
        for det in (-0.25, 0.0, 0.3):
            sig += g * saw(f0 * mult * (1 + det / 100), t, rng.random())
    sig /= 8
    escuro = fft_filtro(sig, hi=180, ordem=2)
    claro = fft_filtro(sig, hi=1400, ordem=2)
    abre = np.clip(t / 0.25, 0, 1) * np.exp(-t * 1.4)
    s = escuro * (1 - abre) + claro * abre
    s = np.tanh(s * 3.0 * forca) * 0.7
    e = np.minimum(t / 0.04, 1) * np.exp(-t * (1.2 / dur * 2.2))
    e[-int(0.4*SR):] *= np.linspace(1, 0, int(0.4*SR))
    sub = np.sin(2 * np.pi * f0 * t) * np.exp(-t * 0.8) * 0.6
    return (s + sub) * e

def tambor(f_ini=120, f_fim=42, dur=1.6, forca=1.0):
    t = t_(dur)
    f = f_fim + (f_ini - f_fim) * np.exp(-t * 18)
    fase = 2 * np.pi * np.cumsum(f) / SR
    corpo = np.sin(fase) * np.exp(-t * 3.2)
    ruido = fft_filtro(rng.standard_normal(len(t)), lo=80, hi=1800) * np.exp(-t * 30) * 0.5
    return np.tanh((corpo + ruido) * 1.6 * forca) * 0.9

def estrondo(dur=6.0, forca=1.0):
    t = t_(dur)
    f = 32 + 60 * np.exp(-t * 6)
    fase = 2 * np.pi * np.cumsum(f) / SR
    sub = np.sin(fase) * np.exp(-t * 0.55)
    crack = fft_filtro(rng.standard_normal(len(t)), lo=60, hi=5000) * np.exp(-t * 7) * 0.8
    rumor = fft_filtro(rng.standard_normal(len(t)), hi=140) * np.exp(-t * 0.6) * 1.6
    return np.tanh((sub * 1.3 + crack + rumor) * 1.3 * forca) * 0.95

def trovao(dur=7.0, forca=1.0):
    t = t_(dur)
    x = rng.standard_normal(len(t))
    x = fft_filtro(x, hi=420, ordem=2)
    mod = np.abs(fft_filtro(rng.standard_normal(len(t)), hi=6)) * 3
    e = np.minimum(t / 0.08, 1) * np.exp(-t * 0.55)
    crack = fft_filtro(rng.standard_normal(len(t)), lo=300, hi=4000) * np.exp(-t * 9) * 0.5
    return (x * mod * e * 2.0 + crack) * forca

def riser(dur=2.4, f_ini=200, f_fim=2400):
    t = t_(dur)
    x = rng.standard_normal(len(t))
    k = (t / dur) ** 2
    baixo = fft_filtro(x, lo=150, hi=600); alto = fft_filtro(x, lo=1500, hi=7000)
    ruido = baixo * (1 - k) + alto * k
    f = f_ini * (f_fim / f_ini) ** (t / dur)
    tom = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.25 + np.sin(2 * np.pi * np.cumsum(f * 1.5) / SR) * 0.12
    e = (t / dur) ** 2.2
    return (ruido * 0.9 + tom) * e

def swoosh_reverso(dur=1.2):
    t = t_(dur)
    x = fft_filtro(rng.standard_normal(len(t)), lo=200, hi=5000)
    return x * (t / dur) ** 3 * 0.8

def sino(f, dur=4.0, brilho=1.0):
    t = t_(dur)
    s = np.zeros(len(t))
    for mult, g, dec in [(1, 1.0, 1.4), (2.0, 0.35, 2.2), (2.76, 0.4, 3.0), (5.4, 0.2 * brilho, 5.0), (8.93, 0.08 * brilho, 7.0)]:
        s += g * np.sin(2 * np.pi * f * mult * t + 0.002 * np.sin(2 * np.pi * 5 * t)) * np.exp(-t * dec)
    return s * np.minimum(t / 0.003, 1) * 0.35

def piano_grave(f, dur=5.0):
    t = t_(dur)
    s = np.zeros(len(t))
    for k in range(1, 9):
        s += np.sin(2 * np.pi * f * k * (1 + 0.0004 * k * k) * t) * np.exp(-t * (0.7 + 0.35 * k)) / k ** 1.1
    return s * np.minimum(t / 0.004, 1) * 0.5

def drone(dur, f, brilho=500, g=1.0):
    t = t_(dur)
    s = np.zeros(len(t))
    for det in (-0.12, 0.0, 0.14, 0.31):
        s += saw(f * (1 + det / 100), t, rng.random()) + 0.5 * saw(f * 2 * (1 + det / 100), t, rng.random())
    s = fft_filtro(s / 6, hi=brilho, ordem=2)
    lfo = 0.75 + 0.25 * np.sin(2 * np.pi * 0.11 * t)
    return s * lfo * g

def coro(dur, notas, g=1.0):
    t = t_(dur)
    s = np.zeros(len(t))
    for n in notas:
        f = hz(n)
        for det in (-0.2, 0.0, 0.2):
            v = 1 + 0.004 * np.sin(2 * np.pi * (4.6 + det) * t)
            s += saw(f * (1 + det / 100) * v, t, rng.random())
    s = fft_filtro(s, lo=200, hi=1100, ordem=2) + 0.6 * fft_filtro(s, lo=500, hi=900, ordem=3)
    return s / (len(notas) * 3) * g

def orgao(dur, notas, g=1.0):
    t = t_(dur)
    s = np.zeros(len(t))
    for n in notas:
        f = hz(n)
        for mult, gg in [(0.5, 0.6), (1, 1.0), (2, 0.6), (3, 0.3), (4, 0.25), (6, 0.1), (8, 0.08)]:
            s += gg * np.sin(2 * np.pi * f * mult * t)
    s *= 1 + 0.08 * np.sin(2 * np.pi * 5.5 * t)
    return s / (len(notas) * 3) * g

def tique(forca=1.0):
    t = t_(0.06)
    return fft_filtro(rng.standard_normal(len(t)), lo=2500, hi=9000) * np.exp(-t * 120) * 0.5 * forca

def coracao(forca=1.0):
    def thump(f=55, dur=0.35):
        t = t_(dur)
        return np.sin(2 * np.pi * (f + 40 * np.exp(-t * 30)) * t) * np.exp(-t * 14)
    a = thump(); b = thump(48) * 0.7
    s = np.zeros(int(0.7 * SR)); s[:len(a)] += a; i = int(0.18 * SR); s[i:i+len(b)] += b
    return np.tanh(s * 1.5) * forca

def cluster(dur, f0, g=1.0):
    """cordas dissonantes subindo (cluster com vibrato)"""
    t = t_(dur)
    s = np.zeros(len(t))
    for k, semi in enumerate([0, 1, 2, 6, 7, 11, 13]):
        f = f0 * 2 ** (semi / 12) * (1 + 0.04 * (t / dur))
        v = 1 + 0.006 * np.sin(2 * np.pi * (5 + k * 0.3) * t)
        s += saw(f * v, t, rng.random())
    s = fft_filtro(s, lo=300, hi=3500)
    return s / 7 * g * (t / dur) ** 1.5

def shepard(dur, g=1.0):
    t = t_(dur)
    s = np.zeros(len(t))
    for k in range(7):
        base = 55 * 2 ** k
        f = base * 2 ** ((t / dur) * 1.0)
        fase = 2 * np.pi * np.cumsum(f) / SR
        pos = (np.log2(f / 55)) / 7
        peso = np.exp(-((pos - 0.45) ** 2) / 0.04)
        s += np.sin(fase) * peso
    return s * g * (0.3 + 0.7 * (t / dur) ** 2)

