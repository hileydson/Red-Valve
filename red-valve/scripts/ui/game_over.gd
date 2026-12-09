extends CanvasLayer

var shake_intensity: float = 0.0
var noise = FastNoiseLite.new()
var noise_time: float = 0.0
var bg_material: ShaderMaterial
## GLITCH DA MORTE: forte no instante em que ele morre, decaindo até um resto
## que fica tremendo, com picos de vez em quando. O mesmo vale pro texto.
var _glitch_t: float = 0.0
var _glitch_pico: float = 0.0
var _rotulo: Label
## Morte do Maycow normal: segundos (de relógio) em que o mundo segue em câmera
## lenta com o glitch já na tela, antes de congelar. Quem cria o nó preenche;
## 0 = congela na hora (parasita). Assim som, lento e glitch nascem no mesmo
## quadro.
var lento_antes: float = 0.0
const ESCALA_DO_LENTO := 0.22
var _no_lento := false

func _process(delta: float) -> void:
	# o glitch conta em tempo de verdade, com ou sem câmera lenta
	delta /= maxf(Engine.time_scale, 0.01)
	# golpe/agarrão com câmera lenta própria devolvia o tempo a 1 no meio da
	# morte; enquanto o lento durar, quem manda no relógio é o game over
	if _no_lento:
		Engine.time_scale = ESCALA_DO_LENTO
	_glitch_t += delta
	if _glitch_pico > 0.0:
		_glitch_pico = maxf(_glitch_pico - delta * 6.0, 0.0)
	elif randf() < delta * (3.5 if _glitch_t < 3.0 else 1.6):
		_glitch_pico = randf_range(0.5, 1.0)
	var glitch := maxf(1.0 - _glitch_t * 0.9, 0.18) + _glitch_pico * 0.8
	if bg_material:
		bg_material.set_shader_parameter("glitch_amount", clampf(glitch, 0.0, 1.0))
	if is_instance_valid(_rotulo):
		_rotulo.position.x = randf_range(-16.0, 16.0) * _glitch_pico
		_rotulo.position.y = randf_range(-4.0, 4.0) * _glitch_pico
	if shake_intensity > 0:
		noise_time += delta * 30.0 # Velocidade do tremor
		var shake_vec = Vector2(
			noise.get_noise_2d(noise_time, 0.0) * shake_intensity,
			noise.get_noise_2d(0.0, noise_time) * shake_intensity
		)
		offset = shake_vec
		if bg_material:
			var vp_size = get_viewport().get_visible_rect().size
			bg_material.set_shader_parameter("shake_offset", shake_vec / vp_size)
	else:
		offset = Vector2.ZERO
		if bg_material:
			bg_material.set_shader_parameter("shake_offset", Vector2.ZERO)

func _ready() -> void:
	self.layer = 128
	self.process_mode = Node.PROCESS_MODE_ALWAYS

	# Se a morte pegou o jogo em câmera lenta (poder da cogblade, menu radial,
	# impacto), a animação de game over rodaria em slow motion. O som da morte
	# toca sempre na velocidade certa.
	Engine.time_scale = ESCALA_DO_LENTO if lento_antes > 0.0 else 1.0
	_no_lento = lento_antes > 0.0
	AudioServer.playback_speed_scale = 1.0
	
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.1
	
	# 1. Congela o jogo (a morte do Maycow normal congela só depois do lento)
	if not _no_lento:
		_congelar()
	
	# 2. Tela de fundo com shader de derretimento
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	var shader = Shader.new()
	shader.code = """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float melt_amount : hint_range(0.0, 2.0) = 0.0;
uniform vec2 shake_offset = vec2(0.0);
uniform float glitch_amount : hint_range(0.0, 1.0) = 0.0;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV + shake_offset;

	// GLITCH: faixas da tela pulando de lado, linha a linha tremendo e o
	// RGB se separando. O tempo e' embrulhado (mod): hash de seno com TIME
	// grande perde a precisao e vira listra larga.
	float t = mod(TIME, 31.415927);
	float tique = floor(t * 18.0);
	float faixa = floor(uv.y * 28.0);
	float pula = step(1.0 - glitch_amount * 0.5, h(vec2(faixa, tique)));
	uv.x += pula * (h(vec2(faixa, tique + 3.1)) - 0.5) * 0.2 * glitch_amount;
	uv.x += (h(vec2(floor(uv.y * 270.0), tique)) - 0.5) * 0.006 * glitch_amount;

	// Ruído simples para colunas escorrendo
	float col_id = floor(uv.x * 80.0) / 80.0;
	float noise = fract(sin(dot(vec2(col_id, 1.0), vec2(12.9898, 78.233))) * 43758.5453);
	
	float melt = melt_amount * (0.1 + noise * 0.9);
	
	vec2 distorted_uv = vec2(uv.x, uv.y - melt);
	
	if (distorted_uv.y < 0.0) {
		COLOR = vec4(0.2, 0.0, 0.0, 1.0); // Sangue escuro no topo que derreteu
	} else {
		float separa = 0.011 * glitch_amount * (0.4 + pula);
		COLOR = texture(screen_texture, distorted_uv);
		COLOR.r = texture(screen_texture, distorted_uv + vec2(separa, 0.0)).r;
		COLOR.b = texture(screen_texture, distorted_uv - vec2(separa, 0.0)).b;
		COLOR.rgb = mix(COLOR.rgb, vec3(0.5, 0.0, 0.0), melt_amount * 0.7); // Escurece e avermelha
	}

	// blocos corrompidos (vermelho, ciano ou branco) piscando
	vec2 bloco = floor(SCREEN_UV * vec2(24.0, 14.0));
	float sorte = h(bloco + vec2(tique * 0.37, tique * 0.11));
	if (sorte > 1.0 - glitch_amount * 0.05) {
		float qual = h(bloco + 7.0);
		vec3 cor = qual < 0.5 ? vec3(0.85, 0.05, 0.05) : (qual < 0.8 ? vec3(0.1, 0.9, 0.9) : vec3(1.0));
		COLOR.rgb = mix(COLOR.rgb, cor, 0.75);
	}
	// linhas de varredura escurecendo
	COLOR.rgb *= 1.0 - glitch_amount * 0.18 * step(0.5, fract(SCREEN_UV.y * 270.0));
}
"""
	bg_material = ShaderMaterial.new()
	bg_material.shader = shader
	bg.material = bg_material
	
	# 3. Label de Game Over
	var label = Label.new()
	var txt = tr("GAME_OVER_TEXT")
	label.text = txt if txt != "GAME_OVER_TEXT" else "GAME OVER"
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 140)
	
	var custom_font = load("res://assets/fonts/Nosifer-Regular.ttf")
	if custom_font:
		label.add_theme_font_override("font", custom_font)
		
	label.add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 1.0)) # Preta
	label.add_theme_color_override("font_outline_color", Color(0.5, 0.0, 0.0, 1.0)) # Contorno vermelho escuro
	label.add_theme_constant_override("outline_size", 15)
	label.modulate.a = 0.0
	add_child(label)
	_rotulo = label
	
	# 4. Partículas (Gotas de Sangue caindo do texto)
	var particles = CPUParticles2D.new()
	var vp_size = get_viewport().get_visible_rect().size
	particles.position = Vector2(vp_size.x / 2.0, vp_size.y / 2.0 + 30) # Um pouco pra baixo pra encaixar nas letras
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(420, 20)
	particles.direction = Vector2(0, 1)
	particles.spread = 15.0
	particles.gravity = Vector2(0, 600)
	particles.initial_velocity_min = 20.0
	particles.initial_velocity_max = 80.0
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 12.0
	particles.color = Color(0.6, 0.0, 0.0, 1.0)
	particles.amount = 120
	particles.lifetime = 4.0
	particles.modulate.a = 0.0 # Começa invisível
	add_child(particles)
	
	# 5. Animações (Tween)
	# TREMOR DE TELA (Começa forte em 40.0 e vai parando suavemente em 3
	# segundos) — junto do som, inclusive no lento
	shake_intensity = 40.0
	var tremor := create_tween().set_ignore_time_scale(true)
	tremor.tween_property(self, "shake_intensity", 0.0, 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	if _no_lento:
		await get_tree().create_timer(lento_antes, true, false, true).timeout
		_no_lento = false
		Engine.time_scale = 1.0
		_congelar()
		# o tranco de congelar volta a picotar a tela
		_glitch_pico = 1.0
	
	var tween = create_tween().set_parallel(true)
	tween.tween_method(func(val): if bg_material: bg_material.set_shader_parameter("melt_amount", val), 0.0, 1.2, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_property(label, "modulate:a", 1.0, 3.0).set_delay(1.5)
	tween.tween_property(particles, "modulate:a", 1.0, 3.0).set_delay(1.5)
	
	# 6. Esperar a animação principal terminar (6 segundos)
	await tween.finished
	print("Animação de Game Over finalizada.")
	
	var fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 0)
	add_child(fade)
	
	var fade_tween = create_tween()
	fade_tween.tween_property(fade, "color:a", 1.0, 1.5)
	
	await fade_tween.finished
	print("Fade out completo. Voltando ao último save...")
	
	get_tree().paused = false
	# Morrer na arena do amuleto deixava a cena anterior (escondida, mas ainda
	# na árvore) sobrevivendo à troca de cena, junto com a HUD e o sangue dela.
	GlobalUtils.cleanup_gameplay_leftovers()
	# Volta pro último lugar salvo (o mesmo "Carregar" do menu, no slot em
	# jogo). Sem save nenhum, o menu principal.
	if not SaveManager.load_game(SaveManager.current_slot):
		get_tree().change_scene_to_file("res://scenes/configs/main_menu_v2.tscn")
	queue_free()


func _congelar() -> void:
	#sempre sera o maycow da mundo paralelo e nao do mundo real
	GlobalEvents.is_maycow_normal = false
	get_tree().paused = true
