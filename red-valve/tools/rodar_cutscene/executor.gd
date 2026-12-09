extends Node

## TEMPORÁRIO: troca de cena a partir da root e põe o player num ponto.

var destino: String = ""
var posicao: Vector3 = Vector3.ZERO


func _ready() -> void:
	await get_tree().process_frame
	get_tree().change_scene_to_file(destino)
	await get_tree().create_timer(2.0).timeout
	var cena := get_tree().current_scene
	var p := cena.get_node_or_null("Player") as Node3D if cena else null
	if p == null and cena:
		p = cena.find_child("Player", true, false) as Node3D
	if posicao == Vector3.INF:
		print("RODAR_CUTSCENE: cena aberta sem mover o player")
	elif p:
		p.global_position = posicao
		print("RODAR_CUTSCENE: player no pátio ", posicao)
	else:
		print("RODAR_CUTSCENE: player não achado")
	queue_free()
