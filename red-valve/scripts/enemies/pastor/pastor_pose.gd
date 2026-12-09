extends SkeletonModifier3D

## As POSES FEITAS POR CÓDIGO do Pastor Seco, por cima do clipe que estiver
## tocando (o .glb dele não tem sentar, segurar taça nem pegar pelo pescoço).
##
## Cada pose é uma lista de giros em volta de eixos do CORPO (direita, cima,
## frente do personagem) aplicados osso a osso, do pai pro filho, com um peso
## de 0 a 1 — assim o mesmo clipe de pé vira sentado (`sentado`), levantar é
## só o peso descendo, e o braço esquerdo segura a taça (`taca`), estica pra
## pegar o Maycow pelo pescoço (`agarrar`) ou ergue pra arremessar (`lancar`).
##
## E os TRANCOS de quem leva tiro (o mesmo do lekroso): `impacto(osso, eixo,
## graus)` tomba a parte atingida pra trás e ela volta sozinha.
##
## Eixos do corpo: o modelo olha pro +Z do glTF e a esquerda dele é o +X
## (`frente`, `esquerda`, `cima` abaixo são no espaço do ESQUELETO).

var sentado: float = 0.0
var taca: float = 0.0
var agarrar: float = 0.0
var lancar: float = 0.0
## Inclina o tronco pra frente (+) ou pra trás (−), em graus (o rugido, o
## cansaço da fase 3).
var curvar: float = 0.0
## Quanto o quadril desce e recua sentado (metros do MUNDO; ver `_ready` do
## pastor, que mede pelo tamanho dele).
var descida_sentado: float = 0.32
var recuo_sentado: float = 0.36

## [osso, eixo ("d" direita, "c" cima, "f" frente), graus]
const POSE_SENTADO := [
	["LeftUpLeg", "d", 86.0], ["RightUpLeg", "d", 86.0],
	["LeftUpLeg", "c", 9.0], ["RightUpLeg", "c", -9.0],
	["LeftLeg", "d", -84.0], ["RightLeg", "d", -84.0],
	["LeftFoot", "d", -6.0], ["RightFoot", "d", -6.0],
	["Spine02", "d", -10.0], ["Spine", "d", 4.0], ["Head", "d", 10.0],
	# o braço direito apoiado no braço do trono, o machado de pé ao lado
	["RightArm", "f", -14.0], ["RightArm", "d", 26.0], ["RightForeArm", "d", 58.0],
]
## A taça na mão esquerda, na altura do peito, um pouco pra fora.
const POSE_TACA := [
	["LeftArm", "f", 10.0], ["LeftArm", "d", 30.0],
	["LeftForeArm", "d", 92.0], ["LeftForeArm", "c", -22.0],
	["LeftHand", "d", -24.0],
]
## O braço esquerdo esticado pra frente e pra cima: a mão fecha no pescoço de
## quem está a ~1 m na frente dele.
const POSE_AGARRAR := [
	["LeftArm", "d", 112.0], ["LeftArm", "c", -18.0],
	["LeftForeArm", "d", 14.0], ["LeftHand", "d", -20.0],
	["Spine", "d", 6.0],
]
## Ergue a mão esquerda acima da cabeça (de onde a taça é jogada).
const POSE_LANCAR := [
	["LeftArm", "d", 150.0], ["LeftArm", "f", 18.0],
	["LeftForeArm", "d", 30.0],
]

## Onde ficaram (no mundo) a mão esquerda, a direita e a cabeça DEPOIS da pose:
## fora do modifier o Skeleton3D devolve a pose de antes dele (ver o sinal
## `modification_processed`).
var mao_esq_mundo := Vector3.ZERO
## O giro da mão esquerda no mundo, depois da pose (a taça se encaixa por ele).
var mao_esq_base := Basis.IDENTITY
var mao_dir_mundo := Vector3.ZERO
var cabeca_mundo := Vector3.ZERO
var peito_mundo := Vector3.ZERO

# os trancos em andamento: {osso:int, eixo:Vector3 (esqueleto), graus, t}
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


## A parte atingida tomba em volta de `eixo_mundo` e volta em ~0,35 s.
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
	var eixos := {
		"d": Vector3(-1.0, 0.0, 0.0),
		"c": Vector3(0.0, 1.0, 0.0),
		"f": Vector3(0.0, 0.0, 1.0),
	}
	if sentado > 0.001:
		var hips: int = _ossos.get("Hips", -1)
		if hips >= 0:
			var escala := sk.global_basis.get_scale().y
			var pos := sk.get_bone_pose_position(hips)
			# a pose é do pai do quadril (o esqueleto): metros -> unidades dele
			pos += Vector3(0.0, -descida_sentado, -recuo_sentado) / maxf(escala, 1e-5) * sentado
			sk.set_bone_pose_position(hips, pos)
		_aplicar(sk, POSE_SENTADO, sentado, eixos)
	if curvar != 0.0:
		_girar(sk, "Spine01", eixos["d"], curvar * 0.5)
		_girar(sk, "Spine", eixos["d"], curvar * 0.5)
	if taca > 0.001:
		_aplicar(sk, POSE_TACA, taca, eixos)
	if agarrar > 0.001:
		_aplicar(sk, POSE_AGARRAR, agarrar, eixos)
	if lancar > 0.001:
		_aplicar(sk, POSE_LANCAR, lancar, eixos)
	_aplicar_trancos(sk, dt)
	var xf := sk.global_transform
	for par in [["LeftHand", "mao_esq_mundo"], ["RightHand", "mao_dir_mundo"], ["Head", "cabeca_mundo"],
			["Spine", "peito_mundo"]]:
		if _ossos.has(par[0]):
			set(par[1], xf * sk.get_bone_global_pose(int(_ossos[par[0]])).origin)
	if _ossos.has("LeftHand"):
		mao_esq_base = (xf.basis * sk.get_bone_global_pose(int(_ossos["LeftHand"])).basis).orthonormalized()


func _aplicar(sk: Skeleton3D, pose: Array, peso: float, eixos: Dictionary) -> void:
	for g in pose:
		_girar(sk, String(g[0]), eixos[String(g[1])], float(g[2]) * peso)


## Gira o osso `nome` em volta de `eixo` (espaço do esqueleto) pelo próprio
## ponto: o giro é escrito na pose LOCAL dele, convertido pelo pai.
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
		# sobe rápido (0,06 s) e volta devagar, com um tiquinho de passada
		var forma := (k / 0.06) if k < 0.06 else exp(-(k - 0.06) * 7.0) * cos((k - 0.06) * 9.0)
		if k < 0.7:
			fica.append(t)
			var i: int = t["osso"]
			_girar(sk, sk.get_bone_name(i), t["eixo"], float(t["graus"]) * forma)
	_trancos = fica
