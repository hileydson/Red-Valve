extends Node

## Pendura na root antes de voltar pro menu principal: espera o menu destravar
## a entrada (ele trava por 2 s no _ready) e reabre a tela de Trailers.

const CENA_MENU := "res://scenes/configs/main_menu_v2.tscn"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var limite := Time.get_ticks_msec() + 7000
	while Time.get_ticks_msec() < limite:
		await get_tree().process_frame
		var menu := get_tree().current_scene
		if menu and menu.scene_file_path == CENA_MENU and menu.get("input_locked") == false:
			var botao := menu.get_node_or_null("UI/Control/VBoxContainer/trailers")
			if botao and botao.has_method("abrir_menu"):
				botao.call("abrir_menu")
			break
	queue_free()
