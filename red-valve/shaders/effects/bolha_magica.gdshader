// A bolha de energia que estoura na pancada: só a borda brilha (fresnel), o
// miolo fica transparente — dá volume de esfera sem tapar o que está dentro.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 cor : source_color = vec4(0.7, 0.4, 1.0, 1.0);
uniform float alfa = 1.0;
uniform float potencia = 2.6;

void fragment() {
	float borda = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), potencia);
	ALBEDO = cor.rgb * borda * 2.4;
	ALPHA = clamp(borda, 0.0, 1.0) * alfa;
}
