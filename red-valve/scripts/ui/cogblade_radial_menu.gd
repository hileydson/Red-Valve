extends Control

# Menu radial de escolha dos poderes da Cogblade (estilo dos plasmids do BioShock).
# Os poderes aparecem em círculo e a seleção é feita apontando o analógico
# esquerdo (ou movendo o mouse) na direção da opção desejada. Quem instancia é o
# PlayerCogbladeMenu, que também executa o poder ao soltar o botão.
# Cada poder aparece como o AMULETO com a aura da cor dele em volta (a cor da
# chama que liberou o poder) e o nome embaixo.

# Cada opção: { "id": String, "name": String, "desc": String, "enabled": bool,
# "cor": Color } — e, na roda de ARMAS (`player_armas_menu.gd`, 2026-12-06),
# "icon": Texture2D (o ícone daquela opção no lugar do amuleto) e "atual": bool
# (a que está na mão ganha um anel branco).
var options: Array = []
## O texto do meio quando nada está apontado, e o do círculo vazio (vazios =
## os de sempre da cogblade).
var titulo_centro: String = ""
var vazio_txt: String = ""
var selected: int = -1
var icon_texture: Texture2D = null
# Direção apontada pelo jogador (coordenadas de tela, Y para baixo)
var point_dir: Vector2 = Vector2.ZERO

var radius: float = 265.0
var option_radius: float = 78.0

var _font: Font = null
# Disco suave (branco no meio, transparente na borda): pintado com a cor do
# poder, é o brilho e as línguas de fogo da aura.
var _brilho: Texture2D = null
var _appear: float = 0.0
var _time: float = 0.0
var _last_ms: int = 0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# O menu roda com o jogo em câmera lenta extrema, então a animação usa
	# tempo real (ticks) em vez do delta escalado pelo Engine.time_scale.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_ms = Time.get_ticks_msec()
	
	var font_path := "res://assets/fonts/Montserrat-ExtraBold.ttf"
	if ResourceLoader.exists(font_path):
		_font = load(font_path)
	else:
		_font = ThemeDB.fallback_font
	var disco := GradientTexture2D.new()
	disco.fill = GradientTexture2D.FILL_RADIAL
	disco.fill_from = Vector2(0.5, 0.5)
	disco.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	disco.gradient = g
	disco.width = 128
	disco.height = 128
	_brilho = disco

func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var real_delta: float = float(now - _last_ms) / 1000.0
	_last_ms = now
	
	_time += real_delta
	_appear = minf(1.0, _appear + real_delta * 6.0)
	queue_redraw()

# Fecha com uma pequena saída (quem chama libera o nó depois)
func fade_out() -> void:
	set_process(false)
	var t := create_tween()
	t.set_ignore_time_scale(true)
	t.tween_property(self, "modulate:a", 0.0, 0.12)

func _draw() -> void:
	var vp := get_viewport_rect().size
	var center := vp * 0.5
	var appear := ease(_appear, 0.35)
	var r := radius * lerpf(0.75, 1.0, appear)
	
	# Escurece a tela por trás do menu
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.0, 0.0, 0.0, 0.45 * appear))
	# Disco central e anel guia
	draw_circle(center, r + option_radius * 1.15, Color(0.02, 0.03, 0.05, 0.45 * appear))
	draw_arc(center, r, 0.0, TAU, 128, Color(0.55, 0.85, 1.0, 0.22 * appear), 3.0, true)
	
	# Nenhum poder liberado ainda: só o anel, e o aviso no meio
	if options.is_empty():
		_texto_central(center, vazio_txt if vazio_txt != "" else tr("COGBLADE_SEM_PODERES"), appear)
		return
	
	var count := options.size()
	var sector := TAU / float(count)
	
	# Agulha apontando para onde o jogador está mirando
	if point_dir.length() > 0.05:
		var nd := point_dir.normalized()
		draw_line(center + nd * 36.0, center + nd * (r - option_radius * 0.6),
			Color(1.0, 0.85, 0.4, 0.55 * appear), 4.0, true)
	
	for i in range(count):
		var opt: Dictionary = options[i]
		var enabled: bool = bool(opt.get("enabled", true))
		var is_sel: bool = (i == selected)
		var ang: float = -PI * 0.5 + float(i) * sector
		var pos: Vector2 = center + Vector2(cos(ang), sin(ang)) * r
		
		var base_col := Color(0.55, 0.85, 1.0)
		if not enabled:
			base_col = Color(0.45, 0.45, 0.48)
		elif is_sel:
			base_col = Color(1.0, 0.35, 0.3)
		
		var pulse: float = 1.0
		if is_sel and enabled:
			pulse = 1.0 + sin(_time * 9.0) * 0.045
		var orad: float = option_radius * (1.18 if is_sel else 1.0) * pulse * lerpf(0.6, 1.0, appear)
		
		# Fatia destacada da opção selecionada
		if is_sel:
			var pts := PackedVector2Array()
			pts.append(center)
			var a0: float = ang - sector * 0.5
			for k in range(17):
				var aa: float = a0 + sector * (float(k) / 16.0)
				pts.append(center + Vector2(cos(aa), sin(aa)) * (r + orad))
			draw_colored_polygon(pts, Color(base_col.r, base_col.g, base_col.b, 0.13 * appear))
		
		# Base do ícone
		draw_circle(pos, orad, Color(0.04, 0.05, 0.07, 0.85 * appear))
		draw_arc(pos, orad, 0.0, TAU, 64, Color(base_col.r, base_col.g, base_col.b, (0.95 if is_sel else 0.5) * appear), (6.0 if is_sel else 3.0), true)
		
		# A aura do amuleto, da cor do poder
		var cor: Color = opt.get("cor", Color(0.62, 0.28, 1.0))
		_desenhar_aura(pos, orad, cor, i, (1.0 if enabled else 0.3) * appear, is_sel and enabled)
		
		# A que está na mão (roda de armas): um anel branco por fora
		if bool(opt.get("atual", false)):
			draw_arc(pos, orad + 9.0, 0.0, TAU, 64, Color(1, 1, 1, 0.85 * appear), 2.5, true)

		# O amuleto (ou o ícone da opção, na roda de armas)
		var tex: Texture2D = opt.get("icon", icon_texture)
		if tex:
			var isize: float = orad * 1.4
			var rect := Rect2(pos - Vector2(isize, isize) * 0.5, Vector2(isize, isize))
			var icol := Color(1, 1, 1, (1.0 if enabled else 0.35) * appear)
			if is_sel and enabled: icol = Color(1.0, 0.95, 0.9, appear)
			draw_texture_rect(tex, rect, false, icol)
		
		# Nome do poder abaixo do amuleto, na cor da aura
		var name_col := cor.lerp(Color.WHITE, 0.55 if is_sel else 0.3)
		if not enabled:
			name_col = base_col
		var name_txt: String = str(opt.get("name", ""))
		var fsize: int = 28 if is_sel else 24
		var tw: float = _font.get_string_size(name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		var tpos := pos + Vector2(-tw * 0.5, orad + 36.0)
		draw_string_outline(_font, tpos, name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 7, Color(0, 0, 0, 0.9 * appear))
		draw_string(_font, tpos, name_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize,
			Color(name_col.r, name_col.g, name_col.b, (1.0 if enabled else 0.5) * appear))
	
	# Descrição da opção apontada, no centro do círculo
	var center_txt := titulo_centro if titulo_centro != "" else "ESCOLHA UM PODER"
	if selected >= 0 and selected < count:
		center_txt = str(options[selected].get("desc", ""))
	_texto_central(center, center_txt, appear)

# O brilho em volta do amuleto e as línguas de fogo subindo pela borda dele,
# tudo da cor do poder. `semente` desencontra as chamas de um ícone pro outro.
func _desenhar_aura(pos: Vector2, orad: float, cor: Color, semente: int, alfa: float, viva: bool) -> void:
	if _brilho == null or alfa <= 0.0:
		return
	var respira: float = 1.0 + sin(_time * 3.1 + float(semente) * 1.7) * 0.06
	var forca: float = 1.25 if viva else 1.0
	# o halo largo e o miolo claro atrás do amuleto
	var halo: float = orad * 2.05 * respira
	draw_texture_rect(_brilho, Rect2(pos - Vector2(halo, halo) * 0.5, Vector2(halo, halo)), false,
		Color(cor.r, cor.g, cor.b, 0.7 * alfa * forca))
	var miolo: float = orad * 1.15 * respira
	var clara := cor.lerp(Color.WHITE, 0.45)
	draw_texture_rect(_brilho, Rect2(pos - Vector2(miolo, miolo) * 0.5, Vector2(miolo, miolo)), false,
		Color(clara.r, clara.g, clara.b, 0.5 * alfa * forca))
	# as línguas: nascem na borda do amuleto, sobem, encolhem e somem
	var n: int = 16
	for k in range(n):
		var fase: float = fposmod(_time * 0.9 + float(k) / float(n) * 2.3 + float(semente) * 0.37, 1.0)
		var ang: float = float(k) / float(n) * TAU + sin(_time * 0.7 + float(k)) * 0.15
		var base := pos + Vector2(cos(ang), sin(ang) * 0.92) * orad * 0.55
		var p := base + Vector2(sin(_time * 4.0 + float(k) * 2.1) * orad * 0.04, -fase * orad * 0.55)
		var tam: float = orad * (0.42 - fase * 0.3)
		var a: float = sin(fase * PI) * 0.75 * alfa * forca
		var c := cor.lerp(Color.WHITE, 0.25 * (1.0 - fase))
		draw_texture_rect(_brilho, Rect2(p - Vector2(tam, tam) * 0.5, Vector2(tam, tam)), false,
			Color(c.r, c.g, c.b, a))

func _texto_central(center: Vector2, center_txt: String, appear: float) -> void:
	var cw: float = _font.get_string_size(center_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var cpos := center + Vector2(-cw * 0.5, 8.0)
	draw_string_outline(_font, cpos, center_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 7, Color(0, 0, 0, 0.9 * appear))
	draw_string(_font, cpos, center_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1, 0.9 * appear))
