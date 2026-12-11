extends "res://scripts/cutscenes/cutscene_cap1.gd"

## O SELO ROMPENDO (inferno 5, 2026-12-08). Uns 5 segundos de câmera:
##
##  1. de lado, o Maycow e o selo no quadro: o anel sobe girando cada vez mais
##     rápido, o sigilo incha de luz e a sala treme;
##  2. o selo estoura — clarão vermelho, cacos de pedra voando, a luz da sala
##     cai — e uma faísca de sangue sobe dele;
##  3. corte pro portão da nave: o sigilo do selo rompido acende em cima dele
##     (os três sigilos são o placar). No terceiro o portão sobe no mesmo
##     plano.
##
## Quem chama: `inferno_5.gd` (`_romper`). A cena só mexe nos nós do selo e do
## sigilo; o estado (rompido, contagem, portão) é do mapa, que espera
## `terminou`.

const Magia := preload("res://scripts/enemies/criaturas/criatura_magias.gd")
const SOM_ESTOURO := "res://assets/sounds/igreja/grito_transformacao.ogg"
const SOM_SIGILO := "res://assets/sounds/player/espaco_travel.mp3"
## O barulho do selo rompendo (2026-12-10: o usuário não ouvia nada — o grito
## grave sozinho sumia na música): a pedra racha enquanto o anel sobe e, no
## estouro, o véu quebrando por cima da explosão.
const SOM_RACHA := "res://assets/sounds/amuleto_quebrado/amuleto_racha.ogg"
const SOM_QUEBRA := "res://assets/sounds/criaturas/taran/veu_quebra.ogg"
const SOM_EXPLOSAO := "res://assets/sounds/common/explosao.mp3"

var selo: Node3D
var anel: Node3D
var mat_selo: StandardMaterial3D
var luz_selo: OmniLight3D
var mat_sigilo: StandardMaterial3D
var sigilo: Node3D
## O meio dos três sigilos (o plano do portão enquadra os três).
var centro_dos_sigilos := Vector3.ZERO
var cor: Color = Color(1.0, 0.12, 0.06)
var cor_apagada: Color = Color(0.18, 0.16, 0.16)
## O último selo: o portão abre no plano dele (`abrir_portao` é do mapa).
var ultimo := false
var abrir_portao: Callable


func rodar(dono: Node3D, jogador: CharacterBody3D) -> void:
	travar(dono, jogador, 55.0, "inferno")
	if filtro:
		filtro.ajustar("calor", 0.1)
		filtro.atmosfera(cam, "brasas", 40)
	await _o_selo()
	if vale():
		await _o_portao()
	_apagar_de_vez()
	encerrar(0.8)


# ============================================================ 1-2: o selo

func _o_selo() -> void:
	var c := selo.global_position
	var de_mim := player.global_position - c
	de_mim.y = 0.0
	de_mim = de_mim.normalized() if de_mim.length() > 0.1 else Vector3.BACK
	var lado := de_mim.cross(Vector3.UP).normalized()
	var alvo := c + Vector3.UP * 0.5
	var cam0 := c + de_mim * 3.6 + lado * 2.2 + Vector3.UP * 1.9
	var cam1 := c + de_mim * 2.7 + lado * 1.4 + Vector3.UP * 1.3
	plantar(cam0, alvo)
	foco(3.2, 6.0, 0.05)
	var anel_y := anel.position.y if is_instance_valid(anel) else 0.0
	var energia := mat_selo.emission_energy_multiplier if mat_selo else 3.0
	var luz0 := luz_selo.light_energy if is_instance_valid(luz_selo) else 2.2
	GlobalUtils.vibrate_controller(null, 0.25, 0.25, 1.4)
	_tocar(SOM_RACHA, 0.8, 2.0)
	# 1) o anel sobe e acelera, o sigilo incha de luz
	await fase(1.5, func(k: float) -> void:
		var e := suave(k)
		if is_instance_valid(anel):
			anel.position.y = anel_y + e * 0.55
			anel.rotate_y(get_process_delta_time() * (1.0 + e * e * 22.0))
			anel.scale = Vector3.ONE * (1.0 + sin(k * 40.0) * 0.03 * e)
		if mat_selo:
			mat_selo.emission_energy_multiplier = energia * (1.0 + e * 2.5)
		if is_instance_valid(luz_selo):
			luz_selo.light_energy = luz0 * (1.0 + e * 1.4)
		plantar(cam0.lerp(cam1, e), alvo + Vector3.UP * e * 0.25))
	if not vale():
		return
	# 2) estoura
	_tocar(SOM_ESTOURO, 0.7, 0.0)
	_tocar(SOM_QUEBRA, 1.0, 3.0)
	_tocar(SOM_EXPLOSAO, 0.85, -2.0)
	impacto(1.0, cor.lerp(Color.WHITE, 0.3), false)
	tremer(0.5, 0.9)
	GlobalUtils.vibrate_controller(null, 0.8, 0.7, 0.45)
	Magia.estouro(cena, c + Vector3.UP * 0.7, cor, Color(0.2, 0.0, 0.0, 0.0), 80, 2.6)
	_cacos(c + Vector3.UP * 0.6)
	var faisca := _faisca(c + Vector3.UP * 0.9)
	var t := create_tween().set_parallel(true)
	if is_instance_valid(anel):
		t.tween_property(anel, "scale", Vector3.ONE * 0.05, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	if mat_selo:
		t.tween_property(mat_selo, "albedo_color", cor_apagada, 1.0)
		t.tween_property(mat_selo, "emission_energy_multiplier", 0.0, 1.0)
	if is_instance_valid(luz_selo):
		t.tween_property(luz_selo, "light_energy", 0.0, 1.2)
	# a faísca sobe e a câmera acompanha um pouco
	await fase(1.3, func(k: float) -> void:
		var e := suave(k)
		if is_instance_valid(faisca):
			faisca.global_position = c + Vector3.UP * (0.9 + e * 4.5)
		plantar(cam1 - de_mim * e * 0.3, alvo.lerp(c + Vector3.UP * 3.5, e * 0.7)))


# ============================================================ 3: o portão

func _o_portao() -> void:
	if not is_instance_valid(sigilo):
		return
	await escurecer(1.0, 0.25)
	var s := sigilo.global_position
	var m := centro_dos_sigilos if centro_dos_sigilos != Vector3.ZERO else s
	# da nave (z maior), de baixo, os três sigilos e o portão no quadro
	var cam0 := m + Vector3(0.0, -3.2, 9.0)
	var cam1 := m + Vector3(0.0, -3.0, 7.2)
	plantar(cam0, m + Vector3.DOWN * 1.8)
	foco(0.0)
	await escurecer(0.0, 0.25)
	var faisca := _faisca(s + Vector3(0.0, 2.5, 0.4))
	await fase(0.7, func(k: float) -> void:
		var e := suave(k)
		if is_instance_valid(faisca):
			faisca.global_position = (s + Vector3(0.0, 2.5, 0.4)).lerp(s + Vector3(0.0, 0.0, 0.05), e)
		plantar(cam0.lerp(cam1, e * 0.4), m + Vector3.DOWN * 1.8))
	if is_instance_valid(faisca):
		faisca.queue_free()
	_tocar(SOM_SIGILO, 0.6, -2.0)
	clarao(0.35, 0.5)
	if is_instance_valid(filtro):
		filtro.clarao(cor, 0.3, 0.9)
	if mat_sigilo:
		create_tween().tween_property(mat_sigilo, "albedo_color", cor * 2.0, 0.5)
	var escala0 := sigilo.scale
	var pulso := create_tween()
	pulso.tween_property(sigilo, "scale", escala0 * 1.7, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pulso.tween_property(sigilo, "scale", escala0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if ultimo and abrir_portao.is_valid():
		await esperar(0.6)
		abrir_portao.call()
		tremer(0.6, 1.4)
		await fase(3.2, func(k: float) -> void:
			var e := suave(k)
			plantar(cam0.lerp(cam1, 0.4 + e * 0.6) + Vector3.UP * e * 0.6, m + Vector3.DOWN * (1.8 + e * 0.6)))
	else:
		await fase(1.6, func(k: float) -> void:
			plantar(cam0.lerp(cam1, 0.4 + suave(k) * 0.6), m + Vector3.DOWN * 1.8))
	await escurecer(1.0, 0.3)
	# de volta ao Maycow (a câmera do jogo entra no fade do encerrar)


## A cena caiu no meio (ou acabou): o selo fica apagado e o sigilo aceso de
## qualquer jeito — o mapa já contou o selo.
func _apagar_de_vez() -> void:
	if is_instance_valid(anel):
		anel.scale = Vector3.ONE * 0.05
		anel.visible = false
	if mat_selo:
		mat_selo.albedo_color = cor_apagada
		mat_selo.emission_energy_multiplier = 0.0
	if is_instance_valid(luz_selo):
		luz_selo.light_energy = 0.0
	if mat_sigilo:
		mat_sigilo.albedo_color = cor * 2.0
	if ultimo and abrir_portao.is_valid() and is_instance_valid(sigilo) and not _portao_chamado():
		abrir_portao.call()


func _portao_chamado() -> bool:
	return bool(cena.get("_portao_aberto")) if is_instance_valid(cena) else true


## Cacos de pedra escura do selo, voando pra fora e caindo.
func _cacos(de: Vector3) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.22, 0.08, 0.07)
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = 1.2
	for i in 14:
		var caco := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(randf_range(0.06, 0.16), randf_range(0.02, 0.05), randf_range(0.06, 0.14))
		caco.mesh = caixa
		caco.material_override = m
		caco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cena.add_child(caco)
		caco.global_position = de
		var ang := TAU * float(i) / 14.0 + randf_range(-0.2, 0.2)
		var vel := Vector3(cos(ang), 0.0, sin(ang)) * randf_range(2.0, 4.2) + Vector3.UP * randf_range(2.5, 4.5)
		var giro := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		var duracao := randf_range(0.8, 1.2)
		var tw := caco.create_tween()
		tw.tween_method(func(k: float) -> void:
			if not is_instance_valid(caco):
				return
			var tt := k * duracao
			var p := de + vel * tt + Vector3.DOWN * 4.9 * tt * tt
			caco.global_position = Vector3(p.x, maxf(p.y, de.y - 0.55), p.z)
			caco.rotation = giro * tt, 0.0, 1.0, duracao)
		tw.tween_property(caco, "scale", Vector3.ONE * 0.01, 0.6)
		tw.tween_callback(caco.queue_free)


## A faísca de sangue: a chama do amuleto, pequena e vermelha (sem luz — o
## limite de luzes do Mobile).
func _faisca(onde: Vector3) -> Node3D:
	var f = load("res://scripts/systems/aura_do_amuleto.gd").chama(0.1, cor, cor.lerp(Color.WHITE, 0.5))
	f.set("com_luz", false)
	cena.add_child(f)
	f.global_position = onde
	# o prazo mora na própria faísca: some com ela se ela sair antes
	var prazo: Tween = f.create_tween()
	prazo.tween_interval(6.0)
	prazo.tween_callback(f.queue_free)
	return f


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
