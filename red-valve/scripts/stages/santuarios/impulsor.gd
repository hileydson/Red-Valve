extends Node3D

## O IMPULSOR DOS SANTUÁRIOS (2026-12-10): o disco no chão que joga o Maycow
## pra outra plataforma — o "jump pad" do Doom. Na forja é uma boca de
## fornalha soprando, na torre uma bobina que descarrega, no poço um gêiser de
## ar gelado.
##
## Pisou no disco: o Maycow sobe num arco até `ate` (a câmera vai junto, ele
## não comanda nada no ar) e cai em pé lá. Com uma emboscada correndo no
## santuário ele não sopra (`bloqueado`).
##
## Quem monta: `santuario.gd`, com os dados do .json (`impulsores`).

const DURACAO := 1.0
const RAIO := 0.95
const SOM := "res://assets/sounds/cenarios/vento_tempestade.ogg"

var ate := Vector3.ZERO
var altura := 3.0
var cor := Color(1.0, 0.5, 0.15)
var bloqueado := false

var _ocupado := false
var _area: Area3D
var _jato: CPUParticles3D
var _luz: OmniLight3D
var _som: AudioStreamPlayer3D
var _mat: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = cor
	_mat.emission_enabled = true
	_mat.emission = cor
	_mat.emission_energy_multiplier = 2.0
	var disco := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = RAIO
	cil.bottom_radius = RAIO * 1.1
	cil.height = 0.12
	cil.radial_segments = 18
	disco.mesh = cil
	disco.material_override = _mat
	disco.position = Vector3.UP * 0.06
	add_child(disco)
	var aro := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = RAIO * 1.05
	tor.outer_radius = RAIO * 1.35
	aro.mesh = tor
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.25, 0.22, 0.2)
	ferro.metallic = 0.7
	aro.material_override = ferro
	aro.position = Vector3.UP * 0.08
	add_child(aro)
	_jato = CPUParticles3D.new()
	_jato.amount = 40
	_jato.lifetime = 1.0
	_jato.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_jato.emission_sphere_radius = RAIO * 0.7
	_jato.direction = Vector3.UP
	_jato.spread = 8.0
	_jato.gravity = Vector3.ZERO
	_jato.initial_velocity_min = 3.0
	_jato.initial_velocity_max = 5.5
	_jato.scale_amount_min = 0.5
	_jato.scale_amount_max = 1.2
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(cor, 0.9), Color(cor.lightened(0.4), 0.0)])
	_jato.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.vertex_color_use_as_albedo = true
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.billboard_keep_scale = true
	q.material = pm
	_jato.mesh = q
	_jato.position = Vector3.UP * 0.15
	add_child(_jato)
	_luz = OmniLight3D.new()
	_luz.light_color = cor
	_luz.light_energy = 1.8
	_luz.omni_range = 5.0
	_luz.position = Vector3.UP * 0.8
	add_child(_luz)
	_som = AudioStreamPlayer3D.new()
	if ResourceLoader.exists(SOM):
		_som.stream = load(SOM)
	_som.volume_db = -4.0
	_som.unit_size = 5.0
	_som.max_distance = 30.0
	add_child(_som)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.monitorable = false
	var fa := CollisionShape3D.new()
	var ci := CylinderShape3D.new()
	ci.radius = RAIO
	ci.height = 1.6
	fa.shape = ci
	fa.position = Vector3.UP * 0.8
	_area.add_child(fa)
	add_child(_area)
	_area.body_entered.connect(_pisou)


func _process(delta: float) -> void:
	_t += delta
	var vivo := not bloqueado
	_jato.emitting = vivo
	_mat.emission_energy_multiplier = (2.0 + sin(_t * 5.0) * 0.6) if vivo else 0.3
	_luz.light_energy = 1.8 if vivo else 0.3


func _pisou(corpo: Node3D) -> void:
	if _ocupado or bloqueado or not corpo.is_in_group("player") or GlobalEvents.in_cutscene:
		return
	_lancar(corpo as CharacterBody3D)


func _lancar(player: CharacterBody3D) -> void:
	_ocupado = true
	if _som.stream:
		_som.play()
	GlobalUtils.vibrate_controller(null, 0.5, 0.4, 0.3)
	var de := player.global_position
	var para := ate + Vector3.UP * 1.0
	var topo := maxf(de.y, para.y) + altura
	var meio := Vector3((de.x + para.x) * 0.5, topo, (de.z + para.z) * 0.5)
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	var t := create_tween()
	t.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(func(k: float) -> void:
		if not is_instance_valid(player):
			return
		var a := de.lerp(meio, k)
		var b := meio.lerp(para, k)
		player.global_position = a.lerp(b, k), 0.0, 1.0, DURACAO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		if is_instance_valid(player):
			player.velocity = Vector3.ZERO
			player.set_physics_process(true)
		GlobalUtils.shake_camera(0.15, 0.25)
		await get_tree().create_timer(0.6, false).timeout
		_ocupado = false)
