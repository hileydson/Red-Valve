extends CharacterBody3D

## LEO WEAKY — um dos Anti-Lopes, o chefe da arena 2 (Capítulo 4). Deste lado
## era o miúdo que todo mundo chamava de fraco; a travessia o esticou e
## curvou: braço que passa do joelho, espinha de espinhos, uma fome que não
## acaba. O modelo é o scan `leo_weak.glb`, riggado e animado em
## `tools/blender/leo_weak/` (o .glb do jogo é o `leo_weak_rig.glb`).
##
## ==========================================================================
## A LUTA (o contrário do Pastor: ele NÃO PARA NO CHÃO)
##
##   perto     garrada (direita / esquerda), combo de duas, e o pulo pra trás
##             (sai de perto quando o Maycow encosta)
##   médio     bote (pula em cima com as duas garras), corrida + garrada
##   longe     bolas de fogo, chuva de brasas (colunas caindo em volta do
##             Maycow), bote longo (cai com uma onda), pulo pro poleiro
##   respiro   pula de POLEIRO em poleiro — as torres de laje, os muros, o
##             adro: tudo o que dá pra subir (`_achar_poleiros`) — agachado,
##             encarando, jogando fogo lá de cima e rindo
##   a BOCA    de tempos em tempos (e em toda troca de fase) ele pula pro meio
##             do adro, em cima da grelha, ergue as mãos e puxa a labareda
##             da Boca pra cima: quem está perto queima. Depois disso ele fica
##             EM CHAMAS um tempo — o corpo pegando fogo, mais rápido, mais
##             golpes, cada pouso e cada garrada soltando fogo.
##
##   fase 1 (100–66%) / fase 2 (66–33%, chuva de brasas) / fase 3 (< 33%)
##
## ==========================================================================
## O DANO (o mesmo jeito do Pastor e dos lekrosos)
##
## Caixas por região (camada 4, `folded_neighbor_limb.gd`), tranco na parte
## atingida (`leo_pose.impacto`), feridas que pingam, rastro de sangue
## quando ferido, e cambaleia quem leva muito de uma vez.
##
## O CONTRATO de todo inimigo: grupo "enemies", `dead`, `died`,
## `cutscene_mode`, `take_damage()`, `remover_em_silencio()`, barra de chefe.
## A finalização do parasita não pega nele ("/leo_weak/" nos chefes do
## `player_finalizacao.gd`).

signal died
## A luta começou de verdade (ele já saiu do meio do adro).
signal pronto
## Passou pra fase 2 ou 3: a arena responde.
signal mudou_de_fase(fase: int)

const Pose := preload("res://scripts/enemies/leo_weak/leo_pose.gd")
const Dados := preload("res://scripts/enemies/leo_weak/leo_weak_dados.gd")
const Poderes := preload("res://scripts/enemies/pastor/pastor_poderes.gd")
const CaixaMembro := preload("res://scripts/enemies/folded_neighbor_limb.gd")
const Sangue := preload("res://scripts/enemies/lekrosos/lekroso_sangue.gd")
const SANGUE_TIRO := preload("res://scenes/effects/sangue_tiro.tscn")
const FOGO_CORPO := preload("res://scenes/effects/parasite_fire.tscn")

const MODELO := "res://assets/3d_model/enemies/leo_weak/leo_weak_rig.glb"
## O scan tem 1,9 m de pé; curvado como ele anda, ~1,7. Na escala, passa o
## Maycow por uma cabeça sem virar gigante.
const ESCALA := 1.2
const SONS := "res://assets/sounds/leo_weak/"
const SOM_BOLA := "res://assets/sounds/pastor/bola_de_fogo.ogg"
const SOM_CARNE := "res://assets/sounds/player/blood_out.mp3"

## Os clipes (os nomes do .glb já são os nossos; ver animar_leo.py).
const CLIPES := ["parado", "andar", "correr", "agachar", "no_ar", "pousar", "garra_d", "garra_e",
	"bote", "arremesso", "invocar", "invocando", "liberar", "rugido", "empoleirado", "dano",
	"cambalear", "morrer"]
const LACOS := ["parado", "andar", "correr", "invocando", "empoleirado"]
const COM_RAIZ := ["morrer"]

## Vida: 60 tiros de pistola (a Dona Nice é 30, a Drizzi 40, o Pastor 90).
const TIROS_PARA_MORRER := 60
## O Leo estava difícil demais (2026-12-04): todo golpe dele tira esta fração
## do que tirava, e cada ataque demora mais pra voltar.
## (2026-12-05: "frenético demais" de novo — era 0,4 e 1,7.)
const DANO_MULT := 0.28
const RECARGA_MULT := 2.4
const FASE_2 := 0.66
const FASE_3 := 0.33
## Em chamas depois da labareda (s), mais um tanto por fase.
const CHAMAS := 13.0

## Regiões: [osso, ponta (osso ou deslocamento no espaço do esqueleto), raio, multiplicador]
const ZONAS := {
	"cabeca": ["head", Vector3(0.0, 0.2, 0.22), 0.13, 1.8],
	"tronco": ["chest", "neck", 0.19, 1.0],
	"cintura": ["hips", "chest", 0.18, 0.9],
	"braco_l": ["upper_arm.L", "forearm.L", 0.07, 0.7],
	"braco_r": ["upper_arm.R", "forearm.R", 0.07, 0.7],
	"antebraco_l": ["forearm.L", "hand.L", 0.06, 0.7],
	"antebraco_r": ["forearm.R", "hand.R", 0.06, 0.7],
	"coxa_l": ["thigh.L", "shin.L", 0.09, 0.75],
	"coxa_r": ["thigh.R", "shin.R", 0.09, 0.75],
	"canela_l": ["shin.L", "foot.L", 0.07, 0.7],
	"canela_r": ["shin.R", "foot.R", 0.07, 0.7],
}

@export var enemy_name: String = "LEO_NOME"
var max_health: int = 600
var current_health: int = 600
var dead := false
var cutscene_mode := true
var invulnerable := false

var player: CharacterBody3D
## A arena 2 (quem tem a Boca: `boca_avisar` / `boca_cuspir`).
var arena: Node3D
## O meio do adro (o chão da grelha, em cima da Boca).
var centro_da_boca := Vector3(0.0, 1.6, 0.0)
var modelo: Node3D
var esqueleto: Skeleton3D
var anim: AnimationPlayer
var pose
var fase := 1

var _malha: MeshInstance3D
var _ativo := false
var _serie := 0
var _ocupado := false
var _voando := false
var _vel_desejada := Vector3.ZERO
var _olhar_para := Vector3.INF
var _giro_taxa := 9.0
var _gravidade := true
var _espera := {}
var _zonas := {}
var _feridas: Array = []
var _dano_recente: Array = []
var _ultimo_tiro_us := 0
var _ultimo_grito := 0.0
var _rastro_dist := 0.0
var _ultima_pos := Vector3.ZERO
var _recuo_ate := 0.0
var _recuo_dir := Vector3.ZERO
var _fase_pendente := 0
var _clipe := ""
var _poleiros: Array = []
var _poleiro_atual := Vector3.INF
var _proxima_labareda := 0.0
var _ultima_labareda := -100.0
var _em_chamas_ate := 0.0
var _fogo_no_corpo: Node3D
var _luz_chamas: OmniLight3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 3
	floor_snap_length = 0.5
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
	cap.radius = 0.42
	cap.height = 2.0
	forma.shape = cap
	forma.position.y = 1.0
	add_child(forma)

	modelo = (load(MODELO) as PackedScene).instantiate() as Node3D
	modelo.name = "modelo"
	# o .glb olha pro +Z: meia volta (o corpo olha pro -Z)
	modelo.rotation.y = PI
	modelo.scale = Vector3.ONE * ESCALA
	add_child(modelo)
	esqueleto = modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	anim = modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var malhas := modelo.find_children("*", "MeshInstance3D", true, false)
	if not malhas.is_empty():
		_malha = malhas[0] as MeshInstance3D
	_montar_clipes()
	pose = Pose.new()
	pose.name = "pose"
	esqueleto.add_child(pose)
	_montar_zonas()
	_tocar("parado", 0.0)
	_ultima_pos = global_position


# ================================================================== os clipes

func _montar_clipes() -> void:
	if anim == null:
		return
	var lib := AnimationLibrary.new()
	for nome in CLIPES:
		if not anim.has_animation(nome):
			continue
		var a := (anim.get_animation(nome) as Animation).duplicate(true) as Animation
		a.loop_mode = Animation.LOOP_LINEAR if nome in LACOS else Animation.LOOP_NONE
		if nome == "no_ar":
			a.loop_mode = Animation.LOOP_PINGPONG
		# (2026-12-09) o agachado da intro não fechava o laço: os trancos de
		# cabeça e mão do gerador seguem o relógio, não o ciclo de 2,8 s, e o
		# fim pulava pro começo
		if nome == "empoleirado":
			_fechar_laco(a, 0.7)
		if not nome in COM_RAIZ:
			_tirar_raiz(a)
		lib.add_animation(nome, a)
	anim.add_animation_library(&"l", lib)


## O quadril fica no lugar no plano do chão (quem anda é o corpo).
func _tirar_raiz(a: Animation) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		if not String(a.track_get_path(t)).ends_with(":hips"):
			continue
		if a.track_get_key_count(t) == 0:
			continue
		var v0: Vector3 = a.track_get_key_value(t, 0)
		for k in a.track_get_key_count(t):
			var v: Vector3 = a.track_get_key_value(t, k)
			a.track_set_key_value(t, k, Vector3(v0.x, v.y, v0.z))


func _tocar(nome: String, mistura: float = 0.15, vel: float = 1.0) -> void:
	if anim == null:
		return
	var n := "l/" + nome
	if not anim.has_animation(n):
		return
	_clipe = nome
	anim.speed_scale = 1.0
	anim.play(n, mistura, vel)


## O clipe de andar/correr na velocidade do corpo (o pé não patina): a
## primeira vez toca, depois só acerta o `speed_scale`.
func _andar_no_passo(clipe: String, vel_m_s: float) -> void:
	var passada := float(Dados.PASSADA.get(clipe, 1.0)) * ESCALA
	var v := clampf(vel_m_s / maxf(passada, 0.1), 0.6, 2.4)
	if _clipe != clipe:
		_tocar(clipe, 0.2, 1.0)
	if anim:
		anim.speed_scale = v


## Mistura o fim do clipe de volta na pose do começo (os últimos `janela`
## segundos), pra o laço emendar sem pulo.
static func _fechar_laco(a: Animation, janela: float) -> void:
	var fim := a.length
	for tr in a.get_track_count():
		var tipo := a.track_get_type(tr)
		if tipo != Animation.TYPE_ROTATION_3D and tipo != Animation.TYPE_POSITION_3D \
				and tipo != Animation.TYPE_SCALE_3D:
			continue
		var n := a.track_get_key_count(tr)
		if n < 2:
			continue
		var inicio = a.track_get_key_value(tr, 0)
		for k in n:
			var t := a.track_get_key_time(tr, k)
			if t < fim - janela:
				continue
			var w := smoothstep(0.0, 1.0, (t - (fim - janela)) / janela)
			var v = a.track_get_key_value(tr, k)
			if tipo == Animation.TYPE_ROTATION_3D:
				a.track_set_key_value(tr, k, (v as Quaternion).slerp(inicio as Quaternion, w))
			else:
				a.track_set_key_value(tr, k, (v as Vector3).lerp(inicio as Vector3, w))
		# um quadro exatamente no fim, igual ao começo
		if absf(a.track_get_key_time(tr, n - 1) - fim) > 0.001:
			a.track_insert_key(tr, fim, inicio)


# ================================================================== a cutscene

## Agachado no alto (a intro): sem gravidade, olhando pro `olhar`.
func empoleirar(onde: Vector3, olhar: Vector3) -> void:
	cutscene_mode = true
	_ativo = false
	_gravidade = false
	global_position = onde
	_virar_pra(olhar)
	pose.olhar = olhar
	pose.olhar_peso = 0.0
	_tocar("empoleirado", 0.0)


## O salto da intro: agacha, voa num arco até `ate` e cai (sem dano).
## `lento` alonga o voo (a câmera lenta da cutscene já é do Engine).
func saltar_ate(ate: Vector3, duracao: float = 1.2, pico: float = 4.0) -> void:
	_tocar("agachar", 0.1)
	falar("guincho")
	await get_tree().create_timer(0.3, false).timeout
	await _voo(global_position, ate, duracao, pico, "no_ar", Vector3.INF)
	_pouso(1.4, false)
	_gravidade = true


## A labareda da intro (sem dano): ruge, ergue as mãos, a Boca sobe nele e
## baixa. Uns 4,2 s.
func labareda_da_intro() -> void:
	_tocar("rugido", 0.15)
	falar("guincho")
	await get_tree().create_timer(1.5, false).timeout
	_tocar("invocar", 0.15)
	if arena and arena.has_method("boca_avisar"):
		arena.boca_avisar(true)
	_maos_em_fogo(2.4)
	var subida := _coluna_de_fogo(centro_da_boca, 1.8, 1.2)
	await get_tree().create_timer(1.0, false).timeout
	_tocar("invocando", 0.2)
	await get_tree().create_timer(0.7, false).timeout
	_tocar("liberar", 0.08)
	falar("guincho")
	if arena and arena.has_method("boca_cuspir"):
		arena.boca_cuspir(2.0)
	Poderes.som_3d(self, SONS + "labareda.ogg", 5.0, 1.0)
	_coluna_de_fogo(centro_da_boca, 7.0, 1.4)
	Poderes.explosao(get_parent(), centro_da_boca + Vector3.UP * 0.5, 1.4)
	if is_instance_valid(subida):
		subida.queue_free()
	await get_tree().create_timer(1.0, false).timeout


## A luta começa: ele salta do meio do adro pra um poleiro e vem.
func comecar_luta(alvo: CharacterBody3D) -> void:
	player = alvo
	cutscene_mode = false
	_gravidade = true
	_mostra_barra()
	_ativo = true
	_achar_poleiros()
	pose.olhar_peso = 1.0
	_proxima_labareda = _agora() + _rng.randf_range(24.0, 30.0)
	await _ir_pro_poleiro(true)
	pronto.emit()
	_cerebro()


# ================================================================== a física

func _agora() -> float:
	return Time.get_ticks_msec() / 1000.0


func _physics_process(delta: float) -> void:
	if dead:
		if not is_on_floor() and not _voando:
			velocity.y -= 18.0 * delta
			velocity.x = 0.0
			velocity.z = 0.0
			move_and_slide()
		return
	if is_instance_valid(player):
		pose.olhar = player.global_position + Vector3.UP * 0.6
	if _voando:
		return
	var agora := _agora()
	var alvo := _vel_desejada
	if agora < _recuo_ate:
		alvo = _recuo_dir * 1.4
	var ac := 16.0 if alvo.length() > velocity.length() else 20.0
	var h := Vector3(velocity.x, 0.0, velocity.z).lerp(Vector3(alvo.x, 0.0, alvo.z), clampf(delta * ac, 0.0, 1.0))
	velocity.x = h.x
	velocity.z = h.z
	if _gravidade:
		velocity.y = velocity.y - 24.0 * delta if not is_on_floor() else -0.5
	else:
		velocity.y = 0.0
	move_and_slide()
	var olha := _olhar_para
	if olha == Vector3.INF and is_instance_valid(player) and _ativo:
		olha = player.global_position
	if olha != Vector3.INF:
		var d := olha - global_position
		d.y = 0.0
		if d.length() > 0.05:
			rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), clampf(delta * _giro_taxa, 0.0, 1.0))
	_rastro()
	if _em_chamas_ate > 0.0 and agora > _em_chamas_ate:
		_apagar_chamas()
	if _ativo and global_position.y < -40.0:
		# caiu pra fora da praça: volta pro adro
		global_position = centro_da_boca + Vector3(0.0, 0.5, 6.0)
		velocity = Vector3.ZERO


func _virar_pra(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() > 0.05:
		rotation.y = atan2(-d.x, -d.z)


## Ferido, ele deixa rastro (e nunca no ar).
func _rastro() -> void:
	var ferido := 1.0 - float(current_health) / float(max_health)
	if ferido < 0.12 or not is_on_floor():
		_ultima_pos = global_position
		return
	_rastro_dist += global_position.distance_to(_ultima_pos)
	_ultima_pos = global_position
	if _rastro_dist >= lerpf(1.6, 0.5, ferido):
		_rastro_dist = 0.0
		var p := global_position + Vector3(_rng.randf_range(-0.3, 0.3), 0.6, _rng.randf_range(-0.3, 0.3))
		var c = Sangue.chao(get_world_3d(), p, 2.0, [get_rid()])
		if c:
			Sangue.mancha(get_tree(), c["position"], c["normal"], lerpf(0.3, 0.8, ferido), "rastro", 45.0)


# ================================================================== os poleiros

## Tudo o que dá pra subir na arena 2: as torres de laje do parkour, os muros
## escaláveis, a passarela da torre caída e o adro. Medido por raio de cima
## numa grade de 1,5 m: topo a mais de 1,1 m do piso em volta, firme (os
## quatro vizinhos a 0,6 m na mesma altura), céu aberto em cima e longe da
## grelha da Boca (o meio é dele só na labareda). Dois poleiros a menos de
## 3,5 m viram um.
func _achar_poleiros() -> void:
	_poleiros.clear()
	var espaco := get_world_3d().direct_space_state
	var excluir := [get_rid()]
	if is_instance_valid(player):
		excluir.append(player.get_rid())
	var passo := 1.5
	var n := int(38.0 / passo)
	for ix in range(-n, n + 1):
		for iz in range(-n, n + 1):
			var p := Vector3(ix * passo, 0.0, iz * passo)
			var r := Vector2(p.x, p.z).length()
			if r > 37.0 or r < 6.5:
				continue
			var topo := _raio_de_cima(espaco, p, excluir)
			if topo == Vector3.INF or topo.y < 1.1 or topo.y > 7.5:
				continue
			var firme := true
			for o in [Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, -0.6)]:
				var v := _raio_de_cima(espaco, p + o, excluir)
				if v == Vector3.INF or absf(v.y - topo.y) > 0.18:
					firme = false
					break
			if not firme:
				continue
			var ok := true
			for q in _poleiros:
				if Vector2(q.x - topo.x, q.z - topo.z).length() < 3.5:
					ok = false
					break
			if ok:
				_poleiros.append(topo)


func _raio_de_cima(espaco: PhysicsDirectSpaceState3D, p: Vector3, excluir: Array) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 14.0, p + Vector3.DOWN * 3.0, 3, excluir)
	var c := espaco.intersect_ray(q)
	if not c:
		return Vector3.INF
	# precisa de céu aberto: o raio desceu sem bater em nada até o topo
	if (c["normal"] as Vector3).y < 0.85:
		return Vector3.INF
	return c["position"]


## Um poleiro a `min`–`max` m do Maycow (e não o de agora). Os altos e os
## que o Maycow está olhando de frente ganham peso.
func _escolher_poleiro(dmin: float, dmax: float) -> Vector3:
	if not is_instance_valid(player):
		return Vector3.INF
	var bons: Array = []
	var total := 0.0
	for p in _poleiros:
		var d := _dist_xz(p, player.global_position)
		if d < dmin or d > dmax:
			continue
		if _poleiro_atual != Vector3.INF and _dist_xz(p, _poleiro_atual) < 3.0:
			continue
		if _dist_xz(p, global_position) > 26.0:
			continue
		var peso := 1.0 + clampf((p.y - player.global_position.y) * 0.35, 0.0, 1.5)
		bons.append([p, peso])
		total += peso
	if bons.is_empty():
		return Vector3.INF
	var r := _rng.randf() * total
	for b in bons:
		r -= float(b[1])
		if r <= 0.0:
			return b[0]
	return bons[-1][0]


# ================================================================== o cérebro

func _vivo() -> bool:
	return is_inside_tree() and not dead and _ativo


## Em ONDAS, como o Pastor: uma pressão (golpes e poderes seguidos) e um
## RESPIRO, que pra ele é pular de poleiro em poleiro encarando o Maycow.
## Em chamas a pressão é maior e o respiro, metade.
func _cerebro() -> void:
	while _vivo():
		# (2026-12-04: "muito difícil, atacando o tempo todo") ondas curtas e
		# respiro longo: o golpe vem de vez em quando
		var golpes := _rng.randi_range(1, 2) + (1 if fase >= 3 and _rng.randf() < 0.5 else 0)
		while golpes > 0 and _vivo():
			if await _pausa_obrigatoria():
				continue
			if _labareda_pronta():
				await _labareda()
				golpes -= 1
				continue
			var acao := _escolher()
			if acao == "":
				await _aproximar(_rng.randf_range(0.4, 0.8))
				continue
			_espera[acao] = _agora() + _recarga(acao)
			await _fazer(acao)
			golpes -= 1
			if _vivo():
				await _rodear(_rng.randf_range(0.25, 0.6) / _ritmo())
		if _vivo() and not await _pausa_obrigatoria():
			var resp: float = [0.0, 13.0, 11.5, 10.0][fase] * _rng.randf_range(0.85, 1.2)
			if _em_chamas():
				resp *= 0.75
			await _respirar(resp)


func _pausa_obrigatoria() -> bool:
	if _fase_pendente > 0:
		var f := _fase_pendente
		_fase_pendente = 0
		await _rugido_de_fase(f)
		return true
	if not is_instance_valid(player) or GlobalEvents.in_cutscene or int(player.get("current_health")) <= 0:
		_vel_desejada = Vector3.ZERO
		if _clipe != "parado":
			_tocar("parado", 0.3)
		await get_tree().create_timer(0.3, false).timeout
		return true
	return false


func _labareda_pronta() -> bool:
	return _agora() >= _proxima_labareda


func _fazer(acao: String) -> void:
	match acao:
		"garra": await _garra(_rng.randf() < 0.5)
		"combo": await _combo()
		"recuo": await _recuo()
		"bote": await _bote(false)
		"bote_longo": await _bote(true)
		"corrida": await _corrida()
		"bolas": await _bolas()
		"chuva": await _chuva()
		"poleiro": await _ir_pro_poleiro()
		"pular_perto": await _pular_perto()


func _ritmo() -> float:
	return [1.0, 1.0, 1.12, 1.25][fase] * (1.3 if _em_chamas() else 1.0)


func _em_chamas() -> bool:
	return _em_chamas_ate > _agora()


func _pode(acao: String) -> bool:
	return _agora() >= float(_espera.get(acao, 0.0))


func _recarga(acao: String) -> float:
	var base := {
		"garra": 0.9, "combo": 3.5, "recuo": 4.0, "bote": 4.5, "bote_longo": 7.0, "corrida": 4.0,
		"bolas": 5.0, "chuva": 10.0, "poleiro": 6.0, "pular_perto": 3.0,
	}
	return RECARGA_MULT * float(base.get(acao, 3.0)) / (1.0 + 0.2 * (fase - 1)) / (1.4 if _em_chamas() else 1.0)


func _escolher() -> String:
	var d := _dist_jogador()
	var dy := player.global_position.y - global_position.y - 1.0 if is_instance_valid(player) else 0.0
	var opcoes := []
	if absf(dy) > 1.3 and d < 14.0:
		# ele em cima de alguma coisa (ou o Maycow): pula em cima ou joga fogo
		opcoes += [["bote", 3.0], ["bolas", 2.0]]
	elif d < 2.6:
		opcoes += [["garra", 3.0], ["combo", 2.4], ["recuo", 1.2]]
	elif d < 9.0:
		opcoes += [["bote", 3.0], ["corrida", 2.2], ["bolas", 1.0]]
	elif d < 22.0:
		opcoes += [["bote_longo", 2.2], ["bolas", 2.5], ["poleiro", 1.0]]
		if fase >= 2:
			opcoes.append(["chuva", 1.8])
	else:
		opcoes += [["pular_perto", 3.0], ["bolas", 2.0]]
		if fase >= 2:
			opcoes.append(["chuva", 1.2])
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


## Vai pra perto do Maycow (correndo, ou num pulo se está longe ou travou).
func _aproximar(segundos: float) -> void:
	var serie := _serie
	var t := 0.0
	var parado_t := 0.0
	while t < segundos and _vivo() and serie == _serie:
		var d := _dist_jogador()
		if d > 14.0:
			await _pular_perto()
			return
		if d > 2.2:
			var vel := 6.0 * _ritmo()
			_andar_no_passo("correr", vel)
			_vel_desejada = _para_jogador() * vel
			if Vector2(velocity.x, velocity.z).length() < 1.0:
				parado_t += get_physics_process_delta_time()
				if parado_t > 0.5:
					# deu de cara num escombro: por cima
					await _pular_perto()
					return
		else:
			_vel_desejada = Vector3.ZERO
			if _clipe != "parado":
				_tocar("parado", 0.2)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_vel_desejada = Vector3.ZERO


## Entre um golpe e outro ele anda de lado, encarando (o bicho rodeando).
func _rodear(segundos: float) -> void:
	var serie := _serie
	var lado := 1.0 if _rng.randf() < 0.5 else -1.0
	var t := 0.0
	while t < segundos and _vivo() and serie == _serie:
		var para := _para_jogador()
		var d := _dist_jogador()
		var tang := Vector3(-para.z, 0.0, para.x) * lado
		var aproxima := para * (0.6 if d > 4.0 else (-0.5 if d < 1.8 else 0.0))
		_vel_desejada = (tang + aproxima).normalized() * 2.6 * _ritmo()
		_andar_no_passo("andar", 2.6 * _ritmo())
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_vel_desejada = Vector3.ZERO


## O respiro: de poleiro em poleiro, encarando lá de cima, rindo, jogando
## uma bola de vez em quando. Chegar colado nele tem resposta.
func _respirar(segundos: float) -> void:
	var serie := _serie
	var fim := _agora() + segundos
	while _agora() < fim and _vivo() and serie == _serie:
		if _fase_pendente > 0 or _labareda_pronta():
			return
		if _dist_jogador() < 3.0:
			if _rng.randf() < 0.55 and _pode("garra"):
				_espera["garra"] = _agora() + _recarga("garra")
				await _garra(_rng.randf() < 0.5)
			else:
				await _recuo()
			return
		var foi: bool = await _ir_pro_poleiro()
		if not foi:
			await _rodear(1.0)
		if not _vivo() or serie != _serie:
			return
		# lá em cima: agachado, a cabeça dando tranco, olhando
		_vel_desejada = Vector3.ZERO
		_tocar("empoleirado", 0.25)
		var r := _rng.randf()
		if r < 0.35 and _pode("bolas"):
			_espera["bolas"] = _agora() + _recarga("bolas")
			await _bolas()
		elif r < 0.6:
			falar("riso")
			await _ate(_rng.randf_range(0.9, 1.5), serie)
		elif r < 0.75:
			_tocar("rugido", 0.2)
			falar("guincho")
			await _ate(1.6, serie)
		else:
			await _ate(_rng.randf_range(0.7, 1.3), serie)


# ================================================================== os pulos

## O arco do pulo: de `de` até `ate`, `pico` m acima da reta, em `dur` s.
## O corpo é posto à mão (sem colisão no ar); `olhar` = pra onde vira no ar
## (INF = pra onde vai).
func _voo(de: Vector3, ate: Vector3, dur: float, pico: float, clipe: String, olhar: Vector3) -> void:
	_voando = true
	velocity = Vector3.ZERO
	_trocar_zonas_voo(true)
	_tocar(clipe, 0.08)
	_virar_pra(ate if olhar == Vector3.INF else olhar)
	var t := 0.0
	while t < dur and is_inside_tree() and not dead:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		var k := clampf(t / dur, 0.0, 1.0)
		global_position = de.lerp(ate, k) + Vector3.UP * pico * 4.0 * k * (1.0 - k)
		if olhar != Vector3.INF:
			_virar_pra(olhar)
	if not dead:
		global_position = ate
	velocity = Vector3.ZERO
	_voando = false
	_trocar_zonas_voo(false)


## Pula até `ate`: agacha (o aviso), voa e cai. false se foi interrompido.
func _pular_para(ate: Vector3, olhar_pro_maycow: bool = false, clipe_do_ar: String = "no_ar") -> bool:
	var serie := _serie
	var r := _ritmo()
	_vel_desejada = Vector3.ZERO
	_tocar("agachar", 0.1, r)
	create_tween().tween_property(pose, "encolher", 14.0, 0.2 / r)
	falar("esforco")
	if not await _ate(0.26 / r, serie):
		pose.encolher = 0.0
		return false
	pose.encolher = 0.0
	var de := global_position
	var dist := de.distance_to(ate)
	var dur := clampf(dist / 15.0, 0.5, 1.25) / (1.12 if _em_chamas() else 1.0)
	var pico := maxf(maxf(1.6, dist * 0.22), ate.y - de.y + 1.4)
	var olhar := player.global_position if olhar_pro_maycow and is_instance_valid(player) else Vector3.INF
	await _voo(de, ate, dur, pico, clipe_do_ar, olhar)
	if dead:
		return false
	_pouso(0.6, _em_chamas())
	_poleiro_atual = ate
	return await _ate(0.32 / r, serie)


## A queda: o clipe, o baque, a poeira (e o fogo, em chamas).
func _pouso(forca: float, com_fogo: bool) -> void:
	_tocar("pousar", 0.05, _ritmo())
	Poderes.som_3d(self, SONS + "pouso.ogg", -2.0 + 3.0 * forca, _rng.randf_range(0.9, 1.1))
	_tremer(0.25 * forca)
	var poeira := Poderes.particulas(Color(0.55, 0.5, 0.45, 0.5), Color(0.3, 0.28, 0.26, 0.0), int(16 * forca),
		1.1, 0.4, 1.0, 2.2 * forca, true, false)
	get_parent().add_child(poeira)
	poeira.global_position = global_position + Vector3.UP * 0.2
	get_tree().create_timer(2.0).timeout.connect(poeira.queue_free)
	if com_fogo:
		Poderes.explosao(get_parent(), global_position + Vector3.UP * 0.2, 0.7)
		Poderes.anel_de_choque(get_parent(), global_position, 3.8, _d(8), 0.4)


func _ir_pro_poleiro(primeiro: bool = false) -> bool:
	var destino := _escolher_poleiro(8.0 if not primeiro else 10.0, 24.0)
	if destino == Vector3.INF:
		destino = _ponto_no_chao_longe(8.0, 18.0)
	if destino == Vector3.INF:
		return false
	return await _pular_para(destino, true)


## Pula pra perto do Maycow (6–9 m dele, de preferência num poleiro).
func _pular_perto() -> void:
	var destino := _escolher_poleiro(5.0, 10.0)
	if destino == Vector3.INF:
		destino = _ponto_no_chao_perto(6.0, 9.0)
	if destino == Vector3.INF:
		return
	await _pular_para(destino, true)


func _recuo() -> void:
	falar("riso")
	var destino := _escolher_poleiro(7.0, 13.0)
	if destino == Vector3.INF:
		destino = _ponto_no_chao_longe(7.0, 11.0)
	if destino == Vector3.INF:
		return
	await _pular_para(destino, true)
	if _vivo() and _rng.randf() < 0.5 and _pode("bolas"):
		_espera["bolas"] = _agora() + _recarga("bolas")
		await _bolas()


# ================================================================== os golpes

func _ate(s: float, serie: int) -> bool:
	if s > 0.0:
		await get_tree().create_timer(s, false).timeout
	return _vivo() and serie == _serie


func _garra(direita: bool) -> void:
	var serie := _serie
	var r := _ritmo() * 1.15
	_tocar("garra_d" if direita else "garra_e", 0.1, r)
	falar("esforco")
	_vel_desejada = _para_jogador() * 2.4
	if not await _ate(0.2 / r, serie):
		return
	_vento()
	if not await _ate(0.13 / r, serie):
		return
	_vel_desejada = Vector3.ZERO
	var acertou := _acertar(2.5, 70.0, 11, 2.2)
	if _em_chamas():
		var mao: Vector3 = pose.mao_dir_mundo if direita else pose.mao_esq_mundo
		if mao != Vector3.ZERO:
			Poderes.explosao(get_parent(), mao, 0.55)
		if acertou:
			Poderes.ferir(player, _d(4), global_position, 0.6, 0.0, 0.3)
	await _ate(0.38 / r, serie)


func _combo() -> void:
	var serie := _serie
	var r := _ritmo() * 1.35
	for direita in [true, false]:
		_tocar("garra_d" if direita else "garra_e", 0.08, r)
		falar("esforco")
		_vel_desejada = _para_jogador() * 3.2
		if not await _ate(0.2 / r, serie):
			return
		_vento()
		if not await _ate(0.13 / r, serie):
			return
		_acertar(2.5, 75.0, 9, 1.6)
		if not await _ate(0.12 / r, serie):
			return
	_vel_desejada = Vector3.ZERO
	# fase 2 em diante: emenda um bote curto
	if fase >= 2 and _vivo() and serie == _serie:
		await _bote(false)
		return
	await _ate(0.35 / r, serie)


## O bote: agacha, pula em cima (as duas garras na frente) e cai rasgando.
## `longo`: de longe, cai com a onda de choque.
func _bote(longo: bool) -> void:
	var serie := _serie
	if not is_instance_valid(player):
		return
	var r := _ritmo()
	_vel_desejada = Vector3.ZERO
	_tocar("agachar", 0.1, r * 0.9)
	create_tween().tween_property(pose, "encolher", 20.0, 0.25 / r)
	falar("guincho" if longo else "esforco")
	_brilho_de_aviso(0.4)
	if not await _ate(0.34 / r, serie):
		pose.encolher = 0.0
		return
	pose.encolher = 0.0
	# mira onde o Maycow VAI estar, e cai um pouco antes dele
	var v := player.velocity
	v.y = 0.0
	var alvo := player.global_position + v * (0.45 if longo else 0.3)
	var para_mim := global_position - alvo
	para_mim.y = 0.0
	para_mim = para_mim.normalized() if para_mim.length() > 0.1 else Vector3.BACK
	alvo += para_mim * 0.9
	alvo = _no_chao(alvo + Vector3.UP * 1.5)
	var de := global_position
	var dist := de.distance_to(alvo)
	var dur := clampf(dist / (14.0 if longo else 12.0), 0.45, 1.2)
	var pico := maxf(maxf(1.2, dist * (0.3 if longo else 0.18)), alvo.y - de.y + 1.0)
	await _voo(de, alvo, dur, pico, "bote", player.global_position)
	if dead:
		return
	_tocar("pousar", 0.05, r)
	Poderes.som_3d(self, SONS + "pouso.ogg", 1.0, 0.95)
	_tremer(0.55 if longo else 0.35)
	if longo:
		Poderes.som_3d(self, "res://assets/sounds/pastor/chao_pancada.ogg", 0.0, 1.15)
		Poderes.explosao(get_parent(), global_position + Vector3.UP * 0.2, 1.0 if _em_chamas() else 0.6)
		Poderes.anel_de_choque(get_parent(), global_position, 6.0 + (1.5 if _em_chamas() else 0.0), _d(10), 0.5)
	elif _em_chamas():
		Poderes.explosao(get_parent(), global_position + Vector3.UP * 0.2, 0.7)
		Poderes.anel_de_choque(get_parent(), global_position, 3.8, _d(8), 0.4)
	if _dist_jogador() < 2.1 and absf(player.global_position.y - global_position.y - 1.0) < 1.6:
		if Poderes.ferir(player, _d(16 if longo else 14), global_position, 4.0, 0.8, 1.2):
			Poderes.som_3d(self, SONS + "garra_carne.ogg", 0.0, _rng.randf_range(0.9, 1.1))
			falar("riso")
	_poleiro_atual = Vector3.INF
	await _ate(0.55 / r, serie)


## Corre pra cima e emenda a garrada.
func _corrida() -> void:
	var serie := _serie
	falar("guincho")
	var t := 0.0
	while t < 1.3 and _vivo() and serie == _serie and _dist_jogador() > 2.2:
		var vel := 9.0 * _ritmo()
		_andar_no_passo("correr", vel)
		_vel_desejada = _para_jogador() * vel
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	_vel_desejada = Vector3.ZERO
	if _vivo() and serie == _serie and _dist_jogador() < 3.0:
		await _garra(_rng.randf() < 0.5)


func _bolas() -> void:
	var serie := _serie
	if not is_instance_valid(player):
		return
	var r := _ritmo()
	var n := 1 + fase + (2 if _em_chamas() else 0)
	for i in n:
		_tocar("arremesso", 0.1, 1.25 * r)
		if i == 0:
			falar("guincho")
		if not await _ate(0.34 / (1.25 * r), serie):
			return
		var mao: Vector3 = pose.mao_dir_mundo if pose.mao_dir_mundo != Vector3.ZERO else global_position + Vector3.UP * 2.0
		Poderes.bola_de_fogo(get_parent(), mao, player, 13.0 + 1.5 * fase, _d(9), 0.5 + 0.1 * fase)
		Poderes.som_3d(self, SOM_BOLA, -2.0, _rng.randf_range(1.05, 1.25))
		if not await _ate(0.36 / (1.25 * r), serie):
			return
	_tocar("parado" if is_on_floor() else "empoleirado", 0.25)
	await _ate(0.3 / r, serie)


## A chuva de brasas (fase 2+): ergue as mãos e as colunas de fogo caem em
## volta de onde o Maycow está e de pra onde ele vai.
func _chuva() -> void:
	var serie := _serie
	if not is_instance_valid(player):
		return
	_vel_desejada = Vector3.ZERO
	_tocar("invocar", 0.15, 1.4 * _ritmo())
	falar("guincho")
	_maos_em_fogo(1.6)
	if not await _ate(0.75 / _ritmo(), serie):
		return
	_tocar("invocando", 0.2)
	var n := 6 + 2 * fase + (4 if _em_chamas() else 0)
	for i in n:
		var v := player.velocity
		v.y = 0.0
		var p := player.global_position + v * _rng.randf_range(0.3, 0.9) \
			+ Vector3(_rng.randf_range(-3.5, 3.5), 0.0, _rng.randf_range(-3.5, 3.5))
		Poderes.pilar_de_fogo(get_parent(), _no_chao(p + Vector3.UP * 2.0), 1.0, _d(11), 1.3)
		if not await _ate(0.22, serie):
			return
	_tocar("liberar", 0.1)
	await _ate(0.6, serie)


# ================================================================== a labareda

## O que ele faz de mais dele: pula pro meio do adro, em cima da grelha,
## ergue as mãos e PUXA a labareda da Boca pra cima. O aviso é o fogo subindo
## nas mãos dele e a Boca chiando (1,8 s pra sair de perto); quem fica perto
## queima. Depois ele fica em chamas um tempo.
func _labareda() -> void:
	var serie := _serie
	_ultima_labareda = _agora()
	_proxima_labareda = _agora() + _rng.randf_range(36.0, 46.0) / (1.0 + 0.2 * (fase - 1))
	var centro := _no_chao(centro_da_boca + Vector3.UP * 2.0)
	if _dist_xz(global_position, centro) > 1.5:
		if not await _pular_para(centro, true):
			return
	if not _vivo() or serie != _serie:
		return
	_ocupado = true
	_vel_desejada = Vector3.ZERO
	_tocar("invocar", 0.15, 1.0)
	falar("guincho")
	if arena and arena.has_method("boca_avisar"):
		arena.boca_avisar(true)
	_maos_em_fogo(2.6)
	var subida := _coluna_de_fogo(centro, 1.8, 0.35)
	if not await _ate(1.0, serie):
		_fim_da_labareda(subida)
		return
	_tocar("invocando", 0.2)
	_tremer(0.3)
	if not await _ate(0.8, serie):
		_fim_da_labareda(subida)
		return
	# LIBERA: os braços descem, a Boca cospe, o fogo sobe nele inteiro
	_tocar("liberar", 0.08)
	falar("guincho")
	if arena and arena.has_method("boca_cuspir"):
		arena.boca_cuspir(2.2)
	Poderes.som_3d(self, SONS + "labareda.ogg", 6.0, 1.0)
	_tremer(1.0)
	_coluna_de_fogo(centro, 7.0, 1.6)
	Poderes.explosao(get_parent(), centro + Vector3.UP * 0.5, 1.6)
	Poderes.anel_de_choque(get_parent(), centro, 11.0, 0, 0.7)
	for k in 8:
		var a := TAU * k / 8.0 + _rng.randf() * 0.3
		var p := centro + Vector3(cos(a), 0.0, sin(a)) * 7.0
		Poderes.pilar_de_fogo(get_parent(), _no_chao(p + Vector3.UP * 2.0), 0.45, _d(12), 1.5)
	if is_instance_valid(player):
		var d := _dist_xz(player.global_position, centro)
		if d < 5.5:
			Poderes.ferir(player, _d(24), centro, 6.0, 1.2, 1.4)
		elif d < 10.0:
			Poderes.ferir(player, _d(14), centro, 4.0, 0.6, 1.0)
	if arena and arena.has_method("boca_avisar"):
		arena.boca_avisar(false)
	_acender_chamas()
	await _ate(0.9, serie)
	_ocupado = false
	if _vivo() and serie == _serie:
		# sai de cima da grelha num bote, já pegando fogo
		await _bote(true)


func _fim_da_labareda(subida: Node3D) -> void:
	_ocupado = false
	if is_instance_valid(subida):
		subida.queue_free()
	if arena and arena.has_method("boca_avisar"):
		arena.boca_avisar(false)


func _acender_chamas() -> void:
	_em_chamas_ate = _agora() + CHAMAS + 2.0 * (fase - 1)
	if _fogo_no_corpo == null and _malha:
		var f = FOGO_CORPO.instantiate()
		f.name = "fogo_do_leo"
		f.flame_scale = 1.1
		f.fade_in = 0.6
		f.light_energy = 2.0
		_malha.add_child(f)
		f.ignite(_malha)
		_fogo_no_corpo = f
	if _luz_chamas == null:
		_luz_chamas = OmniLight3D.new()
		_luz_chamas.light_color = Color(1.0, 0.45, 0.12)
		_luz_chamas.light_energy = 0.0
		_luz_chamas.omni_range = 4.5
		_luz_chamas.position = Vector3(0.0, 1.4, 0.0)
		add_child(_luz_chamas)
		create_tween().tween_property(_luz_chamas, "light_energy", 2.4, 0.6)


func _apagar_chamas() -> void:
	_em_chamas_ate = 0.0
	if _fogo_no_corpo:
		if _fogo_no_corpo.has_method("extinguish"):
			_fogo_no_corpo.extinguish(1.5)
		else:
			_fogo_no_corpo.queue_free()
		_fogo_no_corpo = null
	if _luz_chamas:
		var l := _luz_chamas
		_luz_chamas = null
		var tw := l.create_tween()
		tw.tween_property(l, "light_energy", 0.0, 1.2)
		tw.tween_callback(l.queue_free)


## Fogo subindo das mãos dele por `segundos` (o aviso de que vem coisa).
func _maos_em_fogo(segundos: float) -> void:
	for lado in ["mao_esq_mundo", "mao_dir_mundo"]:
		var p := Poderes.particulas(Color(1.0, 0.75, 0.3), Color(1.0, 0.15, 0.02, 0.0), 26, 0.45, 0.12, 0.34,
			1.6, false)
		get_parent().add_child(p)
		var seguir := func(seg: CPUParticles3D, qual: String) -> void:
			while is_instance_valid(seg) and is_inside_tree():
				var m: Vector3 = pose.get(qual)
				if m != Vector3.ZERO:
					seg.global_position = m
				await get_tree().process_frame
		seguir.call(p, lado)
		get_tree().create_timer(segundos, false).timeout.connect(func() -> void:
			if is_instance_valid(p):
				p.emitting = false
				get_tree().create_timer(0.6).timeout.connect(p.queue_free))


## A coluna de fogo da Boca subindo até `altura` m (por `segundos`).
func _coluna_de_fogo(onde: Vector3, altura: float, segundos: float) -> Node3D:
	var n := Node3D.new()
	get_parent().add_child(n)
	n.global_position = onde
	# cor mais funda que a das explosões: são muitas partículas somando, e o
	# branco estourava a tela inteira na coluna alta
	var p := Poderes.particulas(Color(0.95, 0.42, 0.12, 0.55), Color(0.6, 0.05, 0.0, 0.0), int(30 + altura * 7), 0.9,
		0.35, 1.0, altura * 1.4, false)
	p.emission_sphere_radius = 0.9
	p.spread = 12.0
	p.gravity = Vector3(0, 2.0, 0)
	n.add_child(p)
	var fumaca := Poderes.particulas(Color(0.15, 0.1, 0.08, 0.5), Color(0.05, 0.05, 0.05, 0.0), 18, 2.0, 0.8, 2.0,
		altura * 0.6, false, false)
	fumaca.position.y = altura * 0.6
	n.add_child(fumaca)
	get_tree().create_timer(segundos, false).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.emitting = false
			fumaca.emitting = false
			get_tree().create_timer(2.2).timeout.connect(n.queue_free))
	return n


## A troca de fase: guincho com os braços abertos, a onda empurra, e a
## labareda vem logo em seguida.
func _rugido_de_fase(f: int) -> void:
	_ocupado = true
	_vel_desejada = Vector3.ZERO
	_tocar("rugido", 0.15, 1.0)
	falar("guincho")
	await get_tree().create_timer(0.5, false).timeout
	if dead:
		return
	_tremer(0.7)
	Poderes.anel_de_choque(get_parent(), global_position, 9.0, 0, 0.6, Color(1.0, 0.35, 0.05))
	mudou_de_fase.emit(f)
	await get_tree().create_timer(1.1, false).timeout
	_ocupado = false
	# a labareda vem logo depois — menos se ele acabou de fazer uma
	_proxima_labareda = maxf(_agora() + 0.5, _ultima_labareda + 15.0)


# ================================================================== acertar

func _d(dano: int) -> int:
	return maxi(1, int(round(dano * DANO_MULT)))


func _acertar(alcance: float, angulo: float, dano: int, empurrao: float) -> bool:
	if not is_instance_valid(player):
		return false
	var rel := player.global_position - global_position
	var alto := rel.y
	rel.y = 0.0
	if rel.length() > alcance or alto > 2.6 or alto < -1.2:
		return false
	var frente := -global_basis.z
	if rel.length() > 0.9 and rad_to_deg(frente.angle_to(rel.normalized())) > angulo:
		return false
	var ok := Poderes.ferir(player, _d(int(dano * (1.0 + 0.15 * (fase - 1)))), global_position, empurrao, 0.0, 1.1)
	if ok:
		Poderes.som_3d(self, SONS + "garra_carne.ogg", 0.0, _rng.randf_range(0.9, 1.1))
	return ok


func _vento() -> void:
	Poderes.som_3d(self, SONS + "garra_vento.ogg", 0.0, _rng.randf_range(0.85, 1.2))


func _brilho_de_aviso(segundos: float) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.3, 0.05)
	luz.light_energy = 0.0
	luz.omni_range = 4.0
	add_child(luz)
	luz.position = Vector3(0.0, 1.5, -0.4)
	var tw := luz.create_tween()
	tw.tween_property(luz, "light_energy", 5.0, segundos * 0.6)
	tw.tween_property(luz, "light_energy", 0.0, segundos * 0.6)
	tw.tween_callback(luz.queue_free)


func _tremer(forca: float) -> void:
	if not is_instance_valid(player):
		return
	var k := clampf(1.0 - _dist_jogador() / 30.0, 0.15, 1.0) * forca
	GlobalUtils.shake_camera(0.25 + 0.3 * k, 0.12 + 0.45 * k)
	GlobalUtils.vibrate_controller(null, 0.4 * k, 0.7 * k, 0.25)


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
	var agora := _agora()
	_dano_recente.append([agora, quanto])
	if _dano_recente.size() > 40:
		_dano_recente.pop_front()
	current_health = clampi(current_health - quanto, 0, max_health)
	if is_instance_valid(player) and player.has_method("add_cogblade_power"):
		player.add_cogblade_power(float(quanto), onde)
	_mostra_barra()
	if por_caixa:
		_sangue_do_tiro(onde)
	var agora_us := Time.get_ticks_usec()
	if agora_us - _ultimo_tiro_us > 60000:
		_ultimo_tiro_us = agora_us
		_reagir_ao_tiro(zona)
	_ferida(zona, quanto, onde)
	if current_health <= 0:
		die()
		return
	if agora - _ultimo_grito > 0.8:
		_ultimo_grito = agora
		falar("dor")
	var frac := float(current_health) / float(max_health)
	if fase == 1 and frac <= FASE_2:
		fase = 2
		_fase_pendente = 2
	elif fase == 2 and frac <= FASE_3:
		fase = 3
		_fase_pendente = 3
	# levou demais de uma vez: cambaleia (não no ar nem na labareda)
	if not _ocupado and not _voando:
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
	if not _voando:
		_recuo_dir = dir
		_recuo_ate = _agora() + 0.1
	var z: Dictionary = _zonas.get(zona, {})
	var osso := String(z.get("osso", "chest"))
	var graus := 18.0 if osso == "head" else (10.0 if osso in ["chest", "hips"] else 24.0)
	pose.impacto(osso, Vector3.UP.cross(dir), graus)
	if osso != "chest":
		pose.impacto("chest", Vector3.UP.cross(dir), 6.0)


func _cambalear() -> void:
	_serie += 1
	_vel_desejada = Vector3.ZERO
	pose.encolher = 0.0
	falar("dor")
	_tocar("cambalear", 0.1, 1.0)
	var peito: Vector3 = pose.peito_mundo if pose.peito_mundo != Vector3.ZERO else global_position + Vector3.UP * 1.5
	Sangue.estouro(get_tree().current_scene, peito, global_basis.z + Vector3.UP * 0.3, 1.2)
	var minha := _serie
	await get_tree().create_timer(1.2, false).timeout
	if minha == _serie and _vivo() and _clipe == "cambalear":
		_tocar("parado", 0.3)


func _ferida(zona: String, quanto: int, onde: Vector3) -> void:
	var z: Dictionary = _zonas.get(zona, {})
	if z.is_empty():
		return
	z["dano"] = int(z["dano"]) + quanto
	if quanto >= int(max_health * 0.04):
		Sangue.estouro(get_tree().current_scene, onde, (onde - global_position).normalized() + Vector3.UP * 0.2, 1.0)
		Poderes.som_3d(self, SOM_CARNE, -2.0, _rng.randf_range(0.8, 1.0))
	var limite := int(max_health * 0.05)
	while int(z["dano"]) >= limite and _feridas.size() < 14:
		z["dano"] = int(z["dano"]) - limite
		var pivo := Node3D.new()
		(z["pivo"] as Node3D).add_child(pivo)
		pivo.position = Vector3(_rng.randf_range(-0.06, 0.06), _rng.randf_range(0.0, float(z["comp"])),
			_rng.randf_range(-0.06, 0.06))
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
	var menor := 0.6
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
	return global_position + Vector3.UP * 1.4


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
	pose.encolher = 0.0
	pose.olhar_peso = 0.0
	falar("morte")
	_tocar("morrer", 0.15, 1.0)
	_trocar_zonas(false)
	_apagar_chamas()
	if arena and arena.has_method("boca_avisar"):
		arena.boca_avisar(false)
	for i in 3:
		Sangue.estouro(get_tree().current_scene, global_position + Vector3.UP * (0.8 + 0.35 * i),
			Vector3(_rng.randf_range(-1, 1), 0.6, _rng.randf_range(-1, 1)), 1.3)
	get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
		if is_inside_tree():
			Sangue.poca(get_tree(), get_world_3d(), global_position - global_basis.z * 1.0, 2.6, 8.0, 120.0))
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
		var local := (base.affine_inverse() * fim_sk) * escala
		var att := BoneAttachment3D.new()
		att.name = "zona_" + zona
		att.bone_name = String(d[0])
		esqueleto.add_child(att)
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


## No ar o corpo não empurra ninguém (a cápsula sai da camada), mas as caixas
## continuam: dá pra acertar ele pulando.
func _trocar_zonas_voo(voando: bool) -> void:
	if dead:
		return
	collision_layer = 0 if voando else 4


# ================================================================== voz

## "guincho", "esforco", "dor", "riso", "morte" (`tools/audio/gerar_sons_leo.py`).
func falar(tipo: String) -> void:
	var quantos := {"guincho": 3, "esforco": 4, "dor": 4, "riso": 2, "morte": 1}
	var n := int(quantos.get(tipo, 1))
	var caminho := SONS + "leo_%s_%d.ogg" % [tipo, _rng.randi_range(1, n)]
	if tipo == "morte":
		caminho = SONS + "leo_morte.ogg"
	var vol := {"guincho": 3.0, "esforco": -1.0, "dor": -1.0, "riso": 1.0, "morte": 4.0}
	Poderes.som_3d(self, caminho, float(vol.get(tipo, 0.0)), _rng.randf_range(0.95, 1.05))


# ================================================================== apoio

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


func _no_chao(p: Vector3) -> Vector3:
	var excluir := [get_rid()]
	if is_instance_valid(player):
		excluir.append(player.get_rid())
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4.0, p + Vector3.DOWN * 12.0, 3, excluir)
	var c := get_world_3d().direct_space_state.intersect_ray(q)
	return c["position"] if c else p


## Um ponto do chão da praça a `dmin`–`dmax` m do Maycow e longe de mim.
func _ponto_no_chao_longe(dmin: float, dmax: float) -> Vector3:
	return _ponto_no_chao(dmin, dmax, 5.0)


func _ponto_no_chao_perto(dmin: float, dmax: float) -> Vector3:
	return _ponto_no_chao(dmin, dmax, 0.0)


func _ponto_no_chao(dmin: float, dmax: float, longe_de_mim: float) -> Vector3:
	if not is_instance_valid(player):
		return Vector3.INF
	for i in 20:
		var a := _rng.randf() * TAU
		var p := player.global_position + Vector3(cos(a), 0.0, sin(a)) * _rng.randf_range(dmin, dmax)
		if Vector2(p.x, p.z).length() > 36.0:
			continue
		if _dist_xz(p, global_position) < longe_de_mim:
			continue
		var c := _no_chao(Vector3(p.x, 8.0, p.z))
		if c.y < 6.0 and Vector2(c.x, c.z).length() > 5.5:
			return c
	return Vector3.INF
