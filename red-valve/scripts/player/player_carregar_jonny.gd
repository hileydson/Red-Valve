extends Node

## O Jonny depois da igreja (evento da Dona Nice): no colo do Maycow
## (`SaveManager.evento_dona_nice == 4`), da porta da igreja ate' o hospital
## pela cidade e dentro dele, ou deitado onde foi deixado (5).
##
## NO COLO ele so' ANDA e CORRE: o `player.carregando_jonny` trava mira, tiro,
## recarga, dash, lanterna, atalho e agarrao, e segura o passo no de quem
## carrega alguem. O corpo INTEIRO do Maycow sai da AnimationTree e toca os
## clipes da cutscene da igreja (`parado_carregando` / `correr_carregando`,
## biblioteca `maycow_clipes.tres`): e' a mesma pose do
## colo da cutscene, e pra mudar ela se mexe no clipe, nao aqui.
##
## O Jonny vai SOBRE AS DUAS MAOS (`AtorIgreja.alvo_nas_maos`, a mesma conta da
## cutscene). Pra mao e menino nunca se descolarem, o AnimationPlayer daqui
## roda em modo MANUAL: este script avanca o clipe e, no mesmo quadro, le' as
## maos e poe o Jonny nelas — sem depender da ordem dos `_process`.
##
## `ui_largar` (B no controle, G no teclado) poe o Jonny no chao (clipe
## `largar_jonny`). Deitado, ele vira um ponto no mapa (`ponto_no_mapa.gd`) e
## ganha o prompt "Pegar Jonny no colo": aceitando, o Maycow se encaixa atras
## dele e o ergue (`pegar_jonny`), e volta tudo pro colo. Onde ele ficou (e em
## que cena) vai pro save (estado 5).
##
## Quem cria este no' e' o `preparar`, chamado pelo hospital e pela stage_1.

signal largou
signal pegou
## O Jonny ficou na maca da cirurgia (Capítulo 2) — ver `deitar_na_maca`.
signal deitou

const ESTE := "res://scripts/player/player_carregar_jonny.gd"
const CENA_JONNY := "res://scenes/npcs/igreja/jonny.tscn"
const CENA_HOSPITAL := "res://scenes/stages/hospital/hospital.tscn"
const CENA_CIDADE := "res://scenes/stages/stage_1/stage_1.tscn"
const CLIPES_MAYCOW := "res://assets/3d_model/npc/igreja/maycow_clipes.tres"
const SUPORTE := "res://scripts/player/suporte_colo.gd"
const PONTO_NO_MAPA := "res://scripts/ui/ponto_no_mapa.gd"
const MODELO := "maycow_lopes_normal"
const ESQUELETO := "maycow_lopes_normal/Armature/Skeleton3D"
const MALHA := "maycow_lopes_normal/Armature/Skeleton3D/char1"

const PARADO := &"parado_carregando"
## Andando E correndo: o mesmo passo (o usuario gostou dele andando), so'
## que mais rapido na corrida.
const PASSO := &"correr_carregando"
const LARGAR := &"largar_jonny"
const PEGAR := &"pegar_jonny"
## Velocidade (m/s) em que o `correr_carregando` casa o passo com o chao
## (medida nos pes do clipe: passada curta, ~1,3 m/s). O clipe acompanha a
## rapidez de verdade, ate' este teto.
const PASSO_DO_CLIPE := 1.3
## Correndo (2,6 m/s) o pe' casaria com o chao so' a 2x, e as pernas giram
## rapido demais: a corrida fica nesse teto (o usuario pediu mais devagar).
const PASSADA_MAX := 1.05
## `largar_jonny` (3,2 s): as maos descem com o Jonny e chegam la' embaixo em
## ~1,6 s (medido nos ossos: 27 cm do chao, e ficam ate' 2,2 s). Ate' SOLTA ele
## vai NAS MAOS; dali ate' NO_CHAO assenta no chao, exatamente embaixo delas.
##
## O chao era um ponto fixo 72 cm a frente, e o Jonny ia pra la' desde o
## primeiro quadro: chegava no chao com as maos ainda a 67 cm de altura e
## terminava a 1 m delas — parecia flutuar pra longe do Maycow.
const DURACAO_LARGAR := 3.2
const SOLTA := 1.15
const NO_CHAO := 1.65
## `pegar_jonny` (3,3 s): as maos chegam nele em 1,7 s (debrucado), ele cola
## nelas ate' 2,3 s e sobe junto ate' o colo em 3,3 s — os tempos da cutscene
## da igreja.
const DURACAO_PEGAR := 3.3
const SAI_DO_CHAO := 1.7
const NAS_MAOS := 2.3
## Onde o Maycow fica pra pegar: atras do Jonny, de frente, a 62 cm — onde o
## duble para na cutscene da igreja. E quanto leva pra se encaixar ali.
const ATRAS_DO_JONNY := 0.62
const ENCAIXE := 0.35
## Ate' que distancia (no chao) aparece o "Pegar Jonny no colo".
const RAIO_PEGAR := 1.5
## Na maca (Capítulo 2) o tampo fica na altura do colo: o `largar_jonny` só
## começa a descer as mãos, o Jonny passa das mãos pro tampo entre
## MACA_SOLTA e MACA_NO_TAMPO, e em MACA_FIM o gesto para ali mesmo.
const MACA_SOLTA := 0.2
const MACA_NO_TAMPO := 0.85
const MACA_FIM := 1.05

var player: CharacterBody3D
var jonny: Node3D
## Comeca com o Jonny deitado no lugar do save (estado 5), e nao no colo.
var comecar_no_chao := false

var _modelo: Node3D
var _arvore: AnimationTree
var _ap: AnimationPlayer
var _suporte: Node3D
var _ponto: Node
## "colo", "chao", "largando", "pegando", "maca" (deitando na maca) e
## "entregue" (ficou na maca: daqui em diante o hospital cuida dele).
var _modo := ""
## 1 = Jonny nas maos, 0 = no `_base` (o chao). No meio, misturado.
var _peso_maos := 1.0
var _base := Transform3D.IDENTITY
## Largando: o giro do Jonny deitado e o ponto do chao embaixo das maos.
var _giro_largar := Basis.IDENTITY
var _chao_largar := Vector3.ZERO
## `_base` virou relativa as maos (pegando, depois que elas sairam do chao).
var _base_nas_maos := false
var _perto := false
## Dispositivo com que a dica de largar foi escrita: trocou, reescreve.
var _dica_no_controle := false


## O Jonny esta' nesta cena? No colo (4) ele vai aonde o Maycow for; deitado
## (5), so' na cena em que ficou (save antigo, sem cena: o hospital).
static func jonny_esta_em(cena: String) -> bool:
	match SaveManager.evento_dona_nice:
		4:
			return true
		5:
			var onde := SaveManager.jonny_deixado_em
			if onde.is_empty():
				onde = CENA_HOSPITAL
			return onde == cena and SaveManager.jonny_no_hospital.size() == 4
	return false


## Pendura este componente no jogador se o Jonny estiver nesta cena.
static func preparar(jogador: Node, cena: String) -> void:
	if jogador == null or not jonny_esta_em(cena):
		return
	var c: Node = load(ESTE).new()
	c.name = "CarregarJonny"
	c.comecar_no_chao = SaveManager.evento_dona_nice == 5
	jogador.add_child.call_deferred(c)


func _ready() -> void:
	player = get_parent()
	if not GlobalEvents.is_maycow_normal:
		return
	_modelo = player.get_node_or_null(MODELO) as Node3D
	var sk := player.get_node_or_null(ESQUELETO) as Skeleton3D
	var malha := player.get_node_or_null(MALHA) as Node3D
	if _modelo == null or sk == null or malha == null:
		push_warning("player_carregar_jonny: rig do Maycow normal nao encontrado")
		return
	_arvore = _modelo.get_node_or_null("AnimationTree") as AnimationTree
	_suporte = load(SUPORTE).new()
	_suporte.name = "SuporteColo"
	_suporte.esqueleto = sk
	malha.add_child(_suporte)
	_ap = AnimationPlayer.new()
	_ap.name = "AnimColo"
	_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_modelo.add_child(_ap)
	_ap.add_animation_library("", load(CLIPES_MAYCOW))

	jonny = load(CENA_JONNY).instantiate()
	jonny.clipe_inicial = &"deitado" if comecar_no_chao else &"no_colo"
	# o sangue da roupa vai junto (2026-12-05): na igreja o vermelho forte era
	# a POÇA (um Decal) pintando ele deitado, e sumia quando ele saía do chão
	jonny.sangue = 1.0
	player.get_parent().add_child(jonny)
	if comecar_no_chao and SaveManager.jonny_no_hospital.size() == 4:
		# o save guarda o lugar no chao (sem o assentar do corpo deitado)
		var p: Array = SaveManager.jonny_no_hospital
		jonny.global_transform = jonny.no_chao(Transform3D(Basis(Vector3.UP, p[3]),
			Vector3(p[0], p[1], p[2])))
		_no_chao()
	else:
		_no_colo()
		_mostrar_dica()


func _mostrar_dica() -> void:
	_dica_no_controle = GlobalEvents.usando_controle
	var chave := "AVISO_LARGAR_JONNY_CONTROLE" if _dica_no_controle \
		else "AVISO_LARGAR_JONNY_TECLADO"
	GlobalUtils.show_center_message("largar_jonny", tr(chave), 16)


## O CORACAO (2026-12-04): com o Jonny no colo, o tempo todo, um coracao
## batendo baixo — o do Maycow, com pressa. Para quando ele larga o menino.
const SOM_CORACAO := "res://assets/sounds/igreja/batimento_rapido.ogg"
const CORACAO_DB := -9.0
var _coracao: AudioStreamPlayer


func _bater_coracao() -> void:
	var batendo: bool = is_instance_valid(player) and player.carregando_jonny \
		and not GlobalEvents.in_cutscene and not GlobalUtils.in_cinematic_cutscene
	if batendo and _coracao == null:
		var stream = load(SOM_CORACAO)
		if stream == null:
			return
		if "loop" in stream:
			stream.loop = true
		_coracao = AudioStreamPlayer.new()
		_coracao.name = "CoracaoComJonny"
		_coracao.stream = stream
		_coracao.volume_db = -40.0
		add_child(_coracao)
		_coracao.play()
		create_tween().tween_property(_coracao, "volume_db", CORACAO_DB, 1.2)
	elif not batendo and _coracao != null:
		var velho := _coracao
		_coracao = null
		var tw := create_tween()
		tw.tween_property(velho, "volume_db", -40.0, 1.0)
		tw.tween_callback(velho.queue_free)


func _process(delta: float) -> void:
	_bater_coracao()
	if _ap == null or _modo == "" or _modo == "entregue":
		return
	if _modo == "chao":
		_checar_perto()
		return
	# todo quadro, e nao uma vez: os componentes das armas nascem depois deste
	# no' (o player os cria no proprio _ready, um quadro adiante)
	_suspender_armas(true)
	if _modo == "colo":
		_escolher_passo()
		# a dica fica na tela o trajeto todo: largou o teclado e pegou o
		# controle no meio do caminho, ela tem que trocar junto
		if GlobalEvents.usando_controle != _dica_no_controle \
				and GlobalUtils.active_messages.has("largar_jonny"):
			_mostrar_dica()
	_ap.advance(delta)
	_jonny_nas_maos()
	if _modo == "colo" and not GlobalEvents.in_cutscene and not GlobalEvents.acoes_bloqueadas() \
			and Input.is_action_just_pressed("ui_largar") and player.is_on_floor():
		_largar()


# ==============================================================================
# NO COLO
# ==============================================================================
func _no_colo() -> void:
	player.carregando_jonny = true
	_suspender_armas(true)
	_corpo_nos_clipes(true)
	_ap.speed_scale = 1.0
	_ap.play(PARADO, 0.3)
	jonny.tocar(&"no_colo", 0.3)
	_peso_maos = 1.0
	_modo = "colo"


## Parado, andando ou correndo, no ritmo do chao. De costas o passo roda ao
## contrario.
func _escolher_passo() -> void:
	var v := Vector3(player.velocity.x, 0.0, player.velocity.z)
	var rapidez := v.length()
	var clipe := PASSO if rapidez > 0.15 else PARADO
	if _ap.current_animation != String(clipe):
		_ap.play(clipe, 0.3)
	if clipe == PASSO:
		var de_costas := v.dot(-player.global_basis.z) < -0.3 * rapidez
		_ap.speed_scale = clampf(rapidez / PASSO_DO_CLIPE, 0.6, PASSADA_MAX) * (-1.0 if de_costas else 1.0)
	else:
		_ap.speed_scale = 1.0


func _jonny_nas_maos() -> void:
	var alvo: Transform3D = jonny.alvo_nas_maos(_suporte)
	# Largando, o chao de destino e' o que esta' embaixo das maos AGORA — ate'
	# ele encostar (peso 0), quando fica onde estiver.
	if _modo == "largando" and _peso_maos > 0.0:
		_chao_largar = _chao_em(alvo.origin)
		_base = jonny.no_chao(Transform3D(_giro_largar, _chao_largar))
	# Pegando, ele sobe JUNTO com as maos desde o instante em que elas saem do
	# chao (como estava encostado nelas) e vai se acomodando no colo — como o
	# `seguir_peso` do AtorIgreja na cutscene.
	if _modo == "pegando" and _peso_maos > 0.0 and not _base_nas_maos:
		_base = alvo.affine_inverse() * _base
		_base_nas_maos = true
	var base := alvo * _base if _base_nas_maos else _base
	jonny.global_transform = alvo if _peso_maos >= 1.0 else base.interpolate_with(alvo, _peso_maos)


## A AnimationTree e o colo nao dividem o esqueleto: com o Jonny nos bracos o
## corpo todo e' dos clipes daqui.
func _corpo_nos_clipes(sim: bool) -> void:
	if _arvore:
		_arvore.active = not sim
	if not sim:
		_ap.stop()


func _suspender_armas(sim: bool) -> void:
	for caminho in ["PlayerGunHold", "PlayerMk3Hold", "PlayerShotgunHold", "PlayerGranolaHold"]:
		var h := player.get_node_or_null(ESQUELETO + "/" + caminho)
		if h and "suspensa" in h:
			h.suspensa = sim


# ==============================================================================
# LARGAR
# ==============================================================================
func _largar() -> void:
	_modo = "largando"
	GlobalUtils.hide_center_message("largar_jonny")
	player.cutscene_set_player_control(false)
	player.velocity = Vector3.ZERO

	# deitado atravessado na frente dele, no chao embaixo das maos (o ponto
	# acompanha as maos ate' ele encostar — ver `_jonny_nas_maos`)
	var frente := (_suporte.global_basis.z * Vector3(1, 0, 1)).normalized()
	_giro_largar = Basis.looking_at(-frente, Vector3.UP) * Basis(Vector3.UP, deg_to_rad(90.0))
	_chao_largar = _chao_em(jonny.alvo_nas_maos(_suporte).origin)
	_base = jonny.no_chao(Transform3D(_giro_largar, _chao_largar))
	_base_nas_maos = false
	_peso_maos = 1.0
	_ap.speed_scale = 1.0
	_ap.play(LARGAR, 0.2)
	jonny.tocar(&"sendo_largado", 0.2)
	var t := create_tween()
	t.tween_interval(SOLTA)
	t.tween_property(self, "_peso_maos", 0.0, NO_CHAO - SOLTA).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(DURACAO_LARGAR, false).timeout

	jonny.global_transform = _base
	jonny.tocar(&"deitado", 0.4)
	_corpo_nos_clipes(false)
	_suspender_armas(false)
	player.carregando_jonny = false
	player.cutscene_set_player_control(true)
	SaveManager.evento_dona_nice = 5
	SaveManager.jonny_no_hospital = [_chao_largar.x, _chao_largar.y, _chao_largar.z, _giro_largar.get_euler().y]
	SaveManager.jonny_deixado_em = get_tree().current_scene.scene_file_path
	_gravar()
	_no_chao()
	largou.emit()


## Na cidade o save guarda tambem onde o Maycow esta': carregar volta do lado
## do Jonny, e nao no comeco do capitulo, do outro lado do mapa.
func _gravar() -> void:
	if get_tree().current_scene.scene_file_path == CENA_CIDADE:
		SaveManager.save_player_position(player.global_position, player.global_rotation.y)
	else:
		SaveManager.save_game()


func _chao_em(p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 3.0)
	q.collision_mask = 2
	q.exclude = [player.get_rid()]
	var r := player.get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return Vector3(p.x, player.global_position.y - 1.0, p.z)
	return r["position"]


# ==============================================================================
# NA MACA (Capítulo 2)
# ==============================================================================

## Deita o Jonny no tampo da maca (`tampo` = o meio dele, na superfície) com o
## Maycow virado pra `de_frente_para` (giro do corpo). Ele fica lá de vez: o
## estado vai pra 6 e o Jonny sai do colo — quem cuida dele daqui em diante é
## o hospital. O corpo do Maycow fica PARADO no fim do gesto até alguém
## chamar `soltar_corpo` (a cena da transformação corta antes).
func deitar_na_maca(tampo: Vector3, de_frente_para: float) -> void:
	_modo = "maca"
	GlobalUtils.hide_center_message("largar_jonny")
	player.cutscene_set_player_control(false)
	player.velocity = Vector3.ZERO
	var giro_ini := player.rotation.y
	var vira := create_tween()
	vira.tween_method(func(k: float): player.rotation.y = lerp_angle(giro_ini, de_frente_para, k),
		0.0, 1.0, ENCAIXE).set_trans(Tween.TRANS_SINE)
	await vira.finished

	# atravessado na frente dele, como no chao
	var frente := (_suporte.global_basis.z * Vector3(1, 0, 1)).normalized()
	_giro_largar = Basis.looking_at(-frente, Vector3.UP) * Basis(Vector3.UP, deg_to_rad(90.0))
	_chao_largar = tampo
	_base = jonny.no_chao(Transform3D(_giro_largar, tampo))
	_base_nas_maos = false
	_peso_maos = 1.0
	_ap.speed_scale = 1.0
	_ap.play(LARGAR, 0.2)
	jonny.tocar(&"sendo_largado", 0.2)
	var t := create_tween()
	t.tween_interval(MACA_SOLTA)
	t.tween_property(self, "_peso_maos", 0.0, MACA_NO_TAMPO - MACA_SOLTA).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(MACA_FIM, false).timeout

	jonny.global_transform = _base
	jonny.tocar(&"deitado", 0.4)
	_modo = "entregue"
	player.carregando_jonny = false
	SaveManager.evento_dona_nice = 6
	# o lugar dele na maca (sem o assentar do corpo deitado, como no chao):
	# o hospital o deita de novo ali a cada visita
	SaveManager.jonny_no_hospital = [tampo.x, tampo.y, tampo.z, _giro_largar.get_euler().y]
	SaveManager.jonny_deixado_em = CENA_HOSPITAL
	deitou.emit()


## O mesmo fim do `deitar_na_maca`, SEM o gesto (2026-12-05: a cena corta
## direto pro Jonny já deitado): ele vai pro tampo na hora, e o resto (save,
## estado 6, `deitou`) é igual.
func deitar_na_maca_ja(tampo: Vector3, de_frente_para: float) -> void:
	_modo = "maca"
	GlobalUtils.hide_center_message("largar_jonny")
	player.cutscene_set_player_control(false)
	player.velocity = Vector3.ZERO
	player.rotation.y = de_frente_para
	var frente := (_suporte.global_basis.z * Vector3(1, 0, 1)).normalized()
	_giro_largar = Basis.looking_at(-frente, Vector3.UP) * Basis(Vector3.UP, deg_to_rad(90.0))
	_chao_largar = tampo
	_base = jonny.no_chao(Transform3D(_giro_largar, tampo))
	_base_nas_maos = false
	_peso_maos = 0.0
	jonny.global_transform = _base
	jonny.tocar(&"deitado", 0.0)
	_modo = "entregue"
	player.carregando_jonny = false
	SaveManager.evento_dona_nice = 6
	SaveManager.jonny_no_hospital = [tampo.x, tampo.y, tampo.z, _giro_largar.get_euler().y]
	SaveManager.jonny_deixado_em = CENA_HOSPITAL
	deitou.emit()


## Devolve o corpo do Maycow à AnimationTree (e as armas) depois da maca. O
## controle volta com o fim da cena de quem chamou.
func soltar_corpo() -> void:
	if _ap == null:
		return
	_corpo_nos_clipes(false)
	_suspender_armas(false)


# ==============================================================================
# NO CHAO
# ==============================================================================
func _no_chao() -> void:
	_modo = "chao"
	_perto = false
	_ponto = load(PONTO_NO_MAPA).new()
	_ponto.name = "ponto_no_mapa"
	_ponto.chave = "MAP_POI_JONNY"
	_ponto.tipo = "pessoa"
	jonny.add_child(_ponto)


func _checar_perto() -> void:
	var d := jonny.global_position - player.global_position
	var perto := Vector2(d.x, d.z).length() < RAIO_PEGAR and absf(d.y) < 1.8 \
		and not GlobalEvents.in_cutscene and not get_tree().paused
	if perto != _perto:
		_perto = perto
		if perto:
			GlobalUtils.show_center_message("pegar_jonny", tr("PROMPT_PICK_JONNY_UP"), 18)
		else:
			GlobalUtils.hide_center_message("pegar_jonny")
	if perto and Input.is_action_just_pressed("ui_accept") and player.is_on_floor():
		_pegar()


# ==============================================================================
# PEGAR DE VOLTA
# ==============================================================================
func _pegar() -> void:
	_modo = "pegando"
	_perto = false
	GlobalUtils.hide_center_message("pegar_jonny")
	if is_instance_valid(_ponto):
		_ponto.queue_free()
	player.cutscene_set_player_control(false)
	player.velocity = Vector3.ZERO
	player.carregando_jonny = true
	_suspender_armas(true)
	_base = jonny.global_transform
	_base_nas_maos = false
	_peso_maos = 0.0

	# Encaixa atras dele, de frente, como o duble na cutscene: o Jonny deitado
	# e' o colo girado 90 graus, entao a frente de quem pega sai do giro dele.
	var colo := jonny.global_basis.orthonormalized() * Basis(Vector3.UP, deg_to_rad(-90.0))
	var frente := (colo.z * Vector3(1, 0, 1)).normalized()
	var giro_alvo := atan2(-frente.x, -frente.z)
	# o corpo que se ve' nao fica na origem do player: o desvio gira junto
	var desvio := player.global_basis.inverse() * (_modelo.global_position - player.global_position)
	desvio.y = 0.0
	var corpo := jonny.global_position - frente * ATRAS_DO_JONNY
	var pos_alvo := corpo - Basis(Vector3.UP, giro_alvo) * desvio
	pos_alvo.y = player.global_position.y
	var giro_ini := player.rotation.y
	var t := create_tween().set_parallel(true)
	t.tween_property(player, "global_position", pos_alvo, ENCAIXE) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(func(k: float): player.rotation.y = lerp_angle(giro_ini, giro_alvo, k),
		0.0, 1.0, ENCAIXE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished

	_corpo_nos_clipes(true)
	_ap.speed_scale = 1.0
	_ap.play(PEGAR, 0.25)
	jonny.tocar(&"sendo_erguido", 0.3)
	var ergue := create_tween()
	ergue.tween_interval(SAI_DO_CHAO)
	ergue.tween_property(self, "_peso_maos", 1.0, NAS_MAOS - SAI_DO_CHAO) \
		.set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(DURACAO_PEGAR, false).timeout

	SaveManager.evento_dona_nice = 4
	_gravar()
	_no_colo()
	player.cutscene_set_player_control(true)
	_mostrar_dica()
	pegou.emit()
