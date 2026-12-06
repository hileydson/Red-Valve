extends CanvasLayer

## A DICA DE CORRER DO PRÓLOGO (2026-12-06): uns 15 s depois de chegar na
## cidade (`stage_1._dica_de_correr`), aparece no canto superior direito qual
## é o botão de correr — só uma sugestão, sem pausar nada. Entra deslizando,
## fica `NA_TELA` segundos e some. No prólogo o contador de iron rusks não
## existe, então o canto está livre. Some antes se o Maycow começar a correr.

const NA_TELA := 7.0
const FADE := 0.5
const MARGEM := Vector2(36.0, 34.0)

var _l: Label
var _t := 0.0
var _saindo := false


func _ready() -> void:
	layer = 118
	_l = Label.new()
	_l.anchor_left = 1.0
	_l.anchor_right = 1.0
	_l.offset_left = -560.0 - MARGEM.x
	_l.offset_right = -MARGEM.x
	_l.offset_top = MARGEM.y
	_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_l.text = tr("DICA_CORRER_PAD" if GlobalEvents.usando_controle else "DICA_CORRER_KEY")
	_l.add_theme_font_size_override("font_size", 18)
	_l.add_theme_color_override("font_color", Color(0.9, 0.86, 0.78))
	_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_l.add_theme_constant_override("outline_size", 4)
	_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_l.modulate.a = 0.0
	add_child(_l)
	_l.position.x += 40.0
	var t := create_tween().set_parallel(true)
	t.tween_property(_l, "modulate:a", 1.0, FADE)
	t.tween_property(_l, "position:x", _l.position.x - 40.0, FADE * 1.4) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	# cutscene, arena (a cidade fica escondida por trás) ou menu: some da tela
	var pai := get_parent()
	visible = not GlobalEvents.in_cutscene and not get_tree().paused \
		and (not (pai is Node3D) or (pai as Node3D).is_visible_in_tree())
	if _saindo:
		return
	_t += delta
	# segurar a corrida a partir de 1,5 s na tela já é ter entendido
	if _t > NA_TELA or (_t > 1.5 and Input.is_action_pressed("ui_run")):
		_sair()


func _sair() -> void:
	_saindo = true
	var t := create_tween()
	t.tween_property(_l, "modulate:a", 0.0, FADE)
	t.tween_callback(queue_free)
