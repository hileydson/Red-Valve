@tool
extends Node3D

signal recarga_evento(evento: String)
signal cogblade_evento(evento: String)

## PRIMEIRA PESSOA. A cena e a fonte de verdade: nao instancia armas escondidas,
## nao muda enquadramento em codigo. Edite Armas, as pegadas e o AnimationPlayer.
## Os controles usam metros e eixos de camera (-Z para frente, +Y para cima).
## O rig importado fica isolado em Malhas; so este adaptador converte seus ossos.

@export_group("Previa no editor")
@export var arma_previa := "shotgun":
	set(valor):
		arma_previa = valor
		if is_inside_tree() and Engine.is_editor_hint():
			_prever()
@export_enum("idle", "tiro", "recarga", "guardar", "sacar", "ataque_1", "ataque_2", "ataque_3", "ataque_4", "defesa", "impacto_defesa") var acao_previa := "idle":
	set(valor):
		acao_previa = valor
		if is_inside_tree() and Engine.is_editor_hint():
			_prever()
@export_range(0.0, 1.0, 0.001) var instante_previa := 0.0:
	set(valor):
		instante_previa = valor
		if is_inside_tree() and Engine.is_editor_hint():
			_prever()

## Anime de 1 (mao na telha da shotgun) a 0 (mao livre para recarregar).
@export_range(0.0, 1.0) var apoio_esquerdo := 1.0
@export_range(0.0, 1.0) var pressao_gatilho := 0.0
## Acompanha o ControleRecargaEsquerdo da arma, preservando o encaixe ao girar seu no.
@export_range(0.0, 1.0) var mao_esquerda_na_recarga := 0.0
@export_group("Entrada dos antebracos (metros)")
@export var cotovelo_direito := Vector3(0.30, -0.55, 0.12)
@export var cotovelo_esquerdo := Vector3(-0.32, -0.55, 0.12)
@export_group("Entrada dos antebracos / Cogblade")
@export var cotovelo_cogblade_direito := Vector3(0.38, -0.70, 0.08)
@export var cotovelo_cogblade_esquerdo := Vector3(-0.38, -0.70, 0.08)

var _animador: AnimationPlayer
var _dir: Skeleton3D
var _esq: Skeleton3D
var _armas := {}
var _na_mao := ""
var _trocando := false
var _recarregando := false
var _player: Node
var _mao_magica: Node3D
var _malha_magica: MeshInstance3D
var _peso_magia := 0.0
var _geracao_troca := 0
var _modo_previa := false
## FINALIZACAO (player_finalizacao.gd): enquanto ligada, a cogblade aparece na
## mao direita e quem move o `Movimento` dela e a mao esquerda e' o componente,
## quadro a quadro. Os clipes param; o rig so' converte as pegadas em ossos.
var _finalizando := false
var finalizacao_esq := Transform3D()
var finalizacao_dedos_esq := {}
var finalizacao_aberturas_esq := {}

func _ready() -> void:
	process_priority = 10 # Depois do AnimationPlayer e do movimento do jogador.
	_animador = get_node_or_null("AnimationPlayer")
	_animador.animation_finished.connect(_ao_terminar_clipe)
	_dir = get_node_or_null("Malhas/Armature_dir/Skeleton3D")
	_esq = get_node_or_null("Malhas/Armature/Skeleton3D")
	for arma in $Armas.get_children():
		if "item_id" in arma:
			_armas[arma.item_id] = arma
	if Engine.is_editor_hint():
		notify_property_list_changed()
		_prever()
		return
	var camera := get_parent().get_parent()
	_modo_previa = not camera is Camera3D
	if _modo_previa:
		_prever()
		var olho := get_parent().get_node_or_null("PreviaDaTela") as Camera3D
		if olho != null:
			olho.make_current()
			var ambiente := Environment.new()
			ambiente.background_mode = Environment.BG_COLOR
			ambiente.background_color = Color(0.10,0.12,0.15)
			ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			ambiente.ambient_light_energy = 0.8
			olho.environment = ambiente
			var luz := DirectionalLight3D.new()
			luz.rotation_degrees = Vector3(-35,-35,0)
			luz.light_energy = 1.5
			get_parent().add_child.call_deferred(luz)
		return
	if camera != null:
		_player = camera.get_parent()
		_mao_magica = camera.get_node_or_null("hand_with_magic")
		if _mao_magica != null:
			_malha_magica = _mao_magica.get_node_or_null("hand_magic/Armature/Skeleton3D/mao_esq")
	# A camera de autoria tem a mesma origem da camera real, sem inversoes.
	var previa := get_parent().get_node_or_null("PreviaDaTela") as Camera3D
	if previa != null:
		previa.current = false
	_mostrar_arma("")

func _process(delta: float) -> void:
	if _animador == null or _dir == null:
		return
	if Engine.is_editor_hint():
		# Tambem reconhece a animacao escolhida no painel Animation.
		for item in _armas:
			if String(_animador.assigned_animation).begins_with(_armas[item].prefixo + "_"):
				if _na_mao != item:
					_na_mao = item
					_mostrar_arma(item)
				break
	elif _finalizando:
		_armas["cogblade"].visible = true
		for sk in [_dir, _esq]:
			sk.get_child(0).visible = true
		if _malha_magica != null:
			_malha_magica.visible = false
		_atualizar_pose_finalizacao()
		return
	else:
		var quer := arma_previa if _modo_previa else _arma_equipada()
		if quer != _na_mao and not _trocando:
			_trocar_para(quer)
		if not _trocando and not _animador.is_playing() and _na_mao != "" and not _defesa_cogblade():
			_recarregando = false
			_animador.play(_clipe(_na_mao, "idle"), 0.10)
		_atualizar_mao_magica(delta)
		if _na_mao == "cogblade":
			var poder: bool = is_instance_valid(_player) and (_player.is_using_ultimate or _player.is_magic_attacking)
			for item in _armas:
				_armas[item].visible = item == "cogblade" and not poder
			for sk in [_dir, _esq]:
				sk.get_child(0).visible = not poder
	_atualizar_pose()

func _prever() -> void:
	if _animador == null or not _armas.has(arma_previa):
		return
	_na_mao = arma_previa
	var nome := _clipe(arma_previa, acao_previa)
	if _animador.has_animation(nome):
		_animador.play(nome)
		_animador.seek(_animador.get_animation(nome).length * instante_previa, true)
		_animador.pause()
	_mostrar_arma(arma_previa)
	_atualizar_pose()

func _arma_equipada() -> String:
	if SaveManager.cogblade_como_arma() and not GlobalEvents.is_maycow_normal:
		return "cogblade"
	for item in _armas:
		if item != "cogblade" and SaveManager.is_equipped(item):
			return item
	return ""

func _clipe(item: String, acao: String) -> String:
	return _armas[item].prefixo + "_" + acao

func _mostrar_arma(item: String) -> void:
	for chave in _armas:
		_armas[chave].visible = chave == item
	for caminho in ["Malhas/Armature/Skeleton3D/mao_esq", "Malhas/Armature_dir/Skeleton3D/mao_dir"]:
		var malha := get_node_or_null(caminho) as MeshInstance3D
		if malha != null:
			malha.visible = item != ""

func _trocar_para(nova: String) -> void:
	_trocando = true
	if _recarregando:
		_recarregando = false
		recarga_evento.emit("cancelada")
	_geracao_troca += 1
	var geracao := _geracao_troca
	if _na_mao != "" and _animador.has_animation(_clipe(_na_mao, "guardar")):
		_animador.play(_clipe(_na_mao, "guardar"), 0.06)
		await get_tree().create_timer(_animador.current_animation_length).timeout
	if geracao != _geracao_troca or not is_inside_tree():
		return
	_na_mao = nova
	_mostrar_arma(nova)
	if nova != "" and _animador.has_animation(_clipe(nova, "sacar")):
		_animador.play(_clipe(nova, "sacar"))
		await get_tree().create_timer(_animador.current_animation_length).timeout
	if geracao == _geracao_troca:
		_trocando = false

func _atualizar_pose() -> void:
	if not _armas.has(_na_mao) or _esq == null:
		return
	var arma: Node3D = _armas[_na_mao]
	var direita: Node3D = arma.get_node("Movimento/PegadaDireita")
	var esquerda: Node3D = $AjusteEsquerdo/ControleEsquerdo
	var alvo_esq := esquerda.global_transform
	var dedos_esq: Dictionary = esquerda.dedos()
	var aberturas_esq: Dictionary = esquerda.aberturas()
	# Durante o reload do @tool, uma propriedade exportada pode ficar nula por um frame.
	var torcao_controle = esquerda.get("torcao_antebraco")
	var alinhamento_esq := 0.0
	var limite_esq := 180.0
	var torcao_esq: float = torcao_controle if torcao_controle != null else 0.0
	var controle_recarga := arma.get_node_or_null("ControleRecargaEsquerdo") as Node3D
	if controle_recarga != null and mao_esquerda_na_recarga > 0.0:
		alvo_esq = alvo_esq.interpolate_with(controle_recarga.global_transform, mao_esquerda_na_recarga)
		var torcao_recarga = controle_recarga.get("torcao_antebraco")
		torcao_esq = lerpf(torcao_esq, torcao_recarga if torcao_recarga != null else 0.0, mao_esquerda_na_recarga)
		for dedo in dedos_esq:
			dedos_esq[dedo] = (dedos_esq[dedo] as Vector3).lerp(controle_recarga.dedos()[dedo], mao_esquerda_na_recarga)
			aberturas_esq[dedo] = lerpf(aberturas_esq[dedo], controle_recarga.aberturas()[dedo], mao_esquerda_na_recarga)
	if arma.usa_apoio:
		var apoio: Node3D = arma.get_node("Movimento/Articulacao/ApoioEsquerdo")
		alinhamento_esq = float(apoio.get("alinhamento_antebraco") if apoio.get("alinhamento_antebraco") != null else 0.0)
		limite_esq = float(apoio.get("limite_flexao_pulso") if apoio.get("limite_flexao_pulso") != null else 180.0)
		var peso_apoio := 1.0 if _na_mao == "cogblade" else apoio_esquerdo
		alvo_esq = alvo_esq.interpolate_with(apoio.global_transform, peso_apoio)
		var torcao_apoio = apoio.get("torcao_antebraco")
		torcao_esq = lerpf(torcao_esq, torcao_apoio if torcao_apoio != null else 0.0, peso_apoio)
		for dedo in dedos_esq:
			dedos_esq[dedo] = (dedos_esq[dedo] as Vector3).lerp(apoio.dedos()[dedo], peso_apoio)
			aberturas_esq[dedo] = lerpf(aberturas_esq[dedo], apoio.aberturas()[dedo], peso_apoio)
	var dedos_dir: Dictionary = direita.dedos()
	dedos_dir["indicador"] += Vector3(10,10,5) * (0.0 if _na_mao == "cogblade" else pressao_gatilho)
	var entrada_dir := cotovelo_cogblade_direito if _na_mao == "cogblade" else cotovelo_direito
	var entrada_esq := cotovelo_cogblade_esquerdo if _na_mao == "cogblade" else cotovelo_esquerdo
	var avanco_dir := float(direita.get("avanco_indicador") if direita.get("avanco_indicador") != null else 0.0)
	var alinhamento_dir := float(direita.get("alinhamento_antebraco") if direita.get("alinhamento_antebraco") != null else 0.0)
	var limite_dir := float(direita.get("limite_flexao_pulso") if direita.get("limite_flexao_pulso") != null else 180.0)
	_aplicar_mao(_dir, direita.global_transform, dedos_dir, direita.aberturas(), entrada_dir, true, 0.0, avanco_dir, alinhamento_dir, limite_dir)
	_aplicar_mao(_esq, alvo_esq, dedos_esq, aberturas_esq, entrada_esq, false, torcao_esq, 0.0, alinhamento_esq, limite_esq)
	for nome in ["fire", "faisca"]:
		var efeito := get_parent().get_node_or_null(nome) as Node3D
		if efeito != null:
			efeito.global_position = boca_do_cano()
	if not Engine.is_editor_hint() and _peso_magia > 0.0 and _na_mao != "cogblade":
		_copiar_gesto_magico()

## Converte um controle do pulso em pose do rig; sem escalar os ossos.
func _aplicar_mao(sk: Skeleton3D, alvo: Transform3D, dedos: Dictionary,
		aberturas: Dictionary, cotovelo: Vector3, direita: bool, torcao := 0.0, avanco_indicador := 0.0,
		alinhamento := 0.0, limite_flexao := 180.0) -> void:
	var local := sk.global_transform.affine_inverse() * alvo
	var y := -local.basis.z.normalized()
	var z := local.basis.y.normalized()
	var x := y.cross(z).normalized()
	z = x.cross(y).normalized()
	var pulso := Transform3D(Basis(x, y, z), local.origin)
	_assentar_pulso(sk, pulso, cotovelo, torcao, alinhamento, limite_flexao)
	for dedo in dedos:
		var dobras: Vector3 = dedos[dedo] * (PI / 180.0)
		for f in 3:
			var i := sk.find_bone("%s_%d" % [dedo, f + 1])
			if i < 0:
				continue
			var lateral: float = deg_to_rad(aberturas[dedo]) if f == 0 else 0.0
			if direita:
				lateral = -lateral
			var rest := sk.get_bone_rest(i)
			if dedo == "indicador" and f == 0 and avanco_indicador != 0.0:
				var avanco_local := sk.global_basis.inverse() * (-alvo.basis.z.normalized() * avanco_indicador)
				rest.origin += pulso.basis.inverse() * avanco_local
			# O descanso importado traz os dedos abertos com desvios alternados
			# entre as falanges. Dobrar sobre esses desvios produz dedos em zigue-zague.
			# Cada cadeia usa agora seu eixo longitudinal; o polegar preserva a oposicao.
			if dedo != "polegar":
				rest.basis = Basis.IDENTITY
			_pose(sk, i, rest * Transform3D(Basis.from_euler(Vector3(dobras[f], 0, lateral)), Vector3.ZERO))

func _assentar_pulso(sk: Skeleton3D, pulso: Transform3D, cotovelo: Vector3, torcao := 0.0,
		alinhamento := 0.0, limite_flexao := 180.0) -> void:
	var z := pulso.basis.z
	var origem := sk.to_local(to_global(cotovelo))
	var direcao := (pulso.origin - origem).normalized()
	if alinhamento > 0.0:
		# O pulso continua preso a pegada; e o antebraco que acompanha a palma,
		# em vez de exigir flexao extrema para apontar ao cotovelo fixo.
		direcao = direcao.slerp(pulso.basis.y.normalized(), alinhamento).normalized()
	var eixo_mao := pulso.basis.y.normalized()
	var angulo := direcao.angle_to(eixo_mao)
	var limite := deg_to_rad(limite_flexao)
	if angulo > limite and angulo > 0.0001:
		direcao = direcao.slerp(eixo_mao, (angulo - limite) / angulo).normalized()
	z = z.rotated(direcao, deg_to_rad(torcao))
	var comprimento := sk.get_bone_rest(1).origin.length()
	var ante := Transform3D(_base(direcao, z), pulso.origin - direcao * comprimento)
	_pose(sk, 0, ante)
	_pose(sk, 1, ante.affine_inverse() * pulso)

func _base(y: Vector3, z: Vector3) -> Basis:
	var x := y.cross(z).normalized()
	return Basis(x, y, x.cross(y).normalized())

func _pose(sk: Skeleton3D, i: int, t: Transform3D) -> void:
	sk.set_bone_pose_position(i, t.origin)
	sk.set_bone_pose_rotation(i, t.basis.orthonormalized().get_rotation_quaternion())
	sk.set_bone_pose_scale(i, Vector3.ONE)

## A logica da cogblade continua com seus nos originais. Enquanto ela age,
## esta mao larga o apoio, acompanha o gesto existente e depois volta suavemente.
func _atualizar_mao_magica(delta: float) -> void:
	var armado := _na_mao != ""
	if _malha_magica != null:
		_malha_magica.visible = not armado or (_na_mao == "cogblade" and is_instance_valid(_player) and _player.is_magic_attacking)
	var usando := false
	if is_instance_valid(_player):
		usando = _player.is_magic_attacking or _player.cogblade_melee_active or _player.is_using_ultimate
	_peso_magia = move_toward(_peso_magia, 1.0 if usando and armado else 0.0, delta / 0.16)

func _copiar_gesto_magico() -> void:
	if _mao_magica == null:
		return
	var fonte := _mao_magica.get_node_or_null("hand_magic/Armature/Skeleton3D") as Skeleton3D
	if fonte == null:
		return
	var peso := smoothstep(0.0, 1.0, _peso_magia)
	var outro := _esq.global_transform.affine_inverse() * fonte.global_transform * fonte.get_bone_global_pose(1)
	outro.basis = outro.basis.orthonormalized()
	var pulso := _esq.get_bone_global_pose(1).interpolate_with(outro, peso)
	# Retorno em arco por baixo da arma, em vez de cortar a telha com a palma.
	pulso.origin += _esq.global_basis.inverse() * global_basis * Vector3(-0.045, -0.065, 0.02) * sin(peso * PI)
	_assentar_pulso(_esq, pulso, cotovelo_esquerdo)
	# Interpolar POSICOES globais de cada falange encurta os dedos no meio
	# da transicao. So as rotacoes locais mudam; os comprimentos ficam rigidos.
	for i in range(2, 17):
		var rot := _esq.get_bone_pose_rotation(i).slerp(fonte.get_bone_pose_rotation(i), peso)
		_esq.set_bone_pose_rotation(i, rot)

func tem_arma_na_mao() -> bool:
	return _armas.has(_na_mao) and _armas[_na_mao].visible

func arma_na_mao() -> String:
	return _na_mao

func em_troca() -> bool:
	return _trocando

func atirar() -> void:
	if not tem_arma_na_mao() or _trocando or _recarregando or _finalizando:
		return
	if _na_mao == "cogblade":
		if _modo_previa:
			var variante := randi_range(1, 4)
			var anterior := String(_animador.assigned_animation).get_slice("ataque_", 1).to_int()
			if variante == anterior: variante = variante % 4 + 1
			animar_cogblade("ataque_%d" % variante)
		return
	_animador.play(_clipe(_na_mao, "tiro"), 0.025)
	# a MK3 cospe o mesmo clarao da pistola (o fogo de sprite e as faiscas)
	if _na_mao == "pistol" or _na_mao == "mk3":
		get_parent().get_node("fire").play("shoot")
		var faisca := get_parent().get_node("faisca") as GPUParticles3D
		faisca.restart()
		faisca.emitting = true
	elif _modo_previa:
		var fx = load("res://scenes/effects/fogo_shotgun.tscn").instantiate()
		fx.arma = self
		get_tree().current_scene.add_child(fx)

## A municao que aparece NA arma e nao e' animada pelos clipes: o foguete da
## Granola no tubo. Quem sabe se tem um carregado e' o combate.
func municao_visivel(item: String, visivel: bool) -> void:
	if not _armas.has(item):
		return
	var municao := _armas[item].find_child("MunicaoNaArma", true, false) as Node3D
	if municao != null:
		municao.visible = visivel


func recarregar(tempo: float, quantidade: int = 2) -> bool:
	if not tem_arma_na_mao() or _trocando or _recarregando or _na_mao == "cogblade" or _finalizando:
		return false
	var nome := _clipe(_na_mao, "recarga")
	if _na_mao == "shotgun" and quantidade == 1 and _animador.has_animation(nome + "_uma"):
		nome += "_uma"
	if not _animador.has_animation(nome):
		return false
	_recarregando = true
	_animador.play(nome, 0.06, _animador.get_animation(nome).length / maxf(tempo, 0.2))
	return true

## Chaves de metodo dos clipes: mover a chave move junto o som e a municao.
func evento_recarga(evento: String) -> void:
	if not Engine.is_editor_hint() and _recarregando:
		recarga_evento.emit(evento)

func _ao_terminar_clipe(nome: StringName) -> void:
	if _recarregando and "recarga" in String(nome):
		_recarregando = false
		recarga_evento.emit("fim")

func duracao_recarga() -> float:
	return _animador.get_animation(_clipe(_na_mao, "recarga")).length if tem_arma_na_mao() else 0.0

func mirar(_quer: bool, _alvo: Vector3 = Vector3.ZERO) -> void:
	pass

func boca_do_cano() -> Vector3:
	return _armas[_na_mao].ponto("BocaDoCano") if tem_arma_na_mao() else global_position

func ponto_do_cabo() -> Vector3:
	return _armas[_na_mao].ponto("Cabo") if tem_arma_na_mao() else global_position

func ponto_de_ejecao() -> Vector3:
	return _armas[_na_mao].ponto("Ejecao") if tem_arma_na_mao() else global_position

func direcao_do_cano() -> Vector3:
	var b := _armas[_na_mao].find_child("BocaDoCano", true, false) as Node3D if tem_arma_na_mao() else null
	return -b.global_basis.z.normalized() if b != null else -global_basis.z

func bocas_das_camaras() -> Array:
	if _na_mao != "shotgun":
		return []
	return [_armas[_na_mao].ponto("Camara1"), _armas[_na_mao].ponto("Camara2")]

## F6: F1 pistola, F2 shotgun, F3 cogblade, F4 MK3, F5 Granola. Clique ataca; direito defende a cogblade.
func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not _modo_previa:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F1: arma_previa = "pistol"
			KEY_F2: arma_previa = "shotgun"
			KEY_F3: arma_previa = "cogblade"
			KEY_F4: arma_previa = "mk3"
			KEY_F5: arma_previa = "granola"
			KEY_R:
				if tem_arma_na_mao(): recarregar(duracao_recarga())
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			atirar()
		elif event.button_index == MOUSE_BUTTON_RIGHT and _na_mao == "cogblade":
			animar_cogblade("defesa" if event.pressed else "idle", 0.12)

## A lista de previa acompanha as armas da cena; adicionar outra nao exige ifs.
func _validate_property(propriedade: Dictionary) -> void:
	if propriedade.name != "arma_previa": return
	var grupo := get_node_or_null("Armas")
	if grupo == null: return
	var ids := PackedStringArray()
	for arma in grupo.get_children():
		if "item_id" in arma: ids.append(arma.item_id)
	propriedade.hint = PROPERTY_HINT_ENUM
	propriedade.hint_string = ",".join(ids)

## As chaves de metodo dos clipes mantem o impacto e o rastro sincronizados.
func evento_golpe_cogblade(evento: String) -> void:
	if not Engine.is_editor_hint() and not _modo_previa and _na_mao == "cogblade":
		cogblade_evento.emit(evento)

## O nó de uma arma da mão (a cogblade leva a aura do nível nela).
func arma_node(item: String) -> Node3D:
	return _armas.get(item, null) as Node3D


func animar_cogblade(acao: String, transicao := 0.06, duracao := 0.0) -> bool:
	if _na_mao != "cogblade" or _trocando or _finalizando:
		return false
	var nome := _clipe("cogblade", acao)
	if not _animador.has_animation(nome):
		return false
	var velocidade := _animador.get_animation(nome).length / duracao if duracao > 0.0 else 1.0
	_animador.play(nome, transicao, velocidade)
	return true

## Liga a finalizacao: a cogblade entra na mao na hora (sem guardar a arma de
## fogo nem sacar), na pose de descanso dela. Devolve o `Movimento` da
## cogblade, que o componente passa a mover.
func comecar_finalizacao() -> Node3D:
	if not _armas.has("cogblade"):
		return null
	_geracao_troca += 1 # a troca de arma que estivesse no meio morre aqui
	_trocando = false
	if _recarregando:
		_recarregando = false
		recarga_evento.emit("cancelada")
	_na_mao = "cogblade"
	_mostrar_arma("cogblade")
	var idle := _clipe("cogblade", "idle")
	if _animador.has_animation(idle):
		_animador.play(idle)
		_animador.seek(0.0, true)
	_animador.stop(true)
	_finalizando = true
	return _armas["cogblade"].get_node("Movimento")

## A pegada esquerda de apoio da cogblade (onde a mao esquerda descansa no idle).
func apoio_esquerdo_cogblade() -> Node3D:
	return _armas["cogblade"].get_node_or_null("Movimento/Articulacao/ApoioEsquerdo") if _armas.has("cogblade") else null

## Desliga: o idle da cogblade volta; se a arma equipada for outra, o
## `_process` faz a troca normal (guardar a cogblade, sacar a arma).
func terminar_finalizacao() -> void:
	if not _finalizando:
		return
	_finalizando = false
	_trocando = false
	var idle := _clipe("cogblade", "idle")
	if _animador.has_animation(idle):
		_animador.play(idle, 0.12)

func em_finalizacao() -> bool:
	return _finalizando

func _atualizar_pose_finalizacao() -> void:
	var arma: Node3D = _armas["cogblade"]
	var direita: Node3D = arma.get_node("Movimento/PegadaDireita")
	var dedos_esq: Dictionary = finalizacao_dedos_esq
	var aberturas_esq: Dictionary = finalizacao_aberturas_esq
	if dedos_esq.is_empty():
		var apoio: Node3D = apoio_esquerdo_cogblade()
		dedos_esq = apoio.dedos()
		aberturas_esq = apoio.aberturas()
	var alvo_dir := direita.global_transform
	var cot_dir := cotovelo_cogblade_direito
	var alvo_esq := finalizacao_esq
	var cot_esq := cotovelo_cogblade_esquerdo
	var cam := get_parent().get_parent() as Camera3D
	if cam != null:
		# a direita segura a cogblade: so' o cotovelo muda, a mao nao sai do cabo
		var r := _esconder_fim_do_braco(_dir, alvo_dir, cot_dir, cam, true, false, 25.0)
		alvo_dir = r[0]
		cot_dir = r[1]
		r = _esconder_fim_do_braco(_esq, alvo_esq, cot_esq, cam, false, true, 35.0)
		alvo_esq = r[0]
		cot_esq = r[1]
	_aplicar_mao(_dir, alvo_dir, direita.dedos(), direita.aberturas(),
		cot_dir, true, 0.0, 0.0, 0.0, 25.0)
	_aplicar_mao(_esq, alvo_esq, dedos_esq, aberturas_esq,
		cot_esq, false, 0.0, 0.0, 0.0, 35.0)

## O antebraco do rig ACABA num corte (~1,28 x o osso, atras do pulso). Com a
## mao longe da borda da tela, esse fim aparecia no quadro e o braco parecia
## flutuar. Aqui o cotovelo e' escolhido pra jogar o fim pra fora da tela; se
## nenhum angulo da conta (mao no meio da tela), a mao vem pra perto da camera
## na MESMA linha de visao (`pode_puxar`): na tela ela fica no mesmo ponto,
## e o antebraco, maior, sai pela borda. Devolve [alvo, cotovelo] ajustados.
const _SAIDAS_DO_BRACO := [Vector3(-0.35, -1.0, 0.35), Vector3(0.0, -1.0, 0.3), Vector3(-1.0, -0.6, 0.3),
	Vector3(-1.0, -0.1, 0.4), Vector3(0.3, -1.0, 0.3), Vector3(0.0, -0.4, 1.0)]

func _esconder_fim_do_braco(sk: Skeleton3D, alvo: Transform3D, cotovelo: Vector3, cam: Camera3D,
		direita: bool, pode_puxar: bool, limite_flexao: float) -> Array:
	var escala := sk.global_basis.get_scale().x
	var osso := sk.get_bone_rest(1).origin.length() * escala
	var fim := osso * 1.28 + 0.02
	var raio := osso * 0.19 + 0.02
	var ci := cam.global_transform.affine_inverse()
	var pulso := ci * alvo.origin
	var dedos := (ci.basis * -alvo.basis.z).normalized()
	var d0 := (pulso - ci * to_global(cotovelo)).normalized()
	var ty := tan(deg_to_rad(cam.fov) * 0.5)
	var tela := get_viewport().get_visible_rect().size
	var tx := ty * tela.x / maxf(tela.y, 1.0)
	var limite := deg_to_rad(limite_flexao)
	for puxada in [1.0, 0.9, 0.8, 0.7, 0.6, 0.5]:
		if puxada < 1.0 and not pode_puxar:
			break
		var w: Vector3 = pulso * puxada
		for k in [0.0, 0.25, 0.5, 0.75, 1.0]:
			for saida in _SAIDAS_DO_BRACO:
				var s: Vector3 = saida
				if direita:
					s.x = -s.x
				var dir_fim := (-d0).slerp(s.normalized(), k).normalized()
				# o mesmo limite de dobra do `_assentar_pulso`
				var d := -dir_fim
				var ang := d.angle_to(dedos)
				if ang > limite and ang > 0.0001:
					d = d.slerp(dedos, (ang - limite) / ang).normalized()
				if not _fim_na_tela(w, w - d * fim, raio, tx, ty, cam.near):
					var novo := alvo
					novo.origin = cam.global_transform * w
					return [novo, to_local(cam.global_transform * (w - d))]
				if k == 0.0:
					break # k = 0 e' o cotovelo natural: uma saida basta
	return [alvo, cotovelo]

## O fim do antebraco (ou o ponto onde ele atravessa o plano da camera) cai
## dentro do quadro? Espaco da camera; `raio` = a grossura do corte.
static func _fim_na_tela(pulso: Vector3, fim: Vector3, raio: float, tx: float, ty: float, perto: float) -> bool:
	var p := fim
	var plano := -maxf(perto, 0.05) - 0.02
	if p.z > plano:
		if pulso.z > plano:
			return false
		var t := (plano - pulso.z) / (p.z - pulso.z)
		p = pulso.lerp(p, t)
	var fundo := -p.z
	return absf(p.x) - raio < tx * fundo and absf(p.y) - raio < ty * fundo

func _defesa_cogblade() -> bool:
	if _na_mao != "cogblade": return false
	var nome := String(_animador.assigned_animation)
	return nome.ends_with("_defesa") or nome.ends_with("_impacto_defesa")
