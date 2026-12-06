extends Node3D
const F := "/tmp/claude-1000/-home-dev--claude-spares-spare-hQlvDg/83d39b5a-a266-47de-88d1-c869a059c686/scratchpad/fotos/"
func _ready() -> void:
	SaveManager.current_slot = 9
	var env := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.1, 0.1, 0.12)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.6, 0.6)
	env.environment = e; add_child(env)
	var sol := DirectionalLight3D.new(); sol.rotation = Vector3(-0.6, 0.8, 0); add_child(sol)
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(4.6, 1.2, 3.2); cam.look_at(Vector3(4.6, 1.0, 0)); cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 3.0
	var i := 0
	for n in [3, 5, 6, 7]:
		var m := (load("res://assets/3d_model/enemies/lekrosos/lekroso_%d/lekroso_%d_rig.glb" % [n, n]) as PackedScene).instantiate() as Node3D
		add_child(m)
		m.position = Vector3(i * 1.5 + 2.4, 0, 0)
		m.rotation.y = -PI * 0.5
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap: ap.stop()
		var sk := m.find_child("Skeleton3D", true, false) as Skeleton3D
		for lado in ["L", "R"]:
			var b := sk.find_bone("upper_arm." + lado)
			var mao := sk.find_bone("hand." + lado)
			var melhor := 0.0; var escolha := Quaternion()
			for s in [1.0, -1.0]:
				var q := sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, s * deg_to_rad(80))
				sk.set_bone_pose_rotation(b, q)
				sk.force_update_all_bone_transforms()
				var h := sk.get_bone_global_pose(mao).origin.y
				if escolha == Quaternion() or h > melhor:
					melhor = h; escolha = q
			sk.set_bone_pose_rotation(b, escolha)
		i += 1
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(F + "lek_frente.png")
	get_tree().quit()
