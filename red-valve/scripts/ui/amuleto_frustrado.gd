extends CanvasLayer

## O AMULETO QUE NÃO VEM (contra a Drizzi, 2026-12-05): ele tenta sacar o
## amuleto, a imagem borra e a SOMBRA do amuleto aparece girando no meio da
## tela — até ela chegar e derrubar ele (`quebrar`).
##
##     var a = AmuletoFrustrado.abrir(get_tree())
##     ...
##     a.quebrar()      # o esbarrão: estoura, some e se apaga sozinho

const ESTE := "res://scripts/ui/amuleto_frustrado.gd"
const ICONE := "res://assets/images/menu/itens/amuleto_2d.png"
const TAMANHO := 300.0
const GIRO := 5.5          # rad/s
const BLUR_MAX := 3.2      # lod do mipmap da tela

const SHADER_BLUR := """
shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float forca = 0.0;
uniform vec4 tinta : source_color = vec4(0.18, 0.05, 0.28, 1.0);
void fragment() {
	vec2 c = SCREEN_UV - 0.5;
	vec3 cor = textureLod(tela, SCREEN_UV, forca).rgb;
	// um puxão radial leve, como quem perde o foco
	cor = mix(cor, textureLod(tela, 0.5 + c * (1.0 - 0.04 * forca), forca + 0.6).rgb, 0.5);
	float vinheta = smoothstep(0.25, 0.85, length(c));
	cor = mix(cor, tinta.rgb * 0.3, vinheta * 0.55 * clamp(forca / 3.0, 0.0, 1.0));
	COLOR = vec4(cor, 1.0);
}
"""

var _tela: ColorRect
var _sombra: TextureRect
## Um halo roxo atrás da sombra: em cena escura ela some sem ele.
var _halo: TextureRect
var _forca := 0.0
var _quebrando := false


static func abrir(arvore: SceneTree) -> CanvasLayer:
	var a := (load(ESTE) as GDScript).new() as CanvasLayer
	arvore.root.add_child(a)
	return a


func _ready() -> void:
	layer = 70
	_tela = ColorRect.new()
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SHADER_BLUR
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_tela.material = mat
	add_child(_tela)
	_sombra = TextureRect.new()
	_sombra.texture = load(ICONE)
	_sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sombra.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sombra.size = Vector2.ONE * TAMANHO
	_sombra.pivot_offset = Vector2.ONE * TAMANHO * 0.5
	# a sombra: o desenho todo escuro, com um halo roxo da aura atrás
	_sombra.modulate = Color(0.06, 0.02, 0.1, 0.0)
	_halo = _sombra.duplicate() as TextureRect
	_halo.modulate = Color(0.62, 0.28, 1.0, 0.0)
	add_child(_halo)
	add_child(_sombra)
	var entra := create_tween().set_parallel(true)
	entra.tween_property(self, "_forca", BLUR_MAX, 0.35).set_trans(Tween.TRANS_SINE)
	entra.tween_property(_sombra, "modulate:a", 0.88, 0.3)
	entra.tween_property(_halo, "modulate:a", 0.45, 0.3)
	entra.tween_property(_sombra, "scale", Vector2.ONE, 0.35).from(Vector2.ONE * 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	var tam := get_viewport().get_visible_rect().size
	_sombra.position = tam * 0.5 - _sombra.size * 0.5
	_halo.position = _sombra.position
	_halo.rotation = _sombra.rotation
	_halo.scale = _sombra.scale * 1.12
	if not _quebrando:
		_sombra.rotation += GIRO * delta
		# pulsa como se quisesse aparecer e não conseguisse
		var p := 1.0 + sin(Time.get_ticks_msec() * 0.012) * 0.05
		_sombra.scale = _sombra.scale.lerp(Vector2.ONE * p, clampf(delta * 8.0, 0.0, 1.0))
	(_tela.material as ShaderMaterial).set_shader_parameter("forca", _forca)


## O esbarrão: a sombra estoura pra fora e a imagem volta.
func quebrar() -> void:
	if _quebrando:
		return
	_quebrando = true
	var sai := create_tween().set_parallel(true)
	sai.tween_property(_sombra, "scale", Vector2.ONE * 2.6, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	sai.tween_property(_sombra, "rotation", _sombra.rotation + 4.0, 0.35)
	sai.tween_property(_sombra, "modulate:a", 0.0, 0.35)
	sai.tween_property(_halo, "modulate:a", 0.0, 0.3)
	sai.tween_property(self, "_forca", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	sai.chain().tween_callback(queue_free)
