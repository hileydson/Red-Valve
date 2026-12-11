shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;

// CÉU DOS TRAILERS (plano da igreja de baixo): cúpula escura de dark fantasy,
// nuvens pesadas correndo rápido e relâmpago acendendo as nuvens por dentro.
// Vai numa esfera grande em volta da câmera, só na cópia da cidade do trailer.

uniform vec3 cor_alto : source_color = vec3(0.022, 0.020, 0.040);
uniform vec3 cor_horizonte : source_color = vec3(0.13, 0.06, 0.09);
uniform vec3 cor_nuvem : source_color = vec3(0.15, 0.14, 0.18);
uniform vec3 cor_borda : source_color = vec3(0.30, 0.12, 0.10);
uniform vec3 cor_raio : source_color = vec3(0.75, 0.80, 1.0);
uniform float velocidade = 0.09;
uniform vec2 vento = vec2(1.0, 0.35);
uniform float clarao = 0.0;          // 0..1, o relâmpago (o script anima)
uniform vec2 clarao_onde = vec2(0.2, 0.1);

varying vec3 dir;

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
	for (int i = 0; i < 6; i++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(17.0, 9.0);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	dir = normalize(VERTEX);
}

void fragment() {
	float t = mod(TIME, 400.0);
	vec3 d = normalize(dir);
	float alto = clamp(d.y, 0.0, 1.0);
	// plano das nuvens: perto do horizonte elas esticam (perspectiva)
	vec2 p = d.xz / (d.y + 0.12) * 1.6;
	vec2 corre = vento * t * velocidade;
	float n1 = fbm(p + corre);
	float n2 = fbm(p * 1.9 - corre * 1.7 + vec2(n1 * 1.5));
	float nuvem = smoothstep(0.38, 0.78, n1 * 0.6 + n2 * 0.55);
	float borda = smoothstep(0.55, 0.62, n1 * 0.6 + n2 * 0.55) - smoothstep(0.62, 0.75, n1 * 0.6 + n2 * 0.55);

	vec3 ceu = mix(cor_horizonte, cor_alto, pow(alto, 0.45));
	vec3 cor = mix(ceu, cor_nuvem, nuvem);
	// as bordas das nuvens pegam o vermelho da cidade lá embaixo
	cor += cor_borda * borda * (1.0 - alto) * 0.25;
	// relâmpago: acende as nuvens por dentro, mais forte perto do ponto
	float perto = exp(-length(d.xz - clarao_onde) * 2.2);
	cor += cor_raio * clarao * (nuvem * 0.9 + 0.12) * (0.45 + perto * 1.8);
	ALBEDO = cor;
}
