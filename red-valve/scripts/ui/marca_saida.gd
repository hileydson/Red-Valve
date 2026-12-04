extends Node2D

## O desenho da SAÍDA no mapa e no minimapa: disco verde com contorno escuro,
## uma seta branca (porta pra fora) e, por cima, um anel que cresce e some sem
## parar — é o único ponto do mapa que pulsa, então o olho vai direto nele.

var raio := 10.0
var cor := Color(0.25, 0.95, 0.45)
var pulsar := true
var _t := 0.0


static func desenhar(r: float, c: Color, pulsa: bool) -> Node2D:
	var n = load("res://scripts/ui/marca_saida.gd").new()
	n.raio = r
	n.cor = c
	n.pulsar = pulsa
	return n


func _ready() -> void:
	# o mapa do menu roda com o jogo pausado
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if pulsar:
		_t = fmod(_t + delta, 1.4)
		queue_redraw()


func _draw() -> void:
	if pulsar:
		var k := _t / 1.4
		var anel := cor
		anel.a = 0.75 * (1.0 - k)
		draw_arc(Vector2.ZERO, raio * (1.0 + 1.3 * k), 0.0, TAU, 32, anel, maxf(raio * 0.18, 1.5), true)
	draw_circle(Vector2.ZERO, raio + 1.6, Color(0.03, 0.05, 0.03, 0.95))
	draw_circle(Vector2.ZERO, raio, cor)
	# a seta: haste e ponta, branca, apontando pra direita (pra fora)
	var h := raio * 0.5
	var seta := PackedVector2Array([
		Vector2(-h * 0.9, -h * 0.28), Vector2(h * 0.1, -h * 0.28), Vector2(h * 0.1, -h * 0.75),
		Vector2(h * 1.0, 0.0), Vector2(h * 0.1, h * 0.75), Vector2(h * 0.1, h * 0.28),
		Vector2(-h * 0.9, h * 0.28)])
	draw_colored_polygon(seta, Color(1, 1, 1))
