extends Node

## O QUE OS INIMIGOS DEIXAM CAIR (Capítulo 5, nos infernos — 2026-12-04).
##
## Todo inimigo que o Maycow parasita mata nos infernos deixa um item onde
## caiu, conforme o que ele PRECISA agora:
##   - sangue baixo (e poucas seringas): uma seringa de sangue;
##   - bala da arma na mão acabando: a munição dela;
##   - nada faltando: às vezes uma munição mesmo assim.
## O item é o de cenário de sempre (`municao_espalhada.gd`), que no Capítulo 5
## com o parasita já fica grande, flutuando e girando, e se pega passando por
## cima (`item_de_balcao.passar_por_cima`).
##
## Quem cria: `inferno.gd`, no Capítulo 5.

const Municao := preload("res://scripts/stages/escola/municao_espalhada.gd")

## Sangue abaixo disto (fração) pede seringa.
const SANGUE_BAIXO := 0.6
const SERINGAS_DE_SOBRA := 2
## Reserva abaixo de quantos pentes pede bala.
const PENTES_DE_SOBRA := 2
## Sem precisar de nada, a chance de cair munição mesmo assim.
const CHANCE_SOBRANDO := 0.35

const MUNICAO_DA_ARMA := {
	"pistol": ["pistol_ammo", "municao", 5],
	"mk3": ["mk3_ammo", "mk3_municao", 18],
	"shotgun": ["shotgun_ammo", "shotgun_municao", 2],
	"granola": ["granola_ammo", "foguete", 1],
}

var _vistos := {}
var _relogio := 0.0


func _physics_process(delta: float) -> void:
	_relogio -= delta
	if _relogio > 0.0:
		return
	_relogio = 0.5
	for e in get_tree().get_nodes_in_group("enemies"):
		# só o CORPO do inimigo: membros e caixas de acerto também moram no
		# grupo, e cada um soltava o seu item (seis de uma morte só)
		if _vistos.has(e) or not (e is CharacterBody3D) or not e.has_signal("died"):
			continue
		_vistos[e] = true
		e.died.connect(_ao_morrer.bind(e), CONNECT_ONE_SHOT)


func _ao_morrer(e: Node) -> void:
	if GlobalEvents.is_maycow_normal or not is_instance_valid(e) or not (e is Node3D):
		return
	var cena := get_tree().current_scene as Node3D
	if cena == null or not cena.is_ancestor_of(e):
		return
	var drop := _o_que_ele_precisa()
	if drop.is_empty():
		return
	var onde := (e as Node3D).global_position + Vector3.UP * 1.5
	var id := "drop_%d_%d" % [Time.get_ticks_msec(), randi() % 1000]
	Municao.espalhar(cena, [[id, onde, drop[1], drop[0]]], false, true)


## [tipo do item de cenário, quantidade], ou vazio.
func _o_que_ele_precisa() -> Array:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return []
	var vida := float(player.get("current_health")) / maxf(1.0, float(player.get("max_health")))
	var seringas := SaveManager.get_item_amount("seringa_adrenalina")
	var arma := ""
	if player.has_method("_arma_de_fogo_equipada"):
		arma = String(player.call("_arma_de_fogo_equipada"))
	if arma == "" or not MUNICAO_DA_ARMA.has(arma):
		arma = "pistol" if SaveManager.tem_item("pistol") else ""
	var falta_bala := false
	if arma != "":
		var m: Array = MUNICAO_DA_ARMA[arma]
		falta_bala = SaveManager.get_item_amount(String(m[0])) < int(m[2]) * PENTES_DE_SOBRA
	if vida < SANGUE_BAIXO and seringas < SERINGAS_DE_SOBRA and (not falta_bala or randf() < 0.5):
		return ["seringa", 1]
	if arma != "" and (falta_bala or randf() < CHANCE_SOBRANDO):
		var m2: Array = MUNICAO_DA_ARMA[arma]
		return [String(m2[1]), int(m2[2])]
	# (2026-12-05: "todo inimigo deve dropar balas ou sangue ou magia") nada
	# faltando, cai mesmo assim: magia se ela está baixa, senão a bala de
	# qualquer arma que ele tem, ou uma seringa
	if SaveManager.current_mp < SaveManager.max_mp * 0.5 and randf() < 0.6:
		return ["seringa_magia", 1]
	var opcoes: Array = []
	for a in MUNICAO_DA_ARMA:
		if SaveManager.tem_item(String(a)):
			var m3: Array = MUNICAO_DA_ARMA[a]
			opcoes.append([String(m3[1]), int(m3[2])])
	opcoes.append(["seringa", 1])
	opcoes.append(["seringa_magia", 1])
	return opcoes.pick_random()
