extends RefCounted

## OS PODERES DO PASTOR SECO: tudo o que ele solta no mundo e machuca quem
## estiver no caminho. Cada efeito é um nó que cuida da própria vida (nasce,
## avisa, fere, some) — o pastor só escolhe QUAL e ONDE.
##
##   bola_de_fogo()   projétil que persegue um pouco e explode
##   anel_de_choque() a onda que corre pelo chão depois de uma pancada
##   pilar_de_fogo()  o anel aceso no chão e, um instante depois, a coluna
##   explosao()       o estouro de fogo de uma vez só
##   escudo()         a bolha de sangue que segura bala
##   ferir()          o golpe no Maycow: dano, tranco, empurrão e sangue
##
## Ferir vale pro Maycow só: os inimigos comuns da luta são do lado dele.

const Sangue := preload("res://scripts/enemies/lekrosos/lekroso_sangue.gd")
## Este mesmo arquivo: as classes de dentro chamam as funções estáticas por ele.
const ESTE := "res://scripts/enemies/pastor/pastor_poderes.gd"
const BOLHA := preload("res://shaders/effects/bolha_magica.gdshader")
const SOM_EXPLOSAO := "res://assets/sounds/capitulo_4/erupcao_fogo.ogg"
const SOM_FOGO := "res://assets/sounds/capitulo_4/fogo_rugindo.ogg"
const SOM_CARNE := "res://assets/sounds/player/blood_out.mp3"
const FOGO := Color(1.0, 0.45, 0.1)
const BRASA := Color(1.0, 0.18, 0.03)
## Chão e cenário (o raio do empurrão e das manchas).
const MASCARA_CENARIO := 3

static var _disco: Texture2D


# =========================================================== o golpe no Maycow

## Dano + tranco: o Maycow é empurrado pra longe de `de` (`empurrao` metros,
## parando antes da parede), a câmera treme e o sangue espirra dele e mancha
## o chão. `altura` levanta o empurrão (arremesso).
static func ferir(jogador: Node3D, dano: int, de: Vector3, empurrao: float = 2.5,
		altura: float = 0.0, sangue: float = 1.0) -> bool:
	if not is_instance_valid(jogador) or not jogador.is_inside_tree():
		return false
	if jogador.get("invulnerable") == true or GlobalEvents.in_cutscene:
		return false
	if int(jogador.get("current_health")) <= 0:
		return false
	var dir := jogador.global_position - de
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else -jogador.global_basis.z
	if jogador.has_method("take_damage"):
		jogador.take_damage(dano)
	GlobalUtils.vibrate_controller(null, 0.6 + 0.04 * dano, 0.7, 0.25)
	GlobalUtils.shake_camera(0.25 + 0.012 * dano, 0.25 + 0.015 * dano)
	if sangue > 0.0:
		var peito := jogador.global_position + Vector3.UP * 0.4
		var cena := jogador.get_tree().current_scene
		if cena:
			Sangue.estouro(cena, peito, dir + Vector3.UP * 0.4, sangue)
			# em primeira pessoa o peito fica atrás da câmera: o jorro tem de
			# sair NA FRENTE dos olhos dele, pra ele ver o próprio sangue
			var cam := jogador.get_viewport().get_camera_3d()
			if cam:
				var olho := cam.global_position
				var frente := -cam.global_basis.z
				for k in 2:
					var onde := olho + frente * randf_range(0.35, 0.6) + Vector3.DOWN * randf_range(0.15, 0.3) \
						+ cam.global_basis.x * randf_range(-0.25, 0.25)
					Sangue.estouro(cena, onde, frente * 0.6 + Vector3.UP * 0.5 + dir * 0.4, 0.9 * sangue)
			for i in int(4 + sangue * 5.0):
				var p := peito + dir * randf_range(0.2, 2.2) + Vector3(randf_range(-0.8, 0.8), 0.0, randf_range(-0.8, 0.8))
				var chao = Sangue.chao(jogador.get_world_3d(), p + Vector3.UP * 1.2, 4.0)
				if chao:
					Sangue.mancha(jogador.get_tree(), chao["position"], chao["normal"], randf_range(0.4, 1.1) * sangue)
		sangue_na_tela(jogador, clampf(0.45 + 0.03 * dano, 0.5, 1.0) * sangue)
		_som(jogador, SOM_CARNE, -2.0, randf_range(0.75, 0.95))
	if empurrao > 0.0:
		empurrar(jogador, dir, empurrao, altura)
	return true


## Empurra o corpo (CharacterBody) até `metros` na direção, parando antes da
## parede; com `altura`, num arco.
static func empurrar(corpo: Node3D, dir: Vector3, metros: float, altura: float = 0.0,
		duracao: float = 0.0) -> void:
	if not is_instance_valid(corpo):
		return
	var de := corpo.global_position
	var ate := de + dir * metros
	var alto := Vector3.UP * 0.6
	var q := PhysicsRayQueryParameters3D.create(de + alto, ate + alto, MASCARA_CENARIO)
	if corpo is CollisionObject3D:
		q.exclude = [(corpo as CollisionObject3D).get_rid()]
	var bateu := corpo.get_world_3d().direct_space_state.intersect_ray(q)
	if bateu:
		ate = de + dir * maxf(de.distance_to(bateu["position"] - alto) - 0.5, 0.0)
	# e não passa da beira: anda o caminho de meio em meio metro e para no
	# último ponto que ainda tem chão embaixo (a arena 3 é cercada de abismo)
	var espaco := corpo.get_world_3d().direct_space_state
	var total := de.distance_to(ate)
	var seguro := de
	var k := 0.5
	while k <= total + 0.01:
		var p := de + dir * minf(k, total)
		var baixo := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 4.0, MASCARA_CENARIO)
		if corpo is CollisionObject3D:
			baixo.exclude = [(corpo as CollisionObject3D).get_rid()]
		if espaco.intersect_ray(baixo).is_empty():
			break
		seguro = p
		k += 0.5
	ate = seguro
	var t := duracao if duracao > 0.0 else clampf(0.12 + metros * 0.035, 0.15, 0.6)
	var tw := corpo.create_tween()
	if altura <= 0.0:
		tw.tween_property(corpo, "global_position", ate, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_method(func(k: float) -> void:
			if is_instance_valid(corpo):
				corpo.global_position = de.lerp(ate, k) + Vector3.UP * altura * 4.0 * k * (1.0 - k), 0.0, 1.0, t)


# =================================================================== sangue na tela

const RESPINGOS_TELA := [
	"res://assets/images/vfx/sangue_respingo_1.png",
	"res://assets/images/vfx/sangue_respingo_2.png",
	"res://assets/images/vfx/sangue_respingo_3.png",
]

## O sangue NA LENTE de quem está em primeira pessoa: respingos grandes nas
## bordas (escorrendo um pouco e sumindo) e a vinheta vermelha do player
## fechando mais que no dano comum.
static func sangue_na_tela(jogador: Node, forca: float = 1.0) -> void:
	if not is_instance_valid(jogador) or not jogador.is_inside_tree():
		return
	var arvore := jogador.get_tree()
	var camada := arvore.root.get_node_or_null("sangue_na_lente") as CanvasLayer
	if camada == null:
		camada = CanvasLayer.new()
		camada.name = "sangue_na_lente"
		camada.layer = 80
		arvore.root.add_child(camada)
	var tela := jogador.get_viewport().get_visible_rect().size
	var quantos := int(round(lerpf(2.0, 5.0, clampf(forca, 0.0, 1.0))))
	for i in quantos:
		var r := TextureRect.new()
		r.texture = load(RESPINGOS_TELA[randi() % RESPINGOS_TELA.size()])
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var lado := tela.y * randf_range(0.22, 0.42) * (0.75 + 0.35 * forca)
		r.size = Vector2(lado, lado)
		r.pivot_offset = r.size * 0.5
		# nas bordas (o meio da tela fica livre pra mirar)
		var borda := randi() % 4
		var x := randf_range(-0.1, 1.0) * tela.x
		var y := randf_range(-0.1, 1.0) * tela.y
		match borda:
			0: x = randf_range(-0.15, 0.12) * tela.x
			1: x = randf_range(0.78, 0.98) * tela.x
			2: y = randf_range(-0.15, 0.1) * tela.y
			3: y = randf_range(0.7, 0.92) * tela.y
		r.position = Vector2(x, y) - r.size * 0.3
		r.rotation = randf() * TAU
		# a cor é a da textura (vermelho escuro de sangue); tingir escurecia
		r.modulate = Color(1.0, 1.0, 1.0, 0.92)
		camada.add_child(r)
		var tw := r.create_tween().set_parallel(true)
		tw.tween_property(r, "position:y", r.position.y + randf_range(20.0, 70.0), 2.6).set_trans(Tween.TRANS_SINE)
		tw.tween_property(r, "modulate:a", 0.0, 1.6).set_delay(1.2 + randf() * 0.8)
		tw.chain().tween_callback(r.queue_free)
	# a vinheta do player, mais forte e mais longa
	var vinheta = jogador.get("blood_overlay")
	if vinheta is CanvasItem and (vinheta as CanvasItem).material is ShaderMaterial:
		var mat := (vinheta as CanvasItem).material as ShaderMaterial
		var tw2 := (vinheta as Node).create_tween()
		tw2.tween_interval(0.02)
		# um tanto acima do dano comum (0,4): mais que isso a vinheta pinta a
		# tela inteira de vermelho e esconde os respingos
		tw2.tween_method(func(v: float) -> void: mat.set_shader_parameter("multiplier", v),
			0.45 + 0.15 * forca, 0.0, 1.6).set_trans(Tween.TRANS_CUBIC)


# =================================================================== bola de fogo

## Sai da mão dele, persegue o Maycow por `persegue` s e segue reto; estoura
## no que encostar (ou no fim) com fogo em volta.
static func bola_de_fogo(pai: Node, de: Vector3, alvo: Node3D, vel: float = 13.0,
		dano: int = 10, persegue: float = 0.7) -> Node3D:
	var b := BolaDeFogo.new()
	b.alvo = alvo
	b.vel = vel
	b.dano = dano
	b.persegue = persegue
	pai.add_child(b)
	b.global_position = de
	return b


class BolaDeFogo extends Node3D:
	var P: Script = load(ESTE)
	var alvo: Node3D
	var vel := 13.0
	var dano := 10
	var persegue := 0.7
	var _dir := Vector3.FORWARD
	var _vida := 0.0
	var _luz: OmniLight3D

	func _ready() -> void:
		var miolo := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.22
		s.height = 0.44
		miolo.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.85, 0.5)
		miolo.material_override = m
		add_child(miolo)
		var casca := MeshInstance3D.new()
		var s2 := SphereMesh.new()
		s2.radius = 0.42
		s2.height = 0.84
		casca.mesh = s2
		var mb := ShaderMaterial.new()
		mb.shader = BOLHA
		mb.set_shader_parameter("cor", FOGO)
		mb.set_shader_parameter("potencia", 1.4)
		casca.material_override = mb
		add_child(casca)
		add_child(P.particulas(FOGO, BRASA, 60, 0.6, 0.12, 0.34, 0.3, false))
		_luz = OmniLight3D.new()
		_luz.light_color = FOGO
		_luz.light_energy = 3.0
		_luz.omni_range = 4.0
		add_child(_luz)
		if is_instance_valid(alvo):
			_dir = (alvo.global_position + Vector3.UP * 0.3 - global_position).normalized()
		P.som_3d(self, SOM_FOGO, -6.0, 1.4, true)

	func _physics_process(delta: float) -> void:
		_vida += delta
		if _vida < persegue and is_instance_valid(alvo):
			var quer := (alvo.global_position + Vector3.UP * 0.3 - global_position).normalized()
			_dir = _dir.slerp(quer, clampf(delta * 3.0, 0.0, 1.0)).normalized()
		var passo := _dir * vel * delta
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + passo, MASCARA_CENARIO)
		var bateu := get_world_3d().direct_space_state.intersect_ray(q)
		if is_instance_valid(alvo) and global_position.distance_to(alvo.global_position + Vector3.UP * 0.2) < 0.9:
			_estourar(global_position)
			return
		if bateu:
			_estourar(bateu["position"])
			return
		global_position += passo
		if _vida > 4.5:
			_estourar(global_position)

	func _estourar(onde: Vector3) -> void:
		set_physics_process(false)
		P.explosao(get_parent(), onde, 1.0)
		if is_instance_valid(alvo) and alvo.global_position.distance_to(onde) < 2.6:
			P.ferir(alvo, dano, onde, 2.0, 0.6, 0.7)
		queue_free()


# =================================================================== explosão

static func explosao(pai: Node, onde: Vector3, forca: float = 1.0) -> void:
	if pai == null or not pai.is_inside_tree():
		return
	var n := Node3D.new()
	pai.add_child(n)
	n.global_position = onde
	var p := particulas(Color(1.0, 0.8, 0.4), BRASA, int(70 * forca), 0.8, 0.25 * forca, 0.7 * forca, 4.0 * forca, true)
	n.add_child(p)
	var fumaca := particulas(Color(0.15, 0.1, 0.08, 0.6), Color(0.05, 0.05, 0.05, 0.0), int(20 * forca), 1.8,
		0.5 * forca, 1.2 * forca, 1.5 * forca, true, false)
	n.add_child(fumaca)
	var luz := OmniLight3D.new()
	luz.light_color = FOGO
	luz.light_energy = 8.0 * forca
	luz.omni_range = 6.0 * forca
	n.add_child(luz)
	n.create_tween().tween_property(luz, "light_energy", 0.0, 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	som_3d(n, SOM_EXPLOSAO, -2.0 + 3.0 * (forca - 1.0), randf_range(0.85, 1.1))
	n.get_tree().create_timer(2.6).timeout.connect(n.queue_free)


# =================================================================== anel de choque

## A onda: um anel aceso correndo pelo chão de `centro` até `raio`. Quem está
## no chão quando ela passa leva o dano (uma vez) e é jogado pra fora.
static func anel_de_choque(pai: Node, centro: Vector3, raio: float = 7.0, dano: int = 14,
		duracao: float = 0.55, cor: Color = FOGO) -> Node3D:
	var a := AnelDeChoque.new()
	a.raio = raio
	a.dano = dano
	a.duracao = duracao
	a.cor = cor
	pai.add_child(a)
	a.global_position = centro
	return a


class AnelDeChoque extends Node3D:
	var P: Script = load(ESTE)
	var raio := 7.0
	var dano := 14
	var duracao := 0.55
	var cor := FOGO
	var _t := 0.0
	var _acertou := false
	var _malha: MeshInstance3D
	var _mat: StandardMaterial3D

	func _ready() -> void:
		_malha = MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.82
		tor.outer_radius = 1.0
		tor.rings = 48
		tor.ring_segments = 6
		_malha.mesh = tor
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.albedo_color = Color(cor.r, cor.g, cor.b, 1.0)
		_malha.material_override = _mat
		_malha.position.y = 0.15
		_malha.scale = Vector3(0.3, 0.6, 0.3)
		add_child(_malha)
		add_child(P.particulas(Color(0.6, 0.5, 0.4, 0.7), Color(0.3, 0.25, 0.2, 0.0), 50, 1.0, 0.3, 0.9, 2.5, true, false))

	func _physics_process(delta: float) -> void:
		_t += delta
		var k := clampf(_t / duracao, 0.0, 1.0)
		var r := lerpf(0.4, raio, 1.0 - pow(1.0 - k, 2.0))
		_malha.scale = Vector3(r, 0.6 + (1.0 - k) * 1.4, r)
		_mat.albedo_color.a = 1.0 - k
		if not _acertou:
			var j := get_tree().get_first_node_in_group("player") as Node3D
			if j:
				var rel := j.global_position - global_position
				var d := Vector2(rel.x, rel.z).length()
				# no chão (não pulou por cima) e dentro da faixa do anel
				if absf(d - r) < 1.1 and rel.y < 2.2 and rel.y > -1.5:
					_acertou = true
					if dano > 0:
						P.ferir(j, dano, global_position, 3.5, 0.9, 0.8)
					else:
						# só a onda (a chegada dele): empurra, não fere
						var dir := rel
						dir.y = 0.0
						P.empurrar(j, dir.normalized(), 3.0, 0.6)
		if k >= 1.0:
			queue_free()


# =================================================================== pilar de fogo

## O anel acende no chão (o aviso), e em `atraso` s a coluna de fogo sobe.
static func pilar_de_fogo(pai: Node, onde: Vector3, atraso: float = 0.9, dano: int = 12,
		raio: float = 1.5) -> Node3D:
	var p := PilarDeFogo.new()
	p.atraso = atraso
	p.dano = dano
	p.raio = raio
	pai.add_child(p)
	p.global_position = onde
	return p


class PilarDeFogo extends Node3D:
	var P: Script = load(ESTE)
	var atraso := 0.9
	var dano := 12
	var raio := 1.5
	var _t := 0.0
	var _subiu := false
	var _acertou := false
	var _aviso: MeshInstance3D
	var _mat_aviso: StandardMaterial3D
	var _luz: OmniLight3D

	func _ready() -> void:
		_aviso = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = raio
		c.bottom_radius = raio
		c.height = 0.04
		c.radial_segments = 32
		_aviso.mesh = c
		_mat_aviso = StandardMaterial3D.new()
		_mat_aviso.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_aviso.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_aviso.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat_aviso.albedo_color = Color(1.0, 0.2, 0.05, 0.0)
		_aviso.material_override = _mat_aviso
		_aviso.position.y = 0.06
		add_child(_aviso)
		_luz = OmniLight3D.new()
		_luz.light_color = BRASA
		_luz.light_energy = 0.0
		_luz.omni_range = raio * 3.0
		_luz.position.y = 0.6
		add_child(_luz)

	func _physics_process(delta: float) -> void:
		_t += delta
		if not _subiu:
			var k := clampf(_t / atraso, 0.0, 1.0)
			# o aviso pisca cada vez mais rápido
			_mat_aviso.albedo_color.a = (0.25 + 0.5 * k) * (0.6 + 0.4 * sin(_t * (8.0 + 20.0 * k)))
			_luz.light_energy = 1.5 * k
			if _t >= atraso:
				_subir()
			return
		if not _acertou and _t < atraso + 0.6:
			var j := get_tree().get_first_node_in_group("player") as Node3D
			if j:
				var rel := j.global_position - global_position
				if Vector2(rel.x, rel.z).length() < raio + 0.3 and rel.y < 4.0 and rel.y > -1.0:
					_acertou = true
					P.ferir(j, dano, global_position, 2.0, 1.4, 0.6)
		if _t > atraso + 1.6:
			queue_free()

	func _subir() -> void:
		_subiu = true
		_aviso.visible = false
		var coluna: CPUParticles3D = P.particulas(Color(1.0, 0.75, 0.35), BRASA, 90, 0.9, 0.35, 0.9, 9.0, true)
		coluna.direction = Vector3.UP
		coluna.spread = 8.0
		coluna.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		coluna.emission_sphere_radius = raio * 0.6
		coluna.gravity = Vector3(0, 2.0, 0)
		add_child(coluna)
		_luz.light_energy = 7.0
		create_tween().tween_property(_luz, "light_energy", 0.0, 1.2).set_delay(0.3)
		P.som_3d(self, SOM_EXPLOSAO, -4.0, randf_range(1.1, 1.3))


# =================================================================== escudo

## A bolha de sangue em volta dele (filha do pastor). `apagar()` some com ela.
static func escudo(dono: Node3D, raio: float = 1.9, altura: float = 1.3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "escudo_de_sangue"
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = 32
	s.rings = 16
	m.mesh = s
	var mat := ShaderMaterial.new()
	mat.shader = BOLHA
	mat.set_shader_parameter("cor", Color(0.9, 0.05, 0.08))
	mat.set_shader_parameter("potencia", 1.8)
	mat.set_shader_parameter("alfa", 0.0)
	m.material_override = mat
	dono.add_child(m)
	m.position.y = altura
	m.scale = Vector3.ONE * 0.2
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("alfa", v), 0.0, 1.0, 0.3)
	return m


## A bala bate na bolha: o brilho pulsa no ponto (faísca vermelha).
static func escudo_acertado(escudo_no: MeshInstance3D, onde: Vector3) -> void:
	if not is_instance_valid(escudo_no):
		return
	var mat := escudo_no.material_override as ShaderMaterial
	if mat:
		var tw := escudo_no.create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("alfa", v), 1.8, 1.0, 0.2)
	var p := particulas(Color(1.0, 0.6, 0.6), Color(0.8, 0.0, 0.05, 0.0), 14, 0.35, 0.03, 0.06, 3.0, true)
	escudo_no.get_parent().add_child(p)
	p.global_position = onde
	p.get_tree().create_timer(1.0).timeout.connect(p.queue_free)


static func apagar_escudo(escudo_no: MeshInstance3D) -> void:
	if not is_instance_valid(escudo_no):
		return
	var mat := escudo_no.material_override as ShaderMaterial
	var tw := escudo_no.create_tween().set_parallel(true)
	tw.tween_property(escudo_no, "scale", Vector3.ONE * 1.6, 0.3)
	if mat:
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("alfa", v), 1.0, 0.0, 0.3)
	tw.chain().tween_callback(escudo_no.queue_free)


# =================================================================== apoio

## Partículas de fogo/poeira (mundo). `de_uma_vez` = estouro (one shot).
static func particulas(cor_a: Color, cor_b: Color, quantas: int, vida: float, tam_min: float,
		tam_max: float, vel: float, de_uma_vez: bool, somar: bool = true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(quantas, 1)
	p.lifetime = vida
	p.one_shot = de_uma_vez
	p.explosiveness = 0.95 if de_uma_vez else 0.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.2
	p.direction = Vector3.UP
	p.spread = 180.0 if de_uma_vez else 30.0
	p.initial_velocity_min = vel * 0.4
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, 1.5 if somar else 0.4, 0)
	p.damping_min = 1.0
	p.damping_max = 3.0
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.5))
	curva.add_point(Vector2(0.25, 1.0))
	curva.add_point(Vector2(1.0, 0.1))
	p.scale_amount_curve = curva
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	var cores := Gradient.new()
	cores.set_color(0, cor_a)
	cores.set_color(1, cor_b)
	p.color_ramp = cores
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tam_max
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if somar else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = disco()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	p.emitting = true
	return p


static func disco() -> Texture2D:
	if _disco:
		return _disco
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_disco = t
	return t


static func som_3d(pai: Node, caminho: String, volume: float, tom: float, laco: bool = false) -> AudioStreamPlayer3D:
	if not ResourceLoader.exists(caminho) or pai == null or not pai.is_inside_tree():
		return null
	var a := AudioStreamPlayer3D.new()
	var s = load(caminho)
	if laco and "loop" in s:
		s = s.duplicate()
		s.loop = true
	a.stream = s
	a.volume_db = volume
	a.pitch_scale = tom
	a.max_distance = 60.0
	a.unit_size = 6.0
	pai.add_child(a)
	a.play()
	if not laco:
		a.finished.connect(a.queue_free)
	return a


static func _som(pai: Node, caminho: String, volume: float, tom: float) -> void:
	if not ResourceLoader.exists(caminho) or pai == null or not pai.is_inside_tree():
		return
	var a := AudioStreamPlayer.new()
	a.stream = load(caminho)
	a.volume_db = volume
	a.pitch_scale = tom
	pai.get_tree().root.add_child(a)
	a.play()
	a.finished.connect(a.queue_free)
