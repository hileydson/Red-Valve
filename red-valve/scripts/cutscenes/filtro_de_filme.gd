extends CanvasLayer

## O FILTRO DE FILME ANTIGO (2026-12-07, o abraço do fim do jogo): a imagem
## vira película — tom sépia, grão, a luz piscando a 18 quadros, o quadro
## dançando de leve na janela do projetor, riscos e poeira, e a borda
## escurecendo. `forca` vai de 0 (nada) a 1 (filme velho inteiro); quem usa
## sobe devagar até o fade final.
##
## Fica ACIMA do filtro de cinema e abaixo do preto da cutscene (90) e dos
## créditos (140): lê a tela já tratada.
##
##     var f = FiltroDeFilme.criar(self, 85)
##     f.subir(0.15, 1.0)
##     f.subir(1.0, 20.0)

const SHADER := """
shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float forca : hint_range(0.0, 1.0) = 0.0;

float acaso(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	// TIME grande vira faixa no hash: o relógio dá a volta
	float t = mod(TIME, 60.0);
	float quadro = floor(t * 18.0);
	vec2 uv = SCREEN_UV;
	// o quadro dança na janela do projetor
	uv += (vec2(acaso(vec2(quadro, 1.0)), acaso(vec2(quadro, 2.0))) - 0.5) * 0.003 * forca;
	vec3 c = texture(tela, uv).rgb;
	// sépia
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 sepia = vec3(l * 1.08, l * 0.9, l * 0.68);
	c = mix(c, sepia, 0.6 * forca);
	// a luz do projetor pisca
	c *= 1.0 + (acaso(vec2(quadro, 3.0)) - 0.5) * 0.14 * forca;
	// grão
	float g = acaso(floor(SCREEN_UV * vec2(960.0, 540.0)) + quadro * 7.13) - 0.5;
	c += g * 0.13 * forca;
	// riscos verticais: uns poucos, que aparecem e somem a cada quadro
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float x = acaso(vec2(floor(quadro / 3.0), fi * 13.0));
		float ve = step(0.6, acaso(vec2(quadro, fi * 29.0)));
		float d = abs(SCREEN_UV.x - x);
		c = mix(c, c * 0.55 + vec3(0.06), ve * smoothstep(0.0014, 0.0, d) * 0.85 * forca);
	}
	// poeira
	float p = acaso(floor(SCREEN_UV * vec2(300.0, 170.0)) + quadro * 3.1);
	c = mix(c, vec3(0.04), step(0.9992, p) * forca);
	// a borda escurece
	vec2 q = SCREEN_UV - 0.5;
	c *= clamp(1.0 - dot(q, q) * 1.9 * forca, 0.0, 1.0);
	COLOR = vec4(c, 1.0);
}
"""

var forca := 0.0:
	set(v):
		forca = v
		if _mat:
			_mat.set_shader_parameter("forca", v)
		if _tela:
			_tela.visible = v > 0.001

var _mat: ShaderMaterial
var _tela: ColorRect


static func criar(dono: Node, camada: int = 85) -> CanvasLayer:
	var f = load("res://scripts/cutscenes/filtro_de_filme.gd").new()
	f.name = "FiltroDeFilme"
	f.layer = camada
	dono.add_child(f)
	return f


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_tela = ColorRect.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela.material = _mat
	_tela.visible = false
	add_child(_tela)
	forca = forca


## Leva a força até `alvo` em `dur` segundos de RELÓGIO (a câmera lenta do
## abraço não estica o filtro).
func subir(alvo: float, dur: float) -> void:
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(self, "forca", alvo, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
