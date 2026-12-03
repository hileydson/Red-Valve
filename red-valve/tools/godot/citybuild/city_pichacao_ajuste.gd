extends RefCounted

## Ultima conferencia da etapa 09: cada rabisco de parede tem de estar COLADO
## numa face de verdade da malha, com a tinta inteira em cima dela.
##
## As duas fontes de lugar da etapa erram de jeitos diferentes:
##
##   * no muro, a conferencia das pontas era o grid de 1 m de `CityMapa`. Numa
##     quina a ponta cai na celula do muro de travessa e passa — o rabisco
##     sobra para fora da quina, no ar;
##   * na fachada, o lugar vem da caixa do `houses.json`, que nem sempre bate
##     com a malha: ha' rabisco de pe' no gramado a 1,7 m da parede.
##
## Aqui a conferencia e' contra os TRIANGULOS da cidade, e so' dos cantos da
## TINTA (o recorte do atlas tem borda transparente). Canto de baixo sem
## parede conta como enterrado se a parede continua logo acima (o terreno nao
## entra na lista). Canto escondido atras de outra parede tambem fica: nao se
## ve'. O que sobra solto e' encostado na parede de tras, deslizado ao longo
## da face ou encolhido; se nada disso couber, sai (2026-12-03).

const CELULA := 2.0

var _tris: Array = []
var _grade: Dictionary = {}
var _caixas: Dictionary = {}

var movidos := 0
var encolhidos := 0
var encostados := 0
var tirados := 0


func _k(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELULA), floori(z / CELULA))


## Junta as faces em pe' de tudo que tem malha embaixo de `raiz`, em
## coordenadas de `origem` (o espaco das transformadas dos rabiscos).
func juntar(raiz: Node, origem: Node3D, pular: Node = null) -> int:
	var inv := origem.global_transform.affine_inverse()
	var pilha: Array[Node] = [raiz]
	while not pilha.is_empty():
		var n: Node = pilha.pop_back()
		for c in n.get_children():
			if c != pular:
				pilha.append(c)
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var xf := inv * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nr := PackedVector3Array()
			if arr[Mesh.ARRAY_NORMAL] != null:
				nr = arr[Mesh.ARRAY_NORMAL]
			var idx := PackedInt32Array()
			if arr[Mesh.ARRAY_INDEX] != null:
				idx = arr[Mesh.ARRAY_INDEX]
			var cont := idx.size() if not idx.is_empty() else v.size()
			for i in range(0, cont - 2, 3):
				var i0 := idx[i] if not idx.is_empty() else i
				var i1 := idx[i + 1] if not idx.is_empty() else i + 1
				var i2 := idx[i + 2] if not idx.is_empty() else i + 2
				var a := xf * v[i0]
				var b := xf * v[i1]
				var c := xf * v[i2]
				var cruz := (b - a).cross(c - a)
				if cruz.length() < 0.002:
					continue
				# winding horario: o produto vetorial vem ao contrario; a normal
				# da malha so' desempata o sinal
				var n3 := -cruz.normalized()
				if nr.size() > i2 and n3.dot(xf.basis * (nr[i0] + nr[i1] + nr[i2])) < 0.0:
					n3 = -n3
				if absf(n3.y) > 0.4:
					continue
				var t := _tris.size()
				_tris.append([a, b, c, n3])
				var k0 := _k(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
				var k1 := _k(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
				for ix in range(k0.x, k1.x + 1):
					for iz in range(k0.y, k1.y + 1):
						_grade.get_or_add(Vector2i(ix, iz), []).append(t)
	return _tris.size()


## Confere (e conserta) a lista {xf, uv, cor} de um atlas de parede.
func ajustar(lista: Array, atlas: Image) -> Array:
	var saida: Array = []
	for it in lista:
		var w: Transform3D = it["xf"]
		var cx := _caixa_tinta(atlas, it["uv"])
		if _cabe(w, cx) or not _solto(w, cx):
			saida.append(it)
			continue
		var novo := _consertar(w, cx)
		if novo == Transform3D():
			tirados += 1
			continue
		var c: Dictionary = it.duplicate()
		c["xf"] = novo
		saida.append(c)
	return saida


func resumo() -> String:
	return "ajuste de parede: %d deslizados, %d encolhidos, %d encostados, %d tirados" % [
		movidos, encolhidos, encostados, tirados]


func _consertar(w: Transform3D, cx: Rect2) -> Transform3D:
	var qn := w.basis.z.normalized()
	var tang := Vector3.UP.cross(qn).normalized()
	var larg := w.basis.x.length()
	var recuos := [0.0]
	var fundo := _fundo(w.origin, qn)
	if fundo < 3.0:
		recuos.append(fundo - 0.06)
	for recuo in recuos:
		for esc in [1.0, 0.85, 0.7]:
			var ws := w
			ws.basis = Basis(w.basis.x * esc, w.basis.y * esc, w.basis.z)
			ws.origin = w.origin - qn * recuo
			var passo := 0.0
			while passo <= larg * 1.2:
				for sinal in ([1.0] if passo == 0.0 else [1.0, -1.0]):
					var wt := ws
					wt.origin = ws.origin + tang * passo * sinal
					if _cabe(wt, cx):
						if recuo > 0.0:
							encostados += 1
						elif esc < 1.0:
							encolhidos += 1
						else:
							movidos += 1
						return wt
				passo += 0.05
	return Transform3D()


## Retangulo da TINTA dentro do quad (coordenadas locais -0,5..0,5). O UV 0,0
## do QuadMesh e' o canto de cima-esquerda.
func _caixa_tinta(img: Image, uv: Color) -> Rect2:
	if _caixas.has(uv):
		return _caixas[uv]
	var w := img.get_width()
	var h := img.get_height()
	var x0 := int(uv.r * w)
	var y0 := int(uv.g * h)
	var x1 := int((uv.r + uv.b) * w) - 1
	var y1 := int((uv.g + uv.a) * h) - 1
	var mx := x1
	var my := y1
	var bx := x0
	var by := y0
	for y in range(y0, y1 + 1, 2):
		for x in range(x0, x1 + 1, 2):
			if img.get_pixel(x, y).a > 0.16:
				mx = mini(mx, x)
				bx = maxi(bx, x)
				my = mini(my, y)
				by = maxi(by, y)
	var r := Rect2(-0.25, -0.25, 0.5, 0.5)
	if bx > mx and by > my:
		var lx0 := float(mx - x0) / float(x1 - x0) - 0.5
		var lx1 := float(bx - x0) / float(x1 - x0) - 0.5
		var ly0 := 0.5 - float(by - y0) / float(y1 - y0)
		var ly1 := 0.5 - float(my - y0) / float(y1 - y0)
		r = Rect2(lx0, ly0, lx1 - lx0, ly1 - ly0)
	_caixas[uv] = r
	return r


## 0 = sem face; 1 = em cima de face virada pro mesmo lado; 2 = atras de uma.
func _coberto(p: Vector3, qn: Vector3) -> int:
	var r := 0
	for t in _grade.get(_k(p.x, p.z), []):
		var tri: Array = _tris[t]
		var n3: Vector3 = tri[3]
		if n3.dot(qn) < 0.85:
			continue
		var a: Vector3 = tri[0]
		var d := (p - a).dot(n3)
		if d < -0.8 or d > 0.22:
			continue
		var q := p - n3 * d
		var v0: Vector3 = (tri[1] as Vector3) - a
		var v1: Vector3 = (tri[2] as Vector3) - a
		var v2 := q - a
		var d00 := v0.dot(v0)
		var d01 := v0.dot(v1)
		var d11 := v1.dot(v1)
		var d20 := v2.dot(v0)
		var d21 := v2.dot(v1)
		var den := d00 * d11 - d01 * d01
		if absf(den) < 1e-9:
			continue
		var bv := (d11 * d20 - d01 * d21) / den
		var bw := (d00 * d21 - d01 * d20) / den
		var tol := 0.03 / sqrt(maxf(d00, d11))
		if bv >= -tol and bw >= -tol and bv + bw <= 1.0 + tol:
			if d >= -0.06:
				return 1
			r = 2
	return r


func _ok_canto(p: Vector3, qn: Vector3, de_baixo: bool) -> bool:
	if _coberto(p, qn) != 0:
		return true
	if de_baixo:
		for k in range(1, 13):
			if _coberto(p + Vector3.UP * 0.1 * float(k), qn) != 0:
				return true
	return false


## Distancia do primeiro triangulo pelo raio `p + dir * t`, t em (0,02, ate).
## `mesmo_lado` filtra as faces viradas pra `qn`.
func _raio(p: Vector3, dir: Vector3, ate: float, qn: Vector3, mesmo_lado: bool) -> float:
	var melhor := INF
	var vistos := {}
	for k in int(ate) + 1:
		var amostra := p + dir * float(k)
		for t in _grade.get(_k(amostra.x, amostra.z), []):
			if vistos.has(t):
				continue
			vistos[t] = true
			var tri: Array = _tris[t]
			if mesmo_lado and (tri[3] as Vector3).dot(qn) < 0.85:
				continue
			var a: Vector3 = tri[0]
			var e1: Vector3 = (tri[1] as Vector3) - a
			var e2: Vector3 = (tri[2] as Vector3) - a
			var h := dir.cross(e2)
			var det := e1.dot(h)
			if absf(det) < 1e-8:
				continue
			var f := 1.0 / det
			var sv := p - a
			var u := f * sv.dot(h)
			if u < 0.0 or u > 1.0:
				continue
			var q := sv.cross(e1)
			var v := f * dir.dot(q)
			if v < 0.0 or u + v > 1.0:
				continue
			var dist := f * e2.dot(q)
			if dist > 0.02 and dist < ate and dist < melhor:
				melhor = dist
	return melhor


func _tapado(p: Vector3, qn: Vector3) -> bool:
	return _raio(p, qn, 5.0, qn, false) < INF


## Primeira face virada pro mesmo lado atras do ponto (ate' 3 m).
func _fundo(p: Vector3, qn: Vector3) -> float:
	var d := _raio(p, -qn, 3.0, qn, true)
	return d if d > 0.12 else _raio(p - qn * 0.12, -qn, 3.0, qn, true) + 0.12


func _cantos(w: Transform3D, cx: Rect2) -> Array:
	var r: Array = []
	for sx in [cx.position.x, cx.end.x]:
		for sy in [cx.position.y, cx.end.y]:
			r.append([w * Vector3(sx, sy, 0.0), sy == cx.position.y])
	return r


func _cabe(w: Transform3D, cx: Rect2) -> bool:
	var qn := w.basis.z.normalized()
	for c in _cantos(w, cx):
		if not _ok_canto(c[0], qn, c[1]):
			return false
	return true


## Algum canto de tinta no ar e a' vista (nem na parede nem tapado)?
func _solto(w: Transform3D, cx: Rect2) -> bool:
	var qn := w.basis.z.normalized()
	for c in _cantos(w, cx):
		if not _ok_canto(c[0], qn, c[1]) and not _tapado(c[0], qn):
			return true
	return false
