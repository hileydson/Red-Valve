shader_type canvas_item;

// UMA PÁGINA DO LIVRO DE HISTÓRIA (2026-12-10).
//
// `cores` é o colorido da ilustração; `tracos` guarda, em R, o contorno de
// tinta, em G QUANDO cada pedaço do contorno é desenhado e em B quando cada
// pedaço do giz é pintado (0..1, de `tools/historia/lapis.py`). Com
// `progresso` indo de 0 a 1 a página se desenha na frente do jogador: o traço
// corre pelas linhas na ordem em que foram feitas e o giz vem logo atrás.
// Sem ilustração (`vazia`) é só o papel.

uniform sampler2D cores : filter_linear, repeat_disable;
uniform sampler2D tracos : filter_linear, repeat_disable;
uniform float progresso : hint_range(0.0, 1.0) = 1.0;
uniform bool vazia = false;
uniform vec4 papel : source_color = vec4(0.80, 0.74, 0.61, 1.0);
uniform vec4 tinta : source_color = vec4(0.05, 0.035, 0.03, 1.0);
// escurece a folha (a sombra da lombada e a página virando)
uniform float sombra : hint_range(0.0, 1.0) = 0.0;
// de que lado fica a lombada (0 = esquerda da folha, 1 = direita)
uniform float lombada_a_direita : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// o papel: grão fino e manchas largas
	float grao = hash(floor(UV * vec2(600.0, 800.0))) * 0.05;
	float mancha = ruido(UV * vec2(6.0, 8.0)) * 0.06;
	vec3 cor = papel.rgb * (1.0 - grao - mancha * 0.5);

	if (!vazia) {
		vec3 t = texture(tracos, UV).rgb;
		// o traço anda na frente; o giz começa um pouco depois e termina junto
		float pl = progresso * 1.25;
		float pf = (progresso - 0.22) * 1.32;
		// um tremor na fronteira do que já foi pintado (o giz não tem borda reta)
		float borda = (ruido(UV * vec2(90.0, 120.0)) - 0.5) * 0.04;
		float giz = clamp((pf - t.b + borda) * 22.0, 0.0, 1.0);
		float traco = t.r * clamp((pl - t.g) * 60.0, 0.0, 1.0);
		vec4 c = texture(cores, UV);
		cor = mix(cor, c.rgb, c.a * giz);
		cor = mix(cor, tinta.rgb, traco);
		// a ponta do lápis: um brilho escuro onde o traço está chegando agora
		float ponta = t.r * smoothstep(0.012, 0.0, abs(pl - t.g)) * step(progresso, 0.99);
		cor = mix(cor, tinta.rgb * 0.6, ponta * 0.5);
	}

	// a curva da folha perto da lombada
	float d = mix(UV.x, 1.0 - UV.x, lombada_a_direita);
	cor *= 1.0 - 0.28 * smoothstep(0.12, 0.0, d);
	cor *= 1.0 - sombra;
	COLOR = vec4(cor, 1.0);
}
