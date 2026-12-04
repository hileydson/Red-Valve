extends CanvasLayer

@onready var resume: Button = $Control/VSplitContainer/resume
@onready var salvar: Button = $Control/VSplitContainer/salvar

## A cena onde salvar a posicao exata faz sentido: so o mapa da cidade.
const CENA_STAGE_1 := "res://scenes/stages/stage_1/stage_1.tscn"
const MenuAnima := preload("res://scripts/ui/menu_anima.gd")

var _aviso_salvo: Label
## O que marca a opção em foco (2026-12-04: a faixa escura era mais larga que
## o nome e ficava esquisita): uma seta vermelha à esquerda do NOME, balançando,
## e um traço embaixo dele da largura exata do texto, que se desenha da
## esquerda a cada troca. Os dois deslizam de uma opção pra outra.
var _seta: Polygon2D
var _traco: ColorRect
var _barra_tween: Tween
var _balanco := 0.0
const COR_MARCA := Color(0.92, 0.14, 0.1)
var _anim_tween: Tween
var _abrindo := false
## Entre o despausar e o fim do fade: o B de novo nao pode reabrir o menu.
var _fechando := false

func _ready() -> void:
	self.visible = false
	
	# Configurar os sons de foco e clique para todos os botões do menu de pause
	for btn in $Control/VSplitContainer.get_children():
		if btn is Button:
			btn.focus_entered.connect(func(): GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3"))
			btn.focus_entered.connect(_foco_em.bind(btn))
			btn.mouse_entered.connect(func(): btn.grab_focus())

	_seta = Polygon2D.new()
	_seta.name = "SetaSelecao"
	_seta.polygon = PackedVector2Array([Vector2(-9, -9), Vector2(7, 0), Vector2(-9, 9), Vector2(-4, 0)])
	_seta.color = COR_MARCA
	$Control.add_child(_seta)
	_traco = ColorRect.new()
	_traco.name = "TracoSelecao"
	_traco.color = COR_MARCA
	_traco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Control.add_child(_traco)


## Onde está o TEXTO da opção (não o botão inteiro), no espaço do $Control.
func _retangulo_do_texto(btn: Button) -> Rect2:
	var caixa := $Control/VSplitContainer as Control
	var fonte := btn.get_theme_font("font")
	var tam := btn.get_theme_font_size("font_size")
	var largura := fonte.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x if fonte else btn.size.x
	var x := (btn.size.x - largura) * 0.5
	if btn.alignment == HORIZONTAL_ALIGNMENT_LEFT:
		x = 0.0
	elif btn.alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x = btn.size.x - largura
	return Rect2(caixa.position + btn.position + Vector2(x, 0.0), Vector2(largura, btn.size.y))


func _process(delta: float) -> void:
	if not visible or not is_instance_valid(_seta):
		return
	# a seta balança devagar pra frente e pra trás
	_balanco += delta * 5.0
	_seta.offset.x = sin(_balanco) * 3.5


func _foco_em(btn: Button) -> void:
	if not visible or not is_instance_valid(_seta):
		return
	var r := _retangulo_do_texto(btn)
	var ponta := Vector2(r.position.x - 20.0, r.position.y + r.size.y * 0.5)
	var traco_pos := Vector2(r.position.x, r.end.y - 6.0)
	if _barra_tween:
		_barra_tween.kill()
	_traco.size = Vector2(0.0, 2.5)
	_traco.position = traco_pos
	if _abrindo:
		_seta.position = ponta
		_seta.modulate.a = 0.0
		_barra_tween = create_tween().set_parallel(true)
		_barra_tween.tween_property(_seta, "modulate:a", 1.0, 0.2).set_delay(0.12)
		_barra_tween.tween_property(_traco, "size:x", r.size.x, 0.3).set_delay(0.12) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_barra_tween = create_tween().set_parallel(true)
		_barra_tween.tween_property(_seta, "position", ponta, 0.13) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_barra_tween.tween_property(_traco, "size:x", r.size.x, 0.22).set_delay(0.05) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		MenuAnima.pulso(self, btn, 1.08)


## Abertura: fundo escurece, o bloco cresce com repique, as opções entram em
## cascata da esquerda e a mancha de sangue cresce atrás delas.
func _animar_abertura() -> void:
	if _anim_tween:
		_anim_tween.kill()
	_fechando = false
	var fundo := $ColorRect as ColorRect
	var bloco := $Control as Control
	var mancha := $Control/BloodMark as Sprite2D
	bloco.modulate.a = 1.0
	var opcoes: Array = []
	for b in $Control/VSplitContainer.get_children():
		if b is Control:
			opcoes.append(b)
	# as opções são filhas de Container: entram por escala, não por posição
	_anim_tween = MenuAnima.entrar(self, fundo, [])
	MenuAnima.pipocar(self, opcoes, 0.06, 0.05)
	MenuAnima.crescer(self, bloco, 0.9)
	if mancha:
		var escala_final := Vector2(0.72603834, 0.6565496)
		mancha.scale = escala_final * 0.6
		mancha.modulate.a = 0.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(mancha, "scale", escala_final, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(mancha, "modulate:a", 1.0, 0.2)


## Fechamento: tudo some rápido e so' depois o CanvasLayer esconde.
func _animar_fechamento() -> void:
	if _anim_tween:
		_anim_tween.kill()
	_fechando = true
	_anim_tween = MenuAnima.sair(self, [$ColorRect, $Control])
	_anim_tween.chain().tween_callback(func():
		_fechando = false
		if not get_tree().paused:
			visible = false
	)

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
	if event.is_action_pressed("ui_pause"):
		if not self.visible and (get_tree().paused or GlobalEvents.in_cutscene):
			return # Não abre se já estiver pausado (ex: Inventário aberto) ou em cutscene
		toogle_pause()
		get_viewport().set_input_as_handled()
	elif self.visible and not _fechando:
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B and event.pressed):
			toogle_pause()
			get_viewport().set_input_as_handled()
			return
		
		# Verificação de sequência de debug: direita, direita, esquerda, esquerda, cima, cima, baixo, baixo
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


func toogle_pause():
	if get_tree().paused:
		GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/sair_menu.mp3")
		get_tree().paused = false
		_animar_fechamento()
		# O B que fechou o menu é o mesmo botão do dash: sem isto o Maycow sai
		# em disparada ao despausar.
		GlobalEvents.bloquear_dash_por()
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/entrar_menu.mp3")
		get_tree().paused = true
		self.visible = true
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_atualiza_botao_salvar()
		_abrindo = true
		_animar_abertura()
		if resume.has_focus():
			_foco_em(resume)
		resume.grab_focus()
		_abrindo = false

func _on_resume_pressed() -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item_voltar.mp3")
	get_tree().paused = false
	_animar_fechamento()
	GlobalEvents.bloquear_dash_por()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _on_exit_pressed() -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item_voltar.mp3")
	# Também limpa a cena que fica pausada por trás da arena do amuleto
	GlobalUtils.cleanup_gameplay_leftovers()
	self.visible = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# NÃO despausa antes de trocar de cena: enquanto a árvore está pausada, os inimigos
	# (cujo _physics_process respeita a pausa) não processam física durante a troca de
	# cena. Despausar antes fazia com que, no instante de destruir/trocar a cena, os
	# inimigos perdessem o chão por um frame, caíssem abaixo de y=-10 e disparassem o
	# "fall death" de todos de uma vez, somando Iron Rusks indevidamente. A cena do menu
	# principal já garante despausar no seu _ready().
	get_tree().change_scene_to_file("res://scenes/configs/main_menu_v2.tscn")

func _on_config_pressed() -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	var config_script = load("res://scripts/ui/config_menu.gd")
	if config_script:
		var config_menu = config_script.new()
		get_parent().add_child(config_menu)
		self.visible = false
		
		# Certificar de que toca som ao voltar das config no pause menu (se possível)
		# Normalmente config_menu_voltar emitirá som por conta do script do config menu, 
		# mas caso precise, aqui seria reconectado.


## O botao "Salvar" fica sempre visivel, mas so clicavel fora do prologo, dentro do
## mapa da cidade e com o Maycow normal (o de combate nao salva posicao).
func pode_salvar() -> bool:
	if not SaveManager.prolog_finished:
		return false
	if not GlobalEvents.is_maycow_normal and not Eventos.maycow_amaldicoado():
		return false
	var cena := get_tree().current_scene
	if not is_instance_valid(cena) or cena.scene_file_path != CENA_STAGE_1:
		return false
	return _pega_player() != null


func _pega_player() -> Node3D:
	for p in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(p) and p is Node3D:
			return p
	return null


func _atualiza_botao_salvar() -> void:
	if is_instance_valid(salvar):
		salvar.disabled = not pode_salvar()
	if is_instance_valid(_aviso_salvo):
		_aviso_salvo.visible = false


func _on_salvar_pressed() -> void:
	if not pode_salvar():
		return
	var player := _pega_player()
	if player == null:
		return
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	SaveManager.save_player_position(player.global_position, player.global_rotation.y)
	_mostra_aviso_salvo()


func _mostra_aviso_salvo() -> void:
	if not is_instance_valid(_aviso_salvo):
		_aviso_salvo = Label.new()
		_aviso_salvo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_aviso_salvo.add_theme_font_size_override("font_size", 20)
		_aviso_salvo.add_theme_constant_override("outline_size", 4)
		_aviso_salvo.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_aviso_salvo.offset_top = 60.0
		_aviso_salvo.offset_bottom = 100.0
		_aviso_salvo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_aviso_salvo.text = "TXT_GAME_SAVED"
		add_child(_aviso_salvo)
	_aviso_salvo.visible = true
