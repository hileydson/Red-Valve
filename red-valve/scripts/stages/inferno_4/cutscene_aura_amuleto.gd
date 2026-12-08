extends "res://scripts/cutscenes/cutscene_cap1.gd"

## A AURA DO AMULETO (Capítulo 1, altar do começo do inferno 4).
##
## Uma chama roxa pequena flutua em cima do altar. O Maycow chega perto, tira o
## amuleto do bolso, passa ele pela chama — ela entra no amuleto, que fica com
## a aura —, olha pro amuleto e guarda de novo. Conclui `CAP1_AURA_AMULETO`,
## que libera o primeiro poder da cogblade (o arremesso). A tela do poder novo
## vem depois, já em jogo (`inferno_4.gd`).
##
## O Maycow normal não tem clipe de pegar nada: o braço ESQUERDO (a direita
## costuma estar com a arma) é posto por `pose_apontada.gd`, mirando pontos do
## mundo — o bolso, a chama, a frente do rosto —, e o amuleto acompanha a ponta
## do braço quadro a quadro. A cabeça mira o amuleto pelo mesmo modificador.
##
## Quem chama: `inferno_4.gd`, ao pegar a chama (o selecionável do altar).
## O púlpito do cemitério (Capítulo 3) roda a MESMA cena com a chama
## vermelha, e os púlpitos dos infernos 1 e 3 (`pulpito_do_poder.gd`) com a
## amarela e a branca: `evento` e `cor_aura` dizem qual poder é e de que cor o
## amuleto brilha quando a chama entra nele.

const PoseApontada := preload("res://scripts/cutscenes/pose_apontada.gd")
const AuraDoAmuleto := preload("res://scripts/systems/aura_do_amuleto.gd")
const SOM_AURA := "res://assets/sounds/player/espaco_travel.mp3"

const CAMINHO_ESQUELETO := "maycow_lopes_normal/Armature/Skeleton3D"
## O do parasita: o púlpito do inferno 1 (Capítulo 5) é com ele.
const CAMINHO_ESQUELETO_PARASITA := "maycow_lopes/Armature/Skeleton3D"
const OSSOS_BRACO := ["LeftArm", "LeftForeArm"]
const OSSO_MAO := "LeftHand"
const OSSO_CABECA := "Head"
## Até onde ele anda: a chama a esta distância (no chão) da frente dele.
const PERTO := 0.9
## Tamanho do amuleto na mão (o maior lado, em metros). Com 7,5 cm ele sumia
## dentro da mão.
const TAMANHO_AMULETO := 0.12
## Da ponta do braço (o pulso) até o meio da mão.
const PALMA := 0.07
## Onde o amuleto fica, no espaço da MÃO: ao longo dos dedos (do pulso) e
## afastado da palma — a meia espessura dele vai por cima, pra ele encostar na
## palma em vez de atravessar a carne.
const AMULETO_NOS_DEDOS := 0.10
const AMULETO_FORA_DA_PALMA := 0.024
## Quanto a face do amuleto se inclina da palma pros olhos dele (0 = deitado na
## palma, 1 = de frente pros olhos). De frente, as pontas dele furavam a mão.
const AMULETO_PROS_OLHOS := 0.3
## Quanto os dedos fecham em volta dele (o morph `punho_e`, só o Maycow normal
## tem). Fechada de vez, a mão engolia o amuleto.
const PUNHO_NO_AMULETO := 0.15

var chama: Node3D
## O evento que a chama conclui (e que libera o poder).
var evento: String = Eventos.CAP1_AURA_AMULETO
## A cor do brilho no amuleto quando a chama entra (alfa 0 = o roxo da aura).
var cor_aura: Color = Color(0, 0, 0, 0)
## A chama já entrou no amuleto. É o que diz se a cena valeu quando `evento`
## vem vazio (a aura rubra do inferno 5, que não é evento da história).
var entrou := false
## Onde a chama flutuava: se a cena cair antes dela entrar no amuleto, volta.
var _chama_origem := Vector3.ZERO
var _pose: SkeletonModifier3D
var _amuleto: Node3D
var _alvo := Vector3.ZERO
var _polo := Vector3.ZERO
var _peso := 0.0
var _cabeca_ponta := ""
var _peso_cabeca := 0.0
var _frente := Vector3.FORWARD
var _esquerda := Vector3.LEFT
var _sk: Skeleton3D
var _i_mao := -1
## A espessura do amuleto na mão (o lado mais fino da caixa dele, em metros).
var _espessura := 0.0
var _malha_corpo: MeshInstance3D
var _morfo_punho := -1


func rodar(dono: Node3D, jogador: CharacterBody3D, a_chama: Node3D) -> void:
	chama = a_chama
	_chama_origem = chama.global_position
	# o acabamento de cinema vale em todos os púlpitos: o do cemitério
	# (Capítulo 3) no frio da névoa, os dos infernos no calor
	var no_cemiterio := evento == Eventos.CAP3_PODER_CUT
	travar(dono, jogador, 50.0, "cemiterio" if no_cemiterio else "inferno")
	if filtro:
		if no_cemiterio:
			filtro.atmosfera(cam, "cinzas", 40)
		else:
			filtro.ajustar("calor", 0.12)
			filtro.atmosfera(cam, "brasas", 50)
	await _chegar_perto()
	if vale():
		await _gesto()
	_soltar()
	encerrar(0.8)


# ============================================================ a caminhada

func _chegar_perto() -> void:
	var c := chama.global_position
	var d := _no_chao(c - player.global_position)
	if d.length() > PERTO + 0.05:
		player.rotation.y = atan2(-d.x, -d.z)
		player.cutscene_set_auto_walk(true)
		var t := 0.0
		var parado := 0.0
		var antes := player.global_position
		while t < 4.0:
			await get_tree().process_frame
			if not vale():
				return
			if get_tree().paused:
				continue
			var dt := get_process_delta_time()
			t += dt
			d = _no_chao(c - player.global_position)
			player.rotation.y = lerp_angle(player.rotation.y, atan2(-d.x, -d.z), 0.15)
			var dir := d.normalized() if d.length() > 0.01 else _frente
			var lado := Vector3(-dir.z, 0.0, dir.x)
			plantar(player.global_position - dir * 2.6 + lado * 0.9 + Vector3.UP * 1.75, c)
			if d.length() < PERTO:
				break
			# encostou no altar: o passo não leva mais pra frente
			parado = parado + dt if player.global_position.distance_to(antes) < dt * 0.25 else 0.0
			antes = player.global_position
			if parado > 0.3:
				break
		player.cutscene_set_auto_walk(false)
		player.velocity = Vector3.ZERO
	d = _no_chao(c - player.global_position)
	if d.length() > 0.01:
		player.rotation.y = atan2(-d.x, -d.z)
	_frente = -player.global_basis.z
	_frente.y = 0.0
	_frente = _frente.normalized()
	# o corpo olha pro -Z: a direita é o +X dele, a esquerda o -X
	_esquerda = -player.global_basis.x
	_esquerda.y = 0.0
	_esquerda = _esquerda.normalized()


# ============================================================ o gesto

func _gesto() -> void:
	var sk := player.get_node_or_null(CAMINHO_ESQUELETO if GlobalEvents.is_maycow_normal
		else CAMINHO_ESQUELETO_PARASITA) as Skeleton3D
	if sk:
		_pose = PoseApontada.new()
		_pose.name = "pose_aura"
		sk.add_child(_pose)
		_sk = sk
		_i_mao = sk.find_bone(OSSO_MAO)
		for filho in sk.get_children():
			if filho is MeshInstance3D:
				_malha_corpo = filho
				_morfo_punho = _malha_corpo.find_blend_shape_by_name("punho_e")
				break
		# o amuleto segue a pose FINAL da mão (depois da mira do braço): o
		# esqueleto avisa quando os modificadores terminam
		sk.skeleton_updated.connect(_colar_amuleto)
		var i_cabeca := sk.find_bone(OSSO_CABECA)
		if i_cabeca >= 0 and sk.get_bone_children(i_cabeca).size() > 0:
			_cabeca_ponta = sk.get_bone_name(sk.get_bone_children(i_cabeca)[0])
	_montar_amuleto()

	var pe := _pe()
	var bolso := pe + Vector3.UP * 0.95 + _esquerda * 0.2 + _frente * 0.05
	# o pulso aqui e o amuleto ~10 cm acima, na altura dos olhos e a um palmo e
	# meio deles: com 30 cm o amuleto encostava na testa
	var rosto := pe + Vector3.UP * 1.42 + _frente * 0.42 + _esquerda * 0.04
	var c0 := chama.global_position
	# o encontro: a chama vem até onde a mão alcança (ela é atraída pelo amuleto)
	_mirar(bolso)
	await get_tree().process_frame
	var ombro: Vector3 = _pose.osso_no_mundo(OSSOS_BRACO[0]) if _pose else pe + Vector3.UP * 1.4
	var alcance: float = _pose.comprimento("braco") if _pose else 0.55
	if alcance < 0.2:
		alcance = 0.55
	var encontro := ombro + (c0 - ombro).normalized() * alcance * 0.85
	if ombro.distance_to(c0) < alcance * 0.85:
		encontro = c0

	# o plano de lado: ele à esquerda, a chama à direita, os dois no quadro
	var meio := (pe + Vector3.UP * 1.25).lerp(c0, 0.5)
	var lado := _frente.cross(Vector3.UP).normalized()
	# do lado de onde a câmera já estava: o corte não pula pro outro lado
	if (pe + lado).distance_to(cam.global_position) > (pe - lado).distance_to(cam.global_position):
		lado = -lado
	var cam_lado := meio + lado * 2.4 + Vector3.UP * 0.2 - _frente * 0.3
	plantar(cam_lado, meio)
	foco(3.0, 6.0, 0.05)
	if filtro:
		filtro.mao = 0.8

	# 1) a mão vai ao bolso
	_polo = -_frente
	await fase(0.6, func(k: float) -> void:
		_peso = suave(k)
		_mirar(bolso))
	if not vale():
		return
	# 2) o amuleto sai do bolso
	if is_instance_valid(_amuleto):
		_amuleto.visible = true
	await esperar(0.2)

	# 3) leva até a chama, e ela vem ao encontro
	await fase(1.2, func(k: float) -> void:
		var e := suave(k)
		_polo = (-_frente).lerp(Vector3.DOWN + _esquerda * 0.6, e).normalized()
		_mirar(bolso.lerp(encontro, e))
		if is_instance_valid(chama):
			chama.global_position = c0.lerp(encontro + Vector3.UP * 0.02, suave(clampf(k * 1.3, 0.0, 1.0)))
		plantar(cam_lado.lerp(meio + lado * 1.7 + Vector3.UP * 0.1, e * 0.5), meio.lerp(encontro, e * 0.4)))
	if not vale():
		return

	# 4) a chama entra no amuleto
	await esperar(0.35)
	_tocar(SOM_AURA, 0.8, -4.0)
	if filtro:
		# a chama entra: a lente toma a cor dela
		var cor := cor_aura if cor_aura.a > 0.0 else Color(0.7, 0.3, 1.0)
		filtro.clarao(cor, 0.4, 1.2)
		filtro.pulso("halation", 1.4, 1.6)
		filtro.tremer(0.25, 0.6)
	if is_instance_valid(chama):
		chama.absorver(0.6, _amuleto)
	GlobalUtils.vibrate_controller(null, 0.5, 0.5, 0.35)
	await esperar(0.45)
	clarao(0.35, 0.5)
	if is_instance_valid(_amuleto):
		if cor_aura.a > 0.0:
			AuraDoAmuleto.vestir(_amuleto, true, false, cor_aura, cor_aura.lerp(Color.WHITE, 0.45))
		else:
			AuraDoAmuleto.vestir(_amuleto, true)
	entrou = true
	if evento != "":
		Eventos.concluir(evento)
	await esperar(0.5)
	if not vale():
		return

	# 5) traz pra frente do rosto e olha
	var olho := pe + Vector3.UP * 1.62
	var cam_perto := rosto + _frente * 0.55 + lado * 0.45 + Vector3.UP * 0.08
	# o close: o amuleto e o rosto nítidos, o inferno atrás vira mancha de fogo
	foco(1.1, 2.0, 0.07)
	await fase(1.0, func(k: float) -> void:
		var e := suave(k)
		_polo = (Vector3.DOWN + _esquerda * 0.6).normalized()
		_mirar(encontro.lerp(rosto, e))
		_peso_cabeca = e * 0.8
		plantar(cam_lado.lerp(cam_perto, e), meio.lerp(rosto.lerp(olho, 0.35), e)))
	if not vale():
		return
	await fase(1.8, func(k: float) -> void:
		_mirar(rosto + Vector3.UP * sin(k * PI) * 0.015)
		plantar(cam_perto + lado * k * 0.08, rosto.lerp(olho, 0.35)))
	if not vale():
		return

	# 6) guarda de novo
	var cam_fim := pe + _frente * 2.6 + lado * 1.2 + Vector3.UP * 1.5
	foco(3.5, 8.0, 0.05)
	await fase(0.8, func(k: float) -> void:
		var e := suave(k)
		_polo = (Vector3.DOWN + _esquerda * 0.6).normalized().lerp(-_frente, e)
		_mirar(rosto.lerp(bolso, e))
		_peso_cabeca = 0.8 * (1.0 - e)
		plantar(cam_perto.lerp(cam_fim, e), rosto.lerp(pe + Vector3.UP * 1.2, e)))
	if is_instance_valid(_amuleto):
		_amuleto.visible = false
	await fase(0.4, func(k: float) -> void:
		_peso = 1.0 - suave(k)
		_mirar(bolso))


## Braço (e cabeça) pro alvo; o amuleto vai pra mão.
func _mirar(alvo: Vector3) -> void:
	_alvo = alvo
	if _pose == null:
		if is_instance_valid(_amuleto):
			_amuleto.global_position = alvo
		return
	_pose.mirar("braco", OSSOS_BRACO, OSSO_MAO, alvo, _peso, _polo)
	if _cabeca_ponta != "":
		# o osso da cabeça cresce pro alto do crânio: mirar ELE no amuleto
		# deitava a cabeça toda. Mira um ponto acima, puxado um pouco pro
		# amuleto — vira um aceno, o rosto descendo pra olhar a mão.
		var cabeca: Vector3 = _pose.osso_no_mundo(OSSO_CABECA)
		var objeto := _amuleto.global_position if is_instance_valid(_amuleto) else alvo
		var olhar := cabeca + Vector3.UP * 0.5 + (objeto - cabeca).normalized() * 0.2
		_pose.mirar("cabeca", [OSSO_CABECA], _cabeca_ponta, olhar, _peso_cabeca)
	if is_instance_valid(_amuleto) and _i_mao < 0:
		var ponta: Vector3 = _pose.ponta_mirada("braco")
		var ombro: Vector3 = _pose.osso_no_mundo(OSSOS_BRACO[0])
		var dir := (ponta - ombro).normalized() if ponta.distance_to(ombro) > 0.01 else _frente
		_amuleto.global_position = ponta + dir * PALMA


func _montar_amuleto() -> void:
	var cena_amuleto := load(AuraDoAmuleto.modelo_atual()) as PackedScene
	if cena_amuleto == null:
		return
	_amuleto = Node3D.new()
	_amuleto.name = "amuleto_na_mao"
	cena.add_child(_amuleto)
	var modelo := cena_amuleto.instantiate() as Node3D
	_amuleto.add_child(modelo)
	for col in modelo.find_children("*", "CollisionObject3D", true, false):
		col.collision_layer = 0
		col.collision_mask = 0
	var caixa: AABB = AuraDoAmuleto._caixa(modelo, Transform3D.IDENTITY)
	var maior := maxf(maxf(caixa.size.x, caixa.size.y), caixa.size.z)
	var fator := TAMANHO_AMULETO / maior if maior > 0.0 else 0.24
	# deitado na palma: o lado fino do amuleto no X do pivô (a normal da
	# palma, ver `pose_na_mao`) e o comprido no Y (os dedos)
	var lados := [caixa.size.x, caixa.size.y, caixa.size.z]
	var fino := lados.find(lados.min())
	var comprido := lados.find(lados.max())
	if comprido == fino:
		comprido = (fino + 1) % 3
	var meio := 3 - fino - comprido
	var colunas := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	colunas[fino] = Vector3.RIGHT
	colunas[comprido] = Vector3.UP
	colunas[meio] = Vector3.BACK
	var giro := Basis(colunas[0], colunas[1], colunas[2])
	if giro.determinant() < 0.0:
		colunas[meio] = Vector3.FORWARD
		giro = Basis(colunas[0], colunas[1], colunas[2])
	modelo.transform = Transform3D(giro.scaled(Vector3.ONE * fator), -(giro * caixa.get_center()) * fator)
	_espessura = float(lados[fino]) * fator
	# a chama de outro poder: o amuleto já sai do bolso com a aura de antes
	if evento != Eventos.CAP1_AURA_AMULETO and Eventos.amuleto_com_aura():
		AuraDoAmuleto.vestir(_amuleto, true)
	_amuleto.visible = false


## O amuleto na mão, a cada atualização do esqueleto (já com a mira do braço).
func _colar_amuleto() -> void:
	if not is_instance_valid(_amuleto) or not is_instance_valid(_sk) or not is_instance_valid(_pose):
		return
	var mao: Transform3D = _pose._espaco(_sk) * _sk.get_bone_global_pose(_i_mao)
	var olhos: Vector3 = _pose.osso_no_mundo(OSSO_CABECA) + Vector3.UP * 0.08 + _frente * 0.08
	_amuleto.global_transform = pose_na_mao(mao, _espessura, olhos)
	if _morfo_punho >= 0 and is_instance_valid(_malha_corpo):
		_malha_corpo.set_blend_shape_value(_morfo_punho, PUNHO_NO_AMULETO if _amuleto.visible else 0.0)


## Onde o amuleto fica na mão ESQUERDA, dada a pose do osso dela no mundo. No
## espaço do osso da mão destes rigs +Y vai pras pontas dos dedos e X é a
## normal da palma (+X na direita, -X na esquerda; ver
## [[project_rig_maycow_normal]]): o pivô tem X = normal da palma, Y = dedos.
## Com `olhar` a face do amuleto se inclina um pouco pra esse ponto (os olhos
## dele), como quem mostra a medalha pra si mesmo: o lugar continua na palma.
static func pose_na_mao(mao: Transform3D, espessura: float, olhar := Vector3.INF) -> Transform3D:
	var dedos := mao.basis.y.normalized()
	var palma := -mao.basis.x.normalized()
	palma = (palma - dedos * palma.dot(dedos)).normalized()
	var lugar := mao.origin + dedos * AMULETO_NOS_DEDOS + palma * (AMULETO_FORA_DA_PALMA + espessura * 0.5)
	var face := palma
	if olhar != Vector3.INF and lugar.distance_to(olhar) > 0.05:
		face = palma.slerp((olhar - lugar).normalized(), AMULETO_PROS_OLHOS).normalized()
	var alto := (dedos - face * dedos.dot(face))
	if alto.length_squared() < 0.0001:
		alto = Vector3.UP - face * face.y
	alto = alto.normalized()
	return Transform3D(Basis(face, alto, face.cross(alto).normalized()), lugar)


func _soltar() -> void:
	if is_instance_valid(_sk) and _sk.skeleton_updated.is_connected(_colar_amuleto):
		_sk.skeleton_updated.disconnect(_colar_amuleto)
	if _morfo_punho >= 0 and is_instance_valid(_malha_corpo):
		_malha_corpo.set_blend_shape_value(_morfo_punho, 0.0)
	if is_instance_valid(_pose):
		_pose.queue_free()
	if is_instance_valid(_amuleto):
		_amuleto.queue_free()
	# a cena caiu antes da chama entrar no amuleto: ela volta pro altar e
	# continua lá pra ser pega (o dono religa a seleção)
	if is_instance_valid(chama) and not feita():
		chama.global_position = _chama_origem


## A chama entrou de vez (o evento dela concluído, ou — sem evento — `entrou`).
func feita() -> bool:
	return entrou if evento == "" else Eventos.feito(evento)


func _tocar(caminho: String, tom: float, volume: float) -> void:
	if not ResourceLoader.exists(caminho):
		return
	var s := AudioStreamPlayer.new()
	s.stream = load(caminho)
	s.pitch_scale = tom
	s.volume_db = volume
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


## O pé dele. A origem do jogador é o meio da cápsula (~0,9 m acima do chão):
## medida dali, a mão ia "ao bolso" acima da cabeça.
func _pe() -> Vector3:
	var de := player.global_position
	var q := PhysicsRayQueryParameters3D.create(de, de + Vector3.DOWN * 3.0)
	q.exclude = [player.get_rid()]
	var h := player.get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return de - Vector3.UP * 0.9
	return Vector3(de.x, (h.position as Vector3).y, de.z)


static func _no_chao(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
