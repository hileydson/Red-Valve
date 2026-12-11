extends CanvasLayer

## O MENU DE CONFIGURAÇÕES (refeito em 2026-12-05 no padrão do pause e do
## inventário): fundo escuro com brasa subindo, título com o filete vermelho,
## abas no alto (LB/RB, teclas 1/2 ou clique) com um traço que desliza até a
## aba, e cada opção numa LINHA que acende com o foco (degradê vermelho, filete
## à esquerda, nome entrando um pouco). Os valores mudam ali mesmo, sem lista
## suspensa: `Seletor` (◀ valor ▶, o texto desliza pro lado da troca),
## `Interruptor` (chave que corre com uma onda) e o HSlider estilizado com o
## valor ao lado, que pipoca a cada passo.
##
## Fora a cara, é o mesmo menu de antes: as mesmas opções, os mesmos efeitos no
## `SaveManager.config`, as abas de debug, e o `back_btn`/`_on_back_pressed`
## que o pause e o menu principal usam.

## Aba DEBUG: só pra este momento de testes do prólogo/arena — vida infinita
## fixa via export quebra a luta perdida obrigatória, então isto liga/desliga
## em tempo real por Player.set_infinite_health_debug. Remover quando os
## testes acabarem.
const PlayerScript := preload("res://scripts/player/player.gd")
const DebugQuantidade := preload("res://scripts/ui/debug_quantidade.gd")
const QualidadeGrafica := preload("res://scripts/systems/qualidade_grafica.gd")
## O nome de cada idioma no menu, na ordem de `SaveManager.IDIOMAS`.
const CHAVES_IDIOMA := ["CONFIG_LANG_EN", "CONFIG_LANG_PT", "CONFIG_LANG_ES", "CONFIG_LANG_ZH", "CONFIG_LANG_JA", "CONFIG_LANG_IT"]
## A aba de controles: [título, no controle, no teclado/mouse]; com o segundo
## vazio a linha é um cabeçalho.
const LINHAS_DOS_CONTROLES := [
	["CTRL_HEAD_NORMAL", "", ""],
	["CTRL_MOVE", "CTRL_MOVE_PAD", "CTRL_MOVE_KB"],
	["CTRL_CAMERA", "CTRL_CAMERA_PAD", "CTRL_CAMERA_KB"],
	["CTRL_RUN", "CTRL_RUN_PAD", "CTRL_RUN_KB"],
	["CTRL_JUMP", "CTRL_JUMP_PAD", "CTRL_JUMP_KB"],
	["CTRL_DODGE", "CTRL_DODGE_PAD", "CTRL_DODGE_KB"],
	["CTRL_FLASHLIGHT", "CTRL_FLASHLIGHT_PAD", "CTRL_FLASHLIGHT_KB"],
	["CTRL_AMULET", "CTRL_AMULET_PAD", "CTRL_AMULET_KB"],
	["CTRL_GAME_MENU", "CTRL_GAME_MENU_PAD", "CTRL_GAME_MENU_KB"],
	["CTRL_MAP", "CTRL_MAP_PAD", "CTRL_MAP_KB"],
	["CTRL_MENU_TAB", "CTRL_MENU_TAB_PAD", "CTRL_MENU_TAB_KB"],
	["CTRL_BACK", "CTRL_BACK_PAD", "CTRL_BACK_KB"],
	["CTRL_PAUSE", "CTRL_PAUSE_PAD", "CTRL_PAUSE_KB"],
	["CTRL_HEAD_COMBAT", "", ""],
	["CTRL_AIM", "CTRL_AIM_PAD", "CTRL_AIM_KB"],
	["CTRL_SHOOT", "CTRL_SHOOT_PAD", "CTRL_SHOOT_KB"],
	["CTRL_RELOAD", "CTRL_RELOAD_PAD", "CTRL_RELOAD_KB"],
	["CTRL_COGBLADE", "CTRL_COGBLADE_PAD", "CTRL_COGBLADE_KB"],
	["CTRL_POWERS", "CTRL_POWERS_PAD", "CTRL_POWERS_KB"],
	["CTRL_FINISH", "CTRL_FINISH_PAD", "CTRL_FINISH_KB"],
]
## Os títulos das abas, na ordem em que entram no `tab_container`.
const CHAVES_ABAS := ["CONFIG_TAB_GAMEPLAY", "CONFIG_TAB_CONTROLS", "CONFIG_TAB_VIDEO", "CONFIG_TAB_DEBUG",
	"CONFIG_TAB_DEBUG_ITENS", "CONFIG_TAB_DEBUG_TRAVEL"]

## A cor da marca (a mesma seta/traço vermelho do pause).
const COR := Color(0.92, 0.14, 0.1)
const COR_TEXTO := Color(0.93, 0.91, 0.9)
const COR_APAGADO := Color(0.56, 0.54, 0.54)
const SOM_FOCO := "res://assets/sounds/menu_itens/mudar_selecao.mp3"
const SOM_VALOR := "res://assets/sounds/menu_itens/mudar_selecao.mp3"
const SOM_ABA := "res://assets/sounds/menu_itens/sair_menu.mp3"
const SOM_CHAVE := "res://assets/sounds/menu_itens/selecionar_item.mp3"
## A coluna do menu, centrada na tela de 1920x1080.
const LARGURA := 1240.0
const ALTURA := 1000.0
const ALTURA_LINHA := 66.0
const LARGURA_CONTROLE := 470.0
const BRASAS := 46


# --- as peças -------------------------------------------------------------------

## Uma linha do menu: um degradê vermelho, um filete à esquerda e um traço
## embaixo, que crescem com o `foco` (0..1).
class Linha extends PanelContainer:
	var foco := 0.0:
		set(v):
			foco = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		var vazio := StyleBoxEmpty.new()
		vazio.content_margin_left = 28
		vazio.content_margin_right = 22
		vazio.content_margin_top = 6
		vazio.content_margin_bottom = 6
		add_theme_stylebox_override("panel", vazio)

	func _draw() -> void:
		var s := size
		draw_rect(Rect2(Vector2.ZERO, s), Color(1, 1, 1, 0.028))
		if foco <= 0.001:
			return
		var c := COR
		var meio := Vector2(s.x * 0.62, 0.0)
		var forte := Color(c.r, c.g, c.b, 0.34 * foco)
		var nada := Color(c.r, c.g, c.b, 0.0)
		draw_polygon(PackedVector2Array([Vector2.ZERO, meio, Vector2(meio.x, s.y), Vector2(0, s.y)]),
			PackedColorArray([forte, nada, nada, forte]))
		var h := s.y * foco
		draw_rect(Rect2(0.0, (s.y - h) * 0.5, 5.0, h), c)
		draw_rect(Rect2(0.0, s.y - 2.0, s.x * foco, 2.0), Color(c.r, c.g, c.b, 0.6 * foco))


## Escolha entre poucas opções, sem lista suspensa: ◀ valor ▶. Esquerda/direita
## (ou clique numa das metades) trocam; o texto velho sai pro lado e o novo
## entra do outro, a seta do lado pisca, e os tracinhos embaixo dizem em qual
## das opções se está. Mesma API que o código usava do OptionButton.
class Seletor extends Button:
	signal item_selected(index: int)

	var selected := -1
	var _itens: Array[String] = []
	var _antigo := ""
	var _lado := 1
	var _desliza := 1.0:
		set(v):
			_desliza = v
			queue_redraw()
	var _pulso_e := 0.0:
		set(v):
			_pulso_e = v
			queue_redraw()
	var _pulso_d := 0.0:
		set(v):
			_pulso_d = v
			queue_redraw()

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(0, 52)
		for estilo in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(estilo, StyleBoxEmpty.new())
		pressed.connect(passo.bind(1))
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func add_item(texto: String, _id: int = -1) -> void:
		_itens.append(texto)
		if selected < 0:
			selected = 0
		queue_redraw()

	func select(i: int) -> void:
		selected = clampi(i, 0, _itens.size() - 1)
		_antigo = ""
		_desliza = 1.0

	func set_item_text(i: int, texto: String) -> void:
		if i >= 0 and i < _itens.size():
			_itens[i] = texto
			queue_redraw()

	func passo(d: int) -> void:
		if _itens.size() < 2:
			return
		_antigo = _itens[selected]
		selected = posmod(selected + d, _itens.size())
		_lado = d
		var t := create_tween()
		t.tween_property(self, "_desliza", 1.0, 0.24).from(0.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var p := create_tween()
		p.tween_property(self, "_pulso_d" if d > 0 else "_pulso_e", 0.0, 0.32).from(1.0)
		GlobalUtils.play_ui_sound(SOM_VALOR)
		item_selected.emit(selected)

	func _gui_input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_left", true):
			passo(-1)
			accept_event()
		elif event.is_action_pressed("ui_right", true):
			passo(1)
			accept_event()
		elif event is InputEventMouseButton and event.pressed \
				and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			passo(-1 if (event as InputEventMouseButton).position.x < size.x * 0.5 else 1)
			accept_event()

	func _seta(ponta: Vector2, lado: int, cor: Color, escala: float) -> void:
		var w := 9.0 * escala
		var h := 11.0 * escala
		draw_colored_polygon(PackedVector2Array([ponta, ponta + Vector2(-w * lado, -h),
			ponta + Vector2(-w * lado, h)]), cor)

	func _draw() -> void:
		var s := size
		var fonte := get_theme_font("font")
		var tam := get_theme_font_size("font_size")
		var foco := has_focus()
		var base := Color(1, 1, 1, 0.75 if foco else 0.35)
		_seta(Vector2(6.0, s.y * 0.45), -1, base.lerp(COR, _pulso_e), 1.0 + 0.45 * _pulso_e)
		_seta(Vector2(s.x - 6.0, s.y * 0.45), 1, base.lerp(COR, _pulso_d), 1.0 + 0.45 * _pulso_d)
		var largura := s.x - 60.0
		var y := s.y * 0.45 + tam * 0.36
		var cor_txt := COR_TEXTO if foco else COR_APAGADO.lerp(COR_TEXTO, 0.35)
		if _antigo != "" and _desliza < 1.0:
			draw_string(fonte, Vector2(30.0 - _lado * 70.0 * _desliza, y), _antigo,
				HORIZONTAL_ALIGNMENT_CENTER, largura, tam, Color(cor_txt, 1.0 - _desliza))
		if selected >= 0 and selected < _itens.size():
			draw_string(fonte, Vector2(30.0 + _lado * 70.0 * (1.0 - _desliza), y), _itens[selected],
				HORIZONTAL_ALIGNMENT_CENTER, largura, tam, Color(cor_txt, _desliza))
		var n := _itens.size()
		var passo_x := 22.0
		var x0 := s.x * 0.5 - (n * passo_x - 8.0) * 0.5
		for i in n:
			var ativo := i == selected
			draw_rect(Rect2(x0 + i * passo_x, s.y - 7.0, 14.0, 3.0),
				COR if ativo else Color(1, 1, 1, 0.18))


## A chave liga/desliga: o botão corre pelo trilho, o trilho fica vermelho e
## uma onda sai do botão. Esquerda desliga, direita liga, confirmar alterna.
class Interruptor extends Button:
	var texto_sim := "ON"
	var texto_nao := "OFF"
	var _pronto := false
	var _pos := 0.0:
		set(v):
			_pos = v
			queue_redraw()
	var _onda := 1.0:
		set(v):
			_onda = v
			queue_redraw()

	func _init() -> void:
		toggle_mode = true
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(0, 52)
		for estilo in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(estilo, StyleBoxEmpty.new())
		toggled.connect(_animar)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _ready() -> void:
		_pos = 1.0 if button_pressed else 0.0
		_pronto = true

	func _animar(ligado: bool) -> void:
		if not _pronto:
			_pos = 1.0 if ligado else 0.0
			return
		var t := create_tween().set_parallel(true)
		t.tween_property(self, "_pos", 1.0 if ligado else 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(self, "_onda", 1.0, 0.45).from(0.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		GlobalUtils.play_ui_sound(SOM_CHAVE)

	func _gui_input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_left"):
			if button_pressed:
				button_pressed = false
			accept_event()
		elif event.is_action_pressed("ui_right"):
			if not button_pressed:
				button_pressed = true
			accept_event()

	func _draw() -> void:
		var s := size
		var fonte := get_theme_font("font")
		var tam := get_theme_font_size("font_size")
		var foco := has_focus()
		var w := 74.0
		var h := 32.0
		var x := s.x - w - 4.0
		var y := (s.y - h) * 0.5
		var trilho := Color(0.22, 0.21, 0.22).lerp(COR, _pos)
		if not foco:
			trilho = trilho.darkened(0.25)
		var r := h * 0.5
		draw_rect(Rect2(x + r, y, w - h, h), trilho)
		draw_circle(Vector2(x + r, y + r), r, trilho)
		draw_circle(Vector2(x + w - r, y + r), r, trilho)
		var cx := lerpf(x + r, x + w - r, _pos)
		if _onda < 1.0:
			draw_arc(Vector2(cx, y + r), r + 22.0 * _onda, 0.0, TAU, 40,
				Color(COR.r, COR.g, COR.b, 0.7 * (1.0 - _onda)), 3.0, true)
		draw_circle(Vector2(cx, y + r), r - 4.0, Color(1, 1, 1) if foco else Color(0.82, 0.8, 0.8))
		var cor_txt := COR_TEXTO if foco else COR_APAGADO.lerp(COR_TEXTO, 0.35)
		var rotulo := texto_sim if button_pressed else texto_nao
		draw_string(fonte, Vector2(0.0, s.y * 0.5 + tam * 0.36), rotulo, HORIZONTAL_ALIGNMENT_RIGHT,
			x - 22.0, tam, cor_txt.lerp(COR.lightened(0.35), _pos * 0.6))


var bg: ColorRect
var title_label: Label
var tab_container: TabContainer
var back_btn: Button

## O que fica atrás de tudo: brilho vermelho e brasas subindo.
var _fundo: Control
var _brasas: Array[Vector4] = []   # x, y, velocidade, tamanho
var _t := 0.0
var _coluna: Control
var _filete_titulo: ColorRect
var _cabecalho: HBoxContainer
var _botoes_abas: Array[Button] = []
var _traco_aba: ColorRect
var _dica_ant: Label
var _dica_prox: Label
var _rodape: Label
var _quadro: Control
var _aba_anterior := 0
## Enquanto a entrada anima, o foco inicial não toca som.
var _abrindo := true
var _dica_controle := false

# Gameplay Tab
var tab_gameplay: MarginContainer
var lang_label: Label
var lang_option: Seletor
var run_label: Label
var run_option: Seletor
var aim_assist_label: Label
var aim_assist_check: Interruptor
var cogblade_trava_label: Label
var cogblade_trava_check: Interruptor
var balanco_check: Interruptor
var balanco_label: Label
var balanco_intensidade_slider: HSlider
var balanco_intensidade_label: Label
var aim_strength_label: Label
var aim_strength_slider: HSlider

# Controls Tab
var tab_controls: MarginContainer
var deadzone_label: Label
var deadzone_slider: HSlider
var sens_look_label: Label
var sens_look_slider: HSlider
var sens_aim_label: Label
var sens_aim_slider: HSlider
var commands_label: Label
var controls_lista: VBoxContainer
var controls_scroll: ScrollContainer
## Dispositivo com que a lista de comandos foi escrita.
var _controls_text_controle := false

# Video Tab
var tab_video: MarginContainer
var display_label: Label
var display_option: Seletor
var res_label: Label
var resolution_option: Seletor
var brightness_label: Label
var brightness_slider: HSlider
var cel_label: Label
var cel_check: Interruptor
var cel_intensity_label: Label
var cel_intensity_slider: HSlider
var _preset_option: Seletor
var _seletores_graficos: Dictionary = {}

# Debug Eventos (só visível após sequência)
var tab_debug: MarginContainer
var debug_infinite_hp_label: Label
var debug_infinite_hp_check: CheckButton
var debug_infinite_stamina_label: Label
var debug_infinite_stamina_check: CheckButton
var debug_corrida_dobrada_check: CheckButton
var debug_events_scroll: ScrollContainer
var debug_event_checks: Dictionary = {}

# Debug Itens (só visível após sequência)
var tab_debug_itens: MarginContainer
var debug_itens_scroll: ScrollContainer
var debug_itens_first: Control
var debug_rusks_spin: Button
var debug_max_mp_spin: Button
var debug_curr_mp_spin: Button

# Debug Travel Tab (só visível após sequência)
var tab_debug_travel: MarginContainer
var debug_travel_first_btn: Button

# Controle de alteração de valores numéricos via analógico direito
var _stick_val_hold_time: float = 0.0
var _stick_val_repeat_timer: float = 0.0
var _stick_val_last_dir: int = 0
var _stick_sound_timer: float = 0.0

## A bolinha do slider (gerada uma vez).
var _bolinha: ImageTexture
var _bolinha_acesa: ImageTexture


func _ready() -> void:
	self.layer = 130 # Fica acima de tudo
	self.process_mode = Node.PROCESS_MODE_ALWAYS
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Fundo
	bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.008, 0.01, 0.96)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_fundo = Control.new()
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo.draw.connect(_desenhar_fundo)
	add_child(_fundo)
	for i in BRASAS:
		_brasas.append(Vector4(randf() * 1920.0, randf() * 1080.0, randf_range(14.0, 46.0), randf_range(1.5, 3.5)))

	# A coluna do menu, centrada
	_coluna = Control.new()
	_coluna.set_anchors_preset(Control.PRESET_CENTER)
	_coluna.size = Vector2(LARGURA, ALTURA)
	_coluna.position = Vector2(-LARGURA * 0.5, -ALTURA * 0.5)
	_coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_coluna)

	# Título com o filete vermelho
	_filete_titulo = ColorRect.new()
	_filete_titulo.color = COR
	_filete_titulo.position = Vector2(0, 22)
	_filete_titulo.size = Vector2(7, 58)
	_coluna.add_child(_filete_titulo)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 56)
	title_label.add_theme_color_override("font_color", COR_TEXTO)
	title_label.add_theme_constant_override("outline_size", 8)
	title_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title_label.position = Vector2(26, 10)
	title_label.text = tr("MENU_CONFIG").to_upper()
	_coluna.add_child(title_label)

	# Abas: [LB] Gameplay  Controles  Vídeo [RB], com o traço embaixo da atual
	_cabecalho = HBoxContainer.new()
	_cabecalho.position = Vector2(0, 118)
	_cabecalho.add_theme_constant_override("separation", 34)
	_coluna.add_child(_cabecalho)
	_dica_ant = _tecla(_cabecalho, "LB")
	_traco_aba = ColorRect.new()
	_traco_aba.color = COR
	_traco_aba.size = Vector2(0, 4)
	_coluna.add_child(_traco_aba)
	var regua := ColorRect.new()
	regua.color = Color(1, 1, 1, 0.08)
	regua.position = Vector2(0, 182)
	regua.size = Vector2(LARGURA, 1)
	_coluna.add_child(regua)

	# O quadro das abas: um Control comum, pra a troca de aba poder deslizar
	_quadro = Control.new()
	_quadro.position = Vector2(0, 210)
	_quadro.size = Vector2(LARGURA, 690)
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coluna.add_child(_quadro)
	tab_container = TabContainer.new()
	tab_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	tab_container.tabs_visible = false
	tab_container.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_quadro.add_child(tab_container)

	# Ordem das Abas: Gameplay, Controles, Vídeo, e Debugs se destravados
	_build_gameplay_tab()
	_build_controls_tab()
	_build_video_tab()
	if GlobalEvents.debug_mode_unlocked:
		# Os dados em memória são os do jogo em andamento (ou, no menu principal,
		# os do último slot lido); o que mudar aqui vai pro slot escolhido.
		_build_debug_tab()
		_build_debug_itens_tab()
		_build_debug_travel_tab()

	for i in tab_container.get_tab_count():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.add_theme_font_size_override("font_size", 28)
		b.add_theme_color_override("font_color", COR_APAGADO)
		b.add_theme_color_override("font_hover_color", COR_TEXTO)
		b.add_theme_color_override("font_pressed_color", COR_TEXTO)
		b.add_theme_color_override("font_focus_color", COR_APAGADO)
		b.pressed.connect(_ir_para_aba.bind(i))
		_cabecalho.add_child(b)
		_botoes_abas.append(b)
	_dica_prox = _tecla(_cabecalho, "RB")
	_update_tab_titles()

	# BOTÃO VOLTAR
	back_btn = Button.new()
	back_btn.text = "◀  " + tr("BTN_BACK").to_upper()
	back_btn.add_theme_font_size_override("font_size", 26)
	back_btn.custom_minimum_size = Vector2(260, 56)
	back_btn.position = Vector2(0, 924)
	back_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_estilizar_botao(back_btn)
	back_btn.pressed.connect(_on_back_pressed)
	back_btn.focus_entered.connect(_som_de_foco)
	back_btn.mouse_entered.connect(back_btn.grab_focus)
	_coluna.add_child(back_btn)

	# Rodapé: o que cada botão faz
	_rodape = Label.new()
	_rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rodape.add_theme_font_size_override("font_size", 20)
	_rodape.add_theme_color_override("font_color", Color(0.62, 0.6, 0.6))
	_rodape.position = Vector2(LARGURA - 900.0, 940)
	_rodape.size = Vector2(900, 30)
	_coluna.add_child(_rodape)
	_atualizar_dicas()

	tab_container.tab_changed.connect(_aba_mudou)
	_entrar()
	_focus_first_item()


func _focus_first_item() -> void:
	await get_tree().process_frame # Espera um frame para garantir que os nós estão prontos
	if tab_container.current_tab == 0 and is_instance_valid(lang_option):
		lang_option.grab_focus()
	elif tab_container.current_tab == 1 and is_instance_valid(deadzone_slider):
		deadzone_slider.grab_focus()
	elif tab_container.current_tab == 2 and is_instance_valid(display_option):
		display_option.grab_focus()
	elif tab_container.current_tab == 3 and is_instance_valid(debug_infinite_hp_check):
		debug_infinite_hp_check.grab_focus()
	elif tab_container.current_tab == 4 and is_instance_valid(debug_itens_first):
		debug_itens_first.grab_focus()
	elif tab_container.current_tab == 5 and is_instance_valid(debug_travel_first_btn):
		debug_travel_first_btn.grab_focus()


# --- animações ------------------------------------------------------------------

## Abertura: o fundo escurece, o título entra da esquerda, o filete cresce, as
## abas aparecem e as linhas da aba entram em cascata.
func _entrar() -> void:
	_abrindo = true
	bg.modulate.a = 0.0
	_fundo.modulate.a = 0.0
	title_label.modulate.a = 0.0
	_cabecalho.modulate.a = 0.0
	back_btn.modulate.a = 0.0
	_rodape.modulate.a = 0.0
	_filete_titulo.scale = Vector2(1, 0)
	_filete_titulo.pivot_offset = Vector2(0, 29)
	var t := create_tween().set_parallel(true)
	t.tween_property(bg, "modulate:a", 1.0, 0.25)
	t.tween_property(_fundo, "modulate:a", 1.0, 0.6)
	t.tween_property(_filete_titulo, "scale:y", 1.0, 0.3).set_delay(0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(title_label, "modulate:a", 1.0, 0.3).set_delay(0.08)
	t.tween_property(title_label, "position:x", 26.0, 0.4).from(-30.0).set_delay(0.08) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_cabecalho, "modulate:a", 1.0, 0.3).set_delay(0.18)
	t.tween_property(_cabecalho, "position:y", 118.0, 0.35).from(100.0).set_delay(0.18) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(back_btn, "modulate:a", 1.0, 0.3).set_delay(0.4)
	t.tween_property(_rodape, "modulate:a", 1.0, 0.3).set_delay(0.45)
	_cascata(tab_container.get_current_tab_control(), 0.22, 0)
	_posicionar_traco(false)
	_pintar_abas()
	get_tree().create_timer(0.5, true, false, true).timeout.connect(func() -> void: _abrindo = false)


## As linhas de uma aba entram uma a uma: aparecem e o nome desliza pro lugar.
func _cascata(pagina: Control, atraso: float, lado: int) -> void:
	if pagina == null:
		return
	var i := 0
	for linha in pagina.find_children("*", "PanelContainer", true, false):
		if not linha is Linha:
			continue
		var l := linha as Linha
		var recuo := l.get_meta("recuo") as Control
		l.modulate.a = 0.0
		var t := l.create_tween().set_parallel(true)
		t.tween_property(l, "modulate:a", l.get_meta("alfa", 1.0) as float, 0.25).set_delay(atraso + i * 0.045)
		if recuo:
			var alvo := 14.0 if l.foco > 0.5 else 0.0
			t.tween_property(recuo, "custom_minimum_size:x", alvo, 0.35).from(60.0 if lado >= 0 else 0.0) \
				.set_delay(atraso + i * 0.045).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		i += 1


func _aba_mudou(idx: int) -> void:
	var lado := 1 if idx > _aba_anterior else -1
	_aba_anterior = idx
	GlobalUtils.play_ui_sound(SOM_ABA)
	var t := create_tween().set_parallel(true)
	t.tween_property(tab_container, "position:x", 0.0, 0.3).from(90.0 * lado) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(tab_container, "modulate:a", 1.0, 0.22).from(0.0)
	_cascata(tab_container.get_current_tab_control(), 0.04, lado)
	_posicionar_traco(true)
	_pintar_abas()
	_focus_first_item()


func _ir_para_aba(i: int) -> void:
	if i != tab_container.current_tab:
		tab_container.current_tab = clampi(i, 0, tab_container.get_tab_count() - 1)


## O traço vermelho corre até ficar embaixo da aba atual, da largura do nome.
func _posicionar_traco(animar: bool) -> void:
	await get_tree().process_frame
	if not is_instance_valid(_traco_aba) or _botoes_abas.is_empty():
		return
	var b := _botoes_abas[clampi(tab_container.current_tab, 0, _botoes_abas.size() - 1)]
	var x := _cabecalho.position.x + b.position.x + 8.0
	var w := b.size.x - 16.0
	var y := 176.0
	if not animar:
		_traco_aba.position = Vector2(x + w * 0.5, y)
		_traco_aba.size = Vector2(0, 4)
		var t0 := create_tween().set_parallel(true)
		t0.tween_property(_traco_aba, "position:x", x, 0.35).set_delay(0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t0.tween_property(_traco_aba, "size:x", w, 0.35).set_delay(0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		return
	var t := create_tween().set_parallel(true)
	t.tween_property(_traco_aba, "position", Vector2(x, y), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_traco_aba, "size:x", w, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## A aba atual em branco e um pouco maior; as outras apagadas.
func _pintar_abas() -> void:
	for i in _botoes_abas.size():
		var b := _botoes_abas[i]
		var atual := i == tab_container.current_tab
		var cor := COR_TEXTO if atual else COR_APAGADO
		b.add_theme_color_override("font_color", cor)
		b.add_theme_color_override("font_focus_color", cor)
		b.pivot_offset = b.size * 0.5
		var t := b.create_tween()
		t.tween_property(b, "scale", Vector2.ONE * (1.08 if atual else 1.0), 0.22) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	for i in _brasas.size():
		var b := _brasas[i]
		b.y -= b.z * delta
		b.x += sin(_t * 0.7 + i) * 6.0 * delta
		if b.y < -10.0:
			b = Vector4(randf() * 1920.0, 1090.0, randf_range(14.0, 46.0), randf_range(1.5, 3.5))
		_brasas[i] = b
	_fundo.queue_redraw()
	if GlobalEvents.usando_controle != _dica_controle:
		_atualizar_dicas()
	# trocou de dispositivo com o menu aberto: a lista de comandos acompanha
	if is_instance_valid(controls_lista) and GlobalEvents.usando_controle != _controls_text_controle:
		_update_controls_text()

	# o analógico direito só mexe nos números do debug: slider de configuração
	# não anda com ele (só com o direcional / analógico esquerdo)
	var active_target := _get_active_spin_or_slider()
	if active_target.has("slider"):
		pass
	elif not active_target.is_empty():
		_process_stick_value_change(active_target, delta)
	else:
		if tab_container.current_tab == 1 and is_instance_valid(controls_scroll):
			var joy_y = Input.get_axis("ui_look_up", "ui_look_down")
			if abs(joy_y) > 0.1:
				controls_scroll.scroll_vertical += int(joy_y * 600 * delta)
		elif tab_container.current_tab == 3 and is_instance_valid(debug_events_scroll):
			var joy_y = Input.get_axis("ui_look_up", "ui_look_down")
			if abs(joy_y) > 0.1:
				debug_events_scroll.scroll_vertical += int(joy_y * 600 * delta)
		elif tab_container.current_tab == 4 and is_instance_valid(debug_itens_scroll):
			var joy_y = Input.get_axis("ui_look_up", "ui_look_down")
			if abs(joy_y) > 0.1:
				debug_itens_scroll.scroll_vertical += int(joy_y * 600 * delta)


## Um brilho vermelho em baixo à esquerda e no alto à direita, uma vinheta, e
## as brasas subindo devagar.
func _desenhar_fundo() -> void:
	var tam := _fundo.size
	var pulso := 0.85 + 0.15 * sin(_t * 0.9)
	for k in 10:
		var f := 1.0 - k / 10.0
		_fundo.draw_circle(Vector2(tam.x * 0.08, tam.y * 1.02), 700.0 * f, Color(0.55, 0.04, 0.02, 0.022 * pulso))
		_fundo.draw_circle(Vector2(tam.x * 0.96, tam.y * -0.05), 520.0 * f, Color(0.45, 0.03, 0.02, 0.018 * pulso))
	for b in _brasas:
		var a := clampf(b.y / tam.y, 0.0, 1.0) * 0.5
		_fundo.draw_rect(Rect2(b.x, b.y, b.w, b.w), Color(1.0, 0.32, 0.12, a))


func _som_de_foco() -> void:
	if not _abrindo:
		GlobalUtils.play_ui_sound(SOM_FOCO)


## Uma tecla desenhada (LB, RB, 1, 2...) nas pontas das abas.
func _tecla(pai: Control, texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(54, 34)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(0.85, 0.83, 0.83))
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(1, 1, 1, 0.06)
	caixa.border_color = Color(1, 1, 1, 0.3)
	caixa.set_border_width_all(1)
	caixa.set_corner_radius_all(6)
	l.add_theme_stylebox_override("normal", caixa)
	pai.add_child(l)
	return l


func _atualizar_dicas() -> void:
	_dica_controle = GlobalEvents.usando_controle
	if is_instance_valid(_dica_ant):
		_dica_ant.text = "LB" if _dica_controle else "1"
		_dica_prox.text = "RB" if _dica_controle else "2"
	if is_instance_valid(_rodape):
		var mudar := "◀ ▶" if _dica_controle else "← →"
		var voltar := "B" if _dica_controle else "Esc"
		var abas := "LB / RB" if _dica_controle else "1 / 2"
		_rodape.text = "%s  %s      %s  %s      %s  %s" % [mudar, tr("CONFIG_DICA_MUDAR"), abas,
			tr("CONFIG_DICA_ABA"), voltar, tr("BTN_BACK")]


func _estilizar_botao(b: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1, 1, 1, 0.04)
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 22
	normal.content_margin_right = 22
	var foco := normal.duplicate() as StyleBoxFlat
	foco.bg_color = Color(COR.r, COR.g, COR.b, 0.28)
	foco.border_color = COR
	foco.border_width_left = 5
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", foco)
	b.add_theme_stylebox_override("focus", foco)
	b.add_theme_stylebox_override("pressed", foco)
	b.add_theme_color_override("font_color", COR_APAGADO.lerp(COR_TEXTO, 0.4))
	b.add_theme_color_override("font_focus_color", COR_TEXTO)
	b.add_theme_color_override("font_hover_color", COR_TEXTO)


# --- as linhas ------------------------------------------------------------------

## Uma opção: nome à esquerda, o controle (e o valor, se houver) à direita.
## Devolve o Label do nome (com a linha em `get_meta("linha")`).
func _linha(pai: Control, titulo: String, controle: Control, valor: Label = null) -> Label:
	var linha := Linha.new()
	linha.custom_minimum_size = Vector2(0, ALTURA_LINHA)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 0)
	linha.add_child(hb)
	var recuo := Control.new()
	recuo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(recuo)
	var rot := Label.new()
	rot.text = titulo
	rot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rot.add_theme_font_size_override("font_size", 25)
	rot.add_theme_color_override("font_color", COR_APAGADO)
	hb.add_child(rot)
	var area := HBoxContainer.new()
	area.custom_minimum_size = Vector2(LARGURA_CONTROLE, 0)
	area.add_theme_constant_override("separation", 18)
	hb.add_child(area)
	controle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	controle.add_theme_font_size_override("font_size", 24)
	area.add_child(controle)
	if valor:
		area.add_child(valor)
	pai.add_child(linha)
	linha.set_meta("recuo", recuo)
	rot.set_meta("linha", linha)
	controle.focus_entered.connect(_foco_na_linha.bind(linha, rot, recuo, true))
	controle.focus_exited.connect(_foco_na_linha.bind(linha, rot, recuo, false))
	linha.mouse_entered.connect(func() -> void:
		if controle.focus_mode != Control.FOCUS_NONE and not controle.has_focus():
			controle.grab_focus())
	return rot


func _foco_na_linha(linha: Linha, rot: Label, recuo: Control, sim: bool) -> void:
	if linha.has_meta("tween"):
		var velho := linha.get_meta("tween") as Tween
		if velho and velho.is_valid():
			velho.kill()
	var t := linha.create_tween().set_parallel(true)
	linha.set_meta("tween", t)
	var dur := 0.22 if sim else 0.16
	t.tween_property(linha, "foco", 1.0 if sim else 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(recuo, "custom_minimum_size:x", 14.0 if sim else 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var de: Color = rot.get_theme_color("font_color")
	t.tween_method(func(c: Color) -> void: rot.add_theme_color_override("font_color", c),
		de, COR_TEXTO if sim else COR_APAGADO, dur)
	if sim:
		_som_de_foco()


## O valor ao lado do slider ("70%"); pipoca e acende a cada mudança.
func _valor(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.custom_minimum_size = Vector2(92, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 25)
	l.add_theme_color_override("font_color", COR_TEXTO)
	return l


func _pipocar_valor(l: Label, texto: String) -> void:
	if not is_instance_valid(l) or l.text == texto:
		return
	l.text = texto
	l.pivot_offset = Vector2(l.size.x * 0.85, l.size.y * 0.5)
	if l.has_meta("tween"):
		var velho := l.get_meta("tween") as Tween
		if velho and velho.is_valid():
			velho.kill()
	var t := l.create_tween().set_parallel(true)
	l.set_meta("tween", t)
	t.tween_property(l, "scale", Vector2.ONE, 0.25).from(Vector2.ONE * 1.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "self_modulate", Color.WHITE, 0.3).from(Color(1.6, 0.55, 0.45))


func _slider(minimo: float, maximo: float, passo: float, atual: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = passo
	s.value = atual
	s.custom_minimum_size = Vector2(0, 32)
	_estilizar_slider(s)
	return s


func _estilizar_slider(s: HSlider) -> void:
	if _bolinha == null:
		_bolinha = _gerar_bolinha(Color(0.92, 0.9, 0.9), Color(0, 0, 0, 0))
		_bolinha_acesa = _gerar_bolinha(Color(1, 1, 1), COR)
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color(1, 1, 1, 0.12)
	trilho.set_corner_radius_all(4)
	trilho.content_margin_top = 4
	trilho.content_margin_bottom = 4
	var cheio := trilho.duplicate() as StyleBoxFlat
	cheio.bg_color = COR.darkened(0.35)
	var cheio_aceso := trilho.duplicate() as StyleBoxFlat
	cheio_aceso.bg_color = COR
	s.add_theme_stylebox_override("slider", trilho)
	s.add_theme_stylebox_override("grabber_area", cheio)
	s.add_theme_stylebox_override("grabber_area_highlight", cheio_aceso)
	s.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	s.add_theme_icon_override("grabber", _bolinha)
	s.add_theme_icon_override("grabber_highlight", _bolinha_acesa)
	s.add_theme_icon_override("grabber_disabled", _bolinha)
	# com foco o trilho cheio acende (o highlight do Godot é só do mouse)
	s.focus_entered.connect(func() -> void: s.add_theme_stylebox_override("grabber_area", cheio_aceso); s.add_theme_icon_override("grabber", _bolinha_acesa))
	s.focus_exited.connect(func() -> void: s.add_theme_stylebox_override("grabber_area", cheio); s.add_theme_icon_override("grabber", _bolinha))


func _gerar_bolinha(miolo: Color, anel: Color) -> ImageTexture:
	var n := 26
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(n, n) * 0.5
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var cor := Color(0, 0, 0, 0)
			if d < 8.5:
				cor = miolo
				cor.a = clampf(9.0 - d, 0.0, 1.0)
			elif d < 12.5 and anel.a > 0.0:
				cor = anel
				cor.a = clampf(12.5 - d, 0.0, 1.0) * 0.9
			img.set_pixel(x, y, cor)
	return ImageTexture.create_from_image(img)


func _secao(pai: Control, titulo: String) -> Label:
	var caixa := HBoxContainer.new()
	caixa.add_theme_constant_override("separation", 14)
	var l := Label.new()
	l.text = titulo.to_upper()
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", COR.lightened(0.25))
	caixa.add_child(l)
	var traco := ColorRect.new()
	traco.color = Color(COR.r, COR.g, COR.b, 0.35)
	traco.custom_minimum_size = Vector2(0, 1)
	traco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	traco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caixa.add_child(traco)
	pai.add_child(caixa)
	return l


func _pagina(nome: String) -> MarginContainer:
	var p := MarginContainer.new()
	p.name = nome
	p.add_theme_constant_override("margin_left", 0)
	p.add_theme_constant_override("margin_right", 0)
	p.add_theme_constant_override("margin_top", 6)
	p.add_theme_constant_override("margin_bottom", 6)
	return p


func _interruptor(ligado: bool) -> Interruptor:
	var i := Interruptor.new()
	i.texto_sim = tr("CONFIG_LIGADO")
	i.texto_nao = tr("CONFIG_DESLIGADO")
	i.button_pressed = ligado
	return i


func _input(event: InputEvent) -> void:
	var is_back = event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_B and event.pressed)

	# ui_r1 é o LB / tecla 2 e ui_l1 o RB / tecla 1: no controle o LB vai pra
	# esquerda, no teclado o 1 vai pra esquerda e o 2 pra direita
	if event.is_action_pressed("ui_r1") or event.is_action_pressed("ui_l1"):
		var pra_esquerda: bool = event.is_action_pressed("ui_r1") != (event is InputEventKey)
		if pra_esquerda:
			_ir_para_aba(maxi(0, tab_container.current_tab - 1))
		else:
			_ir_para_aba(mini(tab_container.get_tab_count() - 1, tab_container.current_tab + 1))
		get_viewport().set_input_as_handled()
		return

	if is_back:
		back_btn.pressed.emit()
		get_viewport().set_input_as_handled()

func _get_active_spin_or_slider() -> Dictionary:
	var focus_owner = get_viewport().gui_get_focus_owner() if get_viewport() else null
	if not is_instance_valid(focus_owner):
		return {}
	if focus_owner is SpinBox:
		return {"spin": focus_owner}
	elif focus_owner.get_parent() is SpinBox:
		return {"spin": focus_owner.get_parent() as SpinBox}
	elif focus_owner is HSlider:
		return {"slider": focus_owner}
	return {}

func _process_stick_value_change(target: Dictionary, delta: float) -> void:
	var joy_x = Input.get_axis("ui_look_left", "ui_look_right")
	var joy_y = Input.get_axis("ui_look_down", "ui_look_up") # Cima = positivo (+1.0)

	var input_dir := 0
	if abs(joy_x) >= abs(joy_y):
		if abs(joy_x) > 0.25:
			input_dir = 1 if joy_x > 0 else -1
	else:
		if abs(joy_y) > 0.25:
			input_dir = 1 if joy_y > 0 else -1

	if input_dir == 0:
		_stick_val_last_dir = 0
		_stick_val_hold_time = 0.0
		_stick_val_repeat_timer = 0.0
		_stick_sound_timer = 0.0
		return

	if _stick_val_last_dir != input_dir:
		_stick_val_last_dir = input_dir
		_stick_val_hold_time = 0.0
		_stick_val_repeat_timer = 0.30 # Delay inicial antes da aceleração
		_stick_sound_timer = 0.0
		_apply_value_step(target, input_dir, 1.0, true)
	else:
		_stick_val_hold_time += delta
		_stick_val_repeat_timer -= delta
		_stick_sound_timer -= delta
		if _stick_val_repeat_timer <= 0.0:
			var mult := 1.0
			if _stick_val_hold_time > 3.5:
				mult = 100.0
			elif _stick_val_hold_time > 2.0:
				mult = 20.0
			elif _stick_val_hold_time > 1.0:
				mult = 5.0
			else:
				mult = 1.0

			_stick_val_repeat_timer = 0.05
			var play_sound := false
			if _stick_sound_timer <= 0.0:
				play_sound = true
				_stick_sound_timer = 0.12
			_apply_value_step(target, input_dir, mult, play_sound)

func _apply_value_step(target: Dictionary, dir: int, mult: float, play_sound: bool) -> void:
	if target.has("spin"):
		var spin: SpinBox = target["spin"]
		if is_instance_valid(spin):
			var step: float = maxf(float(spin.step), 1.0)
			if spin.max_value >= 10000:
				step = step * mult
			elif spin.max_value >= 500:
				step = step * minf(mult, 25.0)
			elif spin.max_value >= 100:
				step = step * minf(mult, 5.0)

			var new_val: float = clampf(float(spin.value) + (float(dir) * step), float(spin.min_value), float(spin.max_value))
			if new_val != spin.value:
				spin.value = new_val
				if is_instance_valid(spin.get_line_edit()):
					spin.get_line_edit().text = str(int(new_val) if spin.step >= 1.0 else new_val)
				if play_sound:
					GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
	elif target.has("slider"):
		var slider: HSlider = target["slider"]
		if is_instance_valid(slider):
			var step: float = maxf(float(slider.step), 1.0)
			var new_val: float = clampf(float(slider.value) + (float(dir) * step), float(slider.min_value), float(slider.max_value))
			if new_val != slider.value:
				slider.value = new_val
				if play_sound:
					GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")

func _update_tab_titles():
	for i in _botoes_abas.size():
		if i < CHAVES_ABAS.size():
			_botoes_abas[i].text = tr(CHAVES_ABAS[i]).to_upper()


func _build_gameplay_tab():
	tab_gameplay = _pagina("Gameplay")

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	tab_gameplay.add_child(vbox)

	# Idioma
	lang_option = Seletor.new()
	for i in SaveManager.IDIOMAS.size():
		lang_option.add_item(tr(CHAVES_IDIOMA[i]), i)
	lang_option.select(maxi(0, SaveManager.IDIOMAS.find(SaveManager.idioma_atual())))
	lang_option.item_selected.connect(_on_lang_selected)
	lang_label = _linha(vbox, tr("CONFIG_LANGUAGE"), lang_option)

	# Modo de Corrida
	run_option = Seletor.new()
	run_option.add_item(tr("CONFIG_RUN_HOLD"), 0)
	run_option.add_item(tr("CONFIG_RUN_TOGGLE"), 1)
	if SaveManager.config["run_mode"] == "hold": run_option.select(0)
	else: run_option.select(1)
	run_option.item_selected.connect(_on_run_selected)
	run_label = _linha(vbox, tr("CONFIG_RUN_MODE"), run_option)

	# Balanço da câmera na corrida (Maycow normal)
	balanco_check = _interruptor(SaveManager.config.get("balanco_corrida", true))
	balanco_check.toggled.connect(func(ligado: bool) -> void:
		SaveManager.config["balanco_corrida"] = ligado
		_update_balanco_ui())
	balanco_label = _linha(vbox, tr("CONFIG_BALANCO_CORRIDA"), balanco_check)

	# Intensidade do balanço (só faz efeito com ele ligado). 100% é o balanço
	# de antes, o máximo (2026-12-06).
	balanco_intensidade_slider = _slider(5, 100, 5, round(float(SaveManager.config.get("balanco_intensidade", 1.0)) * 100.0))
	var valor_balanco := _valor("%d%%" % int(balanco_intensidade_slider.value))
	balanco_intensidade_slider.value_changed.connect(func(v: float) -> void:
		SaveManager.config["balanco_intensidade"] = v / 100.0
		_pipocar_valor(valor_balanco, "%d%%" % int(v)))
	balanco_intensidade_label = _linha(vbox, tr("CONFIG_BALANCO_INTENSIDADE"), balanco_intensidade_slider, valor_balanco)
	_update_balanco_ui()

	# Assistente de mira
	aim_assist_check = _interruptor(SaveManager.config.get("aim_assist", true))
	aim_assist_check.toggled.connect(_on_aim_assist_toggled)
	aim_assist_label = _linha(vbox, tr("CONFIG_AIM_ASSIST"), aim_assist_check)

	# Intensidade da assistência (só faz efeito com ela ligada)
	aim_strength_slider = _slider(10, 200, 5, round(SaveManager.config.get("aim_assist_strength", 0.1) * 100.0))
	var valor := _valor("%d%%" % int(aim_strength_slider.value))
	aim_strength_slider.value_changed.connect(_on_aim_strength_changed)
	aim_strength_slider.value_changed.connect(func(v: float) -> void: _pipocar_valor(valor, "%d%%" % int(v)))
	aim_strength_label = _linha(vbox, tr("CONFIG_AIM_ASSIST_STRENGTH"), aim_strength_slider, valor)

	# Cogblade: trava a mira só segurando o gatilho esquerdo (desligado = a
	# trava automática de sempre)
	cogblade_trava_check = _interruptor(SaveManager.config.get("cogblade_trava_gatilho", false))
	cogblade_trava_check.toggled.connect(func(ligado: bool) -> void:
		SaveManager.config["cogblade_trava_gatilho"] = ligado)
	cogblade_trava_label = _linha(vbox, tr("CONFIG_COGBLADE_TRAVA"), cogblade_trava_check)

	_update_aim_assist_ui()

	tab_container.add_child(tab_gameplay)

func _on_aim_assist_toggled(pressed: bool) -> void:
	SaveManager.config["aim_assist"] = pressed
	_update_aim_assist_ui()

func _on_aim_strength_changed(value: float) -> void:
	# O slider trabalha em 10-200% pra ficar legível; o componente usa 0.1-2.0.
	SaveManager.config["aim_assist_strength"] = value / 100.0
	_update_aim_assist_ui()

func _update_balanco_ui() -> void:
	if not is_instance_valid(balanco_intensidade_slider): return
	var on: bool = SaveManager.config.get("balanco_corrida", true)
	balanco_intensidade_slider.editable = on
	balanco_intensidade_slider.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	if is_instance_valid(balanco_intensidade_label):
		balanco_intensidade_label.text = tr("CONFIG_BALANCO_INTENSIDADE")
		_apagar_linha(balanco_intensidade_label, not on)

func _update_aim_assist_ui() -> void:
	if not is_instance_valid(aim_strength_slider): return
	var on: bool = SaveManager.config.get("aim_assist", true)
	aim_strength_slider.editable = on
	aim_strength_slider.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	if is_instance_valid(aim_strength_label):
		aim_strength_label.text = tr("CONFIG_AIM_ASSIST_STRENGTH")
		_apagar_linha(aim_strength_label, not on)

## Linha que não vale agora (a dependência está desligada): fica apagada.
func _apagar_linha(rot: Label, apagada: bool) -> void:
	var linha := rot.get_meta("linha") as Control
	if linha == null:
		return
	var alfa := 0.35 if apagada else 1.0
	linha.set_meta("alfa", alfa)
	if not linha.is_inside_tree():
		linha.modulate.a = alfa
		return
	var t := linha.create_tween()
	t.tween_property(linha, "modulate:a", alfa, 0.2)

func _build_controls_tab():
	tab_controls = _pagina("Controles")

	controls_scroll = ScrollContainer.new()
	controls_scroll.follow_focus = true
	controls_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_estilizar_rolagem(controls_scroll)
	tab_controls.add_child(controls_scroll)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	controls_scroll.add_child(vbox)

	# Deadzone
	deadzone_slider = _slider(0.0, 0.5, 0.05, SaveManager.config["deadzone"])
	var v_dead := _valor("%d%%" % roundi(deadzone_slider.value * 100.0))
	deadzone_slider.value_changed.connect(func(v): SaveManager.config["deadzone"] = v; SaveManager.apply_configs())
	deadzone_slider.value_changed.connect(func(v: float) -> void: _pipocar_valor(v_dead, "%d%%" % roundi(v * 100.0)))
	deadzone_label = _linha(vbox, tr("CONFIG_DEADZONE"), deadzone_slider, v_dead)

	# Sensibilidade Normal
	sens_look_slider = _slider(0.1, 3.0, 0.1, SaveManager.config["sensitivity_look"])
	var v_look := _valor("%.1f×" % sens_look_slider.value)
	sens_look_slider.value_changed.connect(func(v): SaveManager.config["sensitivity_look"] = v)
	sens_look_slider.value_changed.connect(func(v: float) -> void: _pipocar_valor(v_look, "%.1f×" % v))
	sens_look_label = _linha(vbox, tr("CONFIG_SENS_LOOK"), sens_look_slider, v_look)

	# Sensibilidade Mira
	sens_aim_slider = _slider(0.1, 3.0, 0.1, SaveManager.config["sensitivity_aim"])
	var v_aim := _valor("%.1f×" % sens_aim_slider.value)
	sens_aim_slider.value_changed.connect(func(v): SaveManager.config["sensitivity_aim"] = v)
	sens_aim_slider.value_changed.connect(func(v: float) -> void: _pipocar_valor(v_aim, "%.1f×" % v))
	sens_aim_label = _linha(vbox, tr("CONFIG_SENS_AIM"), sens_aim_slider, v_aim)

	# Comandos
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 14)
	vbox.add_child(espaco)
	commands_label = _secao(vbox, tr("CONFIG_MAPPED_CONTROLS").trim_suffix(":").trim_suffix("："))

	controls_lista = VBoxContainer.new()
	controls_lista.add_theme_constant_override("separation", 2)
	vbox.add_child(controls_lista)
	_update_controls_text()

	tab_container.add_child(tab_controls)

## A rolagem fininha, no vermelho do menu.
func _estilizar_rolagem(scroll: ScrollContainer) -> void:
	var barra := scroll.get_v_scroll_bar()
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color(1, 1, 1, 0.05)
	trilho.set_corner_radius_all(3)
	trilho.content_margin_left = 3
	trilho.content_margin_right = 3
	var pega := StyleBoxFlat.new()
	pega.bg_color = COR.darkened(0.3)
	pega.set_corner_radius_all(3)
	var pega_acesa := pega.duplicate() as StyleBoxFlat
	pega_acesa.bg_color = COR
	barra.add_theme_stylebox_override("scroll", trilho)
	barra.add_theme_stylebox_override("grabber", pega)
	barra.add_theme_stylebox_override("grabber_highlight", pega_acesa)
	barra.add_theme_stylebox_override("grabber_pressed", pega_acesa)

func _update_controls_text():
	# só o dispositivo em uso: quem está no controle não lê tecla nenhuma
	_controls_text_controle = GlobalEvents.usando_controle
	var pad = _controls_text_controle
	for c in controls_lista.get_children():
		c.queue_free()
	var par := false
	# cada linha: [título, no controle, no teclado/mouse]; "" = cabeçalho
	for linha in LINHAS_DOS_CONTROLES:
		if linha[1] == "":
			var cab := Label.new()
			cab.text = tr(linha[0])
			cab.add_theme_font_size_override("font_size", 20)
			cab.add_theme_color_override("font_color", COR_TEXTO)
			var margem := MarginContainer.new()
			margem.add_theme_constant_override("margin_top", 12)
			margem.add_theme_constant_override("margin_bottom", 4)
			margem.add_theme_constant_override("margin_left", 6)
			margem.add_child(cab)
			controls_lista.add_child(margem)
			par = false
			continue
		var faixa := PanelContainer.new()
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color(1, 1, 1, 0.045 if par else 0.02)
		fundo.content_margin_left = 18
		fundo.content_margin_right = 12
		fundo.content_margin_top = 5
		fundo.content_margin_bottom = 5
		faixa.add_theme_stylebox_override("panel", fundo)
		par = not par
		var hb := HBoxContainer.new()
		faixa.add_child(hb)
		var acao := Label.new()
		acao.text = tr(linha[0])
		acao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		acao.add_theme_font_size_override("font_size", 20)
		acao.add_theme_color_override("font_color", Color(0.72, 0.7, 0.7))
		hb.add_child(acao)
		var tecla := Label.new()
		tecla.text = tr(linha[1] if pad else linha[2])
		tecla.add_theme_font_size_override("font_size", 19)
		tecla.add_theme_color_override("font_color", COR_TEXTO)
		var caixa := StyleBoxFlat.new()
		caixa.bg_color = Color(1, 1, 1, 0.05)
		caixa.border_color = Color(1, 1, 1, 0.22)
		caixa.set_border_width_all(1)
		caixa.set_corner_radius_all(5)
		caixa.content_margin_left = 10
		caixa.content_margin_right = 10
		caixa.content_margin_top = 1
		caixa.content_margin_bottom = 1
		tecla.add_theme_stylebox_override("normal", caixa)
		hb.add_child(tecla)
		controls_lista.add_child(faixa)

func _build_video_tab():
	tab_video = _pagina("Vídeo")

	# com as opções gráficas a aba passou da altura do quadro: rola
	var rolagem := ScrollContainer.new()
	rolagem.follow_focus = true
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_estilizar_rolagem(rolagem)
	tab_video.add_child(rolagem)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	rolagem.add_child(vbox)

	# Display Mode
	display_option = Seletor.new()
	display_option.add_item(tr("CONFIG_DISPLAY_FULLSCREEN"), 0)
	display_option.add_item(tr("CONFIG_DISPLAY_WINDOWED"), 1)

	var cur_mode = SaveManager.config.get("display_mode", "windowed")
	if cur_mode == "fullscreen":
		display_option.select(0)
	else:
		display_option.select(1)

	display_option.item_selected.connect(_on_display_mode_selected)
	display_label = _linha(vbox, tr("CONFIG_DISPLAY_MODE"), display_option)

	# Resolution
	resolution_option = Seletor.new()
	resolution_option.add_item("720p", 0)
	resolution_option.add_item("1080p", 1)
	resolution_option.add_item("1440p", 2)

	var r_val = SaveManager.config["resolution"]
	if r_val == "720p": resolution_option.select(0)
	elif r_val == "1080p": resolution_option.select(1)
	else: resolution_option.select(2)

	resolution_option.item_selected.connect(_on_resolution_selected)
	res_label = _linha(vbox, tr("CONFIG_RESOLUTION"), resolution_option)

	# Brightness
	brightness_slider = _slider(0.1, 2.0, 0.1, SaveManager.config["brightness"])
	var v_brilho := _valor("%d%%" % roundi(brightness_slider.value * 100.0))
	brightness_slider.value_changed.connect(func(v): SaveManager.config["brightness"] = v; SaveManager.apply_configs())
	brightness_slider.value_changed.connect(func(v: float) -> void: _pipocar_valor(v_brilho, "%d%%" % roundi(v * 100.0)))
	brightness_label = _linha(vbox, tr("CONFIG_BRIGHTNESS"), brightness_slider, v_brilho)

	# Cel Shading (filtro cartoon por cima do 3D)
	cel_check = _interruptor(SaveManager.config.get("cel_shading", false))
	cel_check.toggled.connect(_on_cel_shading_toggled)
	cel_label = _linha(vbox, tr("CONFIG_CEL_SHADING"), cel_check)

	# Intensidade: só faz sentido dentro da faixa em que o efeito fica bom.
	cel_intensity_slider = _slider(55, 85, 1, round(SaveManager.config.get("cel_shading_intensity", 0.65) * 100.0))
	var v_cel := _valor("%d%%" % int(cel_intensity_slider.value))
	cel_intensity_slider.value_changed.connect(_on_cel_intensity_changed)
	cel_intensity_slider.value_changed.connect(func(v: float) -> void: _pipocar_valor(v_cel, "%d%%" % int(v)))
	cel_intensity_label = _linha(vbox, tr("CONFIG_CEL_SHADING_INTENSITY"), cel_intensity_slider, v_cel)

	_update_cel_shading_ui()

	_build_opcoes_graficas(vbox)

	tab_container.add_child(tab_video)


## Qualidade gráfica (preset) e as opções avulsas que ela controla, mais VSync,
## limite e contador de FPS. A regra de cada uma mora em `qualidade_grafica.gd`.
func _build_opcoes_graficas(vbox: VBoxContainer) -> void:
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 14)
	vbox.add_child(espaco)
	_secao(vbox, tr("CONFIG_SECAO_GRAFICOS"))

	var cfg: Dictionary = SaveManager.config
	_seletores_graficos.clear()

	_preset_option = Seletor.new()
	for nome in QualidadeGrafica.ORDEM_PRESETS:
		_preset_option.add_item(tr("CONFIG_QUALIDADE_" + String(nome).to_upper()))
	_preset_option.select(QualidadeGrafica.ORDEM_PRESETS.find(QualidadeGrafica.preset_atual(cfg)))
	_preset_option.item_selected.connect(_on_preset_grafico)
	_linha(vbox, tr("CONFIG_QUALIDADE_GRAFICA"), _preset_option)

	var escalas: Array = []
	for e in QualidadeGrafica.ESCALAS:
		escalas.append(tr("CONFIG_AUTOMATICA") if float(e) <= 0.0 else "%d%%" % roundi(float(e) * 100.0))
	_opcao_grafica(vbox, "CONFIG_ESCALA_RENDER", "escala_render", QualidadeGrafica.ESCALAS, escalas)
	_opcao_grafica(vbox, "CONFIG_UPSCALER", "upscaler", ["bilinear", "fsr"],
		[tr("CONFIG_UPSCALER_BILINEAR"), "AMD FSR 1.0"])
	_opcao_grafica(vbox, "CONFIG_MSAA", "msaa", QualidadeGrafica.MSAAS,
		[tr("CONFIG_DESLIGADO"), "2x", "4x", "8x"])
	_opcao_grafica(vbox, "CONFIG_AA_TELA", "aa_tela", QualidadeGrafica.AAS,
		[tr("CONFIG_DESLIGADO"), "FXAA", "SMAA"])
	var niveis := [tr("CONFIG_NIVEL_BAIXO"), tr("CONFIG_NIVEL_MEDIO"), tr("CONFIG_NIVEL_ALTO"), tr("CONFIG_NIVEL_ULTRA")]
	_opcao_grafica(vbox, "CONFIG_SOMBRAS", "sombras", [0, 1, 2, 3], niveis)
	_opcao_grafica(vbox, "CONFIG_LOD", "lod", [0, 1, 2, 3], niveis)

	var vsync := _interruptor(bool(QualidadeGrafica.valor(cfg, "vsync")))
	vsync.toggled.connect(func(v: bool) -> void:
		SaveManager.config["vsync"] = v
		SaveManager.apply_configs())
	_linha(vbox, tr("CONFIG_VSYNC"), vsync)

	var fps := Seletor.new()
	for f in QualidadeGrafica.FPS:
		fps.add_item(tr("CONFIG_SEM_LIMITE") if int(f) == 0 else str(f))
	fps.select(maxi(0, QualidadeGrafica.FPS.find(int(QualidadeGrafica.valor(cfg, "limite_fps")))))
	fps.item_selected.connect(func(i: int) -> void:
		SaveManager.config["limite_fps"] = QualidadeGrafica.FPS[i]
		SaveManager.apply_configs())
	_linha(vbox, tr("CONFIG_LIMITE_FPS"), fps)

	var mostrar := _interruptor(bool(QualidadeGrafica.valor(cfg, "mostrar_fps")))
	mostrar.toggled.connect(func(v: bool) -> void:
		SaveManager.config["mostrar_fps"] = v
		SaveManager.apply_configs())
	_linha(vbox, tr("CONFIG_MOSTRAR_FPS"), mostrar)


## Uma opção avulsa: mexer nela tira o preset do lugar ("Personalizado").
func _opcao_grafica(vbox: VBoxContainer, chave_texto: String, chave: String, valores: Array, textos: Array) -> void:
	var sel := Seletor.new()
	for t in textos:
		sel.add_item(String(t))
	sel.select(_indice_grafico(valores, QualidadeGrafica.valor(SaveManager.config, chave)))
	sel.item_selected.connect(func(i: int) -> void:
		SaveManager.config[chave] = valores[i]
		SaveManager.config["qualidade_grafica"] = QualidadeGrafica.preset_atual(SaveManager.config)
		if is_instance_valid(_preset_option):
			_preset_option.select(QualidadeGrafica.ORDEM_PRESETS.find(SaveManager.config["qualidade_grafica"]))
			_preset_option.queue_redraw()
		SaveManager.apply_configs())
	_seletores_graficos[chave] = [sel, valores]
	_linha(vbox, tr(chave_texto), sel)


func _indice_grafico(valores: Array, atual: Variant) -> int:
	for i in valores.size():
		if typeof(valores[i]) == TYPE_STRING:
			if String(valores[i]) == String(atual):
				return i
		elif absf(float(valores[i]) - float(atual)) < 0.001:
			return i
	return 0


func _on_preset_grafico(i: int) -> void:
	var nome: String = QualidadeGrafica.ORDEM_PRESETS[i]
	if nome == "personalizado":
		# "Personalizado" sozinho não muda nada: é só o nome do que está aí
		SaveManager.config["qualidade_grafica"] = nome
		return
	QualidadeGrafica.aplicar_preset(SaveManager.config, nome)
	for chave in _seletores_graficos:
		var par: Array = _seletores_graficos[chave]
		var sel := par[0] as Seletor
		sel.select(_indice_grafico(par[1], SaveManager.config[chave]))
		sel.queue_redraw()
	SaveManager.apply_configs()

func _on_cel_shading_toggled(pressed: bool) -> void:
	SaveManager.config["cel_shading"] = pressed
	_update_cel_shading_ui()
	SaveManager.apply_configs()

func _on_cel_intensity_changed(value: float) -> void:
	# O slider trabalha em 55-85 pra ficar legível; o shader usa 0.55-0.85.
	SaveManager.config["cel_shading_intensity"] = value / 100.0
	_update_cel_shading_ui()
	SaveManager.apply_configs()

func _update_cel_shading_ui() -> void:
	if not is_instance_valid(cel_intensity_slider): return
	var on: bool = SaveManager.config.get("cel_shading", false)
	# Sem cel shading ligado, o controle de intensidade fica inerte e apagado
	cel_intensity_slider.editable = on
	cel_intensity_slider.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
	if is_instance_valid(cel_intensity_label):
		cel_intensity_label.text = tr("CONFIG_CEL_SHADING_INTENSITY")
		_apagar_linha(cel_intensity_label, not on)

func _build_debug_tab():
	tab_debug = MarginContainer.new()
	tab_debug.name = "Debug"
	_margem_debug(tab_debug)
	var vbox := _rolagem_debug(tab_debug)
	debug_events_scroll = vbox.get_parent() as ScrollContainer

	# --- Status do jogador (vale na hora, nao vai pro save) ---
	_secao_debug(vbox, tr("DEBUG_SECAO_STATUS"))

	debug_infinite_hp_check = CheckButton.new()
	debug_infinite_hp_check.text = tr("CONFIG_DEBUG_INFINITE_HP")
	debug_infinite_hp_check.add_theme_font_size_override("font_size", 18)
	debug_infinite_hp_check.button_pressed = PlayerScript.is_infinite_health_debug()
	debug_infinite_hp_check.toggled.connect(func(pressed): PlayerScript.set_infinite_health_debug(pressed))
	_foco_debug(debug_infinite_hp_check)
	vbox.add_child(debug_infinite_hp_check)

	debug_infinite_stamina_check = CheckButton.new()
	debug_infinite_stamina_check.text = tr("CONFIG_DEBUG_INFINITE_STAMINA")
	debug_infinite_stamina_check.add_theme_font_size_override("font_size", 18)
	debug_infinite_stamina_check.button_pressed = PlayerScript.is_infinite_stamina_debug()
	debug_infinite_stamina_check.toggled.connect(func(pressed): PlayerScript.set_infinite_stamina_debug(pressed))
	_foco_debug(debug_infinite_stamina_check)
	vbox.add_child(debug_infinite_stamina_check)

	debug_corrida_dobrada_check = CheckButton.new()
	debug_corrida_dobrada_check.text = tr("CONFIG_DEBUG_CORRIDA_DOBRADA")
	debug_corrida_dobrada_check.add_theme_font_size_override("font_size", 18)
	debug_corrida_dobrada_check.button_pressed = PlayerScript.is_corrida_dobrada_debug()
	debug_corrida_dobrada_check.toggled.connect(func(pressed): PlayerScript.set_corrida_dobrada_debug(pressed))
	_foco_debug(debug_corrida_dobrada_check)
	vbox.add_child(debug_corrida_dobrada_check)

	# --- Eventos da historia, por capitulo (do slot em jogo) ---
	# Ligar um evento liga tudo o que ele exige; desligar desliga tudo o que
	# depende dele (ver scripts/systems/eventos_historia.gd).
	var dica := Label.new()
	dica.text = tr("DEBUG_DICA_DEPENDENCIA")
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.add_theme_font_size_override("font_size", 15)
	dica.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	vbox.add_child(dica)

	for cap in [Eventos.PROLOGO, Eventos.CAPITULO_1, Eventos.CAPITULO_2, Eventos.CAPITULO_3,
			Eventos.CAPITULO_4, Eventos.CAPITULO_5]:
		_secao_debug(vbox, tr(Eventos.TITULOS_CAPITULO[cap]))
		for id in Eventos.do_capitulo(cap):
			var id_evento: String = id
			_add_event_checkbox(vbox, "evt_" + id_evento, tr(Eventos.rotulo(id_evento)),
				Eventos.feito(id_evento), func(val):
					SaveManager.alterar_pelo_menu("evt_" + id_evento, Eventos.forcar.bind(id_evento, val))
					_atualizar_checks_de_eventos()
			)
		if cap == Eventos.CAPITULO_2:
			# O evento da Dona Nice (igreja), por etapa: 0 nada, 1 luta fase 1,
			# 2 luta fase 2, 3 o Jonny no chao da igreja, 4 no colo, 5 deixado,
			# 6 na maca do hospital.
			var etapa := _linha_quantidade(vbox, tr("DEBUG_EVENT_DONA_NICE"), 0, 6,
				SaveManager.evento_dona_nice)
			etapa.value_changed.connect(func(v):
				SaveManager.alterar_pelo_menu("evento_dona_nice",
					SaveManager.set.bind("evento_dona_nice", int(v)))
			)

	# --- Poderes da cogblade: o jogo comeca sem nenhum; o evento da aura do
	# amuleto (Capitulo 1) liga o primeiro, e cada um liga e desliga aqui ---
	_secao_debug(vbox, tr("DEBUG_SECAO_PODERES_COGBLADE"))
	for p in Eventos.PODERES_COGBLADE:
		var id_poder: String = p["id"]
		_add_event_checkbox(vbox, "poder_" + id_poder, tr(String(p["rotulo"])),
			Eventos.poder_liberado(id_poder), func(val):
				SaveManager.alterar_pelo_menu("poder_" + id_poder, Eventos.forcar_poder.bind(id_poder, val))
		)

	tab_container.add_child(tab_debug)


## Depois de um `Eventos.forcar` outros eventos podem ter mudado junto
## (dependencias e dependentes): todas as caixinhas releem o estado.
func _atualizar_checks_de_eventos() -> void:
	for e in Eventos.CATALOGO:
		var chave := "evt_" + String(e["id"])
		if debug_event_checks.has(chave):
			debug_event_checks[chave].set_pressed_no_signal(Eventos.feito(String(e["id"])))
	# o evento da aura leva o poder junto
	for p in Eventos.PODERES_COGBLADE:
		var chave_poder := "poder_" + String(p["id"])
		if debug_event_checks.has(chave_poder):
			debug_event_checks[chave_poder].set_pressed_no_signal(Eventos.poder_liberado(String(p["id"])))
	# o telefonema tambem e' um arquivo: a aba de itens acompanha
	if debug_event_checks.has("file_telefone"):
		debug_event_checks["file_telefone"].set_pressed_no_signal(SaveManager.tem_arquivo("telefonema_dona_nice"))


## Itens, pickups, arquivos e quantidades — o que fica no menu do jogador —,
## separados pelo capitulo em que aparecem.
const DEBUG_ITENS_POR_CAPITULO := {
	0: [["maycow_watch", "DEBUG_ITEM_WATCH"], ["cogblade", "DEBUG_ITEM_COGBLADE"]],
	1: [["amuleto", "DEBUG_ITEM_AMULETO"], ["lanterna", "DEBUG_ITEM_LANTERNA"],
		["pistol", "DEBUG_ITEM_PISTOL"]],
	2: [["chave_igreja", "DEBUG_ITEM_CHAVE_IGREJA"],
		["shotgun", "DEBUG_ITEM_SHOTGUN"], ["mk3", "DEBUG_ITEM_MK3"],
		["granola", "DEBUG_ITEM_GRANOLA"]],
}
const DEBUG_ARQUIVOS_POR_CAPITULO := {
	0: [["file_apos_trabalho", "DEBUG_EVENT_FILE_APOS_TRABALHO", "apos_um_dia_de_trabalho"],
		["file_telefone", "DEBUG_EVENT_FILE_TELEFONE", "telefonema_dona_nice"]],
	1: [["file_caderno", "DEBUG_EVENT_FILE_CADERNO", "caderno_do_jimmy"],
		["file_diario", "DEBUG_EVENT_FILE_DIARIO", "diario_do_jimmy"]],
	2: [["file_carta_nice", "DEBUG_EVENT_FILE_CARTA_NICE", "carta_da_dona_nice"],
		["file_carta_enfermeira", "DEBUG_EVENT_FILE_CARTA_ENFERMEIRA", "carta_da_enfermeira"]],
}
## [chave do checkbox, rotulo, id do pickup no save, (sala, se o rotulo for
## o generico "Municao (%s)")]
const DEBUG_PICKUPS_POR_CAPITULO := {
	1: [["pickup_pistol", "DEBUG_EVENT_PICKUP_PISTOL", "casa_jimmy_pistola_gaveta"],
		["pickup_jimmy_ammo", "DEBUG_EVENT_PICKUP_JIMMY_AMMO", "casa_jimmy_municao_gaveta"],
		["pickup_jimmy_ammo_2", "DEBUG_PICKUP_MUNICAO_EM", "casa_jimmy_municao_aparador", "DEBUG_LOCAL_JIMMY_SALA"],
		["pickup_jimmy_ammo_3", "DEBUG_PICKUP_MUNICAO_EM", "casa_jimmy_municao_q2", "DEBUG_LOCAL_JIMMY_Q2"],
		["pickup_esc_106", "DEBUG_PICKUP_MUNICAO_EM", "escola_municao_106", "ESC_SALA_106"],
		["pickup_esc_laboratorio", "DEBUG_PICKUP_MUNICAO_EM", "escola_municao_laboratorio", "ESC_SALA_LABORATORIO"],
		["pickup_esc_biblioteca", "DEBUG_PICKUP_MUNICAO_EM", "escola_municao_biblioteca", "ESC_SALA_BIBLIOTECA"],
		["pickup_esc_secretaria", "DEBUG_PICKUP_MUNICAO_EM", "escola_municao_secretaria", "ESC_SALA_SECRETARIA"],
		["pickup_esc_almoxarifado", "DEBUG_PICKUP_MUNICAO_EM", "escola_municao_almoxarifado", "ESC_SALA_ALMOXARIFADO"],
		["pickup_esc_seringa_101", "DEBUG_PICKUP_SERINGA_EM", "escola_seringa_101", "ESC_SALA_101"],
		["pickup_esc_seringa_biblioteca", "DEBUG_PICKUP_SERINGA_EM", "escola_seringa_biblioteca", "ESC_SALA_BIBLIOTECA"],
		["pickup_esc_seringa_refeitorio", "DEBUG_PICKUP_SERINGA_EM", "escola_seringa_refeitorio", "ESC_SALA_REFEITORIO"],
		["pickup_por_1", "DEBUG_PICKUP_MUNICAO_EM", "porao_municao_1", "DEBUG_LOCAL_PORAO_BECO_1"],
		["pickup_por_2", "DEBUG_PICKUP_MUNICAO_EM", "porao_municao_2", "MAP_POI_POR_CAMARA"],
		["pickup_por_3", "DEBUG_PICKUP_MUNICAO_EM", "porao_municao_3", "DEBUG_LOCAL_PORAO_BECO_2"],
		["pickup_por_seringa", "DEBUG_PICKUP_SERINGA_EM", "porao_seringa_beco_2", "DEBUG_LOCAL_PORAO_BECO_2"]],
	2: [["pickup_nice_gaveta", "DEBUG_EVENT_PICKUP_NICE_GAVETA", "casa_nice_gaveta_aberta"],
		["pickup_nice_chave", "DEBUG_EVENT_PICKUP_NICE_CHAVE", "casa_nice_chave_igreja"],
		["pickup_nice_ammo1", "DEBUG_EVENT_PICKUP_NICE_AMMO1", "casa_nice_municao_cozinha"],
		["pickup_nice_ammo2", "DEBUG_EVENT_PICKUP_NICE_AMMO2", "casa_nice_municao_quarto"],
		["pickup_seringa_igreja", "DEBUG_EVENT_PICKUP_SERINGA_IGREJA", "igreja_seringa_galeria"],
		["pickup_shotgun", "DEBUG_EVENT_PICKUP_SHOTGUN", "igreja_shotgun_galeria"],
		["pickup_shotgun_ammo1", "DEBUG_EVENT_PICKUP_SHOTGUN_AMMO1", "igreja_shotgun_municao_galeria"],
		["pickup_igreja_mk3", "DEBUG_PICKUP_MK3_EM", "igreja_mk3_municao_coro", "MAP_POI_IGREJA"],
		["pickup_mk3", "DEBUG_EVENT_PICKUP_MK3", "hospital_mk3_no_balcao"],
		["pickup_hosp_101", "DEBUG_PICKUP_MUNICAO_EM", "hospital_municao_101", "HOSP_SALA_101"],
		["pickup_hosp_108", "DEBUG_PICKUP_MUNICAO_EM", "hospital_municao_108", "HOSP_SALA_108"],
		["pickup_hosp_106", "DEBUG_PICKUP_MUNICAO_EM", "hospital_municao_106", "HOSP_SALA_106"],
		["pickup_hosp_farmacia", "DEBUG_PICKUP_MUNICAO_EM", "hospital_municao_farmacia", "HOSP_SALA_FARMACIA"],
		["pickup_hosp_mk3_necroterio", "DEBUG_PICKUP_MK3_EM", "hospital_mk3_municao_necroterio", "HOSP_SALA_NECROTERIO"],
		["pickup_hosp_mk3_arquivo", "DEBUG_PICKUP_MK3_EM", "hospital_mk3_municao_arquivo", "HOSP_SALA_ARQUIVO"],
		["pickup_hosp_202", "DEBUG_PICKUP_MUNICAO_EM", "hospital_municao_202", "HOSP_SALA_202"],
		["pickup_hosp_mk3_204", "DEBUG_PICKUP_MK3_EM", "hospital_mk3_municao_204", "HOSP_SALA_204"],
		["pickup_hosp_seringa_ps", "DEBUG_PICKUP_SERINGA_EM", "hospital_seringa_pronto_socorro", "HOSP_SALA_PS"],
		["pickup_hosp_seringa_terapia", "DEBUG_PICKUP_SERINGA_EM", "hospital_seringa_terapia", "HOSP_SALA_TERAPIA"]],
	3: [
		["pickup_floresta_granola", "DEBUG_EVENT_PICKUP_GRANOLA", "floresta_granola"],
		["pickup_floresta_mk3", "DEBUG_PICKUP_MK3_EM", "floresta_mk3_municao", "MAP_FLORESTA"],
		["pickup_cemiterio_foguete_1", "DEBUG_PICKUP_FOGUETE_EM", "cemiterio_foguete_1", "DEBUG_LOCAL_CEMITERIO_1"],
		["pickup_cemiterio_foguete_2", "DEBUG_PICKUP_FOGUETE_EM", "cemiterio_foguete_2", "DEBUG_LOCAL_CEMITERIO_2"],
		["pickup_cemiterio_foguete_3", "DEBUG_PICKUP_FOGUETE_EM", "cemiterio_foguete_3", "DEBUG_LOCAL_CEMITERIO_3"]],
	4: [
		["pickup_inf3_municao_1", "DEBUG_PICKUP_MUNICAO_EM", "inferno_3_municao_1", "MAP_POI_INF3_RUA"],
		["pickup_inf3_mk3_municao_1", "DEBUG_PICKUP_MK3_EM", "inferno_3_mk3_municao_1", "MAP_POI_INF3_CEMITERIO"],
		["pickup_inf3_municao_3", "DEBUG_PICKUP_MUNICAO_EM", "inferno_3_municao_3", "MAP_POI_INF3_ESCADARIA"],
		["pickup_inf3_seringa_1", "DEBUG_PICKUP_SERINGA_EM", "inferno_3_seringa_1", "MAP_POI_INF3_RUA"],
		["pickup_inf3_seringa_2", "DEBUG_PICKUP_SERINGA_EM", "inferno_3_seringa_2", "MAP_POI_INF3_BECO"],
		["pickup_inf3_seringa_magia_1", "DEBUG_PICKUP_SERINGA_MAGIA_EM", "inferno_3_seringa_magia_1", "MAP_POI_INF3_PONTE"],
		["pickup_inf3_seringa_magia_2", "DEBUG_PICKUP_SERINGA_MAGIA_EM", "inferno_3_seringa_magia_2", "MAP_POI_INF3_PRACA"],
		["pickup_inf4_municao_1", "DEBUG_PICKUP_MUNICAO_EM", "inferno_4_municao_1", "MAP_POI_INF4_DESCIDA"],
		["pickup_inf4_mk3_municao_1", "DEBUG_PICKUP_MK3_EM", "inferno_4_mk3_municao_1", "MAP_POI_INF4_MIRANTE"],
		["pickup_inf4_municao_3", "DEBUG_PICKUP_MUNICAO_EM", "inferno_4_municao_3", "MAP_POI_INF4_SUBIDA"],
		["pickup_inf4_seringa_1", "DEBUG_PICKUP_SERINGA_EM", "inferno_4_seringa_1", "MAP_POI_INF4_CEMITERIO"],
		["pickup_inf4_seringa_magia_1", "DEBUG_PICKUP_SERINGA_MAGIA_EM", "inferno_4_seringa_magia_1", "MAP_POI_INF4_MIRANTE"],
		["pickup_inf4_seringa_magia_2", "DEBUG_PICKUP_SERINGA_MAGIA_EM", "inferno_4_seringa_magia_2", "MAP_POI_INF4_LADEIRA"]],
	5: [
		["pickup_inf1_municao_1", "DEBUG_PICKUP_MUNICAO_EM", "inferno_municao_1", "MAP_POI_INF_PORTAO"],
		["pickup_inf1_shotgun_municao_1", "DEBUG_PICKUP_CARTUCHOS_EM", "inferno_shotgun_municao_1", "MAP_POI_INF_PORTAL"],
		["pickup_inf1_foguete_1", "DEBUG_PICKUP_FOGUETE_EM", "inferno_foguete_1", "MAP_POI_INF_ESPINHOS"],
		["pickup_inf1_seringa_magia_1", "DEBUG_PICKUP_SERINGA_MAGIA_EM", "inferno_seringa_magia_1", "MAP_POI_INF_CATEDRAL"],
		["pickup_inf1_seringa_1", "DEBUG_PICKUP_SERINGA_EM", "inferno_seringa_1", "MAP_POI_INF_PONTE"],
		["pickup_inf1_mk3_municao_1", "DEBUG_PICKUP_MK3_EM", "inferno_mk3_municao_1", "MAP_POI_INF_CRISTA"],
		["pickup_inf1_shotgun_municao_2", "DEBUG_PICKUP_CARTUCHOS_EM", "inferno_shotgun_municao_2", "MAP_POI_INF_ESPINHOS"],
		["pickup_inf1_foguete_2", "DEBUG_PICKUP_FOGUETE_EM", "inferno_foguete_2", "MAP_POI_INF_COLOSSOS"],
		["pickup_inf1_seringa_magia_2", "DEBUG_PICKUP_SERINGA_MAGIA_EM", "inferno_seringa_magia_2", "MAP_POI_INF_PLANICIE"],
		["pickup_inf1_seringa_2", "DEBUG_PICKUP_SERINGA_EM", "inferno_seringa_2", "MAP_POI_INF_PLANICIE"],
		["pickup_inf2_municao_1", "DEBUG_PICKUP_MUNICAO_EM", "inferno_2_municao_1", "MAP_POI_INF2_CHEGADA"],
		["pickup_inf2_shotgun_municao_1", "DEBUG_PICKUP_CARTUCHOS_EM", "inferno_2_shotgun_municao_1", "MAP_POI_INF2_FORJA"],
		["pickup_inf2_foguete_1", "DEBUG_PICKUP_FOGUETE_EM", "inferno_2_foguete_1", "MAP_POI_INF2_MIRANTE"],
		["pickup_inf2_seringa_magia_1", "DEBUG_PICKUP_SERINGA_MAGIA_EM", "inferno_2_seringa_magia_1", "MAP_POI_INF2_ENFORCADOS"],
		["pickup_inf2_seringa_1", "DEBUG_PICKUP_SERINGA_EM", "inferno_2_seringa_1", "MAP_POI_INF2_FORJA"],
		["pickup_inf2_mk3_municao_1", "DEBUG_PICKUP_MK3_EM", "inferno_2_mk3_municao_1", "MAP_POI_INF2_FENDA"],
		["pickup_inf2_shotgun_municao_2", "DEBUG_PICKUP_CARTUCHOS_EM", "inferno_2_shotgun_municao_2", "MAP_POI_INF2_CASCATA"],
		["pickup_inf2_foguete_2", "DEBUG_PICKUP_FOGUETE_EM", "inferno_2_foguete_2", "MAP_POI_INF2_ENFORCADOS"],
		["pickup_inf2_seringa_magia_2", "DEBUG_PICKUP_SERINGA_MAGIA_EM", "inferno_2_seringa_magia_2", "MAP_POI_INF2_GARGANTA"],
		["pickup_inf2_seringa_2", "DEBUG_PICKUP_SERINGA_EM", "inferno_2_seringa_2", "MAP_POI_INF2_CASCATA"]],
}
## [rotulo, item] — quantidade no inventario.
const DEBUG_QUANTIDADES_POR_CAPITULO := {
	1: [["DEBUG_ITEM_PISTOL_AMMO", "pistol_ammo"]],
	2: [["DEBUG_ITEM_SERINGA", "seringa_adrenalina"], ["DEBUG_ITEM_SERINGA_MAGIA", "seringa_magia"],
		["DEBUG_ITEM_SHOTGUN_AMMO", "shotgun_ammo"], ["DEBUG_ITEM_MK3_AMMO", "mk3_ammo"],
		["DEBUG_ITEM_GRANOLA_AMMO", "granola_ammo"]],
}


func _build_debug_itens_tab() -> void:
	tab_debug_itens = MarginContainer.new()
	tab_debug_itens.name = "Debug Itens"
	_margem_debug(tab_debug_itens)
	var vbox := _rolagem_debug(tab_debug_itens)
	debug_itens_scroll = vbox.get_parent() as ScrollContainer
	debug_itens_first = null

	var dica := Label.new()
	dica.text = tr("DEBUG_DICA_QUANTIDADE")
	dica.add_theme_font_size_override("font_size", 15)
	dica.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	vbox.add_child(dica)

	for cap in [Eventos.PROLOGO, Eventos.CAPITULO_1, Eventos.CAPITULO_2, Eventos.CAPITULO_3,
			Eventos.CAPITULO_4, Eventos.CAPITULO_5]:
		_secao_debug(vbox, tr(Eventos.TITULOS_CAPITULO[cap]))
		for par in DEBUG_ITENS_POR_CAPITULO.get(cap, []):
			var item_id: String = par[0]
			_add_event_checkbox(vbox, "item_" + item_id, tr(par[1]), SaveManager.tem_item(item_id), func(val):
				_debug_set_item(item_id, val, 1)
			)
		for arq in DEBUG_ARQUIVOS_POR_CAPITULO.get(cap, []):
			var arq_id: String = arq[2]
			_add_event_checkbox(vbox, arq[0], tr(arq[1]), SaveManager.tem_arquivo(arq_id), func(val):
				_debug_set_array_entry("arquivos_desbloqueados", arq_id, val)
				_atualizar_checks_de_eventos()
			)
		var pickups: Array = DEBUG_PICKUPS_POR_CAPITULO.get(cap, [])
		if not pickups.is_empty():
			_subsecao_debug(vbox, tr("DEBUG_SECAO_PICKUPS"))
		for pk in pickups:
			var pk_id: String = pk[2]
			var texto: String = tr(pk[1]) % tr(pk[3]) if pk.size() > 3 else tr(pk[1])
			_add_event_checkbox(vbox, pk[0], texto, SaveManager.pickups_pegos.has(pk_id), func(val):
				_debug_set_array_entry("pickups_pegos", pk_id, val)
			)
		var quantidades: Array = DEBUG_QUANTIDADES_POR_CAPITULO.get(cap, [])
		if not quantidades.is_empty():
			_subsecao_debug(vbox, tr("DEBUG_SECAO_QUANTIDADES"))
		for q in quantidades:
			var q_item: String = q[1]
			var linha := _linha_quantidade(vbox, tr(q[0]), 0, 999, _debug_get_item_amount(q_item))
			linha.value_changed.connect(func(v):
				_debug_set_item_amount(q_item, int(v))
				if debug_event_checks.has("item_" + q_item):
					debug_event_checks["item_" + q_item].set_pressed_no_signal(SaveManager.tem_item(q_item))
			)

	# --- Recursos (de qualquer capitulo) ---
	_secao_debug(vbox, tr("DEBUG_SECAO_RECURSOS"))
	debug_rusks_spin = _linha_quantidade(vbox, tr("DEBUG_EVENT_IRON_RUSKS"), 0, 99999, SaveManager.iron_rusks)
	debug_rusks_spin.value_changed.connect(func(v):
		SaveManager.alterar_pelo_menu("iron_rusks", SaveManager.debug_definir_iron_rusks.bind(int(v)))
	)
	debug_max_mp_spin = _linha_quantidade(vbox, tr("DEBUG_EVENT_MAX_MP"), 1, 100, SaveManager.max_mp)
	debug_max_mp_spin.value_changed.connect(func(v):
		SaveManager.alterar_pelo_menu("max_mp", SaveManager.set.bind("max_mp", float(v)))
	)
	debug_curr_mp_spin = _linha_quantidade(vbox, tr("DEBUG_EVENT_CURRENT_MP"), 0, 100, SaveManager.current_mp)
	debug_curr_mp_spin.value_changed.connect(func(v):
		SaveManager.alterar_pelo_menu("current_mp", SaveManager.set.bind("current_mp", float(v)))
	)

	tab_container.add_child(tab_debug_itens)


# --- pecas comuns das duas abas de debug ---------------------------------------

func _margem_debug(aba: MarginContainer) -> void:
	aba.add_theme_constant_override("margin_left", 30)
	aba.add_theme_constant_override("margin_right", 30)
	aba.add_theme_constant_override("margin_top", 20)
	aba.add_theme_constant_override("margin_bottom", 20)


## ScrollContainer + VBox. O `follow_focus` e' o que faz a lista rolar sozinha
## acompanhando o direcional.
func _rolagem_debug(aba: Control) -> VBoxContainer:
	var scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	aba.add_child(scroll)
	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(vbox)
	return vbox


func _secao_debug(vbox: Node, titulo: String) -> void:
	var rotulo = Label.new()
	rotulo.text = "--- " + titulo + " ---"
	rotulo.add_theme_font_size_override("font_size", 22)
	rotulo.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	vbox.add_child(rotulo)


func _subsecao_debug(vbox: Node, titulo: String) -> void:
	var rotulo = Label.new()
	rotulo.text = titulo
	rotulo.add_theme_font_size_override("font_size", 17)
	rotulo.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	vbox.add_child(rotulo)


## A marca de "voce esta' aqui": fundo claro e borda vermelha. A do tema padrao
## e' um contorno fino que some contra o fundo preto do menu.
var _estilo_foco_debug: StyleBoxFlat

func _foco_debug(controle: Control) -> void:
	if _estilo_foco_debug == null:
		_estilo_foco_debug = StyleBoxFlat.new()
		_estilo_foco_debug.bg_color = Color(1.0, 0.35, 0.35, 0.16)
		_estilo_foco_debug.border_color = Color(1.0, 0.4, 0.4)
		_estilo_foco_debug.set_border_width_all(2)
		_estilo_foco_debug.set_corner_radius_all(4)
		_estilo_foco_debug.content_margin_left = 8
		_estilo_foco_debug.content_margin_right = 8
	controle.add_theme_stylebox_override("focus", _estilo_foco_debug)


## Uma linha de quantidade (ver debug_quantidade.gd): navegavel com o
## direcional e marcada quando esta' em foco.
func _linha_quantidade(vbox: Node, texto: String, minimo: float, maximo: float, atual: float) -> Button:
	var linha = DebugQuantidade.new()
	linha.configurar(texto, minimo, maximo, atual)
	linha.add_theme_font_size_override("font_size", 18)
	linha.custom_minimum_size = Vector2(0, 38)
	_foco_debug(linha)
	vbox.add_child(linha)
	if vbox.get_parent() == debug_itens_scroll and debug_itens_first == null:
		debug_itens_first = linha
	return linha


func _add_event_checkbox(parent: Node, id: String, title: String, current_state: bool, on_toggled: Callable) -> void:
	var check = CheckButton.new()
	check.text = title
	check.add_theme_font_size_override("font_size", 18)
	check.button_pressed = current_state
	check.toggled.connect(on_toggled)
	_foco_debug(check)
	parent.add_child(check)
	debug_event_checks[id] = check
	if parent.get_parent() == debug_itens_scroll and debug_itens_first == null:
		debug_itens_first = check

## Lista do SaveManager pelo nome (ver `SaveManager.debug_marcar_na_lista`).
func _debug_set_array_entry(lista: String, entry_id: String, active: bool) -> void:
	SaveManager.alterar_pelo_menu(lista + ":" + entry_id,
		SaveManager.debug_marcar_na_lista.bind(lista, entry_id, active))

func _debug_set_item(item_id: String, active: bool, amount: int = 1) -> void:
	SaveManager.alterar_pelo_menu("item:" + item_id,
		SaveManager.debug_definir_item.bind(item_id, active, amount))

func _debug_get_item_amount(item_id: String) -> int:
	return SaveManager.debug_quantidade_do_item(item_id)

func _debug_set_item_amount(item_id: String, new_amount: int) -> void:
	# a caixinha do item e a quantidade mexem no mesmo dado: a mais recente vence
	SaveManager.alterar_pelo_menu("item:" + item_id,
		SaveManager.debug_definir_quantidade.bind(item_id, new_amount))

func _build_debug_travel_tab() -> void:
	tab_debug_travel = MarginContainer.new()
	tab_debug_travel.name = "Debug Travel"
	tab_debug_travel.add_theme_constant_override("margin_left", 40)
	tab_debug_travel.add_theme_constant_override("margin_right", 40)
	tab_debug_travel.add_theme_constant_override("margin_top", 30)
	tab_debug_travel.add_theme_constant_override("margin_bottom", 30)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	tab_debug_travel.add_child(vbox)

	var title = Label.new()
	title.text = "Fast Travel (Debug):"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.4, 0.4))
	vbox.add_child(title)

	var destinations = [
		{"name": tr("DEBUG_TRAVEL_MAYCOW_HOUSE"), "scene": "res://scenes/stages/prolog/the_house.tscn", "flag": "entrando_na_casa_maycow"},
		{"name": tr("DEBUG_TRAVEL_CHURCH"), "scene": "res://scenes/stages/igreja/igreja_interior.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_JIMMY_WORKSHOP"), "scene": "res://scenes/stages/prolog/oficina_jimmy.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_JIMMY_HOUSE"), "scene": "res://scenes/stages/jimmy_house/casa_jimmy_interior.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_NICE_HOUSE"), "scene": "res://scenes/stages/nice_house/casa_nice_interior.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_HOSPITAL"), "scene": "res://scenes/stages/hospital/hospital.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_SCHOOL"), "scene": "res://scenes/stages/escola/escola.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_CEMETERY"), "scene": "res://scenes/stages/cemiterio/cemiterio.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_HELL"), "scene": "res://scenes/stages/inferno/inferno.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_HELL_2"), "scene": "res://scenes/stages/inferno_2/inferno_2.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_HELL_3"), "scene": "res://scenes/stages/inferno_3/inferno_3.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_HELL_4"), "scene": "res://scenes/stages/inferno_4/inferno_4.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_CHAPEL"), "scene": "res://scenes/stages/capela/capela.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_HELL_5"), "scene": "res://scenes/stages/inferno_5/inferno_5.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_FORJA"), "scene": "res://scenes/stages/santuarios/forja_afogada.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_TORRE"), "scene": "res://scenes/stages/santuarios/torre_do_raio.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_POCO"), "scene": "res://scenes/stages/santuarios/poco_gelado.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_ARENA_2"), "scene": "res://scenes/stages/battlefield/battlefield_2.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_ARENA_3"), "scene": "res://scenes/stages/battlefield/battlefield_3.tscn", "flag": ""},
		{"name": tr("DEBUG_TRAVEL_TEST_ROOM"), "scene": "res://scenes/tests/sala_de_teste.tscn", "flag": ""}
	]

	# duas colunas: em uma so' a lista passava da altura da aba
	var grade = GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 24)
	grade.add_theme_constant_override("v_separation", 18)
	vbox.add_child(grade)

	debug_travel_first_btn = null
	for dest in destinations:
		var btn = Button.new()
		btn.text = dest["name"]
		btn.add_theme_font_size_override("font_size", 20)
		btn.custom_minimum_size = Vector2(350, 45)
		btn.pressed.connect(func(): _fast_travel_to(dest["scene"], dest["flag"]))
		grade.add_child(btn)
		if debug_travel_first_btn == null:
			debug_travel_first_btn = btn

	tab_container.add_child(tab_debug_travel)

func _fast_travel_to(scene_path: String, flag: String) -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	if flag == "entrando_na_casa_maycow":
		GlobalEvents.entrando_na_casa_maycow = true
	
	# Despausa e limpa resíduos de combate se houver
	get_tree().paused = false
	GlobalUtils.cleanup_gameplay_leftovers()
	
	LoadingScreen.load_scene(scene_path)
	queue_free()



func _on_display_mode_selected(index: int):
	if index == 0:
		SaveManager.config["display_mode"] = "fullscreen"
	else:
		SaveManager.config["display_mode"] = "windowed"
	SaveManager.apply_configs()

func _on_resolution_selected(index: int):
	if index == 0: SaveManager.config["resolution"] = "720p"
	elif index == 1: SaveManager.config["resolution"] = "1080p"
	else: SaveManager.config["resolution"] = "1440p"
	SaveManager.apply_configs()

func _on_lang_selected(index: int) -> void:
	# o idioma vale pro jogo todo e grava na hora (nao espera o slot)
	SaveManager.gravar_idioma(SaveManager.IDIOMAS[index])
	SaveManager.apply_configs()

	title_label.text = tr("MENU_CONFIG").to_upper()
	_update_tab_titles()
	_posicionar_traco(true)

	if is_instance_valid(lang_label): lang_label.text = tr("CONFIG_LANGUAGE")
	for i in SaveManager.IDIOMAS.size():
		lang_option.set_item_text(i, tr(CHAVES_IDIOMA[i]))

	if is_instance_valid(run_label): run_label.text = tr("CONFIG_RUN_MODE")
	run_option.set_item_text(0, tr("CONFIG_RUN_HOLD"))
	run_option.set_item_text(1, tr("CONFIG_RUN_TOGGLE"))

	if is_instance_valid(aim_assist_label): aim_assist_label.text = tr("CONFIG_AIM_ASSIST")
	if is_instance_valid(cogblade_trava_label): cogblade_trava_label.text = tr("CONFIG_COGBLADE_TRAVA")
	if is_instance_valid(balanco_label): balanco_label.text = tr("CONFIG_BALANCO_CORRIDA")
	if is_instance_valid(balanco_intensidade_label): balanco_intensidade_label.text = tr("CONFIG_BALANCO_INTENSIDADE")
	for chave in [aim_assist_check, cogblade_trava_check, balanco_check, cel_check]:
		var i := chave as Interruptor
		if is_instance_valid(i):
			i.texto_sim = tr("CONFIG_LIGADO")
			i.texto_nao = tr("CONFIG_DESLIGADO")
			i.queue_redraw()
	_update_aim_assist_ui()
	if is_instance_valid(deadzone_label): deadzone_label.text = tr("CONFIG_DEADZONE")
	if is_instance_valid(sens_look_label): sens_look_label.text = tr("CONFIG_SENS_LOOK")
	if is_instance_valid(sens_aim_label): sens_aim_label.text = tr("CONFIG_SENS_AIM")
	if is_instance_valid(commands_label):
		commands_label.text = tr("CONFIG_MAPPED_CONTROLS").trim_suffix(":").trim_suffix("：").to_upper()
	if is_instance_valid(controls_lista): _update_controls_text()

	if is_instance_valid(display_label): display_label.text = tr("CONFIG_DISPLAY_MODE")
	if is_instance_valid(display_option):
		display_option.set_item_text(0, tr("CONFIG_DISPLAY_FULLSCREEN"))
		display_option.set_item_text(1, tr("CONFIG_DISPLAY_WINDOWED"))

	if is_instance_valid(res_label): res_label.text = tr("CONFIG_RESOLUTION")
	if is_instance_valid(brightness_label): brightness_label.text = tr("CONFIG_BRIGHTNESS")
	if is_instance_valid(cel_label): cel_label.text = tr("CONFIG_CEL_SHADING")
	_update_cel_shading_ui()
	if is_instance_valid(debug_infinite_hp_label): debug_infinite_hp_label.text = tr("CONFIG_DEBUG_INFINITE_HP")
	if is_instance_valid(debug_infinite_stamina_label): debug_infinite_stamina_label.text = tr("CONFIG_DEBUG_INFINITE_STAMINA")

	back_btn.text = "◀  " + tr("BTN_BACK").to_upper()
	_atualizar_dicas()

func _on_run_selected(index: int) -> void:
	if index == 0: SaveManager.config["run_mode"] = "hold"
	else: SaveManager.config["run_mode"] = "toggle"

func _on_back_pressed() -> void:
	SaveManager.gravar_ajuste()
	
	var pause_node = get_parent().get_node_or_null("Pause")
	if pause_node:
		pause_node.visible = true
		var config_btn = pause_node.get_node_or_null("Control/VSplitContainer/config")
		if config_btn: config_btn.grab_focus()
	queue_free()
