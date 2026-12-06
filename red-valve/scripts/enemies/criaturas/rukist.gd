extends "res://scripts/enemies/criaturas/criatura.gd"

## RUKIST — a criatura do Capítulo 2. Um demônio de pernas invertidas (anda
## na ponta dos pés, como cão), corcunda, com a cabeça escondida numa barba
## de tentáculos e asas de morcego rasgadas. A mão direita segura uma LÂMINA
## serrilhada e ainda tem garras; a esquerda é só garra, comprida até o joelho.
##
## O CORPO MANDA NO JEITO DE LUTAR:
##   - perna de cão = passo leve, de quem caça: rodeia o Maycow agachado e
##     não vem em linha reta;
##   - ele SOME numa névoa de sangue e aparece nas COSTAS do Maycow (o passo
##     de sangue), já cortando — é a assinatura dele;
##   - lâmina + garra = o COMBO de três: corte de lado, garrada da esquerda e
##     o golpe de cima;
##   - a lâmina pinga o tempo todo: de longe ele corta o chão e manda a
##     LÂMINA DE SANGUE, uma meia-lua vermelha que corre rente ao chão (três,
##     em leque, quando está ferido);
##   - as asas são a DEFESA: ele se fecha num CASULO de asas que segura o tiro
##     de frente e abre num contra-ataque;
##   - o agarrão: os tentáculos do rosto agarram a cabeça do Maycow (mordida),
##     DE FRENTE pra ele.
##
## 2026-12-05 ("mais fraco, tira menos sangue, ataca menos, vaga mais"): menos
## vida (15 tiros), golpes e mordida mais fracos, recargas mais longas, e entre
## um golpe e outro ele ronda o Maycow e dá passos de lado (`lado`, `rondar`).
##
## Sangue: pinga da ponta e do meio da lâmina, das duas garras e da barba de
## tentáculos.

const VERMELHO := Color(0.95, 0.06, 0.05)

const POSES := {
	"corte_armar": {
		"braco.R": [[EIXO_Z, -55.0], [EIXO_Y, -45.0]], "antebraco.R": [[EIXO_Y, -30.0]],
		"peito": [[EIXO_Y, -28.0], [EIXO_X, 8.0]], "cabeca": [[EIXO_Y, 15.0]],
		"_desloc": Vector3(0.0, -0.1, 0.0),
	},
	"corte_fechar": {
		"braco.R": [[EIXO_Z, -15.0], [EIXO_Y, 75.0]], "antebraco.R": [[EIXO_Y, 35.0]],
		"peito": [[EIXO_Y, 32.0], [EIXO_X, 18.0]], "cabeca": [[EIXO_Y, -10.0]],
		"_desloc": Vector3(0.0, -0.18, 0.25),
	},
	"garra_armar": {
		"braco.L": [[EIXO_Z, 45.0], [EIXO_Y, 45.0]], "antebraco.L": [[EIXO_X, -30.0]],
		"peito": [[EIXO_Y, 25.0]],
		"_desloc": Vector3(0.0, -0.08, 0.0),
	},
	"garra_fechar": {
		"braco.L": [[EIXO_Z, 10.0], [EIXO_Y, -75.0]], "antebraco.L": [[EIXO_Y, -35.0]],
		"peito": [[EIXO_Y, -32.0], [EIXO_X, 15.0]],
		"_desloc": Vector3(0.0, -0.15, 0.25),
	},
	"alto_armar": {
		"braco.R": [[EIXO_Z, -100.0], [EIXO_Y, 20.0]], "antebraco.R": [[EIXO_Z, -30.0]],
		"peito": [[EIXO_X, -16.0]], "cabeca": [[EIXO_X, -15.0]],
		"asa_1.L": [[EIXO_Z, 25.0]], "asa_1.R": [[EIXO_Z, -25.0]],
		"_desloc": Vector3(0.0, 0.05, -0.1),
	},
	"alto_fechar": {
		"braco.R": [[EIXO_Z, -5.0], [EIXO_Y, 45.0]], "antebraco.R": [[EIXO_X, 30.0]],
		"peito": [[EIXO_X, 38.0]], "cabeca": [[EIXO_X, 15.0]],
		"coxa.L": [[EIXO_X, -30.0]], "canela.L": [[EIXO_X, 30.0]],
		"_desloc": Vector3(0.0, -0.32, 0.35),
	},
	"casulo": {
		"asa_1.L": [[EIXO_Y, -85.0], [EIXO_Z, -15.0]], "asa_2.L": [[EIXO_Y, -60.0]],
		"asa_1.R": [[EIXO_Y, 85.0], [EIXO_Z, 15.0]], "asa_2.R": [[EIXO_Y, 60.0]],
		"peito": [[EIXO_X, 22.0]], "cabeca": [[EIXO_X, 25.0]],
		"braco.R": [[EIXO_Y, 45.0], [EIXO_Z, 20.0]], "braco.L": [[EIXO_Y, -45.0], [EIXO_Z, -20.0]],
		"coxa.L": [[EIXO_X, -25.0]], "coxa.R": [[EIXO_X, -25.0]],
		"canela.L": [[EIXO_X, 35.0]], "canela.R": [[EIXO_X, 35.0]],
		"_desloc": Vector3(0.0, -0.22, 0.0),
	},
	"sumir": {
		"braco.R": [[EIXO_Z, -40.0]], "braco.L": [[EIXO_Z, 40.0]],
		"peito": [[EIXO_X, -22.0]], "cabeca": [[EIXO_X, -30.0]],
		"asa_1.L": [[EIXO_Z, 30.0]], "asa_1.R": [[EIXO_Z, -30.0]],
	},
	"agarrao": {
		"braco.R": [[EIXO_Y, 60.0], [EIXO_Z, -20.0]], "braco.L": [[EIXO_Y, -60.0], [EIXO_Z, 20.0]],
		"peito": [[EIXO_X, 25.0]], "pescoco": [[EIXO_X, -15.0]], "cabeca": [[EIXO_X, -10.0]],
		"_desloc": Vector3(0.0, -0.12, 0.2),
	},
	"dano": {
		"peito": [[EIXO_X, -22.0], [EIXO_Y, 10.0]], "cabeca": [[EIXO_X, -25.0]],
		"braco.R": [[EIXO_Z, 25.0]], "braco.L": [[EIXO_Z, -25.0]],
		"_desloc": Vector3(0.0, 0.0, -0.15),
	},
	"morte": {
		"quadril": [[EIXO_X, 25.0]], "peito": [[EIXO_X, 50.0]], "cabeca": [[EIXO_X, 35.0]],
		"coxa.L": [[EIXO_X, -70.0]], "coxa.R": [[EIXO_X, -65.0]],
		"canela.L": [[EIXO_X, 95.0]], "canela.R": [[EIXO_X, 90.0]],
		"braco.R": [[EIXO_Z, 45.0]], "braco.L": [[EIXO_Z, -45.0]],
		"asa_1.L": [[EIXO_Z, -35.0]], "asa_1.R": [[EIXO_Z, 35.0]],
		"_desloc": Vector3(0.0, -0.55, 0.15),
	},
}

var _casulo := false
var _apanhou := 0.0
var _furtivo := 0.0


func _cfg() -> Dictionary:
	return {
		"nome": "RUKIST_NOME",
		"modelo": "res://assets/3d_model/enemies/rukist/rukist_rig.glb",
		"escala": 1.0,
		"altura": 1.9,
		"tiros": 12,
		# a calma (2026-12-05, ver `criatura.gd`): bate menos, mais fraco, e
		# ronda o Maycow entre um golpe e outro
		"forca": 0.8, "ritmo": 1.3, "respiro": Vector2(2.5, 4.5), "dano_agarrao": 0.55,
		"rusks": 12,
		"capsula": Vector2(0.45, 1.9),
		"cor": VERMELHO,
		"agarrao": "mordida",
		"andar": 1.5,
		"correr": 4.2,
		"passada": 1.5,
		"zona_padrao": "peito",
		"zonas": {
			"cabeca": ["cabeca", Vector3(0.0, -0.05, 0.45), 0.22, 1.8, 20.0],
			"peito": ["peito", "pescoco", 0.28, 1.0, 10.0],
			"quadril": ["quadril", "peito", 0.24, 0.9, 10.0],
			"braco_l": ["braco.L", "antebraco.L", 0.09, 0.7, 24.0],
			"braco_r": ["braco.R", "antebraco.R", 0.09, 0.7, 24.0],
			"antebraco_l": ["antebraco.L", "garra.L", 0.08, 0.7, 24.0],
			"antebraco_r": ["antebraco.R", "garra.R", 0.08, 0.7, 24.0],
			"coxa_l": ["coxa.L", "canela.L", 0.11, 0.75, 18.0],
			"coxa_r": ["coxa.R", "canela.R", 0.11, 0.75, 18.0],
			"canela_l": ["canela.L", "pe.L", 0.08, 0.7, 18.0],
			"canela_r": ["canela.R", "pe.R", 0.08, 0.7, 18.0],
			"asa_l": ["asa_1.L", "asa_2.L", 0.12, 0.5, 26.0],
			"asa_r": ["asa_1.R", "asa_2.R", 0.12, 0.5, 26.0],
		},
		"gotas": [
			["espada.R", Vector3(-0.74, -0.67, 0.80), 0.6],
			["espada.R", Vector3(-0.38, -0.35, 0.41), 0.45],
			["garra.L", Vector3(0.13, -0.39, 0.13), 0.4],
			["garra.R", Vector3(-0.25, -0.09, 0.03), 0.35],
			["cabeca", Vector3(0.0, -0.25, 0.35), 0.5],
		],
		"pele": {
			"balanco": 0.055, "ritmo": 1.5, "onda": 2.4, "metal": 0.12,
			"brilho_cor": Color(0.9, 0.15, 0.12), "brilho_limiar": 0.9, "borda_cor": VERMELHO,
		},
		"voz": "res://assets/sounds/criaturas/rukist/rukist_",
		"sons": "res://assets/sounds/criaturas/rukist/",
		"vozes": {"grito": 3, "ataque": 3, "dor": 3, "ronco": 3, "morte": 1, "riso": 2},
		"acompanhar": PackedStringArray(["espada.R", "cabeca"]),
	}


func _ready() -> void:
	super._ready()
	_giro_taxa = 7.0
	_aceleracao = 10.0
	_espera = {"combo": 0.0, "lamina": _agora() + 4.0, "passo": _agora() + 7.0, "casulo": _agora() + 5.0,
		"agarrar": _agora() + 6.0, "lado": _agora() + 1.5, "rondar": _agora() + 3.0}
	# a mordida dele tira bem menos que a dos outros
	dano_agarrao = 0.55


func _distancia_ideal() -> float:
	return 4.0


func _interrompiveis() -> Array:
	return ["lamina", "combo"]


# ============================================================ cérebro

func _corpo_a_corpo() -> Array:
	return ["combo", "agarrar"]


func _escolher(d: float) -> String:
	if _seguidos >= 2:
		if _pode("passo"):
			return "passo"
		if _pode("casulo") and _rng.randf() < 0.5:
			return "casulo"
	# o caçador ronda: passo de lado e volta larga em volta do Maycow antes de
	# entrar (é isso que espaça os golpes)
	if d < 9.0 and _pode("lado") and _rng.randf() < 0.4:
		return "lado"
	if d < 12.0 and _pode("rondar") and _rng.randf() < 0.3:
		return "rondar"
	if d < 1.9 and _pode("agarrar") and _rng.randf() < 0.2:
		return "agarrar"
	if d < 3.3 and _pode("combo"):
		return "combo"
	# longe demais ou de frente há tempo: some e aparece nas costas dele
	if (d > 7.5 or _furtivo > 6.0) and _pode("passo") and d < 26.0:
		return "passo"
	if d > 4.0 and d < 17.0 and _pode("lamina"):
		return "lamina"
	return ""


## Rodeia agachado, de lado, chegando aos poucos.
func _aproximar(d: float, delta: float) -> void:
	_furtivo += delta
	super._aproximar(d, delta)
	if d < _distancia_ideal() + 1.5 and d > _distancia_ideal() - 1.0:
		var p := _para_jogador()
		var lado := Vector3(-p.z, 0.0, p.x) * _lado
		_vel_desejada = (lado * 0.9 + p * 0.25).normalized() * _vel_andar() * 1.15


func _filtrar_dano(zona: String, quanto: int) -> int:
	if _casulo and is_instance_valid(player):
		var de := player.global_position - global_position
		de.y = 0.0
		# de frente as asas seguram; pelas costas entra tudo
		if de.length() > 0.1 and de.normalized().dot(-global_basis.z) > 0.2:
			var onde := _centro_da_zona(zona)
			Magia.estouro(get_tree().current_scene, onde, Color(1.0, 0.4, 0.3), Color(0.6, 0.0, 0.0, 0.0), 8, 0.4)
			Sangue.estouro(get_tree().current_scene, onde, de.normalized(), 0.3)
			return int(ceil(quanto * 0.1))
	return quanto


func _ao_levar_dano(_zona: String, quanto: int) -> void:
	_apanhou += quanto
	if _apanhou >= max_health * 0.16 and _acao == "" and _pode("casulo") and _dist_jogador() > 3.5:
		_apanhou = 0.0
		_fazer("casulo")
	elif _apanhou >= max_health * 0.2 and _acao == "" and _pode("passo"):
		_apanhou = 0.0
		_fazer("passo")


func _physics_process(delta: float) -> void:
	_apanhou = maxf(0.0, _apanhou - delta * max_health * 0.04)
	super._physics_process(delta)


# ============================================================ ações

func _acao_combo() -> void:
	_furtivo = 0.0
	falar("ataque")
	var golpes := _rng.randi_range(2, 3)
	var sequencia := [["corte_armar", "corte_fechar", 8, 75.0], ["garra_armar", "garra_fechar", 7, 70.0],
		["alto_armar", "alto_fechar", 11, 40.0]]
	for i in golpes:
		var g: Array = sequencia[i]
		_olhar_para = player.global_position if is_instance_valid(player) else _olhar_para
		_pose(String(g[0]), 0.14)
		if not await _ate(0.36 if i < 2 else 0.5):
			return
		_vel_desejada = _para_jogador() * 5.5
		_pose(String(g[1]), 0.07)
		_vento(0.9 if i == 2 else 1.1)
		if not await _ate(0.1):
			return
		_vel_desejada = Vector3.ZERO
		if _acertar(3.3, float(g[3]), int(g[2]), 2.0 if i < 2 else 3.2, 0.0 if i < 2 else 0.5):
			_respingo_da_lamina()
		if i == 2:
			_tremer(0.5)
			Poderes.som_3d(self, SOM_POUSO, -2.0, 1.3)
		if not await _ate(0.2):
			return
	_soltar_poses(0.25)
	_recarregar("combo", 4.0)
	# depois do combo ele se afasta de lado antes do próximo
	_espera["lado"] = 0.0
	await _ate(0.45)


func _acao_lamina() -> void:
	_furtivo = 0.0
	_vel_desejada = Vector3.ZERO
	_pose("alto_armar", 0.25)
	_brilho_alvo = 1.6
	som("lamina_carrega", -2.0)
	if not await _ate(0.6):
		return
	_pose("alto_fechar", 0.08)
	_vento(0.8)
	if not await _ate(0.1):
		return
	_tremer(0.4)
	var ferido := float(current_health) / float(max_health) < 0.5
	var base := _para_jogador()
	var de := global_position + base * 1.4
	var angulos := [0.0] if not ferido else [-22.0, 0.0, 22.0]
	for a in angulos:
		Magia.onda_no_chao(get_tree().current_scene, de, base.rotated(Vector3.UP, deg_to_rad(float(a))),
			VERMELHO, 15.0, _f(8), 12.0)
	som("lamina_solta", 1.0)
	falar("grito", -2.0)
	_brilho_alvo = 0.0
	_recarregar("lamina", 9.5)
	await _ate(0.6)


## O passo de sangue: some numa névoa e aparece nas costas do Maycow, já
## cortando.
func _acao_passo() -> void:
	_furtivo = 0.0
	var ate := _ponto_no_chao_perto(2.2, 3.2, true)
	if ate == Vector3.INF:
		_recarregar("passo", 3.0)
		return
	_vel_desejada = Vector3.ZERO
	_pose("sumir", 0.15)
	falar("riso")
	som("passo_sangue", 0.0)
	var cena := get_tree().current_scene
	var nuvem := func(onde: Vector3) -> void:
		Magia.nevoa(cena, onde + Vector3.UP * 1.0, VERMELHO, 1.3)
		Sangue.estouro(cena, onde + Vector3.UP * 1.2, Vector3.UP, 0.8)
	if not await _teleportar(ate, 0.35, 0.3, nuvem):
		return
	som("passo_sangue", -3.0, 1.2)
	_recarregar("passo", 13.0)
	# chega cortando (sem esperar a recarga do combo)
	_espera["combo"] = 0.0
	await _acao_combo()


func _acao_casulo() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("casulo", 0.2)
	som("asas", 0.0, 0.8)
	_casulo = true
	_brilho_alvo = 0.8
	var minha := _serie
	var t := 0.0
	var dur := _rng.randf_range(1.6, 2.3)
	while t < dur:
		if not await _ate(0.1):
			_casulo = false
			return
		t += 0.1
		if is_instance_valid(player):
			_olhar_para = player.global_position
	_casulo = false
	if minha != _serie:
		return
	# abre num contra-ataque: lâmina de sangue se longe, bote se perto
	som("asas", 2.0, 1.2)
	falar("grito")
	_recarregar("casulo", 14.0)
	if _dist_jogador() < 6.0:
		_vel_desejada = _para_jogador() * 7.0
		_pose("corte_armar", 0.1)
		if not await _ate(0.25):
			return
		_pose("corte_fechar", 0.07)
		_vento()
		if not await _ate(0.1):
			return
		_vel_desejada = Vector3.ZERO
		_acertar(3.2, 80.0, 9, 2.5)
		await _ate(0.4)
	else:
		_espera["lamina"] = 0.0
		await _acao_lamina()


func _acao_agarrar() -> void:
	_pose("agarrao", 0.12)
	_vel_desejada = _para_jogador() * 5.0
	falar("ataque")
	if not await _ate(0.2):
		return
	_vel_desejada = Vector3.ZERO
	if not _tentar_agarrar():
		_acertar(2.3, 50.0, 6, 1.4)
	_recarregar("agarrar", 15.0)
	await _ate(0.4)


## O passo de lado: dois, três passos ligeiros pro lado, agachado, sem tirar
## os olhos do Maycow.
func _acao_lado() -> void:
	if _rng.randf() < 0.5:
		_lado = -_lado
	var p := _para_jogador()
	var lado := Vector3(-p.z, 0.0, p.x) * _lado
	# perto demais ele também recua um pouco no passo
	var recua := -0.45 if _dist_jogador() < 3.0 else 0.0
	_vel_desejada = (lado + p * recua).normalized() * _vel_correr() * 0.85
	if _rng.randf() < 0.4:
		falar("ronco", -4.0)
	if not await _ate(_rng.randf_range(0.45, 0.8)):
		return
	_vel_desejada = Vector3.ZERO
	_recarregar("lado", _rng.randf_range(2.5, 4.5))
	await _ate(0.25)


## Ronda: anda (sem correr) até um ponto ao redor do Maycow, a uns 5-8 m,
## olhando pra ele — vaga um pouco antes de voltar a atacar.
func _acao_rondar() -> void:
	if not is_instance_valid(player):
		return
	var de := global_position - player.global_position
	de.y = 0.0
	de = de.normalized() if de.length() > 0.1 else global_basis.z
	var giro := deg_to_rad(_rng.randf_range(40.0, 80.0)) * (1.0 if _rng.randf() < 0.5 else -1.0)
	var alvo := player.global_position + de.rotated(Vector3.UP, giro) * _rng.randf_range(5.0, 8.0)
	var t := 0.0
	var dur := _rng.randf_range(1.8, 3.2)
	while t < dur:
		if not is_instance_valid(player):
			break
		var dir := _direcao_para(alvo)
		if dir == Vector3.ZERO:
			break
		_vel_desejada = dir * _vel_andar() * 1.2
		_olhar_para = player.global_position
		if not await _ate(0.1):
			return
		t += 0.1
	_vel_desejada = Vector3.ZERO
	_recarregar("rondar", _rng.randf_range(6.0, 10.0))
	await _ate(0.2)


func _respingo_da_lamina() -> void:
	var ponta: Vector3 = pose.mundo.get("espada.R", global_position + Vector3.UP) as Vector3
	Sangue.estouro(get_tree().current_scene, ponta, -global_basis.z + Vector3.UP * 0.4, 0.8)


func _limpar_acao() -> void:
	_casulo = false


# ============================================================ corpo

func _posar(pn: Node, dt: float) -> void:
	var p := pn as Pose
	_tp += dt
	var acao := _peso_acao()
	var livre := 1.0 - acao
	var anda := clampf(_vel_plana / 2.0, 0.0, 1.0) * livre
	var corre := clampf((_vel_plana - 2.0) / 2.0, 0.0, 1.0) * livre
	var resp := sin(_tp * 1.8)

	# o caçador: sempre um pouco agachado e curvado, a cabeça balançando
	p.d("root", Vector3(0.0, -0.06 * livre - 0.05 * corre, 0.0))
	p.g("peito", EIXO_X, (6.0 + resp * 1.5) * livre + 14.0 * corre)
	p.g("pescoco", EIXO_X, -5.0 * livre)
	p.g("cabeca", EIXO_Y, sin(_tp * 0.7) * 12.0 * livre * (1.0 - anda))
	p.g("cabeca", EIXO_Z, sin(_tp * 1.1) * 5.0 * livre)

	# pernas de cão: coxa pra frente e pra trás, joelho (o de trás, o "calcanhar")
	# dobrando no passo
	for s in [1.0, -1.0]:
		var lado := ".L" if s > 0.0 else ".R"
		var fase := _passo_fase + (0.0 if s > 0.0 else 0.5)
		var sw := sin(fase * TAU)
		var lift := maxf(0.0, cos(fase * TAU))
		var amp := 26.0 * anda + 10.0 * corre
		p.g("coxa" + lado, EIXO_X, -sw * amp - 10.0 * livre)
		p.g("canela" + lado, EIXO_X, lift * (30.0 * anda + 15.0 * corre) + 8.0 * livre)
		p.g("pe" + lado, EIXO_X, -lift * 20.0 * anda)
		# braços balançam ao contrário, a lâmina arrastando
		p.g("braco" + lado, EIXO_X, sw * 14.0 * anda)
		p.g("braco" + lado, EIXO_Z, s * (resp * 2.0 - 8.0 * corre) * livre)
	p.d("root", Vector3(0.0, -absf(sin(_passo_fase * TAU)) * 0.05 * anda, 0.0))
	p.g("quadril", EIXO_Y, sin(_passo_fase * TAU) * 7.0 * anda)

	# asas: respiram paradas, dobram pra trás correndo
	for s in [1.0, -1.0]:
		var lado := ".L" if s > 0.0 else ".R"
		p.g("asa_1" + lado, EIXO_Y, s * 40.0 * corre)
		p.g("asa_1" + lado, EIXO_Z, s * (sin(_tp * 1.4) * 6.0 * livre - 15.0 * corre))
		p.g("asa_2" + lado, EIXO_Z, s * sin(_tp * 1.4 - 0.6) * 8.0 * livre)

	_aplicar_poses(p, POSES, dt)
