extends Node3D

## O RAIO QUE TRAZ O INIMIGO (missão do Jonny, Capítulo 2): um raio cai do céu
## na frente de pra onde o Maycow anda, o chão fica queimando e, no clarão,
## o bicho já está lá.
##
## Tudo geométrico e aditivo (o renderer mobile não tem névoa volumétrica nem
## glow confiável): o raio são segmentos finos em zigue-zague com um galho ou
## dois, uma omni de clarão curta, uma mancha queimada no chão e o trovão.
##
##     RaioQueTraz.cair(pai, posicao_no_chao)   # devolve o nó; some sozinho
##
## O sinal `tocou` sai quando o raio encosta no chão — é a hora de pôr o
## inimigo ali.

signal tocou

const SOM_TROVAO := "res://assets/sounds/cenarios/trovao.ogg"
const ESTE := "res://scripts/effects/raio_que_traz.gd"
const ALTURA := 38.0
const COR := Color(0.78, 0.7, 1.0)
const DURACAO := 0.55

var _mat: StandardMaterial3D
var _luz: OmniLight3D
var _mancha: MeshInstance3D
## Só aquecendo (o `enemy_spawner` na entrada da cena): monta tudo minúsculo,
## sem som, tremor, poeira nem `tocou`, e some — os materiais do raio ficam
## prontos e o primeiro raio de verdade não engasga.
var _so_aquecer := false


static func aquecer(pai: Node, onde: Vector3) -> void:
	var r := (load(ESTE) as GDScript).new() as Node3D
	r.set("_so_aquecer", true)
	pai.add_child(r)
	r.global_position = onde
	r.scale = Vector3.ONE * 0.002
	r.call_deferred("_disparar")


static func cair(pai: Node, onde: Vector3) -> Node3D:
	var r := (load(ESTE) as GDScript).new() as Node3D
	pai.add_child(r)
	r.global_position = onde
	r.call_deferred("_disparar")
	return r


func _disparar() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = COR
	# o tronco e dois galhos
	var pontos := _zigue_zague(Vector3(randf_range(-3, 3), ALTURA, randf_range(-3, 3)), Vector3.ZERO, 16, 0.22)
	# os galhos saem do PRÓPRIO tronco e descem íngremes
	for i in 3:
		var de: Vector3 = pontos[randi_range(4, 10)]
		var para := de + Vector3(randf_range(-4, 4), -randf_range(9, 14), randf_range(-4, 4))
		_zigue_zague(de, para, 6, 0.08)
	_luz = OmniLight3D.new()
	_luz.light_color = COR
	_luz.light_energy = 16.0
	_luz.omni_range = 28.0
	_luz.position = Vector3(0, 2.0, 0)
	_luz.shadow_enabled = false
	add_child(_luz)
	_queimado()
	if _so_aquecer:
		_luz.light_energy = 0.0
		var fim := get_tree().create_timer(0.3, false)
		fim.timeout.connect(queue_free)
		return
	_poeira()
	_som()
	GlobalUtils.shake_camera(0.5, 0.45)
	GlobalUtils.vibrate_controller(null, 0.7, 0.6, 0.35)
	tocou.emit()
	# pisca duas vezes e apaga
	var tw := create_tween()
	tw.tween_property(_mat, "albedo_color:a", 0.15, 0.06)
	tw.tween_property(_mat, "albedo_color:a", 1.0, 0.05)
	tw.tween_property(_mat, "albedo_color:a", 0.0, DURACAO)
	var tl := create_tween()
	tl.tween_property(_luz, "light_energy", 0.0, DURACAO + 0.1)
	# a mancha queimada fica um pouco mais e esfria
	var tm := create_tween()
	tm.tween_interval(1.2)
	tm.tween_property(_mancha, "transparency", 1.0, 2.5)
	tm.tween_callback(queue_free)


func _zigue_zague(de: Vector3, ate: Vector3, passos: int, grossura: float) -> Array:
	var anterior := de
	var pontos: Array = [de]
	for i in range(1, passos + 1):
		var k := float(i) / passos
		var p := de.lerp(ate, k)
		if i < passos:
			var desvio := (1.0 - k * 0.6) * 0.9
			p += Vector3(randf_range(-desvio, desvio), 0.0, randf_range(-desvio, desvio))
		_segmento(anterior, p, grossura * (1.0 - k * 0.4))
		anterior = p
		pontos.append(p)
	return pontos


func _segmento(a: Vector3, b: Vector3, grossura: float) -> void:
	var comp := a.distance_to(b)
	if comp < 0.01:
		return
	var m := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(grossura, comp, grossura)
	m.mesh = caixa
	m.material_override = _mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	var eixo := (b - a) / comp
	var lado := eixo.cross(Vector3.RIGHT)
	if lado.length() < 0.1:
		lado = eixo.cross(Vector3.FORWARD)
	lado = lado.normalized()
	m.transform = Transform3D(Basis(lado, eixo, lado.cross(eixo)).orthonormalized(), (a + b) * 0.5)
	# o halo: a mesma caixa mais grossa e mais fraca
	var halo := MeshInstance3D.new()
	var c2 := BoxMesh.new()
	c2.size = Vector3(grossura * 5.0, comp, grossura * 5.0)
	halo.mesh = c2
	var mh := _mat.duplicate() as StandardMaterial3D
	mh.albedo_color = Color(COR.r, COR.g, COR.b, 0.3)
	halo.material_override = mh
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(halo)
	var th := create_tween()
	th.tween_property(mh, "albedo_color:a", 0.0, DURACAO + 0.1)


## A POEIRA (2026-12-05): o raio estoura o chão e a nuvem sobe em volta de
## onde o inimigo aparece; baixa devagar e o revela.
const Poeira := preload("res://scripts/effects/poeira_drizzi.gd")

func _poeira() -> void:
	var pai := get_parent()
	if pai == null:
		return
	Poeira.estouro(pai, global_position, 1.5)
	var nuvem := Poeira.nuvem(pai, global_position + Vector3.UP * 0.2, 2.2, 2.6, 80)
	var t := get_tree().create_timer(1.1, false)
	t.timeout.connect(func() -> void:
		if is_instance_valid(nuvem):
			nuvem.call("assentar", 2.4))


func _queimado() -> void:
	_mancha = MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 1.3
	disco.bottom_radius = 1.3
	disco.height = 0.02
	disco.radial_segments = 20
	_mancha.mesh = disco
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.04, 0.03, 0.05, 0.85)
	_mancha.material_override = m
	_mancha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mancha.position = Vector3(0, 0.03, 0)
	add_child(_mancha)
	# o miolo em brasa
	var brasa := MeshInstance3D.new()
	var d2 := CylinderMesh.new()
	d2.top_radius = 0.45
	d2.bottom_radius = 0.45
	d2.height = 0.025
	brasa.mesh = d2
	var mb := StandardMaterial3D.new()
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mb.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mb.albedo_color = Color(0.7, 0.45, 1.0, 0.9)
	brasa.material_override = mb
	brasa.position = Vector3(0, 0.04, 0)
	add_child(brasa)
	var tb := create_tween()
	tb.tween_property(mb, "albedo_color:a", 0.0, 1.6)


func _som() -> void:
	if not ResourceLoader.exists(SOM_TROVAO):
		return
	var s := AudioStreamPlayer3D.new()
	s.stream = load(SOM_TROVAO)
	s.volume_db = 6.0
	s.unit_size = 25.0
	s.max_distance = 200.0
	add_child(s)
	s.play()
