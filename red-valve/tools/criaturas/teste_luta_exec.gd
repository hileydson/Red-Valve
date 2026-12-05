extends Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rodar.call_deferred()


func _esperar(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()
		if get_tree().paused and not GlobalEvents.agarrao_rodando:
			var ev := InputEventAction.new()
			ev.action = "ui_accept"
			ev.pressed = true
			Input.parse_input_event(ev)


func _rodar() -> void:
	SaveManager.current_slot = 9
	get_tree().change_scene_to_file("res://scenes/tests/sala_de_teste.tscn")
	await _esperar(4.0)
	var sala := get_tree().current_scene
	var nomes := OS.get_environment("CRIATURAS").split(",", false)
	var saida := OS.get_environment("SAIDA")
	var dur := float(OS.get_environment("DURACAO")) if OS.get_environment("DURACAO") != "" else 30.0
	for nome in nomes:
		if sala.has_method("_limpar"):
			sala.call("_limpar")
		await _esperar(0.5)
		var player := get_tree().get_first_node_in_group("player") as Node3D
		var c := (load("res://scenes/enemies/criaturas/%s.tscn" % nome) as PackedScene).instantiate() as Node3D
		sala.add_child(c)
		c.global_position = player.global_position + Vector3(0, 0, -7)
		print("== luta ", nome)
		var t := 0.0
		var k := 0
		while t < dur and is_instance_valid(c) and not c.get("dead"):
			await _esperar(0.5)
			t += 0.5
			if is_instance_valid(player):
				player.set("current_health", 100)
			# um tiro de vez em quando (as defesas, o cambaleio)
			if fmod(t, 2.0) < 0.01 and is_instance_valid(c):
				c.call("take_damage", 14)
			if saida != "" and fmod(t, 3.0) < 0.01:
				var cam := get_viewport().get_camera_3d()
				if cam:
					get_viewport().get_texture().get_image().save_png("%s/luta_%s_%02d.png" % [saida, nome, k])
					k += 1
		if is_instance_valid(c) and not c.get("dead"):
			c.call("die")
			await _esperar(3.0)
			if saida != "":
				get_viewport().get_texture().get_image().save_png("%s/luta_%s_morte.png" % [saida, nome])
		print("== fim ", nome)
	get_tree().quit()
