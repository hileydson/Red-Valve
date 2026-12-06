extends CanvasLayer

## O TUTORIAL DO DASH DE IMPACTO (2026-12-05): na primeira briga depois de
## comprar a habilidade (`player._tutorial_do_dash_de_impacto`). O jogo pausa;
## um véu roxo, anéis de choque abrindo atrás do título, as instruções
## entrando uma a uma com som, e qualquer botão continua.

const COR := Color(0.72, 0.35, 1.0)
const COR_CLARA := Color(1.0, 0.78, 1.0)
const SOM_ENTRA := "res://assets/sounds/common/explosao.mp3"
const SOM_LINHA := "res://assets/sounds/menu_itens/mudar_selecao.mp3"
const SOM_SAI := "res://assets/sounds/menu_itens/selecionar_item.mp3"
const ESPERA_ACEITAR := 0.9

var _veu: ColorRect
var _aneis: Control
var _titulo: Label
var _linhas: Array[Label] = []
var _dica: Label
var _t := 0.0
var _aceita := false
var _saindo := false


func _ready() -> void:
	layer = 141
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_veu = ColorRect.new()
	_veu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veu.color = Color(0.05, 0.0, 0.09, 0.0)
	_veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veu)
	_aneis = Control.new()
	_aneis.set_anchors_preset(Control.PRESET_FULL_RECT)
	_aneis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aneis.draw.connect(_desenhar_aneis)
	add_child(_aneis)

	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER)
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.add_theme_constant_override("separation", 18)
	caixa.custom_minimum_size = Vector2(1100, 0)
	caixa.position = Vector2(-550, -170)
	add_child(caixa)
	_titulo = _rotulo(caixa, tr("TUT_DASH_IMPACTO_TITULO"), 64, COR_CLARA)
	_titulo.add_theme_constant_override("outline_size", 12)
	_titulo.add_theme_color_override("font_outline_color", Color(0.25, 0.0, 0.4))
	var controle: bool = GlobalEvents.usando_controle
	for chave in ["TUT_DASH_IMPACTO_1_PAD" if controle else "TUT_DASH_IMPACTO_1_KEY", "TUT_DASH_IMPACTO_2",
			"TUT_DASH_IMPACTO_3"]:
		var l := _rotulo(caixa, tr(chave), 28, Color(0.95, 0.92, 1.0))
		l.modulate.a = 0.0
		_linhas.append(l)
	_dica = Label.new()
	_dica.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dica.position = Vector2(-300, -90)
	_dica.custom_minimum_size = Vector2(600, 0)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_font_size_override("font_size", 20)
	_dica.add_theme_color_override("font_color", Color(1.0, 0.72, 0.42))
	_dica.text = tr("PICKUP_CONTINUE" if controle else "PICKUP_CONTINUE_KEY")
	_dica.modulate.a = 0.0
	add_child(_dica)
	_entrar()


func _rotulo(pai: Control, texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	pai.add_child(l)
	return l


func _entrar() -> void:
	_som(SOM_ENTRA, -6.0, 0.7)
	_titulo.pivot_offset = Vector2(550, 40)
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.set_parallel(true)
	t.tween_property(_veu, "color:a", 0.82, 0.35)
	t.tween_property(_titulo, "scale", Vector2.ONE, 0.45).from(Vector2.ONE * 2.2) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_titulo, "modulate:a", 1.0, 0.3).from(0.0)
	t.chain().tween_interval(0.15)
	for l in _linhas:
		t.chain().tween_callback(_som.bind(SOM_LINHA, -4.0, 0.9))
		t.parallel().tween_property(l, "modulate:a", 1.0, 0.3)
		t.parallel().tween_property(l, "position:x", 0.0, 0.3).from(-60.0).set_trans(Tween.TRANS_CUBIC)
		t.chain().tween_interval(0.25)
	t.chain().tween_property(_dica, "modulate:a", 1.0, 0.3)
	await get_tree().create_timer(ESPERA_ACEITAR + 1.6, true, false, true).timeout
	_aceita = true


func _process(delta: float) -> void:
	_t += delta
	_aneis.queue_redraw()
	if is_instance_valid(_titulo):
		var brilho := 0.85 + 0.15 * sin(_t * 5.0)
		_titulo.add_theme_color_override("font_color", COR_CLARA * brilho)
	if is_instance_valid(_dica) and _aceita:
		_dica.modulate.a = 0.4 + 0.6 * (0.5 + 0.5 * sin(_t * 4.2))


## Três anéis de choque abrindo sem parar atrás do título.
func _desenhar_aneis() -> void:
	var tam := _aneis.size
	var centro := tam * 0.5 + Vector2(0, -110)
	for k in 3:
		var f := fposmod(_t * 0.6 + k / 3.0, 1.0)
		var r := lerpf(40.0, tam.y * 0.6, f)
		var a := (1.0 - f) * 0.55
		_aneis.draw_arc(centro, r, 0.0, TAU, 96, Color(COR.r, COR.g, COR.b, a), lerpf(10.0, 2.0, f), true)


func _input(event: InputEvent) -> void:
	if not _aceita or _saindo:
		return
	var vale: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventJoypadButton and event.pressed) \
		or (event is InputEventMouseButton and event.pressed)
	if not vale:
		return
	get_viewport().set_input_as_handled()
	_saindo = true
	_som(SOM_SAI, -4.0, 1.0)
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(self, "offset:y", -40.0, 0.3)
	t.parallel().tween_property(_veu, "color:a", 0.0, 0.3)
	for c in get_children():
		if c is CanvasItem and c != _veu:
			t.parallel().tween_property(c, "modulate:a", 0.0, 0.25)
	await t.finished
	get_tree().paused = false
	GlobalEvents.bloquear_dash_por(300)
	queue_free()


func _som(caminho: String, volume: float, tom: float) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var a := AudioStreamPlayer.new()
	a.stream = load(caminho)
	a.volume_db = volume
	a.pitch_scale = tom
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)
