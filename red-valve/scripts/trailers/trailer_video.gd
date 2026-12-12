extends Control

## Trailer pré-renderizado (menu principal > Trailers). Toca o vídeo em tela
## cheia; segurar B/Esc/Start pula. No fim (ou ao pular) volta pro menu
## principal e reabre a tela de Trailers. Não toca em nada do jogo: é só um
## VideoStreamPlayer.
##
## O vídeo do trailer de gameplay é montado fora do jogo a partir de tomadas
## gravadas no próprio jogo (tools/trailers/gravar_gameplay.gd +
## tools/trailers/editor/montar_gameplay.py) e fica FORA do projeto (não entra
## no jogo nem no git). A cena guarda só o caminho; sem o arquivo ela volta
## direto pro menu.

const CENA_MENU := "res://scenes/configs/main_menu_v2.tscn"
const ReabrirMenu := preload("res://scripts/trailers/reabrir_menu_trailers.gd")

@export_file("*.ogv") var caminho: String = ""

var _player: VideoStreamPlayer
var _dica: Label
var _dica_t: float = 0.0
var _segurando: float = 0.0
var _saindo: bool = false
var _mouse_antes: Input.MouseMode = Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	_player = VideoStreamPlayer.new()
	_player.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player.expand = true
	if caminho != "" and ResourceLoader.exists(caminho):
		_player.stream = load(caminho) as VideoStream
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_player)
	_player.finished.connect(_sair)

	_dica = Label.new()
	_dica.text = "HOLD  B / ESC  TO SKIP"
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/Oswald.ttf")
	f.spacing_glyph = 10
	_dica.add_theme_font_override("font", f)
	_dica.add_theme_font_size_override("font_size", 18)
	_dica.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	_dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_dica.offset_left = -360
	_dica.offset_top = -56
	_dica.offset_right = -36
	_dica.offset_bottom = -24
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dica.modulate.a = 0.0
	add_child(_dica)

	_mouse_antes = Input.get_mouse_mode()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	if _player.stream == null:
		_sair.call_deferred()
		return
	_player.play()


func _process(delta: float) -> void:
	if _saindo:
		return
	var segura := Input.is_key_pressed(KEY_ESCAPE) or Input.is_joy_button_pressed(0, JOY_BUTTON_B) \
		or Input.is_joy_button_pressed(0, JOY_BUTTON_START)
	if segura:
		_segurando += delta
		_dica_t = 2.5
		if _segurando > 0.6:
			_sair()
	else:
		_segurando = 0.0
	if _dica_t > 0.0:
		_dica_t -= delta
	_dica.modulate.a = move_toward(_dica.modulate.a, 1.0 if _dica_t > 0.0 else 0.0, delta * 3.0)


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.is_pressed():
		_dica_t = 2.5
		get_viewport().set_input_as_handled()


func _sair() -> void:
	if _saindo:
		return
	_saindo = true
	var cortina := ColorRect.new()
	cortina.color = Color(0, 0, 0, 0)
	cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cortina)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cortina, "color:a", 1.0, 0.6)
	tw.tween_property(_player, "volume_db", -60.0, 0.6)
	await tw.finished
	_player.stop()
	Input.set_mouse_mode(_mouse_antes)
	var reabrir: Node = ReabrirMenu.new()
	get_tree().root.add_child(reabrir)
	get_tree().change_scene_to_file(CENA_MENU)
