extends "res://scripts/cutscenes/cutscene_cap1.gd"

## A CONVERSA NA OFICINA (Capítulo 5), depois do resgate na arena 3.
##
## A red valve da oficina se abre num clarão vermelho e cospe os dois: o Jimmy
## sai primeiro, olhando a oficina dele como quem não acredita; o Maycow (o
## normal, de volta deste lado) vem atrás. Eles param no meio do galpão e o
## Maycow conta TUDO — sem texto nenhum na tela, só os gestos: ele fala com a
## mão aberta, o Jimmy ouve, pergunta, leva a mão à cabeça.
##
## (2026-12-09) Mudou: logo que os dois saem, o fogo do inferno vem atrás
## pela porta aberta e eles a batem com força (`_fogo_e_porta_batida`); e os
## flashes saíram da conversa — no lugar deles, os dois conversam nas caixas
## de diálogo, o Maycow contando bem breve o que aconteceu
## (`_conversa_nos_baloes`). O palco dos flashes ficou aqui sem uso.
##
## (Antes:) Enquanto ele conta, vinham os FLASHES do que aconteceu, não nos lugares de
## verdade e sim num "universo paralelo": só os protagonistas de cada momento,
## soltos num fundo de nebulosa que gira (`universo_paralelo.gdshader`), um
## redemoinho roxo atrás (`portal_vortice.gdshader`), partículas rodando em
## volta e luzes coloridas voando. Cada flash entra e sai num clarão, e entre
## um e outro a câmera volta pra oficina, noutro ângulo:
##
##   a escola — a Dona Nice levando o Jonny pela mão
##   o Grizzolito rugindo
##   o ritual — a Dona Nice ajoelhada sobre o Jonny
##   a Dona Nice monstro
##   a Drizzi conversando com o Maycow
##   o Maycow queimando com o amuleto (a arena 2)
##   o Jimmy na jaula
##
## No fim a câmera se afasta dos dois e a tela apaga BEM devagar; quem leva à
## cidade é a oficina (`capitulo_5_oficina.gd`).
##
## O Maycow é o próprio jogador, com o corpo na mão da cena
## (`corpo_do_maycow.gd`: os clipes do .glb dele). O palco dos flashes fica bem
## acima do galpão, longe de tudo.

const CorpoDoMaycow := preload("res://scripts/cutscenes/corpo_do_maycow.gd")
const AmuletoDestruido := preload("res://scripts/cutscenes/cutscene_amuleto_destruido.gd")
const AtorJimmy := preload("res://scripts/npcs/jimmy/ator_jimmy.gd")
const AtorDrizzi := preload("res://scripts/npcs/drizzi/ator_drizzi.gd")
const JaulaDoJimmy := preload("res://scripts/stages/battlefield/jaula_do_jimmy.gd")
const FOGO := preload("res://scenes/effects/parasite_fire.tscn")
const UNIVERSO := preload("res://shaders/cutscenes/universo_paralelo.gdshader")
const VORTICE := preload("res://shaders/environment/portal_vortice.gdshader")
const SOM_FLASH := "res://assets/sounds/capitulo_4/flash_memoria.ogg"
const SOM_PORTAL := "res://assets/sounds/episodios/portal_red_valve.mp3"

const CENA_DONA := "res://scenes/npcs/igreja/dona_nice.tscn"
const CENA_JONNY := "res://scenes/npcs/igreja/jonny.tscn"
const CENA_MONSTRO := "res://scenes/npcs/igreja/dona_nice_monster.tscn"
const CENA_MAYCOW := "res://scenes/npcs/igreja/maycow_cena.tscn"
const CLIPES_NICE_ESCOLA := "res://assets/3d_model/npc/escola/dona_nice_escola_clipes.glb"
const CLIPES_JONNY_ESCOLA := "res://assets/3d_model/npc/escola/jonny_escola_clipes.glb"
const MODELO_MAYCOW_NORMAL := "res://assets/3d_model/player/Maycow Lopes/maycow_normal/maycow_normal_rigged.glb"
const MODELO_GRIZZOLITO := "res://assets/3d_model/enemies/anti_lopes_members/grizzolito/grizzolito.glb"
const MODELO_PARASITA := "res://assets/3d_model/player/Maycow Lopes/maycow_lopes.glb"
const CLIPES_PARASITA_CAP4 := "res://assets/3d_model/npc/capitulo_4/maycow_parasita_clipes.glb"
## (2026-12-09) Quem sai da red valve é o Maycow Amaldiçoado: um dublê com o
## andar da arena 3 (`npc/capitulo_5/maycow_parasita_clipes.glb`) e o braço em
## chamas. Ele destrói o amuleto e volta a ser o normal antes de contar tudo.
const CLIPES_PARASITA_CAP5 := "res://assets/3d_model/npc/capitulo_5/maycow_parasita_clipes.glb"
const PASSO_AMALDICOADO := 1.3

## Onde os dois conversam: o miolo livre do galpão, entre a red valve e a
## porta da rua (o chão sai de um raio).
const MAYCOW_AQUI := Vector3(-2.6, 0.0, -3.4)
const JIMMY_AQUI := Vector3(-1.9, 0.0, -2.0)
## O palco dos flashes: bem acima do galpão.
const PALCO := Vector3(0.0, 260.0, 0.0)
## (2026-12-07) a Drizzi monstro saiu da lembrança.
const FLASHES := ["escola", "grizzolito", "ritual", "monstro", "drizzi", "fogo", "jaula"]
## (2026-12-04: "pode ser muito mais rápido"; 2026-12-07: "mais rápido ainda")
## os flashes passam rápidos, quase em sequência, e entre eles só um respiro
## na oficina.
const DUR_FLASH := 0.85
const DUR_CONVERSA := 0.55
const RAIO_FUNDO := 34.0
const LAYER_CHAO := 2
const PISO := -5.32

var porta: Node3D
var jimmy: Node3D

var _corpo: RefCounted
var _palco: Node3D
var _vortice: MeshInstance3D
var _girando: Array[Node3D] = []
var _luzes: Array[OmniLight3D] = []
var _chave: SpotLight3D
var _set: Node3D
var _proximo: Node3D
var _proximo_cam: Dictionary = {}
var _no_palco := false
var _tempo := 0.0
var _chao_y := PISO
var _amaldicoado: Node3D


func rodar(dono: Node3D, jogador: CharacterBody3D) -> void:
	# a lâmpada da oficina, poeira no ar; os flashes ganham a lente da memória
	travar(dono, jogador, 52.0, "interior")
	await escurecer(1.0, 0.01)
	if filtro:
		filtro.mao = 1.0
		filtro.atmosfera(cam, "poeira", 80)
	_chao_y = _chao(MAYCOW_AQUI)
	if is_instance_valid(player) and player.has_method("apagar_lanterna_agora"):
		player.apagar_lanterna_agora()
	jimmy = AtorJimmy.new()
	jimmy.name = "jimmy_conversa"
	cena.add_child(jimmy)
	jimmy.visible = false
	await _chegada()
	if not vale():
		return
	await _amuleto_destruido()
	if not vale():
		return

	# --- a conversa (2026-12-09: no lugar dos flashes, os dois conversando nas
	# caixas de diálogo — o Maycow conta, bem breve, o que aconteceu)
	_corpo = CorpoDoMaycow.assumir(player)
	_virar_um_pro_outro()
	jimmy.tocar(&"parado", 0.4)
	await _conversa_nos_baloes()
	if not vale():
		return
	await _fecho_da_conversa()
	if not vale():
		return
	await _final()


# ==============================================================================
# A CHEGADA PELA RED VALVE
# ==============================================================================

func _chegada() -> void:
	var frente := porta.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var lado := frente.cross(Vector3.UP).normalized()
	var boca := porta.global_position + frente * 0.8
	var j_ate := Vector3(JIMMY_AQUI.x, _chao(JIMMY_AQUI), JIMMY_AQUI.z)
	var m_ate := Vector3(MAYCOW_AQUI.x, _chao_y, MAYCOW_AQUI.z)
	# o Maycow espera na boca, sem aparecer, até a vez dele
	esconder_modelo(true)
	_por_player(boca, m_ate)
	jimmy.global_position = boca
	jimmy.olhar_para(j_ate)
	var cam_de := porta.global_position + frente * 4.6 - lado * 1.8 + Vector3.UP * 1.5
	var cam_ate := (boca + j_ate) * 0.5 + frente * 0.6 - lado * 3.6 + Vector3.UP * 1.6
	plantar(cam_de, porta.global_position + Vector3.UP * 1.2)
	porta.abrir_sem_sugar()
	escurecer(0.0, 1.4)
	await esperar(1.2)
	clarao(0.55, 0.7)
	if filtro:
		# a red valve cospe os dois: o vermelho estoura na lente
		impacto(0.7, Color(1.0, 0.35, 0.25), true)
		filtro.pulso("halation", 1.0, 1.4)
	_som(SOM_PORTAL, -2.0)
	jimmy.visible = true
	jimmy.tocar(&"andar", 0.0, 1.35 / 1.68)
	var dur := boca.distance_to(j_ate) / 1.35
	var estado := {"maycow": false}
	await fase(dur, func(k: float) -> void:
		jimmy.global_position = boca.lerp(j_ate, k)
		var olhar := (jimmy.global_position + Vector3.UP * 1.25).lerp(porta.global_position + Vector3.UP * 1.0, 0.25)
		plantar(cam_de.lerp(cam_ate, suave(k)), olhar)
		if not estado["maycow"] and k > 0.3:
			estado["maycow"] = true
			_maycow_sai(m_ate))
	if not vale():
		return
	# o Jimmy para e olha a oficina dele, de volta
	jimmy.tocar(&"parado", 0.4)
	while estado["maycow"] and is_instance_valid(_amaldicoado) and _amaldicoado.has_meta("andando"):
		await get_tree().process_frame
		if not vale():
			return
	await _fogo_e_porta_batida(j_ate, m_ate)


## O Maycow Amaldiçoado sai da boca da red valve e anda até o lugar dele (um
## dublê: o jogador, o Maycow normal, espera escondido lá até a volta ao normal).
func _maycow_sai(alvo: Vector3) -> void:
	_por_player(alvo, jimmy.global_position)
	var de := porta.global_position + (alvo - porta.global_position).normalized() * 0.8
	de.y = alvo.y
	_amaldicoado = _montar_amaldicoado()
	_amaldicoado.global_position = de
	clarao(0.3, 0.4)
	var ap := _amaldicoado.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(&"cap5/andar"):
		ap.play(&"cap5/andar")
	var d := alvo - de
	_amaldicoado.global_rotation.y = atan2(d.x, d.z)
	var dur := maxf(d.length() / PASSO_AMALDICOADO, 0.3)
	var t := 0.0
	_amaldicoado.set_meta("andando", true)
	while t < dur and vale() and is_instance_valid(_amaldicoado):
		await get_tree().process_frame
		t += get_process_delta_time()
		_amaldicoado.global_position = de.lerp(alvo, clampf(t / dur, 0.0, 1.0))
	if is_instance_valid(_amaldicoado):
		_amaldicoado.remove_meta("andando")
	if is_instance_valid(_amaldicoado) and ap and ap.has_animation(&"Listening_Gesture"):
		var olha := jimmy.global_position - alvo
		_amaldicoado.global_rotation.y = atan2(olha.x, olha.z)
		ap.play(&"Listening_Gesture", 0.4)


func _montar_amaldicoado() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "maycow_amaldicoado_chegada"
	cena.add_child(raiz)
	var modelo := (load(MODELO_PARASITA) as PackedScene).instantiate() as Node3D
	raiz.add_child(modelo)
	var ap := modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		var fonte := (load(CLIPES_PARASITA_CAP5) as PackedScene).instantiate()
		var origem := fonte.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if origem and origem.has_animation(&"andar"):
			var lib := AnimationLibrary.new()
			var a := (origem.get_animation(&"andar") as Animation).duplicate() as Animation
			a.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(&"andar", a)
			ap.add_animation_library(&"cap5", lib)
		fonte.free()
		if ap.has_animation(&"Listening_Gesture"):
			ap.get_animation(&"Listening_Gesture").loop_mode = Animation.LOOP_LINEAR
	var sk := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	var malha := modelo.find_child("char1", true, false) as Node3D
	if sk and malha:
		var fogo = FOGO.instantiate()
		fogo.name = "fogo_braco_esquerdo"
		fogo.mask_skeleton = sk
		fogo.mask_bone_from = "LeftArm"
		fogo.mask_bone_to = "LeftHand"
		fogo.flame_opacity = 0.3
		fogo.fade_in = 0.2
		malha.add_child(fogo)
		fogo.ignite(malha)
	return raiz


## (2026-12-09) Antes de contar: em primeira pessoa ele destrói o amuleto, e
## em terceira volta a ser o Maycow normal (`cutscene_amuleto_destruido.gd`).
func _amuleto_destruido() -> void:
	var onde := Vector3(MAYCOW_AQUI.x, _chao_y, MAYCOW_AQUI.z)
	jimmy.olhar_para(onde)
	jimmy.tocar(&"parado", 0.4)
	escurecer(1.0, 0.35)
	await esperar(0.4)
	if is_instance_valid(_amaldicoado):
		_amaldicoado.queue_free()
	_amaldicoado = null
	var c = AmuletoDestruido.new()
	c.name = "cutscene_amuleto_destruido"
	add_child(c)
	escurecer(0.0, 0.01)
	await c.rodar_na_oficina(cena, player, onde, jimmy.cabeca())
	c.queue_free()
	if not vale():
		return
	_por_player(onde, jimmy.global_position)
	esconder_modelo(false)
	cam.make_current()


## Gira os dois de frente um pro outro.
func _virar_um_pro_outro() -> void:
	var m := _modelo_pos()
	var d := jimmy.global_position - m
	player.global_rotation.y = atan2(-d.x, -d.z)
	jimmy.olhar_para(m)


# ==============================================================================
# OS PLANOS NA OFICINA
# ==============================================================================

func _plano_oficina(angulo: int, dur: float) -> void:
	var m := _modelo_pos()
	var j := jimmy.global_position
	var u := Vector3(j.x - m.x, 0.0, j.z - m.z).normalized()
	var p := Vector3(u.z, 0.0, -u.x)
	var cab_m := m + Vector3.UP * 1.6
	var cab_j: Vector3 = jimmy.cabeca()
	var meio := (cab_m + cab_j) * 0.5
	var de: Vector3
	var ate: Vector3
	var olhar_de: Vector3
	var olhar_ate: Vector3
	match angulo:
		0:
			# os dois de lado, a câmera chegando devagar
			de = meio - p * 3.0 + Vector3.DOWN * 0.1
			ate = meio - p * 2.5 + u * 0.2
			olhar_de = meio
			olhar_ate = meio
		1:
			# por cima do ombro do Jimmy: o Maycow contando
			de = cab_j + u * 0.7 - p * 0.4 + Vector3.UP * 0.05
			ate = cab_j + u * 0.55 - p * 0.32
			olhar_de = cab_m - Vector3.UP * 0.1
			olhar_ate = cab_m
		2:
			# por cima do ombro do Maycow: o Jimmy ouvindo
			de = cab_m - u * 0.7 + p * 0.4 + Vector3.UP * 0.05
			ate = cab_m - u * 0.55 + p * 0.32
			olhar_de = cab_j - Vector3.UP * 0.1
			olhar_ate = cab_j
		_:
			# o rosto do Jimmy, de perto
			de = cab_j - u * 1.0 - p * 0.35
			ate = cab_j - u * 0.8 - p * 0.25
			olhar_de = cab_j
			olhar_ate = cab_j - Vector3.UP * 0.03
	# quem está no quadro fica nítido; o galpão atrás, no desfoque
	var ate_quem := (de.distance_to(olhar_de) + ate.distance_to(olhar_ate)) * 0.5
	foco(ate_quem + 0.9, 3.0, 0.05)
	await plano(de, olhar_de, ate, olhar_ate, dur)


func _reacao_do_jimmy(flash: String) -> void:
	match flash:
		"ritual":
			jimmy.tocar(&"mao_na_cabeca", 0.4)
		"drizzi", "fogo":
			jimmy.tocar(&"falando", 0.4)
		_:
			jimmy.tocar(&"ouvindo", 0.4)


# ==============================================================================
# O FOGO NA PORTA (2026-12-09)
# ==============================================================================

const SOM_FOGO := "res://assets/sounds/capitulo_4/erupcao_fogo.ogg"
const SOM_FOGO_RUGINDO := "res://assets/sounds/capitulo_4/fogo_rugindo.ogg"
const SOM_BATIDA := "res://assets/sounds/capitulo_5/porta_arrancada.ogg"
const SOM_BATIDA_GRADE := "res://assets/sounds/capitulo_5/grade_pancada.ogg"
## O instante do chute (`Spartan_Kick`) em que o pé bate na porta.
const CHUTE_BATE := 0.55

## Os dois saíram, e lá de trás da porta o fogo do inferno vem atrás: as
## labaredas saem pela porta aberta. O Maycow e o Jimmy correm pra porta e a
## batem com força — ele de chute, o Jimmy com as duas mãos — e voltam pro
## meio do galpão. Daí a cena segue como era.
func _fogo_e_porta_batida(j_ate: Vector3, m_ate: Vector3) -> void:
	var frente := porta.global_basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var lado := frente.cross(Vector3.UP).normalized()
	var boca: Vector3 = porta.call("centro_do_vortice")
	# o fogo começa lá dentro e vem saindo pela porta
	var fogo := _labaredas(boca, frente)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.45, 0.12)
	luz.light_energy = 0.0
	luz.omni_range = 9.0
	cena.add_child(luz)
	luz.global_position = boca + frente * 1.2 + Vector3.UP * 0.4
	create_tween().tween_property(luz, "light_energy", 6.0, 0.4)
	_som(SOM_FOGO, -1.0)
	var rugido := AudioStreamPlayer.new()
	rugido.stream = load(SOM_FOGO_RUGINDO)
	rugido.volume_db = -4.0
	add_child(rugido)
	rugido.play()
	tremer(0.35, 1.0)
	if filtro:
		filtro.pulso("halation", 0.9, 1.2)
	jimmy.olhar_para(porta.global_position)
	if is_instance_valid(_amaldicoado):
		var d0 := porta.global_position - _amaldicoado.global_position
		_amaldicoado.global_rotation.y = atan2(d0.x, d0.z)
	# a câmera: os dois de costas, a porta cuspindo fogo na frente deles
	var meio := (j_ate + m_ate) * 0.5
	var cam_de := meio - (porta.global_position - meio).normalized() * 2.6 + Vector3.UP * 1.7
	cam_de.y = maxf(cam_de.y, m_ate.y + 1.5)
	var olhar := porta.global_position + Vector3.UP * 1.1
	plantar(cam_de, olhar)
	var tremula := {"t": 0.0}
	await fase(1.4, func(k: float) -> void:
		tremula["t"] += get_process_delta_time()
		luz.light_energy = 5.0 + 1.5 * sin(float(tremula["t"]) * 23.0) * sin(float(tremula["t"]) * 7.0)
		plantar(cam_de.lerp(cam_de + (olhar - cam_de).normalized() * 0.6, suave(k)), olhar))
	if not vale():
		return
	# os dois vão pra porta: onde a folha aberta está, empurrando ela de volta
	var dobradica := porta.get_node_or_null("dobradica") as Node3D
	var eixo := dobradica.global_position if dobradica else porta.global_position - lado * 0.5
	var folha := dobradica.global_basis.x if dobradica else frente
	folha.y = 0.0
	folha = folha.normalized()
	# pra onde a ponta da folha anda quando ela fecha (o giro da dobradiça
	# sobe de `giro_aberta` até 0: a derivada do eixo x em volta do +Y)
	var fecha := Vector3.UP.cross(folha).normalized()
	var m_porta := eixo + folha * 0.8 - fecha * 0.75
	var j_porta := eixo + folha * 0.35 - fecha * 0.7
	m_porta.y = _chao(m_porta)
	j_porta.y = _chao(j_porta)
	var m_de := _amaldicoado.global_position if is_instance_valid(_amaldicoado) else m_ate
	var j_de := jimmy.global_position
	var ap := _amaldicoado.find_child("AnimationPlayer", true, false) as AnimationPlayer \
		if is_instance_valid(_amaldicoado) else null
	if ap and ap.has_animation(&"cap5/andar"):
		ap.play(&"cap5/andar", 0.2, 1.5)
	jimmy.tocar(&"andar", 0.2, 1.4)
	var vai_m := m_porta - m_de
	var vai_j := j_porta - j_de
	if is_instance_valid(_amaldicoado):
		_amaldicoado.global_rotation.y = atan2(vai_m.x, vai_m.z)
	jimmy.olhar_para(j_porta)
	var cam_lado := (m_porta + j_porta) * 0.5 - fecha * 3.2 + lado * 1.4 + Vector3.UP * 1.5
	cam_lado.y = maxf(cam_lado.y, m_porta.y + 1.4)
	var mira_porta := (m_porta + j_porta) * 0.5 + fecha * 0.6 + Vector3.UP * 1.1
	await fase(1.1, func(k: float) -> void:
		var e := suave(k)
		if is_instance_valid(_amaldicoado):
			_amaldicoado.global_position = m_de.lerp(m_porta, e)
		jimmy.global_position = j_de.lerp(j_porta, e)
		luz.light_energy = 5.0 + 1.5 * sin(k * 40.0)
		plantar(cam_lado, mira_porta))
	if not vale():
		return
	# a batida: ele chuta, o Jimmy empurra com as duas mãos
	if is_instance_valid(_amaldicoado):
		_amaldicoado.global_rotation.y = atan2(fecha.x, fecha.z)
	jimmy.olhar_para(j_porta + fecha)
	if ap and ap.has_animation(&"Spartan_Kick"):
		ap.play(&"Spartan_Kick", 0.12, 1.25)
	jimmy.tocar(&"jaula_bater", 0.15, 1.2)
	await esperar(CHUTE_BATE / 1.25)
	if not vale():
		return
	var porta_portal = porta.get("_portal")
	if porta_portal:
		porta_portal.ventar(false)
	porta.call("_fechar", 0.16)
	await esperar(0.16)
	for p in fogo:
		(p as CPUParticles3D).emitting = false
	_som(SOM_BATIDA, 2.0, 0.8)
	_som(SOM_BATIDA_GRADE, -2.0, 0.7)
	impacto(0.8, Color(1.0, 0.5, 0.3), true)
	tremer(0.6, 1.3)
	GlobalUtils.vibrate_controller(null, 1.0, 1.0, 0.4)
	var apaga := create_tween().set_parallel(true)
	apaga.tween_property(luz, "light_energy", 0.0, 0.5)
	apaga.tween_property(rugido, "volume_db", -40.0, 0.8)
	await esperar(1.1)
	if not vale():
		return
	# o fôlego, e de volta pro meio do galpão
	jimmy.tocar(&"parado", 0.4)
	if ap and ap.has_animation(&"cap5/andar"):
		ap.play(&"cap5/andar", 0.3)
	jimmy.tocar(&"andar", 0.3, 1.35 / 1.68)
	var volta_m := m_ate - m_porta
	if is_instance_valid(_amaldicoado):
		_amaldicoado.global_rotation.y = atan2(volta_m.x, volta_m.z)
	jimmy.olhar_para(j_ate)
	var cam_volta := (m_ate + j_ate) * 0.5 - fecha * 2.2 - lado * 2.6 + Vector3.UP * 1.6
	cam_volta.y = maxf(cam_volta.y, m_ate.y + 1.5)
	await fase(1.6, func(k: float) -> void:
		var e := suave(k)
		if is_instance_valid(_amaldicoado):
			_amaldicoado.global_position = m_porta.lerp(m_ate, e)
		jimmy.global_position = j_porta.lerp(j_ate, e)
		plantar(cam_volta, (jimmy.global_position + (_amaldicoado.global_position if is_instance_valid(_amaldicoado) else m_ate)) * 0.5 + Vector3.UP * 1.2))
	jimmy.tocar(&"parado", 0.4)
	if is_instance_valid(_amaldicoado):
		var olha := jimmy.global_position - _amaldicoado.global_position
		_amaldicoado.global_rotation.y = atan2(olha.x, olha.z)
		if ap and ap.has_animation(&"Listening_Gesture"):
			ap.play(&"Listening_Gesture", 0.4)
	luz.queue_free()
	rugido.queue_free()
	for p in fogo:
		if is_instance_valid(p):
			(p as Node).queue_free()
	await esperar(0.5)


## As labaredas saindo pela porta: fogo grosso (aditivo) e brasas.
func _labaredas(boca: Vector3, frente: Vector3) -> Array:
	var out := []
	for i in 2:
		var p := CPUParticles3D.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.billboard_keep_scale = true
		mat.disable_receive_shadows = true
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * (0.9 if i == 0 else 0.08)
		quad.material = mat
		p.mesh = quad
		p.amount = 160 if i == 0 else 90
		p.lifetime = 0.9 if i == 0 else 1.6
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.45, 0.9, 0.2)
		p.direction = frente + Vector3.UP * 0.25
		p.spread = 22.0 if i == 0 else 35.0
		p.initial_velocity_min = 3.5 if i == 0 else 2.5
		p.initial_velocity_max = 6.5 if i == 0 else 7.0
		p.gravity = Vector3(0.0, 2.2 if i == 0 else -1.0, 0.0)
		p.damping_min = 1.5
		p.damping_max = 3.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.5
		var curva := Curve.new()
		curva.add_point(Vector2(0.0, 0.5))
		curva.add_point(Vector2(0.3, 1.0))
		curva.add_point(Vector2(1.0, 0.2))
		p.scale_amount_curve = curva
		var cores := Gradient.new()
		if i == 0:
			cores.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
			cores.colors = PackedColorArray([Color(1.0, 0.9, 0.5, 0.9), Color(1.0, 0.5, 0.1, 0.8),
				Color(0.8, 0.15, 0.02, 0.5), Color(0.2, 0.02, 0.0, 0.0)])
		else:
			cores.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
			cores.colors = PackedColorArray([Color(1.0, 0.8, 0.3, 1.0), Color(1.0, 0.35, 0.05, 0.8),
				Color(0.5, 0.05, 0.0, 0.0)])
		p.color_ramp = cores
		cena.add_child(p)
		p.global_position = boca - frente * 0.3
		p.emitting = true
		out.append(p)
	return out


# ==============================================================================
# A CONVERSA NOS BALÕES (2026-12-09)
# ==============================================================================

## [quem ("m" o Maycow, "j" o Jimmy), chave, ângulo do `_plano_oficina`]
const CONVERSA := [
	["j", "CAP5_OFICINA_CONVERSA_1", 3],
	["m", "CAP5_OFICINA_CONVERSA_2", 1],
	["m", "CAP5_OFICINA_CONVERSA_3", 0],
	["j", "CAP5_OFICINA_CONVERSA_4", 2],
	["m", "CAP5_OFICINA_CONVERSA_5", 1],
	["m", "CAP5_OFICINA_CONVERSA_6", 0],
	["j", "CAP5_OFICINA_CONVERSA_7", 3],
]

func _conversa_nos_baloes() -> void:
	for f in CONVERSA:
		if not vale():
			return
		var quem: String = f[0]
		if quem == "m":
			_corpo.tocar(&"normal/Talk_with_Right_Hand_Open", 0.4)
			jimmy.tocar(&"ouvindo", 0.4)
		else:
			_corpo.tocar(&"normal/Long_Breathe_and_Look_Around", 0.5)
			jimmy.tocar(&"falando", 0.4)
		if String(f[1]) == "CAP5_OFICINA_CONVERSA_2":
			jimmy.tocar(&"mao_na_cabeca", 0.4)
		fala("Maycow" if quem == "m" else "Jimmy", String(f[1]))
		var tomada := _tomada_oficina(int(f[2]))
		var t0: Vector3 = tomada[0]
		var t1: Vector3 = tomada[1]
		var t2: Vector3 = tomada[2]
		var t3: Vector3 = tomada[3]
		var ate_quem: float = (t0.distance_to(t1) + t2.distance_to(t3)) * 0.5
		foco(ate_quem + 0.9, 3.0, 0.05)
		plantar(t0, t1)
		await esperar_fala(func(k: float) -> void:
			plantar(t0.lerp(t2, suave(k)), t1.lerp(t3, suave(k))), 5.0)
	await fechar_falas()


## [de, olhar_de, ate, olhar_ate] dos mesmos ângulos do `_plano_oficina`.
func _tomada_oficina(angulo: int) -> Array:
	var m := _modelo_pos()
	var j := jimmy.global_position
	var u := Vector3(j.x - m.x, 0.0, j.z - m.z).normalized()
	var p := Vector3(u.z, 0.0, -u.x)
	var cab_m := m + Vector3.UP * 1.6
	var cab_j: Vector3 = jimmy.cabeca()
	var meio := (cab_m + cab_j) * 0.5
	match angulo:
		0:
			return [meio - p * 3.0 + Vector3.DOWN * 0.1, meio, meio - p * 2.5 + u * 0.2, meio]
		1:
			return [cab_j + u * 0.7 - p * 0.4 + Vector3.UP * 0.05, cab_m - Vector3.UP * 0.1,
				cab_j + u * 0.55 - p * 0.32, cab_m]
		2:
			return [cab_m - u * 0.7 + p * 0.4 + Vector3.UP * 0.05, cab_j - Vector3.UP * 0.1,
				cab_m - u * 0.55 + p * 0.32, cab_j]
		_:
			return [cab_j - u * 1.0 - p * 0.35, cab_j, cab_j - u * 0.8 - p * 0.25, cab_j - Vector3.UP * 0.03]


## O FECHO (2026-12-06): passados os flashes, o Maycow fecha a conversa numa
## caixa de diálogo — o Jonny está no hospital, o pior passou, vamos vê-lo.
func _fecho_da_conversa() -> void:
	_corpo.tocar(&"normal/Talk_with_Right_Hand_Open", 0.4)
	jimmy.tocar(&"ouvindo", 0.4)
	var m := _modelo_pos()
	var j := jimmy.global_position
	var u := Vector3(j.x - m.x, 0.0, j.z - m.z).normalized()
	var p := Vector3(u.z, 0.0, -u.x)
	var cab_m := m + Vector3.UP * 1.6
	var cab_j: Vector3 = jimmy.cabeca()
	var meio := (cab_m + cab_j) * 0.5
	# os dois de lado, a câmera chegando devagar enquanto ele fala
	var de := meio - p * 3.2 + Vector3.DOWN * 0.05
	var ate := meio - p * 2.4 + u * 0.15
	foco(2.8, 3.0, 0.05)
	plantar(de, meio)
	for chave in ["CAP5_OFICINA_FECHO_1", "CAP5_OFICINA_FECHO_2"]:
		fala("Maycow", chave)
		await esperar_fala(func(k: float) -> void: plantar(de.lerp(ate, suave(k)), meio), 6.0)
		if not vale():
			return
		de = cam.global_position
	await fechar_falas()
	jimmy.tocar(&"parado", 0.5)


## O fim: ele termina de contar, a câmera se afasta e a tela apaga devagar.
func _final() -> void:
	jimmy.tocar(&"parado", 0.5)
	var m := _modelo_pos()
	var j := jimmy.global_position
	var meio := (m + j) * 0.5 + Vector3.UP * 1.3
	var u := Vector3(j.x - m.x, 0.0, j.z - m.z).normalized()
	var p := Vector3(u.z, 0.0, -u.x)
	var de := meio - p * 2.6 + Vector3.UP * 0.2
	var ate := meio - p * 6.5 + u * 1.5 + Vector3.UP * 2.8
	var estado := {"apagando": false, "calou": false}
	foco(0.0)
	if filtro:
		# o silêncio depois de contar: a câmera para e a cor vai embora devagar
		filtro.mao = 0.4
		filtro.ajustar("saturation", 0.7, 7.0)
		filtro.ajustar("vignette_amount", 0.62, 7.0)
	await fase(6.0, func(k: float) -> void:
		plantar(de.lerp(ate, suave(k)), meio.lerp(meio + Vector3.DOWN * 0.3, k))
		if not estado["calou"] and k > 0.35:
			estado["calou"] = true
			_corpo.tocar(&"normal/Long_Breathe_and_Look_Around", 0.6)
		if not estado["apagando"] and k > 0.15:
			estado["apagando"] = true
			# (2026-12-09) bem devagar
			escurecer(1.0, 6.5))
	await esperar(1.2)
	await escurecer(1.0, 0.5)
	if _corpo:
		_corpo.soltar()


# ==============================================================================
# OS FLASHES
# ==============================================================================

## Um clarão, o palco com o momento que ele está contando, outro clarão.
func _flash() -> void:
	_relampago()
	await esperar(0.08)
	if is_instance_valid(_set):
		_set.queue_free()
	_set = _proximo
	var cam_p: Dictionary = _proximo_cam
	_proximo = null
	if not is_instance_valid(_set):
		return
	_set.visible = true
	_palco.visible = true
	_no_palco = true
	if filtro:
		filtro.aplicar_preset("memoria")
		filtro.devolver_foco()
		filtro.mao = 1.6
	var raio := float(cam_p.get("raio", 3.4))
	var altura := float(cam_p.get("altura", 1.4))
	var alvo := PALCO + Vector3.UP * float(cam_p.get("alvo", 1.1))
	var g0 := deg_to_rad(float(cam_p.get("g0", 20.0)))
	var giro := deg_to_rad(float(cam_p.get("giro", 32.0)))
	await fase(DUR_FLASH, func(k: float) -> void:
		var g := g0 + giro * k
		var r := raio * (1.0 - 0.12 * k)
		plantar(PALCO + Vector3(sin(g) * r, altura, cos(g) * r), alvo))
	_relampago()
	await esperar(0.08)
	if filtro:
		filtro.aplicar_preset("interior")
		filtro.mao = 1.0
	_no_palco = false
	_palco.visible = false
	if is_instance_valid(_set):
		_set.visible = false


func _relampago() -> void:
	clarao(0.92, 0.35)
	if filtro:
		# a passagem entre o agora e a lembrança: a lente estica e treme
		filtro.pulso("borrao_radial", 0.6, 0.35)
		filtro.tremer(0.3, 1.2)
	_som(SOM_FLASH, -5.0, randf_range(0.9, 1.1))


## Monta o próximo momento (escondido) enquanto a câmera está na oficina.
func _preparar_set(nome: String) -> void:
	_proximo = Node3D.new()
	_proximo.name = "flash_" + nome
	_proximo.visible = false
	_palco.add_child(_proximo)
	_proximo.global_position = PALCO
	var antes := _set
	_set = _proximo
	_proximo_cam = call("_set_" + nome)
	_set = antes


# --- cada momento -------------------------------------------------------------
# Todo ator olha pro +Z do palco; a câmera gira em volta (g = 0 é de frente).

func _set_escola() -> Dictionary:
	var dona := _ator_igreja(CENA_DONA, {"escola": CLIPES_NICE_ESCOLA})
	var jonny := _ator_igreja(CENA_JONNY, {"escola": CLIPES_JONNY_ESCOLA})
	# o Jonny do lado esquerdo dela, de mão dada (como na quadra)
	dona.position = Vector3(-0.28, 0.0, 0.0)
	jonny.position = Vector3(0.27, 0.0, 0.0)
	dona.tocar(&"escola/andar_de_mao", 0.0)
	jonny.tocar(&"escola/andar_de_mao", 0.0)
	return {"raio": 3.3, "altura": 1.25, "alvo": 1.0, "g0": 25.0, "giro": 32.0}


func _set_grizzolito() -> Dictionary:
	var g := _ator_glb(MODELO_GRIZZOLITO)
	_tocar_glb(g, &"rugido")
	return {"raio": 3.6, "altura": 1.5, "alvo": 1.3, "g0": -25.0, "giro": 35.0}


func _set_ritual() -> Dictionary:
	var dona := _ator_igreja(CENA_DONA, {})
	dona.position = Vector3(0.0, 0.0, -0.4)
	dona.tocar(&"ajoelhada_sussurro", 0.0)
	var jonny := _ator_igreja(CENA_JONNY, {})
	jonny.set("sangue", 0.45)
	jonny.global_transform = jonny.no_chao(Transform3D(Basis(Vector3.UP, PI * 0.5), PALCO + Vector3(0.0, 0.0, 0.45)))
	jonny.tocar(&"caido_agonia", 0.0)
	return {"raio": 2.8, "altura": 1.9, "alvo": 0.45, "g0": 40.0, "giro": 30.0}


func _set_monstro() -> Dictionary:
	var m := _ator_igreja(CENA_MONSTRO, {})
	m.tocar(&"rugido", 0.0)
	return {"raio": 4.4, "altura": 1.7, "alvo": 1.7, "g0": 15.0, "giro": 30.0}


func _set_drizzi() -> Dictionary:
	var d = AtorDrizzi.criar(_set, Transform3D(Basis(), PALCO + Vector3(0.0, 0.0, -0.8)), false)
	d.tocar(&"conversando", 0.0)
	var maycow := _ator_igreja(CENA_MAYCOW, {})
	_somar_clipes(maycow.get_node_or_null("anim") as AnimationPlayer, &"normal", MODELO_MAYCOW_NORMAL)
	maycow.position = Vector3(0.0, 0.0, 0.8)
	maycow.rotation.y = PI
	maycow.tocar(&"normal/Long_Breathe_and_Look_Around", 0.0)
	return {"raio": 3.4, "altura": 1.5, "alvo": 1.3, "g0": 80.0, "giro": 30.0}


func _set_drizzi_monstro() -> Dictionary:
	var d = AtorDrizzi.criar(_set, Transform3D(Basis(), PALCO + Vector3(0.0, 0.4, 0.0)), true)
	d.tocar(&"gritar", 0.0)
	return {"raio": 4.2, "altura": 2.0, "alvo": 1.9, "g0": 10.0, "giro": 32.0}


func _set_fogo() -> Dictionary:
	var p := _ator_glb(MODELO_PARASITA)
	var ap := p.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_somar_clipes(ap, &"cap4", CLIPES_PARASITA_CAP4)
	_tocar_glb(p, &"cap4/agonia_fogo")
	var esqueleto := p.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto:
		for m in [["Hips", "Head", 0.34, 1.25, true], ["LeftArm", "LeftHand", 0.09, 0.85, false],
				["RightArm", "RightHand", 0.09, 0.85, false]]:
			var fogo = FOGO.instantiate()
			fogo.mask_skeleton = esqueleto
			fogo.mask_bone_from = String(m[0])
			fogo.mask_bone_to = String(m[1])
			fogo.mask_radius = float(m[2])
			fogo.flame_scale = float(m[3])
			fogo.flame_opacity = 0.26
			fogo.fade_in = 0.2
			p.add_child(fogo)
			fogo.ignite(p)
			if not m[4]:
				var luz = fogo.get("_light")
				if luz is Node:
					(luz as Node).queue_free()
					fogo.set("_light", null)
	return {"raio": 2.6, "altura": 1.2, "alvo": 0.8, "g0": 20.0, "giro": 34.0}


func _set_jaula() -> Dictionary:
	var jaula = JaulaDoJimmy.new()
	jaula.com_capitel = false
	_set.add_child(jaula)
	jaula.agitar()
	return {"raio": 3.4, "altura": 1.6, "alvo": 1.35, "g0": -10.0, "giro": 30.0}


# --- atores -------------------------------------------------------------------

## Um ator da igreja (`ator_igreja.gd`) com bibliotecas de clipes extras
## ({nome: .glb de clipes}).
func _ator_igreja(caminho: String, extras: Dictionary) -> Node3D:
	var ator := (load(caminho) as PackedScene).instantiate() as Node3D
	ator.set("clipe_inicial", &"")
	_set.add_child(ator)
	var anim := ator.get_node_or_null("anim") as AnimationPlayer
	for nome in extras:
		_somar_clipes(anim, StringName(nome), String(extras[nome]))
	return ator


## Um .glb com AnimationPlayer próprio, num nó que olha pro +Z.
func _ator_glb(caminho: String) -> Node3D:
	var ator := Node3D.new()
	_set.add_child(ator)
	ator.add_child((load(caminho) as PackedScene).instantiate())
	return ator


func _tocar_glb(ator: Node3D, clipe: StringName) -> void:
	var ap := ator.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(clipe):
		ap.play(clipe, 0.0)


## Soma ao AnimationPlayer os clipes de um .glb, como CÓPIAS e repetindo (o
## flash é curto: nenhum clipe pode acabar no meio dele).
func _somar_clipes(anim: AnimationPlayer, nome: StringName, caminho_glb: String) -> void:
	if anim == null:
		return
	var fonte := (load(caminho_glb) as PackedScene).instantiate()
	var ap := fonte.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		var lib := AnimationLibrary.new()
		for n in ap.get_animation_list():
			var a := (ap.get_animation(n) as Animation).duplicate() as Animation
			a.loop_mode = Animation.LOOP_LINEAR
			lib.add_animation(n, a)
		anim.add_animation_library(nome, lib)
	fonte.free()


# ==============================================================================
# O PALCO DO UNIVERSO PARALELO
# ==============================================================================

func _montar_palco() -> void:
	_palco = Node3D.new()
	_palco.name = "palco_universo"
	_palco.visible = false
	cena.add_child(_palco)
	_palco.global_position = PALCO

	var esfera := SphereMesh.new()
	esfera.radius = RAIO_FUNDO
	esfera.height = RAIO_FUNDO * 2.0
	esfera.radial_segments = 48
	esfera.rings = 24
	var fundo := MeshInstance3D.new()
	fundo.name = "fundo"
	fundo.mesh = esfera
	fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat_fundo := ShaderMaterial.new()
	mat_fundo.shader = UNIVERSO
	fundo.material_override = mat_fundo
	_palco.add_child(fundo)

	# o redemoinho roxo atrás dos atores (vira pra câmera todo quadro)
	var quad := QuadMesh.new()
	quad.size = Vector2(30.0, 30.0)
	_vortice = MeshInstance3D.new()
	_vortice.name = "redemoinho"
	_vortice.mesh = quad
	_vortice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat_v := ShaderMaterial.new()
	mat_v.shader = VORTICE
	var ruido := NoiseTexture2D.new()
	ruido.seamless = true
	ruido.noise = FastNoiseLite.new()
	mat_v.set_shader_parameter("ruido", ruido)
	mat_v.set_shader_parameter("cor_borda", Color(0.62, 0.32, 1.0))
	mat_v.set_shader_parameter("cor_meio", Color(0.16, 0.05, 0.38))
	mat_v.set_shader_parameter("brilho", 1.5)
	mat_v.set_shader_parameter("velocidade", 0.5)
	_vortice.material_override = mat_v
	_palco.add_child(_vortice)

	# os anéis começam depois da órbita da câmera (até 4,4 m): partícula que
	# passa rente à lente vira um borrão do tamanho da tela
	_girando.append(_particulas("poeira_de_estrelas", 800, 6.0, 10.0, 5.2, 6.0, 0.05, 0.16,
		[Color(0.7, 0.4, 1.0), Color(0.35, 0.75, 1.0), Color(1.0, 0.45, 0.6)]))
	_girando.append(_particulas("faiscas", 180, 3.0, 13.0, 6.5, 9.0, 0.03, 0.08,
		[Color(1.0, 0.9, 0.7), Color(0.9, 0.8, 1.0)]))

	for c in [Color(0.65, 0.3, 1.0), Color(1.0, 0.3, 0.55), Color(0.3, 0.7, 1.0), Color(1.0, 0.55, 0.25)]:
		var luz := OmniLight3D.new()
		luz.light_color = c
		luz.light_energy = 3.0
		luz.omni_range = 7.5
		luz.shadow_enabled = false
		_palco.add_child(luz)
		_luzes.append(luz)
	_chave = SpotLight3D.new()
	_chave.light_color = Color(0.92, 0.88, 1.0)
	_chave.light_energy = 4.0
	_chave.spot_range = 14.0
	_chave.spot_angle = 32.0
	_chave.shadow_enabled = true
	_palco.add_child(_chave)


## Partículas presas ao emissor (`local_coords`): girar o nó faz todas rodarem
## em volta dos atores.
func _particulas(nome: String, quantas: int, vida: float, raio: float, raio_dentro: float,
		altura: float, tam_min: float, tam_max: float, cores: Array) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = nome
	p.amount = quantas
	p.lifetime = vida
	p.preprocess = vida
	p.local_coords = true
	p.visibility_aabb = AABB(Vector3(-20, -10, -20), Vector3(40, 30, 40))
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	mat.emission_ring_axis = Vector3.UP
	mat.emission_ring_radius = raio
	mat.emission_ring_inner_radius = raio_dentro
	mat.emission_ring_height = altura
	mat.direction = Vector3.UP
	mat.spread = 180.0
	mat.initial_velocity_min = 0.05
	mat.initial_velocity_max = 0.35
	mat.gravity = Vector3.ZERO
	mat.scale_min = tam_min
	mat.scale_max = tam_max
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.15, 0.8, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var rampa := GradientTexture1D.new()
	rampa.gradient = grad
	mat.color_ramp = rampa
	var sorteio := Gradient.new()
	var offs := PackedFloat32Array()
	var cs := PackedColorArray()
	for i in cores.size():
		offs.append(float(i) / maxf(1.0, cores.size() - 1.0))
		cs.append(cores[i])
	sorteio.offsets = offs
	sorteio.colors = cs
	var tex_sorteio := GradientTexture1D.new()
	tex_sorteio.gradient = sorteio
	mat.color_initial_ramp = tex_sorteio
	p.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	# um ponto redondo e macio (sem textura o quad é um quadrado)
	var ponto := GradientTexture2D.new()
	ponto.fill = GradientTexture2D.FILL_RADIAL
	ponto.fill_from = Vector2(0.5, 0.5)
	ponto.fill_to = Vector2(0.5, 0.0)
	var macio := Gradient.new()
	macio.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	macio.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	ponto.gradient = macio
	var m := StandardMaterial3D.new()
	m.albedo_texture = ponto
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.disable_fog = true
	quad.material = m
	p.draw_pass_1 = quad
	_palco.add_child(p)
	return p


func _process(delta: float) -> void:
	_tempo += delta
	if not _no_palco or not is_instance_valid(cam) or not is_instance_valid(_palco):
		return
	var olho := cam.global_position
	var para_tras := (PALCO - olho)
	para_tras.y = 0.0
	para_tras = para_tras.normalized() if para_tras.length() > 0.01 else Vector3.FORWARD
	_vortice.global_position = PALCO + para_tras * 15.0 + Vector3.UP * 2.0
	_vortice.look_at(olho, Vector3.UP)
	for i in _girando.size():
		_girando[i].rotation.y += delta * (0.45 if i == 0 else -0.25)
	for i in _luzes.size():
		var g := _tempo * (0.9 + 0.25 * i) + i * TAU / _luzes.size()
		_luzes[i].position = Vector3(cos(g) * 3.0, 1.2 + 1.3 * sin(_tempo * 1.3 + i), sin(g) * 3.0)
	_chave.global_position = olho + Vector3.UP * 0.8
	_chave.look_at(PALCO + Vector3.UP * 1.0, Vector3.UP)


# ==============================================================================
# PEÇAS
# ==============================================================================

## Onde o corpo que se VÊ do Maycow está (ele fica atrás da origem do player).
func _modelo_pos() -> Vector3:
	var modelo := player.get_node_or_null("maycow_lopes_normal") as Node3D
	var p := modelo.global_position if modelo else player.global_position
	return Vector3(p.x, _chao_y, p.z)


## Põe o jogador com o CORPO em `onde`, olhando pra `alvo`.
func _por_player(onde: Vector3, alvo: Vector3) -> void:
	var d := alvo - onde
	player.velocity = Vector3.ZERO
	player.global_rotation.y = atan2(-d.x, -d.z)
	var modelo := player.get_node_or_null("maycow_lopes_normal") as Node3D
	var desvio := Vector3.ZERO
	if modelo:
		desvio = modelo.global_position - player.global_position
		desvio.y = 0.0
	player.global_position = Vector3(onde.x, onde.y + 1.05, onde.z) - desvio


## O piso do galpão (o raio sai rente a ele: de cima bate no mezanino).
func _chao(xz: Vector3) -> float:
	var de := Vector3(xz.x, PISO + 1.2, xz.z)
	var q := PhysicsRayQueryParameters3D.create(de, de + Vector3.DOWN * 4.0, LAYER_CHAO)
	var h := cena.get_world_3d().direct_space_state.intersect_ray(q)
	return (h.position as Vector3).y if not h.is_empty() else PISO


func _som(caminho: String, volume: float, tom: float = 1.0) -> void:
	var stream := load(caminho) as AudioStream
	if stream == null:
		return
	var s := AudioStreamPlayer.new()
	s.stream = stream
	s.volume_db = volume
	s.pitch_scale = tom
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)
