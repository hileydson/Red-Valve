// Aura da oficina do Jimmy na luta com o Husk: uma pele de brasa passando por
// todas as paredes por dentro — veios de fogo subindo e ondas de luz correndo
// em volta da sala. Vai no `material_overlay` das malhas da oficina, e cobre
// a modelagem ruim do interior sem esconder a forma da sala.
//
// Em coordenada de MUNDO: a oficina tem escala não uniforme (10 x 8 x 21) e o
// UV dela é o do modelo; em mundo o desenho fica do mesmo tamanho em toda
// parede.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform float forca : hint_range(0.0, 1.0) = 0.0;
uniform vec3 cor_fundo : source_color = vec3(0.16, 0.025, 0.01);
uniform vec3 cor_veia : source_color = vec3(1.0, 0.36, 0.06);
uniform vec3 cor_brilho : source_color = vec3(1.0, 0.78, 0.35);
// quanto da parede a pele cobre (0 = só os veios aparecem)
uniform float cobertura : hint_range(0.0, 1.0) = 0.16;

varying vec3 pos_mundo;
varying vec3 normal_mundo;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ruido(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x),
				   mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			   mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x),
				   mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		s += a * ruido(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// TIME embrulhado: o hash perde precisão com tempo grande
	float t = mod(TIME, 200.0);
	vec3 p = pos_mundo * 0.3;
	// o campo sobe pela parede e torce devagar
	float n = fbm(p + vec3(0.0, -t * 0.55, t * 0.12));
	float n2 = fbm(p * 2.4 + vec3(t * 0.18, -t * 1.05, -t * 0.07));
	// veios: o meio do ruído vira uma linha fina e brilhante
	float veia = 1.0 - smoothstep(0.0, 0.03, abs(n - 0.5));
	veia = max(veia, (1.0 - smoothstep(0.0, 0.02, abs(n2 - 0.52))) * 0.5);
	// onda passando em volta da sala
	float ang = atan(pos_mundo.z, pos_mundo.x);
	float onda = pow(0.5 + 0.5 * sin(ang * 3.0 + pos_mundo.y * 0.5 - t * 1.3 + n * 4.0), 8.0);

	// parede sim; chão e teto bem menos
	float parede = 1.0 - smoothstep(0.5, 0.92, abs(normal_mundo.y));
	parede = max(parede, 0.1);

	vec3 cor = cor_fundo * (0.7 + n2 * 0.8);
	cor = mix(cor, cor_veia, clamp(veia + onda * 0.25, 0.0, 1.0));
	cor = mix(cor, cor_brilho, veia * onda);
	float alfa = (cobertura * (0.4 + n * 0.8) + veia * 0.6 + onda * 0.16) * parede;
	// tremulado de chama
	alfa *= 0.88 + 0.12 * sin(t * 9.0 + n2 * 12.0);
	ALBEDO = cor;
	ALPHA = clamp(alfa, 0.0, 0.95) * forca;
}
