"""MONTAGEM DO TRAILER DE GAMEPLAY (Red Valve) — roda fora do Godot.

Entrada: a gravação do Movie Maker feita por tools/trailers/gravar_gameplay.gd
(bruto.avi + o log com as linhas "CLIP nome quadro_ini quadro_fim").
Saída: um .ogv (Theora + Vorbis, 1080p) FORA do projeto — ~/Downloads. O vídeo
compilado não faz parte do jogo nem do git (pedido de 2026-12-12).

O que ele faz:
  - em cada tomada acha o quadro do IMPACTO (pico de mudança de imagem: clarão
    do tiro, sangue, corte da cogblade) e corta uma janela curta em volta;
  - monta os cortes no ritmo da faixa (Heavy Boss Battle 1, 200 BPM = 9 quadros
    por batida a 30 fps), com punch-zoom, clarão, tremor, borrão de chicote e
    glitch nas trocas, cartelas de texto e a cartela final gravada no jogo;
  - grade de cor leve, vinheta e grão por cima de tudo;
  - mixa a trilha (abertura sintetizada + a faixa do jogo + golpes) com o som
    das próprias tomadas.

Uso (na pasta red-valve), com um ou mais lotes de gravação:
    python3 tools/trailers/editor/montar_gameplay.py <saida.ogv> <bruto1.avi> <log1.txt> [<bruto2.avi> <log2.txt> ...]
"""
import os, re, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W, H, FPS = 1920, 1080, 30
SR = 44100
BATIDA = 9                      # 200 BPM a 30 fps
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..', '..'))   # red-valve/
FONTE = os.path.join(RAIZ, 'assets/fonts/Oswald.ttf')
METAL = os.path.join(RAIZ, 'assets/sounds/musicas/inferno_metal_rapido.ogg')
rng = np.random.default_rng(11)


# =============================================================================
# leitura da gravação
# =============================================================================

def ler_clips(log, avi, clips):
    for linha in open(log, encoding='utf-8', errors='ignore'):
        m = re.match(r'^CLIP (\S+) (\d+) (\d+)', linha.strip())
        if m:
            clips[m.group(1)] = (avi, int(m.group(2)), int(m.group(3)))
    return clips


def quadros(avi, ini, n, desloc):
    """n quadros a partir do quadro `ini` (contagem do Godot) do vídeo bruto."""
    t = max(ini + desloc, 0) / FPS
    cmd = ['ffmpeg', '-v', 'error', '-ss', '%.4f' % t, '-i', avi, '-frames:v', str(n),
           '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '%dx%d' % (W, H), '-']
    dados = subprocess.run(cmd, capture_output=True, check=True).stdout
    q = np.frombuffer(dados, np.uint8)
    total = len(q) // (W * H * 3)
    return q[:total * W * H * 3].reshape(total, H, W, 3)


def audio_bruto(avi):
    tmp = avi + '.wav'
    if not os.path.exists(tmp):
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', avi, '-ac', '2', '-ar', str(SR), tmp], check=True)
    w = wave.open(tmp)
    a = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, 2).astype(np.float32) / 32767
    return a


def pico_de_impacto(avi, ini, fim, desloc):
    """Quadro (relativo ao começo da tomada) com a maior mudança de imagem."""
    n = max(fim - ini, 2)
    pequenos = []
    q = quadros(avi, ini, n, desloc)
    for f in q:
        pequenos.append(np.asarray(Image.fromarray(f).resize((96, 54)), dtype=np.float32))
    if len(pequenos) < 3:
        return 0
    dif = [0.0] + [float(np.mean(np.abs(pequenos[i] - pequenos[i - 1]))) for i in range(1, len(pequenos))]
    # ignora os primeiros quadros (zoom entrando) e os últimos (o zoom saindo
    # no fim da tomada é uma troca de câmera, não um impacto)
    for i in range(min(3, len(dif))):
        dif[i] = 0.0
    for i in range(max(len(dif) - 8, 0), len(dif)):
        dif[i] = 0.0
    return int(np.argmax(dif))


# =============================================================================
# efeitos de imagem
# =============================================================================

def escalar(f, s, cx=0.5, cy=0.5):
    if abs(s - 1.0) < 0.002:
        return f
    im = Image.fromarray(f)
    nw, nh = int(W * s), int(H * s)
    im = im.resize((nw, nh), Image.BILINEAR)
    x0 = int((nw - W) * cx); y0 = int((nh - H) * cy)
    return np.asarray(im.crop((x0, y0, x0 + W, y0 + H)))


def deslocar(f, dx, dy):
    return np.roll(np.roll(f, int(dy), axis=0), int(dx), axis=1)


def chicote(f, forca, horizontal=True):
    """borrão de movimento direcional (whip pan)"""
    if forca <= 0.01:
        return f
    acc = f.astype(np.float32)
    passos = 6
    for k in range(1, passos):
        d = int(forca * 70 * k / passos)
        acc += np.roll(f, d, axis=1 if horizontal else 0)
    return (acc / passos).astype(np.uint8)


def glitch(f, forca):
    if forca <= 0.01:
        return f
    g = f.copy()
    d = int(14 * forca)
    g[..., 0] = np.roll(f[..., 0], d, axis=1)
    g[..., 2] = np.roll(f[..., 2], -d, axis=1)
    for _ in range(int(8 * forca)):
        y = rng.integers(0, H - 40); h = rng.integers(6, 40)
        g[y:y + h] = np.roll(g[y:y + h], int(rng.integers(-120, 120) * forca), axis=1)
    return g


def clarao(f, forca, cor=(255, 255, 255)):
    if forca <= 0.01:
        return f
    c = np.array(cor, np.float32)
    return (f.astype(np.float32) * (1 - forca) + c * forca).clip(0, 255).astype(np.uint8)


_vinheta = None
def grade(f):
    """contraste, sombra fria / luz quente, vinheta e grão leves"""
    global _vinheta
    if _vinheta is None:
        yy, xx = np.mgrid[0:H, 0:W]
        d = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2)
        _vinheta = (1.0 - np.clip((d - 0.55) / 0.9, 0, 1) ** 1.6 * 0.55)[..., None].astype(np.float32)
    x = f.astype(np.float32) / 255.0
    # a gravação noturna sai escura: levanta os meios-tons antes do contraste
    x = np.power(x, 0.8)
    x = np.clip((x - 0.5) * 1.12 + 0.5, 0, 1)
    lum = x.mean(axis=2, keepdims=True)
    x = x + (1 - lum) * np.array([-0.012, 0.0, 0.02]) + lum * np.array([0.025, 0.005, -0.02])
    x = x * _vinheta
    x = x + (rng.standard_normal((H // 2, W // 2, 1)).repeat(2, 0).repeat(2, 1) * 0.018)
    return (np.clip(x, 0, 1) * 255).astype(np.uint8)


def cartela(texto, n, tamanho=96, espaco=22, cor=(240, 232, 226)):
    """cartela preta com texto espaçado, entrando com glitch e saindo em clarão"""
    fonte = ImageFont.truetype(FONTE, tamanho)
    base = Image.new('RGB', (W, H), (0, 0, 0))
    dr = ImageDraw.Draw(base)
    larg = sum(dr.textlength(c, font=fonte) + espaco for c in texto) - espaco
    x = (W - larg) / 2; y = H / 2 - tamanho * 0.62
    for c in texto:
        dr.text((x, y), c, font=fonte, fill=cor)
        x += dr.textlength(c, font=fonte) + espaco
    arr = np.asarray(base)
    out = []
    for i in range(n):
        k = i / max(n - 1, 1)
        s = 1.0 + 0.05 * k
        f = escalar(arr, s)
        if i < 4:
            f = glitch(f, 1.0 - i / 4)
        if i >= n - 3:
            f = (f.astype(np.float32) * (1 - (i - (n - 3)) / 3)).astype(np.uint8)
        out.append(f)
    return out


# =============================================================================
# trilha
# =============================================================================

def trilha(duracao, entra_metal, cartelas, cortes, silencio, logo):
    """abertura sintetizada + metal entrando no primeiro impacto + braams nas
    cartelas + silêncio + estrondo do logo (instrumentos do trailer 1)."""
    fonte = open(os.path.join(AQUI, 'instrumentos.py')).read()
    amb = {'__name__': 'instrumentos'}
    fonte = fonte.replace('DUR = 85.0', 'DUR = %.2f' % (duracao + 1.0))
    exec(fonte, amb)
    P = amb['Pista']; seca = P(); molhada = P()
    hz = amb['hz']; drone = amb['drone']; env = amb['env_adsr']; coracao = amb['coracao']
    riser = amb['riser']; braam = amb['braam']; estrondo = amb['estrondo']; tambor = amb['tambor']
    swoosh = amb['swoosh_reverso']; coro = amb['coro']; sino = amb['sino']; tique = amb['tique']
    N = len(seca.l)
    # abertura
    molhada.add(0.0, drone(entra_metal + 0.3, hz('E2'), 420) * env(int((entra_metal + 0.3) * SR), 1.0, 1, 1, 0.2), 0.3)
    seca.add(0.0, drone(entra_metal + 0.3, hz('E1'), 170) * env(int((entra_metal + 0.3) * SR), 1.2, 1, 1, 0.1), 0.34)
    t = 0.6; passo = 0.8
    while t < entra_metal - 0.2:
        seca.add(t, coracao(0.6), 0.55); t += passo; passo = max(0.38, passo * 0.86)
    seca.add(max(entra_metal - 1.8, 0), riser(min(1.8, entra_metal), 140, 5200), 0.6)
    # metal
    tmp = os.path.join(AQUI, '_metal.wav')
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', METAL, '-ac', '2', '-ar', str(SR), tmp], check=True)
    w = wave.open(tmp); mx = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, 2).astype(float).T / 32767
    os.remove(tmp)
    n = int((silencio - entra_metal) * SR)
    metal = mx[:, :n].copy()
    ganho = np.ones(metal.shape[1])
    for a, b in cartelas:
        i0, i1 = int((a - entra_metal) * SR), int((b - entra_metal) * SR); r = int(0.08 * SR)
        ganho[max(i0, 0):i1] = 0.22
        if i0 - r > 0: ganho[i0 - r:i0] = np.linspace(1, 0.22, r)
        if i1 + r < len(ganho): ganho[i1:i1 + r] = np.linspace(0.22, 1, r)
    metal *= ganho
    metal[:, -int(0.02 * SR):] *= np.linspace(1, 0, int(0.02 * SR))
    seca.add(entra_metal, metal, 0.9)
    seca.add(entra_metal, estrondo(3.0, 1.0), 0.6)
    seca.add(entra_metal, braam(2.2, 'E1', 1.0), 0.45)
    for a, b in cartelas:
        seca.add(a, braam(2.0, 'E1', 1.2), 0.8)
        seca.add(a, estrondo(2.6, 0.9), 0.5)
        molhada.add(a, coro(1.8, ['E3', 'B3', 'E4']) * env(int(1.8 * SR), 0.1, 1, 1, 0.4), 0.3)
        seca.add(b - 0.4, swoosh(0.4), 0.5)
    for tc in cortes:
        seca.add(tc, tique(1.4), 0.18)
    # final
    seca.add(logo - 0.45, swoosh(0.45), 0.5)
    seca.add(logo, estrondo(8.0, 1.25), 0.95)
    seca.add(logo, braam(6.0, 'E1', 1.2), 0.75)
    molhada.add(logo + 0.4, coro(9.0, ['E3', 'B3', 'E4', 'G4']) * env(int(9 * SR), 2.5, 1, 1, 3.5), 0.33)
    seca.add(logo + 0.4, drone(9.5, hz('E1'), 180) * env(int(9.5 * SR), 2.0, 1, 1, 3.5), 0.38)
    molhada.add(logo + 3.4, sino(hz('E4'), 6.0, 0.6), 0.35)
    seca.add(logo + 3.4, tambor(60, 30, 3.0, 0.7), 0.4)
    irl, irr = amb['reverb_ir'](3.0, 2.6)
    conv = amb['convolver']
    l = seca.l + molhada.l * 0.55 + conv(molhada.l, irl) * 0.9
    r = seca.r + molhada.r * 0.55 + conv(molhada.r, irr) * 0.9
    ci = int(silencio * SR); vi = int((logo - 0.45) * SR); cauda = int(0.2 * SR)
    for x in (l, r):
        x[ci:ci + cauda] *= np.linspace(1, 0, cauda) ** 3
        x[ci + cauda:vi] = 0.0
    return np.stack([l, r])[:, :int(duracao * SR)]


# =============================================================================
# montagem
# =============================================================================

def main():
    saida = sys.argv[1]
    clips = {}
    audios = {}
    for k in range(2, len(sys.argv) - 1, 2):
        ler_clips(sys.argv[k + 1], sys.argv[k], clips)
    print('tomadas:', len(clips))
    # o Movie Maker grava a partir do primeiro quadro desenhado: o quadro N do
    # Godot é o quadro N-1 do vídeo (DESLOC ajustável por variável de ambiente)
    desloc = int(os.environ.get('DESLOC', '-1'))

    # (tomada, duração em batidas, efeito de entrada, antes_do_pico em quadros)
    # 5º campo (opcional): começar N segundos depois do início da tomada.
    # 2026-12-11: lekrosos perdendo peças (o último em câmera lenta), cogblade
    # acertando, seis finalizações diferentes em seis cantos, a Dona Nice de
    # longe e, no fim, a cena do fogo da arena 2 sumindo devagar.
    edl = [
        ('rua_andando', 8, 'abre', None),
        # a rua: três lekrosos, cada um perdendo uma peça
        ('c_lek_0', 3, 'punch', 4), ('c_lek_2', 3, 'chicote', 3),
        ('c_lek_3', 10, 'punch', None, 0.3),
        # o hospital
        ('b_hospital_0', 2, 'glitch', 4), ('b_hospital_1', 2, 'punch', 4), ('b_hospital_2', 3, 'punch', 4),
        ('b_hospital_3', 3, 'chicote', 4),
        ('#SURVIVE THE NIGHT', 4, 'cartela', None),
        ('bizentty_0', 2, 'glitch', 3), ('bizentty_1', 2, 'punch', 3), ('bizentty_2', 2, 'punch', 3),
        ('bizentty_ataque', 3, 'chicote', 8),
        ('#CROSS OVER', 4, 'cartela', None),
        ('c_chegada_portal', 5, 'glitch', None, 0.45),
        ('c_cogblade_0', 2, 'punch', 3), ('b_inferno1_0', 2, 'punch', 4), ('c_cogblade_1', 2, 'chicote', 3),
        ('b_inferno1_1', 2, 'punch', 4), ('c_cogblade_2', 2, 'punch', 3), ('b_inferno1_2', 2, 'chicote', 4),
        ('b_inferno1_3', 2, 'punch', 4),
        ('#TEAR THEM APART', 3, 'cartela', None),
        # seis finalizações: golpes, lekrosos e lugares diferentes
        ('c_fin_0', 6, 'punch', None, 0.1), ('c_fin_1', 6, 'chicote', None, 0.1),
        ('c_fin_2', 6, 'glitch', None, 0.1), ('c_fin_3', 6, 'punch', None, 0.1),
        ('c_fin_4', 6, 'chicote', None, 0.1), ('c_fin_5', 6, 'punch', None, 0.1),
        ('#FACE THE CULT', 4, 'cartela', None),
        ('c_nice_0', 2, 'glitch', 3), ('b_nice_0', 2, 'punch', 3), ('c_nice_1', 3, 'chicote', None, 0.5),
        ('c_nice_longe', 5, 'punch', None, 0.65),
        ('leo_0', 2, 'chicote', 3), ('leo_1', 2, 'punch', 3), ('leo_ataque', 4, 'punch', 6),
        ('leo_2', 3, 'punch', 3),
        # o fim: a música sai e fica o fogo da arena 2
        ('|silencio', 0, '', None),
        ('c_fornalha', 7, 'corte', None, 1.0),
        ('c_fornalha', 10, 'glitch', None, 14.8),
        ('c_fornalha', 27, 'fade_lento', None, 33.0),
    ]
    saida_frames = []
    saida_audio = []
    cortes_s = []
    cartelas_s = []
    entra_metal = None
    t_quadro = 0

    def poe(lista_quadros, audio=None):
        nonlocal t_quadro
        for f in lista_quadros:
            saida_frames.append(f)
        n = len(lista_quadros)
        if audio is None:
            audio = np.zeros((n * SR // FPS, 2), np.float32)
        saida_audio.append(audio[:n * SR // FPS])
        t_quadro += n

    silencio_em = None
    for item in edl:
        nome, batidas, efeito, antes = item[:4]
        # 5º campo opcional: começar N segundos depois do início da tomada
        desloc_s = item[4] if len(item) > 4 else 0.0
        if nome == '|silencio':
            # daqui em diante a música sai: fica só o som das tomadas
            silencio_em = t_quadro / FPS
            continue
        n = batidas * BATIDA
        cortes_s.append(t_quadro / FPS)
        if nome.startswith('#'):
            cartelas_s.append((t_quadro / FPS, (t_quadro + n) / FPS))
            poe(cartela(nome[1:], n))
            continue
        if nome not in clips:
            print('  falta tomada', nome)
            continue
        avi, ini, fim = clips[nome]
        if avi not in audios:
            audios[avi] = audio_bruto(avi)
        bruto_audio = audios[avi]
        if antes is None:
            inicio = ini + int(round(desloc_s * FPS))
        else:
            pico = pico_de_impacto(avi, ini, fim, desloc)
            inicio = ini + max(pico - antes, 0)
        q = quadros(avi, inicio, n, desloc)
        if len(q) < n:
            q = np.concatenate([q, np.repeat(q[-1:], n - len(q), 0)]) if len(q) else np.zeros((n, H, W, 3), np.uint8)
        a0 = int(max(inicio + desloc, 0) / FPS * SR)
        aud = bruto_audio[a0:a0 + n * SR // FPS].copy()
        if len(aud) < n * SR // FPS:
            aud = np.concatenate([aud, np.zeros((n * SR // FPS - len(aud), 2), np.float32)])
        r = int(0.006 * SR)
        aud[:r] *= np.linspace(0, 1, r)[:, None]; aud[-r:] *= np.linspace(1, 0, r)[:, None]
        if efeito == 'fade_lento':
            # o som some junto com a imagem
            m = len(aud)
            env = np.clip((m - 1 - np.arange(m)) / (m * 0.6), 0, 1)
            aud *= (env * env * (3 - 2 * env))[:, None]
        if entra_metal is None and antes is not None:
            entra_metal = t_quadro / FPS + antes / FPS
        # o hospital escuro precisa de mais luz que o resto
        ganho = 2.4 if 'hospital' in nome else 1.0
        out = []
        for i, f in enumerate(q):
            g = f if ganho == 1.0 else np.clip(f.astype(np.float32) * ganho, 0, 255).astype(np.uint8)
            k = i
            if efeito == 'punch':
                g = escalar(g, 1.0 + 0.10 * max(0, 1 - k / 5))
                if antes is not None and abs(k - antes) <= 4:
                    tre = (4 - abs(k - antes)) * 3
                    g = deslocar(g, rng.integers(-tre, tre + 1), rng.integers(-tre, tre + 1))
                g = clarao(g, 0.45 * max(0, 1 - k / 3))
            elif efeito == 'chicote':
                g = chicote(g, max(0, 1 - k / 4))
                g = escalar(g, 1.0 + 0.06 * max(0, 1 - k / 6))
            elif efeito == 'glitch':
                g = glitch(g, max(0, 1 - k / 5))
                g = clarao(g, 0.3 * max(0, 1 - k / 3), (255, 60, 40))
            elif efeito == 'fade_lento':
                # some bem devagar nos últimos 60% do plano
                a = min(1.0, max(0.0, (n - 1 - k) / (n * 0.6)))
                g = (g.astype(np.float32) * (a * a * (3 - 2 * a))).astype(np.uint8)
            elif efeito == 'abre':
                # fade in lento (o primeiro plano nasce do preto)
                a = min(1.0, k / 60)
                g = (g.astype(np.float32) * (a * a * (3 - 2 * a))).astype(np.uint8)
            # empurrão lento contínuo (zoom de câmera) em toda tomada
            g = escalar(g, 1.0 + 0.04 * k / max(n, 1))
            out.append(g)
        poe(out, aud * 0.8)

    # silêncio + cartela final gravada no jogo
    silencio = silencio_em if silencio_em is not None else t_quadro / FPS
    poe([np.zeros((H, W, 3), np.uint8)] * int(0.8 * FPS))
    logo = t_quadro / FPS
    if 'cartela_final' in clips:
        avi, ini, fim = clips['cartela_final']
        q = quadros(avi, ini + 2, min(fim - ini - 2, int(10.0 * FPS)), desloc)
        poe(list(q))
    duracao = t_quadro / FPS
    print('duração %.1f s, metal entra em %.2f, logo em %.2f' % (duracao, entra_metal or 0, logo))

    # trilha + som das tomadas
    musica = trilha(duracao, entra_metal or 2.0, cartelas_s, cortes_s, silencio, logo)
    sfx = np.concatenate(saida_audio).T
    m = np.zeros((2, max(musica.shape[1], sfx.shape[1])))
    m[:, :musica.shape[1]] += musica
    m[:, :sfx.shape[1]] += sfx * 0.85
    m = m / max(np.max(np.abs(m)), 1e-6) * 1.4
    m = np.tanh(m) / np.tanh(1.4) * 0.93
    wav = os.path.join(AQUI, '_trilha_final.wav')
    with wave.open(wav, 'wb') as o:
        o.setnchannels(2); o.setsampwidth(2); o.setframerate(SR)
        o.writeframes((m.T * 32767).astype(np.int16).tobytes())

    # imagem: grade em tudo menos a cartela final (ela já vem pronta)
    n_final = len(saida_frames) - int(round(logo * FPS))
    cmd = ['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '%dx%d' % (W, H),
           '-r', str(FPS), '-i', '-', '-i', wav, '-c:v', 'libtheora', '-q:v', os.environ.get('QUALIDADE', '6'),
           '-c:a', 'libvorbis', '-q:a', '5', saida]
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    for i, f in enumerate(saida_frames):
        if i < len(saida_frames) - n_final:
            f = grade(f)
        proc.stdin.write(np.ascontiguousarray(f).tobytes())
    proc.stdin.close()
    proc.wait()
    os.remove(wav)
    print('ok', saida)


if __name__ == '__main__':
    main()
