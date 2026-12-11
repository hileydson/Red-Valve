extends Control

## Selo "STEAM" da cartela final dos trailers, desenhado em código (sem
## imagem importada): o emblema redondo do pistão e a palavra STEAM ao lado,
## dentro de um contorno arredondado, como nas cartelas "Coming soon on Steam".

const FONTE := "res://assets/fonts/Montserrat-ExtraBold.ttf"
const BRANCO := Color(0.96, 0.96, 0.97)
const FUNDO := Color(0.06, 0.09, 0.13)

var _fonte: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = load(FONTE)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0, 0, 0, 0.35)
	caixa.border_color = Color(1, 1, 1, 0.55)
	caixa.set_border_width_all(2)
	caixa.set_corner_radius_all(int(size.y * 0.5))
	draw_style_box(caixa, r)

	var raio := size.y * 0.36
	var centro := Vector2(size.y * 0.55, size.y * 0.5)
	_emblema(centro, raio)

	if _fonte:
		var tam := int(size.y * 0.46)
		var texto := "STEAM"
		var largura := _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var x0 := centro.x + raio + size.y * 0.28
		var espaco := size.x - x0 - size.y * 0.35
		var x := x0 + maxf((espaco - largura) * 0.5, 0.0)
		var y := size.y * 0.5 + tam * 0.36
		draw_string(_fonte, Vector2(x, y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, BRANCO)


## Emblema em volta de `c` com raio `r`: disco claro, pistão recortado.
func _emblema(c: Vector2, r: float) -> void:
	draw_circle(c, r, BRANCO)
	# engrenagem grande (anel) em cima à direita
	var g := c + Vector2(0.30, -0.20) * r
	# braço até a junta pequena embaixo à esquerda
	var j := c + Vector2(-0.40, 0.36) * r
	draw_line(g, j, FUNDO, r * 0.30, true)
	draw_circle(g, r * 0.37, FUNDO)
	draw_circle(g, r * 0.28, BRANCO)
	draw_circle(g, r * 0.18, FUNDO)
	draw_circle(g, r * 0.11, BRANCO)
	draw_circle(j, r * 0.23, FUNDO)
	draw_circle(j, r * 0.14, BRANCO)
	draw_line(g, j, BRANCO, r * 0.10, true)
	draw_circle(g, r * 0.11, BRANCO)
	draw_circle(j, r * 0.14, BRANCO)
