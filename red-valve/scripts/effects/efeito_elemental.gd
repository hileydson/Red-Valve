extends Node

## O ELEMENTO DA AURA PEGANDO NO INIMIGO (2026-12-10, `auras_das_armas.gd`).
##
## Mora como filho do corpo do inimigo enquanto o efeito dura (um por
## elemento; acertar de novo renova):
##
##   fogo   pega fogo: chamas saindo do corpo, a pele acesa em laranja e o
##          fogo morde de novo a cada QUEIMA_A_CADA segundos (QUEIMA do dano
##          da bala por mordida);
##   gelo   congela: cacos de gelo no impacto, névoa fria, a pele azul e o
##          corpo LENTO (o passo dele encolhe — ver `_physics_process`);
##   luz    choque: raios em volta do corpo, a pele pisca branco-amarela, o
##          corpo TRAVA um instante e o raio pula pro inimigo mais perto.
##
## O "lento" e o "trava" não mexem na IA de ninguém: este nó roda a física
## DEPOIS do corpo (prioridade maior) e devolve parte do passo que ele deu.
## Serve pra qualquer inimigo, sem um script saber do outro.

const SHADER := preload("res://shaders/effects/aura_elemental.gdshader")
const ESTE := "res://scripts/effects/efeito_elemental.gd"

const DURACAO := {"fogo": 3.2, "gelo": 3.5, "luz": 0.9}
const QUEIMA := 0.1
const QUEIMA_A_CADA := 0.8
## Quanto do passo ele perde (1 = parado).
const LENTO_GELO := 0.55
const TRAVA_CHOQUE := 0.92
const PULO_DO_RAIO := 6.0
const RAIO_NO_VIZINHO := 0.5

var aura := ""
var dano := 0
var _corpo: Node3D
var _resta := 0.0
var _mordida := 0.0
var _antes := Vector3.INF
var _malhas: Array = []
var _overlays_antes: Array = []
var _mat: ShaderMaterial
var _particulas: CPUParticles3D
var _luz: OmniLight3D
var _raios: MeshInstance3D
var _raio_vizinho := {}   # o arco pro vizinho: {"alvo": Node3D, "resta": float}


## Aplica (ou renova) o elemento no corpo.
static func aplicar(corpo: Node, qual: String, dano_da_bala: int, ponto: Vector3) -> void:
	if not (corpo is Node3D):
		return
	var nome := "efeito_" + qual
	var e = corpo.get_node_or_null(nome)
	if e == null:
		e = (load(ESTE) as GDScript).new()
		e.name = nome
		e.aura = qual
		e.dano = dano_da_bala
		corpo.add_child(e)
	else:
		e.dano = maxi(e.dano, dano_da_bala)
	e.renovar(ponto)


func _ready() -> void:
	_corpo = get_parent() as Node3D
	process_physics_priority = _corpo.process_physics_priority + 50
	_vestir()
	_montar_particulas()
	_luz = OmniLight3D.new()
	_luz.light_color = _cor()
	_luz.omni_range = 3.5
	_luz.light_energy = 1.6
	_luz.position = Vector3.UP * 1.1
	add_child(_luz)
	if aura == "luz":
		_raios = MeshInstance3D.new()
		_raios.mesh = ImmediateMesh.new()
		_raios.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_raios.top_level = true
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(1.0, 0.97, 0.7)
		m.no_depth_test = true
		_raios.material_override = m
		add_child(_raios)


func _cor() -> Color:
	var d: Dictionary = {"fogo": Color(1.0, 0.42, 0.08), "gelo": Color(0.35, 0.8, 1.0), "luz": Color(1.0, 0.92, 0.35)}
	return d.get(aura, Color.WHITE)


func renovar(ponto: Vector3) -> void:
	_resta = DURACAO.get(aura, 2.0)
	_estouro(ponto)
	if aura == "luz":
		_pular_pro_vizinho()


# ------------------------------------------------------------------ visual
func _vestir() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("cor", _cor())
	_mat.set_shader_parameter("tipo", ["fogo", "gelo", "luz"].find(aura))
	_mat.set_shader_parameter("intensidade", 0.8)
	for m in _corpo.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.get_parent() == self:
			continue
		_malhas.append(mi)
		_overlays_antes.append(mi.material_overlay)
		mi.material_overlay = _mat


func _despir() -> void:
	for i in _malhas.size():
		var mi = _malhas[i]
		if is_instance_valid(mi) and mi.material_overlay == _mat:
			mi.material_overlay = _overlays_antes[i]
	_malhas.clear()


func _montar_particulas() -> void:
	var p := CPUParticles3D.new()
	p.amount = 30 if aura == "fogo" else 20
	p.lifetime = 0.7 if aura == "fogo" else 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.3, 0.8, 0.3)
	p.position = Vector3.UP * 0.95
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0, 1.8, 0) if aura == "fogo" else (Vector3(0, -0.6, 0) if aura == "gelo" else Vector3.ZERO)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.0 if aura == "fogo" else 0.5
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.3))
	curva.add_point(Vector2(0.2, 1.0))
	curva.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = curva
	var grad := Gradient.new()
	match aura:
		"fogo":
			grad.colors = PackedColorArray([Color(1, 0.9, 0.4, 1), Color(1, 0.4, 0.05, 0.9), Color(0.3, 0.05, 0.0, 0.0)])
		"gelo":
			grad.colors = PackedColorArray([Color(0.9, 0.98, 1, 0.9), Color(0.5, 0.85, 1, 0.6), Color(0.6, 0.8, 1, 0.0)])
		_:
			grad.colors = PackedColorArray([Color(1, 1, 0.85, 1), Color(1, 0.9, 0.3, 0.8), Color(1, 0.9, 0.4, 0.0)])
	p.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07) if aura == "fogo" else Vector2(0.05, 0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	var ponto := GradientTexture2D.new()
	ponto.fill = GradientTexture2D.FILL_RADIAL
	ponto.fill_from = Vector2(0.5, 0.5)
	ponto.fill_to = Vector2(1.0, 0.5)
	var gp := Gradient.new()
	gp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	ponto.gradient = gp
	mat.albedo_texture = ponto
	q.material = mat
	p.mesh = q
	p.emitting = true
	add_child(p)
	_particulas = p


## O impacto: um punhado de faíscas/cacos/brasas no ponto do tiro.
func _estouro(ponto: Vector3) -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 18
	p.lifetime = 0.5
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -6.0, 0) if aura != "fogo" else Vector3(0, 1.0, 0)
	var b := BoxMesh.new()
	b.size = Vector3.ONE * (0.05 if aura == "gelo" else 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = _cor().lightened(0.3)
	b.material = m
	p.mesh = b
	cena.add_child(p)
	p.global_position = ponto
	p.emitting = true
	p.finished.connect(p.queue_free)
	if is_instance_valid(_luz):
		_luz.light_energy = 4.0


# ------------------------------------------------------------------ choque
func _pular_pro_vizinho() -> void:
	var melhor: Node3D = null
	var perto := PULO_DO_RAIO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == _corpo or not (e is CharacterBody3D) or not e.has_method("take_damage"):
			continue
		if "dead" in e and bool(e.get("dead")):
			continue
		var d := (e as Node3D).global_position.distance_to(_corpo.global_position)
		if d < perto:
			perto = d
			melhor = e
	if melhor == null:
		return
	melhor.take_damage(maxi(1, int(round(dano * 0.25 * RAIO_NO_VIZINHO))))
	_raio_vizinho = {"alvo": melhor, "resta": 0.3}
	# o vizinho leva o choque também (sem pular de novo)
	var nome := "efeito_luz"
	if melhor.get_node_or_null(nome) == null:
		var e = (load(ESTE) as GDScript).new()
		e.name = nome
		e.aura = "luz"
		e.dano = 0
		melhor.add_child(e)
		e._resta = DURACAO["luz"] * 0.7


func _desenhar_raios() -> void:
	var im := _raios.mesh as ImmediateMesh
	im.clear_surfaces()
	var centro := _corpo.global_position + Vector3.UP * 1.0
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for k in 4:
		var a := centro + Vector3(randf_range(-0.4, 0.4), randf_range(-0.8, 0.8), randf_range(-0.4, 0.4))
		var b := a
		for s in 4:
			var c := b + Vector3(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), randf_range(-0.25, 0.25))
			im.surface_add_vertex(b)
			im.surface_add_vertex(c)
			b = c
	var alvo = _raio_vizinho.get("alvo")
	if alvo is Node3D and is_instance_valid(alvo) and float(_raio_vizinho.get("resta", 0.0)) > 0.0:
		var fim: Vector3 = (alvo as Node3D).global_position + Vector3.UP * 1.0
		var anterior := centro
		for s in range(1, 9):
			var k := float(s) / 8.0
			var p := centro.lerp(fim, k)
			if s < 8:
				p += Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
			im.surface_add_vertex(anterior)
			im.surface_add_vertex(p)
			anterior = p
	im.surface_end()


# ------------------------------------------------------------------ tempo
func _physics_process(delta: float) -> void:
	if not is_instance_valid(_corpo):
		return
	var morto := "dead" in _corpo and bool(_corpo.get("dead"))
	_resta -= delta
	if _resta <= 0.0 or morto or not _corpo.is_visible_in_tree():
		_acabar()
		return
	# o lento e o trava: devolve parte do passo que o corpo acabou de dar
	var agora := _corpo.global_position
	if _antes != Vector3.INF:
		var perde := LENTO_GELO if aura == "gelo" else (TRAVA_CHOQUE if aura == "luz" else 0.0)
		if perde > 0.0:
			var passo := agora - _antes
			passo.y = 0.0
			_corpo.global_position = agora - passo * perde
	_antes = _corpo.global_position
	# o fogo morde
	if aura == "fogo" and dano > 0:
		_mordida -= delta
		if _mordida <= 0.0:
			_mordida = QUEIMA_A_CADA
			_corpo.take_damage(maxi(1, int(round(dano * QUEIMA))))
	if is_instance_valid(_luz):
		var alvo := 1.6 if aura != "luz" else randf_range(0.6, 2.4)
		_luz.light_energy = lerpf(_luz.light_energy, alvo, 0.2)
	if is_instance_valid(_mat):
		var some := clampf(_resta / 0.5, 0.0, 1.0)
		_mat.set_shader_parameter("intensidade", some * 0.8)
	if _raios:
		_raio_vizinho["resta"] = float(_raio_vizinho.get("resta", 0.0)) - delta
		_desenhar_raios()


func _acabar() -> void:
	set_physics_process(false)
	_despir()
	if is_instance_valid(_particulas):
		_particulas.emitting = false
	if is_instance_valid(_raios):
		_raios.visible = false
	var t := create_tween()
	if is_instance_valid(_luz):
		t.tween_property(_luz, "light_energy", 0.0, 0.3)
	t.tween_interval(1.2)
	t.tween_callback(queue_free)


func _exit_tree() -> void:
	_despir()
