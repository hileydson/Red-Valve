// Círculo de runas da magia do amuleto: anéis, um hexagrama e marcas em volta,
// desenhados num quad deitado no ar (3D, não billboard). Aditivo, sem luz.
// `alfa` apaga, `giro` roda o desenho, `abre` faz os anéis nascerem do centro.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.72, 0.42, 1.0, 1.0);
uniform vec4 cor_clara : source_color = vec4(0.95, 0.85, 1.0, 1.0);
uniform float alfa = 1.0;
uniform float giro = 0.0;
uniform float abre = 1.0;

float linha(float d, float largura) {
	return smoothstep(largura, 0.0, abs(d));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float aneis = linha(r - 0.95 * abre, 0.035) + linha(r - 0.82 * abre, 0.024)
		+ linha(r - 0.42 * abre, 0.02) * 0.8;
	// marcas (runas) entre os dois anéis de fora, rodando
	float setor = (a + giro) * 18.0 / 6.2831853;
	float id = floor(setor);
	float dentro = fract(setor);
	float liga = step(0.35, fract(sin(id * 91.7) * 437.58));
	float runa = step(0.84 * abre, r) * step(r, 0.93 * abre) * liga
		* (linha(dentro - 0.5, 0.14) + linha(r - 0.885 * abre, 0.016) * step(abs(dentro - 0.5), 0.3));
	// hexagrama girando ao contrário
	float estrela = 0.0;
	for (int k = 0; k < 6; k++) {
		float ang = float(k) * 1.0471976 - giro * 0.6;
		vec2 n = vec2(cos(ang), sin(ang));
		estrela += linha(dot(p, n) - 0.41 * abre, 0.018);
	}
	estrela *= step(r, 0.82 * abre);
	float v = aneis + runa * 0.9 + estrela * 0.75;
	v *= smoothstep(1.0, 0.96, r);
	vec3 c = mix(cor.rgb, cor_clara.rgb, clamp(aneis, 0.0, 1.0) * 0.6);
	ALBEDO = c * v * 2.2;
	ALPHA = clamp(v, 0.0, 1.0) * alfa;
}
