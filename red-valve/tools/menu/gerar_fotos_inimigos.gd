extends Node3D

## As fotos dos ARQUIVOS DOS INIMIGOS (aba ARQUIVOS do menu): cada inimigo
## posto num estúdio escuro, em pé na pose parada, e fotografado de três
## quartos. Grava em res://assets/images/arquivos/inimigos/<id>.png.
##
##     Godot_v4.6.1 --path red-valve res://tools/menu/gerar_fotos_inimigos.tscn
##     FOTOS=chefe_drizzi,inimigo_lekroso ... (só alguns)
##     FOTOS_SAIDA=/algum/diretorio/ (grava lá em vez do res://, pra conferir)
##
## Precisa de janela (sem --headless). Os inimigos nascem com `cutscene_mode`
## ligado e sem player na cena, então ficam parados no lugar.
##
## `giro` (graus em Y) vira o modelo pra câmera; `preparar` é o nome de um
## método chamado no corpo antes da foto, com `args` (a forma de monstro do
## Grizzolito, a última forma do Vizinho). `folga` afasta a câmera.

const LADO := 768
const SAIDA := "res://assets/images/arquivos/inimigos/"

const INIMIGOS := [
	{"id": "inimigo_lekroso", "cena": "res://scenes/enemies/lekrosos/lekroso_1.tscn", "giro": 0.0},
	{"id": "inimigo_zumbi", "cena": "res://scenes/enemies/zombie_1.tscn", "giro": 180.0},
	{"id": "inimigo_cobalt_husker", "cena": "res://scenes/enemies/the_cobalt_husker.tscn", "giro": 180.0,
		"folga": 1.35},
	{"id": "inimigo_vizinho", "cena": "res://scenes/enemies/folded_neighbor.tscn", "giro": 0.0,
		"preparar": "_aplica_forma", "args": [4, true]},
	{"id": "inimigo_shadow_seraph", "cena": "res://scenes/enemies/shadow_seraph.tscn", "giro": 0.0},
	{"id": "inimigo_shadow_rock", "cena": "res://scenes/enemies/shadow_rock.tscn", "giro": 0.0},
	{"id": "inimigo_bizentty", "cena": "res://scenes/enemies/criaturas/bizentty.tscn", "giro": 205.0},
	{"id": "inimigo_rukist", "cena": "res://scenes/enemies/criaturas/rukist.tscn", "giro": 200.0},
	{"id": "inimigo_barat", "cena": "res://scenes/enemies/criaturas/barat.tscn", "giro": 190.0},
	{"id": "inimigo_brutoy", "cena": "res://scenes/enemies/criaturas/brutoy.tscn", "giro": 200.0},
	{"id": "inimigo_taran", "cena": "res://scenes/enemies/criaturas/taran.tscn", "giro": 195.0},
	{"id": "chefe_grizzolito", "cena": "res://scenes/enemies/grizzolito.tscn", "giro": 35.0,
		"preparar": "_trocar_forma", "args": [2]},
	{"id": "chefe_dona_nice", "cena": "res://scenes/enemies/dona_nice/boss_dona_nice.tscn", "giro": 0.0},
	{"id": "chefe_drizzi", "cena": "res://scenes/enemies/drizzi/drizzi_monstro.tscn", "giro": 0.0},
	{"id": "chefe_pastor", "cena": "res://scenes/enemies/pastor/pastor_seco.tscn", "giro": 0.0},
	{"id": "chefe_leo", "cena": "res://scenes/enemies/leo_weak/leo_weak.tscn", "giro": 180.0},
]

var _cam: Camera3D


func _ready() -> void:
	get_window().size = Vector2i(LADO, LADO)
	# o vigia dos arquivos acharia os inimigos daqui e poria o aviso na foto
	var vigia := GlobalUtils.get_node_or_null("ArquivosDeInimigos")
	if vigia:
		vigia.process_mode = Node.PROCESS_MODE_DISABLED
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.035, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.78, 0.8)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = false
	ambiente.environment = env
	add_child(ambiente)
	# chave de frente/cima, recorte vermelho de trás pra desenhar a silhueta
	for d in [[Vector3(-35, -25, 0), Color(1, 0.95, 0.9), 1.5],
			[Vector3(-15, 160, 0), Color(0.9, 0.2, 0.15), 1.2],
			[Vector3(-60, 70, 0), Color(0.7, 0.75, 0.9), 0.35]]:
		var luz := DirectionalLight3D.new()
		luz.rotation_degrees = d[0]
		luz.light_color = d[1]
		luz.light_energy = d[2]
		add_child(luz)
	_cam = Camera3D.new()
	_cam.fov = 32.0
	_cam.far = 200.0
	add_child(_cam)
	_cam.make_current()
	_rodar.call_deferred()


func _rodar() -> void:
	var so := OS.get_environment("FOTOS").split(",", false)
	var saida := OS.get_environment("FOTOS_SAIDA")
	if saida == "":
		saida = SAIDA
	for item in INIMIGOS:
		if not so.is_empty() and not so.has(item["id"]):
			continue
		await _fotografar(item, saida)
	get_tree().quit()


func _fotografar(item: Dictionary, saida: String) -> void:
	var cena := (load(item["cena"]) as PackedScene).instantiate() as Node3D
	var corpo: Node = cena if cena is CharacterBody3D else cena.find_child("enemy", false, false)
	if corpo == null:
		corpo = cena
	if "cutscene_mode" in corpo:
		corpo.set("cutscene_mode", true)
	add_child(cena)
	cena.rotation_degrees.y = float(item.get("giro", 0.0))
	if item.has("preparar") and corpo.has_method(item["preparar"]):
		corpo.callv(item["preparar"], item.get("args", []))
	# a pose parada assenta e as peças montadas por código nascem
	for _i in 50:
		await get_tree().process_frame
	if corpo is Node3D:
		(corpo as Node3D).position = Vector3.ZERO
	cena.set_physics_process(false)
	corpo.set_physics_process(false)
	await get_tree().process_frame
	var caixa := _caixa(cena)
	if caixa.size.y < 0.5:
		# malha com pele em escala de centímetro (zumbi, Husker): a caixa da
		# malha mente; vale a das colisões do corpo
		caixa = _caixa_das_colisoes(corpo)
		# centrada no corpo: as colisões de golpe ficam à frente dele
		if corpo is Node3D:
			var o := (corpo as Node3D).global_position
			caixa.position.x = o.x - caixa.size.x * 0.5
			caixa.position.z = o.z - caixa.size.z * 0.5
		caixa = caixa.grow(-0.15)
	var centro := caixa.get_center()
	var altura := maxf(caixa.size.y, maxf(caixa.size.x, caixa.size.z) * 0.8)
	var dist := altura * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)) * 1.15 * float(item.get("folga", 1.0))
	# três quartos, um pouco de baixo pra cima: o bicho fica maior que a câmera
	var dir := Vector3(0.45, 0.02, 1.0).normalized()
	_cam.global_position = centro + dir * dist
	_cam.look_at(centro, Vector3.UP)
	for _i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	# a janela nem sempre aceita o tamanho pedido: recorta o quadrado do meio
	var q := mini(img.get_width(), img.get_height())
	img = img.get_region(Rect2i((img.get_width() - q) / 2, (img.get_height() - q) / 2, q, q))
	img.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
	var arquivo: String = saida.path_join(String(item["id"]) + ".png")
	if arquivo.begins_with("res://"):
		img.save_png(ProjectSettings.globalize_path(arquivo))
	else:
		img.save_png(arquivo)
	print("FOTO ", item["id"], " caixa ", caixa)
	cena.queue_free()
	await get_tree().process_frame


func _caixa_das_colisoes(corpo: Node) -> AABB:
	var caixa := AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 2.0, 1.0))
	var tem := false
	for c in corpo.find_children("*", "CollisionShape3D", true, false):
		var cs := c as CollisionShape3D
		if cs.shape == null or cs.disabled:
			continue
		var r := cs.shape.get_debug_mesh().get_aabb()
		var a := cs.global_transform * r
		caixa = caixa.merge(a) if tem else a
		tem = true
	return caixa


func _caixa(no: Node) -> AABB:
	var caixa := AABB()
	var tem := false
	for mi in no.find_children("*", "VisualInstance3D", true, false):
		var v := mi as VisualInstance3D
		if not v.is_visible_in_tree() or v is Light3D or v is GPUParticles3D or v is CPUParticles3D:
			continue
		var a := v.global_transform * v.get_aabb()
		if a.size.length() < 0.01 or a.size.length() > 40.0:
			continue
		caixa = caixa.merge(a) if tem else a
		tem = true
	return caixa
