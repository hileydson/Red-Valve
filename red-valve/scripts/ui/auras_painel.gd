extends Control

## Aba AURAS do menu do Maycow (2026-12-10, `auras_das_armas.gd`).
##
## À esquerda, a aura escolhida: o AMULETO aceso na cor dela, com o elemento
## vivo em volta (línguas de fogo subindo, neve girando, raios estalando), o
## nome e o que ela faz. Embaixo, as três auras (as que ainda não foram pegas
## aparecem apagadas, com "?"). À direita, as ARMAS que ele tem, cada uma com
## a aura que está nela.
##
##   esquerda/direita  escolhe a aura          cima/baixo  escolhe a arma
##   confirmar         põe a aura na arma (de novo na mesma: tira)
##
## Pôr a aura dispara um cordão de faíscas da aura até a arma e a linha da
## arma acende na cor dela.
##
## Mesmo acordo das outras abas: monta sozinho e só recebe `ativar()` /
## `desativar()` do `in_game_menu.gd`.

const AurasDasArmas := preload("res://scripts/systems/auras_das_armas.gd")
const AuraDoAmuleto := preload("res://scripts/systems/aura_do_amuleto.gd")
const SOM_TROCA := "res://assets/sounds/menu_itens/mudar_selecao.mp3"
const SOM_POR := "res://assets/sounds/menu_itens/selecionar_item.mp3"
const SOM_TIRAR := "res://assets/sounds/menu_itens/selecionar_item_voltar.mp3"
const SOM_NEGA := "res://assets/sounds/menu_itens/negacao.mp3"

var _aura := 0                  # índice em AurasDasArmas.ORDEM
var _arma := 0                  # índice em _armas
var _armas: Array = []
var _ativo := false
var _t := 0.0
var _abertura := 0.0
var _choque := 1.0
var _cor := Color(0.6, 0.6, 0.6)
var _cor_alvo := Color(0.6, 0.6, 0.6)
var _icone: Texture2D
var _faiscas: Array = []        # [pos, vel, vida, cor]
var _cordao: Array = []         # [de, ate, t, cor]
var _brilho_arma := {}          # arma -> 0..1

var _fundo: Control
var _nome: Label
var _desc: Label
var _setas: Label
var _titulo_armas: Label
var _lista: VBoxContainer
var _linhas: Array = []
var _dica: Label
var _vazio: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_PASS
	if ResourceLoader.exists(AuraDoAmuleto.ICONE_AMULETO):
		_icone = load(AuraDoAmuleto.ICONE_AMULETO)
	_montar()
	set_process_input(false)
	set_process(false)


func _montar() -> void:
	_fundo = Control.new()
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo.draw.connect(_desenhar)
	add_child(_fundo)

	var esquerda := VBoxContainer.new()
	esquerda.anchor_left = 0.0
	esquerda.anchor_right = 0.5
	esquerda.anchor_top = 0.76
	esquerda.anchor_bottom = 1.0
	esquerda.alignment = BoxContainer.ALIGNMENT_BEGIN
	esquerda.add_theme_constant_override("separation", 10)
	add_child(esquerda)
	_nome = _rotulo(esquerda, 40, Color.WHITE)
	_nome.add_theme_constant_override("outline_size", 8)
	_nome.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.0))
	_desc = _rotulo(esquerda, 22, Color(0.92, 0.92, 0.92))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_setas = _rotulo(esquerda, 26, Color(1.0, 1.0, 0.0))

	var direita := VBoxContainer.new()
	direita.anchor_left = 0.56
	direita.anchor_right = 1.0
	direita.anchor_top = 0.08
	direita.anchor_bottom = 1.0
	direita.add_theme_constant_override("separation", 14)
	add_child(direita)
	_titulo_armas = _rotulo(direita, 26, Color(0.85, 0.8, 0.7))
	_titulo_armas.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 10)
	direita.add_child(_lista)
	_dica = _rotulo(direita, 18, Color(0.7, 0.7, 0.7))
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_vazio = Label.new()
	_vazio.anchor_left = 0.0
	_vazio.anchor_right = 0.5
	_vazio.anchor_top = 0.76
	_vazio.anchor_bottom = 0.92
	_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vazio.add_theme_font_size_override("font_size", 26)
	_vazio.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	_vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_vazio)


func _rotulo(pai: Control, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pai.add_child(l)
	return l


# ------------------------------------------------------------------ estado
func _id() -> String:
	return String(AurasDasArmas.ORDEM[_aura])


func _tem() -> bool:
	return AurasDasArmas.obtida(_id())


func ativar() -> void:
	_ativo = true
	set_process_input(true)
	set_process(true)
	_armas = AurasDasArmas.armas()
	_arma = clampi(_arma, 0, maxi(_armas.size() - 1, 0))
	# abre na primeira aura que ele tem
	if not _tem():
		for i in AurasDasArmas.ORDEM.size():
			if AurasDasArmas.obtida(String(AurasDasArmas.ORDEM[i])):
				_aura = i
				break
	_montar_lista()
	_mostrar()
	_cor = _cor_alvo
	_abertura = 0.0
	_choque = 0.0
	var t := create_tween().set_parallel(true)
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(self, "_abertura", 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_choque", 1.0, 0.8).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func desativar() -> void:
	_ativo = false
	set_process_input(false)
	set_process(false)


func _mostrar() -> void:
	var nenhuma := AurasDasArmas.obtidas().is_empty()
	_vazio.visible = nenhuma
	_vazio.text = tr("AURAS_VAZIO")
	_nome.visible = not nenhuma
	_desc.visible = not nenhuma
	# sem aura nenhuma o "1 / N" amarelo ficava por baixo da mensagem
	_setas.visible = not nenhuma
	if _tem():
		var a: Dictionary = AurasDasArmas.AURAS[_id()]
		_cor_alvo = a["cor"]
		_nome.text = tr(String(a["nome"]))
		_nome.add_theme_color_override("font_color", (a["cor"] as Color).lightened(0.35))
		_desc.text = tr(String(a["desc"]))
	else:
		_cor_alvo = Color(0.35, 0.35, 0.38)
		_nome.text = "?"
		_nome.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
		_desc.text = tr("AURAS_AINDA_NAO")
	_setas.text = "◀   %d / %d   ▶" % [_aura + 1, AurasDasArmas.ORDEM.size()]
	_titulo_armas.text = tr("AURAS_ARMAS")
	# a legenda dos botões saiu da aba (2026-12-10, pedido do usuário)
	_dica.visible = false
	_atualizar_lista()


func _montar_lista() -> void:
	for l in _linhas:
		(l["no"] as Node).queue_free()
	_linhas.clear()
	if _armas.is_empty():
		var l := Label.new()
		l.text = tr("AURAS_SEM_ARMAS")
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		_lista.add_child(l)
		_linhas.append({"no": l})
		return
	for arma in _armas:
		var painel := PanelContainer.new()
		painel.custom_minimum_size = Vector2(0, 74)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		painel.add_child(h)
		var icone := TextureRect.new()
		icone.custom_minimum_size = Vector2(110, 64)
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var info: Dictionary = SaveManager.item_db.get(arma, {})
		var caminho := String(info.get("icon_path", ""))
		if caminho != "" and ResourceLoader.exists(caminho):
			icone.texture = load(caminho)
		h.add_child(icone)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(v)
		var nome := Label.new()
		nome.text = tr(String(AurasDasArmas.NOME_DA_ARMA.get(arma, arma)))
		nome.add_theme_font_size_override("font_size", 24)
		v.add_child(nome)
		var chip := Label.new()
		chip.add_theme_font_size_override("font_size", 18)
		v.add_child(chip)
		_lista.add_child(painel)
		_linhas.append({"no": painel, "arma": arma, "chip": chip, "nome": nome})
		_brilho_arma[arma] = 0.0


func _atualizar_lista() -> void:
	for i in _linhas.size():
		var l: Dictionary = _linhas[i]
		if not l.has("arma"):
			continue
		var arma := String(l["arma"])
		var aura := AurasDasArmas.aura_da_arma(arma)
		var chip := l["chip"] as Label
		if aura != "":
			chip.text = "◆ " + tr(String(AurasDasArmas.AURAS[aura]["nome"]))
			chip.add_theme_color_override("font_color", AurasDasArmas.cor(aura).lightened(0.3))
		else:
			chip.text = tr("AURAS_SEM_AURA")
			chip.add_theme_color_override("font_color", Color(0.55, 0.55, 0.55))
		var sel := i == _arma
		var estilo := StyleBoxFlat.new()
		var c := AurasDasArmas.cor(aura) if aura != "" else Color(0.5, 0.5, 0.5)
		estilo.bg_color = Color(c, 0.12 + 0.22 * float(_brilho_arma.get(arma, 0.0))) if aura != "" \
			else Color(0.1, 0.1, 0.12, 0.6)
		estilo.border_color = Color(1, 1, 0) if sel else Color(c, 0.6)
		estilo.set_border_width_all(3 if sel else 1)
		estilo.set_corner_radius_all(6)
		estilo.content_margin_left = 12
		estilo.content_margin_right = 12
		(l["no"] as PanelContainer).add_theme_stylebox_override("panel", estilo)
		(l["nome"] as Label).add_theme_color_override("font_color", Color(1, 1, 0) if sel else Color.WHITE)


# ------------------------------------------------------------------ entrada
func _input(event: InputEvent) -> void:
	if not _ativo or event is InputEventJoypadMotion:
		return
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		var passo := 1 if event.is_action_pressed("ui_right") else -1
		var novo := clampi(_aura + passo, 0, AurasDasArmas.ORDEM.size() - 1)
		if novo == _aura:
			GlobalUtils.play_ui_sound(SOM_NEGA)
			return
		_aura = novo
		GlobalUtils.play_ui_sound(SOM_TROCA)
		_choque = 0.0
		var t := create_tween()
		t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		t.tween_property(self, "_choque", 1.0, 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_mostrar()
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
		get_viewport().set_input_as_handled()
		if _armas.is_empty():
			return
		var passo := 1 if event.is_action_pressed("ui_down") else -1
		var novo := clampi(_arma + passo, 0, _armas.size() - 1)
		if novo == _arma:
			GlobalUtils.play_ui_sound(SOM_NEGA)
			return
		_arma = novo
		GlobalUtils.play_ui_sound(SOM_TROCA)
		_atualizar_lista()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _armas.is_empty() or not _tem():
			GlobalUtils.play_ui_sound(SOM_NEGA)
			return
		var arma := String(_armas[_arma])
		if AurasDasArmas.aura_da_arma(arma) == _id():
			AurasDasArmas.associar(arma, "")
			GlobalUtils.play_ui_sound(SOM_TIRAR)
		else:
			AurasDasArmas.associar(arma, _id())
			GlobalUtils.play_ui_sound(SOM_POR)
			_lancar_cordao(arma)
		SaveManager.gravar_ajuste()
		_atualizar_lista()


func _lancar_cordao(arma: String) -> void:
	var linha: Control = null
	for l in _linhas:
		if String(l.get("arma", "")) == arma:
			linha = l["no"]
	if linha == null:
		return
	var de := _centro()
	var ate := linha.global_position - global_position + Vector2(55, linha.size.y * 0.5)
	for k in 26:
		_cordao.append([de, ate, -k * 0.018, _cor_alvo])
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_interval(0.45)
	t.tween_method(func(v: float) -> void:
		_brilho_arma[arma] = v
		_atualizar_lista(), 1.0, 0.0, 0.9)


# ------------------------------------------------------------------ desenho
func _centro() -> Vector2:
	return Vector2(size.x * 0.25, size.y * 0.32)


func _process(delta: float) -> void:
	_t += delta
	_cor = _cor.lerp(_cor_alvo, clampf(delta * 6.0, 0.0, 1.0))
	var c := _centro()
	var raio := minf(size.x * 0.18, size.y * 0.24)
	if _tem():
		# o elemento vivo em volta do amuleto
		var id := _id()
		var n := 2 if id == "fogo" else 1
		for k in n:
			var a := randf() * TAU
			var p := c + Vector2(cos(a), sin(a)) * raio * randf_range(0.55, 0.9)
			var vel := Vector2.ZERO
			match id:
				"fogo":
					vel = Vector2(randf_range(-12, 12), randf_range(-90, -50))
				"gelo":
					vel = Vector2(-sin(a), cos(a)) * 40.0 + Vector2(0, 14)
				_:
					vel = Vector2(cos(a), sin(a)) * 30.0
			_faiscas.append([p, vel, 1.0, _cor])
	for f in _faiscas:
		f[0] += f[1] * delta
		f[2] -= delta * (1.1 if _id() == "fogo" else 0.7)
	_faiscas = _faiscas.filter(func(f): return f[2] > 0.0)
	for k in _cordao:
		k[2] += delta * 1.6
	_cordao = _cordao.filter(func(k): return k[2] < 1.0)
	_fundo.queue_redraw()


func _desenhar() -> void:
	var c := _centro()
	var raio := minf(size.x * 0.18, size.y * 0.24) * (0.4 + 0.6 * _abertura)
	var tem := _tem()
	var id := _id()
	# halo em camadas
	for k in 5:
		var r := raio * (1.25 - k * 0.15)
		_fundo.draw_circle(c, r, Color(_cor, (0.05 + k * 0.03) * _abertura))
	# anel de runas girando
	var giro := _t * 0.6
	for k in 18:
		var a := giro + k * TAU / 18.0
		var p := c + Vector2(cos(a), sin(a)) * raio * 1.05
		_fundo.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(_cor.lightened(0.3), 0.55 * _abertura))
	_fundo.draw_arc(c, raio * 1.05, 0, TAU, 64, Color(_cor, 0.35 * _abertura), 2.0)
	_fundo.draw_arc(c, raio * 0.92, -giro, -giro + TAU * 0.7, 48, Color(_cor.lightened(0.2), 0.4 * _abertura), 3.0)
	# o choque da troca
	if _choque < 1.0:
		_fundo.draw_arc(c, raio * (0.6 + _choque * 0.9), 0, TAU, 64, Color(_cor.lightened(0.4), 1.0 - _choque), 6.0)
	# o elemento
	if tem:
		match id:
			"fogo":
				for k in 9:
					var a := -PI / 2 + (k - 4) * 0.32
					var h := raio * (0.55 + 0.25 * sin(_t * 7.0 + k * 1.7))
					var base := c + Vector2(cos(a), sin(a)) * raio * 0.48
					var ponta := c + Vector2(cos(a), sin(a)) * (raio * 0.48 + h)
					var lado := Vector2(-sin(a), cos(a)) * raio * 0.09
					_fundo.draw_colored_polygon(PackedVector2Array([base - lado, ponta, base + lado]),
						Color(_cor.lightened(0.2 * (k % 2)), 0.55 * _abertura))
			"luz":
				for k in 3:
					if fmod(_t * 7.0 + k * 0.37, 1.0) > 0.5:
						continue
					var a := randf() * TAU
					var p := c + Vector2(cos(a), sin(a)) * raio * 0.4
					var pts := PackedVector2Array([p])
					for s in 5:
						p += Vector2(cos(a), sin(a)) * raio * 0.16 + Vector2(randf_range(-14, 14), randf_range(-14, 14))
						pts.append(p)
					_fundo.draw_polyline(pts, Color(1, 1, 0.85, 0.9), 2.5)
			"gelo":
				for k in 6:
					var a := _t * 0.3 + k * TAU / 6.0
					var p := c + Vector2(cos(a), sin(a)) * raio * 0.78
					for j in 3:
						var b := j * PI / 3.0 + _t
						var d := Vector2(cos(b), sin(b)) * 9.0
						_fundo.draw_line(p - d, p + d, Color(0.9, 0.97, 1.0, 0.8), 2.0)
	# o amuleto
	if _icone:
		var lado := raio * 1.0
		var mod := Color.WHITE if tem else Color(0.25, 0.25, 0.28)
		_fundo.draw_texture_rect(_icone, Rect2(c - Vector2(lado, lado) * 0.5, Vector2(lado, lado)), false, mod)
	if not tem:
		var fonte := get_theme_default_font()
		_fundo.draw_string(fonte, c + Vector2(-14, 18), "?", HORIZONTAL_ALIGNMENT_CENTER, -1, 52, Color(0.8, 0.8, 0.8))
	# faíscas
	for f in _faiscas:
		var cor_f: Color = f[3]
		_fundo.draw_circle(f[0], 2.5 + 2.0 * f[2], Color(cor_f.lightened(0.3), f[2] * 0.9))
	# as três auras embaixo
	for i in AurasDasArmas.ORDEM.size():
		var a_id := String(AurasDasArmas.ORDEM[i])
		var p := c + Vector2((i - 1) * 74.0, raio + 46.0)
		var cor_a := AurasDasArmas.cor(a_id) if AurasDasArmas.obtida(a_id) else Color(0.3, 0.3, 0.32)
		_fundo.draw_circle(p, 22, Color(cor_a, 0.35))
		_fundo.draw_arc(p, 24, 0, TAU, 32, Color(1, 1, 0) if i == _aura else Color(cor_a, 0.8), 3.0 if i == _aura else 1.5)
		if _icone:
			_fundo.draw_texture_rect(_icone, Rect2(p - Vector2(16, 16), Vector2(32, 32)), false,
				Color.WHITE if AurasDasArmas.obtida(a_id) else Color(0.25, 0.25, 0.28))
	# o cordão de faíscas até a arma
	for k in _cordao:
		var t: float = k[2]
		if t < 0.0:
			continue
		var de: Vector2 = k[0]
		var ate: Vector2 = k[1]
		var meio := de.lerp(ate, 0.5) + Vector2(0, -120)
		var p := de.lerp(meio, t).lerp(meio.lerp(ate, t), t)
		_fundo.draw_circle(p, 5.0 * (1.0 - t * 0.5), Color((k[3] as Color).lightened(0.4), 1.0 - t * 0.6))
