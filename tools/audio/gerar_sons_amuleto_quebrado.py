# -*- coding: utf-8 -*-
"""Os sons da cutscene do AMULETO QUEBRADO (comeco do Capitulo 5, na cidade).

    python3 tools/audio/gerar_sons_amuleto_quebrado.py

Grava .ogg em red-valve/assets/sounds/amuleto_quebrado/, com o CREDITOS.txt.

- ESFORCO (esforco_1..6): o Maycow batendo uma mao na outra com o amuleto no
  meio, de raiva — grunhido curto, preso na garganta, nao um grito. Sai dos
  grunhidos do "80 CC0 creature SFX" (o mesmo pacote dos gemidos do Cap. 4,
  no cache da igreja: `gerar_sons_igreja.py` baixa o que faltar), no tom de
  um homem (~120 Hz).
- PANCADA (pancada_1..3): a palma descendo na outra com o amuleto no meio —
  tapa seco, baque grave e o metal tinindo abafado. Sintetizado + o metal do
  pacote de quebra.
- RACHADURA (amuleto_racha): o metal do amuleto cedendo no ultimo golpe — a
  pancada de metal e o vidro quebrando do "75 CC0 breaking / falling / hit
  sfx", mais graves.
- FOGO (fogo_acende): o braco pegando fogo — o "fuf" da chama tomando ar e
  os estalos crescendo. Sintetizado.

Deterministico: cada som tem a propria semente. Precisa de ffmpeg e numpy.
"""

import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.dont_write_bytecode = True
import gerar_sons_igreja as ig  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(AQUI))
SAIDA = os.path.join(RAIZ, "red-valve/assets/sounds/amuleto_quebrado")
SR = ig.SR

ler = ig.ler
tom = ig.tom
por = ig.por
fade = ig.fade
normal = ig.normal
silencio = ig.silencio
passa_baixa = ig.passa_baixa

USADOS = ["80-CC0-creature-SFX_0.zip", "breathing%20tired.wav", "sfx_breaking_and_falling.zip"]


def gravar(nome, x):
    os.makedirs(SAIDA, exist_ok=True)
    antigo = ig.SAIDA
    ig.SAIDA = SAIDA
    try:
        ig.gravar(nome, x)
    finally:
        ig.SAIDA = antigo


def passa_alta(x, corte):
    return x - passa_baixa(x, corte)


def envelope(n, ataque, queda):
    t = np.arange(n) / SR
    e = np.minimum(t / max(ataque, 1e-4), 1.0) * np.exp(-t / max(queda, 1e-4))
    return e.astype(np.float32)


def cortar(x, piso=0.04):
    """Tira o silencio da frente e de tras."""
    a = np.abs(x)
    vivos = np.where(a > piso * a.max())[0]
    if len(vivos) == 0:
        return x
    return x[max(vivos[0] - 200, 0):vivos[-1] + 400]


def reverb(x, segundos, mistura, sorte):
    n = int(segundos * SR)
    cauda = sorte.standard_normal(n).astype(np.float32) * np.exp(-np.arange(n) / (SR * segundos / 5.0))
    cauda = passa_baixa(cauda, 3500)
    m = len(x) + n
    tam = 1 << (m - 1).bit_length()
    molhado = np.fft.irfft(np.fft.rfft(x, tam) * np.fft.rfft(cauda, tam), tam)[:m].astype(np.float32)
    molhado /= (np.max(np.abs(molhado)) or 1.0)
    seco = np.concatenate([x, np.zeros(n, np.float32)])
    return (seco * (1.0 - mistura) + molhado * mistura * np.max(np.abs(x))).astype(np.float32)


# ---------------------------------------------------------------- arquivos
def _folego_puxado(fator=1.0):
    """A puxada curta de ar antes do golpe (do "breathing tired")."""
    x = cortar(normal(ler("breathing%20tired.wav")))
    puxada = x[int(1.15 * SR): int(1.45 * SR)]
    return fade(tom(puxada, 1.12 * fator), 0.004, 0.05)


def _forcar(x, drive=3.0):
    """A garganta apertada: saturacao leve, que deixa o grunhido mais duro e
    mais alto sem estourar."""
    return (np.tanh(x * drive) / np.tanh(drive)).astype(np.float32)


def esforcos():
    """Seis grunhidos de RAIVA, presos na garganta: uma puxada de ar curta
    e o "hnn!" forcado saindo junto com o golpe. Alto o bastante pra ouvir
    por cima da musica (o jogo toca perto de 0 dB)."""
    # o 1 era o grunt_03 (nao convenceu); o 5 e o 6 sao pra nenhuma das seis
    # pancadas repetir voz
    fontes = [("hurt_05", 1.0, 0.0, 0.4), ("grunt_01", 1.02, 0.0, 0.48),
              ("grunt_02", 0.6, 0.0, 0.5), ("hurt_01", 0.72, 0.0, 0.42),
              ("troll_02", 0.64, 0.0, 0.45), ("troll_03", 0.6, 0.0, 0.42)]
    for i, (nome, fator, ini, dur) in enumerate(fontes):
        sorte = np.random.default_rng(5100 + i)
        x = cortar(normal(ler("80-CC0-creature-SFX_0/%s.ogg" % nome)))
        x = tom(x, fator)
        x = x[int(ini * SR): int((ini + dur) * SR)]
        x = _forcar(normal(passa_baixa(x, 4200)), 3.2)
        x = fade(x, 0.004, 0.1)
        y = silencio(0.9)
        por(y, _folego_puxado(1.0 + 0.05 * i), 0.0, 0.35)
        por(y, x, 0.17, 1.0)
        y = reverb(y, 0.4, 0.12, sorte)
        gravar("esforco_%d.ogg" % (i + 1), cortar(y, 0.003))


def _tapa(sorte, dur=0.09):
    """Palma contra palma: estalo de ruido entre 700 Hz e 4 kHz, seco."""
    n = int(dur * SR)
    r = sorte.standard_normal(n).astype(np.float32)
    r = passa_alta(passa_baixa(r, 4000), 700)
    return r * envelope(n, 0.0015, 0.018)


def _baque(dur=0.7, f0=95.0, f1=38.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 14.0)
    fase = 2 * np.pi * np.cumsum(f) / SR
    return (np.sin(fase) * envelope(n, 0.002, 0.16)).astype(np.float32)


def pancadas():
    """A mao descendo na palma com o amuleto no meio: o tapa seco, o baque
    grave da pancada e o metal do amuleto tinindo baixo, abafado entre as
    maos. Sem brilho de magia (soava como menu)."""
    metal = cortar(normal(ler("sfx_breaking_and_falling/bfh1_metal_hit_02.ogg")))
    for i, (grave, tom_metal) in enumerate([(88.0, 0.8), (80.0, 0.74), (95.0, 0.86)]):
        sorte = np.random.default_rng(5200 + i)
        y = silencio(1.2)
        por(y, _tapa(sorte, 0.11), 0.0, 1.0)
        por(y, _baque(0.6, grave, 40.0), 0.0, 0.9)
        por(y, passa_baixa(tom(metal, tom_metal), 2500), 0.004, 0.32)
        y = reverb(y, 0.5, 0.12, sorte)
        gravar("pancada_%d.ogg" % (i + 1), fade(cortar(y, 0.002), 0.0005, 0.25))


def racha():
    sorte = np.random.default_rng(5300)
    metal = cortar(normal(ler("sfx_breaking_and_falling/bfh1_metal_hit_03.ogg")))
    vidro = cortar(normal(ler("sfx_breaking_and_falling/bfh1_glass_breaking_02.ogg")))
    y = silencio(3.0)
    por(y, tom(metal, 0.72), 0.0, 0.9)
    por(y, passa_baixa(tom(vidro, 0.62), 5000), 0.03, 0.55)
    por(y, _baque(0.9, 80.0, 30.0), 0.0, 0.8)
    y = reverb(y, 1.6, 0.32, sorte)
    gravar("amuleto_racha.ogg", fade(cortar(y, 0.002), 0.0005, 0.6))


def fogo_acende():
    """O fogo tomando o braco: um 'fuf' que puxa o ar, estalos crescendo e o
    rugido baixo de uma chama que ja pegou. 4 s."""
    sorte = np.random.default_rng(5400)
    dur = 4.0
    n = int(dur * SR)
    t = np.arange(n) / SR
    # o fuf: ruido grave com o corte subindo depressa
    fuf_n = int(1.1 * SR)
    r = sorte.standard_normal(fuf_n).astype(np.float32)
    partes = []
    for j, corte in enumerate(np.linspace(250, 2600, 12)):
        a, b = j * fuf_n // 12, (j + 1) * fuf_n // 12
        partes.append(passa_baixa(r[a:b], corte))
    fuf = np.concatenate(partes) * envelope(fuf_n, 0.12, 0.45)
    # rugido: ruido grave, crescendo
    rug = passa_baixa(sorte.standard_normal(n).astype(np.float32), 500)
    rug *= np.clip((t - 0.3) / 2.5, 0, 1) * 0.6
    # estalos: cada vez mais
    est = np.zeros(n, np.float32)
    for _k in range(70):
        quando = (sorte.uniform(0, 1) ** 0.6) * (dur - 0.1)
        m = int(sorte.uniform(0.003, 0.012) * SR)
        e = sorte.standard_normal(m).astype(np.float32) * envelope(m, 0.0005, 0.003)
        por(est, passa_alta(e, 1500), quando, sorte.uniform(0.15, 0.6))
    y = silencio(dur + 1.0)
    por(y, fuf, 0.0, 1.0)
    por(y, rug, 0.0, 0.8)
    por(y, est, 0.0, 0.7)
    y = reverb(y, 0.8, 0.15, sorte)
    gravar("fogo_acende.ogg", fade(y, 0.002, 0.8))


def creditos():
    linhas = [
        "Sons da cutscene do amuleto quebrado (comeco do Capitulo 5).",
        "Compostos por tools/audio/gerar_sons_amuleto_quebrado.py.",
        "",
        "Os grunhidos de esforco e a rachadura do amuleto saem de pacotes CC0",
        "(dominio publico) do OpenGameArt:",
        "",
    ]
    for arq in USADOS:
        pag, titulo = ig.PACOTES[arq]
        linhas.append("  \"%s\"  https://opengameart.org/content/%s" % (titulo, pag))
    linhas += ["", "O baque e o fogo sao sintetizados (ruido filtrado e senoide)."]
    with open(os.path.join(SAIDA, "CREDITOS.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(linhas) + "\n")


if __name__ == "__main__":
    ig.baixar()
    esforcos()
    pancadas()
    racha()
    fogo_acende()
    creditos()
