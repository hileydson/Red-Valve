extends Node

## TEMPORÁRIO: troca de cena a partir da root e chama o `_fim_da_luta` dela.

var destino: String = ""


func _ready() -> void:
	await get_tree().process_frame
	get_tree().change_scene_to_file(destino)
	await get_tree().create_timer(3.0).timeout
	var cena := get_tree().current_scene
	if cena and cena.has_method("_fim_da_luta"):
		print("RODAR_CUTSCENE: _fim_da_luta")
		cena.call("_fim_da_luta")
	else:
		print("RODAR_CUTSCENE: cena sem _fim_da_luta")
	queue_free()
