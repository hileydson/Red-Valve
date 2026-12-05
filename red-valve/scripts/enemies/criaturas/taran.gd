extends "res://scripts/enemies/criaturas/criatura.gd"

## TARAN — a criatura do Capítulo 5 (os infernos 1 e 2 e a volta pra
## cidade). O maior dos cinco: quase três metros, uma COROA de ferro torta na
## cabeça de polvo, a barba de tentáculos até o peito, asas de couro rasgado,
## dois braços compridos que acabam em garras do tamanho de foices — e, no
## lugar das pernas, uma MASSA DE TENTÁCULOS que se arrasta no chão.
##
## O CORPO MANDA NO JEITO DE LUTAR:
##   - sem pernas, ele não anda: DESLIZA, o tronco ondulando como cobra, e
##     tem pressa nenhuma — o Maycow é que vai até ele, ou ele vai buscar;
##   - vai buscar pelo ABISMO: afunda numa poça preta e emerge do lado do
##     Maycow, os tentáculos primeiro, as garras já rasgando;
##   - a massa de baixo é a MAGIA: TENTÁCULOS rompem o chão embaixo do
##     Maycow, um atrás do outro, seguindo ele;
##   - a ESFERA DO ABISMO: um olho roxo que ele carrega entre as garras e
##     solta devagar, perseguindo;
##   - o GRITO DA COROA: a coroa acende e o urro empurra tudo em volta;
##   - as garras = a GARRADA dupla, comprida (ele alcança de longe);
##   - DEFESA: o VÉU — as asas fecham na frente e uma bolha roxa segura o
##     tiro até rachar; quando racha, ele cambaleia;
##   - o agarrão: as duas garras levantam o Maycow e jogam (arremesso).
##
## Sangue: pinga das duas garras, da barba de tentáculos e da boca.

const ROXO := Color(0.62, 0.22, 1.0)

const POSES := {
	"garra_d_armar": {
		"braco.R": [[EIXO_Z, -60.0], [EIXO_Y, -40.0]], "antebraco.R": [[EIXO_X, -30.0]],
		"peito": [[EIXO_Y, -25.0], [EIXO_X, -8.0]], "tronco": [[EIXO_Y, -10.0]],
	},
	"garra_d_fechar": {
		"braco.R": [[EIXO_Z, 10.0], [EIXO_Y, 70.0]], "antebraco.R": [[EIXO_X, 25.0]],
		"peito": [[EIXO_Y, 30.0], [EIXO_X, 22.0]], "tronco": [[EIXO_Y, 12.0], [EIXO_X, 10.0]],
		"_desloc": Vector3(0.0, -0.15, 0.3),
	},
	"garra_e_armar": {
		"braco.L": [[EIXO_Z, 60.0], [EIXO_Y, 40.0]], "antebraco.L": [[EIXO_X, -30.0]],
		"peito": [[EIXO_Y, 25.0], [EIXO_X, -8.0]], "tronco": [[EIXO_Y, 10.0]],
	},
	"garra_e_fechar": {
		"braco.L": [[EIXO_Z, -10.0], [EIXO_Y, -70.0]], "antebraco.L": [[EIXO_X, 25.0]],
		"peito": [[EIXO_Y, -30.0], [EIXO_X, 22.0]], "tronco": [[EIXO_Y, -12.0], [EIXO_X, 10.0]],
		"_desloc": Vector3(0.0, -0.15, 0.3),
	},
	# os braços erguidos chamando os tentáculos do chão
	"invocar": {
		"braco.R": [[EIXO_Z, -80.0]], "braco.L": [[EIXO_Z, 80.0]],
		"antebraco.R": [[EIXO_Z, -20.0]], "antebraco.L": [[EIXO_Z, 20.0]],
		"peito": [[EIXO_X, -18.0]], "cabeca": [[EIXO_X, -20.0]],
		"asa_1.L": [[EIXO_Z, 25.0]], "asa_1.R": [[EIXO_Z, -25.0]],
		"_desloc": Vector3(0.0, 0.15, 0.0),
	},
	# a esfera entre as garras
	"esfera": {
		"braco.R": [[EIXO_Y, 55.0], [EIXO_Z, -25.0]], "braco.L": [[EIXO_Y, -55.0], [EIXO_Z, 25.0]],
		"antebraco.R": [[EIXO_Y, 30.0]], "antebraco.L": [[EIXO_Y, -30.0]],
		"peito": [[EIXO_X, 10.0]], "cabeca": [[EIXO_X, 15.0]],
	},
	"grito": {
		"peito": [[EIXO_X, -30.0]], "cabeca": [[EIXO_X, -35.0]],
		"braco.R": [[EIXO_Z, -35.0], [EIXO_Y, -30.0]], "braco.L": [[EIXO_Z, 35.0], [EIXO_Y, 30.0]],
		"asa_1.L": [[EIXO_Z, 40.0], [EIXO_Y, -20.0]], "asa_1.R": [[EIXO_Z, -40.0], [EIXO_Y, 20.0]],
		"asa_2.L": [[EIXO_Z, 20.0]], "asa_2.R": [[EIXO_Z, -20.0]],
		"_desloc": Vector3(0.0, 0.2, -0.1),
	},
	"afundar": {
		"peito": [[EIXO_X, 30.0]], "cabeca": [[EIXO_X, 20.0]],
		"braco.R": [[EIXO_Z, 30.0]], "braco.L": [[EIXO_Z, -30.0]],
		"asa_1.L": [[EIXO_Z, -40.0]], "asa_1.R": [[EIXO_Z, 40.0]],
		"_desloc": Vector3(0.0, -1.2, 0.0),
	},
	"veu": {
		"asa_1.L": [[EIXO_Y, -80.0], [EIXO_Z, -10.0]], "asa_2.L": [[EIXO_Y, -50.0]],
		"asa_1.R": [[EIXO_Y, 80.0], [EIXO_Z, 10.0]], "asa_2.R": [[EIXO_Y, 50.0]],
		"braco.R": [[EIXO_Y, 50.0]], "braco.L": [[EIXO_Y, -50.0]],
		"peito": [[EIXO_X, 20.0]], "cabeca": [[EIXO_X, 25.0]],
		"_desloc": Vector3(0.0, -0.2, 0.0),
	},
	"agarrao": {
		"braco.R": [[EIXO_Y, 70.0], [EIXO_Z, -30.0]], "braco.L": [[EIXO_Y, -70.0], [EIXO_Z, 30.0]],
		"antebraco.R": [[EIXO_X, -30.0]], "antebraco.L": [[EIXO_X, -30.0]],
		"peito": [[EIXO_X, 12.0]], "cabeca": [[EIXO_X, -10.0]],
	},
	"dano": {
		"peito": [[EIXO_X, -20.0], [EIXO_Y, 12.0]], "cabeca": [[EIXO_X, -25.0]],
		"tronco": [[EIXO_X, -8.0]],
		"_desloc": Vector3(0.0, 0.0, -0.15),
	},
	"morte": {
		"tronco": [[EIXO_X, 35.0], [EIXO_Z, 15.0]], "peito": [[EIXO_X, 40.0]], "cabeca": [[EIXO_X, 35.0]],
		"braco.R": [[EIXO_Z, 40.0]], "braco.L": [[EIXO_Z, -40.0]],
		"asa_1.L": [[EIXO_Z, -50.0]], "asa_1.R": [[EIXO_Z, 50.0]],
		"_desloc": Vector3(0.0, -0.6, 0.3),
	},
}

var _veu: MeshInstance3D
var _veu_vida := 0
var _apanhou := 0.0
var _esfera_luz: OmniLight3D


func _cfg() -> Dictionary:
	return {
		"nome": "TARAN_NOME",
		"modelo": "res://assets/3d_model/enemies/taran/taran_rig.glb",
		"escala": 1.0,
		"altura": 2.4,
		"tiros": 40,
		"rusks": 22,
		"capsula": Vector2(0.75, 2.6),
		"cor": ROXO,
		"agarrao": "arremesso",
		"andar": 1.4,
		"correr": 2.6,
		"passada": 1.8,
		"zona_padrao": "tronco",
		"zonas": {
			"cabeca": ["cabeca", "peito", 0.3, 1.8, 14.0],
			"peito": ["peito", Vector3(0.0, 0.45, 0.1), 0.38, 1.0, 6.0],
			"tronco": ["tronco", "peito", 0.42, 0.9, 5.0],
			"base": ["base", "tronco", 0.55, 0.7, 4.0],
			"braco_r": ["braco.R", "antebraco.R", 0.13, 0.7, 14.0],
			"braco_l": ["braco.L", "antebraco.L", 0.13, 0.7, 14.0],
			"antebraco_r": ["antebraco.R", "garra.R", 0.11, 0.7, 14.0],
			"antebraco_l": ["antebraco.L", "garra.L", 0.11, 0.7, 14.0],
			"asa_l": ["asa_1.L", "asa_2.L", 0.16, 0.5, 18.0],
			"asa_r": ["asa_1.R", "asa_2.R", 0.16, 0.5, 18.0],
		},
		"gotas": [
			["garra.R", Vector3(-0.47, -0.73, 0.04), 0.5],
			["garra.R", Vector3(-0.22, -0.35, 0.02), 0.35],
			["garra.L", Vector3(0.16, -0.44, 0.22), 0.5],
			["cabeca", Vector3(-0.08, -0.45, 0.45), 0.55],
			["cabeca", Vector3(0.1, -0.5, 0.3), 0.4],
		],
		"pele": {
			"balanco": 0.09, "ritmo": 0.9, "onda": 1.7, "metal": 0.15,
			"brilho_cor": Color(0.75, 0.55, 0.9), "brilho_limiar": 0.9, "borda_cor": ROXO,
		},
		"voz": "res://assets/sounds/criaturas/taran/taran_",
		"sons": "res://assets/sounds/criaturas/taran/",
		"vozes": {"grito": 3, "ataque": 3, "dor": 3, "ronco": 3, "morte": 1},
		"acompanhar": PackedStringArray(["cabeca", "garra.R", "garra.L"]),
	}


func _ready() -> void:
	super._ready()
	_giro_taxa = 2.6
	_aceleracao = 4.0
	_espera = {"garras": 0.0, "tentaculos": _agora() + 2.5, "esfera": _agora() + 5.0, "grito": _agora() + 6.0,
		"mergulho": _agora() + 7.0, "veu": _agora() + 5.0, "agarrar": _agora() + 5.0}


func _distancia_ideal() -> float:
	return 6.0


func _corpo_a_corpo() -> Array:
	return ["garras", "agarrar"]


func _escolher(d: float) -> String:
	if _seguidos >= 2:
		if _pode("grito"):
			return "grito"
		if _pode("tentaculos"):
			return "tentaculos"
		if _pode("mergulho"):
			return "mergulho"
	if d < 2.4 and _pode("agarrar") and _rng.randf() < 0.3:
		return "agarrar"
	if d < 4.0 and _pode("garras"):
		return "garras"
	if d < 7.5 and _pode("grito") and _rng.randf() < 0.35:
		return "grito"
	if (d > 13.0 or _rng.randf() < 0.15) and d < 32.0 and _pode("mergulho"):
		return "mergulho"
	if d > 3.5 and d < 22.0 and _pode("tentaculos"):
		return "tentaculos"
	if d > 7.0 and d < 26.0 and _pode("esfera"):
		return "esfera"
	return ""


func _filtrar_dano(zona: String, quanto: int) -> int:
	if is_instance_valid(_veu):
		_veu_vida -= quanto
		Poderes.escudo_acertado(_veu, _centro_da_zona(zona))
		if _veu_vida <= 0:
			_quebra_veu()
		return 0
	return quanto


func _ao_levar_dano(_zona: String, quanto: int) -> void:
	_apanhou += quanto
	if _apanhou >= max_health * 0.1 and _acao == "" and _pode("veu"):
		_apanhou = 0.0
		_fazer("veu")


func _physics_process(delta: float) -> void:
	_apanhou = maxf(0.0, _apanhou - delta * max_health * 0.025)
	super._physics_process(delta)


# ============================================================ ações

func _acao_garras() -> void:
	falar("ataque")
	var ordem := [["garra_d_armar", "garra_d_fechar"], ["garra_e_armar", "garra_e_fechar"]]
	if _rng.randf() < 0.5:
		ordem.reverse()
	for g in ordem:
		_olhar_para = player.global_position if is_instance_valid(player) else _olhar_para
		_pose(String(g[0]), 0.2)
		if not await _ate(0.45):
			return
		_vel_desejada = _para_jogador() * 3.0
		_pose(String(g[1]), 0.08)
		_vento(0.6)
		if not await _ate(0.12):
			return
		_vel_desejada = Vector3.ZERO
		if _acertar(4.2, 75.0, 16, 3.0, 0.3):
			Sangue.estouro(get_tree().current_scene, player.global_position + Vector3.UP * 1.1, -_para_jogador(), 1.1)
		if not await _ate(0.25):
			return
	_soltar_poses(0.35)
	_recarregar("garras", 2.6)
	await _ate(0.4)


## Os tentáculos do chão: um atrás do outro, seguindo o Maycow.
func _acao_tentaculos() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("invocar", 0.35)
	_brilho_alvo = 2.0
	_agitacao_alvo = 1.4
	falar("grito", -3.0)
	som("abismo", 0.0, 0.8)
	if not await _ate(0.7):
		return
	var cena := get_tree().current_scene
	var quantos := 5 if float(current_health) / float(max_health) < 0.5 else 3
	for i in quantos:
		if not is_instance_valid(player):
			break
		# mira onde ele vai estar
		var vel := Vector3.ZERO
		if player is CharacterBody3D:
			vel = (player as CharacterBody3D).velocity
			vel.y = 0.0
		var alvo := player.global_position + vel * 0.6
		var chao := _no_chao(alvo)
		if chao != Vector3.INF:
			Magia.tentaculo_do_chao(cena, chao, ROXO, 0.85, 14, 3.4)
		if not await _ate(0.55):
			break
	_brilho_alvo = 0.0
	_agitacao_alvo = 0.5
	_recarregar("tentaculos", 7.0)
	await _ate(0.6)


func _acao_esfera() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("esfera", 0.35)
	_brilho_alvo = 1.6
	som("abismo", 0.0, 1.2)
	# a esfera nasce entre as garras e cresce
	var gr: Vector3 = pose.mundo.get("garra.R", global_position + Vector3.UP * 1.4) as Vector3
	var gl: Vector3 = pose.mundo.get("garra.L", global_position + Vector3.UP * 1.4) as Vector3
	_esfera_luz = Magia.luz(self, ROXO, 0.0, 5.0)
	_esfera_luz.global_position = (gr + gl) * 0.5
	create_tween().tween_property(_esfera_luz, "light_energy", 4.0, 0.9)
	if not await _ate(1.0):
		return
	if is_instance_valid(player):
		var de := (gr + gl) * 0.5 - global_basis.z * 0.6
		Magia.projetil(get_tree().current_scene, de, player, ROXO, 7.0, 18, 1.8, 0.45, 0.0,
			"res://assets/sounds/criaturas/taran/abismo.ogg")
		falar("ataque")
	if is_instance_valid(_esfera_luz):
		_esfera_luz.queue_free()
	_brilho_alvo = 0.0
	_recarregar("esfera", 8.0)
	await _ate(0.6)


func _acao_grito() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("grito", 0.25)
	_brilho_alvo = 3.0
	if not await _ate(0.45):
		return
	falar("grito", 5.0)
	som("coroa", 2.0)
	_tremer(1.0)
	Magia.anel(get_tree().current_scene, global_position, 8.0, 13, ROXO, 0.7)
	var cab: Vector3 = pose.mundo.get("cabeca", global_position + Vector3.UP * 2.3) as Vector3
	Magia.estouro(get_tree().current_scene, cab + Vector3.UP * 0.4, ROXO.lightened(0.4), Color(ROXO.r, ROXO.g, ROXO.b, 0.0), 50, 1.5)
	if not await _ate(1.0):
		return
	_brilho_alvo = 0.0
	_recarregar("grito", 10.0)
	await _ate(0.3)


## Afunda na poça do abismo e emerge do lado do Maycow, rasgando.
func _acao_mergulho() -> void:
	var ate := _ponto_no_chao_perto(2.8, 4.0)
	if ate == Vector3.INF:
		_recarregar("mergulho", 4.0)
		return
	_vel_desejada = Vector3.ZERO
	var cena := get_tree().current_scene
	Magia.poca(cena, global_position, ROXO, 2.0, 1.4)
	_pose("afundar", 0.8)
	falar("ronco", 4.0)
	som("abismo", 2.0, 0.7)
	if not await _ate(0.6):
		return
	Magia.poca(cena, ate, ROXO, 2.0, 1.6)
	var tinta := func(onde: Vector3) -> void:
		Magia.estouro(cena, onde + Vector3.UP * 0.4, Color(0.08, 0.02, 0.1, 0.95), Color(0.02, 0.0, 0.03, 0.0), 40, 1.6, false)
	if not await _teleportar(ate, 0.35, 0.2, tinta):
		return
	_soltar_poses(0.5)
	som("abismo", 3.0, 1.0)
	Magia.tentaculo_do_chao(cena, global_position + _para_jogador() * 1.5, ROXO, 0.3, 10, 3.0)
	if not await _ate(0.5):
		return
	_recarregar("mergulho", 11.0)
	_espera["garras"] = 0.0
	await _acao_garras()


func _acao_veu() -> void:
	_vel_desejada = Vector3.ZERO
	_pose("veu", 0.25)
	som("asas", 0.0, 0.7)
	_veu = Magia.escudo(self, 1.9, 1.5, ROXO)
	_veu_vida = int(max_health * 0.12)
	var t := 0.0
	while t < 4.0 and is_instance_valid(_veu):
		if not await _ate(0.1):
			return
		t += 0.1
	if is_instance_valid(_veu):
		Poderes.apagar_escudo(_veu)
		_veu = null
	_recarregar("veu", 13.0)
	await _ate(0.3)


func _quebra_veu() -> void:
	if not is_instance_valid(_veu):
		return
	var v := _veu
	_veu = null
	Magia.estouro(get_tree().current_scene, v.global_position, ROXO.lightened(0.5), Color(ROXO.r, ROXO.g, ROXO.b, 0.0), 60, 1.6)
	som("veu_quebra", 3.0)
	Poderes.apagar_escudo(v)
	_recarregar("veu", 15.0)
	_interromper()
	_fazer("cambalear")


func _acao_agarrar() -> void:
	_pose("agarrao", 0.15)
	_vel_desejada = _para_jogador() * 3.5
	falar("ataque")
	if not await _ate(0.3):
		return
	_vel_desejada = Vector3.ZERO
	if not _tentar_agarrar():
		_acertar(2.8, 60.0, 12, 2.6)
	_recarregar("agarrar", 12.0)
	await _ate(0.5)


func _limpar_acao() -> void:
	if is_instance_valid(_veu):
		Poderes.apagar_escudo(_veu)
	_veu = null
	if is_instance_valid(_esfera_luz):
		_esfera_luz.queue_free()


# ============================================================ corpo

func _posar(pn: Node, dt: float) -> void:
	var p := pn as Pose
	_tp += dt
	var acao := _peso_acao()
	var livre := 1.0 - acao
	var anda := clampf(_vel_plana / 1.6, 0.0, 1.0)
	var resp := sin(_tp * 0.9)

	# ele não anda: desliza, o tronco ondulando como cobra e a base girando
	var onda := _passo_fase * TAU
	p.g("base", EIXO_Y, sin(onda) * 10.0 * anda + sin(_tp * 0.4) * 5.0 * livre)
	p.g("tronco", EIXO_Z, sin(onda + 0.8) * 7.0 * anda + sin(_tp * 0.7) * 3.0 * livre)
	p.g("tronco", EIXO_X, 6.0 * anda + resp * 2.0 * livre)
	p.g("peito", EIXO_Z, -sin(onda + 1.6) * 6.0 * anda)
	p.g("peito", EIXO_X, resp * 3.0 * livre)
	p.g("cabeca", EIXO_X, -resp * 4.0 * livre)
	p.g("cabeca", EIXO_Y, sin(_tp * 0.35) * 14.0 * livre)
	p.d("root", Vector3(0.0, sin(_tp * 1.6) * 0.04 + sin(onda * 2.0) * 0.03 * anda, 0.0))

	# braços pendurados, garras se abrindo e fechando devagar
	p.g("braco.R", EIXO_Z, (sin(_tp * 0.8) * 5.0) * livre)
	p.g("braco.L", EIXO_Z, (-sin(_tp * 0.8 + 1.0) * 5.0) * livre)
	p.g("antebraco.R", EIXO_X, sin(_tp * 1.3) * 6.0 * livre + sin(onda) * 8.0 * anda)
	p.g("antebraco.L", EIXO_X, sin(_tp * 1.3 + 2.0) * 6.0 * livre - sin(onda) * 8.0 * anda)

	# as asas abrem e fecham devagar (o rei respira), dobram pra trás deslizando
	for s in [1.0, -1.0]:
		var lado := ".L" if s > 0.0 else ".R"
		p.g("asa_1" + lado, EIXO_Z, s * (sin(_tp * 0.9) * 8.0 * livre - 15.0 * anda))
		p.g("asa_1" + lado, EIXO_Y, s * 25.0 * anda)
		p.g("asa_2" + lado, EIXO_Z, s * sin(_tp * 0.9 - 0.7) * 10.0 * livre)

	_aplicar_poses(p, POSES, dt)
