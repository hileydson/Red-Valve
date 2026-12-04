extends Node3D

const ViagemPortal := preload("res://scripts/systems/viagem_portal.gd")
const AgarraoRedValve := preload("res://scripts/stages/prolog/agarrao_red_valve.gd")
## Do Capítulo 5 em diante a oficina é outra: a red valve até o Jimmy e a
## conversa depois da arena 3 (ver `capitulo_5_oficina.gd`).
const Capitulo5Oficina := preload("res://scripts/stages/prolog/capitulo_5_oficina.gd")
const FiltroCinema := preload("res://scripts/cutscenes/filtro_cinema.gd")
## Acabamento de cinema do filme da oficina (grade de interior, halacao,
## tremores e claroes). As tarjas ja sao o no' "cutscene" da cena. O
## `agarrao_red_valve` usa o mesmo filtro (pega por `filtro`).
var filtro = null

@onready var camera_oficina: Camera3D = $camera_oficina
@onready var player = $Player
@onready var enemy = $TheCobaltHusker
@onready var pecas = $pecas
@onready var fade = $fade

var look_at_target: Node3D = null
var look_at_offset: Vector3 = Vector3(0, 1.5, 0)
var is_starting: bool = false
var pos_inicial: Vector3 = Vector3.ZERO
var time_passed: float = 0.0

var cutscene_skipped: bool = false
var skip_ui_instance: Node = null

func skip_cutscene() -> void:
	if cutscene_skipped: return
	cutscene_skipped = true
	
	if is_instance_valid(skip_ui_instance):
		skip_ui_instance.queue_free()
		skip_ui_instance = null
		
	# Cria um CanvasLayer temporário com layer alto para cobrir tudo (incluindo textos)
	var skip_fade_canvas = CanvasLayer.new()
	skip_fade_canvas.layer = 200
	var skip_fade_rect = ColorRect.new()
	skip_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	skip_fade_rect.color = Color(0, 0, 0, 0)
	skip_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_fade_canvas.add_child(skip_fade_rect)
	add_child(skip_fade_canvas)
	
	var t = create_tween()
	t.tween_property(skip_fade_rect, "color:a", 1.0, 2.0) # Mais rápido (2s)
	
	var text_layer_node = get_node_or_null("CutsceneTextLayer")
	if is_instance_valid(text_layer_node):
		for child in text_layer_node.get_children():
			if child is Control:
				t.parallel().tween_property(child, "modulate:a", 0.0, 2.0)
				
	await t.finished
	
	# Prepara o fade original para estar totalmente preto antes de remover a tela de skip
	if fade:
		fade.visible = true
		fade.modulate.a = 1.0
		
	skip_fade_canvas.queue_free()
		
	_finalizar_cutscene_tudo()

func _finalizar_cutscene_tudo() -> void:
	look_at_target = null
	Engine.time_scale = 1.0
	_aplicar_pitch_audio_lento(false, 0.1)
	
	# Restaura controles e inteligência artificial
	if player:
		player.visible = true
		player.process_mode = Node.PROCESS_MODE_INHERIT
		var player_cam = player.get_node_or_null("SpringArm3D/camera_third_person")
		if not player_cam:
			player_cam = player.get_node_or_null("Camera3D")
			
		if player_cam:
			player_cam.make_current()
			
		# Nesta luta o Maycow ainda não tem o poder do amuleto: a mão mágica não deve aparecer.
		var hw_magic = player.get_node_or_null("Camera3D/hand_with_magic")
		if hw_magic: hw_magic.visible = false
		var hw_pistol = player.get_node_or_null("Camera3D/hand_with_pistol")
		if hw_pistol: hw_pistol.visible = SaveManager.is_equipped("pistol")
		
		var ctrl_magic = player.get_node_or_null("Camera3D/CanvasLayer/control_magic")
		if ctrl_magic: ctrl_magic.visible = true
		var ctrl_weap = player.get_node_or_null("Camera3D/CanvasLayer/control_weapons")
		if ctrl_weap: ctrl_weap.visible = true
			
	if pecas:
		pecas.process_mode = Node.PROCESS_MODE_INHERIT
		
	var vortex = get_node_or_null("auto_pecas_jimmy/VortexMagico")
	if vortex:
		vortex.visible = true
		
	if enemy:
		enemy.visible = true
		enemy.process_mode = Node.PROCESS_MODE_INHERIT
		# Ativa as faíscas e iluminação do inimigo
		_criar_faiscas_inimigo()
		if enemy.has_node("enemy/OmniLight3D"):
			enemy.get_node("enemy/OmniLight3D").visible = true
		
	var sub = get_node_or_null("CutsceneSubSceneJimmy")
	if is_instance_valid(sub):
		sub.queue_free()
		
	var text_layer_node = get_node_or_null("CutsceneTextLayer")
	if is_instance_valid(text_layer_node):
		text_layer_node.queue_free()
		
	if is_instance_valid(motion_blur_layer):
		motion_blur_layer.queue_free()
		motion_blur_layer = null
	if is_instance_valid(filtro):
		if cutscene_skipped:
			filtro.desligar()
		else:
			filtro.sair(1.2)
	filtro = null
		
	GlobalEvents.in_cutscene = false
	
	var ambient = get_node_or_null("AmbientNoiseSlow")
	if ambient:
		ambient.stream_paused = true
	var battle_song = get_node_or_null("SongFirstBattle")
	if battle_song and not battle_song.playing:
		battle_song.play()
	
	var cutscene_bars = get_node_or_null("cutscene")
	if cutscene_bars:
		cutscene_bars.visible = false
		
	if fade:
		fade.fade_in()
			
	if is_instance_valid(camera_oficina):
		camera_oficina.queue_free()

	_ligar_aura_da_oficina()


## A AURA DA LUTA: uma pele de brasa correndo por todas as paredes da oficina
## por dentro (ver shaders/environment/aura_oficina.gdshader). Entra quando a
## luta com o Husk começa. Vai no `material_overlay`, que nenhuma das malhas
## da oficina usa — o material de cada uma continua o mesmo.
const AURA_SHADER := preload("res://shaders/environment/aura_oficina.gdshader")
var _aura_material: ShaderMaterial

func _ligar_aura_da_oficina() -> void:
	if _aura_material != null:
		return
	var oficina := get_node_or_null("auto_pecas_jimmy")
	if oficina == null:
		return
	_aura_material = ShaderMaterial.new()
	_aura_material.shader = AURA_SHADER
	_aura_material.set_shader_parameter("forca", 0.0)
	var vortice := oficina.get_node_or_null("VortexMagico")
	for no in oficina.find_children("*", "MeshInstance3D", true, false):
		var mi := no as MeshInstance3D
		if vortice and vortice.is_ancestor_of(mi):
			continue
		if mi.material_overlay == null:
			mi.material_overlay = _aura_material
	var t := create_tween()
	t.tween_method(func(v: float): _aura_material.set_shader_parameter("forca", v), 0.0, 1.0, 2.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## A oficina nunca teve Environment próprio: vivia do padrão do projeto, e
## sem Environment a luz ambiente sai da COR DE FUNDO padrão. Quando ela virou
## preta (`default_clear_color`, pra troca de cena não piscar cinza) a oficina
## e a cutscene da chegada ficaram no breu. O ambiente de antes, explícito (o
## cinza 0,3 do padrão do Godot) e um tanto mais — o filtro de cinema "interior"
## da cutscene ainda come quase metade da luz —, fundo preto.
func _ambiente_padrao() -> void:
	if get_viewport().world_3d and get_viewport().world_3d.environment:
		return
	var we := WorldEnvironment.new()
	we.name = "ambiente_padrao"
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.58, 0.54)
	we.environment = env
	add_child(we)


func _ready() -> void:
	_ambiente_padrao()
	if Capitulo5Oficina.assumir(self):
		return
	GlobalUtils.esconder_objetivo()
	GlobalEvents.in_cutscene = true
	SaveManager.save_game()
	GlobalEvents.is_maycow_normal = true
	
	# === 1. PREPARAÇÃO DA CUTSCENE ===
	
	# Usamos process_mode = DISABLED em vez de set_physics_process para ter certeza absoluta 
	# que o player não vai andar, mesmo que os scripts internos dele tentem ligar a física de novo
	if player:
		pass
		#player.process_mode = Node.PROCESS_MODE_DISABLED
	if enemy:
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
		# Configura o inimigo para o modo de arremesso de peças
		var enemy_node = enemy.get_node_or_null("enemy")
		if enemy_node:
			enemy_node.is_ranged_attacker = true
			enemy_node.shoots_fireball = false
			enemy_node.projectile_source = pecas
			enemy_node.ranged_attack_cooldown = 6.0
			enemy_node.attack_damage = 20
	if pecas:
		pecas.process_mode = Node.PROCESS_MODE_DISABLED
		
	if pecas:
		pecas.process_mode = Node.PROCESS_MODE_DISABLED
		
	# A porta red valve leva o Maycow ao inferno 2 no meio do filme (o Husk o
	# arrasta pra lá) e a viagem o devolve aqui: aí o filme segue do Maycow
	# caindo no chão. Pular lá dentro volta direto pra luta.
	var ponto := ViagemPortal.pegar_chegada(scene_file_path)
	if ponto == "cutscene_volta":
		_voltar_do_inferno()
	elif ponto == "cutscene_pular":
		_pular_na_volta()
	else:
		# Inicia o filme
		iniciar_cutscene()


## O que a primeira metade do filme deixou feito antes de a porta abrir: a
## estante arrastada, o portal à mostra.
func _arrastar_estante() -> void:
	var armario = get_node_or_null("portal/armario")
	if armario:
		armario.global_position -= armario.global_transform.basis.x * 1.9


func _voltar_do_inferno() -> void:
	_arrastar_estante()
	_esconder_para_o_filme()
	if is_instance_valid(enemy):
		enemy.visible = true
	var vortex = get_node_or_null("auto_pecas_jimmy/VortexMagico")
	if vortex:
		vortex.visible = true
	iniciar_cutscene_antiga()


func _pular_na_volta() -> void:
	_arrastar_estante()
	cutscene_skipped = true
	_finalizar_cutscene_tudo()

func _criar_faiscas_inimigo() -> void:
	if not enemy: return
	
	var particles = GPUParticles3D.new()
	particles.name = "FireSparks"
	particles.amount = 40
	# Lifetime maior para as partículas durarem mais tempo no ar já que estão lentas
	particles.lifetime = 2.5 
	
	var proc_mat = ParticleProcessMaterial.new()
	proc_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	proc_mat.emission_ring_axis = Vector3(0, 1, 0)
	proc_mat.emission_ring_height = 0.1
	proc_mat.emission_ring_radius = 1.5
	proc_mat.direction = Vector3(0, 1, 0)
	proc_mat.spread = 15.0
	# Velocidade inicial mais baixa para o fogo subir devagarzinho
	proc_mat.initial_velocity_min = 0.5
	proc_mat.initial_velocity_max = 1.5
	# Gravidade puxando pra cima de forma muito suave
	proc_mat.gravity = Vector3(0, 1.0, 0) 
	
	# Tamanho base menor
	proc_mat.scale_min = 0.03
	proc_mat.scale_max = 0.05 # Diminuido
	
	# Curva de escala para diminuir as bolas de fogo no final
	var scale_curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 1.0)) # Nasce no tamanho original (100%)
	scale_curve.add_point(Vector2(1.0, 0.02)) # Morre bem pequena (2%)
	var scale_tex = CurveTexture.new()
	scale_tex.curve = scale_curve
	proc_mat.scale_curve = scale_tex
	
	# Gradiente de cores (Amarelo -> Laranja -> Vermelho -> Transparente)
	var gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.6, 1.0])
	gradient.colors = PackedColorArray([
		Color(1.0, 0.9, 0.5, 1.0),
		Color(1.0, 0.5, 0.0, 1.0),
		Color(1.0, 0.1, 0.0, 1.0),
		Color(1.0, 0.0, 0.0, 0.0)
	])
	
	var grad_tex = GradientTexture1D.new()
	grad_tex.gradient = gradient
	proc_mat.color_ramp = grad_tex
	
	particles.process_material = proc_mat
	
	# Criando a textura circular suave procedural (Bolinha brilhante em vez de quadrado)
	var radial_grad = Gradient.new()
	radial_grad.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	radial_grad.colors = PackedColorArray([Color(1,1,1,1), Color(1,1,1,0.6), Color(1,1,1,0)])
	var spark_tex = GradientTexture2D.new()
	spark_tex.gradient = radial_grad
	spark_tex.fill = GradientTexture2D.FILL_RADIAL
	spark_tex.fill_from = Vector2(0.5, 0.5)
	spark_tex.fill_to = Vector2(1.0, 0.5)
	spark_tex.width = 64
	spark_tex.height = 64
	
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = spark_tex # Aplica a textura de bolinha
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.0)
	mat.emission_energy_multiplier = 3.0
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	
	var mesh = QuadMesh.new()
	mesh.material = mat
	particles.draw_pass_1 = mesh
	
	# Adiciona no inimigo, posicionado nos pés dele
	enemy.add_child(particles)
	particles.position = Vector3(0, 0.05, 0)

func _process(delta: float) -> void:
	# Mantém a mão em primeira pessoa (hand_with_magic) sempre invisível durante toda a
	# cutscene, mesmo que algum outro sistema (equipamento, combate) tente reexibi-la
	# no meio do caminho — os `visible = false` pontuais espalhados pela cutscene não
	# sobrevivem a isso sozinhos.
	if GlobalEvents.in_cutscene and is_instance_valid(player):
		var hw_magic = player.get_node_or_null("Camera3D/hand_with_magic")
		if hw_magic and hw_magic.visible:
			hw_magic.visible = false

	time_passed += delta
	var active_cam = get_viewport().get_camera_3d()
	if active_cam:
		active_cam.h_offset = sin(time_passed * 2.0) * 0.04
		active_cam.v_offset = cos(time_passed * 2.5) * 0.04
		
		# Trava absoluta e agressiva nos primeiros segundos para evitar pulos de tela (Frame 0 glitch)
		if is_starting:
			active_cam.global_position = pos_inicial
			if look_at_target:
				active_cam.look_at(look_at_target.global_position + look_at_offset, Vector3.UP)
			return
			
		# A câmera sempre olha fixamente para o alvo atual
		if look_at_target:
			active_cam.look_at(look_at_target.global_position + look_at_offset, Vector3.UP)
		
	# Avança as animações manualmente já que os scripts e físicas estão pausados
	if player and player.process_mode == Node.PROCESS_MODE_DISABLED:
		# Player se move em velocidade normal (idle)
		var pt1 = player.get_node_or_null("maycow_lopes_normal/AnimationTree")
		var pt2 = player.get_node_or_null("maycow_lopes/AnimationTree")
		if pt1 and pt1.active: pt1.advance(delta)
		if pt2 and pt2.active: pt2.advance(delta)
		
	if enemy and enemy.process_mode == Node.PROCESS_MODE_DISABLED:
		# Inimigo se move em câmera lenta (15% da velocidade)
		var et = enemy.get_node_or_null("enemy/enemy_model/AnimationTree")
		if et and et.active: et.advance(delta * 0.15)

var motion_blur_layer: CanvasLayer = null
var motion_blur_overlay: ColorRect = null
var motion_blur_mat: ShaderMaterial = null
var slow_mo_audio_player: AudioStreamPlayer = null
var pitch_effect: AudioEffectPitchShift = null

func _aplicar_pitch_audio_lento(lento: bool, duracao: float = 1.0) -> void:
	var target_bus = AudioServer.get_bus_index("Master")
	pitch_effect = null
	for i in AudioServer.get_bus_effect_count(target_bus):
		var eff = AudioServer.get_bus_effect(target_bus, i)
		if eff is AudioEffectPitchShift:
			pitch_effect = eff
			break
			
	if not pitch_effect:
		pitch_effect = AudioEffectPitchShift.new()
		AudioServer.add_bus_effect(target_bus, pitch_effect)
		
	var target_pitch = 0.45 if lento else 1.0
	var audio_tween = create_tween().set_ignore_time_scale(true)
	audio_tween.tween_property(pitch_effect, "pitch_scale", target_pitch, duracao)
	
	if lento:
		if not slow_mo_audio_player:
			slow_mo_audio_player = AudioStreamPlayer.new()
			var sound = load("res://assets/sounds/player/dash_effect.mp3")
			if sound:
				slow_mo_audio_player.stream = sound
				slow_mo_audio_player.pitch_scale = 0.35
				slow_mo_audio_player.volume_db = 3.0
				add_child(slow_mo_audio_player)
		if slow_mo_audio_player:
			slow_mo_audio_player.play()

func _setup_motion_blur() -> void:
	if is_instance_valid(motion_blur_layer): return
	motion_blur_layer = CanvasLayer.new()
	motion_blur_layer.layer = 110
	add_child(motion_blur_layer)
	
	var back_buffer = BackBufferCopy.new()
	back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	motion_blur_layer.add_child(back_buffer)

	motion_blur_overlay = ColorRect.new()
	motion_blur_overlay.name = "MotionBlurOverlay"
	motion_blur_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	motion_blur_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	motion_blur_overlay.visible = false
	
	var blur_shader = Shader.new()
	blur_shader.code = """
	shader_type canvas_item;
	uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
	uniform float blur_strength = 0.0;
	
	void fragment() {
		vec2 center = vec2(0.5, 0.5);
		vec2 uv = SCREEN_UV;
		vec2 dir = center - uv;
		vec4 c = texture(screen_texture, uv);
		c += texture(screen_texture, uv + dir * blur_strength * 0.05);
		c += texture(screen_texture, uv + dir * blur_strength * 0.10);
		c += texture(screen_texture, uv + dir * blur_strength * 0.15);
		c += texture(screen_texture, uv + dir * blur_strength * 0.20);
		c += texture(screen_texture, uv + dir * blur_strength * 0.25);
		c += texture(screen_texture, uv + dir * blur_strength * 0.30);
		c += texture(screen_texture, uv + dir * blur_strength * 0.35);
		COLOR = c / 8.0;
	}
	"""
	motion_blur_mat = ShaderMaterial.new()
	motion_blur_mat.shader = blur_shader
	motion_blur_mat.set_shader_parameter("blur_strength", 0.0)
	motion_blur_overlay.material = motion_blur_mat
	motion_blur_layer.add_child(motion_blur_overlay)

func _ativar_motion_blur(ativar: bool) -> void:
	if motion_blur_overlay:
		motion_blur_overlay.visible = ativar

func iniciar_cutscene() -> void:
	if not enemy or not player:
		return
	_esconder_para_o_filme()
	enemy.visible = false
	var vortex = get_node_or_null("auto_pecas_jimmy/VortexMagico")
	if vortex:
		vortex.visible = false
	_iniciar_cutscene_com_camera()


## Player e mãos escondidos, barras de cinema e o "segure pra pular".
func _esconder_para_o_filme() -> void:
	_setup_motion_blur()
	if not player:
		return
	# Esconde o player, inimigo e vortex temporariamente
	player.visible = false
	if is_instance_valid(player):
		var hw_magic = player.get_node_or_null("Camera3D/hand_with_magic")
		if hw_magic: hw_magic.visible = false
		var hw_pistol = player.get_node_or_null("Camera3D/hand_with_pistol")
		if hw_pistol: hw_pistol.visible = false
		
		var ctrl_magic = player.get_node_or_null("Camera3D/CanvasLayer/control_magic")
		if ctrl_magic: ctrl_magic.visible = false
		var ctrl_weap = player.get_node_or_null("Camera3D/CanvasLayer/control_weapons")
		if ctrl_weap: ctrl_weap.visible = false
		
	# Barra da cutscene
	var cutscene_bars = get_node_or_null("cutscene")
	if cutscene_bars:
		cutscene_bars.visible = true
	_ligar_filtro()
		
	# Instancia o UI de Skip
	var skip_layer = CanvasLayer.new()
	skip_layer.layer = 155
	skip_layer.name = "skip_layer"
	var skip_ui = load("res://scripts/ui/skip_cutscene_ui.gd").new()
	skip_layer.add_child(skip_ui)
	add_child(skip_layer)
	skip_ui_instance = skip_layer
	skip_ui.skipped.connect(skip_cutscene)


func _ligar_filtro() -> void:
	if is_instance_valid(filtro):
		return
	filtro = FiltroCinema.criar(self, "interior", -1)
	# a oficina ja balanca a camera (h_offset no _process): o filtro so' completa
	filtro.mao = 0.6
	filtro.entrar(1.2, 0.0)


func _iniciar_cutscene_com_camera() -> void:
	var vortex = get_node_or_null("auto_pecas_jimmy/VortexMagico")
	var camera_inicio = get_node_or_null("portal/camera_inicio_cutscene")
	
	if not camera_inicio:
		iniciar_cutscene_antiga()
		return
		
	camera_inicio.make_current()
	look_at_target = null
	if filtro:
		filtro.atmosfera(camera_inicio, "poeira")
	
	# Camada de texto
	var text_layer = CanvasLayer.new()
	text_layer.layer = 120
	text_layer.name = "CutsceneTextLayer"
	add_child(text_layer)
	
	var label = Label.new()
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_constant_override("outline_size", 6)
	label.modulate.a = 0.0
	text_layer.add_child(label)
	
	
	await get_tree().create_timer(0.2).timeout
	if cutscene_skipped: return
	
	# Frase 1
	label.text = tr("OFICINA_FALA_1")
	var t1 = create_tween()
	t1.tween_property(label, "modulate:a", 1.0, 0.8)
	
	# Inclinada suave na rotacao pra esquerda
	var t_rot = create_tween()
	t_rot.tween_property(camera_inicio, "rotation:y", camera_inicio.rotation.y + deg_to_rad(15.0), 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	await t1.finished
	if cutscene_skipped: return
	await get_tree().create_timer(2.2).timeout # Total ~3 seconds
	if cutscene_skipped: return
	
	var t2 = create_tween()
	t2.tween_property(label, "modulate:a", 0.0, 0.8)
	await t2.finished
	if cutscene_skipped: return
	
	# Rodando a camera para a porta/portal no final do cenario
	var vortex_pos = Vector3.ZERO
	var portal_rv = get_node_or_null("portal/portal_red_valve")
	if portal_rv:
		vortex_pos = portal_rv.global_position
	elif vortex:
		vortex_pos = vortex.global_position
	else:
		var p = get_node_or_null("portal")
		if p: vortex_pos = p.global_position
		
	var dummy_rot = Camera3D.new()
	add_child(dummy_rot)
	dummy_rot.global_transform = camera_inicio.global_transform
	dummy_rot.look_at(vortex_pos + Vector3(0, 1.4, 0), Vector3.UP)
	var target_quat = dummy_rot.global_transform.basis.get_rotation_quaternion()
	dummy_rot.queue_free()
	
	var start_quat = camera_inicio.global_transform.basis.get_rotation_quaternion()
	var turn_tween = create_tween()
	turn_tween.tween_method(func(t: float):
		if is_instance_valid(camera_inicio):
			camera_inicio.global_transform.basis = Basis(start_quat.slerp(target_quat, t))
	, 0.0, 1.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await turn_tween.finished
	if cutscene_skipped: return
	
	# Olhar para a esquerda e para a direita (mais rapidamente)
	var look_tween = create_tween()
	look_tween.tween_property(camera_inicio, "rotation_degrees:y", camera_inicio.rotation_degrees.y + 15.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	look_tween.tween_property(camera_inicio, "rotation_degrees:y", camera_inicio.rotation_degrees.y - 15.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	look_tween.tween_property(camera_inicio, "rotation_degrees:y", camera_inicio.rotation_degrees.y, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await look_tween.finished
	if cutscene_skipped: return
	
	# Mover devagar simulando caminhada (head bobbing)
	var dir_to_vortex = (vortex_pos - camera_inicio.global_position).normalized()
	var dist_to_vortex = camera_inicio.global_position.distance_to(vortex_pos)
	var target_pos = camera_inicio.global_position + dir_to_vortex * (dist_to_vortex - 2.0)
	
	var move_duration = 9.0
	if filtro:
		filtro.mao = 1.3
	var move_tween = create_tween().set_parallel(true)
	move_tween.tween_property(camera_inicio, "global_position:x", target_pos.x, move_duration).set_trans(Tween.TRANS_LINEAR)
	move_tween.tween_property(camera_inicio, "global_position:z", target_pos.z, move_duration).set_trans(Tween.TRANS_LINEAR)
	
	var bob_tween = create_tween().set_loops(int(move_duration / 1.8))
	var base_y = camera_inicio.global_position.y
	bob_tween.tween_property(camera_inicio, "global_position:y", base_y + 0.15, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob_tween.tween_callback(func():
		if player:
			var p = player.get_node_or_null("sounds/Passos__")
			if p:
				p.pitch_scale = randf_range(0.85, 1.15)
				p.play()
	)
	bob_tween.tween_property(camera_inicio, "global_position:y", base_y, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob_tween.tween_callback(func():
		if player:
			var p = player.get_node_or_null("sounds/Passos__")
			if p:
				p.pitch_scale = randf_range(0.85, 1.15)
				p.play()
	)
	
	await move_tween.finished
	if cutscene_skipped: return
	bob_tween.kill() # Para o balanço
	if filtro:
		filtro.mao = 0.6
	
	# Ajusta Y para garantir que fica reto após caminhar
	var adjust_tween = create_tween()
	adjust_tween.tween_property(camera_inicio, "global_position:y", base_y, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# Parado de frente pra porta, mostra o texto imediatamente após chegar
	await get_tree().create_timer(0.1).timeout
	if cutscene_skipped: return
	

	label.text = tr("OFICINA_FALA_2")
	var t3 = create_tween()
	t3.tween_property(label, "modulate:a", 1.0, 0.8)
	
	var back_duration = 1.8
	var back_pos = camera_inicio.global_position - dir_to_vortex * 1.5
	
	var move_back_tween = create_tween().set_parallel(true)
	move_back_tween.tween_property(camera_inicio, "global_position:x", back_pos.x, back_duration).set_trans(Tween.TRANS_LINEAR)
	move_back_tween.tween_property(camera_inicio, "global_position:z", back_pos.z, back_duration).set_trans(Tween.TRANS_LINEAR)
	
	var bob_back = create_tween().set_loops(2)
	bob_back.tween_property(camera_inicio, "global_position:y", base_y + 0.12, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob_back.tween_callback(func():
		if player:
			var p = player.get_node_or_null("sounds/Passos__")
			if p:
				p.pitch_scale = randf_range(0.85, 1.15)
				p.play()
	)
	bob_back.tween_property(camera_inicio, "global_position:y", base_y, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob_back.tween_callback(func():
		if player:
			var p = player.get_node_or_null("sounds/Passos__")
			if p:
				p.pitch_scale = randf_range(0.85, 1.15)
				p.play()
	)
	
	await t3.finished
	if cutscene_skipped: return
	await get_tree().create_timer(2.2).timeout
	if cutscene_skipped: return
	
	var t4 = create_tween()
	t4.tween_property(label, "modulate:a", 0.0, 0.5)
	await t4.finished
	if cutscene_skipped: return
	
	await get_tree().create_timer(0.3).timeout
	if cutscene_skipped: return
	
	label.text = tr("OFICINA_FALA_3")
	var t5 = create_tween()
	t5.tween_property(label, "modulate:a", 1.0, 0.8)
	
	var look_down_up = create_tween()
	var base_x_rot = camera_inicio.rotation_degrees.x
	look_down_up.tween_property(camera_inicio, "rotation_degrees:x", base_x_rot - 10.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	look_down_up.tween_property(camera_inicio, "rotation_degrees:x", base_x_rot, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	await t5.finished
	if cutscene_skipped: return
	await get_tree().create_timer(2.5).timeout
	if cutscene_skipped: return
	
	var t6 = create_tween()
	t6.tween_property(label, "modulate:a", 0.0, 0.8)
	await t6.finished
	if cutscene_skipped: return
	
	# Escurece a tela para o evento de arrastar estante
	if fade:
		fade.fade_out()
	await get_tree().create_timer(2.0).timeout
	if cutscene_skipped: return
	
	# Placeholder de Áudio de Móvel Arrastando
	var temp_audio = AudioStreamPlayer.new()
	temp_audio.stream = load("res://assets/sounds/player/dash_effect.mp3") 
	temp_audio.volume_db = 15.0
	temp_audio.pitch_scale = 0.3
	add_child(temp_audio)
	temp_audio.play()
	if filtro:
		# no escuro so' se ouve e se sente: o tremor continua quando a tela volta
		filtro.tremer(0.5, 0.35)
		filtro.som_grave(0.6)
	
	# Move a estante revelando o portal
	_arrastar_estante()
	
	await get_tree().create_timer(1.5).timeout
	if cutscene_skipped: return
	if is_instance_valid(temp_audio):
		temp_audio.queue_free()
		
	# Tela volta, mostrando portal revelado
	if fade:
		fade.fade_in()
	if filtro:
		# a red valve aparece: a lente vaza o brilho dela e esquenta
		filtro.pulso("halation", 0.9, 3.0)
		filtro.ajustar("halation", 0.45, 2.5)
		filtro.ajustar("luz_tint", Color(1.0, 0.78, 0.60), 2.5)
	await get_tree().create_timer(2.0).timeout
	if cutscene_skipped: return
	
	# Anda em direção ao portal revelado (zoom um pouco menor e gira um pouco pra direita)
	var t_final_move = create_tween().set_parallel(true)
	var p_final = camera_inicio.global_position + dir_to_vortex * 0.7
	t_final_move.tween_property(camera_inicio, "global_position", p_final, 3.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t_final_move.tween_property(camera_inicio, "rotation_degrees:y", camera_inicio.rotation_degrees.y - 6.0, 3.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# Usa finished para o tween que roda por último (eles tem mesma duração)
	t_final_move.chain().tween_callback(func(): pass) # Apenas para o await funcionar melhor caso precise
	await t_final_move.finished
	if cutscene_skipped: return
	
	# Escurece novamente pra iniciar a cutscene antiga
	if fade:
		fade.fade_out()
	await get_tree().create_timer(2.0).timeout
	if cutscene_skipped: return
	
	# --- NOVA SUB-SCENE ---
	var sub_scene_res = load("res://scenes/stages/prolog/cutscene_sub_scene_portal_jimmy.tscn")
	if sub_scene_res:
		var sub_scene = sub_scene_res.instantiate()
		sub_scene.name = "CutsceneSubSceneJimmy"
		add_child(sub_scene)
		
		var sub_cam = sub_scene.get_node_or_null("Camera3D")
		if sub_cam:
			sub_cam.current = true
			
		if fade:
			fade.fade_in()
			
		_ativar_motion_blur(true)
		if motion_blur_mat:
			motion_blur_mat.set_shader_parameter("blur_strength", 0.3)
		if filtro and sub_cam:
			filtro.devolver_foco()
			filtro.atmosfera(sub_cam, "brasas", 40)
			
		# A porta abre, o Husk estica a mão, pega o Maycow pelo pescoço e o
		# arrasta pra dentro: a viagem vai ao inferno 2 e volta por
		# `_voltar_do_inferno` (ver `agarrao_red_valve.gd`).
		var agarrao = AgarraoRedValve.new()
		agarrao.name = "agarrao_red_valve"
		add_child(agarrao)
		await agarrao.rodar(self, sub_scene)
		return
	# --- FIM NOVA SUB-SCENE ---
		
	# Restaura elementos ocultos
	if is_instance_valid(enemy):
		enemy.visible = true
	if is_instance_valid(player):
		player.visible = true
		var hw_magic = player.get_node_or_null("Camera3D/hand_with_magic")
		if hw_magic: hw_magic.visible = false
		var hw_pistol = player.get_node_or_null("Camera3D/hand_with_pistol")
		if hw_pistol: hw_pistol.visible = false
	if is_instance_valid(vortex):
		vortex.visible = true
	
	if is_instance_valid(text_layer):
		text_layer.queue_free()
		
	if is_instance_valid(camera_inicio):
		camera_inicio.current = false
		camera_inicio.clear_current()
		
	await get_tree().process_frame
	if cutscene_skipped: return
	
	# Transição pra cutscene antiga abrindo do preto
	if fade:
		fade.fade_in()
		
	iniciar_cutscene_antiga()

func _disparar_relampago_sub_scene() -> void:
	var flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var canvas = CanvasLayer.new()
	canvas.layer = 150
	canvas.add_child(flash_rect)
	add_child(canvas)
	
	var t = create_tween()
	t.tween_property(flash_rect, "color:a", 0.6, 0.04)
	t.tween_property(flash_rect, "color:a", 0.1, 0.03)
	t.tween_property(flash_rect, "color:a", 0.8, 0.06)
	t.tween_property(flash_rect, "color:a", 0.0, 0.2)
	
	t.tween_callback(func():
		if is_instance_valid(canvas):
			canvas.queue_free()
	)

func iniciar_cutscene_antiga() -> void:
	if cutscene_skipped: return
	
	if not enemy or not player:
		return
		
	# Muta o noise e toca a musica de batalha
	var ambient = get_node_or_null("AmbientNoiseSlow")
	if ambient:
		ambient.stream_paused = true
	var battle_song = get_node_or_null("SongFirstBattle")
	if battle_song:
		battle_song.play()
		
	# Instancia o filtro de Motion Blur
	_setup_motion_blur()
	
	# Esconde o player para o modo primeira pessoa inicial
	player.visible = false
	
	# Camada de texto cinematográfica
	var text_layer = CanvasLayer.new()
	text_layer.layer = 120
	text_layer.name = "CutsceneTextLayer"
	add_child(text_layer)
	
	var label = Label.new()
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_constant_override("outline_size", 6)
	label.modulate.a = 0.0
	text_layer.add_child(label)
		
	var enemy_pos = enemy.global_position
	var player_pos = player.global_position
	
	var player_forward = -player.global_transform.basis.z.normalized()
	var player_right = player.global_transform.basis.x.normalized()
	if player_forward.length() < 0.1: player_forward = Vector3.FORWARD
	if player_right.length() < 0.1: player_right = Vector3.RIGHT
	
	# Liga as faíscas do inimigo e a iluminação
	_criar_faiscas_inimigo()
	if enemy.has_node("enemy/OmniLight3D"):
		enemy.get_node("enemy/OmniLight3D").visible = true
	var vortex = get_node_or_null("auto_pecas_jimmy/VortexMagico")
	if vortex:
		vortex.visible = true
	
	# ---------------------------------------------------------
	# FASE 0: Posicionamento Imediato no Boss (Antes do clarear)
	# ---------------------------------------------------------
	var dir_to_player = (player_pos - enemy_pos).normalized()
	if dir_to_player.length() < 0.1: dir_to_player = Vector3.BACK
	
	pos_inicial = enemy_pos + (dir_to_player * 1.0) + Vector3(0, 1.5, 0)
	
	look_at_target = enemy
	look_at_offset = Vector3(0, 1.5, 0)
	
	camera_oficina.current = true
	camera_oficina.global_position = pos_inicial
	camera_oficina.look_at(enemy_pos + look_at_offset, Vector3.UP)
	camera_oficina.make_current()
	
	is_starting = true
	await get_tree().create_timer(0.4).timeout
	if cutscene_skipped: return
	is_starting = false
	
	# ---------------------------------------------------------
	# FASE 1: Arremesso em 1ª Pessoa (Voo + Inclinação fluida para o piso no final do arremesso)
	# ---------------------------------------------------------
	_ativar_motion_blur(true)
	_aplicar_pitch_audio_lento(true, 0.5)
	Engine.time_scale = 0.12
	if filtro:
		# camera lenta = o mundo perde a cor e a lente entorta
		filtro.mao = 0.0
		filtro.ajustar("saturation", 0.55, 0.6)
		filtro.ajustar("aberration", 0.006, 0.6)
		filtro.ajustar("vignette_amount", 0.7, 0.6)
	
	var landing_pos = player_pos + Vector3(0, 0.3, 0)
	# Olha intensamente para baixo, quase reto para o piso
	var floor_look_target = landing_pos + (player_forward * 0.05) + Vector3(0, -2.0, 0)
	
	# Translação da câmera (arremesso)
	var throw_tween = create_tween().set_parallel(true).set_ignore_time_scale(true)
	throw_tween.tween_property(camera_oficina, "global_position", landing_pos, 3.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	if motion_blur_mat:
		motion_blur_mat.set_shader_parameter("blur_strength", 1.4)
		var blur_tween = create_tween().set_ignore_time_scale(true)
		blur_tween.tween_property(motion_blur_mat, "shader_parameter/blur_strength", 0.0, 3.5).set_trans(Tween.TRANS_SINE)
	
	# Nos últimos 1.2s do arremesso (aproximação do chão), desliga a trava no inimigo e inclina suavemente para o piso
	await get_tree().create_timer(2.3, true, false, true).timeout
	if cutscene_skipped: return
	look_at_target = null
	
	var dummy_floor = Camera3D.new()
	add_child(dummy_floor)
	dummy_floor.global_position = landing_pos
	dummy_floor.look_at(floor_look_target, Vector3.UP)
	var floor_target_quat = dummy_floor.global_transform.basis.get_rotation_quaternion()
	dummy_floor.queue_free()
	
	var start_floor_quat = camera_oficina.global_transform.basis.get_rotation_quaternion()
	var tilt_floor_tween = create_tween().set_ignore_time_scale(true)
	tilt_floor_tween.tween_method(func(t: float):
		camera_oficina.global_transform.basis = Basis(start_floor_quat.slerp(floor_target_quat, t))
	, 0.0, 1.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	await throw_tween.finished
	if cutscene_skipped: return
	
	# Restaura velocidade e desliga o blur no baque exato do chão
	Engine.time_scale = 1.0
	_ativar_motion_blur(false)
	_aplicar_pitch_audio_lento(false, 1.0)
	if filtro:
		# o baque: a cor volta de uma vez, junto com a dor
		filtro.aplicar_preset("interior", 0.4)
		filtro.impacto(1.0, Color(1.0, 0.92, 0.85), true)
		filtro.mao = 1.0
	
	# ---------------------------------------------------------
	# FASE 2: Balança a cabeça no chão (Sem subir a posição!)
	# ---------------------------------------------------------
	camera_oficina.global_position = landing_pos
	camera_oficina.look_at(floor_look_target, Vector3.UP)
	
	var head_shake_tween = create_tween()
	head_shake_tween.tween_property(camera_oficina, "rotation:z", deg_to_rad(14.0), 0.25)
	head_shake_tween.tween_property(camera_oficina, "rotation:z", deg_to_rad(-14.0), 0.3)
	head_shake_tween.tween_property(camera_oficina, "rotation:z", deg_to_rad(8.0), 0.25)
	head_shake_tween.tween_property(camera_oficina, "rotation:z", deg_to_rad(-8.0), 0.25)
	head_shake_tween.tween_property(camera_oficina, "rotation:z", 0.0, 0.25)
	await head_shake_tween.finished
	if cutscene_skipped: return
	
	# Pausa de impacto no chão
	await get_tree().create_timer(0.8).timeout
	if cutscene_skipped: return
	
	# ---------------------------------------------------------
	# FASE 3: Olha pra frente BEM DEVAGAR em direção ao inimigo (Permanecendo no chão, sem subir!)
	# ---------------------------------------------------------
	look_at_target = null
	var enemy_look_target = enemy_pos + Vector3(0, 1.5, 0)
	
	var dummy_ground_look = Camera3D.new()
	add_child(dummy_ground_look)
	dummy_ground_look.global_position = landing_pos
	dummy_ground_look.look_at(enemy_look_target, Vector3.UP)
	var ground_look_quat = dummy_ground_look.global_transform.basis.get_rotation_quaternion()
	dummy_ground_look.queue_free()
	
	var start_enemy_quat = camera_oficina.global_transform.basis.get_rotation_quaternion()
	var turn_to_enemy_tween = create_tween()
	turn_to_enemy_tween.tween_method(func(t: float):
		camera_oficina.global_transform.basis = Basis(start_enemy_quat.slerp(ground_look_quat, t))
	, 0.0, 1.0, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await turn_to_enemy_tween.finished
	if cutscene_skipped: return
	
	look_at_target = enemy
	look_at_offset = Vector3(0, 1.5, 0)
	if filtro:
		filtro.foco(camera_oficina, landing_pos.distance_to(enemy_look_target) + 1.5, 8.0, 0.05)
	await get_tree().create_timer(0.8).timeout
	if cutscene_skipped: return
	
	# ---------------------------------------------------------
	# FASE 4: Frase "O que acabou de acontecer?" (E aguarda sumir)
	# ---------------------------------------------------------
	label.text = tr("OFICINA_FALA_4")
	
	var label_in_tween = create_tween()
	label_in_tween.tween_property(label, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	await label_in_tween.finished
	if cutscene_skipped: return
	
	await get_tree().create_timer(2.0).timeout
	if cutscene_skipped: return
	
	var label_out_tween = create_tween()
	label_out_tween.tween_property(label, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	await label_out_tween.finished
	if cutscene_skipped: return
	
	# Somente depois de sumir a frase!
	await get_tree().create_timer(0.5).timeout
	if cutscene_skipped: return
	
	# ---------------------------------------------------------
	# FASE 5: Câmera que roda o inimigo e se aproxima
	# ---------------------------------------------------------
	player.visible = true
	if is_instance_valid(player):
		var hw_magic = player.get_node_or_null("Camera3D/hand_with_magic")
		if hw_magic: hw_magic.visible = false
		var hw_pistol = player.get_node_or_null("Camera3D/hand_with_pistol")
		if hw_pistol: hw_pistol.visible = false
	
	var start_orbit_radius = 4.0
	var end_orbit_radius = 1.2
	var orbit_center = enemy_pos + Vector3(0, 1.5, 0)
	var dir_enemy_to_player = (player_pos - enemy_pos).normalized()
	var base_angle = atan2(dir_enemy_to_player.x, dir_enemy_to_player.z)
	
	look_at_target = null
	
	_ativar_motion_blur(true)
	if motion_blur_mat:
		motion_blur_mat.set_shader_parameter("blur_strength", 0.0)
		var blur_tween = create_tween()
		blur_tween.tween_property(motion_blur_mat, "shader_parameter/blur_strength", 1.5, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		blur_tween.tween_property(motion_blur_mat, "shader_parameter/blur_strength", 0.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		blur_tween.tween_callback(func(): _ativar_motion_blur(false))
	
	if filtro:
		filtro.foco(camera_oficina, start_orbit_radius + 1.0, 6.0, 0.06)
		filtro.pulso("borrao_radial", 0.3, 3.0)
	var orbit_tween = create_tween()
	orbit_tween.tween_method(func(progress: float):
		var angle = base_angle + (progress * TAU * 0.75)
		var current_radius = lerp(start_orbit_radius, end_orbit_radius, progress)
		var cam_pos = orbit_center + Vector3(sin(angle) * current_radius, 0.3, cos(angle) * current_radius)
		camera_oficina.global_position = cam_pos
		camera_oficina.look_at(orbit_center, Vector3.UP)
	, 0.0, 1.0, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	await orbit_tween.finished
	if cutscene_skipped: return
	
	# Transita da órbita para a frente do player
	look_at_target = player
	look_at_offset = Vector3(0, 0.4, 0)
	
	var frontal_pos = player_pos + Vector3(0, 0.4, 0) + (player_forward * 1.5)
	if filtro:
		filtro.foco(camera_oficina, 2.5, 5.0, 0.06)
	var reveal_tween = create_tween().set_parallel(true)
	reveal_tween.tween_property(camera_oficina, "global_position", frontal_pos, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reveal_tween.tween_property(camera_oficina, "fov", 45.0, 1.5).set_trans(Tween.TRANS_SINE)
	await reveal_tween.finished
	if cutscene_skipped: return
	
	await get_tree().create_timer(1.0).timeout
	if cutscene_skipped: return
	
	# ---------------------------------------------------------
	# FASE 6: Fim do Filme (Fade Out e retoma controle)
	# ---------------------------------------------------------
	if fade:
		fade.fade_out()
		await get_tree().create_timer(1.5).timeout
	if cutscene_skipped: return
		
	if is_instance_valid(skip_ui_instance):
		skip_ui_instance.queue_free()
		skip_ui_instance = null
		
	_finalizar_cutscene_tudo()
