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
#
# O visual (refeito no mesmo dia: "faça um efeito visual mais legal"):
#   SEGURANDO   anéis roxos se fecham em volta do Maycow, cada vez mais rápido,
#               e uma luz cresce no peito (`carregando`);
#   LARGADA     clarão esférico, onda no chão, coluna de luz, e as linhas de
#               velocidade roxas na tela durante a investida (`_tela_de_impacto`);
#   INVESTIDA   o corpo some no dash: no lugar dele vai um COMETA — um núcleo
#               branco-roxo com luz própria e um rastro de brasas que esfriam;
#   ACERTO      clarão no bicho, onda dupla, um leque de faíscas e tranco.
# Tudo geometria aditiva unshaded (o renderer mobile não tem névoa volumétrica
# nem bloom confiável) e uma luz só por vez.
# ==============================================================================
const IMPACTO_DANO := 45
const IMPACTO_RAIO := 2.2
const IMPACTO_ARREMESSO := 9.0
const SOM_IMPACTO := "res://assets/sounds/common/explosao.mp3"
const SOM_ARRANQUE := "res://assets/sounds/player/dash_effect.mp3"
const COR_IMPACTO := Color(0.72, 0.35, 1.0)
const COR_MIOLO := Color(1.0, 0.85, 1.0)
const RASTRO_A_CADA := 0.025

const SHADER_LINHAS := """
shader_type canvas_item;
uniform float forca = 0.0;
uniform float semente = 0.0;
uniform vec4 cor : source_color = vec4(0.72, 0.35, 1.0, 1.0);
float hash(float n) { return fract(sin(n) * 43758.5453); }
void fragment() {
	vec2 c = SCREEN_UV - 0.5;
	c.x *= 1.7778;
	float r = length(c);
	float ang = atan(c.y, c.x);
	float faixa = floor((ang + 3.14159) / 6.28318 * 110.0);
	float h = hash(faixa * 1.37 + semente);
	float comprimento = mix(0.22, 0.42, hash(faixa + 7.0 + semente));
	float linha = step(0.74, h) * smoothstep(comprimento + 0.08, comprimento + 0.35, r);
	float vinheta = smoothstep(0.3, 0.95, r);
	COLOR = vec4(mix(cor.rgb, vec3(1.0), linha * 0.3), (linha * 0.32 + vinheta * 0.28) * forca);
}
"""

var _atropelados: Array = []
var _carga: Node3D
var _carga_luz: OmniLight3D
var _aneis_carga: Array[MeshInstance3D] = []
var _carga_nucleo: MeshInstance3D
var _cometa: Node3D
var _rastro_t := 0.0
var _tela: CanvasLayer
var _tela_mat: ShaderMaterial


func dash_de_impacto() -> void:
	_atropelados.clear()
	dash()
	player.dash_de_impacto_ativo = true
	player.dash_timer = player.DASH_DURATION * Habilidades.alcance_dash() * 1.5
	_som(SOM_ARRANQUE, 2.0, 0.6)
	GlobalUtils.shake_camera(0.25, 0.2)
	GlobalUtils.vibrate_controller(Input, 0.9, 0.6, 0.3)
	var centro := player.global_position
	var chao := centro + Vector3.DOWN * 0.9
	_onda(chao + Vector3.UP * 0.05, COR_IMPACTO, 3.2)
	_onda(chao + Vector3.UP * 0.05, COR_MIOLO, 1.8, 0.3)
	_clarao(centro, COR_IMPACTO, 2.4, 0.35)
	_coluna(chao)
	_faiscas(centro, -player.dash_direction, 12, COR_IMPACTO)
	_acender_cometa()
	_tela_de_impacto(player.dash_timer + 0.25)


## Enquanto o dash está SEGURADO (antes de a investida sair): `frac` 0..1 é o
## quanto já carregou; negativo apaga.
func carregando(frac: float) -> void:
	if frac < 0.0:
		_apagar_carga()
		return
	if not is_instance_valid(_carga):
		_criar_carga()
	_carga.global_position = player.global_position
	var t := Time.get_ticks_msec() / 1000.0
	for i in _aneis_carga.size():
		var a := _aneis_carga[i]
		# cada anel nasce largo e se fecha no corpo; mais carga, mais rápido
		var f := fposmod(t * (1.6 + 2.4 * frac) + float(i) / float(_aneis_carga.size()), 1.0)
		var r := lerpf(2.4, 0.25, f)
		a.scale = Vector3(r, 1.0, r)
		a.rotation = Vector3(sin(t * 3.1 + i) * 0.7, t * 5.0 + i, cos(t * 2.3 + i) * 0.7)
		(a.material_override as StandardMaterial3D).albedo_color = Color(COR_IMPACTO, f * (0.25 + 0.75 * frac))
	var pulso := 1.0 + 0.15 * sin(t * 30.0)
	_carga_nucleo.scale = Vector3.ONE * (0.15 + 0.35 * frac) * pulso
	(_carga_nucleo.material_override as StandardMaterial3D).albedo_color = Color(COR_MIOLO, 0.35 + 0.6 * frac)
	_carga_luz.light_energy = (0.6 + 3.5 * frac) * pulso


func _criar_carga() -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	_carga = Node3D.new()
	_carga.name = "CargaDoDashDeImpacto"
	cena.add_child(_carga)
	_aneis_carga.clear()
	for i in 3:
		var anel := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.92
		tor.outer_radius = 1.0
		anel.mesh = tor
		anel.material_override = _mat_aditivo(COR_IMPACTO)
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_carga.add_child(anel)
		_aneis_carga.append(anel)
	_carga_nucleo = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	_carga_nucleo.mesh = esfera
	_carga_nucleo.material_override = _mat_aditivo(COR_MIOLO)
	_carga_nucleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_carga.add_child(_carga_nucleo)
	_carga_luz = OmniLight3D.new()
	_carga_luz.light_color = COR_IMPACTO
	_carga_luz.omni_range = 5.0
	_carga_luz.shadow_enabled = false
	_carga.add_child(_carga_luz)


func _apagar_carga() -> void:
	if is_instance_valid(_carga):
		_carga.queue_free()
	_carga = null
	_aneis_carga.clear()


## O cometa: o núcleo que corre no lugar do corpo durante a investida.
func _acender_cometa() -> void:
	_apagar_cometa()
	var cena := get_tree().current_scene
	if cena == null:
		return
	_cometa = Node3D.new()
	_cometa.name = "CometaDoDashDeImpacto"
	cena.add_child(_cometa)
	_cometa.global_position = player.global_position
	for par in [[0.38, COR_MIOLO, 0.95], [0.75, COR_IMPACTO, 0.45]]:
		var bola := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = float(par[0])
		esfera.height = float(par[0]) * 2.0
		bola.mesh = esfera
		bola.material_override = _mat_aditivo(Color(par[1] as Color, float(par[2])))
		bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cometa.add_child(bola)
	var luz := OmniLight3D.new()
	luz.light_color = COR_IMPACTO
	luz.light_energy = 4.0
	luz.omni_range = 6.0
	_cometa.add_child(luz)
	_rastro_t = 0.0


func _apagar_cometa() -> void:
	if is_instance_valid(_cometa):
		var c := _cometa
		var t := c.create_tween().set_parallel(true)
		t.tween_property(c, "scale", Vector3.ONE * 0.05, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(c.queue_free)
	_cometa = null


## O dash de impacto acabou (`player._physics_process`).
func fim_do_impacto() -> void:
	if is_instance_valid(_cometa):
		_clarao(_cometa.global_position, COR_IMPACTO, 1.3, 0.25)
	_apagar_cometa()


## Chamado a cada quadro do dash de impacto (`player._physics_process`).
func atropelar() -> void:
	# o cometa segue o corpo e larga brasas pelo caminho
	if is_instance_valid(_cometa):
		_cometa.global_position = player.global_position
		_rastro_t -= get_physics_process_delta_time()
		if _rastro_t <= 0.0:
			_rastro_t = RASTRO_A_CADA
			_brasa_do_rastro(player.global_position)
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
		var no_bicho := (e as Node3D).global_position + Vector3.UP * 0.8
		var fora := Vector3(rel.x, 0.0, rel.z)
		fora = fora.normalized() if fora.length() > 0.05 else player.dash_direction
		_clarao(no_bicho, COR_MIOLO, 2.2, 0.3)
		_onda(no_bicho, Color(1.0, 0.55, 0.9), 2.6)
		_onda(no_bicho, COR_IMPACTO, 4.0, 0.12)
		_faiscas(no_bicho, fora, 18, COR_MIOLO)
		if is_instance_valid(_tela_mat):
			_tela_mat.set_shader_parameter("forca", 1.0)
		if not is_instance_valid(e) or e.get("dead") == true:
			continue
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


func _mat_aditivo(cor: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.no_depth_test = false
	mat.albedo_color = cor
	return mat


func _efeito(onde: Vector3, malha: Mesh, cor: Color) -> MeshInstance3D:
	var cena := get_tree().current_scene
	if cena == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = _mat_aditivo(cor)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cena.add_child(mi)
	mi.global_position = onde
	return mi


## Um anel de choque que abre e some (`atraso` pra fazer onda dupla).
func _onda(onde: Vector3, cor: Color, raio: float, atraso: float = 0.0) -> void:
	var tor := TorusMesh.new()
	tor.inner_radius = 0.85
	tor.outer_radius = 1.0
	var anel := _efeito(onde, tor, cor)
	if anel == null:
		return
	anel.scale = Vector3.ONE * 0.3
	var mat := anel.material_override as StandardMaterial3D
	var t := anel.create_tween().set_parallel(true)
	t.tween_property(anel, "scale", Vector3(raio, 0.4, raio), 0.4).set_delay(atraso).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.45).set_delay(atraso)
	t.chain().tween_callback(anel.queue_free)


## Uma bola de luz que estoura e some, com uma luz que acompanha.
func _clarao(onde: Vector3, cor: Color, raio: float, dur: float) -> void:
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	var bola := _efeito(onde, esfera, Color(cor, 0.85))
	if bola == null:
		return
	bola.scale = Vector3.ONE * 0.2
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = 6.0
	luz.omni_range = raio * 3.0
	bola.add_child(luz)
	var mat := bola.material_override as StandardMaterial3D
	var t := bola.create_tween().set_parallel(true)
	t.tween_property(bola, "scale", Vector3.ONE * raio, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, dur)
	t.tween_property(luz, "light_energy", 0.0, dur)
	t.chain().tween_callback(bola.queue_free)


## Coluna de luz subindo do chão na largada.
func _coluna(chao: Vector3) -> void:
	var cil := CylinderMesh.new()
	cil.top_radius = 0.55
	cil.bottom_radius = 0.9
	cil.height = 1.0
	cil.cap_top = false
	cil.cap_bottom = false
	var col := _efeito(chao, cil, Color(COR_IMPACTO, 0.6))
	if col == null:
		return
	col.scale = Vector3(1.0, 0.1, 1.0)
	var mat := col.material_override as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var t := col.create_tween().set_parallel(true)
	t.tween_property(col, "scale", Vector3(0.35, 5.0, 0.35), 0.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(col, "global_position:y", chao.y + 2.5, 0.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	t.chain().tween_callback(col.queue_free)


## Um leque de faíscas (lascas de luz que voam e somem), aberto pra `frente`.
func _faiscas(onde: Vector3, frente: Vector3, n: int, cor: Color) -> void:
	for i in n:
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.05, 0.05, randf_range(0.25, 0.6))
		var lasca := _efeito(onde, caixa, Color(cor, 1.0))
		if lasca == null:
			return
		var dir := (frente + Vector3(randf_range(-1, 1), randf_range(-0.3, 1.0), randf_range(-1, 1)) * 0.9).normalized()
		lasca.look_at(onde + dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT)
		var dist := randf_range(1.5, 3.8)
		var dur := randf_range(0.25, 0.45)
		var mat := lasca.material_override as StandardMaterial3D
		var t := lasca.create_tween().set_parallel(true)
		t.tween_property(lasca, "global_position", onde + dir * dist, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(lasca, "scale", Vector3(1, 1, 0.2), dur)
		t.tween_property(mat, "albedo_color:a", 0.0, dur)
		t.chain().tween_callback(lasca.queue_free)


## Uma brasa do rastro do cometa: nasce clara e grande, esfria pro roxo e some.
func _brasa_do_rastro(onde: Vector3) -> void:
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 12
	esfera.rings = 6
	var p := onde + Vector3(randf_range(-0.12, 0.12), randf_range(-0.15, 0.15), randf_range(-0.12, 0.12))
	var brasa := _efeito(p, esfera, Color(COR_MIOLO, 0.7))
	if brasa == null:
		return
	brasa.scale = Vector3.ONE * randf_range(0.7, 1.0)
	var mat := brasa.material_override as StandardMaterial3D
	var t := brasa.create_tween().set_parallel(true)
	t.tween_property(brasa, "scale", Vector3.ONE * 0.08, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(mat, "albedo_color", Color(COR_IMPACTO, 0.0), 0.4)
	t.tween_property(brasa, "global_position:y", p.y + 0.4, 0.4)
	t.chain().tween_callback(brasa.queue_free)


## As linhas de velocidade roxas na tela durante a investida.
func _tela_de_impacto(dur: float) -> void:
	if is_instance_valid(_tela):
		_tela.queue_free()
	_tela = CanvasLayer.new()
	_tela.layer = 60
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_LINHAS
	_tela_mat = ShaderMaterial.new()
	_tela_mat.shader = sh
	_tela_mat.set_shader_parameter("forca", 1.0)
	r.material = _tela_mat
	_tela.add_child(r)
	get_tree().root.add_child(_tela)
	var tela := _tela
	var mat := _tela_mat
	var t := tela.create_tween()
	# as linhas trocam de lugar a cada passo: parecem correr
	t.tween_method(func(k: float) -> void:
		mat.set_shader_parameter("semente", floorf(k * 18.0) * 3.1)
		mat.set_shader_parameter("forca", minf(float(mat.get_shader_parameter("forca")), 1.0 - k * 0.3)),
		0.0, 1.0, dur * 0.7)
	t.tween_method(func(f: float) -> void: mat.set_shader_parameter("forca", f), 0.7, 0.0, dur * 0.3)
	t.tween_callback(tela.queue_free)
