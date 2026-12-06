extends Node
func _ready() -> void:
	var m := (load("res://assets/3d_model/enemies/lekrosos/lekroso_5/lekroso_5_rig.glb") as PackedScene).instantiate()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		print((mi as MeshInstance3D).name, " vis ", (mi as MeshInstance3D).visible)
	get_tree().quit()
