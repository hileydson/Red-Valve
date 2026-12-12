"""Trilha do trailer cinematográfico do Red Valve (síntese, numpy + ffmpeg).
Os tempos batem com scripts/trailers/trailer_cinematico.gd (segundos da trilha)."""
import numpy as np, subprocess, sys, os

SR = 44100
DUR = 68.0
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

# ---------------------------------------------------------------- arranjo
# (tempos = constantes T_* de scripts/trailers/trailer_cinematico.gd)

def chiado(dur, g=1.0, sobe=True):
    """estática de TV / mal contato, crescendo"""
    t = t_(dur)
    x = rng.standard_normal(len(t))
    x = fft_filtro(x, lo=900, hi=9000)
    est = (np.abs(fft_filtro(rng.standard_normal(len(t)), hi=18)) > 0.9).astype(float) * 0.8 + 0.2
    crec = (t / dur) ** 1.6 if sobe else np.ones(len(t))
    zumbido = np.sin(2 * np.pi * 60 * t) * 0.15 + np.sin(2 * np.pi * 120 * t) * 0.08
    return (x * est * 0.6 + zumbido) * crec * g

seca = Pista(); molhada = Pista()

# 0-11: cidade na chuva — drone, piano grave, trovões nos relâmpagos
molhada.add(0.0, drone(11.6, hz('D2'), 380) * env_adsr(int(11.6*SR), 1.8, 1, 1, 0.8), 0.32)
seca.add(0.0, drone(11.6, hz('D1'), 160) * env_adsr(int(11.6*SR), 2.0, 1, 1, 0.6), 0.35)
for t0, n in [(0.3, 'D3'), (2.2, 'F3'), (4.2, 'A2'), (6.2, 'C#3'), (8.2, 'D3'), (9.7, 'A#2')]:
    molhada.add(t0, piano_grave(hz(n), 3.5), 0.45, pan=-0.2)
    molhada.add(t0 + 0.02, piano_grave(hz(n) * 2, 2.6), 0.12, pan=0.25)
seca.add(1.4, trovao(6.0, 0.8), 0.5, pan=-0.3)
seca.add(5.0, trovao(5.0, 1.2), 0.62, pan=0.3)
seca.add(6.8, trovao(5.0, 1.4), 0.68, pan=-0.2)
seca.add(4.2, tambor(90, 40, 1.6, 0.5), 0.25)
seca.add(8.2, tambor(80, 38, 1.6, 0.5), 0.25)

# 11-17.8: oficina — relógio, coração, chiado do mal contato crescendo
seca.add(11.15, estrondo(3.5, 0.55), 0.55)
molhada.add(11.15, sino(hz('D5'), 3.5), 0.22)
for k in range(28):
    tt = 11.3 + k * 0.25
    if tt > 17.7: break
    seca.add(tt, tique(1.0 if k % 2 == 0 else 0.6), 0.32, pan=0.3)
seca.add(11.0, chiado(6.8, 1.0), 0.22)
molhada.add(13.2, drone(4.7, hz('D2'), 650) * env_adsr(int(4.7*SR), 0.8, 1, 1, 0.2), 0.3)
passo = 0.78; tt = 13.2
while tt < 17.6:
    seca.add(tt, coracao(0.7), 0.6); tt += passo; passo = max(0.4, passo * 0.9)
seca.add(14.2, estrondo(3.0, 0.6), 0.5)
seca.add(15.8, riser(2.0, 150, 3200), 0.55)
molhada.add(15.8, cluster(2.0, hz('A3')), 0.25)
seca.add(17.8, braam(4.0, 'D1', 1.0), 0.85)
seca.add(17.8, estrondo(4.5, 0.9), 0.6)
molhada.add(17.8, braam(3.6, 'D2', 0.8), 0.25)

# 17.8-25.4: cemitério — caixinha de música, coro
caixinha = [('A5', 0.0), ('D6', 0.42), ('F6', 0.84), ('E6', 1.26), ('D6', 1.68), ('A5', 2.5),
            ('A#5', 2.92), ('A5', 3.34), ('G5', 3.76), ('F5', 4.18), ('E5', 5.0)]
for rep, base in enumerate([20.2, 25.6]):
    desafina = 1 - 0.007 * rep
    for n, dt in caixinha:
        molhada.add(base + dt * (1 + 0.08 * rep), sino(hz(n) * desafina, 2.6, 1.2), 0.2 - rep * 0.04, pan=0.15)
molhada.add(18.2, coro(7.4, ['D4', 'F4', 'A4']) * env_adsr(int(7.4*SR), 2.0, 1, 1, 1.2), 0.4)
seca.add(18.2, drone(7.4, hz('D1'), 140) * env_adsr(int(7.4*SR), 1.5, 1, 1, 1.0), 0.3)
seca.add(23.0, tambor(70, 35, 2.2, 0.7), 0.5)
# 25.4: corte; 26.8 "A CHILD IS MISSING."
seca.add(25.35, estrondo(3.5, 0.6), 0.5)
seca.add(26.8, tambor(60, 30, 2.6, 0.9), 0.6)
molhada.add(26.8, sino(hz('D4'), 4.0, 0.5), 0.3)

# 28.6-34.2: igreja — órgão, coro, pulso; a sombra do menino com a caixinha
molhada.add(28.5, orgao(5.8, ['D2', 'A2', 'D3', 'F3']) * env_adsr(int(5.8*SR), 1.0, 1, 1, 0.4), 0.38)
molhada.add(31.4, orgao(2.8, ['C#3', 'G3', 'A#3']) * env_adsr(int(2.8*SR), 0.2, 1, 1, 0.4), 0.22)
molhada.add(28.6, coro(5.6, ['A3', 'D4', 'F4']) * env_adsr(int(5.6*SR), 1.2, 1, 1, 0.5), 0.35)
for tt in np.arange(28.6, 34.1, 1.1):
    seca.add(tt, tambor(55, 32, 1.4, 0.45), 0.35)
seca.add(31.2, swoosh_reverso(0.4), 0.25)
for n, dt in caixinha[:5]:
    molhada.add(31.6 + dt * 1.3, sino(hz(n) * 0.985, 2.4, 1.0), 0.12, pan=-0.3)

# 34.2-40.9: escola — coração acelerando, dois golpes no rosto, cluster subindo
seca.add(34.15, estrondo(2.6, 0.5), 0.4)
passo = 0.7; tt = 34.8
while tt < 40.8:
    seca.add(tt, coracao(0.7), 0.62); tt += passo; passo = max(0.33, passo * 0.93)
molhada.add(34.8, cluster(6.1, hz('D3'), 1.0), 0.3)
seca.add(34.8, drone(6.1, hz('D1'), 220) * env_adsr(int(6.1*SR), 0.8, 1, 1, 0.2), 0.35)
for tt in [37.2, 37.75]:
    seca.add(tt, braam(0.7, 'D1', 1.1), 0.6)
    seca.add(tt, tambor(140, 40, 1.0, 1.0), 0.55)
seca.add(38.3, tambor(110, 40, 1.2, 0.8), 0.4)
seca.add(39.0, riser(1.9, 300, 5000), 0.45)
seca.add(40.9, braam(5.0, 'C#1', 1.15), 0.9)
seca.add(40.9, estrondo(4.5, 1.0), 0.6)
molhada.add(40.9, braam(4.5, 'G#1', 0.8), 0.3)

# 40.9-47.4: inferno — coro grave, tambores, a gárgula passando, riser pra montagem
molhada.add(41.4, coro(6.2, ['D3', 'G#3', 'D4']) * env_adsr(int(6.2*SR), 1.2, 1, 1, 0.3), 0.45)
seca.add(41.4, drone(6.4, hz('D1'), 260) * env_adsr(int(6.4*SR), 0.8, 1, 1, 0.2), 0.4)
for tt in np.arange(43.6, 47.4, 0.5):
    seca.add(tt, tambor(80, 38, 1.0, 0.5 + (tt - 43.6) * 0.1), 0.35)
seca.add(45.0, riser(0.9, 300, 2500), 0.5)
seca.add(45.9, estrondo(2.5, 0.7), 0.5)
seca.add(46.0, riser(2.0, 120, 4500), 0.55)
molhada.add(46.6, shepard(1.4, 1.0), 0.18)

# 47.4-54.06: montagem
cortes = [48.0]
for dd in [0.8, 0.7, 0.62, 0.55, 0.5, 0.45, 0.4, 0.34, 0.3]:
    cortes.append(cortes[-1] + dd)
fim_montagem = cortes[-1] + 1.4
for k, tt in enumerate(cortes):
    seca.add(tt, tambor(150, 42, 1.4, 1.0 + k * 0.04), 0.7)
    seca.add(tt, braam(0.9, 'D1', 0.7 + k * 0.03), 0.42)
    seca.add(tt, tique(2.0), 0.4)
molhada.add(47.6, shepard(fim_montagem - 47.6, 1.0), 0.28)
molhada.add(47.6, cluster(fim_montagem - 47.6, hz('D4'), 1.0), 0.28)
seca.add(47.6, riser(fim_montagem - 47.6, 100, 6000), 0.55)
seca.add(cortes[-1], braam(1.4, 'D1', 1.3), 0.8)

# silêncio, logo (55.5), COMING SOON (58.9)
LOGO = 55.5; BREVE = LOGO + 3.4
seca.add(LOGO - 0.45, swoosh_reverso(0.45), 0.5)
seca.add(LOGO, estrondo(8.0, 1.25), 0.95)
seca.add(LOGO, braam(6.0, 'D1', 1.2), 0.75)
molhada.add(LOGO, braam(6.0, 'D2', 0.9), 0.3)
molhada.add(LOGO + 0.4, coro(10.0, ['D3', 'A3', 'D4', 'F4']) * env_adsr(int(10*SR), 3.0, 1, 1, 4.0), 0.35)
seca.add(LOGO + 0.4, drone(10.5, hz('D1'), 180) * env_adsr(int(10.5*SR), 2.0, 1, 1, 4.0), 0.4)
molhada.add(BREVE, sino(hz('D4'), 6.0, 0.6), 0.35)
molhada.add(BREVE, sino(hz('A4'), 6.0, 0.4), 0.18)
seca.add(BREVE, tambor(60, 30, 3.0, 0.7), 0.4)
for n, dt in caixinha[:5]:
    molhada.add(BREVE + 1.8 + dt * 1.25, sino(hz(n) * 0.994, 3.0, 1.0), 0.12, pan=0.2)

corte_i = int((fim_montagem + 0.05) * SR); volta_i = int((LOGO - 0.45) * SR)
irl, irr = reverb_ir(4.0, 3.6)
wl = convolver(molhada.l, irl); wr = convolver(molhada.r, irr)
l = seca.l + molhada.l * 0.55 + wl * 0.9
r = seca.r + molhada.r * 0.55 + wr * 0.9
sl = convolver(seca.l, irl); sr2 = convolver(seca.r, irr)
l += sl * 0.25; r += sr2 * 0.25
cauda = int(0.35 * SR)
for x in (l, r):
    x[corte_i:corte_i + cauda] *= np.linspace(1, 0, cauda) ** 3
    x[corte_i + cauda:volta_i] = 0.0
fim = int(66.0 * SR)
for x in (l, r):
    x[fim:] *= np.linspace(1, 0, len(x) - fim) ** 2
m = np.stack([fft_filtro(l, lo=25), fft_filtro(r, lo=25)])
pico = np.max(np.abs(m))
m = m / pico * 1.6
m = np.tanh(m) / np.tanh(1.6) * 0.93

saida_wav = sys.argv[1]
import wave
pcm = (m.T * 32767).astype(np.int16)
with wave.open(saida_wav, 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
print("ok", saida_wav, pcm.shape[0] / SR)
