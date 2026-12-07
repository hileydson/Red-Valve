extends "res://scripts/enemies/criaturas/criatura.gd"

## BIZENTTY — a criatura do Capítulo 1. Um isópode do tamanho de um bezerro:
## couraça de placas sobrepostas, seis patas de espinho, asas de morcego nas
## costas e a cabeça presa numa GAIOLA de osso com uma luz azul dentro. Os
## anéis de ferro nas laterais da cabeça são de quem a prendeu, um dia.
##
## O CORPO MANDA NO JEITO DE LUTAR:
##   - seis patas = anda em TRIPÉ (três no chão, três no ar, alternando) e
##     corre em RAJADAS: dispara, para seco, vira a gaiola, dispara de novo;
##   - as patas da frente são PINÇAS: o golpe de perto é o beliscão duplo;
##   - as asas são curtas pra voar, mas dão o BOTE ALADO: zumbe, agacha e cai
##     em cima do Maycow, e a pancada do pouso corre pelo chão;
##   - a luz da gaiola é viva: ela abre a boca e cospe LARVAS DE LUZ, três
##     bolas azuis que perseguem um pouco;
##   - a couraça é a DEFESA: quando apanha muito ela se ENROLA numa bola de
##     placas (o tiro ricocheteia, quase não entra) e, enrolada, ROLA em cima
##     do Maycow;
##   - o agarrão é a MORDIDA da gaiola (rápido, como o do lekroso).
##
## Sangue: pinga da gaiola (a boca fica embaixo dela), das duas pinças e da
## ponta da cauda.

const AZUL := Color(0.32, 0.85, 1.0)

## As poses de ação. Eixos do modelo (ver `criatura_pose.gd`): +X esquerda,
## +Y cima, +Z frente. Girar em +X baixa o que aponta pra frente e LEVANTA o
## que aponta pra trás; em +Z levanta o lado esquerdo.
const POSES := {
	# o beliscão: pinças pra cima e pra frente, cabeça erguida
	"pinca_armar": {
		"pata_f1.L": [[EIXO_Z, 38.0], [EIXO_Y, -28.0]], "pata_f2.L": [[EIXO_X, -55.0]],
		"pata_f1.R": [[EIXO_Z, -38.0], [EIXO_Y, 28.0]], "pata_f2.R": [[EIXO_X, -55.0]],
		"cabeca": [[EIXO_X, -14.0]], "torax": [[EIXO_X, -10.0]],
		"_desloc": Vector3(0.0, 0.06, -0.08),
	},
	"pinca_fechar": {
		"pata_f1.L": [[EIXO_Z, 18.0], [EIXO_Y, -48.0]], "pata_f2.L": [[EIXO_X, -20.0], [EIXO_Y, -35.0]],
		"pata_f1.R": [[EIXO_Z, -18.0], [EIXO_Y, 48.0]], "pata_f2.R": [[EIXO_X, -20.0], [EIXO_Y, 35.0]],
		"cabeca": [[EIXO_X, 12.0]], "torax": [[EIXO_X, 8.0]],
		"_desloc": Vector3(0.0, -0.04, 0.18),
	},
	# agachada antes do bote, asas pra cima
	"agachar": {
		"asa_1.L": [[EIXO_Z, 25.0]], "asa_1.R": [[EIXO_Z, -25.0]],
		"pata_f1.L": [[EIXO_Z, 20.0]], "pata_f1.R": [[EIXO_Z, -20.0]],
		"pata_m1.L": [[EIXO_Z, 22.0]], "pata_m1.R": [[EIXO_Z, -22.0]],
		"pata_t1.L": [[EIXO_Z, 22.0]], "pata_t1.R": [[EIXO_Z, -22.0]],
		"cabeca": [[EIXO_X, 10.0]],
		"_desloc": Vector3(0.0, -0.18, 0.0),
	},
	# no ar: patas encolhidas, pinças abertas pra frente
	"voo": {
		"pata_f1.L": [[EIXO_Y, -35.0], [EIXO_Z, 25.0]], "pata_f1.R": [[EIXO_Y, 35.0], [EIXO_Z, -25.0]],
		"pata_f2.L": [[EIXO_X, -45.0]], "pata_f2.R": [[EIXO_X, -45.0]],
		"pata_m1.L": [[EIXO_Z, 35.0]], "pata_m1.R": [[EIXO_Z, -35.0]],
		"pata_t1.L": [[EIXO_Z, 35.0], [EIXO_Y, 25.0]], "pata_t1.R": [[EIXO_Z, -35.0], [EIXO_Y, -25.0]],
		"abdomen_1": [[EIXO_X, -8.0]], "abdomen_2": [[EIXO_X, -12.0]],
	},
	# a gaiola cospe: cabeça pra cima e pra trás, tronco erguido
	"cuspir": {
		"cabeca": [[EIXO_X, -30.0]], "torax": [[EIXO_X, -16.0]],
		"pata_f1.L": [[EIXO_Z, 22.0]], "pata_f1.R": [[EIXO_Z, -22.0]],
		"asa_1.L": [[EIXO_Z, 18.0]], "asa_1.R": [[EIXO_Z, -18.0]],
		"_desloc": Vector3(0.0, 0.1, 0.0),
	},
	# enrolada: a couraça fecha em bola
	"bola": {
		"cabeca": [[EIXO_X, 62.0]], "torax": [[EIXO_X, 22.0]],
		"abdomen_1": [[EIXO_X, -48.0]], "abdomen_2": [[EIXO_X, -70.0]],
		"asa_1.L": [[EIXO_Z, -70.0], [EIXO_Y, 40.0]], "asa_1.R": [[EIXO_Z, 70.0], [EIXO_Y, -40.0]],
		"asa_2.L": [[EIXO_Z, -40.0]], "asa_2.R": [[EIXO_Z, 40.0]],
		"pata_f1.L": [[EIXO_Z, 50.0], [EIXO_Y, 30.0]], "pata_f1.R": [[EIXO_Z, -50.0], [EIXO_Y, -30.0]],
		"pata_m1.L": [[EIXO_Z, 55.0]], "pata_m1.R": [[EIXO_Z, -55.0]],
		"pata_t1.L": [[EIXO_Z, 55.0], [EIXO_Y, -25.0]], "pata_t1.R": [[EIXO_Z, -55.0], [EIXO_Y, 25.0]],
		"pata_f2.L": [[EIXO_Z, -60.0]], "pata_f2.R": [[EIXO_Z, 60.0]],
		"pata_m2.L": [[EIXO_Z, -70.0]], "pata_m2.R": [[EIXO_Z, 70.0]],
		"pata_t2.L": [[EIXO_Z, -70.0]], "pata_t2.R": [[EIXO_Z, 70.0]],
		"_desloc": Vector3(0.0, -0.12, 0.0),
	},
	# o agarrão: a gaiola vai pra frente, pinças fecham dos lados
	"agarrao": {
		"cabeca": [[EIXO_X, -20.0]], "torax": [[EIXO_X, -24.0]],
		"pata_f1.L": [[EIXO_Z, 30.0], [EIXO_Y, -40.0]], "pata_f1.R": [[EIXO_Z, -30.0], [EIXO_Y, 40.0]],
		"pata_f2.L": [[EIXO_X, -40.0], [EIXO_Y, -30.0]], "pata_f2.R": [[EIXO_X, -40.0], [EIXO_Y, 30.0]],
		"asa_1.L": [[EIXO_Z, 30.0]], "asa_1.R": [[EIXO_Z, -30.0]],
		"_desloc": Vector3(0.0, 0.22, 0.12),
	},
	"dano": {
		"cabeca": [[EIXO_X, -20.0], [EIXO_Y, 14.0]], "torax": [[EIXO_X, -12.0]],
		"abdomen_2": [[EIXO_X, 18.0]],
		"asa_1.L": [[EIXO_Z, 30.0]], "asa_1.R": [[EIXO_Z, -30.0]],
		"_desloc": Vector3(0.0, 0.04, -0.12),
	},
	# de costas pro chão, patas encolhendo
	"morte": {
		"cabeca": [[EIXO_X, 30.0]], "abdomen_2": [[EIXO_X, -25.0]],
		"pata_f1.L": [[EIXO_Z, 55.0]], "pata_f1.R": [[EIXO_Z, -55.0]],
		"pata_m1.L": [[EIXO_Z, 60.0]], "pata_m1.R": [[EIXO_Z, -60.0]],
		"pata_t1.L": [[EIXO_Z, 60.0]], "pata_t1.R": [[EIXO_Z, -60.0]],
		"pata_f2.L": [[EIXO_Z, -55.0]], "pata_f2.R": [[EIXO_Z, 55.0]],
		"pata_m2.L": [[EIXO_Z, -65.0]], "pata_m2.R": [[EIXO_Z, 65.0]],
		"pata_t2.L": [[EIXO_Z, -65.0]], "pata_t2.R": [[EIXO_Z, 65.0]],
		"asa_1.L": [[EIXO_Z, -45.0]], "asa_1.R": [[EIXO_Z, 45.0]],
		"_desloc": Vector3(0.0, -0.3, 0.0),
	},
}

## Patas: [coxa, canela, lado (+1 esquerda), fase do tripé].
const PATAS := [
	["pata_f1.L", "pata_f2.L", 1.0, 0.0], ["pata_m1.R", "pata_m2.R", -1.0, 0.0], ["pata_t1.L", "pata_t2.L", 1.0, 0.0],
	["pata_f1.R", "pata_f2.R", -1.0, 0.5], ["pata_m1.L", "pata_m2.L", 1.0, 0.5], ["pata_t1.R", "pata_t2.R", -1.0, 0.5],
]

var _rajada := 0.0
var _pausa := 0.0
var _enrolada := false
var _rolando := false
var _giro_bola := 0.0
var _zumbido: AudioStreamPlayer3D
var _tremor_cabeca := 0.0
var _cabeca_alvo := 0.0
var _cabeca_yaw := 0.0
var _relogio_tique := 0.0
var _apanhou := 0.0


func _cfg() -> Dictionary:
	return {
		"nome": "BIZENTTY_NOME",
		"modelo": "res://assets/3d_model/enemies/bizentty/bizentty_rig.glb",
		"escala": 1.0,
		"altura": 1.0,
		"tiros": 12,
		# a calma (2026-12-05, ver `criatura.gd`): bate menos, mais fraco, e
		# ronda o Maycow entre um golpe e outro
		"forca": 0.6, "ritmo": 1.5, "respiro": Vector2(2.5, 4.5), "dano_agarrao": 0.6,
		"rusks": 9,
		# os golpes que pulam (o bote alado e o recuo): fora em lugar fechado
		# (`criatura.modo_cauteloso`, o inferno 5)
		"pulos": ["bote", "recuo"],
		"capsula": Vector2(0.55, 1.15),
		"cor": AZUL,
		"agarrao": "mordida",
		"andar": 1.7,
		"correr": 5.2,
		"passada": 0.85,
		"zona_padrao": "torax",
		# [osso, ponta, raio, multiplicador, tranco]
		"zonas": {
			"cabeca": ["cabeca", Vector3(0.0, 0.03, 0.42), 0.22, 1.8, 20.0],
			"torax": ["torax", "cabeca", 0.32, 1.0, 10.0],
			"abdomen": ["abdomen_1", "abdomen_2", 0.36, 0.9, 10.0],
			"cauda": ["abdomen_2", Vector3(0.0, -0.16, -0.5), 0.26, 0.9, 16.0],
			"asa_l": ["asa_1.L", "asa_2.L", 0.12, 0.5, 26.0],
			"asa_r": ["asa_1.R", "asa_2.R", 0.12, 0.5, 26.0],
			"pinca_l": ["pata_f1.L", "pata_f2.L", 0.08, 0.6, 30.0],
			"pinca_r": ["pata_f1.R", "pata_f2.R", 0.08, 0.6, 30.0],
		},
		# [osso, deslocamento (m, espaço do modelo, a partir da cabeça do osso), força]
		"gotas": [
			["cabeca", Vector3(0.0, -0.2, 0.3), 0.55],
			["pata_f2.L", Vector3(0.09, -0.46, 0.13), 0.35],
			["pata_f2.R", Vector3(-0.09, -0.46, 0.13), 0.35],
			["abdomen_2", Vector3(0.0, -0.14, -0.46), 0.3],
		],
		"pele": {
			"balanco": 0.035, "ritmo": 2.4, "onda": 3.2, "metal": 0.35,
			"brilho_cor": AZUL, "brilho_limiar": 0.9, "borda_cor": AZUL,
		},
		"voz": "res://assets/sounds/criaturas/bizentty/bizentty_",
		"sons": "res://assets/sounds/criaturas/bizentty/",
		"vozes": {"grito": 2, "ataque": 3, "dor": 3, "ronco": 3, "morte": 1},
		"acompanhar": PackedStringArray(["cabeca"]),
	}


func _ready() -> void:
	super._ready()
	agarrao_rapido = true
	_giro_taxa = 8.0
	_aceleracao = 14.0
	_brilho_alvo = 0.0
	_espera = {"pinca": 0.0, "bote": _agora() + 2.0, "larvas": _agora() + 4.0, "couraca": _agora() + 6.0, "recuo": _agora() + 4.0,
		"agarrar": _agora() + 3.0}


func _distancia_ideal() -> float:
	return 6.0


func _interrompiveis() -> Array:
	return ["larvas", "pinca"]


# ============================================================ cérebro

func _corpo_a_corpo() -> Array:
	return ["pinca", "agarrar"]


func _escolher(d: float) -> String:
	if _seguidos >= 2 and _pode("recuo"):
		return "recuo"
	if d < 2.0 and _pode("agarrar") and _rng.randf() < 0.35:
		return "agarrar"
	if d < 2.6 and _pode("pinca"):
		return "pinca"
	if d > 3.5 and d < 11.0 and _pode("bote") and _rng.randf() < 0.6:
		return "bote"
	if d > 4.5 and d < 18.0 and _pode("larvas"):
		return "larvas"
	return ""


## Corre em RAJADAS: dispara, para seco, vira a gaiola, dispara de novo.
func _aproximar(d: float, delta: float) -> void:
	if _pausa > 0.0:
		_pausa -= delta
		_vel_desejada = Vector3.ZERO
		return
	_rajada -= delta
	if _rajada <= 0.0:
		_rajada = _rng.randf_range(0.7, 1.4)
		_pausa = _rng.randf_range(0.25, 0.6)
		_cabeca_alvo = _rng.randf_range(-25.0, 25.0)
		som("tique", -6.0)
		return
	if d > 2.0:
		# chega em zigue-zague: rajada torta, não em linha reta
		var p := _direcao_para(player.global_position)
		var lado := Vector3(-p.z, 0.0, p.x) * _lado * 0.45
		if _rng.randf() < 0.02:
			_lado = -_lado
		_vel_desejada = (p + lado).normalized() * (_vel_correr() if d > 4.0 else _vel_andar() * 1.4)
	else:
		_vel_desejada = Vector3.ZERO


func _filtrar_dano(_zona: String, quanto: int) -> int:
	if _enrolada:
		# a bala bate na couraça e espirra faísca
		var onde := global_position + Vector3.UP * 0.6
		Magia.estouro(get_tree().current_scene, onde + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.2, 0.3),
			_rng.randf_range(-0.4, 0.4)), Color(1.0, 0.9, 0.6), Color(1.0, 0.5, 0.1, 0.0), 10, 0.4)
		som("carapaca", -4.0, _rng.randf_range(0.9, 1.3))
		return int(ceil(quanto * 0.15))
	return quanto


func _ao_levar_dano(_zona: String, quanto: int) -> void:
	_apanhou += quanto
	# apanhou bastante em pouco tempo: fecha a couraça (se não estiver no ar)
	if _apanhou >= max_health * 0.22 and _pode("couraca") and _acao != "bote" and _acao != "couraca":
		_apanhou = 0.0
		_interromper()
		_fazer("couraca")


func _physics_process(delta: float) -> void:
	_apanhou = maxf(0.0, _apanhou - delta * max_health * 0.05)
	super._physics_process(delta)


# ============================================================ ações

func _acao_pinca() -> void:
	falar("ataque")
	for golpe in 2:
		_olhar_para = player.global_position if is_instance_valid(player) else _olhar_para
		_pose("pinca_armar", 0.12)
		som("pinca", -2.0, 0.8)
		if not await _ate(0.32 if golpe == 0 else 0.22):
			return
		_vel_desejada = _para_jogador() * 4.5
		_pose("pinca_fechar", 0.06)
		_vento(1.3)
		if not await _ate(0.1):
			return
		_vel_desejada = Vector3.ZERO
		if _acertar(2.6, 60.0, 11, 1.8):
			som("pinca", 2.0, 1.15)
		if not await _ate(0.22):
			return
	_soltar_poses(0.2)
	_recarregar("pinca", 1.6)
	await _ate(0.3)


func _acao_bote() -> void:
	if not is_instance_valid(player):
		return
	_vel_desejada = Vector3.ZERO
	_pose("agachar", 0.25)
	_zumbir(true)
	falar("grito")
	if not await _ate(0.55):
		_zumbir(false)
		return
	var alvo := player.global_position + _para_jogador() * -0.9
	var chao := _no_chao(alvo)
	if chao == Vector3.INF:
		_zumbir(false)
		_recarregar("bote", 3.0)
		return
	_pose("voo", 0.12)
	var dist := _dist_xz(global_position, chao)
	var ok := await _saltar(chao, clampf(0.35 + dist * 0.06, 0.45, 0.95), 1.6 + dist * 0.12)
	_zumbir(false)
	if not ok:
		return
	_pose("agachar", 0.06)
	Poderes.som_3d(self, SOM_POUSO, 2.0, 0.8)
	_tremer(0.8)
	Magia.anel(get_tree().current_scene, global_position, 3.6, _f(9), AZUL, 0.45)
	_acertar(1.9, 120.0, 12, 2.6, 0.4)
	_recarregar("bote", 6.0)
	await _ate(0.5)


func _acao_larvas() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("cuspir", 0.3)
	_brilho_alvo = 2.6
	som("larva", 0.0, 1.0)
	if not await _ate(0.8):
		return
	for i in 3:
		if not is_instance_valid(player):
			break
		var de: Vector3 = pose.mundo.get("cabeca", global_position + Vector3.UP * 0.9) as Vector3
		de += -global_basis.z * 0.5 + Vector3.UP * 0.1
		Magia.projetil(get_tree().current_scene, de, player, AZUL, 9.0 + i, _f(9), 1.1, 0.2, 0.0)
		falar("ataque", -3.0)
		_brilho = 3.5
		if not await _ate(0.32):
			return
	_brilho_alvo = 0.0
	_recarregar("larvas", 7.0)
	await _ate(0.45)


func _acao_couraca() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("bola", 0.22)
	som("carapaca", 0.0, 0.7)
	falar("dor")
	_enrolada = true
	if not await _ate(_rng.randf_range(1.6, 2.4)):
		_desenrolar()
		return
	# enrolada, rola em cima dele
	if is_instance_valid(player) and _dist_jogador() < 16.0:
		_rolando = true
		_segura_beirada = true
		var dir := _para_jogador()
		var rolo := som("rolar", 0.0, 1.0)
		var t := 0.0
		var acertou := false
		while t < 1.5:
			if not await _ate(0.0):
				if is_instance_valid(rolo):
					rolo.queue_free()
				_desenrolar()
				return
			var dt := get_physics_process_delta_time()
			t += dt
			# vira um pouco atrás dele no começo
			if t < 0.4 and is_instance_valid(player):
				dir = dir.slerp(_para_jogador(), dt * 3.0).normalized()
			_vel_desejada = dir * 9.0
			_olhar_para = global_position + dir
			if not acertou and _dist_jogador() < 1.4:
				acertou = true
				Poderes.ferir(player, _f(14), global_position, 4.5, 0.8, 1.0)
				som("carapaca", 3.0, 0.6)
				_tremer(0.9)
			if is_on_wall():
				_tremer(0.6)
				som("carapaca", 2.0, 0.5)
				break
		if is_instance_valid(rolo):
			rolo.queue_free()
	_desenrolar()
	_vel_desejada = Vector3.ZERO
	_recarregar("couraca", 12.0)
	await _ate(0.6)


func _desenrolar() -> void:
	_enrolada = false
	_rolando = false
	_giro_bola = 0.0
	if modelo:
		modelo.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * _escala), Vector3.ZERO)


## Salta pra trás de asas abertas e, lá de longe, cospe as larvas.
func _acao_recuo() -> void:
	var dir := -_para_jogador()
	var lado := Vector3(-dir.z, 0.0, dir.x) * _rng.randf_range(-0.6, 0.6)
	var ate := _no_chao(global_position + (dir + lado).normalized() * _rng.randf_range(4.5, 6.5))
	_recarregar("recuo", 7.0)
	if ate == Vector3.INF or not _chao_a_frente((dir + lado).normalized(), 2.0):
		return
	_pose("agachar", 0.12)
	_zumbir(true)
	falar("grito", -4.0)
	if not await _ate(0.2):
		_zumbir(false)
		return
	_pose("voo", 0.1)
	var ok := await _saltar(ate, 0.55, 1.4)
	_zumbir(false)
	if not ok:
		return
	Poderes.som_3d(self, SOM_POUSO, -2.0, 1.1)
	_soltar_poses(0.2)
	if _pode("larvas") or _rng.randf() < 0.5:
		_espera["larvas"] = 0.0
		await _acao_larvas()


func _acao_agarrar() -> void:
	_pose("agarrao", 0.1)
	_vel_desejada = _para_jogador() * 5.0
	falar("ataque")
	if not await _ate(0.18):
		return
	_vel_desejada = Vector3.ZERO
	if not _tentar_agarrar():
		_acertar(2.2, 50.0, 8, 1.2)
	_recarregar("agarrar", 9.0)
	await _ate(0.4)


func _limpar_acao() -> void:
	_zumbir(false)
	_desenrolar()


func _zumbir(liga: bool) -> void:
	if liga:
		if not is_instance_valid(_zumbido):
			_zumbido = Poderes.som_3d(self, "res://assets/sounds/criaturas/bizentty/zumbido_asas.ogg", 0.0, 1.0, true)
	elif is_instance_valid(_zumbido):
		_zumbido.queue_free()
		_zumbido = null


# ============================================================ corpo

func _process(delta: float) -> void:
	super._process(delta)
	if _rolando and modelo:
		_giro_bola += delta * _vel_plana / 0.5
		var c := Vector3(0.0, 0.55, 0.0)
		var b := Basis(Vector3.RIGHT, -_giro_bola) * Basis(Vector3.UP, PI).scaled(Vector3.ONE * _escala)
		modelo.transform = Transform3D(b, c - Basis(Vector3.RIGHT, -_giro_bola) * c)


func _posar(pn: Node, dt: float) -> void:
	var p := pn as Pose
	_tp += dt
	var acao := _peso_acao()
	var livre := 1.0 - acao
	var anda := clampf(_vel_plana / 2.2, 0.0, 1.0) * livre
	var voando := _peso_pose("voo")

	# respiração e o tique de inseto: a gaiola vira aos trancos
	_relogio_tique -= dt
	if _relogio_tique <= 0.0:
		_relogio_tique = _rng.randf_range(0.6, 2.2)
		_cabeca_alvo = _rng.randf_range(-22.0, 22.0)
	_cabeca_yaw = move_toward(_cabeca_yaw, _cabeca_alvo, dt * 240.0)
	var resp := sin(_tp * 2.4)
	p.g("cabeca", EIXO_Y, _cabeca_yaw * livre)
	p.g("cabeca", EIXO_X, (resp * 2.5 + sin(_tp * 17.0) * 0.8) * livre)
	p.g("abdomen_1", EIXO_X, resp * 2.0 * livre)
	p.g("abdomen_2", EIXO_X, resp * 3.5 * livre)

	# asas: recolhidas pra trás no chão, zumbindo no voo e no bote
	var zumbe := maxf(voando, _peso_pose("agachar"))
	var dobra := (1.0 - zumbe) * (0.55 + 0.25 * anda)
	var bate := sin(_tp * 55.0) * 22.0 * zumbe
	for s in [1.0, -1.0]:
		var lado := ".L" if s > 0.0 else ".R"
		p.g("asa_1" + lado, EIXO_Z, s * (-50.0 * dobra + bate + sin(_tp * 1.7) * 4.0 * livre))
		p.g("asa_1" + lado, EIXO_Y, s * 40.0 * dobra)
		p.g("asa_2" + lado, EIXO_Z, s * (-30.0 * dobra + bate * 0.6))

	# as seis patas em tripé
	var amp_sweep := 26.0 * anda
	var amp_lift := 24.0 * anda
	for perna in PATAS:
		var s: float = perna[2]
		var fase := _passo_fase + float(perna[3])
		var sweep := -cos(fase * TAU) * amp_sweep
		var lift := maxf(0.0, sin(fase * TAU)) * amp_lift
		# parada, as patas se ajeitam de leve, uma de cada vez
		var ajeita := sin(_tp * 1.3 + float(perna[3]) * 7.0 + s) * 3.0 * livre * (1.0 - anda)
		p.g(String(perna[0]), EIXO_Y, -s * sweep)
		p.g(String(perna[0]), EIXO_Z, s * (lift + ajeita))
		p.g(String(perna[1]), EIXO_Z, -s * lift * 0.55)

	# o corpo balança no passo (o tripé empurra pros lados)
	p.d("root", Vector3(0.0, absf(sin(_passo_fase * TAU * 2.0)) * 0.025 * anda, 0.0))
	p.g("torax", EIXO_Z, sin(_passo_fase * TAU) * 3.0 * anda)
	p.g("torax", EIXO_X, -6.0 * anda)

	_aplicar_poses(p, POSES, dt)
