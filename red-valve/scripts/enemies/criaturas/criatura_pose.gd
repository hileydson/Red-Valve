extends SkeletonModifier3D

## A POSE DAS CRIATURAS, montada por código a cada quadro.
##
## As cinco criaturas (Bizentty, Rukist, Barat, Brutoy, Taran) não têm clipe
## nenhum: o .glb delas é só malha + esqueleto (`tools/blender/criaturas/`).
## Inseto de seis patas, bola de vinhas com patas de aranha, rei-polvo sem
## pernas — nenhum retarget de Mixamo serve, e a passada tem de seguir a
## velocidade do corpo de qualquer jeito. Então quem anda, golpeia e respira
## é o script da criatura, que a cada quadro recebe este modifier em
## `dono._posar(pose, dt)` e chama:
##
##   g(osso, eixo, graus)   gira o osso em volta de um eixo do MODELO no
##                          repouso (+X = a esquerda do bicho, +Y = cima,
##                          +Z = a frente). O eixo viaja junto com o pai: girar
##                          a coxa e depois a canela no mesmo eixo dobra a perna
##                          como se espera.
##   d(osso, metros)        desloca o osso (no espaço do modelo).
##   impacto(...)           o tranco de quem leva tiro (volta sozinho).
##
## Ajuda pra quem lê os golpes: girar em +X dobra pra FRENTE/baixo o que aponta
## pra frente; em +Z levanta o que aponta pra ESQUERDA (e abaixa o da direita);
## em +Y vira pra esquerda.
##
## Tudo parte do repouso a cada quadro: não há clipe por baixo, então nada se
## acumula de um quadro pro outro.

var dono: Node = null
## Onde ficaram, DEPOIS da pose, os ossos de `acompanhar` (posição no mundo).
## Fora do modifier o Skeleton3D ainda devolve a pose de antes dele.
var mundo := {}
var acompanhar: PackedStringArray = []

var _ossos := {}
var _rest_g: Array[Basis] = []
var _rest_q: Array[Quaternion] = []
var _rest_p: Array[Vector3] = []
var _pai_g: Array[Basis] = []
var _rot := {}
var _desl := {}
var _trancos: Array = []
var _ultimo_us := 0


func _validar() -> bool:
	var sk := get_skeleton()
	if sk == null:
		return false
	if _ossos.is_empty():
		for i in sk.get_bone_count():
			_ossos[sk.get_bone_name(i)] = i
			var rg := sk.get_bone_global_rest(i)
			_rest_g.append(rg.basis.orthonormalized())
			var rl := sk.get_bone_rest(i)
			_rest_q.append(rl.basis.get_rotation_quaternion())
			_rest_p.append(rl.origin)
			var pai := sk.get_bone_parent(i)
			_pai_g.append(sk.get_bone_global_rest(pai).basis.orthonormalized() if pai >= 0 else Basis.IDENTITY)
	return true


func tem(osso: String) -> bool:
	return _ossos.has(osso)


func g(osso: String, eixo: Vector3, graus: float) -> void:
	if absf(graus) < 0.001:
		return
	var i: int = _ossos.get(osso, -1)
	if i < 0:
		return
	var r := Basis(eixo.normalized(), deg_to_rad(graus))
	_rot[i] = r * (_rot[i] as Basis) if _rot.has(i) else r


func d(osso: String, metros: Vector3) -> void:
	var i: int = _ossos.get(osso, -1)
	if i < 0:
		return
	_desl[i] = (_desl[i] as Vector3) + metros if _desl.has(i) else metros


## O tranco de um tiro: `eixo_mundo` é o eixo do giro no MUNDO.
func impacto(osso: String, eixo_mundo: Vector3, graus: float) -> void:
	if not _validar() or not _ossos.has(osso) or eixo_mundo.length() < 0.01:
		return
	var sk := get_skeleton()
	var eixo := (sk.global_basis.inverse() * eixo_mundo).normalized()
	if _trancos.size() > 10:
		_trancos.pop_front()
	_trancos.append({"osso": osso, "eixo": eixo, "graus": graus, "t": 0.0})


func _process_modification() -> void:
	if not _validar():
		return
	var sk := get_skeleton()
	var agora := Time.get_ticks_usec()
	var dt := clampf(float(agora - _ultimo_us) / 1e6, 0.0, 0.05) if _ultimo_us > 0 else 0.016
	_ultimo_us = agora
	_rot.clear()
	_desl.clear()
	if is_instance_valid(dono) and dono.has_method("_posar"):
		dono._posar(self, dt)
	_aplicar_trancos(dt)
	for i in _rest_q.size():
		if _rot.has(i):
			var bg: Basis = _rest_g[i]
			var local := bg.inverse() * (_rot[i] as Basis) * bg
			sk.set_bone_pose_rotation(i, (_rest_q[i] * local.get_rotation_quaternion()).normalized())
		else:
			sk.set_bone_pose_rotation(i, _rest_q[i])
		if _desl.has(i):
			sk.set_bone_pose_position(i, _rest_p[i] + _pai_g[i].inverse() * (_desl[i] as Vector3))
		else:
			sk.set_bone_pose_position(i, _rest_p[i])
	if not acompanhar.is_empty():
		var xf := sk.global_transform
		for nome in acompanhar:
			var i: int = _ossos.get(nome, -1)
			if i >= 0:
				mundo[nome] = xf * sk.get_bone_global_pose(i).origin


func _aplicar_trancos(dt: float) -> void:
	var fica: Array = []
	for t in _trancos:
		t["t"] = float(t["t"]) + dt
		var k := float(t["t"])
		var forma := (k / 0.06) if k < 0.06 else exp(-(k - 0.06) * 7.0) * cos((k - 0.06) * 9.0)
		if k < 0.7:
			fica.append(t)
			g(String(t["osso"]), t["eixo"], float(t["graus"]) * forma)
	_trancos = fica
