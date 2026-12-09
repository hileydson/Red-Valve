extends CharacterBody3D

## GRIZZOLITO MAROLIS — o integrante dos Anti-Lopes que a Dona Nice chama na
## quadra da escola (Capítulo 1).
##
## TRÊS FORMAS, um corpo só (os três modelos são filhos e só um aparece):
##
##  0  o homem de terno. É a forma da QUADRA, contra o Maycow normal: anda,
##     corre, soca (jab + direto), chuta e dá voadora até matar. Bala não o
##     derruba — a vida para em PISO_NA_ESCOLA. O jeito é o amuleto: levá-lo
##     pra arena (LB / V), como qualquer inimigo da rua;
##  1  chegando na ARENA ele vira o primeiro monstro (o parasita tomou o lado
##     esquerdo, a garra até o joelho). Morrendo nessa forma...
##  2  ...vira o segundo (o rosto já é do parasita). Esta é a que morre de
##     verdade: só aqui `dead` liga, o `died` sai e a arena encerra a luta.
##
## O que a arena e o amuleto esperam dele é o mesmo contrato dos inimigos
## comuns (`enemy.gd`): grupo "enemies", `dead`, sinal `died`, `cutscene_mode`,
## `player` e `take_damage`.
##
## Os clipes saem de `tools/blender/escola_cap1/` (mesmos nomes nas três
## formas). Frente = +Z.

signal died
signal morreu

const Realidade := preload("res://scripts/systems/realidade_do_amuleto.gd")
const FiltroCinema := preload("res://scripts/cutscenes/filtro_cinema.gd")
const Poderes := preload("res://scripts/enemies/pastor/pastor_poderes.gd")
const CabecaSolta := preload("res://scripts/enemies/grizzolito/cabeca_solta.gd")

## Por forma: vida, velocidades, dano de cada golpe, altura da cápsula.
const FORMAS := [
	{"vida": 260, "anda": 1.7, "corre": 4.6, "soco": 9, "chute": 16, "voadora": 20,
		"altura": 1.82, "raio": 0.36, "nome": "GRIZZOLITO_NOME"},
	{"vida": 450, "anda": 1.5, "corre": 4.2, "soco": 14, "chute": 22, "voadora": 26,
		"altura": 2.30, "raio": 0.48, "nome": "GRIZZOLITO_MONSTRO_1_NOME"},
	{"vida": 620, "anda": 1.4, "corre": 4.8, "soco": 16, "chute": 25, "voadora": 30,
		"altura": 2.50, "raio": 0.50, "nome": "GRIZZOLITO_MONSTRO_2_NOME"},
]
## Na escola a vida para aqui: quem derruba o Grizzolito é a arena.
const PISO_NA_ESCOLA := 0.30
const GRAVIDADE := 20.0
const GIRO := 6.0
## Distâncias de cada golpe (m).
const ALCANCE_SOCO := 1.7
const ALCANCE_CHUTE := 2.2
const VOADORA_MIN := 4.0
const VOADORA_MAX := 8.5
## Quanto a voadora leva o corpo pra frente, e entre que instantes do clipe.
const VOADORA_SALTO := 5.5
const VOADORA_JANELA := Vector2(0.30, 0.90)
## Instantes de acerto (s), tirados dos clipes.
const SOCO_ACERTOS := [0.16, 0.50]
const CHUTE_ACERTO := 0.42
## Folga entre um golpe e o próximo.
const RESPIRO_ENTRE_GOLPES := Vector2(0.45, 1.1)
const RECUO_NO_JOGADOR := 2.6
## Na arena o empurrão é bem menor: ela é uma plataforma com beirada, e o
## empurrão cheio da quadra jogava o Maycow lá embaixo.
const RECUO_NA_ARENA := 0.4

@export var enemy_name: String = "GRIZZOLITO_NOME"

var player: Node3D
var cutscene_mode: bool = false
var dead: bool = false
var max_health: int = 260
var current_health: int = 260
## Tudo parado até a cutscene da quadra soltar ele (`comecar`).
var ativo: bool = false

var forma: int = 0
var _modelos: Array[Node3D] = []
var _anim: AnimationPlayer
var _ocupado := false
var _respiro := 0.0
var _clipe := &""
var _na_arena := false
var _avisou_amuleto := false
var _acertos_no_piso := 0
var _rel_voadora := 0.0
## (2026-12-09) Velocidade com que ele anda enquanto está ocupado: sem cabeça,
## indo buscar ela (`cabeca_solta.gd`). Zero = fica no lugar.
var passo_ocupado := Vector3.ZERO

## VOADORA E DASH (2026-12-03):
## - antes de saltar ele AVISA (para, ruge, clarao vermelho) por AVISO_VOADORA s;
## - na arena, ~TUTORIAL_EM s depois de comecar, ele forca a voadora e no aviso o
##   jogo pausa ensinando o dash pro lado (uma vez por save);
## - depois da voadora, as vezes fica AJOELHADO s de joelhos (hora de bater);
## - muito tempo sem voadora: salto longo pra tras e voadora;
## - caiu da arena: SOME_NA_QUEDA s depois volta num salto alto, dentro dela.
const AVISO_VOADORA := 0.75
const TUTORIAL_EM := 6.0
const TUTORIAL_DASH := "dash_grizzolito"
const AJOELHADO := 3.0
const CHANCE_AJOELHAR := 0.45
const SEM_VOADORA_MAX := 14.0
const SOME_NA_QUEDA := 3.0
var _tempo_arena := 0.0
var _sem_voadora := 0.0
var _centro_arena := Vector3.ZERO
var _chao_arena := 0.0
var _voltando := false
var _luz_aviso: OmniLight3D

@onready var forma_colisao: CollisionShape3D = $forma
@onready var som_passos: AudioStreamPlayer3D = $sons/passos
@onready var som_golpe: AudioStreamPlayer3D = $sons/golpe
@onready var som_impacto: AudioStreamPlayer3D = $sons/impacto
@onready var som_voz: AudioStreamPlayer3D = $sons/voz
@onready var som_dano: AudioStreamPlayer3D = $sons/dano

const SONS_DANO := ["res://assets/sounds/igreja/dano_monstro_1.ogg",
	"res://assets/sounds/igreja/dano_monstro_2.ogg", "res://assets/sounds/igreja/dano_monstro_3.ogg"]


func _ready() -> void:
	add_to_group("enemies")
	for nome in ["forma_humano", "forma_monstro_1", "forma_monstro_2"]:
		var m := get_node(nome) as Node3D
		_modelos.append(m)
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap:
			for clipe in ["parado", "andar", "correr"]:
				if ap.has_animation(clipe):
					ap.get_animation(clipe).loop_mode = Animation.LOOP_LINEAR
	_trocar_forma(0)
	player = get_tree().get_first_node_in_group("player")
	# na luta da escola a cabeça dele vive caindo (só lá; na arena não)
	var cena := get_tree().current_scene
	if cena and cena.scene_file_path.contains("escola"):
		var cabeca = CabecaSolta.new()
		cabeca.name = "cabeca_solta"
		add_child(cabeca)
		cabeca.preparar(self)


func comecar() -> void:
	ativo = true
	_respiro = 0.6


# ==============================================================================
# FORMAS
# ==============================================================================

func _trocar_forma(f: int) -> void:
	forma = f
	for i in _modelos.size():
		_modelos[i].visible = i == f
	_anim = _modelos[f].find_child("AnimationPlayer", true, false) as AnimationPlayer
	var dados: Dictionary = FORMAS[f]
	max_health = int(dados["vida"])
	current_health = max_health
	enemy_name = String(dados["nome"])
	var capsula := forma_colisao.shape as CapsuleShape3D
	if capsula:
		capsula = capsula.duplicate() as CapsuleShape3D
		capsula.height = float(dados["altura"])
		capsula.radius = float(dados["raio"])
		forma_colisao.shape = capsula
		forma_colisao.position.y = float(dados["altura"]) * 0.5
	_clipe = &""
	_tocar(&"parado", 0.0)


func _tocar(clipe: StringName, mistura: float = 0.2, vel: float = 1.0) -> void:
	if _anim == null or not _anim.has_animation(clipe):
		return
	if _clipe == clipe and _anim.is_playing():
		return
	_clipe = clipe
	_anim.play(clipe, mistura, vel)


## Chamado uma vez, quando a arena solta a luta: o homem vira o primeiro monstro.
func _chegou_na_arena() -> void:
	_na_arena = true
	_centro_arena = global_position
	_chao_arena = global_position.y
	if forma == 0:
		await _transformar_em(1)


## A transformação: o corpo se contorce (as mãos na cabeça), fumaça, ossos
## estalando, um clarão vermelho — e o próximo corpo surge rugindo.
func _transformar_em(f: int) -> void:
	_ocupado = true
	velocity = Vector3.ZERO
	som_passos.stop()
	_clipe = &""
	_tocar(&"transformar", 0.15)
	_som(som_voz, "res://assets/sounds/igreja/grito_transformacao.ogg", 0.95)
	_som(som_dano, "res://assets/sounds/igreja/transformacao_ossos.ogg", 1.0)
	# A transformação é um plano de cinema no meio da luta: o mundo perde a cor,
	# a luz dele vira vermelha na lente e o chão treme (em tela, sem mexer na
	# câmera do jogo); o rugido do corpo novo estoura e o filtro sai.
	var filtro = FiltroCinema.criar(self, "arena", -1)
	filtro.mao = 0.25
	filtro.entrar(0.4, 0.0)
	filtro.tremer(0.45, 0.35)
	filtro.ajustar("saturation", 0.6, 1.4)
	filtro.ajustar("luz_tint", Color(1.0, 0.7, 0.66), 1.4)
	filtro.ajustar("halation", 0.7, 1.4)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.12, 0.08)
	luz.omni_range = 9.0
	luz.light_energy = 0.0
	luz.position = Vector3.UP * 1.4
	add_child(luz)
	var t := create_tween()
	t.tween_property(luz, "light_energy", 6.0, 1.6)
	for i in 4:
		Realidade.nuvem(get_parent(), global_position + Vector3.UP * (0.6 + i * 0.4), 1.5 + i * 0.3, false)
		await get_tree().create_timer(0.45, false).timeout
		if not is_inside_tree():
			return
	_trocar_forma(f)
	var corpo := _modelos[f]
	corpo.scale = Vector3.ONE * 0.75
	create_tween().tween_property(corpo, "scale", Vector3.ONE, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Realidade.nuvem(get_parent(), global_position + Vector3.UP * 1.2, 3.0, false)
	_som(som_voz, "res://assets/sounds/igreja/rugido_monstro.ogg", 0.85 if f == 1 else 0.7)
	if is_instance_valid(filtro):
		filtro.impacto(1.0, Color(1.0, 0.25, 0.15), true)
	else:
		GlobalUtils.shake_camera(0.8, 0.35)
	_clipe = &""
	_tocar(&"rugido", 0.1)
	var apaga := create_tween()
	apaga.tween_property(luz, "light_energy", 0.0, 1.2)
	apaga.tween_callback(luz.queue_free)
	_barra(true)
	await get_tree().create_timer(2.4, false).timeout
	if is_instance_valid(filtro):
		filtro.sair(0.9)
	_ocupado = false
	_respiro = 0.3


# ==============================================================================
# IA
# ==============================================================================

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVIDADE * delta
	else:
		velocity.y = 0.0

	if dead or cutscene_mode or not ativo:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if not _na_arena and _esta_na_arena():
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		_chegou_na_arena()
		return

	if not is_instance_valid(player) or not player.is_inside_tree() \
			or not player.is_in_group("player"):
		player = get_tree().get_first_node_in_group("player")

	# caiu da arena: some no fundo e volta num salto alto
	if _na_arena and not _voltando and global_position.y < _chao_arena - 6.0:
		_voltar_pra_arena()
		return
	if _voltando:
		move_and_slide()
		return

	if _ocupado:
		# a voadora anda pra frente sozinha; o resto fica no lugar
		if _rel_voadora > 0.0:
			_rel_voadora -= delta
		elif passo_ocupado != Vector3.ZERO:
			velocity.x = passo_ocupado.x
			velocity.z = passo_ocupado.z
		else:
			velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		move_and_slide()
		return

	if player == null:
		velocity.x = 0.0
		velocity.z = 0.0
		_tocar(&"parado")
		move_and_slide()
		return

	var para := player.global_position - global_position
	para.y = 0.0
	var dist := para.length()
	var alvo_giro := atan2(para.x, para.z)
	rotation.y = rotate_toward(rotation.y, alvo_giro, GIRO * delta)
	var de_frente := absf(angle_difference(rotation.y, alvo_giro)) < 0.5

	_respiro -= delta
	var dados: Dictionary = FORMAS[forma]
	if _na_arena and _revide_pendente and not _jogador_intocavel():
		_revide_pendente = false
		_salto_pra_tras()
		return
	if _na_arena:
		_tempo_arena += delta
		_sem_voadora += delta
		var tutorial := not SaveManager.tutorial_visto(TUTORIAL_DASH) and _tempo_arena >= TUTORIAL_EM
		if (tutorial or _sem_voadora >= SEM_VOADORA_MAX) and _respiro <= 0.0 \
				and not _jogador_intocavel():
			if dist < VOADORA_MIN:
				_salto_pra_tras()
			else:
				_golpe_voadora()
			return
	if _respiro <= 0.0 and de_frente and not _jogador_intocavel():
		if dist <= ALCANCE_SOCO:
			_golpe_soco()
			return
		if dist <= ALCANCE_CHUTE and randf() < 0.55:
			_golpe_chute()
			return
		if dist >= VOADORA_MIN and dist <= VOADORA_MAX and randf() < 0.012 + delta:
			_golpe_voadora()
			return

	var vel := 0.0
	if dist > ALCANCE_SOCO * 0.85:
		vel = float(dados["corre"]) if dist > 5.0 else float(dados["anda"])
	var frente := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	velocity.x = frente.x * vel
	velocity.z = frente.z * vel
	if vel > 3.0:
		_tocar(&"correr", 0.2)
	elif vel > 0.0:
		_tocar(&"andar", 0.2)
	else:
		_tocar(&"parado", 0.25)
	if vel > 0.0 and not som_passos.playing:
		som_passos.pitch_scale = 1.25 if vel > 3.0 else 1.0
		som_passos.play()
	elif vel == 0.0:
		som_passos.stop()
	move_and_slide()


func _esta_na_arena() -> bool:
	var cena := get_tree().current_scene
	return cena != null and cena.scene_file_path.contains("battlefield") \
		and not GlobalEvents.is_maycow_normal


func _jogador_intocavel() -> bool:
	return player.get("invulnerable") == true or GlobalEvents.in_cutscene \
		or player.get("is_teleporting_enemies") == true


# ==============================================================================
# GOLPES
# ==============================================================================

func _golpe_soco() -> void:
	_comecar_golpe(&"soco")
	_som(som_voz, "res://assets/sounds/enemies/inimigo_1_voice_attack.mp3", randf_range(0.9, 1.1))
	for i in SOCO_ACERTOS.size():
		var espera: float = SOCO_ACERTOS[i] - (SOCO_ACERTOS[i - 1] if i > 0 else 0.0)
		await get_tree().create_timer(espera, false).timeout
		if not _golpe_vale():
			return
		_som(som_golpe, "res://assets/sounds/player/dash_effect.mp3", randf_range(1.3, 1.6))
		_tentar_acertar(ALCANCE_SOCO + 0.3, int(FORMAS[forma]["soco"]), 1.2)
	await _fim_do_golpe(0.85 - SOCO_ACERTOS[-1])


func _golpe_chute() -> void:
	_comecar_golpe(&"chute")
	await get_tree().create_timer(CHUTE_ACERTO, false).timeout
	if not _golpe_vale():
		return
	_som(som_golpe, "res://assets/sounds/player/dash_effect.mp3", 1.0)
	_tentar_acertar(ALCANCE_CHUTE + 0.3, int(FORMAS[forma]["chute"]), RECUO_NO_JOGADOR)
	await _fim_do_golpe(0.55)


## O salto com a perna esticada: o corpo vai VOADORA_SALTO metros pra frente
## enquanto o clipe está no ar, e acerta quem estiver no caminho.
func _golpe_voadora() -> void:
	_sem_voadora = 0.0
	# o AVISO: para, encara, ruge e acende vermelho — da' tempo de sair da frente
	_comecar_golpe(&"rugido")
	_som(som_voz, "res://assets/sounds/enemies/inimigo_1_voice_attack.mp3", 0.6)
	_piscar_aviso()
	if _na_arena and not SaveManager.tutorial_visto(TUTORIAL_DASH):
		await _ensinar_dash()
	var t_aviso := 0.0
	while t_aviso < AVISO_VOADORA:
		await get_tree().physics_frame
		if not _golpe_vale():
			return
		t_aviso += get_physics_process_delta_time()
		if is_instance_valid(player):
			var p := player.global_position - global_position
			rotation.y = rotate_toward(rotation.y, atan2(p.x, p.z), GIRO * 1.5 * get_physics_process_delta_time())
	_clipe = &""
	_tocar(&"voadora", 0.08)
	_som(som_voz, "res://assets/sounds/enemies/inimigo_1_voice_attack.mp3", 0.8)
	await get_tree().create_timer(VOADORA_JANELA.x, false).timeout
	if not _golpe_vale():
		return
	var frente := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var dur := VOADORA_JANELA.y - VOADORA_JANELA.x
	var dist := VOADORA_SALTO
	if is_instance_valid(player):
		var d := player.global_position - global_position
		d.y = 0.0
		dist = clampf(d.length() + 0.4, 2.0, VOADORA_SALTO + 1.5)
	velocity.x = frente.x * dist / dur
	velocity.z = frente.z * dist / dur
	_rel_voadora = dur
	_som(som_golpe, "res://assets/sounds/player/dash_effect.mp3", 0.8)
	var acertou := false
	var t := 0.0
	while t < dur:
		await get_tree().physics_frame
		if not _golpe_vale():
			return
		t += get_physics_process_delta_time()
		if not acertou and _tentar_acertar(1.6, int(FORMAS[forma]["voadora"]), RECUO_NO_JOGADOR + 1.0):
			acertou = true
	_rel_voadora = 0.0
	if _na_arena and randf() < CHANCE_AJOELHAR:
		await _ajoelhar()
		return
	await _fim_do_golpe(0.45)


## Clarao vermelho no corpo: o sinal de que a voadora vem ai'.
func _piscar_aviso() -> void:
	if not is_instance_valid(_luz_aviso):
		_luz_aviso = OmniLight3D.new()
		_luz_aviso.light_color = Color(1.0, 0.15, 0.08)
		_luz_aviso.omni_range = 4.5
		_luz_aviso.shadow_enabled = false
		add_child(_luz_aviso)
		_luz_aviso.position = Vector3.UP * float(FORMAS[forma]["altura"]) * 0.6
	_luz_aviso.light_energy = 0.0
	var tw := create_tween()
	tw.tween_property(_luz_aviso, "light_energy", 6.0, AVISO_VOADORA * 0.35)
	tw.tween_property(_luz_aviso, "light_energy", 2.0, AVISO_VOADORA * 0.25)
	tw.tween_property(_luz_aviso, "light_energy", 6.0, AVISO_VOADORA * 0.2)
	tw.tween_property(_luz_aviso, "light_energy", 0.0, 0.4)
	GlobalUtils.shake_camera(0.2, 0.12)


## A primeira voadora da arena: pausa e ensina o dash.
func _ensinar_dash() -> void:
	SaveManager.marcar_tutorial(TUTORIAL_DASH)
	await get_tree().create_timer(0.25, false).timeout
	get_tree().paused = true
	var d = load("res://scripts/ui/dialogo_re.gd").new()
	get_tree().root.add_child(d)
	await d.falar([tr("TUTORIAL_DASH_PAD" if GlobalEvents.usando_controle else "TUTORIAL_DASH_KB"),
		tr("TUTORIAL_DASH_2")])
	get_tree().paused = false
	GlobalEvents.bloquear_dash_por()


## De joelhos por AJOELHADO s depois da voadora: o comeco do clipe de morrer,
## parado com ele no chao, e o rugido pra levantar.
func _ajoelhar() -> void:
	_clipe = &""
	_tocar(&"morrer", 0.15)
	await get_tree().create_timer(0.55, false).timeout
	if not _golpe_vale():
		return
	if _anim:
		_anim.pause()
	_som(som_voz, "res://assets/sounds/igreja/grito_transformacao.ogg", 1.3)
	_vomitar(AJOELHADO)
	await get_tree().create_timer(AJOELHADO, false).timeout
	if not _golpe_vale():
		return
	_clipe = &""
	_tocar(&"rugido", 0.25)
	await _fim_do_golpe(0.7)


## O VÔMITO ÁCIDO (2026-12-08): ajoelhado, parado na pose, ele golfa pela
## boca um jorro verde-amarelado pra frente — o tempo todo em que fica no
## chão. O jorro cai a ~1-2,5 m na frente dele e faz uma poça que chia; quem
## estiver ali (na frente, no jorro ou na poça) toma um pouco de dano. A hora
## de bater continua sendo esta: pelos lados ou por trás.
const VOMITO_COR := Color(0.62, 0.95, 0.08)
const VOMITO_COR_FUNDO := Color(0.22, 0.34, 0.02, 0.0)
const VOMITO_DANO := 3
const VOMITO_TIQUE := 0.4
const VOMITO_ALCANCE := Vector2(0.4, 2.9)
const VOMITO_LARGURA := 0.9


func _vomitar(duracao: float) -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var jorro := Poderes.particulas(VOMITO_COR, VOMITO_COR_FUNDO, 180, 0.75, 0.06, 0.2, 4.2, false, false)
	jorro.name = "vomito_acido"
	jorro.emission_sphere_radius = 0.04
	jorro.spread = 7.0
	jorro.initial_velocity_min = 2.8
	jorro.initial_velocity_max = 4.4
	jorro.gravity = Vector3(0.0, -9.8, 0.0)
	jorro.damping_min = 0.0
	jorro.damping_max = 0.4
	cena.add_child(jorro)
	var respingo := Poderes.particulas(VOMITO_COR.lightened(0.2), VOMITO_COR_FUNDO, 24, 0.5, 0.04, 0.1, 1.6, false, false)
	respingo.name = "vomito_respingo"
	respingo.emission_sphere_radius = 0.35
	respingo.spread = 50.0
	respingo.gravity = Vector3(0.0, -4.0, 0.0)
	cena.add_child(respingo)
	var poca := _poca_de_acido(cena)
	var esqueleto := _modelos[forma].find_child("Skeleton3D", true, false) as Skeleton3D
	var osso := esqueleto.find_bone("head") if esqueleto else -1
	var chiado := AudioStreamPlayer3D.new()
	chiado.stream = load("res://assets/sounds/igreja/baba.ogg")
	chiado.volume_db = 2.0
	chiado.pitch_scale = 0.7
	chiado.max_distance = 30.0
	add_child(chiado)
	chiado.position = Vector3.UP * 1.2
	chiado.play()
	_som(som_impacto, "res://assets/sounds/igreja/cuspe.ogg", 0.6)
	var t := 0.0
	var tique := VOMITO_TIQUE
	while t < duracao and _golpe_vale():
		var frente := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		var boca := global_position + Vector3.UP * float(FORMAS[forma]["altura"]) * 0.78
		if osso >= 0:
			# a boca: na cabeça, um palmo pra frente e um pouco abaixo do osso
			boca = (esqueleto.global_transform * esqueleto.get_bone_global_pose(osso)).origin \
				+ frente * 0.16 + Vector3.DOWN * 0.04
		jorro.global_position = boca
		# pra frente e pra baixo: o jorro bate no chão a um passo e meio dele
		var dir := (frente + Vector3.DOWN * 0.55).normalized()
		jorro.direction = dir
		var chao := global_position + frente * 1.5 + Vector3.UP * 0.05
		respingo.global_position = chao
		if is_instance_valid(poca):
			poca.global_position = chao + Vector3.UP * 0.01
			var k := clampf(t / 0.8, 0.0, 1.0)
			poca.scale = Vector3(lerpf(0.05, 1.0, k), 1.0, lerpf(0.05, 1.0, k))
		tique -= get_physics_process_delta_time()
		if tique <= 0.0:
			tique = VOMITO_TIQUE
			_acido_no_jogador(frente)
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	jorro.emitting = false
	respingo.emitting = false
	if is_instance_valid(chiado):
		var tw_som := chiado.create_tween()
		tw_som.tween_property(chiado, "volume_db", -40.0, 0.5)
		tw_som.tween_callback(chiado.queue_free)
	jorro.get_tree().create_timer(1.2).timeout.connect(jorro.queue_free)
	respingo.get_tree().create_timer(1.0).timeout.connect(respingo.queue_free)
	if is_instance_valid(poca):
		var tw := poca.create_tween()
		tw.tween_interval(1.2)
		tw.tween_property(poca, "scale", Vector3(0.05, 1.0, 0.05), 1.2)
		tw.tween_callback(poca.queue_free)


## A poça verde que chia no chão (sem luz: a arena já tem as dela).
func _poca_de_acido(cena: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.75
	disco.bottom_radius = 0.75
	disco.height = 0.015
	disco.radial_segments = 24
	m.mesh = disco
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.3, 0.03, 0.82)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.emission_enabled = true
	mat.emission = VOMITO_COR
	mat.emission_energy_multiplier = 0.25
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cena.add_child(m)
	m.scale = Vector3(0.05, 1.0, 0.05)
	return m


func _acido_no_jogador(frente: Vector3) -> void:
	if not is_instance_valid(player) or _jogador_intocavel():
		return
	var d := player.global_position - global_position
	d.y = 0.0
	var adiante := d.dot(frente)
	var lado := absf(d.dot(frente.cross(Vector3.UP)))
	if adiante < VOMITO_ALCANCE.x or adiante > VOMITO_ALCANCE.y or lado > VOMITO_LARGURA:
		return
	if player.has_method("take_damage"):
		player.take_damage(VOMITO_DANO)


## Longe da voadora (o jogador colado nele): salta longe pra tras e ja' emenda.
func _salto_pra_tras() -> void:
	_comecar_golpe(&"correr")
	var frente := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	velocity = -frente * 7.5 + Vector3.UP * 7.0
	_rel_voadora = 0.9
	_som(som_voz, "res://assets/sounds/enemies/inimigo_1_voice_attack.mp3", 0.7)
	await get_tree().create_timer(0.35, false).timeout
	while is_inside_tree() and not dead and not is_on_floor():
		await get_tree().physics_frame
	if not is_inside_tree() or dead:
		return
	_rel_voadora = 0.0
	velocity = Vector3.ZERO
	GlobalUtils.shake_camera(0.25, 0.25)
	_ocupado = false
	_respiro = 0.0
	_golpe_voadora()


## Caiu da arena: some por SOME_NA_QUEDA s e volta caindo do alto, num ponto
## da arena perto do meio, com tremor na chegada.
func _voltar_pra_arena() -> void:
	_voltando = true
	_ocupado = true
	velocity = Vector3.ZERO
	visible = false
	await get_tree().create_timer(SOME_NA_QUEDA, false).timeout
	if not is_inside_tree() or dead:
		return
	var ang := randf() * TAU
	var ponto := _centro_arena + Vector3(cos(ang), 0.0, sin(ang)) * randf_range(2.0, 6.0)
	global_position = ponto + Vector3.UP * 14.0
	velocity = Vector3.DOWN * 4.0
	visible = true
	_clipe = &""
	_tocar(&"voadora", 0.05)
	_som(som_voz, "res://assets/sounds/igreja/grito_transformacao.ogg", 0.8)
	while is_inside_tree() and not dead and not is_on_floor():
		velocity.y -= GRAVIDADE * get_physics_process_delta_time()
		await get_tree().physics_frame
		if global_position.y < _chao_arena - 6.0:
			global_position = ponto + Vector3.UP * 3.0
	if not is_inside_tree() or dead:
		return
	GlobalUtils.shake_camera(0.5, 0.45)
	_som(som_impacto, "res://assets/sounds/igreja/cabecada.ogg", 0.6)
	_voltando = false
	_clipe = &""
	_tocar(&"rugido", 0.2)
	await _fim_do_golpe(0.9)


func _comecar_golpe(clipe: StringName) -> void:
	_ocupado = true
	velocity.x = 0.0
	velocity.z = 0.0
	som_passos.stop()
	_clipe = &""
	_tocar(clipe, 0.08)


func _golpe_vale() -> bool:
	return is_inside_tree() and not dead and _ocupado


func _fim_do_golpe(resto: float) -> void:
	await get_tree().create_timer(maxf(resto, 0.05), false).timeout
	if dead:
		return
	_ocupado = false
	_respiro = randf_range(RESPIRO_ENTRE_GOLPES.x, RESPIRO_ENTRE_GOLPES.y)


## Acerta se o jogador está no alcance e na frente dele. Devolve se acertou.
func _tentar_acertar(alcance: float, dano: int, recuo: float) -> bool:
	if not is_instance_valid(player) or _jogador_intocavel():
		return false
	var d := player.global_position - global_position
	d.y = 0.0
	if d.length() > alcance:
		return false
	var frente := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	if d.length() > 0.5 and frente.dot(d.normalized()) < 0.35:
		return false
	_som(som_impacto, "res://assets/sounds/igreja/cabecada.ogg", randf_range(0.85, 1.1))
	GlobalUtils.shake_camera(0.25, 0.3)
	GlobalUtils.vibrate_controller(null, 0.7, 0.6, 0.25)
	_empurrar(d.normalized() if d.length() > 0.01 else frente,
		recuo * (RECUO_NA_ARENA if _na_arena else 1.0))
	if player.has_method("take_damage"):
		player.take_damage(dano)
	return true


## Empurra o jogador pra trás, parando antes da parede (o tween ignora
## colisão — mesma conta do `enemy._acertar_player`).
func _empurrar(direcao: Vector3, metros: float) -> void:
	var destino: Vector3 = player.global_position + direcao * metros
	if player is PhysicsBody3D:
		var espaco := get_world_3d().direct_space_state
		var altura := Vector3(0, 1.0, 0)
		var consulta := PhysicsRayQueryParameters3D.create(player.global_position + altura,
			destino + altura, (player as PhysicsBody3D).collision_mask)
		consulta.exclude = [(player as PhysicsBody3D).get_rid(), get_rid()]
		var acerto := espaco.intersect_ray(consulta)
		if acerto:
			var livre := maxf(player.global_position.distance_to(acerto.position - altura) - 0.4, 0.0)
			destino = player.global_position + direcao * livre
	var tw := create_tween()
	tw.tween_property(player, "global_position", destino, 0.2).set_trans(Tween.TRANS_QUAD)


# ==============================================================================
# DANO
# ==============================================================================

## Apanhou 3 ou 4 golpes de cogblade (alterna): dá o passo pra trás e emenda o
## chute voador assim que estiver livre (pedido de 2026-12-04).
var _cogbladas := 0
var _limite_cogbladas := 4
var _revide_pendente := false

func take_damage(amount) -> void:
	if dead or not ativo or (_ocupado and _clipe == &"transformar"):
		return
	if _na_arena and get_meta("golpe_cogblade", false):
		_cogbladas += 1
		if _cogbladas >= _limite_cogbladas:
			_cogbladas = 0
			_limite_cogbladas = 3 if _limite_cogbladas == 4 else 4
			_revide_pendente = true
	var dano := int(amount)
	if not _na_arena:
		# na quadra ele aguenta tudo: a vida para no piso e quem resolve e' a arena
		var piso := int(ceil(max_health * PISO_NA_ESCOLA))
		current_health = maxi(piso, current_health - dano)
		if current_health <= piso:
			_acertos_no_piso += 1
			if _acertos_no_piso >= 3 and not _avisou_amuleto:
				_avisou_amuleto = true
				GlobalUtils.show_center_message("grizzolito_amuleto",
					tr("AVISO_GRIZZOLITO_AMULETO_PAD" if GlobalEvents.usando_controle
						else "AVISO_GRIZZOLITO_AMULETO_KEY"), 20, 5.0)
	else:
		current_health = maxi(0, current_health - dano)
	if is_instance_valid(player) and player.has_method("add_cogblade_power"):
		player.add_cogblade_power(float(dano), global_position + Vector3.UP * 1.4)
	if not som_dano.playing or randf() < 0.3:
		_som(som_dano, SONS_DANO[randi() % SONS_DANO.size()], randf_range(0.8, 1.05))
	_barra()
	if current_health <= 0 and _na_arena:
		if forma < 2:
			_transformar_em(forma + 1)
		else:
			_morrer()


## `forma_nova`: a barra só troca nome e máximo quando o inimigo muda, e na
## transformação o corpo é o mesmo — então ela é avisada.
func _barra(forma_nova: bool = false) -> void:
	var root := get_tree().root
	var ui := root.get_node_or_null("GlobalEnemyHealthUI")
	if ui == null:
		ui = load("res://scripts/ui/global_enemy_health.gd").new()
		ui.name = "GlobalEnemyHealthUI"
		root.add_child(ui)
	if forma_nova:
		ui.set("current_enemy", null)
	ui.show_health(self, tr(enemy_name), current_health, max_health)


func _morrer() -> void:
	dead = true
	ativo = false
	_ocupado = true
	som_passos.stop()
	_clipe = &""
	_tocar(&"morrer", 0.1)
	_som(som_voz, "res://assets/sounds/igreja/morte_monstro.ogg", 0.8)
	SaveManager.add_iron_rusks(12)
	Eventos.concluir(Eventos.CAP1_GRIZZOLITO_DERROTADO)
	died.emit()
	morreu.emit()
	set_collision_layer_value(3, false)


func _som(tocador: AudioStreamPlayer3D, caminho: String, tom: float) -> void:
	if tocador == null or not ResourceLoader.exists(caminho):
		return
	tocador.stream = load(caminho)
	tocador.pitch_scale = tom
	tocador.play()
