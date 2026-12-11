extends Control

## Aba HISTÓRIA do menu do Maycow (2026-12-10): um LIVRO ABERTO em que a
## história do jogo vai sendo desenhada, uma ilustração por evento (a ordem do
## `Eventos.CATALOGO`). Só aparece o que já aconteceu; o resto do livro fica
## com as folhas em branco.
##
##   - Abrir a aba leva à página do último acontecimento, e as duas folhas
##     abertas se DESENHAM na frente do jogador (o traço corre pelas linhas,
##     o giz enche as formas — `shaders/ui/pagina_do_livro.gdshader`).
##   - Esquerda/direita viram a folha (a folha gira na lombada e cai do outro
##     lado) e as páginas novas se desenham de novo.
##
## As ilustrações saem de `tools/historia/gerar_livro.py` (`pagina_NN.png` +
## `pagina_NN_tracos.png`; `paginas.json` diz o evento de cada uma).
##
## Mesmo acordo das outras abas: monta sozinho e só recebe `ativar()` /
## `desativar()` do `in_game_menu.gd`.

const SHADER := preload("res://shaders/ui/pagina_do_livro.gdshader")
const PASTA := "res://assets/images/historia/"
const INDICE := "res://assets/images/historia/paginas.json"
const SOM_PAGINA := "res://assets/sounds/menu_itens/livro_pagina.ogg"
const SOM_LAPIS := "res://assets/sounds/menu_itens/livro_lapis.ogg"
const SOM_ABRIR := "res://assets/sounds/menu_itens/livro_abrir.ogg"
const SOM_NEGA := "res://assets/sounds/menu_itens/negacao.mp3"

## Tamanho de uma folha (proporção das ilustrações, 600x800).
const PROPORCAO := 0.75
const CAPA := Color(0.16, 0.07, 0.06)
const CAPA_BORDA := Color(0.55, 0.38, 0.16)
const TINTA := Color(0.05, 0.035, 0.03)
## Quanto leva pra desenhar uma folha, e o atraso da direita.
const DESENHO := 1.15
const ATRASO_DIREITA := 0.35
## Meia virada (a folha sobe até ficar de lado, depois desce do outro).
const MEIA_VIRADA := 0.2

var _ids: Array = []
var _cores: Array = []
var _tracos: Array = []
var _par := 0                 # o par de folhas aberto (folhas 2*_par e 2*_par+1)
var _ativo := false
var _virando := false

var _livro: Control
var _esq: ColorRect
var _dir: ColorRect
var _folha: ColorRect
var _num_esq: Label
var _num_dir: Label
var _capitulo: Label
var _setas: Label
var _som: AudioStreamPlayer
var _som_lapis: AudioStreamPlayer
var _desenhos: Array[Tween] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_PASS
	_carregar_indice()
	_montar()
	resized.connect(_medir)
	set_process_input(false)


func _carregar_indice() -> void:
	var f := FileAccess.open(INDICE, FileAccess.READ)
	if f == null:
		return
	var dados = JSON.parse_string(f.get_as_text())
	if dados is Array:
		_ids = dados
	# as texturas NÃO carregam aqui (o menu inteiro esperava as 88 imagens ao
	# abrir o inventário): `_textura` carrega cada folha na hora em que ela
	# aparece, e a aba pede as do par aberto em segundo plano.
	_cores.resize(_ids.size())
	_tracos.resize(_ids.size())
	# folha final par (o livro sempre abre em duas)
	if _ids.size() % 2 == 1:
		_ids.append("")
		_cores.append(null)
		_tracos.append(null)


## Carrega (uma vez) a cor e os traços da folha `i`; false se não houver.
func _textura(i: int) -> bool:
	if i < 0 or i >= _ids.size() or String(_ids[i]) == "":
		return false
	if _cores[i] == null:
		var c := PASTA + "pagina_%02d.png" % i
		if ResourceLoader.exists(c):
			_cores[i] = load(c)
	if _tracos[i] == null:
		var t := PASTA + "pagina_%02d_tracos.png" % i
		if ResourceLoader.exists(t):
			_tracos[i] = load(t)
	return _cores[i] != null and _tracos[i] != null


## Pede em segundo plano as folhas vizinhas do par aberto (virar não engasga).
func _pre_carregar_vizinhas() -> void:
	for i in [2 * _par - 2, 2 * _par - 1, 2 * _par + 2, 2 * _par + 3]:
		if i < 0 or i >= _ids.size() or String(_ids[i]) == "" or not _feita(i):
			continue
		for caminho in [PASTA + "pagina_%02d.png" % i, PASTA + "pagina_%02d_tracos.png" % i]:
			if ResourceLoader.exists(caminho):
				ResourceLoader.load_threaded_request(caminho)


func _montar() -> void:
	_livro = Control.new()
	_livro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_livro.draw.connect(_desenhar_capa)
	add_child(_livro)
	_esq = _nova_folha(true)
	_dir = _nova_folha(false)
	_folha = _nova_folha(false)
	_folha.visible = false
	_num_esq = _rotulo(18)
	_num_dir = _rotulo(18)
	_capitulo = _rotulo(26)
	_capitulo.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62))
	_capitulo.add_theme_constant_override("outline_size", 6)
	_capitulo.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.02))
	_setas = _rotulo(30)
	_setas.add_theme_color_override("font_color", Color(1.0, 1.0, 0.0))
	_som = AudioStreamPlayer.new()
	_som.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_som)
	_som_lapis = AudioStreamPlayer.new()
	_som_lapis.process_mode = Node.PROCESS_MODE_ALWAYS
	_som_lapis.volume_db = -8.0
	if ResourceLoader.exists(SOM_LAPIS):
		_som_lapis.stream = load(SOM_LAPIS)
	add_child(_som_lapis)


func _nova_folha(lombada_a_direita: bool) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("lombada_a_direita", 1.0 if lombada_a_direita else 0.0)
	r.material = m
	_livro.add_child(r)
	return r


func _rotulo(tamanho: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", Color(0.85, 0.75, 0.55))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_livro.add_child(l)
	return l


## O livro no meio da área, do maior tamanho que cabe.
func _medir() -> void:
	if not is_instance_valid(_livro):
		return
	var borda := 26.0
	var alto := size.y - 90.0
	var folha_h := alto - borda * 2.0
	var folha_w := folha_h * PROPORCAO
	if folha_w * 2.0 + borda * 2.0 > size.x:
		folha_w = (size.x - borda * 2.0) / 2.0
		folha_h = folha_w / PROPORCAO
	var w := folha_w * 2.0 + borda * 2.0
	var h := folha_h + borda * 2.0
	_livro.size = Vector2(w, h)
	_livro.position = Vector2((size.x - w) / 2.0, 34.0)
	for f in [_esq, _dir]:
		f.size = Vector2(folha_w, folha_h)
	_esq.position = Vector2(borda, borda)
	_dir.position = Vector2(borda + folha_w, borda)
	_num_esq.position = Vector2(borda, h + 4)
	_num_esq.size = Vector2(folha_w, 24)
	_num_dir.position = Vector2(borda + folha_w, h + 4)
	_num_dir.size = Vector2(folha_w, 24)
	_capitulo.position = Vector2(0, -38)
	_capitulo.size = Vector2(w, 32)
	_setas.position = Vector2(0, h + 26)
	_setas.size = Vector2(w, 36)
	_livro.queue_redraw()


func _desenhar_capa() -> void:
	var r := Rect2(Vector2.ZERO, _livro.size)
	# a sombra embaixo, a capa de couro, o pesponto e as folhas por baixo
	_livro.draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.45))
	_livro.draw_rect(r, CAPA)
	var dentro := r.grow(-8.0)
	_livro.draw_rect(dentro, CAPA_BORDA, false, 2.0)
	for k in 3:
		var folhas := Rect2(_esq.position + Vector2(-4 - k * 3, 2 + k * 2), Vector2(_esq.size.x * 2 + 8 + k * 6, _esq.size.y))
		_livro.draw_rect(folhas, Color(0.78, 0.72, 0.58).darkened(0.08 * k))
	# a lombada
	var meio := _esq.position.x + _esq.size.x
	_livro.draw_rect(Rect2(meio - 3, _esq.position.y - 6, 6, _esq.size.y + 12), CAPA.darkened(0.3))


# ------------------------------------------------------------------ estado
func _feita(i: int) -> bool:
	if i < 0 or i >= _ids.size():
		return false
	var id := String(_ids[i])
	return id != "" and Eventos.feito(id)


## A folha do último acontecimento (ou a primeira, com nada ainda).
func _folha_atual() -> int:
	var ultima := 0
	for i in _ids.size():
		if _feita(i):
			ultima = i
	return ultima


func _n_pares() -> int:
	return maxi(1, int(ceil(_ids.size() / 2.0)))


func ativar() -> void:
	_ativo = true
	set_process_input(true)
	_medir.call_deferred()
	_par = clampi(_folha_atual() / 2, 0, _n_pares() - 1)
	_vestir(_esq, 2 * _par, 0.0)
	_vestir(_dir, 2 * _par + 1, 0.0)
	_atualizar_rotulos()
	_tocar(SOM_ABRIR, -4.0)
	# o livro abre crescendo um pouco e as folhas se desenham
	_livro.pivot_offset = _livro.size / 2.0
	var t := create_tween().set_parallel(true)
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_livro.modulate.a = 0.0
	t.tween_property(_livro, "modulate:a", 1.0, 0.25)
	t.tween_property(_livro, "scale", Vector2.ONE, 0.35).from(Vector2(0.94, 0.94)) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_desenhar_par(0.2)


func desativar() -> void:
	_ativo = false
	set_process_input(false)
	for t in _desenhos:
		if t and t.is_valid():
			t.kill()
	_desenhos.clear()
	_som_lapis.stop()


## Põe na folha `r` a página `i` (ou papel em branco) com o desenho em `p`.
func _vestir(r: ColorRect, i: int, p: float) -> void:
	var m := r.material as ShaderMaterial
	var tem := _feita(i) and _textura(i)
	m.set_shader_parameter("vazia", not tem)
	if tem:
		m.set_shader_parameter("cores", _cores[i])
		m.set_shader_parameter("tracos", _tracos[i])
	m.set_shader_parameter("progresso", p)
	m.set_shader_parameter("sombra", 0.0)


func _desenhar_par(atraso: float) -> void:
	_pre_carregar_vizinhas()
	for t in _desenhos:
		if t and t.is_valid():
			t.kill()
	_desenhos.clear()
	var algum := false
	for lado in 2:
		var r := _esq if lado == 0 else _dir
		var m := r.material as ShaderMaterial
		if not _feita(2 * _par + lado):
			m.set_shader_parameter("progresso", 1.0)
			continue
		algum = true
		m.set_shader_parameter("progresso", 0.0)
		var t := create_tween()
		t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		t.tween_interval(atraso + ATRASO_DIREITA * lado)
		t.tween_method(func(v: float) -> void: m.set_shader_parameter("progresso", v), 0.0, 1.0, DESENHO) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_desenhos.append(t)
	if algum and _som_lapis.stream:
		var s := create_tween()
		s.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		s.tween_interval(atraso)
		s.tween_callback(func() -> void:
			_som_lapis.pitch_scale = randf_range(0.95, 1.08)
			_som_lapis.play())
		s.tween_interval(0.55)
		s.tween_callback(func() -> void:
			_som_lapis.pitch_scale = randf_range(1.0, 1.12)
			_som_lapis.play())
		_desenhos.append(s)


func _atualizar_rotulos() -> void:
	_num_esq.text = str(2 * _par + 1)
	_num_dir.text = str(2 * _par + 2) if 2 * _par + 1 < _ids.size() else ""
	var cap := -1
	for i in [2 * _par, 2 * _par + 1]:
		if _feita(i):
			cap = maxi(cap, _capitulo_da(String(_ids[i])))
	_capitulo.text = tr(Eventos.TITULOS_CAPITULO.get(cap, "")) if cap >= 0 else ""
	var esq := "◀  " if _par > 0 else "    "
	var dir := "  ▶" if _par < _n_pares() - 1 else "    "
	_setas.text = esq + "%d / %d" % [_par + 1, _n_pares()] + dir


func _capitulo_da(id: String) -> int:
	for e in Eventos.CATALOGO:
		if String(e["id"]) == id:
			return int(e["cap"])
	return -1


# ------------------------------------------------------------------ virar
func _input(event: InputEvent) -> void:
	if not _ativo or event is InputEventJoypadMotion:
		return
	var passo := 0
	if event.is_action_pressed("ui_right"):
		passo = 1
	elif event.is_action_pressed("ui_left"):
		passo = -1
	if passo == 0:
		return
	get_viewport().set_input_as_handled()
	if _virando:
		return
	var novo := _par + passo
	if novo < 0 or novo >= _n_pares():
		GlobalUtils.play_ui_sound(SOM_NEGA)
		return
	_virar(passo)


## A folha gira na lombada: a da frente sobe encolhendo até ficar de lado e,
## já com o verso (a página nova), desce do outro lado. As de baixo trocam
## no caminho e as páginas novas se desenham.
func _virar(passo: int) -> void:
	_virando = true
	for t in _desenhos:
		if t and t.is_valid():
			t.kill()
	_desenhos.clear()
	_tocar(SOM_PAGINA, -2.0)
	var antigo := _par
	_par += passo
	var vai := _dir if passo > 0 else _esq        # a folha que levanta
	var vem := _esq if passo > 0 else _dir        # onde ela cai
	# a folha solta: começa igual à que levanta (o que já estava desenhado)
	_folha.size = vai.size
	_folha.position = vai.position
	_folha.pivot_offset = Vector2(0.0 if passo > 0 else vai.size.x, 0.0)
	(_folha.material as ShaderMaterial).set_shader_parameter("lombada_a_direita", 0.0 if passo > 0 else 1.0)
	_vestir(_folha, 2 * antigo + (1 if passo > 0 else 0), 1.0)
	_folha.scale = Vector2.ONE
	_folha.visible = true
	_folha.move_to_front()
	# embaixo dela já está a página nova do mesmo lado (em branco, vai se desenhar)
	_vestir(vai, 2 * _par + (1 if passo > 0 else 0), 0.0)
	var m := _folha.material as ShaderMaterial
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_method(func(k: float) -> void:
		_folha.scale.x = 1.0 - k
		m.set_shader_parameter("sombra", k * 0.55), 0.0, 1.0, MEIA_VIRADA) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		# o verso: a página nova do outro lado, crescendo da lombada
		_folha.position = vem.position
		_folha.pivot_offset = Vector2(vem.size.x if passo > 0 else 0.0, 0.0)
		m.set_shader_parameter("lombada_a_direita", 1.0 if passo > 0 else 0.0)
		_vestir(_folha, 2 * _par + (0 if passo > 0 else 1), 0.0)
		m.set_shader_parameter("sombra", 0.55))
	t.tween_method(func(k: float) -> void:
		_folha.scale.x = k
		m.set_shader_parameter("sombra", (1.0 - k) * 0.55), 0.0, 1.0, MEIA_VIRADA) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		_vestir(vem, 2 * _par + (0 if passo > 0 else 1), 0.0)
		_folha.visible = false
		_atualizar_rotulos()
		_virando = false
		_desenhar_par(0.0))


func _tocar(caminho: String, volume: float) -> void:
	if not ResourceLoader.exists(caminho):
		return
	_som.stream = load(caminho)
	_som.volume_db = volume
	_som.pitch_scale = randf_range(0.95, 1.06)
	_som.play()
