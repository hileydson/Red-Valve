extends SkeletonModifier3D

## RESPIRAÇÃO POR CÓDIGO, por cima da pose que a animação deixou (2026-12-07).
##
## O clipe `ajoelhado_ofegante` do fim do Capítulo 4 (o parasita de joelhos na
## grelha da arena 2) arfava com o corpo inteiro e em laço: o tronco pulava na
## emenda e o resto "dançava" — ficava esquisito. Aqui a pose fica PARADA (a do
## fim do `ajoelhar_cansado`) e só o que respira se mexe: o peito sobe e abre,
## os ombros sobem junto, a cabeça compensa um pouco — devagar, pesado, com o
## ritmo variando de leve de um fôlego pro outro.
##
## Os eixos vêm do MUNDO (o lado e a frente do ator) e viram espaço do
## esqueleto aqui, então não importa a convenção de eixo de cada osso do rig.
##
##     var r := RespiracaoOfegante.new()
##     esqueleto.add_child(r)
##     r.preparar(ator.global_basis.x, -ator.global_basis.z)
##     r.forca = 1.0

## 0 = parado (a pose da animação pura), 1 = o fôlego inteiro.
var forca := 0.0
## Fôlegos por segundo (cansado: ~0,5; vai acalmando sozinho até `calma`).
var frequencia := 0.52
var calma := 0.36
## Graus no pico do fôlego.
const PEITO := 2.6
const OMBRO := 3.6
const CABECA := 1.8

## Os ossos de cada parte (o padrão é o rig Mixamo do Maycow; o Jimmy passa
## os dele: spine/chest/upper_chest, neck/head, shoulder.L/R).
var peito_ossos: Array = ["Spine", "Spine01", "Spine1", "Spine02", "Spine2"]
var cabeca_ossos: Array = ["neck", "Head"]
var ombros: Array = ["LeftShoulder", "RightShoulder"]

var _lado := Vector3.RIGHT
var _frente := Vector3.FORWARD
var _fase := 0.0
var _t := 0.0


## `lado` = direita do corpo, `frente` = pra onde o peito aponta (mundo).
func preparar(lado: Vector3, frente: Vector3) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var para := sk.global_basis.inverse()
	_lado = (para * lado).normalized()
	_frente = (para * frente).normalized()


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or forca <= 0.001:
		return
	_t += delta
	frequencia = move_toward(frequencia, calma, delta * 0.012)
	# um fôlego não é igual ao outro: o ritmo oscila devagar
	_fase += delta * TAU * frequencia * (1.0 + 0.12 * sin(_t * 0.37))
	# inspira mais rápido do que solta: a onda sobe ligeiro e desce arrastada
	var u := fposmod(_fase, TAU) / TAU
	var onda := sin(u * PI / 0.42) if u < 0.42 else cos((u - 0.42) / 0.58 * PI * 0.5)
	onda = clampf(onda, 0.0, 1.0) * forca
	var por_osso := deg_to_rad(PEITO) * onda / maxf(1.0, float(peito_ossos.size()) * 0.5)
	for nome in peito_ossos:
		_girar(sk, nome, _lado, -por_osso)
	for nome in cabeca_ossos:
		_girar(sk, nome, _lado, deg_to_rad(CABECA) * onda * 0.5)
	for nome in ombros:
		_subir_ombro(sk, nome, deg_to_rad(OMBRO) * onda)


## Gira o osso em volta de `eixo` (espaço do esqueleto), pelo ponto dele.
func _girar(sk: Skeleton3D, nome: String, eixo: Vector3, angulo: float) -> void:
	var i := sk.find_bone(nome)
	if i < 0 or absf(angulo) < 1e-6:
		return
	var g := sk.get_bone_global_pose(i)
	var novo := Basis(eixo, angulo) * g.basis
	var pai := sk.get_bone_parent(i)
	var base_pai := sk.get_bone_global_pose(pai).basis if pai >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(i, (base_pai.inverse() * novo).get_rotation_quaternion())


## O ombro sobe no plano da frente: o sinal é o que leva a ponta pra cima.
func _subir_ombro(sk: Skeleton3D, nome: String, angulo: float) -> void:
	var i := sk.find_bone(nome)
	if i < 0:
		return
	var g := sk.get_bone_global_pose(i)
	var cima := _lado.cross(_frente).normalized()
	if cima.dot(Vector3.UP) < 0.0:
		cima = -cima
	var osso := g.basis.y.normalized()
	var a := Basis(_frente, angulo) * osso
	var sinal := 1.0 if a.dot(cima) >= osso.dot(cima) else -1.0
	_girar(sk, nome, _frente, angulo * sinal)
