extends SkeletonModifier3D

## POSE DE MÃO FEITA POR CÓDIGO, por cima do clipe das mãos de primeira pessoa
## (`player_cutscene_fp.tscn`).
##
## O esqueleto de cada mão começa no `antebraco` (é a raiz), então mexer nele
## leva a mão inteira junto, e os dedos continuam com a animação do clipe.
## Serve pro que os clipes não têm: as duas palmas se batendo, o amuleto
## deitado na palma, a mão girando devagar pra mostrar a palma.
##
##   giro        torção do antebraço em volta do próprio eixo (rad). Positivo
##               é horário visto pelo Maycow na mão DIREITA e anti-horário na
##               ESQUERDA (`lado` espelha).
##   peso        0 = só o clipe; 1 = o pulso vai pra `alvo_pulso` com a palma
##               virada pra `alvo_palma` (os dois no espaço da CÂMERA).
##
##   balanco    um empurrão pequeno no pulso (espaço da câmera), somado a
##               qualquer pose: é o que a cutscene usa pra mão não ficar
##               parada como foto (respiração).
##
## A mão é filha da câmera: os alvos são da câmera e não andam com ela.

## +1 mão direita, -1 esquerda.
var lado: float = 1.0
var camera: Node3D
var giro: float = 0.0
var peso: float = 0.0
var alvo_pulso: Vector3 = Vector3(0.0, -0.2, -0.45)
var alvo_palma: Vector3 = Vector3(-1.0, 0.0, 0.0)
## Pra onde o antebraço aponta (cotovelo -> pulso, espaço da câmera). ZERO =
## o mais perto possível do clipe.
var direcao_antebraco: Vector3 = Vector3.ZERO
var balanco: Vector3 = Vector3.ZERO
## A palma calculada pelos ossos aponta pro lado certo? (medido: ver
## `normal_da_palma`).
var sinal_da_palma: float = 1.0

## Onde a mão ficou DEPOIS desta pose, no mundo. O Skeleton3D devolve a pose
## de antes do modifier em `get_bone_global_pose`, então quem cola coisa na mão
## (o amuleto na palma, o fogo) lê daqui — de preferência no sinal
## `modification_processed`, que vem logo depois.
var palma_mundo := Vector3.ZERO
var normal_mundo := Vector3.UP
var dedos_mundo := Vector3.FORWARD
var pulso_mundo := Vector3.ZERO
var cotovelo_mundo := Vector3.ZERO
var pontas_mundo := Vector3.ZERO
## Do mindinho pro indicador (o lado do polegar), no mundo.
var lateral_mundo := Vector3.RIGHT

var _ia := -1
var _im := -1
var _indicador := -1
var _mindinho := -1
var _medio := -1


func _validate_bones() -> bool:
	var sk := get_skeleton()
	if sk == null:
		return false
	if _ia < 0:
		_ia = sk.find_bone("antebraco")
		_im = sk.find_bone("mao")
		_indicador = sk.find_bone("indicador_1")
		_mindinho = sk.find_bone("mindinho_1")
		_medio = sk.find_bone("medio_1")
	return _ia >= 0 and _im >= 0 and _indicador >= 0 and _mindinho >= 0 and _medio >= 0


## A normal da palma (espaço do esqueleto), na pose de agora.
func normal_da_palma(sk: Skeleton3D) -> Vector3:
	var w := sk.get_bone_global_pose(_im).origin
	var a := sk.get_bone_global_pose(_indicador).origin
	var b := sk.get_bone_global_pose(_mindinho).origin
	var m := sk.get_bone_global_pose(_medio).origin
	return ((a - b).cross(m - w)).normalized() * sinal_da_palma * lado


## O meio da palma, no espaço do esqueleto.
func meio_da_palma(sk: Skeleton3D) -> Vector3:
	var w := sk.get_bone_global_pose(_im).origin
	var m := sk.get_bone_global_pose(_medio).origin
	return w.lerp(m, 0.55)


func _process_modification() -> void:
	if not _validate_bones():
		return
	var sk := get_skeleton()
	if giro == 0.0 and peso <= 0.0 and balanco == Vector3.ZERO:
		_guardar_pontos(sk, Transform3D.IDENTITY)
		return
	var pa := sk.get_bone_global_pose(_ia)
	var e := pa.origin
	var w := sk.get_bone_global_pose(_im).origin
	var d0 := (w - e).normalized()
	var torcao := Basis(d0, giro * lado) if giro != 0.0 else Basis.IDENTITY
	var final := Transform3D(torcao * pa.basis, e)
	if peso > 0.0 and camera != null:
		var cam_sk := sk.global_transform.affine_inverse() * camera.global_transform
		var alvo := cam_sk * alvo_pulso
		var n0 := torcao * normal_da_palma(sk)
		var n1 := (cam_sk.basis * alvo_palma).normalized()
		# o antebraço fica o mais perto possível de onde está, mas deitado no
		# plano da palma nova
		var ref := d0 if direcao_antebraco == Vector3.ZERO \
			else (cam_sk.basis * direcao_antebraco).normalized()
		var d1 := (ref - n1 * ref.dot(n1)).normalized()
		var f0 := _quadro(d0, n0)
		var f1 := _quadro(d1, n1)
		var r := f1 * f0.inverse()
		var alvo_xf := Transform3D(r * final.basis, alvo - r * (w - e))
		var q0 := final.basis.get_rotation_quaternion()
		var q1 := alvo_xf.basis.get_rotation_quaternion()
		var escala := final.basis.get_scale()
		var q := q0.slerp(q1, clampf(peso, 0.0, 1.0))
		final = Transform3D(Basis(q).scaled(escala), final.origin.lerp(alvo_xf.origin, clampf(peso, 0.0, 1.0)))
	if balanco != Vector3.ZERO and camera != null:
		var cam_base := (sk.global_transform.affine_inverse() * camera.global_transform).basis
		final.origin += cam_base * balanco
	# os pontos leem a pose de ANTES (a do clipe) e aplicam a diferença
	_guardar_pontos(sk, final * pa.affine_inverse())
	sk.set_bone_global_pose(_ia, final)


## Os pontos da mão já com a pose (`delta` leva a pose do clipe pra nova).
func _guardar_pontos(sk: Skeleton3D, delta: Transform3D) -> void:
	var xf := sk.global_transform * delta
	var w := sk.get_bone_global_pose(_im).origin
	var m := sk.get_bone_global_pose(_medio).origin
	var ponta := sk.get_bone_global_pose(sk.find_bone("medio_2")).origin
	pulso_mundo = xf * w
	cotovelo_mundo = xf * sk.get_bone_global_pose(_ia).origin
	palma_mundo = xf * meio_da_palma(sk)
	normal_mundo = (xf.basis * normal_da_palma(sk)).normalized()
	dedos_mundo = (xf.basis * (m - w)).normalized()
	pontas_mundo = xf * ponta
	lateral_mundo = (xf.basis * (sk.get_bone_global_pose(_indicador).origin
		- sk.get_bone_global_pose(_mindinho).origin)).normalized()


static func _quadro(frente: Vector3, normal: Vector3) -> Basis:
	var n := (normal - frente * normal.dot(frente)).normalized()
	return Basis(frente, n, frente.cross(n))
