extends Control

## Aba PODERES do menu do Maycow (2026-12-05): os poderes da cogblade que ele
## já tem, um por vez. Cada um aparece como no círculo dos poderes: o AMULETO
## girando, vestido da aura da cor do poder (a chama que o liberou —
## `AuraDoAmuleto.COR_DO_PODER`), com o nome, o custo e o que ele faz.
## Esquerda/direita passam de um pro outro.
##
## Mesmo acordo das abas do mapa e dos arquivos: monta sozinho e só recebe
## `ativar()`/`desativar()` do `in_game_menu.gd`.

const AuraDoAmuleto := preload("res://scripts/systems/aura_do_amuleto.gd")
const Habilidades := preload("res://scripts/systems/habilidades.gd")
## (2026-12-09) A AURA RUBRA (o artefato secreto do santuário da capela,
## `aura_rubra.gd`) entra como o quinto: não é poder da cogblade, é a aura do
## amuleto que libera o último nível de todas as habilidades.
const AURA_RUBRA := "aura_rubra"
const COR_AURA_RUBRA := Color(0.86, 0.02, 0.16)
const GIRO := 0.8
## [id do poder, chave da descrição, de onde sai o custo]
const DESCRICOES := {
	"thrown": ["COGBLADE_DESC_THROWN", "COGBLADE_CUSTO_MAGIA"],
	"slain": ["COGBLADE_DESC_SLAIN", "COGBLADE_CUSTO_MEDIDOR"],
	"cut": ["COGBLADE_DESC_CUT", "COGBLADE_CUSTO_MEDIDOR"],
	"fire_cross": ["COGBLADE_DESC_FIRE_CROSS", "COGBLADE_CUSTO_MEDIDOR"],
	AURA_RUBRA: ["PODER_AURA_RUBRA_DESC", "PODER_AURA_RUBRA_TIPO"],
}

var _pivo: Node3D
var _modelo: Node3D
var _nome: Label
var _custo: Label
var _desc: Label
var _contador: Label
var _setas: Label
var _vazio: Label
var _visor: SubViewportContainer
var _ids: Array = []
var _indice := 0
var _ativo := false

## O ESTILO (2026-12-05: "extremamente estático"): atrás do amuleto um halo e
## um anel de runas girando na cor do poder, faíscas orbitando; entrar na aba
## abre tudo; trocar de poder faz o amuleto rodopiar, um anel de choque da cor
## nova abre e o texto desliza do lado de onde se veio.
const SOM_TROCA := "res://assets/sounds/menu_itens/mudar_selecao.mp3"
var _fundo: Control
var _texto: VBoxContainer
var _cor := Color(0.62, 0.28, 1.0)
var _cor_alvo := Color(0.62, 0.28, 1.0)
var _t := 0.0
var _giro_extra := 0.0
var _choque := 1.0        # 0..1: o anel de choque abrindo (1 = parado)
var _abertura := 0.0      # 0..1: entrada da aba
var _escala := 1.0        # a escala do amuleto deste poder (no pivô)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_PASS
	_montar()
	set_process_input(false)
	set_process(false)


func _montar() -> void:
	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 40)
	add_child(hbox)

	# --- atrás do amuleto: halo, runas e faíscas (desenhados)
	_fundo = Control.new()
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo.draw.connect(_desenhar_fundo)
	add_child(_fundo)
	move_child(_fundo, 0)

	# --- o amuleto girando
	_visor = SubViewportContainer.new()
	_visor.stretch = true
	_visor.custom_minimum_size = Vector2(620, 0)
	_visor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_visor)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.process_mode = Node.PROCESS_MODE_ALWAYS
	_visor.add_child(vp)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.02, 0.85)
	cam.fov = 40.0
	vp.add_child(cam)
	for par in [[Vector3(-0.5, 0.6, 0.0), 1.6], [Vector3(-0.5, -2.6, 0.0), 0.7]]:
		var luz := DirectionalLight3D.new()
		luz.rotation = par[0]
		luz.light_energy = float(par[1])
		vp.add_child(luz)
	_pivo = Node3D.new()
	vp.add_child(_pivo)

	# --- o texto
	# (a caixa do texto mora num Control comum: o deslize mexe na posição
	# dela, e dentro do HBox o container brigaria com o tween)
	var suporte := Control.new()
	suporte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	suporte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(suporte)
	var direita := VBoxContainer.new()
	_texto = direita
	direita.set_anchors_preset(Control.PRESET_FULL_RECT)
	direita.alignment = BoxContainer.ALIGNMENT_CENTER
	direita.add_theme_constant_override("separation", 18)
	suporte.add_child(direita)
	_contador = _rotulo(direita, 20, Color(0.7, 0.7, 0.7))
	_nome = _rotulo(direita, 44, Color.WHITE)
	_nome.add_theme_constant_override("outline_size", 8)
	_nome.add_theme_color_override("font_outline_color", Color(0.05, 0.0, 0.1))
	_custo = _rotulo(direita, 20, Color(0.85, 0.82, 0.9))
	_desc = _rotulo(direita, 26, Color(0.92, 0.92, 0.92))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.custom_minimum_size = Vector2(520, 0)
	_setas = _rotulo(direita, 30, Color(1.0, 1.0, 0.0))

	_vazio = Label.new()
	_vazio.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vazio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_vazio.add_theme_font_size_override("font_size", 30)
	_vazio.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	add_child(_vazio)


func _rotulo(pai: Control, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	pai.add_child(l)
	return l


func ativar() -> void:
	_ativo = true
	_ids.clear()
	for p in Eventos.PODERES_COGBLADE:
		if SaveManager.poderes_cogblade.has(String(p["id"])):
			_ids.append(String(p["id"]))
	if Habilidades.ultimos_liberados():
		_ids.append(AURA_RUBRA)
	_indice = clampi(_indice, 0, maxi(_ids.size() - 1, 0))
	set_process_input(true)
	set_process(true)
	_mostrar()
	_cor = _cor_alvo
	# a entrada: o halo abre, o amuleto cresce girando, o texto vem da direita
	_abertura = 0.0
	_choque = 0.0
	var t := create_tween().set_parallel(true)
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(self, "_abertura", 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_choque", 1.0, 0.8).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_giro_extra", _giro_extra + TAU, 0.8).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if is_instance_valid(_pivo):
		var base := _pivo.scale
		t.tween_property(_pivo, "scale", base, 0.6).from(base * 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# (sem som próprio: fica só o da troca de aba do menu, como nas outras)
	_entrar_texto(1)


func desativar() -> void:
	_ativo = false
	set_process_input(false)
	set_process(false)


func _mostrar() -> void:
	var tem := not _ids.is_empty()
	_vazio.visible = not tem
	_vazio.text = tr("COGBLADE_SEM_PODERES")
	_visor.visible = tem
	for l in [_nome, _custo, _desc, _setas]:
		(l as Label).visible = tem
	# sem o marcador "1 / N" em cima de cada poder (2026-12-10, pedido do usuário)
	_contador.visible = false
	if is_instance_valid(_modelo):
		_modelo.queue_free()
		_modelo = null
	if not tem:
		return
	var id := String(_ids[_indice])
	var cor: Color = COR_AURA_RUBRA if id == AURA_RUBRA \
		else AuraDoAmuleto.COR_DO_PODER.get(id, AuraDoAmuleto.ROXO)
	_cor_alvo = cor
	var rotulo := "PODER_AURA_RUBRA" if id == AURA_RUBRA else ""
	for p in Eventos.PODERES_COGBLADE:
		if String(p["id"]) == id:
			rotulo = String(p["rotulo"])
	_nome.text = tr(rotulo)
	_nome.add_theme_color_override("font_color", cor.lerp(Color.WHITE, 0.25))
	var d: Array = DESCRICOES.get(id, ["", ""])
	_desc.text = tr(String(d[0]))
	_custo.text = tr(String(d[1]))
	_contador.text = "%d / %d" % [_indice + 1, _ids.size()]
	_setas.text = ("◀  " if _indice > 0 else "    ") + ("  ▶" if _indice < _ids.size() - 1 else "")
	# o amuleto vestido da aura deste poder
	var pack := load(AuraDoAmuleto.modelo_atual()) as PackedScene
	if pack == null:
		return
	_modelo = pack.instantiate() as Node3D
	_pivo.add_child(_modelo)
	var caixa := _aabb(_modelo)
	_modelo.position = -caixa.get_center()
	var maior := maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z))
	_escala = 0.42 / maior if maior > 0.0 else 1.0
	_pivo.scale = Vector3.ONE * _escala
	_pivo.rotation = Vector3(0.25, _pivo.rotation.y, 0.0)
	AuraDoAmuleto.vestir(_modelo, true, true, cor, cor.lerp(Color.WHITE, 0.45))


func _aabb(no: Node3D) -> AABB:
	var caixa := AABB()
	var tem := false
	if no is VisualInstance3D:
		caixa = (no as VisualInstance3D).get_aabb()
		tem = true
	for filho in no.get_children():
		if not (filho is Node3D):
			continue
		var c := _aabb(filho)
		if not c.has_volume():
			continue
		var t := AABB(filho.transform * c.position, filho.transform.basis.get_scale() * c.size)
		caixa = caixa.merge(t) if tem else t
		tem = true
	return caixa


func _process(delta: float) -> void:
	_t += delta
	_cor = _cor.lerp(_cor_alvo, clampf(delta * 6.0, 0.0, 1.0))
	if is_instance_valid(_pivo):
		_pivo.rotation.y = _t * GIRO + _giro_extra
		_pivo.position.y = sin(_t * 1.6) * 0.015
	if is_instance_valid(_nome):
		_nome.add_theme_color_override("font_color", _cor.lerp(Color.WHITE, 0.25 + 0.1 * sin(_t * 4.0)))
	_fundo.queue_redraw()


## O centro do amuleto na tela (o meio do visor).
func _centro() -> Vector2:
	return _visor.position + _visor.size * 0.5 if is_instance_valid(_visor) else size * 0.25


func _desenhar_fundo() -> void:
	if _ids.is_empty():
		return
	var c := _centro()
	var a := _abertura
	var r := minf(_visor.size.x, _visor.size.y) * 0.42 * (0.6 + 0.4 * a)
	var pulso := 0.85 + 0.15 * sin(_t * 2.4)
	# o halo: discos concêntricos cada vez mais fracos
	for i in 8:
		var k := 1.0 - i / 8.0
		_fundo.draw_circle(c, r * (0.35 + 0.95 * (1.0 - k)) * pulso,
			Color(_cor.r, _cor.g, _cor.b, 0.05 * k * a))
	# dois anéis de runas girando em sentidos contrários
	for anel in 2:
		var raio := r * (0.95 + 0.22 * anel)
		var sentido := 1.0 if anel == 0 else -1.0
		var n := 18 + anel * 6
		for i in n:
			var ang := TAU * i / n + _t * 0.6 * sentido
			var comp := 0.12 if i % 3 == 0 else 0.05
			_fundo.draw_arc(c, raio, ang, ang + comp, 6, Color(_cor.r, _cor.g, _cor.b, (0.55 - 0.2 * anel) * a),
				3.0 - anel, true)
	# faíscas orbitando
	for i in 14:
		var fase := i * 2.399
		var ang2 := _t * (0.7 + 0.05 * (i % 5)) + fase
		var rr := r * (0.7 + 0.45 * fposmod(fase * 0.37, 1.0)) + sin(_t * 3.0 + fase) * 6.0
		var p := c + Vector2(cos(ang2), sin(ang2) * 0.55) * rr
		var brilho := 0.5 + 0.5 * sin(_t * 5.0 + fase)
		_fundo.draw_circle(p, 2.0 + 2.5 * brilho, Color(_cor.lerp(Color.WHITE, 0.5).r, _cor.lerp(Color.WHITE, 0.5).g,
			_cor.lerp(Color.WHITE, 0.5).b, (0.35 + 0.5 * brilho) * a))
	# o anel de choque da troca (e da entrada)
	if _choque < 1.0:
		var rc := lerpf(r * 0.2, r * 2.0, _choque)
		_fundo.draw_arc(c, rc, 0.0, TAU, 96, Color(_cor.r, _cor.g, _cor.b, (1.0 - _choque) * 0.9),
			lerpf(14.0, 2.0, _choque), true)
		_fundo.draw_circle(c, rc * 0.5, Color(1, 1, 1, (1.0 - _choque) * 0.12))


## O texto entra deslizando do lado `lado` (+1 = vem da direita).
func _entrar_texto(lado: int) -> void:
	if not is_instance_valid(_texto):
		return
	for i in _texto.get_child_count():
		var l := _texto.get_child(i) as CanvasItem
		if l == null:
			continue
		l.modulate.a = 0.0
		var t := create_tween()
		t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		t.tween_interval(0.04 * i)
		t.tween_property(l, "modulate:a", 1.0, 0.25)
	var tt := create_tween()
	tt.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tt.tween_property(_texto, "position:x", 0.0, 0.35).from(80.0 * lado).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _input(event: InputEvent) -> void:
	if not _ativo or _ids.size() < 2 or event is InputEventJoypadMotion:
		return
	var passo := 0
	if event.is_action_pressed("ui_right"):
		passo = 1
	elif event.is_action_pressed("ui_left"):
		passo = -1
	if passo == 0:
		return
	get_viewport().set_input_as_handled()
	var novo := clampi(_indice + passo, 0, _ids.size() - 1)
	if novo == _indice:
		GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/negacao.mp3")
		return
	_indice = novo
	GlobalUtils.play_ui_sound(SOM_TROCA)
	_trocar(passo)


## A troca: o amuleto rodopia pro lado da troca e encolhe, o modelo troca no
## meio do giro e volta crescendo; o anel de choque da cor nova abre e o texto
## desliza do lado de onde se veio.
func _trocar(passo: int) -> void:
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var base := _pivo.scale
	t.set_parallel(true)
	t.tween_property(self, "_giro_extra", _giro_extra + PI * 1.5 * passo, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_pivo, "scale", base * 0.25, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(func() -> void:
		_mostrar()
		_choque = 0.0
		_entrar_texto(passo))
	t.chain().set_parallel(true)
	var depois := _giro_extra + PI * 1.5 * passo + PI * 0.5 * passo
	t.tween_property(self, "_giro_extra", depois, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(func(k: float) -> void:
		if is_instance_valid(_pivo):
			_pivo.scale = Vector3.ONE * _escala * k, 0.25, 1.0, 0.45) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "_choque", 1.0, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
