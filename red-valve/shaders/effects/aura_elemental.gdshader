shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

// O BRILHO DO ELEMENTO NO CORPO DO INIMIGO (2026-12-10, `efeito_elemental.gd`).
// Vai no `material_overlay` das malhas dele: a borda acende na cor da aura
// (fresnel) e o miolo respira. Fogo tremula, gelo fica parado e frio, a luz
// pisca seca como choque.

uniform vec4 cor : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform float intensidade : hint_range(0.0, 2.0) = 1.0;
// 0 fogo, 1 gelo, 2 luz
uniform int tipo = 0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float t = mod(TIME, 62.83);
	float pulso = 0.5 + 0.5 * sin(t * 6.0);
	float brilho = fres * 1.6 + 0.05;
	if (tipo == 0) {
		// fogo: línguas subindo pela pele
		float l = sin(VERTEX.y * 14.0 - t * 9.0 + VERTEX.x * 6.0) * 0.5 + 0.5;
		brilho *= 0.6 + 0.8 * l;
	} else if (tipo == 1) {
		// gelo: cristal parado, frio
		brilho = fres * 1.3 + 0.12;
	} else {
		// luz: choque que pisca
		float pisca = step(0.55, hash(vec2(floor(t * 18.0), 3.0)));
		brilho *= 0.4 + 1.4 * pisca;
	}
	ALBEDO = cor.rgb * brilho * intensidade * (0.75 + 0.25 * pulso);
}
