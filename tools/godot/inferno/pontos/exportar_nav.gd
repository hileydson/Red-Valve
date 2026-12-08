extends SceneTree

## Exporta o navmesh, os marcadores `enemies/*` e os pontos de portal dos
## infernos 1-4 pra `nav.json` (lido pelo `gerar_pontos.py`). Lê o .tscn pelo
## SceneState: nenhum script da cena roda.
## Como rodar: ver LEIA.txt (o script precisa estar dentro do projeto).

func _init() -> void:
	var saida := {}
	for c in ["res://scenes/stages/inferno/inferno.tscn", "res://scenes/stages/inferno_2/inferno_2.tscn",
			"res://scenes/stages/inferno_3/inferno_3.tscn", "res://scenes/stages/inferno_4/inferno_4.tscn"]:
		var st := (load(c) as PackedScene).get_state()
		var marcas := {}
		var nav := {}
		var outros := {}
		for i in st.get_node_count():
			var nome := String(st.get_node_name(i))
			var pai := String(st.get_node_path(i, true))
			var props := {}
			for k in st.get_node_property_count(i):
				props[String(st.get_node_property_name(i, k))] = st.get_node_property_value(i, k)
			if pai.ends_with("enemies") and props.has("transform"):
				var t: Transform3D = props["transform"]
				marcas[nome] = [t.origin.x, t.origin.y, t.origin.z]
			elif props.has("navigation_mesh"):
				var nm: NavigationMesh = props["navigation_mesh"]
				var vs: Array = []
				for v in nm.vertices:
					vs.append([v.x, v.y, v.z])
				var ps2: Array = []
				for k in nm.get_polygon_count():
					ps2.append(Array(nm.get_polygon(k)))
				nav = {"v": vs, "p": ps2, "layers": props.get("navigation_layers", 1)}
			elif props.has("transform") and (nome.begins_with("spawn") or nome in ["entrada", "saida"]):
				var t2: Transform3D = props["transform"]
				outros[nome] = [t2.origin.x, t2.origin.y, t2.origin.z]
		saida[c] = {"marcas": marcas, "nav": nav, "outros": outros}
	var f := FileAccess.open("res://tools/checagem_tmp/nav.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(saida))
	f.close()
	quit()
