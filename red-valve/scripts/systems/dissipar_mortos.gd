extends Node
## OS MORTOS SE DISSIPAM NO AR (2026-12-10).
##
## Todo inimigo comum, depois de terminar de cair, vira partículas que sobem e
## somem: a pele se desfaz em manchas (`dissolver_corpo.gd`, o da Dona Nice,
## com a borda em brasa fraca) e de cada osso sai uma nuvem de cinza e brasa
## que o ar leva embora.
##
## SÓ NA CIDADE, NAS ARENAS E NOS INFERNOS (2026-12-10, pedido do usuário):
## em lugar fechado (escola, porão, hospital, casas, igreja, capela...) o
## corpo cai e fica no chão. Ver `_mapa_que_dissipa`.
##
## Ficam de fora também:
##   - na arena, o ÚLTIMO a morrer (ele é o golpe final de cinema do
##     `battlefield.gd`);
##   - os chefes (têm morte e cutscene próprias);
##   - os infernos que já desintegram o corpo (`mortes_do_inferno.gd`).
##
## A espera e o efeito correm no relógio de verdade (ignoram `time_scale`): na
## câmera lenta do fim da arena a espera esticava 6,7x e a arena fechava antes
## de qualquer corpo sumir — só os lekrosos, que morrem em interior sem câmera
## lenta, eram vistos se desfazendo.
##
## Mora no GlobalUtils e vigia o grupo "enemies" como a `magia_por_abate.gd`.

const DissolverCorpo := preload("res://scripts/effects/dissolver_corpo.gd")

const CHEFES := ["dona_nice", "drizzi", "grizzolito", "leo_weak", "pastor"]
## Quanto cada um leva para terminar de cair (o som do corpo no chão).
const ESPERA_POR_SCRIPT := {
	"enemy.gd": 3.9, "zombie.gd": 3.9, "thecobalthusker.gd": 3.9,
	"folded_neighbor.gd": 2.9, "shadow_seraph.gd": 2.6, "lekroso.gd": 2.6,
	"criatura.gd": 1.8,
}
const ESPERA_PADRAO := 2.2
const DURACAO := 2.0
const PARTICULAS := 720
## Pedaço do caminho da cena que deixa dissipar (cidade, arenas, infernos e
## santuários das auras). O resto é interior: o corpo fica.
const MAPAS_QUE_DISSIPAM := ["/stage_1/", "/battlefield/", "/inferno", "/santuarios/"]

var _vistos := {}
var _relogio := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _physics_process(delta: float) -> void:
	_relogio -= delta
	if _relogio > 0.0:
		return
	_relogio = 0.4
	for e in get_tree().get_nodes_in_group("enemies"):
		# só o CORPO (membros e caixas de acerto também moram no grupo)
		if _vistos.has(e) or not (e is CharacterBody3D) or not e.has_signal("died"):
			continue
		_vistos[e] = true
		e.died.connect(_ao_morrer.bind(e), CONNECT_ONE_SHOT)
		e.tree_exited.connect(func() -> void: _vistos.erase(e), CONNECT_ONE_SHOT)


func _ao_morrer(e: Node) -> void:
	if not is_instance_valid(e) or not (e is Node3D):
		return
	var cena := get_tree().current_scene
	if cena == null or not cena.is_ancestor_of(e):
		return
	if not _mapa_que_dissipa(cena):
		return
	if get_tree().get_first_node_in_group("mortes_do_inferno") != null:
		return
	if _e_chefe(e):
		return
	if _ultimo_da_arena(e, cena):
		return
	_dissipar(e as Node3D)


func _mapa_que_dissipa(cena: Node) -> bool:
	var caminho := cena.scene_file_path
	for pedaco in MAPAS_QUE_DISSIPAM:
		if String(pedaco) in caminho:
			return true
	return false


func _e_chefe(e: Node) -> bool:
	if e.is_in_group("chefe_drizzi"):
		return true
	var scr: Script = e.get_script()
	var caminho := scr.resource_path if scr else ""
	for nome in CHEFES:
		if nome in caminho:
			return true
	return false


## Na arena o último corpo fica: é ele que cai na câmera lenta do fim.
func _ultimo_da_arena(e: Node, cena: Node) -> bool:
	if not "battlefield" in cena.scene_file_path:
		return false
	for outro in get_tree().get_nodes_in_group("enemies"):
		if outro == e or not (outro is CharacterBody3D) or not cena.is_ancestor_of(outro):
			continue
		if "dead" in outro and not outro.dead:
			return false
	return true


func _espera(e: Node) -> float:
	var scr: Script = e.get_script()
	var nome := (scr.resource_path.get_file() if scr else "")
	return float(ESPERA_POR_SCRIPT.get(nome, ESPERA_PADRAO))


# ------------------------------------------------------------- dissipar
func _dissipar(e: Node3D) -> void:
	await get_tree().create_timer(_espera(e), false, false, true).timeout
	if not is_instance_valid(e) or not e.is_inside_tree() or not e.is_visible_in_tree():
		return
	# a raiz de embrulho (zumbi, vizinho, sombras) some junto
	var raiz: Node3D = e
	var pai := e.get_parent()
	if pai is Node3D and pai != get_tree().current_scene and pai.get_child_count() == 1:
		raiz = pai as Node3D

	_particulas(e)
	var t := e.create_tween()
	t.set_ignore_time_scale(true)
	if "_dissolver" in e:
		# a criatura já tem o dissolver dela: só adianta o relógio
		t.tween_property(e, "_dissolver", 1.0, DURACAO)
	else:
		var corpo = DissolverCorpo.vestir(e)
		corpo.parametro("cor_borda", Color(0.85, 0.22, 0.12, 1.0))
		corpo.parametro("brilho_borda", 3.0)
		corpo.parametro("borda", 0.05)
		t.tween_method(func(k: float) -> void: corpo.parametro("dissolver", k),
			0.0, 1.0, DURACAO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	# esconde (não apaga): cada inimigo ainda tem timers da própria morte
	# rodando, e eles terminam sozinhos sem achar o corpo no meio do caminho
	t.tween_callback(func() -> void:
		if is_instance_valid(raiz):
			raiz.visible = false
		if is_instance_valid(e):
			(e as CollisionObject3D).collision_layer = 0
			(e as CollisionObject3D).collision_mask = 0)


## Pontos do corpo do jeito que ele está caído: ao longo de cada osso
## (pai -> filho); sem esqueleto, dentro da caixa das malhas.
func _pontos(e: Node3D) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var esqueletos := e.find_children("*", "Skeleton3D", true, false)
	for sk in esqueletos:
		var s := sk as Skeleton3D
		if not s.is_visible_in_tree():
			continue
		for i in s.get_bone_count():
			var pai := s.get_bone_parent(i)
			if pai < 0:
				continue
			var a := s.global_transform * s.get_bone_global_pose(pai).origin
			var b := s.global_transform * s.get_bone_global_pose(i).origin
			var comp := a.distance_to(b)
			if comp < 0.02 or comp > 1.5:
				continue
			var n := clampi(int(comp / 0.05), 1, 14)
			for k in n:
				var p := a.lerp(b, randf())
				pts.append(p + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(0.02, 0.14))
	if pts.size() < 24:
		var caixa := AABB()
		var tem := false
		for m in e.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			var g := mi.global_transform * mi.get_aabb()
			caixa = g if not tem else caixa.merge(g)
			tem = true
		if not tem:
			caixa = AABB(e.global_position + Vector3(-0.4, 0.0, -0.4), Vector3(0.8, 1.7, 0.8))
		for k in 200:
			pts.append(caixa.position + Vector3(randf(), randf(), randf()) * caixa.size)
	return pts


func _particulas(e: Node3D) -> void:
	var cena := get_tree().current_scene
	var pts := _pontos(e)
	if pts.is_empty():
		return
	var origem := e.global_position
	# os pontos viram uma textura (um texel por ponto), relativa ao nó
	var largura := mini(pts.size(), 2048)
	var img := Image.create(largura, 1, false, Image.FORMAT_RGBF)
	for i in largura:
		var p := pts[i * pts.size() / largura] - origem
		img.set_pixel(i, 0, Color(p.x, p.y, p.z))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINTS
	pm.emission_point_texture = ImageTexture.create_from_image(img)
	pm.emission_point_count = largura
	pm.direction = Vector3.UP
	pm.spread = 70.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.7
	pm.gravity = Vector3(0.0, 0.9, 0.0)
	pm.damping_min = 0.3
	pm.damping_max = 0.8
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.6
	pm.turbulence_noise_scale = 2.4
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.18
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.4))
	curva.add_point(Vector2(0.15, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curva
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.12, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(0.9, 0.3, 0.16, 1.0),      # brasa
		Color(0.32, 0.06, 0.05, 0.95),   # carne escura
		Color(0.2, 0.18, 0.18, 0.7),     # cinza
		Color(0.14, 0.13, 0.13, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt

	var quad := QuadMesh.new()
	quad.size = Vector2(0.1, 0.1)
	var mat := StandardMaterial3D.new()
	# pontinho redondo de borda macia (quadrado cheio parecia confete)
	var ponto := GradientTexture2D.new()
	ponto.width = 32
	ponto.height = 32
	ponto.fill = GradientTexture2D.FILL_RADIAL
	ponto.fill_from = Vector2(0.5, 0.5)
	ponto.fill_to = Vector2(1.0, 0.5)
	var gp_ponto := Gradient.new()
	gp_ponto.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	ponto.gradient = gp_ponto
	mat.albedo_texture = ponto
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	quad.material = mat

	var gp := GPUParticles3D.new()
	gp.amount = PARTICULAS
	gp.lifetime = 1.8
	gp.randomness = 0.5
	gp.process_material = pm
	gp.draw_pass_1 = quad
	gp.local_coords = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 8, 8))
	cena.add_child(gp)
	gp.global_position = origem
	gp.emitting = true
	# solta durante a dissolução, depois deixa as últimas subirem
	get_tree().create_timer(DURACAO * 0.85, false, false, true).timeout.connect(func() -> void:
		if is_instance_valid(gp):
			gp.emitting = false)
	get_tree().create_timer(DURACAO + gp.lifetime + 0.3, false, false, true).timeout.connect(func() -> void:
		if is_instance_valid(gp):
			gp.queue_free())
