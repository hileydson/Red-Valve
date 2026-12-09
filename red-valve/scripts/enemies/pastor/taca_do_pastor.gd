extends Node3D

## A TAÇA DO PASTOR: de metal velho, cheia de sangue até a borda. Ele a segura
## na mão esquerda no trono; na cutscene ergue de leve e joga no chão olhando
## pro Maycow — ela gira no ar, bate, amassa, os cacos voam e o sangue espirra.
##
## Feita por código (perfil girado): não há taça nos assets.
##
##   seguir(pose)      cola na mão esquerda dele a cada quadro
##   arremessar(ate)   larga a mão e voa num arco até `ate`; quebra lá

const Sangue := preload("res://scripts/enemies/lekrosos/lekroso_sangue.gd")
const SOM_QUEBRA := "res://assets/sounds/pastor/taca_quebra.ogg"
## O perfil (raio, altura) em metros, de baixo pra cima: pé, haste com nó, bojo.
const PERFIL := [
	[0.0, 0.0], [0.075, 0.0], [0.075, 0.012], [0.05, 0.022], [0.02, 0.035],
	[0.016, 0.07], [0.03, 0.09], [0.016, 0.11], [0.018, 0.13], [0.045, 0.15],
	[0.07, 0.19], [0.082, 0.24], [0.085, 0.27], [0.078, 0.272],
]
## Onde o sangue fica (o nível dentro do bojo).
const NIVEL := 0.255
## O pé da taça em relação ao osso da mão esquerda, no espaço da mão (metros).
const ENCAIXE_NA_MAO := Vector3(0.073, 0.035, 0.039)

var pose = null
var _voando := false
var _metal: StandardMaterial3D


func _ready() -> void:
	_metal = StandardMaterial3D.new()
	_metal.albedo_color = Color(0.5, 0.38, 0.16)
	_metal.metallic = 0.9
	_metal.roughness = 0.38
	_metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	var corpo := MeshInstance3D.new()
	corpo.name = "corpo"
	corpo.mesh = _torno(PERFIL, 24)
	corpo.material_override = _metal
	add_child(corpo)
	var sangue := MeshInstance3D.new()
	sangue.name = "sangue"
	var disco := CylinderMesh.new()
	disco.top_radius = 0.079
	disco.bottom_radius = 0.075
	disco.height = 0.004
	disco.radial_segments = 24
	sangue.mesh = disco
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.32, 0.0, 0.02)
	ms.roughness = 0.15
	ms.metallic_specular = 0.8
	sangue.material_override = ms
	sangue.position.y = NIVEL
	add_child(sangue)


func _process(_delta: float) -> void:
	if _voando or pose == null:
		return
	var mao: Vector3 = pose.mao_esq_mundo
	if mao == Vector3.ZERO:
		return
	# em pé no punho: a haste passa por dentro dos dedos fechados, o bojo pra
	# cima. O encaixe é medido no giro da mão (2026-12-09: preso só ao pulso,
	# a haste ficava atrás dos dedos e o pé aparecia do lado de dentro).
	global_position = mao + pose.mao_esq_base * ENCAIXE_NA_MAO
	global_basis = Basis.IDENTITY


func seguir(p) -> void:
	pose = p


## Larga e voa num arco até `ate`, girando; bate, amassa e espirra.
func arremessar(ate: Vector3, duracao: float = 0.55) -> void:
	_voando = true
	var de := global_position
	var giro := Vector3(randf_range(6.0, 9.0), randf_range(-2.0, 2.0), randf_range(3.0, 5.0))
	var t := 0.0
	while t < duracao and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()
		var k := clampf(t / duracao, 0.0, 1.0)
		global_position = de.lerp(ate, k) + Vector3.UP * 0.6 * 4.0 * k * (1.0 - k)
		rotate(giro.normalized(), giro.length() * get_process_delta_time())
		# o sangue sai da taça no caminho
		if randf() < 0.5:
			var c = Sangue.chao(get_world_3d(), global_position, 4.0)
			if c:
				Sangue.mancha(get_tree(), c["position"], c["normal"], randf_range(0.12, 0.25), "gota", 60.0)
	_quebrar(ate)


func _quebrar(onde: Vector3) -> void:
	var cena := get_tree().current_scene
	if ResourceLoader.exists(SOM_QUEBRA):
		var a := AudioStreamPlayer3D.new()
		a.stream = load(SOM_QUEBRA)
		a.volume_db = 4.0
		a.unit_size = 8.0
		cena.add_child(a)
		a.global_position = onde
		a.play()
		a.finished.connect(a.queue_free)
	Sangue.estouro(cena, onde + Vector3.UP * 0.1, Vector3.UP + Vector3(randf_range(-0.3, 0.3), 0.0, 0.4), 1.2)
	var c = Sangue.chao(get_world_3d(), onde + Vector3.UP * 0.5, 3.0)
	if c:
		Sangue.mancha(get_tree(), c["position"], c["normal"], 1.4, "poca", 90.0)
		for i in 6:
			var p: Vector3 = c["position"] + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
			Sangue.mancha(get_tree(), p, c["normal"], randf_range(0.2, 0.5), "respingo", 90.0)
	# os cacos de metal amassado
	var prisma := PrismMesh.new()
	prisma.size = Vector3(0.05, 0.03, 0.012)
	for i in 9:
		var caco := MeshInstance3D.new()
		caco.mesh = prisma
		caco.material_override = _metal
		cena.add_child(caco)
		caco.global_position = onde + Vector3.UP * 0.08
		var dir := Vector3(randf_range(-1, 1), randf_range(0.6, 1.4), randf_range(-1, 1)).normalized()
		var ate := onde + Vector3(dir.x, 0.0, dir.z) * randf_range(0.5, 1.6)
		var tw := caco.create_tween().set_parallel(true)
		tw.tween_method(func(k: float) -> void:
			if is_instance_valid(caco):
				caco.global_position = (onde + Vector3.UP * 0.08).lerp(ate, k) + Vector3.UP * 0.5 * 4.0 * k * (1.0 - k), 0.0, 1.0, 0.5)
		tw.tween_property(caco, "rotation", Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), 0.5)
	# a taça amassada fica deitada onde caiu
	global_position = onde + Vector3.UP * 0.04
	global_basis = Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, randf() * TAU)
	scale = Vector3(1.0, 0.7, 1.0)
	var sangue := get_node_or_null("sangue")
	if sangue:
		sangue.visible = false


## Malha de torno: o perfil girado em `lados` fatias.
static func _torno(perfil: Array, lados: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in perfil.size() - 1:
		var r0 := float(perfil[i][0])
		var y0 := float(perfil[i][1])
		var r1 := float(perfil[i + 1][0])
		var y1 := float(perfil[i + 1][1])
		for j in lados:
			var a0 := TAU * j / lados
			var a1 := TAU * (j + 1) / lados
			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p10 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	return st.commit()
