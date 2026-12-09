extends Node3D

## O VÔMITO da Dona Nice gigante (fase 2, 2026-12-09) — no lugar da bola de
## gosma: um jato grosso que sai da boca dela e começa batendo no chão logo
## embaixo, e vai levantando em direção de onde o Maycow ESTAVA quando ela
## começou (não segue ele). Por onde o jato bate fica poça; quem está no
## caminho toma dano e fica com a tela suja de bile.
##
## Quem cria é o `boss_dona_nice_fase_2.gd` (`_cuspir`): `jorrar(boca, alvo)`
## a cada quadro passa onde a boca está; o rumo e o alcance ficam fixos.

const DURACAO := 1.7
## O jato varre do pé dela (0) até um pouco além de onde ele estava (1).
const ALCANCE_A_MAIS := 1.6
## Quanto o ponto de impacto leva pra começar a andar (o vômito pra baixo).
const SEGURA_EMBAIXO := 0.3
## Tempo de voo de cada gota até o ponto de impacto (define a curva do jato).
const VOO := 0.42
const GRAVIDADE := 9.8
const DANO := 3
const INTERVALO_DANO := 0.35
const RAIO_IMPACTO := 1.0
const RAIO_JATO := 0.55
const PASSO_POCA := 1.3
const COR := Color(0.36, 0.33, 0.13)
const COR_NA_TELA := Color(0.33, 0.31, 0.15)
const SOM_JORRO := "res://assets/sounds/igreja/vomito_jorro.ogg"

var dono: Node = null
## A boca (mundo), atualizada pelo dono enquanto o jato dura.
var boca := Vector3.ZERO

var _rumo := Vector3.FORWARD
var _de := Vector3.ZERO
var _ate := Vector3.ZERO
var _t := 0.0
var _jato: CPUParticles3D
var _respingo: CPUParticles3D
var _som: AudioStreamPlayer3D
var _prox_dano := 0.0
var _ultima_poca := -INF
var _acabou := false


## Começa o jato: `alvo` é onde ele estava no começo do ataque (fixo).
func jorrar(de_boca: Vector3, alvo: Vector3) -> void:
	boca = de_boca
	_rumo = Vector3(alvo.x - de_boca.x, 0.0, alvo.z - de_boca.z)
	var dist := _rumo.length()
	_rumo = _rumo / dist if dist > 0.05 else Vector3.FORWARD
	_de = Vector3(de_boca.x, alvo.y, de_boca.z) + _rumo * 0.35
	_ate = Vector3(alvo.x, alvo.y, alvo.z) + _rumo * ALCANCE_A_MAIS
	_montar()
	global_position = boca
	_som = AudioStreamPlayer3D.new()
	_som.stream = load(SOM_JORRO)
	_som.unit_size = 14.0
	_som.volume_db = 4.0
	add_child(_som)
	_som.play()


func _montar() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COR
	mat.roughness = 0.08
	mat.metallic_specular = 0.7
	mat.emission_enabled = true
	mat.emission = COR * 0.25
	mat.vertex_color_use_as_albedo = true
	var gota := SphereMesh.new()
	gota.radius = 0.07
	gota.height = 0.14
	gota.radial_segments = 6
	gota.rings = 3
	gota.material = mat

	_jato = CPUParticles3D.new()
	_jato.amount = 260
	_jato.lifetime = VOO * 1.6
	_jato.local_coords = false
	_jato.mesh = gota
	_jato.spread = 5.0
	_jato.gravity = Vector3(0.0, -GRAVIDADE, 0.0)
	_jato.scale_amount_min = 0.6
	_jato.scale_amount_max = 1.9
	_jato.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_jato.emission_sphere_radius = 0.09
	var cores := Gradient.new()
	cores.colors = PackedColorArray([COR.lightened(0.15), COR, COR.darkened(0.25)])
	cores.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_jato.color_ramp = cores
	_jato.emitting = false
	add_child(_jato)

	_respingo = CPUParticles3D.new()
	_respingo.amount = 90
	_respingo.lifetime = 0.55
	_respingo.local_coords = false
	_respingo.mesh = gota
	_respingo.direction = Vector3.UP
	_respingo.spread = 70.0
	_respingo.initial_velocity_min = 1.2
	_respingo.initial_velocity_max = 3.2
	_respingo.gravity = Vector3(0.0, -GRAVIDADE, 0.0)
	_respingo.scale_amount_min = 0.4
	_respingo.scale_amount_max = 1.1
	_respingo.top_level = true
	_respingo.emitting = false
	add_child(_respingo)


## O ponto onde o jato bate agora (no chão, entre o pé dela e o alvo).
func _impacto() -> Vector3:
	var k := clampf((_t - SEGURA_EMBAIXO) / maxf(DURACAO - SEGURA_EMBAIXO - 0.15, 0.1), 0.0, 1.0)
	k = ease(k, 0.8)
	return _de.lerp(_ate, k)


func _physics_process(delta: float) -> void:
	if _acabou:
		return
	_t += delta
	global_position = boca
	var p := _impacto()
	# a velocidade que leva a gota da boca até o impacto em VOO segundos
	var v := (p - boca) / VOO + Vector3(0.0, 0.5 * GRAVIDADE * VOO, 0.0)
	_jato.direction = v.normalized()
	_jato.initial_velocity_min = v.length() * 0.94
	_jato.initial_velocity_max = v.length() * 1.04
	_jato.emitting = _t < DURACAO
	_respingo.global_position = p
	_respingo.emitting = _t > VOO * 0.8 and _t < DURACAO + VOO
	if _t > VOO and _t < DURACAO + VOO * 0.5:
		_ferir(p)
		_largar_poca(p)
	if _t > DURACAO + VOO + 0.8:
		_acabou = true
		queue_free()


func _ferir(p: Vector3) -> void:
	if _t < _prox_dano or GlobalEvents.in_cutscene or GlobalEvents.agarrao_rodando:
		return
	var j := get_tree().get_first_node_in_group("player") as Node3D
	if j == null:
		return
	var peito := j.global_position + Vector3(0.0, 0.3, 0.0)
	var no_chao := Vector2(j.global_position.x - p.x, j.global_position.z - p.z).length() < RAIO_IMPACTO
	if not no_chao and _distancia_ao_jato(peito, p) > RAIO_JATO:
		return
	_prox_dano = _t + INTERVALO_DANO
	if j.has_method("take_damage"):
		j.take_damage(DANO)
	_sujar_tela()


## Distância do ponto à curva do jato (amostrada em segmentos).
func _distancia_ao_jato(ponto: Vector3, p: Vector3) -> float:
	var v := (p - boca) / VOO + Vector3(0.0, 0.5 * GRAVIDADE * VOO, 0.0)
	var menor := INF
	var antes := boca
	for i in range(1, 9):
		var s := VOO * i / 8.0
		var agora := boca + v * s + Vector3(0.0, -0.5 * GRAVIDADE * s * s, 0.0)
		menor = minf(menor, Geometry3D.get_closest_point_to_segment(ponto, antes, agora).distance_to(ponto))
		antes = agora
	return menor


func _largar_poca(p: Vector3) -> void:
	var andado := _de.distance_to(p)
	if andado - _ultima_poca < PASSO_POCA:
		return
	_ultima_poca = andado
	if is_instance_valid(dono) and dono.has_method("criar_poca"):
		dono.criar_poca(Vector3(p.x, 0.0, p.z))


func _sujar_tela() -> void:
	var cena := get_tree().get_first_node_in_group("cena_dona_nice")
	if cena == null:
		return
	cena.cor_gosma = COR_NA_TELA
	cena.gosma_na_tela = maxf(float(cena.gosma_na_tela), 0.7)
	var t := cena.create_tween()
	t.tween_interval(0.4)
	t.tween_property(cena, "gosma_na_tela", 0.0, 2.6)
