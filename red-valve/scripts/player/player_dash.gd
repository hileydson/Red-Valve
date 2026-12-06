extends Node

const Habilidades := preload("res://scripts/systems/habilidades.gd")

var player: CharacterBody3D

func _ready() -> void:
	player = get_parent()

func dash() -> void:
	var _tween = create_tween()
	if player.trail_particles:
		player.trail_particles.emitting = true
		
	if !player.is_first_person:
		player.smoke_effect.process_mode = Node.PROCESS_MODE_ALWAYS
		player.smoke_effect.speed_scale = 1.0 / 0.2
		player.smoke_effect.play("smoke")
		player.smoke_effect_back.process_mode = Node.PROCESS_MODE_ALWAYS
		player.smoke_effect_back.speed_scale = 1.0 / 0.2
		player.smoke_effect_back.play("smoke")	
		
	player.dash_effect.process_mode = Node.PROCESS_MODE_ALWAYS
	player.dash_effect.pitch_scale = 0.4
	player.dash_effect.play()
	
	var sfx_bus = AudioServer.get_bus_index("SFX")
	var target_bus = sfx_bus if sfx_bus != -1 else 0
	
	var has_pitch = false
	var effect_idx = -1
	for i in range(AudioServer.get_bus_effect_count(target_bus)):
		if AudioServer.get_bus_effect(target_bus, i) is AudioEffectPitchShift:
			has_pitch = true
			effect_idx = i
			break
			
	if not has_pitch:
		var pitch_effect = AudioEffectPitchShift.new()
		AudioServer.add_bus_effect(target_bus, pitch_effect)
		effect_idx = AudioServer.get_bus_effect_count(target_bus) - 1
		
	var effect = AudioServer.get_bus_effect(target_bus, effect_idx) as AudioEffectPitchShift
	
	var audio_tween = create_tween().set_parallel(true)
	audio_tween.tween_property(effect, "pitch_scale", 0.4, 0.1)
	audio_tween.chain().tween_property(effect, "pitch_scale", 1.0, player.DASH_DURATION)
	
	player.dash_effect_particles.emitting = true

	# Mesma leitura de movimento do player.gd: sem o D-pad, que agora é dos
	# atalhos de equipamento.
	var input_dir = Input.get_vector("ui_mover_esquerda", "ui_mover_direita", "ui_mover_cima", "ui_mover_baixo")
	var direction = (player.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction == Vector3.ZERO:
		direction = -player.transform.basis.z
	
	player.dash_direction = direction

	var motion_blur = player.hud_layer.get_node_or_null("MotionBlurOverlay")
	if motion_blur:
		motion_blur.visible = true
		motion_blur.material.set_shader_parameter("blur_strength", 1.0)
		var tween_blur = create_tween().set_parallel(true)
		tween_blur.tween_property(motion_blur.material, "shader_parameter/blur_strength", 0.0, player.DASH_DURATION)
		tween_blur.chain().tween_callback(func(): motion_blur.visible = false)
		
		var camera = player.get_viewport().get_camera_3d()
		if camera:
			var base_fov = camera.fov
			var fov_boost = 6.0 if player.is_first_person else 12.0
			tween_blur.tween_property(camera, "fov", base_fov + fov_boost, player.DASH_DURATION * 0.3).set_trans(Tween.TRANS_SINE)
			tween_blur.tween_property(camera, "fov", base_fov, player.DASH_DURATION * 0.7).set_delay(player.DASH_DURATION * 0.3).set_trans(Tween.TRANS_SINE)
		
	player.is_dashing = true
	# o alcance do dash é atributo físico (`habilidades.gd`)
	player.dash_timer = player.DASH_DURATION * Habilidades.alcance_dash()
	player.dash_cooldown_timer = player.DASH_COOLDOWN

	if player.modelo_visual:
		var tween_scale = create_tween()
		tween_scale.set_speed_scale(1.0 / 0.2) 
		
		var shrink = tween_scale.tween_property(player.modelo_visual, "scale", Vector3(0, 0, 0), 0.17)
		if shrink: shrink.set_trans(Tween.TRANS_SINE)
		
		tween_scale.tween_interval(player.DASH_DURATION)
		
		var grow = tween_scale.tween_property(player.modelo_visual, "scale", Vector3(1, 1, 1), 0.17)
		if grow: grow.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if player.trail_particles:
		player.trail_particles.emitting = true

	GlobalUtils.vibrate_controller(Input, 0.5, 0.2, 0.1)
	GlobalUtils.ativar_camera_lenta_com_fim(0.2, 1.0, false)


# ==============================================================================
# O DASH DE IMPACTO (2026-12-05): a investida que arremessa quem encostar.
# ==============================================================================
const IMPACTO_DANO := 45
const IMPACTO_RAIO := 2.2
const IMPACTO_ARREMESSO := 9.0
const SOM_IMPACTO := "res://assets/sounds/common/explosao.mp3"
const SOM_ARRANQUE := "res://assets/sounds/player/dash_effect.mp3"
var _atropelados: Array = []

func dash_de_impacto() -> void:
	_atropelados.clear()
	dash()
	player.dash_de_impacto_ativo = true
	player.dash_timer = player.DASH_DURATION * Habilidades.alcance_dash() * 1.5
	_som(SOM_ARRANQUE, 2.0, 0.6)
	GlobalUtils.shake_camera(0.25, 0.2)
	GlobalUtils.vibrate_controller(Input, 0.9, 0.6, 0.3)
	_onda(player.global_position + Vector3.UP * 0.2, Color(0.7, 0.35, 1.0), 1.4)


## Chamado a cada quadro do dash de impacto (`player._physics_process`).
func atropelar() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e is CharacterBody3D) or _atropelados.has(e) or not is_instance_valid(e):
			continue
		if e.get("dead") == true or not e.has_method("take_damage"):
			continue
		var rel: Vector3 = (e as Node3D).global_position - player.global_position
		if Vector2(rel.x, rel.z).length() > IMPACTO_RAIO or absf(rel.y) > 2.5:
			continue
		_atropelados.append(e)
		e.take_damage(IMPACTO_DANO)
		_som(SOM_IMPACTO, -2.0, 1.3)
		GlobalUtils.shake_camera(0.3, 0.3)
		GlobalUtils.vibrate_controller(Input, 1.0, 1.0, 0.25)
		_onda((e as Node3D).global_position + Vector3.UP * 0.8, Color(1.0, 0.55, 0.9), 2.2)
		if not is_instance_valid(e) or e.get("dead") == true:
			continue
		var fora := Vector3(rel.x, 0.0, rel.z)
		fora = fora.normalized() if fora.length() > 0.05 else player.dash_direction
		var destino: Vector3 = (e as Node3D).global_position + fora * IMPACTO_ARREMESSO
		# não atravessa parede: o voo para antes do que tiver no caminho
		var q := PhysicsRayQueryParameters3D.create((e as Node3D).global_position + Vector3.UP,
			destino + Vector3.UP, 2)
		var bate := player.get_world_3d().direct_space_state.intersect_ray(q)
		if bate:
			destino = (bate["position"] as Vector3) - fora * 0.8 - Vector3.UP
		var voo := create_tween()
		voo.tween_property(e, "global_position", destino, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _som(caminho: String, volume: float, tom: float) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var a := AudioStreamPlayer.new()
	a.stream = load(caminho)
	a.volume_db = volume
	a.pitch_scale = tom
	player.add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


## Um anel de choque que abre e some.
func _onda(onde: Vector3, cor: Color, raio: float) -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var anel := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.85
	tor.outer_radius = 1.0
	anel.mesh = tor
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = cor
	anel.material_override = mat
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cena.add_child(anel)
	anel.global_position = onde
	anel.scale = Vector3.ONE * 0.3
	var t := anel.create_tween().set_parallel(true)
	t.tween_property(anel, "scale", Vector3(raio, 0.4, raio), 0.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	t.chain().tween_callback(anel.queue_free)

