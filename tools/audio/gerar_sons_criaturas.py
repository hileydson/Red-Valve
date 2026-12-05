# -*- coding: utf-8 -*-
"""Os sons das CINCO CRIATURAS (Bizentty, Rukist, Barat, Brutoy, Taran).

    python3 tools/audio/gerar_sons_criaturas.py [nome ...]

Grava .ogg em red-valve/assets/sounds/criaturas/<nome>/, com o CREDITOS.txt.

Nada baixado (Pixabay e BigSoundBank recusam robo): as vozes saem dos sons que
o jogo ja' tem — gritos de zumbi, a voz do Pastor, o monstro da igreja, o
sussurro do culto —, levados pra outro tom e misturados com sintese (estalo
de inseto, zumbido de asa, bolha, rangido de vinha, metal, casco). Cada
criatura tem a garganta que o corpo dela pede:

  BIZENTTY  inseto blindado: estalos de mandibula (o "tique"), chiado de
            barata, guincho metalico com zumbido de asa por baixo.
  RUKIST    demonio de cabeca de tentaculo: rosnado molhado, a risada baixa
            e picada, o grito rasgado; a lamina zunindo.
  BARAT     bola de vinhas com UMA boca: grito gorgolejado (bolhas), gemido
            de quem nao fecha a boca; vinhas rangendo e a terra abrindo.
  BRUTOY    brutamontes de mascara de gas: urro fundo e abafado, respiracao
            chiando pela mascara; serrote, armadura e casco.
  TARAN     o rei-polvo: voz em camadas (grave + coro do culto + reverso),
            reverb de catedral; o abismo borbulhando e a coroa zunindo.

Deterministico (sementes fixas). Precisa de ffmpeg e numpy.
"""

import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
sys.dont_write_bytecode = True
import gerar_sons_igreja as ig  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(AQUI))
SONS = os.path.join(RAIZ, "red-valve/assets/sounds")
SR = ig.SR

tom = ig.tom
por = ig.por
fade = ig.fade
normal = ig.normal
silencio = ig.silencio

FONTES = {
    "grito": "enemies/seco_scream.mp3",
    "sorriso": "enemies/scary_smile.mp3",
    "ataque": "enemies/inimigo_1_voice_attack.mp3",
    "rosnado1": "enemies/growl_1.mp3",
    "rosnado2": "enemies/growl_2.mp3",
    "rosnado3": "enemies/growl_3.mp3",
    "menina": "enemies/zombies/zombie_girl_attack.mp3",
    "zumbi1": "enemies/zombies/zombie_1_attack.mp3",
    "zumbi2": "enemies/zombies/zombie_2_attack.mp3",
    "zumbi_morte": "enemies/zombies/zombie_dead.mp3",
    "cobalt": "enemies/the_cobalt_husker/growl_1.mp3",
    "rugido1": "pastor/pastor_rugido_1.ogg",
    "rugido2": "pastor/pastor_rugido_2.ogg",
    "rugido3": "pastor/pastor_rugido_3.ogg",
    "p_dor1": "pastor/pastor_dor_1.ogg",
    "p_dor2": "pastor/pastor_dor_2.ogg",
    "p_dor3": "pastor/pastor_dor_3.ogg",
    "p_esforco1": "pastor/pastor_esforco_1.ogg",
    "p_esforco3": "pastor/pastor_esforco_3.ogg",
    "p_riso": "pastor/pastor_riso_1.ogg",
    "p_morte": "pastor/pastor_morte.ogg",
    "chao": "pastor/chao_pancada.ogg",
    "machado_carne": "pastor/machado_carne.ogg",
    "machado_vento": "pastor/machado_vento.ogg",
    "m_grito": "igreja/grito_monstro.ogg",
    "m_rugido": "igreja/rugido_monstro.ogg",
    "m_resp": "igreja/respiracao_monstro.ogg",
    "m_dano1": "igreja/dano_monstro_1.ogg",
    "m_dano2": "igreja/dano_monstro_2.ogg",
    "m_morte": "igreja/morte_monstro.ogg",
    "baba": "igreja/baba.ogg",
    "cuspe": "igreja/cuspe.ogg",
    "ossos": "igreja/transformacao_ossos.ogg",
    "pescoco": "igreja/pescoco_torcendo.ogg",
    "sussurro": "igreja/sussurro_culto.ogg",
    "some": "igreja/teleporte_some.ogg",
    "surge": "igreja/teleporte_surge.ogg",
    "gosma": "igreja/gosma_cai.ogg",
    "grade": "capitulo_5/grade_pancada.ogg",
    "erupcao": "capitulo_4/erupcao_fogo.ogg",
}


def ler(qual):
    caminho = os.path.join(SONS, FONTES.get(qual, qual))
    for ext in ("", ".ogg", ".mp3", ".wav"):
        if os.path.exists(caminho + ext):
            return cortar(normal(ig.ler(caminho + ext)))
    raise FileNotFoundError(caminho)


# ---------------------------------------------------------------- dsp (vetorizado)

def _filtro(x, corte, alta):
    n = len(x)
    tam = 1 << max(n - 1, 1).bit_length()
    f = np.fft.rfftfreq(tam, 1.0 / SR)
    k = 1.0 / (1.0 + (f / max(corte, 1.0)) ** 4)
    if alta:
        k = 1.0 - k
    return np.fft.irfft(np.fft.rfft(x, tam) * k, tam)[:n].astype(np.float32)


def lp(x, corte):
    return _filtro(x, corte, False)


def hp(x, corte):
    return _filtro(x, corte, True)


def banda(x, a, b):
    return lp(hp(x, a), b)


def forcar(x, drive=2.5):
    return (np.tanh(x * drive) / np.tanh(drive)).astype(np.float32)


def anel(x, freq, mistura=1.0):
    t = np.arange(len(x)) / SR
    return (x * (1.0 - mistura + mistura * np.sin(2 * np.pi * freq * t))).astype(np.float32)


def tremolo(x, freq, fundo=0.3):
    t = np.arange(len(x)) / SR
    return (x * (fundo + (1.0 - fundo) * (0.5 + 0.5 * np.sin(2 * np.pi * freq * t)))).astype(np.float32)


def envelope(n, ataque, queda):
    t = np.arange(n) / SR
    return (np.minimum(t / max(ataque, 1e-4), 1.0) * np.exp(-t / max(queda, 1e-4))).astype(np.float32)


def cortar(x, piso=0.03):
    a = np.abs(x)
    if len(a) == 0 or a.max() <= 0:
        return x
    vivos = np.where(a > piso * a.max())[0]
    return x[max(vivos[0] - 200, 0):vivos[-1] + 400]


def reverb(x, segundos, mistura, semente, brilho=3500.0):
    sorte = np.random.default_rng(semente)
    n = int(segundos * SR)
    cauda = sorte.standard_normal(n).astype(np.float32) * np.exp(-np.arange(n) / (SR * segundos / 5.0))
    cauda = lp(cauda, brilho)
    m = len(x) + n
    tam = 1 << (m - 1).bit_length()
    molhado = np.fft.irfft(np.fft.rfft(x, tam) * np.fft.rfft(cauda, tam), tam)[:m].astype(np.float32)
    molhado /= (np.max(np.abs(molhado)) or 1.0)
    seco = np.concatenate([x, np.zeros(n, np.float32)])
    return (seco * (1.0 - mistura) + molhado * mistura * np.max(np.abs(x))).astype(np.float32)


def trecho(x, ini, dur=0.0):
    return x[int(ini * SR): int((ini + dur) * SR) if dur else None]


def ruido(seg, semente):
    return np.random.default_rng(semente).standard_normal(int(seg * SR)).astype(np.float32)


def cortar_dur(x, dur):
    return fade(x[:int(dur * SR)], 0.002, min(0.08, dur * 0.3))


def estalos(seg, por_seg, semente, f_a=1500.0, f_b=6000.0, irregular=0.6):
    """Estalos de mandibula / quitina: impulsos curtos em banda, num ritmo
    que acelera e freia."""
    sorte = np.random.default_rng(semente)
    y = silencio(seg)
    t = 0.0
    while t < seg - 0.02:
        clique = banda(sorte.standard_normal(int(0.012 * SR)).astype(np.float32), f_a, f_b)
        clique *= envelope(len(clique), 0.0005, 0.003)
        por(y, clique, t, sorte.uniform(0.4, 1.0))
        t += (1.0 / por_seg) * sorte.uniform(1.0 - irregular, 1.0 + irregular)
    return y


def zumbido(seg, freq, semente, aspero=0.6):
    """Asa batendo: dente-de-serra com o tom tremendo + ruido no ritmo."""
    sorte = np.random.default_rng(semente)
    t = np.arange(int(seg * SR)) / SR
    f = freq * (1.0 + 0.04 * np.sin(2 * np.pi * 7.0 * t) + 0.02 * sorte.standard_normal(len(t)).cumsum() / np.sqrt(len(t)))
    fase = np.cumsum(f) / SR
    serra = (2.0 * (fase % 1.0) - 1.0).astype(np.float32)
    r = banda(sorte.standard_normal(len(t)).astype(np.float32), 300, 3000) * (0.5 + 0.5 * np.sin(2 * np.pi * freq * t))
    return normal(lp(serra, 2500) * (1.0 - aspero) + r * aspero)


def bolhas(seg, semente, densidade=18.0, f0=280.0, f1=900.0):
    """Bolhas subindo num liquido grosso (o gorgolejo do Barat, o abismo)."""
    sorte = np.random.default_rng(semente)
    y = silencio(seg)
    t = 0.0
    while t < seg - 0.08:
        d = sorte.uniform(0.03, 0.09)
        n = int(d * SR)
        tt = np.arange(n) / SR
        f = sorte.uniform(f0, f1) * (1.0 + 2.5 * tt / d)
        b = np.sin(2 * np.pi * np.cumsum(f) / SR) * envelope(n, 0.002, d * 0.35)
        por(y, b.astype(np.float32), t, sorte.uniform(0.3, 1.0))
        t += sorte.exponential(1.0 / densidade)
    return y


def rangido(seg, semente, f=55.0):
    """Madeira/vinha torcendo: atrito em pulsos irregulares (stick-slip)."""
    sorte = np.random.default_rng(semente)
    n = int(seg * SR)
    t = np.arange(n) / SR
    fr = f * (1.0 + 0.5 * np.sin(2 * np.pi * 0.7 * t + sorte.uniform(0, 6)))
    fase = np.cumsum(fr) / SR
    pulsos = (np.mod(fase, 1.0) < 0.08).astype(np.float32)
    pulsos *= 0.5 + 0.5 * sorte.random(n).astype(np.float32)
    corpo = banda(pulsos, 200, 3200)
    return normal(corpo * np.sin(np.pi * np.clip(t / seg, 0, 1)) ** 0.5)


def baque(dur=0.7, f0=95.0, f1=38.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 14.0)
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) * envelope(n, 0.002, 0.16)).astype(np.float32)


def metal(dur, semente, base=420.0, queda=0.5):
    """Placa de metal batida: parciais inarmonicas que decaem."""
    sorte = np.random.default_rng(semente)
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n, np.float32)
    for k, r in enumerate([1.0, 1.47, 2.09, 2.56, 3.18, 4.07]):
        y += (np.sin(2 * np.pi * base * r * sorte.uniform(0.98, 1.02) * t)
              * np.exp(-t / (queda / (1.0 + k * 0.5))) / (1.0 + k * 0.6)).astype(np.float32)
    clique = hp(sorte.standard_normal(int(0.01 * SR)).astype(np.float32), 2000) * envelope(int(0.01 * SR), 0.0002, 0.002)
    por(y, clique, 0.0, 1.5)
    return normal(y)


def vento(dur, semente, a=900.0, b=5500.0):
    """O "fsst" de uma lamina cortando o ar."""
    sorte = np.random.default_rng(semente)
    n = int(dur * SR)
    r = sorte.standard_normal(n).astype(np.float32)
    partes = []
    cortes = np.concatenate([np.linspace(a, b, 8), np.linspace(b, a, 8)])
    for j, c in enumerate(cortes):
        i0, i1 = j * n // len(cortes), (j + 1) * n // len(cortes)
        partes.append(banda(r[i0:i1], 400, c))
    y = np.concatenate(partes)
    t = np.arange(len(y)) / SR
    return normal(y * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.2)


def mix(*partes):
    """Soma sons de tamanhos diferentes (o mais curto acaba antes)."""
    y = silencio(max(len(x) for x in partes) / SR + 0.001)
    for x in partes:
        por(y, x, 0.0, 1.0)
    return y


def reverso(x):
    return x[::-1].copy()


# ---------------------------------------------------------------- saida

SAIDA = ""


def gravar(nome, x):
    os.makedirs(SAIDA, exist_ok=True)
    antigo = ig.SAIDA
    ig.SAIDA = SAIDA
    try:
        ig.gravar(nome, fade(normal(x), 0.002, 0.03))
    finally:
        ig.SAIDA = antigo


def voz(nome, tipo, lista):
    for i, x in enumerate(lista):
        gravar("%s_%s_%d.ogg" % (nome, tipo, i + 1), x)


# ================================================================ BIZENTTY

def bizentty():
    n = "bizentty"
    # ronco: o tique-tique da mandibula, as vezes com um chiado
    voz(n, "ronco", [
        estalos(1.1, 22, 101) + hp(ruido(1.1, 102), 3000) * 0.08 * envelope(int(1.1 * SR), 0.2, 0.5),
        estalos(0.8, 35, 103, 2000, 8000),
        estalos(1.4, 14, 104, 1200, 5000) * tremolo(np.ones(int(1.4 * SR), np.float32), 3.0, 0.2),
    ])
    # ataque: o chiado de barata com a mandibula batendo
    ataques = []
    for i, (f, fator) in enumerate([("menina", 1.6), ("zumbi2", 1.9), ("ataque", 1.7)]):
        v = hp(tom(ler(f), fator), 900)
        chiado = banda(ruido(len(v) / SR, 110 + i), 3000, 9000) * np.abs(v).mean() * 3.0
        y = forcar(normal(v) * 0.6 + normal(chiado) * 0.5 + estalos(len(v) / SR, 30, 120 + i) * 0.5, 2.0)
        ataques.append(reverb(cortar_dur(y, 0.7), 0.5, 0.15, 130 + i))
    voz(n, "ataque", ataques)
    # grito: guincho metalico com a asa zumbindo por baixo
    gritos = []
    for i, (f, fator) in enumerate([("grito", 1.5), ("menina", 1.35)]):
        v = trecho(ler(f), 0.0, 1.6)
        v = anel(hp(tom(v, fator), 600), 85.0, 0.55)
        y = normal(v) + zumbido(len(v) / SR, 180.0, 140 + i) * 0.35
        gritos.append(reverb(forcar(normal(y), 1.8), 1.0, 0.25, 150 + i))
    voz(n, "grito", gritos)
    voz(n, "dor", [reverb(anel(hp(tom(trecho(ler(f), 0.0, 0.5), fator), 800), 70.0, 0.5), 0.5, 0.2, 160 + i)
                   for i, (f, fator) in enumerate([("m_dano1", 1.8), ("m_dano2", 1.9), ("zumbi1", 2.0)])])
    # morte: o guincho que cai e os estalos ficando lentos
    a = anel(hp(tom(trecho(ler("grito"), 0.0, 2.5), 1.3), 500), 60.0, 0.5)
    a = a * np.linspace(1.0, 0.1, len(a)).astype(np.float32)
    y = silencio(4.0)
    por(y, a, 0.0, 1.0)
    e = estalos(2.6, 18, 170)
    e *= np.linspace(1.0, 0.0, len(e)).astype(np.float32) ** 0.5
    por(y, e, 1.2, 0.7)
    gravar("%s_morte_1.ogg" % n, reverb(y, 1.4, 0.3, 171))
    # efeitos
    gravar("tique.ogg", estalos(0.35, 40, 180, 2500, 9000))
    pinca = silencio(0.5)
    por(pinca, metal(0.4, 181, 1300.0, 0.08), 0.0, 0.6)
    por(pinca, estalos(0.08, 120, 182, 3000, 10000), 0.0, 0.8)
    gravar("pinca.ogg", pinca)
    gravar("carapaca.ogg", reverb(mix(metal(0.6, 183, 620.0, 0.18), baque(0.4, 160, 70) * 0.6), 0.5, 0.2, 184))
    rol = silencio(1.8)
    roda = lp(ruido(1.8, 185), 300) * (0.7 + 0.3 * np.sin(2 * np.pi * 9.0 * np.arange(int(1.8 * SR)) / SR))
    por(rol, normal(roda).astype(np.float32), 0.0, 0.9)
    por(rol, estalos(1.8, 25, 186, 500, 2500), 0.0, 0.5)
    gravar("rolar.ogg", fade(rol, 0.05, 0.3))
    # a gaiola carregando: zumbido subindo + brilho eletrico
    t = np.arange(int(1.0 * SR)) / SR
    sobe = np.sin(2 * np.pi * np.cumsum(220 + 900 * t ** 2) / SR).astype(np.float32) * t
    gravar("larva.ogg", reverb(normal(sobe) * 0.6 + banda(ruido(1.0, 187), 2000, 8000) * 0.25 * t, 0.8, 0.3, 188))
    # o zumbido das asas (em laco)
    z = zumbido(2.0, 160.0, 189, 0.5)
    m = int(0.25 * SR)
    z[:m] = z[:m] * np.linspace(0, 1, m) + z[-m:] * np.linspace(1, 0, m)
    gravar("zumbido_asas.ogg", z[:-m])


# ================================================================ RUKIST

def molhado(x, semente):
    """Os tentaculos do rosto na boca: a baba por cima da voz."""
    b = trecho(ler("baba"), 0.0, len(x) / SR)
    y = normal(x)
    por(y, normal(b) * 0.35, 0.0, 1.0)
    return y


def rukist():
    n = "rukist"
    voz(n, "ronco", [reverb(molhado(lp(tom(ler(f), fator), 2500), 200 + i), 0.8, 0.2, 210 + i)
                     for i, (f, fator) in enumerate([("rosnado1", 0.8), ("rosnado3", 0.75), ("cobalt", 0.9)])])
    voz(n, "ataque", [reverb(forcar(molhado(tom(trecho(ler(f), 0.0, 0.9), fator), 220 + i), 2.2), 0.5, 0.15, 230 + i)
                      for i, (f, fator) in enumerate([("p_esforco1", 0.85), ("p_esforco3", 0.8), ("zumbi1", 0.75)])])
    gritos = []
    for i, (f, fator) in enumerate([("grito", 0.82), ("rugido2", 0.9), ("m_grito", 0.85)]):
        v = forcar(tom(trecho(ler(f), 0.0, 2.2), fator), 2.4)
        r = trecho(tom(ler("rugido1"), 0.7), 0.0, len(v) / SR)
        y = normal(v)
        por(y, normal(r) * 0.4, 0.0, 1.0)
        gritos.append(reverb(y, 1.4, 0.25, 240 + i))
    voz(n, "grito", gritos)
    voz(n, "dor", [reverb(tom(trecho(ler(f), 0.0, 0.7), fator), 0.6, 0.18, 250 + i)
                   for i, (f, fator) in enumerate([("p_dor1", 0.85), ("p_dor2", 0.8), ("m_dano2", 0.9)])])
    # a risada: baixa, picada, com a baba
    r1 = tremolo(tom(ler("sorriso"), 0.72), 6.0, 0.25)
    r2 = tremolo(tom(ler("p_riso"), 0.8), 7.5, 0.2)
    voz(n, "riso", [reverb(molhado(r1, 261), 1.2, 0.3, 262), reverb(molhado(r2, 263), 1.2, 0.3, 264)])
    a = tom(trecho(ler("grito"), 0.0, 2.6), 0.78)
    a = a * np.linspace(1.0, 0.2, len(a)).astype(np.float32)
    y = silencio(5.0)
    por(y, a, 0.0, 1.0)
    por(y, tom(ler("m_morte"), 0.85), 1.6, 0.6)
    por(y, normal(trecho(ler("baba"), 0.0, 2.0)), 2.6, 0.4)
    gravar("%s_morte_1.ogg" % n, reverb(y, 1.8, 0.3, 270))
    # a lamina: zunindo (carrega) e cortando o chao (solta)
    t = np.arange(int(0.8 * SR)) / SR
    zun = np.sin(2 * np.pi * np.cumsum(140 + 260 * t) / SR).astype(np.float32) * t
    gravar("lamina_carrega.ogg", reverb(normal(zun) * 0.5 + metal(0.8, 280, 950.0, 0.6) * 0.4 * t, 0.7, 0.25, 281))
    solta = silencio(1.2)
    por(solta, vento(0.35, 282, 600, 4500), 0.0, 0.9)
    por(solta, tom(ler("machado_carne"), 0.8), 0.05, 0.7)
    por(solta, baque(0.5, 110, 45), 0.05, 0.6)
    gravar("lamina_solta.ogg", reverb(solta, 0.8, 0.2, 283))
    # o passo de sangue: o some/surge da igreja, mais grosso e molhado
    p = silencio(1.4)
    por(p, tom(ler("some"), 0.85), 0.0, 0.8)
    por(p, normal(trecho(ler("gosma"), 0.0, 1.0)), 0.1, 0.5)
    por(p, reverso(lp(ruido(0.6, 284), 900)) * envelope(int(0.6 * SR), 0.4, 0.2), 0.0, 0.4)
    gravar("passo_sangue.ogg", reverb(p, 1.0, 0.3, 285))
    # asas: couro batendo
    asas = silencio(1.0)
    for k in range(3):
        bt = lp(ruido(0.18, 286 + k), 1400) * envelope(int(0.18 * SR), 0.01, 0.05)
        por(asas, bt, k * 0.22, 1.0 - k * 0.2)
    gravar("asas.ogg", reverb(asas, 0.6, 0.2, 289))


# ================================================================ BARAT

def gorgolejo(x, semente, quanto=0.5):
    y = normal(x)
    b = bolhas(len(y) / SR, semente, 22.0, 180.0, 700.0)
    por(y, normal(b) * quanto, 0.0, 1.0)
    return y


def barat():
    n = "barat"
    voz(n, "ronco", [reverb(gorgolejo(lp(tom(ler(f), fator), 2200), 300 + i, 0.6), 1.0, 0.25, 310 + i)
                     for i, (f, fator) in enumerate([("m_resp", 0.8), ("rosnado2", 0.7), ("zumbi_morte", 0.75)])])
    voz(n, "ataque", [reverb(forcar(gorgolejo(tom(trecho(ler(f), 0.0, 0.9), fator), 320 + i, 0.4), 2.0), 0.6, 0.2, 330 + i)
                      for i, (f, fator) in enumerate([("zumbi2", 0.8), ("m_dano1", 0.75), ("ataque", 0.8)])])
    # o grito de quem nao fecha a boca: aberto, gorgolejando, com vinha rangendo
    gritos = []
    for i, (f, fator) in enumerate([("m_grito", 0.9), ("grito", 0.95), ("rugido3", 1.0)]):
        v = trecho(ler(f), 0.0, 2.2)
        v = gorgolejo(tom(v, fator), 340 + i, 0.45)
        por(v, rangido(len(v) / SR, 345 + i) * 0.3, 0.0, 1.0)
        gritos.append(reverb(v, 1.6, 0.3, 350 + i))
    voz(n, "grito", gritos)
    voz(n, "dor", [reverb(gorgolejo(tom(trecho(ler(f), 0.0, 0.7), fator), 360 + i, 0.4), 0.6, 0.2, 365 + i)
                   for i, (f, fator) in enumerate([("m_dano2", 0.85), ("p_dor3", 1.0), ("zumbi1", 0.85)])])
    a = gorgolejo(tom(trecho(ler("m_morte"), 0.0, 3.0), 0.85), 370, 0.6)
    y = silencio(5.0)
    por(y, a, 0.0, 1.0)
    por(y, rangido(2.5, 371, 35.0), 1.0, 0.6)
    por(y, tom(ler("ossos"), 0.8), 1.8, 0.5)
    gravar("%s_morte_1.ogg" % n, reverb(y, 1.8, 0.3, 372))
    # efeitos
    vin = silencio(1.4)
    por(vin, rangido(1.2, 380, 70.0), 0.0, 0.8)
    por(vin, vento(0.5, 381, 500, 2500), 0.3, 0.4)
    gravar("vinhas.ogg", reverb(vin, 0.8, 0.2, 382))
    c = silencio(1.2)
    por(c, tom(ler("chao"), 1.05), 0.0, 0.9)
    por(c, metal(0.6, 383, 520.0, 0.2), 0.0, 0.5)
    gravar("cutelo_chao.ogg", reverb(c, 0.8, 0.2, 384))
    terra = silencio(1.6)
    por(terra, lp(ruido(1.5, 385), 500) * envelope(int(1.5 * SR), 0.3, 0.5), 0.0, 1.0)
    por(terra, baque(0.8, 70, 30), 0.2, 0.6)
    por(terra, rangido(1.0, 386, 40.0), 0.3, 0.4)
    gravar("terra.ogg", reverb(terra, 1.0, 0.25, 387))
    esp = silencio(1.2)
    for k in range(5):
        por(esp, hp(ruido(0.12, 388 + k), 1500) * envelope(int(0.12 * SR), 0.002, 0.03), k * 0.08, 0.8)
        por(esp, baque(0.2, 140, 60), k * 0.08, 0.4)
    por(esp, tom(ler("ossos"), 1.2), 0.0, 0.5)
    gravar("espinhos.ogg", reverb(esp, 0.8, 0.2, 395))
    gravar("cuspe.ogg", reverb(tom(ler("cuspe"), 0.8), 0.5, 0.2, 396))


# ================================================================ BRUTOY

def mascara(x, semente):
    """A voz atras da mascara de gas: abafada, com o chiado do filtro."""
    y = lp(x, 1600)
    chiado = banda(ruido(len(y) / SR, semente), 2500, 7000)
    env = np.convolve(np.abs(y), np.ones(800) / 800, mode="same")
    return normal(normal(y) + normal(chiado * env) * 0.35)


def brutoy():
    n = "brutoy"
    voz(n, "ronco", [reverb(mascara(tom(ler(f), fator), 400 + i), 1.0, 0.25, 410 + i)
                     for i, (f, fator) in enumerate([("m_resp", 0.6), ("rosnado1", 0.55), ("cobalt", 0.6)])])
    voz(n, "ataque", [reverb(forcar(mascara(tom(trecho(ler(f), 0.0, 1.0), fator), 420 + i), 2.0), 0.7, 0.2, 430 + i)
                      for i, (f, fator) in enumerate([("p_esforco1", 0.62), ("p_esforco3", 0.6), ("rugido1", 0.7)])])
    voz(n, "grito", [reverb(forcar(mascara(tom(trecho(ler(f), 0.0, 2.6), fator), 440 + i), 2.6), 1.8, 0.3, 450 + i)
                     for i, (f, fator) in enumerate([("rugido2", 0.62), ("rugido3", 0.6), ("m_rugido", 0.65)])])
    voz(n, "dor", [reverb(mascara(tom(trecho(ler(f), 0.0, 0.8), fator), 460 + i), 0.7, 0.2, 465 + i)
                   for i, (f, fator) in enumerate([("p_dor1", 0.65), ("p_dor4" if False else "p_dor2", 0.62), ("m_dano1", 0.6)])])
    a = mascara(tom(ler("p_morte"), 0.62), 470)
    y = silencio(6.0)
    por(y, a, 0.0, 1.0)
    por(y, metal(1.2, 471, 300.0, 0.5), 2.4, 0.5)
    por(y, baque(1.0, 70, 30), 2.4, 0.8)
    gravar("%s_morte_1.ogg" % n, reverb(y, 2.0, 0.3, 472))
    # efeitos
    gravar("casco.ogg", reverb(mix(baque(0.35, 130, 55), hp(ruido(0.05, 480), 1500) * envelope(int(0.05 * SR), 0.0005, 0.01) * 0.6),
                              0.4, 0.15, 481))
    # o serrote: dentes rasgando, vai e volta
    t = np.arange(int(0.6 * SR)) / SR
    dentes = np.sign(np.sin(2 * np.pi * np.cumsum(90 + 140 * np.sin(np.pi * t / 0.6)) / SR)).astype(np.float32)
    s = banda(dentes, 600, 5000) * np.sin(np.pi * t / 0.6) + banda(ruido(0.6, 482), 1500, 6000) * 0.4 * np.sin(np.pi * t / 0.6)
    gravar("serra.ogg", reverb(normal(s), 0.5, 0.15, 483))
    c = silencio(1.6)
    por(c, tom(ler("chao"), 0.8), 0.0, 1.0)
    por(c, metal(1.0, 484, 380.0, 0.5), 0.0, 0.6)
    por(c, baque(1.0, 80, 30), 0.0, 0.8)
    gravar("serra_chao.ogg", reverb(c, 1.2, 0.25, 485))
    gravar("armadura.ogg", reverb(mix(metal(0.8, 486, 260.0, 0.3), tom(ler("grade"), 1.1) * 0.5), 0.6, 0.2, 487))
    o = silencio(1.4)
    por(o, tom(ler("ossos"), 0.9), 0.0, 0.8)
    por(o, normal(tom(ler("machado_carne"), 0.9)), 0.3, 0.5)
    gravar("ossos_arranca.ogg", reverb(o, 0.8, 0.2, 488))


# ================================================================ TARAN

def abissal(x, semente, fator=0.6):
    """A voz do rei: o som bem grave, mais uma oitava acima e o reverso do
    coro do culto por baixo — tres gargantas falando juntas."""
    g = tom(x, fator)
    a = tom(x, fator * 2.0)
    coro = trecho(ler("sussurro"), 0.0, len(g) / SR)
    y = normal(forcar(g, 1.6))
    por(y, normal(a) * 0.25, 0.0, 1.0)
    por(y, normal(reverso(coro)) * 0.3, 0.0, 1.0)
    return y


def taran():
    n = "taran"
    voz(n, "ronco", [reverb(abissal(lp(ler(f), 2500), 500 + i, fator), 2.2, 0.35, 510 + i)
                     for i, (f, fator) in enumerate([("m_resp", 0.55), ("rosnado2", 0.5), ("rugido1", 0.55)])])
    voz(n, "ataque", [reverb(abissal(trecho(ler(f), 0.0, 1.0), 520 + i, fator), 1.6, 0.3, 530 + i)
                      for i, (f, fator) in enumerate([("p_esforco1", 0.6), ("rugido3", 0.65), ("m_dano1", 0.55)])])
    gritos = []
    for i, (f, fator) in enumerate([("m_rugido", 0.6), ("rugido2", 0.55), ("grito", 0.6)]):
        v = abissal(trecho(ler(f), 0.0, 2.6), 540 + i, fator)
        v = anel(v, 30.0, 0.3)
        gritos.append(reverb(v, 3.2, 0.45, 550 + i))
    voz(n, "grito", gritos)
    voz(n, "dor", [reverb(abissal(trecho(ler(f), 0.0, 0.8), 560 + i, fator), 1.4, 0.3, 565 + i)
                   for i, (f, fator) in enumerate([("p_dor1", 0.6), ("p_dor3", 0.6), ("m_dano2", 0.55)])])
    a = abissal(ler("m_morte"), 570, 0.55)
    y = silencio(8.0)
    por(y, a, 0.0, 1.0)
    por(y, bolhas(4.0, 571, 14.0, 90.0, 300.0), 2.0, 0.6)
    gravar("%s_morte_1.ogg" % n, reverb(y, 3.5, 0.45, 572))
    # o abismo: grave borbulhando com o coro ao contrario (serve de laco)
    ab = silencio(2.5)
    por(ab, bolhas(2.5, 580, 16.0, 70.0, 260.0), 0.0, 0.8)
    por(ab, normal(lp(ruido(2.5, 581), 160)), 0.0, 0.6)
    por(ab, normal(reverso(trecho(ler("sussurro"), 1.0, 2.5))), 0.0, 0.35)
    gravar("abismo.ogg", reverb(ab, 1.8, 0.35, 582))
    # a coroa: o metal cantando (zumbido de taca) e subindo
    t = np.arange(int(2.0 * SR)) / SR
    canto = sum(np.sin(2 * np.pi * f * t * (1.0 + 0.002 * np.sin(2 * np.pi * 5 * t))) / (k + 1)
                for k, f in enumerate([523.0, 784.0, 1046.0, 1568.0])).astype(np.float32)
    canto *= np.minimum(t / 0.6, 1.0) * np.exp(-np.maximum(t - 1.2, 0) * 3.0)
    gravar("coroa.ogg", reverb(normal(canto) * 0.7 + metal(2.0, 583, 523.0, 1.2) * 0.3, 2.0, 0.4, 584))
    asas = silencio(1.4)
    for k in range(2):
        bt = lp(ruido(0.35, 585 + k), 700) * envelope(int(0.35 * SR), 0.03, 0.1)
        por(asas, bt, k * 0.45, 1.0)
    gravar("asas.ogg", reverb(asas, 1.0, 0.3, 587))
    vq = silencio(1.6)
    por(vq, metal(1.2, 588, 880.0, 0.4), 0.0, 0.6)
    por(vq, hp(ruido(0.6, 589), 3000) * envelope(int(0.6 * SR), 0.001, 0.15), 0.0, 0.7)
    por(vq, tom(ler("surge"), 0.8), 0.0, 0.5)
    gravar("veu_quebra.ogg", reverb(vq, 1.4, 0.35, 590))


def creditos(nome):
    linhas = [
        "Sons da criatura %s." % nome,
        "Compostos por tools/audio/gerar_sons_criaturas.py a partir de sons que o jogo",
        "ja tinha (nada baixado), mais sintese (estalos, zumbido, bolhas, rangido,",
        "metal, baques e vento):",
        "",
    ]
    for f in sorted(set(FONTES.values())):
        linhas.append("  assets/sounds/" + f)
    linhas += ["", "Ver os CREDITOS.txt das pastas de origem (igreja, pastor, enemies)."]
    with open(os.path.join(SAIDA, "CREDITOS.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(linhas) + "\n")


TODAS = {"bizentty": bizentty, "rukist": rukist, "barat": barat, "brutoy": brutoy, "taran": taran}

if __name__ == "__main__":
    for nome in (sys.argv[1:] or list(TODAS)):
        SAIDA = os.path.join(SONS, "criaturas", nome)
        print("==", nome)
        TODAS[nome]()
        creditos(nome)
