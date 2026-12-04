extends "res://scripts/cutscenes/cutscene_cap1.gd"

## O PASTOR NO TRONO (arena 3, Capítulo 5) — a última conversa do jogo.
##
## O Maycow chega ao pé da escadaria do zigurate; lá em cima o Pastor Seco,
## sentado no trono dele, a taça de sangue na mão esquerda. A conversa vem nas
## caixas do jeito Resident Evil (o mesmo padrão da Drizzi no cemitério): ele
## diz que o Maycow não vai libertar o Jimmy das amarras do mundo paralelo.
## Daí ele ergue a taça de leve e a joga no chão olhando pro Maycow (a câmera
## pega de alguns ângulos, em câmera lenta), levanta devagar, desce, pega o
## Maycow pelo pescoço e o arremessa longe (os olhos do Maycow:
## `pastor_agarrao.gd`, sem dano). A tela apaga e volta: a luta.
##
## O Maycow daqui é um DUBLÊ do parasita (o mesmo `maycow_lopes.glb`, o braço
## esquerdo em chamas), como no fim da cena do amuleto: o corpo do player fica
## escondido até o agarrão, que é em primeira pessoa.

const MODELO_PARASITA := "res://assets/3d_model/player/Maycow Lopes/maycow_lopes.glb"
const FOGO_PARASITA := preload("res://scenes/effects/parasite_fire.tscn")
const SOM_TROVAO := "res://assets/sounds/capitulo_4/erupcao_fogo.ogg"
const SOM_BATIMENTO := "res://assets/sounds/igreja/batimento_lento.ogg"

## [quem ("p" o Pastor, "m" o Maycow), chave]
const FALAS := [
	["p", "CAP5_PASTOR_1"],
	["p", "CAP5_PASTOR_2"],
	["m", "CAP5_PASTOR_MAYCOW_1"],
	["p", "CAP5_PASTOR_3"],
	["p", "CAP5_PASTOR_4"],
	["m", "CAP5_PASTOR_MAYCOW_2"],
	["p", "CAP5_PASTOR_5"],
	["p", "CAP5_PASTOR_6"],
]

var pastor: CharacterBody3D
var taca: Node3D
var trono := Vector3.ZERO
var _duble: Node3D
var _onde_maycow := Vector3.ZERO
var _para_trono := Vector3.FORWARD


func rodar(dono: Node3D, jogador: CharacterBody3D, chefe: CharacterBody3D, a_taca: Node3D,
		pos_trono: Vector3) -> void:
	pastor = chefe
	taca = a_taca
	trono = pos_trono
	travar(dono, jogador, 50.0, "arena")
	esconder_modelo(true)
	# as mãos e a arma de primeira pessoa (filhas da câmera dele) boiariam no
	# lugar do Maycow, ao lado do dublê
	var cam_j = jogador.get("camera")
	if cam_j is Node3D:
		(cam_j as Node3D).visible = false
	_onde_maycow = _chao(jogador.global_position)
	_para_trono = trono - _onde_maycow
	_para_trono.y = 0.0
	_para_trono = _para_trono.normalized()
	_montar_duble()
	_luz_de_cena()
	_musica(-24.0, 2.0)
	_som(SOM_BATIMENTO, 1.0, -6.0)

	await _chegada()
	if vale():
		await _conversa()
	if vale():
		await _taca_no_chao()
	if vale():
		await _levanta_e_desce()
	if vale():
		await _agarrao()
	if vale():
		await escurecer(1.0, 0.2)
		await esperar(0.5)
	_limpar()
	_musica(-11.0, 2.5)
	encerrar(0.9)
	await terminou


# ============================================================ os planos

## De costas pro Maycow, baixo: a escadaria e o trono lá em cima.
func _chegada() -> void:
	var atras := _onde_maycow - _para_trono * 3.4 + Vector3.UP * 1.3 + _lado() * 0.9
	await plano(atras, trono + Vector3.UP * 2.0, atras + _para_trono * 1.2 + Vector3.UP * 0.3,
		trono + Vector3.UP * 1.6, 3.2)
	if not vale():
		return
	# ele, de baixo, a câmera subindo a escadaria
	var de := trono + Vector3(2.6, 0.6, 7.0)
	await plano(de, _cabeca_dele(), trono + Vector3(1.4, 1.4, 3.6), _cabeca_dele(), 3.6)


func _conversa() -> void:
	var n_p := 0
	for f in FALAS:
		var quem: String = f[0]
		fala(tr("PASTOR_NOME_FALA") if quem == "p" else "Maycow", String(f[1]))
		var qual := n_p
		if quem == "p":
			n_p += 1
		foco(3.0 if quem == "p" else 2.0, 6.0, 0.05)
		await esperar_fala(func(k: float) -> void:
			if quem == "m":
				_plano_do_maycow(k)
			else:
				_plano_do_pastor(qual, k), 4.0)
		if not vale():
			return
	await fechar_falas()


## Os planos dele, revezando: de frente e de baixo, de lado no trono, a
## cabeça bem de perto, e de longe (o trono gigante atrás).
func _plano_do_pastor(i: int, k: float) -> void:
	var c := _cabeca_dele()
	match i % 4:
		0:
			plantar(trono + Vector3(0.9, 1.3, 4.4 - k * 0.4), c)
		1:
			plantar(trono + Vector3(2.8 - k * 0.3, 1.8, 1.4), c + Vector3(0, -0.3, 0))
		2:
			plantar(c + Vector3(-0.7, -0.15, 1.5 - k * 0.2), c)
		3:
			# da escadaria, de baixo: ele e o trono gigante atrás
			plantar(trono + Vector3(-1.8, -1.2 + k * 0.3, 9.5), trono + Vector3(0.0, 2.0, 0.0))


## O Maycow lá embaixo: por cima do ombro dele, olhando pro trono, e de frente
## (a câmera nunca fica na boca de quem fala: a boca não mexe).
func _plano_do_maycow(k: float) -> void:
	var ombro := _onde_maycow + Vector3.UP * 1.75 - _para_trono * 1.1 + _lado() * 0.55
	plantar(ombro + _para_trono * k * 0.2, trono + Vector3.UP * 1.8)


## Ele ergue a taça de leve, olhando pro Maycow, e joga no chão.
func _taca_no_chao() -> void:
	var pose = pastor.get("pose")
	var c := _cabeca_dele()
	# ergue: o braço sobe um pouco (do jeito de quem brinda)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(pose, "taca", 0.55, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(pose, "lancar", 0.45, 0.9).set_trans(Tween.TRANS_SINE)
	await plano(c + Vector3(0.9, -0.3, 1.7), c, c + Vector3(0.6, -0.1, 1.3), c + Vector3(0.0, 0.1, 0.0), 1.6)
	if not vale():
		return
	# e solta: a mão desce de uma vez, a taça voa pro chão na frente do trono
	var queda := _chao(trono + Vector3(0.6, 0.5, 3.0))
	var luz_taca := OmniLight3D.new()
	luz_taca.light_color = Color(1.0, 0.55, 0.35)
	luz_taca.light_energy = 4.5
	luz_taca.omni_range = 3.0
	cena.add_child(luz_taca)
	luz_taca.global_position = queda + Vector3(-0.4, 0.6, 0.6)
	_luzes.append(luz_taca)
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(pose, "lancar", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw2.tween_property(pose, "taca", 0.0, 0.3)
	Engine.time_scale = 0.45
	taca.arremessar(queda, 0.55)
	# a câmera no chão, esperando a taça
	await plano(queda + Vector3(-0.9, 0.22, 0.75), queda + Vector3(0, 0.15, 0), queda + Vector3(-0.75, 0.18, 0.6),
		queda, 0.55 * 0.45 + 0.05)
	impacto(0.6, Color(1.0, 0.6, 0.55))
	tremer(0.3)
	await esperar(0.35)
	Engine.time_scale = 1.0
	if not vale():
		return
	# ele olhando pro Maycow, a taça espirrada no chão entre os dois
	# da altura da taça amassada, subindo até o rosto dele
	await plano(queda + Vector3(0.45, 0.2, 0.9), queda, queda + Vector3(0.4, 0.5, 1.2), c, 2.2)


## Levanta devagar (de baixo, de lado), ruge, e desce até o Maycow.
func _levanta_e_desce() -> void:
	_som(SOM_TROVAO, 0.6, -4.0)
	pastor.levantar(2.8)
	var de := trono + Vector3(-2.4, 0.4, 2.6)
	await plano(de, trono + Vector3(0, 1.4, 0), de + Vector3(0.0, 0.3, 0.4), trono + Vector3(0, 2.4, 0), 3.0)
	if not vale():
		return
	pastor.falar("rugido")
	impacto(0.8, Color(1.0, 0.35, 0.2))
	tremer(0.6)
	await plano(trono + Vector3(1.2, 1.4, 4.4), _cabeca_dele(), trono + Vector3(0.9, 1.3, 3.6), _cabeca_dele(), 1.6)
	if not vale():
		return
	# vem até a beira da escadaria: de costas pro Maycow, ele crescendo
	var beira := Vector3(trono.x, trono.y, -35.8)
	pastor.andar_ate(beira, 1.7)
	var atras := _onde_maycow - _para_trono * 2.8 + Vector3.UP * 1.1 - _lado() * 0.8
	await plano(atras, trono + Vector3.UP * 2.0, atras + _para_trono * 0.4, beira + Vector3.UP * 2.2, 2.6)
	if not vale():
		return
	# o corte: ele já desceu e está a poucos passos
	var perto := _onde_maycow + _para_trono * 4.6
	pastor.global_position = _chao(perto)
	var para_m := _onde_maycow - pastor.global_position
	pastor.rotation.y = atan2(-para_m.x, -para_m.z)
	var ate := _onde_maycow + _para_trono * 1.25
	pastor.andar_ate(_chao(ate), 1.5)
	var baixo := _onde_maycow + _lado() * 2.6 + _para_trono * 1.6 + Vector3.UP * 0.5
	await plano(baixo, pastor.global_position + Vector3.UP * 2.0, baixo + Vector3.UP * 0.1,
		_onde_maycow + _para_trono * 1.4 + Vector3.UP * 1.9, 2.3)


## Pega pelo pescoço e joga longe (os olhos do Maycow).
func _agarrao() -> void:
	# o corpo de verdade toma o lugar do dublê, olhando pra ele
	if is_instance_valid(_duble):
		_duble.queue_free()
		_duble = null
	player.global_position = _onde_maycow + Vector3.UP * 1.0
	player.velocity = Vector3.ZERO
	player.rotation.y = atan2(-_para_trono.x, -_para_trono.z)
	cam.current = false
	# a tela já vai apagando enquanto ele voa (o lambda copia variável local:
	# a bandeira mora num dicionário)
	var estado := {"fim": false}
	var pegar := func() -> void:
		await pastor.agarrar_na_cutscene(player)
		estado["fim"] = true
	pegar.call()
	await esperar(2.3)
	escurecer(1.0, 0.5)
	while not estado["fim"] and is_inside_tree():
		await get_tree().process_frame
	if is_instance_valid(cam):
		cam.make_current()


# ============================================================ apoio

func _cabeca_dele() -> Vector3:
	var pose = pastor.get("pose") if is_instance_valid(pastor) else null
	if pose and pose.cabeca_mundo != Vector3.ZERO:
		return pose.cabeca_mundo
	return pastor.global_position + Vector3.UP * 1.9


func _lado() -> Vector3:
	return Vector3(-_para_trono.z, 0.0, _para_trono.x)


func _chao(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 10.0, 3)
	if is_instance_valid(player):
		q.exclude = [player.get_rid()]
	var c := cena.get_world_3d().direct_space_state.intersect_ray(q)
	return c["position"] if c else p


## O dublê do parasita, de pé no lugar do Maycow, olhando pro trono.
func _montar_duble() -> void:
	_duble = Node3D.new()
	_duble.name = "maycow_duble_trono"
	cena.add_child(_duble)
	_duble.global_position = _onde_maycow
	_duble.look_at(_onde_maycow + _para_trono, Vector3.UP)
	var m := (load(MODELO_PARASITA) as PackedScene).instantiate() as Node3D
	m.rotation.y = PI
	_duble.add_child(m)
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(&"Idle_11"):
		# só o trecho calmo do Idle_11 (no começo ele leva as mãos ao chapéu)
		ap.get_animation(&"Idle_11").loop_mode = Animation.LOOP_PINGPONG
		ap.play_section(&"Idle_11", 3.0, 4.8, -1, 0.7)
	var sk := m.find_child("Skeleton3D", true, false) as Skeleton3D
	var malha := m.find_child("char1", true, false) as Node3D
	if sk and malha:
		var fogo = FOGO_PARASITA.instantiate()
		fogo.mask_skeleton = sk
		fogo.mask_bone_from = "LeftArm"
		fogo.mask_bone_to = "LeftHand"
		fogo.flame_opacity = 0.3
		fogo.fade_in = 0.2
		malha.add_child(fogo)
		fogo.ignite(malha)


var _luzes: Array = []

## A noite da arena deixava o Pastor só em silhueta: uma luz de recorte nele
## (de frente e de cima, quente) e uma vermelha por trás, só na cutscene.
func _luz_de_cena() -> void:
	var chave := SpotLight3D.new()
	chave.light_color = Color(1.0, 0.72, 0.55)
	chave.light_energy = 5.0
	chave.spot_range = 16.0
	chave.spot_angle = 26.0
	cena.add_child(chave)
	chave.global_position = trono + Vector3(2.5, 6.0, 7.0)
	chave.look_at(trono + Vector3(0.0, 1.4, 0.0), Vector3.UP)
	_luzes.append(chave)
	var recorte := OmniLight3D.new()
	recorte.light_color = Color(1.0, 0.15, 0.08)
	recorte.light_energy = 3.0
	recorte.omni_range = 4.0
	cena.add_child(recorte)
	recorte.global_position = trono + Vector3(0.0, 3.2, -1.5)
	_luzes.append(recorte)
	# e uma fraca no Maycow, lá embaixo
	var pe := OmniLight3D.new()
	pe.light_color = Color(0.9, 0.6, 0.45)
	pe.light_energy = 1.2
	pe.omni_range = 4.5
	cena.add_child(pe)
	pe.global_position = _onde_maycow + Vector3.UP * 2.5 + _para_trono * 1.2
	_luzes.append(pe)


func _limpar() -> void:
	Engine.time_scale = 1.0
	var cam_j = player.get("camera") if is_instance_valid(player) else null
	if cam_j is Node3D:
		(cam_j as Node3D).visible = true
	for l in _luzes:
		if is_instance_valid(l):
			l.queue_free()
	_luzes.clear()
	if is_instance_valid(_duble):
		_duble.queue_free()
	_duble = null


func _musica(volume: float, duracao: float) -> void:
	var p = GlobalUtils.get("_musica")
	if p is AudioStreamPlayer and is_instance_valid(p):
		create_tween().tween_property(p, "volume_db", volume, duracao)


func _som(caminho: String, tom: float, volume: float) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var a := AudioStreamPlayer.new()
	a.stream = load(caminho)
	a.pitch_scale = tom
	a.volume_db = volume
	add_child(a)
	a.play()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	super._exit_tree()
