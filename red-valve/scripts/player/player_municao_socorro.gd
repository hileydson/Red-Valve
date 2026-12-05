extends Node

## A BALA DE SOCORRO (2026-12-04): o Maycow normal sem UMA bala sequer, em
## nenhuma arma que tenha (pente + caixa), ganha um pacote de bala da pistola
## no chão, perto dele e à vista. Se ele não pegar em `PRAZO` segundos, o
## pacote some e reaparece mais perto ainda.
##
## O pacote é o item de cenário de sempre (`municao_espalhada.gd`), com um id
## novo a cada vez — o "já pego" do save não segura o próximo.

const Municao := preload("res://scripts/stages/escola/municao_espalhada.gd")

const PRAZO := 20.0
## Distâncias do pacote: a primeira vez, e as seguintes (mais perto).
const LONGE := Vector2(5.0, 8.0)
const PERTO := Vector2(1.8, 2.6)
const LAYER_CHAO := 2

var player: CharacterBody3D
var _pacote_id := ""
var _relogio := 0.0
var _tempo_no_chao := 0.0
var _vezes := 0


func _ready() -> void:
	player = get_parent() as CharacterBody3D


func _physics_process(delta: float) -> void:
	_relogio -= delta
	if _pacote_id != "":
		_tempo_no_chao += delta
	if _relogio > 0.0:
		return
	_relogio = 1.0
	if not _vale():
		return
	var pacote := _pacote()
	if _total_de_balas() > 0:
		# pegou (ou achou bala noutro lugar): o próximo socorro recomeça de longe
		if pacote == null:
			_pacote_id = ""
			_vezes = 0
		return
	if pacote == null:
		if _pacote_id != "" and not SaveManager.pickup_ja_pego(_pacote_id):
			_pacote_id = ""
		_por_pacote()
	elif _tempo_no_chao >= PRAZO:
		pacote.queue_free()
		_pacote_id = ""
		_por_pacote()


func _vale() -> bool:
	if not is_instance_valid(player) or not player.is_inside_tree() or not player.is_visible_in_tree():
		return false
	if not GlobalEvents.is_maycow_normal or GlobalEvents.in_cutscene or GlobalUtils.in_cinematic_cutscene:
		return false
	if player.get("current_health") != null and int(player.get("current_health")) <= 0:
		return false
	return SaveManager.tem_item("pistol")


func _total_de_balas() -> int:
	var total := 0
	for par in [["pistol", "pistol_ammo", "clip_pistol_ammo"], ["mk3", "mk3_ammo", "clip_mk3_ammo"],
			["shotgun", "shotgun_ammo", "clip_shotgun_ammo"], ["granola", "granola_ammo", "clip_granola_ammo"]]:
		if not SaveManager.tem_item(String(par[0])):
			continue
		total += SaveManager.get_item_amount(String(par[1]))
		var pente = player.get(String(par[2]))
		if pente != null:
			total += int(pente)
	return total


func _pacote() -> Node:
	if _pacote_id == "":
		return null
	var cena := get_tree().current_scene
	if cena == null:
		return null
	return cena.find_child(_pacote_id, true, false)


func _por_pacote() -> void:
	var cena := get_tree().current_scene as Node3D
	if cena == null:
		return
	var faixa := LONGE if _vezes == 0 else PERTO
	var lugar := _lugar(faixa)
	if lugar == Vector3.INF:
		return
	_vezes += 1
	_tempo_no_chao = 0.0
	_pacote_id = "socorro_%d" % Time.get_ticks_msec()
	Municao.espalhar(cena, [[_pacote_id, lugar, Municao.PACOTE_PISTOLA, "municao"]], true)


## Um ponto de chão à vista dele: de preferência na frente da câmera, sem
## parede no meio e na mesma altura.
func _lugar(faixa: Vector2) -> Vector3:
	var espaco := player.get_world_3d().direct_space_state
	var cam := get_viewport().get_camera_3d()
	var frente := -cam.global_basis.z if cam else -player.global_basis.z
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
	var olho := player.global_position + Vector3.UP * 1.2
	for graus in [0.0, 30.0, -30.0, 60.0, -60.0, 100.0, -100.0, 150.0, -150.0, 180.0]:
		var dir := frente.rotated(Vector3.UP, deg_to_rad(graus))
		for d in [faixa.y, lerpf(faixa.x, faixa.y, 0.5), faixa.x]:
			var alvo := player.global_position + dir * float(d)
			# parede no meio?
			var q := PhysicsRayQueryParameters3D.create(olho, alvo + Vector3.UP * 1.2, LAYER_CHAO, [player.get_rid()])
			if not espaco.intersect_ray(q).is_empty():
				continue
			var q2 := PhysicsRayQueryParameters3D.create(alvo + Vector3.UP * 1.5, alvo + Vector3.DOWN * 3.0, LAYER_CHAO,
				[player.get_rid()])
			var chao := espaco.intersect_ray(q2)
			if chao.is_empty():
				continue
			var p: Vector3 = chao["position"]
			if absf(p.y - player.global_position.y) > 1.2:
				continue
			return p
	return Vector3.INF
