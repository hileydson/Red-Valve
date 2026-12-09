extends Node

## A CABEÇA QUE CAI (2026-12-09) — só o Grizzolito humano, só na luta da
## quadra da escola. De tempos em tempos (curtos) a cabeça dele despenca, cada
## vez pra um lado diferente e de um jeito diferente (tomba e rola, salta e
## quica, escorrega rente ao corpo). Sem cabeça, ele anda até ela, ajoelha,
## pega com a mão direita, levanta, encaixa de volta no pescoço — e volta a
## brigar. Na arena (e em qualquer cena que não seja a escola) nada disso.
##
## O corpo fica sem cabeça encolhendo o osso `head` a zero (`SemCabeca`, um
## modificador depois da animação). A cabeça solta é uma malha própria, tirada
## da malha do humano: só os triângulos pesados no osso da cabeça, na pose de
## repouso (montada uma vez e guardada). O braço que pega é `pose_apontada.gd`.
##
## Quem cria: `grizzolito.gd`, no `_ready`, quando nasce na escola. Ele anda
## sem cabeça pelo `passo_ocupado` do Grizzolito.

const PoseApontada := preload("res://scripts/cutscenes/pose_apontada.gd")
const Poderes := preload("res://scripts/enemies/pastor/pastor_poderes.gd")

## Quanto de luta entre uma queda e a próxima (s), e antes da primeira.
const INTERVALO := Vector2(3.0, 6.0)
const PRIMEIRA := Vector2(2.5, 4.0)
## A cabeça como bola, pra quicar e rolar no chão (m).
const RAIO := 0.105
const GRAVIDADE := 11.0
## A que distância da cabeça ele para pra ajoelhar.
const PARA_PERTO := 0.55
## Ele para meio de lado, com a cabeça na frente da mão direita (rad).
const LADO_DA_MAO := 0.45
## Quanto o corpo desce pra pegar a cabeça (m) e em quanto tempo.
const AGACHAR := 0.33
const DUR_AGACHAR := 0.6
## Quanto o tronco inclina pra cabeça agachado (peso da mira da espinha).
const CURVA_DO_TRONCO := 0.8
## Sem cabeça ele anda mais devagar que o normal (1,7 m/s do humano).
const ANDA_SEM_CABECA := 1.45
## Andando atrás dela mais que isso (preso em algo), ela vem até ele.
const DESISTE_DE_ANDAR := 7.0
const SOM_QUEDA := "res://assets/sounds/igreja/cabecada.ogg"
const SOM_OSSO := "res://assets/sounds/igreja/transformacao_ossos.ogg"
const COR_SANGUE := Color(0.42, 0.0, 0.02)
## Os jeitos de cair: [velocidade pro lado, pra cima, giro (rad/s), freio do rolar].
const JEITOS := [
	[Vector2(1.0, 1.6), Vector2(0.6, 1.0), Vector2(6.0, 9.0), 1.6],   # tomba e rola longe
	[Vector2(0.9, 1.4), Vector2(2.8, 3.6), Vector2(12.0, 16.0), 2.6], # salta e quica
	[Vector2(0.35, 0.7), Vector2(0.0, 0.3), Vector2(3.0, 5.0), 3.2],  # escorrega rente ao corpo
]

## mesh (por instância do recurso) -> {"malha", "centro", "corte", "eixo"}
static var _feitas: Dictionary = {}

var g: CharacterBody3D
var _sk: Skeleton3D
var _humano: Node3D
var _malha: MeshInstance3D
var _osso := -1
var _bind := Transform3D.IDENTITY
var _dados: Dictionary = {}
var _sem: SemCabeca
var _pose
var _cabeca: Node3D
var _toco: MeshInstance3D
var _sangue: CPUParticles3D
var _espera := 0.0
var _rodando := false
var _ultimo_lado := 999.0
var _ultimo_jeito := -1
# a cabeça solta no chão
var _vel := Vector3.ZERO
var _eixo := Vector3.RIGHT
var _giro := 0.0
var _freio := 2.0
var _chao := 0.0
var _parada := true
var _origem := Vector3.ZERO
var _limite := 3.0


## Encolhe o osso da cabeça por cima da animação (1 = normal, 0 = sem cabeça).
## Guarda a pose da cabeça ANTES de encolher (`global_da_cabeca`): lida de fora,
## a do esqueleto podia já vir com a escala zero.
class SemCabeca extends SkeletonModifier3D:
	var osso := -1
	var escala := 1.0
	var global_da_cabeca := Transform3D.IDENTITY

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or osso < 0:
			return
		global_da_cabeca = sk.get_bone_global_pose(osso)
		if escala >= 0.999:
			return
		var p := sk.get_bone_pose(osso)
		p.basis = p.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * maxf(escala, 0.001))
		sk.set_bone_pose(osso, p)


func preparar(dono: CharacterBody3D) -> void:
	g = dono
	var humano := g.get_node_or_null("forma_humano") as Node3D
	if humano == null:
		return
	_humano = humano
	_sk = humano.find_child("Skeleton3D", true, false) as Skeleton3D
	if _sk == null:
		return
	for filho in _sk.get_children():
		if filho is MeshInstance3D:
			_malha = filho
			break
	_osso = _sk.find_bone("head")
	if _malha == null or _osso < 0:
		return
	_dados = _montar_malha()
	if _dados.is_empty():
		return
	_pose = PoseApontada.new()
	_pose.name = "braco_da_cabeca"
	_sk.add_child(_pose)
	# pernas e tronco primeiro: o braço é mirado já com o corpo agachado
	_pose.mirar("perna_e", ["thigh.L", "shin.L"], "foot.L", Vector3.ZERO, 0.0)
	_pose.mirar("perna_d", ["thigh.R", "shin.R"], "foot.R", Vector3.ZERO, 0.0)
	_pose.mirar("tronco", ["spine", "chest"], "upper_chest", Vector3.ZERO, 0.0)
	_pose.mirar("braco", ["upper_arm.R", "forearm.R"], "hand.R", Vector3.ZERO, 0.0)
	_sem = SemCabeca.new()
	_sem.name = "sem_cabeca"
	_sem.osso = _osso
	_sk.add_child(_sem)
	_espera = randf_range(PRIMEIRA.x, PRIMEIRA.y)


# ==============================================================================
# A MALHA DA CABEÇA
# ==============================================================================

## Os triângulos da malha do humano que são da cabeça (peso >= 0,5 no osso
## `head`), na pose de repouso, numa malha sem pele. Feita uma vez por recurso.
func _montar_malha() -> Dictionary:
	var chave := _malha.mesh.get_instance_id()
	if _feitas.has(chave):
		var d: Dictionary = _feitas[chave]
		_bind = d["bind"]
		return d
	var skin := _malha.skin
	if skin == null:
		return {}
	var bind := -1
	for i in skin.get_bind_count():
		var b := skin.get_bind_bone(i)
		if b == _osso or (b < 0 and String(skin.get_bind_name(i)) == "head"):
			bind = i
			break
	if bind < 0:
		return {}
	_bind = skin.get_bind_pose(bind)
	var arr := _malha.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ossos: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var pesos: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	if vs.is_empty() or ossos.is_empty() or idx.is_empty():
		return {}
	var tem_normal: bool = arr[Mesh.ARRAY_NORMAL] != null
	var tem_uv: bool = arr[Mesh.ARRAY_TEX_UV] != null
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if tem_normal else PackedVector3Array()
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if tem_uv else PackedVector2Array()
	var por := int(float(ossos.size()) / float(vs.size()))
	var na_cabeca := PackedByteArray()
	na_cabeca.resize(vs.size())
	for v in vs.size():
		var w := 0.0
		for k in por:
			if ossos[v * por + k] == bind:
				w += pesos[v * por + k]
		na_cabeca[v] = 1 if w >= 0.5 else 0
	var novo := PackedInt32Array()
	novo.resize(vs.size())
	novo.fill(-1)
	var nv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nuv := PackedVector2Array()
	var ni := PackedInt32Array()
	var soma := Vector3.ZERO
	for t in range(0, idx.size() - 2, 3):
		var a := idx[t]
		var b2 := idx[t + 1]
		var c := idx[t + 2]
		if na_cabeca[a] == 0 or na_cabeca[b2] == 0 or na_cabeca[c] == 0:
			continue
		for v in [a, b2, c]:
			if novo[v] < 0:
				novo[v] = nv.size()
				nv.append(vs[v])
				soma += vs[v]
				if tem_normal:
					nn.append(ns[v])
				if tem_uv:
					nuv.append(uvs[v])
			ni.append(novo[v])
	if nv.is_empty():
		return {}
	var saida := []
	saida.resize(Mesh.ARRAY_MAX)
	saida[Mesh.ARRAY_VERTEX] = nv
	if tem_normal:
		saida[Mesh.ARRAY_NORMAL] = nn
	if tem_uv:
		saida[Mesh.ARRAY_TEX_UV] = nuv
	saida[Mesh.ARRAY_INDEX] = ni
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, saida)
	var mat := _malha.get_active_material(0)
	if mat is BaseMaterial3D:
		# o corte do pescoço é um buraco: por dentro também desenha
		mat = (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
		(mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	if mat:
		malha.surface_set_material(0, mat)
	var repouso := _bind.affine_inverse()
	var d := {
		"malha": malha,
		"centro": soma / float(nv.size()),
		# a origem do osso da cabeça = o corte, e o eixo do pescoço ali
		"corte": repouso.origin,
		"eixo": repouso.basis.y.normalized(),
		"bind": _bind,
	}
	_feitas[chave] = d
	return d


# ==============================================================================
# QUANDO CAI
# ==============================================================================

func _na_escola() -> bool:
	var cena := get_tree().current_scene
	return cena != null and cena.scene_file_path.contains("escola")


## A luta da quadra rodando de verdade (fora de cutscene, fora da arena).
func _luta_de_pe() -> bool:
	return is_instance_valid(g) and bool(g.get("ativo")) and not bool(g.get("dead")) \
		and not bool(g.get("cutscene_mode")) and not bool(g.get("_na_arena")) \
		and int(g.get("forma")) == 0 and _na_escola() and not GlobalEvents.in_cutscene


func _physics_process(delta: float) -> void:
	if _dados.is_empty():
		return
	if _rodando:
		_fisica_da_cabeca(delta)
		_seguir_o_toco()
		return
	if not _luta_de_pe():
		return
	_espera -= delta
	if _espera <= 0.0 and not bool(g.get("_ocupado")) and g.is_on_floor():
		_sequencia()


## Um lado e um jeito diferentes dos da última vez.
func _sortear() -> Array:
	var lado := randf_range(-PI, PI)
	for i in 10:
		if absf(angle_difference(lado, _ultimo_lado)) > 1.2:
			break
		lado = randf_range(-PI, PI)
	_ultimo_lado = lado
	var jeito := randi() % JEITOS.size()
	if jeito == _ultimo_jeito:
		jeito = (jeito + 1 + randi() % (JEITOS.size() - 1)) % JEITOS.size()
	_ultimo_jeito = jeito
	return [lado, jeito]


func _sequencia() -> void:
	_rodando = true
	g.set("_ocupado", true)
	g.velocity.x = 0.0
	g.velocity.z = 0.0
	_passos().stop()
	_soltar_cabeca()
	# o corpo cambaleia com o tranco
	g.set("_clipe", &"")
	g.call("_tocar", &"dano", 0.1)
	var t := 0.0
	while t < 1.3 and not (t > 0.6 and _parada):
		await get_tree().physics_frame
		if _abortar():
			return
		t += get_physics_process_delta_time()
	if not await _andar_ate_a_cabeca():
		return
	if not await _pegar_e_encaixar():
		return
	_rodando = false
	_espera = randf_range(INTERVALO.x, INTERVALO.y)
	g.set("_clipe", &"")
	g.call("_tocar", &"rugido", 0.25)
	g.call("_fim_do_golpe", 0.6)


## A luta acabou de virar outra coisa (a arena, uma cutscene, a morte): a
## cabeça volta pro lugar na hora e ele fica como estava.
func _abortar() -> bool:
	if is_inside_tree() and _luta_de_pe():
		return false
	_devolver_ja()
	return true


func _devolver_ja() -> void:
	_rodando = false
	g.set("passo_ocupado", Vector3.ZERO)
	if is_instance_valid(_sem):
		_sem.escala = 1.0
	if _pose:
		_pose.peso("braco", 0.0)
		_pose.peso("tronco", 0.0)
		_pose.peso("perna_e", 0.0)
		_pose.peso("perna_d", 0.0)
	if is_instance_valid(_humano):
		_humano.position.y = 0.0
	_limpar_cabeca()
	if is_instance_valid(g) and not bool(g.get("dead")) and not bool(g.get("_na_arena")) \
			and bool(g.get("_ocupado")) and g.get("_clipe") != &"transformar":
		g.set("_ocupado", false)
	_espera = randf_range(INTERVALO.x, INTERVALO.y)


func _limpar_cabeca() -> void:
	for n in [_cabeca, _toco, _sangue]:
		if is_instance_valid(n):
			n.queue_free()
	_cabeca = null
	_toco = null
	_sangue = null


## Onde a cabeça está agora, presa no corpo (a pose da animação).
func _transform_da_cabeca_no_corpo() -> Transform3D:
	var t := _malha.global_transform * _sem.global_da_cabeca * _bind
	return t * Transform3D(Basis.IDENTITY, _dados["centro"])


func _soltar_cabeca() -> void:
	var cena := get_tree().current_scene
	var inicio := _transform_da_cabeca_no_corpo()
	_cabeca = Node3D.new()
	_cabeca.name = "cabeca_do_grizzolito"
	cena.add_child(_cabeca)
	_cabeca.global_transform = inicio
	var mi := MeshInstance3D.new()
	mi.mesh = _dados["malha"]
	mi.position = -(_dados["centro"] as Vector3)
	_cabeca.add_child(mi)
	# o corte do pescoço, na cabeça: uma lasca de carne
	var corte := _disco(0.062)
	_cabeca.add_child(corte)
	corte.transform = Transform3D(_base_do_eixo(_dados["eixo"]), (_dados["corte"] as Vector3) - (_dados["centro"] as Vector3))
	corte.scale = Vector3(1.0, 0.25, 1.0)
	_sem.escala = 0.0
	# o toco no corpo, e o sangue que escorre dele enquanto estiver sem cabeça
	_toco = _disco(0.07)
	cena.add_child(_toco)
	_sangue = Poderes.particulas(COR_SANGUE, Color(0.2, 0.0, 0.0, 0.0), 26, 0.55, 0.02, 0.045, 1.4, false, false)
	_sangue.name = "sangue_do_pescoco"
	_sangue.emission_sphere_radius = 0.03
	_sangue.spread = 28.0
	_sangue.gravity = Vector3(0.0, -9.0, 0.0)
	cena.add_child(_sangue)
	_seguir_o_toco()
	var jorro := Poderes.particulas(COR_SANGUE, Color(0.25, 0.0, 0.0, 0.0), 34, 0.7, 0.03, 0.07, 2.6, true, false)
	jorro.emission_sphere_radius = 0.05
	jorro.gravity = Vector3(0.0, -9.8, 0.0)
	cena.add_child(jorro)
	jorro.global_position = inicio.origin
	jorro.emitting = true
	var some := jorro.create_tween()
	some.tween_interval(1.5)
	some.tween_callback(jorro.queue_free)
	_som(SOM_OSSO, randf_range(1.35, 1.6), 0.0, 0.55)
	# a física: um lado e um jeito que não sejam os da última vez
	var s := _sortear()
	var lado: float = s[0]
	var j: Array = JEITOS[int(s[1])]
	var ry: float = g.rotation.y + lado
	var dir := Vector3(sin(ry), 0.0, cos(ry))
	var lateral := randf_range((j[0] as Vector2).x, (j[0] as Vector2).y)
	_vel = dir * lateral + Vector3.UP * randf_range((j[1] as Vector2).x, (j[1] as Vector2).y)
	var rolar := Vector3.UP.cross(dir).normalized()
	_eixo = (rolar + Vector3(randf_range(-0.6, 0.6), randf_range(-0.4, 0.4), randf_range(-0.6, 0.6))).normalized()
	_giro = randf_range((j[2] as Vector2).x, (j[2] as Vector2).y) * (1.0 if randf() < 0.8 else -1.0)
	_freio = float(j[3])
	_chao = g.global_position.y
	_parada = false
	_origem = inicio.origin
	_limite = _espaco_livre(inicio.origin, dir)


## Até onde a cabeça pode ir antes de bater num muro (ou no jogador).
func _espaco_livre(de: Vector3, dir: Vector3) -> float:
	var espaco := g.get_world_3d().direct_space_state
	var a := Vector3(de.x, _chao + 0.25, de.z)
	var q := PhysicsRayQueryParameters3D.create(a, a + dir * 3.2)
	var fora: Array[RID] = [g.get_rid()]
	var jogador: Variant = g.get("player")
	if jogador is CollisionObject3D and is_instance_valid(jogador):
		fora.append((jogador as CollisionObject3D).get_rid())
	q.exclude = fora
	var r := espaco.intersect_ray(q)
	if r.is_empty():
		return 3.0
	return maxf(a.distance_to(r["position"]) - 0.3, 0.2)


func _fisica_da_cabeca(delta: float) -> void:
	if _parada or not is_instance_valid(_cabeca):
		return
	_vel.y -= GRAVIDADE * delta
	var p := _cabeca.global_position + _vel * delta
	var andou := Vector2(p.x - _origem.x, p.z - _origem.z).length()
	if andou > _limite:
		_vel.x = 0.0
		_vel.z = 0.0
		p = Vector3(_cabeca.global_position.x, p.y, _cabeca.global_position.z)
	if p.y <= _chao + RAIO:
		p.y = _chao + RAIO
		if -_vel.y > 1.1:
			# quica
			_som(SOM_QUEDA, randf_range(0.9, 1.25), clampf(-14.0 + 4.0 * -_vel.y, -14.0, 0.0))
			_vel.y = -_vel.y * 0.36
			_vel.x *= 0.65
			_vel.z *= 0.65
			_giro *= 0.6
		else:
			# rola: o giro vira o do rolar no chão e vai parando
			_vel.y = 0.0
			var h := Vector2(_vel.x, _vel.z)
			var v := maxf(h.length() - _freio * delta, 0.0)
			h = h.normalized() * v if h.length() > 0.0001 else Vector2.ZERO
			_vel.x = h.x
			_vel.z = h.y
			if v > 0.001:
				_eixo = _eixo.lerp(Vector3.UP.cross(Vector3(h.x, 0.0, h.y)).normalized(), minf(1.0, delta * 10.0)).normalized()
				_giro = v / RAIO
			else:
				_giro = 0.0
			if v < 0.04:
				_parada = true
	_cabeca.global_position = p
	if absf(_giro) > 0.0 and _eixo.length_squared() > 0.5:
		_cabeca.global_basis = Basis(_eixo.normalized(), _giro * delta) * _cabeca.global_basis


## O toco e o sangue no pescoço acompanham o corpo.
func _seguir_o_toco() -> void:
	if not is_instance_valid(_toco):
		return
	var t := _malha.global_transform * _sem.global_da_cabeca
	_toco.global_transform = Transform3D(t.basis.orthonormalized() * Basis.from_scale(Vector3(1.0, 0.25, 1.0)), t.origin)
	if is_instance_valid(_sangue):
		_sangue.global_position = t.origin
		_sangue.direction = t.basis.y.normalized()


# ==============================================================================
# BUSCAR, PEGAR E ENCAIXAR
# ==============================================================================

func _andar_ate_a_cabeca() -> bool:
	var t := 0.0
	var anda := ANDA_SEM_CABECA
	while true:
		await get_tree().physics_frame
		if _abortar():
			return false
		var dt := get_physics_process_delta_time()
		t += dt
		var para := _cabeca.global_position - g.global_position
		para.y = 0.0
		var dist := para.length()
		# meio de lado: a cabeça fica na frente da mão direita
		var giro := atan2(para.x, para.z) + LADO_DA_MAO
		g.rotation.y = rotate_toward(g.rotation.y, giro, 4.0 * dt)
		if dist <= PARA_PERTO and absf(angle_difference(g.rotation.y, giro)) < 0.35:
			break
		if t > DESISTE_DE_ANDAR:
			# preso em algo: a cabeça "rola" até os pés dele
			var perto := g.global_position + Vector3(sin(g.rotation.y), 0.0, cos(g.rotation.y)) * PARA_PERTO
			_cabeca.global_position = Vector3(perto.x, _chao + RAIO, perto.z)
			_parada = true
			break
		if dist > PARA_PERTO:
			var frente := Vector3(sin(g.rotation.y), 0.0, cos(g.rotation.y))
			g.set("passo_ocupado", frente * anda)
			g.call("_tocar", &"andar", 0.25)
			if not _passos().playing:
				_passos().pitch_scale = 0.9
				_passos().play()
		else:
			g.set("passo_ocupado", Vector3.ZERO)
			g.call("_tocar", &"parado", 0.25)
	g.set("passo_ocupado", Vector3.ZERO)
	_passos().stop()
	return true


func _pegar_e_encaixar() -> bool:
	_parada = true
	var no_chao := _cabeca.global_position
	# a mão pega por cima da cabeça
	var pega := no_chao + Vector3.UP * 0.07
	var fora := (g.global_basis.x.normalized() * -1.0 - Vector3.UP).normalized()
	var frente := Vector3(sin(g.rotation.y), 0.0, cos(g.rotation.y))
	# os pés ficam plantados onde estão; o corpo desce por cima deles
	var pe_e: Vector3 = _pose.osso_no_mundo("foot.L")
	var pe_d: Vector3 = _pose.osso_no_mundo("foot.R")
	g.set("_clipe", &"")
	g.call("_tocar", &"parado", 0.2)
	# AGACHA: desce, curva o tronco pra cabeça e o braço direito vai até ela
	if not await _fase(DUR_AGACHAR, func(k: float) -> void:
			var e := smoothstep(0.0, 1.0, k)
			_agachar(e, pe_e, pe_d, frente)
			_curvar_pra(no_chao, smoothstep(0.15, 1.0, k))
			_pose.mirar("braco", ["upper_arm.R", "forearm.R"], "hand.R", pega, smoothstep(0.3, 1.0, k), fora)):
		return false
	# um instante pra mão assentar em cima dela
	if not await _fase(0.2, func(_k: float) -> void:
			_agachar(1.0, pe_e, pe_d, frente)
			_curvar_pra(no_chao, 1.0)
			_pose.mirar("braco", ["upper_arm.R", "forearm.R"], "hand.R", pega, 1.0, fora)):
		return false
	# pega: o pouco que falta a cabeça sobe até a mão, puxada, com um rastro
	var b_chao := _cabeca.global_basis
	var p_chao := _cabeca.global_position
	var rastro := _rastro_da_cabeca()
	if not await _fase(0.3, func(k: float) -> void:
			_agachar(1.0, pe_e, pe_d, frente)
			_curvar_pra(no_chao, 1.0)
			_pose.mirar("braco", ["upper_arm.R", "forearm.R"], "hand.R", pega + Vector3.UP * 0.1 * k, 1.0, fora)
			_cabeca.global_position = p_chao.lerp(_mao(), smoothstep(0.0, 1.0, k))
			if is_instance_valid(rastro):
				rastro.global_position = _cabeca.global_position):
		return false
	if is_instance_valid(rastro):
		rastro.emitting = false
	# levanta e leva a cabeça até o pescoço
	var de := pega + Vector3.UP * 0.1
	if not await _fase(1.0, func(k: float) -> void:
			var e := smoothstep(0.0, 1.0, k)
			_agachar(1.0 - smoothstep(0.0, 0.7, k), pe_e, pe_d, frente)
			var lugar := _transform_da_cabeca_no_corpo()
			_curvar_pra(no_chao, 1.0 - e)
			_pose.mirar("braco", ["upper_arm.R", "forearm.R"], "hand.R", de.lerp(lugar.origin, e), 1.0, fora)
			_cabeca.global_position = _mao().lerp(lugar.origin, smoothstep(0.55, 1.0, k))
			_cabeca.global_basis = Basis(b_chao.get_rotation_quaternion().slerp(lugar.basis.get_rotation_quaternion(), e))):
		return false
	_agachar(0.0, pe_e, pe_d, frente)
	# ENCAIXA: estala, um tranco, e ela é dele de novo
	_som(SOM_OSSO, randf_range(0.85, 1.05), 2.0, 0.6)
	_limpar_cabeca()
	_sem.escala = 1.0
	var jogador: Variant = g.get("player")
	if jogador is Node3D and is_instance_valid(jogador) \
			and g.global_position.distance_to((jogador as Node3D).global_position) < 9.0:
		GlobalUtils.shake_camera(0.12, 0.15)
	if not await _fase(0.35, func(k: float) -> void:
			_pose.peso("braco", 1.0 - smoothstep(0.0, 1.0, k))):
		return false
	_pose.peso("braco", 0.0)
	return true


## O agachamento (0 = de pé, 1 = agachado): o corpo desce AGACHAR m e as pernas
## dobram com os pés presos no chão, os joelhos indo pra frente. O clipe de
## morrer não serve: ele dobra os joelhos com o quadril lá em cima (os pés saem
## do chão) e, quando o quadril desce, já está tombando de cara.
func _agachar(e: float, pe_e: Vector3, pe_d: Vector3, frente: Vector3) -> void:
	if is_instance_valid(_humano):
		_humano.position.y = -AGACHAR * e
	var joelho := (frente + Vector3.UP * 0.2).normalized()
	var peso := 1.0 if e > 0.001 else 0.0
	_pose.mirar("perna_e", ["thigh.L", "shin.L"], "foot.L", pe_e, peso, joelho)
	_pose.mirar("perna_d", ["thigh.R", "shin.R"], "foot.R", pe_d, peso, joelho)


## Fumaça escura saindo da cabeça enquanto ela sobe pra mão.
func _rastro_da_cabeca() -> CPUParticles3D:
	var cena := get_tree().current_scene
	if cena == null or not is_instance_valid(_cabeca):
		return null
	var r := Poderes.particulas(Color(0.35, 0.02, 0.04, 0.9), Color(0.05, 0.0, 0.0, 0.0), 30, 0.5, 0.04, 0.1, 0.5, false, false)
	r.name = "rastro_da_cabeca"
	r.emission_sphere_radius = 0.08
	r.gravity = Vector3(0.0, 0.6, 0.0)
	cena.add_child(r)
	r.global_position = _cabeca.global_position
	r.emitting = true
	var some := r.create_tween()
	some.tween_interval(1.2)
	some.tween_callback(r.queue_free)
	return r


func _passos() -> AudioStreamPlayer3D:
	return g.get("som_passos") as AudioStreamPlayer3D


## Curva a espinha pra frente e pra baixo, na direção de `ponto` (peso 0..1).
func _curvar_pra(ponto: Vector3, peso: float) -> void:
	var base: Vector3 = _pose.osso_no_mundo("spine")
	var rumo := ponto - base
	rumo.y = 0.0
	if rumo.length_squared() < 0.0001:
		rumo = Vector3(sin(g.rotation.y), 0.0, cos(g.rotation.y))
	var dir := (rumo.normalized() * 0.6 + Vector3.UP * 0.8).normalized()
	_pose.mirar("tronco", ["spine", "chest"], "upper_chest", base + dir, peso * CURVA_DO_TRONCO)


## A mão direita no mundo (a ponta mirada do braço).
func _mao() -> Vector3:
	return _pose.ponta_mirada("braco")


func _fase(duracao: float, passo: Callable) -> bool:
	var t := 0.0
	while t < duracao:
		await get_tree().physics_frame
		if _abortar():
			return false
		t += get_physics_process_delta_time()
		passo.call(clampf(t / duracao, 0.0, 1.0))
	return true


func _esperar(segundos: float) -> bool:
	return await _fase(segundos, func(_k: float) -> void: pass)


# ==============================================================================
# PEÇAS
# ==============================================================================

func _disco(raio: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = 12
	s.rings = 6
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.32, 0.01, 0.02)
	m.roughness = 0.35
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Uma base com o Y no eixo dado (o disco do corte fica deitado no pescoço).
func _base_do_eixo(y: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, y.normalized()))


func _som(caminho: String, tom: float, volume: float, corta: float = 0.0) -> void:
	var cena := get_tree().current_scene
	if cena == null or not ResourceLoader.exists(caminho):
		return
	var s := AudioStreamPlayer3D.new()
	s.stream = load(caminho)
	s.pitch_scale = tom
	s.volume_db = volume
	s.max_distance = 30.0
	cena.add_child(s)
	if is_instance_valid(_cabeca):
		s.global_position = _cabeca.global_position
	else:
		s.global_position = g.global_position + Vector3.UP * 1.6
	s.play()
	s.finished.connect(s.queue_free)
	if corta > 0.0:
		# o tween é do próprio som: morre junto se a cena trocar antes
		var t := s.create_tween()
		t.tween_interval(corta)
		t.tween_property(s, "volume_db", -40.0, 0.15)
		t.tween_callback(s.queue_free)
