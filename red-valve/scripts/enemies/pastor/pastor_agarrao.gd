extends Node

## O AGARRÃO DO PASTOR SECO: ele pega o Maycow pelo PESCOÇO com a mão esquerda,
## levanta do chão, aperta, puxa pra perto e dá uma cabeçada — e arremessa.
##
## Os olhos do Maycow (a câmera de primeira pessoa com as mãos de
## `player_cutscene_fp.tscn`, as mesmas do agarrão da cidade) ficam presos na
## mão dele o tempo todo, as mãos do Maycow agarradas no braço que o segura.
## O `player_grab.gd` não serve aqui: ele só vale pro Maycow normal fora da
## arena, e é o parasita que luta na arena 3.
##
##   rodar(pastor, jogador)                  na luta: aperto, cabeçada, voo
##   rodar(pastor, jogador, true)            na cutscene do trono: só pega e
##                                           arremessa, sem dano
##
## O voo acaba no chão, um pouco pra trás: o corpo do player só é
## teleportado no fim (até lá ele fica onde estava, escondido).

signal terminou

const CENA_FP := "res://scenes/player/cutscene_fp/player_cutscene_fp.tscn"
const Poderes := preload("res://scripts/enemies/pastor/pastor_poderes.gd")
const Sangue := preload("res://scripts/enemies/lekrosos/lekroso_sangue.gd")
const SOM_PESCOCO := "res://assets/sounds/igreja/pescoco_torcendo.ogg"
const SOM_CABECADA := "res://assets/sounds/igreja/cabecada.ogg"
const SOM_CARNE := "res://assets/sounds/player/blood_out.mp3"
const SOM_ENGASGO := "res://assets/sounds/capitulo_4/gemido_maycow.ogg"

## Os olhos do Maycow em relação à mão que segura o pescoço (como no agarrão
## da Dona Nice): um palmo acima dela e um pouco pro lado do pastor.
const OLHO_ACIMA := 0.24
const OLHO_ATRAS := 0.22
## Quanto ele voa (metros), antes de encurtar por parede ou pela beira.
const VOO := 9.0
const VOO_CUTSCENE := 11.0
## O dano de cada parte, em fração do sangue que AINDA resta (o mesmo jeito do
## agarrão da cidade: número fixo mata quem está no fim e não arranha cheio).
const DANO_APERTO := 0.10
const DANO_CABECADA := 0.16
const DANO_QUEDA := 0.08
const DANO_MINIMO := 6

var pastor: Node3D
var jogador: CharacterBody3D
var cinematica := false
var fp: Node3D
var _estava_visivel := true


func rodar(dono: Node3D, alvo: CharacterBody3D, so_arremesso: bool = false) -> void:
	pastor = dono
	jogador = alvo
	cinematica = so_arremesso
	_entrar()
	await _sequencia()
	await _sair()
	terminou.emit()
	queue_free()


func _entrar() -> void:
	GlobalEvents.in_cutscene = true
	GlobalEvents.agarrao_rodando = true
	jogador.velocity = Vector3.ZERO
	if jogador.has_method("cutscene_set_player_control"):
		jogador.cutscene_set_player_control(false)
	if jogador.has_method("cutscene_set_hud_enabled"):
		jogador.cutscene_set_hud_enabled(false)
	if jogador.has_method("cutscene_set_model_hidden"):
		jogador.cutscene_set_model_hidden(true)
	# as mãos e a arma de primeira pessoa do parasita são filhas da câmera
	# dele, e o corpo (escondido) vai junto com a mão do pastor: sem apagar, a
	# pistola aparecia boiando na cena do agarrão
	var cam_j = jogador.get("camera")
	if cam_j is Node3D:
		(cam_j as Node3D).visible = false
	var cam := get_viewport().get_camera_3d()
	var partida := cam.global_transform if cam else Transform3D(Basis.IDENTITY, _olho())
	if jogador.has_method("cutscene_set_camera_current"):
		jogador.cutscene_set_camera_current(false)
	fp = (load(CENA_FP) as PackedScene).instantiate() as Node3D
	get_tree().current_scene.add_child(fp)
	fp.plantar(partida.origin, _cabeca())
	fp.assumir_camera()
	fp.maos_visiveis(true)
	fp.tocar(&"defesa", 1.0, 0.1)


func _sequencia() -> void:
	var pose = pastor.get("pose")
	# a mão fecha no pescoço: a câmera vai pra ela
	fp.tremer(0.03, 0.4)
	_som_pastor("esforco")
	# todo agarrão tem o berro do bicho (2026-12-06)
	_som_pastor("rugido")
	GlobalUtils.vibrate_controller(null, 0.8, 0.8, 0.3)
	await _seguir_a_mao(0.35, 0.0, 12.0)
	fp.tocar(&"agarrado", 1.0, 0.12)
	_tocar_som(SOM_PESCOCO, -4.0, 0.85)
	_tocar_som(SOM_ENGASGO, -6.0, 1.25)
	fp.piscar(Color(0.7, 0.05, 0.05), 0.25, 0.02, 0.35)
	if not cinematica:
		# levanta mais e aperta duas vezes
		_erguer(pose, 0.22, 0.5)
		await _seguir_a_mao(0.55, 0.0, 14.0)
		for i in 2:
			fp.tremer(0.045, 0.35)
			fp.sangrar(0.35 + 0.15 * i, 1.4)
			fp.piscar(Color(0.8, 0.0, 0.0), 0.3, 0.02, 0.3)
			_tocar_som(SOM_PESCOCO, -2.0, randf_range(0.75, 0.95))
			_sangue_no_pescoco(0.6)
			_ferir(DANO_APERTO)
			GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.3)
			if int(jogador.current_health) <= 0:
				return
			await _seguir_a_mao(0.5, 0.0, 14.0)
		# puxa pra perto da cara dele: a cabeçada
		_som_pastor("rugido")
		await _seguir_a_mao(0.35, 0.55, 10.0)
		fp.tocar(&"mordida", 1.0, 0.08)
		fp.tremer(0.09, 0.5)
		fp.piscar(Color(0.9, 0.05, 0.05), 0.5, 0.01, 0.6)
		fp.sangrar(0.8, 2.2)
		_tocar_som(SOM_CABECADA, 0.0, 0.8)
		_tocar_som(SOM_CARNE, -2.0, 0.8)
		_sangue_no_pescoco(1.2)
		_ferir(DANO_CABECADA)
		_camera_lenta(0.3, 0.3)
		GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.6)
		if int(jogador.current_health) <= 0:
			return
		await _seguir_a_mao(0.45, 0.0, 12.0)
	else:
		_erguer(pose, 0.22, 0.6)
		await _seguir_a_mao(1.6, 0.25, 12.0)
	await _arremessar(pose)


## Os olhos colados na mão dele por `segundos` (`perto` aproxima do rosto).
func _seguir_a_mao(segundos: float, perto: float, vel: float) -> void:
	var t := 0.0
	while t < segundos:
		await get_tree().process_frame
		if not _vale():
			return
		t += get_process_delta_time()
		var mao := _mao()
		var rosto := _cabeca()
		var para_ele := (rosto - mao)
		para_ele.y = 0.0
		para_ele = para_ele.normalized() if para_ele.length() > 0.01 else Vector3.FORWARD
		var olhos := mao + Vector3.UP * OLHO_ACIMA - para_ele * OLHO_ATRAS
		olhos = olhos.lerp(rosto - para_ele * 0.45, perto)
		fp.mirar(olhos, rosto, vel, vel, 0.06)
		# o corpo (escondido) vai junto, pra ninguém mais achar que ele ficou no chão
		jogador.global_position = olhos - Vector3.UP * _altura_do_olho()


func _erguer(pose, quanto: float, duracao: float) -> void:
	if pose == null:
		return
	# o braço sobe mais: o tronco dele inclina pra trás e a mão vai pro alto
	var tw := create_tween()
	tw.tween_property(pose, "curvar", -quanto * 40.0, duracao).set_trans(Tween.TRANS_SINE)


## O voo: ele gira o tronco e solta; a câmera vai num arco até o chão.
func _arremessar(pose) -> void:
	_som_pastor("esforco")
	if pose:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(pose, "agarrar", 0.0, 0.25)
		tw.tween_property(pose, "lancar", 0.8, 0.2)
		tw.tween_property(pose, "curvar", 18.0, 0.25)
	var de := fp.global_position
	var frente := de - pastor.global_position
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else -pastor.global_basis.z
	var chao := _ponto_de_queda(frente, VOO_CUTSCENE if cinematica else VOO)
	var alt := _altura_do_olho()
	var no_chao := chao + Vector3.UP * 0.55
	fp.tocar(&"queda", 1.0, 0.1)
	var t := 0.0
	var dur := 0.85 if cinematica else 0.7
	while t < dur:
		await get_tree().process_frame
		if not _vale():
			return
		t += get_process_delta_time()
		var k := clampf(t / dur, 0.0, 1.0)
		var p := de.lerp(no_chao, k) + Vector3.UP * 2.6 * 4.0 * k * (1.0 - k)
		fp.global_position = p
		fp.mirar(p, _cabeca() + Vector3.UP * 0.4 * (1.0 - k), 30.0, 9.0, -0.8 * k)
	if pose:
		create_tween().tween_property(pose, "lancar", 0.0, 0.5)
		create_tween().tween_property(pose, "curvar", 0.0, 0.6)
	# o chão
	jogador.global_position = chao + Vector3.UP * 1.0
	fp.tocar(&"chao", 1.0, 0.05)
	fp.plantar(no_chao, chao + frente * 0.6, -0.5)
	fp.tremer(0.08, 0.5)
	fp.piscar(Color(0.8, 0.1, 0.08), 0.4, 0.02, 0.45)
	GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.5)
	_tocar_som(SOM_CARNE, -3.0, 0.7)
	for i in 4:
		var p := chao + Vector3(randf_range(-1.2, 1.2), 0.0, randf_range(-1.2, 1.2))
		var c = Sangue.chao(jogador.get_world_3d(), p + Vector3.UP * 1.0, 3.0)
		if c:
			Sangue.mancha(get_tree(), c["position"], c["normal"], randf_range(0.5, 1.1))
	if not cinematica:
		fp.sangrar(0.6, 1.6)
		_ferir(DANO_QUEDA)
		if int(jogador.current_health) <= 0:
			return
		await _esperar(0.45)
		# levanta
		fp.tocar(&"levantar", 1.0, 0.1)
		var de_pe := chao + Vector3.UP * (1.0 + alt)
		var olhar := Vector3(pastor.global_position.x, de_pe.y - 0.2, pastor.global_position.z)
		t = 0.0
		while t < 1.1:
			await get_tree().process_frame
			if not _vale():
				return
			t += get_process_delta_time()
			var k := smoothstep(0.0, 1.0, t / 1.1)
			fp.mirar(no_chao.lerp(de_pe, k), (chao + frente * 0.6).lerp(olhar, k), 12.0, 8.0, -0.5 * (1.0 - k))
	else:
		await _esperar(0.3)


func _sair() -> void:
	# o Maycow fica olhando pro pastor
	if is_instance_valid(jogador) and is_instance_valid(pastor):
		var para := pastor.global_position - jogador.global_position
		para.y = 0.0
		if para.length() > 0.1:
			jogador.rotation.y = atan2(-para.x, -para.z)
		var cam = jogador.get("camera")
		if cam is Node3D:
			(cam as Node3D).rotation.x = deg_to_rad(4.0)
	if is_instance_valid(fp):
		fp.apagar_3d()
		fp.queue_free()
	Engine.time_scale = 1.0
	GlobalEvents.agarrao_rodando = false
	if cinematica:
		# a cutscene do trono acende a câmera dele de novo no fim dela
		# a cutscene do trono devolve tudo ela mesma (escurece e abre a luta)
		return
	GlobalEvents.in_cutscene = false
	if is_instance_valid(jogador):
		var cj = jogador.get("camera")
		if cj is Node3D:
			(cj as Node3D).visible = true
		jogador.velocity = Vector3.ZERO
		if jogador.has_method("cutscene_set_model_hidden"):
			jogador.cutscene_set_model_hidden(false)
		if jogador.has_method("cutscene_set_camera_current"):
			jogador.cutscene_set_camera_current(true)
		if jogador.has_method("cutscene_set_hud_enabled"):
			jogador.cutscene_set_hud_enabled(true)
		if jogador.has_method("cutscene_set_player_control"):
			jogador.cutscene_set_player_control(true)
		if int(jogador.current_health) > 0:
			jogador.invulnerable = true
			get_tree().create_timer(1.4).timeout.connect(func() -> void:
				if is_instance_valid(jogador):
					jogador.invulnerable = false)


# ================================================================== apoio

func _vale() -> bool:
	return is_instance_valid(fp) and is_instance_valid(jogador) and is_instance_valid(pastor) \
		and int(jogador.current_health) > 0


func _mao() -> Vector3:
	var pose = pastor.get("pose")
	if pose and pose.mao_esq_mundo != Vector3.ZERO:
		return pose.mao_esq_mundo
	return pastor.global_position + Vector3.UP * 2.0 - pastor.global_basis.z * 0.8


func _cabeca() -> Vector3:
	var pose = pastor.get("pose")
	if pose and pose.cabeca_mundo != Vector3.ZERO:
		return pose.cabeca_mundo + Vector3.UP * 0.05
	return pastor.global_position + Vector3.UP * 2.2


func _olho() -> Vector3:
	return jogador.global_position + Vector3.UP * _altura_do_olho()


func _altura_do_olho() -> float:
	var m = jogador.get("camera_first_person_marker")
	if m is Node3D:
		return (m as Node3D).position.y
	return 0.6


## Onde ele cai: `metros` pra trás (longe do pastor), encurtado por parede, e
## com chão embaixo (a praça é cercada de abismo).
func _ponto_de_queda(dir: Vector3, metros: float) -> Vector3:
	var espaco := jogador.get_world_3d().direct_space_state
	var de := pastor.global_position + Vector3.UP * 1.2
	var m := metros
	while m > 1.5:
		var ate := de + dir * m
		var q := PhysicsRayQueryParameters3D.create(de, ate, 1, [jogador.get_rid(), (pastor as CollisionObject3D).get_rid()])
		var bateu := espaco.intersect_ray(q)
		if bateu:
			m = de.distance_to(bateu["position"]) - 0.8
			continue
		var baixo := PhysicsRayQueryParameters3D.create(ate, ate + Vector3.DOWN * 12.0, 3, [jogador.get_rid()])
		var chao := espaco.intersect_ray(baixo)
		if chao and absf((chao["position"] as Vector3).y - pastor.global_position.y) < 7.5:
			return chao["position"]
		m -= 1.0
	return Vector3(pastor.global_position.x, pastor.global_position.y, pastor.global_position.z) + dir * 1.5


func _ferir(fracao: float) -> void:
	if cinematica or not is_instance_valid(jogador):
		return
	var dano := maxi(int(floor(int(jogador.current_health) * fracao)), DANO_MINIMO)
	# `take_damage` recusa dano com `in_cutscene`; aqui o dano É a cena
	var estava := GlobalEvents.in_cutscene
	GlobalEvents.in_cutscene = false
	jogador.take_damage(dano)
	GlobalEvents.in_cutscene = estava
	Poderes.sangue_na_tela(jogador, clampf(fracao * 6.0, 0.6, 1.0))


func _sangue_no_pescoco(forca: float) -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var onde := _mao() + Vector3.DOWN * 0.1
	Sangue.estouro(cena, onde, Vector3.DOWN + (onde - _cabeca()).normalized() * 0.3, forca)
	var c = Sangue.chao(jogador.get_world_3d(), onde, 6.0, [jogador.get_rid()])
	if c:
		Sangue.mancha(get_tree(), c["position"], c["normal"], 0.5 + 0.4 * forca)


func _som_pastor(tipo: String) -> void:
	if pastor.has_method("falar"):
		pastor.falar(tipo)


func _tocar_som(caminho: String, volume: float, tom: float) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var a := AudioStreamPlayer.new()
	a.stream = load(caminho)
	a.volume_db = volume
	a.pitch_scale = tom
	add_child(a)
	a.play()


func _camera_lenta(escala: float, segundos: float) -> void:
	Engine.time_scale = escala
	await get_tree().create_timer(segundos, true, false, true).timeout
	Engine.time_scale = 1.0


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
