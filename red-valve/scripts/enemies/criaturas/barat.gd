extends "res://scripts/enemies/criaturas/criatura.gd"

## BARAT — a criatura do Capítulo 3 (a mata e o cemitério). Uma bola de
## vinhas de espinho do tamanho de um armário, com carne e olhos por dentro,
## um rosto de UM olho só e a boca aberta na frente. Embaixo, uma cintura fina
## de carne e SEIS patas de aranha. O braço direito segura um CUTELO enferrujado,
## o esquerdo é garra; correntes penduradas balançam em volta da cintura.
##
## O CORPO MANDA NO JEITO DE LUTAR:
##   - patas de aranha = anda em tripé, devagar e balançando a bola lá em cima;
##   - as vinhas são vivas: o CHICOTE é a bola girando e as vinhas de espinho
##     varrendo tudo em volta (quem estiver perto leva);
##   - o cutelo é a CUTELADA de cima, pesada, e a garra emenda;
##   - ela manda a mata pra cima do Maycow: a fileira de ESPINHOS que rompe o
##     chão até ele, e as SEMENTES que cospe em arco e que brotam espinho onde
##     caem;
##   - o TELETRANSPORTE é pela terra: ela se enterra, a terra corre por baixo
##     e ela sai do chão do lado dele, com um anel de espinhos;
##   - DEFESA: a GAIOLA de espinhos — as vinhas fecham, apertam e acendem; o
##     tiro entra pouco e cada bala devolve espinho em quem atirou;
##   - o agarrão: as vinhas pegam o Maycow e jogam longe (arremesso).
##
## Sangue: escorre da boca, do cutelo, da garra e das correntes.

const VERDE := Color(0.45, 0.75, 0.2)
const ESPINHO := Color(0.32, 0.22, 0.14)

const POSES := {
	"cutelo_armar": {
		"braco.R": [[EIXO_Z, -95.0], [EIXO_Y, 15.0]], "antebraco.R": [[EIXO_X, -40.0]],
		"orbe": [[EIXO_X, -18.0], [EIXO_Y, -15.0]], "cintura": [[EIXO_X, -8.0]],
		"_desloc": Vector3(0.0, 0.08, -0.1),
	},
	"cutelo_fechar": {
		"braco.R": [[EIXO_Z, -10.0], [EIXO_Y, 50.0]], "antebraco.R": [[EIXO_X, 40.0]],
		"orbe": [[EIXO_X, 25.0], [EIXO_Y, 10.0]], "cintura": [[EIXO_X, 15.0]],
		"_desloc": Vector3(0.0, -0.25, 0.3),
	},
	"garra_armar": {
		"braco.L": [[EIXO_Z, 70.0], [EIXO_Y, 30.0]], "antebraco.L": [[EIXO_X, -30.0]],
		"orbe": [[EIXO_Y, 18.0]],
	},
	"garra_fechar": {
		"braco.L": [[EIXO_Z, 10.0], [EIXO_Y, -60.0]], "antebraco.L": [[EIXO_Y, -30.0]],
		"orbe": [[EIXO_Y, -20.0], [EIXO_X, 15.0]],
		"_desloc": Vector3(0.0, -0.1, 0.2),
	},
	# o chicote: agacha e a bola gira (a vinha varre), os braços abertos
	"chicote": {
		"braco.R": [[EIXO_Z, -45.0]], "braco.L": [[EIXO_Z, 45.0]],
		"orbe": [[EIXO_X, 12.0]],
		"_desloc": Vector3(0.0, -0.2, 0.0),
	},
	"cuspir": {
		"orbe": [[EIXO_X, -28.0]], "rosto": [[EIXO_X, -15.0]], "cintura": [[EIXO_X, -12.0]],
		"braco.R": [[EIXO_Z, 20.0]], "braco.L": [[EIXO_Z, -20.0]],
		"_desloc": Vector3(0.0, 0.1, -0.05),
	},
	"espinhos": {
		"orbe": [[EIXO_X, 30.0]], "cintura": [[EIXO_X, 18.0]],
		"braco.R": [[EIXO_Z, 30.0], [EIXO_Y, 40.0]], "braco.L": [[EIXO_Z, -30.0], [EIXO_Y, -40.0]],
		"pata_f1.L": [[EIXO_Z, 30.0]], "pata_f1.R": [[EIXO_Z, -30.0]],
		"_desloc": Vector3(0.0, -0.25, 0.1),
	},
	"enterrar": {
		"pata_f1.L": [[EIXO_Z, 55.0]], "pata_f1.R": [[EIXO_Z, -55.0]],
		"pata_m1.L": [[EIXO_Z, 55.0]], "pata_m1.R": [[EIXO_Z, -55.0]],
		"pata_t1.L": [[EIXO_Z, 55.0]], "pata_t1.R": [[EIXO_Z, -55.0]],
		"orbe": [[EIXO_X, 20.0]],
		"_desloc": Vector3(0.0, -0.7, 0.0),
	},
	"gaiola": {
		"braco.R": [[EIXO_Y, 55.0], [EIXO_Z, 25.0]], "braco.L": [[EIXO_Y, -55.0], [EIXO_Z, -25.0]],
		"orbe": [[EIXO_X, 15.0]], "rosto": [[EIXO_X, 20.0]],
		"_desloc": Vector3(0.0, -0.3, 0.0),
	},
	"agarrao": {
		"braco.R": [[EIXO_Y, 70.0]], "braco.L": [[EIXO_Y, -70.0]],
		"orbe": [[EIXO_X, 25.0]], "cintura": [[EIXO_X, 12.0]],
		"_desloc": Vector3(0.0, -0.1, 0.25),
	},
	"dano": {
		"orbe": [[EIXO_X, -22.0], [EIXO_Z, 10.0]], "cintura": [[EIXO_X, -10.0]],
		"braco.R": [[EIXO_Z, 25.0]], "braco.L": [[EIXO_Z, -25.0]],
		"_desloc": Vector3(0.0, 0.05, -0.15),
	},
	"morte": {
		"orbe": [[EIXO_X, 45.0], [EIXO_Z, 20.0]], "cintura": [[EIXO_X, 30.0]],
		"pata_f1.L": [[EIXO_Z, 60.0]], "pata_f1.R": [[EIXO_Z, -60.0]],
		"pata_m1.L": [[EIXO_Z, 65.0]], "pata_m1.R": [[EIXO_Z, -65.0]],
		"pata_t1.L": [[EIXO_Z, 60.0]], "pata_t1.R": [[EIXO_Z, -60.0]],
		"pata_f2.L": [[EIXO_Z, -60.0]], "pata_f2.R": [[EIXO_Z, 60.0]],
		"pata_m2.L": [[EIXO_Z, -70.0]], "pata_m2.R": [[EIXO_Z, 70.0]],
		"pata_t2.L": [[EIXO_Z, -60.0]], "pata_t2.R": [[EIXO_Z, 60.0]],
		"braco.R": [[EIXO_Z, 40.0]], "braco.L": [[EIXO_Z, -40.0]],
		"_desloc": Vector3(0.0, -0.55, 0.2),
	},
}

const PATAS := [
	["pata_f1.L", "pata_f2.L", 1.0, 0.0], ["pata_m1.R", "pata_m2.R", -1.0, 0.0], ["pata_t1.L", "pata_t2.L", 1.0, 0.0],
	["pata_f1.R", "pata_f2.R", -1.0, 0.5], ["pata_m1.L", "pata_m2.L", 1.0, 0.5], ["pata_t1.R", "pata_t2.R", -1.0, 0.5],
]

var _gaiola := false
var _giro_orbe := 0.0
var _apanhou := 0.0


func _cfg() -> Dictionary:
	return {
		"nome": "BARAT_NOME",
		"modelo": "res://assets/3d_model/enemies/barat/barat_rig.glb",
		"escala": 1.0,
		"altura": 1.9,
		"tiros": 14,
		# a calma (2026-12-05, ver `criatura.gd`): bate menos, mais fraco, e
		# ronda o Maycow entre um golpe e outro
		"forca": 0.45, "ritmo": 1.7, "respiro": Vector2(3.5, 6.0), "dano_agarrao": 0.5,
		"rusks": 14,
		"capsula": Vector2(0.65, 2.0),
		"cor": VERDE,
		"agarrao": "arremesso",
		"andar": 1.3,
		"correr": 2.9,
		"passada": 1.1,
		"zona_padrao": "orbe",
		"zonas": {
			"rosto": ["rosto", "orbe", 0.24, 1.8, 18.0],
			"orbe": ["orbe", Vector3(0.0, 0.75, 0.05), 0.5, 1.0, 8.0],
			"cintura": ["cintura", "orbe", 0.17, 1.1, 12.0],
			"pelve": ["pelve", "cintura", 0.2, 0.9, 10.0],
			"braco_r": ["braco.R", "antebraco.R", 0.09, 0.7, 24.0],
			"braco_l": ["braco.L", "antebraco.L", 0.09, 0.7, 24.0],
			"pata_fl": ["pata_f1.L", "pata_f2.L", 0.07, 0.6, 26.0],
			"pata_fr": ["pata_f1.R", "pata_f2.R", 0.07, 0.6, 26.0],
			"pata_ml": ["pata_m1.L", "pata_m2.L", 0.07, 0.6, 26.0],
			"pata_mr": ["pata_m1.R", "pata_m2.R", 0.07, 0.6, 26.0],
			"pata_tl": ["pata_t1.L", "pata_t2.L", 0.07, 0.6, 26.0],
			"pata_tr": ["pata_t1.R", "pata_t2.R", 0.07, 0.6, 26.0],
		},
		"gotas": [
			["rosto", Vector3(0.0, -0.16, 0.4), 0.6],
			["cutelo.R", Vector3(-0.47, -0.33, -0.07), 0.5],
			["garra.L", Vector3(0.07, -0.13, 0.07), 0.35],
			["cintura", Vector3(0.32, -0.15, 0.1), 0.3],
			["cintura", Vector3(-0.3, -0.15, 0.1), 0.3],
		],
		"pele": {
			"balanco": 0.07, "ritmo": 1.1, "onda": 2.0, "metal": 0.1,
			"brilho_cor": Color(0.85, 0.25, 0.25), "brilho_limiar": 0.88, "borda_cor": VERDE,
		},
		"voz": "res://assets/sounds/criaturas/barat/barat_",
		"sons": "res://assets/sounds/criaturas/barat/",
		"vozes": {"grito": 3, "ataque": 3, "dor": 3, "ronco": 3, "morte": 1},
		"acompanhar": PackedStringArray(["rosto"]),
	}


func _ready() -> void:
	super._ready()
	_giro_taxa = 4.0
	_aceleracao = 6.0
	_espera = {"cutelada": 0.0, "chicote": _agora() + 2.0, "espinhos": _agora() + 3.0,
		"sementes": _agora() + 6.0, "enterrar": _agora() + 8.0, "gaiola": _agora() + 5.0,
		"agarrar": _agora() + 4.0}


func _distancia_ideal() -> float:
	return 3.2


func _interrompiveis() -> Array:
	return ["sementes", "cutelada"]


func _corpo_a_corpo() -> Array:
	return ["cutelada", "chicote", "agarrar"]


func _escolher(d: float) -> String:
	if _seguidos >= 2:
		if _pode("enterrar") and _rng.randf() < 0.5:
			return "enterrar"
		if _pode("espinhos"):
			return "espinhos"
		if _pode("gaiola"):
			return "gaiola"
	if d < 2.2 and _pode("agarrar") and _rng.randf() < 0.3:
		return "agarrar"
	if d < 3.8 and _pode("cutelada") and _rng.randf() < 0.6:
		return "cutelada"
	if d < 4.2 and _pode("chicote"):
		return "chicote"
	if d > 12.0 and d < 30.0 and _pode("enterrar"):
		return "enterrar"
	if d > 4.5 and d < 18.0 and _pode("espinhos"):
		return "espinhos"
	if d > 6.0 and d < 20.0 and _pode("sementes"):
		return "sementes"
	return ""


func _filtrar_dano(zona: String, quanto: int) -> int:
	if _gaiola:
		var onde := _centro_da_zona(zona)
		Magia.estouro(get_tree().current_scene, onde, VERDE.lightened(0.3), Color(0.2, 0.3, 0.05, 0.0), 8, 0.4)
		# o espinho volta em quem atirou
		if is_instance_valid(player) and _rng.randf() < 0.5:
			Poderes.ferir(player, 2, global_position, 0.0, 0.0, 0.3)
		return int(ceil(quanto * 0.35))
	return quanto


func _ao_levar_dano(_zona: String, quanto: int) -> void:
	_apanhou += quanto
	if _apanhou >= max_health * 0.15 and _acao == "" and _pode("gaiola"):
		_apanhou = 0.0
		_fazer("gaiola")


func _physics_process(delta: float) -> void:
	_apanhou = maxf(0.0, _apanhou - delta * max_health * 0.04)
	super._physics_process(delta)


# ============================================================ ações

func _acao_cutelada() -> void:
	falar("ataque")
	_pose("cutelo_armar", 0.25)
	som("vinhas", -4.0)
	if not await _ate(0.55):
		return
	_vel_desejada = _para_jogador() * 3.5
	_pose("cutelo_fechar", 0.08)
	_vento(0.7)
	if not await _ate(0.12):
		return
	_vel_desejada = Vector3.ZERO
	if _acertar(3.4, 45.0, 16, 2.8, 0.3):
		Sangue.estouro(get_tree().current_scene, player.global_position + Vector3.UP * 1.2, Vector3.UP, 1.0)
	som("cutelo_chao", 0.0)
	_tremer(0.5)
	if not await _ate(0.3):
		return
	# a garra emenda se ele ainda está ali
	if _dist_jogador() < 3.0:
		_pose("garra_armar", 0.12)
		if not await _ate(0.25):
			return
		_pose("garra_fechar", 0.07)
		_vento(1.2)
		if not await _ate(0.08):
			return
		_acertar(3.0, 70.0, 10, 1.8)
		if not await _ate(0.3):
			return
	_soltar_poses(0.3)
	_recarregar("cutelada", 2.4)
	await _ate(0.4)


## A bola gira e as vinhas varrem tudo em volta.
func _acao_chicote() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("chicote", 0.2)
	_agitacao_alvo = 1.5
	falar("grito", -2.0)
	som("vinhas", 2.0, 1.2)
	if not await _ate(0.45):
		_agitacao_alvo = 0.5
		return
	var t := 0.0
	var acertou := false
	while t < 0.9:
		if not await _ate(0.0):
			_giro_orbe = 0.0
			_agitacao_alvo = 0.5
			return
		var dt := get_physics_process_delta_time()
		t += dt
		_giro_orbe = sin(t / 0.9 * TAU) * 60.0
		if not acertou and is_instance_valid(player) and _dist_jogador() < 4.2:
			acertou = true
			Poderes.ferir(player, _f(12), global_position, 3.5, 0.4, 1.0)
			som("vinhas", 3.0, 0.8)
	_giro_orbe = 0.0
	_agitacao_alvo = 0.5
	_recarregar("chicote", 5.0)
	await _ate(0.4)


func _acao_espinhos() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("espinhos", 0.3)
	_brilho_alvo = 1.4
	som("terra", 0.0, 0.8)
	if not await _ate(0.65):
		return
	_tremer(0.4)
	var alvo := player.global_position if is_instance_valid(player) else global_position - global_basis.z * 8.0
	alvo += _para_jogador() * 2.0
	Magia.espinhos(get_tree().current_scene, global_position + _para_jogador() * 0.8, alvo, ESPINHO, _f(13))
	som("espinhos", 2.0)
	# ferida, manda duas fileiras de lado
	if float(current_health) / float(max_health) < 0.5:
		for a in [-25.0, 25.0]:
			var dir := _para_jogador().rotated(Vector3.UP, deg_to_rad(a))
			Magia.espinhos(get_tree().current_scene, global_position + dir * 0.8,
				global_position + dir * (_dist_jogador() + 2.0), ESPINHO, _f(10))
	_brilho_alvo = 0.0
	_recarregar("espinhos", 6.0)
	await _ate(0.7)


func _acao_sementes() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("cuspir", 0.3)
	falar("ataque")
	if not await _ate(0.5):
		return
	for i in 3:
		if not is_instance_valid(player):
			break
		var boca: Vector3 = pose.mundo.get("rosto", global_position + Vector3.UP * 1.6) as Vector3
		var s := Magia.projetil(get_tree().current_scene, boca + -global_basis.z * 0.4, player,
			Color(0.35, 0.55, 0.12), 9.0, _f(9), 0.5, 0.17, 6.0)
		s.tree_exiting.connect(_semente_brota.bind(s))
		som("cuspe", -2.0, _rng.randf_range(0.9, 1.2))
		if not await _ate(0.28):
			return
	_recarregar("sementes", 8.0)
	await _ate(0.5)


## A semente que caiu brota três espinhos.
func _semente_brota(s: Node3D) -> void:
	if not is_instance_valid(s) or not is_inside_tree():
		return
	var onde := s.global_position
	var cena := get_tree().current_scene
	# no quadro seguinte: a semente ainda está saindo da árvore
	get_tree().create_timer(0.05, false).timeout.connect(func() -> void:
		if not is_instance_valid(cena):
			return
		for a in 3:
			var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * float(a) / 3.0)
			Magia.espinhos(cena, onde, onde + dir * 1.6, ESPINHO, _f(6), 0.8, 0.05, 1.0))


## Some na terra e sai do chão do lado dele.
func _acao_enterrar() -> void:
	var ate := _ponto_no_chao_perto(2.5, 4.0, _rng.randf() < 0.6)
	if ate == Vector3.INF:
		_recarregar("enterrar", 4.0)
		return
	_vel_desejada = Vector3.ZERO
	_pose("enterrar", 0.5)
	som("terra", 2.0, 0.7)
	falar("ronco", 3.0)
	var cena := get_tree().current_scene
	var terra := func(onde: Vector3) -> void:
		Magia.estouro(cena, onde + Vector3.UP * 0.3, Color(0.3, 0.24, 0.16, 0.95), Color(0.1, 0.08, 0.05, 0.0), 50, 1.6, false)
		Magia.poca(cena, onde, Color(0.3, 0.45, 0.1), 1.6, 0.8)
	if not await _ate(0.4):
		return
	if not await _teleportar(ate, 0.4, 0.15, terra):
		return
	# sai do chão com um anel de espinhos
	_soltar_poses(0.25)
	_tremer(0.7)
	som("espinhos", 3.0)
	for a in 6:
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * float(a) / 6.0)
		Magia.espinhos(cena, global_position + dir * 0.6, global_position + dir * 3.2, ESPINHO, _f(11), 0.9, 0.04, 1.4)
	_recarregar("enterrar", 12.0)
	await _ate(0.7)


func _acao_gaiola() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("gaiola", 0.25)
	_gaiola = true
	_agitacao_alvo = 1.2
	_brilho_alvo = 2.0
	som("vinhas", 2.0, 0.7)
	falar("grito")
	var ok := await _ate(_rng.randf_range(2.6, 3.4))
	_gaiola = false
	_agitacao_alvo = 0.5
	_brilho_alvo = 0.0
	if not ok:
		return
	_recarregar("gaiola", 12.0)
	# abre a gaiola com o chicote
	if _dist_jogador() < 4.5:
		_espera["chicote"] = 0.0
		await _acao_chicote()


func _acao_agarrar() -> void:
	_pose("agarrao", 0.15)
	_agitacao_alvo = 1.5
	_vel_desejada = _para_jogador() * 3.5
	falar("ataque")
	if not await _ate(0.25):
		return
	_vel_desejada = Vector3.ZERO
	if not _tentar_agarrar():
		_acertar(2.6, 60.0, 9, 2.0)
	_agitacao_alvo = 0.5
	_recarregar("agarrar", 11.0)
	await _ate(0.4)


func _limpar_acao() -> void:
	_gaiola = false
	_giro_orbe = 0.0


# ============================================================ corpo

func _posar(pn: Node, dt: float) -> void:
	var p := pn as Pose
	_tp += dt
	var acao := _peso_acao()
	var livre := 1.0 - acao
	var anda := clampf(_vel_plana / 1.6, 0.0, 1.0) * livre
	var resp := sin(_tp * 1.3)

	# a bola lá em cima balança no passo e pulsa (respira)
	p.g("orbe", EIXO_X, resp * 3.0 * livre + sin(_passo_fase * TAU * 2.0) * 3.0 * anda)
	p.g("orbe", EIXO_Z, sin(_passo_fase * TAU) * 5.0 * anda + sin(_tp * 0.6) * 3.0 * livre)
	p.g("orbe", EIXO_Y, _giro_orbe + sin(_tp * 0.45) * 8.0 * livre)
	p.g("rosto", EIXO_X, sin(_tp * 2.7) * 3.0)
	p.g("cintura", EIXO_Z, -sin(_passo_fase * TAU) * 4.0 * anda)
	p.g("braco.R", EIXO_X, sin(_tp * 1.2) * 4.0 * livre + sin(_passo_fase * TAU) * 10.0 * anda)
	p.g("braco.L", EIXO_X, -sin(_tp * 1.2 + 0.6) * 4.0 * livre - sin(_passo_fase * TAU) * 10.0 * anda)

	for perna in PATAS:
		var s: float = perna[2]
		var fase := _passo_fase + float(perna[3])
		var sweep := -cos(fase * TAU) * 22.0 * anda
		var lift := maxf(0.0, sin(fase * TAU)) * 26.0 * anda
		var ajeita := sin(_tp * 1.1 + float(perna[3]) * 5.0 + s) * 2.5 * livre * (1.0 - anda)
		p.g(String(perna[0]), EIXO_Y, -s * sweep)
		p.g(String(perna[0]), EIXO_Z, s * (lift + ajeita))
		p.g(String(perna[1]), EIXO_Z, -s * lift * 0.5)
	p.d("root", Vector3(0.0, absf(sin(_passo_fase * TAU * 2.0)) * 0.03 * anda, 0.0))

	_aplicar_poses(p, POSES, dt)
