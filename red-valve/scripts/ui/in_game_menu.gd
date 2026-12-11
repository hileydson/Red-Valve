extends CanvasLayer

var tabs = ["MENU_TAB_INVENTORY", "MENU_TAB_MAP", "MENU_TAB_FILES", "MENU_TAB_POWERS", "MENU_TAB_SKILLS", "MENU_TAB_HISTORY", "MENU_TAB_AURAS"]
var current_tab = 0
var current_slot = 0 # 0 a 15 (grid 4x4)
var grid_cols = 4
var grid_rows = 4

# Referências
var bg: ColorRect
var tab_label: Label
var carousel_container: Control
var carousel_labels = []
var carousel_tween: Tween
var item_name_label: Label
var item_desc_label: Label
var item_icon_preview: TextureRect
var grid_container: GridContainer
var slot_panels = []

# Action Menu
var action_menu_panel: PanelContainer
var action_menu_vbox: VBoxContainer
var action_options = []
var action_menu_open = false
var action_menu_index = 0
var current_item_selected = null

# ==============================================================================
# ATALHOS DO DIRECIONAL
# ==============================================================================
# Só um item equipável fica equipado por vez (SaveManager.EQUIPAMENTO_EXCLUSIVO),
# então trocar de item é uma coisa que o jogo vai pedir no meio da ação. A ação
# "Atalho" amarra o item a uma direção do D-pad; fora do menu, quem lê é o
# `player_atalhos.gd`.
#
# O submenu é uma lista de 5: as quatro direções mais "remover". Cada direção
# mostra o que já está amarrada nela, porque escolher às cegas e descobrir
# depois que se sobrescreveu o outro item é o erro óbvio aqui.
const DIRECOES_ATALHO := ["esquerda", "cima", "direita", "baixo"]
const SETAS := {"esquerda": "←", "cima": "↑", "direita": "→", "baixo": "↓"}
const ROTULOS_ATALHO := {
	"esquerda": "SHORTCUT_LEFT",
	"cima": "SHORTCUT_UP",
	"direita": "SHORTCUT_RIGHT",
	"baixo": "SHORTCUT_DOWN",
}

var atalho_panel: PanelContainer
var atalho_vbox: VBoxContainer
var atalho_dica: Label
var atalho_options = []
var atalho_open = false
var atalho_index = 0

# Aba MAPA (índice 1 em `tabs`). O painel se vira sozinho: lê o citymap.json,
# acha o player pelo grupo e decide se há mapa nesta fase.
const TAB_MAPA := 1
const MAPA_PAINEL := preload("res://scenes/ui/mapa_painel.tscn")
var mapa_painel: Control
## A magia na aba do inventario: a mesma barra da HUD, no mesmo lugar e sem
## numero, acesa por cima do fundo escuro do menu. A magia nao
## volta sozinha, entao e' aqui que se ve quanto sobrou antes de usar a seringa.
var barra_magia: ProgressBar
## O capítulo em que ele está (2026-12-07), no meio de baixo da aba do
## inventário, entre o sangue e os iron rusks, logo acima da barra de magia.
var rotulo_capitulo: Label
## A orientação do momento, no alto da aba MAPA (2026-12-10).
var rotulo_orientacao: RichTextLabel

# Aba ARQUIVOS (índice 2 em `tabs`). Mesmo acordo da aba do mapa: o painel se
# monta sozinho e só recebe `ativar()`/`desativar()` quando entra e sai de foco.
const TAB_ARQUIVOS := 2
var arquivos_painel: ArquivosPainel

# Aba PODERES (índice 3, 2026-12-05): os poderes da cogblade que ele já tem,
# cada um com o amuleto girando na aura da cor dele. Mesmo acordo das outras.
const TAB_PODERES := 3
const PoderesPainel := preload("res://scripts/ui/poderes_painel.gd")
var poderes_painel: Control

# Aba HABILIDADES (índice 4, 2026-12-05): os upgrades com iron rusks.
const TAB_HABILIDADES := 4
const HabilidadesPainel := preload("res://scripts/ui/habilidades_painel.gd")
var habilidades_painel: Control

# Aba HISTÓRIA (índice 5, 2026-12-10): o livro aberto que se desenha.
const TAB_HISTORIA := 5
const HistoriaPainel := preload("res://scripts/ui/historia_painel.gd")
var historia_painel: Control

# Aba AURAS (índice 6, 2026-12-10): as auras de fogo/gelo/luz e em que arma
# cada uma está.
const TAB_AURAS := 6
const AurasPainel := preload("res://scripts/ui/auras_painel.gd")
var auras_painel: Control

## A aba em que o menu abre, escolhida por quem o cria antes do add_child
## (-1: a última em que o jogador estava).
var aba_inicial := -1

const MenuAnima := preload("res://scripts/ui/menu_anima.gd")
const HudAtalhos := preload("res://scripts/ui/hud_atalhos.gd")
const ParticulasDaSeringa := preload("res://scripts/ui/particulas_da_seringa.gd")
var _left_vbox: VBoxContainer
## Para animar só o que MUDOU: o slot e a aba da última vez que a tela foi
## desenhada (-1 = ainda não desenhou; a abertura tem animação própria).
var _slot_desenhado := -1
var _aba_desenhada := -1
var _fechando := false
## O livro só se (re)abre ao entrar na aba, não a cada `update_ui`.
var _historia_desligada := true
var _auras_desligada := true

func _ready() -> void:
	self.layer = 150 # Acima das mensagens do jogo e no mesmo nível do Pause
	self.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/entrar_menu.mp3")

	# Quem abre escolhe a aba (Y/T: inventário, Select/M: mapa). Sem escolha,
	# reabre na aba em que o jogador estava. O menu é destruído ao fechar, por
	# isso a lembrança mora em GlobalEvents e não aqui.
	var aba := aba_inicial if aba_inicial >= 0 else GlobalEvents.menu_ultima_aba
	current_tab = clampi(aba, 0, tabs.size() - 1)
	
	# Fundo
	bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 0.7)
	bg.mouse_filter = Control.MOUSE_FILTER_PASS
	bg.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if action_menu_open:
				close_action_menu()
	)
	add_child(bg)
	
	# Header Tabs Carousel
	tab_label = Label.new() # Mantem a var pro resto nao quebrar caso algo acesse, mas deixamos invisivel
	tab_label.visible = false
	add_child(tab_label)
	
	carousel_container = Control.new()
	carousel_container.set_anchors_preset(Control.PRESET_TOP_WIDE)
	carousel_container.offset_top = 40
	add_child(carousel_container)
	
	for i in range(tabs.size()):
		var lbl = Label.new()
		lbl.text = tr(tabs[i])
		lbl.add_theme_font_size_override("font_size", 40)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_STOP
		var tab_idx = i
		lbl.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				if current_tab != tab_idx:
					GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/sair_menu.mp3")
					current_tab = tab_idx
					if action_menu_open:
						close_action_menu()
					update_ui()
		)
		carousel_container.add_child(lbl)
		carousel_labels.append(lbl)
	
	_montar_barra_de_magia()
	_montar_rotulo_do_capitulo()
	_montar_rotulo_da_orientacao()

	# Painel Esquerdo (Info do Item)
	var left_vbox = VBoxContainer.new()
	left_vbox.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_vbox.offset_left = 150
	left_vbox.offset_top = 250
	left_vbox.offset_right = 750
	left_vbox.offset_bottom = -100
	add_child(left_vbox)
	_left_vbox = left_vbox
	
	item_icon_preview = TextureRect.new()
	item_icon_preview.custom_minimum_size = Vector2(300, 300)
	item_icon_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_icon_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_vbox.add_child(item_icon_preview)
	
	item_name_label = Label.new()
	item_name_label.add_theme_font_size_override("font_size", 32)
	left_vbox.add_child(item_name_label)
	
	item_desc_label = Label.new()
	item_desc_label.add_theme_font_size_override("font_size", 20)
	item_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	left_vbox.add_child(item_desc_label)
	
	# Painel Direito (Grid de Itens)
	grid_container = GridContainer.new()
	grid_container.columns = grid_cols
	grid_container.add_theme_constant_override("h_separation", 15)
	grid_container.add_theme_constant_override("v_separation", 15)
	grid_container.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	grid_container.offset_left = -700
	grid_container.offset_top = 250
	grid_container.offset_right = -150
	grid_container.offset_bottom = -100
	add_child(grid_container)
	
	for i in range(grid_cols * grid_rows):
		var slot = Panel.new()
		slot.custom_minimum_size = Vector2(100, 100)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		
		# Estilo do painel
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.1, 0.1, 0.1, 0.8)
		style.border_width_bottom = 2
		style.border_width_top = 2
		style.border_width_left = 2
		style.border_width_right = 2
		style.border_color = Color(0.3, 0.3, 0.3, 1)
		slot.add_theme_stylebox_override("panel", style)
		
		# Icone
		var tex = TextureRect.new()
		tex.name = "Icon"
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(tex)
		
		# Quantidade
		var qtd = Label.new()
		qtd.name = "Qtd"
		qtd.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		qtd.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		qtd.grow_vertical = Control.GROW_DIRECTION_BEGIN
		qtd.offset_right = -5
		qtd.offset_bottom = -5
		qtd.add_theme_font_size_override("font_size", 18)
		qtd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(qtd)
		
		# Indicador Equipado
		var equip = Label.new()
		equip.name = "Equip"
		equip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		equip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		equip.grow_vertical = Control.GROW_DIRECTION_BEGIN
		equip.offset_right = -5
		equip.offset_bottom = -25
		equip.add_theme_font_size_override("font_size", 18)
		equip.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2))
		equip.text = "E"
		equip.visible = false
		equip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(equip)

		# Indicador de atalho: a seta do direcional em que o item está amarrado.
		# Fica no canto de CIMA, longe do "E" de equipado e da quantidade — são
		# três informações diferentes no mesmo quadradinho de 100 px.
		var atalho = Label.new()
		atalho.name = "Atalho"
		atalho.set_anchors_preset(Control.PRESET_TOP_LEFT)
		atalho.offset_left = 6
		atalho.offset_top = 2
		atalho.add_theme_font_size_override("font_size", 20)
		atalho.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		atalho.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		atalho.add_theme_constant_override("outline_size", 4)
		atalho.visible = false
		atalho.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(atalho)
		
		var slot_idx = i
		slot.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				if current_slot == slot_idx:
					if current_item_selected != null and not action_menu_open:
						open_action_menu()
					elif action_menu_open:
						close_action_menu()
				else:
					GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
					current_slot = slot_idx
					if action_menu_open:
						close_action_menu()
					update_ui()
		)
		
		grid_container.add_child(slot)
		slot_panels.append(slot)
		
	# Painel do mapa: ocupa a área central, abaixo do carrossel de abas
	mapa_painel = MAPA_PAINEL.instantiate()
	mapa_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	mapa_painel.offset_left = 150
	mapa_painel.offset_top = 200
	mapa_painel.offset_right = -150
	mapa_painel.offset_bottom = -70
	mapa_painel.visible = false
	add_child(mapa_painel)

	# Painel dos arquivos: mesma área central do mapa
	arquivos_painel = ArquivosPainel.new()
	arquivos_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	arquivos_painel.offset_left = 150
	arquivos_painel.offset_top = 200
	arquivos_painel.offset_right = -150
	arquivos_painel.offset_bottom = -70
	arquivos_painel.visible = false
	add_child(arquivos_painel)

	# Painel dos poderes: mesma área
	poderes_painel = PoderesPainel.new()
	poderes_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	poderes_painel.offset_left = 150
	poderes_painel.offset_top = 200
	poderes_painel.offset_right = -150
	poderes_painel.offset_bottom = -70
	poderes_painel.visible = false
	add_child(poderes_painel)

	habilidades_painel = HabilidadesPainel.new()
	habilidades_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	habilidades_painel.offset_left = 150
	habilidades_painel.offset_top = 170
	habilidades_painel.offset_right = -150
	habilidades_painel.offset_bottom = -70
	habilidades_painel.visible = false
	add_child(habilidades_painel)

	historia_painel = HistoriaPainel.new()
	historia_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	historia_painel.offset_left = 150
	historia_painel.offset_top = 150
	historia_painel.offset_right = -150
	historia_painel.offset_bottom = -40
	historia_painel.visible = false
	add_child(historia_painel)

	auras_painel = AurasPainel.new()
	auras_painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	auras_painel.offset_left = 150
	auras_painel.offset_top = 170
	auras_painel.offset_right = -150
	auras_painel.offset_bottom = -70
	auras_painel.visible = false
	add_child(auras_painel)

	_create_action_menu()
	_create_atalho_menu()
	update_ui()
	_animar_abertura()


## Abertura: o fundo escurece, o carrossel desce, o painel do item vem da
## esquerda, a grade da direita e os quadradinhos pipocam em sequência. Um
## quadro de espera: antes dele os containers ainda não mediram nada.
func _animar_abertura() -> void:
	for c in [carousel_container, _left_vbox, grid_container, mapa_painel, arquivos_painel, poderes_painel,
			habilidades_painel, historia_painel, auras_painel, barra_magia, rotulo_capitulo]:
		if c is CanvasItem:
			(c as CanvasItem).modulate.a = 0.0
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var blocos: Array = [carousel_container, _left_vbox, grid_container]
	var de: Array = [Vector2(0, -30), Vector2(-50, 0), Vector2(50, 0)]
	for extra in [mapa_painel, arquivos_painel, poderes_painel, habilidades_painel, historia_painel, auras_painel, barra_magia, rotulo_capitulo]:
		if extra != null:
			blocos.append(extra)
			de.append(Vector2(0, 24))
	MenuAnima.entrar(self, bg, blocos, de)
	if current_tab == 0:
		MenuAnima.pipocar(self, slot_panels, 0.12)

func _create_action_menu() -> void:
	action_menu_panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.15, 0.15, 0.95)
	style.border_width_bottom = 2
	style.border_width_top = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = Color(0.8, 0.8, 0.8, 1)
	action_menu_panel.add_theme_stylebox_override("panel", style)
	action_menu_panel.visible = false
	action_menu_panel.z_index = 20
	
	action_menu_vbox = VBoxContainer.new()
	action_menu_panel.add_child(action_menu_vbox)
	add_child(action_menu_panel)
	
	var options = [tr("ACTION_USE"), tr("ACTION_EQUIP"), tr("ACTION_INSPECT"), tr("ACTION_SHORTCUT")]
	for i in range(options.size()):
		var opt_idx = i
		var btn = Button.new()
		btn.text = options[i]
		btn.flat = true
		btn.mouse_filter = Control.MOUSE_FILTER_STOP
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 22)
		btn.set_custom_minimum_size(Vector2(160, 36))
		
		btn.mouse_entered.connect(func():
			if action_menu_index != opt_idx:
				GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
			action_menu_index = opt_idx
			_render_action_menu()
		)
		btn.pressed.connect(func():
			action_menu_index = opt_idx
			execute_action()
		)
		
		action_menu_vbox.add_child(btn)
		action_options.append(btn)

## O submenu do atalho: título, as quatro direções e "remover".
##
## Nasce escondido e vive por cima do menu de ação (z_index maior), no mesmo
## canto do slot — assim o jogador não perde de vista de que item se trata.
func _create_atalho_menu() -> void:
	atalho_panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.12, 0.14, 0.97)
	style.border_width_bottom = 2
	style.border_width_top = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = Color(1.0, 0.85, 0.3, 1)
	atalho_panel.add_theme_stylebox_override("panel", style)
	atalho_panel.visible = false
	atalho_panel.z_index = 30

	atalho_vbox = VBoxContainer.new()
	atalho_panel.add_child(atalho_vbox)
	add_child(atalho_panel)

	var titulo = Label.new()
	titulo.name = "Titulo"
	titulo.text = tr("SHORTCUT_TITLE")
	titulo.add_theme_font_size_override("font_size", 18)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	atalho_vbox.add_child(titulo)

	# o texto sai no _render_atalho_menu: depende do dispositivo em uso
	atalho_dica = Label.new()
	atalho_dica.add_theme_font_size_override("font_size", 13)
	atalho_dica.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	atalho_vbox.add_child(atalho_dica)

	for i in range(DIRECOES_ATALHO.size() + 1):
		var opt_idx = i
		var btn = Button.new()
		btn.flat = true
		btn.mouse_filter = Control.MOUSE_FILTER_STOP
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 20)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.set_custom_minimum_size(Vector2(260, 34))
		btn.mouse_entered.connect(func():
			if atalho_index != opt_idx:
				GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
			atalho_index = opt_idx
			_render_atalho_menu()
		)
		btn.pressed.connect(func():
			atalho_index = opt_idx
			_executar_atalho()
		)
		atalho_vbox.add_child(btn)
		atalho_options.append(btn)


func update_ui() -> void:
	GlobalEvents.menu_ultima_aba = current_tab
	# Animação do Carrossel
	if carousel_tween: carousel_tween.kill()
	carousel_tween = create_tween().set_parallel(true)
	var center_x = get_viewport().get_visible_rect().size.x / 2.0
	
	for i in range(carousel_labels.size()):
		var lbl = carousel_labels[i]
		var dist = i - current_tab
		
		# Ajusta pra fazer a roda girar infinito se quiser (opcional)
		if dist > tabs.size() / 2: dist -= tabs.size()
		elif dist < -tabs.size() / 2: dist += tabs.size()
		
		var target_x = center_x - (lbl.size.x / 2.0) + (dist * 300.0)
		var target_scale = Vector2(1.0, 1.0) if dist == 0 else Vector2(0.6, 0.6)
		var target_alpha = 1.0 if dist == 0 else 0.3
		var target_color = Color(1, 1, 0) if dist == 0 else Color(1, 1, 1)
		
		carousel_tween.tween_property(lbl, "position:x", target_x, 0.2).set_trans(Tween.TRANS_CUBIC)
		carousel_tween.tween_property(lbl, "scale", target_scale, 0.2).set_trans(Tween.TRANS_CUBIC)
		carousel_tween.tween_property(lbl, "modulate:a", target_alpha, 0.2)
		lbl.add_theme_color_override("font_color", target_color)
		
	if is_instance_valid(barra_magia):
		# com o menu aberto a magia aparece sempre, em qualquer aba (o mapa e
		# os arquivos terminam 70 px acima dela)
		barra_magia.visible = true
		barra_magia.max_value = SaveManager.max_mp
		barra_magia.value = SaveManager.current_mp

	if is_instance_valid(rotulo_capitulo):
		rotulo_capitulo.visible = current_tab == 0
	if is_instance_valid(rotulo_orientacao):
		rotulo_orientacao.visible = current_tab == TAB_MAPA
		if rotulo_orientacao.visible:
			rotulo_orientacao.text = _texto_da_orientacao()

	var aba_mudou := _aba_desenhada != -1 and _aba_desenhada != current_tab
	_aba_desenhada = current_tab
	if current_tab == 0:
		grid_container.visible = true
		_render_inventory()
		if aba_mudou:
			MenuAnima.entrar(self, null, [grid_container, _left_vbox], [Vector2(40, 0), Vector2(-40, 0)])
			MenuAnima.pipocar(self, slot_panels, 0.05, 0.012)
	else:
		grid_container.visible = false
		item_name_label.text = ""
		item_desc_label.text = ""
		item_icon_preview.texture = null

	if mapa_painel:
		var no_mapa: bool = current_tab == TAB_MAPA
		mapa_painel.visible = no_mapa
		if no_mapa:
			mapa_painel.ativar()
			if aba_mudou:
				MenuAnima.entrar(self, null, [mapa_painel], [Vector2(0, 24)])
		else:
			mapa_painel.desativar()

	if arquivos_painel:
		var nos_arquivos: bool = current_tab == TAB_ARQUIVOS
		arquivos_painel.visible = nos_arquivos
		if nos_arquivos:
			arquivos_painel.ativar()
			if aba_mudou:
				MenuAnima.entrar(self, null, [arquivos_painel], [Vector2(0, 24)])
		else:
			arquivos_painel.desativar()

	if poderes_painel:
		var nos_poderes: bool = current_tab == TAB_PODERES
		poderes_painel.visible = nos_poderes
		if nos_poderes:
			poderes_painel.ativar()
			if aba_mudou:
				MenuAnima.entrar(self, null, [poderes_painel], [Vector2(0, 24)])
		else:
			poderes_painel.desativar()

	if habilidades_painel:
		var nas_habilidades: bool = current_tab == TAB_HABILIDADES
		habilidades_painel.visible = nas_habilidades
		if nas_habilidades:
			habilidades_painel.ativar()
			if aba_mudou:
				MenuAnima.entrar(self, null, [habilidades_painel], [Vector2(0, 24)])
		else:
			habilidades_painel.desativar()

	if historia_painel:
		var na_historia: bool = current_tab == TAB_HISTORIA
		historia_painel.visible = na_historia
		if na_historia:
			if aba_mudou or _historia_desligada:
				historia_painel.ativar()
				_historia_desligada = false
		else:
			historia_painel.desativar()
			_historia_desligada = true

	if auras_painel:
		var nas_auras: bool = current_tab == TAB_AURAS
		auras_painel.visible = nas_auras
		if nas_auras:
			if aba_mudou or _auras_desligada:
				auras_painel.ativar()
				_auras_desligada = false
				if aba_mudou:
					MenuAnima.entrar(self, null, [auras_painel], [Vector2(0, 24)])
		else:
			auras_painel.desativar()
			_auras_desligada = true
		
	if action_menu_open:
		_render_action_menu()
	if atalho_open:
		_render_atalho_menu()

func _montar_barra_de_magia() -> void:
	barra_magia = ProgressBar.new()
	barra_magia.anchor_left = 0.5
	barra_magia.anchor_top = 1.0
	barra_magia.anchor_right = 0.5
	barra_magia.anchor_bottom = 1.0
	# em cima da barra da HUD, que fica escurecida pelo fundo do menu
	barra_magia.offset_left = -100
	barra_magia.offset_top = -35
	barra_magia.offset_right = 100
	barra_magia.offset_bottom = -25
	barra_magia.show_percentage = false
	barra_magia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# as cores da barra da HUD (`player_hud.gd`)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = Color(0.2, 0.4, 0.9, 0.65)
	cheio.set_corner_radius_all(4)
	barra_magia.add_theme_stylebox_override("fill", cheio)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.1, 0.1, 0.1, 0.4)
	fundo.set_corner_radius_all(4)
	barra_magia.add_theme_stylebox_override("background", fundo)
	add_child(barra_magia)


## O que fazer agora, em cima do mapa: o objetivo da história (o mesmo da HUD)
## e, embaixo, a orientação do lugar quando o mapa tem uma (os selos).
func _montar_rotulo_da_orientacao() -> void:
	rotulo_orientacao = RichTextLabel.new()
	rotulo_orientacao.bbcode_enabled = true
	rotulo_orientacao.fit_content = true
	rotulo_orientacao.scroll_active = false
	rotulo_orientacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_orientacao.set_anchors_preset(Control.PRESET_TOP_WIDE)
	rotulo_orientacao.offset_left = 150
	rotulo_orientacao.offset_right = -150
	rotulo_orientacao.offset_top = 132
	rotulo_orientacao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo_orientacao.add_theme_font_size_override("normal_font_size", 17)
	rotulo_orientacao.add_theme_font_size_override("bold_font_size", 18)
	rotulo_orientacao.add_theme_color_override("default_color", Color(0.86, 0.84, 0.8))
	rotulo_orientacao.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	rotulo_orientacao.add_theme_constant_override("outline_size", 4)
	rotulo_orientacao.visible = false
	add_child(rotulo_orientacao)


func _texto_da_orientacao() -> String:
	var objetivo := ""
	var chave := Eventos.objetivo_atual()
	if chave != "":
		objetivo = tr(chave)
	else:
		objetivo = GlobalUtils.objetivo_texto()
	var linhas: Array[String] = []
	if objetivo != "":
		linhas.append("[color=#d8b07a][b]%s:[/b][/color] %s" % [tr("MENU_MAPA_OBJETIVO"), objetivo])
	var local := GlobalUtils.orientacao_local()
	if local != "":
		# só a primeira linha da regra do lugar (a lista inteira tapava o mapa)
		linhas.append("[color=#eebc9e]%s[/color]" % local.split("\n")[0])
	return "\n".join(linhas)


func _montar_rotulo_do_capitulo() -> void:
	rotulo_capitulo = Label.new()
	rotulo_capitulo.anchor_left = 0.5
	rotulo_capitulo.anchor_top = 1.0
	rotulo_capitulo.anchor_right = 0.5
	rotulo_capitulo.anchor_bottom = 1.0
	rotulo_capitulo.offset_left = -360
	rotulo_capitulo.offset_top = -100
	rotulo_capitulo.offset_right = 360
	rotulo_capitulo.offset_bottom = -44
	rotulo_capitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo_capitulo.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	rotulo_capitulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo_capitulo.add_theme_font_size_override("font_size", 22)
	rotulo_capitulo.add_theme_color_override("font_color", Color(0.86, 0.16, 0.12))
	rotulo_capitulo.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	rotulo_capitulo.add_theme_constant_override("outline_size", 6)
	var cap: int = Eventos.capitulo_atual()
	if cap == Eventos.PROLOGO:
		rotulo_capitulo.text = tr("TXT_PROLOGUE")
	else:
		rotulo_capitulo.text = "%s\n%s" % [tr("TXT_CHAPTER_%d" % cap),
			tr("TXT_CHAPTER_%d_SUBTITULO" % cap)]
	add_child(rotulo_capitulo)


## O jogador está no meio de uma recarga e este item é arma (de fogo ou a
## cogblade)? Então equipar ou desequipar fica para depois.
func _troca_de_arma_bloqueada(item_id: String) -> bool:
	if not (item_id in SaveManager.ARMAS_DE_FOGO or item_id == "cogblade"):
		return false
	var jogador = get_tree().get_first_node_in_group("player")
	return jogador != null and "is_reloading" in jogador and jogador.is_reloading


func _render_inventory() -> void:
	# Limpa slots
	for i in range(slot_panels.size()):
		var slot = slot_panels[i]
		slot.get_node("Icon").texture = null
		slot.get_node("Qtd").text = ""
		slot.get_node("Equip").visible = false
		slot.get_node("Atalho").visible = false
		var style = slot.get_theme_stylebox("panel") as StyleBoxFlat
		if i == current_slot and not action_menu_open:
			style.border_color = Color(1.0, 1.0, 1.0, 1.0)
			style.bg_color = Color(0.3, 0.3, 0.3, 0.9)
		else:
			style.border_color = Color(0.3, 0.3, 0.3, 1.0)
			style.bg_color = Color(0.1, 0.1, 0.1, 0.8)
			
	# Preenche itens
	var inv = SaveManager.inventory
	var item_to_show = null
	
	for i in range(inv.size()):
		if i >= slot_panels.size(): break
		var item_data = inv[i]
		var db_info = SaveManager.item_db.get(item_data["id"])
		if db_info:
			var slot = slot_panels[i]
			var tex = load(db_info["icon_path"]) if db_info.has("icon_path") else null
			slot.get_node("Icon").texture = tex
			
			if db_info["stackable"] and item_data["amount"] > 1:
				slot.get_node("Qtd").text = str(int(item_data["amount"]))
			# arma de fogo: balas no pente / balas guardadas, como nos atalhos
			var municao := _municao_da_arma(String(item_data["id"]))
			if municao != "":
				slot.get_node("Qtd").text = municao
				
			if _aparece_equipado(item_data["id"]):
				slot.get_node("Equip").visible = true

			var direcao_atalho: String = SaveManager.atalho_do_item(item_data["id"])
			if direcao_atalho != "":
				var rotulo_atalho = slot.get_node("Atalho") as Label
				rotulo_atalho.text = String(SETAS.get(direcao_atalho, ""))
				rotulo_atalho.visible = true

			if i == current_slot:
				item_to_show = db_info
				current_item_selected = item_data
				item_icon_preview.texture = tex
				
	# troca de seleção: o quadradinho novo pulsa e a prévia do item cresce
	if _slot_desenhado != -1 and _slot_desenhado != current_slot and current_slot < slot_panels.size():
		MenuAnima.pulso(self, slot_panels[current_slot], 1.12)
		if item_icon_preview.texture != null:
			item_icon_preview.pivot_offset = item_icon_preview.size * 0.5
			item_icon_preview.scale = Vector2(0.86, 0.86)
			item_icon_preview.modulate.a = 0.35
			var tw := create_tween().set_parallel(true)
			tw.tween_property(item_icon_preview, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(item_icon_preview, "modulate:a", 1.0, 0.15)
	_slot_desenhado = current_slot

	if item_to_show:
		item_name_label.text = tr(item_to_show["name_key"])
		item_desc_label.text = tr(item_to_show["desc_key"])
	else:
		item_name_label.text = ""
		item_desc_label.text = ""
		item_icon_preview.texture = null
		current_item_selected = null

## "no pente/guardadas" da arma (2026-12-07: "mostre em cada arma a quantidade
## de balas, igual nos atalhos" — mesma conta do `hud_atalhos.gd`). Vazio se
## o item não é arma de fogo.
func _municao_da_arma(item_id: String) -> String:
	if not HudAtalhos.MUNICAO_DA_ARMA.has(item_id):
		return ""
	var jogador := get_tree().get_first_node_in_group("player")
	if jogador == null:
		return ""
	return "%d/%d" % [int(jogador.get(HudAtalhos.MUNICAO_DA_ARMA[item_id])),
		SaveManager.get_item_amount(item_id + "_ammo")]

## A cogblade aparece sempre equipada: ela e' do parasita e nunca sai dele —
## com a arma de fogo na mao ela so' esta guardada, e um toque no LB / C a traz
## de volta. O menu nao a equipa nem desequipa.
func _aparece_equipado(item_id: String) -> bool:
	return item_id == "cogblade" or SaveManager.is_equipped(item_id)

func _render_action_menu() -> void:
	if not current_item_selected:
		close_action_menu()
		return
		
	var db_info = SaveManager.item_db.get(current_item_selected["id"])
	if not db_info: return
	
	action_menu_panel.visible = true
	action_menu_panel.move_to_front()
	var slot = slot_panels[current_slot]
	action_menu_panel.global_position = slot.global_position + Vector2(slot.size.x / 2, slot.size.y / 2)
	
	# Usar [0], Equipar [1], Inspecionar [2], Atalho [3]
	var type = db_info.get("type", "")
	var item_id = current_item_selected["id"]
	var equipavel: bool = SaveManager.pode_equipar(item_id)

	var opts = [tr("ACTION_USE"), tr("ACTION_EQUIP"), tr("ACTION_INSPECT"), tr("ACTION_SHORTCUT")]
	if _aparece_equipado(item_id):
		opts[1] = tr("ACTION_UNEQUIP")
	# O atalho já amarrado aparece no próprio nome da opção: sem isso o jogador
	# tinha de entrar no submenu só para descobrir onde tinha posto o item.
	var atalho_atual: String = SaveManager.atalho_do_item(item_id)
	if atalho_atual != "":
		opts[3] = "%s  %s" % [tr("ACTION_SHORTCUT"), SETAS.get(atalho_atual, "")]
	for i in range(action_options.size()):
		var btn = action_options[i] as Button
		var enabled = false

		if i == 0 and type == "usable": enabled = true
		if i == 1 and equipavel: enabled = true
		if i == 2 and type == "inspectable": enabled = true
		# Atalho só faz sentido para o que se equipa: ele existe para TROCAR o
		# item equipado sem abrir o menu.
		if i == 3 and equipavel: enabled = true

		if i == 1 and item_id == "cogblade" and GlobalEvents.is_maycow_normal: enabled = false
		# Arma só se troca depois que a recarga termina (o jogo pausa com o
		# menu aberto, mas o gesto continua de onde parou ao fechar).
		if i == 1 and _troca_de_arma_bloqueada(item_id): enabled = false

		btn.disabled = not enabled
		
		var style = StyleBoxFlat.new()
		
		if i == action_menu_index:
			btn.text = "> " + opts[i]
			btn.add_theme_color_override("font_color", Color(1.0, 1.0, 0.0) if enabled else Color(0.7, 0.7, 0.0))
			btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.0) if enabled else Color(0.7, 0.7, 0.0))
			btn.add_theme_color_override("font_focus_color", Color(1.0, 1.0, 0.0) if enabled else Color(0.7, 0.7, 0.0))
			style.bg_color = Color(1, 1, 1, 0.2)
		else:
			btn.text = "  " + opts[i]
			btn.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8) if enabled else Color(0.4, 0.4, 0.4))
			btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.8) if enabled else Color(0.4, 0.4, 0.4))
			btn.add_theme_color_override("font_focus_color", Color(0.8, 0.8, 0.8) if enabled else Color(0.4, 0.4, 0.4))
			style.bg_color = Color(0, 0, 0, 0)
			
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("focus", style)
		btn.add_theme_stylebox_override("disabled", style)


func _render_atalho_menu() -> void:
	if not current_item_selected:
		close_atalho_menu()
		return

	var item_id = current_item_selected["id"]
	atalho_panel.visible = true
	atalho_panel.move_to_front()
	# O menu de ação sai da frente: os dois nascem no mesmo canto do slot, e um
	# por cima do outro vira uma sopa de palavras meio transparentes.
	action_menu_panel.visible = false
	var slot = slot_panels[current_slot]
	atalho_panel.global_position = slot.global_position + Vector2(slot.size.x / 2, slot.size.y / 2)
	atalho_dica.text = tr("SHORTCUT_HINT_PAD" if GlobalEvents.usando_controle else "SHORTCUT_HINT")

	for i in range(atalho_options.size()):
		var btn = atalho_options[i] as Button
		var texto := ""
		if i < DIRECOES_ATALHO.size():
			var direcao: String = DIRECOES_ATALHO[i]
			texto = "%s  %s" % [SETAS[direcao], tr(ROTULOS_ATALHO[direcao])]
			# Quem já mora nesta direção aparece ao lado: escolher às cegas e só
			# depois descobrir que sobrescreveu o outro item é o erro fácil aqui.
			var ocupante: String = SaveManager.item_do_atalho(direcao)
			if ocupante != "":
				var nome_chave: String = SaveManager.item_db.get(ocupante, {}).get("name_key", "")
				texto += "   [%s]" % tr(nome_chave)
		else:
			texto = tr("SHORTCUT_CLEAR")
			btn.disabled = SaveManager.atalho_do_item(item_id) == ""

		var style = StyleBoxFlat.new()
		if i == atalho_index:
			btn.text = "> " + texto
			btn.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
			btn.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.3))
			style.bg_color = Color(1, 1, 1, 0.15)
		else:
			btn.text = "  " + texto
			btn.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
			btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.85))
			style.bg_color = Color(0, 0, 0, 0)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style)
		btn.add_theme_stylebox_override("focus", style)
		btn.add_theme_stylebox_override("disabled", style)


func open_atalho_menu() -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	atalho_open = true
	# Abre já em cima da direção em que o item está, se estiver em alguma.
	var atual: String = SaveManager.atalho_do_item(current_item_selected["id"])
	atalho_index = DIRECOES_ATALHO.find(atual) if atual != "" else 0
	if atalho_index < 0:
		atalho_index = 0
	_render_atalho_menu()


func close_atalho_menu() -> void:
	if not atalho_open:
		return
	atalho_open = false
	if is_instance_valid(atalho_panel):
		atalho_panel.visible = false
	# Devolve o menu de ação, se ele ainda for pra estar aberto (quem fechou os
	# dois de uma vez já apagou `action_menu_open` antes de chegar aqui).
	if action_menu_open and is_instance_valid(action_menu_panel):
		action_menu_panel.visible = true


func _executar_atalho() -> void:
	if not current_item_selected:
		close_atalho_menu()
		return

	var item_id = current_item_selected["id"]
	if atalho_index >= DIRECOES_ATALHO.size():
		if SaveManager.atalho_do_item(item_id) == "":
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/negacao.mp3")
			return
		SaveManager.limpar_atalho(SaveManager.atalho_do_item(item_id))
	else:
		SaveManager.definir_atalho(DIRECOES_ATALHO[atalho_index], item_id)

	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	close_atalho_menu()
	close_action_menu()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_menu_game") or event.is_action_pressed("ui_menu_mapa") \
			or event.is_action_pressed("ui_pause"):
		get_viewport().set_input_as_handled()
		close_menu()
		return

	# No controle, o menu se navega pelo DIRECIONAL. O analógico também cai em
	# ui_up/down/left/right e, num submenu de três linhas, um encostar no
	# analógico pulava opções sem querer. (O mapa ainda
	# anda pelo analógico: ele lê `Input.get_vector` no _process, não aqui.)
	if event is InputEventJoypadMotion:
		return

	# O submenu do atalho vem ANTES do menu de ação: ele abre por cima dele, e
	# quem está por cima é quem lê a entrada.
	if atalho_open:
		var total_atalho: int = atalho_options.size()
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_dash"):
			get_viewport().set_input_as_handled()
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item_voltar.mp3")
			close_atalho_menu()
			return
		elif event.is_action_pressed("ui_down"):
			get_viewport().set_input_as_handled()
			atalho_index = (atalho_index + 1) % total_atalho
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
			_render_atalho_menu()
			return
		elif event.is_action_pressed("ui_up"):
			get_viewport().set_input_as_handled()
			atalho_index = (atalho_index - 1 + total_atalho) % total_atalho
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
			_render_atalho_menu()
			return
		elif event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_executar_atalho()
			return
		return

	if action_menu_open:
		var total_acoes: int = action_options.size()
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_dash"):
			get_viewport().set_input_as_handled()
			close_action_menu()
			return
		elif event.is_action_pressed("ui_down"):
			get_viewport().set_input_as_handled()
			action_menu_index = (action_menu_index + 1) % total_acoes
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
			update_ui()
			return
		elif event.is_action_pressed("ui_up"):
			get_viewport().set_input_as_handled()
			action_menu_index = (action_menu_index - 1 + total_acoes) % total_acoes
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
			update_ui()
			return
		elif event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			execute_action()
			return
		return
		
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_dash"):
		get_viewport().set_input_as_handled()
		close_menu()
		return

	# ui_r1 = LB / tecla 2 e ui_l1 = RB / tecla 1: no controle o LB vai pra
	# esquerda, mas no teclado é o 1 que vai pra esquerda e o 2 pra direita
	if event.is_action_pressed("ui_r1") or event.is_action_pressed("ui_l1"):
		var pra_esquerda: bool = event.is_action_pressed("ui_r1") != (event is InputEventKey)
		current_tab = (current_tab + (-1 if pra_esquerda else 1) + tabs.size()) % tabs.size()
		GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/sair_menu.mp3")
		update_ui()
		
	elif current_tab == 0:
		var moved = false
		if event.is_action_pressed("ui_right") and not event is InputEventJoypadMotion:
			if current_slot % grid_cols < grid_cols - 1:
				current_slot += 1
				moved = true
		elif event.is_action_pressed("ui_left") and not event is InputEventJoypadMotion:
			if current_slot % grid_cols > 0:
				current_slot -= 1
				moved = true
		elif event.is_action_pressed("ui_down") and not event is InputEventJoypadMotion:
			if current_slot + grid_cols < grid_cols * grid_rows:
				current_slot += grid_cols
				moved = true
		elif event.is_action_pressed("ui_up") and not event is InputEventJoypadMotion:
			if current_slot - grid_cols >= 0:
				current_slot -= grid_cols
				moved = true
		elif event.is_action_pressed("ui_accept"):
			if current_item_selected != null:
				open_action_menu()
			else:
				GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/negacao.mp3")
				
		if moved:
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
			update_ui()

func open_action_menu() -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	action_menu_open = true
	action_menu_index = 0
	action_menu_panel.move_to_front()
	update_ui()

func close_action_menu() -> void:
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item_voltar.mp3")
	# O submenu do atalho vive por cima deste: fechar o de baixo e deixar o de
	# cima aberto deixaria uma lista flutuando sozinha na tela.
	close_atalho_menu()
	action_menu_open = false
	action_menu_panel.visible = false
	update_ui()

func execute_action() -> void:
	if not current_item_selected: return
	
	var item_id = current_item_selected["id"]
	var db_info = SaveManager.item_db.get(item_id)
	var type = db_info.get("type", "")
	
	var btn_is_disabled = action_options[action_menu_index].disabled
	if btn_is_disabled:
		GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/negacao.mp3")
		return

	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	
	# Usar [0]
	if action_menu_index == 0 and type == "usable":
		# de onde as gotas saem: o quadrado do item, medido ANTES de usar (a
		# última seringa some da grade)
		var saida := _centro_do_slot()
		if not SaveManager.usar_item(item_id):
			# a seringa com o sangue cheio: nada a fazer, nada se gasta
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/negacao.mp3")
			return
		_gotas_da_seringa(item_id, saida)
		SaveManager.gravar_ajuste()
		close_action_menu()
		
	# Equipar [1]
	elif action_menu_index == 1 and SaveManager.pode_equipar(item_id):
		if item_id == "cogblade" and GlobalEvents.is_maycow_normal:
			pass
		else:
			if SaveManager.is_equipped(item_id):
				SaveManager.unequip_item(item_id)
			else:
				SaveManager.equip_item(item_id)
			SaveManager.gravar_ajuste()
			get_tree().call_group("player", "update_ammo_ui")
			get_tree().call_group("player", "update_equipment_visuals")
		close_action_menu()
		
	# Inspecionar [2]
	elif action_menu_index == 2 and type == "inspectable":
		var model_path = db_info.get("model_path", "")
		if model_path != "":
			var inspector_scene = load("res://scenes/ui/item_inspector.tscn")
			if inspector_scene:
				var inspector = inspector_scene.instantiate()
				inspector.model_path = model_path
				# Esconde o inventário enquanto inspeciona
				visible = false
				get_tree().root.add_child(inspector)
				inspector.inspector_closed.connect(func():
					visible = true
					Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				)

		close_action_menu()

	# Atalho [3] — abre o submenu das direções por cima deste menu
	elif action_menu_index == 3 and SaveManager.pode_equipar(item_id):
		open_atalho_menu()

## (2026-12-09) As gotas que saem da seringa usada e voam até o sangue (o ECG)
## ou até a magia (`particulas_da_seringa.gd`).
func _gotas_da_seringa(item_id: String, saida: Vector2) -> void:
	if saida == Vector2.INF:
		return
	var alvo: Control = null
	var cor := ParticulasDaSeringa.COR_SANGUE
	var jogador := get_tree().get_first_node_in_group("player")
	if item_id == "seringa_adrenalina":
		if is_instance_valid(jogador):
			alvo = jogador.get("heartbeat_hud") as Control
	elif item_id == "seringa_magia":
		cor = ParticulasDaSeringa.COR_MAGIA
		alvo = barra_magia
		if is_instance_valid(jogador) and jogador.get("mp_bar") is Control \
				and (jogador.get("mp_bar") as Control).is_visible_in_tree():
			alvo = jogador.get("mp_bar") as Control
	if not is_instance_valid(alvo):
		return
	# a de sangue chega no ECG na cor dele (o sangue já curado)
	var cor_final := cor
	if item_id == "seringa_adrenalina" and is_instance_valid(jogador):
		var fracao := float(jogador.get("current_health")) / float(maxi(1, int(jogador.get("max_health"))))
		cor_final = ParticulasDaSeringa.cor_do_ecg(fracao)
	ParticulasDaSeringa.lancar(get_tree(), saida, alvo.get_global_rect().get_center(), cor, cor_final)


func _centro_do_slot() -> Vector2:
	if not is_instance_valid(grid_container) or current_slot < 0 \
			or current_slot >= grid_container.get_child_count():
		return Vector2.INF
	var slot := grid_container.get_child(current_slot) as Control
	if slot == null or not slot.is_visible_in_tree():
		return Vector2.INF
	return slot.get_global_rect().get_center()


func close_menu() -> void:
	if _fechando:
		return
	_fechando = true
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/sair_menu.mp3")
	# some rápido antes de despausar (o fade dura mais que os dois quadros
	# abaixo, então a proteção deles continua valendo)
	var itens_visiveis: Array = []
	for c in get_children():
		if c is CanvasItem and (c as CanvasItem).visible:
			itens_visiveis.append(c)
	if not itens_visiveis.is_empty():
		await MenuAnima.sair(self, itens_visiveis).finished
	# DOIS quadros: o primeiro `process_frame` sai no MESMO quadro do aperto
	# (o sinal vem antes dos `_process`), e o jogo despausado lia a tecla que
	# fechou o menu como "acabou de apertar" — o B largava o Jonny no chão.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	# Antes aqui havia um `call_group("player", "prevent_dash_leak")` — método
	# que NÃO existe em lugar nenhum, e `call_group` para método inexistente é
	# silencioso: a proteção nunca chegou a valer. O B que fecha este menu é o
	# mesmo botão do dash, daí a disparada ao sair.
	GlobalEvents.bloquear_dash_por()
	get_tree().call_group("player", "update_equipment_visuals")
	# (2026-12-09) saiu do inventário: a cruz dos atalhos aparece um instante
	var jogador := get_tree().get_first_node_in_group("player")
	if is_instance_valid(jogador):
		var hud := jogador.find_child("HudAtalhos", true, false)
		if hud and hud.has_method("mostrar"):
			hud.mostrar("", 1.2)
	queue_free()
