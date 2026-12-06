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
const GIRO := 0.8
## [id do poder, chave da descrição, de onde sai o custo]
const DESCRICOES := {
	"thrown": ["COGBLADE_DESC_THROWN", "COGBLADE_CUSTO_MAGIA"],
	"slain": ["COGBLADE_DESC_SLAIN", "COGBLADE_CUSTO_MEDIDOR"],
	"cut": ["COGBLADE_DESC_CUT", "COGBLADE_CUSTO_MEDIDOR"],
	"fire_cross": ["COGBLADE_DESC_FIRE_CROSS", "COGBLADE_CUSTO_MEDIDOR"],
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
	var direita := VBoxContainer.new()
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	direita.alignment = BoxContainer.ALIGNMENT_CENTER
	direita.add_theme_constant_override("separation", 18)
	hbox.add_child(direita)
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
	_indice = clampi(_indice, 0, maxi(_ids.size() - 1, 0))
	set_process_input(true)
	set_process(true)
	_mostrar()


func desativar() -> void:
	_ativo = false
	set_process_input(false)
	set_process(false)


func _mostrar() -> void:
	var tem := not _ids.is_empty()
	_vazio.visible = not tem
	_vazio.text = tr("COGBLADE_SEM_PODERES")
	_visor.visible = tem
	for l in [_nome, _custo, _desc, _contador, _setas]:
		(l as Label).visible = tem
	if is_instance_valid(_modelo):
		_modelo.queue_free()
		_modelo = null
	if not tem:
		return
	var id := String(_ids[_indice])
	var cor: Color = AuraDoAmuleto.COR_DO_PODER.get(id, AuraDoAmuleto.ROXO)
	var rotulo := ""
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
	_pivo.scale = Vector3.ONE * (0.42 / maior if maior > 0.0 else 1.0)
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
	if is_instance_valid(_pivo):
		_pivo.rotate_y(GIRO * delta)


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
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/mudar_selecao.mp3")
	_mostrar()
