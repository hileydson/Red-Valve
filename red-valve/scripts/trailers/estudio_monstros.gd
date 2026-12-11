extends Node3D

## ESTÚDIO dos trailers: um palco preto onde os inimigos do jogo posam um de
## cada vez, longe uns dos outros, cada um com a sua luz de recorte. A IA deles
## não roda (sem jogador no palco não há o que perseguir): o estúdio deixa o
## `_ready` e alguns quadros da animação correrem e congela só o script raiz,
## então a pose idle/ameaça continua viva nos AnimationPlayer/AnimationTree.
##
## `postos[i]` = {"no", "centro", "altura", "topo"} medidos pelos OSSOS (a AABB
## de malha com esqueleto vem em outra escala), para a câmera enquadrar.

const DISTANCIA := 80.0

var postos: Array = []
var cor_luz: Color = Color(1.0, 0.86, 0.75)
var cor_contra: Color = Color(1.0, 0.08, 0.04)


func montar(cenas: Array[String]) -> void:
	name = "EstudioDoTrailer"
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.10, 0.08)
	env.ambient_light_energy = 0.5
	env.glow_enabled = true
	env.glow_intensity = 0.6
	ambiente.environment = env
	add_child(ambiente)
	for i in cenas.size():
		var ps := load(cenas[i]) as PackedScene
		if ps == null:
			continue
		var m := ps.instantiate() as Node3D
		if m == null:
			continue
		var posto := Node3D.new()
		posto.name = "posto_%d" % i
		posto.position = Vector3(i * DISTANCIA, 0, 0)
		add_child(posto)
		var chao := StaticBody3D.new()
		chao.collision_layer = 0xFFFFFFFF
		chao.position = Vector3(0, -0.1, 0)
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(30, 0.2, 30)
		forma.shape = caixa
		chao.add_child(forma)
		var malha := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(30, 0.2, 30)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.02, 0.015, 0.015)
		mat.roughness = 0.25
		bm.material = mat
		malha.mesh = bm
		chao.add_child(malha)
		posto.add_child(chao)
		posto.add_child(m)
		# as criaturas (scans riggados) olham pro -Z; o resto dos inimigos, pro +Z
		postos.append({"no": m, "posto": posto, "centro": posto.position + Vector3(0, 1.2, 0),
			"altura": 2.0, "topo": posto.position + Vector3(0, 1.8, 0), "virar": cenas[i].contains("/criaturas/")})


## Depois de entrar na árvore: deixa a animação assentar, congela a IA e mede.
func preparar() -> void:
	for i in 6:
		await get_tree().physics_frame
	for p in postos:
		var m: Node3D = p["no"]
		if not is_instance_valid(m):
			continue
		m.set_physics_process(false)
		m.set_process(false)
		var posto: Node3D = p["posto"]
		# volta pro meio do palco virado pra +Z (a câmera fica na frente)
		m.global_position = posto.global_position
		m.rotation = Vector3(0, PI if bool(p.get("virar", false)) else 0.0, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	for p in postos:
		_medir(p)
		_iluminar(p)


func _medir(p: Dictionary) -> void:
	var m: Node3D = p["no"]
	if not is_instance_valid(m):
		return
	var minimo := Vector3(INF, INF, INF)
	var maximo := Vector3(-INF, -INF, -INF)
	var achou := false
	for e in m.find_children("*", "Skeleton3D", true, false):
		var s := e as Skeleton3D
		if not s.is_visible_in_tree():
			continue
		for b in s.get_bone_count():
			var w := s.global_transform * s.get_bone_global_pose(b).origin
			minimo = minimo.min(w)
			maximo = maximo.max(w)
			achou = true
	if not achou:
		return
	var posto: Node3D = p["posto"]
	var chao_y := posto.global_position.y
	var altura := maxf(maximo.y - chao_y, 0.6)
	# o rosto: o osso da cabeça (o mais baixo dos que têm "head" no nome, pra
	# não pegar a ponta de chifre/"HeadTop_End")
	for e in m.find_children("*", "Skeleton3D", true, false):
		var sk := e as Skeleton3D
		var melhor_y := INF
		for b in sk.get_bone_count():
			var nome := sk.get_bone_name(b).to_lower()
			if nome.contains("head") and not nome.contains("end") and not nome.contains("top"):
				var w := sk.global_transform * sk.get_bone_global_pose(b).origin
				if w.y < melhor_y:
					melhor_y = w.y
					p["cabeca"] = w
	p["altura"] = altura
	p["centro"] = Vector3((minimo.x + maximo.x) * 0.5, chao_y + altura * 0.55, (minimo.z + maximo.z) * 0.5)
	p["topo"] = Vector3((minimo.x + maximo.x) * 0.5, chao_y + altura * 0.86, (minimo.z + maximo.z) * 0.5)


func _iluminar(p: Dictionary) -> void:
	var posto: Node3D = p["posto"]
	var altura: float = p["altura"]
	var topo: Vector3 = p["topo"]
	var luz := SpotLight3D.new()
	luz.light_color = cor_luz
	luz.light_energy = 7.0
	luz.spot_range = altura * 6.0 + 6.0
	luz.spot_angle = 32.0
	luz.shadow_enabled = true
	posto.add_child(luz)
	luz.global_position = topo + Vector3(altura * 0.5, altura * 1.1 + 1.0, altura * 1.4 + 1.5)
	luz.look_at(topo - Vector3(0, altura * 0.3, 0))
	var contra := OmniLight3D.new()
	contra.light_color = cor_contra
	contra.light_energy = 6.0
	contra.omni_range = altura * 3.0 + 3.0
	posto.add_child(contra)
	contra.global_position = topo + Vector3(-altura * 0.6, altura * 0.3, -altura * 0.9 - 0.8)
	p["luz"] = luz


## Câmera sugerida pro posto `i`: de frente e de baixo, a uma distância que
## enquadra rosto/tronco. `lado` = -1 / 1 escolhe de que lado vem.
func enquadrar(i: int, lado: float, perto: float = 1.0) -> Array:
	var p: Dictionary = postos[i]
	var altura: float = p["altura"]
	var topo: Vector3 = p["topo"]
	var frente: Vector3 = p.get("frente", Vector3(0, 0, 1))
	var lateral := frente.cross(Vector3.UP)
	if p.has("cabeca"):
		# no rosto: perto, um pouco de baixo
		var cabeca: Vector3 = p["cabeca"]
		var dist_r := (altura * 0.32 + 0.55) * perto
		var pos_r := cabeca + frente * dist_r + lateral * (lado * dist_r * 0.3) + Vector3(0, -dist_r * 0.12, 0)
		return [pos_r, cabeca + Vector3(0, -0.04, 0)]
	var dist := (altura * 0.75 + 0.6) * perto
	var pos := topo + frente * dist + lateral * (lado * dist * 0.35) + Vector3(0, -altura * 0.18, 0)
	return [pos, topo + Vector3(0, -altura * 0.05, 0)]
