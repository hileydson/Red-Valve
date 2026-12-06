extends Node

## A PLANTA DA OFICINA DO JIMMY (2026-12-05: a red valve da oficina tinha de
## aparecer no mapa, e a oficina não tinha mapa nenhum).
##
##     Godot --headless --path red-valve res://tools/godot/oficina/gerar_mapa_oficina.tscn
##
## Mede o galpão pela COLISÃO (a malha única do `auto_pecas_jimmy`): numa grade
## de CELULA m, um raio desce até o piso (e outro sobe: sem telhado em cima é
## a calçada de fora) e uma cápsula do tamanho do Maycow testa se dá pra
## ficar ali. Piso livre = marrom claro; piso com móvel/pilha
## = marrom escuro; o resto = o fundo — as mesmas cores do mapa do porão. Grava
## a textura e o JSON que o `minimap_oficina.tscn` lê. A red valve (só no
## Capítulo 5) entra no mapa como ponto vivo (`capitulo_5_oficina.gd`).

const CENA := "res://scenes/stages/prolog/oficina_jimmy.tscn"
const PNG := "res://assets/3d_model/stages/prolog/textures/T_oficinamap.png"
const JSON_SAIDA := "res://assets/3d_model/stages/prolog/oficinamap.json"
const X0 := -13.0
const Z0 := -12.9
const TAM := 24.0
const CELULA := 0.12
const RESOLUCAO := 1024
const PISO := -5.32
const LAYER_CHAO := 2

const FUNDO := Color8(34, 27, 20)
const LIVRE := Color8(142, 118, 88)
const OCUPADO := Color8(96, 78, 57)


func _ready() -> void:
	SaveManager.current_slot = 9
	var cena: Node3D = load(CENA).instantiate()
	add_child(cena)
	for i in 3:
		await get_tree().physics_frame
	var esp := cena.get_world_3d().direct_space_state
	var n := int(TAM / CELULA)
	var grade := Image.create(n, n, false, Image.FORMAT_RGB8)
	grade.fill(FUNDO)
	var corpo := CapsuleShape3D.new()
	corpo.radius = 0.3
	corpo.height = 1.5
	var forma := PhysicsShapeQueryParameters3D.new()
	forma.shape = corpo
	forma.collision_mask = 0xFFFF
	for iz in n:
		for ix in n:
			var x := X0 + (ix + 0.5) * CELULA
			var z := Z0 + (iz + 0.5) * CELULA
			var de := Vector3(x, PISO + 1.2, z)
			var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + Vector3.DOWN * 3.0, LAYER_CHAO))
			if h.is_empty() or absf(float(h["position"].y) - PISO) > 0.5:
				continue
			# dentro do galpão = tem telhado em cima (a calçada de fora não tem)
			var teto := esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + Vector3.UP * 14.0, 0xFFFF))
			if teto.is_empty():
				continue
			forma.transform = Transform3D(Basis(), Vector3(x, float(h["position"].y) + 0.12 + 0.75, z))
			var livre := esp.intersect_shape(forma, 1).is_empty()
			grade.set_pixel(ix, iz, LIVRE if livre else OCUPADO)
	grade.resize(RESOLUCAO, RESOLUCAO, Image.INTERPOLATE_NEAREST)
	var err := grade.save_png(ProjectSettings.globalize_path(PNG))
	var dados := {
		"nota": "planta da oficina do Jimmy, coberta por T_oficinamap.png; gerado por tools/godot/oficina/gerar_mapa_oficina.gd",
		"nome": "MAP_NOME_OFICINA",
		"mundo_x0": X0, "mundo_z0": Z0, "tamanho_m": TAM, "resolucao": RESOLUCAO,
		"pontos": [],
	}
	var f := FileAccess.open(ProjectSettings.globalize_path(JSON_SAIDA), FileAccess.WRITE)
	f.store_string(JSON.stringify(dados, "  ") + "\n")
	f.close()
	print("MAPA_OFICINA png=", err, " celulas=", n)
	get_tree().quit()
