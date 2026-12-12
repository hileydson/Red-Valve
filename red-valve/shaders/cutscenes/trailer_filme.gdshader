shader_type canvas_item;

// ACABAMENTO DOS TRAILERS DO MENU (scripts/trailers/trailer_diretor.gd).
//
// Junta, num passe só, os três filtros do trailer de abertura
// (scripts/configs/trailer.gd: filme antigo, VHS e motion blur) e acrescenta o
// "mal contato" — o sinal falhando, cada vez mais, até a imagem quase cair.
// Fica por cima do FiltroCinema (grade/halação/tarjas) e por baixo dos textos.
//
//  grain / scratch / flicker / vignette / sepia  -> película gasta
//  aberration / smear                            -> fita VHS
//  mal_contato (0..1)                            -> chuvisco, linhas rasgando,
//                                                   barra rolando, quadro pulando
//  borrao (0..1) + borrao_dir                    -> motion blur nos cortes
//                                                   (dir 0,0 = zoom radial)
//  gama (1 = neutro, >1 clareia as sombras)     -> levanta a noite sem estourar
//  velho (0..1)                                  -> glitch de filme antigo: quadro
//                                                   tremendo, riscos de cima a
//                                                   baixo, manchas, blocos
//                                                   deslocados, queima de luz

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

uniform float grain : hint_range(0.0, 1.0) = 0.10;
uniform float scratch : hint_range(0.0, 1.0) = 0.35;
uniform float flicker : hint_range(0.0, 1.0) = 0.05;
uniform float vignette : hint_range(0.0, 1.0) = 0.45;
uniform float sepia : hint_range(0.0, 1.0) = 0.08;
uniform float aberration : hint_range(0.0, 0.03) = 0.0025;
uniform float smear : hint_range(0.0, 1.0) = 0.30;
uniform float mal_contato : hint_range(0.0, 1.0) = 0.0;
uniform float borrao : hint_range(0.0, 1.0) = 0.0;
uniform vec2 borrao_dir = vec2(0.0, 0.0);
uniform float gama : hint_range(0.5, 2.5) = 1.0;
// motion blur LOCAL (a gárgula): só dentro do círculo `borrao_centro`/`raio`
// (em UV da tela), arrastado por `borrao_vetor`
uniform float borrao_local : hint_range(0.0, 1.0) = 0.0;
uniform vec2 borrao_centro = vec2(0.5);
uniform float borrao_raio = 0.2;
uniform vec2 borrao_vetor = vec2(0.0);
uniform float velho : hint_range(0.0, 1.0) = 0.0;

const mat3 RGB_TO_YIQ = mat3(
	vec3(0.299, 0.587, 0.114),
	vec3(0.5959, -0.2746, -0.3213),
	vec3(0.2115, -0.5227, 0.3112)
);
const mat3 YIQ_TO_RGB = mat3(
	vec3(1.0, 0.956, 0.621),
	vec3(1.0, -0.272, -0.647),
	vec3(1.0, -1.106, 1.703)
);

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 amostra(vec2 uv, float ab) {
	vec3 c;
	c.r = texture(screen_texture, uv + vec2(ab, 0.0)).r;
	c.g = texture(screen_texture, uv).g;
	c.b = texture(screen_texture, uv - vec2(ab, 0.0)).b;
	return c;
}

void fragment() {
	// TIME cresce sem parar e o hash perde precisão depois de ~1000 s
	float t = mod(TIME, 251.327);
	vec2 uv = SCREEN_UV;
	float mc = mal_contato;

	// --- mal contato: o quadro inteiro pula, linhas rasgam, a barra rola
	float quadro = floor(t * 24.0);
	if (rand(vec2(quadro, 3.1)) < mc * 0.35) {
		uv.y = fract(uv.y + (rand(vec2(quadro, 7.7)) - 0.5) * 0.06 * mc);
	}
	float faixa = floor(uv.y * mix(40.0, 140.0, rand(vec2(quadro, 1.3))));
	float rasgo = step(1.0 - mc * 0.45, rand(vec2(faixa, quadro)));
	uv.x += rasgo * (rand(vec2(faixa * 1.7, quadro)) - 0.5) * 0.09 * mc;
	uv.x += sin(uv.y * 220.0 + t * 37.0) * 0.0015 * mc;
	// --- filme velho: o quadro dança no projetor e blocos escorregam pro lado
	float fv = velho;
	uv += vec2(rand(vec2(quadro, 21.0)) - 0.5, rand(vec2(quadro, 22.0)) - 0.5) * vec2(0.004, 0.012) * fv;
	vec2 bloco = floor(uv * vec2(6.0, mix(10.0, 34.0, rand(vec2(quadro, 23.0)))));
	float escorrega = step(1.0 - fv * fv * 0.22, rand(bloco + vec2(quadro * 0.71, 4.0)));
	uv.x += escorrega * (rand(bloco + vec2(quadro, 5.0)) - 0.5) * 0.12;
	float barra = fract(uv.y * 0.9 - t * 0.35);
	float sombra_barra = smoothstep(0.0, 0.08, barra) * (1.0 - smoothstep(0.08, 0.22, barra));

	// --- motion blur dos cortes (direcional ou radial)
	vec3 cor = vec3(0.0);
	float ab = aberration + mc * 0.012 + escorrega * 0.014 + fv * 0.002;
	if (borrao > 0.001) {
		vec2 dir = length(borrao_dir) > 0.0001 ? borrao_dir * 0.06 : (vec2(0.5) - uv) * 0.12;
		for (int i = 0; i < 8; i++) {
			float k = float(i) / 7.0 - 0.5;
			cor += amostra(uv + dir * k * borrao, ab);
		}
		cor /= 8.0;
	} else {
		cor = amostra(uv, ab);
	}
	if (borrao_local > 0.001) {
		vec2 asp = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
		float w = 1.0 - smoothstep(borrao_raio * 0.45, borrao_raio, length((uv - borrao_centro) * asp));
		if (w > 0.001) {
			vec3 acc = vec3(0.0);
			for (int i = 0; i < 14; i++) {
				float k = float(i) / 13.0;
				acc += texture(screen_texture, uv - borrao_vetor * k).rgb;
			}
			cor = mix(cor, acc / 14.0, w * borrao_local);
		}
	}

	// --- fita VHS: a cor escorre pro lado
	vec3 yiq = RGB_TO_YIQ * cor;
	float d = smear * 0.01 * (1.0 + mc * 2.0);
	vec3 s1 = RGB_TO_YIQ * texture(screen_texture, uv - vec2(d, 0.0)).rgb;
	vec3 s2 = RGB_TO_YIQ * texture(screen_texture, uv - vec2(d * 2.0, 0.0)).rgb;
	yiq.y = (yiq.y + s1.y + s2.y) / 3.0;
	yiq.z = (yiq.z + s1.z + s2.z) / 3.0;
	cor = YIQ_TO_RGB * yiq;

	// --- película: sépia leve, grão, riscos, tremulação, vinheta
	vec3 sep = vec3(dot(cor, vec3(0.393, 0.769, 0.189)), dot(cor, vec3(0.349, 0.686, 0.168)),
		dot(cor, vec3(0.272, 0.534, 0.131)));
	cor = mix(cor, sep, clamp(sepia + fv * 0.35, 0.0, 1.0));
	// gama: clareia as sombras da noite (os claros quase não mudam)
	cor = pow(max(cor, vec3(0.0)), vec3(1.0 / gama));
	cor += (rand(uv + vec2(t * 18.0, t * 33.0)) - 0.5) * grain;
	// riscos curtos e raros (um trecho da coluna, não a tela de cima a baixo)
	float coluna = floor(uv.x * 420.0);
	float risco = rand(vec2(coluna, floor(t * 8.0)));
	float trecho = rand(vec2(coluna * 0.37, floor(t * 8.0) + floor(uv.y * 3.0)));
	if (risco > 1.0 - scratch * 0.012 && trecho > 0.55) {
		cor = mix(cor, cor * 0.55, rand(vec2(uv.y * 40.0, t)) * 0.8);
	}
	float poeira = rand(floor(uv * vec2(320.0, 180.0)) + floor(t * 10.0));
	cor = mix(cor, vec3(0.0), step(0.9993, poeira) * scratch);
	cor *= 1.0 - (sin(t * 35.0) * 0.5 + 0.5) * flicker;
	if (fv > 0.001) {
		// riscos de cima a baixo (até três por quadro, claros ou escuros)
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			if (rand(vec2(quadro, 30.0 + fi)) < fv * 0.8) {
				float x = rand(vec2(quadro, 40.0 + fi));
				float largura = mix(0.0008, 0.0025, rand(vec2(quadro, 50.0 + fi)));
				float linha = 1.0 - smoothstep(0.0, largura, abs(SCREEN_UV.x - x - sin(SCREEN_UV.y * 9.0 + fi) * 0.003));
				vec3 tom = rand(vec2(quadro, 60.0 + fi)) > 0.4 ? vec3(0.9, 0.85, 0.75) : vec3(0.0);
				cor = mix(cor, tom, linha * 0.7 * fv);
			}
		}
		// manchas de emulsão
		vec2 centro = vec2(rand(vec2(quadro, 70.0)), rand(vec2(quadro, 71.0)));
		float raio = mix(0.01, 0.05, rand(vec2(quadro, 72.0)));
		float mancha = 1.0 - smoothstep(raio * 0.6, raio, distance(SCREEN_UV * vec2(1.78, 1.0), centro * vec2(1.78, 1.0)));
		if (rand(vec2(quadro, 73.0)) < fv * 0.6) {
			cor = mix(cor, rand(vec2(quadro, 74.0)) > 0.5 ? vec3(0.02) : vec3(0.85, 0.8, 0.7), mancha * 0.8);
		}
		// o filme some e volta: luz tremendo e quadro queimando de vez em quando
		cor *= 1.0 - rand(vec2(quadro, 80.0)) * 0.35 * fv;
		if (rand(vec2(quadro, 81.0)) < fv * fv * 0.10) {
			cor = mix(cor, vec3(1.0, 0.92, 0.8), 0.55);
		}
		// linhas de bloco rasgado com cor separada
		cor = mix(cor, cor.gbr * 1.2, escorrega * 0.35);
	}
	float dist = distance(SCREEN_UV, vec2(0.5));
	cor *= mix(1.0, smoothstep(0.85, 0.25, dist), vignette);

	// --- mal contato por cima: chuvisco, barra escura, linhas e quedas de sinal
	float chuvisco = rand(floor(SCREEN_UV * vec2(480.0, 270.0)) + vec2(quadro * 1.31, quadro * 0.77));
	cor = mix(cor, vec3(chuvisco), mc * mc * 0.55 + rasgo * mc * 0.35);
	cor *= 1.0 - sombra_barra * 0.35 * mc;
	cor -= sin(SCREEN_UV.y * 700.0) * 0.03 * mc;
	if (rand(vec2(quadro, 9.1)) < mc * mc * 0.12) {
		cor *= 0.25;
	}

	COLOR = vec4(cor, 1.0);
}
