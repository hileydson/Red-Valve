extends Node

## A ÚLTIMA LUTA DO JOGO (arena 3, Capítulo 5): o Pastor Seco.
##
## Chegando pela ponte a arena está VAZIA: nenhum inimigo, a chuva de fogo
## parada, e lá em cima, no zigurate, o Pastor sentado no trono dele (do
## tamanho dele, na frente do trono gigante da arena), a taça na mão esquerda.
## Quando o Maycow chega ao pé da escadaria do trono, a cutscene
## (`cutscene_pastor_trono.gd`): a conversa, a taça no chão, ele levanta, desce,
## pega o Maycow pelo pescoço e o joga longe — e a luta começa.
##
## Na luta:
##  - o Pastor (`pastor_seco.gd`);
##  - inimigos comuns surgindo queimando em lugares sorteados da praça, no
##    máximo `MAX_COMUNS` vivos de cada vez, até o Pastor morrer;
##  - a chuva de fogo da arena volta, mais frequente a cada fase dele;
##  - munição POR DEMANDA: toda arma de fogo que o Maycow tem ganha caixa de
##    bala espalhada perto quando a dele está acabando;
##  - o Pastor morto, todos os inimigos caem junto, e o resgate do Jimmy
##    (`battlefield_3._fim_da_luta`).

const PASTOR := preload("res://scenes/enemies/pastor/pastor_seco.tscn")
const Taca := preload("res://scripts/enemies/pastor/taca_do_pastor.gd")
const CutsceneTrono := preload("res://scripts/stages/battlefield/cutscene_pastor_trono.gd")
const Municao := preload("res://scripts/stages/escola/municao_espalhada.gd")
const TELEPORTE := preload("res://scripts/effects/teleporte_dona_nice.gd")
const LekrososPostos := preload("res://scripts/enemies/lekrosos/lekrosos_postos.gd")

## O trono DELE: no patamar de cima do zigurate (y 6), entre a beira da
## escadaria (z -36) e o pódio do trono gigante (z -41,4), olhando a ponte.
const TRONO := Vector3(0.0, 6.0, -39.7)
## O gatilho: o pé da escadaria do trono (que desce de z -36 a -24), ou perto
## do trono por qualquer lado.
const GATILHO_Z := -16.0
const GATILHO_X := 26.0
const GATILHO_TRONO := 16.0

## [cena, peso] dos inimigos comuns.
const COMUNS := [
	["res://scenes/enemies/zombie_1.tscn", 2.0],
	# "lekroso" = o proximo do rodizio de `lekrosos_postos.gd` (todos os modelos,
	# nunca o mesmo duas vezes seguidas)
	["lekroso", 4.8],
	["res://scenes/enemies/the_cobalt_husker.tscn", 0.7],
]
const MAX_COMUNS := 5
## Entre um surgir e outro (s), por fase do Pastor.
const INTERVALO := [0.0, 7.0, 5.0, 3.5]
const ALCANCE := 220.0
## A praça (o raio útil, em volta do meio) e o quanto longe do Maycow nasce.
const RAIO_DA_PRACA := 44.0
const LONGE_MIN := 10.0
const LONGE_MAX := 32.0

## Munição por demanda: [item da arma, item da bala, tipo do municao_espalhada,
## quantidade, abaixo de quanto ela "está acabando"].
const MUNICOES := [
	["pistol", "pistol_ammo", "municao", 3, 10],
	["shotgun", "shotgun_ammo", "shotgun_municao", 2, 4],
	["mk3", "mk3_ammo", "mk3_municao", 18, 18],
	["granola", "granola_ammo", "foguete", 1, 2],
]
const MUNICAO_INTERVALO := 6.0
const MUNICAO_MAX_NO_CHAO := 5

var arena: Node3D
var pastor: CharacterBody3D
var taca: Node3D
var trono: Node3D
var _jogador: CharacterBody3D
var _disparou := false
var _lutando := false
var _acabou := false
var _comuns: Array = []
var _prazo_surgir := 2.0
var _prazo_municao := 4.0
var _municao_no_chao: Array = []
var _n_item := 0
var _rng := RandomNumberGenerator.new()


func montar(dono: Node3D) -> void:
	arena = dono
	_rng.randomize()
	# nada acontece até a cutscene: a chuva de fogo espera
	arena.set("chuva_ativa", false)
	_montar_trono()
	_montar_luz_do_trono()
	pastor = PASTOR.instantiate() as CharacterBody3D
	pastor.name = "pastor_seco"
	var raiz := arena.get_node_or_null("enemies")
	(raiz if raiz else arena).add_child(pastor)
	# sentado no trono dele, olhando pra ponte (+Z)
	pastor.sentar(Transform3D(Basis(Vector3.UP, PI), TRONO + Vector3(0.0, 0.0, 0.35)))
	pastor.died.connect(_ao_morrer_pastor)
	pastor.mudou_de_fase.connect(_ao_mudar_de_fase)
	taca = Taca.new()
	taca.name = "taca_do_pastor"
	arena.add_child(taca)
	taca.seguir(pastor.pose)


func _physics_process(delta: float) -> void:
	if _acabou or arena == null:
		return
	if not is_instance_valid(_jogador):
		_jogador = get_tree().get_first_node_in_group("player") as CharacterBody3D
		return
	if not _disparou:
		_piscar_trono(delta)
		var p := _jogador.global_position
		var no_pe := p.z < GATILHO_Z and absf(p.x) < GATILHO_X
		var perto := Vector2(p.x - TRONO.x, p.z - TRONO.z).length() < GATILHO_TRONO
		if (no_pe or perto) and not GlobalEvents.in_cutscene and _jogador.is_on_floor():
			_disparou = true
			_cutscene()
		return
	if not _lutando:
		return
	_surgir(delta)
	_municao(delta)


# ================================================================ a cutscene

func _cutscene() -> void:
	if is_instance_valid(_luz_trono):
		var apaga := create_tween()
		apaga.tween_property(_luz_trono, "light_energy", 0.0, 0.6)
		apaga.tween_callback(_luz_trono.queue_free)
	var c = CutsceneTrono.new()
	c.name = "cutscene_pastor_trono"
	arena.add_child(c)
	await c.rodar(arena, _jogador, pastor, taca, TRONO)
	if not is_instance_valid(pastor) or pastor.dead:
		return
	_lutando = true
	arena.set("chuva_ativa", true)
	arena.set("_chuva_prazo", 18.0)
	_prazo_surgir = 4.0
	pastor.comecar_luta(_jogador)


# ================================================================ a luta

func _ao_mudar_de_fase(fase: int) -> void:
	# a arena responde: a chuva de fogo vem já e mais vezes; dois inimigos
	# surgem de uma vez
	arena.set("chuva_espera_min", 32.0 / fase)
	arena.set("chuva_espera_max", 64.0 / fase)
	arena.set("_chuva_prazo", 2.0)
	_prazo_surgir = 0.0
	for i in 2:
		_surgir_um()


func _surgir(delta: float) -> void:
	_prazo_surgir -= delta
	_comuns = _comuns.filter(func(c) -> bool: return is_instance_valid(c) and not c.get("dead"))
	if _prazo_surgir > 0.0 or _comuns.size() >= MAX_COMUNS:
		return
	var fase := int(pastor.get("fase")) if is_instance_valid(pastor) else 1
	_prazo_surgir = INTERVALO[clampi(fase, 1, 3)] * _rng.randf_range(0.8, 1.3)
	_surgir_um()


func _surgir_um() -> void:
	_comuns = _comuns.filter(func(c) -> bool: return is_instance_valid(c) and not c.get("dead"))
	if _comuns.size() >= MAX_COMUNS or not is_instance_valid(_jogador):
		return
	var onde := _lugar_na_praca()
	if onde == Vector3.INF:
		return
	var cena := _sortear_cena()
	var casca := (load(cena) as PackedScene).instantiate() as Node3D
	var raiz := arena.get_node_or_null("enemies")
	(raiz if raiz else arena).add_child(casca)
	casca.global_position = onde + Vector3.UP * 0.3
	var para := _jogador.global_position - onde
	casca.rotation.y = atan2(-para.x, -para.z) if casca is CharacterBody3D else atan2(para.x, para.z)
	TELEPORTE.criar(arena, onde, 1.0, true)
	var corpo := _corpo_do_inimigo(casca)
	if corpo == null:
		return
	if not corpo.is_in_group("enemies"):
		corpo.add_to_group("enemies")
	# vêm direto pro Maycow, da praça inteira
	for p in ["distance_to_aproach", "activation_distance", "distancia_perseguir", "distancia_desistir",
			"distancia_coleira"]:
		if p in corpo:
			corpo.set(p, ALCANCE)
	if "permite_agarrao" in corpo:
		corpo.set("permite_agarrao", false)
	_comuns.append(corpo)


func _sortear_cena() -> String:
	var total := 0.0
	for c in COMUNS:
		total += float(c[1])
	var r := _rng.randf() * total
	for c in COMUNS:
		r -= float(c[1])
		if r <= 0.0:
			if String(c[0]) == "lekroso":
				return LekrososPostos.cena_do_proximo()
			return String(c[0])
	return String(COMUNS[0][0])


## Um ponto do chão da praça longe o bastante do Maycow (e fora do zigurate).
func _lugar_na_praca() -> Vector3:
	var espaco := arena.get_world_3d().direct_space_state
	for tentativa in 24:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * RAIO_DA_PRACA
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r + 2.0)
		if p.z < -26.0:
			continue
		var d := Vector2(p.x - _jogador.global_position.x, p.z - _jogador.global_position.z).length()
		if d < LONGE_MIN or d > LONGE_MAX:
			continue
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 12.0, p + Vector3.DOWN * 6.0, 3)
		var c := espaco.intersect_ray(q)
		if c and absf((c["position"] as Vector3).y) < 1.5:
			return c["position"]
	return Vector3.INF


func _corpo_do_inimigo(no: Node) -> Node:
	if "dead" in no and no.has_signal("died"):
		return no
	for filho in no.get_children():
		var c := _corpo_do_inimigo(filho)
		if c:
			return c
	return null


# ================================================================ a munição

func _municao(delta: float) -> void:
	_prazo_municao -= delta
	if _prazo_municao > 0.0:
		return
	_prazo_municao = MUNICAO_INTERVALO
	_municao_no_chao = _municao_no_chao.filter(func(n) -> bool: return is_instance_valid(n))
	for m in MUNICOES:
		if _municao_no_chao.size() >= MUNICAO_MAX_NO_CHAO:
			return
		if not SaveManager.tem_item(String(m[0])):
			continue
		if SaveManager.get_item_amount(String(m[1])) >= int(m[4]):
			continue
		# já tem uma dessa no chão esperando: não espalha outra
		var ja := false
		for n in _municao_no_chao:
			if String(n.get_meta("item", "")) == String(m[1]):
				ja = true
		if ja:
			continue
		var onde := _lugar_da_municao()
		if onde == Vector3.INF:
			continue
		_n_item += 1
		var id := "arena3_pastor_%s_%d_%d" % [String(m[2]), _n_item, Time.get_ticks_msec()]
		Municao._criar(arena, id, onde, int(m[3]), String(m[2]))
		var no := arena.get_node_or_null(NodePath(id))
		if no:
			_municao_no_chao.append(no)
			# um brilho pra achar no meio da luta
			var luz := OmniLight3D.new()
			luz.light_color = Color(1.0, 0.85, 0.4)
			luz.light_energy = 1.4
			luz.omni_range = 2.2
			luz.position.y = 0.4
			no.add_child(luz)


func _lugar_da_municao() -> Vector3:
	var espaco := arena.get_world_3d().direct_space_state
	for tentativa in 20:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(5.0, 15.0)
		var p := _jogador.global_position + Vector3(cos(a) * r, 0.0, sin(a) * r)
		if Vector2(p.x, p.z - 2.0).length() > RAIO_DA_PRACA or p.z < -26.0:
			continue
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 10.0, p + Vector3.DOWN * 8.0, 3)
		var c := espaco.intersect_ray(q)
		if c and absf((c["position"] as Vector3).y) < 1.5:
			return c["position"]
	return Vector3.INF


# ================================================================ o fim

func _ao_morrer_pastor() -> void:
	if _acabou:
		return
	_acabou = true
	_lutando = false
	arena.set("chuva_ativa", false)
	# todos caem com ele
	for c in _comuns:
		if is_instance_valid(c) and not c.get("dead") and c.has_method("die"):
			c.die()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != pastor and is_instance_valid(e) and e.get("dead") == false and e.has_method("die"):
			e.die()
	var hud := get_tree().root.get_node_or_null("GlobalEnemyHealthUI")
	if hud and hud.has_method("hide_if_showing"):
		hud.hide_if_showing(pastor)
	# o resgate do Jimmy (o golpe final em câmera lenta e a cena). A barra de
	# vida sai: cada um que caiu agora mostraria a dele por cima do resgate.
	await get_tree().create_timer(2.2, false).timeout
	var barra := get_tree().root.get_node_or_null("GlobalEnemyHealthUI")
	if barra:
		barra.queue_free()
	if is_instance_valid(arena) and arena.has_method("_fim_da_luta"):
		arena.set("_luta_acabou", true)
		arena._fim_da_luta()


# ================================================================ o trono

## A LUZ DO TRONO (2026-12-04): enquanto ele espera sentado, uma luz vermelha
## pisca no trono sem compasso — estouros curtos e apagões longos —, e de longe
## o vulto dele aparece e some. Apaga quando a cutscene começa.
var _luz_trono: OmniLight3D
var _luz_prazo := 0.0
var _luz_alvo := 0.0

func _montar_luz_do_trono() -> void:
	_luz_trono = OmniLight3D.new()
	_luz_trono.name = "luz_do_trono"
	_luz_trono.light_color = Color(1.0, 0.08, 0.04)
	_luz_trono.omni_range = 7.5
	_luz_trono.omni_attenuation = 1.3
	_luz_trono.light_energy = 0.0
	_luz_trono.shadow_enabled = false
	trono.add_child(_luz_trono)
	# na frente do encosto, na altura do peito dele
	_luz_trono.position = Vector3(0.0, 2.1, 1.4)


func _piscar_trono(delta: float) -> void:
	if not is_instance_valid(_luz_trono):
		return
	_luz_prazo -= delta
	if _luz_prazo <= 0.0:
		var acende := _rng.randf() < 0.4
		_luz_alvo = _rng.randf_range(2.2, 5.0) if acende else 0.0
		_luz_prazo = _rng.randf_range(0.05, 0.35) if acende else _rng.randf_range(0.4, 2.6)
	_luz_trono.light_energy = lerpf(_luz_trono.light_energy, _luz_alvo, clampf(delta * 22.0, 0.0, 1.0))


## O trono do tamanho dele, com os materiais do trono gigante da arena.
func _montar_trono() -> void:
	trono = Node3D.new()
	trono.name = "trono_do_pastor"
	arena.add_child(trono)
	trono.global_position = TRONO
	var pedra := _material_da_arena("pedra_esc", Color(0.12, 0.1, 0.1))
	var osso := _material_da_arena("osso", Color(0.62, 0.56, 0.46))
	var carne := _material_da_arena("carne", Color(0.35, 0.05, 0.05))
	# assento (o topo a 0,74 m), encosto alto em ogiva, braços com caveira
	_caixa(Vector3(0.0, 0.37, 0.05), Vector3(1.5, 0.74, 1.05), pedra)
	_caixa(Vector3(0.0, 0.76, 0.05), Vector3(1.4, 0.05, 0.95), carne)
	_caixa(Vector3(0.0, 1.7, -0.55), Vector3(1.6, 3.4, 0.22), pedra)
	for i in 5:
		var w := 1.6 * (1.0 - float(i + 1) / 6.0)
		_caixa(Vector3(0.0, 3.4 + 0.22 * i + 0.11, -0.55), Vector3(w, 0.22, 0.22), pedra)
	_espinho(Vector3(0.0, 4.5, -0.55), Vector3(0.0, 5.6, -0.6), 0.12, osso)
	for s in [-1.0, 1.0]:
		var x: float = s * 0.88
		_caixa(Vector3(x, 0.62, 0.1), Vector3(0.24, 1.24, 1.0), pedra)
		var caveira := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.16
		esf.height = 0.3
		caveira.mesh = esf
		caveira.material_override = osso
		trono.add_child(caveira)
		caveira.position = Vector3(x, 1.36, 0.5)
		_espinho(Vector3(x, 1.3, 0.1), Vector3(x + s * 0.55, 2.5, -0.1), 0.07, osso)
		# os pináculos do encosto
		_caixa(Vector3(s * 0.9, 1.9, -0.6), Vector3(0.24, 3.8, 0.3), pedra)
		_espinho(Vector3(s * 0.9, 3.8, -0.6), Vector3(s * 0.95, 5.0, -0.6), 0.1, osso)
		for k in 3:
			_espinho(Vector3(s * 1.0, 1.4 + k * 0.8, -0.6), Vector3(s * 1.6, 1.9 + k * 0.8, -0.6), 0.05, osso)
	# o sangue escorrendo do assento pro chão
	_caixa(Vector3(0.0, 0.02, 0.85), Vector3(1.1, 0.03, 0.9), carne)
	# colisão: ninguém passa por dentro
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	trono.add_child(corpo)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(1.9, 1.2, 1.4)
	forma.shape = caixa
	forma.position = Vector3(0.0, 0.6, -0.05)
	corpo.add_child(forma)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.25, 0.1)
	luz.light_energy = 1.6
	luz.omni_range = 5.0
	luz.position = Vector3(0.0, 2.6, 1.6)
	trono.add_child(luz)


func _caixa(centro: Vector3, tam: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	m.material_override = mat
	trono.add_child(m)
	m.position = centro


func _espinho(de: Vector3, ate: Vector3, raio: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = raio
	c.height = de.distance_to(ate)
	c.radial_segments = 6
	m.mesh = c
	m.material_override = mat
	trono.add_child(m)
	m.position = (de + ate) * 0.5
	var eixo := (ate - de).normalized()
	var giro := Vector3.UP.cross(eixo)
	if giro.length() > 0.0001:
		m.rotate(giro.normalized(), Vector3.UP.angle_to(eixo))


## O material de uma das peças do trono gigante (`SM_ar3_trono_<material>`).
func _material_da_arena(qual: String, reserva: Color) -> Material:
	var malha := arena.find_child("SM_ar3_trono_" + qual, true, false) as MeshInstance3D
	if malha and malha.mesh and malha.mesh.get_surface_count() > 0:
		var m := malha.get_active_material(0)
		if m:
			return m
	var s := StandardMaterial3D.new()
	s.albedo_color = reserva
	s.roughness = 0.85
	return s
