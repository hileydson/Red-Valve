extends Node

## MAGIA POR ABATE (2026-12-07).
##
## Todo inimigo derrotado devolve um pouco da magia, sempre (em qualquer mapa,
## com qualquer Maycow): lekroso e zumbi 0%, os do meio 1%, os fortes e os
## chefes 2% — do MÁXIMO da magia (era 2-4% até 2026-12-10). Com 0% nada
## acontece. A barra não pula: enche de pouco em pouco, acende e mostra o "+1%"
## do lado (`_mostrar_na_barra`).
##
## Mora no GlobalUtils e vigia o grupo "enemies" como a `mortes_do_inferno.gd`:
## cada corpo novo (CharacterBody3D com o sinal `died`) ganha uma conexão só.

const POR_SCRIPT := {
	"lekroso.gd": 0.0,
	"zombie.gd": 0.0,
	"folded_neighbor.gd": 1.0,
	"enemy.gd": 1.0,
	"bizentty.gd": 1.0,
	"rukist.gd": 1.0,
	"thecobalthusker.gd": 2.0,
	"shadow_seraph.gd": 2.0,
	"shadow_rock.gd": 2.0,
	"barat.gd": 2.0,
	"brutoy.gd": 2.0,
	"taran.gd": 2.0,
}
## Quem não está na tabela (chefes e o que vier): 2%.
const PADRAO := 2.0
const DURACAO_ENCHER := 0.7
const COR_MAGIA := Color(0.45, 0.78, 1.0)

var _vistos := {}
var _relogio := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _physics_process(delta: float) -> void:
	_relogio -= delta
	if _relogio > 0.0:
		return
	_relogio = 0.35
	for e in get_tree().get_nodes_in_group("enemies"):
		if _vistos.has(e) or not (e is CharacterBody3D):
			continue
		var sinal := "died" if e.has_signal("died") else ("morreu" if e.has_signal("morreu") else "")
		if sinal == "":
			continue
		_vistos[e] = true
		e.connect(sinal, _ao_morrer.bind(e), CONNECT_ONE_SHOT)
		e.tree_exited.connect(func() -> void: _vistos.erase(e), CONNECT_ONE_SHOT)


func _ao_morrer(_a: Variant = null, _b: Variant = null, e: Node = null) -> void:
	# o sinal pode vir com ou sem argumentos: o inimigo é sempre o último
	var morto: Node = e
	if morto == null:
		morto = _b if _b is Node else (_a if _a is Node else null)
	if morto == null:
		return
	var pct := porcentagem(morto)
	encher(SaveManager.max_mp * pct / 100.0, pct)


static func porcentagem(e: Node) -> float:
	var sc := e.get_script() as Script
	while sc:
		var nome := sc.resource_path.get_file()
		if POR_SCRIPT.has(nome):
			# a criatura base vale 1 se a filha não estiver na tabela
			return float(POR_SCRIPT[nome])
		sc = sc.get_base_script()
	return PADRAO


## Põe `quanto` de magia aos poucos (a barra enche em vez de pular).
func encher(quanto: float, pct: float) -> void:
	if quanto <= 0.0 or SaveManager.current_mp >= SaveManager.max_mp - 0.001:
		return
	var dado := [0.0]
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		var passo: float = (k - float(dado[0])) * quanto
		dado[0] = k
		SaveManager.current_mp = minf(SaveManager.max_mp, SaveManager.current_mp + passo),
		0.0, 1.0, DURACAO_ENCHER).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_mostrar_na_barra(pct)


## A barra acende e um "+1%" sobe do lado dela.
func _mostrar_na_barra(pct: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var barra = player.get("mp_bar")
	if not (barra is ProgressBar) or not is_instance_valid(barra):
		return
	var b := barra as ProgressBar
	var brilho := b.create_tween()
	brilho.tween_property(b, "self_modulate", Color(1.9, 2.1, 2.6), 0.12)
	brilho.tween_property(b, "self_modulate", Color.WHITE, 0.8).set_trans(Tween.TRANS_SINE)
	var rotulo := Label.new()
	rotulo.text = "+%d%%" % roundi(pct)
	rotulo.add_theme_font_size_override("font_size", 22)
	rotulo.add_theme_color_override("font_color", COR_MAGIA)
	rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	rotulo.add_theme_constant_override("outline_size", 5)
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pai := b.get_parent()
	if pai == null:
		return
	pai.add_child(rotulo)
	var r := b.get_global_rect()
	rotulo.global_position = Vector2(r.end.x + 12.0, r.position.y - 12.0)
	rotulo.modulate.a = 0.0
	var t := rotulo.create_tween().set_parallel(true)
	t.tween_property(rotulo, "modulate:a", 1.0, 0.15)
	t.tween_property(rotulo, "position:y", rotulo.position.y - 26.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.chain().tween_property(rotulo, "modulate:a", 0.0, 0.35)
	t.chain().tween_callback(rotulo.queue_free)
