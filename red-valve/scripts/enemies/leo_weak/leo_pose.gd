extends SkeletonModifier3D

## O que o Leo Weaky faz por CÓDIGO em cima do clipe que estiver tocando:
##
## - os TRANCOS de quem leva tiro (o mesmo do lekroso e do Pastor):
##   `impacto(osso, eixo, graus)` tomba a parte atingida e ela volta sozinha;
## - `olhar`: a cabeça (pescoço + cabeça) gira pro Maycow por cima do clipe,
##   com o peso `olhar_peso` — o bicho não tira o olho dele nem pulando;
## - `encolher`: afunda o tronco pra frente (graus), o arrepio antes do bote.
##
## E devolve onde ficaram, DEPOIS da pose, as mãos, a cabeça e o peito (fora
## do modifier o Skeleton3D devolve a pose de antes dele).

var olhar := Vector3.INF
var olhar_peso: float = 0.0
var encolher: float = 0.0

var mao_esq_mundo := Vector3.ZERO
var mao_dir_mundo := Vector3.ZERO
var cabeca_mundo := Vector3.ZERO
var peito_mundo := Vector3.ZERO

var _trancos: Array = []
var _ossos := {}
var _ultimo_us := 0


func _validar() -> bool:
	var sk := get_skeleton()
	if sk == null:
		return false
	if _ossos.is_empty():
		for i in sk.get_bone_count():
			_ossos[sk.get_bone_name(i)] = i
	return true


func impacto(osso: String, eixo_mundo: Vector3, graus: float) -> void:
	if not _validar() or not _ossos.has(osso) or eixo_mundo.length() < 0.01:
		return
	var sk := get_skeleton()
	var eixo := (sk.global_basis.inverse() * eixo_mundo).normalized()
	if _trancos.size() > 10:
		_trancos.pop_front()
	_trancos.append({"osso": int(_ossos[osso]), "eixo": eixo, "graus": graus, "t": 0.0})


func _process_modification() -> void:
	if not _validar():
		return
	var sk := get_skeleton()
	var agora := Time.get_ticks_usec()
	var dt := clampf(float(agora - _ultimo_us) / 1e6, 0.0, 0.05) if _ultimo_us > 0 else 0.016
	_ultimo_us = agora
	if encolher != 0.0:
		# a esquerda dele é o +X do esqueleto: girar em +X tomba pra frente (+Z)
		_girar(sk, "spine", Vector3(1.0, 0.0, 0.0), encolher * 0.6)
		_girar(sk, "upper_chest", Vector3(1.0, 0.0, 0.0), encolher * 0.4)
	if olhar != Vector3.INF and olhar_peso > 0.001:
		_olhar(sk)
	_aplicar_trancos(sk, dt)
	var xf := sk.global_transform
	for par in [["hand.L", "mao_esq_mundo"], ["hand.R", "mao_dir_mundo"], ["head", "cabeca_mundo"],
			["upper_chest", "peito_mundo"]]:
		if _ossos.has(par[0]):
			set(par[1], xf * sk.get_bone_global_pose(int(_ossos[par[0]])).origin)


## Vira o pescoço e a cabeça (meio a meio) pro ponto `olhar`, só na horizontal
## e até 70° pra cada lado: além disso quem vira é o corpo.
func _olhar(sk: Skeleton3D) -> void:
	var cab: int = _ossos.get("head", -1)
	if cab < 0:
		return
	var xf := sk.global_transform
	var de := xf * sk.get_bone_global_pose(cab).origin
	var para := olhar - de
	var frente := xf.basis * Vector3(0.0, 0.0, 1.0)
	para.y = 0.0
	frente.y = 0.0
	if para.length() < 0.1 or frente.length() < 0.01:
		return
	var ang := frente.normalized().signed_angle_to(para.normalized(), Vector3.UP)
	ang = clampf(ang, deg_to_rad(-70.0), deg_to_rad(70.0)) * olhar_peso
	var eixo := (sk.global_basis.inverse() * Vector3.UP).normalized()
	_girar(sk, "neck", eixo, rad_to_deg(ang) * 0.5)
	_girar(sk, "head", eixo, rad_to_deg(ang) * 0.5)


func _girar(sk: Skeleton3D, nome: String, eixo: Vector3, graus: float) -> void:
	if absf(graus) < 0.01 or not _ossos.has(nome):
		return
	var i: int = _ossos[nome]
	var pai := sk.get_bone_parent(i)
	var g_pai := sk.get_bone_global_pose(pai).basis.orthonormalized() if pai >= 0 else Basis.IDENTITY
	var r := Basis(eixo.normalized(), deg_to_rad(graus))
	var local := sk.get_bone_pose_rotation(i)
	var novo := g_pai.inverse() * r * g_pai * Basis(local)
	sk.set_bone_pose_rotation(i, novo.get_rotation_quaternion())


func _aplicar_trancos(sk: Skeleton3D, dt: float) -> void:
	var fica: Array = []
	for t in _trancos:
		t["t"] = float(t["t"]) + dt
		var k := float(t["t"])
		var forma := (k / 0.06) if k < 0.06 else exp(-(k - 0.06) * 7.0) * cos((k - 0.06) * 9.0)
		if k < 0.7:
			fica.append(t)
			var i: int = t["osso"]
			_girar(sk, sk.get_bone_name(i), t["eixo"], float(t["graus"]) * forma)
	_trancos = fica
