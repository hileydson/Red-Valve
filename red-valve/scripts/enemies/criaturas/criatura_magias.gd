extends RefCounted

## O QUE AS CRIATURAS SOLTAM NO MUNDO: cada efeito é um nó que cuida da própria
## vida (nasce, avisa, fere, some) — a criatura só escolhe QUAL, ONDE e de que
## COR. O golpe no Maycow, o empurrão, as partículas e o som são os do Pastor
## (`pastor_poderes.gd`), pra todo inimigo do jogo bater do mesmo jeito.
##
##   projetil()          a esfera que persegue um pouco e estoura (gaiola da
##                       Bizentty, abismo do Taran, semente do Barat)
##   onda_no_chao()      o corte que corre rente ao chão (a lâmina do Rukist)
##   espinhos()          a fileira de espinhos que rompe o chão até o Maycow
##   tentaculo_do_chao() o aviso no chão e o tentáculo que sobe (Taran)
##   ossos()             a rajada de ossos em arco (a auréola do Brutoy)
##   anel()              a onda de choque, na cor da criatura
##   escudo()            a bolha, na cor da criatura
##   poca() / nevoa()    a entrada e a saída do teletransporte
##   aviso()             o círculo que pisca no chão antes do golpe

const Poderes := preload("res://scripts/enemies/pastor/pastor_poderes.gd")
const Sangue := preload("res://scripts/enemies/lekrosos/lekroso_sangue.gd")
const ESTE := "res://scripts/enemies/criaturas/criatura_magias.gd"
const BOLHA := preload("res://shaders/effects/bolha_magica.gdshader")
const MASCARA_CENARIO := 3
const SOM_ESTOURO := "res://assets/sounds/capitulo_4/erupcao_fogo.ogg"


static func jogador(arvore: SceneTree) -> Node3D:
	if arvore == null:
		return null
	return arvore.get_first_node_in_group("player") as Node3D


static func material_brilho(cor: Color, alfa: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(cor.r, cor.g, cor.b, alfa)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func material_carne(cor: Color, brilho: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.55
	if brilho > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = brilho
	return m


static func luz(pai: Node3D, cor: Color, energia: float, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.light_energy = energia
	l.omni_range = alcance
	l.shadow_enabled = false
	pai.add_child(l)
	return l


## Partículas de uma vez num ponto do mundo (some sozinho).
static func estouro(pai: Node, onde: Vector3, cor_a: Color, cor_b: Color, quantas: int = 40,
		forca: float = 1.0, somar: bool = true) -> void:
	if pai == null or not pai.is_inside_tree():
		return
	var p := Poderes.particulas(cor_a, cor_b, quantas, 0.7, 0.12 * forca, 0.45 * forca, 4.0 * forca, true, somar)
	pai.add_child(p)
	p.global_position = onde
	p.get_tree().create_timer(2.0).timeout.connect(p.queue_free)


# =================================================================== aviso

static func aviso(pai: Node, onde: Vector3, raio: float, cor: Color, duracao: float) -> Node3D:
	var n := Node3D.new()
	pai.add_child(n)
	n.global_position = onde + Vector3.UP * 0.05
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = 0.03
	c.radial_segments = 32
	m.mesh = c
	var mat := material_brilho(cor, 0.0)
	m.material_override = mat
	n.add_child(m)
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		mat.albedo_color.a = (0.2 + 0.55 * k) * (0.6 + 0.4 * sin(k * (10.0 + 28.0 * k)))
		, 0.0, 1.0, duracao)
	tw.tween_callback(n.queue_free)
	return n


# =================================================================== projétil

static func projetil(pai: Node, de: Vector3, alvo: Node3D, cor: Color, vel: float = 11.0,
		dano: int = 10, persegue: float = 0.8, tam: float = 0.25, gravidade: float = 0.0,
		som_laco: String = "") -> Node3D:
	var b := Projetil.new()
	b.alvo = alvo
	b.cor = cor
	b.vel = vel
	b.dano = dano
	b.persegue = persegue
	b.tam = tam
	b.gravidade = gravidade
	b.som_laco = som_laco
	pai.add_child(b)
	b.global_position = de
	return b


class Projetil extends Node3D:
	var M: Script = load(ESTE)
	var alvo: Node3D
	var cor := Color(0.4, 0.8, 1.0)
	var vel := 11.0
	var dano := 10
	var persegue := 0.8
	var tam := 0.25
	var gravidade := 0.0
	var som_laco := ""
	var _dir := Vector3.FORWARD
	var _vida := 0.0

	func _ready() -> void:
		var miolo := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = tam * 0.55
		s.height = tam * 1.1
		miolo.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = cor.lightened(0.55)
		miolo.material_override = m
		add_child(miolo)
		var casca := MeshInstance3D.new()
		var s2 := SphereMesh.new()
		s2.radius = tam
		s2.height = tam * 2.0
		casca.mesh = s2
		var mb := ShaderMaterial.new()
		mb.shader = BOLHA
		mb.set_shader_parameter("cor", cor)
		mb.set_shader_parameter("potencia", 1.4)
		casca.material_override = mb
		add_child(casca)
		var rastro := Poderes.particulas(cor, Color(cor.r, cor.g, cor.b, 0.0), 40, 0.5, tam * 0.4, tam * 1.2, 0.4, false)
		add_child(rastro)
		M.luz(self, cor, 2.5, 3.5)
		if is_instance_valid(alvo):
			_dir = (alvo.global_position + Vector3.UP * 0.3 - global_position).normalized()
		if som_laco != "":
			Poderes.som_3d(self, som_laco, -6.0, randf_range(0.9, 1.15), true)

	func _physics_process(delta: float) -> void:
		_vida += delta
		if _vida < persegue and is_instance_valid(alvo):
			var quer := (alvo.global_position + Vector3.UP * 0.3 - global_position).normalized()
			_dir = _dir.slerp(quer, clampf(delta * 3.0, 0.0, 1.0)).normalized()
		if gravidade > 0.0:
			_dir = (_dir * vel + Vector3.DOWN * gravidade * delta).normalized()
		var passo := _dir * vel * delta
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + passo, MASCARA_CENARIO)
		var bateu := get_world_3d().direct_space_state.intersect_ray(q)
		if is_instance_valid(alvo) and global_position.distance_to(alvo.global_position + Vector3.UP * 0.2) < 0.85:
			_estourar(global_position)
			return
		if bateu:
			_estourar(bateu["position"])
			return
		global_position += passo
		if _vida > 5.0:
			_estourar(global_position)

	func _estourar(onde: Vector3) -> void:
		set_physics_process(false)
		M.estouro(get_parent(), onde, cor.lightened(0.4), Color(cor.r, cor.g, cor.b, 0.0), 50, 1.0)
		Poderes.som_3d(get_parent() as Node, SOM_ESTOURO, -6.0, randf_range(1.2, 1.5))
		if is_instance_valid(alvo) and alvo.global_position.distance_to(onde) < 2.2:
			Poderes.ferir(alvo, dano, onde, 2.0, 0.4, 0.6)
		queue_free()


# =================================================================== onda no chão

## O corte que sai rente ao chão e vai reto (`dir`) até `alcance`. Uma lâmina
## curva, deitada, que deixa sangue por onde passa.
static func onda_no_chao(pai: Node, de: Vector3, dir: Vector3, cor: Color, alcance: float = 14.0,
		dano: int = 12, vel: float = 13.0) -> Node3D:
	var o := OndaNoChao.new()
	o.dir = Vector3(dir.x, 0.0, dir.z).normalized()
	o.cor = cor
	o.alcance = alcance
	o.dano = dano
	o.vel = vel
	pai.add_child(o)
	o.global_position = de
	return o


class OndaNoChao extends Node3D:
	var M: Script = load(ESTE)
	var dir := Vector3.FORWARD
	var cor := Color(0.9, 0.05, 0.05)
	var alcance := 14.0
	var dano := 12
	var vel := 13.0
	var _andou := 0.0
	var _acertou := false

	func _ready() -> void:
		var lamina := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.92
		t.outer_radius = 1.0
		t.rings = 24
		t.ring_segments = 4
		lamina.mesh = t
		lamina.material_override = M.material_brilho(cor, 0.9)
		# meia lua em pé, de frente pra onde corre
		lamina.scale = Vector3(1.1, 1.4, 0.35)
		lamina.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		lamina.position.y = 0.6
		add_child(lamina)
		add_child(Poderes.particulas(cor, Color(cor.r * 0.4, 0.0, 0.0, 0.0), 50, 0.45, 0.1, 0.35, 1.0, false, false))
		M.luz(self, cor, 2.0, 3.0)
		look_at(global_position + dir, Vector3.UP)

	func _physics_process(delta: float) -> void:
		var passo := vel * delta
		_andou += passo
		var prox := global_position + dir * passo
		var q := PhysicsRayQueryParameters3D.create(prox + Vector3.UP * 1.2, prox + Vector3.DOWN * 3.0, MASCARA_CENARIO)
		var chao := get_world_3d().direct_space_state.intersect_ray(q)
		if chao.is_empty():
			_fim()
			return
		prox.y = (chao["position"] as Vector3).y
		var parede := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.6, prox + Vector3.UP * 0.6, MASCARA_CENARIO)
		if not get_world_3d().direct_space_state.intersect_ray(parede).is_empty():
			_fim()
			return
		global_position = prox
		if not _acertou:
			var j: Node3D = M.jogador(get_tree())
			if j:
				var rel := j.global_position - global_position
				if Vector2(rel.x, rel.z).length() < 1.3 and rel.y < 2.2 and rel.y > -1.0:
					_acertou = true
					Poderes.ferir(j, dano, global_position - dir, 2.5, 0.3, 1.0)
		if _andou >= alcance:
			_fim()

	func _fim() -> void:
		set_physics_process(false)
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3(1.4, 0.05, 1.4), 0.2)
		tw.tween_callback(queue_free)


# =================================================================== espinhos

## Uma fileira de espinhos rompendo o chão de `de` até `ate`, um atrás do
## outro (a terra treme na frente de cada um). Quem estiver em cima voa.
static func espinhos(pai: Node, de: Vector3, ate: Vector3, cor: Color, dano: int = 12,
		passo_m: float = 1.1, intervalo: float = 0.07, altura: float = 1.6) -> void:
	var dir := ate - de
	dir.y = 0.0
	var comp := dir.length()
	if comp < 0.5:
		return
	dir = dir.normalized()
	var n := int(comp / passo_m) + 2
	var arvore := pai.get_tree()
	var acertado := [false]
	for i in n:
		if not is_instance_valid(pai) or not pai.is_inside_tree():
			return
		var p: Vector3 = de + dir * (passo_m * float(i + 1))
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 4.0, MASCARA_CENARIO)
		var chao := (pai as Node3D).get_world_3d().direct_space_state.intersect_ray(q) if pai is Node3D else {}
		if chao.is_empty():
			break
		_um_espinho(pai, chao["position"], cor, altura * randf_range(0.75, 1.15), dano, acertado)
		await arvore.create_timer(intervalo, false).timeout


static func _um_espinho(pai: Node, onde: Vector3, cor: Color, altura: float, dano: int, acertado: Array) -> void:
	var n := Node3D.new()
	pai.add_child(n)
	n.global_position = onde
	n.rotation = Vector3(randf_range(-0.25, 0.25), randf() * TAU, randf_range(-0.25, 0.25))
	for k in 3:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = randf_range(0.10, 0.18) * (1.0 if k == 0 else 0.6)
		c.height = altura * (1.0 if k == 0 else randf_range(0.45, 0.7))
		c.radial_segments = 6
		c.rings = 1
		m.mesh = c
		m.material_override = material_carne(cor, 0.35)
		m.position = Vector3(0.0 if k == 0 else randf_range(-0.25, 0.25), c.height * 0.5,
			0.0 if k == 0 else randf_range(-0.25, 0.25))
		m.rotation = Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4)) if k > 0 else Vector3.ZERO
		n.add_child(m)
	n.scale = Vector3(1.0, 0.01, 1.0)
	estouro(pai, onde + Vector3.UP * 0.2, Color(0.35, 0.28, 0.2, 0.9), Color(0.15, 0.12, 0.1, 0.0), 14, 0.8, false)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(n, "scale", Vector3(1.0, 0.01, 1.0), 0.35)
	tw.tween_callback(n.queue_free)
	if not acertado[0]:
		var j := jogador(pai.get_tree())
		if j:
			var rel := j.global_position - onde
			if Vector2(rel.x, rel.z).length() < 0.95 and rel.y < altura + 1.0 and rel.y > -1.0:
				acertado[0] = true
				Poderes.ferir(j, dano, onde - rel.normalized(), 1.5, 1.2, 1.0)


# =================================================================== tentáculo do chão

## O aviso no chão (`atraso` s) e o tentáculo que sobe, chicoteia e afunda.
static func tentaculo_do_chao(pai: Node, onde: Vector3, cor: Color, atraso: float = 0.9,
		dano: int = 14, altura: float = 3.2) -> void:
	aviso(pai, onde, 1.0, cor, atraso)
	var arvore := pai.get_tree()
	await arvore.create_timer(atraso, false).timeout
	if not is_instance_valid(pai) or not pai.is_inside_tree():
		return
	var t := TentaculoDoChao.new()
	t.cor = cor
	t.dano = dano
	t.altura = altura
	pai.add_child(t)
	t.global_position = onde


class TentaculoDoChao extends Node3D:
	var M: Script = load(ESTE)
	var cor := Color(0.5, 0.2, 0.7)
	var dano := 14
	var altura := 3.2
	var _gomos: Array[Node3D] = []
	var _t := 0.0
	var _acertou := false
	var _fase := randf() * TAU

	func _ready() -> void:
		var n := 9
		var pai: Node3D = self
		var seg := altura / float(n)
		var carne: StandardMaterial3D = M.material_carne(Color(0.16, 0.08, 0.14), 0.0)
		for i in n:
			var g := Node3D.new()
			pai.add_child(g)
			g.position = Vector3(0, 0 if i == 0 else seg, 0)
			var m := MeshInstance3D.new()
			var c := CylinderMesh.new()
			var r0 := lerpf(0.26, 0.03, float(i) / float(n))
			c.bottom_radius = r0
			c.top_radius = r0 * 0.82
			c.height = seg * 1.08
			c.radial_segments = 8
			c.rings = 1
			m.mesh = c
			m.material_override = carne
			m.position.y = seg * 0.5
			g.add_child(m)
			# ventosas acesas na cor do bicho
			if i % 2 == 0 and i < n - 1:
				var v := MeshInstance3D.new()
				var s := SphereMesh.new()
				s.radius = r0 * 0.35
				s.height = r0 * 0.5
				v.mesh = s
				v.material_override = M.material_carne(cor, 2.0)
				v.position = Vector3(0.0, seg * 0.5, r0 * 0.85)
				g.add_child(v)
			_gomos.append(g)
			pai = g
		scale = Vector3(1.0, 0.02, 1.0)
		M.estouro(get_parent(), global_position + Vector3.UP * 0.3, Color(0.2, 0.1, 0.15, 0.9), Color(0.05, 0.02, 0.05, 0.0), 30, 1.2, false)
		M.estouro(get_parent(), global_position + Vector3.UP * 0.3, cor, Color(cor.r, cor.g, cor.b, 0.0), 24, 1.0)
		Poderes.som_3d(self, SOM_ESTOURO, -5.0, randf_range(0.6, 0.75))
		var tw := create_tween()
		tw.tween_property(self, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(1.6)
		tw.tween_property(self, "scale", Vector3(1.0, 0.02, 1.0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)

	func _process(delta: float) -> void:
		_t += delta
		for i in _gomos.size():
			var k := float(i) / float(_gomos.size())
			_gomos[i].rotation = Vector3(sin(_t * 5.0 + _fase - k * 3.0) * 0.32 * k,
				0.0, cos(_t * 4.1 + _fase - k * 2.6) * 0.32 * k)
		if not _acertou and _t > 0.05 and _t < 1.4:
			var j: Node3D = M.jogador(get_tree())
			if j:
				var rel := j.global_position - global_position
				if Vector2(rel.x, rel.z).length() < 1.25 and rel.y < altura and rel.y > -1.0:
					_acertou = true
					Poderes.ferir(j, dano, global_position, 2.8, 1.0, 1.0)


# =================================================================== ossos

## Rajada de ossos pontudos em arco: saem de `de` (a auréola do Brutoy) e
## caem em volta do Maycow.
static func ossos(pai: Node, de: Vector3, alvo: Node3D, quantos: int = 5, dano: int = 9,
		espalhar: float = 2.2) -> void:
	if not is_instance_valid(alvo):
		return
	var arvore := pai.get_tree()
	for i in quantos:
		if not is_instance_valid(pai) or not pai.is_inside_tree() or not is_instance_valid(alvo):
			return
		var o := Osso.new()
		o.dano = dano
		var mira := alvo.global_position + Vector3(randf_range(-espalhar, espalhar), 0.0, randf_range(-espalhar, espalhar))
		if i == 0:
			mira = alvo.global_position
		o.de = de + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.4), randf_range(-0.4, 0.4))
		o.ate = mira
		pai.add_child(o)
		await arvore.create_timer(0.11, false).timeout


class Osso extends Node3D:
	var M: Script = load(ESTE)
	var de := Vector3.ZERO
	var ate := Vector3.ZERO
	var dano := 9
	var _t := 0.0
	var _dur := 0.9
	var _pico := 3.0

	func _ready() -> void:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.06
		c.height = 0.75
		c.radial_segments = 6
		m.mesh = c
		m.material_override = M.material_carne(Color(0.82, 0.76, 0.66), 0.0)
		m.rotation.x = -PI * 0.5
		add_child(m)
		var cabo := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.08
		s.height = 0.14
		cabo.mesh = s
		cabo.material_override = m.material_override
		cabo.position.z = 0.38
		add_child(cabo)
		add_child(Sangue.pingos(0.35))
		_dur = clampf(de.distance_to(ate) / 14.0, 0.5, 1.3)
		_pico = 1.5 + de.distance_to(ate) * 0.12
		global_position = de

	func _physics_process(delta: float) -> void:
		_t += delta
		var k := clampf(_t / _dur, 0.0, 1.0)
		var p := de.lerp(ate, k) + Vector3.UP * _pico * 4.0 * k * (1.0 - k)
		if p.distance_to(global_position) > 0.001:
			look_at_from_position(global_position, p, Vector3.UP)
		global_position = p
		var j: Node3D = M.jogador(get_tree())
		if j and j.global_position.distance_to(p) < 0.9:
			Poderes.ferir(j, dano, p, 1.2, 0.0, 0.8)
			queue_free()
			return
		if k >= 1.0:
			set_physics_process(false)
			M.estouro(get_parent(), global_position, Color(0.8, 0.75, 0.65, 0.9), Color(0.4, 0.35, 0.3, 0.0), 12, 0.6, false)
			# fica fincado no chão um tempo
			var tw := create_tween()
			tw.tween_interval(3.0)
			tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.4)
			tw.tween_callback(queue_free)


# =================================================================== anel / escudo

static func anel(pai: Node, centro: Vector3, raio: float, dano: int, cor: Color, duracao: float = 0.55) -> Node3D:
	return Poderes.anel_de_choque(pai, centro, raio, dano, duracao, cor)


static func escudo(dono: Node3D, raio: float, altura: float, cor: Color) -> MeshInstance3D:
	var m := Poderes.escudo(dono, raio, altura)
	var mat := m.material_override as ShaderMaterial
	if mat:
		mat.set_shader_parameter("cor", cor)
	return m


# =================================================================== teletransporte

## A poça de onde sai (e onde afunda) quem viaja por baixo da terra.
static func poca(pai: Node, onde: Vector3, cor: Color, raio: float = 1.4, duracao: float = 1.6) -> Node3D:
	var n := Node3D.new()
	pai.add_child(n)
	n.global_position = onde + Vector3.UP * 0.04
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio
	c.height = 0.02
	c.radial_segments = 28
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(cor.r * 0.15, cor.g * 0.15, cor.b * 0.15, 0.95)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic = 0.4
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 0.6
	m.material_override = mat
	n.add_child(m)
	n.scale = Vector3(0.05, 1.0, 0.05)
	var l := luz(n, cor, 0.0, raio * 3.0)
	l.position.y = 0.5
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "light_energy", 2.5, 0.3)
	tw.tween_interval(duracao)
	tw.tween_property(n, "scale", Vector3(0.05, 1.0, 0.05), 0.4)
	tw.parallel().tween_property(l, "light_energy", 0.0, 0.4)
	tw.tween_callback(n.queue_free)
	return n


## A nuvem de quem some e aparece no ar (sangue em névoa, faísca, cinza).
static func nevoa(pai: Node, onde: Vector3, cor: Color, tamanho: float = 1.0) -> void:
	estouro(pai, onde, Color(cor.r * 0.35, cor.g * 0.35, cor.b * 0.35, 0.9), Color(0.02, 0.0, 0.0, 0.0),
		int(40 * tamanho), 1.6 * tamanho, false)
	estouro(pai, onde, cor.lightened(0.3), Color(cor.r, cor.g, cor.b, 0.0), int(26 * tamanho), 1.0 * tamanho)
