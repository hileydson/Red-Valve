extends Node

## O AMULETO QUEBRADO (Capítulo 5, saindo da igreja depois de acordar).
##
## Primeira pessoa, na chuva, em câmera lenta, com um teclado lento por baixo:
##
##   1. as mãos sobem na chuva; ele olha pras mãos e pra frente, duas vezes;
##   2. a mão direita vai ao bolso e volta com o amuleto, a aura roxa em volta;
##   3. ele se ajoelha, joga o amuleto no chão e bate nele até ele rachar — a
##      aura vai diminuindo a cada golpe, mas não apaga;
##   4. o braço esquerdo começa a pegar fogo, devagar; ele olha pro braço;
##   5. pega o amuleto de volta. Preto.
##
## Daí o evento `CAP5_AMALDICOADO` fecha, a cidade recarrega com o Maycow
## parasita (`Eventos.maycow_amaldicoado`), e a stage_1 mostra a cartela
## "CAPÍTULO 5 — Amaldiçoado" e a explicação (`mostrar_cartela`).
##
## As mãos são as de `player_cutscene_fp.tscn` com os clipes que já existem
## (defesa, guardar, pistola_sacar, arremesso, chao, levantar); a câmera anda
## por `mirar`. O amuleto não vai em BoneAttachment (a escala do esqueleto das
## mãos estragaria o tamanho): ele é posto no osso `arma` a cada quadro.

signal terminou

const CENA_FP := "res://scenes/player/cutscene_fp/player_cutscene_fp.tscn"
const AuraDoAmuleto := preload("res://scripts/systems/aura_do_amuleto.gd")
const FOGO := preload("res://scenes/effects/parasite_fire.tscn")
const MUSICA := "res://assets/sounds/musicas/teclado_amuleto.ogg"
const SOM_BATIDA := "res://assets/sounds/igreja/cabecada.ogg"
const SOM_RACHA := "res://assets/sounds/igreja/transformacao_ossos.ogg"
const SOM_FOGO := "res://assets/sounds/common/fire_cracling.mp3"
const SOM_CAI := "res://assets/sounds/igreja/gota_impacto.ogg"
const CENA_CIDADE := "res://scenes/stages/stage_1/stage_1.tscn"
const TAMANHO_AMULETO := 0.1
const CAMERA_LENTA := 0.45
const GOLPES := 6
const ALTURA_DO_OLHO := 1.62

## A stage_1 recarregada mostra a cartela e a explicação (ver stage_1.gd).
static var mostrar_cartela := false

var cidade: Node3D
var player: CharacterBody3D
var fp: Node3D
var _cam: Camera3D
var _sk_esq: Skeleton3D
var _sk_dir: Skeleton3D
var _amuleto: Node3D
var _aura: Node3D
var _na_mao := false
var _preto: ColorRect
var _camada: CanvasLayer
var _sons: Array = []
var _olho := Vector3.ZERO
var _frente := Vector3.FORWARD
var _chao := Vector3.ZERO


func rodar(dono: Node3D, jogador: CharacterBody3D) -> void:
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
	var piso := _piso_embaixo(player.global_position)
	_olho = piso + Vector3.UP * ALTURA_DO_OLHO
	_chao = _piso_embaixo(piso + Vector3.UP * 0.5 + _frente * 0.72)

	fp = (load(CENA_FP) as PackedScene).instantiate() as Node3D
	cidade.add_child(fp)
	fp.plantar(_olho, _olho + _frente * 6.0)
	fp.assumir_camera()
	fp.maos_visiveis(true)
	fp.tocar(&"idle")
	_cam = fp.camera
	for sk in fp.find_children("*", "Skeleton3D", true, false):
		if String(sk.get_parent().name) == "Armature":
			_sk_esq = sk
		else:
			_sk_dir = sk
	_chuva_nas_maos()

	await _passo_1_maos_na_chuva()
	await _passo_2_amuleto()
	await _passo_3_quebrar()
	await _passo_4_braco()
	await _passo_5_pegar()
	_terminar()


# ============================================================ os passos

func _passo_1_maos_na_chuva() -> void:
	Engine.time_scale = CAMERA_LENTA
	await _real(0.4)
	create_tween().set_ignore_time_scale().tween_property(_preto, "color:a", 0.0, 2.2)
	fp.tocar(&"defesa", 0.5, 0.6)
	# olha pras mãos
	var maos := _olho + _frente * 0.9 + Vector3.DOWN * 0.95
	fp.mirar(_olho, maos, 2.0, 1.6)
	await _real(3.4)
	for i in 2:
		fp.mirar(_olho, _olho + _frente * 6.0, 2.0, 1.3)
		await _real(2.0)
		fp.mirar(_olho, maos, 2.0, 1.3)
		await _real(2.0)
	fp.mirar(_olho, _olho + _frente * 6.0, 2.0, 1.4)
	await _real(1.4)
	_voltar_ao_tempo_normal(2.0)


func _passo_2_amuleto() -> void:
	# a mão vai ao bolso (as duas descem) e só a direita volta, com ele
	fp.tocar(&"guardar", 0.9, 0.3)
	await _real(1.0)
	_criar_amuleto()
	_na_mao = true
	fp.tocar(&"pistola_sacar", 0.55, 0.3)
	await _real(0.6)
	# olha pra mão direita: ponto FIXO (a mão é filha da câmera — mirar no
	# osso faria a câmera correr atrás dela)
	var lado := _frente.cross(Vector3.UP).normalized()
	fp.mirar(_olho, _olho + _frente * 1.0 + lado * 0.28 + Vector3.DOWN * 0.42, 1.6, 1.6)
	await _real(2.6)


func _passo_3_quebrar() -> void:
	# ajoelha
	var de_joelhos := _olho + Vector3.DOWN * 0.82 - _frente * 0.12
	fp.mirar(de_joelhos, _chao + _frente * 0.35, 1.4, 1.4, 0.04)
	fp.tremer(0.012, 0.5)
	await _real(1.7)
	# joga no chão
	fp.tocar(&"arremesso", 1.1, 0.15)
	await _real(0.42)
	_na_mao = false
	var cai := create_tween().set_parallel(true)
	cai.tween_property(_amuleto, "global_position", _chao + Vector3.UP * 0.02, 0.32) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	cai.tween_property(_amuleto, "rotation", Vector3(PI * 0.5, randf() * TAU, 0.0), 0.32)
	await _real(0.34)
	_som(SOM_CAI, -2.0, 0.8)
	fp.tremer(0.02, 0.3)
	await _real(0.9)
	# bate até rachar
	var no_amuleto := _chao + _frente * 0.35
	for g in GOLPES:
		# as mãos sobem no quadro (defesa) e descem com tudo (chao), e o
		# corpo vai junto na pancada
		fp.tocar(&"defesa", 1.0, 0.12)
		fp.mirar(de_joelhos + Vector3.UP * 0.06, no_amuleto, 6.0, 6.0, 0.04)
		await _real(0.34)
		fp.tocar(&"chao", 2.6, 0.04)
		fp.mirar(de_joelhos + _frente * 0.1 + Vector3.DOWN * 0.08, no_amuleto, 14.0, 14.0, 0.04)
		await _real(0.16)
		_golpe(g)
		await _real(0.36 if g < GOLPES - 1 else 0.9)
	await _real(0.8)


func _passo_4_braco() -> void:
	# o braço esquerdo começa a queimar, devagar; ele levanta e olha
	fp.tocar(&"defesa", 0.6, 0.5)
	await _real(0.6)
	_acender_braco()
	# o braço esquerdo, na pose de defesa, fica à esquerda e embaixo
	var lado := _frente.cross(Vector3.UP).normalized()
	var de_joelhos := _olho + Vector3.DOWN * 0.82 - _frente * 0.12
	fp.mirar(de_joelhos, de_joelhos + _frente * 1.0 - lado * 0.3 + Vector3.DOWN * 0.18, 1.0, 1.0, -0.06)
	await _real(5.0)


func _passo_5_pegar() -> void:
	fp.mirar(_olho + Vector3.DOWN * 0.82 - _frente * 0.12, _chao + _frente * 0.35, 1.6, 1.6)
	fp.tocar(&"chao", 1.0, 0.3)
	await _real(1.0)
	_na_mao = true
	fp.tocar(&"pistola_sacar", 0.8, 0.3)
	await _real(0.9)
	fp.mirar(_olho, _olho + _frente * 6.0, 1.2, 1.2)
	await _real(1.6)
	var escurece := create_tween().set_ignore_time_scale()
	escurece.tween_property(_preto, "color:a", 1.0, 1.8)
	await escurece.finished


func _terminar() -> void:
	Engine.time_scale = 1.0
	_na_mao = false
	Eventos.concluir(Eventos.CAP5_AMALDICOADO, false)
	mostrar_cartela = true
	# volta pra porta da igreja, já como o parasita
	GlobalEvents.voltando_da_igreja = true
	GlobalEvents.in_cutscene = false
	SaveManager.save_game(CENA_CIDADE)
	terminou.emit()
	LoadingScreen.load_scene(CENA_CIDADE)


# ============================================================ peças

func _criar_amuleto() -> void:
	_amuleto = Node3D.new()
	_amuleto.name = "amuleto_quebrando"
	cidade.add_child(_amuleto)
	var peca := (load(AuraDoAmuleto.MODELO_AMULETO) as PackedScene).instantiate() as Node3D
	_amuleto.add_child(peca)
	var caixa := AuraDoAmuleto._caixa(peca, Transform3D.IDENTITY)
	var maior := maxf(maxf(caixa.size.x, caixa.size.y), caixa.size.z) if caixa.has_volume() else 0.0
	var fator := TAMANHO_AMULETO / maior if maior > 0.0 else 0.04
	peca.scale = Vector3.ONE * fator
	peca.position = -caixa.get_center() * fator
	_aura = AuraDoAmuleto.vestir(_amuleto, true)
	_process(0.0)


func _process(_delta: float) -> void:
	if _na_mao and is_instance_valid(_amuleto) and _sk_dir:
		var osso := _sk_dir.find_bone("arma")
		if osso < 0:
			osso = _sk_dir.find_bone("mao")
		var xf := _sk_dir.global_transform * _sk_dir.get_bone_global_pose(osso)
		_amuleto.global_position = _amuleto.global_position.lerp(xf.origin, 0.6)
		_amuleto.global_basis = xf.basis.orthonormalized()


## Um golpe no amuleto: tremor, som, lascas, um pulso roxo — e a aura menor.
func _golpe(i: int) -> void:
	var forca := 1.0 + float(i) * 0.15
	fp.tremer(0.035 * forca, 0.35)
	_som(SOM_BATIDA, -1.0 + float(i), randf_range(0.7, 0.9))
	GlobalUtils.vibrate_controller(null, 0.6, 0.6, 0.18)
	fp.piscar(Color(0.55, 0.3, 1.0), 0.22, 0.02, 0.3)
	_lascas(6 + i * 2)
	if is_instance_valid(_aura):
		# a cada golpe ela encolhe; no fim fica uma brasa fraca, mas acesa
		var alvo := maxf(1.0 - 0.13 * float(i + 1), 0.3)
		create_tween().set_ignore_time_scale().tween_property(_aura, "scale", Vector3.ONE * alvo, 0.25)
		# a luz e o miolo leem `_forca` todo quadro
		create_tween().set_ignore_time_scale().tween_property(_aura, "_forca",
			maxf(float(_aura.get("_forca")) * 0.8, 0.28), 0.25)
	if is_instance_valid(_amuleto):
		# trinca: o corpo dele afunda e entorta um pouco a cada pancada
		_amuleto.rotate_object_local(Vector3.FORWARD, randf_range(-0.12, 0.12))
		_amuleto.scale = Vector3(1.0 + 0.03 * i, 1.0 - 0.05 * i, 1.0 + 0.03 * i)
	if i == GOLPES - 1:
		_som(SOM_RACHA, 0.0, 0.9)


func _lascas(quantas: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = quantas
	p.lifetime = 0.9
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var m := BoxMesh.new()
	m.size = Vector3(0.012, 0.004, 0.009)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.42, 0.18)
	mat.metallic = 0.8
	mat.emission_enabled = true
	mat.emission = Color(0.5, 0.25, 0.9)
	mat.emission_energy_multiplier = 0.6
	m.material = mat
	p.mesh = m
	cidade.add_child(p)
	p.global_position = _chao + Vector3.UP * 0.03
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


func _acender_braco() -> void:
	if _sk_esq == null:
		return
	var malha: MeshInstance3D = null
	for c in _sk_esq.get_children():
		if c is MeshInstance3D:
			malha = c
			break
	if malha == null:
		return
	var fogo = FOGO.instantiate()
	fogo.name = "fogo_braco"
	fogo.mask_skeleton = _sk_esq
	fogo.mask_bone_from = "antebraco"
	fogo.mask_bone_to = "mao"
	fogo.mask_radius = 0.07
	fogo.flame_scale = 0.4
	fogo.flame_opacity = 0.11
	fogo.light_energy = 0.7
	fogo.fade_in = 4.0
	malha.add_child(fogo)
	fogo.ignite(malha)
	var s := _som(SOM_FOGO, -30.0, 1.0)
	if s:
		create_tween().tween_property(s, "volume_db", -10.0, 4.0)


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
	_sons.append(a)
	return a


func _exit_tree() -> void:
	Engine.time_scale = 1.0
