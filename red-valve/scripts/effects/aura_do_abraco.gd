extends Node3D

## A AURA DO ABRAÇO (o fim do jogo, 2026-12-06): enquanto o Jimmy abraça o
## Jonny, uma magia gira em volta dos dois — três anéis de runa em alturas
## diferentes, cada um girando pro seu lado, um círculo no chão, e fagulhas
## douradas e lilases subindo em espiral. Uma luz quente e baixa por dentro.
## Tudo aditivo e sem sombra (renderer mobile: sem bloom nem névoa).
##
##     var a = AuraDoAbraco.new()
##     cena.add_child(a)
##     a.global_position = chao_entre_os_dois
##     a.acender(2.0)
##     ...
##     a.apagar(3.0)      # some e se apaga sozinha

const DOURADO := Color(1.0, 0.76, 0.38)
const LILAS := Color(0.78, 0.55, 1.0)
const FAGULHAS := 36
const RAIO := 1.15
const ALTURA := 2.3

var _forca := 0.0:
	set(v):
		_forca = v
		_pintar()
var _aneis: Array[MeshInstance3D] = []
var _chao: MeshInstance3D
var _fagulhas: Array[MeshInstance3D] = []
var _dados: Array[Vector3] = []   # fase, raio, velocidade de subida
var _luz: OmniLight3D
var _t := 0.0


func _ready() -> void:
	for i in 3:
		var anel := _peca(_torus(0.965), DOURADO if i != 1 else LILAS)
		anel.position.y = 0.25 + 0.75 * i
		anel.scale = Vector3.ONE * (RAIO * (1.12 - 0.1 * i))
		_aneis.append(anel)
	_chao = _peca(_torus(0.9), DOURADO)
	_chao.position.y = 0.03
	_chao.scale = Vector3(RAIO * 1.35, 0.15, RAIO * 1.35)
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 8
	esfera.rings = 4
	for i in FAGULHAS:
		var f := _peca(esfera, DOURADO if i % 3 != 0 else LILAS)
		f.scale = Vector3.ONE * randf_range(0.025, 0.05)
		_fagulhas.append(f)
		_dados.append(Vector3(randf() * TAU, randf_range(0.75, 1.25) * RAIO, randf_range(0.25, 0.5)))
	_luz = OmniLight3D.new()
	_luz.light_color = DOURADO
	_luz.omni_range = 4.5
	_luz.shadow_enabled = false
	_luz.position.y = 1.2
	add_child(_luz)
	_pintar()


func acender(dur: float) -> void:
	var t := create_tween()
	t.tween_property(self, "_forca", 1.0, dur).set_trans(Tween.TRANS_SINE)


func apagar(dur: float) -> void:
	var t := create_tween()
	t.tween_property(self, "_forca", 0.0, dur).set_trans(Tween.TRANS_SINE)
	t.tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	for i in _aneis.size():
		var anel := _aneis[i]
		var lado := 1.0 if i % 2 == 0 else -1.0
		anel.rotation = Vector3(sin(_t * 0.5 + i) * 0.12, _t * (0.6 + 0.25 * i) * lado, cos(_t * 0.4 + i) * 0.12)
		anel.position.y = 0.25 + 0.75 * i + sin(_t * 0.9 + i * 1.7) * 0.06
	_chao.rotation.y = -_t * 0.25
	for i in _fagulhas.size():
		var d := _dados[i]
		# sobe em espiral e volta pro chão quando passa da altura
		var h := fposmod(_t * d.z + float(i) / FAGULHAS, 1.0)
		var ang := d.x + _t * (0.8 + d.z) + h * 2.0
		var r := d.y * (1.0 - 0.35 * h)
		_fagulhas[i].position = Vector3(cos(ang) * r, h * ALTURA, sin(ang) * r)
		var m := _fagulhas[i].material_override as StandardMaterial3D
		m.albedo_color.a = _forca * sin(h * PI)
	_luz.light_energy = _forca * (1.1 + 0.15 * sin(_t * 2.3))


func _pintar() -> void:
	for anel in _aneis:
		(anel.material_override as StandardMaterial3D).albedo_color.a = 0.55 * _forca
	if _chao:
		(_chao.material_override as StandardMaterial3D).albedo_color.a = 0.4 * _forca
	if _luz:
		_luz.light_energy = _forca


func _torus(dentro: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = dentro
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 6
	return t


func _peca(malha: Mesh, cor: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(cor, 0.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi
