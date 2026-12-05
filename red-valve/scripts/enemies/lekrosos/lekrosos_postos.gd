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

## O rodizio: a vez do ultimo lekroso que saiu (-1 = ninguem ainda).
static var _vez := -1
static var _modelos: Array = []


## Todos os lekrosos que existem: lekroso_1, lekroso_2, ... ate' o primeiro
## numero sem cena. Lekroso novo (construir.sh lekroso_N) entra sozinho.
static func modelos() -> Array:
	if _modelos.is_empty():
		var n := 1
		while ResourceLoader.exists(PASTA + "lekroso_%d.tscn" % n):
			_modelos.append("lekroso_%d" % n)
			n += 1
	return _modelos


## O PROXIMO do rodizio, nunca o mesmo da vez anterior (pedido de 2026-12-04):
## quem faz nascer lekroso sem lista fixa (o spawner da cidade, a batalha do
## Pastor) pede aqui. O rodizio comeca num sorteado.
static func proximo() -> String:
	var todos := modelos()
	if todos.is_empty():
		return "lekroso_1"
	if _vez < 0:
		_vez = randi() % todos.size()
	else:
		_vez = (_vez + 1) % todos.size()
	return String(todos[_vez])


static func cena_do_proximo() -> String:
	return PASTA + proximo() + ".tscn"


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
		# 4º campo: a ronda pelo corredor ([Vector3...]); a coleira cobre ela
		if it.size() > 3 and it[3] is Array and not (it[3] as Array).is_empty():
			var pontos: Array = it[3]
			lek.set("ronda", pontos)
			var longe := 0.0
			for q in pontos:
				longe = maxf(longe, Vector2(q.x - chao.x, q.z - chao.z).length())
			lek.set("distancia_coleira", maxf(float(lek.get("distancia_coleira")), longe + 10.0))
		cena.add_child(lek)
