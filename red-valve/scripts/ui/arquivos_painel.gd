extends Control
class_name ArquivosPainel

## Aba ARQUIVOS do menu do Maycow: a lista de arquivos de um lado, o texto do
## arquivo selecionado do outro.
##
## O painel se monta sozinho em codigo, como o resto do in_game_menu, e se vira
## com o que houver: le o catalogo em ArquivosDados, filtra pelo que o jogador
## ja desbloqueou (SaveManager) e, se ainda nao houver nada, mostra o aviso de
## vazio no lugar da leitura.

const COR_ITEM := Color(0.78, 0.78, 0.78)
const COR_ITEM_SEL := Color(1.0, 1.0, 0.0)
const COR_BORDA := Color(0.35, 0.35, 0.35, 1.0)
## As sub-abas (2026-12-09), no jeito das de Habilidades: a fileira de nomes
## em cima, esquerda/direita trocam, cima/baixo continuam trocando de arquivo.
const SUB_ABAS := [ArquivosDados.SUB_ANOTACOES, ArquivosDados.SUB_CARTAS, ArquivosDados.SUB_INIMIGOS]
const ROTULO_SUB := {ArquivosDados.SUB_ANOTACOES: "FILES_SUB_ANOTACOES",
	ArquivosDados.SUB_CARTAS: "FILES_SUB_CARTAS", ArquivosDados.SUB_INIMIGOS: "FILES_SUB_INIMIGOS"}
const COR_SUB := {ArquivosDados.SUB_ANOTACOES: Color(1.0, 0.85, 0.35),
	ArquivosDados.SUB_CARTAS: Color(1.0, 0.6, 0.45), ArquivosDados.SUB_INIMIGOS: Color(1.0, 0.3, 0.3)}
const SOM_ABA := "res://assets/sounds/menu_itens/mudar_selecao.mp3"

var _lista_vbox: VBoxContainer
var _titulo_label: Label
## A foto dos arquivos de inimigo (os outros não têm).
var _foto: TextureRect
var _corpo_label: Label
var _corpo_scroll: ScrollContainer
var _vazio_label: Label
var _ajuda_label: Label

var _ids: Array = []
var _botoes: Array[Button] = []
var _indice: int = 0
var _ativo: bool = false
var _sub: int = 0
var _abas: Array[Label] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_PASS
	_montar()
	set_process_input(false)


func _montar() -> void:
	var raiz := VBoxContainer.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_theme_constant_override("separation", 18)
	add_child(raiz)

	var abas_box := HBoxContainer.new()
	abas_box.alignment = BoxContainer.ALIGNMENT_CENTER
	abas_box.add_theme_constant_override("separation", 46)
	raiz.add_child(abas_box)
	for s in SUB_ABAS:
		var l := Label.new()
		l.text = tr(ROTULO_SUB[s])
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		abas_box.add_child(l)
		_abas.append(l)

	var hbox := HBoxContainer.new()
	hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 30)
	raiz.add_child(hbox)

	# --- lado esquerdo: os nomes dos arquivos
	var esquerda := PanelContainer.new()
	esquerda.custom_minimum_size = Vector2(420, 0)
	esquerda.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	esquerda.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esquerda.add_theme_stylebox_override("panel", _moldura())
	hbox.add_child(esquerda)

	var lista_scroll := ScrollContainer.new()
	lista_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	esquerda.add_child(lista_scroll)

	_lista_vbox = VBoxContainer.new()
	_lista_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_vbox.add_theme_constant_override("separation", 6)
	lista_scroll.add_child(_lista_vbox)

	# --- lado direito: o texto
	var direita := PanelContainer.new()
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	direita.size_flags_vertical = Control.SIZE_EXPAND_FILL
	direita.add_theme_stylebox_override("panel", _moldura())
	hbox.add_child(direita)

	var texto_vbox := VBoxContainer.new()
	texto_vbox.add_theme_constant_override("separation", 14)
	direita.add_child(texto_vbox)

	_titulo_label = Label.new()
	_titulo_label.add_theme_font_size_override("font_size", 30)
	_titulo_label.add_theme_color_override("font_color", COR_ITEM_SEL)
	_titulo_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	texto_vbox.add_child(_titulo_label)

	_foto = TextureRect.new()
	_foto.custom_minimum_size = Vector2(0, 300)
	_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_foto.visible = false
	texto_vbox.add_child(_foto)

	_corpo_scroll = ScrollContainer.new()
	_corpo_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_corpo_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	texto_vbox.add_child(_corpo_scroll)

	_corpo_label = Label.new()
	_corpo_label.add_theme_font_size_override("font_size", 20)
	_corpo_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_corpo_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_corpo_scroll.add_child(_corpo_label)

	_ajuda_label = Label.new()
	_ajuda_label.add_theme_font_size_override("font_size", 15)
	_ajuda_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	texto_vbox.add_child(_ajuda_label)

	# --- aviso de "ainda nao tem nada aqui", por cima dos dois lados
	_vazio_label = Label.new()
	_vazio_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vazio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vazio_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vazio_label.add_theme_font_size_override("font_size", 24)
	_vazio_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	_vazio_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vazio_label.visible = false
	add_child(_vazio_label)


func _moldura() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.08, 0.85)
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = COR_BORDA
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style


## Chamado pela aba quando ela entra em foco. Relista do zero, porque o jogador
## pode ter desbloqueado um arquivo desde a ultima vez que abriu o menu.
func ativar() -> void:
	_ativo = true
	set_process_input(true)
	set_process(true)
	_trocar_sub()


## Relista a sub-aba atual e pinta a fileira de nomes.
func _trocar_sub() -> void:
	for i in _abas.size():
		var l := _abas[i]
		var ativa := i == _sub
		l.text = tr(ROTULO_SUB[SUB_ABAS[i]])
		l.add_theme_color_override("font_color", COR_SUB[SUB_ABAS[i]] if ativa else Color(0.55, 0.55, 0.6))
		l.scale = Vector2.ONE * (1.15 if ativa else 1.0)
		l.pivot_offset = l.size * 0.5
	_ids = ArquivosDados.desbloqueados_de(String(SUB_ABAS[_sub]))
	_indice = clampi(_indice, 0, maxi(_ids.size() - 1, 0))
	_montar_lista()
	_mostrar_selecionado()
	_atualizar_ajuda()


func desativar() -> void:
	_ativo = false
	set_process_input(false)
	set_process(false)


## A legenda da roda do mouse não faz sentido pra quem está no controle.
func _process(_delta: float) -> void:
	_atualizar_ajuda()


func _atualizar_ajuda() -> void:
	_ajuda_label.text = tr("FILES_HELP_SUB") + "  |  " \
		+ tr("FILES_HELP_PAD" if GlobalEvents.usando_controle else "FILES_HELP")


func _montar_lista() -> void:
	for b in _botoes:
		# tira da árvore antes de liberar: o queue_free só recolhe no fim do
		# frame, e sem isso a lista apareceria duplicada por um quadro
		_lista_vbox.remove_child(b)
		b.queue_free()
	_botoes.clear()

	for i in _ids.size():
		var btn := Button.new()
		btn.text = ArquivosDados.titulo(String(_ids[i]))
		btn.flat = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = false
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD
		btn.add_theme_font_size_override("font_size", 22)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var idx := i
		btn.mouse_entered.connect(func():
			if _indice != idx:
				_selecionar(idx)
		)
		btn.pressed.connect(func(): _selecionar(idx))
		_lista_vbox.add_child(btn)
		_botoes.append(btn)

	var vazio := _ids.is_empty()
	_vazio_label.visible = vazio
	_vazio_label.text = tr("FILES_EMPTY" if ArquivosDados.desbloqueados().is_empty() else "FILES_SUB_EMPTY")
	_titulo_label.visible = not vazio
	_corpo_scroll.visible = not vazio
	_ajuda_label.visible = not vazio
	_atualizar_ajuda()


func _selecionar(idx: int) -> void:
	if idx == _indice:
		return
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
	_indice = idx
	_mostrar_selecionado()


## Pinta o item escolhido e joga o texto dele no painel da direita.
func _mostrar_selecionado() -> void:
	for i in _botoes.size():
		var btn := _botoes[i]
		var sel := i == _indice
		btn.text = ("> " if sel else "  ") + ArquivosDados.titulo(String(_ids[i]))
		var cor := COR_ITEM_SEL if sel else COR_ITEM
		btn.add_theme_color_override("font_color", cor)
		btn.add_theme_color_override("font_hover_color", cor)
		btn.add_theme_color_override("font_focus_color", cor)
		btn.add_theme_color_override("font_pressed_color", cor)

	if _ids.is_empty():
		_titulo_label.text = ""
		_corpo_label.text = ""
		_foto.visible = false
		return

	var id := String(_ids[_indice])
	_titulo_label.text = ArquivosDados.titulo(id)
	_corpo_label.text = ArquivosDados.corpo(id)
	_foto.texture = ArquivosDados.imagem(id)
	_foto.visible = _foto.texture != null
	_corpo_scroll.scroll_vertical = 0


## Setas trocam de arquivo; a rolagem do texto fica com a roda do mouse e com a
## propria ScrollContainer. As abas (L1/R1) e o fechar do menu continuam com o
## in_game_menu — nao marcamos esses eventos como tratados.
func _input(event: InputEvent) -> void:
	if not _ativo or event is InputEventJoypadMotion:
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		var passo := 1 if event.is_action_pressed("ui_right") else -1
		_sub = (_sub + passo + SUB_ABAS.size()) % SUB_ABAS.size()
		_indice = 0
		GlobalUtils.play_ui_sound(SOM_ABA)
		_trocar_sub()
		return
	if _ids.size() <= 1:
		return
	if event.is_action_pressed("ui_down"):
		get_viewport().set_input_as_handled()
		_selecionar((_indice + 1) % _ids.size())
	elif event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		_selecionar((_indice - 1 + _ids.size()) % _ids.size())
