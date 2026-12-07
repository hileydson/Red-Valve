"""Planta de interior em GRADE DE CELULAS — a base do inferno 5 e da capela.

Este modulo NAO escreve arquivo nenhum. Ele guarda uma planta feita de salas
e corredores retangulares (ou redondos), rasteriza tudo numa grade de 1 m e
responde o que o gerador precisa: chao, teto, paredes, navmesh e mapa.

E' o mesmo principio do porao da escola (`tools/godot/escola/porao.py`): a
parede nasce na FRONTEIRA entre celula aberta e celula fechada, entao nao
existe canto sem parede e o lugar sai estanque por construcao. A diferenca e'
que aqui cada celula carrega TRES coisas, e nao uma:

    teto   o pe-direito daquele trecho (corredor baixo, nave alta)
    tema   o material da parede, do chao e do teto ("pedra", "ferro"...)
    sala   o nome do comodo — vira zona do mapa e ponto de referencia

Ordem de desenho: quem e' desenhado DEPOIS ganha a celula. Por isso os
corredores vao primeiro e as salas depois: a boca do corredor que entra numa
sala vira chao da sala, e nao uma lingua de corredor no meio dela.

    import masmorra as MA
    p = MA.Planta()
    p.corredor("c1", 10, 0, 14, 20, teto=4.0, tema="pedra")
    p.sala("nave", 0, 20, 30, 50, teto=11.0, tema="pedra", cantos=3.0)
"""

import math

CELULA = 1.0


class Planta:
    def __init__(self):
        # (i, j) -> {"teto": float, "tema": str, "sala": str, "chao": str}
        self.celulas = {}
        # celulas abertas que o navmesh NAO pode usar (pe' de pilar, altar)
        self.bloqueadas = set()
        # ordem em que as salas foram declaradas (zonas do mapa)
        self.salas = {}

    # ------------------------------------------------------------------
    # desenho
    # ------------------------------------------------------------------
    def _por(self, i, j, teto, tema, sala, chao):
        self.celulas[(i, j)] = {"teto": teto, "tema": tema, "sala": sala,
                                "chao": chao or tema}

    def sala(self, nome, x0, z0, x1, z1, teto, tema, cantos=0.0, chao=None,
             corredor=False):
        """Retangulo aberto. `cantos` come cada quina num chanfro de 45
        graus — sala de quatro quinas retas denuncia o gerador."""
        if not corredor:
            self.salas[nome] = {"x0": x0, "z0": z0, "x1": x1, "z1": z1,
                                "teto": teto, "tema": tema}
        for i in range(int(math.floor(x0 / CELULA)), int(math.ceil(x1 / CELULA))):
            for j in range(int(math.floor(z0 / CELULA)), int(math.ceil(z1 / CELULA))):
                cx, cz = (i + 0.5) * CELULA, (j + 0.5) * CELULA
                if cantos > 0.0:
                    dx = min(cx - x0, x1 - cx)
                    dz = min(cz - z0, z1 - cz)
                    if dx + dz < cantos:
                        continue
                self._por(i, j, teto, tema, nome, chao)

    def corredor(self, nome, x0, z0, x1, z1, teto, tema, chao=None):
        self.sala(nome, x0, z0, x1, z1, teto, tema, chao=chao, corredor=True)

    def redonda(self, nome, cx, cz, r, teto, tema, chao=None):
        self.salas[nome] = {"x0": cx - r, "z0": cz - r, "x1": cx + r,
                            "z1": cz + r, "teto": teto, "tema": tema}
        for i in range(int(math.floor((cx - r) / CELULA)), int(math.ceil((cx + r) / CELULA))):
            for j in range(int(math.floor((cz - r) / CELULA)), int(math.ceil((cz + r) / CELULA))):
                px, pz = (i + 0.5) * CELULA, (j + 0.5) * CELULA
                if (px - cx) ** 2 + (pz - cz) ** 2 <= r * r:
                    self._por(i, j, teto, tema, nome, chao)

    def bloquear(self, x0, z0, x1, z1, folga=0.6):
        """Tira do navmesh o pe' de um obstaculo (com folga pra capsula)."""
        for i in range(int(math.floor((x0 - folga) / CELULA)), int(math.ceil((x1 + folga) / CELULA))):
            for j in range(int(math.floor((z0 - folga) / CELULA)), int(math.ceil((z1 + folga) / CELULA))):
                self.bloqueadas.add((i, j))

    # ------------------------------------------------------------------
    # consultas
    # ------------------------------------------------------------------
    def aberta(self, x, z):
        return (int(math.floor(x / CELULA)), int(math.floor(z / CELULA))) in self.celulas

    def celula(self, x, z):
        return self.celulas.get((int(math.floor(x / CELULA)), int(math.floor(z / CELULA))))

    def teto(self, i, j):
        return self.celulas[(i, j)]["teto"]

    def limites(self):
        xs = [c[0] for c in self.celulas]
        zs = [c[1] for c in self.celulas]
        return (min(xs) * CELULA, min(zs) * CELULA,
                (max(xs) + 1) * CELULA, (max(zs) + 1) * CELULA)

    def corridas(self, chave):
        """Junta celulas vizinhas em X com a mesma `chave(info)`.
        Devolve (i0, i1, j, chave) — i1 exclusivo."""
        saida = []
        por_linha = {}
        for (i, j) in self.celulas:
            por_linha.setdefault(j, []).append(i)
        for j in sorted(por_linha):
            fila = sorted(por_linha[j])
            k = 0
            while k < len(fila):
                i0 = fila[k]
                kc = chave(self.celulas[(i0, j)])
                m = k
                while (m + 1 < len(fila) and fila[m + 1] == fila[m] + 1
                       and chave(self.celulas[(fila[m + 1], j)]) == kc):
                    m += 1
                saida.append((i0, fila[m] + 1, j, kc))
                k = m + 1
        return saida

    def faces_de_parede(self):
        """Fronteiras aberta/fechada, juntadas por (altura, sentido, tema).

        Devolve (eixo, coord, a0, a1, teto, sentido, tema): eixo "x" = a
        parede corre em X no plano z=coord; "z" = corre em Z no plano x=coord.
        `sentido` aponta pro lado FECHADO (+1 = coordenada maior). O teto e' o
        da celula aberta encostada — a parede entre corredor e nave sobe ate'
        o teto da NAVE (ver `degraus_de_teto`)."""
        lado_x, lado_z = {}, {}

        def por(tab, chave, h, sentido, tema):
            velho = tab.get(chave)
            if velho is None or h > velho[0]:
                tab[chave] = (h, sentido, tema)

        for (i, j), info in self.celulas.items():
            h, tema = info["teto"], info["tema"]
            if (i, j - 1) not in self.celulas:
                por(lado_x, (j, i), h, -1, tema)
            if (i, j + 1) not in self.celulas:
                por(lado_x, (j + 1, i), h, +1, tema)
            if (i - 1, j) not in self.celulas:
                por(lado_z, (i, j), h, -1, tema)
            if (i + 1, j) not in self.celulas:
                por(lado_z, (i + 1, j), h, +1, tema)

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
                    h, sentido, tema = tab[(linha, a0)]
                    m = k
                    while m + 1 < len(fila) and fila[m + 1] == fila[m] + 1:
                        prox = tab[(linha, fila[m + 1])]
                        if abs(prox[0] - h) > 1e-6 or prox[1] != sentido or prox[2] != tema:
                            break
                        m += 1
                    saida.append((eixo, linha * CELULA, a0 * CELULA,
                                  (fila[m] + 1) * CELULA, h, sentido, tema))
                    k = m + 1
        return saida

    def degraus_de_teto(self):
        """Onde duas celulas ABERTAS vizinhas tem tetos diferentes, sobra um
        vao vertical entre o teto baixo e o alto (a boca do corredor que entra
        na nave). Fecha com um painel do teto baixo ate' o alto.

        Devolve (eixo, coord, a0, a1, y0, y1, tema_do_alto)."""
        saida = []
        for (i, j), info in self.celulas.items():
            for (di, dj, eixo) in ((1, 0, "z"), (0, 1, "x")):
                viz = self.celulas.get((i + di, j + dj))
                if viz is None or abs(viz["teto"] - info["teto"]) < 1e-6:
                    continue
                baixo, alto = sorted((info["teto"], viz["teto"]))
                tema = info["tema"] if info["teto"] > viz["teto"] else viz["tema"]
                if eixo == "z":
                    saida.append(("z", (i + 1) * CELULA, j * CELULA, (j + 1) * CELULA, baixo, alto, tema))
                else:
                    saida.append(("x", (j + 1) * CELULA, i * CELULA, (i + 1) * CELULA, baixo, alto, tema))
        return saida

    # ------------------------------------------------------------------
    # navmesh
    # ------------------------------------------------------------------
    def navegaveis(self, erosao=1):
        """Erode `erosao` celula(s) da parede e tira os pes de obstaculo.
        Uma celula = 1 m de folga: o inimigo persegue pelo navmesh e colide
        pela capsula; colado na parede ele raspa e trava."""
        # a erosao e' so' contra PAREDE: o obstaculo ja' traz a folga dele, e
        # erodir em volta dele de novo fechava o corredor entre dois bancos
        atual = set(self.celulas)
        for _ in range(erosao):
            atual = {(i, j) for (i, j) in atual
                     if (i + 1, j) in atual and (i - 1, j) in atual
                     and (i, j + 1) in atual and (i, j - 1) in atual}
        return atual - self.bloqueadas


def ilhas(celulas):
    restam = set(celulas)
    saida = []
    while restam:
        semente = restam.pop()
        ilha = {semente}
        fila = [semente]
        while fila:
            i, j = fila.pop()
            for viz in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                if viz in restam:
                    restam.discard(viz)
                    ilha.add(viz)
                    fila.append(viz)
        saida.append(ilha)
    saida.sort(key=len, reverse=True)
    return saida


def navmesh(celulas, y=0.06):
    """Vertices e poligonos (um quadrado por celula) da MAIOR ilha — ilha
    solta vira inimigo parado sem erro nenhum ([[navmesh por grade]])."""
    partes = ilhas(celulas)
    boas = partes[0] if partes else set()
    indice = {}
    vertices = []

    def vid(i, j):
        if (i, j) not in indice:
            indice[(i, j)] = len(vertices)
            vertices.append((i * CELULA, y, j * CELULA))
        return indice[(i, j)]

    poligonos = [[vid(i, j), vid(i + 1, j), vid(i + 1, j + 1), vid(i, j + 1)]
                 for (i, j) in sorted(boas)]
    return vertices, poligonos, partes[1:]
