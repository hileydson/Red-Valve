extends RefCounted

## AS CRIATURAS POSTAS À MÃO num cenário (hoje só a floresta da cidade —
## desde 2026-12-05 ambiente fechado só tem lekroso): o mesmo jeito do
## `lekrosos_postos.gd` —
## [id do save, criatura, lugar de onde o raio desce até o piso] —, e quem
## morre não volta (`SaveManager.inimigo_morto(id)`; a criatura grava a morte
## pelo `id_save`).
##
## Dentro de prédio elas vagam perto de casa e percebem o Maycow mais de
## perto (`INTERIOR`): no corredor, um Rukist que vem de 30 m atravessa a
## escola inteira atrás dele.

const PASTA := "res://scenes/enemies/criaturas/"
const INTERIOR := {"distance_to_aproach": 16.0, "wander_radius": 7.0}


static func espalhar(cena: Node3D, lista: Array, interior: bool = false) -> void:
	await cena.get_tree().physics_frame
	await cena.get_tree().physics_frame
	if not is_instance_valid(cena) or not cena.is_inside_tree():
		return
	var espaco := cena.get_world_3d().direct_space_state
	for it in lista:
		var id: String = it[0]
		if SaveManager.inimigo_morto(id) or cena.get_node_or_null(NodePath(id)) != null:
			continue
		var caminho := PASTA + String(it[1]) + ".tscn"
		if not ResourceLoader.exists(caminho):
			push_warning("criaturas_postos: %s nao existe" % caminho)
			continue
		var p: Vector3 = it[2]
		var consulta := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 8.0, 2)
		var batida := espaco.intersect_ray(consulta)
		var chao: Vector3 = batida.position if batida else Vector3(p.x, 0.0, p.z)
		var bicho := (load(caminho) as PackedScene).instantiate() as Node3D
		bicho.name = id
		bicho.set("id_save", id)
		if interior:
			for k in INTERIOR:
				bicho.set(k, INTERIOR[k])
		bicho.position = chao + Vector3.UP * 0.05
		bicho.rotation.y = randf() * TAU
		cena.add_child(bicho)
