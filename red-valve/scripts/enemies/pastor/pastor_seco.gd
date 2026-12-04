extends CharacterBody3D

## O PASTOR SECO — o líder dos Anti-Lopes e o último chefe do jogo (arena 3,
## Capítulo 5). O modelo é o `the_anti_lopes_boss.glb` (cópia do da intro, que
## lá aparece gigante), em `ESCALA`: maior que o Maycow, sem ser gigante.
##
## ==========================================================================
## A LUTA (estilo Doom: ele nunca fica parado, e cada golpe se anuncia)
##
##   perto     golpe (um machado), combo (três, andando), esmagar (a pancada
##             no chão com a onda), AGARRÃO pelo pescoço (`pastor_agarrao.gd`)
##   médio     estocada (avança 4 m golpeando), investida (corre reto com
##             tudo; bater na parede o deixa tonto)
##   longe     salto (cai em cima do Maycow com uma onda de fogo), bolas de
##             fogo, pilares de fogo em linha até o Maycow
##   sempre    escudo de sangue quando apanha demais (bala não entra; acaba
##             num estouro que empurra), e a partir da fase 2 o teleporte
##             (some e surge atrás, já batendo)
##
##   fase 1 (100–66%)  o pastor
##   fase 2 (66–33%)   ruge, pega fogo no corpo, fica mais rápido; teleporte
##   fase 3 (< 33%)    ruge de novo, a chuva de fogo da arena cai mais, os
##                     poderes vêm em dobro
##
## ==========================================================================
## O DANO (o mesmo jeito dos lekrosos)
##
## Caixas de acerto por região (camada 4, `folded_neighbor_limb.gd`); cada
## tiro: tranco na parte atingida (`pastor_pose.impacto`), meio passo pra
## trás, sangue do tiro. As regiões que apanham muito ganham FERIDAS que
## pingam sem parar, ferido ele deixa RASTRO no chão, pancada grande espirra, e
## quem tira muito de uma vez o faz cambalear.
##
## O CONTRATO de todo inimigo: grupo "enemies", `dead`, `died`,
## `cutscene_mode`, `take_damage()`, `remover_em_silencio()`, barra de chefe.
## A finalização do parasita não pega nele (pasta "/pastor/" na lista de
## chefes do `player_finalizacao.gd`).

signal died
## O salto do começo da luta acabou (ele está no chão, perto do Maycow).
signal pronto
## Passou pra fase 2 ou 3 (o rugido): a arena responde.
signal mudou_de_fase(fase: int)

const Pose := preload("res://scripts/enemies/pastor/pastor_pose.gd")
const Poderes := preload("res://scripts/enemies/pastor/pastor_poderes.gd")
const Agarrao := preload("res://scripts/enemies/pastor/pastor_agarrao.gd")
const CaixaMembro := preload("res://scripts/enemies/folded_neighbor_limb.gd")
const Sangue := preload("res://scripts/enemies/lekrosos/lekroso_sangue.gd")
const SANGUE_TIRO := preload("res://scenes/effects/sangue_tiro.tscn")
const FOGO_CORPO := preload("res://scenes/effects/parasite_fire.tscn")
const TELEPORTE := preload("res://scripts/effects/teleporte_dona_nice.gd")

const MODELO := "res://assets/3d_model/enemies/the_anti_lopes_boss.glb"
## O material que vem no .glb é TRANSPARENTE (alpha com pré-passo de
## profundidade, sem cull, metálico 1): girando, a textura atravessava o próprio
## corpo. Como na cena da intro (`the_anti_lopes.tscn`), troca por um material
## liso só com a textura — opaco, sólido.
const TEXTURA := "res://assets/3d_model/enemies/the_anti_lopes_boss_texture_0.png"
const ESCALA := 1.6
const SONS := "res://assets/sounds/pastor/"
const SOM_PASSO := "res://assets/sounds/enemies/the_cobalt_husker/steps.mp3"
const SOM_TELEPORTE_SOME := "res://assets/sounds/igreja/teleporte_some.ogg"
const SOM_TELEPORTE_SURGE := "res://assets/sounds/igreja/teleporte_surge.ogg"
const SOM_CARNE := "res://assets/sounds/player/blood_out.mp3"

## Os nomes dos clipes do .glb não dizem o que eles são (como no zombie.glb):
## cada um foi medido pelos ossos. [nome nosso, clipe do .glb]
const CLIPES := {
	"parado": "Spear_Walk",
	"andar": "Sword_Shout",
	"correr": "Charged_Spell_Cast_2",
	"golpe": "Shot_and_Slow_Fall_Backward",
	"combo": "Running",
	"estocada": "Skill_02",
	"esmagar": "Attack",
	"salto": "Axe_Spin_Attack",
	"conjurar": "Basic_Jump",
	"cambalear": "Strangled_and_Fall_Forward",
	"provocar": "Idle_11",
	"morrer": "Walking",
}
const LACOS := ["parado", "andar", "correr"]
## Clipes que guardam o deslocamento do quadril (o resto fica no lugar: quem
## anda é o corpo).
const COM_RAIZ := ["morrer"]

## Vida: 90 tiros de pistola (a Dona Nice é 30, a Drizzi 40).
const TIROS_PARA_MORRER := 90
const FASE_2 := 0.66
const FASE_3 := 0.33

## Regiões: [osso, ponta (osso ou deslocamento), raio (m), multiplicador]
const ZONAS := {
	"cabeca": ["Head", Vector3(0.0, 14.0, 6.0), 0.2, 1.6],
	"tronco": ["Spine01", "neck", 0.3, 1.0],
	"cintura": ["Hips", "Spine01", 0.27, 0.9],
	"braco_l": ["LeftArm", "LeftHand", 0.12, 0.75],
	"braco_r": ["RightArm", "RightHand", 0.12, 0.75],
	"coxa_l": ["LeftUpLeg", "LeftLeg", 0.15, 0.75],
	"coxa_r": ["RightUpLeg", "RightLeg", 0.15, 0.75],
	"canela_l": ["LeftLeg", "LeftFoot", 0.12, 0.7],
	"canela_r": ["RightLeg", "RightFoot", 0.12, 0.7],
}

@export var enemy_name: String = "PASTOR_NOME"
var max_health: int = 900
var current_health: int = 900
var dead := false
var cutscene_mode := true
var invulnerable := false

var player: CharacterBody3D
var modelo: Node3D
var esqueleto: Skeleton3D
var anim: AnimationPlayer
var pose
var fase := 1

var _ativo := false
var _serie := 0
var _ocupado := false
var _vel_desejada := Vector3.ZERO
var _olhar_para := Vector3.INF
var _giro_taxa := 6.0
var _gravidade := true
var _espera := {}
var _zonas := {}
var _feridas: Array = []
var _bolha_escudo: MeshInstance3D
var _escudado := false
var _dano_recente: Array = []   # [t, dano]
var _ultimo_tiro_us := 0
var _ultimo_grito := 0.0
var _rastro_dist := 0.0
var _ultima_pos := Vector3.ZERO
var _passo_t := 0.0
var _fogo_no_corpo: Node3D
var _recuo_ate := 0.0
var _recuo_dir := Vector3.ZERO
var _fase_pendente := 0
var _clipe := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 3
	floor_snap_length = 0.6
	_rng.randomize()
	var dano_pistola := 10
	var j := get_tree().get_first_node_in_group("player")
	if j and "damage_pistol" in j:
		dano_pistola = int(j.damage_pistol)
	max_health = TIROS_PARA_MORRER * dano_pistola
	current_health = max_health

	var forma := CollisionShape3D.new()
	forma.name = "forma"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.55
	cap.height = 2.45
	forma.shape = cap
	forma.position.y = 1.25
	add_child(forma)

	modelo = (load(MODELO) as PackedScene).instantiate() as Node3D
	modelo.name = "modelo"
	# o .glb olha pro +Z: meia volta (o corpo olha pro -Z)
	modelo.rotation.y = PI
	modelo.scale = Vector3.ONE * ESCALA
	add_child(modelo)
	var solido := StandardMaterial3D.new()
	solido.albedo_texture = load(TEXTURA)
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = solido
	esqueleto = modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	anim = modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_montar_clipes()
	pose = Pose.new()
	pose.name = "pose"
	pose.descida_sentado = 0.32 * ESCALA / 1.6
	pose.recuo_sentado = 0.36 * ESCALA / 1.6
	esqueleto.add_child(pose)
	_montar_zonas()
	# a arena é noite: uma brasa no peito dele (e no chão em volta) pra ele
	# nunca virar só silhueta
	var brasa := OmniLight3D.new()
	brasa.name = "brasa"
	brasa.light_color = Color(1.0, 0.32, 0.12)
	brasa.light_energy = 1.3
	brasa.omni_range = 5.5
	brasa.omni_attenuation = 1.4
	brasa.position = Vector3(0.0, 1.9, -0.9)
	add_child(brasa)
	_tocar("parado", 0.0)
	_ultima_pos = global_position


# ================================================================== os clipes

func _montar_clipes() -> void:
	if anim == null:
		return
	var lib := AnimationLibrary.new()
	for nome in CLIPES:
		var original := String(CLIPES[nome])
		if not anim.has_animation(original):
			continue
		var a := (anim.get_animation(original) as Animation).duplicate(true) as Animation
		a.loop_mode = Animation.LOOP_LINEAR if nome in LACOS else Animation.LOOP_NONE
		if not nome in COM_RAIZ:
			_tirar_raiz(a)
		lib.add_animation(nome, a)
	anim.add_animation_library(&"p", lib)


## O quadril fica no lugar no plano do chão (a altura continua: o salto sobe,
## o esmagar agacha): quem anda é o corpo, senão o modelo escorrega pra fora
## da cápsula e volta de um pulo na troca de clipe.
func _tirar_raiz(a: Animation) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		if not String(a.track_get_path(t)).ends_with(":Hips"):
			continue
		if a.track_get_key_count(t) == 0:
			continue
		var v0: Vector3 = a.track_get_key_value(t, 0)
		for k in a.track_get_key_count(t):
			var v: Vector3 = a.track_get_key_value(t, k)
			a.track_set_key_value(t, k, Vector3(v0.x, v.y, v0.z))


func _tocar(nome: String, mistura: float = 0.2, vel: float = 1.0) -> void:
	if anim == null:
		return
	var n := "p/" + nome
	if not anim.has_animation(n):
		return
	_clipe = nome
	anim.play(n, mistura, vel)


func duracao_do_clipe(nome: String) -> float:
	var n := "p/" + nome
	return anim.get_animation(n).length if anim and anim.has_animation(n) else 1.0


# ================================================================== a cutscene

## No trono: sentado, a taça na mão esquerda, parado.
func sentar(onde: Transform3D) -> void:
	cutscene_mode = true
	_ativo = false
	_gravidade = false
	global_transform = onde
	pose.sentado = 1.0
	pose.taca = 1.0
	_tocar("parado", 0.0)


## Levanta devagar (`duracao` s) e dá um passo à frente.
func levantar(duracao: float = 2.6) -> void:
	_tocar("parado", 0.4)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pose, "sentado", 0.0, duracao).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(pose, "taca", 0.0, duracao * 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(pose, "curvar", 8.0, duracao * 0.5).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_property(pose, "curvar", 0.0, 0.6)
	await tw.finished
	_gravidade = true


## Anda até `ate` em passo de cutscene (o clipe de andar, devagar e pesado).
func andar_ate(ate: Vector3, vel: float = 1.6) -> void:
	_tocar("andar", 0.3, 0.8)
	_olhar_para = ate
	while is_inside_tree():
		var falta := ate - global_position
		falta.y = 0.0
		if falta.length() < 0.25:
			break
		_vel_desejada = falta.normalized() * vel
		await get_tree().physics_frame
	_vel_desejada = Vector3.ZERO
	_tocar("parado", 0.3)


## Pega o Maycow pelo pescoço e arremessa (sem dano: a cutscene do trono).
func agarrar_na_cutscene(alvo: CharacterBody3D) -> void:
	player = alvo
	var tw := create_tween()
	tw.tween_property(pose, "agarrar", 1.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var ag := Agarrao.new()
	add_child(ag)
	await ag.rodar(self, alvo, true)
	create_tween().tween_property(pose, "agarrar", 0.0, 0.5)


## A luta começa: ele salta até perto do Maycow (de cima do zigurate) e vem.
func comecar_luta(alvo: CharacterBody3D) -> void:
	player = alvo
	cutscene_mode = false
	_gravidade = true
	pose.sentado = 0.0
	pose.taca = 0.0
	pose.agarrar = 0.0
	pose.lancar = 0.0
	_mostra_barra()
	_ativo = true
	falar("rugido")
	await _salto(true)
	pronto.emit()
	_cerebro()


# ================================================================== a física

func _physics_process(delta: float) -> void:
	if dead:
		if not is_on_floor():
			velocity.y -= 18.0 * delta
			move_and_slide()
		return
	var agora := Time.get_ticks_msec() / 1000.0
	var alvo := _vel_desejada
	if agora < _recuo_ate:
		alvo = _recuo_dir * 1.6
	var ac := 14.0 if alvo.length() > velocity.length() else 18.0
	var h := Vector3(velocity.x, 0.0, velocity.z).lerp(Vector3(alvo.x, 0.0, alvo.z), clampf(delta * ac, 0.0, 1.0))
	velocity.x = h.x
	velocity.z = h.z
	if _gravidade:
		velocity.y = velocity.y - 22.0 * delta if not is_on_floor() else -0.5
	else:
		velocity.y = 0.0
	move_and_slide()
	# virar pro alvo do olhar (o Maycow, quase sempre)
	var olha := _olhar_para
	if olha == Vector3.INF and is_instance_valid(player) and _ativo:
		olha = player.global_position
	if olha != Vector3.INF:
		var d := olha - global_position
		d.y = 0.0
		if d.length() > 0.05:
			var quer := atan2(-d.x, -d.z)
			rotation.y = lerp_angle(rotation.y, quer, clampf(delta * _giro_taxa, 0.0, 1.0))
	_passos(delta)
	_rastro()
	if _ativo and global_position.y < -60.0:
		# caiu da agulha: volta pro meio da praça
		global_position = Vector3(0.0, 2.0, 0.0)
		velocity = Vector3.ZERO


func _passos(delta: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	if v < 0.6 or not is_on_floor():
		return
	_passo_t -= delta * v
	if _passo_t <= 0.0:
		_passo_t = 1.4
		Poderes.som_3d(self, SOM_PASSO, -2.0, randf_range(0.55, 0.65))
		if v > 4.0:
			GlobalUtils.shake_camera(0.08, 0.05)


## Ferido, ele deixa rastro: quanto menos vida, mais perto uma mancha da outra.
func _rastro() -> void:
	var ferido := 1.0 - float(current_health) / float(max_health)
	if ferido < 0.12 or not is_on_floor():
		_ultima_pos = global_position
		return
	_rastro_dist += global_position.distance_to(_ultima_pos)
	_ultima_pos = global_position
	var passo := lerpf(1.6, 0.45, ferido)
	if _rastro_dist >= passo:
		_rastro_dist = 0.0
		var p := global_position + Vector3(_rng.randf_range(-0.3, 0.3), 0.6, _rng.randf_range(-0.3, 0.3))
		var c = Sangue.chao(get_world_3d(), p, 2.0, [get_rid()])
		if c:
			var v := Vector2(velocity.x, velocity.z)
			Sangue.mancha(get_tree(), c["position"], c["normal"], lerpf(0.35, 0.9, ferido), "rastro", 45.0,
				atan2(v.x, v.y) if v.length() > 0.2 else INF)


# ================================================================== o cérebro

func _vivo() -> bool:
	return is_inside_tree() and not dead and _ativo


## Ele não fica em cima o tempo todo: vem em ONDAS. Uma onda é uma pressão
## curta (uns golpes e poderes seguidos), e depois um RESPIRO em que ele vaga
## pela praça ou some e reaparece noutro canto do mapa, provocando — o Maycow
## tem de ir atrás dele pra acabar a luta. Cada fase encurta o respiro e
## alonga a pressão.
func _cerebro() -> void:
	while _vivo():
		var golpes := _rng.randi_range(2, 3) + (fase - 1)
		while golpes > 0 and _vivo():
			if await _pausa_obrigatoria():
				continue
			var acao := _escolher()
			if acao == "":
				await _perseguir(_rng.randf_range(0.4, 0.9))
				continue
			_espera[acao] = Time.get_ticks_msec() / 1000.0 + _recarga(acao)
			await _fazer(acao)
			golpes -= 1
			if _vivo():
				await _perseguir(_rng.randf_range(0.3, 0.7) / float(fase))
		if _vivo() and not await _pausa_obrigatoria():
			await _respirar([0.0, 8.0, 6.0, 4.5][fase] * _rng.randf_range(0.85, 1.2))


## A mudança de fase (o rugido) e a espera enquanto o Maycow está numa
## cutscene/agarrão ou morto. true = esperou (o laço recomeça).
func _pausa_obrigatoria() -> bool:
	if _fase_pendente > 0:
		var f := _fase_pendente
		_fase_pendente = 0
		await _rugido_de_fase(f)
		return true
	if not is_instance_valid(player) or GlobalEvents.in_cutscene or int(player.get("current_health")) <= 0:
		_vel_desejada = Vector3.ZERO
		_tocar("parado", 0.3)
		await get_tree().create_timer(0.3, false).timeout
		return true
	return false


## O respiro: some e surge noutro canto do mapa, ou vaga pela praça andando
## (sem olhar pro Maycow), e provoca de longe. Chegar colado nele no meio do
## respiro tem resposta: um golpe e a pressão volta.
func _respirar(segundos: float) -> void:
	var serie := _serie
	var fim := Time.get_ticks_msec() / 1000.0 + segundos
	if _rng.randf() < 0.45 + 0.1 * (fase - 1):
		await _sumir_pra_longe()
	while Time.get_ticks_msec() / 1000.0 < fim and _vivo() and serie == _serie:
		if _fase_pendente > 0:
			return
		var destino := _ponto_de_vagar()
		_olhar_para = destino
		_tocar("andar", 0.3, 0.85)
		var t := 0.0
		while t < 4.5 and _vivo() and serie == _serie and Time.get_ticks_msec() / 1000.0 < fim:
			var falta := destino - global_position
			falta.y = 0.0
			if falta.length() < 0.6:
				break
			_vel_desejada = falta.normalized() * 2.0
			if _dist_jogador() < 2.6 and _pode("golpe"):
				_olhar_para = Vector3.INF
				_vel_desejada = Vector3.ZERO
				_espera["golpe"] = Time.get_ticks_msec() / 1000.0 + _recarga("golpe")
				await _golpe()
				return
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		_vel_desejada = Vector3.ZERO
		_olhar_para = Vector3.INF
		if not _vivo() or serie != _serie:
			return
		# parado, encarando: às vezes provoca (o machado no alto e a risada)
		if _rng.randf() < 0.4:
			_tocar("provocar", 0.25, 1.0)
			falar("riso")
			await _ate(2.2, serie)
			_tocar("parado", 0.3)
		else:
			_tocar("parado", 0.3)
			await _ate(_rng.randf_range(0.8, 1.6), serie)
	_olhar_para = Vector3.INF


## Some e surge longe do Maycow, noutro canto da praça.
func _sumir_pra_longe() -> void:
	var serie := _serie
	var destino := _ponto_longe()
	if destino == Vector3.INF:
		return
	_vel_desejada = Vector3.ZERO
	TELEPORTE.criar(get_parent(), global_position, 1.4, false)
	Poderes.som_3d(get_parent(), SOM_TELEPORTE_SOME, 0.0, 0.8)
	modelo.visible = false
	_trocar_zonas(false)
	if not await _ate(0.9, serie):
		modelo.visible = true
		_trocar_zonas(true)
		return
	global_position = destino
	TELEPORTE.criar(get_parent(), global_position, 1.4, true)
	Poderes.som_3d(self, SOM_TELEPORTE_SURGE, 0.0, 0.8)
	modelo.visible = true
	_trocar_zonas(true)
	falar("riso")


## Um ponto da praça pra andar: perto de onde ele está, sem ir em cima do
## Maycow (fica a 8–22 m dele).
func _ponto_de_vagar() -> Vector3:
	for i in 16:
		var a := _rng.randf() * TAU
		var p := global_position + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(4.0, 10.0)
		if _na_praca(p) and _dist_xz(p, player.global_position) > 8.0 and _dist_xz(p, player.global_position) < 22.0:
			return _no_chao(p)
	return global_position


## Um ponto da praça longe do Maycow (18–32 m) e de onde ele está.
func _ponto_longe() -> Vector3:
	if not is_instance_valid(player):
		return Vector3.INF
	for i in 24:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 42.0
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r + 2.0)
		var d := _dist_xz(p, player.global_position)
		if _na_praca(p) and d > 18.0 and d < 32.0 and _dist_xz(p, global_position) > 10.0:
			var c := _no_chao(p)
			if absf(c.y) < 1.5:
				return c
	return Vector3.INF


## Dentro da praça (o círculo de 105 m em volta do meio, fora do zigurate).
func _na_praca(p: Vector3) -> bool:
	return Vector2(p.x, p.z - 2.0).length() < 44.0 and p.z > -24.0


func _dist_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _fazer(acao: String) -> void:
	match acao:
		"golpe": await _golpe()
		"combo": await _combo()
		"estocada": await _estocada()
		"esmagar": await _esmagar()
		"agarrao": await _agarrao()
		"investida": await _investida()
		"salto": await _salto()
		"bolas": await _bolas()
		"pilares": await _pilares()
		"escudo": await _escudo()
		"teleporte": await _teleporte()


func _ritmo() -> float:
	return [1.0, 1.0, 1.15, 1.3][fase]


func _pode(acao: String) -> bool:
	return Time.get_ticks_msec() / 1000.0 >= float(_espera.get(acao, 0.0))


func _recarga(acao: String) -> float:
	var base := {
		"golpe": 1.2, "combo": 4.0, "esmagar": 5.0, "agarrao": 14.0, "estocada": 4.5,
		"investida": 7.0, "salto": 8.0, "bolas": 6.0, "pilares": 9.0, "escudo": 16.0,
		"teleporte": 9.0,
	}
	return float(base.get(acao, 3.0)) / (1.0 + 0.25 * (fase - 1))


func _escolher() -> String:
	var d := _dist_jogador()
	var opcoes := []   # [acao, peso]
	if _deve_escudar() and _pode("escudo"):
		return "escudo"
	if d < 2.3:
		opcoes += [["golpe", 3.0], ["combo", 2.5], ["esmagar", 1.5]]
		if _pode("agarrao") and _jogador_no_chao():
			opcoes.append(["agarrao", 2.2])
	elif d < 7.0:
		opcoes += [["estocada", 3.0], ["esmagar", 1.2], ["investida", 1.0], ["bolas", 0.8]]
	elif d < 17.0:
		opcoes += [["investida", 2.5], ["salto", 2.0], ["bolas", 2.0], ["pilares", 2.0]]
		if fase >= 2:
			opcoes.append(["teleporte", 0.8])
	else:
		opcoes += [["salto", 3.0], ["bolas", 2.0], ["pilares", 1.5]]
		if fase >= 2:
			opcoes.append(["teleporte", 1.2])
	var validas := []
	var total := 0.0
	for o in opcoes:
		if _pode(String(o[0])):
			validas.append(o)
			total += float(o[1])
	if validas.is_empty():
		return ""
	var r := _rng.randf() * total
	for o in validas:
		r -= float(o[1])
		if r <= 0.0:
			return String(o[0])
	return String(validas[-1][0])


func _deve_escudar() -> bool:
	var agora := Time.get_ticks_msec() / 1000.0
	var soma := 0
	for d in _dano_recente:
		if agora - float(d[0]) < 3.0:
			soma += int(d[1])
	return soma > int(max_health * 0.09)


func _perseguir(segundos: float) -> void:
	var serie := _serie
	var t := 0.0
	while t < segundos and _vivo() and serie == _serie:
		var d := _dist_jogador()
		if d > 2.1:
			var vel := (5.6 if d > 7.0 else 3.0) * _ritmo()
			if _clipe != ("correr" if d > 7.0 else "andar"):
				_tocar("correr" if d > 7.0 else "andar", 0.25, _ritmo() * (1.25 if d > 7.0 else 1.0))
			_vel_desejada = _para_jogador() * vel
		else:
			_vel_desejada = Vector3.ZERO
			if _clipe != "parado":
				_tocar("parado", 0.3)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_vel_desejada = Vector3.ZERO


# ================================================================== os golpes

## Espera `s` segundos (do jogo); false se ele foi interrompido (cambaleou,
## morreu) no meio.
func _ate(s: float, serie: int) -> bool:
	if s > 0.0:
		await get_tree().create_timer(s, false).timeout
	return _vivo() and serie == _serie


func _golpe() -> void:
	var serie := _serie
	var r := _ritmo() * 1.3
	_tocar("golpe", 0.12, r)
	_vel_desejada = _para_jogador() * 1.5
	falar("esforco")
	if not await _ate(0.55 / r, serie):
		return
	_vel_desejada = Vector3.ZERO
	_vento()
	if not await _ate(0.3 / r, serie):
		return
	_acertar(2.5, 60.0, 14, 3.0)
	await _ate(0.75 / r, serie)


func _combo() -> void:
	var serie := _serie
	var r := _ritmo() * 1.3
	_tocar("combo", 0.15, r)
	falar("esforco")
	# os três machados descem aos 1,0 / 2,1 / 3,25 s do clipe
	for espera in [0.7, 0.8, 0.85]:
		_vel_desejada = _para_jogador() * 2.2 * _ritmo()
		if not await _ate(float(espera) / r, serie):
			return
		_vento()
		if not await _ate(0.3 / r, serie):
			return
		_acertar(2.4, 65.0, 10, 2.0)
	_vel_desejada = Vector3.ZERO
	await _ate(0.7 / r, serie)


func _estocada() -> void:
	var serie := _serie
	var r := _ritmo() * 1.25
	_tocar("estocada", 0.12, r)
	falar("esforco")
	# avança com tudo nos primeiros 0,6 s
	_vel_desejada = _para_jogador() * 8.5
	if not await _ate(0.55 / r, serie):
		return
	_vento()
	_vel_desejada = _para_jogador() * 2.0
	if not await _ate(0.12 / r, serie):
		return
	_acertar(2.6, 60.0, 13, 3.0)
	if not await _ate(0.8 / r, serie):
		return
	_vento()
	if not await _ate(0.25 / r, serie):
		return
	_acertar(2.5, 60.0, 12, 3.5)
	_vel_desejada = Vector3.ZERO
	await _ate(0.6 / r, serie)


func _esmagar() -> void:
	var serie := _serie
	var r := _ritmo() * 1.15
	_tocar("esmagar", 0.15, r)
	_brilho_de_aviso(0.5)
	falar("rugido")
	_vel_desejada = _para_jogador() * 1.2
	if not await _ate(1.2 / r, serie):
		return
	_vel_desejada = Vector3.ZERO
	var onde := global_position - global_basis.z * 1.6
	_tremer(0.6)
	Poderes.som_3d(self, SONS + "chao_pancada.ogg", 2.0, randf_range(0.9, 1.05))
	Poderes.explosao(get_parent(), onde + Vector3.UP * 0.2, 0.8)
	Poderes.anel_de_choque(get_parent(), onde, 5.5 + 1.5 * (fase - 1), 12)
	_acertar(2.6, 55.0, 18, 4.0, 0.8)
	_rachar_chao(onde)
	await _ate(1.1 / r, serie)


func _agarrao() -> void:
	if not _jogador_no_chao() or _dist_jogador() > 2.3:
		return
	var serie := _serie
	_ocupado = true
	var tw := create_tween()
	tw.tween_property(pose, "agarrar", 1.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_vel_desejada = _para_jogador() * 4.0
	falar("esforco")
	if not await _ate(0.22, serie):
		pose.agarrar = 0.0
		_ocupado = false
		return
	_vel_desejada = Vector3.ZERO
	if _dist_jogador() > 2.2 or not _jogador_no_chao() or player.get("invulnerable") == true:
		# errou: a mão fecha no ar
		create_tween().tween_property(pose, "agarrar", 0.0, 0.4)
		await _ate(0.5, serie)
		_ocupado = false
		return
	var ag := Agarrao.new()
	add_child(ag)
	await ag.rodar(self, player, false)
	create_tween().tween_property(pose, "agarrar", 0.0, 0.4)
	_ocupado = false
	if _vivo():
		falar("riso")
		await _ate(0.6, _serie)


func _investida() -> void:
	var serie := _serie
	# o aviso: ele abaixa a cabeça e raspa o pé
	_tocar("parado", 0.2)
	create_tween().tween_property(pose, "curvar", 22.0, 0.4)
	_brilho_de_aviso(0.6)
	falar("rugido")
	if not await _ate(0.6 / _ritmo(), serie):
		pose.curvar = 0.0
		return
	var dir := _para_jogador()
	_olhar_para = global_position + dir * 100.0
	_giro_taxa = 1.5
	_tocar("correr", 0.1, 1.9)
	var t := 0.0
	var bateu := false
	var acertou := false
	while t < 1.5 and _vivo() and serie == _serie:
		_vel_desejada = dir * 14.0
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if not acertou and _dist_jogador() < 1.6:
			acertou = true
			Poderes.ferir(player, 18, global_position, 8.0, 1.6, 1.2)
			_tremer(0.5)
		if t > 0.25 and get_slide_collision_count() > 0:
			for i in get_slide_collision_count():
				var col := get_slide_collision(i)
				var quem := col.get_collider()
				if quem == player or (quem is Node and (quem as Node).is_in_group("enemies")):
					continue
				var n := col.get_normal()
				if absf(n.y) < 0.5 and n.dot(dir) < -0.6:
					bateu = true
			if bateu:
				break
	_vel_desejada = Vector3.ZERO
	_olhar_para = Vector3.INF
	_giro_taxa = 6.0
	create_tween().tween_property(pose, "curvar", 0.0, 0.3)
	if bateu:
		# deu com a cara no muro: fica tonto um tempo (a janela pra punir)
		_tremer(0.7)
		Poderes.som_3d(self, SONS + "chao_pancada.ogg", 0.0, 0.8)
		falar("dor")
		_tocar("cambalear", 0.1, 0.8)
		await _ate(1.9, serie)


## O salto: agacha, voa num arco até onde o Maycow está (com um tanto de
## previsão) e cai com uma onda de fogo. `entrada` = o do começo da luta.
func _salto(entrada: bool = false) -> void:
	var serie := _serie
	var r := _ritmo() * 1.35
	_tocar("salto", 0.15, r)
	falar("esforco")
	if not await _ate(1.05 / r, serie):
		return
	var de := global_position
	var alvo := _onde_cair(entrada)
	var dur := clampf(de.distance_to(alvo) / 16.0, 0.75, 1.4)
	var pico := clampf(de.distance_to(alvo) * 0.3, 2.5, 7.0)
	_gravidade = false
	_olhar_para = alvo
	var t := 0.0
	while t < dur and is_inside_tree() and not dead:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var k := clampf(t / dur, 0.0, 1.0)
		global_position = de.lerp(alvo, k) + Vector3.UP * pico * 4.0 * k * (1.0 - k)
		velocity = Vector3.ZERO
		# o clipe espera o chão: segura a pose do ar enquanto o arco não acaba
		if anim and anim.current_animation_position > 2.6 and k < 0.92:
			anim.seek(2.55, true)
	_gravidade = true
	_olhar_para = Vector3.INF
	if dead:
		return
	_tremer(0.9)
	Poderes.som_3d(self, SONS + "chao_pancada.ogg", 4.0, 0.8)
	Poderes.explosao(get_parent(), global_position + Vector3.UP * 0.3, 1.4)
	Poderes.anel_de_choque(get_parent(), global_position, 7.5, 14 if not entrada else 0)
	_rachar_chao(global_position)
	if not entrada and _dist_jogador() < 2.5:
		Poderes.ferir(player, 20, global_position, 5.0, 1.2, 1.2)
	await _ate(1.0 / r, _serie if entrada else serie)


func _onde_cair(entrada: bool) -> Vector3:
	if not is_instance_valid(player):
		return global_position
	var p := player.global_position
	var v := player.velocity
	v.y = 0.0
	var alvo := p + v * 0.55
	# cai na frente do Maycow, não em cima (na entrada, uns 6 m)
	var para_mim := global_position - alvo
	para_mim.y = 0.0
	para_mim = para_mim.normalized() if para_mim.length() > 0.1 else Vector3.BACK
	alvo += para_mim * (6.0 if entrada else 1.4)
	var q := PhysicsRayQueryParameters3D.create(alvo + Vector3.UP * 8.0, alvo + Vector3.DOWN * 12.0, 3, [get_rid(), player.get_rid()])
	var c := get_world_3d().direct_space_state.intersect_ray(q)
	if c:
		return c["position"]
	return Vector3(p.x, p.y - 1.0, p.z)


func _bolas() -> void:
	var serie := _serie
	var r := _ritmo()
	_tocar("conjurar", 0.15, 1.1 * r)
	falar("rugido")
	var n := 3 if fase == 1 else (4 if fase == 2 else 6)
	if not await _ate(0.6 / r, serie):
		return
	for i in n:
		var mao: Vector3 = pose.mao_esq_mundo if pose.mao_esq_mundo != Vector3.ZERO else global_position + Vector3.UP * 2.2
		Poderes.bola_de_fogo(get_parent(), mao, player, 12.0 + 2.0 * fase, 10, 0.55 + 0.1 * fase)
		Poderes.som_3d(self, SONS + "bola_de_fogo.ogg", -2.0, randf_range(0.9, 1.1))
		if not await _ate(0.22 / r, serie):
			return
	await _ate(0.5 / r, serie)


func _pilares() -> void:
	var serie := _serie
	var r := _ritmo()
	_tocar("esmagar", 0.15, 1.0 * r)
	falar("rugido")
	if not await _ate(1.2 / r, serie):
		return
	_tremer(0.4)
	Poderes.som_3d(self, SONS + "chao_pancada.ogg", 0.0, 1.1)
	var de := global_position
	var para := _para_jogador()
	var d := maxf(_dist_jogador() + 6.0, 10.0)
	var passos := int(d / 2.2)
	for i in passos:
		var p := de + para * (2.4 + i * 2.2)
		Poderes.pilar_de_fogo(get_parent(), _no_chao(p), 0.55 + 0.09 * i, 12, 1.4)
	# fase 3: mais um anel em volta do Maycow
	if fase >= 3 and is_instance_valid(player):
		for k in 7:
			var a := TAU * k / 7.0
			var p := player.global_position + Vector3(cos(a), 0.0, sin(a)) * 3.2
			Poderes.pilar_de_fogo(get_parent(), _no_chao(p), 1.2, 12, 1.3)
	await _ate(1.0 / r, serie)


func _escudo() -> void:
	var serie := _serie
	_ocupado = true
	_vel_desejada = Vector3.ZERO
	_tocar("provocar", 0.2, 1.1)
	falar("rugido")
	_bolha_escudo = Poderes.escudo(self, 1.9, 1.3)
	_escudado = true
	Poderes.som_3d(self, SONS + "escudo.ogg", 0.0, 1.0)
	_dano_recente.clear()
	var dur := 3.6 + 0.6 * fase
	var t := 0.0
	while t < dur and _vivo():
		await get_tree().create_timer(0.1, false).timeout
		t += 0.1
		# curando um tico, de sangue
		current_health = mini(current_health + int(max_health * 0.0015), max_health)
		_mostra_barra()
		if t > 1.6 and _clipe == "provocar":
			_tocar("parado", 0.3)
	_escudado = false
	Poderes.apagar_escudo(_bolha_escudo)
	_bolha_escudo = null
	if _vivo():
		_tremer(0.5)
		Poderes.anel_de_choque(get_parent(), global_position, 9.0, 9, 0.5, Color(1.0, 0.1, 0.1))
		Poderes.som_3d(self, SONS + "chao_pancada.ogg", 0.0, 1.3)
	_ocupado = false
	await _ate(0.3, serie)


func _teleporte() -> void:
	var serie := _serie
	_vel_desejada = Vector3.ZERO
	TELEPORTE.criar(get_parent(), global_position, 1.4, false)
	Poderes.som_3d(get_parent(), SOM_TELEPORTE_SOME, 0.0, 0.8)
	modelo.visible = false
	_trocar_zonas(false)
	if not await _ate(0.75, serie):
		modelo.visible = true
		_trocar_zonas(true)
		return
	if not is_instance_valid(player):
		modelo.visible = true
		_trocar_zonas(true)
		return
	# surge ATRÁS dele
	var atras := player.global_basis.z
	atras.y = 0.0
	atras = atras.normalized() if atras.length() > 0.1 else Vector3.BACK
	var p := _no_chao(player.global_position + atras * 2.6)
	global_position = p
	var d := player.global_position - global_position
	rotation.y = atan2(-d.x, -d.z)
	TELEPORTE.criar(get_parent(), global_position, 1.4, true)
	Poderes.som_3d(self, SOM_TELEPORTE_SURGE, 0.0, 0.8)
	modelo.visible = true
	_trocar_zonas(true)
	falar("riso")
	await _golpe()


## A fase muda: ele para, ruge com o machado no alto, a onda sai dele e a
## arena responde (`batalha_do_pastor.gd` ouve `mudou_de_fase`).
func _rugido_de_fase(f: int) -> void:
	_ocupado = true
	_vel_desejada = Vector3.ZERO
	_tocar("provocar", 0.15, 1.0)
	falar("rugido")
	await get_tree().create_timer(1.2, false).timeout
	if dead:
		return
	_tremer(0.8)
	Poderes.anel_de_choque(get_parent(), global_position, 12.0, 8, 0.7, Color(1.0, 0.3, 0.05))
	if f >= 2 and _fogo_no_corpo == null:
		_acender_corpo()
	mudou_de_fase.emit(f)
	await get_tree().create_timer(1.0, false).timeout
	_ocupado = false


func _acender_corpo() -> void:
	var malha := modelo.find_child("char1", true, false) as Node3D
	if malha == null:
		return
	var f = FOGO_CORPO.instantiate()
	f.name = "fogo_do_pastor"
	f.flame_scale = 1.3
	f.fade_in = 1.4
	f.light_energy = 2.2
	malha.add_child(f)
	f.ignite(malha)
	_fogo_no_corpo = f


# ================================================================== acertar

func _acertar(alcance: float, angulo: float, dano: int, empurrao: float, altura: float = 0.0) -> bool:
	if not is_instance_valid(player):
		return false
	var rel := player.global_position - global_position
	var alto := rel.y
	rel.y = 0.0
	if rel.length() > alcance or alto > 2.8 or alto < -1.5:
		return false
	var frente := -global_basis.z
	if rel.length() > 0.9 and rad_to_deg(frente.angle_to(rel.normalized())) > angulo:
		return false
	var ok := Poderes.ferir(player, int(dano * (1.0 + 0.15 * (fase - 1))), global_position, empurrao, altura, 1.0)
	if ok:
		Poderes.som_3d(self, SONS + "machado_carne.ogg", 0.0, randf_range(0.9, 1.1))
	return ok


func _vento() -> void:
	Poderes.som_3d(self, SONS + "machado_vento.ogg", 0.0, randf_range(0.85, 1.15))


func _brilho_de_aviso(segundos: float) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.15, 0.05)
	luz.light_energy = 0.0
	luz.omni_range = 5.0
	add_child(luz)
	luz.position = Vector3(0.0, 2.0, -0.4)
	var tw := luz.create_tween()
	tw.tween_property(luz, "light_energy", 6.0, segundos * 0.6)
	tw.tween_property(luz, "light_energy", 0.0, segundos * 0.6)
	tw.tween_callback(luz.queue_free)


func _rachar_chao(onde: Vector3) -> void:
	for i in 6:
		var a := _rng.randf() * TAU
		var p := onde + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(0.5, 2.5)
		var c = Sangue.chao(get_world_3d(), p + Vector3.UP * 1.0, 3.0, [get_rid()])
		if c:
			Sangue.mancha(get_tree(), c["position"], c["normal"], _rng.randf_range(0.4, 1.0), "respingo", 35.0)


func _tremer(forca: float) -> void:
	if not is_instance_valid(player):
		return
	var d := _dist_jogador()
	var k := clampf(1.0 - d / 30.0, 0.15, 1.0) * forca
	GlobalUtils.shake_camera(0.3 + 0.3 * k, 0.15 + 0.5 * k)
	GlobalUtils.vibrate_controller(null, 0.5 * k, 0.8 * k, 0.3)


# ================================================================== o dano

func take_damage(amount) -> void:
	if dead:
		return
	_dano(_zona_pelo_golpe(), int(amount), false)


func dano_no_membro(zona: String, quanto: int) -> void:
	if dead:
		return
	_dano(zona, quanto, true)


func _dano(zona: String, quanto: int, por_caixa: bool) -> void:
	if not _ativo or cutscene_mode or invulnerable:
		return
	var onde := _centro_da_zona(zona)
	if _escudado:
		Poderes.escudo_acertado(_bolha_escudo, onde)
		quanto = int(quanto * 0.08)
		if quanto <= 0:
			return
	var agora := Time.get_ticks_msec() / 1000.0
	_dano_recente.append([agora, quanto])
	if _dano_recente.size() > 40:
		_dano_recente.pop_front()
	current_health = clampi(current_health - quanto, 0, max_health)
	if is_instance_valid(player) and player.has_method("add_cogblade_power"):
		player.add_cogblade_power(float(quanto), onde)
	_mostra_barra()
	if por_caixa and not _escudado:
		_sangue_do_tiro(onde)
	if not _escudado:
		var agora_us := Time.get_ticks_usec()
		if agora_us - _ultimo_tiro_us > 60000:
			_ultimo_tiro_us = agora_us
			_reagir_ao_tiro(zona)
		_ferida(zona, quanto, onde)
	if current_health <= 0:
		die()
		return
	if agora - _ultimo_grito > 0.9 and not _escudado:
		_ultimo_grito = agora
		falar("dor")
	# as fases
	var frac := float(current_health) / float(max_health)
	if fase == 1 and frac <= FASE_2:
		fase = 2
		_fase_pendente = 2
	elif fase == 2 and frac <= FASE_3:
		fase = 3
		_fase_pendente = 3
	# levou demais de uma vez: cambaleia (menos no salto e na investida)
	if not _escudado and not _ocupado and _clipe != "salto" and quanto >= 1:
		var janela := 0
		for d in _dano_recente:
			if agora - float(d[0]) < 1.2:
				janela += int(d[1])
		if janela >= int(max_health * 0.07):
			_dano_recente.clear()
			_cambalear()


func _reagir_ao_tiro(zona: String) -> void:
	var de := player.global_position if is_instance_valid(player) else global_position - global_basis.z
	var dir := global_position - de
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else global_basis.z
	_recuo_dir = dir
	_recuo_ate = Time.get_ticks_msec() / 1000.0 + 0.12
	var z: Dictionary = _zonas.get(zona, {})
	var osso := String(z.get("osso", "Spine01"))
	var graus := 16.0 if osso == "Head" else (9.0 if osso in ["Spine01", "Hips"] else 22.0)
	pose.impacto(osso, Vector3.UP.cross(dir), graus)
	if osso != "Spine01":
		pose.impacto("Spine01", Vector3.UP.cross(dir), 5.0)


func _cambalear() -> void:
	_serie += 1
	_vel_desejada = Vector3.ZERO
	falar("dor")
	_tocar("cambalear", 0.1, 1.0)
	Sangue.estouro(get_tree().current_scene, pose.peito_mundo if pose.peito_mundo != Vector3.ZERO else global_position + Vector3.UP * 1.6,
		global_basis.z + Vector3.UP * 0.3, 1.3)
	var minha := _serie
	await get_tree().create_timer(1.1, false).timeout
	if minha == _serie and _vivo() and _clipe == "cambalear":
		_tocar("parado", 0.3)
	# o cérebro estava esperando a ação interrompida: ele volta sozinho no
	# próximo laço (a ação vê `_serie` mudada e sai)


## As feridas: cada região que apanha muito ganha uma que pinga (até 14), e a
## pancada grande espirra.
func _ferida(zona: String, quanto: int, onde: Vector3) -> void:
	var z: Dictionary = _zonas.get(zona, {})
	if z.is_empty():
		return
	z["dano"] = int(z["dano"]) + quanto
	if quanto >= int(max_health * 0.04):
		Sangue.estouro(get_tree().current_scene, onde, (onde - global_position).normalized() + Vector3.UP * 0.2, 1.1)
		Poderes.som_3d(self, SOM_CARNE, -2.0, randf_range(0.7, 0.9))
	var limite := int(max_health * 0.05)
	while int(z["dano"]) >= limite and _feridas.size() < 14:
		z["dano"] = int(z["dano"]) - limite
		var pivo := Node3D.new()
		(z["pivo"] as Node3D).add_child(pivo)
		pivo.position = Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf_range(0.0, float(z["comp"])), _rng.randf_range(-0.1, 0.1))
		var pg := Sangue.pingos(clampf(0.4 + 0.08 * _feridas.size(), 0.4, 1.0))
		pivo.add_child(pg)
		pg.emitting = true
		_feridas.append(pivo)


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
	var melhor := "tronco"
	var menor := 0.7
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
	return global_position + Vector3.UP * 1.6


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


func die() -> void:
	if dead:
		return
	dead = true
	_ativo = false
	_serie += 1
	_vel_desejada = Vector3.ZERO
	velocity = Vector3.ZERO
	_escudado = false
	Poderes.apagar_escudo(_bolha_escudo)
	falar("morte")
	pose.agarrar = 0.0
	pose.lancar = 0.0
	pose.curvar = 0.0
	_tocar("morrer", 0.15, 1.0)
	_trocar_zonas(false)
	if _fogo_no_corpo and _fogo_no_corpo.has_method("extinguish"):
		_fogo_no_corpo.extinguish(4.0)
	for i in 3:
		Sangue.estouro(get_tree().current_scene, global_position + Vector3.UP * (1.0 + 0.4 * i),
			Vector3(_rng.randf_range(-1, 1), 0.6, _rng.randf_range(-1, 1)), 1.4)
	get_tree().create_timer(3.4, false).timeout.connect(func() -> void:
		if is_inside_tree():
			Sangue.poca(get_tree(), get_world_3d(), global_position - global_basis.z * 1.4, 3.2, 8.0, 120.0))
	collision_layer = 0
	died.emit()


func remover_em_silencio() -> void:
	dead = true
	_ativo = false
	_serie += 1
	queue_free()


# ================================================================== as regiões

func _montar_zonas() -> void:
	var escala := esqueleto.global_basis.get_scale().x
	for zona in ZONAS:
		var d: Array = ZONAS[zona]
		var i := esqueleto.find_bone(String(d[0]))
		if i < 0:
			continue
		var base := esqueleto.get_bone_global_rest(i)
		var fim_sk: Vector3
		if d[1] is Vector3:
			fim_sk = base.origin + (d[1] as Vector3)
		else:
			fim_sk = esqueleto.get_bone_global_rest(esqueleto.find_bone(String(d[1]))).origin
		# em metros, no espaço do osso
		var local := (base.affine_inverse() * fim_sk) * escala
		var att := BoneAttachment3D.new()
		att.name = "zona_" + zona
		att.bone_name = String(d[0])
		esqueleto.add_child(att)
		# a escala do esqueleto (0,016) vive no attachment: o pivô a desfaz
		var pivo := Node3D.new()
		pivo.name = "pivo"
		pivo.scale = Vector3.ONE / maxf(escala, 1e-5)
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
			"comp": local.length()}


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
			a.collision_layer = 8 if ligadas else 0
	collision_layer = 4 if ligadas else 0


# ================================================================== voz

## "rugido", "esforco", "dor", "riso", "morte". Cada tipo tem algumas
## variações (`assets/sounds/pastor/`, `tools/audio/gerar_sons_pastor.py`).
func falar(tipo: String) -> void:
	var quantos := {"rugido": 3, "esforco": 4, "dor": 4, "riso": 2, "morte": 1}
	var n := int(quantos.get(tipo, 1))
	var caminho := SONS + "pastor_%s_%d.ogg" % [tipo, _rng.randi_range(1, n)]
	if tipo == "morte":
		caminho = SONS + "pastor_morte.ogg"
	var vol := {"rugido": 3.0, "esforco": 0.0, "dor": -1.0, "riso": 0.0, "morte": 4.0}
	Poderes.som_3d(self, caminho, float(vol.get(tipo, 0.0)), _rng.randf_range(0.95, 1.05))


# ================================================================== apoio

func _dist_jogador() -> float:
	if not is_instance_valid(player):
		return 999.0
	var d := player.global_position - global_position
	d.y = 0.0
	return d.length()


func _para_jogador() -> Vector3:
	if not is_instance_valid(player):
		return -global_basis.z
	var d := player.global_position - global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else -global_basis.z


func _jogador_no_chao() -> bool:
	return is_instance_valid(player) and player.is_on_floor() \
		and absf(player.global_position.y - global_position.y) < 2.2


func _no_chao(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 10.0, 3, [get_rid()])
	var c := get_world_3d().direct_space_state.intersect_ray(q)
	return c["position"] if c else p
