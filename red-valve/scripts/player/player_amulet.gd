extends Node

const AuraDoAmuleto := preload("res://scripts/systems/aura_do_amuleto.gd")

## --- Batalha forçada pelo toque ---
## Quanto do sangue que o Maycow normal ainda tem vai embora no encostão.
const TOQUE_FRACAO_DANO := 0.5
## Escala de tempo da câmera lenta que separa este dano de um tranco comum.
const TOQUE_TIME_SCALE := 0.25
## Quanto tempo REAL a câmera lenta segura (o timer ignora o time_scale).
const TOQUE_SLOWMO_SEGUNDOS := 1.6
## Resto da animação de dano (overlay de sangue, blur, batida do coração), já em
## velocidade normal, antes da viagem para a arena começar. Curto de propósito:
## a viagem entra com a reação do dano ainda no ar, e não depois dela esfriar.
const TOQUE_ESPERA_FIM_DANO := 0.7

## Carência de dano ao voltar da arena para a cidade.
##
## A stage_1 fica CONGELADA durante a batalha (process_mode desligado), então o
## jogador reaparece exatamente na cena que deixou — inclusive dentro de um golpe
## que já estava a caminho. Sem esta janela ele leva o dano antes de conseguir
## entender o que está acontecendo, quanto mais desviar.
const VOLTA_CARENCIA_SEGUNDOS := 3.0

var player: CharacterBody3D

## --- Companhia na batalha forçada ---
## Quem encostou no Maycow durante a janela da batalha forçada. O primeiro é
## quem dispara (e cobra o sangue); os que encostarem enquanto a câmera lenta
## ainda está rolando entram de carona, sem dano extra.
var _toque_inimigos: Array[Node] = []
## Aberta do primeiro toque até a viagem começar de fato.
var _toque_aceita_companhia: bool = false

## Estado do gatilho de seleção no frame anterior — ver o comentário em
## `_process_amulet_targeting`.
var _gatilho_selecionar_estava_pressionado: bool = false

func _ready() -> void:
	player = get_parent()
	# a aura pega com o amuleto já montado (mesma cena) entra na hora
	Eventos.mudou.connect(_ao_mudar_evento)

func _process_amulet_magic(delta: float) -> void:
	# `SaveManager.prolog_finished or GlobalEvents.entering_chapter_1`, e nao so
	# o primeiro: e a mesma checagem "e o Capitulo 1?" que stage_1.gd usa em
	# setup_player_spawn(). Sem o entering_chapter_1 aqui, um save chegando no
	# Capitulo 1 com prolog_finished ainda desatualizado (save antigo, ou save
	# em outra maquina) deixava so a batalha por toque disponivel — a selecao
	# pelo amuleto simplesmente nunca ligava.
	var capitulo_1 := SaveManager.prolog_finished or GlobalEvents.entering_chapter_1
	if not GlobalEvents.is_maycow_normal or not capitulo_1 or player.is_reloading or player.is_using_ultimate or (player and player.has_method("are_cutscene_inputs_blocked") and player.are_cutscene_inputs_blocked()):
		_hide_amulet_magic()
		return

	# O amuleto so' vale na cidade (SaveManager.amuleto_disponivel). A guarda
	# mora aqui, na ponta, e nao so' em quem chama: e' este o lugar por onde
	# TODO uso do poder passa.
	if not SaveManager.is_equipped("amuleto"):
		_hide_amulet_magic()
		return

	if SaveManager.current_mp > 0:
		if not player.amulet_magic_active:
			player.amulet_magic_active = true
			if player.amulet_crosshair:
				player.amulet_crosshair.visible = true
			if player.amulet_counter_label:
				player.amulet_counter_label.visible = true
				player.amulet_counter_label.text = "0"
			player.hand_with_pistol.visible = false
			player.control_weapons.visible = false
			player.control_magic.visible = false

		# Transição de câmera do poder do amuleto: espera o zoom da 3ª pessoa
		# (feito pelo lerp de FOV normal em player.gd) avançar o bastante antes
		# de trocar para a câmera em 1ª pessoa - dá a sensação de "zoom pra dentro".
		if not player.is_first_person:
			if is_instance_valid(player.camera_third_person) and player.camera_third_person.fov <= 55.0:
				player.is_first_person = true
				if is_instance_valid(player.camera) and not player.camera.current:
					player.camera.fov = 75.0
					player.camera.rotation.x = 0.0 # Centraliza a câmera ao entrar em 1ª pessoa com o poder do amuleto
					player.camera.make_current()
					if player.camera_third_person:
						player.camera_third_person.current = false

				if player.hand_with_magic: player.hand_with_magic.visible = true

				_ensure_amuleto_visual()
				_set_aim_beam_active(true)
				if player.amuleto_node:
					player.amuleto_node.visible = true
					if player.amuleto_particles:
						player.amuleto_particles.emitting = true

		if is_instance_valid(player.amuleto_node):
			player.amuleto_node.rotate_y(delta * 8.0) # Amuleto girando rapidamente

		_update_enemy_highlights()
		_process_amulet_targeting()
		_desenhar_lacos()
	else:
		if player.amulet_magic_active:
			_hide_amulet_magic()
		# sem magia: a barra vazia aparece pra dizer o porquê
		player.mostrar_magia()

func _ensure_amuleto_visual() -> void:
	if is_instance_valid(player.amuleto_node): return
	if not player.camera: return

	var amuleto_scene = load(AuraDoAmuleto.modelo_atual())
	if not amuleto_scene: return

	var amuleto = amuleto_scene.instantiate()
	# Preso na câmera (não na mão) para garantir posição e escala previsíveis na tela
	player.camera.add_child(amuleto)
	amuleto.scale = Vector3(0.24, 0.24, 0.24)
	amuleto.visible = true

	# Posição e giro vêm do Marker3D "amuleto_position" (filho da câmera),
	# ajustável direto na cena sem precisar mexer no código.
	var amuleto_marker = player.camera.get_node_or_null("amuleto_position")
	if amuleto_marker:
		amuleto.position = amuleto_marker.position
		amuleto.rotation = amuleto_marker.rotation
	else:
		amuleto.position = Vector3(0.05, -0.22, -0.55)
		amuleto.rotation.z = deg_to_rad(90)

	# Sem material override: mantém a cor/textura originais do modelo.
	for mesh in amuleto.find_children("*", "MeshInstance3D", true, false):
		mesh.visible = true

	# Desliga colisão de qualquer corpo físico vindo do .glb: o amuleto fica
	# bem na frente da câmera e não pode bloquear o raycast de mira/seleção de inimigos.
	for col in amuleto.find_children("*", "CollisionObject3D", true, false):
		col.collision_layer = 0
		col.collision_mask = 0

	var particles = CPUParticles3D.new()
	particles.amount = 120
	particles.lifetime = 1.0
	particles.local_coords = false # Partículas se espalham no ar independente do giro do amuleto
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.2
	particles.direction = Vector3.UP
	particles.spread = 180.0
	particles.gravity = Vector3(0, 0.5, 0)
	particles.initial_velocity_min = 0.5
	particles.initial_velocity_max = 2.0

	# Variação de tons: roxos, brancos e vermelhos
	var initial_grad = Gradient.new()
	initial_grad.offsets = [0.0, 0.25, 0.5, 0.75, 1.0]
	initial_grad.colors = [
		Color(0.5, 0.0, 1.0, 1.0), # Roxo puro brilhante
		Color(1.0, 1.0, 1.0, 1.0), # Branco mágico
		Color(0.8, 0.2, 1.0, 1.0), # Lilás/Rosa
		Color(1.0, 0.0, 0.0, 1.0), # Vermelho sangue
		Color(0.3, 0.0, 0.6, 1.0)  # Roxo escuro
	]
	particles.color_initial_ramp = initial_grad

	# Fade in e fade out no ciclo de vida
	var alpha_grad = Gradient.new()
	alpha_grad.offsets = [0.0, 0.2, 0.8, 1.0]
	alpha_grad.colors = [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]
	particles.color_ramp = alpha_grad

	var scale_curve = Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.8))
	scale_curve.add_point(Vector2(1.0, 0.0))
	particles.scale_amount_curve = scale_curve

	var pmat = StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.vertex_color_use_as_albedo = true # OBRIGATÓRIO para a cor do Gradient funcionar!
	var pmesh = SphereMesh.new()
	pmesh.radius = 0.04
	pmesh.height = 0.08
	pmesh.material = pmat
	particles.mesh = pmesh

	amuleto.add_child(particles)

	player.amuleto_node = amuleto
	player.amuleto_particles = particles
	_vestir_aura()


func _ao_mudar_evento(id: String, feito: bool) -> void:
	if id == Eventos.CAP1_AURA_AMULETO and feito:
		_vestir_aura()


## Depois do altar do inferno 4 o amuleto fica com a aura roxa
## (`Eventos.amuleto_com_aura`). Quem acabou de pegar a aura com o amuleto já
## montado chama de novo: veste sem duplicar.
func _vestir_aura() -> void:
	if Eventos.amuleto_com_aura() and is_instance_valid(player.amuleto_node):
		preload("res://scripts/systems/aura_do_amuleto.gd").vestir(player.amuleto_node, false)

func _hide_amulet_magic() -> void:
	player.amulet_magic_active = false
	if player.amulet_crosshair:
		player.amulet_crosshair.visible = false
	if player.amulet_counter_label:
		player.amulet_counter_label.visible = false
	
	if GlobalEvents.is_maycow_normal:
		# Volta da 1ª pessoa (amuleto) pra 3ª pessoa com zoom-out gradual:
		# começa o FOV da 3ª pessoa já "fechado" e deixa o lerp normal abrir até 75.
		if player.is_first_person:
			player.is_first_person = false
			if is_instance_valid(player.camera_third_person):
				if player._cutscene_camera_disabled:
					# Uma cinematica (o agarrao, que comeca no meio da mira) ja'
					# tomou a tela com a camera dela: roubar aqui deixava a 3a
					# pessoa atual e as maos da cena vistas de longe. So' deixa
					# a 3a pessoa pronta pra quando a cena devolver.
					player.camera_third_person.fov = 75.0
				else:
					player.camera_third_person.fov = 40.0
					player.camera_third_person.make_current()
			if player.hand_with_magic:
				player.hand_with_magic.visible = false
			player.control_weapons.visible = false
			player.control_magic.visible = false
	elif player.is_first_person and not player.is_reloading:
		if player._deve_mostrar_maos_fp():
			player.hand_with_pistol.visible = true
		if player.hand_with_magic:
			player.hand_with_magic.visible = true
		player.control_weapons.visible = true
		player.control_magic.visible = true

	if player.amuleto_node:
		player.amuleto_node.visible = false
		if player.amuleto_particles:
			player.amuleto_particles.emitting = false

	_set_aim_beam_active(false)
	_clear_enemy_highlights()

	_clear_amulet_hover()

	_soltar_companhia()
	for enemy in player.amulet_selected_enemies:
		if is_instance_valid(enemy):
			_remove_silhouette(enemy)
			_remove_magic_aura(enemy)
	player.amulet_selected_enemies.clear()

func _process_amulet_targeting() -> void:
	if not GlobalEvents.is_maycow_normal or (player and player.has_method("are_cutscene_inputs_blocked") and player.are_cutscene_inputs_blocked()):
		_clear_amulet_hover()
		return

	var cam = player.get_viewport().get_camera_3d()
	if not cam: return

	# O raio exato no centro do pixel é preciso mas exige acerto perfeito; em
	# outros dispositivos/controles a curva de sensibilidade do analógico pode
	# ser um pouco diferente da testada aqui (foi reportado no Steam Deck: some
	# no Desktop Mode, falha no Game Mode — mesmo hardware, o que muda é o
	# input passando pela camada de controle da Steam) e a mira nunca cai
	# exatamente em cima do inimigo. Por isso, se o raio não acertar nada, cai
	# num segundo passo tolerante: o inimigo mais próximo do centro da câmera
	# dentro de um cone pequeno, igual ao aim assist já faz para o tiro.
	# Antes de tudo, o inimigo em que a mira roxa grudou (`player_mira_amuleto.gd`,
	# que so' trava em quem ainda nao foi selecionado).
	var mira = player.get_node_or_null("PlayerMiraAmuleto")
	var target: Node3D = mira.alvo_travado() if mira else null
	if not target:
		target = _raio_no_centro(cam)
	if not target:
		target = _inimigo_mais_proximo_do_centro(cam)

	if target != player.amulet_hovered_enemy:
		_clear_amulet_hover()
		if target:
			player.amulet_hovered_enemy = target
			if player.amulet_selected_enemies.has(target):
				_apply_silhouette(target, Color(1.0, 0.0, 0.0, 0.8)) # Já selecionado (vermelho forte)
			else:
				_apply_silhouette(target, Color(1.0, 1.0, 1.0, 0.5)) # Branco fraco (Hover)

	# Deteccao manual da borda do gatilho em vez de `is_action_just_pressed`:
	# `ui_shoot` e' um eixo analogico lido aqui junto com `ui_hold_first_person_view`
	# (tambem eixo) segurado ao mesmo tempo, e isso e' mais robusto do que
	# depender do "just pressed" interno do Godot para dois eixos analogicos
	# pressionados juntos. Nao era a causa do bug relatado no Steam Deck (esse
	# era a deteccao do inimigo, corrigida acima) mas nao custa manter.
	var gatilho_pressionado_agora := Input.get_action_strength("ui_shoot") > 0.5
	var gatilho_acabou_de_apertar := gatilho_pressionado_agora and not _gatilho_selecionar_estava_pressionado
	var gatilho_acabou_de_soltar := _gatilho_selecionar_estava_pressionado and not gatilho_pressionado_agora
	_gatilho_selecionar_estava_pressionado = gatilho_pressionado_agora
	# soltou o gatilho: a seleção está feita, e aí aparece quem vai junto
	if gatilho_acabou_de_soltar:
		_recalcular_companhia()

	if gatilho_acabou_de_apertar and player.amulet_hovered_enemy:
		var enemy = player.amulet_hovered_enemy
		if player.amulet_selected_enemies.has(enemy):
			# Já estava selecionado: remove a seleção
			player.amulet_selected_enemies.erase(enemy)
			_apply_silhouette(enemy, Color(1.0, 1.0, 1.0, 0.5)) # Volta para hover fraco
			_remove_magic_aura(enemy)
		elif player.amulet_selected_enemies.size() < player.max_amulet_targets:
			player.amulet_selected_enemies.append(enemy)
			_apply_silhouette(enemy, Color(1.0, 0.0, 0.0, 0.8)) # Vermelho forte (Selecionado)
			_remove_enemy_highlight(enemy)
			_play_selection_burst(enemy)
			_apply_magic_aura(enemy)

		if player.amulet_counter_label:
			player.amulet_counter_label.text = str(player.amulet_selected_enemies.size())

	# B (`ui_dash`, que o Maycow normal nao usa): desfaz todas as selecoes de
	# uma vez, sem precisar mirar em cada um de novo.
	if Input.is_action_just_pressed("ui_dash") and not player.amulet_selected_enemies.is_empty():
		_desfazer_selecoes()

## Solta todo mundo que estava marcado pra arena. O efeito e' o da selecao ao
## contrario: em cada um o anel FECHA e as faiscas sao sugadas pra dentro, e a
## tela da' um pulso roxo curto.
func _desfazer_selecoes() -> void:
	var soltos: Array = player.amulet_selected_enemies.duplicate()
	player.amulet_selected_enemies.clear()
	_soltar_companhia()
	for enemy in soltos:
		if not is_instance_valid(enemy):
			continue
		_remove_magic_aura(enemy)
		_remove_silhouette(enemy)
		_play_release_burst(enemy)
	# o hover se refaz no proximo quadro, ja' sem o vermelho de selecionado
	_clear_amulet_hover()

	if player.amulet_counter_label:
		var rotulo: Label = player.amulet_counter_label
		rotulo.text = "0"
		rotulo.pivot_offset = rotulo.size / 2.0
		var tw_r := rotulo.create_tween()
		rotulo.scale = Vector2(1.6, 1.6)
		tw_r.tween_property(rotulo, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if is_instance_valid(player.hud_layer):
		var pulso := ColorRect.new()
		pulso.name = "AmuletReleasePulse"
		pulso.set_anchors_preset(Control.PRESET_FULL_RECT)
		pulso.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pulso.color = Color(0.55, 0.15, 0.9, 0.0)
		player.hud_layer.add_child(pulso)
		var tw_p := pulso.create_tween()
		tw_p.tween_property(pulso, "color:a", 0.22, 0.06)
		tw_p.tween_property(pulso, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		tw_p.tween_callback(pulso.queue_free)

	var som := AudioStreamPlayer.new()
	som.stream = load("res://assets/sounds/player/blade_back.mp3")
	som.pitch_scale = 0.75
	som.volume_db = -6.0
	player.add_child(som)
	som.finished.connect(som.queue_free)
	som.play()

	GlobalUtils.vibrate_controller(null, 0.35, 0.2, 0.2)

## O contrario do `_play_selection_burst`: o anel vem de fora e fecha no
## inimigo, e as faiscas convergem pro centro e se apagam.
func _play_release_burst(enemy: Node3D) -> void:
	if not is_instance_valid(enemy) or enemy.get_parent() == null: return

	var burst := Node3D.new()
	burst.name = "AmuletReleaseBurst"
	enemy.get_parent().add_child(burst)
	burst.global_position = enemy.global_position + Vector3.UP * 1.0

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75
	torus.outer_radius = 0.9
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.albedo_color = Color(0.7, 0.35, 1.0, 0.0)
	ring.material_override = ring_mat
	burst.add_child(ring)
	# De frente pra camera: deitado como o da selecao, visto da altura do olho
	# ele virava uma barra achatada atravessando os inimigos.
	var cam := player.get_viewport().get_camera_3d()
	if cam:
		var para_cam := cam.global_position - burst.global_position
		if para_cam.length() > 0.01 and absf(para_cam.normalized().dot(Vector3.UP)) < 0.99:
			# o eixo do TorusMesh e' o Y local
			ring.global_basis = Basis.looking_at(para_cam.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, -PI / 2.0)
	ring.scale = Vector3(1.8, 1.8, 1.8)

	# faiscas nascendo na casca e puxadas pro meio
	var sparks := CPUParticles3D.new()
	sparks.emitting = true
	sparks.one_shot = true
	sparks.explosiveness = 0.85
	sparks.amount = 40
	sparks.lifetime = 0.45
	sparks.local_coords = true
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	sparks.emission_sphere_radius = 1.4
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.0
	sparks.initial_velocity_max = 0.0
	sparks.radial_accel_min = -14.0
	sparks.radial_accel_max = -10.0
	sparks.scale_amount_min = 0.4
	sparks.scale_amount_max = 0.8
	var grad := Gradient.new()
	grad.offsets = [0.0, 0.6, 1.0]
	grad.colors = [Color(0.6, 0.25, 1.0, 0.0), Color(0.85, 0.6, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.0)]
	sparks.color_ramp = grad
	sparks.mesh = _make_spark_mesh()
	burst.add_child(sparks)

	var flash := OmniLight3D.new()
	flash.light_color = Color(0.7, 0.4, 1.0)
	flash.light_energy = 0.0
	flash.omni_range = 5.0
	flash.shadow_enabled = false
	burst.add_child(flash)

	var tw := burst.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(0.1, 0.1, 0.1), 0.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_property(ring_mat, "albedo_color:a", 1.0, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_property(flash, "light_energy", 5.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_property(flash, "light_energy", 0.0, 0.15)
	tw.parallel().tween_property(ring_mat, "albedo_color:a", 0.0, 0.15)
	tw.chain().tween_interval(0.4)
	tw.chain().tween_callback(burst.queue_free)

## Raio exato no centro da tela — o jeito preciso, quando acerta.
func _raio_no_centro(cam: Camera3D) -> Node3D:
	var space_state = player.get_world_3d().direct_space_state
	var center = player.get_viewport().size / 2
	var from = cam.project_ray_origin(center)
	var to = from + cam.project_ray_normal(center) * 30.0

	var query = PhysicsRayQueryParameters3D.create(from, to)
	var result = space_state.intersect_ray(query)

	if result and result.collider:
		if result.collider.is_in_group("enemies"):
			return result.collider
		var pai = result.collider.get_parent()
		if pai and pai.is_in_group("enemies"):
			return pai
	return null

const MIRA_CONE_DEG := 3.5
const MIRA_DIST_MAX := 35.0
var _altura_cache: Dictionary = {}

## Segundo passo, tolerante: o inimigo mais perto do centro da câmera dentro
## de um cone pequeno — mesma ideia do aim assist (player_aim_assist.gd), só
## que aqui decide quem fica em hover, não puxa a câmera.
func _inimigo_mais_proximo_do_centro(cam: Camera3D) -> Node3D:
	var origem := cam.global_position
	var frente := -cam.global_transform.basis.z
	var melhor_angulo := deg_to_rad(MIRA_CONE_DEG)
	var melhor: Node3D = null

	for enemy in player.get_tree().get_nodes_in_group("enemies"):
		if not (enemy is Node3D) or not is_instance_valid(enemy): continue
		if not enemy.is_inside_tree() or not enemy.can_process(): continue
		if not enemy.is_visible_in_tree(): continue
		if "dead" in enemy and enemy.dead: continue

		var ponto: Vector3 = enemy.global_position + Vector3.UP * (_altura_inimigo(enemy) * 0.5)
		var direcao := ponto - origem
		var dist := direcao.length()
		if dist < 1.0 or dist > MIRA_DIST_MAX: continue

		var angulo := frente.angle_to(direcao / dist)
		if angulo >= melhor_angulo: continue
		if not _linha_de_visao_livre(origem, ponto, enemy): continue

		melhor_angulo = angulo
		melhor = enemy

	return melhor

func _altura_inimigo(enemy: Node3D) -> float:
	var id := enemy.get_instance_id()
	if _altura_cache.has(id): return _altura_cache[id]

	var altura := 0.0
	for mesh in enemy.find_children("*", "MeshInstance3D", true, false):
		if not (mesh is MeshInstance3D) or mesh.mesh == null: continue
		var aabb: AABB = mesh.get_aabb()
		var local: Transform3D = enemy.global_transform.affine_inverse() * mesh.global_transform
		altura = maxf(altura, (local * aabb).end.y)

	if altura <= 0.1: altura = 1.8
	_altura_cache[id] = altura
	return altura

func _linha_de_visao_livre(origem: Vector3, alvo: Vector3, enemy: Node3D) -> bool:
	var espaco = player.get_world_3d().direct_space_state
	var consulta := PhysicsRayQueryParameters3D.create(origem, alvo)
	consulta.exclude = [player.get_rid()]
	var acerto := espaco.intersect_ray(consulta)
	if acerto.is_empty(): return true
	var colisor = acerto.get("collider")
	if colisor == null: return true
	return colisor == enemy or (colisor is Node and enemy.is_ancestor_of(colisor))

# ---------------------------------------------------------------------------
# OS QUE VÃO JUNTO (2026-12-07: "inimigos próximos ao selecionado, num raio
# próximo significativo, ganham uma indicação na visão do amuleto de que vão
# junto pra batalha mesmo sem ser selecionados — só depois que a seleção é
# concluída, quando solta o gatilho").
#
# Soltou o gatilho: todo inimigo a até `COMPANHIA_RAIO` m de um escolhido
# (e que o amuleto poderia escolher) fica com a silhueta lilás e um laço de
# luz até o escolhido mais perto. Soltando o amuleto, eles viajam junto. O teto
# é o da arena (`max_amulet_targets`, contando os escolhidos): os mais perto
# primeiro.
# ---------------------------------------------------------------------------
const COMPANHIA_RAIO := 6.0
const COR_COMPANHIA := Color(0.8, 0.35, 1.0, 0.5)
## Bem abaixo do 2,0 do hover: de perto, o lilás estourava a tela.
const BRILHO_COMPANHIA := 0.6
const COR_LACO := Color(0.85, 0.35, 1.0, 0.85)
const LACO_PEDACOS := 14
var _companhia: Array = []
var _laco: MeshInstance3D = null
var _laco_mat: StandardMaterial3D = null
var _laco_tempo := 0.0

func _pode_ir_junto(enemy) -> bool:
	if not is_instance_valid(enemy) or not (enemy is Node3D):
		return false
	if not enemy.is_inside_tree() or not enemy.can_process() or not enemy.is_visible_in_tree():
		return false
	if "dead" in enemy and enemy.dead:
		return false
	return player.global_position.distance_to(enemy.global_position) <= HIGHLIGHT_RANGE


func _recalcular_companhia() -> void:
	_soltar_companhia()
	var vagas: int = player.max_amulet_targets - player.amulet_selected_enemies.size()
	if vagas <= 0 or player.amulet_selected_enemies.is_empty():
		return
	var candidatos: Array = []
	for enemy in get_tree().get_nodes_in_group("enemies"):
		# só corpos: o "heart" (Area3D de acerto crítico) também está no grupo
		if not (enemy is CharacterBody3D):
			continue
		if player.amulet_selected_enemies.has(enemy) or not _pode_ir_junto(enemy):
			continue
		var perto := INF
		for sel in player.amulet_selected_enemies:
			if is_instance_valid(sel):
				perto = minf(perto, (sel as Node3D).global_position.distance_to((enemy as Node3D).global_position))
		if perto <= COMPANHIA_RAIO:
			candidatos.append([perto, enemy])
	candidatos.sort_custom(func(a, b) -> bool: return float(a[0]) < float(b[0]))
	for par in candidatos.slice(0, vagas):
		var e: Node3D = par[1]
		_companhia.append(e)
		_remove_enemy_highlight(e)
		if e != player.amulet_hovered_enemy:
			_apply_silhouette(e, COR_COMPANHIA, BRILHO_COMPANHIA)
	if not _companhia.is_empty():
		var som := AudioStreamPlayer.new()
		som.stream = load("res://assets/sounds/player/blade_back.mp3")
		som.pitch_scale = 1.6
		som.volume_db = -14.0
		player.add_child(som)
		som.finished.connect(som.queue_free)
		som.play()


func _soltar_companhia() -> void:
	for e in _companhia:
		if is_instance_valid(e) and not player.amulet_selected_enemies.has(e):
			_remove_silhouette(e)
	_companhia.clear()
	_apagar_lacos()


## O laço de luz de cada um até o escolhido mais perto: uma fita virada pra
## câmera, ondulando de leve.
func _desenhar_lacos() -> void:
	for i in range(_companhia.size() - 1, -1, -1):
		if not _pode_ir_junto(_companhia[i]):
			if is_instance_valid(_companhia[i]):
				_remove_silhouette(_companhia[i])
			_companhia.remove_at(i)
	if _companhia.is_empty():
		_apagar_lacos()
		return
	var cam := player.get_viewport().get_camera_3d()
	if cam == null:
		return
	if not is_instance_valid(_laco):
		_laco = MeshInstance3D.new()
		_laco.name = "LacosDoAmuleto"
		_laco.top_level = true
		_laco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_laco.mesh = ImmediateMesh.new()
		_laco_mat = StandardMaterial3D.new()
		_laco_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_laco_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_laco_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_laco_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_laco_mat.no_depth_test = true
		_laco_mat.vertex_color_use_as_albedo = true
		player.add_child(_laco)
		_laco.global_transform = Transform3D.IDENTITY
	# os pares (quem vai junto, escolhido mais perto) primeiro: sem nenhum, a
	# superfície nem abre (ImmediateMesh reclama de superfície vazia)
	var pares: Array = []
	for e in _companhia:
		var de: Vector3 = (e as Node3D).global_position + Vector3.UP * (_altura_inimigo(e) * 0.55)
		var ate := de
		var perto := INF
		for sel in player.amulet_selected_enemies:
			if not is_instance_valid(sel):
				continue
			var p: Vector3 = (sel as Node3D).global_position + Vector3.UP * (_altura_inimigo(sel) * 0.55)
			if p.distance_to(de) < perto:
				perto = p.distance_to(de)
				ate = p
		if perto < INF:
			pares.append([de, ate])
	if pares.is_empty():
		_apagar_lacos()
		return
	_laco.visible = true
	_laco_tempo += get_process_delta_time()
	var im := _laco.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _laco_mat)
	var olho := cam.global_position
	for par in pares:
		var de: Vector3 = par[0]
		var ate: Vector3 = par[1]
		var anterior := de
		for k in range(1, LACO_PEDACOS + 1):
			var t := float(k) / LACO_PEDACOS
			var ponto := de.lerp(ate, t) + Vector3.UP * sin(t * PI) * 0.35 \
				+ Vector3.UP * sin(t * 9.0 - _laco_tempo * 6.0) * 0.05
			var lado := (ponto - anterior).cross(olho - ponto).normalized() * 0.035
			var cor := COR_LACO
			cor.a *= 0.7 + 0.3 * sin(t * 12.0 - _laco_tempo * 8.0)
			for v: Vector3 in [anterior - lado, anterior + lado, ponto + lado,
					anterior - lado, ponto + lado, ponto - lado]:
				im.surface_set_color(cor)
				im.surface_add_vertex(v)
			anterior = ponto
	im.surface_end()


func _apagar_lacos() -> void:
	if is_instance_valid(_laco):
		(_laco.mesh as ImmediateMesh).clear_surfaces()
		_laco.visible = false


func _clear_amulet_hover() -> void:
	if player.amulet_hovered_enemy and is_instance_valid(player.amulet_hovered_enemy):
		if not player.amulet_selected_enemies.has(player.amulet_hovered_enemy):
			_remove_silhouette(player.amulet_hovered_enemy)
			# quem vai junto volta pra cor dele quando a mira sai
			if _companhia.has(player.amulet_hovered_enemy):
				_apply_silhouette(player.amulet_hovered_enemy, COR_COMPANHIA, BRILHO_COMPANHIA)
	player.amulet_hovered_enemy = null

func _apply_silhouette(enemy: Node, cor: Color, brilho: float = 2.0) -> void:
	if not enemy.has_meta("original_materials"):
		var meshes = _get_all_meshes(enemy)
		var mat_dict = {}
		for m in meshes:
			mat_dict[m] = m.material_override
		enemy.set_meta("original_materials", mat_dict)
		
	var all_meshes = _get_all_meshes(enemy)
	var sil_mat = StandardMaterial3D.new()
	sil_mat.albedo_color = cor
	sil_mat.emission_enabled = true
	sil_mat.emission = cor
	sil_mat.emission_energy_multiplier = brilho
	sil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	
	for m in all_meshes:
		m.material_override = sil_mat

func _remove_silhouette(enemy: Node) -> void:
	if enemy.has_meta("original_materials"):
		var mat_dict = enemy.get_meta("original_materials")
		for m in mat_dict.keys():
			if is_instance_valid(m):
				m.material_override = mat_dict[m]
		enemy.remove_meta("original_materials")

func _get_all_meshes(node: Node) -> Array:
	var result = []
	if node is MeshInstance3D:
		result.append(node)
	for child in node.get_children():
		result.append_array(_get_all_meshes(child))
	return result

# ---------------------------------------------------------------------------
# Realce dos inimigos ainda NÃO selecionados: enquanto a mira do amuleto está
# ativa, todo inimigo dentro do alcance ganha um contorno brilhante por cima do
# material original (material_overlay). Sem isso, em cenário escuro o jogador
# só enxergava o inimigo quando a mira encostava nele.
# ---------------------------------------------------------------------------
const HIGHLIGHT_RANGE := 45.0
const HIGHLIGHT_META := "amulet_highlight_meshes"

var _highlighted: Array = []
var _highlight_material: ShaderMaterial

func _get_highlight_material() -> ShaderMaterial:
	if is_instance_valid(_highlight_material): return _highlight_material

	var shader = load("res://shaders/effects/enemy_highlight.gdshader")
	if not shader: return null

	# Um único material compartilhado por todos os inimigos realçados.
	_highlight_material = ShaderMaterial.new()
	_highlight_material.shader = shader
	_highlight_material.set_shader_parameter("rim_color", Color(0.5, 0.8, 1.0))
	_highlight_material.set_shader_parameter("rim_power", 2.2)
	_highlight_material.set_shader_parameter("rim_intensity", 1.2)
	_highlight_material.set_shader_parameter("fill_intensity", 0.14)
	_highlight_material.set_shader_parameter("pulse_speed", 2.0)
	_highlight_material.set_shader_parameter("pulse_amount", 0.25)
	return _highlight_material

func _update_enemy_highlights() -> void:
	var origin: Vector3 = player.global_position
	var ativos := {}

	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not (enemy is Node3D) or not is_instance_valid(enemy): continue
		# Inimigos da cena pausada atrás da arena continuam no grupo.
		if not enemy.is_inside_tree() or not enemy.can_process(): continue
		if not enemy.is_visible_in_tree(): continue
		if "dead" in enemy and enemy.dead: continue
		if origin.distance_to(enemy.global_position) > HIGHLIGHT_RANGE: continue
		# Selecionado já tem silhueta vermelha + aura própria: não precisa do realce.
		if player.amulet_selected_enemies.has(enemy): continue
		# quem vai junto tem a cor própria (`COR_COMPANHIA`)
		if _companhia.has(enemy): continue

		ativos[enemy] = true
		_apply_enemy_highlight(enemy)

	# Tira o realce de quem saiu do alcance, morreu ou acabou de ser escolhido.
	for enemy in _highlighted.duplicate():
		if not ativos.has(enemy):
			_remove_enemy_highlight(enemy)

func _apply_enemy_highlight(enemy: Node) -> void:
	if enemy.has_meta(HIGHLIGHT_META): return

	var mat := _get_highlight_material()
	if not mat: return

	var alterados := []
	for m in _get_all_meshes(enemy):
		# Respeita quem já tinha overlay próprio (não sobrescreve nem perde).
		if m.material_overlay != null: continue
		m.material_overlay = mat
		alterados.append(m)

	enemy.set_meta(HIGHLIGHT_META, alterados)
	if not _highlighted.has(enemy):
		_highlighted.append(enemy)

func _remove_enemy_highlight(enemy) -> void:
	_highlighted.erase(enemy)
	if not is_instance_valid(enemy): return
	if not enemy.has_meta(HIGHLIGHT_META): return

	for m in enemy.get_meta(HIGHLIGHT_META):
		if is_instance_valid(m):
			m.material_overlay = null
	enemy.remove_meta(HIGHLIGHT_META)

func _clear_enemy_highlights() -> void:
	for enemy in _highlighted.duplicate():
		_remove_enemy_highlight(enemy)
	_highlighted.clear()

# ---------------------------------------------------------------------------
# Feixe de mira: luz reta saindo da câmera, iluminando o caminho até onde o
# jogador está mirando. Só existe enquanto o poder do amuleto está ativo.
# ---------------------------------------------------------------------------
const AIM_BEAM_RANGE := 30.0

func _set_aim_beam_active(active: bool) -> void:
	if not active:
		var existing = _get_aim_beam()
		if existing: existing.visible = false
		return

	var beam = _get_aim_beam()
	if not beam: beam = _create_aim_beam()
	if beam: beam.visible = true

func _get_aim_beam() -> Node3D:
	if not is_instance_valid(player.camera): return null
	return player.camera.get_node_or_null("AmuletAimBeam")

func _create_aim_beam() -> Node3D:
	if not is_instance_valid(player.camera): return null

	var root := Node3D.new()
	root.name = "AmuletAimBeam"
	player.camera.add_child(root)

	# Luz de verdade: ilumina o cenário e os inimigos ao longo da mira.
	var light := SpotLight3D.new()
	light.spot_range = AIM_BEAM_RANGE
	light.spot_angle = 7.0
	light.spot_angle_attenuation = 0.6
	light.spot_attenuation = 0.8
	light.light_energy = 4.0
	light.light_color = Color(0.75, 0.55, 1.0)
	light.shadow_enabled = false # Barato: o feixe é sempre reto e curto
	light.position = Vector3(0, 0, -0.3)
	root.add_child(light)

	# Cone visível do feixe (aditivo, some conforme se afasta da câmera).
	var cone := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = 0.85
	mesh.height = AIM_BEAM_RANGE
	mesh.radial_segments = 16
	mesh.rings = 1
	cone.mesh = mesh
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.6, 0.4, 1.0, 0.06)
	mat.disable_receive_shadows = true
	cone.material_override = mat

	# Deitado no eixo -Z (frente da câmera), começando logo à frente dela.
	cone.rotation.x = deg_to_rad(-90)
	cone.position = Vector3(0, 0, -AIM_BEAM_RANGE * 0.5)
	root.add_child(cone)

	return root

# ---------------------------------------------------------------------------
# Seleção do inimigo: estouro mágico no momento do clique + aura permanente
# girando em volta de quem está marcado.
# ---------------------------------------------------------------------------
const AURA_NAME := "AmuletMagicAura"

func _play_selection_burst(enemy: Node3D) -> void:
	if not is_instance_valid(enemy): return

	var burst := Node3D.new()
	burst.name = "AmuletSelectionBurst"
	enemy.get_parent().add_child(burst)
	burst.global_position = enemy.global_position + Vector3.UP * 1.0

	# Anel de choque que abre e some
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.75
	torus.outer_radius = 0.9
	ring.mesh = torus
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.albedo_color = Color(0.9, 0.3, 1.0, 1.0)
	ring.material_override = ring_mat
	ring.scale = Vector3(0.2, 0.2, 0.2)
	burst.add_child(ring)

	# Faíscas saindo pra fora
	var sparks := CPUParticles3D.new()
	sparks.emitting = true
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 60
	sparks.lifetime = 0.7
	sparks.local_coords = false
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.5
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.gravity = Vector3(0, -1.5, 0)
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 5.0
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	var grad := Gradient.new()
	grad.offsets = [0.0, 0.5, 1.0]
	grad.colors = [Color(1.0, 0.9, 1.0, 1.0), Color(0.8, 0.2, 1.0, 1.0), Color(1.0, 0.1, 0.2, 0.0)]
	grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_LINEAR
	sparks.color_ramp = grad
	sparks.mesh = _make_spark_mesh()
	burst.add_child(sparks)

	# Clarão curto pra "vender" o impacto da escolha
	var flash := OmniLight3D.new()
	flash.light_color = Color(0.85, 0.4, 1.0)
	flash.light_energy = 8.0
	flash.omni_range = 6.0
	flash.shadow_enabled = false
	burst.add_child(flash)

	var sfx := AudioStreamPlayer3D.new()
	sfx.stream = load("res://assets/sounds/player/blade_in.mp3")
	sfx.pitch_scale = 1.6
	sfx.unit_size = 8.0
	sfx.volume_db = -4.0
	burst.add_child(sfx)
	sfx.play()

	GlobalUtils.vibrate_controller(null, 0.25, 0.4, 0.15)

	# Preso ao proprio efeito, nao a este componente: quando o burst e' liberado,
	# o tween vai junto em vez de ficar pendurado no PlayerAmulet.
	var tw := burst.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(2.4, 2.4, 2.4), 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(flash, "light_energy", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.8)
	tw.chain().tween_callback(burst.queue_free)

func _make_spark_mesh() -> Mesh:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	var mesh := SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.1
	mesh.material = mat
	return mesh

func _apply_magic_aura(enemy: Node3D) -> void:
	if not is_instance_valid(enemy): return
	if enemy.has_node(AURA_NAME): return

	var aura := Node3D.new()
	aura.name = AURA_NAME
	enemy.add_child(aura)
	aura.position = Vector3(0, 1.0, 0)

	# Dois anéis rúnicos girando em sentidos opostos
	for i in range(2):
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.85 if i == 0 else 0.6
		torus.outer_radius = 0.92 if i == 0 else 0.66
		torus.rings = 24
		ring.mesh = torus
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(1.0, 0.25, 0.35, 0.9) if i == 0 else Color(0.7, 0.35, 1.0, 0.9)
		ring.material_override = mat

		ring.rotation = Vector3(deg_to_rad(15.0 if i == 0 else -25.0), 0, deg_to_rad(10.0 * float(i)))
		ring.position.y = -0.15 if i == 0 else 0.35
		aura.add_child(ring)

		# Giro infinito (sentidos opostos) e pulsar de escala.
		#
		# `ring.create_tween()` e NAO `create_tween()`: preso ao proprio anel, o
		# tween morre junto com ele. Preso a este componente (PlayerAmulet), como
		# era antes, cada inimigo seleionado deixava DOIS tweens de loop infinito
		# pendurados aqui pra sempre — as auras sao destruidas ao viajar pra
		# arena, mas os tweens nao. Enquanto o PlayerAmulet dormia durante a
		# batalha eles ficavam congelados; ao religa-lo na volta, todos
		# retomavam no mesmo quadro e a thread principal morria seca, sem
		# imprimir nada. Era este o travamento do fim da batalha.
		var spin := ring.create_tween().set_loops()
		var dir := 1.0 if i == 0 else -1.0
		spin.tween_property(ring, "rotation:y", ring.rotation.y + dir * TAU, 2.4 + float(i)).from_current()

		var pulse := ring.create_tween().set_loops()
		pulse.tween_property(ring, "scale", Vector3(1.08, 1.08, 1.08), 0.6).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(ring, "scale", Vector3(0.94, 0.94, 0.94), 0.6).set_trans(Tween.TRANS_SINE)

	# Chamas mágicas subindo em volta do corpo
	var flames := CPUParticles3D.new()
	flames.amount = 90
	flames.lifetime = 1.1
	flames.local_coords = false
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	flames.emission_ring_radius = 0.65
	flames.emission_ring_inner_radius = 0.45
	flames.emission_ring_height = 0.1
	flames.emission_ring_axis = Vector3.UP
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.gravity = Vector3(0, 1.2, 0)
	flames.initial_velocity_min = 0.6
	flames.initial_velocity_max = 1.6
	flames.position.y = -0.9
	flames.scale_amount_min = 0.6
	flames.scale_amount_max = 1.2

	var fgrad := Gradient.new()
	fgrad.offsets = [0.0, 0.35, 0.7, 1.0]
	fgrad.colors = [
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 0.2, 0.3, 0.9),
		Color(0.7, 0.2, 1.0, 0.7),
		Color(0.3, 0.0, 0.5, 0.0)
	]
	flames.color_ramp = fgrad
	flames.mesh = _make_spark_mesh()
	flames.emitting = true
	aura.add_child(flames)

	# Luz de apoio pra aura "vazar" no cenário
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.9, 0.35, 0.9)
	glow.light_energy = 1.6
	glow.omni_range = 4.0
	glow.shadow_enabled = false
	aura.add_child(glow)

	# Entrada: a aura nasce do chão e cresce
	aura.scale = Vector3(0.1, 0.1, 0.1)
	# Preso a' aura (mesma razao do spin/pulse acima): morre junto com ela.
	var grow := aura.create_tween()
	grow.tween_property(aura, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _remove_magic_aura(enemy: Node) -> void:
	if not is_instance_valid(enemy): return
	var aura = enemy.get_node_or_null(AURA_NAME)
	if aura: aura.queue_free()

## Batalha forçada: um inimigo que andava pela cidade encostou no Maycow normal.
## Ele perde metade do sangue que ainda tinha, a pancada roda em câmera lenta
## (é o que faz este dano parecer diferente de todos os outros) e, quando a
## animação de dano termina, a viagem para a arena sai sozinha — a mesma de
## `_on_amulet_magic_released`, só que sem mira nenhuma e com esse inimigo como
## único capturado.
##
## Devolve true quando assume o toque (mesmo que o dano tenha matado o jogador),
## para o inimigo não somar o dano normal dele por cima.
func force_battle_from_touch(enemy: Node3D) -> bool:
	if GlobalEvents.forced_battle_running:
		# Já existe uma sequência em curso. Se ela ainda não viajou, este inimigo
		# entra JUNTO em vez de ser ignorado — dois encostões quase simultâneos
		# levam os dois para a arena.
		return _juntar_na_batalha_forcada(enemy)
	if not is_instance_valid(player) or not is_instance_valid(enemy):
		return false
	# Já viajando, voltando da arena, invulnerável, em cutscene ou no ultimate:
	# o toque não vira batalha nem tira vida — seria dano em cima de cinemática.
	if player.is_teleporting_enemies or player.is_playing_return_effect:
		return false
	if player.invulnerable or GlobalEvents.in_cutscene or player.is_using_ultimate:
		return false
	if player.current_health <= 0:
		return false

	GlobalEvents.forced_battle_running = true
	_toque_inimigos = [enemy]
	_toque_aceita_companhia = true

	# Metade arredondada para BAIXO: com 1 de sangue o toque não mata, senão o
	# jogador seria levado para a arena e para o game over no mesmo instante.
	var dano := int(floor(player.current_health * TOQUE_FRACAO_DANO))
	player.take_damage(dano)

	if player.current_health <= 0:
		_toque_aceita_companhia = false
		_toque_inimigos.clear()
		GlobalEvents.forced_battle_running = false
		return true

	_forced_battle_sequence()
	return true


## Um segundo (ou terceiro) inimigo encostou enquanto a sequência do primeiro
## ainda estava na câmera lenta. Ele pega carona na mesma viagem.
##
## SEM dano extra de propósito: o toque cobra metade do sangue que resta, e
## cobrar isso de novo por inimigo mataria o jogador só pelo azar de dois
## chegarem juntos — que é exatamente o caso que isto existe para atender.
func _juntar_na_batalha_forcada(enemy: Node3D) -> bool:
	if not _toque_aceita_companhia:
		return false
	if not is_instance_valid(player) or not is_instance_valid(enemy):
		return false
	if _toque_inimigos.has(enemy):
		return false
	if ("dead" in enemy) and enemy.dead:
		return false
	# Mesmo teto da seleção pelo amuleto: a arena não recebe mais que isso.
	if _toque_inimigos.size() >= player.max_amulet_targets:
		return false

	_toque_inimigos.append(enemy)
	return true


## Corre solta (sem await de quem chamou): segura a animação de dano em câmera
## lenta, espera ela acabar e só então entrega os inimigos para a viagem.
##
## A lista não é parâmetro porque ela cresce DURANTE esta espera: quem encostar
## no Maycow enquanto a câmera lenta roda entra em `_toque_inimigos` pelo
## `_juntar_na_batalha_forcada()` e viaja junto.
func _forced_battle_sequence() -> void:
	var tree := get_tree()

	# Câmera lenta momentânea. Os efeitos que o `take_damage` acabou de soltar
	# (overlay de sangue, motion blur, tremor) andam em tempo de jogo, então é
	# justamente eles que ficam lentos; o timer abaixo ignora o time_scale e
	# conta segundos de verdade.
	Engine.time_scale = TOQUE_TIME_SCALE
	AudioServer.playback_speed_scale = TOQUE_TIME_SCALE
	_em_camera_lenta = true
	GlobalUtils.vibrate_controller(null, 0.9, 0.9, 0.5)

	await tree.create_timer(TOQUE_SLOWMO_SEGUNDOS, true, false, true).timeout

	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	_em_camera_lenta = false

	# Deixa a animação de dano terminar em velocidade normal antes da viagem.
	await tree.create_timer(TOQUE_ESPERA_FIM_DANO, true, false, true).timeout

	if not is_instance_valid(player) or player.current_health <= 0:
		GlobalEvents.forced_battle_running = false
		return

	# A viagem começa aqui: a partir deste ponto não entra mais ninguém.
	_toque_aceita_companhia = false

	# Qualquer um deles pode ter morrido ou sumido durante a câmera lenta (tiro
	# do próprio jogador, o spawner liberando quem ficou longe). Sem ninguém de
	# pé, não há batalha.
	var levar: Array[Node] = []
	for e in _toque_inimigos:
		if is_instance_valid(e) and not (("dead" in e) and e.dead):
			levar.append(e)
	_toque_inimigos.clear()

	if levar.is_empty():
		GlobalEvents.forced_battle_running = false
		return

	player.amulet_selected_enemies.clear()
	for e in levar:
		player.amulet_selected_enemies.append(e)
	await _on_amulet_magic_released()

	GlobalEvents.forced_battle_running = false


## A câmera lenta do toque está no ar (ver `_exit_tree`).
var _em_camera_lenta := false


## (2026-12-08) A cena saiu no meio da batalha forçada (entrou na igreja na
## câmera lenta): a corrotina morre junto com este nó e ninguém devolvia o
## tempo — o jogo seguia a 25% (pause lento, som arrastado) e a batalha ficava
## "rodando" pra sempre. Antes da viagem começar, desfaz tudo aqui.
func _exit_tree() -> void:
	if _em_camera_lenta:
		_em_camera_lenta = false
		Engine.time_scale = 1.0
		AudioServer.playback_speed_scale = 1.0
	if GlobalEvents.forced_battle_running and _toque_aceita_companhia:
		_toque_aceita_companhia = false
		_toque_inimigos.clear()
		GlobalEvents.forced_battle_running = false


## Grava o ponto da cidade de onde o jogador partiu pra arena.
##
## A arena nao serve de checkpoint (ver `SaveManager._pode_virar_checkpoint`),
## entao quem fecha o jogo la dentro precisa de um lugar pra voltar — e esse
## lugar e aqui, com o Maycow normal ainda de pe no mapa. Sem isto o save
## apontaria pro ultimo checkpoint antigo, e o jogador perderia todo o caminho
## que andou ate encontrar a briga.
##
## So a partir do capitulo 1, por dois motivos que se somam: no prologo a arena
## E o checkpoint certo, e `stage_1_saved_position` so tem sentido no mapa da
## cidade — e e la que a posicao vai ser lida de volta (`stage_1.setup_player_spawn`).
func _grava_checkpoint_antes_da_arena() -> void:
	if not SaveManager.prolog_finished:
		return
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var cena := get_tree().current_scene
	if cena == null or not cena.scene_file_path.contains("stage_1"):
		return
	SaveManager.save_player_position(player.global_position, player.global_rotation.y)


func _on_amulet_magic_released() -> void:
	if player.amulet_selected_enemies.size() == 0:
		return

	# quem foi marcado por estar perto de um escolhido viaja junto
	for e in _companhia:
		if _pode_ir_junto(e) and player.amulet_selected_enemies.size() < player.max_amulet_targets:
			player.amulet_selected_enemies.append(e)
	_companhia.clear()
	_apagar_lacos()

	# A arena constrói um Maycow de combate novo: este é o sangue dele. Vale
	# tanto pro toque forçado quanto pro uso manual do amuleto — sem isto o
	# Maycow da arena sempre nascia com vida cheia, ignorando o dano que o
	# Maycow normal já tinha levado na cidade.
	GlobalEvents.forced_battle_health = player.current_health

	# Guardamos os inimigos para transferir
	_clear_enemy_highlights()

	GlobalEvents.amulet_captured_enemies.clear()
	for e in player.amulet_selected_enemies:
		if is_instance_valid(e):
			_remove_silhouette(e)
			_remove_magic_aura(e)
			GlobalEvents.amulet_captured_enemies.append(e)

	player.amulet_selected_enemies.clear()
	_clear_amulet_hover()

	# Limpa os estados do Player para quando voltar da Arena
	player.is_aiming = false
	player.is_first_person = false
	if is_instance_valid(player.camera_third_person):
		player.camera_third_person.make_current()
		player.camera_third_person.fov = 75.0
	if is_instance_valid(player.hand_with_magic):
		player.hand_with_magic.visible = false
	if is_instance_valid(player.hand_with_pistol):
		player.hand_with_pistol.visible = false
	if is_instance_valid(player.amulet_crosshair): player.amulet_crosshair.visible = false
	if player.point: player.point.visible = false
	if is_instance_valid(player.amulet_counter_label): player.amulet_counter_label.visible = false

	# Desativa o Motion Blur ao sair
	if is_instance_valid(player.hud_layer):
		var motion_blur = player.hud_layer.get_node_or_null("MotionBlurOverlay")
		if motion_blur:
			motion_blur.material.set_shader_parameter("blur_strength", 0.0)
			motion_blur.visible = false

	_hide_amulet_magic()

	GlobalEvents.previous_is_maycow_normal = GlobalEvents.is_maycow_normal

	# Checkpoint da IDA: grava onde o Maycow normal esta, ainda na cidade, antes
	# de a viagem comecar. E o que faz o "Carregar" devolver o jogador a este
	# ponto se ele fechar o jogo dentro da arena.
	_grava_checkpoint_antes_da_arena()

	player.is_teleporting_enemies = true

	# A magia NAO enche na ida: ela e' sempre o ultimo valor, e so' a seringa de
	# magia a devolve (`SaveManager.RECARGA_SERINGA_MAGIA`).

	var tree = get_tree()
	var root = tree.root
	var current = tree.current_scene

	# ---- TRANSIÇÃO CINEMÁTICA DIMENSIONAL ----
	player.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = 0.2 # Slow motion global

	var cine_cam = Camera3D.new()
	var cam_attr = CameraAttributesPractical.new()
	cam_attr.dof_blur_far_enabled = true
	cam_attr.dof_blur_far_distance = 1.0
	cam_attr.dof_blur_far_transition = 10.0 # Motion blur pesado artificial
	cine_cam.attributes = cam_attr
	cine_cam.fov = 95.0

	var center_pos = Vector3.ZERO
	for e in GlobalEvents.amulet_captured_enemies:
		center_pos += e.global_position
	center_pos /= GlobalEvents.amulet_captured_enemies.size()

	# Entra na árvore ANTES de receber posição global: fora dela o Node3D não
	# tem transform global e o motor reclama ("!is_inside_tree()").
	current.add_child(cine_cam)
	cine_cam.global_position = center_pos + Vector3(0, 1.5, 4.5)
	cine_cam.look_at(center_pos + Vector3(0, 1.0, 0), Vector3.UP)
	cine_cam.make_current()

	# Overlay de "velocidade absurda pra cima": motion blur direcional + streaks
	var warp_rect := _create_warp_overlay()

	var travel_audio = AudioStreamPlayer.new()
	travel_audio.stream = load("res://assets/sounds/player/espaco_travel.mp3")
	travel_audio.pitch_scale = 0.55 # Bem mais grave
	travel_audio.volume_db = 8.0    # E mais alto
	travel_audio.bus = _ensure_warp_audio_bus() # Bus com distorção + grave
	travel_audio.process_mode = Node.PROCESS_MODE_ALWAYS
	current.add_child(travel_audio)
	travel_audio.play()
	travel_audio.finished.connect(travel_audio.queue_free)

	GlobalUtils.vibrate_controller(null, 0.9, 0.9, 0.6)

	var tween = tree.create_tween().set_parallel(true).set_ignore_time_scale(true)
	var anim_time = 1.2
	for e in GlobalEvents.amulet_captured_enemies:
		if is_instance_valid(e):
			e.process_mode = Node.PROCESS_MODE_DISABLED
			var target_y = e.global_position.y + 35.0
			tween.tween_property(e, "global_position:y", target_y, anim_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			tween.tween_property(e, "rotation:y", e.rotation.y + deg_to_rad(1080), anim_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			tween.tween_property(e, "scale", Vector3(0.05, 5.0, 0.05), anim_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)

	tween.tween_property(cine_cam, "global_position:y", cine_cam.global_position.y + 35.0, anim_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.tween_property(cine_cam, "fov", 130.0, anim_time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)

	if is_instance_valid(warp_rect):
		var mat := warp_rect.material as ShaderMaterial
		# Sobe rápido: o borrão vertical e a curvatura de túnel abrem primeiro,
		# os streaks de energia entram logo em seguida.
		tween.tween_property(mat, "shader_parameter/streak", 1.0, anim_time * 0.8).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tween.tween_property(mat, "shader_parameter/intensity", 1.0, anim_time * 0.5).set_trans(Tween.TRANS_SINE)
		tween.tween_property(mat, "shader_parameter/warp", 1.0, anim_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(mat, "shader_parameter/aberration", 0.018, anim_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		# Estouro branco só no finalzinho, escondendo a troca de cena
		tween.tween_property(mat, "shader_parameter/flash", 1.0, anim_time * 0.22).set_delay(anim_time * 0.78).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	await tween.finished

	if is_instance_valid(warp_rect):
		warp_rect.queue_free()

	for e in GlobalEvents.amulet_captured_enemies:
		if is_instance_valid(e):
			e.scale = Vector3.ONE
			e.rotation.x = 0
			e.rotation.z = 0

	if is_instance_valid(cine_cam):
		cine_cam.queue_free()

	player.process_mode = Node.PROCESS_MODE_INHERIT
	Engine.time_scale = 1.0 # Retorna ao normal
	AudioServer.playback_speed_scale = 1.0 # Garante que o áudio não fique em câmera lenta

	player.is_teleporting_enemies = false

	# Instancia o campo de batalha antes de pausarmos a cena atual
	var battlefield_scene = load("res://scenes/stages/battlefield/battlefield_1.tscn").instantiate()

	# Pausa a cena atual escondendo e desligando o processamento, SEM tirá-la
	# da árvore (root.remove_child). Removê-la fazia o chão (Terrain3D) perder
	# a textura quando a cena era readicionada depois da batalha.
	current.visible = false
	current.process_mode = Node.PROCESS_MODE_DISABLED
	GlobalUtils.set_canvas_layers_hidden(current, true)
	if is_instance_valid(player):
		player.remove_from_group("player")
	GlobalEvents.paused_scene_for_amulet = current

	root.add_child(battlefield_scene)
	tree.current_scene = battlefield_scene

func play_return_from_arena_effect() -> void:
	# Volta da arena: a batalha forçada acabou aqui. Zerar a trava neste ponto
	# garante que um travamento no meio da sequência não desligue a mecânica
	# para o resto da partida.
	GlobalEvents.forced_battle_running = false

	# A magia gasta na arena continua gasta na volta: ela e' sempre o ultimo
	# valor, e so' a seringa de magia a devolve.

	# Devolve o que ele estava com a mão antes de partir (normalmente o amuleto).
	# A arena trocou pela arma sozinha na chegada; sem esta metade ele voltaria
	# pra cidade armado e sem poder — e o próximo inimigo da rua não teria como
	# ser levado pra lugar nenhum.
	SaveManager.sair_da_arena()
	if is_instance_valid(player):
		# o pente que o Maycow de combate deixou (ver `player.carregar_pentes`)
		player.carregar_pentes()
		player.update_ammo_ui()

	player.is_playing_return_effect = true
	_carencia_apos_voltar()
	# a briga acabou: a rua respira antes do próximo inimigo (2026-12-06)
	get_tree().call_group("enemy_spawner", "respiro_pos_batalha")
	GlobalUtils.vibrate_controller(null, 0.8, 0.8, 1.0)
	# Sem tremor de camera aqui: a volta da arena e o flash + camera lenta +
	# motion blur, e o shake (que mexe em h_offset/v_offset da camera do player,
	# agora a MESMA camera da cena restaurada) so sujava o efeito.

	# Câmera lenta momentânea ao voltar da arena
	Engine.time_scale = 0.3
	var time_tween = create_tween().set_ignore_time_scale(true)
	time_tween.tween_interval(0.5)
	time_tween.tween_callback(func(): Engine.time_scale = 1.0)

	# Flash branco de transição
	var flash = ColorRect.new()
	flash.color = Color(1.0, 1.0, 1.0, 1.0)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if player.hud_layer: player.hud_layer.add_child(flash)

	var tw = create_tween()
	tw.tween_property(flash, "color:a", 0.0, 1.5)
	tw.tween_callback(flash.queue_free)

	# Motion blur momentâneo
	if is_instance_valid(player.hud_layer):
		player.hud_layer.visible = true
		var motion_blur = player.hud_layer.get_node_or_null("MotionBlurOverlay")
		if motion_blur:
			motion_blur.visible = true
			motion_blur.material.set_shader_parameter("blur_strength", 1.8)
			var blur_tween = create_tween()
			blur_tween.tween_property(motion_blur.material, "shader_parameter/blur_strength", 0.0, 2.5).set_trans(Tween.TRANS_SINE)
			blur_tween.finished.connect(func():
				motion_blur.visible = false
				player.is_playing_return_effect = false
			)
		else:
			player.is_playing_return_effect = false
	else:
		player.is_playing_return_effect = false

	await _play_iron_rusks_tally()

	# a volta da arena atualiza o save, sem virar ponto novo do historico
	SaveManager.save_game("", false)

## Liga a carência de dano da volta e a desliga sozinha depois.
##
## Roda solta (sem `await` de quem chama): o efeito de retorno segue normalmente
## enquanto isto conta. Enquanto `invulnerable` está ligado, o jogador não leva
## dano, não é empurrado e nem é arrastado para uma batalha forçada por toque
## (ver `force_battle_from_touch` e `enemy._acertar_player`).
func _carencia_apos_voltar() -> void:
	if not is_instance_valid(player):
		return
	player.invulnerable = true

	# Tempo REAL: a volta roda em câmera lenta (time_scale 0.3) e o timer com
	# `process_always` + `ignore_time_scale` conta os 3 s de relógio de verdade.
	await get_tree().create_timer(VOLTA_CARENCIA_SEGUNDOS, true, false, true).timeout

	if is_instance_valid(player):
		player.invulnerable = false


## Ligado enquanto a contagem está na tela (o `player_rusks_na_hora` espera).
var contando_rusks := false

func _play_iron_rusks_tally() -> void:
	var earned = SaveManager.iron_rusks_pending
	if earned <= 0 and SaveManager.drops_para_mostrar.is_empty(): return
	if not is_instance_valid(player.iron_rusks_value_label): return

	var target_layer = player.iron_rusks_value_label.get_parent()
	if not target_layer: return

	# o que os inimigos da arena deixaram (`drops_da_arena.gd`): embaixo da
	# contagem, ícone e quantidade de cada coisa
	if not SaveManager.drops_para_mostrar.is_empty():
		_mostra_drops(target_layer, SaveManager.drops_para_mostrar)
		SaveManager.drops_para_mostrar = {}
	if earned <= 0: return

	contando_rusks = true
	# veio de finalização: o número sai maior e vermelho (2026-12-06)
	var da_finalizacao: bool = SaveManager.rusks_da_finalizacao_pendentes > 0
	SaveManager.rusks_da_finalizacao_pendentes = 0
	var tally_label = Label.new()
	tally_label.add_theme_font_size_override("font_size", 104 if da_finalizacao else 80)
	tally_label.add_theme_color_override("font_color", Color(1.0, 0.16, 0.12, 1.0) if da_finalizacao else Color(1.0, 0.85, 0.3, 1.0))
	tally_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	tally_label.add_theme_constant_override("outline_size", 10)
	tally_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	tally_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tally_label.pivot_offset = Vector2(60, 40)
	tally_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tally_label.text = "+0"
	target_layer.add_child(tally_label)

	var count_tween = create_tween().set_ignore_time_scale(true)
	count_tween.tween_method(func(v): tally_label.text = "+" + str(int(v)), 0.0, float(earned), 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await count_tween.finished

	# Voa até o contador do canto e soma
	var start_pos = tally_label.global_position
	var end_pos = player.iron_rusks_value_label.global_position + Vector2(20, 15)

	var fly_tween = create_tween().set_ignore_time_scale(true).set_parallel(true)
	fly_tween.tween_property(tally_label, "global_position", end_pos, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	fly_tween.tween_property(tally_label, "scale", Vector2(0.3, 0.3), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	fly_tween.tween_property(tally_label, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	await fly_tween.finished

	tally_label.queue_free()
	contando_rusks = false

	SaveManager.iron_rusks_display += earned
	SaveManager.iron_rusks_pending -= earned

	# Efeito de "pop" no número do canto ao receber a soma
	var pop_tween = create_tween().set_ignore_time_scale(true)
	pop_tween.tween_property(player.iron_rusks_value_label, "scale", Vector2(1.4, 1.4), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop_tween.tween_property(player.iron_rusks_value_label, "scale", Vector2(1.0, 1.0), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)


## A fileira do que entrou no inventário, no meio da tela, logo abaixo da
## contagem dos rusks: ícone do item e a quantidade. 2026-12-07: um item de
## cada vez — entra com fade, a quantidade conta rápido de 0 até o total (como
## a dos rusks), e só então vem o próximo; no fim a fileira fica um instante e
## some. Tempo real: a volta da arena é câmera lenta.
const DROP_ENTRA := 0.16
const DROP_CONTA := 0.32
const DROPS_NA_TELA := 1.8

func _mostra_drops(camada: Node, drops: Dictionary) -> void:
	var linha := HBoxContainer.new()
	linha.name = "DropsDaArena"
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 42)
	linha.anchor_left = 0.0
	linha.anchor_right = 1.0
	linha.anchor_top = 0.5
	linha.anchor_bottom = 0.5
	linha.offset_top = 118.0
	linha.offset_bottom = 198.0
	camada.add_child(linha)
	var tw := linha.create_tween().set_ignore_time_scale(true)
	for id in drops:
		var info: Dictionary = SaveManager.item_db.get(String(id), {})
		var par := HBoxContainer.new()
		par.mouse_filter = Control.MOUSE_FILTER_IGNORE
		par.alignment = BoxContainer.ALIGNMENT_CENTER
		par.add_theme_constant_override("separation", 10)
		var icone := TextureRect.new()
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icone.custom_minimum_size = Vector2(76, 76)
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var caminho := String(info.get("icon_path", ""))
		if caminho != "" and ResourceLoader.exists(caminho):
			icone.texture = load(caminho)
		par.add_child(icone)
		var qtd := Label.new()
		qtd.text = "0"
		qtd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		qtd.add_theme_font_size_override("font_size", 46)
		qtd.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75, 1.0))
		qtd.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		qtd.add_theme_constant_override("outline_size", 9)
		par.add_child(qtd)
		# já ocupa o lugar dele na fileira (nada pula de lado quando o próximo
		# aparece), só que invisível até a vez dele
		par.modulate.a = 0.0
		linha.add_child(par)
		var total := int(drops[id])
		tw.tween_property(par, "modulate:a", 1.0, DROP_ENTRA)
		tw.tween_method(func(v: float) -> void: qtd.text = str(int(round(v))),
			0.0, float(total), DROP_CONTA if total > 1 else 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(_pulo_do_drop.bind(qtd))
	tw.tween_interval(DROPS_NA_TELA)
	tw.tween_property(linha, "modulate:a", 0.0, 0.5)
	tw.tween_callback(linha.queue_free)


func _pulo_do_drop(rotulo: Label) -> void:
	if not is_instance_valid(rotulo):
		return
	rotulo.pivot_offset = rotulo.size * 0.5
	rotulo.scale = Vector2(1.3, 1.3)
	var t := rotulo.create_tween().set_ignore_time_scale(true)
	t.tween_property(rotulo, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _create_warp_overlay() -> ColorRect:
	# ColorRect em tela cheia que roda o shader de velocidade extrema. Fica num
	# CanvasLayer próprio (bem acima do HUD) e roda mesmo com a cena pausada.
	var layer := CanvasLayer.new()
	layer.layer = 128
	layer.process_mode = Node.PROCESS_MODE_ALWAYS

	var rect := ColorRect.new()
	rect.name = "AmuletWarpOverlay"
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/effects/warp_speed.gdshader")
	mat.set_shader_parameter("intensity", 0.0)
	mat.set_shader_parameter("streak", 0.0)
	mat.set_shader_parameter("aberration", 0.0)
	mat.set_shader_parameter("warp", 0.0)
	mat.set_shader_parameter("flash", 0.0)
	# Cada transição começa os streaks numa fase diferente
	mat.set_shader_parameter("time_offset", randf() * 10.0)
	rect.material = mat

	layer.add_child(rect)
	get_tree().root.add_child(layer)

	# Liberar o rect (fim do efeito) leva junto o CanvasLayer criado aqui.
	rect.tree_exited.connect(func():
		if is_instance_valid(layer):
			layer.queue_free()
	)
	return rect


func _ensure_warp_audio_bus() -> StringName:
	# Bus dedicado com distorção pesada + corte de agudos, deixando o som da
	# transição sujo e grave. Criado uma única vez por sessão.
	var bus_name := "AmuletWarp"
	var idx := AudioServer.get_bus_index(bus_name)
	if idx != -1:
		return bus_name

	idx = AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")

	var dist := AudioEffectDistortion.new()
	dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
	dist.drive = 0.85
	dist.pre_gain = 6.0
	dist.post_gain = -2.0
	AudioServer.add_bus_effect(idx, dist)

	var low := AudioEffectLowPassFilter.new()
	low.cutoff_hz = 2200.0
	low.resonance = 0.6
	AudioServer.add_bus_effect(idx, low)

	var amp := AudioEffectAmplify.new()
	amp.volume_db = 4.0
	AudioServer.add_bus_effect(idx, amp)

	return bus_name
