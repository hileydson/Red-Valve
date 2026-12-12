shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// FUMAÇA DOS TRAILERS (a Drizzi no cemitério do trailer de anúncio): um
// quadrado virado pra câmera com uma nuvem macia que se revolve devagar.
// Cada quadrado tem a sua `semente` (parâmetro de instância).

uniform vec3 cor : source_color = vec3(0.55, 0.55, 0.6);
uniform float opacidade = 0.42;
instance uniform float semente = 0.0;

float h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), u.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * ruido(p);
		p = p * 2.1 + vec2(5.3, 1.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	// sempre de frente pra câmera, mantendo o tamanho do quadrado
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float t = mod(TIME, 300.0) * 0.12 + semente;
	vec2 c = UV - vec2(0.5);
	float borda = 1.0 - smoothstep(0.18, 0.5, length(c));
	float gira = t * 0.6;
	vec2 r = mat2(vec2(cos(gira), -sin(gira)), vec2(sin(gira), cos(gira))) * c;
	float n = fbm(r * 3.2 + vec2(t, semente));
	float a = borda * smoothstep(0.25, 0.75, n) * opacidade;
	ALBEDO = cor * (0.75 + n * 0.4);
	ALPHA = a;
}
