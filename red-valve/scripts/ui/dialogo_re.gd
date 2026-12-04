extends CanvasLayer

## CAIXA DE CONVERSA no jeito do Resident Evil: a fala embaixo, num fundo
## preto pra ler bem, as letras aparecendo uma a uma (o mesmo som de digitar do
## telefone do prologo, so' que mais baixo, mais agudo e mais rapido) e um
## prompt piscando no canto: cada frase espera o jogador apertar pra seguir.
## Apertar no meio da digitacao completa a frase.
##
##     const DialogoRE := preload("res://scripts/ui/dialogo_re.gd")
##     var d = DialogoRE.new()
##     get_tree().root.add_child(d)
##     await d.falar(["Maycow: Boa tarde...", ["Drizzi", "Maycow..."]])
##
## Quem precisa mexer em algo a cada frase (a camera da cutscene) escuta
## `frase(indice)`. Para cutscene que mostra uma frase por vez e decide sozinha
## quando passar, ha' `abrir` / `mostrar` / `confirmada` / `fechar`.
##
## Entrada de fala: String ("Nome: texto" vira nome + texto, se o nome for
## curto) ou [nome, texto].

signal frase(indice: int)
signal acabou

const SOM := "res://assets/sounds/episodios/prologo/typing.mp3"
## Segundos entre letras (o telefone usa 0,018).
const INTERVALO := 0.011
const COR_NOME := Color(0.92, 0.72, 0.42)

var _fundo: PanelContainer
var _nome: Label
var _texto: Label
var _prompt: Label
var _som: AudioStreamPlayer
var _digitando := false
var _confirmada := false
var _acumulado := 0.0
var _relogio := 0.0
var _letras_desde_som := 0
var aberto := false


func _ready() -> void:
	layer = 126
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar()


func _montar() -> void:
	_fundo = PanelContainer.new()
	_fundo.anchor_left = 0.12
	_fundo.anchor_right = 0.88
	_fundo.anchor_top = 0.75
	_fundo.anchor_bottom = 0.95
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0.0, 0.0, 0.0, 0.84)
	caixa.border_color = Color(0.45, 0.08, 0.06, 0.85)
	caixa.border_width_top = 2
	caixa.set_corner_radius_all(2)
	caixa.content_margin_left = 34
	caixa.content_margin_right = 34
	caixa.content_margin_top = 14
	caixa.content_margin_bottom = 12
	_fundo.add_theme_stylebox_override("panel", caixa)
	_fundo.modulate.a = 0.0
	add_child(_fundo)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 6)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo.add_child(coluna)

	_nome = Label.new()
	_nome.add_theme_font_size_override("font_size", 19)
	_nome.add_theme_color_override("font_color", COR_NOME)
	coluna.add_child(_nome)

	_texto = Label.new()
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texto.add_theme_font_size_override("font_size", 24)
	_texto.add_theme_color_override("font_color", Color(0.93, 0.92, 0.9))
	coluna.add_child(_texto)

	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt.add_theme_font_size_override("font_size", 15)
	_prompt.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	_prompt.modulate.a = 0.0
	coluna.add_child(_prompt)

	_som = AudioStreamPlayer.new()
	if ResourceLoader.exists(SOM):
		_som.stream = load(SOM)
	add_child(_som)


## A conversa inteira, frase por frase, esperando o jogador em cada uma.
func falar(falas: Array) -> void:
	abrir()
	for i in falas.size():
		frase.emit(i)
		mostrar(falas[i])
		while not _confirmada:
			await get_tree().process_frame
			if not is_inside_tree():
				return
	await fechar()
	acabou.emit()
	queue_free()


func abrir() -> void:
	aberto = true
	var tw := create_tween()
	tw.tween_property(_fundo, "modulate:a", 1.0, 0.25)


func fechar() -> void:
	aberto = false
	var tw := create_tween()
	tw.tween_property(_fundo, "modulate:a", 0.0, 0.25)
	await tw.finished


## Uma frase: digita e espera. `confirmada()` diz quando o jogador mandou seguir.
func mostrar(fala) -> void:
	var nome := ""
	var texto := ""
	if fala is Array:
		nome = String(fala[0])
		texto = String(fala[1])
	else:
		texto = String(fala)
		var dois := texto.find(": ")
		if dois > 0 and dois <= 16:
			nome = texto.substr(0, dois)
			texto = texto.substr(dois + 2)
	_nome.text = nome
	_nome.visible = nome != ""
	_texto.text = texto
	_texto.visible_characters = 0
	_digitando = true
	_confirmada = false
	_acumulado = 0.0
	_prompt.modulate.a = 0.0
	_prompt.text = "▶  " + tr("LEITURA_CONTINUAR_PAD" if GlobalEvents.usando_controle else "LEITURA_CONTINUAR_KEY")


func confirmada() -> bool:
	return _confirmada


func _process(delta: float) -> void:
	_relogio += delta
	if _digitando:
		_acumulado += delta
		var total := _texto.get_total_character_count()
		while _acumulado >= INTERVALO and _texto.visible_characters < total:
			_acumulado -= INTERVALO
			_texto.visible_characters += 1
			_letras_desde_som += 1
			var c := _texto.text.substr(_texto.visible_characters - 1, 1)
			# o clique a cada duas letras: na velocidade daqui, um por letra
			# vira zumbido
			if c != " " and _letras_desde_som >= 2 and _som.stream != null:
				_letras_desde_som = 0
				_som.pitch_scale = randf_range(1.55, 1.85)
				_som.volume_db = randf_range(-29.0, -24.0)
				_som.play()
		if _texto.visible_characters >= total:
			_digitando = false
	elif aberto and not _confirmada:
		# o prompt pisca devagar enquanto espera
		_prompt.modulate.a = 0.55 + 0.45 * sin(_relogio * 4.0)


func _input(event: InputEvent) -> void:
	if not aberto or _confirmada:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _digitando:
			_texto.visible_characters = -1
			_digitando = false
		else:
			_confirmada = true
			_prompt.modulate.a = 0.0
			GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
