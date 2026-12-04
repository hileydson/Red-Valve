extends "res://scripts/cutscenes/cutscene_cap1.gd"

## O LEO WEAKY (arena 2, Capítulo 4) — a chegada no Adro Partido.
##
## O Maycow chega perto do adro. A Boca, lá embaixo da grelha, respira mais
## forte, como se sentisse ele. Uma risada aguda vem de cima: no alto da
## ruína, agachado num pouso, o Leo — magro, curvado, a cabeça dando tranco de
## bicho. A conversa vem nas caixas do jeito Resident Evil (o mesmo da Drizzi
## e do Pastor). Daí ele guincha e salta lá de cima até a grelha, em câmera
## lenta; cai, levanta a cabeça pro Maycow, ergue as mãos e puxa a labareda da
## Boca pra cima. A tela apaga: a luta.
##
## O Maycow daqui é um DUBLÊ do parasita (`maycow_lopes.glb`, o braço esquerdo
## em chamas), como na cena do Pastor: o corpo do player fica escondido.

const MODELO_PARASITA := "res://assets/3d_model/player/Maycow Lopes/maycow_lopes.glb"
const FOGO_PARASITA := preload("res://scenes/effects/parasite_fire.tscn")
const SOM_BATIMENTO := "res://assets/sounds/igreja/batimento_lento.ogg"

## [quem ("l" o Leo, "m" o Maycow), chave]
const FALAS := [
	["l", "CAP4_LEO_1"],
	["l", "CAP4_LEO_2"],
	["m", "CAP4_LEO_MAYCOW_1"],
	["l", "CAP4_LEO_3"],
	["l", "CAP4_LEO_4"],
	["m", "CAP4_LEO_MAYCOW_2"],
]

var leo: CharacterBody3D
var centro := Vector3.ZERO
var _duble: Node3D
var _onde_maycow := Vector3.ZERO
var _para_centro := Vector3.FORWARD


func rodar(dono: Node3D, jogador: CharacterBody3D, chefe: CharacterBody3D, o_centro: Vector3) -> void:
	leo = chefe
	centro = o_centro
	travar(dono, jogador, 55.0, "arena")
	esconder_modelo(true)
	var cam_j = jogador.get("camera")
	if cam_j is Node3D:
		(cam_j as Node3D).visible = false
	_onde_maycow = _chao(jogador.global_position)
	_para_centro = centro - _onde_maycow
	_para_centro.y = 0.0
	_para_centro = _para_centro.normalized()
	_montar_duble()
	_som(SOM_BATIMENTO, 1.0, -6.0)

	await _chegada()
	if vale():
		await _conversa()
	if vale():
		await _salto()
	if vale():
		await _labareda()
	if vale():
		await escurecer(1.0, 0.4)
		await esperar(0.4)
	_limpar()
	encerrar(0.8)
	await terminou


# ============================================================ os planos

## Por cima do ombro: o adro e a grelha; a Boca respira forte. Uma risada lá
## de cima, e a câmera sobe a ruína até ele.
func _chegada() -> void:
	var atras := _onde_maycow - _para_centro * 2.6 + Vector3.UP * 1.9 + _lado() * 0.7
	cena.call("boca_avisar", true)
	await plano(atras, centro + Vector3.UP * 0.5, atras + _para_centro * 1.0, centro + Vector3.UP * 0.8, 2.6)
	cena.call("boca_avisar", false)
	if not vale():
		return
	leo.falar("riso")
	# de baixo, uns metros na frente dele, olhando pra cima: ele lá no alto,
	# recortado no céu (o raio garante que nenhuma torre fica no meio)
	var c := _cabeca_dele()
	# (pouco abaixo dele e bem pra fora: mais embaixo, a própria beira em que
	# ele está agachado tapava meia tela)
	var de := _sem_parede(c + _para_ele() * 11.0 + Vector3.DOWN * 3.0, c)
	var ate := _sem_parede(c + _para_ele() * 8.0 + Vector3.DOWN * 2.0, c)
	await plano(de, c + Vector3.DOWN * 1.5, ate, c, 2.8)
	if not vale():
		return
	# a cara dele de perto, de baixo, a cabeça dando tranco
	await plano(_perto_dele(1.8, -0.4, 0.5), _cabeca_dele(), _perto_dele(1.4, -0.25, 0.3), _cabeca_dele(), 2.2)


func _conversa() -> void:
	var n_l := 0
	for f in FALAS:
		var quem: String = f[0]
		fala(tr("LEO_NOME_FALA") if quem == "l" else "Maycow", String(f[1]))
		var qual := n_l
		if quem == "l":
			n_l += 1
		foco(1.6 if quem == "l" else 2.0, 6.0, 0.05)
		await esperar_fala(func(k: float) -> void:
			if quem == "m":
				_plano_do_maycow(k)
			else:
				_plano_do_leo(qual, k), 4.0)
		if not vale():
			return
	await fechar_falas()


## Os planos dele, revezando: a cara de baixo, de perfil contra o céu, de
## trás do ombro dele olhando o Maycow lá embaixo, e a ruína inteira.
func _plano_do_leo(i: int, k: float) -> void:
	var c := _cabeca_dele()
	match i % 4:
		0:
			plantar(_sem_parede(_perto_dele(1.5 - k * 0.2, -0.35, 0.4), c), c)
		1:
			var lado := Vector3(-_para_ele().z, 0.0, _para_ele().x)
			plantar(_sem_parede(c + lado * (1.7 - k * 0.2) + Vector3.UP * 0.1, c), c)
		2:
			# por cima do ombro dele: o Maycow pequeno lá embaixo, no adro
			plantar(_sem_parede(c - _para_ele() * 1.0 + Vector3.UP * 0.5, c), _onde_maycow + Vector3.UP * 1.0)
		3:
			plantar(_sem_parede(c + _para_ele() * (6.0 + k) + Vector3.DOWN * 2.5, c), c)


## O Maycow olhando pra cima (por cima do ombro, a ruína e o Leo lá no alto).
func _plano_do_maycow(k: float) -> void:
	var ombro := _onde_maycow + Vector3.UP * 1.45 - _para_ele_de_baixo() * 0.85 + _lado() * 0.45
	plantar(ombro + _para_ele_de_baixo() * k * 0.15, _cabeca_dele())


## O salto: lá de cima até a grelha, em câmera lenta.
func _salto() -> void:
	var de := leo.global_position
	var queda := _chao(centro + Vector3.UP * 2.0)
	var cam_baixo := centro + (_onde_maycow - centro).normalized() * 5.5 + Vector3.UP * 0.8 + _lado() * 2.0
	# ele agacha e guincha (de perto)
	plantar(_perto_dele(2.2, -0.2, 0.0), _cabeca_dele())
	Engine.time_scale = 0.5
	var estado := {"fim": false}
	var pular := func() -> void:
		await leo.saltar_ate(queda, 1.7, 8.0)
		estado["fim"] = true
	pular.call()
	await esperar(0.32)
	# do adro, a câmera segue o corpo no ar até ele cair na frente dela
	while not estado["fim"] and vale():
		plantar(cam_baixo, leo.global_position + Vector3.UP * 1.0)
		await get_tree().process_frame
	Engine.time_scale = 1.0
	if not vale():
		return
	impacto(0.9, Color(1.0, 0.7, 0.5))
	tremer(0.8)
	await esperar(0.5)


## Ele levanta a cabeça pro Maycow, ergue as mãos e a Boca sobe nele.
func _labareda() -> void:
	var c := _cabeca_dele()
	var baixo := leo.global_position + (_onde_maycow - leo.global_position).normalized() * 3.6 \
		+ Vector3.UP * 0.4 + _lado() * 1.2
	var estado := {"fim": false}
	var fazer := func() -> void:
		await leo.labareda_da_intro()
		estado["fim"] = true
	fazer.call()
	await plano(baixo, c, baixo + Vector3.UP * 0.2 - _lado() * 0.4, c + Vector3.UP * 0.4, 2.2)
	if not vale():
		return
	# o fogo subindo atrás dele: mais longe, ele inteiro recortado na labareda
	var longe := leo.global_position + (_onde_maycow - leo.global_position).normalized() * 7.5 + Vector3.UP * 1.4
	await plano(longe, leo.global_position + Vector3.UP * 1.6, longe + Vector3.UP * 0.6,
		leo.global_position + Vector3.UP * 2.6, 1.6)
	impacto(0.7, Color(1.0, 0.55, 0.3))
	tremer(0.7)
	while not estado["fim"] and vale():
		await get_tree().process_frame


# ============================================================ apoio

func _cabeca_dele() -> Vector3:
	var pose = leo.get("pose") if is_instance_valid(leo) else null
	if pose and pose.cabeca_mundo != Vector3.ZERO:
		return pose.cabeca_mundo
	return leo.global_position + Vector3.UP * 1.7


## Da cabeça dele pra onde o Maycow está (no plano).
func _para_ele() -> Vector3:
	var d := _onde_maycow - leo.global_position
	d.y = 0.0
	return d.normalized() if d.length() > 0.1 else Vector3.BACK


## Do Maycow pra ele (no plano).
func _para_ele_de_baixo() -> Vector3:
	return -_para_ele()


## Um ponto perto da cara dele, do lado do Maycow: `dist` m na frente,
## `dy` acima/abaixo, `lado` pro lado.
func _perto_dele(dist: float, dy: float, lado: float) -> Vector3:
	var c := _cabeca_dele()
	var f := _para_ele()
	var l := Vector3(-f.z, 0.0, f.x)
	return c + f * dist + Vector3.UP * dy + l * lado


## A câmera em `pos` olhando `alvo`: se alguma coisa do cenário fica no meio,
## ela anda pra perto do alvo até passar do obstáculo.
func _sem_parede(pos: Vector3, alvo: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(alvo, pos, 3)
	var ex: Array[RID] = []
	if is_instance_valid(leo):
		ex.append(leo.get_rid())
	if is_instance_valid(player):
		ex.append(player.get_rid())
	q.exclude = ex
	var c := cena.get_world_3d().direct_space_state.intersect_ray(q)
	if c:
		return (c["position"] as Vector3).lerp(alvo, 0.12)
	return pos


func _lado() -> Vector3:
	return Vector3(-_para_centro.z, 0.0, _para_centro.x)


func _chao(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 10.0, 3)
	var ex: Array[RID] = []
	if is_instance_valid(player):
		ex.append(player.get_rid())
	if is_instance_valid(leo):
		ex.append(leo.get_rid())
	q.exclude = ex
	var c := cena.get_world_3d().direct_space_state.intersect_ray(q)
	return c["position"] if c else p


func _montar_duble() -> void:
	_duble = Node3D.new()
	_duble.name = "maycow_duble_leo"
	cena.add_child(_duble)
	_duble.global_position = _onde_maycow
	_duble.look_at(_onde_maycow + _para_centro, Vector3.UP)
	var m := (load(MODELO_PARASITA) as PackedScene).instantiate() as Node3D
	m.rotation.y = PI
	_duble.add_child(m)
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(&"Idle_11"):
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


func _limpar() -> void:
	Engine.time_scale = 1.0
	var cam_j = player.get("camera") if is_instance_valid(player) else null
	if cam_j is Node3D:
		(cam_j as Node3D).visible = true
	if is_instance_valid(_duble):
		_duble.queue_free()
	_duble = null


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
