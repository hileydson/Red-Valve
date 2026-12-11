extends Node

func _ready() -> void:
	SaveManager.current_slot = 9
	await get_tree().process_frame
	var fundo := ColorRect.new()
	fundo.color = Color(0.25, 0.3, 0.25)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	var camada := CanvasLayer.new()
	add_child(camada)
	camada.add_child(fundo)
	var Menu = load("res://scripts/ui/in_game_menu.gd")
	var m = Menu.new()
	m.aba_inicial = 4
	add_child(m)
	await get_tree().create_timer(2.5, true).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/claude-1000/-home-dev-Documents-Development-Game-Development-Red-Valve-Red-Valve/4b228af6-a8a8-4ab4-9170-662e096f0a7d/scratchpad/foto_habilidades.png")
	get_tree().paused = false
	get_tree().quit()
