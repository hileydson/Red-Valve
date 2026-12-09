extends Node

## O AGARRÃO NA PORTA RED VALVE: a parte da cutscene da oficina (prólogo) em
## que o Maycow abre a porta e o Husk sai. Roda dentro da sub-cena
## `cutscene_sub_scene_portal_jimmy.tscn` (a porta, o redemoinho atrás, o Husk
## e a câmera de primeira pessoa) — o roteiro antigo dela (`open_dor`) não roda
## mais.
##
##  1. (2026-12-09) a mão do Maycow entra no quadro, pega na beirada da porta
##     e a PUXA devagar (a porta abre pro lado dele, na dobradiça da esquerda):
##     a tranca estala, a fresta abre rangendo e a luz do fogo vaza por ela.
##     Aberta uma fresta, o fogo de dentro cospe pra fora e escancara a porta
##     (`fogo_porta_red_valve.gd`); a mão sobe pra proteger o rosto e cai;
##  2. o Husk sai DE DENTRO do fogo, para no batente e ESTICA o braço: o
##     antebraço cresce até alcançar o pescoço do Maycow;
##  3. agarra — relâmpago, a câmera é puxada e erguida, tremendo, a tela pulsa
##     vermelho;
##  4. (2026-12-09) ele toma embalo e ARREMESSA o Maycow por cima do ombro pra
##     dentro do fogo da red valve: o Maycow voa de costas túnel adentro, vendo
##     o Husk ficar no batente, as labaredas passando, e a tela escurece
##     enquanto ele some no fogo. Sem as linhas roxas e sem o som da viagem
##     (`viagem_portal.gd`, `so_escurecer`): o preto leva ao inferno 2
##     (`cutscene_husk_inferno_2.gd`), e de lá a oficina volta no Maycow caindo
##     no chão.
##
## Os rigs não têm clipe de agarrar: o braço é `pose_apontada.gd`. As mãos do
## Maycow são as de primeira pessoa (`maos_fp.glb`, as mesmas da
## `player_cutscene_fp.tscn`), filhas da câmera da sub-cena.

const ViagemPortal := preload("res://scripts/systems/viagem_portal.gd")
const PoseApontada := preload("res://scripts/cutscenes/pose_apontada.gd")
const FogoPorta := preload("res://scripts/stages/prolog/fogo_porta_red_valve.gd")
const MAOS_FP := preload("res://assets/3d_model/player/hands/maos_fp/maos_fp.glb")
const PELE_MAOS := preload("res://assets/3d_model/player/hands/maos_fp/maos_fp_pele.tres")
const SOM_ESTOURO := "res://assets/sounds/common/explosao.mp3"
const SOM_FOGO := "res://assets/sounds/common/fire_cracling.mp3"
const SOM_TRANCA := "res://assets/sounds/igreja/destrancar_porta.ogg"
const INFERNO_2 := "res://scenes/stages/inferno_2/inferno_2.tscn"
## O Husk cru tem ~1,4 m; assim ele passa curvado pelo batente de 1,9 m.
const ESCALA_HUSK := 1.3
## Onde a porta fica aberta (as chaves do `open_dor` antigo: gira na dobradiça).
const PORTA_ABERTA_GIRO := Quaternion(0.0, -0.69020706, 0.0, 0.72361195)
const PORTA_ABERTA_POS := Vector3(-1.541, 0.0, 0.524)
## A dobradiça de verdade: a quina esquerda da FRENTE da folha (a porta de
## 1,25 m x 0,45 m tem o centro na origem e abre pro +Z, pro lado do Maycow).
const DOBRADICA := Vector3(-0.626, 0.0, 0.223)
## Quanto da volta inteira (`PORTA_ABERTA_GIRO`) ele abre puxando, antes de o
## fogo escancarar o resto.
const FRESTA := 0.5
## O passo que o Maycow dá pro lado da tranca enquanto puxa. A folha tem 45 cm
## de grossura (porta de cofre): de frente, a quina de trás dela tapa a fresta.
## Só de fora do batente (x > 0,63) a linha do olho passa pela fresta.
const PASSO_DO_LADO := 0.8
## Um ponto do fogo lá dentro, atrás da fresta: pra onde o olho vai enquanto ela abre.
const FOGO_DA_FRESTA := Vector3(0.35, 0.0, -0.8)
## Quanto leva a fresta abrindo na mão (devagar, mas sem arrastar a cena).
const DUR_FRESTA := 2.3
## O chão da sub-cena (a porta de 1,9 m tem o centro na origem).
const CHAO := -0.95
## Quanto o olho sobe pra ver a cara do Husk no batente (rad).
const OLHAR_PRA_CIMA := 0.3
## De onde o Husk sai (no fundo do fogo) e onde ele para (no batente).
const HUSK_FUNDO := -3.4
const HUSK_BATENTE := -0.35
## Pra onde o olho mira no giro (y local da sub-cena): o peito/pescoço do Husk.
## Na cabeça, de tão perto (0,4 m), o olho ficava virado quase pro teto.
const HUSK_CABECA := CHAO + 1.6
## O giro do arremesso: o embalo pra trás e o raio em que ele solta (perto do
## corpo, pra passar dentro do vão de 1,26 m).
const EMBALO := -0.5
const RAIO_SOLTA := 0.42
## Até onde ele voa túnel adentro (o túnel vai até z -6,5).
const VOO_ATE := -5.0
const DUR_VOO := 1.8
## Escala das mãos de primeira pessoa (a mesma do nó `Maos` da cena de 1ª pessoa).
const ESCALA_MAOS := 0.17

var oficina: Node
var sub: Node3D
var cam: Camera3D
var husk: Node3D
var pose
var porta: Node3D
var fogo
var _vermelho: ColorRect
var _preto: ColorRect
var maos: Node3D
var _animador_maos: AnimationPlayer


func rodar(dono: Node, sub_cena: Node3D) -> void:
	oficina = dono
	sub = sub_cena
	var ap := sub.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap:
		ap.stop()
	# o borrão da oficina fica zerado até o arremesso: antes disso ele só
	# apagava a porta abrindo e o Husk saindo
	var blur = oficina.get("motion_blur_mat")
	if blur:
		blur.set_shader_parameter("blur_strength", 0.0)
	cam = sub.get_node("Camera3D") as Camera3D
	porta = sub.get_node("portal_red_valve") as Node3D
	husk = sub.get_node("the-cobalt-husker") as Node3D
	# o redemoinho antigo atrás da porta dá lugar ao fogo
	var vortice := sub.get_node_or_null("VortexMagico") as Node3D
	if vortice:
		vortice.visible = false
	fogo = FogoPorta.new()
	fogo.name = "fogo_da_porta"
	sub.add_child(fogo)
	_preparar_husk()
	_preparar_tela()
	_preparar_maos()
	await _abrir_a_porta()
	if _cancelado():
		return
	await _husk_sai()
	if _cancelado():
		return
	await _estica_e_agarra()
	if _cancelado():
		return
	await _arremessa_no_fogo()


## O filtro de cinema da oficina (pode faltar: ai' os efeitos de tela somem e
## o resto segue igual).
func _filtro():
	var f = oficina.get("filtro") if is_instance_valid(oficina) else null
	return f if is_instance_valid(f) else null


func _cancelado() -> bool:
	return not is_inside_tree() or bool(oficina.get("cutscene_skipped"))


func _preparar_husk() -> void:
	var malha := husk.find_child("char1", true, false) as MeshInstance3D
	if malha:
		var i := malha.find_blend_shape_by_name("transparency")
		if i >= 0:
			malha.set_blend_shape_value(i, 0.0)
	husk.scale = Vector3.ONE * ESCALA_HUSK
	husk.position = Vector3(0.0, CHAO, HUSK_FUNDO)
	husk.rotation = Vector3.ZERO
	husk.visible = false
	var sk := husk.find_child("Skeleton3D", true, false) as Skeleton3D
	pose = PoseApontada.new()
	sk.add_child(pose)


func _preparar_tela() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 112
	add_child(camada)
	_vermelho = ColorRect.new()
	_vermelho.color = Color(0.55, 0.0, 0.02, 0.0)
	_vermelho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vermelho.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.add_child(_vermelho)
	# o escuro do arremesso (o fogo engolindo o Maycow)
	_preto = ColorRect.new()
	_preto.color = Color(0.0, 0.0, 0.0, 0.0)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada.add_child(_preto)


## As duas mãos de primeira pessoa, filhas da câmera. Nascem escondidas e fora
## do quadro (embaixo): o primeiro quadro de um esqueleto novo é a pose de
## descanso, a mão atravessada no meio da tela (ver `player_cutscene_fp.gd`).
func _preparar_maos() -> void:
	maos = Node3D.new()
	maos.name = "maos_do_maycow"
	maos.scale = Vector3.ONE * ESCALA_MAOS
	maos.position = Vector3(0.0, -0.45, 0.0)
	maos.visible = false
	cam.add_child(maos)
	var modelo := MAOS_FP.instantiate()
	maos.add_child(modelo)
	for nome in ["mao_esq", "mao_dir"]:
		var m := modelo.find_child(nome, true, false) as MeshInstance3D
		if m:
			m.set_surface_override_material(0, PELE_MAOS)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_animador_maos = modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _animador_maos:
		for nome in _animador_maos.get_animation_list():
			var anim := _animador_maos.get_animation(nome)
			anim.loop_mode = Animation.LOOP_LINEAR if nome in ["idle", "defesa", "agarrado", "queda"] else Animation.LOOP_NONE
	_maos_anim(&"idle", 0.0)
	_revelar_maos()


func _revelar_maos() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(maos):
		maos.visible = true


func _maos_anim(nome: StringName, mistura: float = 0.18, vel: float = 1.0) -> void:
	if _animador_maos and _animador_maos.has_animation(nome):
		_animador_maos.play(nome, mistura, vel)
		_animador_maos.advance(0.0)


## Só a mão direita (a que puxa a porta) ou as duas.
func _so_a_direita(so_direita: bool) -> void:
	var esq := maos.find_child("mao_esq", true, false) as Node3D
	if esq:
		esq.visible = not so_direita


func _mover_maos(ate: Vector3, dur: float, trans: Tween.TransitionType = Tween.TRANS_SINE) -> Tween:
	var t := create_tween()
	t.tween_property(maos, "position", ate, dur).set_trans(trans).set_ease(Tween.EASE_IN_OUT)
	return t


# ============================================================ 1) a porta

## A quina da frente da beirada livre (a da tranca), onde a mão pega.
func _beirada_da_porta() -> Vector3:
	return porta.transform * Vector3(0.626, 0.0, 0.223)


## A porta numa fração `f` da volta inteira, girando na dobradiça de verdade.
func _porta_na_dobradica(f: float) -> void:
	var ang := 2.0 * atan2(PORTA_ABERTA_GIRO.y, PORTA_ABERTA_GIRO.w) * f
	var giro := Basis(Vector3.UP, ang)
	porta.basis = giro
	porta.position = DOBRADICA + giro * (Vector3.ZERO - DOBRADICA)


func _abrir_a_porta() -> void:
	_so_a_direita(true)
	# a mão vem de baixo até a beirada da porta (à direita), já em pegada
	_maos_anim(&"defesa", 0.3)
	var olho0 := cam.rotation
	var mao_na_porta := Vector3(0.1, -0.02, -0.04)
	var ida := _mover_maos(mao_na_porta, 0.9)
	var vira := create_tween()
	vira.tween_property(cam, "rotation:y", olho0.y - 0.16, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await ida.finished
	if _cancelado():
		return
	# a tranca estala; um respiro antes de puxar
	_som(SOM_TRANCA, 0.8, 2.0)
	await _esperar(0.35)
	if _cancelado():
		return
	# PUXA devagar: a folha gira na dobradiça e vem pro lado dele. De frente a
	# própria folha tapava a fresta (ela abre PRA ele), então ele recua um passo
	# pra direita, pro lado da tranca, e o olho acompanha a beirada: a folha
	# passa por ele e o fogo aparece no vão
	_tocar("PortalRedValve", 0.7)
	fogo.acender(0.4, DUR_FRESTA)
	var filtro = _filtro()
	if filtro:
		filtro.ajustar("halation", 0.35, DUR_FRESTA)
		filtro.ajustar("luz_tint", Color(1.0, 0.8, 0.62), DUR_FRESTA)
	var p0 := cam.position
	var olhar0 := sub.to_local(cam.global_position - cam.global_basis.z * 1.2)
	await _fase(DUR_FRESTA, func(k: float) -> void:
		var e := smoothstep(0.0, 1.0, k)
		_porta_na_dobradica(FRESTA * e)
		cam.position = p0 + Vector3(PASSO_DO_LADO * e, 0.0, 0.24 * e)
		var alvo := _beirada_da_porta().lerp(FOGO_DA_FRESTA, 0.45)
		cam.look_at(sub.to_global(olhar0.lerp(alvo, smoothstep(0.0, 0.6, k))), Vector3.UP)
		# a mão segue a beirada na tela: até 3/4 da puxada ela anda pouco, depois a
		# folha passa pra esquerda do quadro mais depressa e a mão vai junto
		maos.position = mao_na_porta.lerp(Vector3(-0.02, -0.04, -0.02), smoothstep(0.0, 0.75, e)) \
			+ Vector3(-0.17, 0.0, 0.0) * smoothstep(0.7, 1.0, e)
		# o laranja da fresta esquenta a tela de leve
		_vermelho.color = Color(1.0, 0.45, 0.08, 0.07 * e))
	if _cancelado():
		return
	# o fogo escancara o resto: cospe pra fora e a tela estoura em laranja
	fogo.rajada()
	_som(SOM_ESTOURO, 0.55, 2.0)
	_som(SOM_FOGO, 0.8, 4.0)
	_vermelho.color = Color(1.0, 0.45, 0.08, 0.6)
	if filtro:
		# a porta cospe fogo na cara: a lente estoura laranja e o ar passa a
		# tremer de calor ate' o fim
		filtro.impacto(0.9, Color(1.0, 0.55, 0.2), true)
		filtro.ajustar("calor", 0.3, 0.8)
		filtro.ajustar("halation_cor", Color(1.0, 0.6, 0.32), 0.8)
	var clarao := create_tween()
	clarao.tween_property(_vermelho, "color", Color(0.55, 0.0, 0.02, 0.0), 0.7)
	var t := create_tween().set_parallel(true)
	t.tween_property(porta, "quaternion", PORTA_ABERTA_GIRO, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(porta, "position", PORTA_ABERTA_POS, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	GlobalUtils.vibrate_controller(null, 0.5, 0.4, 0.4)
	# as duas mãos sobem na frente do rosto contra o bafo, e depois caem
	_so_a_direita(false)
	_maos_anim(&"defesa", 0.12)
	_mover_maos(Vector3(0.0, 0.0, 0.0), 0.25, Tween.TRANS_QUAD)
	# o susto: o olho recua um palmo, tremendo com o bafo, e volta pro meio da
	# porta, olhando reto (é dali que o Husk é enquadrado)
	var p1 := cam.position
	var r1 := cam.rotation
	var p_volta := p0 + Vector3(0.0, 0.0, 0.2)
	await _fase(1.1, func(k: float) -> void:
		var e := smoothstep(0.0, 1.0, k)
		var bafo := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * 0.02 * (1.0 - k)
		cam.position = p1.lerp(p_volta, e) + bafo
		cam.rotation = Vector3(lerpf(r1.x, 0.0, e) - 0.02 * sin(k * PI), lerpf(r1.y, olho0.y, e), lerpf(r1.z, 0.0, e)))
	if _cancelado():
		return
	_mover_maos(Vector3(0.0, -0.45, 0.0), 0.6)
	# um instante de fogo puro no vão antes de ele aparecer
	await _esperar(0.5)


# ============================================================ 2) o Husk

func _husk_sai() -> void:
	husk.visible = true
	_animar("Running", 1.1)
	_tocar("Growl1")
	var filtro = _filtro()
	if filtro:
		filtro.tremer(0.3, 0.6)
	var de := husk.position
	var ate := Vector3(0.0, CHAO, HUSK_BATENTE)
	# atravessa as cortinas de fogo: primeiro é só um vulto lá no fundo
	var x0 := cam.rotation.x
	var p0 := cam.position
	await _fase(1.5, func(k: float) -> void:
		husk.position = de.lerp(ate, smoothstep(0.0, 1.0, k))
		# o olho sobe acompanhando o bicho, que é mais alto que a porta, e recua
		cam.rotation.x = lerpf(x0, OLHAR_PRA_CIMA, smoothstep(0.55, 1.0, k))
		cam.position = p0 + Vector3(0.0, 0.0, 0.1 * smoothstep(0.6, 1.0, k)))
	_animar("Walking", 0.0)


## O braço vai ao pescoço: o alvo é logo abaixo do olho. O antebraço estica o
## que faltar pra chegar.
func _alvo_pescoco() -> Vector3:
	return cam.global_position - cam.global_basis.y * 0.3 - cam.global_basis.z * 0.05


## Antes de pegar, a garra vem na cara: dentro do quadro, um palmo à frente do
## olho (no pescoço ela nunca apareceria).
func _alvo_rosto() -> Vector3:
	return cam.global_position - cam.global_basis.z * 0.32 - cam.global_basis.y * 0.08


func _esticar_ate(alvo: Vector3, peso: float) -> void:
	pose.mirar("braco", ["RightArm", "RightForeArm"], "RightHand", alvo, peso)
	var ombro: Vector3 = pose.osso_no_mundo("RightArm")
	var braco: float = pose.segmento("braco", 0)
	var ante := maxf(pose.segmento("braco", 1), 0.01)
	var precisa := clampf((ombro.distance_to(alvo) - braco) / ante, 1.0, 3.5)
	pose.esticar("braco", lerpf(1.0, precisa, peso))


func _estica_e_agarra() -> void:
	_tocar("Growl1", 0.8)
	# a garra vem na cara: as mãos sobem pra se defender
	_maos_anim(&"defesa", 0.2)
	_mover_maos(Vector3.ZERO, 0.4, Tween.TRANS_QUAD)
	await _fase(0.6, func(k: float) -> void:
		_esticar_ate(_alvo_rosto(), smoothstep(0.0, 1.0, k)))
	# AGARRA
	if oficina.has_method("_disparar_relampago_sub_scene"):
		oficina._disparar_relampago_sub_scene()
	_tocar("Pain")
	_maos_anim(&"agarrado", 0.15)
	GlobalUtils.vibrate_controller(null, 1.0, 0.9, 0.8)
	var filtro = _filtro()
	if filtro:
		filtro.impacto(1.0, Color(1.0, 0.2, 0.15), true)
		filtro.ajustar("saturation", 0.75, 0.5)
	var p0 := cam.position
	var p1 := p0 + Vector3(0.0, 0.38, -0.45)
	await _fase(1.0, func(k: float) -> void:
		var e := smoothstep(0.0, 0.35, k)
		var tremor := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * 0.03 * (1.0 - k * 0.5)
		cam.position = p0.lerp(p1, e) + tremor
		cam.rotation = Vector3(lerpf(OLHAR_PRA_CIMA, 0.05, e) + randf_range(-0.03, 0.03), 0.0, 0.22 * sin(k * 9.0) * (1.0 - k * 0.4))
		_vermelho.color.a = 0.32 * absf(sin(k * PI * 3.0))
		_esticar_ate(_alvo_rosto().lerp(_alvo_pescoco(), smoothstep(0.0, 0.3, k)), 1.0))


# ============================================================ 3) o arremesso

## O Maycow pendurado em volta do Husk: o bicho gira no lugar (`ang`) e o
## Maycow vai junto, a `raio` do corpo dele, sempre de frente pra cara dele.
func _no_giro(h: Vector3, ang: float, raio: float, altura: float, rolagem: float) -> void:
	husk.rotation.y = ang
	cam.position = Vector3(h.x + sin(ang) * raio, altura, h.z + cos(ang) * raio)
	var cabeca := Vector3(h.x, HUSK_CABECA, h.z)
	if cam.position.distance_to(cabeca) > 0.05:
		cam.look_at(sub.to_global(cabeca), Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, rolagem)
	_esticar_ate(_alvo_pescoco(), 1.0)


func _arremessa_no_fogo() -> void:
	var filtro = _filtro()
	var h := husk.position
	var altura := cam.position.y
	var raio0 := Vector2(cam.position.x - h.x, cam.position.z - h.z).length()
	# o embalo: ele recolhe o Maycow pro lado, rosnando, pra tomar impulso
	_tocar("Growl1", 0.7)
	if filtro:
		filtro.tremer(0.35, 0.5)
	await _fase(0.55, func(k: float) -> void:
		var e := smoothstep(0.0, 1.0, k)
		var tremor := randf_range(-0.02, 0.02)
		_no_giro(h, EMBALO * e, lerpf(raio0, raio0 * 0.85, e), altura + 0.1 * e + tremor, 0.12 * e))
	if _cancelado():
		return
	# o giro: ele vira de costas pro galpão levando o Maycow por cima do ombro,
	# rente ao corpo (passa dentro do vão), acelerando até soltar
	if oficina.has_method("_ativar_motion_blur"):
		oficina._ativar_motion_blur(true)
	var blur = oficina.get("motion_blur_mat")
	if blur:
		create_tween().tween_property(blur, "shader_parameter/blur_strength", 1.1, 0.4)
	if filtro:
		filtro.ajustar("borrao_radial", 0.6, 0.4)
	_som(SOM_FOGO, 1.2, 2.0)
	var r1 := raio0 * 0.85
	await _fase(0.42, func(k: float) -> void:
		var e := k * k
		_no_giro(h, lerpf(EMBALO, PI, e), lerpf(r1, RAIO_SOLTA, sqrt(e)), altura + 0.1 + 0.08 * sin(e * PI), lerpf(0.12, -0.25, e)))
	if _cancelado():
		return
	# SOLTA: o Maycow voa de costas túnel adentro, olhando o Husk ficar no
	# batente; as labaredas passam por ele e o fogo escurece tudo
	_tocar("Pain", 0.6)
	_tocar("Growl1", 0.55)
	_maos_anim(&"queda", 0.15)
	GlobalUtils.vibrate_controller(null, 0.9, 0.7, 0.6)
	if filtro:
		filtro.impacto(0.7, Color(1.0, 0.45, 0.15), true)
		filtro.ajustar("borrao_radial", 0.85, DUR_VOO)
		filtro.ajustar("aberration", 0.014, DUR_VOO)
	var c0 := cam.position
	var x0 := cam.rotation.x
	var z0 := cam.rotation.z
	var estado := {"viajou": false}
	await _fase(DUR_VOO, func(k: float) -> void:
		var e := 1.0 - (1.0 - k) * (1.0 - k)
		cam.position = Vector3(c0.x, c0.y + 0.18 * sin(k * PI) - 0.45 * k, lerpf(c0.z, VOO_ATE, e))
		# de costas: olha pro vão (o +Z), tombando pra trás e rodando no ar
		cam.rotation = Vector3(lerpf(x0, 0.55, e), PI, z0 + 1.7 * e + 0.06 * sin(k * 17.0))
		# a mão do Husk larga o pescoço
		_esticar_ate(_alvo_pescoco(), clampf(1.0 - k * 5.0, 0.0, 1.0))
		_vermelho.color = Color(1.0, 0.35, 0.05, 0.18 * (1.0 - k))
		_preto.color.a = smoothstep(0.15, 0.85, k)
		if not estado.viajou and k > 0.72 and not _cancelado():
			estado.viajou = true
			# já no preto: só a troca de cena, sem as linhas e sem o som da viagem
			ViagemPortal.viajar(get_tree(), INFERNO_2, "cutscene_oficina", 0.5, 2.2, true))


# ============================================================ peças

func _animar(clipe: String, vel: float) -> void:
	var ap := husk.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(clipe):
		ap.play(clipe, 0.15, vel, vel < 0.0)


func _tocar(no: String, tom: float = 1.0) -> void:
	var s := sub.get_node_or_null(no) as AudioStreamPlayer
	if s:
		s.pitch_scale = tom
		s.play()


func _som(caminho: String, tom: float, volume: float) -> void:
	var s := AudioStreamPlayer.new()
	s.stream = load(caminho)
	s.pitch_scale = tom
	s.volume_db = volume
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


func _fase(duracao: float, passo: Callable) -> void:
	var t := 0.0
	while t < duracao:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		if _cancelado():
			return
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		passo.call(clampf(t / duracao, 0.0, 1.0))


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, false).timeout
