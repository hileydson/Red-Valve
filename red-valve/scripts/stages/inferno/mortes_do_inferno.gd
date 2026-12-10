extends Node

## AS MORTES NOS INFERNOS 1 E 2 (2026-12-06).
##
##   - O corpo se DESINTEGRA logo depois de cair (antes alguns ficavam de pé,
##     travados, até o tempo deles acabar): a pele queima em manchas com a
##     borda em brasa (`dissolver_corpo.gd`, o da Dona Nice) e o que sobra
##     some. A criatura usa o dissolver que já tem (`_dissolver`).
##   - Cada inimigo morto devolve `CURA` (7%) do sangue do Maycow, além dos
##     rusks: o sangue sai do corpo num cordão de gotas que voa até o peito
##     dele, e a cura entra quando a última gota chega.
##
## Quem cria: `inferno.gd`, só nas cenas do inferno 1 e do inferno 2.

const DissolverCorpo := preload("res://scripts/effects/dissolver_corpo.gd")
const CURA := 0.07
const GOTAS := 16
const ESPERA_DISSOLVER := 1.1
const DURACAO_DISSOLVER := 1.6
const SOM_GOTA := "res://assets/sounds/igreja/gota_sangue.ogg"
const SOM_CHEGOU := "res://assets/sounds/player/blood_out.mp3"
const COR_SANGUE := Color(0.62, 0.0, 0.03)
const COR_BRILHO := Color(1.0, 0.18, 0.12)

var _vistos := {}
var _relogio := 0.0
var _malha_gota: SphereMesh


func _ready() -> void:
	# o `dissipar_mortos.gd` (GlobalUtils) sai do caminho onde este já desfaz o corpo
	add_to_group("mortes_do_inferno")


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


func _ao_morrer(e: Node) -> void:
	if not is_instance_valid(e) or not (e is Node3D):
		return
	var cena := get_tree().current_scene as Node3D
	if cena == null or not cena.is_ancestor_of(e):
		return
	_sangue_pro_maycow(e as Node3D)
	_desintegrar(e as Node3D)


# ------------------------------------------------------------- desintegrar

func _desintegrar(e: Node3D) -> void:
	await get_tree().create_timer(ESPERA_DISSOLVER, false).timeout
	if not is_instance_valid(e) or not e.is_inside_tree():
		return
	# a raiz de embrulho (zumbi, vizinho, sombras) some junto
	var raiz: Node3D = e
	var pai := e.get_parent()
	if pai is Node3D and not (pai == get_tree().current_scene) and pai.get_child_count() == 1:
		raiz = pai as Node3D
	var t := e.create_tween()
	if "_dissolver" in e:
		# a criatura já se dissolve sozinha: só adianta o relógio dela
		t.tween_property(e, "_dissolver", 1.0, DURACAO_DISSOLVER)
	else:
		var corpo = DissolverCorpo.vestir(e)
		t.tween_method(func(k: float) -> void: corpo.parametro("dissolver", k),
			0.0, 1.0, DURACAO_DISSOLVER).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_brasas(e.global_position + Vector3.UP * 1.0)
	# esconde (não apaga): cada inimigo ainda tem timers da própria morte
	# rodando, e eles terminam sozinhos sem achar o corpo no meio do caminho
	t.tween_callback(func() -> void:
		if is_instance_valid(raiz):
			raiz.visible = false
		if is_instance_valid(e):
			(e as CollisionObject3D).collision_layer = 0
			(e as CollisionObject3D).collision_mask = 0)


## Um punhado de brasas subindo de onde o corpo queima.
func _brasas(onde: Vector3) -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	for i in 14:
		var caixa := BoxMesh.new()
		caixa.size = Vector3.ONE * randf_range(0.04, 0.09)
		var mi := MeshInstance3D.new()
		mi.mesh = caixa
		mi.material_override = _mat(Color(1.0, randf_range(0.25, 0.5), 0.08, 1.0), true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cena.add_child(mi)
		var p := onde + Vector3(randf_range(-0.5, 0.5), randf_range(-0.8, 0.6), randf_range(-0.5, 0.5))
		mi.global_position = p
		var dur := randf_range(1.0, 1.9)
		var mat := mi.material_override as StandardMaterial3D
		var t := mi.create_tween().set_parallel(true)
		t.tween_property(mi, "global_position", p + Vector3(randf_range(-0.4, 0.4), randf_range(1.2, 2.4), randf_range(-0.4, 0.4)), dur) \
			.set_delay(randf_range(0.0, 1.0)).set_trans(Tween.TRANS_SINE)
		t.tween_property(mat, "albedo_color:a", 0.0, dur).set_delay(randf_range(0.3, 1.0))
		t.chain().tween_callback(mi.queue_free)


# ------------------------------------------------------- o sangue que volta

func _sangue_pro_maycow(e: Node3D) -> void:
	var jogador := get_tree().get_first_node_in_group("player") as Node3D
	if jogador == null or int(jogador.get("current_health")) <= 0:
		return
	var cena := get_tree().current_scene
	if _malha_gota == null:
		_malha_gota = SphereMesh.new()
		_malha_gota.radius = 0.5
		_malha_gota.height = 1.0
		_malha_gota.radial_segments = 10
		_malha_gota.rings = 5
	var origem := e.global_position + Vector3.UP * 1.1
	var chegaram := [0]
	_tocar(SOM_GOTA, e.global_position, -2.0, 0.9)
	for i in GOTAS:
		var gota := MeshInstance3D.new()
		gota.mesh = _malha_gota
		gota.material_override = _mat(COR_SANGUE.lerp(COR_BRILHO, randf() * 0.5), false)
		gota.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gota.scale = Vector3.ONE * randf_range(0.08, 0.16)
		cena.add_child(gota)
		var p0 := origem + Vector3(randf_range(-0.35, 0.35), randf_range(-0.4, 0.4), randf_range(-0.35, 0.35))
		gota.global_position = p0
		# sobe num arco antes de mergulhar no peito dele
		var lado := Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5))
		var p1 := p0 + Vector3.UP * randf_range(1.2, 2.4) + lado
		var dur := randf_range(0.55, 0.85)
		var t := gota.create_tween()
		t.tween_interval(i * 0.035)
		t.tween_method(func(k: float) -> void:
			if not is_instance_valid(jogador):
				return
			var alvo := jogador.global_position + Vector3.UP * 0.35
			var a := p0.lerp(p1, k)
			var b := p1.lerp(alvo, k)
			gota.global_position = a.lerp(b, k)
			gota.scale = Vector3.ONE * lerpf(0.14, 0.05, k), 0.0, 1.0, dur) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(func() -> void:
			gota.queue_free()
			chegaram[0] += 1
			if chegaram[0] == GOTAS:
				_curar(jogador))


func _curar(jogador: Node3D) -> void:
	if not is_instance_valid(jogador) or int(jogador.get("current_health")) <= 0:
		return
	var maximo := int(jogador.get("max_health"))
	var cura := maxi(1, roundi(maximo * CURA))   # (ceil de 7,000000001 dava 8)
	jogador.set("current_health", mini(maximo, int(jogador.get("current_health")) + cura))
	_tocar(SOM_CHEGOU, jogador.global_position, -6.0, 1.4)
	# um anel vermelho abre em volta dele
	var cena := get_tree().current_scene
	if cena == null:
		return
	var anel := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.88
	tor.outer_radius = 1.0
	anel.mesh = tor
	anel.material_override = _mat(Color(COR_BRILHO, 0.9), true)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cena.add_child(anel)
	anel.global_position = jogador.global_position + Vector3.DOWN * 0.3
	anel.scale = Vector3.ONE * 0.4
	var mat := anel.material_override as StandardMaterial3D
	var t := anel.create_tween().set_parallel(true)
	t.tween_property(anel, "scale", Vector3(1.6, 0.5, 1.6), 0.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(anel, "global_position:y", anel.global_position.y + 0.9, 0.4)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	t.chain().tween_callback(anel.queue_free)


func _mat(cor: Color, aditivo: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if aditivo:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = cor
	return m


func _tocar(caminho: String, onde: Vector3, volume: float, tom: float) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var cena := get_tree().current_scene
	if cena == null:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = load(caminho)
	a.volume_db = volume
	a.pitch_scale = tom
	cena.add_child(a)
	a.global_position = onde
	a.play()
	a.finished.connect(a.queue_free)
