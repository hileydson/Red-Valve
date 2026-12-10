"""Planta de interior com ANDARES — a base dos três santuários das auras.

É a grade de células do inferno 5 (`tools/godot/inferno_5/masmorra.py`) com
uma coisa a mais por célula: o PISO (a altura do chão). Com isso saem:

    salas em alturas diferentes (o pátio embaixo, a passarela em cima);
    o PENHASCO entre duas células abertas de pisos diferentes (a face que
        desce da passarela até o pátio — cai-se por ela);
    RAMPAS: corredores cujo piso sobe em linha de uma ponta à outra (0,25 m
        por metro: 14°, o que a cápsula sobe sem pulo e o navmesh liga);
    o POÇO de um elevador: aberto embaixo, com a parede da plataforma de cima
        na borda (o elevador sobe rente a ela).

O teto de cada célula é ABSOLUTO (piso + pé-direito, ou o teto da sala). O
navmesh sai em várias alturas (cada célula é um quadrado na altura dela; a
rampa liga os andares) e guarda TODAS as ilhas grandes, não só a maior: o
andar de cima ligado só por elevador é outra ilha, e tem inimigo.
"""

import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, os.pardir, "inferno_5"))
sys.dont_write_bytecode = True

import masmorra as MA  # noqa: E402

CELULA = 1.0
## Diferença de piso que já é penhasco (abaixo disso é a mesma superfície).
DEGRAU = 0.3
## A inclinação de toda rampa (m de subida por m andado).
INCLINACAO = 0.25


class Planta3(MA.Planta):
    def __init__(self):
        super().__init__()
        self.rampas = []        # {"nome", "eixo", "x0", "z0", "x1", "z1", "y0", "y1"}
        self.poços = []         # {"nome", "x0", "z0", "x1", "z1", "y0", "y1"}

    # ------------------------------------------------------------------
    def _por3(self, i, j, piso, teto, tema, sala, chao, rampa=None):
        self.celulas[(i, j)] = {"teto": teto, "tema": tema, "sala": sala,
                                "chao": chao or tema, "piso": piso, "rampa": rampa}

    def sala3(self, nome, x0, z0, x1, z1, piso, teto, tema, cantos=0.0, chao=None,
              corredor=False):
        """Retângulo aberto com o chão em `piso` e o teto ABSOLUTO em `teto`."""
        if not corredor:
            self.salas[nome] = {"x0": x0, "z0": z0, "x1": x1, "z1": z1,
                                "teto": teto, "tema": tema, "y0": piso, "y1": teto}
        for i in range(int(math.floor(x0)), int(math.ceil(x1))):
            for j in range(int(math.floor(z0)), int(math.ceil(z1))):
                cx, cz = i + 0.5, j + 0.5
                if cantos > 0.0:
                    dx = min(cx - x0, x1 - cx)
                    dz = min(cz - z0, z1 - cz)
                    if dx + dz < cantos:
                        continue
                self._por3(i, j, piso, teto, tema, nome, chao)

    def corredor3(self, nome, x0, z0, x1, z1, piso, pe, tema, chao=None):
        self.sala3(nome, x0, z0, x1, z1, piso, piso + pe, tema, chao=chao, corredor=True)

    def redonda3(self, nome, cx, cz, r, piso, teto, tema, chao=None):
        self.salas[nome] = {"x0": cx - r, "z0": cz - r, "x1": cx + r, "z1": cz + r,
                            "teto": teto, "tema": tema, "y0": piso, "y1": teto}
        for i in range(int(math.floor(cx - r)), int(math.ceil(cx + r))):
            for j in range(int(math.floor(cz - r)), int(math.ceil(cz + r))):
                if (i + 0.5 - cx) ** 2 + (j + 0.5 - cz) ** 2 <= r * r:
                    self._por3(i, j, piso, teto, tema, nome, chao)

    def rampa(self, nome, x0, z0, x1, z1, eixo, y_de, y_ate, pe, tema, chao=None):
        """Corredor-rampa. `eixo` "x" ou "z": o sentido em que ele sobe (de
        x0/z0, no piso `y_de`, até x1/z1, no `y_ate`). O comprimento tem de
        bater com a inclinação (0,25 m/m)."""
        comp = (x1 - x0) if eixo == "x" else (z1 - z0)
        r = {"nome": nome, "eixo": eixo, "x0": x0, "z0": z0, "x1": x1, "z1": z1,
             "y0": y_de, "y1": y_ate}
        if abs(abs(y_ate - y_de) - comp * INCLINACAO) > 0.01:
            raise SystemExit("rampa %s: %.2f m de subida em %.1f m (quer %.2f)"
                             % (nome, y_ate - y_de, comp, comp * INCLINACAO))
        self.rampas.append(r)
        for i in range(int(math.floor(x0)), int(math.ceil(x1))):
            for j in range(int(math.floor(z0)), int(math.ceil(z1))):
                y = self.y_rampa(r, i + 0.5, j + 0.5)
                topo = max(y_de, y_ate)
                self._por3(i, j, y, topo + pe, tema, nome, chao, rampa=r)

    def poco(self, nome, x0, z0, x1, z1, y_baixo, y_cima, teto, tema):
        """O vão de um elevador: chão em `y_baixo`, aberto até o teto."""
        self.poços.append({"nome": nome, "x0": x0, "z0": z0, "x1": x1, "z1": z1,
                           "y0": y_baixo, "y1": y_cima})
        self.sala3(nome, x0, z0, x1, z1, y_baixo, teto, tema, corredor=True)

    # ------------------------------------------------------------------
    @staticmethod
    def y_rampa(r, x, z):
        if r["eixo"] == "x":
            t = (x - r["x0"]) / (r["x1"] - r["x0"])
        else:
            t = (z - r["z0"]) / (r["z1"] - r["z0"])
        t = min(1.0, max(0.0, t))
        return r["y0"] + (r["y1"] - r["y0"]) * t

    def piso_em(self, x, z):
        c = self.celula(x, z)
        if c is None:
            return None
        if c["rampa"] is not None:
            return self.y_rampa(c["rampa"], x, z)
        return c["piso"]

    def _baixo(self, info):
        """O ponto mais baixo do chão da célula (a rampa varia dentro dela)."""
        if info["rampa"] is not None:
            return min(info["rampa"]["y0"], info["rampa"]["y1"])
        return info["piso"]

    # ------------------------------------------------------------------
    # geometria
    # ------------------------------------------------------------------
    def faces_de_parede3(self):
        """Fronteiras aberta/fechada. Devolve (eixo, coord, a0, a1, y0, y1,
        sentido, tema): a parede vai do chão mais baixo da célula até o teto."""
        lado_x, lado_z = {}, {}

        def por(tab, chave, y0, y1, sentido, tema):
            velho = tab.get(chave)
            if velho is None:
                tab[chave] = (y0, y1, sentido, tema)
            else:
                tab[chave] = (min(velho[0], y0), max(velho[1], y1), velho[2], velho[3])

        for (i, j), info in self.celulas.items():
            y0, y1, tema = self._baixo(info), info["teto"], info["tema"]
            if (i, j - 1) not in self.celulas:
                por(lado_x, (j, i), y0, y1, -1, tema)
            if (i, j + 1) not in self.celulas:
                por(lado_x, (j + 1, i), y0, y1, +1, tema)
            if (i - 1, j) not in self.celulas:
                por(lado_z, (i, j), y0, y1, -1, tema)
            if (i + 1, j) not in self.celulas:
                por(lado_z, (i + 1, j), y0, y1, +1, tema)
        return self._juntar(lado_x, lado_z)

    def _juntar(self, lado_x, lado_z):
        saida = []
        for (eixo, tab) in (("x", lado_x), ("z", lado_z)):
            linhas = {}
            for (l, a) in tab:
                linhas.setdefault(l, []).append(a)
            for linha in sorted(linhas):
                fila = sorted(linhas[linha])
                k = 0
                while k < len(fila):
                    a0 = fila[k]
                    y0, y1, sentido, tema = tab[(linha, a0)]
                    m = k
                    while m + 1 < len(fila) and fila[m + 1] == fila[m] + 1:
                        prox = tab[(linha, fila[m + 1])]
                        if abs(prox[0] - y0) > 1e-6 or abs(prox[1] - y1) > 1e-6 \
                                or prox[2] != sentido or prox[3] != tema:
                            break
                        m += 1
                    saida.append((eixo, linha * CELULA, a0 * CELULA, (fila[m] + 1) * CELULA,
                                  y0, y1, sentido, tema))
                    k = m + 1
        return saida

    def penhascos(self):
        """Entre duas células ABERTAS de pisos diferentes: a face do degrau,
        do chão de baixo até o de cima. Devolve (eixo, coord, a0, a1, y0, y1,
        tema_do_alto). Dentro da rampa (e na boca dela) não tem degrau."""
        saida = []
        for (i, j), info in self.celulas.items():
            for (di, dj, eixo) in ((1, 0, "z"), (0, 1, "x")):
                viz = self.celulas.get((i + di, j + dj))
                if viz is None:
                    continue
                # a altura de cada lado NA fronteira
                if eixo == "z":
                    fx, fz = i + 1.0, j + 0.5
                else:
                    fx, fz = i + 0.5, j + 1.0
                ya = self._na_borda(info, fx, fz)
                yb = self._na_borda(viz, fx, fz)
                if abs(ya - yb) < DEGRAU:
                    continue
                baixo, alto = sorted((ya, yb))
                tema = info["tema"] if ya > yb else viz["tema"]
                if eixo == "z":
                    saida.append(("z", (i + 1) * CELULA, j * CELULA, (j + 1) * CELULA, baixo, alto, tema))
                else:
                    saida.append(("x", (j + 1) * CELULA, i * CELULA, (i + 1) * CELULA, baixo, alto, tema))
        return saida

    def _na_borda(self, info, x, z):
        if info["rampa"] is not None:
            return self.y_rampa(info["rampa"], x, z)
        return info["piso"]

    def degraus_de_teto3(self):
        """O vão entre dois tetos diferentes de células abertas vizinhas, só
        a parte acima do chão mais alto dos dois (abaixo dele é penhasco)."""
        saida = []
        for (i, j), info in self.celulas.items():
            for (di, dj, eixo) in ((1, 0, "z"), (0, 1, "x")):
                viz = self.celulas.get((i + di, j + dj))
                if viz is None or abs(viz["teto"] - info["teto"]) < 1e-6:
                    continue
                baixo, alto = sorted((info["teto"], viz["teto"]))
                baixo = max(baixo, max(info["piso"], viz["piso"]))
                if alto - baixo < 0.05:
                    continue
                tema = info["tema"] if info["teto"] > viz["teto"] else viz["tema"]
                if eixo == "z":
                    saida.append(("z", (i + 1) * CELULA, j * CELULA, (j + 1) * CELULA, baixo, alto, tema))
                else:
                    saida.append(("x", (j + 1) * CELULA, i * CELULA, (i + 1) * CELULA, baixo, alto, tema))
        return saida

    def corridas3(self):
        """Chão plano juntado em X por (piso, chao). Rampa fica de fora (tem
        a laje inclinada própria)."""
        saida = []
        por_linha = {}
        for (i, j), info in self.celulas.items():
            if info["rampa"] is None:
                por_linha.setdefault(j, []).append(i)
        for j in sorted(por_linha):
            fila = sorted(por_linha[j])
            k = 0
            while k < len(fila):
                i0 = fila[k]
                a = self.celulas[(i0, j)]
                chave = (a["piso"], a["chao"])
                m = k
                while m + 1 < len(fila) and fila[m + 1] == fila[m] + 1:
                    b = self.celulas[(fila[m + 1], j)]
                    if (b["piso"], b["chao"]) != chave:
                        break
                    m += 1
                saida.append((i0, fila[m] + 1, j, chave))
                k = m + 1
        return saida

    def corridas_de_teto(self):
        return self.corridas(lambda c: (c["teto"], c["tema"]))

    # ------------------------------------------------------------------
    # navmesh
    # ------------------------------------------------------------------
    def _liga(self, a, b, eixo):
        """Dá pra andar da célula a pra b (vizinhas) sem degrau?"""
        ia, ib = self.celulas[a], self.celulas[b]
        if eixo == "z":
            fx, fz = a[0] + 1.0, a[1] + 0.5
        else:
            fx, fz = a[0] + 0.5, a[1] + 1.0
        return abs(self._na_borda(ia, fx, fz) - self._na_borda(ib, fx, fz)) < DEGRAU

    def navegaveis3(self, erosao=1):
        atual = set(self.celulas)
        poços = set()
        for p in self.poços:
            for i in range(int(math.floor(p["x0"])), int(math.ceil(p["x1"]))):
                for j in range(int(math.floor(p["z0"])), int(math.ceil(p["z1"]))):
                    poços.add((i, j))
        atual -= poços
        for _ in range(erosao):
            nova = set()
            for (i, j) in atual:
                ok = True
                for (vi, vj, eixo, ordem) in ((i + 1, j, "z", 0), (i - 1, j, "z", 1),
                                              (i, j + 1, "x", 0), (i, j - 1, "x", 1)):
                    if (vi, vj) not in atual:
                        ok = False
                        break
                    a, b = ((i, j), (vi, vj)) if ordem == 0 else ((vi, vj), (i, j))
                    if not self._liga(a, b, eixo):
                        ok = False
                        break
                if ok:
                    nova.add((i, j))
            atual = nova
        return atual - self.bloqueadas

    def ilhas3(self, celulas):
        restam = set(celulas)
        saida = []
        while restam:
            semente = restam.pop()
            ilha = {semente}
            fila = [semente]
            while fila:
                i, j = fila.pop()
                for (vi, vj, eixo, ordem) in ((i + 1, j, "z", 0), (i - 1, j, "z", 1),
                                              (i, j + 1, "x", 0), (i, j - 1, "x", 1)):
                    if (vi, vj) not in restam:
                        continue
                    a, b = ((i, j), (vi, vj)) if ordem == 0 else ((vi, vj), (i, j))
                    if not self._liga(a, b, eixo):
                        continue
                    restam.discard((vi, vj))
                    ilha.add((vi, vj))
                    fila.append((vi, vj))
            saida.append(ilha)
        saida.sort(key=len, reverse=True)
        return saida

    def navmesh3(self, celulas, folga=0.06, minimo=24):
        """Um quadrado por célula, na altura dela (a rampa inclinada). Guarda
        toda ilha com `minimo` células ou mais."""
        partes = self.ilhas3(celulas)
        boas = [p for p in partes if len(p) >= minimo]
        perdidas = [p for p in partes if len(p) < minimo]
        indice = {}
        vertices = []

        def vid(x, y, z):
            chave = (round(x, 3), round(y, 3), round(z, 3))
            if chave not in indice:
                indice[chave] = len(vertices)
                vertices.append((x, y, z))
            return indice[chave]

        poligonos = []
        for ilha in boas:
            for (i, j) in sorted(ilha):
                info = self.celulas[(i, j)]
                cantos = []
                for (x, z) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                    y = self.y_rampa(info["rampa"], x, z) if info["rampa"] is not None else info["piso"]
                    cantos.append(vid(x, y + folga, z))
                poligonos.append(cantos)
        return vertices, poligonos, perdidas, boas
