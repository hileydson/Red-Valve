extends RefCounted

## LEKROSOS POSTOS A MAO num cenario (a escola escura, o porao).
##
## Cada um tem um id proprio, que e' o que ele lembra no save (ver `id_save`
## no `lekroso.gd`): matou, nao volta nunca mais; ferido, volta com a vida e os
## pedacos que ja' perdeu, pingando dos mesmos buracos. Quem nunca foi tocado
## volta inteiro.
##
## O lugar e' dado no chao (x, z); a altura sai de um raio, como a das caixas
## de bala (`municao_espalhada.gd`): ele nasce em pe' no que estiver ali.
##
## Qual lekroso vai em cada ponto e' escolha de quem chama: vizinhos com
## modelos diferentes, pra dois iguais nao se encontrarem no mesmo corredor.

const PASTA := "res://scenes/enemies/lekrosos/"


## `lista`: [[id do save, "lekroso_N", Vector3 (x, altura de onde o raio desce, z)], ...]
static func espalhar(cena: Node3D, lista: Array) -> void:
	await cena.get_tree().physics_frame
	await cena.get_tree().physics_frame
	if not is_instance_valid(cena) or not cena.is_inside_tree():
		return
	var espaco := cena.get_world_3d().direct_space_state
	for it in lista:
		var id: String = it[0]
		if SaveManager.inimigo_morto(id):
			continue
		var caminho := PASTA + String(it[1]) + ".tscn"
		if not ResourceLoader.exists(caminho):
			push_warning("lekrosos_postos: %s nao existe" % caminho)
			continue
		var p: Vector3 = it[2]
		var consulta := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 8.0, 2)
		var batida := espaco.intersect_ray(consulta)
		var chao: Vector3 = batida.position if batida else Vector3(p.x, 0.0, p.z)
		var lek := (load(caminho) as PackedScene).instantiate() as Node3D
		lek.name = id
		lek.set("id_save", id)
		lek.position = chao + Vector3.UP * 0.05
		lek.rotation.y = randf() * TAU
		cena.add_child(lek)
