extends SceneTree

func _initialize() -> void:
	call_deferred("_rodar")

func _rodar() -> void:
	root.get_node("SaveManager").current_slot = 9
	var raiz := Node3D.new()
	raiz.name = "cena_teste"
	root.add_child(raiz)
	current_scene = raiz
	for caminho in ["res://scenes/enemies/zombie_1.tscn", "res://scenes/enemies/enemy.tscn", "res://scenes/enemies/criaturas/barat.tscn", "res://scenes/enemies/folded_neighbor.tscn", "res://scenes/enemies/lekrosos/lekroso_1.tscn"]:
		var inst := (load(caminho) as PackedScene).instantiate() as Node3D
		raiz.add_child(inst)
		inst.global_position = Vector3(randf() * 10.0, 0, 0)
	await create_timer(1.5).timeout
	var corpos := []
	for e in get_nodes_in_group("enemies"):
		if e is CharacterBody3D and e.has_signal("died"):
			corpos.append(e)
	print("CORPOS ", corpos.size(), " ", corpos.map(func(c): return c.get_script().resource_path.get_file()))
	var dm = root.get_node("GlobalUtils/DissiparMortos")
	print("VISTOS ", dm._vistos.size())
	for c in corpos:
		if c.has_method("die"):
			c.die()
		print("morto ", c.get_script().resource_path.get_file(), " dead=", c.get("dead"))
	await create_timer(7.0).timeout
	var parts := raiz.find_children("*", "GPUParticles3D", true, false).filter(func(p): return p.amount == 520)
	print("PARTICULAS_DISSIPAR ", parts.size())
	for c in corpos:
		if is_instance_valid(c):
			print(c.get_script().resource_path.get_file(), " visivel=", c.is_visible_in_tree())
	quit()
