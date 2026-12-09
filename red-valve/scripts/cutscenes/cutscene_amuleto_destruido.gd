extends "res://scripts/stages/stage_1/cutscene_amuleto_quebrado.gd"

## O AMULETO DESTRUÍDO (Capítulo 5, na oficina, de volta da arena 3).
##
## A red valve acabou de cuspir os dois. Antes de contar tudo ao Jimmy, o
## Maycow Amaldiçoado faz de novo o que fez na saída da igreja — só que agora
## até o fim. Primeira pessoa, as mesmas mãos e as mesmas poses da cena do
## amuleto rachado (`cutscene_amuleto_quebrado.gd`), a esquerda já em chamas:
##
##   1. olha pras mãos; a direita vai ao bolso e volta com o amuleto rachado,
##      a aura roxa fraca em volta;
##   2. de raiva, bate uma mão na outra com o amuleto no meio. Na última
##      pancada o amuleto se DESFAZ: tudo fica em câmera lenta, os dois
##      pedaços maiores e os cacos voam, a magia estoura e a aura se apaga;
##   3. a cena muda pra terceira pessoa: o Maycow Amaldiçoado curvado de dor,
##      a pele em brasa, o braço pegando fogo — um clarão — e no lugar dele o
##      Maycow normal, o fogo apagado, a pele assentando.
##
## Daí a conversa segue com o jogador (o Maycow normal) onde o dublê parou.

## A câmera lenta da pancada que destrói, e quanto dela dura (relógio de verdade).
const LENTO_DA_DESTRUICAO := 0.12
const SEGUNDOS_EM_CAMERA_LENTA := 2.6
const DOURADO := Color(1.0, 0.78, 0.35)

## Pra onde ele olha quando olha pra frente (o Jimmy).
var olhar_para := Vector3.ZERO
## O chão onde o corpo dele está (o do player fica atrás da origem dele).
var _ponto := Vector3.ZERO
var _fogo_da_mao: Node3D
var _pedacos: Array[Node3D] = []


func rodar_na_oficina(dono: Node3D, jogador: CharacterBody3D, onde: Vector3, olhar: Vector3) -> void:
	olhar_para = olhar
	_ponto = onde
	var d := olhar - onde
	jogador.global_rotation.y = atan2(-d.x, -d.z)
	_preparar(dono, jogador, false)
	# o olho sai de onde o corpo está, não da origem do player
	_olho = _ponto + Vector3.UP * ALTURA_DO_OLHO
	fp.plantar(_olho, _olho + _frente * 6.0)
	_pos_atrasada = _cam.global_position
	_q_atrasado = _cam.global_basis.get_rotation_quaternion()
	_acender_mao_ja_em_chamas()
	await _passo_1_maos_na_oficina()
	await _passo_2_amuleto()
	await _passo_3_quebrar()
	await _esperar_a_camera_lenta()
	await _passo_destransformar()
	_soltar_a_cena()


# ============================================================ os passos

## Sai do preto já com as mãos subindo: ele olha pra baixo, as duas entram no
## quadro (a esquerda queimando), e a direita vai pro bolso buscar o amuleto.
func _passo_1_maos_na_oficina() -> void:
	create_tween().set_ignore_time_scale().tween_property(_preto, "color:a", 0.0, 0.8)
	var maos := _olho + _frente * 0.9 + Vector3.DOWN * 0.9
	fp.mirar(_olho, maos, 1.4, 1.4)
	fp.tocar(&"defesa", 0.0, 1.0)
	_entrada_dir = Vector3(0.03, -0.15, 0.06)
	_entrada_esq = Vector3(-0.05, -0.22, 0.1)
	_pose_dir.giro = -0.35
	_pose_esq.giro = 0.3
	_mexer(self, "_entrada_dir", Vector3.ZERO, 1.1, 0.0, true)
	_mexer(_pose_dir, "giro", 0.0, 1.2, 0.05, true)
	_mexer(self, "_entrada_esq", Vector3.ZERO, 1.3, 0.15, true)
	_mexer(_pose_esq, "giro", 0.0, 1.3, 0.1, true)
	await _real(1.9)
	# a direita passa a ser guiada a partir de onde está (sem pulo) e vai pro bolso
	var cam_inv := _ref.global_transform.affine_inverse()
	_pose_dir.alvo_pulso = cam_inv * _pose_dir.pulso_mundo - _pose_dir.balanco
	_pose_dir.alvo_palma = cam_inv.basis * _pose_dir.normal_mundo
	_pose_dir.giro = 0.0
	_pose_dir.peso = 1.0
	fp.mirar(_olho, _olho + _frente * 6.0 + Vector3.DOWN * 0.4, 0.9, 0.9)
	_mexer(_pose_dir, "alvo_pulso", PULSO_BOLSO, 1.3, 0.1, true)
	await _real(1.4)


## Na oficina ele já é o amaldiçoado: a mão esquerda queima desde o primeiro
## quadro, sem a faísca nem o "fuf" de quando acendeu na igreja.
func _acender_mao_ja_em_chamas() -> void:
	var fogo = FOGO.instantiate()
	fogo.name = "fogo_mao"
	fogo.fade_in = 0.5
	# menor que o da igreja: aqui a mão queima no quadro o tempo todo
	fogo.flame_scale = 0.8
	fogo.light_energy = 2.4
	_sk_esq.add_child(fogo)
	fogo.ignite(_sk_esq)
	_fogo_da_mao = fogo
	var laco := _som(SOM_FOGO_LACO, -16.0, 1.0)
	if laco:
		laco.name = "fogo_em_laco"


## O amuleto chega rachado: o inteiro nem aparece.
func _criar_amuletos() -> void:
	super._criar_amuletos()
	_amuleto.visible = false
	_amuleto_quebrado.visible = true
	_aura = AuraDoAmuleto.vestir(_amuleto_quebrado, true)
	if is_instance_valid(_aura):
		_aura.set("_forca", AuraDoAmuleto.FORCA_QUEBRADO)
		_aura.scale = Vector3.ONE * 0.8


## A pancada que rachava agora DESTRÓI (é a última, `GOLPE_QUE_RACHA`).
func _rachar(onde: Vector3) -> void:
	_destruir(onde)


## O amuleto se desfaz na palma: câmera lenta, clarão, a magia estourando, os
## dois pedaços maiores abrindo pros lados e os cacos voando — e a aura apaga.
func _destruir(onde: Vector3) -> void:
	Engine.time_scale = LENTO_DA_DESTRUICAO
	AudioServer.playback_speed_scale = 0.55
	_som(SONS + "amuleto_racha.ogg", 0.0, 0.7)
	_som(SONS + "pancada_1.ogg", 2.0, 0.6)
	# o tremor e o clarão andam no tempo de jogo: na câmera lenta, encurtados
	fp.tremer(0.07, 0.6 * LENTO_DA_DESTRUICAO)
	fp.piscar(Color(1.0, 0.95, 1.0), 0.75, 0.01 * LENTO_DA_DESTRUICAO, 0.9 * LENTO_DA_DESTRUICAO)
	GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.6)
	_estouro_magico(onde, 3.2)
	if is_instance_valid(_aura):
		_aura.queue_free()
	_aura = null
	var material := _material_do_amuleto()
	# os dois pedaços: cópias do rachado, cada uma pra um lado, girando
	for lado in [-1.0, 1.0]:
		var pedaco := _amuleto_quebrado.duplicate() as Node3D
		cidade.add_child(pedaco)
		pedaco.global_transform = _amuleto_quebrado.global_transform
		pedaco.scale = Vector3.ONE * 0.62
		_voar(pedaco, onde, _cam.global_basis.x * lado * 0.55 + Vector3.UP * 0.35 - _cam.global_basis.z * 0.15,
			Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), 0.9)
	# os cacos
	for i in 16:
		var caco := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		var t := randf_range(0.008, 0.02)
		prisma.size = Vector3(t, t * randf_range(0.8, 1.6), t * 0.35)
		caco.mesh = prisma
		if material:
			caco.material_override = material
		cidade.add_child(caco)
		caco.global_position = onde
		var dir := Vector3(randf_range(-1, 1), randf_range(-0.2, 1.0), randf_range(-1, 1)).normalized()
		_voar(caco, onde, dir * randf_range(0.35, 0.8), Vector3(randf_range(-20, 20), randf_range(-20, 20),
			randf_range(-20, 20)), randf_range(0.6, 1.1))
	_amuleto.visible = false
	_amuleto_quebrado.visible = false
	_na_palma = false
	# a luz roxa que sobra some devagar, junto com os pedaços
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.75, 0.45, 1.0)
	luz.omni_range = 2.5
	luz.light_energy = 6.0
	cidade.add_child(luz)
	luz.global_position = onde + Vector3.UP * 0.05
	_pedacos.append(luz)
	create_tween().tween_property(luz, "light_energy", 0.0, 0.45)


## Um pedaço voando de `de` até `de + desloca`, girando, e caindo no fim (o
## tween anda no tempo de jogo: na câmera lenta ele voa devagar).
func _voar(no: Node3D, de: Vector3, desloca: Vector3, giro: Vector3, duracao: float) -> void:
	_pedacos.append(no)
	var tw := no.create_tween().set_parallel(true)
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(no):
			no.global_position = de + desloca * k + Vector3.DOWN * 0.9 * k * k, 0.0, 1.0, duracao) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(no, "rotation", no.rotation + giro, duracao)


func _material_do_amuleto() -> Material:
	for m in _amuleto_quebrado.find_children("*", "MeshInstance3D", true, false):
		var malha := m as MeshInstance3D
		if malha.mesh and malha.mesh.get_surface_count() > 0:
			var mat := malha.get_active_material(0)
			if mat:
				return mat
	var dourado := StandardMaterial3D.new()
	dourado.albedo_color = DOURADO
	dourado.metallic = 0.85
	dourado.roughness = 0.35
	return dourado


## Os pedaços ainda voando, em câmera lenta, antes da cena mudar.
func _esperar_a_camera_lenta() -> void:
	await _real(maxf(SEGUNDOS_EM_CAMERA_LENTA - 1.15, 0.4))


# ============================================================ a volta ao normal

## O contrário da transformação da igreja (`_passo_3b_transformar`): o Maycow
## Amaldiçoado curvado de dor, a pele em brasa e o braço queimando; as veias
## sobem, a magia estoura, um clarão — e no lugar dele o Maycow normal, o fogo
## apagado, a pele assentando devagar.
func _passo_destransformar() -> void:
	fp.borrar(1.0, 0.35)
	await _real(0.35)
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	for p in _pedacos:
		if is_instance_valid(p):
			p.queue_free()
	_pedacos.clear()
	var laco := get_node_or_null("fogo_em_laco")
	var chao := _ponto
	var parasita := _ator_da_transformacao(MODELO_PARASITA, chao)
	# a dor chega ao clarão no meio da curva, não dobrado até o chão
	var ap_dor := parasita.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap_dor:
		ap_dor.speed_scale = 0.6
	var normal := _ator_da_transformacao(MODELO_NORMAL, chao)
	normal.visible = false
	var fogo := _fogo_no_braco(parasita)
	var cam := Camera3D.new()
	cam.name = "camera_volta_ao_normal"
	cam.near = 0.03
	cam.fov = 50.0
	cidade.add_child(cam)
	var lado := _frente.cross(Vector3.UP).normalized()
	var mira := chao + Vector3.UP * 1.2
	var de := _ponto_livre(mira, chao + lado * 2.1 + _frente * 0.9 + Vector3.UP * 1.45)
	var ate := _ponto_livre(mira, chao + lado * 1.45 + _frente * 0.65 + Vector3.UP * 1.5)
	cam.global_position = de
	cam.look_at(mira, Vector3.UP)
	cam.make_current()
	fp.maos_visiveis(false)
	if is_instance_valid(_fogo_da_mao):
		_fogo_da_mao.queue_free()
	var batida := _som(SOM_BATIMENTO, -6.0, 1.15)
	fp.borrar(0.0, 0.5)
	var corpo_p = DissolverCorpo.vestir(parasita)
	if corpo_p:
		corpo_p.parametro("cor_borda", Color(1.0, 0.42, 0.08))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.45, 0.15)
	luz.omni_range = 4.0
	luz.light_energy = 0.0
	cidade.add_child(luz)
	luz.global_position = mira + _frente * 0.5
	# o casaco preto some no galpão escuro: uma luz de preenchimento do lado da câmera
	var preenche := OmniLight3D.new()
	preenche.light_color = Color(1.0, 0.85, 0.75)
	preenche.omni_range = 5.0
	preenche.light_energy = 1.3
	cidade.add_child(preenche)
	preenche.global_position = chao + lado * 1.2 + _frente * 0.4 + Vector3.UP * 2.0
	# 1. a dor: a pele em brasa sobe, a magia estoura, a câmera chega tremendo
	var t := 0.0
	var proximo_estouro := 0.4
	const SUBIDA := 2.6
	while t < SUBIDA and is_inside_tree():
		t += get_process_delta_time() / maxf(Engine.time_scale, 0.01)
		var k := clampf(t / SUBIDA, 0.0, 1.0)
		if corpo_p:
			corpo_p.parametro("veias", k)
			corpo_p.parametro("dissolver", 0.25 * k * k)
		luz.light_energy = 0.6 + 3.2 * k * (0.75 + 0.25 * sin(t * 23.0))
		var tremor := 0.006 + 0.03 * k * k
		var giro := Basis.from_euler(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * tremor)
		cam.global_position = de.lerp(ate, k * k * (3.0 - 2.0 * k))
		mira = mira.lerp(_peito(parasita, mira), 0.12)
		cam.global_basis = Basis.looking_at(mira - cam.global_position, Vector3.UP) * giro
		if t >= proximo_estouro:
			proximo_estouro += lerpf(0.7, 0.28, k)
			_estouro_magico(chao + Vector3.UP * randf_range(1.0, 1.6) + lado * randf_range(-0.3, 0.3), 0.6 + k)
			if randf() < 0.5:
				_som(SONS + "esforco_%d.ogg" % ESFORCO_DO_GOLPE[randi() % ESFORCO_DO_GOLPE.size()], -3.0 + 4.0 * k, 0.85)
			GlobalUtils.vibrate_controller(null, 0.3 + 0.5 * k, 0.4 + 0.5 * k, 0.12)
		await get_tree().process_frame
	_som(SOM_DOR, -3.0, 0.82)
	# 2. o clarão: no lugar dele, o Maycow normal
	fp.piscar(Color(0.95, 0.9, 1.0), 1.0, 0.02, 1.0)
	_estouro_magico(chao + Vector3.UP * 1.3, 2.4)
	GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.5)
	await _real(0.06)
	if corpo_p:
		corpo_p.restaurar()
	# o normal segue do mesmo ponto do clipe: a dor acaba, só o corpo mudou
	var ap_p := parasita.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var ap_n := normal.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap_p and ap_n and ap_n.is_playing():
		ap_n.seek(ap_p.current_animation_position, true)
	if is_instance_valid(fogo):
		fogo.queue_free()
	if is_instance_valid(laco):
		create_tween().tween_property(laco, "volume_db", -40.0, 0.8)
	parasita.queue_free()
	normal.visible = true
	var corpo_n = DissolverCorpo.vestir(normal)
	if corpo_n:
		corpo_n.parametro("cor_borda", Color(0.75, 0.55, 1.0))
		corpo_n.parametro("veias", 1.0)
		corpo_n.parametro("dissolver", 0.45)
	luz.light_color = Color(0.7, 0.55, 1.0)
	t = 0.0
	const ASSENTA := 2.2
	while t < ASSENTA and is_inside_tree():
		t += get_process_delta_time() / maxf(Engine.time_scale, 0.01)
		var k := clampf(t / ASSENTA, 0.0, 1.0)
		if corpo_n:
			corpo_n.parametro("dissolver", 0.45 * (1.0 - k))
			corpo_n.parametro("veias", 1.0 - k)
		luz.light_energy = lerpf(3.6, 0.0, k)
		var tremor := 0.025 * (1.0 - k) + 0.003
		var giro := Basis.from_euler(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * tremor)
		mira = mira.lerp(_peito(normal, mira), 0.12)
		cam.global_basis = Basis.looking_at(mira - cam.global_position, Vector3.UP) * giro
		await get_tree().process_frame
	if corpo_n:
		corpo_n.restaurar()
	await _real(0.5)
	# 3. a tela borra e quem fica no lugar do dublê é o jogador (o normal)
	fp.borrar(1.0, 0.4)
	await _real(0.4)
	normal.queue_free()
	luz.queue_free()
	preenche.queue_free()
	cam.queue_free()
	for no in [batida, laco]:
		if is_instance_valid(no):
			no.queue_free()
	fp.borrar(0.0, 0.5)


## O peito do ator (o clipe de dor curva o corpo e leva o quadril junto: a
## câmera segue isto, não um ponto fixo).
func _peito(raiz: Node3D, reserva: Vector3) -> Vector3:
	if not is_instance_valid(raiz):
		return reserva
	var sk := raiz.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return reserva
	for nome in ["Spine2", "Spine02", "Spine1", "Spine"]:
		var i := sk.find_bone(nome)
		if i >= 0:
			return sk.global_transform * sk.get_bone_global_pose(i).origin
	return reserva


## A câmera não atravessa a parede da oficina: se tiver muro entre o peito
## dele e o ponto, ela para antes.
func _ponto_livre(de: Vector3, quer: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(de, quer)
	q.exclude = [player.get_rid()]
	var bateu := cidade.get_world_3d().direct_space_state.intersect_ray(q)
	if bateu:
		return bateu.position + (de - quer).normalized() * 0.3
	return quer


## Desmonta a primeira pessoa; a conversa assume a câmera dela de novo.
func _soltar_a_cena() -> void:
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	GlobalUtils.parar_musica(2.0)
	if is_instance_valid(fp):
		fp.queue_free()
	if is_instance_valid(_camada):
		_camada.queue_free()
	_pose_dir = null
	_pose_esq = null
	terminou.emit()
