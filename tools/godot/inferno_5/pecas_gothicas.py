"""Pecas soltas que o escritor de glTF do hospital nao faz: prisma de 8
vertices (viga em qualquer angulo) e os conjuntos montados com ela — nervura
gotica de corredor, costela, corrente, cano.

O `gltf.Objeto` so' sabe caixa alinhada (com giro em Y). Arco gotico,
costela e corrente inclinada precisam de quina em angulo qualquer, entao aqui
os quads entram direto nos grupos do objeto, no mesmo formato (vertices,
normais, uv, indices) que o `Objeto.caixa` usa.
"""

import math


def _sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def _add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def _mul(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def _cruz(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def _dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def _norm(a):
    n = math.sqrt(_dot(a, a)) or 1.0
    return (a[0] / n, a[1] / n, a[2] / n)


# faces do prisma: indices dos 8 cantos (0-3 embaixo, 4-7 em cima, mesma ordem)
_FACES = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]


def prisma(obj, mat, cantos, uv_escala=2.0):
    """Hexaedro qualquer. A normal de cada face e' corrigida pra FORA pelo
    centroide, entao a ordem dos cantos so' precisa ser coerente."""
    v, n, uvs, idx = obj._grupo(mat)
    centro = _mul(cantos[0], 0.0)
    for c in cantos:
        centro = _add(centro, c)
    centro = _mul(centro, 1.0 / 8.0)
    for face in _FACES:
        pts = [cantos[k] for k in face]
        nf = _cruz(_sub(pts[1], pts[0]), _sub(pts[2], pts[0]))
        if _dot(nf, nf) < 1e-12:
            nf = _cruz(_sub(pts[2], pts[0]), _sub(pts[3], pts[0]))
        nf = _norm(nf)
        meio = _mul(_add(_add(pts[0], pts[1]), _add(pts[2], pts[3])), 0.25)
        if _dot(nf, _sub(meio, centro)) < 0.0:
            pts = list(reversed(pts))
            nf = _mul(nf, -1.0)
        ax = [abs(nf[0]), abs(nf[1]), abs(nf[2])]
        if ax[1] >= ax[0] and ax[1] >= ax[2]:
            eu, ev = 0, 2
        elif ax[0] >= ax[2]:
            eu, ev = 2, 1
        else:
            eu, ev = 0, 1
        base = len(v)
        for p in pts:
            v.append(tuple(p))
            n.append(nf)
            uvs.append((p[eu] / uv_escala, p[ev] / uv_escala))
        idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])


def viga(obj, mat, a, b, largura, espessura, lateral, uv_escala=1.5):
    """Barra de `a` a `b`, secao `largura` x `espessura`. `lateral` e' a
    direcao da espessura (perpendicular a' barra)."""
    d = _norm(_sub(b, a))
    lat = _norm(lateral)
    perp = _norm(_cruz(d, lat))
    hl = _mul(lat, espessura * 0.5)
    hp = _mul(perp, largura * 0.5)
    cantos = [
        _sub(_sub(a, hl), hp), _add(_sub(a, hl), hp), _add(_add(a, hl), hp), _sub(_add(a, hl), hp),
        _sub(_sub(b, hl), hp), _add(_sub(b, hl), hp), _add(_add(b, hl), hp), _sub(_add(b, hl), hp),
    ]
    prisma(obj, mat, cantos, uv_escala)


def arco_gotico(obj, mat, centro, eixo, meia_largura, altura_mola, flecha, grossura, profundidade):
    """Nervura de arco ogival atravessando um corredor.

    `centro` (x, z) no chao, `eixo` "x" = o corredor corre em X (o arco fica
    no plano YZ). Dois montantes encostados nas paredes ate' `altura_mola`,
    depois duas curvas que se encontram em ponta `flecha` acima."""
    cx, cz = centro

    def p(lado, y):
        if eixo == "x":
            return (cx, y, cz + lado)
        return (cx + lado, y, cz)

    lateral = (1.0, 0.0, 0.0) if eixo == "x" else (0.0, 0.0, 1.0)
    w = meia_largura - grossura * 0.5
    for s in (-1.0, 1.0):
        viga(obj, mat, p(s * w, 0.0), p(s * w, altura_mola), grossura, profundidade, lateral)
        # a curva: 5 trechos de um arco de circulo com centro do lado oposto
        # (e' isso que faz a ponta), da mola ate' o topo
        raio = (w * w + flecha * flecha) / (2.0 * w) if w > 0 else 1.0
        c_lado = s * (w - raio)
        ang0 = math.atan2(0.0, s * w - c_lado)
        topo = math.atan2(flecha, 0.0 - c_lado)
        pts = []
        for k in range(6):
            t = k / 5.0
            a = ang0 + (topo - ang0) * t
            pts.append(p(c_lado + raio * math.cos(a), altura_mola + raio * math.sin(a)))
        for k in range(5):
            viga(obj, mat, pts[k], pts[k + 1], grossura, profundidade, lateral)


def corrente(obj, mat, topo, comprimento, elo=0.16, grossura=0.035):
    """Corrente pendurada: elos alternando o plano (90 graus), cada um
    uma caixinha oca feita de quatro barras."""
    x, y, z = topo
    k = 0
    yy = y
    while yy > y - comprimento:
        y0, y1 = yy - elo, yy
        if k % 2 == 0:
            for dx in (-elo * 0.28, elo * 0.28):
                viga(obj, mat, (x + dx, y0, z), (x + dx, y1, z), grossura, grossura, (0, 0, 1))
        else:
            for dz in (-elo * 0.28, elo * 0.28):
                viga(obj, mat, (x, y0, z + dz), (x, y1, z + dz), grossura, grossura, (1, 0, 0))
        yy -= elo * 0.82
        k += 1


def costela(obj, mat, base_a, base_b, altura, grossura, pedacos=7):
    """Costela gigante: um arco de `base_a` a `base_b` (no chao), subindo
    `altura` no meio — semi-elipse com a ponta um pouco caida pra dentro."""
    ax, ay, az = base_a
    bx, by, bz = base_b
    meio = ((ax + bx) * 0.5, (az + bz) * 0.5)
    lateral = _norm(_cruz(_sub(base_b, base_a), (0.0, 1.0, 0.0)))
    pts = []
    for k in range(pedacos + 1):
        t = k / float(pedacos)
        ang = math.pi * t
        u = 0.5 - 0.5 * math.cos(ang)
        x = ax + (bx - ax) * u
        z = az + (bz - az) * u
        y = ay + altura * math.sin(ang) * (1.0 - 0.12 * math.sin(ang * 2.0))
        # afina pra cima: a costela e' mais grossa na base
        pts.append(((x, y, z), grossura * (1.0 - 0.45 * math.sin(ang))))
    _ = meio
    for k in range(pedacos):
        (p0, g0), (p1, g1) = pts[k], pts[k + 1]
        viga(obj, mat, p0, p1, (g0 + g1) * 0.5, (g0 + g1) * 0.5, lateral, 1.0)
