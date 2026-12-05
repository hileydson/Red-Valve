shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Corpo das CRIATURAS (Bizentty, Rukist, Barat, Brutoy, Taran): os scans com
// esqueleto de `tools/blender/criaturas/`. Faz quatro coisas que o material
// importado do .glb nao faz:
//
//  1. BALANCO DAS PONTAS. Tentaculo, vinha, espinho fino e membrana de asa
//     nao tem osso: quem mexe neles e' este vertex shader. O `montar.py`
//     gravou em COLOR.r a RIGIDEZ de cada vertice (1 = corpo, 0 = ponta de
//     tentaculo); o flex e' o contrario. A onda tem fase pela posicao, entao
//     vizinhos andam juntos e a ponta "serpenteia" em vez de tremer.
//     Malha sem cor (o pedaco cortado da finalizacao) chega com COLOR branco
//     = parado.
//     O vertex() recebe o vertice JA' DEFORMADO pelo esqueleto (o skinning
//     dos renderers RD e' antes), entao a onda vai junto com o osso.
//  2. BRILHO MAGICO. `brilho` acende o que na textura ja' tem a cor do
//     `brilho_cor` (a luz azul da gaiola da Bizentty, a carne vermelha do
//     Rukist): carregar magia e' a propria pele acendendo.
//  3. FLASH DE DANO (`dano`, 0..1, o script derruba sozinho).
//  4. DISSOLVER (`dissolver`, 0..1): o teletransporte e a chegada. Ruido em
//     espaco de MODELO (o corpo nao "nada" dentro do ruido quando anda) com
//     borda acesa da cor `borda_cor`.

group_uniforms pele;
uniform sampler2D textura_cor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D textura_mr : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D textura_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 tinta : source_color = vec4(1.0);
// O gerador do scan grava metal 1.0 em tudo; carne metalica fica de cromo.
uniform float metal = 0.15;
uniform float aspereza = 1.0;
uniform float normal_forca = 1.0;

group_uniforms balanco;
// Metros (espaco do modelo, antes da escala do no) na ponta mais solta.
uniform float balanco = 0.05;
uniform float ritmo = 1.4;
// Ondas por metro ao longo do tentaculo.
uniform float onda = 2.6;
// 0..1: briga, carregando magia, ferido. Acelera e abre a onda.
uniform float agitacao = 0.0;

group_uniforms magia;
uniform vec4 brilho_cor : source_color = vec4(0.3, 0.8, 1.0, 1.0);
uniform float brilho = 0.0;
// Quanto a cor da textura precisa parecer com `brilho_cor` pra acender.
uniform float brilho_limiar = 0.86;
uniform vec4 dano_cor : source_color = vec4(1.0, 0.12, 0.06, 1.0);
uniform float dano = 0.0;
uniform float dissolver = 0.0;
uniform vec4 borda_cor : source_color = vec4(0.9, 0.2, 1.0, 1.0);

varying vec3 v_modelo;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ruido(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i + vec3(0, 0, 0)), hash3(i + vec3(1, 0, 0)), f.x),
			mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x),
			mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	v_modelo = VERTEX;
	float flex = clamp(1.0 - COLOR.r, 0.0, 1.0);
	if (flex > 0.002 && balanco > 0.0) {
		// TIME cresce sem parar e o seno perde precisao depois de ~1000 s
		// (ver o filtro do menu): volta a cada 2*pi*100
		float t = mod(TIME, 628.3185) * ritmo * (1.0 + agitacao * 1.6);
		vec3 p = VERTEX * onda;
		vec3 desvio = vec3(
			sin(t + p.y * 1.7 + p.z * 1.1),
			sin(t * 0.83 + p.x * 1.3 + p.z * 1.9) * 0.55,
			cos(t * 1.13 + p.x * 1.2 + p.y * 1.6));
		VERTEX += desvio * flex * balanco * (1.0 + agitacao * 0.9);
	}
}

void fragment() {
	vec4 c = texture(textura_cor, UV);
	vec3 cor = c.rgb * tinta.rgb;
	ALBEDO = cor;
	vec4 mr = texture(textura_mr, UV);
	ROUGHNESS = clamp(mr.g * aspereza, 0.05, 1.0);
	METALLIC = mr.b * metal;
	NORMAL_MAP = texture(textura_normal, UV).rgb;
	NORMAL_MAP_DEPTH = normal_forca;

	vec3 emissao = vec3(0.0);
	if (brilho > 0.0) {
		float semelhanca = dot(normalize(c.rgb + vec3(0.0001)), normalize(brilho_cor.rgb));
		float m = smoothstep(brilho_limiar, 1.0, semelhanca) * max(c.r, max(c.g, c.b));
		emissao += brilho_cor.rgb * m * brilho * 4.0;
	}
	emissao += dano_cor.rgb * dano * 1.6;

	if (dissolver > 0.0) {
		float n = ruido(v_modelo * 7.0) * 0.65 + ruido(v_modelo * 19.0) * 0.35;
		float corte = dissolver * 1.08 - 0.04;
		if (n < corte) {
			discard;
		}
		float borda = 1.0 - smoothstep(0.0, 0.07, n - corte);
		emissao += borda_cor.rgb * borda * 6.0;
	}
	EMISSION = emissao;
}
