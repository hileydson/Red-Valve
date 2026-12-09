extends Node

## TEMPORÁRIO: abre o hospital e chama o `_reencontro` do diretor do Cap. 5.

var destino: String = ""


func _ready() -> void:
	await get_tree().process_frame
	get_tree().change_scene_to_file(destino)
	await get_tree().create_timer(4.0).timeout
	var cena := get_tree().current_scene
	var diretor := cena.get_node_or_null("capitulo_5_hospital") if cena else null
	var porta := cena.get_node_or_null("portas/p_cirurgia2") as Node3D if cena else null
	if diretor and porta and diretor.has_method("_reencontro"):
		print("RODAR_CUTSCENE: reencontro")
		diretor.call("_reencontro", porta)
	else:
		print("RODAR_CUTSCENE: sem diretor do Cap. 5 ou porta (", diretor, ", ", porta, ")")
	queue_free()
