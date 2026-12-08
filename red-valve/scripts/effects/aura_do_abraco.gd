extends Node3D

## A AURA DO ABRAÇO (o fim do jogo): enquanto o Jimmy abraça o Jonny, uma
## magia gira em volta dos dois.
##
## (2026-12-07: "um efeito maior entre eles, sem aqueles círculos, mais magia
## girando em volta") Saíram os anéis de runa e o círculo do chão. Agora:
##   - um NÚCLEO de luz entre os dois, na altura do peito, respirando;
##   - três CORRENTES de luz (dourada, lilás e branca) subindo em espiral em
##     volta deles, cada uma pro seu lado e no seu ritmo — fios de pontinhos
##     que deixam um rastro;
##   - VÉUS: manchas de luz compridas e macias que dão a volta devagar;
##   - FAGULHAS subindo do chão em espiral, bem mais que antes.
## Tudo aditivo, em billboard e sem sombra (renderer mobile); uma luz só.
##
##     var a = AuraDoAbraco.new()
##     cena.add_child(a)
##     a.global_position = chao_entre_os_dois
##     a.acender(2.0)
##     ...
##     a.apagar(3.0)      # some e se apaga sozinha

const DOURADO := Color(1.0, 0.76, 0.38)
const LILAS := Color(0.78, 0.55, 1.0)
const BRANCO := Color(1.0, 0.95, 0.9)
const RAIO := 1.15
const ALTURA := 2.4
const FAGULHAS := 90
const CORRENTES := 3
const PONTOS_POR_CORRENTE := 34
const VEUS := 7

var _forca := 0.0
var _t := 0.0
var _textura: Texture2D
var _nucleo: MeshInstance3D
var _halo: MeshInstance3D
## [MeshInstance3D, material, cor] de cada peça, e os dados de movimento.
var _correntes: Array = []
var _veus: Array = []
var _fagulhas: Array = []
var _luz: OmniLight3D


func _ready() -> void:
	_textura = _disco_macio()
	_nucleo = _quad(0.9, BRANCO)
	_nucleo.position.y = 1.2
	_halo = _quad(2.6, DOURADO)
	_halo.position.y = 1.2
	var cores := [DOURADO, LILAS, BRANCO]
	for c in CORRENTES:
		var pontos: Array = []
		for i in PONTOS_POR_CORRENTE:
			var cabeca := 1.0 - float(i) / PONTOS_POR_CORRENTE
			var q := _quad(lerpf(0.04, 0.13, cabeca), cores[c])
			pontos.append([q, cabeca])
		_correntes.append({"pontos": pontos, "fase": TAU * c / CORRENTES, "lado": 1.0 if c % 2 == 0 else -1.0,
			"vel": 1.1 + 0.35 * c, "raio": RAIO * (1.05 - 0.12 * c)})
	for v in VEUS:
		var q := _quad(1.0, LILAS if v % 2 == 0 else DOURADO)
		q.scale = Vector3(1.6, 0.35, 1.0)
		_veus.append([q, randf() * TAU, randf_range(0.6, 1.8), randf_range(0.25, 0.5) * (1.0 if v % 2 == 0 else -1.0)])
	for i in FAGULHAS:
		var f := _quad(randf_range(0.03, 0.07), DOURADO if i % 3 != 0 else (LILAS if i % 2 == 0 else BRANCO))
		_fagulhas.append([f, randf() * TAU, randf_range(0.7, 1.35) * RAIO, randf_range(0.22, 0.5)])
	_luz = OmniLight3D.new()
	_luz.light_color = DOURADO
	_luz.omni_range = 5.0
	_luz.shadow_enabled = false
	_luz.position.y = 1.2
	_luz.light_energy = 0.0
	add_child(_luz)


func acender(dur: float) -> void:
	var t := create_tween()
	t.tween_property(self, "_forca", 1.0, dur).set_trans(Tween.TRANS_SINE)


func apagar(dur: float) -> void:
	var t := create_tween()
	t.tween_property(self, "_forca", 0.0, dur).set_trans(Tween.TRANS_SINE)
	t.tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	var f := _forca
	# o núcleo respira; o halo em volta, mais largo e mais fraco
	var resp := 0.85 + 0.15 * sin(_t * 1.7)
	_alfa(_nucleo, 0.75 * f * resp)
	_nucleo.scale = Vector3.ONE * (0.9 + 0.15 * sin(_t * 1.7))
	_alfa(_halo, 0.22 * f * resp)
	# as correntes: cada ponto é a cabeça da espiral num instante um pouco
	# atrás — o fio vira um rastro de luz
	for c in _correntes:
		var pontos: Array = c["pontos"]
		for i in pontos.size():
			var p: Array = pontos[i]
			var q := p[0] as MeshInstance3D
			var atras := float(i) * 0.035
			var tt := _t - atras
			var h := fposmod(tt * 0.16 + float(c["fase"]) / TAU, 1.0)
			var ang := float(c["fase"]) + tt * float(c["vel"]) * float(c["lado"]) + h * 4.0 * float(c["lado"])
			var r := float(c["raio"]) * (1.0 - 0.3 * h) * (1.0 + 0.06 * sin(tt * 2.1))
			q.position = Vector3(cos(ang) * r, 0.1 + h * ALTURA, sin(ang) * r)
			_alfa(q, f * float(p[1]) * sin(h * PI) * 0.95)
	for v in _veus:
		var q := v[0] as MeshInstance3D
		var ang := float(v[1]) + _t * float(v[3])
		q.position = Vector3(cos(ang) * RAIO * 1.25, float(v[2]) + sin(_t * 0.7 + float(v[1])) * 0.15, sin(ang) * RAIO * 1.25)
		_alfa(q, f * 0.18 * (0.6 + 0.4 * sin(_t * 1.3 + float(v[1]))))
	for i in _fagulhas.size():
		var d: Array = _fagulhas[i]
		var h := fposmod(_t * float(d[3]) + float(i) / FAGULHAS, 1.0)
		var ang := float(d[1]) + _t * (0.9 + float(d[3])) + h * 2.5
		var r := float(d[2]) * (1.0 - 0.4 * h)
		(d[0] as MeshInstance3D).position = Vector3(cos(ang) * r, h * ALTURA, sin(ang) * r)
		_alfa(d[0], f * sin(h * PI))
	_luz.light_energy = f * (1.3 + 0.25 * sin(_t * 2.3))


func _alfa(q: MeshInstance3D, a: float) -> void:
	var m := q.material_override as StandardMaterial3D
	m.albedo_color.a = clampf(a, 0.0, 1.0)


func _quad(tamanho: float, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tamanho
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.no_depth_test = false
	m.albedo_texture = _textura
	m.albedo_color = Color(cor, 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _disco_macio() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.55))
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	tx.width = 64
	tx.height = 64
	return tx
