extends Node3D

## Harness de fotos das criaturas (descartável, ver memória "harness de foto").
##
##     CRIATURA=bizentty POSES=parado,andar,bola SAIDA=/dir \
##     Godot_v4.6.1 --path red-valve res://tools/criaturas/foto_criatura.tscn
##
## Cada pose sai em três ângulos (3/4 frente, lado, 3/4 costas). "andar" e
## "correr" forçam a passada no lugar (`_debug_vel`), em quatro fases.

const LADO := 520

var _cam: Camera3D


func _ready() -> void:
	SaveManager.current_slot = 9
	get_window().size = Vector2i(LADO, LADO)
	var vigia := GlobalUtils.get_node_or_null("ArquivosDeInimigos")
	if vigia:
		vigia.process_mode = Node.PROCESS_MODE_DISABLED
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.35, 0.36, 0.4)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.ambient_light_energy = 0.7
	amb.environment = env
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	sol.light_energy = 1.4
	add_child(sol)
	var chao := StaticBody3D.new()
	chao.collision_layer = 2
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(60, 1, 60)
	cs.shape = bx
	cs.position.y = -0.5
	chao.add_child(cs)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	mi.mesh = pm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.25, 0.24, 0.23)
	mi.material_override = mm
	chao.add_child(mi)
	add_child(chao)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.make_current()
	_rodar.call_deferred()


func _rodar() -> void:
	var nome := OS.get_environment("CRIATURA")
	var poses := OS.get_environment("POSES").split(",", false)
	var saida := OS.get_environment("SAIDA")
	var dist := float(OS.get_environment("DIST")) if OS.get_environment("DIST") != "" else 4.5
	var cena := load("res://scenes/enemies/criaturas/%s.tscn" % nome) as PackedScene
	var c := cena.instantiate()
	c.set("cutscene_mode", true)
	add_child(c)
	for _i in 30:
		await get_tree().physics_frame
	var alt := float(c.get("altura"))
	for nome_pose in poses:
		var fases := [0.0]
		if nome_pose in ["andar", "correr"]:
			fases = [0.0, 0.25, 0.5, 0.75]
			c.set("_debug_vel", 1.8 if nome_pose == "andar" else 4.5)
		else:
			c.set("_debug_vel", 0.0)
		if nome_pose == "morte":
			c.set("dead", true)
		if nome_pose not in ["parado", "andar", "correr"]:
			c.call("_pose", nome_pose, 0.05)
		for f in fases:
			if nome_pose in ["andar", "correr"]:
				c.set("_debug_vel", 0.0)
				c.set("_passo_fase", f)
				c.set("_vel_plana", 1.8 if nome_pose == "andar" else 4.5)
				c.set("_debug_vel", 1.8 if nome_pose == "andar" else 4.5)
			for _i in 20:
				await get_tree().process_frame
			if nome_pose in ["andar", "correr"]:
				c.set("_passo_fase", f)
				c.set("_debug_vel", 0.0001)
				for _i in 3:
					await get_tree().process_frame
			var k := 0
			for ang in [35.0, 90.0, 160.0]:
				var a := deg_to_rad(ang)
				_cam.global_position = Vector3(sin(a) * dist, alt * 0.75 + 0.6, -cos(a) * dist)
				_cam.look_at(Vector3(0, alt * 0.45, 0), Vector3.UP)
				for _i in 3:
					await get_tree().process_frame
				var img := get_viewport().get_texture().get_image()
				img.save_png("%s/%s_%s_%d_%d.png" % [saida, nome, nome_pose, int(f * 100), k])
				k += 1
		c.call("_soltar_poses", 0.01)
	get_tree().quit()
