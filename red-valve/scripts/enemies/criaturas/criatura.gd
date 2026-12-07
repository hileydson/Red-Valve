extends CharacterBody3D

## AS CRIATURAS — a base dos cinco inimigos que vieram do outro lado em 2026-12:
## Bizentty (Capítulo 1), Rukist (2), Barat (3), Brutoy (4) e Taran (5).
##
## Cada uma é um scan estático riggado em `tools/blender/criaturas/` (malha +
## esqueleto + máscara de flexibilidade, SEM clipe nenhum). O corpo é posado
## por código a cada quadro (`criatura_pose.gd`), e o que é fino e solto —
## tentáculo, vinha, membrana, espinho — balança no shader
## (`shaders/enemies/criatura.gdshader`).
##
## O que mora AQUI é o que as cinco têm em comum, e é o mesmo CONTRATO de todo
## inimigo do jogo, pra arena, spawner, amuleto, finalização e arquivos
## funcionarem sem saber que elas são diferentes: grupo "enemies", `dead`,
## sinal `died`, `cutscene_mode`, `player`, `take_damage()`,
## `remover_em_silencio()`, `distance_to_aproach`, a barra de vida e o
## agarrão (`tipo_agarrao`, `agarrao_atacar()`, `agarrao_soltou()`, o som
## "growl_attack").
##
## E o jeito de levar tiro do Leo Weaky e do Pastor: caixas por região presas
## nos ossos (`folded_neighbor_limb.gd`, camada 8), tranco na parte atingida,
## feridas que ficam pingando, rastro de sangue quando ferida e cambaleio de
## quem leva muito de uma vez. Por cima disso, cada criatura PINGA SANGUE o
## tempo todo de algum lugar do corpo (`gotas` no `_cfg`): da lâmina, da boca,
## das garras — e a gota mancha o chão embaixo dela.
##
## O CÉREBRO é por AÇÕES: quando não está ocupada, a criatura escolhe uma
## (`_escolher(distância)`) entre as que já recarregaram, e a ação é uma
## corrotina (`_acao_<nome>`) que anda, gira, posa e golpeia, esperando com
## `await _ate(s)` — que devolve false se ela foi interrompida (tomou um tranco
## grande, morreu, entrou em cutscene). Sem ação pronta, ela se posiciona
## (`_aproximar`).
##
## O que cada subclasse dá: `_cfg()` (modelo, escala, vida, zonas, gotas,
## pele, vozes), `_posar(pose, dt)` (o corpo, quadro a quadro), `_escolher()`
## e as `_acao_*`. Os ganchos `_filtrar_dano()`, `_ao_levar_dano()`,
## `_limpar_acao()` e `_ao_chegar_na_arena()` são opcionais.

signal died

const Pose := preload("res://scripts/enemies/criaturas/criatura_pose.gd")
const Magia := preload("res://scripts/enemies/criaturas/criatura_magias.gd")
const Poderes := preload("res://scripts/enemies/pastor/pastor_poderes.gd")
const Sangue := preload("res://scripts/enemies/lekrosos/lekroso_sangue.gd")
const CaixaMembro := preload("res://scripts/enemies/folded_neighbor_limb.gd")
const Realidade := preload("res://scripts/systems/realidade_do_amuleto.gd")
const ShadowRoads := preload("res://scripts/npcs/shadow_roads.gd")
const FocoNoPlayer := preload("res://scripts/enemies/foco_no_player.gd")
const SANGUE_TIRO := preload("res://scenes/effects/sangue_tiro.tscn")
const SHADER := preload("res://shaders/enemies/criatura.gdshader")
const SOM_CARNE := "res://assets/sounds/player/blood_out.mp3"
const SOM_VENTO := "res://assets/sounds/leo_weak/garra_vento.ogg"
const SOM_GARRA := "res://assets/sounds/leo_weak/garra_carne.ogg"
const SOM_POUSO := "res://assets/sounds/leo_weak/pouso.ogg"
const GRAVIDADE := 20.0
## Cenário (chão e paredes), pros raios de chão e de parede.
const MASCARA_CENARIO := 3
## Caiu mais que isto abaixo do último chão: volta pro lado do Maycow.
const QUEDA_SEM_VOLTA := 9.0

## Eixos do modelo (iguais aos da `criatura_pose.gd`).
const EIXO_X := Vector3(1.0, 0.0, 0.0)
const EIXO_Y := Vector3(0.0, 1.0, 0.0)
const EIXO_Z := Vector3(0.0, 0.0, 1.0)

@export var enemy_name: String = ""
## A partir daqui ela percebe o Maycow e parte pra briga (o spawner e o
## povoamento dos cenários sobrescrevem).
@export var distance_to_aproach: float = 30.0
@export var permite_agarrao: bool = true
## Longe disto a física dorme (e acorda a 1,3x antes de dormir de novo).
@export var activation_distance: float = 120.0
@export var wander_radius: float = 28.0

var tipo_agarrao: String = "mordida"
var agarrao_rapido: bool = false
## Altura da cabeça (a câmera do agarrão olha pra ela).
var altura: float = 2.0
var max_health: int = 100
var current_health: int = 100
var iron_rusks_value: int = 10
var dead: bool = false
var cutscene_mode: bool = false
var invulnerable: bool = false
var player: Node3D = null
## Posta à mão num cenário (`criaturas_postos.gd`): morta, não volta.
var id_save: String = ""

var modelo: Node3D
var esqueleto: Skeleton3D
var pose: Pose
var material: ShaderMaterial
var cor_magia := Color(0.6, 0.2, 1.0)

var _cfg_cache: Dictionary = {}
var _malha: MeshInstance3D
var _escala := 1.0
var _rng := RandomNumberGenerator.new()
var _t := 0.0
## Relógio da pose (anda no `_posar`, que roda até com a física congelada no
## agarrão).
var _tp := 0.0
var _serie := 0
var _ocupado := false
var _acao := ""
var _espera := {}
var _vel_desejada := Vector3.ZERO
var _aceleracao := 8.0
var _olhar_para := Vector3.INF
var _giro_taxa := 6.0
var _gravidade_ligada := true
var _segura_beirada := true
var _passo_fase := 0.0
var _vel_plana := 0.0
var _zonas := {}
var _feridas: Array = []
var _dano_recente: Array = []
var _ultimo_grito := 0.0
var _ultimo_tiro_us := 0
var _rastro_dist := 0.0
var _ultima_pos := Vector3.ZERO
var _congelado := false
var _spawn_grace := 1.5
var _home := Vector3.ZERO
var _destino := Vector3.ZERO
var _troca_destino := 0.0
var _road_timer := 0.0
var _nav: NavigationAgent3D
var _nav_ok := false
var _nav_relogio := 0.0
var _ultimo_toque := 0.0
var _lado := 1.0
var _troca_lado := 0.0
## Mistura das poses de ação: nome -> peso atual / alvo / velocidade.
var _poses := {}
var _poses_alvo := {}
var _poses_vel := {}
## Pele: o que o `_process` empurra pro shader.
var _agitacao := 0.0
var _agitacao_alvo := 0.0
var _brilho := 0.0
var _brilho_alvo := 0.0
var _dano_flash := 0.0
var _dissolver := 0.0
var _morreu_em := 0.0
var _ultimo_chao := Vector3.ZERO
var _relogio_gota := 0.0
var _gotas: Array[Node3D] = []
var _em_arena := false
## A frente do corpo é o -Z (`_virar_pra`): o agarrão do `player_grab.gd`
## lê isto pra virar a criatura DE FRENTE pro Maycow.
var frente_no_menos_z := true
## Fração do dano normal da mordida do agarrão (1 = o de sempre).
var dano_agarrao := 1.0
## Lugar fechado: sem golpe que pula (ver `modo_cauteloso`).
var sem_pulo: bool = false
var _rosnado: AudioStreamPlayer3D
var _timer_proximidade: Timer
## Golpes de perto seguidos: depois de dois, cada criatura muda de jogo
## (recua, some, conjura) — senão, com o Maycow colado, só se via um golpe.
var _seguidos := 0
## Harness de fotos: >= 0 força a passada nessa velocidade (m/s) com o corpo
## parado no lugar.
var _debug_vel := -1.0


# ============================================================ a subclasse

## Ver o cabeçalho. Chaves: modelo, escala, altura, tiros, rusks, capsula
## (Vector2 raio/altura), zonas {nome: [osso, ponta, raio, mult]}, gotas
## [[osso, deslocamento no modelo, força]], pele {parâmetros do shader},
## voz (prefixo dos .ogg), vozes {tipo: quantos}, cor (a da magia),
## acompanhar (ossos cuja posição no mundo a pose devolve), agarrao.
func _cfg() -> Dictionary:
	return {}


func _posar(_p: Node, _dt: float) -> void:
	pass


func _escolher(_d: float) -> String:
	return ""


## Distância em que ela gosta de ficar quando não tem golpe pronto.
func _distancia_ideal() -> float:
	return 2.0


func _vel_andar() -> float:
	return float(_c("andar", 1.4))


func _vel_correr() -> float:
	return float(_c("correr", 3.5))


## Passada (m por ciclo do passo): a pose usa `_passo_fase` (0..1 por ciclo).
func _passada() -> float:
	return float(_c("passada", 1.2))


## Quanto do dano passa (a defesa de cada uma). 0 = bloqueou tudo.
func _filtrar_dano(_zona: String, quanto: int) -> int:
	return quanto


func _ao_levar_dano(_zona: String, _quanto: int) -> void:
	pass


## Desfaz o que a ação deixou no mundo (escudo, luz, laço de som) quando ela
## é interrompida ou a criatura morre.
func _limpar_acao() -> void:
	pass


func _ao_chegar_na_arena() -> void:
	pass


func _c(chave: String, padrao: Variant) -> Variant:
	return _cfg_cache.get(chave, padrao)


# ============================================================ ciclo de vida

func _ready() -> void:
	add_to_group("enemies")
	_rng.randomize()
	_cfg_cache = _cfg()
	collision_layer = 4
	collision_mask = 3
	floor_snap_length = 0.5
	floor_max_angle = deg_to_rad(50.0)
	altura = float(_c("altura", 2.0))
	cor_magia = _c("cor", cor_magia)
	tipo_agarrao = String(_c("agarrao", "mordida"))
	dano_agarrao = float(_c("dano_agarrao", 1.0))
	iron_rusks_value = int(_c("rusks", 10))
	if enemy_name == "":
		enemy_name = String(_c("nome", ""))
	var dano_pistola := 10
	var j := get_tree().get_first_node_in_group("player")
	if j and "damage_pistol" in j:
		dano_pistola = int(j.damage_pistol)
	max_health = int(_c("tiros", 12)) * dano_pistola
	current_health = max_health
	_home = global_position
	_destino = _home
	_ultima_pos = global_position
	_ultimo_chao = global_position

	var forma := CollisionShape3D.new()
	forma.name = "body_shape"
	var cap := CapsuleShape3D.new()
	var dim: Vector2 = _c("capsula", Vector2(0.5, 1.8))
	cap.radius = dim.x
	cap.height = maxf(dim.y, dim.x * 2.05)
	forma.shape = cap
	forma.position.y = cap.height * 0.5
	add_child(forma)

	_montar_modelo()
	_montar_zonas()
	_montar_gotas()
	_montar_toque()
	_montar_audio()
	_montar_nav()
	ShadowRoads.setup(get_tree())
	player = _acha_player()

	_timer_proximidade = Timer.new()
	_timer_proximidade.wait_time = 0.5
	_timer_proximidade.autostart = true
	add_child(_timer_proximidade)
	_timer_proximidade.timeout.connect(_checa_proximidade)


func _montar_modelo() -> void:
	var cena := load(String(_c("modelo", ""))) as PackedScene
	if cena == null:
		push_error("criatura: modelo nao achado (%s)" % String(_c("modelo", "")))
		return
	modelo = cena.instantiate() as Node3D
	modelo.name = "modelo"
	# o .glb olha pro +Z: meia volta (o corpo olha pro -Z)
	modelo.rotation.y = PI
	_escala = float(_c("escala", 1.0))
	modelo.scale = Vector3.ONE * _escala
	add_child(modelo)
	esqueleto = modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	var malhas := modelo.find_children("*", "MeshInstance3D", true, false)
	if not malhas.is_empty():
		_malha = malhas[0] as MeshInstance3D
		_vestir(_malha)
	if esqueleto:
		pose = Pose.new()
		pose.name = "pose"
		pose.set("dono", self)
		var seguir: PackedStringArray = _c("acompanhar", PackedStringArray())
		pose.set("acompanhar", seguir)
		esqueleto.add_child(pose)


## Troca o material do .glb pelo das criaturas, com as MESMAS texturas.
func _vestir(m: MeshInstance3D) -> void:
	var orig := m.get_active_material(0) as BaseMaterial3D
	material = ShaderMaterial.new()
	material.shader = SHADER
	if orig:
		material.set_shader_parameter("textura_cor", orig.albedo_texture)
		var mr: Texture2D = orig.roughness_texture if orig.roughness_texture else orig.metallic_texture
		if mr:
			material.set_shader_parameter("textura_mr", mr)
		if orig.normal_texture:
			material.set_shader_parameter("textura_normal", orig.normal_texture)
	var pele: Dictionary = _c("pele", {})
	for k in pele:
		material.set_shader_parameter(String(k), pele[k])
	m.material_override = material


func _montar_audio() -> void:
	_rosnado = AudioStreamPlayer3D.new()
	_rosnado.name = "growl_attack"
	var caminho := _som_voz("ataque", 1)
	if ResourceLoader.exists(caminho):
		_rosnado.stream = load(caminho)
	_rosnado.volume_db = 2.0
	_rosnado.max_distance = 50.0
	_rosnado.unit_size = 8.0
	add_child(_rosnado)
	var t := Timer.new()
	t.wait_time = _rng.randf_range(5.0, 10.0)
	t.autostart = true
	add_child(t)
	t.timeout.connect(func() -> void:
		t.wait_time = _rng.randf_range(6.0, 13.0)
		if not dead and not _congelado and not cutscene_mode and not _ocupado:
			falar("ronco"))


func _montar_nav() -> void:
	_nav = NavigationAgent3D.new()
	_nav.path_desired_distance = 0.8
	_nav.target_desired_distance = 1.0
	_nav.avoidance_enabled = false
	# os cenários gerados usam a camada 4 do navmesh, a cidade a 1
	_nav.navigation_layers = 0xFFFF
	add_child(_nav)


func _montar_toque() -> void:
	var toque := Area3D.new()
	toque.name = "toque"
	toque.collision_layer = 0
	toque.collision_mask = 1
	var tc := CollisionShape3D.new()
	var ts := CapsuleShape3D.new()
	var dim: Vector2 = _c("capsula", Vector2(0.5, 1.8))
	ts.radius = dim.x + 0.35
	ts.height = maxf(dim.y, ts.radius * 2.05)
	tc.shape = ts
	toque.add_child(tc)
	toque.position.y = ts.height * 0.5
	add_child(toque)
	toque.body_entered.connect(_no_toque)


func _checa_proximidade() -> void:
	if dead:
		if is_instance_valid(_timer_proximidade):
			_timer_proximidade.stop()
		return
	if not is_instance_valid(player):
		player = _acha_player()
		if not is_instance_valid(player):
			return
	var d := global_position.distance_to(player.global_position)
	if d <= activation_distance and _congelado:
		_congelado = false
		velocity = Vector3.ZERO
		_spawn_grace = 1.0
		set_physics_process(true)
	elif d > activation_distance * 1.3 and not _congelado and not _ocupado:
		_congelado = true
		velocity = Vector3.ZERO
		set_physics_process(false)


func _acha_player() -> Node3D:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("player") as Node3D


func _na_arena() -> bool:
	if not is_inside_tree() or get_tree() == null:
		return false
	var cena := get_tree().current_scene
	return cena != null and cena.scene_file_path.contains("battlefield")


func _agora() -> float:
	return Time.get_ticks_msec() / 1000.0


func _vivo() -> bool:
	return not dead and is_inside_tree() and not cutscene_mode


# ============================================================ o passo

func _physics_process(delta: float) -> void:
	_t += delta
	if _spawn_grace > 0.0:
		_spawn_grace -= delta
	if dead:
		if not is_on_floor():
			velocity.y -= GRAVIDADE * delta
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		move_and_slide()
		return
	if _caiu_do_mundo():
		return
	if not is_instance_valid(player) or not player.is_inside_tree():
		player = _acha_player()
	var arena := _na_arena()
	if arena and not _em_arena:
		_em_arena = true
		_home = global_position
		_ao_chegar_na_arena()
	elif not arena:
		_em_arena = false
	if cutscene_mode:
		if _ocupado:
			_interromper()
		_vel_desejada = Vector3.ZERO
		if is_instance_valid(player):
			_olhar_para = player.global_position
		_mover(delta)
		return
	# sem o amuleto no pescoço do Maycow ela vira sombra e não o enxerga mais
	if not arena and Realidade.atualizar_disfarce(self):
		if _ocupado:
			_interromper()
		_olhar_para = Vector3.INF
		_vagar(delta)
		_mover(delta)
		return
	if not _ocupado:
		_pensar(delta)
	_mover(delta)
	_rastro()
	_gotejar(delta)


func _process(delta: float) -> void:
	if material == null:
		return
	_agitacao = move_toward(_agitacao, _agitacao_alvo, delta * 1.5)
	_brilho = move_toward(_brilho, _brilho_alvo, delta * 2.5)
	_dano_flash = move_toward(_dano_flash, 0.0, delta * 5.0)
	var ferida := 1.0 - float(current_health) / float(maxi(max_health, 1))
	material.set_shader_parameter("agitacao", clampf(_agitacao + ferida * 0.35, 0.0, 1.5))
	material.set_shader_parameter("brilho", _brilho)
	material.set_shader_parameter("dano", _dano_flash)
	material.set_shader_parameter("dissolver", _dissolver)


func _pensar(delta: float) -> void:
	var d := _dist_jogador()
	var briga := _em_arena or d <= distance_to_aproach
	if not briga or not is_instance_valid(player):
		_agitacao_alvo = 0.0
		_olhar_para = Vector3.INF
		_brigando = false
		_vagar(delta)
		return
	_agitacao_alvo = 0.5
	_olhar_para = player.global_position
	# um de cada vez (`foco_no_player.gd`): sem a vez, ronda o Maycow
	if not FocoNoPlayer.tem_vez(self, player):
		_vel_desejada = FocoNoPlayer.rumo_de_ronda(self, player, delta) * _vel_andar()
		return
	# viu o Maycow agora: ronda um pouco antes do primeiro golpe
	if not _brigando:
		_brigando = true
		_respiro_ate = _agora() + _sorteio_respiro() * 0.6
	if _agora() < _respiro_ate:
		_rondar(delta)
		return
	if _spawn_grace <= 0.0:
		var acao := _escolher(d)
		if acao != "":
			_fazer(acao)
			return
	_aproximar(d, delta)


## A CALMA (2026-12-05: "ótimos, porém muito frenéticos"). Cada criatura pode
## dizer no `_cfg`:
##   "forca"        fração do dano de tudo o que ela acerta (`_f`);
##   "ritmo"        multiplica toda recarga (`_recarregar`);
##   "respiro"      Vector2 (s): depois de cada ação ela RONDA o Maycow esse
##                  tempo sem atacar — vaga perto dele, num ponto sorteado a
##                  uns metros, olhando pra ele;
##   "dano_agarrao" fração da mordida do agarrão (`player_grab`).
## Sem as chaves, é a criatura de antes (o Taran).
var _respiro_ate := 0.0
var _brigando := false
var _ponto_ronda := Vector3.INF
var _troca_ronda := 0.0

func _f(dano: int) -> int:
	return maxi(1, int(round(float(dano) * float(_c("forca", 1.0)))))


func _sorteio_respiro() -> float:
	var r: Vector2 = _c("respiro", Vector2.ZERO)
	return _rng.randf_range(r.x, r.y)


func _rondar(delta: float) -> void:
	_troca_ronda -= delta
	var perto_do_ponto := _ponto_ronda != Vector3.INF and _dist_xz(_ponto_ronda, global_position) < 0.8
	if _ponto_ronda == Vector3.INF or _troca_ronda <= 0.0 or perto_do_ponto:
		_troca_ronda = _rng.randf_range(1.6, 3.0)
		var ang := _rng.randf() * TAU
		_ponto_ronda = player.global_position + Vector3(cos(ang), 0.0, sin(ang)) * _rng.randf_range(4.0, 8.0)
	var dir := _direcao_para(_ponto_ronda)
	_vel_desejada = dir * _vel_andar()


## Sem golpe pronto: chega na distância dela e rodeia o Maycow.
func _aproximar(d: float, delta: float) -> void:
	var ideal := _distancia_ideal()
	var alvo := player.global_position
	if d > ideal + 1.2:
		var dir := _direcao_para(alvo)
		_vel_desejada = dir * (_vel_correr() if d > ideal + 5.0 else lerpf(_vel_andar(), _vel_correr(), 0.5))
	elif d < ideal - 1.0:
		_vel_desejada = -_para_jogador() * _vel_andar()
	else:
		_troca_lado -= delta
		if _troca_lado <= 0.0:
			_troca_lado = _rng.randf_range(2.5, 6.0)
			_lado = -_lado
		var p := _para_jogador()
		var lado := Vector3(-p.z, 0.0, p.x) * _lado
		_vel_desejada = (lado + p * 0.15).normalized() * _vel_andar() * 0.8


func _mover(delta: float) -> void:
	if _debug_vel >= 0.0:
		_vel_plana = _debug_vel
		_passo_fase = fposmod(_passo_fase + _debug_vel * delta / maxf(_passada(), 0.1), 1.0)
		return
	var h := Vector3(velocity.x, 0.0, velocity.z)
	var quer := _vel_desejada
	quer.y = 0.0
	# não anda pra fora da beirada (a arena é uma plataforma)
	if _segura_beirada and quer.length() > 0.2 and is_on_floor() and not _chao_a_frente(quer.normalized(), 1.3):
		quer = Vector3.ZERO
	h = h.move_toward(quer, _aceleracao * delta)
	velocity.x = h.x
	velocity.z = h.z
	if _gravidade_ligada:
		if is_on_floor():
			velocity.y = minf(velocity.y, 0.0)
			_ultimo_chao = global_position
		else:
			velocity.y -= GRAVIDADE * delta
	else:
		velocity.y = 0.0
	var olhar := _olhar_para
	if olhar == Vector3.INF and h.length() > 0.4:
		olhar = global_position + h
	if olhar != Vector3.INF:
		var dd := olhar - global_position
		dd.y = 0.0
		if dd.length() > 0.2:
			var quer_y := atan2(-dd.x, -dd.z)
			var falta := absf(angle_difference(rotation.y, quer_y))
			rotation.y = lerp_angle(rotation.y, quer_y, clampf(delta * _giro_taxa * (1.0 + falta * 0.6), 0.0, 1.0))
	move_and_slide()
	_vel_plana = Vector2(velocity.x, velocity.z).length()
	# o passo anda com o chão que o corpo cobre (o pé não patina)
	var frente := -global_basis.z
	var sinal := 1.0 if Vector3(velocity.x, 0.0, velocity.z).dot(frente) >= -0.1 else -1.0
	_passo_fase = fposmod(_passo_fase + sinal * _vel_plana * delta / maxf(_passada(), 0.1), 1.0)


func _chao_a_frente(dir: Vector3, metros: float) -> bool:
	var p := global_position + dir * metros
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 3.0, MASCARA_CENARIO, [get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# ============================================================ vagar

func _vagar(delta: float) -> void:
	_troca_destino -= delta
	if _troca_destino <= 0.0 or _dist_xz(global_position, _destino) < 1.5:
		_sorteia_destino()
	if ShadowRoads.has_map():
		_segura_na_rua(delta)
	var dir := _direcao_para(_destino)
	_vel_desejada = dir * _vel_andar() * 0.75


func _sorteia_destino() -> void:
	_troca_destino = _rng.randf_range(8.0, 18.0)
	for _i in 10:
		var ang := _rng.randf() * TAU
		var r := _rng.randf_range(wander_radius * 0.25, wander_radius)
		var cand := _home + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		if ShadowRoads.has_map() and not ShadowRoads.is_road(cand):
			continue
		_destino = cand
		return
	_destino = _home


func _segura_na_rua(delta: float) -> void:
	_road_timer -= delta
	if _road_timer > 0.0:
		return
	_road_timer = 0.5
	if ShadowRoads.is_road(global_position):
		return
	var p := ShadowRoads.nearest(global_position, 25.0)
	if p != global_position:
		_destino = p
		_troca_destino = 8.0


func _direcao_para(ponto: Vector3) -> Vector3:
	_nav_relogio -= get_physics_process_delta_time()
	if _nav_relogio <= 0.0:
		_nav_relogio = 0.3
		_nav_ok = false
		if is_inside_tree():
			var mapa := get_world_3d().navigation_map
			if not NavigationServer3D.map_get_regions(mapa).is_empty():
				var perto := NavigationServer3D.map_get_closest_point(mapa, global_position)
				_nav_ok = _dist_xz(perto, global_position) <= 3.0
		if _nav_ok:
			_nav.target_position = ponto
	var destino := ponto
	if _nav_ok and not _nav.is_navigation_finished():
		destino = _nav.get_next_path_position()
	var dir := destino - global_position
	dir.y = 0.0
	if dir.length() < 0.2:
		return Vector3.ZERO
	return dir.normalized()


# ============================================================ as ações

func _fazer(acao: String) -> void:
	if not has_method("_acao_" + acao):
		return
	_serie += 1
	var minha := _serie
	_ocupado = true
	_acao = acao
	if acao in _corpo_a_corpo():
		_seguidos += 1
	elif acao != "cambalear":
		_seguidos = 0
	if OS.has_environment("CRIATURA_LOG"):
		print("[criatura] %s %s (vida %d/%d, a %.1f m)" % [name, acao, current_health, max_health, _dist_jogador()])
	await call("_acao_" + acao)
	if minha == _serie and not dead and acao != "cambalear":
		_respiro_ate = _agora() + _sorteio_respiro()
		_ponto_ronda = Vector3.INF
	if minha == _serie and not dead:
		_ocupado = false
		_acao = ""
		_vel_desejada = Vector3.ZERO
		_gravidade_ligada = true
		_segura_beirada = true
		_brilho_alvo = 0.0
		_soltar_poses()


## Espera `s` s de jogo. false = a ação foi interrompida (não continue).
func _ate(s: float) -> bool:
	var minha := _serie
	if not is_inside_tree():
		return false
	await get_tree().create_timer(maxf(s, 0.0), false).timeout
	return minha == _serie and _vivo()


func _interromper() -> void:
	_serie += 1
	_ocupado = false
	_acao = ""
	_vel_desejada = Vector3.ZERO
	_gravidade_ligada = true
	_segura_beirada = true
	_brilho_alvo = 0.0
	_soltar_poses()
	_limpar_acao()


func _pode(acao: String) -> bool:
	# lugar fechado (o inferno 5): golpe que pula não existe (`modo_cauteloso`)
	if sem_pulo and acao in _c("pulos", []):
		return false
	return _agora() >= float(_espera.get(acao, 0.0))


## O MODO CAUTELOSO (2026-12-07, só no inferno 5 — mapa fechado de
## corredores): anda e corre mais devagar (`lento`), espera mais entre um
## golpe e outro (`cautela` multiplica o ritmo e alonga o respiro em que ela
## ronda o Maycow) e não dá golpe que PULA (as ações em "pulos" no `_cfg`).
## Quem chama é o `inferno_5.gd`, logo depois de pôr a criatura na cena.
func modo_cauteloso(lento: float, cautela: float) -> void:
	sem_pulo = true
	_cfg_cache["andar"] = float(_c("andar", 1.4)) * lento
	_cfg_cache["correr"] = float(_c("correr", 3.5)) * lento
	_cfg_cache["ritmo"] = float(_c("ritmo", 1.0)) * cautela
	var r: Vector2 = _c("respiro", Vector2.ZERO)
	_cfg_cache["respiro"] = Vector2(r.x + 1.5, r.y + 3.0) * cautela


## Recarga da ação. Fora da arena tudo demora mais: na rua o encontro se
## anuncia; a luta completa é na arena.
func _recarregar(acao: String, segundos: float) -> void:
	var k := 1.0 if _em_arena else 1.35
	k *= float(_c("ritmo", 1.0))
	_espera[acao] = _agora() + segundos * k * _rng.randf_range(0.85, 1.2)


# ============================================================ as poses de ação

## Liga a pose `nome` (peso 1) em `mistura` s. `_aplicar_poses` (chamado no
## `_posar` da subclasse) põe por cima do corpo.
func _pose(nome: String, mistura: float = 0.15, peso: float = 1.0) -> void:
	for k in _poses_alvo.keys():
		if k != nome:
			_poses_alvo[k] = 0.0
			_poses_vel[k] = 1.0 / maxf(mistura, 0.02)
	_poses_alvo[nome] = peso
	_poses_vel[nome] = 1.0 / maxf(mistura, 0.02)
	if not _poses.has(nome):
		_poses[nome] = 0.0


## Soma uma pose sem apagar as outras (asas abertas por cima do bote).
func _pose_junto(nome: String, mistura: float = 0.15, peso: float = 1.0) -> void:
	_poses_alvo[nome] = peso
	_poses_vel[nome] = 1.0 / maxf(mistura, 0.02)
	if not _poses.has(nome):
		_poses[nome] = 0.0


func _soltar_poses(mistura: float = 0.25) -> void:
	for k in _poses_alvo.keys():
		_poses_alvo[k] = 0.0
		_poses_vel[k] = 1.0 / maxf(mistura, 0.02)


func _peso_pose(nome: String) -> float:
	return float(_poses.get(nome, 0.0))


## Quanto das poses de ação está ligado (0..1): o andar/respirar cede isso.
func _peso_acao() -> float:
	var m := 0.0
	for k in _poses:
		m = maxf(m, float(_poses[k]))
	return clampf(m, 0.0, 1.0)


## `tabela`: {pose: {osso: [[eixo, graus], ...]}}.
func _aplicar_poses(p: Node, tabela: Dictionary, dt: float) -> void:
	for k in _poses_alvo.keys():
		var atual := float(_poses.get(k, 0.0))
		_poses[k] = move_toward(atual, float(_poses_alvo[k]), dt * float(_poses_vel.get(k, 6.0)))
	for k in _poses:
		var w := float(_poses[k])
		if w <= 0.001 or not tabela.has(k):
			continue
		var forma := w * w * (3.0 - 2.0 * w)
		var giros: Dictionary = tabela[k]
		for osso in giros:
			if String(osso) == "_desloc":
				p.call("d", "root", (giros[osso] as Vector3) * forma)
				continue
			for par in giros[osso]:
				p.call("g", String(osso), par[0], float(par[1]) * forma)


# ============================================================ golpes

## Golpe de perto num arco à frente. true = pegou.
func _acertar(alcance: float, angulo: float, dano: int, empurrao: float, alto: float = 0.0) -> bool:
	if not is_instance_valid(player):
		return false
	var rel := player.global_position - global_position
	var dy := rel.y
	rel.y = 0.0
	if rel.length() > alcance or dy > altura + 0.8 or dy < -1.4:
		return false
	var frente := -global_basis.z
	if rel.length() > 0.8 and rad_to_deg(frente.angle_to(rel.normalized())) > angulo:
		return false
	var ok := Poderes.ferir(player, _f(dano), global_position, empurrao, alto, 1.0)
	if ok:
		Poderes.som_3d(self, SOM_GARRA, 0.0, _rng.randf_range(0.8, 1.05))
	return ok


func _vento(tom: float = 1.0) -> void:
	Poderes.som_3d(self, SOM_VENTO, 0.0, _rng.randf_range(0.85, 1.15) * tom)


## Tenta o agarrão de propósito (o bote): só vale perto e de frente.
func _tentar_agarrar() -> bool:
	if not permite_agarrao or not is_instance_valid(player):
		return false
	if _dist_jogador() > 2.3:
		return false
	return _tenta_agarrao(player)


func _tremer(forca: float) -> void:
	if not is_instance_valid(player):
		return
	var k := clampf(1.0 - _dist_jogador() / 30.0, 0.15, 1.0) * forca
	GlobalUtils.shake_camera(0.2 + 0.3 * k, 0.1 + 0.4 * k)
	GlobalUtils.vibrate_controller(null, 0.35 * k, 0.6 * k, 0.22)


## Salto balístico até `ate` (no chão). Corrotina; false = interrompido.
func _saltar(ate: Vector3, duracao: float, pico: float) -> bool:
	if sem_pulo:
		return false
	var de := global_position
	# dentro de prédio o pulo não atravessa o teto
	var meio := (de + ate) * 0.5 + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(meio, meio + Vector3.UP * (pico + altura + 1.0), MASCARA_CENARIO, [get_rid()])
	var teto := get_world_3d().direct_space_state.intersect_ray(q)
	if not teto.is_empty():
		pico = clampf((teto["position"] as Vector3).y - maxf(de.y, ate.y) - altura - 0.3, 0.2, pico)
	_gravidade_ligada = false
	_segura_beirada = false
	_vel_desejada = Vector3.ZERO
	velocity = Vector3.ZERO
	var minha := _serie
	var t := 0.0
	while t < duracao:
		if minha != _serie or not _vivo():
			_gravidade_ligada = true
			return false
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var k := clampf(t / duracao, 0.0, 1.0)
		var alvo := de.lerp(ate, k) + Vector3.UP * pico * 4.0 * k * (1.0 - k)
		velocity = (alvo - global_position) / maxf(get_physics_process_delta_time(), 0.001)
		velocity.y = 0.0 if k < 1.0 else velocity.y
		global_position.y = alvo.y
		move_and_slide()
		velocity = Vector3.ZERO
	_gravidade_ligada = true
	_segura_beirada = true
	return minha == _serie and _vivo()


## Some num efeito e aparece em `ate`. `efeito`: Callable(onde) chamado na
## saída e na chegada (poça, névoa...).
func _teleportar(ate: Vector3, sumir: float = 0.45, surgir: float = 0.45, efeito: Callable = Callable()) -> bool:
	_vel_desejada = Vector3.ZERO
	invulnerable = true
	_trocar_zonas(false)
	if efeito.is_valid():
		efeito.call(global_position)
	var tw := create_tween()
	tw.tween_property(self, "_dissolver", 1.0, sumir)
	if not await _ate(sumir):
		_dissolver = 0.0
		invulnerable = false
		_trocar_zonas(true)
		return false
	global_position = ate
	velocity = Vector3.ZERO
	_ultimo_chao = ate
	if is_instance_valid(player):
		var dd := player.global_position - global_position
		dd.y = 0.0
		if dd.length() > 0.1:
			rotation.y = atan2(-dd.x, -dd.z)
	if efeito.is_valid():
		efeito.call(ate)
	var tw2 := create_tween()
	tw2.tween_property(self, "_dissolver", 0.0, surgir)
	var ok := await _ate(surgir)
	_dissolver = 0.0
	invulnerable = false
	_trocar_zonas(true)
	return ok


# ============================================================ dano

func take_damage(amount) -> void:
	if dead:
		return
	_dano(_zona_pelo_golpe(), int(amount), false)


func dano_no_membro(zona: String, quanto: int) -> void:
	if dead:
		return
	_dano(zona, quanto, true)


func _dano(zona: String, quanto: int, por_caixa: bool) -> void:
	if invulnerable or cutscene_mode:
		return
	var onde := _centro_da_zona(zona)
	var passa := _filtrar_dano(zona, quanto)
	if passa <= 0:
		return
	var agora := _agora()
	_dano_recente.append([agora, passa])
	if _dano_recente.size() > 40:
		_dano_recente.pop_front()
	current_health = clampi(current_health - passa, 0, max_health)
	_dano_flash = clampf(_dano_flash + 0.6, 0.0, 1.0)
	if is_instance_valid(player) and player.has_method("add_cogblade_power"):
		player.add_cogblade_power(float(passa), onde)
	_mostra_barra()
	_sangue_do_tiro(onde)
	var agora_us := Time.get_ticks_usec()
	if agora_us - _ultimo_tiro_us > 60000:
		_ultimo_tiro_us = agora_us
		_reagir_ao_tiro(zona)
	_ferida(zona, passa, onde)
	if current_health <= 0:
		die()
		return
	if agora - _ultimo_grito > 0.9:
		_ultimo_grito = agora
		falar("dor")
	_ao_levar_dano(zona, passa)
	if not _ocupado or _acao in _interrompiveis():
		var janela := 0
		for dd in _dano_recente:
			if agora - float(dd[0]) < 1.2:
				janela += int(dd[1])
		if janela >= int(max_health * 0.18):
			_dano_recente.clear()
			_fazer("cambalear")


## As ações de perto (as que contam em `_seguidos`).
func _corpo_a_corpo() -> Array:
	return []


## Ações que um tranco grande corta no meio (as outras vão até o fim).
func _interrompiveis() -> Array:
	return []


func _acao_cambalear() -> void:
	_vel_desejada = -_para_jogador() * 0.8
	_pose("dano", 0.08)
	falar("dor")
	var peito := global_position + Vector3.UP * altura * 0.6
	Sangue.estouro(get_tree().current_scene, peito, global_basis.z + Vector3.UP * 0.3, 1.1)
	await _ate(0.9)


func _reagir_ao_tiro(zona: String) -> void:
	if pose == null:
		return
	var de := player.global_position if is_instance_valid(player) else global_position - global_basis.z
	var dir := global_position - de
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else global_basis.z
	var z: Dictionary = _zonas.get(zona, {})
	var osso := String(z.get("osso", ""))
	if osso == "":
		return
	pose.call("impacto", osso, Vector3.UP.cross(dir), float(z.get("tranco", 14.0)))


func _ferida(zona: String, quanto: int, onde: Vector3) -> void:
	var z: Dictionary = _zonas.get(zona, {})
	if z.is_empty():
		return
	z["dano"] = int(z["dano"]) + quanto
	if quanto >= int(max_health * 0.06):
		Sangue.estouro(get_tree().current_scene, onde, (onde - global_position).normalized() + Vector3.UP * 0.2, 1.0)
		Poderes.som_3d(self, SOM_CARNE, -3.0, _rng.randf_range(0.8, 1.0))
	var limite := int(max_health * 0.08)
	while int(z["dano"]) >= limite and _feridas.size() < 10:
		z["dano"] = int(z["dano"]) - limite
		var pivo := Node3D.new()
		(z["pivo"] as Node3D).add_child(pivo)
		pivo.position = (z["ponta"] as Vector3) * _rng.randf_range(0.1, 0.9) \
			+ Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.05, 0.05))
		var pg := Sangue.pingos(clampf(0.4 + 0.08 * _feridas.size(), 0.4, 1.0))
		pivo.add_child(pg)
		pg.emitting = true
		_feridas.append(pivo)
		_gotas.append(pivo)


func _sangue_do_tiro(onde: Vector3) -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var s := SANGUE_TIRO.instantiate()
	cena.add_child(s)
	s.global_position = onde
	var cam := get_viewport().get_camera_3d()
	if cam:
		var para := cam.global_position - onde
		if para.length() > 0.05:
			s.look_at(onde + para.normalized(), Vector3.UP)


func _zona_pelo_golpe() -> String:
	var cam := get_viewport().get_camera_3d()
	var melhor := String(_c("zona_padrao", "corpo"))
	var menor := 0.8
	if cam:
		var o := cam.global_position
		var d := -cam.global_basis.z
		for zona in _zonas:
			var c := _centro_da_zona(zona)
			var rel := c - o
			var ao_longo := rel.dot(d)
			if ao_longo < 0.0:
				continue
			var fora := (rel - d * ao_longo).length()
			if fora < menor:
				menor = fora
				melhor = zona
	return melhor


func _centro_da_zona(zona: String) -> Vector3:
	var z: Dictionary = _zonas.get(zona, {})
	if not z.is_empty() and is_instance_valid(z["forma"]):
		return (z["forma"] as Node3D).global_position
	return global_position + Vector3.UP * altura * 0.55


func _mostra_barra() -> void:
	if not is_inside_tree():
		return
	var root := get_tree().root
	var ui = root.get_node_or_null("GlobalEnemyHealthUI")
	if ui == null:
		ui = load("res://scripts/ui/global_enemy_health.gd").new()
		ui.name = "GlobalEnemyHealthUI"
		root.add_child(ui)
	ui.show_health(self, tr(enemy_name), current_health, max_health)


func _esconde_barra() -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	var ui := get_tree().root.get_node_or_null("GlobalEnemyHealthUI")
	if ui != null and ui.has_method("hide_if_showing"):
		ui.hide_if_showing(self)


func die() -> void:
	if dead:
		return
	_interromper()
	dead = true
	_morreu_em = _agora()
	_tp = 0.0
	velocity = Vector3.ZERO
	_vel_desejada = Vector3.ZERO
	invulnerable = false
	_dissolver = 0.0
	_agitacao_alvo = 1.2
	falar("morte")
	_trocar_zonas(false)
	collision_layer = 0
	_pose("morte", 0.35)
	died.emit()
	SaveManager.add_iron_rusks(iron_rusks_value)
	if id_save != "":
		SaveManager.guardar_inimigo(id_save, {"morto": true})
	var cena := get_tree().current_scene
	for i in 3:
		Sangue.estouro(cena, global_position + Vector3.UP * altura * (0.3 + 0.2 * i),
			Vector3(_rng.randf_range(-1, 1), 0.6, _rng.randf_range(-1, 1)), 1.2)
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
		if is_inside_tree():
			Sangue.poca(get_tree(), get_world_3d(), global_position, altura * 1.1, 6.0, 90.0)
			_agitacao_alvo = 0.0)
	get_tree().create_timer(16.0, false).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var tw := create_tween()
		tw.tween_property(self, "_dissolver", 1.0, 2.2)
		tw.tween_callback(queue_free))


func remover_em_silencio() -> void:
	_interromper()
	dead = true
	set_physics_process(false)
	_esconde_barra()
	queue_free()


## Caiu do mapa (ou da arena): volta do lado do Maycow, saindo do chão como
## quem se teleporta. Sem Maycow por perto, some.
func _caiu_do_mundo() -> bool:
	if _spawn_grace > 0.0 or not _gravidade_ligada:
		return false
	if global_position.y > _ultimo_chao.y - QUEDA_SEM_VOLTA and global_position.y > -200.0:
		return false
	if not is_instance_valid(player):
		remover_em_silencio()
		return true
	var volta := _ponto_no_chao_perto(4.0, 7.0)
	if volta == Vector3.INF:
		remover_em_silencio()
		return true
	_interromper()
	global_position = volta
	velocity = Vector3.ZERO
	_ultimo_chao = volta
	_dissolver = 1.0
	create_tween().tween_property(self, "_dissolver", 0.0, 0.6)
	Magia.nevoa(get_tree().current_scene, volta + Vector3.UP, cor_magia, 1.2)
	return true


# ============================================================ regiões e sangue

func _montar_zonas() -> void:
	if esqueleto == null:
		return
	var zonas: Dictionary = _c("zonas", {})
	for zona in zonas:
		var d: Array = zonas[zona]
		var i := esqueleto.find_bone(String(d[0]))
		if i < 0:
			continue
		var base := esqueleto.get_bone_global_rest(i)
		var fim_sk: Vector3
		if d[1] is Vector3:
			fim_sk = base.origin + (d[1] as Vector3) / _escala
		else:
			fim_sk = esqueleto.get_bone_global_rest(esqueleto.find_bone(String(d[1]))).origin
		var local := (base.affine_inverse() * fim_sk) * _escala
		var att := BoneAttachment3D.new()
		att.name = "zona_" + zona
		att.bone_name = String(d[0])
		esqueleto.add_child(att)
		var pivo := Node3D.new()
		pivo.name = "pivo"
		pivo.scale = Vector3.ONE / maxf(_escala, 1e-5)
		att.add_child(pivo)
		var area := Area3D.new()
		area.name = "membro_" + zona
		area.collision_layer = 8
		area.collision_mask = 0
		area.monitoring = false
		area.set_script(CaixaMembro)
		area.set("membro", zona)
		area.set("multiplicador", float(d[3]))
		area.set("dono", self)
		pivo.add_child(area)
		var forma := _capsula(local, float(d[2]))
		area.add_child(forma)
		_zonas[zona] = {"area": area, "forma": forma, "pivo": pivo, "dano": 0, "osso": String(d[0]),
			"ponta": local, "tranco": float(d[4]) if d.size() > 4 else 14.0}


func _capsula(local: Vector3, raio: float) -> CollisionShape3D:
	var forma := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	var comp := maxf(local.length(), 0.02)
	cap.radius = raio
	cap.height = maxf(comp + raio * 2.0, raio * 2.05)
	forma.shape = cap
	forma.position = local * 0.5
	if local.length() > 0.001:
		var eixo := local.normalized()
		var giro := Vector3.UP.cross(eixo)
		if giro.length() > 0.0001:
			forma.rotate(giro.normalized(), Vector3.UP.angle_to(eixo))
		elif eixo.y < 0.0:
			forma.rotate(Vector3.RIGHT, PI)
	return forma


func _trocar_zonas(ligadas: bool) -> void:
	for zona in _zonas:
		var a := _zonas[zona]["area"] as Area3D
		if is_instance_valid(a):
			a.collision_layer = 8 if ligadas and not dead else 0
	if not dead:
		collision_layer = 4 if ligadas else 0


## O sangue que pinga o tempo todo de algum lugar do corpo (`gotas`).
func _montar_gotas() -> void:
	if esqueleto == null:
		return
	for g in _c("gotas", []):
		var osso := String(g[0])
		var i := esqueleto.find_bone(osso)
		if i < 0:
			continue
		var base := esqueleto.get_bone_global_rest(i)
		var att := BoneAttachment3D.new()
		att.name = "gota_" + osso
		att.bone_name = osso
		esqueleto.add_child(att)
		var pivo := Node3D.new()
		pivo.scale = Vector3.ONE / maxf(_escala, 1e-5)
		att.add_child(pivo)
		var ponto := Node3D.new()
		# o deslocamento vem no espaço do modelo, em metros
		ponto.position = (base.basis.orthonormalized().inverse() * (g[1] as Vector3))
		pivo.add_child(ponto)
		var pg := Sangue.pingos(float(g[2]))
		ponto.add_child(pg)
		pg.emitting = true
		_gotas.append(ponto)


## De vez em quando a gota que caiu mancha o chão embaixo do ponto.
func _gotejar(delta: float) -> void:
	_relogio_gota -= delta
	if _relogio_gota > 0.0 or _gotas.is_empty() or not is_on_floor():
		return
	_relogio_gota = _rng.randf_range(0.5, 1.1)
	var g := _gotas[_rng.randi() % _gotas.size()]
	if not is_instance_valid(g):
		return
	var c := Sangue.chao(get_world_3d(), g.global_position, 4.0, [get_rid()])
	if not c.is_empty():
		Sangue.mancha(get_tree(), c["position"], c["normal"], _rng.randf_range(0.08, 0.18), "gota", 30.0)


func _rastro() -> void:
	var ferido := 1.0 - float(current_health) / float(maxi(max_health, 1))
	if ferido < 0.15 or not is_on_floor():
		_ultima_pos = global_position
		return
	_rastro_dist += global_position.distance_to(_ultima_pos)
	_ultima_pos = global_position
	if _rastro_dist >= lerpf(1.8, 0.6, ferido):
		_rastro_dist = 0.0
		var p := global_position + Vector3(_rng.randf_range(-0.3, 0.3), 0.6, _rng.randf_range(-0.3, 0.3))
		var c := Sangue.chao(get_world_3d(), p, 2.0, [get_rid()])
		if not c.is_empty():
			Sangue.mancha(get_tree(), c["position"], c["normal"], lerpf(0.3, 0.8, ferido), "rastro", 45.0)


# ============================================================ voz

func _som_voz(tipo: String, n: int) -> String:
	return "%s%s_%d.ogg" % [String(_c("voz", "")), tipo, n]


## "grito", "ataque", "dor", "ronco", "morte" e o que a criatura tiver
## (`vozes` no `_cfg`: quantas variações de cada).
func falar(tipo: String, volume: float = 0.0) -> void:
	var vozes: Dictionary = _c("vozes", {})
	var n := int(vozes.get(tipo, 0))
	if n <= 0:
		return
	var caminho := _som_voz(tipo, _rng.randi_range(1, n))
	var vol := {"grito": 3.0, "ataque": 1.0, "dor": -1.0, "ronco": -4.0, "morte": 4.0}
	Poderes.som_3d(self, caminho, float(vol.get(tipo, 0.0)) + volume, _rng.randf_range(0.94, 1.06))


func som(nome: String, volume: float = 0.0, tom: float = 1.0) -> AudioStreamPlayer3D:
	var caminho := "%s%s.ogg" % [String(_c("sons", "")), nome]
	return Poderes.som_3d(self, caminho, volume, tom * _rng.randf_range(0.95, 1.05))


# ============================================================ agarrão

func _no_toque(corpo: Node3D) -> void:
	if dead or not is_instance_valid(corpo) or cutscene_mode:
		return
	if not (corpo == player or corpo.is_in_group("player")):
		return
	var agora := _agora()
	if agora - _ultimo_toque < 0.8:
		return
	_ultimo_toque = agora
	_tenta_agarrao(corpo)


## Ver `player_grab.gd`. true = o toque foi consumido.
func _tenta_agarrao(corpo: Node3D) -> bool:
	if not permite_agarrao or dead:
		return false
	if Realidade.oculto():
		return false
	if not corpo.has_method("grab_from_touch"):
		return false
	if not is_inside_tree() or get_tree() == null:
		return false
	return corpo.grab_from_touch(self)


func agarrao_atacar() -> void:
	_pose("agarrao", 0.12)
	_agitacao_alvo = 1.2
	falar("ataque", 2.0)


func agarrao_soltou() -> void:
	_soltar_poses(0.35)
	_agitacao_alvo = 0.5


# ============================================================ apoio

func _dist_jogador() -> float:
	if not is_instance_valid(player):
		return 999.0
	return _dist_xz(player.global_position, global_position)


func _dist_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _para_jogador() -> Vector3:
	if not is_instance_valid(player):
		return -global_basis.z
	var d := player.global_position - global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else -global_basis.z


func _virar_pra(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() > 0.05:
		rotation.y = atan2(-d.x, -d.z)


func _no_chao(p: Vector3) -> Vector3:
	var excluir: Array[RID] = [get_rid()]
	if is_instance_valid(player) and player is CollisionObject3D:
		excluir.append((player as CollisionObject3D).get_rid())
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 8.0, MASCARA_CENARIO, excluir)
	var c := get_world_3d().direct_space_state.intersect_ray(q)
	return c["position"] if c else Vector3.INF


## Um ponto de chão a `dmin`–`dmax` m do Maycow, sem parede no caminho dele
## até lá e no mesmo nível (± 2,5 m).
func _ponto_no_chao_perto(dmin: float, dmax: float, atras: bool = false) -> Vector3:
	if not is_instance_valid(player):
		return Vector3.INF
	var base := player.global_position
	var espaco := get_world_3d().direct_space_state
	for i in 16:
		var a := _rng.randf() * TAU
		if atras:
			var costas := player.global_basis.z
			costas.y = 0.0
			if costas.length() > 0.01:
				a = atan2(costas.z, costas.x) + _rng.randf_range(-0.9, 0.9)
		var p := base + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(dmin, dmax)
		var c := _no_chao(Vector3(p.x, base.y, p.z))
		if c == Vector3.INF or absf(c.y - (base.y - 1.0)) > 2.5:
			continue
		var q := PhysicsRayQueryParameters3D.create(base + Vector3.UP * 0.5, c + Vector3.UP * 0.5, MASCARA_CENARIO)
		if not espaco.intersect_ray(q).is_empty():
			continue
		return c
	return Vector3.INF


## Uma pose de andar de bípede / de aranha usa isto: seno do ciclo com fase.
func _ciclo(fase: float) -> float:
	return sin((_passo_fase + fase) * TAU)
