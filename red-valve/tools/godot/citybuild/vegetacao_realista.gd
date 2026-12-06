extends Node

## A VEGETAÇÃO DE PERTO (pedido de 2026-12-04, na floresta do Capítulo 3):
## o kit da cidade (`tools/blender/citygen/lib/vegetation.py`) foi feito pra
## ser visto de longe. De perto, com a lanterna, o arbusto era um cone verde de
## seis lados espetado no chão e o tronco das árvores um prisma de cinco lados
## com o VERDE da copa (o material de casca nunca chegou na malha).
##
## Isto reescreve só as MALHAS compartilhadas, no mesmo caminho (as ~600
## MultiMesh da cidade e as da beira da mata apontam pra elas e pegam sozinhas):
##
##   cartao  renderiza o arbusto de verdade (`polyhaven/shrub_02`; o `shrub_04` é uma folha de quatro galhinhos de 20 cm, não um arbusto) num
##           PNG transparente: `arbusto_cartao.png`
##   malhas  `mesh_BUSH.tres` vira três cartões cruzados com esse PNG (6
##           triângulos: são 12.855 arbustos, o arbusto de 6.000 triângulos
##           seria inviável no renderer mobile), e o tronco das quatro árvores
##           sai da copa e vira uma superfície própria — dez lados, a base
##           alargando nas raízes (e enterrada, pra não boiar em ladeira) e a
##           casca do `treewood.png`.
##
##     Godot --path red-valve --resolution 640x360 res://tools/godot/citybuild/vegetacao_realista.tscn -- cartao
##     Godot --headless --path red-valve --import
##     Godot --path red-valve --resolution 640x360 res://tools/godot/citybuild/vegetacao_realista.tscn -- malhas
##
## SEM --headless: o renderer de mentira não guarda os dados da malha (o mesmo
## problema do `assar_mata_sul.gd` com o buffer do MultiMesh).
##
## Regerar a cidade pelo botão `construir` do `City/Vegetation` desfaz isto (o
## kit volta do .gltf): rode de novo depois.

const PASTA := "res://assets/3d_model/city/multimesh/"
const ARBUSTO := "res://assets/3d_model/polyhaven/shrub_02/shrub_02_1k.gltf"
const CARTAO := "res://assets/3d_model/city/multimesh/arbusto_cartao.png"
const CASCA := "res://assets/terrain3d/textures/RealisticTexturePack/treewood.png"
const LADO_CARTAO := 512

## [malha, altura do tronco, raio da base, raio do topo] — os números do kit
## (`vegetation.py`): é por eles que se acha o tronco velho dentro da malha.
const ARVORES := [
	["mesh_TREE_forest.tres", 7.0, 0.36, 0.26],
	["mesh_TREE_forest_broad.tres", 6.0, 0.40, 0.28],
	["mesh_TREE_urban.tres", 2.8, 0.30, 0.216],
	["mesh_TREE_cypress.tres", 1.2, 0.22, 0.16],
]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var passo := String(args[0]) if not args.is_empty() else "malhas"
	if passo == "cartao":
		await _cartao()
	else:
		_arbusto()
		for a in ARVORES:
			_tronco(String(a[0]), float(a[1]), float(a[2]), float(a[3]))
	get_tree().quit()


# ============================================================ o cartão

func _cartao() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(LADO_CARTAO, LADO_CARTAO)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var raiz := Node3D.new()
	vp.add_child(raiz)
	var planta := Node3D.new()
	raiz.add_child(planta)
	# duas cópias, uma girada 90°: sozinho o arbusto do Poly Haven é ralo
	# demais pra ler como moita de mata
	# (cada cópia centrada no próprio eixo: a origem do modelo fica 1,5 m
	# fora da planta)
	for giro in [0.0, PI * 0.5]:
		var pivo := Node3D.new()
		pivo.rotation.y = giro
		planta.add_child(pivo)
		var copia := (load(ARBUSTO) as PackedScene).instantiate() as Node3D
		pivo.add_child(copia)
		var c := _aabb(copia).get_center()
		copia.position -= pivo.global_basis.inverse() * Vector3(c.x, 0.0, c.z)
	# luz chapada (o cartão é iluminado no jogo; aqui só a cor e o recorte)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.55
	amb.environment = env
	vp.add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.light_energy = 0.75
	sol.rotation_degrees = Vector3(-50, 30, 0)
	vp.add_child(sol)
	await get_tree().process_frame
	var caixa := _aabb(planta)
	print("ARBUSTO aabb ", caixa)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var lado := maxf(caixa.size.x, caixa.size.y) * 1.04
	cam.size = lado
	# a base da planta encostada na base da imagem (a câmera é quadrada e a
	# planta é mais larga que alta): senão o cartão boiaria pela margem
	var centro := caixa.get_center()
	cam.position = Vector3(centro.x, caixa.position.y + lado * 0.5 - 0.01, caixa.end.z + 5.0)
	vp.add_child(cam)
	cam.make_current()
	for i in 6:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	# só a planta: o cartão é recortado nela (a base da planta é a base do
	# cartão — senão ele boiaria pela margem transparente)
	var usado := img.get_used_rect()
	var corte := img.get_region(usado)
	_sem_halo(corte)
	corte.save_png(ProjectSettings.globalize_path(CARTAO))
	print("CARTAO salvo ", CARTAO, " ", usado.size)


## O fundo transparente do render sai BRANCO (cor 1,1,1 com alfa 0). O
## mipmap mistura essa cor com a das folhas e, de longe ou de cima, a moita
## ficava branca. Os pixels transparentes ganham a cor média da própria planta.
func _sem_halo(img: Image) -> void:
	var soma := Color(0, 0, 0)
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				soma += Color(c.r, c.g, c.b)
				n += 1
	var media := Color(soma.r / maxf(n, 1), soma.g / maxf(n, 1), soma.b / maxf(n, 1), 0.0)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a <= 0.5:
				img.set_pixel(x, y, media)


func _aabb(no: Node3D) -> AABB:
	var caixa := AABB()
	var primeiro := true
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var a := m.global_transform * m.get_aabb()
		if primeiro:
			caixa = a
			primeiro = false
		else:
			caixa = caixa.merge(a)
	return caixa


# ============================================================ o arbusto

## Três cartões verticais cruzados (0°, 60°, 120°) com a foto do arbusto. A
## imagem tem a mesma proporção da câmera (quadrada): o arbusto fica do
## tamanho que ele tinha no kit (0,85 m de raio, 1,25 m de altura), um tanto
## enterrado pra não aparecer a base reta em ladeira.
func _arbusto() -> void:
	var tex := load(CARTAO) as Texture2D
	if tex == null:
		push_error("sem o cartão: rode o passo `cartao` e o --import antes")
		return
	var mat := StandardMaterial3D.new()
	mat.resource_name = "MI_arbusto_cartao"
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.45
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# o verso do cartão recebe a mesma luz da frente (folhagem fina)
	mat.backlight_enabled = true
	mat.backlight = Color(0.1, 0.12, 0.08)
	# a foto do arbusto sai clara (luz chapada do estúdio): de perto, na
	# lanterna, estourava em branco
	mat.albedo_color = Color(0.62, 0.66, 0.56)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# a altura do cone do kit (1,25 m) e a largura na proporção do recorte
	var alt := 1.15
	var larg := alt * float(tex.get_width()) / float(tex.get_height())
	var base := -0.06
	for k in 3:
		var a := PI * k / 3.0
		var d := Vector3(cos(a), 0.0, sin(a)) * larg * 0.5
		var n := Vector3(-sin(a), 0.0, cos(a))
		# a normal puxada pra cima: o cartão não escurece de lado pro sol
		var nn := (n * 0.35 + Vector3.UP).normalized()
		var p0 := -d + Vector3.UP * base
		var p1 := d + Vector3.UP * base
		var p2 := d + Vector3.UP * (base + alt)
		var p3 := -d + Vector3.UP * (base + alt)
		for par in [[p0, Vector2(0, 1)], [p1, Vector2(1, 1)], [p2, Vector2(1, 0)],
				[p0, Vector2(0, 1)], [p2, Vector2(1, 0)], [p3, Vector2(0, 0)]]:
			st.set_normal(nn)
			st.set_uv(par[1])
			st.add_vertex(par[0])
	var malha := ArrayMesh.new()
	st.commit(malha)
	malha.surface_set_material(0, mat)
	malha.resource_name = "city_vegkit_BUSH"
	_salvar(malha, PASTA + "mesh_BUSH.tres")


# ============================================================ os troncos

func _tronco(arquivo: String, altura: float, r0: float, r1: float) -> void:
	var caminho := PASTA + arquivo
	var velha := load(caminho) as ArrayMesh
	if velha == null or velha.get_surface_count() == 0:
		push_error("sem malha: " + caminho)
		return
	var copa_mat := velha.surface_get_material(0)
	var arr := velha.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	# sem índice = malha que já passou por aqui (rodar de novo não estraga nada)
	var idx := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		idx = arr[Mesh.ARRAY_INDEX]
	else:
		for i in vs.size():
			idx.append(i)
	var e_tronco := func(v: Vector3) -> bool:
		return v.y <= altura + 0.03 and Vector2(v.x, v.z).length() <= r0 + 0.03
	# a copa: tudo menos os triângulos do prisma velho
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tirados := 0
	for t in range(0, idx.size(), 3):
		var a := vs[idx[t]]
		var b := vs[idx[t + 1]]
		var c := vs[idx[t + 2]]
		if e_tronco.call(a) and e_tronco.call(b) and e_tronco.call(c):
			tirados += 1
			continue
		for i in 3:
			if ns.size() > 0:
				st.set_normal(ns[idx[t + i]])
			st.add_vertex(vs[idx[t + i]])
	var malha := ArrayMesh.new()
	st.commit(malha)
	malha.surface_set_material(0, copa_mat)
	# o tronco novo
	var casca := StandardMaterial3D.new()
	casca.resource_name = "MI_casca"
	casca.albedo_texture = load(CASCA)
	casca.albedo_color = Color(0.72, 0.68, 0.62)
	casca.roughness = 1.0
	casca.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_superficie_do_tronco(malha, altura, r0, r1, arquivo.hash())
	malha.surface_set_material(1, casca)
	malha.resource_name = velha.resource_name
	print("TRONCO %s: %d triangulos do prisma velho tirados" % [arquivo, tirados])
	_salvar(malha, caminho)


## Dez lados, sete anéis: enterrado 0,35 m (ladeira), a raiz larga rente ao
## chão, afinando até o topo; cada vértice com um desvio pequeno (a casca não
## é um cilindro de torno). UV: duas voltas da textura em volta, uma a cada
## 1,4 m de altura.
func _superficie_do_tronco(malha: ArrayMesh, altura: float, r0: float, r1: float, semente: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var lados := 10
	var aneis := [
		[-0.35, r0 * 1.55], [0.0, r0 * 1.5], [0.18, r0 * 1.18], [0.5, r0 * 1.02],
		[altura * 0.45, lerpf(r0, r1, 0.45)], [altura * 0.8, lerpf(r0, r1, 0.8)], [altura, r1],
	]
	var pts: Array = []   # [anel][lado] -> Vector3
	for an in aneis:
		var linha: Array = []
		for i in lados + 1:
			var a := TAU * float(i % lados) / lados
			var r: float = float(an[1]) * (1.0 + rng.randf_range(-0.07, 0.07)) if i < lados else 0.0
			linha.append(Vector3(cos(a) * r, float(an[0]), sin(a) * r))
		linha[lados] = linha[0]
		pts.append(linha)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in aneis.size() - 1:
		for i in lados:
			var q := [pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]]
			var uv := [Vector2(2.0 * i / lados, -q[0].y / 1.4), Vector2(2.0 * (i + 1) / lados, -q[1].y / 1.4),
				Vector2(2.0 * (i + 1) / lados, -q[2].y / 1.4), Vector2(2.0 * i / lados, -q[3].y / 1.4)]
			# horário visto de FORA (a face da frente no Godot): com a ordem
			# ao contrário o tronco ficava "oco" — via-se a casca por dentro
			# (2026-12-05)
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_uv(uv[k])
				st.add_vertex(q[k])
	st.generate_normals()
	st.commit(malha)


func _salvar(malha: ArrayMesh, caminho: String) -> void:
	# o uid do arquivo de antes continua (as MultiMesh apontam por uid)
	var uid := ResourceLoader.get_resource_uid(caminho)
	var err := ResourceSaver.save(malha, caminho)
	if uid != ResourceUID.INVALID_ID:
		ResourceSaver.set_uid(caminho, uid)
	print("SALVO %s err=%d uid=%s" % [caminho, err, ResourceUID.id_to_text(uid)])
