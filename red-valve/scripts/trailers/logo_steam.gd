extends Control

## Selo "STEAM" da cartela final dos trailers: o ícone colorido do próprio
## Steam (assets/images/trailers/steam_logo.png, o do cliente Steam) e a palavra
## STEAM ao lado, dentro de um contorno arredondado, como nas cartelas
## "Coming soon on Steam".

const FONTE := "res://assets/fonts/Montserrat-ExtraBold.ttf"
const BRANCO := Color(0.96, 0.96, 0.97)
const ICONE := "res://assets/images/trailers/steam_logo.png"

var _fonte: Font
var _icone: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fonte = load(FONTE)
	_icone = load(ICONE)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0, 0, 0, 0.35)
	caixa.border_color = Color(1, 1, 1, 0.55)
	caixa.set_border_width_all(2)
	caixa.set_corner_radius_all(int(size.y * 0.5))
	draw_style_box(caixa, r)

	var raio := size.y * 0.38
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


## O ícone do Steam em volta de `c` com raio `r`.
func _emblema(c: Vector2, r: float) -> void:
	if _icone:
		draw_texture_rect(_icone, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false)
