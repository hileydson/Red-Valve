extends Control

## Tela "Trailers" do menu principal: os dois trailers lado a lado, com capa,
## nome, descrição e duração. A/Enter (ou clique) assiste, B/Esc volta.
##
## Os trailers são em inglês (como trailer de loja); os textos desta tela
## seguem o idioma do jogo pela tabela TEXTOS abaixo — fica aqui, e não nos
## CSV de localização, para os trailers não mexerem em nenhum arquivo do jogo.

signal fechou

const TRAILERS := [
	{"cena": "res://scenes/trailers/trailer_cinematico.tscn", "capa": "res://assets/images/trailers/capa_cinematico.png",
		"nome": "t1", "desc": "d1", "duracao": "1:14",
		# o primeiro cenário começa a carregar já no clique (menos espera no preto)
		"pre": "res://scenes/stages/stage_1/stage_1.tscn"},
	# O vídeo compilado do gameplay NÃO faz parte do jogo nem do git (fica fora
	# do projeto, em ~/Downloads): o cartão só aparece se ele for posto em
	# `video` dentro do projeto.
	{"cena": "res://scenes/trailers/trailer_gameplay_video.tscn", "capa": "res://assets/images/trailers/capa_gameplay.png",
		"nome": "t2", "desc": "d2", "duracao": "1:05", "video": "res://assets/videos/trailers/trailer_gameplay.ogv"},
]

const TEXTOS := {
	"en": {"botao": "Trailers", "titulo": "TRAILERS", "t1": "Announcement Trailer", "d1": "The story, the town, the other side.",
		"t2": "Gameplay Trailer", "d2": "Guns, cogblade, finishers and bosses.", "assistir": "PLAY", "voltar": "BACK"},
	"pt": {"botao": "Trailers", "titulo": "TRAILERS", "t1": "Trailer de Anúncio", "d1": "A história, a cidade, o outro lado.",
		"t2": "Trailer de Gameplay", "d2": "Armas, cogblade, finalizações e chefes.", "assistir": "ASSISTIR", "voltar": "VOLTAR"},
	"es": {"botao": "Tráilers", "titulo": "TRÁILERS", "t1": "Tráiler de anuncio", "d1": "La historia, el pueblo, el otro lado.",
		"t2": "Tráiler de jugabilidad", "d2": "Armas, cogblade, remates y jefes.", "assistir": "VER", "voltar": "VOLVER"},
	"zh_CN": {"botao": "预告片", "titulo": "预告片", "t1": "公布预告片", "d1": "故事、小镇，还有另一边。",
		"t2": "实机预告片", "d2": "枪械、齿轮刃、处决与首领。", "assistir": "播放", "voltar": "返回"},
	"ja": {"botao": "トレーラー", "titulo": "トレーラー", "t1": "アナウンストレーラー", "d1": "物語、町、そして向こう側。",
		"t2": "ゲームプレイトレーラー", "d2": "銃、コグブレード、フィニッシャー、ボス。", "assistir": "再生", "voltar": "戻る"},
	"it": {"botao": "Trailer", "titulo": "TRAILER", "t1": "Trailer di annuncio", "d1": "La storia, la città, l'altro lato.",
		"t2": "Trailer di gameplay", "d2": "Armi, cogblade, finisher e boss.", "assistir": "GUARDA", "voltar": "INDIETRO"},
}

const FONTE_TITULO := "res://assets/fonts/Oswald.ttf"
const FONTE_TEXTO := "res://assets/fonts/SpecialElite-Regular.ttf"
const SOM_MUDAR := "res://assets/sounds/menu_itens/mudar_selecao.mp3"
const SOM_ESCOLHER := "res://assets/sounds/menu_itens/selecionar_item.mp3"
const SOM_VOLTAR := "res://assets/sounds/menu_itens/selecionar_item_voltar.mp3"

const VERMELHO := Color(0.85, 0.06, 0.04)

var _cartoes: Array[Control] = []
## Os trailers que podem ser vistos (sem os de vídeo cujo arquivo não está).
var _lista: Array = []
var _foco: int = 0
var _travado: bool = false
var _fonte_titulo: FontVariation


static func texto(chave: String) -> String:
	var loc := TranslationServer.get_locale()
	var tabela: Dictionary = TEXTOS["en"]
	if TEXTOS.has(loc):
		tabela = TEXTOS[loc]
	elif TEXTOS.has(loc.substr(0, 2)):
		tabela = TEXTOS[loc.substr(0, 2)]
	elif loc.begins_with("zh"):
		tabela = TEXTOS["zh_CN"]
	return String(tabela.get(chave, TEXTOS["en"].get(chave, chave)))


func _ready() -> void:
	name = "MenuTrailers"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fonte_titulo = FontVariation.new()
	_fonte_titulo.base_font = load(FONTE_TITULO)
	_fonte_titulo.spacing_glyph = 14

	var fundo := ColorRect.new()
	fundo.color = Color(0.0, 0.0, 0.0, 0.92)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)

	var titulo := Label.new()
	titulo.text = texto("titulo")
	titulo.add_theme_font_override("font", _fonte_titulo)
	titulo.add_theme_font_size_override("font_size", 64)
	titulo.add_theme_color_override("font_color", Color(0.95, 0.93, 0.9))
	titulo.position = Vector2(150, 110)
	add_child(titulo)
	var traco := ColorRect.new()
	traco.color = VERMELHO
	traco.position = Vector2(154, 205)
	traco.size = Vector2(120, 5)
	add_child(traco)

	var largura := 720.0
	var espaco := 90.0
	_lista.clear()
	for t in TRAILERS:
		var video: String = String(t.get("video", ""))
		if video == "" or ResourceLoader.exists(video):
			_lista.append(t)
	var x0 := (1920.0 - largura * _lista.size() - espaco * (_lista.size() - 1)) * 0.5
	for i in _lista.size():
		var c := _cartao(_lista[i], largura)
		c.position = Vector2(x0 + i * (largura + espaco), 300)
		add_child(c)
		_cartoes.append(c)
		var indice := i
		c.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				_focar(indice)
				_assistir()
		)
		c.mouse_entered.connect(func(): _focar(indice))

	var dica := Label.new()
	dica.text = "A / ENTER   %s          B / ESC   %s" % [texto("assistir"), texto("voltar")]
	var f2 := FontVariation.new()
	f2.base_font = load(FONTE_TITULO)
	f2.spacing_glyph = 6
	dica.add_theme_font_override("font", f2)
	dica.add_theme_font_size_override("font_size", 22)
	dica.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.position = Vector2(0, 960)
	dica.size = Vector2(1920, 40)
	add_child(dica)

	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)
	_focar(0, false)


func _cartao(info: Dictionary, largura: float) -> Control:
	var altura := largura * 9.0 / 16.0
	var c := Control.new()
	c.size = Vector2(largura, altura + 150)
	c.pivot_offset = Vector2(largura * 0.5, altura * 0.5)
	c.mouse_filter = Control.MOUSE_FILTER_STOP

	var borda := ColorRect.new()
	borda.name = "Borda"
	borda.color = VERMELHO
	borda.position = Vector2(-6, -6)
	borda.size = Vector2(largura + 12, altura + 12)
	borda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(borda)

	var capa := TextureRect.new()
	capa.name = "Capa"
	capa.position = Vector2.ZERO
	capa.size = Vector2(largura, altura)
	capa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	capa.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(String(info["capa"])):
		capa.texture = load(String(info["capa"]))
	else:
		var g := GradientTexture2D.new()
		var gr := Gradient.new()
		gr.set_color(0, Color(0.25, 0.02, 0.02))
		gr.set_color(1, Color(0.02, 0.0, 0.0))
		g.gradient = gr
		g.fill_to = Vector2(1, 1)
		capa.texture = g
	c.add_child(capa)

	var play := _Tocar.new()
	play.name = "Tocar"
	play.position = Vector2(largura * 0.5 - 55, altura * 0.5 - 55)
	play.size = Vector2(110, 110)
	play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(play)

	var dur := Label.new()
	dur.text = String(info["duracao"])
	dur.add_theme_font_override("font", load(FONTE_TITULO))
	dur.add_theme_font_size_override("font_size", 22)
	dur.add_theme_color_override("font_color", Color(1, 1, 1, 0.9))
	dur.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	dur.add_theme_constant_override("shadow_outline_size", 8)
	dur.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dur.position = Vector2(largura - 120, altura - 44)
	dur.size = Vector2(104, 36)
	c.add_child(dur)

	var nome := Label.new()
	nome.name = "Nome"
	nome.text = texto(String(info["nome"])).to_upper()
	var fn := FontVariation.new()
	fn.base_font = load(FONTE_TITULO)
	fn.spacing_glyph = 6
	nome.add_theme_font_override("font", fn)
	nome.add_theme_font_size_override("font_size", 36)
	nome.add_theme_color_override("font_color", Color(0.95, 0.93, 0.9))
	nome.position = Vector2(0, altura + 26)
	nome.size = Vector2(largura, 50)
	c.add_child(nome)

	var desc := Label.new()
	desc.text = texto(String(info["desc"]))
	desc.add_theme_font_override("font", load(FONTE_TEXTO))
	desc.add_theme_font_size_override("font_size", 22)
	desc.add_theme_color_override("font_color", Color(0.7, 0.68, 0.66))
	desc.position = Vector2(0, altura + 82)
	desc.size = Vector2(largura, 40)
	c.add_child(desc)
	return c


func _focar(i: int, com_som: bool = true) -> void:
	if _travado:
		return
	i = clampi(i, 0, _cartoes.size() - 1)
	if com_som and i != _foco:
		GlobalUtils.play_ui_sound(SOM_MUDAR)
	_foco = i
	for k in _cartoes.size():
		var c := _cartoes[k]
		var ativo := k == _foco
		var tw := create_tween().set_parallel(true)
		tw.tween_property(c, "scale", Vector2.ONE * (1.04 if ativo else 0.96), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "modulate", Color(1, 1, 1, 1) if ativo else Color(0.55, 0.55, 0.55, 1), 0.2)
		(c.get_node("Borda") as CanvasItem).visible = ativo
		(c.get_node("Tocar") as CanvasItem).visible = ativo


func _input(event: InputEvent) -> void:
	if _travado or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_mover_esquerda"):
		_focar(_foco - 1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("ui_mover_direita"):
		_focar(_foco + 1)
	elif event.is_action_pressed("ui_accept"):
		_assistir()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		_fechar()
	else:
		return
	get_viewport().set_input_as_handled()


func _assistir() -> void:
	if _travado:
		return
	_travado = true
	GlobalUtils.play_ui_sound(SOM_ESCOLHER)
	var cena_trailer: String = _lista[_foco]["cena"]
	var pre: String = String(_lista[_foco].get("pre", ""))
	if pre != "" and ResourceLoader.load_threaded_get_status(pre) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		# sem sub-threads, como o diretor (com elas o jogo caía ao fechar)
		ResourceLoader.load_threaded_request(pre, "PackedScene", false)
	var cortina := ColorRect.new()
	cortina.color = Color(0, 0, 0, 0)
	cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cortina)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cortina, "color:a", 1.0, 0.6)
	# a música do menu sai junto
	var menu := get_tree().current_scene
	if menu:
		for som in menu.find_children("*", "AudioStreamPlayer", true, false):
			tw.tween_property(som, "volume_db", -60.0, 0.6)
	await get_tree().create_timer(0.65).timeout
	get_tree().change_scene_to_file(cena_trailer)


func _fechar() -> void:
	if _travado:
		return
	_travado = true
	GlobalUtils.play_ui_sound(SOM_VOLTAR)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	await tw.finished
	fechou.emit()
	queue_free()


## Triângulo de "play" no cartão em foco.
class _Tocar extends Control:
	func _draw() -> void:
		var r := size.x * 0.5
		var c := size * 0.5
		draw_circle(c, r, Color(0, 0, 0, 0.55))
		draw_arc(c, r - 2, 0, TAU, 64, Color(1, 1, 1, 0.85), 3.0, true)
		var pts := PackedVector2Array([c + Vector2(-r * 0.28, -r * 0.42), c + Vector2(r * 0.46, 0), c + Vector2(-r * 0.28, r * 0.42)])
		draw_colored_polygon(pts, Color(1, 1, 1, 0.95))
