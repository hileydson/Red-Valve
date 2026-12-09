extends Node3D

## O JORRO DE SANGUE ÁCIDO que a Dona Nice atira pela perna arrancada (fase 1,
## abaixo de 60% do sangue — ver `perna_arrancada.gd`). Uma bolota de sangue
## quase reta (pouca gravidade) até onde o Maycow ESTAVA no disparo: andando de
## lado, ele escapa. Pegou: dano e a lente da cena suja de sangue com ácido
## escorrendo. Bateu em parede ou chão: espirra ali e some.
##
## Feito todo por código (sem .tscn): `SangueAcido.disparar(...)`.

const Poderes := preload("res://scripts/enemies/pastor/pastor_poderes.gd")

const DANO := 9
const VELOCIDADE := 13.0
const GRAVIDADE := 2.5
## Distância do eixo do corpo do Maycow que conta como acerto.
const RAIO := 0.42
const VIDA_MAXIMA := 3.0
const COR := Color(0.46, 0.02, 0.02)
## O ácido: um brilho amarelado por cima do vermelho.
const COR_ACIDO := Color(0.42, 0.12, 0.0)
## A cor que escorre na lente (a gosma da `igreja_lente`, aqui sangue podre).
const COR_NA_TELA := Color(0.42, 0.05, 0.015)
const SOM_ACERTO := "res://assets/sounds/igreja/gosma_cai.ogg"
const SOM_ESPIRRO := "res://assets/sounds/igreja/gota_impacto.ogg"

var dono: Node3D = null
var _vel := Vector3.ZERO
var _vida := 0.0
var _bola: MeshInstance3D
var _rastro: CPUParticles3D


static func disparar(pai: Node, origem: Vector3, alvo: Vector3, quem: Node3D) -> Node3D:
	var s: Node3D = (load("res://scripts/enemies/dona_nice/sangue_acido.gd") as GDScript).new()
	s.name = "sangue_acido"
	s.set("dono", quem)
	pai.add_child(s)
	s.global_position = origem
	var d := alvo - origem
	var tempo := maxf(d.length() / VELOCIDADE, 0.05)
	# mira reta, com a queda da gravidade compensada
	s.set("_vel", Vector3(d.x / tempo, (d.y + 0.5 * GRAVIDADE * tempo * tempo) / tempo, d.z / tempo))
	return s


func _ready() -> void:
	_bola = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.055
	esfera.height = 0.11
	esfera.radial_segments = 10
	esfera.rings = 5
	_bola.mesh = esfera
	var m := StandardMaterial3D.new()
	m.albedo_color = COR
	m.roughness = 0.08
	m.emission_enabled = true
	m.emission = COR_ACIDO
	m.emission_energy_multiplier = 0.35
	_bola.material_override = m
	_bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bola)
	_rastro = Poderes.particulas(Color(0.45, 0.02, 0.02, 1.0), Color(0.4, 0.3, 0.02, 0.0), 48, 0.45,
		0.03, 0.08, 0.4, false, false)
	_rastro.name = "rastro"
	_rastro.emission_sphere_radius = 0.05
	_rastro.gravity = Vector3(0.0, -6.0, 0.0)
	add_child(_rastro)
	_rastro.emitting = true


func _physics_process(delta: float) -> void:
	_vida += delta
	_vel.y -= GRAVIDADE * delta
	var antes := global_position
	var depois := antes + _vel * delta
	# a bolota se estica no sentido do voo
	if _vel.length_squared() > 0.01:
		_bola.global_basis = _base_do_voo(_vel.normalized())
	var jogador := get_tree().get_first_node_in_group("player") as Node3D
	if jogador and _pega_no(jogador, antes, depois):
		global_position = depois
		_acertou(jogador)
		return
	var fora: Array[RID] = []
	if is_instance_valid(dono) and dono is CollisionObject3D:
		fora.append((dono as CollisionObject3D).get_rid())
	if jogador is CollisionObject3D:
		fora.append((jogador as CollisionObject3D).get_rid())
	var q := PhysicsRayQueryParameters3D.create(antes, depois, 3, fora)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		global_position = r["position"]
		_estourar(r["normal"])
		return
	global_position = depois
	if _vida > VIDA_MAXIMA:
		_estourar(Vector3.UP)


## O corpo dele é um bastão vertical (a origem do jogador fica no meio do
## corpo, ~1 m do chão): acerto = o passo da bolota passou perto do bastão.
func _pega_no(jogador: Node3D, a: Vector3, b: Vector3) -> bool:
	var base := jogador.global_position + Vector3.DOWN * 0.6
	var topo := jogador.global_position + Vector3.UP * 0.75
	for k in 4:
		var p := a.lerp(b, float(k) / 3.0)
		var no_eixo := Geometry3D.get_closest_point_to_segment(p, base, topo)
		if p.distance_to(no_eixo) < RAIO:
			return true
	return false


func _acertou(jogador: Node3D) -> void:
	if not GlobalEvents.in_cutscene and not GlobalEvents.agarrao_rodando:
		if jogador.has_method("take_damage"):
			jogador.call("take_damage", DANO)
		_sujar_tela()
		_som(SOM_ACERTO, randf_range(0.75, 0.9), 4.0)
	_estourar(-_vel.normalized())


## Sangue com ácido na lente: a gosma (que escorre e distorce, como vidro sujo)
## na cor de sangue podre, e um respingo vivo por cima que some antes.
func _sujar_tela() -> void:
	var cena := get_tree().get_first_node_in_group("cena_dona_nice")
	if cena == null:
		return
	cena.set("cor_gosma", COR_NA_TELA)
	cena.set("gosma_na_tela", 0.5)
	cena.set("sangue_na_tela", 0.45)
	var t := cena.create_tween().set_parallel(true)
	t.tween_property(cena, "sangue_na_tela", 0.0, 1.6).set_delay(0.3)
	t.tween_property(cena, "gosma_na_tela", 0.0, 3.4).set_delay(0.6) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _estourar(normal: Vector3) -> void:
	set_physics_process(false)
	_bola.visible = false
	_rastro.emitting = false
	var espirro := Poderes.particulas(Color(0.5, 0.03, 0.02, 1.0), Color(0.35, 0.1, 0.0, 0.0), 26, 0.6,
		0.03, 0.09, 2.6, true, false)
	espirro.emission_sphere_radius = 0.06
	espirro.direction = normal if normal.length_squared() > 0.01 else Vector3.UP
	espirro.spread = 70.0
	espirro.gravity = Vector3(0.0, -9.0, 0.0)
	add_child(espirro)
	espirro.emitting = true
	_som(SOM_ESPIRRO, randf_range(0.8, 1.05), 0.0)
	var t := create_tween()
	t.tween_interval(1.2)
	t.tween_callback(queue_free)


func _som(caminho: String, tom: float, volume: float) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var s := AudioStreamPlayer3D.new()
	s.stream = load(caminho)
	s.pitch_scale = tom
	s.volume_db = volume
	s.unit_size = 8.0
	s.max_distance = 30.0
	add_child(s)
	s.play()


func _base_do_voo(dir: Vector3) -> Basis:
	var b := Basis(Quaternion(Vector3.FORWARD, dir))
	return b * Basis.from_scale(Vector3(1.0, 1.0, 2.2))
