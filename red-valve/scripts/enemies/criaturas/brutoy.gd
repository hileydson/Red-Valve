extends "res://scripts/enemies/criaturas/criatura.gd"

## BRUTOY — a criatura do Capítulo 4 (os infernos 3 e 4). Dois metros e meio
## de músculo roxo dentro de uma armadura entalhada, cascos de bode no lugar
## dos pés, as COSTELAS pra fora do peito, uma máscara de gás costurada no
## rosto e, nas costas, uma AURÉOLA de ossos e pregos fincados na carne. Na
## mão direita um SERROTE do tamanho de um homem; a esquerda é garra.
##
## O CORPO MANDA NO JEITO DE LUTAR:
##   - pesado: anda devagar, cada passo treme; não foge, não pula;
##   - o serrote = a SERRADA em leque (vai e volta) e o GOLPE DE CIMA, que
##     enterra o serrote no chão e manda a onda pelo chão;
##   - cascos = a INVESTIDA de touro: raspa o casco, abaixa a cabeça e corre
##     reto; se bater na parede fica tonto (e aí apanha dobrado);
##   - a auréola de ossos é a MAGIA: ela acende e ele arranca os ossos das
##     costas e joga em rajada, em arco, em cima do Maycow;
##   - o PISÃO, quando o Maycow cola nele;
##   - DEFESA: a GUARDA — o serrote atravessado na frente e a armadura
##     acesa; de frente quase nada entra;
##   - abaixo de um terço da vida entra em FÚRIA: a armadura fica em brasa,
##     mais rápido e mais golpes;
##   - o agarrão: levanta o Maycow e arremessa longe.
##
## Sangue: pinga do serrote (sempre), da garra, da máscara e do peito aberto.

const OSSO := Color(0.92, 0.85, 0.7)
const BRASA := Color(1.0, 0.3, 0.08)

const POSES := {
	"serrada_armar": {
		"braco.R": [[EIXO_Y, -60.0], [EIXO_Z, -40.0]], "antebraco.R": [[EIXO_Y, -25.0]],
		"peito": [[EIXO_Y, -30.0]], "quadril": [[EIXO_Y, -10.0]],
		"_desloc": Vector3(0.0, -0.1, 0.0),
	},
	"serrada_fechar": {
		"braco.R": [[EIXO_Y, 85.0], [EIXO_Z, -30.0]], "antebraco.R": [[EIXO_Y, 30.0]],
		"peito": [[EIXO_Y, 35.0], [EIXO_X, 10.0]], "quadril": [[EIXO_Y, 12.0]],
		"_desloc": Vector3(0.0, -0.15, 0.2),
	},
	"alto_armar": {
		"braco.R": [[EIXO_Z, -110.0], [EIXO_Y, 25.0]], "antebraco.R": [[EIXO_X, -35.0]],
		"braco.L": [[EIXO_Z, 60.0]],
		"peito": [[EIXO_X, -18.0]], "cabeca": [[EIXO_X, -20.0]],
		"_desloc": Vector3(0.0, 0.06, -0.12),
	},
	"alto_fechar": {
		"braco.R": [[EIXO_Z, 5.0], [EIXO_Y, 50.0]], "antebraco.R": [[EIXO_X, 40.0]],
		"braco.L": [[EIXO_Z, 20.0]],
		"peito": [[EIXO_X, 42.0]], "cabeca": [[EIXO_X, 10.0]],
		"coxa.L": [[EIXO_X, -35.0]], "canela.L": [[EIXO_X, 35.0]],
		"_desloc": Vector3(0.0, -0.42, 0.35),
	},
	# raspando o casco antes da investida: cabeça baixa, serrote pra trás
	"raspar": {
		"peito": [[EIXO_X, 30.0]], "cabeca": [[EIXO_X, 20.0]],
		"braco.R": [[EIXO_Y, -40.0]], "braco.L": [[EIXO_Y, 40.0]],
		"coxa.R": [[EIXO_X, 20.0]],
		"_desloc": Vector3(0.0, -0.2, 0.0),
	},
	"investida": {
		"peito": [[EIXO_X, 45.0]], "cabeca": [[EIXO_X, 25.0]],
		"braco.R": [[EIXO_Y, 50.0], [EIXO_Z, 20.0]], "braco.L": [[EIXO_Y, -50.0], [EIXO_Z, -20.0]],
		"_desloc": Vector3(0.0, -0.25, 0.15),
	},
	"tonto": {
		"peito": [[EIXO_X, -20.0], [EIXO_Z, 12.0]], "cabeca": [[EIXO_X, -30.0], [EIXO_Y, 20.0]],
		"braco.R": [[EIXO_Z, 30.0]], "braco.L": [[EIXO_Z, -30.0]],
		"_desloc": Vector3(0.0, -0.05, -0.1),
	},
	"ossos": {
		"peito": [[EIXO_X, -25.0]], "cabeca": [[EIXO_X, -30.0]],
		"braco.R": [[EIXO_Z, 25.0]], "braco.L": [[EIXO_Z, -60.0], [EIXO_Y, 40.0]],
		"antebraco.L": [[EIXO_X, -60.0]],
		"_desloc": Vector3(0.0, 0.05, -0.08),
	},
	"pisao_armar": {
		"coxa.R": [[EIXO_X, -60.0]], "canela.R": [[EIXO_X, 50.0]],
		"peito": [[EIXO_X, -10.0]], "braco.R": [[EIXO_Z, -20.0]], "braco.L": [[EIXO_Z, 20.0]],
		"_desloc": Vector3(0.0, 0.05, 0.0),
	},
	"pisao": {
		"coxa.R": [[EIXO_X, -10.0]], "canela.R": [[EIXO_X, 5.0]],
		"peito": [[EIXO_X, 18.0]],
		"_desloc": Vector3(0.0, -0.15, 0.05),
	},
	"guarda": {
		"braco.R": [[EIXO_Y, 70.0], [EIXO_Z, -45.0]], "antebraco.R": [[EIXO_Y, 50.0]],
		"braco.L": [[EIXO_Y, -50.0], [EIXO_Z, -10.0]],
		"peito": [[EIXO_X, 15.0]], "cabeca": [[EIXO_X, 15.0]],
		"coxa.L": [[EIXO_X, -20.0]], "canela.L": [[EIXO_X, 25.0]],
		"_desloc": Vector3(0.0, -0.18, 0.0),
	},
	"agarrao": {
		"braco.L": [[EIXO_Y, -70.0], [EIXO_Z, 40.0]], "antebraco.L": [[EIXO_X, -40.0]],
		"braco.R": [[EIXO_Z, 20.0]],
		"peito": [[EIXO_X, -10.0]], "cabeca": [[EIXO_X, -10.0]],
	},
	"dano": {
		"peito": [[EIXO_X, -18.0], [EIXO_Y, 12.0]], "cabeca": [[EIXO_X, -20.0]],
		"_desloc": Vector3(0.0, 0.0, -0.12),
	},
	"morte": {
		"quadril": [[EIXO_X, 20.0]], "peito": [[EIXO_X, 55.0]], "cabeca": [[EIXO_X, 30.0]],
		"coxa.L": [[EIXO_X, -75.0]], "coxa.R": [[EIXO_X, -70.0]],
		"canela.L": [[EIXO_X, 100.0]], "canela.R": [[EIXO_X, 95.0]],
		"braco.R": [[EIXO_Z, 50.0]], "braco.L": [[EIXO_Z, -50.0]],
		"_desloc": Vector3(0.0, -0.75, 0.2),
	},
}

var _guarda := false
var _furia := false
var _tonto := false
var _apanhou := 0.0
var _passo_ant := 0.0


func _cfg() -> Dictionary:
	return {
		"nome": "BRUTOY_NOME",
		"modelo": "res://assets/3d_model/enemies/brutoy/brutoy_rig.glb",
		"escala": 1.0,
		"altura": 2.0,
		"tiros": 22,
		# a calma (2026-12-05, ver `criatura.gd`): bate menos, mais fraco, e
		# ronda o Maycow entre um golpe e outro
		"forca": 0.6, "ritmo": 1.5, "respiro": Vector2(2.5, 4.5), "dano_agarrao": 0.6,
		"rusks": 16,
		"capsula": Vector2(0.6, 2.3),
		"cor": OSSO,
		"agarrao": "arremesso",
		"andar": 1.25,
		"correr": 2.6,
		"passada": 1.6,
		"zona_padrao": "peito",
		"zonas": {
			"cabeca": ["cabeca", Vector3(0.0, 0.1, 0.3), 0.22, 1.8, 16.0],
			"peito": ["peito", "cabeca", 0.38, 1.0, 6.0],
			"quadril": ["quadril", "peito", 0.32, 0.9, 6.0],
			"braco_r": ["braco.R", "antebraco.R", 0.14, 0.7, 14.0],
			"braco_l": ["braco.L", "antebraco.L", 0.14, 0.7, 14.0],
			"antebraco_r": ["antebraco.R", Vector3(-0.1, -0.25, 0.1), 0.11, 0.7, 14.0],
			"antebraco_l": ["antebraco.L", "garra.L", 0.11, 0.7, 14.0],
			"coxa_l": ["coxa.L", "canela.L", 0.15, 0.75, 12.0],
			"coxa_r": ["coxa.R", "canela.R", 0.15, 0.75, 12.0],
			"canela_l": ["canela.L", "pe.L", 0.11, 0.7, 12.0],
			"canela_r": ["canela.R", "pe.R", 0.11, 0.7, 12.0],
		},
		"gotas": [
			["serra.R", Vector3(-0.36, 0.45, 0.32), 0.55],
			["serra.R", Vector3(-0.6, 0.75, 0.55), 0.4],
			["serra.R", Vector3(-0.12, 0.15, 0.1), 0.45],
			["garra.L", Vector3(0.02, -0.24, 0.08), 0.35],
			["cabeca", Vector3(0.0, -0.1, 0.3), 0.45],
			["peito", Vector3(0.0, 0.0, 0.3), 0.35],
		],
		"pele": {
			"balanco": 0.035, "ritmo": 0.9, "onda": 2.0, "metal": 0.25,
			"brilho_cor": Color(0.85, 0.55, 0.85), "brilho_limiar": 0.93, "borda_cor": OSSO,
		},
		"voz": "res://assets/sounds/criaturas/brutoy/brutoy_",
		"sons": "res://assets/sounds/criaturas/brutoy/",
		"vozes": {"grito": 3, "ataque": 3, "dor": 3, "ronco": 3, "morte": 1},
		"acompanhar": PackedStringArray(["peito", "pe.L", "pe.R"]),
	}


func _ready() -> void:
	super._ready()
	_giro_taxa = 3.2
	_aceleracao = 5.0
	_espera = {"serrada": 0.0, "golpe_alto": _agora() + 2.0, "investida": _agora() + 3.0,
		"ossos": _agora() + 5.0, "pisao": _agora() + 2.0, "guarda": _agora() + 5.0, "agarrar": _agora() + 4.0}


func _distancia_ideal() -> float:
	return 3.0


func _vel_correr() -> float:
	return super._vel_correr() * (1.35 if _furia else 1.0)


func _corpo_a_corpo() -> Array:
	return ["serrada", "golpe_alto", "pisao", "agarrar"]


func _escolher(d: float) -> String:
	if _seguidos >= 2:
		if _pode("ossos"):
			return "ossos"
		if _pode("guarda") and _rng.randf() < 0.5:
			return "guarda"
	if d < 2.0 and _pode("agarrar") and _rng.randf() < 0.3:
		return "agarrar"
	if d < 2.2 and _pode("pisao"):
		return "pisao"
	if d < 3.4 and _pode("golpe_alto") and _rng.randf() < 0.45:
		return "golpe_alto"
	if d < 3.6 and _pode("serrada"):
		return "serrada"
	if d > 6.0 and d < 18.0 and _pode("investida") and _rng.randf() < 0.55:
		return "investida"
	if d > 7.0 and d < 26.0 and _pode("ossos"):
		return "ossos"
	return ""


func _filtrar_dano(zona: String, quanto: int) -> int:
	if _tonto:
		return int(quanto * 1.5)
	if _guarda and is_instance_valid(player):
		var de := player.global_position - global_position
		de.y = 0.0
		if de.length() > 0.1 and de.normalized().dot(-global_basis.z) > 0.0:
			var onde := _centro_da_zona(zona)
			Magia.estouro(get_tree().current_scene, onde, Color(1.0, 0.9, 0.6), Color(1.0, 0.4, 0.1, 0.0), 10, 0.4)
			som("armadura", -3.0, _rng.randf_range(0.85, 1.2))
			return int(ceil(quanto * 0.2))
	return quanto


func _ao_levar_dano(_zona: String, quanto: int) -> void:
	_apanhou += quanto
	if not _furia and float(current_health) / float(max_health) < 0.34:
		_furia = true
		_interromper()
		_fazer("furia")
		return
	if _apanhou >= max_health * 0.12 and _acao == "" and _pode("guarda") and _dist_jogador() > 3.0:
		_apanhou = 0.0
		_fazer("guarda")


func _physics_process(delta: float) -> void:
	_apanhou = maxf(0.0, _apanhou - delta * max_health * 0.03)
	super._physics_process(delta)
	# cada casco que pousa treme o chão (perto)
	if not dead and _vel_plana > 0.5 and not _ocupado:
		var f := fmod(_passo_fase, 0.5)
		if f < _passo_ant:
			som("casco", -4.0, _rng.randf_range(0.8, 1.0))
			if _dist_jogador() < 8.0:
				GlobalUtils.shake_camera(0.12, 0.08)
		_passo_ant = f


# ============================================================ ações

func _ritmo() -> float:
	return 0.72 if _furia else 1.0


func _acao_serrada() -> void:
	falar("ataque")
	var vezes := 3 if _furia else 2
	for i in vezes:
		_olhar_para = player.global_position if is_instance_valid(player) else _olhar_para
		_pose("serrada_armar" if i % 2 == 0 else "serrada_fechar", 0.2)
		som("serra", -2.0, 0.9)
		if not await _ate(0.45 * _ritmo()):
			return
		_vel_desejada = _para_jogador() * 3.0
		_pose("serrada_fechar" if i % 2 == 0 else "serrada_armar", 0.1)
		_vento(0.6)
		if not await _ate(0.12):
			return
		_vel_desejada = Vector3.ZERO
		if _acertar(3.8, 85.0, 16, 3.2, 0.3):
			som("serra", 2.0, 1.1)
			Sangue.estouro(get_tree().current_scene, player.global_position + Vector3.UP * 1.1, -_para_jogador(), 1.2)
		if not await _ate(0.15):
			return
	_soltar_poses(0.35)
	_recarregar("serrada", 2.2 * _ritmo())
	await _ate(0.5 * _ritmo())


func _acao_golpe_alto() -> void:
	falar("grito")
	_pose("alto_armar", 0.35)
	if not await _ate(0.75 * _ritmo()):
		return
	_vel_desejada = _para_jogador() * 2.5
	_pose("alto_fechar", 0.1)
	_vento(0.5)
	if not await _ate(0.14):
		return
	_vel_desejada = Vector3.ZERO
	_acertar(3.6, 40.0, 22, 3.6, 0.8)
	som("serra_chao", 3.0)
	_tremer(1.0)
	var frente := global_position - global_basis.z * 2.0
	Magia.anel(get_tree().current_scene, frente, 5.0 if _furia else 4.2, _f(12), BRASA if _furia else OSSO, 0.6)
	Magia.estouro(get_tree().current_scene, frente + Vector3.UP * 0.2, Color(0.4, 0.33, 0.25, 0.9), Color(0.1, 0.08, 0.06, 0.0), 40, 1.4, false)
	if not await _ate(0.7 * _ritmo()):
		return
	_soltar_poses(0.4)
	_recarregar("golpe_alto", 5.0 * _ritmo())
	await _ate(0.4)


func _acao_investida() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("raspar", 0.3)
	falar("ronco", 4.0)
	for i in 2:
		som("casco", 0.0, 0.7)
		Magia.estouro(get_tree().current_scene, global_position + Vector3.UP * 0.1, Color(0.4, 0.33, 0.25, 0.8), Color(0.1, 0.08, 0.06, 0.0), 14, 0.6, false)
		if not await _ate(0.35):
			return
	falar("grito")
	_pose("investida", 0.12)
	var dir := _para_jogador()
	var t := 0.0
	var acertou := false
	var bateu := false
	while t < 2.2:
		if not await _ate(0.0):
			return
		var dt := get_physics_process_delta_time()
		t += dt
		if t < 0.3 and is_instance_valid(player):
			dir = dir.slerp(_para_jogador(), dt * 2.0).normalized()
		_vel_desejada = dir * (10.0 if _furia else 8.5)
		_olhar_para = global_position + dir * 3.0
		if fmod(t, 0.25) < dt:
			som("casco", -1.0, 1.1)
			_tremer(0.25)
		if not acertou and _dist_jogador() < 1.8:
			acertou = true
			Poderes.ferir(player, _f(20), global_position, 6.0, 1.2, 1.3)
			som("armadura", 3.0, 0.7)
			_tremer(1.0)
			break
		if is_on_wall() and t > 0.2:
			bateu = true
			break
		if not _chao_a_frente(dir, 1.6):
			break
	_vel_desejada = Vector3.ZERO
	_recarregar("investida", 8.0 * _ritmo())
	if bateu:
		# deu de cara na parede: fica tonto e apanha dobrado
		_tremer(1.0)
		som("armadura", 4.0, 0.6)
		_pose("tonto", 0.1)
		_tonto = true
		falar("dor")
		await _ate(1.6)
		_tonto = false
		return
	await _ate(0.6)


func _acao_ossos() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("ossos", 0.3)
	_brilho_alvo = 2.4
	som("ossos_arranca", 0.0)
	falar("ataque")
	if not await _ate(0.7 * _ritmo()):
		_brilho_alvo = 0.0
		return
	var de: Vector3 = pose.mundo.get("peito", global_position + Vector3.UP * 1.8) as Vector3
	de += Vector3.UP * 0.6 + global_basis.z * 0.3
	Magia.ossos(get_tree().current_scene, de, player, 8 if _furia else 6, _f(9), 2.4)
	if not await _ate(1.0):
		_brilho_alvo = 0.0
		return
	_brilho_alvo = 0.0
	_recarregar("ossos", 7.5 * _ritmo())
	await _ate(0.4)


func _acao_pisao() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("pisao_armar", 0.25)
	falar("ataque", -2.0)
	if not await _ate(0.5 * _ritmo()):
		return
	_pose("pisao", 0.06)
	if not await _ate(0.08):
		return
	som("casco", 4.0, 0.6)
	_tremer(0.9)
	Magia.anel(get_tree().current_scene, global_position, 3.4, _f(11), BRASA if _furia else OSSO, 0.4)
	_recarregar("pisao", 4.5)
	await _ate(0.5)


func _acao_guarda() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("guarda", 0.2)
	_guarda = true
	_brilho_alvo = 1.2
	som("armadura", 0.0, 0.8)
	var t := 0.0
	var dur := _rng.randf_range(2.0, 2.8)
	while t < dur:
		if not await _ate(0.1):
			_guarda = false
			return
		t += 0.1
		# vem andando de guarda alta
		_vel_desejada = _para_jogador() * 0.8 if _dist_jogador() > 2.5 else Vector3.ZERO
	_guarda = false
	_brilho_alvo = 0.0
	_recarregar("guarda", 10.0)
	if _dist_jogador() < 3.8:
		_espera["serrada"] = 0.0
		await _acao_serrada()
	else:
		_espera["ossos"] = 0.0
		await _acao_ossos()


## Um terço da vida: o urro, a armadura em brasa, e mais rápido dali em diante.
func _acao_furia() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("ossos", 0.2)
	falar("grito", 4.0)
	_tremer(1.0)
	material.set_shader_parameter("brilho_cor", BRASA)
	material.set_shader_parameter("brilho_limiar", 0.8)
	_brilho_alvo = 1.5
	Magia.anel(get_tree().current_scene, global_position, 4.5, _f(6), BRASA, 0.6)
	await _ate(1.2)
	_brilho_alvo = 0.6
	_agitacao_alvo = 1.0


func _acao_agarrar() -> void:
	_pose("agarrao", 0.15)
	_vel_desejada = _para_jogador() * 3.0
	falar("ataque")
	if not await _ate(0.3):
		return
	_vel_desejada = Vector3.ZERO
	if not _tentar_agarrar():
		_acertar(2.5, 60.0, 12, 2.6)
	_recarregar("agarrar", 11.0)
	await _ate(0.5)


func _limpar_acao() -> void:
	_guarda = false
	_tonto = false
	if _furia:
		_brilho_alvo = 0.6


# ============================================================ corpo

func _posar(pn: Node, dt: float) -> void:
	var p := pn as Pose
	_tp += dt
	var acao := _peso_acao()
	var livre := 1.0 - acao
	var anda := clampf(_vel_plana / 1.6, 0.0, 1.0) * livre
	var resp := sin(_tp * 1.1)

	# o peso: ombros caídos, respiração funda, a máscara chiando
	p.g("peito", EIXO_X, (4.0 + resp * 2.5) * livre + 8.0 * anda)
	p.g("cabeca", EIXO_X, -resp * 3.0 * livre)
	p.g("cabeca", EIXO_Y, sin(_tp * 0.5) * 10.0 * livre * (1.0 - anda))
	p.d("root", Vector3(0.0, resp * 0.012 * livre, 0.0))

	for s in [1.0, -1.0]:
		var lado := ".L" if s > 0.0 else ".R"
		var fase := _passo_fase + (0.0 if s > 0.0 else 0.5)
		var sw := sin(fase * TAU)
		var lift := maxf(0.0, cos(fase * TAU))
		p.g("coxa" + lado, EIXO_X, -sw * 22.0 * anda)
		p.g("canela" + lado, EIXO_X, lift * 32.0 * anda)
		p.g("pe" + lado, EIXO_X, -lift * 15.0 * anda)
		p.g("braco" + lado, EIXO_X, sw * 10.0 * anda)
		p.g("braco" + lado, EIXO_Z, s * resp * 2.0 * livre)
	# o tronco gira com o passo, pesado
	p.g("quadril", EIXO_Y, sin(_passo_fase * TAU) * 6.0 * anda)
	p.g("quadril", EIXO_Z, sin(_passo_fase * TAU) * 4.0 * anda)
	p.d("root", Vector3(0.0, -absf(sin(_passo_fase * TAU)) * 0.06 * anda, 0.0))

	_aplicar_poses(p, POSES, dt)
