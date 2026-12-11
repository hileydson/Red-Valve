extends SceneTree

var _f := 0

func _initialize() -> void:
	root.get_node("SaveManager").current_slot = 9
	change_scene_to_file("res://scenes/stages/stage_1/stage_1.tscn")
	call_deferred("_rodar")

func _rodar() -> void:
	await create_timer(6.0).timeout
	var cena := current_scene
	print("CENA ", cena.name if cena else "null", " ", cena.scene_file_path if cena else "")
	var inst := (load("res://scenes/enemies/zombie_1.tscn") as PackedScene).instantiate() as Node3D
	var pai: Node = cena.get_node_or_null("enemy_spawner")
	print("SPAWNER ", pai)
	if pai == null: pai = cena
	pai.add_child(inst)
	var pl := get_first_node_in_group("player") as Node3D
	inst.global_position = (pl.global_position if pl else Vector3.ZERO) + Vector3(3, 0, 0)
	await create_timer(1.5).timeout
	var corpo := inst.get_node("enemy")
	var dm = root.get_node("GlobalUtils/DissiparMortos")
	print("VISTO ", dm._vistos.has(corpo), " grupo_mortes=", get_first_node_in_group("mortes_do_inferno"), " visivel=", corpo.is_visible_in_tree(), " ancestral=", cena.is_ancestor_of(corpo))
	corpo.die()
	await create_timer(4.5).timeout
	print("DEPOIS visivel=", corpo.is_visible_in_tree() if is_instance_valid(corpo) else "liberado", " overlay=", corpo.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.material_overlay != null or m.material_override != null).size())
	await create_timer(2.5).timeout
	print("FIM visivel=", corpo.is_visible_in_tree() if is_instance_valid(corpo) else "liberado")
	quit()
