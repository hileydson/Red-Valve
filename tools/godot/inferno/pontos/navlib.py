import json, math, collections, re
D = json.load(open("tools/checagem_tmp/nav.json"))
class Nav:
    def __init__(self, cena):
        d = D[cena]; nav = d["nav"]
        self.v = nav["v"]; self.p = nav["p"]; self.marcas = d["marcas"]; self.outros = d["outros"]
        aresta = collections.defaultdict(list)
        for i, poly in enumerate(self.p):
            for k in range(len(poly)):
                a, b = poly[k], poly[(k+1) % len(poly)]
                aresta[(min(a,b), max(a,b))].append(i)
        self.borda = [e for e, ps in aresta.items() if len(ps) == 1]
        self.bpts = []
        for a, b in self.borda:
            A, B = self.v[a], self.v[b]
            n = max(1, int(math.dist(A, B) / 0.5))
            for t in range(n + 1):
                f = t / n
                self.bpts.append([A[k]*(1-f)+B[k]*f for k in range(3)])
        self.cent = [[sum(self.v[i][k] for i in poly)/len(poly) for k in range(3)] for poly in self.p]
        # grid hash for border points
        self.g = collections.defaultdict(list)
        for q in self.bpts:
            self.g[(int(q[0]//4), int(q[2]//4))].append(q)
    def dist_borda(self, p, dy=3.0):
        cx, cz = int(p[0]//4), int(p[2]//4)
        best = 99.0
        for r in range(0, 8):
            for i in range(cx-r, cx+r+1):
                for j in range(cz-r, cz+r+1):
                    if max(abs(i-cx), abs(j-cz)) != r: continue
                    for q in self.g.get((i,j), []):
                        if abs(q[1]-p[1]) < dy:
                            best = min(best, math.hypot(q[0]-p[0], q[2]-p[2]))
            if best < r*4: break
        return best
    def no_nav(self, p):
        # point in polygon xz test with y tolerance
        x, z = p[0], p[2]
        for poly in self.p:
            pts = [self.v[i] for i in poly]
            if abs(sum(q[1] for q in pts)/len(pts) - p[1]) > 3.5: continue
            if min(q[0] for q in pts) > x or max(q[0] for q in pts) < x: continue
            if min(q[2] for q in pts) > z or max(q[2] for q in pts) < z: continue
            dentro = False
            n = len(pts)
            for k in range(n):
                a, b = pts[k], pts[(k+1)%n]
                if (a[2] > z) != (b[2] > z):
                    xi = a[0] + (z-a[2])*(b[0]-a[0])/(b[2]-a[2])
                    if xi > x: dentro = not dentro
            if dentro: return sum(q[1] for q in pts)/len(pts)
        return None
def itens_fixos(nome_const):
    s = open("scripts/stages/povoamento_cenarios.gd").read()
    m = re.search(nome_const + r" := \[(.*?)\n\]", s, re.S)
    out = []
    for mm in re.finditer(r'\["([^"]+)", Vector3\(([-\d.]+), ([-\d.]+), ([-\d.]+)\)', m.group(1)):
        out.append((mm.group(1), [float(mm.group(2)), float(mm.group(3)), float(mm.group(4))]))
    return out
