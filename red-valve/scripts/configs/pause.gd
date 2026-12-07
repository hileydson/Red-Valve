extends CanvasLayer

@onready var resume: Button = $Control/VSplitContainer/resume
@onready var carregar: Button = $Control/VSplitContainer/carregar

## A cena onde salvar a posicao exata faz sentido: so o mapa da cidade.
const CENA_STAGE_1 := "res://scenes/stages/stage_1/stage_1.tscn"
const MenuAnima := preload("res://scripts/ui/menu_anima.gd")

## O "CARREGAR" DO PAUSE (2026-12-06): no lugar do antigo "Salvar", a lista
## dos ultimos saves automaticos do slot (`SaveManager.historico_info`), do
## mais novo pro mais velho. Escolher um pede confirmacao e abre aquele estado
## inteiro. A gravacao da posicao exata na cidade, que era o "Salvar", agora
## acontece ao SAIR (`_on_exit_pressed`).
var _painel: Control
var _lista: VBoxContainer
var _confirma: VBoxContainer
var _confirma_sim: Button
var _confirma_nao: Button
var _voltar: Button
var _escolhido := -1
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
	_monta_painel_carregar()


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
			# com a lista do "Carregar" aberta, o B volta um passo dela
			if is_instance_valid(_painel) and _painel.visible:
				if _confirma.visible:
					_cancela_confirmacao()
				else:
					_fecha_painel_carregar()
				get_viewport().set_input_as_handled()
				return
			toogle_pause()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(_painel) and _painel.visible:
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
		if is_instance_valid(_painel) and _painel.visible:
			_painel.visible = false
			$Control.visible = true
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
	# Saindo na cidade, grava onde o Maycow esta' (era o antigo "Salvar" do
	# pause): o "Carregar" do menu principal volta pra este ponto.
	if pode_salvar():
		var jogador := _pega_player()
		if jogador:
			SaveManager.save_player_position(jogador.global_position, jogador.global_rotation.y)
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


## Gravar a posicao exata ao sair so vale fora do prologo, dentro do mapa da
## cidade e com o Maycow normal (o de combate nao salva posicao).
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


# ----------------------------------------------------------- carregar

func _monta_painel_carregar() -> void:
	_painel = Control.new()
	_painel.name = "PainelCarregar"
	_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel.mouse_filter = Control.MOUSE_FILTER_STOP
	_painel.visible = false
	add_child(_painel)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER)
	caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	caixa.custom_minimum_size = Vector2(620, 0)
	caixa.add_theme_constant_override("separation", 14)
	_painel.add_child(caixa)
	var titulo := Label.new()
	titulo.text = "PAUSE_LOAD_TITLE"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 34)
	titulo.add_theme_color_override("font_color", COR_MARCA)
	titulo.add_theme_color_override("font_outline_color", Color.BLACK)
	titulo.add_theme_constant_override("outline_size", 6)
	caixa.add_child(titulo)
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 8)
	caixa.add_child(_lista)
	_confirma = VBoxContainer.new()
	_confirma.add_theme_constant_override("separation", 10)
	_confirma.visible = false
	caixa.add_child(_confirma)
	var pergunta := Label.new()
	pergunta.text = "PAUSE_LOAD_CONFIRM"
	pergunta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pergunta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pergunta.add_theme_font_size_override("font_size", 22)
	_confirma.add_child(pergunta)
	# Sim / Não um embaixo do outro, como as opções do menu (2026-12-07: lado
	# a lado, o controle não chegava no "Sim"); sem o "Voltar" — o "Não" volta.
	var botoes := VBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 8)
	_confirma.add_child(botoes)
	_confirma_sim = _botao_do_painel("BTN_YES")
	_confirma_sim.pressed.connect(_carrega_escolhido)
	botoes.add_child(_confirma_sim)
	_confirma_nao = _botao_do_painel("BTN_NO")
	_confirma_nao.pressed.connect(_cancela_confirmacao)
	botoes.add_child(_confirma_nao)
	for b in [_confirma_sim, _confirma_nao]:
		b.custom_minimum_size = Vector2(300, 0)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_voltar = _botao_do_painel("BTN_BACK")
	_voltar.pressed.connect(_fecha_painel_carregar)
	caixa.add_child(_voltar)


func _botao_do_painel(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 22)
	_estilizar_botao(b)
	b.focus_entered.connect(func(): GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3"))
	b.mouse_entered.connect(func(): b.grab_focus())
	return b


## O mesmo visual dos botões do menu de configurações (`config_menu.gd`,
## `_estilizar_botao`): fundo quase transparente e, em foco, a faixa vermelha
## translúcida com o filete à esquerda.
const COR_TEXTO := Color(0.93, 0.91, 0.9)
const COR_APAGADO := Color(0.56, 0.54, 0.54)

func _estilizar_botao(b: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1, 1, 1, 0.04)
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 22
	normal.content_margin_right = 22
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var foco := normal.duplicate() as StyleBoxFlat
	foco.bg_color = Color(COR_MARCA.r, COR_MARCA.g, COR_MARCA.b, 0.28)
	foco.border_color = COR_MARCA
	foco.border_width_left = 5
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", foco)
	b.add_theme_stylebox_override("focus", foco)
	b.add_theme_stylebox_override("pressed", foco)
	b.add_theme_color_override("font_color", COR_APAGADO.lerp(COR_TEXTO, 0.4))
	b.add_theme_color_override("font_focus_color", COR_TEXTO)
	b.add_theme_color_override("font_hover_color", COR_TEXTO)
	b.add_theme_color_override("font_pressed_color", COR_TEXTO)


func _on_carregar_pressed() -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	for f in _lista.get_children():
		f.queue_free()
	var saves: Array = SaveManager.historico_info()
	if saves.is_empty():
		var vazio := Label.new()
		vazio.text = "PAUSE_LOAD_EMPTY"
		vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vazio.add_theme_font_size_override("font_size", 22)
		_lista.add_child(vazio)
	for info in saves:
		var b := _botao_do_painel(_texto_do_save(info))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_pede_confirmacao.bind(int(info["indice"])))
		_lista.add_child(b)
	_confirma.visible = false
	_lista.visible = true
	_voltar.visible = true
	$Control.visible = false
	_seta.visible = false
	_painel.visible = true
	await get_tree().process_frame
	if _lista.get_child_count() > 0 and _lista.get_child(0) is Button:
		(_lista.get_child(0) as Control).grab_focus()
	else:
		_voltar.grab_focus()


## "1. CAPÍTULO 2 · Cidade" / "06/12 21:30 · Iron Rusks: 988 · mais recente"
func _texto_do_save(info: Dictionary) -> String:
	var linha_1 := "%d. %s" % [int(info["indice"]) + 1, tr(String(info["chapter"]))]
	if String(info["local"]) != "":
		linha_1 += " · " + tr(String(info["local"]))
	var detalhes: Array[String] = []
	var quando := float(info["salvo_em"])
	if quando > 0.0:
		var fuso := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
		var d := Time.get_datetime_dict_from_unix_time(int(quando) + fuso)
		detalhes.append("%02d/%02d %02d:%02d" % [int(d["day"]), int(d["month"]), int(d["hour"]), int(d["minute"])])
	detalhes.append(tr("SAVE_IRON_RUSKS") % int(info["iron_rusks"]))
	if int(info["indice"]) == 0:
		detalhes.append(tr("PAUSE_LOAD_RECENTE"))
	return linha_1 + "\n" + " · ".join(detalhes)


func _pede_confirmacao(indice: int) -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	_escolhido = indice
	_lista.visible = false
	_voltar.visible = false
	_confirma.visible = true
	_confirma_nao.grab_focus()


func _cancela_confirmacao() -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item_voltar.mp3")
	_confirma.visible = false
	_lista.visible = true
	_voltar.visible = true
	var i := clampi(_escolhido, 0, maxi(_lista.get_child_count() - 1, 0))
	if _lista.get_child_count() > i and _lista.get_child(i) is Button:
		(_lista.get_child(i) as Control).grab_focus()
	else:
		_voltar.grab_focus()


func _fecha_painel_carregar() -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item_voltar.mp3")
	_painel.visible = false
	$Control.visible = true
	_seta.visible = true
	carregar.grab_focus()


func _carrega_escolhido() -> void:
	if _escolhido < 0:
		return
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/entrar_super.mp3")
	_painel.visible = false
	self.visible = false
	# a cena que fica pausada atras da arena sai junto
	GlobalUtils.cleanup_gameplay_leftovers()
	if not SaveManager.carregar_do_historico(_escolhido):
		self.visible = true
		$Control.visible = true
		_seta.visible = true
		carregar.grab_focus()
