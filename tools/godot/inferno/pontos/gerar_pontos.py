import sys, math, random
sys.path.insert(0, sys.argv[1])
from navlib import *
CENAS = [
 ("res://scenes/stages/inferno/inferno.tscn", "ITENS_INFERNO_1", 55),
 ("res://scenes/stages/inferno_2/inferno_2.tscn", "ITENS_INFERNO_2", 64),
 ("res://scenes/stages/inferno_3/inferno_3.tscn", "ITENS_INFERNO_3", 30),
 ("res://scenes/stages/inferno_4/inferno_4.tscn", "ITENS_INFERNO_4", 20),
]
BORDA_ITEM = 2.5
BORDA_INIMIGO = 3.5
LONGE_DO_PORTAL = 16.0
def v3(p): return "Vector3(%.2f, %.2f, %.2f)" % tuple(p)
linhas = []
linhas.append('extends RefCounted\n')
linhas.append('## PONTOS DOS INFERNOS 1-4 — GERADO por um script de análise do navmesh')
linhas.append('## (2026-12-07). Não editar à mão: os números saem da beira da maior ilha.')
linhas.append('##')
linhas.append('##  - ITENS_FIXOS: os itens de `povoamento_cenarios.gd` puxados pra DENTRO do')
linhas.append('##    caminho (>= %.1f m da beira do navmesh). Ficavam a 1 m, encostados na' % BORDA_ITEM)
linhas.append('##    pedra, e alguns caíam num vão que o Maycow não alcança.')
linhas.append('##  - ESPALHADOS: os pontos dos itens extras (fartura do Cap. 5, reforço dos')
linhas.append('##    infernos 3 e 4), escolhidos um a um pelo MAIS LONGE de todos os já')
linhas.append('##    escolhidos — espalhados pelo mapa todo, nunca em fila nem em par.')
linhas.append('##  - INIMIGOS: o marcador `enemies/enemy_N` puxado pra longe da beira')
linhas.append('##    (>= %.1f m): o inimigo nascido rente ao paredão ficava preso no canto.' % BORDA_INIMIGO)
linhas.append('##    (y = o do marcador; o inimigo cai até o chão.)\n')
fixos_out, esp_out, ini_out = [], [], []
for cena, const, N in CENAS:
    n = Nav(cena)
    bd = [n.dist_borda(c) for c in n.cent]
    portais = [p for k, p in n.outros.items()]
    def longe_portal(c):
        return all(math.hypot(c[0]-p[0], c[2]-p[2]) > LONGE_DO_PORTAL or abs(c[1]-p[1]) > 12 for p in portais)
    def interior(c, b, minimo):
        return b >= minimo
    def puxar(p, minimo, raio=10.0):
        best = None
        for c, b in zip(n.cent, bd):
            if b < minimo or abs(c[1]-p[1]) > 4.0: continue
            d = math.hypot(c[0]-p[0], c[2]-p[2])
            if d <= raio and (best is None or d < best[0]): best = (d, c)
        return best
    # fixos
    fix_pos = []
    for nome, p in itens_fixos(const):
        q = [p[0], p[1]-2.0, p[2]]
        b = n.dist_borda(q)
        if b >= BORDA_ITEM:
            fix_pos.append(p); continue
        r = puxar(q, BORDA_ITEM)
        if r is None:
            fix_pos.append(p); print("sem lugar", nome); continue
        c = r[1]
        np_ = [c[0], c[1] + 2.0, c[2]]
        fix_pos.append(np_)
        fixos_out.append('\t"%s": %s,' % (nome, v3(np_)))
    # inimigos
    ini = []
    for nome, p in sorted(n.marcas.items(), key=lambda x: int(x[0].split("_")[1])):
        b = n.dist_borda(p)
        if b >= BORDA_INIMIGO: continue
        r = puxar(p, BORDA_INIMIGO, 12.0)
        if r is None: print("inimigo sem lugar", cena, nome); continue
        c = r[1]
        ini.append('\t\t"%s": %s,' % (nome, v3([c[0], p[1], c[2]])))
    ini_out.append('\t"%s": {\n%s\n\t},' % (cena, "\n".join(ini)))
    # espalhados (farthest point), longe dos fixos
    cand = [c for c, b in zip(n.cent, bd) if b >= BORDA_ITEM and longe_portal(c)]
    # dedup: grade de 2 m
    vistos, cands = set(), []
    for c in cand:
        k = (round(c[0]/2), round(c[1]/3), round(c[2]/2))
        if k in vistos: continue
        vistos.add(k); cands.append(c)
    escolhidos = []
    dmin = [min(math.dist(c, f) for f in fix_pos) for c in cands]
    rnd = random.Random(7)
    for _ in range(N):
        i = max(range(len(cands)), key=lambda i: (dmin[i], -i))
        c = cands[i]
        escolhidos.append(c)
        for j in range(len(cands)):
            d = math.dist(cands[j], c)
            if d < dmin[j]: dmin[j] = d
    # ordena pelo caminho (z) só pra legibilidade
    pares = sorted(escolhidos, key=lambda c: -c[2])
    menor = min(math.dist(a, b) for i, a in enumerate(pares) for b in pares[i+1:])
    print(cena, "cands", len(cands), "itens", len(pares), "menor distancia %.1f" % menor, "fixos movidos", len([1 for x in fixos_out]))
    esp_out.append('\t"%s": [\n%s\n\t],' % (cena, "\n".join("\t\t" + v3([c[0], c[1]+2.0, c[2]]) + "," for c in pares)))
linhas.append('const ITENS_FIXOS := {\n' + "\n".join(fixos_out) + '\n}\n')
linhas.append('const ESPALHADOS := {\n' + "\n".join(esp_out) + '\n}\n')
linhas.append('const INIMIGOS := {\n' + "\n".join(ini_out) + '\n}\n')
open("scripts/stages/infernos_pontos.gd", "w").write("\n".join(linhas))
