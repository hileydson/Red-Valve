extends SceneTree

## LOD NAS MALHAS DOS PROPS DA CIDADE (2026-12-07).
##
##     godot --headless --path red-valve -s res://tools/godot/citybuild/gerar_lods_props.gd
##
## As malhas de `malhas_urbano/` e `malhas_props/` saem do `extrair malhas`
## (city_urbano.gd / city_props_extra.gd) FUNDIDAS por script — e a fusão perde
## os LODs que o import do .glb gera. Resultado: um vaso de planta de 176 mil
## triângulos desenhado inteiro a 200 m, e a cidade com 25 milhões de
## triângulos carregados (até 13 milhões num quadro, só de girar a câmera).
##
## Aqui cada malha pesada ganha os níveis de LOD do próprio Godot
## (`ImporterMesh.generate_lods`, o mesmo do import): de perto é a mesma malha;
## de longe o motor troca pela simplificada quando a diferença some na tela
## (o limiar é o "Detalhe dos Modelos" da aba Vídeo). O arquivo é regravado no
## mesmo caminho (mesmo UID). O `extrair malhas` pula arquivo que já existe,
## então o LOD fica — e se uma malha for extraída de novo, rode isto de novo.

const PASTAS := ["res://assets/3d_model/city/malhas_urbano", "res://assets/3d_model/city/malhas_props"]
## Abaixo disto não compensa.
const MINIMO_TRIS := 1500


func _init() -> void:
	var feitas := 0
	var antes_total := 0
	for pasta in PASTAS:
		var d := DirAccess.open(pasta)
		for f in d.get_files():
			if not f.ends_with(".res"):
				continue
			var caminho: String = pasta + "/" + f
			var m := load(caminho) as ArrayMesh
			if m == null:
				continue
			var tris := _tris(m)
			if tris < MINIMO_TRIS or _tem_lod(m):
				continue
			var uid_antes := ResourceLoader.get_resource_uid(caminho)
			var imp := ImporterMesh.new()
			imp.set_blend_shape_mode(m.blend_shape_mode)
			for i in m.get_surface_count():
				imp.add_surface(m.surface_get_primitive_type(i), m.surface_get_arrays(i), [], {},
					m.surface_get_material(i), m.surface_get_name(i))
			imp.generate_lods(25.0, 60.0, [])
			var nova := imp.get_mesh()
			nova.custom_aabb = m.custom_aabb
			nova.resource_name = m.resource_name
			nova.take_over_path(caminho)
			var erro := ResourceSaver.save(nova, caminho)
			var uid_depois := ResourceLoader.get_resource_uid(caminho)
			print("%s: %d tris, %d niveis de lod, salvo=%s, uid %s" % [f, tris, _niveis(nova),
				erro == OK, "igual" if uid_antes == uid_depois else "MUDOU"])
			feitas += 1
			antes_total += tris
	print("LODS: %d malhas (%dk triangulos na base)" % [feitas, antes_total / 1000])
	quit()


func _tris(m: ArrayMesh) -> int:
	var t := 0
	for i in m.get_surface_count():
		var arr := m.surface_get_arrays(i)
		var idx = arr[Mesh.ARRAY_INDEX]
		t += (idx as PackedInt32Array).size() / 3 if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return t


func _tem_lod(m: ArrayMesh) -> bool:
	return _niveis(m) > 0


func _niveis(m: ArrayMesh) -> int:
	if m.get_surface_count() == 0:
		return 0
	var lods = RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", [])
	return (lods as Array).size()
