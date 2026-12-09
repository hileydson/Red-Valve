extends Node

## O AMULETO QUEBRADO (Capítulo 5, saindo da igreja depois de acordar).
##
## Primeira pessoa, na chuva, com um teclado lento por baixo:
##
##   1. em câmera lenta, ele olha devagar pras mãos e, ainda mais devagar,
##      pra frente — e as mãos giram mostrando as palmas (a direita no sentido
##      horário, a esquerda no anti-horário);
##   2. a mão direita vai ao bolso e volta com o amuleto deitado na palma, a
##      aura roxa em volta;
##   3. de raiva, ele bate uma mão na outra com o amuleto no meio, quatro vezes:
##      esforço na garganta, a câmera treme (cada vez mais), a magia da aura
##      estoura a cada pancada. Na última o amuleto racha (vira o modelo meio quebrado) e a aura vai
##      minguando, mas não apaga;
##   3b. (2026-12-07) a TRANSFORMAÇÃO, em terceira pessoa: o Maycow normal se
##      curvando de dor, as veias subindo, a magia estourando, um clarão — e
##      no lugar dele o parasita (`_passo_3b_transformar`);
##   4. a mão esquerda pega fogo: faísca, o "fuf", e a chama crescendo braço
##      acima (`_acender_mao`);
##   5. a mão em chamas sai e ele guarda o amuleto olhando pra frente; a tela
##      borra e a câmera passa pra TERCEIRA pessoa: o Maycow parasita (um
##      dublê do `maycow_lopes.glb`, braço esquerdo em chamas) de costas, a
##      câmera saindo de perto da nuca e se afastando devagar; a animação dele
##      roda uma vez e a tela escurece rápido junto com o fim dela.
##
## Daí o evento `CAP5_AMALDICOADO` fecha, a cidade recarrega com o Maycow
## parasita (`Eventos.maycow_amaldicoado`), e a stage_1 mostra a cartela
## "CAPÍTULO 5 — Amaldiçoado" e a explicação (`mostrar_cartela`).
##
## As mãos são as de `player_cutscene_fp.tscn`. Os clipes dão os dedos; a
## posição e o giro de cada mão vêm de `pose_da_mao_fp.gd` (um
## SkeletonModifier3D por mão), porque nenhum clipe junta as palmas ou mostra a
## palma pra cima. Os alvos dele são no espaço da CÂMERA — a mão é filha dela,
## e mirar a câmera num osso da mão faria a câmera correr atrás pra sempre.

signal terminou

const CENA_FP := "res://scenes/player/cutscene_fp/player_cutscene_fp.tscn"
const AuraDoAmuleto := preload("res://scripts/systems/aura_do_amuleto.gd")
const PoseDaMao := preload("res://scripts/player/pose_da_mao_fp.gd")
const EstouroMagia := preload("res://scripts/effects/estouro_magia_amuleto.gd")
const FOGO := preload("res://scenes/effects/hand_fire.tscn")
const MUSICA := "res://assets/sounds/musicas/teclado_amuleto.ogg"
const SONS := "res://assets/sounds/amuleto_quebrado/"
const SOM_FOGO_LACO := "res://assets/sounds/capitulo_4/fogo_rugindo.ogg"
## A chama saindo do braço (o pico dela é aos 0,8 s) e o grito de dor do
## Maycow — os mesmos do fogo da arena 2 (Cap. 4).
const SOM_ERUPCAO := "res://assets/sounds/capitulo_4/erupcao_fogo.ogg"
const SOM_DOR := "res://assets/sounds/capitulo_4/grito_fogo.ogg"
const PICO_DA_ERUPCAO := 0.75
const CENA_CIDADE := "res://scenes/stages/stage_1/stage_1.tscn"
const TAMANHO_AMULETO := 0.095
## Quanto o amuleto fica acima do osso da palma (a espessura da mão, e um
## pouco mais: a borda de trás ainda entrava na palma).
const ACIMA_DA_PALMA := 0.039
const CAMERA_LENTA := 0.45
const GOLPES := 4
## Em que pancada o amuleto racha (vira o modelo meio quebrado): a última.
const GOLPE_QUE_RACHA := 4
## O tremor de cada pancada (a primeira; cada uma soma `TREMOR_A_MAIS`).
## (2026-12-07: "a câmera tem de balançar mais") quase o triplo de antes, e a
## cabeça acompanha cada pancada (`_cabeca_no_golpe`).
const TREMOR_DO_GOLPE := 0.03
const TREMOR_A_MAIS := 0.013
const ALTURA_DO_OLHO := 1.62
## Quanto a mão esquerda gira no começo, mostrando a palma (rad; ~70°).
const GIRO_DA_ESQUERDA := 1.2
const ROXO := Color(0.62, 0.28, 1.0)
## O final em terceira pessoa: o dublê do parasita e onde a câmera passa (no
## espaço DELE: x à direita, y pra cima, z pras COSTAS — ele olha pro -Z).
const MODELO_PARASITA := "res://assets/3d_model/player/Maycow Lopes/maycow_lopes.glb"
const FOGO_PARASITA := preload("res://scenes/effects/parasite_fire.tscn")
const CAM_NUCA := Vector3(0.22, 1.74, 0.5)
const OLHA_NUCA := Vector3(0.05, 1.6, -2.0)
const CAM_COSTAS := Vector3(0.45, 1.9, 2.4)
const OLHA_COSTAS := Vector3(0.0, 1.3, -1.5)
const CAM_LONGE := Vector3(0.7, 2.5, 6.0)
const OLHA_LONGE := Vector3(0.0, 1.1, -1.0)
## Que voz e que pancada sai em cada golpe: as seis vozes são diferentes e as
## três pancadas voltam em outra ordem, pra não soar como um laço.
const ESFORCO_DO_GOLPE := [1, 4, 2, 6, 3, 5]
const PANCADA_DO_GOLPE := [1, 3, 2, 3, 1, 2]

## Poses no espaço da câmera (x da mão DIREITA; a esquerda espelha).
const PULSO_SEGURA := Vector3(0.04, -0.15, -0.27)
## Pra onde a mão direita vai quando sai do quadro (o bolso, atrás e embaixo).
const PULSO_BOLSO := Vector3(0.22, -0.48, 0.02)
const PALMA_SEGURA := Vector3(-0.3, 0.6, 0.8)
const PULSO_FOGO := Vector3(-0.11, -0.09, -0.27)
## A palma de baixo (direita) na hora das pancadas, e a de cima (esquerda).
const PULSO_BATE := Vector3(0.03, -0.17, -0.28)
const PALMA_BATE := Vector3(-0.15, 1.0, 0.35)
const PALMA_DE_CIMA := Vector3(0.15, -1.0, -0.2)
## Altura da palma de cima sobre a de baixo: armada e encostada.
const ALTURA_ARMADO := 0.13
const ALTURA_CONTATO := 0.028
## O antebraço esquerdo descendo de cima (curto na tela), não atravessado.
const ANTEBRACO_DE_CIMA := Vector3(0.5, -0.3, -0.8)
const PALMA_FOGO := Vector3(0.35, 0.25, 0.9)

## A INÉRCIA das mãos: elas não andam coladas na câmera. Quando a cabeça vira
## (ou treme, ou respira), as mãos ficam um instante pra trás e se recompõem
## logo depois, girando em volta do peito (`PIVO_DO_CORPO`, espaço da câmera).
## Uma mola um pouco frouxa: chega com um tiquinho de passada.
const PIVO_DO_CORPO := Vector3(0.0, -0.3, 0.12)
const MOLA_GIRO := 6.5
const MOLA_POSICAO := 9.0
const AMORTECIDO := 0.7
## O máximo que as mãos ficam pra trás (rad e metros).
const ATRASO_MAX_GIRO := 0.2
const ATRASO_MAX_POSICAO := 0.03

## A stage_1 recarregada mostra a cartela e a explicação (ver stage_1.gd).
static var mostrar_cartela := false

var cidade: Node3D
var player: CharacterBody3D
var fp: Node3D
var _cam: Camera3D
var _sk_esq: Skeleton3D
var _sk_dir: Skeleton3D
var _pose_esq
var _pose_dir
## Os dois amuletos: o inteiro e o meio quebrado (troca na pancada que racha).
var _amuleto: Node3D
var _amuleto_quebrado: Node3D
var _aura: Node3D
var _na_palma := false
## Nas pancadas a mão esquerda segue a palma direita (`_colar_amuleto`).
var _golpeando := false
var _altura_do_golpe := 0.13
## Pra onde a câmera olha nas pancadas (fixo: ver `_passo_3_quebrar`).
var _mira_do_golpe := Vector3.ZERO
var _preto: ColorRect
var _camada: CanvasLayer
var _olho := Vector3.ZERO
var _frente := Vector3.FORWARD
## O fogo da mão esquerda (partículas e luz que seguem a mão).
var _fogo_nos: Array = []
var _fogo_luz: OmniLight3D
var _fogo_forca := 0.0
## As mãos mexendo um pouco com a respiração (`_process`); menos nas pancadas.
var _balanco_forca := 1.0
var _relogio := 0.0
## Quanto cada mão ainda está pra baixo na entrada (soma no `balanco`).
var _entrada_esq := Vector3.ZERO
var _entrada_dir := Vector3.ZERO
## A "câmera atrasada" que as mãos seguem (filha da câmera, ver `_inercia`).
var _ref: Node3D
var _maos_base := Transform3D.IDENTITY
var _q_atrasado := Quaternion.IDENTITY
var _giro_vel := Vector3.ZERO
var _pos_atrasada := Vector3.ZERO
var _pos_vel := Vector3.ZERO
## O final em terceira pessoa (`_passo_6_terceira_pessoa`).
var _dubl: Node3D
var _cam3: Camera3D
## 0 = na nuca, 1 = mostrando as costas, 2 = longe.
var _recuo := 0.0


func rodar(dono: Node3D, jogador: CharacterBody3D) -> void:
	_preparar(dono, jogador)
	await _passo_1_maos_na_chuva()
	await _passo_2_amuleto()
	await _passo_3_quebrar()
	await _passo_3b_transformar()
	await _passo_4_fogo()
	await _passo_5_olhar()
	await _passo_6_terceira_pessoa()
	_terminar()


## Tudo o que a cena monta antes do primeiro passo: o corpo do jogador fora, a
## camada preta, a câmera de primeira pessoa com as mãos e as poses delas. A
## cena do amuleto destruído (`cutscene_amuleto_destruido.gd`, na oficina) usa
## a mesma montagem, sem a chuva.
func _preparar(dono: Node3D, jogador: CharacterBody3D, com_chuva: bool = true) -> void:
	cidade = dono
	player = jogador
	GlobalEvents.in_cutscene = true
	player.velocity = Vector3.ZERO
	if player.has_method("cutscene_set_player_control"):
		player.cutscene_set_player_control(false)
	player.cutscene_set_model_hidden(true)
	player.cutscene_set_hud_enabled(false)
	player.cutscene_set_camera_current(false)
	# a lanterna do corpo escondido ficaria parada num oval no chão; quem
	# ilumina aqui é a luz das mãos e a aura (ela volta acesa na recarga)
	if player.has_method("apagar_lanterna_agora"):
		player.apagar_lanterna_agora()

	_camada = CanvasLayer.new()
	_camada.layer = 110
	add_child(_camada)
	_preto = ColorRect.new()
	_preto.color = Color.BLACK
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(_preto)

	GlobalUtils.tocar_musica(MUSICA, -8.0, 2.5)

	_frente = -player.global_basis.z
	_frente.y = 0.0
	_frente = _frente.normalized() if _frente.length() > 0.01 else Vector3.FORWARD
	_olho = _piso_embaixo(player.global_position) + Vector3.UP * ALTURA_DO_OLHO

	fp = (load(CENA_FP) as PackedScene).instantiate() as Node3D
	cidade.add_child(fp)
	fp.plantar(_olho, _olho + _frente * 6.0)
	fp.assumir_camera()
	fp.maos_visiveis(true)
	# começa SEM as mãos na frente: o clipe de guardar, parado no fim
	fp.tocar(&"guardar", 1.0, 0.0)
	fp.animador.seek(fp.animador.current_animation_length, true)
	_cam = fp.camera
	# as mãos seguem uma câmera atrasada, não a câmera (`_inercia`)
	_ref = Node3D.new()
	_ref.name = "referencia_das_maos"
	_cam.add_child(_ref)
	_maos_base = fp.maos.transform
	_q_atrasado = _cam.global_basis.get_rotation_quaternion()
	_pos_atrasada = _cam.global_position
	# nada de foto parada: a câmera respira e as mãos acompanham (`_process`)
	fp.respiro = 1.4
	for sk in fp.find_children("*", "Skeleton3D", true, false):
		var pose = PoseDaMao.new()
		pose.camera = _ref
		if String(sk.get_parent().name) == "Armature":
			_sk_esq = sk
			pose.lado = -1.0
			_pose_esq = pose
		else:
			_sk_dir = sk
			pose.lado = 1.0
			_pose_dir = pose
		sk.add_child(pose)
	# o amuleto e o fogo colam na mão logo depois da pose (ver pose_da_mao_fp)
	_pose_dir.modification_processed.connect(_colar_amuleto)
	_pose_esq.modification_processed.connect(_seguir_o_fogo)
	if com_chuva:
		_chuva_nas_maos()


# ============================================================ os passos

## Olhando pra frente, sem as mãos. Ele olha pra baixo devagar e as mãos vão
## subindo pro quadro; daí olha pra frente, e enquanto a esquerda gira (a
## palma vindo pra ele) a direita vai saindo pra trás, pro bolso.
func _passo_1_maos_na_chuva() -> void:
	Engine.time_scale = CAMERA_LENTA
	await _real(0.4)
	create_tween().set_ignore_time_scale().tween_property(_preto, "color:a", 0.0, 3.0)
	await _real(2.2)
	# pra baixo, devagar; as mãos sobem no meio do caminho
	var maos := _olho + _frente * 0.9 + Vector3.DOWN * 0.9
	fp.mirar(_olho, maos, 0.8, 0.8)
	await _real(1.2)
	fp.tocar(&"defesa", 0.0, 2.2)
	# as duas não sobem iguais: cada uma começa mais embaixo e meio torta, e
	# chega no seu tempo (a direita na frente, a esquerda atrasada e mais lenta)
	_entrada_dir = Vector3(0.03, -0.15, 0.06)
	_entrada_esq = Vector3(-0.05, -0.22, 0.1)
	_pose_dir.giro = -0.35
	_pose_esq.giro = 0.3
	_mexer(self, "_entrada_dir", Vector3.ZERO, 2.0)
	_mexer(_pose_dir, "giro", 0.0, 2.2, 0.1)
	_mexer(self, "_entrada_esq", Vector3.ZERO, 2.3, 0.3)
	_mexer(_pose_esq, "giro", 0.0, 2.4, 0.2)
	# 2,2 s de mistura em câmera lenta ~ 5 s de verdade; depois um respiro
	await _real(5.6)
	# a direita passa a ser guiada a partir de onde está (sem pulo)
	var cam_inv := _ref.global_transform.affine_inverse()
	_pose_dir.alvo_pulso = cam_inv * _pose_dir.pulso_mundo - _pose_dir.balanco
	_pose_dir.alvo_palma = cam_inv.basis * _pose_dir.normal_mundo
	_pose_dir.giro = 0.0
	_pose_dir.peso = 1.0
	# pra frente, ainda mais devagar; a esquerda gira e a direita sai, cada
	# uma no seu ritmo
	fp.mirar(_olho, _olho + _frente * 6.0 + Vector3.DOWN * 0.4, 0.35, 0.35)
	# (curto: ficava um tempão olhando só pra esquerda)
	_mexer(_pose_esq, "giro", GIRO_DA_ESQUERDA, 3.6, 0.0, true)
	_mexer(_pose_dir, "alvo_pulso", PULSO_BOLSO, 2.6, 0.3, true)
	await _real(3.4)
	_voltar_ao_tempo_normal(1.4)


## A mão direita volta do bolso com o amuleto deitado na palma.
func _passo_2_amuleto() -> void:
	_criar_amuletos()
	_na_palma = true
	_pose_dir.alvo_palma = PALMA_SEGURA
	_mexer(_pose_dir, "alvo_pulso", PULSO_SEGURA, 1.0)
	await _real(0.3)
	# olha pro amuleto
	fp.mirar(_olho, _no_espaco_da_camera(PULSO_SEGURA + Vector3(0, 0.0, -0.05)), 2.0, 2.0)
	await _real(1.6)


## A raiva: a mão esquerda descendo com tudo na palma direita, com o amuleto
## no meio. A direita fica com a palma pra cima (o amuleto de frente pra
## câmera); a esquerda, palma pra baixo, sobe e desce em cima dela.
func _passo_3_quebrar() -> void:
	# a direita vira a palma pra cima; a esquerda vem por cima um pouco depois,
	# cada uma no seu ritmo
	_mexer(_pose_dir, "alvo_pulso", PULSO_BATE, 0.5)
	_mexer(_pose_dir, "alvo_palma", PALMA_BATE, 0.55)
	_pose_esq.alvo_palma = PALMA_DE_CIMA
	_pose_esq.direcao_antebraco = ANTEBRACO_DE_CIMA
	_mexer(_pose_esq, "giro", 0.0, 0.45, 0.06)
	_altura_do_golpe = ALTURA_ARMADO + 0.1
	_golpeando = true
	create_tween().tween_property(self, "_balanco_forca", 0.35, 0.4)
	_mexer(_pose_esq, "peso", 1.0, 0.5, 0.08)
	_mexer(self, "_altura_do_golpe", ALTURA_ARMADO, 0.55, 0.05)
	fp.tocar(&"defesa", 0.0, 0.3)
	# (2026-12-09) Nas pancadas a câmera NÃO gira, só treme: o ponto pra onde
	# ela olha é fixado aqui, uma vez. Antes cada pancada mirava num ponto
	# medido da câmera do quadro (`_no_espaco_da_camera`), que já tinha se
	# mexido — e a câmera ia correndo atrás, girando.
	_mira_do_golpe = _no_espaco_da_camera(PULSO_BATE + Vector3(-0.02, 0.0, -0.06))
	fp.mirar(_olho, _mira_do_golpe, 3.2, 3.2)
	await _real(0.65)
	# o fôlego pesa: a câmera respira mais forte enquanto ele bate
	for g in GOLPES:
		var raiva := float(g) / float(GOLPES - 1)
		# (2026-12-07: "muito duro") nenhuma pancada é igual: a altura, o tempo
		# de armar e a pausa no alto variam, e a mão quica depois do impacto
		var alto := ALTURA_ARMADO * lerpf(1.0, 1.35, raiva) * randf_range(0.9, 1.12)
		var armar := 0.24 * randf_range(0.85, 1.2)
		var arma := create_tween()
		arma.tween_property(self, "_altura_do_golpe", alto, armar) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		await _real(armar * 0.65)
		_som(SONS + "esforco_%d.ogg" % ESFORCO_DO_GOLPE[g % ESFORCO_DO_GOLPE.size()],
			-4.0 + raiva * 3.0, randf_range(0.95, 1.03))
		await _real(armar * 0.35 + randf_range(0.04, 0.14))
		# desce com tudo
		var desce := create_tween()
		desce.tween_property(self, "_altura_do_golpe", ALTURA_CONTATO, 0.065) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await _real(0.065)
		_pancada(g)
		_cabeca_no_golpe(raiva)
		# a de cima quica e assenta; a de baixo cede, vai de lado e volta
		var quica := create_tween()
		quica.tween_property(self, "_altura_do_golpe", ALTURA_CONTATO + 0.03 + 0.02 * raiva, 0.09) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		quica.tween_property(self, "_altura_do_golpe", ALTURA_CONTATO + 0.012, 0.14).set_trans(Tween.TRANS_SINE)
		var cede := create_tween()
		var lado := Vector3(randf_range(-0.012, 0.012), -0.03 - 0.015 * raiva, randf_range(-0.008, 0.008))
		cede.tween_property(_pose_dir, "alvo_pulso", PULSO_BATE + lado, 0.06)
		cede.tween_property(_pose_dir, "alvo_pulso", PULSO_BATE, 0.32).set_trans(Tween.TRANS_ELASTIC) \
			.set_ease(Tween.EASE_OUT)
		await _real((lerpf(0.5, 0.32, raiva) + randf_range(-0.05, 0.08)) if g < GOLPES - 1 else 0.8)
	create_tween().tween_property(fp, "respiro", 1.8, 1.2)
	# a esquerda sai de cima
	var sai := create_tween()
	sai.tween_property(self, "_altura_do_golpe", ALTURA_ARMADO, 0.35).set_trans(Tween.TRANS_SINE)
	await _real(0.35)
	_golpeando = false
	create_tween().tween_property(self, "_balanco_forca", 1.0, 1.0)


## A cabeça vai junto com a pancada: desce num tranco e volta devagar — só a
## posição; o olhar fica no mesmo ponto (sem girar nem rolar).
func _cabeca_no_golpe(raiva: float) -> void:
	fp.mirar(_olho + Vector3.DOWN * (0.015 + 0.01 * raiva), _mira_do_golpe, 14.0, 16.0)
	await _real(0.12)
	fp.mirar(_olho, _mira_do_golpe, 3.0, 3.0)


# ============================================================ a transformação

## A TRANSFORMAÇÃO (2026-12-07): logo depois das pancadas, a tela borra e a
## câmera sai do olho dele — o Maycow NORMAL, de frente, na chuva, se curvando
## de dor; as veias sobem pela pele e a magia estoura em volta dele,
## cada vez mais forte, até um clarão: no lugar dele está o PARASITA, a pele
## ainda em brasa assentando, o braço esquerdo pegando fogo. A tela borra de
## novo e volta pro olho dele — e a mão esquerda acende (`_passo_4_fogo`).
const MODELO_NORMAL := "res://assets/3d_model/player/Maycow Lopes/maycow_normal/maycow_normal_rigged.glb"
## O clipe de dor: o corpo se curva e os braços se fecham (o "Headache_Relief"
## mexia 19 graus no máximo e ele ficava parado de braço caído).
const CLIPE_DOR := &"Hit_Reaction_with_Bow"
const RITMO_DA_DOR := 0.75
const DissolverCorpo := preload("res://scripts/effects/dissolver_corpo.gd")
const SOM_BATIMENTO := "res://assets/sounds/igreja/batimento_lento.ogg"

func _passo_3b_transformar() -> void:
	fp.tremer(0.05, 0.5)
	fp.piscar(ROXO, 0.5, 0.02, 0.4)
	fp.borrar(1.0, 0.35)
	await _real(0.35)
	var chao := _piso_embaixo(player.global_position)
	var normal := _ator_da_transformacao(MODELO_NORMAL, chao)
	var parasita := _ator_da_transformacao(MODELO_PARASITA, chao)
	parasita.visible = false
	# a câmera: de frente, um pouco de lado, na altura do peito, chegando
	var cam := Camera3D.new()
	cam.name = "camera_transformacao"
	cam.near = 0.03
	cam.fov = 52.0
	cidade.add_child(cam)
	var lado := _frente.cross(Vector3.UP).normalized()
	var de := chao + _frente * 2.6 + lado * 0.9 + Vector3.UP * 1.35
	var ate := chao + _frente * 1.7 + lado * 0.45 + Vector3.UP * 1.45
	var mira := chao + Vector3.UP * 1.3
	cam.global_position = de
	cam.look_at(mira, Vector3.UP)
	cam.make_current()
	var base := Transform3D(cam.global_basis, de)
	# as mãos, o amuleto e a luz de primeira pessoa ficam escondidos
	fp.maos_visiveis(false)
	for a in [_amuleto, _amuleto_quebrado]:
		if is_instance_valid(a):
			a.visible = false
	var batida := _som(SOM_BATIMENTO, -6.0, 1.15)
	fp.borrar(0.0, 0.5)
	var corpo_n = DissolverCorpo.vestir(normal)
	if corpo_n:
		corpo_n.parametro("cor_borda", Color(0.75, 0.3, 1.0))
	var luz := OmniLight3D.new()
	luz.light_color = ROXO
	luz.omni_range = 4.0
	luz.light_energy = 0.0
	cidade.add_child(luz)
	luz.global_position = chao + Vector3.UP * 1.3 + _frente * 0.5
	# 1. a dor: as veias sobem, a magia estoura, a câmera chega tremendo
	var t := 0.0
	var proximo_estouro := 0.4
	const SUBIDA := 2.6
	while t < SUBIDA:
		var dt := get_process_delta_time() / maxf(Engine.time_scale, 0.01)
		t += dt
		var k := clampf(t / SUBIDA, 0.0, 1.0)
		if corpo_n:
			corpo_n.parametro("veias", k)
			corpo_n.parametro("dissolver", 0.22 * k * k)
		luz.light_energy = 0.4 + 3.2 * k * (0.75 + 0.25 * sin(t * 23.0))
		var tremor := 0.006 + 0.03 * k * k
		var giro := Basis.from_euler(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * tremor)
		cam.global_transform = Transform3D(base.basis * giro, de.lerp(ate, k * k * (3.0 - 2.0 * k)))
		cam.global_basis = Basis.looking_at(mira - cam.global_position, Vector3.UP) * giro
		if t >= proximo_estouro:
			proximo_estouro += lerpf(0.7, 0.28, k)
			_estouro_magico(chao + Vector3.UP * randf_range(1.0, 1.6) + lado * randf_range(-0.3, 0.3), 0.6 + k)
			if randf() < 0.5:
				_som(SONS + "esforco_%d.ogg" % ESFORCO_DO_GOLPE[randi() % ESFORCO_DO_GOLPE.size()], -3.0 + 4.0 * k, 0.85)
			GlobalUtils.vibrate_controller(null, 0.3 + 0.5 * k, 0.4 + 0.5 * k, 0.12)
		await get_tree().process_frame
	_som(SOM_DOR, -2.0, 0.78)
	# 2. o clarão: no lugar dele, o parasita
	fp.piscar(Color(0.92, 0.82, 1.0), 1.0, 0.02, 0.9)
	_estouro_magico(chao + Vector3.UP * 1.3, 2.6)
	GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.5)
	await _real(0.06)
	if corpo_n:
		corpo_n.restaurar()
	# o parasita segue do mesmo ponto do clipe: a dor continua, só o corpo mudou
	var ap_n := normal.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var ap_p := parasita.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap_n and ap_p and ap_p.is_playing():
		ap_p.seek(ap_n.current_animation_position, true)
	normal.queue_free()
	parasita.visible = true
	var corpo_p = DissolverCorpo.vestir(parasita)
	if corpo_p:
		corpo_p.parametro("cor_borda", Color(1.0, 0.42, 0.08))
		corpo_p.parametro("veias", 1.0)
		corpo_p.parametro("dissolver", 0.45)
	var fogo := _fogo_no_braco(parasita)
	luz.light_color = Color(1.0, 0.45, 0.15)
	t = 0.0
	const ASSENTA := 1.8
	while t < ASSENTA:
		var dt := get_process_delta_time() / maxf(Engine.time_scale, 0.01)
		t += dt
		var k := clampf(t / ASSENTA, 0.0, 1.0)
		if corpo_p:
			corpo_p.parametro("dissolver", 0.45 * (1.0 - k))
			corpo_p.parametro("veias", 1.0 - 0.7 * k)
		luz.light_energy = lerpf(3.6, 0.8, k)
		var tremor := 0.03 * (1.0 - k) + 0.004
		var giro := Basis.from_euler(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * tremor)
		cam.global_basis = Basis.looking_at(mira - cam.global_position, Vector3.UP) * giro
		await get_tree().process_frame
	# 3. de volta pro olho dele
	fp.borrar(1.0, 0.4)
	await _real(0.4)
	if corpo_p:
		corpo_p.restaurar()
	if is_instance_valid(fogo):
		fogo.queue_free()
	parasita.queue_free()
	luz.queue_free()
	cam.queue_free()
	if is_instance_valid(batida):
		batida.queue_free()
	fp.assumir_camera()
	fp.maos_visiveis(true)
	var atual: Node3D = _amuleto_quebrado if is_instance_valid(_amuleto_quebrado) else _amuleto
	if is_instance_valid(atual):
		atual.visible = true
	fp.borrar(0.0, 0.6)
	await _real(0.3)


## Um dublê do Maycow em pé onde ele está, olhando pra frente, com o clipe de
## dor (o do parasita; o normal tem o mesmo esqueleto e ganha uma cópia).
func _ator_da_transformacao(caminho: String, chao: Vector3) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "transformacao_" + caminho.get_file().get_basename()
	cidade.add_child(raiz)
	raiz.global_position = chao
	raiz.look_at(chao + _frente, Vector3.UP)
	var modelo := (load(caminho) as PackedScene).instantiate() as Node3D
	modelo.rotation.y = PI
	raiz.add_child(modelo)
	var ap := modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null:
		return raiz
	if not ap.has_animation(CLIPE_DOR):
		var fonte := (load(MODELO_PARASITA) as PackedScene).instantiate()
		var origem := fonte.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if origem and origem.has_animation(CLIPE_DOR):
			var lib := AnimationLibrary.new()
			var a := (origem.get_animation(CLIPE_DOR) as Animation).duplicate() as Animation
			# só giro: a posição do quadril do outro corpo deslocaria este
			for i in range(a.get_track_count() - 1, -1, -1):
				if a.track_get_type(i) == Animation.TYPE_POSITION_3D:
					a.remove_track(i)
			lib.add_animation(CLIPE_DOR, a)
			ap.add_animation_library(&"dor", lib)
		fonte.free()
	var nome: StringName = CLIPE_DOR if ap.has_animation(CLIPE_DOR) else StringName("dor/" + String(CLIPE_DOR))
	if ap.has_animation(nome):
		ap.get_animation(nome).loop_mode = Animation.LOOP_NONE
		ap.play(nome, 0.0, RITMO_DA_DOR)
	return raiz


func _fogo_no_braco(raiz: Node3D) -> Node:
	var sk := raiz.find_child("Skeleton3D", true, false) as Skeleton3D
	var malha := raiz.find_child("char1", true, false) as Node3D
	if sk == null or malha == null:
		return null
	var fogo = FOGO_PARASITA.instantiate()
	fogo.name = "fogo_braco_esquerdo"
	fogo.mask_skeleton = sk
	fogo.mask_bone_from = "LeftArm"
	fogo.mask_bone_to = "LeftHand"
	fogo.flame_opacity = 0.3
	fogo.fade_in = 0.4
	malha.add_child(fogo)
	fogo.ignite(malha)
	return fogo


## A mão esquerda pega fogo; a direita fica com o amuleto, embaixo. A
## esquerda volta pro clipe (é por ele que o `hand_fire` acha a mão).
func _passo_4_fogo() -> void:
	_pose_dir.alvo_palma = PALMA_SEGURA
	_mexer(_pose_dir, "alvo_pulso", PULSO_SEGURA + Vector3(0.1, -0.09, 0.0), 0.6)
	_mexer(_pose_esq, "peso", 0.0, 0.7, 0.08)
	await _real(0.3)
	_pose_esq.direcao_antebraco = Vector3.ZERO
	fp.mirar(_olho, _no_espaco_da_camera(Vector3(-0.1, -0.03, -0.3)), 1.7, 1.7)
	await _real(0.45)
	await _acender_mao()


## A esquerda, em chamas, vai pra trás da câmera e, junto, ele guarda a mão
## com o amuleto olhando pra frente; a tela escurece devagar. (Não volta a
## olhar pro amuleto lá embaixo: ficava olhando pro chão e girando antes do
## fim.)
func _passo_5_olhar() -> void:
	fp.tocar(&"guardar", 0.45, 1.2)
	fp.mirar(_olho, _olho + _frente * 6.0, 0.7, 0.7)
	_mexer(_pose_dir, "alvo_pulso", PULSO_BOLSO, 2.0, 0.2)
	await _real(1.5)


## Em vez de escurecer de primeira pessoa: a tela borra, e no meio do borrão a
## câmera vira a de terceira pessoa, colada na nuca do Maycow PARASITA. Ela
## recua até mostrar as costas dele e continua se afastando devagar; quando a
## animação dele (uma vez só) está acabando, a tela escurece rápido.
func _passo_6_terceira_pessoa() -> void:
	fp.borrar(1.0, 0.8)
	await _real(0.7)
	var duracao := _montar_duble()
	_cam3 = Camera3D.new()
	_cam3.name = "camera_terceira_pessoa"
	_cam3.near = 0.03
	_cam3.fov = 58.0
	cidade.add_child(_cam3)
	_recuo = 0.0
	_mover_cam3()
	_cam3.make_current()
	# as mãos, o amuleto e o fogo de primeira pessoa saem de cena
	fp.apagar_3d()
	_na_palma = false
	for a in [_amuleto, _amuleto_quebrado]:
		if is_instance_valid(a):
			a.visible = false
	for p in _fogo_nos:
		if is_instance_valid(p):
			p.queue_free()
	_fogo_nos.clear()
	if is_instance_valid(_fogo_luz):
		_fogo_luz.queue_free()
	_fogo_luz = null
	fp.borrar(0.0, 1.6)
	# da nuca pras costas, e depois se afastando bem devagar
	var sai := create_tween().set_parallel(true)
	sai.tween_property(self, "_recuo", 1.0, 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	sai.tween_property(_cam3, "fov", 66.0, 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	sai.chain().tween_property(self, "_recuo", 2.0, 11.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sai.tween_property(_cam3, "fov", 70.0, 11.0)
	# a animação dele roda UMA vez; o fade é rápido e fecha junto com o fim dela
	const FADE_RAPIDO := 0.8
	await _real(maxf(duracao - FADE_RAPIDO - 0.05, 0.5))
	var escurece := create_tween()
	escurece.tween_property(_preto, "color:a", 1.0, FADE_RAPIDO).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await escurece.finished
	await _real(0.4)


## O dublê do parasita onde o Maycow está (o corpo do player está escondido e
## é o NORMAL), olhando pra frente, com o `Idle_11` inteiro (leva as mãos ao
## chapéu e baixa), UMA vez, sem laço; o braço esquerdo em chamas como no jogo
## (`parasite_fire`, igual ao `player.gd`). Devolve quanto a animação dura.
func _montar_duble() -> float:
	_dubl = Node3D.new()
	_dubl.name = "maycow_parasita_final"
	cidade.add_child(_dubl)
	var chao := _piso_embaixo(player.global_position)
	_dubl.global_position = chao
	_dubl.look_at(chao + _frente, Vector3.UP)
	var modelo := (load(MODELO_PARASITA) as PackedScene).instantiate() as Node3D
	# o .glb olha pro +Z: meia volta, igual ao do player
	modelo.rotation.y = PI
	_dubl.add_child(modelo)
	var ap := modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var duracao := 4.8
	if ap and ap.has_animation(&"Idle_11"):
		ap.get_animation(&"Idle_11").loop_mode = Animation.LOOP_NONE
		ap.play(&"Idle_11")
		duracao = ap.current_animation_length
	var sk := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	var malha := modelo.find_child("char1", true, false) as Node3D
	if sk and malha:
		var fogo = FOGO_PARASITA.instantiate()
		fogo.name = "fogo_braco_esquerdo"
		fogo.mask_skeleton = sk
		fogo.mask_bone_from = "LeftArm"
		fogo.mask_bone_to = "LeftHand"
		fogo.flame_opacity = 0.3
		fogo.fade_in = 0.2
		malha.add_child(fogo)
		fogo.ignite(malha)
	return duracao


## A câmera de terceira pessoa no `_recuo` de agora, sem atravessar parede: se
## tiver muro entre a cabeça dele e o ponto, ela para antes.
func _mover_cam3() -> void:
	if _cam3 == null or _dubl == null:
		return
	var r := _recuo
	var cam_l := CAM_NUCA.lerp(CAM_COSTAS, clampf(r, 0.0, 1.0)) if r <= 1.0 \
		else CAM_COSTAS.lerp(CAM_LONGE, r - 1.0)
	var olha_l := OLHA_NUCA.lerp(OLHA_COSTAS, clampf(r, 0.0, 1.0)) if r <= 1.0 \
		else OLHA_COSTAS.lerp(OLHA_LONGE, r - 1.0)
	var xf := _dubl.global_transform
	var cabeca := xf * Vector3(0.0, 1.6, 0.0)
	var quer := xf * cam_l
	var q := PhysicsRayQueryParameters3D.create(cabeca, quer)
	q.exclude = [player.get_rid()]
	var bateu := cidade.get_world_3d().direct_space_state.intersect_ray(q)
	if bateu:
		quer = bateu.position + (cabeca - quer).normalized() * 0.25
	_cam3.global_position = quer
	_cam3.look_at(xf * olha_l, Vector3.UP)


func _terminar() -> void:
	Engine.time_scale = 1.0
	_na_palma = false
	Eventos.concluir(Eventos.CAP5_AMALDICOADO, false)
	mostrar_cartela = true
	# volta pra porta da igreja, já como o parasita
	GlobalEvents.voltando_da_igreja = true
	GlobalEvents.in_cutscene = false
	SaveManager.save_game(CENA_CIDADE)
	terminou.emit()
	LoadingScreen.load_scene(CENA_CIDADE)


# ============================================================ o amuleto

func _criar_amuletos() -> void:
	_amuleto = _montar_amuleto(AuraDoAmuleto.MODELO_AMULETO, "amuleto_inteiro")
	_aura = AuraDoAmuleto.vestir(_amuleto, true)
	_amuleto_quebrado = _montar_amuleto(AuraDoAmuleto.MODELO_AMULETO_QUEBRADO, "amuleto_meio_quebrado")
	_amuleto_quebrado.visible = false
	_colar_amuleto()


func _montar_amuleto(caminho: String, nome: String) -> Node3D:
	var no := Node3D.new()
	no.name = nome
	cidade.add_child(no)
	var peca := (load(caminho) as PackedScene).instantiate() as Node3D
	no.add_child(peca)
	# o quebrado é o MESMO modelo menos um pedaço: usa a medida do inteiro,
	# senão ele encolhe e anda de lugar na troca
	if caminho == AuraDoAmuleto.MODELO_AMULETO:
		var caixa := AuraDoAmuleto._caixa(peca, Transform3D.IDENTITY)
		var maior := maxf(maxf(caixa.size.x, caixa.size.y), caixa.size.z) if caixa.has_volume() else 0.0
		_fator_inteiro = TAMANHO_AMULETO / maior if maior > 0.0 else 0.04
		_centro_inteiro = caixa.get_center()
	peca.scale = Vector3.ONE * _fator_inteiro
	peca.position = -_centro_inteiro * _fator_inteiro
	return no


var _centro_inteiro := Vector3.ZERO
var _fator_inteiro := 0.04


## O amuleto deitado na palma direita, a frente dele (+Z do glTF) pra fora da
## palma e o topo pros dedos.
func _colar_amuleto() -> void:
	if _pose_dir == null:
		return
	if _golpeando:
		# a palma de cima fica sobre a de baixo, na altura do golpe
		var pc: Vector3 = _ref.global_transform.affine_inverse() * _pose_dir.palma_mundo
		_pose_esq.alvo_pulso = pc + Vector3(-0.035, _altura_do_golpe, 0.05)
	if not _na_palma:
		return
	var n: Vector3 = _pose_dir.normal_mundo
	var base := Basis.looking_at(-n, _pose_dir.dedos_mundo)
	# o osso passa por dentro da mão: o amuleto sobe até a pele da palma e vai
	# pro meio dela (estava afundado e puxado pro mindinho)
	var pos: Vector3 = _pose_dir.palma_mundo + n * ACIMA_DA_PALMA \
		+ _pose_dir.lateral_mundo * 0.009 + _pose_dir.dedos_mundo * 0.008
	for a in [_amuleto, _amuleto_quebrado]:
		if is_instance_valid(a):
			a.global_transform = Transform3D(base, pos)


## Uma pancada: esforço já saiu; aqui o impacto — tremor, magia, faíscas
## roxas, a aura encolhendo e, na pancada certa, a rachadura.
func _pancada(g: int) -> void:
	var forca := 1.0 + float(g) * 0.12
	# cada pancada treme um pouco mais que a outra
	fp.tremer(TREMOR_DO_GOLPE + TREMOR_A_MAIS * float(g), 0.28 + 0.06 * float(g))
	GlobalUtils.vibrate_controller(null, 0.4 + 0.12 * float(g), 0.6 + 0.1 * float(g), 0.16)
	_som(SONS + "pancada_%d.ogg" % PANCADA_DO_GOLPE[g % PANCADA_DO_GOLPE.size()], -5.0, randf_range(0.92, 1.06))
	var onde: Vector3 = _amuleto_quebrado.global_position if _amuleto_quebrado.visible \
		else _amuleto.global_position
	_estouro_magico(onde, forca)
	fp.piscar(ROXO, 0.08 + 0.02 * g, 0.015, 0.25)
	if g + 1 == GOLPE_QUE_RACHA:
		_rachar(onde)
	if is_instance_valid(_aura):
		var alvo := maxf(1.0 - 0.12 * float(g + 1), 0.32)
		create_tween().tween_property(_aura, "scale", Vector3.ONE * alvo, 0.22)
		create_tween().tween_property(_aura, "_forca",
			maxf(float(_aura.get("_forca")) * 0.8, AuraDoAmuleto.FORCA_QUEBRADO), 0.25)


func _rachar(onde: Vector3) -> void:
	_som(SONS + "amuleto_racha.ogg", -3.0, 1.0)
	fp.tremer(0.05, 0.5)
	fp.piscar(Color(0.85, 0.7, 1.0), 0.3, 0.01, 0.6)
	_estouro_magico(onde, 2.2)
	var forca_da_aura := float(_aura.get("_forca")) if is_instance_valid(_aura) else 0.6
	var escala := _aura.scale if is_instance_valid(_aura) else Vector3.ONE * 0.6
	_amuleto.visible = false
	_amuleto_quebrado.visible = true
	_aura = AuraDoAmuleto.vestir(_amuleto_quebrado, true)
	if is_instance_valid(_aura):
		_aura.set("_forca", forca_da_aura)
		_aura.scale = escala


## O estouro da aura na pancada (`estouro_magia_amuleto.gd`: runas, bolha,
## cristais, raios, faíscas e luz — tudo em 3D em volta das mãos).
func _estouro_magico(onde: Vector3, forca: float) -> void:
	EstouroMagia.criar(cidade, onde, forca, _cam)


# ============================================================ o fogo

## A mão esquerda pegando fogo, de verdade: faíscas soltando do pulso, o
## "fuf" da chama tomando ar, e daí o fogo da mão (o `hand_fire` do trailer:
## pele carbonizando, línguas de fogo, brasa, fumaça e luz) crescendo e
## ficando cada vez mais forte.
func _acender_mao() -> void:
	var som := _som(SONS + "fogo_acende.ogg", -8.0, 1.0)
	# 1. faíscas
	var faiscas := _emissor(Color(1.0, 0.8, 0.35), Color(1.0, 0.3, 0.05, 0.0), 0.004, 0.009, 46, 0.6,
		0.25, 0.8, Vector3(0, 0.6, 0))
	faiscas.spread = 70.0
	faiscas.emitting = true
	_fogo_nos.append(faiscas)
	_fogo_luz = OmniLight3D.new()
	_fogo_luz.light_color = Color(1.0, 0.5, 0.15)
	_fogo_luz.omni_range = 1.2
	_fogo_luz.light_energy = 0.0
	cidade.add_child(_fogo_luz)
	create_tween().tween_property(self, "_fogo_forca", 0.3, 0.9)
	# o rugido da chama sai adiantado, pra o pico cair junto com o fuf
	await _real(0.95 - PICO_DA_ERUPCAO)
	_som(SOM_ERUPCAO, -1.0, 1.0)
	await _real(PICO_DA_ERUPCAO)
	# 2. o fuf: a chama toma a mão de uma vez, e ele grita de dor (só o começo
	# do grito, cortado: é um "ahh!" de quem queimou, não o berro da arena)
	var dor := _som(SOM_DOR, -4.0, 0.88)
	if dor:
		var corta := create_tween()
		corta.tween_interval(1.2)
		corta.tween_property(dor, "volume_db", -40.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		corta.tween_callback(dor.queue_free)
	fp.piscar(Color(1.0, 0.55, 0.15), 0.4, 0.02, 0.5)
	fp.tremer(0.014, 0.45)
	var fogo = FOGO.instantiate()
	fogo.name = "fogo_mao"
	fogo.fade_in = 3.2
	fogo.flame_scale = 1.45
	fogo.light_energy = 2.0
	_sk_esq.add_child(fogo)
	fogo.ignite(_sk_esq)
	var fumaca := _emissor(Color(0.22, 0.18, 0.15, 0.3), Color(0.1, 0.1, 0.1, 0.0), 0.05, 0.12, 16, 1.8,
		0.05, 0.16, Vector3(0, 0.2, 0), false)
	fumaca.emitting = true
	_fogo_nos.append(fumaca)
	# 3. cresce: a chama e a luz do fogo sobem até ficar forte
	create_tween().tween_property(self, "_fogo_forca", 1.0, 3.5).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_IN)
	create_tween().tween_property(fogo, "light_energy", 5.0, 4.5).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_IN)
	var laco := _som(SOM_FOGO_LACO, -20.0, 1.0)
	if laco:
		create_tween().tween_property(laco, "volume_db", -9.0, 2.5)
	await _real(4.0)
	if is_instance_valid(som):
		som.volume_db = -14.0


## Um emissor de fogo (partículas no MUNDO: a chama sobe e fica pra trás).
func _emissor(cor_a: Color, cor_b: Color, tam_min: float, tam_max: float, quantos: int,
		vida: float, vel_min: float, vel_max: float, gravidade: Vector3, somar: bool = true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = quantos
	p.lifetime = vida
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.02
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = gravidade
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.4))
	curva.add_point(Vector2(0.3, 1.0))
	curva.add_point(Vector2(1.0, 0.2))
	p.scale_amount_curve = curva
	var cores := Gradient.new()
	cores.set_color(0, cor_a)
	cores.set_color(1, cor_b)
	p.color_ramp = cores
	var q := QuadMesh.new()
	q.size = Vector2(tam_max, tam_max)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if somar else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _disco_macio()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	p.set_meta("tam_min", tam_min)
	p.set_meta("tam_max", tam_max)
	p.set_meta("vel_max", vel_max)
	p.emitting = false
	cidade.add_child(p)
	return p


var _textura_disco: Texture2D

func _disco_macio() -> Texture2D:
	if _textura_disco:
		return _textura_disco
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_textura_disco = t
	return t


## O fogo vai com a mão: os emissores ficam entre o pulso e os dedos (e, com
## força, sobem pelo antebraço), maiores e mais rápidos conforme `_fogo_forca`.
func _seguir_o_fogo() -> void:
	if _fogo_nos.is_empty() or _pose_esq == null:
		return
	var w: Vector3 = _pose_esq.pulso_mundo
	var e: Vector3 = _pose_esq.cotovelo_mundo
	var dedos: Vector3 = _pose_esq.pontas_mundo
	var f := _fogo_forca
	# o foco desce da mão pro antebraço conforme o fogo cresce
	var centro := dedos.lerp(w, 0.5).lerp(w.lerp(e, 0.35), f * 0.6)
	var raio := lerpf(0.02, 0.07, f)
	for p in _fogo_nos:
		if not is_instance_valid(p):
			continue
		var cp := p as CPUParticles3D
		cp.global_position = centro
		cp.emission_sphere_radius = raio
		var tmax := float(cp.get_meta("tam_max"))
		var tmin := float(cp.get_meta("tam_min"))
		(cp.mesh as QuadMesh).size = Vector2.ONE * lerpf(tmin, tmax * 1.4, f)
		cp.initial_velocity_max = float(cp.get_meta("vel_max")) * lerpf(0.6, 1.5, f)
	if _fogo_luz:
		_fogo_luz.global_position = centro + Vector3.UP * 0.05
		var tremula := 0.8 + 0.12 * sin(Time.get_ticks_msec() * 0.023) + 0.08 * sin(Time.get_ticks_msec() * 0.041)
		_fogo_luz.light_energy = 3.2 * f * tremula


# ============================================================ apoio

## A respiração nas mãos: cada uma balança um pouco, atrasada em relação à
## câmera e uma da outra (somado à pose por `pose_da_mao_fp.balanco`).
func _process(delta: float) -> void:
	if _pose_dir == null:
		return
	_mover_cam3()
	_inercia(delta)
	_relogio += delta
	var t := _relogio
	var folego := sin(t * TAU / 4.1 - 0.8)
	var f := _balanco_forca
	_pose_dir.balanco = Vector3(
		sin(t * 0.61 + 0.3) * 0.003,
		folego * 0.004 + sin(t * 0.83 + 1.7) * 0.0015,
		sin(t * 0.47 + 2.2) * 0.003) * f + _entrada_dir
	_pose_esq.balanco = Vector3(
		sin(t * 0.57 + 1.9) * 0.003,
		sin(t * TAU / 4.1 - 1.3) * 0.004 + sin(t * 0.77 + 0.4) * 0.0015,
		sin(t * 0.51 + 0.9) * 0.003) * f + _entrada_esq


## As mãos ficam um pouco pra trás da câmera e se recompõem depois: uma
## "câmera atrasada" corre atrás da de verdade numa mola, e a diferença entre
## as duas vai pro nó das mãos e pra referência das poses (`_ref`). O fogo da
## esquerda mede pelo esqueleto, então vai junto.
func _inercia(delta: float) -> void:
	if delta <= 0.0 or _ref == null:
		return
	var q_cam := _cam.global_basis.get_rotation_quaternion()
	var erro := _vetor_de_giro(q_cam * _q_atrasado.inverse())
	_giro_vel += (erro * MOLA_GIRO * MOLA_GIRO - _giro_vel * 2.0 * AMORTECIDO * MOLA_GIRO) * delta
	var passo := _giro_vel * delta
	if passo.length() > 0.0000001:
		_q_atrasado = (Quaternion(passo.normalized(), passo.length()) * _q_atrasado).normalized()
	var angulo := _vetor_de_giro(q_cam * _q_atrasado.inverse()).length()
	if angulo > ATRASO_MAX_GIRO:
		_q_atrasado = q_cam.slerp(_q_atrasado, ATRASO_MAX_GIRO / angulo)
	var p_cam := _cam.global_position
	_pos_vel += ((p_cam - _pos_atrasada) * MOLA_POSICAO * MOLA_POSICAO
		- _pos_vel * 2.0 * AMORTECIDO * MOLA_POSICAO) * delta
	_pos_atrasada += _pos_vel * delta
	if _pos_atrasada.distance_to(p_cam) > ATRASO_MAX_POSICAO:
		_pos_atrasada = p_cam + (_pos_atrasada - p_cam).normalized() * ATRASO_MAX_POSICAO
	var r := Basis(q_cam.inverse() * _q_atrasado)
	var t := q_cam.inverse() * (_pos_atrasada - p_cam)
	var atraso := Transform3D(r, PIVO_DO_CORPO - r * PIVO_DO_CORPO + t)
	_ref.transform = atraso
	fp.maos.transform = atraso * _maos_base


## O giro de um quaternion como vetor (eixo * ângulo), pelo caminho curto.
static func _vetor_de_giro(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var v := Vector3(q.x, q.y, q.z)
	var s := v.length()
	if s < 0.000001:
		return v * 2.0
	return v / s * 2.0 * atan2(s, q.w)


## Um movimento de mão que não é de máquina: vai de onde está até `alvo` em
## `duracao` s, mas a velocidade muda no caminho (dois solavancos sorteados a
## cada chamada, então nenhuma mão nem nenhuma vez sai igual). `real` ignora a
## câmera lenta.
func _mexer(obj: Object, prop: String, alvo, duracao: float, atraso: float = 0.0,
		real: bool = false) -> Tween:
	var a1 := randf_range(-0.45, 0.45)
	var a2 := randf_range(-0.3, 0.3)
	var estado := {}
	var tw := create_tween()
	if real:
		tw.set_ignore_time_scale()
	if atraso > 0.0:
		tw.tween_interval(atraso)
	tw.tween_method(func(u: float) -> void:
		if not estado.has("de"):
			estado["de"] = obj.get(prop)
		# tempo torto, mas sempre andando pra frente (|a1| + |a2| < 1)
		var w := u + a1 * sin(TAU * u) / TAU + a2 * sin(2.0 * TAU * u) / (2.0 * TAU)
		var k := 0.5 - 0.5 * cos(PI * clampf(w, 0.0, 1.0))
		obj.set(prop, estado["de"] + (alvo - estado["de"]) * k), 0.0, 1.0, duracao)
	return tw


func _espelho(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)


## Um ponto do espaço da câmera, no mundo (pela câmera ALVO de agora).
func _no_espaco_da_camera(v: Vector3) -> Vector3:
	return _cam.global_transform * v


## Gotas caindo em volta das mãos, presas na câmera.
func _chuva_nas_maos() -> void:
	if _cam == null:
		return
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 0.5
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.45, 0.02, 0.3)
	p.direction = Vector3.DOWN
	p.spread = 4.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 3.2
	p.initial_velocity_max = 4.2
	var q := QuadMesh.new()
	q.size = Vector2(0.0025, 0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.82, 0.95, 0.45)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = mat
	p.mesh = q
	_cam.add_child(p)
	p.position = Vector3(0.0, 0.35, -0.55)
	p.emitting = true


## O chão logo abaixo de `de` (sem o corpo do player no caminho).
func _piso_embaixo(de: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(de + Vector3.UP * 0.3, de + Vector3.DOWN * 4.0)
	q.exclude = [player.get_rid()]
	var r := cidade.get_world_3d().direct_space_state.intersect_ray(q)
	return r.position if r else de + Vector3.DOWN * 0.98


func _voltar_ao_tempo_normal(segundos: float) -> void:
	var tw := create_tween().set_ignore_time_scale()
	tw.tween_method(func(v: float) -> void: Engine.time_scale = v, Engine.time_scale, 1.0, segundos)


func _real(s: float) -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(s, true, false, true).timeout


func _som(caminho: String, volume: float, tom: float) -> AudioStreamPlayer:
	if not ResourceLoader.exists(caminho):
		return null
	var a := AudioStreamPlayer.new()
	a.stream = load(caminho)
	a.volume_db = volume
	a.pitch_scale = tom
	add_child(a)
	a.play()
	return a


func _exit_tree() -> void:
	Engine.time_scale = 1.0
