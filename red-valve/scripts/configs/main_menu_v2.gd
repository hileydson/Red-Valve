extends Node3D

@onready var new_game: Button = $UI/Control/VBoxContainer/new_game
@onready var load_btn: Button = $UI/Control/VBoxContainer/load
@onready var ashen: AudioStreamPlayer = $AshenSerenity

var input_locked: bool = true

var old_film_layer: CanvasLayer = null
var amulet_node: Node3D = null
var amulet_spin_velocity: float = 0.3
# Painel de slots criado em _show_slots_menu. Guardado aqui em vez de ser
# procurado por nome: um painel recem-fechado ainda ocupa o nome "SlotsPanel"
# ate o fim do quadro, entao get_node() podia devolver o painel ja liberado.
var slots_panel: Control = null

const PARASITE_FIRE_SCENE := preload("res://scenes/effects/parasite_fire.tscn")

@export_group("Fogo do Parasita")
@export var fogo_osso_inicio: String = "LeftArm"
@export var fogo_osso_fim: String = "LeftHand"
@export var fogo_raio_braco: float = 0.0
@export var fogo_tamanho_chama: float = 1.0
@export_range(0.0, 1.0) var fogo_opacidade_chama: float = 0.3
## No menu o Maycow fica em plano fechado e parado, entao a crosta de lava da
## gameplay (crust_opacity 0.7 / lava 1.5) grita demais: o braco vira um bloco
## vermelho. Aqui ela e so uma insinuacao por cima da pele.
@export_range(0.0, 1.0) var fogo_crosta_opacidade: float = 0.16
@export var fogo_lava_intensidade: float = 0.65
@export var fogo_luz_energia: float = 0.7


func _process(delta: float) -> void:
	if input_locked:
		var focused = get_viewport().gui_get_focus_owner()
		if focused:
			focused.release_focus()
	if amulet_node:
		amulet_node.rotation.y += amulet_spin_velocity * delta
		# Desacelera suavemente de volta para a velocidade base (0.3)
		amulet_spin_velocity = lerp(amulet_spin_velocity, 0.3, delta * 4.0)

func _setup_old_film_filter() -> void:
	old_film_layer = CanvasLayer.new()
	old_film_layer.layer = 0
	add_child(old_film_layer)
	
	var back_buffer = BackBufferCopy.new()
	back_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	old_film_layer.add_child(back_buffer)
	
	var film_rect = ColorRect.new()
	film_rect.name = "OldFilmOverlay"
	film_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	film_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var shader_code: String = """
	shader_type canvas_item;

	uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
	uniform float sepia_amount : hint_range(0.0, 1.0) = 0.35;
	uniform float grain_amount : hint_range(0.0, 1.0) = 0.18;
	uniform float scratch_amount : hint_range(0.0, 1.0) = 0.35;
	uniform float vignette_amount : hint_range(0.0, 1.0) = 0.65;
	uniform float flicker_amount : hint_range(0.0, 1.0) = 0.08;

	float rand(vec2 co) {
		return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
	}

	void fragment() {
		// O TIME conta desde que o jogo abriu (ate' 3600 s). Voltando ao menu
		// depois de jogar, rand() recebia argumento na casa dos milhoes, o
		// float perdia a precisao e o grao virava faixas largas. 8*PI fecha um
		// numero inteiro de ciclos do sin(TIME * 35.0) da cintilacao.
		float t = mod(TIME, 25.132741);
		vec2 uv = SCREEN_UV;
		vec4 color = texture(screen_texture, uv);

		vec3 sepia = vec3(
			dot(color.rgb, vec3(0.393, 0.769, 0.189)),
			dot(color.rgb, vec3(0.349, 0.686, 0.168)),
			dot(color.rgb, vec3(0.272, 0.534, 0.131))
		);
		color.rgb = mix(color.rgb, sepia, sepia_amount);
		
		float noise = rand(uv + vec2(t * 18.0, t * 33.0));
		color.rgb += (noise - 0.5) * grain_amount;
		
		float scratch_rand = rand(vec2(floor(uv.x * 250.0), floor(t * 12.0)));
		if (scratch_rand > (1.0 - scratch_amount * 0.04)) {
			float scratch_int = rand(vec2(uv.x, t * 5.0));
			color.rgb -= vec3(scratch_int * 0.35);
		}
		
		float dist = distance(uv, vec2(0.5, 0.5));
		float vignette = smoothstep(0.85, 0.25, dist * vignette_amount);
		color.rgb *= mix(1.0, vignette, vignette_amount);
		
		float flicker = sin(t * 35.0) * 0.5 + 0.5;
		color.rgb *= (1.0 - flicker * flicker_amount);
		
		COLOR = color;
	}
	"""
	var shader = Shader.new()
	shader.code = shader_code
	
	var mat = ShaderMaterial.new()
	mat.shader = shader
	film_rect.material = mat
	old_film_layer.add_child(film_rect)

# O Maycow do menu e o parasita, entao o braco esquerdo dele tem de queimar
# igual acontece na gameplay. Aqui a cena do menu instancia o .glb direto (nao
# passa por player.gd), por isso o fogo precisa ser aceso na mao.
func _acender_fogo_parasita() -> void:
	var maycow := get_node_or_null("maycow_lopes")
	if not maycow:
		return

	var skel := maycow.get_node_or_null("Armature/Skeleton3D") as Skeleton3D
	if not skel:
		skel = maycow.find_child("Skeleton3D", true, false) as Skeleton3D
	if not skel:
		return

	var malha := skel.get_node_or_null("char1") as MeshInstance3D
	if not malha:
		for filho in skel.get_children():
			if filho is MeshInstance3D:
				malha = filho
				break
	if not malha:
		return

	var fogo_braco = PARASITE_FIRE_SCENE.instantiate()
	fogo_braco.name = "fogo_braco_esquerdo"
	fogo_braco.mask_skeleton = skel
	fogo_braco.mask_bone_from = fogo_osso_inicio
	fogo_braco.mask_bone_to = fogo_osso_fim
	fogo_braco.mask_radius = fogo_raio_braco
	fogo_braco.flame_scale = fogo_tamanho_chama
	fogo_braco.flame_opacity = fogo_opacidade_chama
	fogo_braco.crust_opacity = fogo_crosta_opacidade
	fogo_braco.lava_intensity = fogo_lava_intensidade
	fogo_braco.light_energy = fogo_luz_energia
	fogo_braco.fade_in = 1.6
	malha.add_child(fogo_braco)
	fogo_braco.ignite(malha)


func _start_menu_loop() -> void:
	var maycow = get_node_or_null("maycow_lopes")
	var cam = $Camera3D
	
	if not maycow or not cam:
		return
	
	# 1. Primeiro move para a esquerda e dá um pequeno zoom.
	var move_duration = 6.0
	var maycow_target_pos = maycow.position + Vector3(0.85, -0.65, 0)
	
	var intro_tween = create_tween()
	intro_tween.tween_property(maycow, "position", maycow_target_pos, move_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# Zoom - camera olha para +Z (Z=-1.3 para Z=-0.9)
	var cam_target_pos = cam.position + Vector3(0, 0, 0.45)
	intro_tween.parallel().tween_property(cam, "position", cam_target_pos, move_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	# Move o titulo
	var title = get_node_or_null("UI/TitleLabel")
	if title:
		# Valores aumentados para ir mais para a direita (260) e mais para cima (-100)
		var title_target_pos = title.position + Vector2(260, -100)
		intro_tween.parallel().tween_property(title, "position", title_target_pos, move_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	
	await intro_tween.finished
	
	# 2. Depois de ir para a esquerda, começa o loop de girar a camera em volta do modelo.
	var pivot = Node3D.new()
	add_child(pivot)
	pivot.global_position = maycow.global_position
	
	var cam_global = cam.global_transform
	cam.get_parent().remove_child(cam)
	pivot.add_child(cam)
	cam.global_transform = cam_global
	
	var duration_loop = 16.0
	var pause_duration = 3.0
	
	var pivot_orig_rot = pivot.rotation
	# Gira levemente para revelar o perfil
	var pivot_target_rot = pivot_orig_rot + Vector3(0, 0.3, 0)
	
	var loop_tween = create_tween().set_loops()
	
	# Vai devagar em volta do modelo 3d
	loop_tween.tween_property(pivot, "rotation", pivot_target_rot, duration_loop).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	loop_tween.tween_interval(pause_duration)
	
	# Volta
	loop_tween.tween_property(pivot, "rotation", pivot_orig_rot, duration_loop).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	loop_tween.tween_interval(pause_duration)
	
	# === Efeito do Amuleto Fantasma ===
	var amulet_scene = load("res://assets/3d_model/player/Maycow Lopes/amuleto_power.glb")
	if amulet_scene:
		var amulet = amulet_scene.instantiate()
		cam.add_child(amulet)
		# Posiciona na frente da câmera
		amulet.position = Vector3(0, 0, -1.5)
		amulet.scale = Vector3(1.0, 1.0, 1.0)
		
		# Volta o material fantasma cinza e transparente
		var mat = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.3, 0.3, 0.3, 0.0) # Começa totalmente invisível (0.0)
		mat.emission_enabled = true
		mat.emission = Color(0.1, 0.1, 0.1) # Brilho cinza
		
		# Aplica o material em todos os meshes do amuleto
		for child in amulet.find_children("*", "MeshInstance3D"):
			child.material_override = mat
			
		# Fade-in um pouco mais rápido (5 segundos) até 35% de opacidade
		var fade_duration = 5.0
		var fade_tween = create_tween()
		fade_tween.tween_property(mat, "albedo_color:a", 0.35, fade_duration).set_trans(Tween.TRANS_SINE)
			
		amulet_node = amulet

func _on_button_focus(btn: Button) -> void:
	if input_locked: return
	
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
	
	# Dá um impulso no giro do amuleto (agora menos rápido e mais curto)
	amulet_spin_velocity = 2.0
	
	# Efeito de "pulo" no botão
	btn.pivot_offset = btn.size / 2.0
	var tween = create_tween()
	btn.scale = Vector2(1.15, 1.15)
	tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _ready() -> void:
	get_tree().paused = false
	# Entre a cena que sai e a que entra o Godot desenha UM quadro sem cena
	# nenhuma, na cor de fundo padrão. O trailer deixa essa cor no cinza de
	# fábrica (0,3) e era esse o cinza piscando no New Game / Carregar.
	RenderingServer.set_default_clear_color(Color.BLACK)
	# a trilha do jogo (a luta do Grizzolito atravessa cenas) nao entra no menu
	GlobalUtils.parar_musica(0.5)
	var version_label := get_node_or_null("UI/VersionLabel") as Label
	if version_label:
		version_label.text = "v" + str(ProjectSettings.get_setting("application/config/version", "0.0"))
	# Rede de segurança: qualquer caminho que traga o jogador de volta ao menu
	# não pode deixar cena/HUD/sangue do jogo pendurados na árvore.
	GlobalUtils.cleanup_gameplay_leftovers()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# Até o jogador escolher um slot nada é gravado: o menu de configurações
	# muda só a memória, e isso vai pro slot escolhido (ver SaveManager).
	SaveManager.sem_slot_escolhido = true
	
	# Uma opção só: sem save nenhum aparece "Novo Jogo"; com algum save aparece
	# só "Carregar", e os slots vazios lá dentro viram "Novo Jogo".
	var slots = SaveManager.get_slots_info()
	_atualizar_botoes_principais()
	# O braço em chamas é o Maycow parasita: só faz sentido no menu depois que o
	# jogador viu isso acontecer. Enquanto todos os saves estiverem no prólogo
	# (ou não houver save nenhum), a mão fica limpa.
	var has_save_pos_prologo = false
	for slot in slots:
		if not slot["empty"] and slot["chapter"] != "TXT_PROLOGUE":
			has_save_pos_prologo = true
	
	var ashen_target = ashen.volume_db
	ashen.volume_db = -80.0
	var audio_in_tween = create_tween()
	audio_in_tween.tween_property(ashen, "volume_db", ashen_target, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# Tocar talk_passionately
	var maycow = get_node_or_null("maycow_lopes")
	if maycow and maycow.has_node("AnimationPlayer"):
		var ap = maycow.get_node("AnimationPlayer")
		for anim in ap.get_animation_list():
			if "talk_passionately" in anim.to_lower():
				ap.get_animation(anim).loop_mode = 1 # Animation.LOOP_LINEAR
				ap.play(anim)
				break
				
	# === Estilizar as Opções do Menu ===
	var vbox = $UI/Control/VBoxContainer
	if vbox:
		for btn in vbox.get_children():
			if btn is Button:
				# Criar os estilos customizados em vermelho
				var style_normal = StyleBoxEmpty.new()
				
				var style_focus = StyleBoxFlat.new()
				style_focus.bg_color = Color(0.6, 0.0, 0.0, 0.4) # Vermelho translúcido
				style_focus.border_color = Color(1.0, 0.1, 0.1, 0.8) # Borda vermelha brilhante
				style_focus.set_border_width_all(0)
				style_focus.border_width_left = 6
				style_focus.corner_radius_top_right = 5
				style_focus.corner_radius_bottom_right = 5
				
				var style_hover = style_focus.duplicate()
				style_hover.bg_color = Color(0.8, 0.0, 0.0, 0.2)
				
				var style_pressed = style_focus.duplicate()
				style_pressed.bg_color = Color(1.0, 0.0, 0.0, 0.6)
				
				# Aplicar os estilos
				btn.add_theme_stylebox_override("normal", style_normal)
				btn.add_theme_stylebox_override("focus", style_focus)
				btn.add_theme_stylebox_override("hover", style_hover)
				btn.add_theme_stylebox_override("pressed", style_pressed)
				
				# Mudar cor e tamanho da fonte para destacar
				btn.add_theme_color_override("font_focus_color", Color(1.0, 0.8, 0.8))
				btn.add_theme_color_override("font_hover_color", Color(1.0, 0.8, 0.8))
				btn.add_theme_font_size_override("font_size", 22)
				
				# Conectar sinais para efeito de foco
				btn.focus_entered.connect(func(): _on_button_focus(btn))
				btn.mouse_entered.connect(func(): if not input_locked: btn.grab_focus())
				
				btn.gui_input.connect(func(event: InputEvent):
					if input_locked: return
					if (event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed)):
						if btn.disabled:
							GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/negacao.mp3")
				)

	if has_save_pos_prologo:
		_acender_fogo_parasita()
	_setup_old_film_filter()
	_start_menu_loop()

	await get_tree().create_timer(2.0).timeout
	input_locked = false
	# O _process acima larga o foco a cada quadro enquanto input_locked é true
	# (pra travar navegação durante a intro), então o load_btn.grab_focus() lá
	# em cima nunca sobrevivia até aqui: o menu abria sem nada selecionado e o
	# controle não tinha de onde navegar. Foca de novo agora que já destravou.
	_atualizar_botoes_principais().grab_focus()

## Mostra "Novo Jogo" OU "Carregar" (nunca os dois) e devolve o que ficou à vista.
func _atualizar_botoes_principais() -> Button:
	var tem_save := false
	for slot in SaveManager.get_slots_info():
		if not slot["empty"]:
			tem_save = true
			break
	new_game.visible = not tem_save
	load_btn.visible = tem_save
	return load_btn if tem_save else new_game

func _show_slots_menu() -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	$UI/Control.visible = false
	
	if is_instance_valid(slots_panel):
		slots_panel.queue_free()
	var panel := Control.new()
	panel.name = "SlotsPanel"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(panel)
	slots_panel = panel
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	vbox.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vbox.offset_right = -150
	vbox.offset_bottom = -50
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)
	
	var title = Label.new()
	title.text = tr("BTN_LOAD_GAME") if load_btn.visible else tr("UI_SELECT_SAVE_SLOT")
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color(1, 0, 0, 1))
	vbox.add_child(title)
	
	var slots_info = SaveManager.get_slots_info()
	var first_focusable = null
	
	for slot_info in slots_info:
		var btn = Button.new()
		var slot_idx = slot_info["slot"]
		var is_empty = slot_info["empty"]
		
		btn.set_meta("slot_idx", slot_idx)
		btn.set_meta("is_empty", is_empty)
		
		btn.custom_minimum_size = Vector2(400, 80)
		
		if is_empty:
			btn.text = tr("UI_SLOT") + " " + str(slot_idx) + " - [ " + tr("BTN_NEW_GAME") + " ]"
		else:
			btn.text = tr("UI_SLOT") + " " + str(slot_idx) + " - " + _resumo_do_save(slot_info)
			
		var style_normal = StyleBoxEmpty.new()
		var style_focus = StyleBoxFlat.new()
		style_focus.bg_color = Color(0.6, 0.0, 0.0, 0.4)
		style_focus.border_color = Color(1.0, 0.1, 0.1, 0.8)
		style_focus.border_width_left = 6
		var style_hover = style_focus.duplicate()
		style_hover.bg_color = Color(0.8, 0.0, 0.0, 0.2)
		var style_pressed = style_focus.duplicate()
		style_pressed.bg_color = Color(1.0, 0.0, 0.0, 0.6)
		var style_disabled = StyleBoxFlat.new()
		style_disabled.bg_color = Color(0.2, 0.2, 0.2, 0.4)
		
		btn.add_theme_stylebox_override("normal", style_normal)
		btn.add_theme_stylebox_override("focus", style_focus)
		btn.add_theme_stylebox_override("hover", style_hover)
		btn.add_theme_stylebox_override("pressed", style_pressed)
		btn.add_theme_stylebox_override("disabled", style_disabled)
		
		btn.add_theme_font_size_override("font_size", 22)
		
		# O foco abre no primeiro save; sem save nenhum, no primeiro slot.
		if not is_empty and (not first_focusable or first_focusable.get_meta("is_empty")):
			first_focusable = btn
		elif not first_focusable:
			first_focusable = btn
				
		btn.focus_entered.connect(func():
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
			btn.pivot_offset = btn.size / 2.0
			var tween = create_tween()
			btn.scale = Vector2(1.15, 1.15)
			tween.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		)
		btn.mouse_entered.connect(func(): if not input_locked and not btn.disabled: btn.grab_focus())
		
		btn.pressed.connect(func():
			if input_locked: return
			# Slot vazio começa um jogo novo nele; com save abre carregar/apagar.
			if is_empty:
				_on_slot_selected(slot_idx, true)
			else:
				_show_slot_action_menu(slot_idx, btn)
		)
		
		vbox.add_child(btn)
		
	var back_btn = Button.new()
	back_btn.text = "BTN_BACK"
	back_btn.custom_minimum_size = Vector2(400, 60)
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0, 0, 0, 0.5)
	back_btn.add_theme_stylebox_override("normal", btn_style)
	back_btn.add_theme_font_size_override("font_size", 22)
	back_btn.pressed.connect(func():
		if input_locked: return
		GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item_voltar.mp3")
		panel.queue_free()
		if slots_panel == panel:
			slots_panel = null
		$UI/Control.visible = true
		# Apagar o último save dentro do painel devolve o menu ao "Novo Jogo".
		_atualizar_botoes_principais().grab_focus()
	)
	vbox.add_child(back_btn)
	
	if first_focusable:
		first_focusable.grab_focus()
	else:
		back_btn.grab_focus()

## Capítulo (com o subtítulo, se houver), e na segunda linha o local e os Iron Rusks.
func _resumo_do_save(slot_info: Dictionary) -> String:
	var capitulo: String = slot_info["chapter"]
	var linha_1 := tr(capitulo)
	var subtitulo := capitulo + "_SUBTITULO"
	if tr(subtitulo) != subtitulo:
		linha_1 += " · " + tr(subtitulo)
	var detalhes: Array[String] = []
	if slot_info["local"] != "":
		detalhes.append(tr(slot_info["local"]))
	detalhes.append(tr("SAVE_IRON_RUSKS") % slot_info["iron_rusks"])
	return linha_1 + "\n" + " · ".join(detalhes)

func _lock_all_inputs() -> void:
	input_locked = true
	var focused = get_viewport().gui_get_focus_owner()
	if focused:
		focused.release_focus()
	for node in $UI.find_children("*", "Button", true, false):
		if node is Button:
			node.focus_mode = Control.FOCUS_NONE
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not $UI.has_node("InputBlocker"):
		var blocker = Control.new()
		blocker.name = "InputBlocker"
		blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
		blocker.mouse_filter = Control.MOUSE_FILTER_STOP
		blocker.z_index = 4096
		$UI.add_child(blocker)

func _on_slot_selected(slot_id: int, is_new_game: bool) -> void:
	if input_locked: return
	_lock_all_inputs()
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/entrar_super.mp3")
	
	var audio_out_tween = create_tween()
	audio_out_tween.tween_property(ashen, "volume_db", -80.0, 2.0)
	$UI/fade.fade_out()
	await get_tree().create_timer(2.0).timeout
	
	if is_new_game:
		SaveManager.reset_progress()
		SaveManager.escolher_slot(slot_id)
		# jogo novo: o historico de saves do slot comeca do zero
		SaveManager.apagar_historico(slot_id)
		SaveManager.save_game()
		get_tree().change_scene_to_file("res://scenes/stages/stage_1/stage_1_cutscene_prologo.tscn")
	else:
		SaveManager.load_game(slot_id)

func _on_load_pressed() -> void:
	if input_locked: return
	_show_slots_menu()

## Só aparece sem save nenhum: abre os slots (todos "Novo Jogo") pro jogador escolher.
func _on_start_pressed() -> void:
	if input_locked: return
	_show_slots_menu()

func _on_config_pressed() -> void:
	if input_locked: return
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	var config_script = load("res://scripts/ui/config_menu.gd")
	if config_script:
		var config_menu = config_script.new()
		add_child(config_menu)
		$UI/Control.visible = false
		config_menu.back_btn.pressed.disconnect(config_menu._on_back_pressed)
		config_menu.back_btn.pressed.connect(func():
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item_voltar.mp3")
			# sem slot escolhido não grava nada: vai junto com o slot
			SaveManager.save_config()
			$UI/Control.visible = true
			$UI/Control/VBoxContainer/config.grab_focus()
			config_menu.queue_free()
		)

func _on_exit_pressed() -> void:
	if input_locked: return
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item_voltar.mp3")
	get_tree().quit()

var _debug_seq_expected := ["R", "R", "L", "L", "U", "U", "D", "D"]
var _debug_seq_index: int = 0

func _check_debug_sequence(input_dir: String) -> void:
	if input_dir == _debug_seq_expected[_debug_seq_index]:
		_debug_seq_index += 1
		if _debug_seq_index >= _debug_seq_expected.size():
			_debug_seq_index = 0
			GlobalEvents.show_debug_mode_banner()
	elif input_dir == _debug_seq_expected[0]:
		_debug_seq_index = 1
	else:
		_debug_seq_index = 0

func _input(event: InputEvent) -> void:
	if input_locked:
		get_viewport().set_input_as_handled()
		return
	
	# Verificação de sequência de debug no menu principal
	var dir := ""
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_mover_direita"):
		dir = "R"
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_mover_esquerda"):
		dir = "L"
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_mover_cima"):
		dir = "U"
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_mover_baixo"):
		dir = "D"
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_D, KEY_RIGHT: dir = "R"
			KEY_A, KEY_LEFT: dir = "L"
			KEY_W, KEY_UP: dir = "U"
			KEY_S, KEY_DOWN: dir = "D"
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_RIGHT: dir = "R"
			JOY_BUTTON_DPAD_LEFT: dir = "L"
			JOY_BUTTON_DPAD_UP: dir = "U"
			JOY_BUTTON_DPAD_DOWN: dir = "D"
	
	if dir != "":
		_check_debug_sequence(dir)

	var is_back = event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B and event.pressed)

	if is_back:
		if is_instance_valid(slots_panel) and slots_panel.visible:
			if slots_panel.has_node("DeletePrompt"):
				slots_panel.get_node("DeletePrompt").queue_free()
				if slots_panel.has_meta("last_focus"):
					var last_focus = slots_panel.get_meta("last_focus")
					if is_instance_valid(last_focus):
						last_focus.grab_focus()
				get_viewport().set_input_as_handled()
				return
				
			if slots_panel.has_node("ActionMenu"):
				slots_panel.get_node("ActionMenu").queue_free()
				if slots_panel.has_meta("last_focus"):
					var last_focus = slots_panel.get_meta("last_focus")
					if is_instance_valid(last_focus):
						last_focus.grab_focus()
				get_viewport().set_input_as_handled()
				return
				
			var vbox = slots_panel.get_child(0)
			if vbox:
				for child in vbox.get_children():
					if child is Button and child.text == "BTN_BACK":
						child.pressed.emit()
						get_viewport().set_input_as_handled()
						return

func _show_slot_action_menu(slot_idx: int, trigger_btn: Button) -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	if not is_instance_valid(slots_panel):
		return
	slots_panel.set_meta("last_focus", trigger_btn)
	
	var menu = ColorRect.new()
	menu.name = "ActionMenu"
	menu.color = Color(0, 0, 0, 0.2)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	slots_panel.add_child(menu)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	vbox.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	vbox.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vbox.offset_right = -580
	vbox.offset_bottom = -150
	vbox.add_theme_constant_override("separation", 20)
	menu.add_child(vbox)
	
	var label = Label.new()
	label.text = tr("UI_SLOT") + " " + str(slot_idx)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 32)
	vbox.add_child(label)
	
	var btn_load = Button.new()
	btn_load.text = tr("BTN_LOAD_GAME")
	btn_load.custom_minimum_size = Vector2(250, 60)
	
	var btn_delete = Button.new()
	btn_delete.text = tr("BTN_DELETE")
	btn_delete.custom_minimum_size = Vector2(250, 60)
	
	for b in [btn_load, btn_delete]:
		var style_normal = StyleBoxFlat.new()
		style_normal.bg_color = Color(0.2, 0.2, 0.2, 0.8)
		var style_focus = StyleBoxFlat.new()
		style_focus.bg_color = Color(0.8, 0, 0, 0.8)
		style_focus.border_color = Color(1.0, 0.5, 0.5, 1.0)
		style_focus.border_width_left = 4
		b.add_theme_stylebox_override("normal", style_normal)
		b.add_theme_stylebox_override("focus", style_focus)
		b.add_theme_stylebox_override("hover", style_focus)
		b.add_theme_font_size_override("font_size", 24)
		
		b.focus_entered.connect(func(): if not input_locked: GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3"))
		b.mouse_entered.connect(func(): if not input_locked: b.grab_focus())
		vbox.add_child(b)
	
	btn_load.pressed.connect(func():
		if input_locked: return
		menu.queue_free()
		_on_slot_selected(slot_idx, false)
	)
	
	btn_delete.pressed.connect(func():
		if input_locked: return
		menu.queue_free()
		_show_delete_prompt(slot_idx, trigger_btn)
	)
	
	btn_load.grab_focus()

func _show_delete_prompt(slot_idx: int, trigger_btn: Button) -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	if not is_instance_valid(slots_panel):
		return
	slots_panel.set_meta("last_focus", trigger_btn)
	
	var prompt = ColorRect.new()
	prompt.name = "DeletePrompt"
	prompt.color = Color(0, 0, 0, 0.85)
	prompt.set_anchors_preset(Control.PRESET_FULL_RECT)
	slots_panel.add_child(prompt)
	
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	prompt.add_child(center)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	center.add_child(vbox)
	
	var label = Label.new()
	label.text = tr("UI_CONFIRM_DELETE") + " " + tr("UI_SLOT") + " " + str(slot_idx) + "?"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color(1, 0.2, 0.2, 1))
	vbox.add_child(label)
	
	var hbox = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 40)
	vbox.add_child(hbox)
	
	var btn_yes = Button.new()
	btn_yes.text = tr("BTN_YES")
	btn_yes.custom_minimum_size = Vector2(150, 50)
	
	var btn_no = Button.new()
	btn_no.text = tr("BTN_NO")
	btn_no.custom_minimum_size = Vector2(150, 50)
	
	# Apply standard simple red focus style for prompt buttons
	for b in [btn_yes, btn_no]:
		var style_normal = StyleBoxFlat.new()
		style_normal.bg_color = Color(0.2, 0.2, 0.2, 0.8)
		var style_focus = StyleBoxFlat.new()
		style_focus.bg_color = Color(0.8, 0, 0, 0.8)
		style_focus.border_color = Color(1.0, 0.5, 0.5, 1.0)
		style_focus.border_width_left = 4
		b.add_theme_stylebox_override("normal", style_normal)
		b.add_theme_stylebox_override("focus", style_focus)
		b.add_theme_stylebox_override("hover", style_focus)
		b.add_theme_font_size_override("font_size", 24)
		
		b.focus_entered.connect(func(): if not input_locked: GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3"))
		b.mouse_entered.connect(func(): if not input_locked: b.grab_focus())
		hbox.add_child(b)
	
	btn_no.pressed.connect(func():
		if input_locked: return
		GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item_voltar.mp3")
		prompt.queue_free()
		if is_instance_valid(trigger_btn):
			trigger_btn.grab_focus()
	)
	
	btn_yes.pressed.connect(func():
		if input_locked: return
		GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/entrar_super.mp3")
		SaveManager.delete_save(slot_idx)
		prompt.queue_free()
		# _show_slots_menu() ja descarta o painel antigo e assume o novo; fechar
		# aqui tambem deixava dois "SlotsPanel" vivos no mesmo quadro.
		_show_slots_menu()
	)
	
	btn_no.grab_focus()
