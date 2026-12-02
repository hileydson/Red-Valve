extends Node2D

## A TELA DE IDIOMA, a primeira coisa do jogo — e so' na primeira abertura.
##
## Com o `config.json` gravado (o idioma ja' foi escolhido uma vez) ela pula
## direto pra intro; o SaveManager ja' leu e aplicou o idioma no boot. Sem ele,
## mostra os seis idiomas, cada um escrito no proprio idioma (o nome do idioma
## nao se traduz: quem nao le' portugues precisa achar o "日本語" dele). Passar
## o foco por um idioma ja' troca a lingua do titulo e da dica, pra ele ver
## como vai ficar; confirmar grava (`SaveManager.gravar_idioma`) e segue. Dali
## em diante so' se troca no menu de configuracoes, aba Jogo.

const INTRO := "res://scenes/configs/intro_godot_video.tscn"
const FONTE := preload("res://assets/fonts/Montserrat-ExtraBold.ttf")
const SOM_MUDAR := "res://assets/sounds/menu_itens/mudar_selecao.mp3"
const SOM_ESCOLHER := "res://assets/sounds/menu_itens/selecionar_item.mp3"
## Na ordem de `SaveManager.IDIOMAS`.
const NOMES_NATIVOS := ["English", "Português", "Español", "中文（简体）", "日本語", "Italiano"]

var _titulo: Label
var _dica: Label
var _botoes: Array[Button] = []
var _escolhido := false


func _ready() -> void:
	# Verifica se já existe um jogo salvo para pular a tela de idioma
	if FileAccess.file_exists(SaveManager.CONFIG_PATH):
		# Pula direto para a introdução (as configurações já foram lidas no SaveManager)
		get_tree().change_scene_to_file.call_deferred(INTRO)
		return

	_montar()
	# começa no idioma do sistema, se for um dos do jogo
	var do_sistema := OS.get_locale()
	var inicio := 0
	for i in SaveManager.IDIOMAS.size():
		var codigo: String = SaveManager.IDIOMAS[i]
		if do_sistema == codigo or do_sistema.split("_")[0] == codigo.split("_")[0]:
			inicio = i
			break
	_botoes[inicio].grab_focus()


func _montar() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(raiz)

	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 1)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fundo)

	var coluna := VBoxContainer.new()
	coluna.set_anchors_preset(Control.PRESET_CENTER)
	coluna.grow_horizontal = Control.GROW_DIRECTION_BOTH
	coluna.grow_vertical = Control.GROW_DIRECTION_BOTH
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 14)
	raiz.add_child(coluna)

	_titulo = Label.new()
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.add_theme_font_override("font", FONTE)
	_titulo.add_theme_font_size_override("font_size", 44)
	_titulo.add_theme_color_override("font_color", Color(1, 0.08, 0.08, 1))
	coluna.add_child(_titulo)

	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 24)
	coluna.add_child(espaco)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.08, 0.08, 0.9)
	normal.border_color = Color(0.25, 0.25, 0.25, 1)
	normal.set_border_width_all(2)
	normal.set_content_margin_all(10)
	var focado := normal.duplicate() as StyleBoxFlat
	focado.bg_color = Color(0.35, 0.02, 0.02, 0.95)
	focado.border_color = Color(1, 0.15, 0.15, 1)

	for i in SaveManager.IDIOMAS.size():
		var botao := Button.new()
		botao.text = NOMES_NATIVOS[i]
		botao.custom_minimum_size = Vector2(420, 58)
		botao.add_theme_font_override("font", FONTE)
		botao.add_theme_font_size_override("font_size", 28)
		botao.add_theme_stylebox_override("normal", normal)
		botao.add_theme_stylebox_override("hover", normal)
		botao.add_theme_stylebox_override("pressed", focado)
		botao.add_theme_stylebox_override("focus", focado)
		botao.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
		botao.add_theme_color_override("font_focus_color", Color(1, 1, 1))
		botao.add_theme_color_override("font_hover_color", Color(1, 1, 1))
		var codigo: String = SaveManager.IDIOMAS[i]
		botao.focus_entered.connect(_ao_focar.bind(codigo))
		botao.mouse_entered.connect(func(): if not _escolhido: botao.grab_focus())
		botao.pressed.connect(_ao_escolher.bind(codigo))
		coluna.add_child(botao)
		_botoes.append(botao)

	# o primeiro e o último fecham o ciclo, como nos outros menus
	_botoes[0].focus_neighbor_top = _botoes[-1].get_path()
	_botoes[-1].focus_neighbor_bottom = _botoes[0].get_path()

	var espaco_2 := Control.new()
	espaco_2.custom_minimum_size = Vector2(0, 18)
	coluna.add_child(espaco_2)

	_dica = Label.new()
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_font_size_override("font_size", 18)
	_dica.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	coluna.add_child(_dica)


func _ao_focar(codigo: String) -> void:
	if _escolhido:
		return
	TranslationServer.set_locale(codigo)
	_titulo.text = tr("LANGUAGE_CHOOSE_TITLE")
	_dica.text = tr("LANGUAGE_CHOOSE_HINT")
	GlobalUtils.play_ui_sound(SOM_MUDAR)


func _ao_escolher(codigo: String) -> void:
	if _escolhido:
		return
	_escolhido = true
	GlobalUtils.play_ui_sound(SOM_ESCOLHER)
	SaveManager.gravar_idioma(codigo)
	SaveManager.save_config()
	get_tree().change_scene_to_file(INTRO)
