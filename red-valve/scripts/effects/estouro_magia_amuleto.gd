extends Node3D

## O ESTOURO DA MAGIA DO AMULETO, quando a mão desce em cima dele (cutscene do
## amuleto quebrado). Tudo em 3D, em volta do ponto da pancada:
##
##   - um círculo de runas deitado no ar, abrindo e girando (circulo_magico);
##   - um segundo círculo, menor e inclinado, girando ao contrário;
##   - uma bolha de energia que estoura pra fora (só a borda brilha);
##   - estilhaços de cristal roxo voando em todas as direções, girando;
##   - raios curtos e tortos saindo do centro, piscando;
##   - faíscas (as leves que flutuam e as pesadas que caem) e um pulso de luz
##     roxa.
##
##     EstouroMagia.criar(pai, ponto, forca, camera)
##
## `forca` (1 = pancada comum, ~2 = a que racha) escala tudo. Some sozinho.

const CIRCULO := preload("res://shaders/effects/circulo_magico.gdshader")
const BOLHA := preload("res://shaders/effects/bolha_magica.gdshader")
const ROXO := Color(0.66, 0.36, 1.0)
const LILAS := Color(0.92, 0.8, 1.0)
const DURACAO := 0.9

var forca := 1.0
var camera: Node3D


static func criar(pai: Node, ponto: Vector3, forca_: float, camera_: Node3D) -> Node3D:
	var e = load("res://scripts/effects/estouro_magia_amuleto.gd").new()
	e.forca = forca_
	e.camera = camera_
	pai.add_child(e)
	e.global_position = ponto
	return e


func _ready() -> void:
	var f := forca
	var olhar := (camera.global_position - global_position).normalized() if camera else Vector3.BACK
	# deitado no ar, um pouco virado pra câmera (pra ler como círculo e não
	# como risco)
	var inclinado := Basis.looking_at(Vector3.UP.lerp(olhar, 0.35).normalized(), Vector3.FORWARD) \
		* Basis(Vector3.RIGHT, -PI * 0.5)
	_circulo(0.055 + 0.02 * f, inclinado, 1.0, 0.0)
	_circulo(0.035 + 0.012 * f, Basis.looking_at(olhar, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5)
		* Basis(Vector3.FORWARD, 0.5), -1.6, 0.08)
	_bolha(0.05 * f)
	_estilhacos(int(16 + 9 * f), 0.19 * f)
	for i in int(3 + 2 * f):
		_raio(0.05 + 0.06 * f * randf())
	_faiscas(int(70 * f))
	_faiscas_caindo(int(30 * f))
	var luz := OmniLight3D.new()
	luz.light_color = ROXO
	luz.omni_range = 1.2 + 0.4 * f
	luz.light_energy = 4.0 * f
	add_child(luz)
	create_tween().tween_property(luz, "light_energy", 0.0, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(DURACAO + 0.4).timeout.connect(queue_free)


func _circulo(raio: float, base: Basis, giro_total: float, atraso: float) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * raio * 2.0
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = CIRCULO
	mat.set_shader_parameter("cor", ROXO)
	mat.set_shader_parameter("cor_clara", LILAS)
	mat.set_shader_parameter("abre", 0.2)
	mat.set_shader_parameter("alfa", 0.0)
	m.material_override = mat
	add_child(m)
	m.basis = base
	m.scale = Vector3.ONE * 0.6
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("alfa", v), 0.0, 1.0, 0.06).set_delay(atraso)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("abre", v), 0.2, 1.0, 0.28) \
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT).set_delay(atraso)
	tw.tween_property(m, "scale", Vector3.ONE * 1.15, DURACAO).set_trans(Tween.TRANS_SINE).set_delay(atraso)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("giro", v), 0.0, giro_total, DURACAO).set_delay(atraso)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("alfa", v), 1.0, 0.0, 0.5) \
		.set_delay(atraso + DURACAO - 0.5)


func _bolha(raio: float) -> void:
	var m := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = raio
	esfera.height = raio * 2.0
	esfera.radial_segments = 24
	esfera.rings = 12
	m.mesh = esfera
	var mat := ShaderMaterial.new()
	mat.shader = BOLHA
	mat.set_shader_parameter("cor", ROXO)
	m.material_override = mat
	add_child(m)
	m.scale = Vector3.ONE * 0.3
	var tw := create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE * 2.2, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("alfa", v), 1.0, 0.0, 0.38)


## Cristais finos e compridos, emissivos, voando pra fora e girando.
func _estilhacos(quantos: int, alcance: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.85, 0.65, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var prisma := PrismMesh.new()
	prisma.size = Vector3(0.008, 0.033, 0.008)
	for i in quantos:
		var m := MeshInstance3D.new()
		m.mesh = prisma
		m.material_override = mat
		add_child(m)
		var dir := Vector3(randf_range(-1, 1), randf_range(-0.3, 1.0), randf_range(-1, 1)).normalized()
		m.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT) \
			* Basis(Vector3.RIGHT, -PI * 0.5)
		m.scale = Vector3.ONE * randf_range(0.6, 1.5)
		var ate := dir * alcance * randf_range(0.5, 1.25)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(m, "position", ate, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "rotation", m.rotation + Vector3(randf_range(-6, 6), randf_range(-6, 6), 0), 0.7)
		tw.tween_property(m, "scale", Vector3.ZERO, 0.4).set_delay(0.35)
	var some := create_tween()
	some.tween_property(mat, "albedo_color:a", 0.0, 0.65).set_delay(0.25)


## Um raio curto e torto saindo do centro: segmentos finos emendados, que
## piscam e somem.
func _raio(comprimento: float) -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = LILAS
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var dir := Vector3(randf_range(-1, 1), randf_range(-0.4, 1.0), randf_range(-1, 1)).normalized()
	var p := Vector3.ZERO
	var passos := 5
	for k in passos:
		var prox := p + (dir + Vector3(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6), randf_range(-0.6, 0.6))) \
			.normalized() * (comprimento / passos)
		var seg := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.0018, 0.0018, p.distance_to(prox))
		seg.mesh = caixa
		seg.material_override = mat
		raiz.add_child(seg)
		seg.position = (p + prox) * 0.5
		if p.distance_to(prox) > 0.0001:
			seg.basis = Basis.looking_at(prox - p, Vector3.UP if absf((prox - p).normalized().y) < 0.95 else Vector3.RIGHT)
		p = prox
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.2, 0.04)
	tw.tween_property(mat, "albedo_color:a", 1.0, 0.03)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)


func _faiscas(quantos: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = maxi(quantos, 4)
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.4 * forca
	p.initial_velocity_max = 1.3 * forca
	p.gravity = Vector3(0, -0.8, 0)
	p.damping_min = 1.0
	p.damping_max = 2.5
	var q := QuadMesh.new()
	q.size = Vector2(0.008, 0.008)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.mesh = q
	var cores := Gradient.new()
	cores.set_color(0, Color(1.0, 0.95, 1.0, 1.0))
	cores.set_color(1, Color(0.55, 0.2, 1.0, 0.0))
	p.color_ramp = cores
	add_child(p)
	p.emitting = true


## Faíscas mais pesadas, brancas e quentes, que espirram baixo e caem.
func _faiscas_caindo(quantos: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = maxi(quantos, 4)
	p.lifetime = 0.9
	p.explosiveness = 0.95
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = 0.6 * forca
	p.initial_velocity_max = 1.6 * forca
	p.gravity = Vector3(0, -4.5, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.006, 0.006)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.mesh = q
	var cores := Gradient.new()
	cores.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	cores.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 1.0), Color(0.95, 0.75, 1.0, 0.9),
		Color(0.5, 0.15, 0.9, 0.0)])
	p.color_ramp = cores
	add_child(p)
	p.emitting = true
