extends RefCounted

## AS OPÇÕES GRÁFICAS DA ABA VÍDEO (2026-12-07).
##
## Tudo aqui mexe só no que o renderizador Mobile aceita em tempo de execução
## — escala do 3D, upscaler, MSAA, antisserrilhado de tela, tamanho e filtro
## das sombras, LOD das malhas, VSync e limite de FPS — e nada exige reiniciar.
## O `SaveManager.apply_configs` chama `aplicar`; o menu de configurações lê
## `PRESETS` pra trocar tudo de uma vez quando o jogador escolhe Baixo/Médio/
## Alto/Ultra, e marca "personalizado" quando ele mexe numa opção avulsa.
##
## "Médio" é exatamente o jogo de antes destas opções (escala automática pela
## resolução, sombras 2048 duras, LOD 1), por isso é o padrão.

const CHAVES := ["escala_render", "upscaler", "msaa", "aa_tela", "sombras", "lod"]

const PRESETS := {
	"baixo": {"escala_render": 0.6, "upscaler": "fsr", "msaa": 0, "aa_tela": "off", "sombras": 0, "lod": 0},
	"medio": {"escala_render": -1.0, "upscaler": "bilinear", "msaa": 0, "aa_tela": "off", "sombras": 1, "lod": 1},
	"alto": {"escala_render": 1.0, "upscaler": "bilinear", "msaa": 2, "aa_tela": "fxaa", "sombras": 2, "lod": 2},
	"ultra": {"escala_render": 1.25, "upscaler": "bilinear", "msaa": 4, "aa_tela": "smaa", "sombras": 3, "lod": 3},
}
const ORDEM_PRESETS := ["baixo", "medio", "alto", "ultra", "personalizado"]

## Escala do 3D: -1 = automática (a da resolução, como sempre foi).
const ESCALAS := [-1.0, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 1.25, 1.5]
const MSAAS := [0, 2, 4, 8]
const AAS := ["off", "fxaa", "smaa"]
const FPS := [0, 30, 60, 120, 144]

## Sombras: [atlas das luzes pontuais, atlas da direcional, filtro].
const SOMBRAS := [
	[1024, 1024, RenderingServer.SHADOW_QUALITY_HARD],
	[2048, 2048, RenderingServer.SHADOW_QUALITY_HARD],
	[4096, 4096, RenderingServer.SHADOW_QUALITY_SOFT_LOW],
	[8192, 4096, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM],
]
## LOD: limiar em pixels (mais alto = troca pra malha simples mais cedo).
const LODS := [3.0, 1.0, 0.75, 0.4]

const PADRAO := {
	"qualidade_grafica": "medio",
	"escala_render": -1.0,
	"upscaler": "bilinear",
	"msaa": 0,
	"aa_tela": "off",
	"sombras": 1,
	"lod": 1,
	"vsync": true,
	"limite_fps": 0,
	"mostrar_fps": false,
}

const ESCALA_DA_RESOLUCAO := {"720p": 0.5, "1080p": 1.0, "1440p": 1.5}


static func valor(config: Dictionary, chave: String) -> Variant:
	return config.get(chave, PADRAO[chave])


static func escala_3d(config: Dictionary) -> float:
	var e := float(valor(config, "escala_render"))
	if e <= 0.0:
		return float(ESCALA_DA_RESOLUCAO.get(String(config.get("resolution", "1080p")), 1.0))
	return e


## O preset que bate com as opções atuais ("personalizado" se nenhum bate).
static func preset_atual(config: Dictionary) -> String:
	for nome in PRESETS:
		var p: Dictionary = PRESETS[nome]
		var igual := true
		for k in CHAVES:
			var a: Variant = valor(config, k)
			var b: Variant = p[k]
			if typeof(b) == TYPE_STRING:
				igual = String(a) == String(b)
			else:
				igual = absf(float(a) - float(b)) < 0.001
			if not igual:
				break
		if igual:
			return nome
	return "personalizado"


static func aplicar_preset(config: Dictionary, nome: String) -> void:
	if not PRESETS.has(nome):
		config["qualidade_grafica"] = "personalizado"
		return
	var p: Dictionary = PRESETS[nome]
	for k in CHAVES:
		config[k] = p[k]
	config["qualidade_grafica"] = nome


static func aplicar(arvore: SceneTree, config: Dictionary) -> void:
	if arvore == null or arvore.root == null:
		return
	var raiz := arvore.root
	raiz.scaling_3d_scale = escala_3d(config)
	raiz.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if String(valor(config, "upscaler")) == "fsr" \
		else Viewport.SCALING_3D_MODE_BILINEAR
	match int(valor(config, "msaa")):
		2: raiz.msaa_3d = Viewport.MSAA_2X
		4: raiz.msaa_3d = Viewport.MSAA_4X
		8: raiz.msaa_3d = Viewport.MSAA_8X
		_: raiz.msaa_3d = Viewport.MSAA_DISABLED
	match String(valor(config, "aa_tela")):
		"fxaa": raiz.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		"smaa": raiz.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
		_: raiz.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	var s: Array = SOMBRAS[clampi(int(valor(config, "sombras")), 0, SOMBRAS.size() - 1)]
	raiz.positional_shadow_atlas_size = int(s[0])
	RenderingServer.directional_shadow_atlas_set_size(int(s[1]), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(int(s[2]) as RenderingServer.ShadowQuality)
	RenderingServer.positional_soft_shadow_filter_set_quality(int(s[2]) as RenderingServer.ShadowQuality)
	raiz.mesh_lod_threshold = float(LODS[clampi(int(valor(config, "lod")), 0, LODS.size() - 1)])
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(valor(config, "vsync"))
		else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(valor(config, "limite_fps"))


## O contador de FPS no canto (opção "Mostrar FPS").
class ContadorFps extends Label:
	var _t := 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		position = Vector2(14, 8)
		add_theme_font_size_override("font_size", 20)
		add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
		add_theme_color_override("font_outline_color", Color(0, 0, 0))
		add_theme_constant_override("outline_size", 6)

	func _process(delta: float) -> void:
		_t -= delta
		if _t <= 0.0:
			_t = 0.25
			text = "%d FPS" % roundi(Engine.get_frames_per_second())
