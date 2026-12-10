extends CanvasLayer

## AS GOTAS DA SERINGA (2026-12-09: "ao usar as seringas, faça partículas de
## sangue sair do item e ir direto para a HUD de sangue; na magia, a mesma
## coisa"). Usou a seringa no inventário: um punhado de gotas sai do quadrado
## do item e voa em curva até o ECG do sangue (ou até a barra de magia), e lá
## estoura num anel. Tudo em 2D, numa camada acima do menu e dos vitais (que
## sobem pra 160 com o menu aberto), rodando com o jogo pausado.
##
## Quem chama: `in_game_menu.gd` (`execute_action`, no "Usar").
##
## (2026-12-10) A seringa de sangue sai VERMELHA do item e, no caminho, vira a
## cor que o ECG do sangue tem (verde, amarelo ou vermelho): chega no HUD já
## na cor dele. `cor_final` com alfa 0 = a mesma cor do começo ao fim.

const COR_SANGUE := Color(0.78, 0.03, 0.03, 1.0)
const COR_MAGIA := Color(0.32, 0.55, 1.0, 1.0)
const GOTAS := 28
const ESPALHA_SAIDA := 26.0
const DURACAO := Vector2(0.42, 0.68)
const ATRASO_MAX := 0.32
const RAIO := Vector2(2.5, 6.5)

var _de := Vector2.ZERO
var _ate := Vector2.ZERO
var _cor := COR_SANGUE
var _cor_final := Color(0, 0, 0, 0)
var _chegaram := 0


## `de` e `ate` em pixels da tela (o `get_global_rect().get_center()` dos dois).
static func lancar(arvore: SceneTree, de: Vector2, ate: Vector2, cor: Color,
		cor_final: Color = Color(0, 0, 0, 0)) -> void:
	var camada: CanvasLayer = load("res://scripts/ui/particulas_da_seringa.gd").new()
	camada.set("_de", de)
	camada.set("_ate", ate)
	camada.set("_cor", cor)
	camada.set("_cor_final", cor_final if cor_final.a > 0.0 else cor)
	arvore.root.add_child(camada)


## A cor do ECG para esta fração do sangue — as mesmas faixas do
## `player_hud._start_heartbeat_pulse` (verde, amarelo abaixo de 70%,
## vermelho abaixo de 30%).
static func cor_do_ecg(fracao: float) -> Color:
	if fracao < 0.30:
		return Color(1, 0, 0, 1)
	if fracao < 0.70:
		return Color(1, 1, 0, 1)
	return Color(0, 1, 0, 1)


func _ready() -> void:
	layer = 170
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in GOTAS:
		_gota(randf() * ATRASO_MAX)
	# um respingo no próprio item, na saída
	_anel(_de, 0.5, 34.0)


func _gota(atraso: float) -> void:
	var g := Polygon2D.new()
	var r := randf_range(RAIO.x, RAIO.y)
	g.polygon = _circulo(r)
	var clara := randf_range(0.0, 0.25) if randf() < 0.3 else 0.0
	g.color = _cor.lightened(clara)
	var saida := _de + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * ESPALHA_SAIDA
	g.position = saida
	g.scale = Vector2.ZERO
	add_child(g)
	# a curva: o meio do caminho empurrado pro lado (cada gota pra um lado)
	var rumo := _ate - saida
	var lado := Vector2(-rumo.y, rumo.x).normalized() * rumo.length() * randf_range(-0.35, 0.35)
	var meio := saida.lerp(_ate, 0.5) + lado + Vector2(0, -rumo.length() * randf_range(0.05, 0.25))
	var chegada := _ate + Vector2(randf_range(-10, 10), randf_range(-6, 6))
	var dur := randf_range(DURACAO.x, DURACAO.y)
	var t := create_tween()
	t.tween_interval(atraso)
	t.tween_property(g, "scale", Vector2.ONE, 0.08)
	t.parallel().tween_method(func(k: float) -> void:
		var a := saida.lerp(meio, k)
		var b := meio.lerp(chegada, k)
		g.position = a.lerp(b, k)
		# vermelho na saída, a cor do HUD na chegada
		g.color = _cor.lerp(_cor_final, smoothstep(0.15, 0.85, k)).lightened(clara)
		g.scale = Vector2.ONE * lerpf(1.0, 0.45, k * k), 0.0, 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		g.queue_free()
		_chegou())


func _chegou() -> void:
	_chegaram += 1
	if _chegaram == 1 or _chegaram % 7 == 0:
		_anel(_ate, 0.35, 46.0, _cor_final)
	if _chegaram >= GOTAS:
		var t := create_tween()
		t.tween_interval(0.5)
		t.tween_callback(queue_free)


## Um anel que abre e some (a gota batendo).
func _anel(onde: Vector2, dur: float, raio: float, cor: Variant = null) -> void:
	var anel := Line2D.new()
	anel.points = _circulo(1.0, 20)
	anel.closed = true
	anel.width = 0.12
	anel.default_color = cor if cor is Color else _cor
	anel.position = onde
	anel.scale = Vector2.ONE * raio * 0.2
	add_child(anel)
	var t := create_tween().set_parallel(true)
	t.tween_property(anel, "scale", Vector2.ONE * raio, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(anel, "modulate:a", 0.0, dur)
	t.chain().tween_callback(anel.queue_free)


func _circulo(r: float, n: int = 10) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts
