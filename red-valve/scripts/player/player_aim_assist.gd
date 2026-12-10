extends Node

# Assistente de mira (aim assist) por magnetismo suave: quando há um inimigo
# perto do centro da tela, a câmera TENDE ao centro do modelo dele (metade da
# altura), sem nunca travar - é ajuda, não trava-mira. Três coisas garantem
# isso: zona morta no miolo, passo limitado a uma fração do erro restante, e
# enfraquecimento enquanto o jogador está girando a câmera.
#
# Quando fica ativo:
#   - Maycow NÃO normal (parasita): sempre, já que o combate é mais frenético.
#   - Maycow normal: só enquanto está mirando (is_aiming).
#
# Liga/desliga e intensidade em Configurações > Gameplay:
# SaveManager.config["aim_assist"] e ["aim_assist_strength"] (0.1 a 2.0; o
# padrão é o mínimo). A intensidade escala o puxão inteiro; o cone que procura
# alvos escala junto só de 0.5 pra cima: abaixo disso ele ficaria menor que a
# STICKY_ZONE_DEG e o assist sumiria de vez em vez de ficar fraco.

const Realidade := preload("res://scripts/systems/realidade_do_amuleto.gd")

const MAX_DISTANCE := 45.0          # Alcance máximo pra considerar um alvo
const BASE_ANGLE_DEG := 7.0         # Cone ao redor do centro da tela (x intensidade)
const MAX_PULL_DEG_PER_SEC := 110.0 # Teto da correção (x intensidade)
const MIN_STRENGTH := 0.1           # O nível mais fraco do menu (10%) — e o padrão
const MIN_CONE_STRENGTH := 0.5      # Abaixo disto só o puxão enfraquece
const FALLBACK_HEIGHT := 1.8        # Altura assumida quando não dá pra medir o modelo
const STICKY_ZONE_DEG := 1.2        # Perto demais do centro: o assist para de puxar
const BREAK_FREE_FACTOR := 0.65     # O quanto o assist enfraquece quando o jogador está girando a câmera

var player: CharacterBody3D
var _target: Node3D = null
# Altura de cada inimigo, medida uma vez a partir das malhas (AABB) e guardada
# pelo id da instância - medir todo frame sairia caro.
var _height_cache: Dictionary = {}

func _ready() -> void:
	player = get_parent()

func _physics_process(delta: float) -> void:
	_target = null

	if not _is_active(): return

	var cam := player.get_viewport().get_camera_3d() if player.get_viewport() else null
	if not is_instance_valid(cam): return

	_target = _find_best_target(cam)
	if not _target: return

	_pull_towards(cam, _target, delta)

func get_current_target() -> Node3D:
	return _target

## O parasita (2026-12-07: "o assistente não está funcionando com ele"): ele
## mira correndo, girando e em primeira pessoa, e no nível padrão do menu (10%)
## o puxão era de ~5 graus por segundo num cone de 3,5 — some no meio da briga.
## Pra ele o cone dobra e o puxão triplica; o menu continua escalando os dois.
const PARASITA_CONE := 2.0
const PARASITA_PUXAO := 3.0

## Com a cogblade empunhada pelo parasita o assist vai sempre ao MÁXIMO do menu,
## ignorando o liga/desliga e a intensidade (2026-12-10); em qualquer outro caso
## vale o que está na configuração.
const MAX_STRENGTH := 2.0

func _cogblade_no_parasita() -> bool:
	return not GlobalEvents.is_maycow_normal and is_instance_valid(player) \
		and SaveManager.cogblade_como_arma()

func _intensidade_menu() -> float:
	if _cogblade_no_parasita(): return MAX_STRENGTH
	return clampf(float(SaveManager.config.get("aim_assist_strength", MIN_STRENGTH)), MIN_STRENGTH, MAX_STRENGTH)

func _strength() -> float:
	var s := _intensidade_menu()
	return s * (1.0 if GlobalEvents.is_maycow_normal else PARASITA_PUXAO)

func _cone_deg() -> float:
	var s := _intensidade_menu()
	return BASE_ANGLE_DEG * maxf(s, MIN_CONE_STRENGTH) * (1.0 if GlobalEvents.is_maycow_normal else PARASITA_CONE)

func _is_active() -> bool:
	if not is_instance_valid(player): return false
	if not SaveManager.config.get("aim_assist", true) and not _cogblade_no_parasita(): return false
	if GlobalEvents.in_cutscene: return false
	if player.is_using_ultimate or player.camera_bullet_time_ON: return false
	if player.is_reloading: return false
	# Durante a seleção do amuleto quem manda é a mira do poder, não o aim assist
	if player.amulet_magic_active: return false

	if GlobalEvents.is_maycow_normal:
		return player.is_aiming
	return true

func _find_best_target(cam: Camera3D) -> Node3D:
	var origin := cam.global_position
	var forward := -cam.global_transform.basis.z
	var max_angle := deg_to_rad(_cone_deg())

	var best: Node3D = null
	var best_angle := max_angle

	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not (enemy is Node3D) or not is_instance_valid(enemy): continue
		# Inimigos da cena pausada atrás da arena continuam no grupo, mas com o
		# processamento desligado - eles não podem virar alvo.
		if not enemy.is_inside_tree() or not enemy.can_process(): continue
		if not enemy.is_visible_in_tree(): continue
		# Inimigos usam a flag "dead" (ver zombie.gd); mortos não atraem a mira.
		if "dead" in enemy and enemy.dead: continue
		# De sombra, na outra realidade (sem o amuleto): o tiro passa por ele.
		if Realidade.em_outra_realidade(enemy): continue

		var aim_point: Vector3 = _aim_point(enemy)
		var to_target := aim_point - origin
		var dist := to_target.length()
		if dist < 1.0 or dist > MAX_DISTANCE: continue

		var angle := forward.angle_to(to_target / dist)
		if angle >= best_angle: continue
		if not _has_line_of_sight(origin, aim_point, enemy): continue

		best_angle = angle
		best = enemy

	return best

func _aim_point(enemy: Node3D) -> Vector3:
	# Centro do inimigo: metade da altura do modelo 3D, não a base nem a cabeça.
	return enemy.global_position + Vector3.UP * (_enemy_height(enemy) * 0.5)

func _enemy_height(enemy: Node3D) -> float:
	var id := enemy.get_instance_id()
	if _height_cache.has(id): return _height_cache[id]

	var height := 0.0
	for mesh in enemy.find_children("*", "MeshInstance3D", true, false):
		if not (mesh is MeshInstance3D) or mesh.mesh == null: continue
		var aabb: AABB = mesh.get_aabb()
		# Altura da malha no espaço do inimigo (aguenta modelo escalado/rotacionado)
		var local: Transform3D = enemy.global_transform.affine_inverse() * mesh.global_transform
		height = maxf(height, (local * aabb).end.y)

	if height <= 0.1: height = FALLBACK_HEIGHT
	_height_cache[id] = height
	return height

func _has_line_of_sight(from: Vector3, to: Vector3, enemy: Node3D) -> bool:
	var space := player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	var hit := space.intersect_ray(query)
	if hit.is_empty(): return true
	var collider = hit.get("collider")
	if collider == null: return true
	# Bateu no próprio inimigo (ou num filho dele): caminho livre.
	return collider == enemy or (collider is Node and enemy.is_ancestor_of(collider))

func _pull_towards(cam: Camera3D, target: Node3D, delta: float) -> void:
	var origin := cam.global_position
	var aim_point: Vector3 = _aim_point(target)
	var to_target := (aim_point - origin).normalized()
	var forward := -cam.global_transform.basis.z

	var angle := forward.angle_to(to_target)

	# Zona morta no miolo: com a mira já praticamente no centro do inimigo o
	# assist solta - é isso que evita a sensação de mira "presa" nele.
	var sticky := deg_to_rad(STICKY_ZONE_DEG)
	if angle < sticky: return

	# Tendência, não trava: o passo é uma fração do erro que ainda falta, então
	# a mira converge suave pro centro do inimigo e nunca é cravada nele.
	var cone := deg_to_rad(_cone_deg())
	var closeness: float = 1.0 - clampf(angle / cone, 0.0, 1.0)
	# Perto do centro o puxão AFROUXA (em vez de apertar), o que deixa o
	# ajuste fino sempre nas mãos do jogador.
	var falloff: float = smoothstep(0.0, 1.0, closeness) * (1.0 - closeness * 0.55)

	var pull := deg_to_rad(MAX_PULL_DEG_PER_SEC) * _strength() * falloff * delta
	# Nunca mais que uma fração do erro restante por frame: sem "snap".
	var max_step: float = minf(pull, (angle - sticky) * 0.5)
	# O jogador girando a câmera sempre vence o assist.
	max_step *= 1.0 - BREAK_FREE_FACTOR * _look_input_strength()
	if max_step <= 0.0: return

	# --- Horizontal: gira o corpo do player (mesma convenção do olhar manual) ---
	var flat_forward := Vector2(forward.x, forward.z)
	var flat_target := Vector2(to_target.x, to_target.z)
	if flat_forward.length() > 0.001 and flat_target.length() > 0.001:
		var yaw_delta := flat_forward.angle_to(flat_target)
		player.rotate_y(-clampf(yaw_delta, -max_step, max_step))

	# --- Vertical: inclina a câmera ativa, respeitando os mesmos limites do olhar ---
	var pitch_current := asin(clampf(forward.y, -1.0, 1.0))
	var pitch_target := asin(clampf(to_target.y, -1.0, 1.0))
	var pitch_delta := clampf(pitch_target - pitch_current, -max_step, max_step)
	# Mesmos limites do olhar manual (player._limites_pitch): tinha cópia dos
	# números aqui, e bastava mexer num lado pra assist e jogador discordarem —
	# a mira empurrava a câmera até um ângulo que o jogador não conseguia manter.
	var lim: Vector2 = player._limites_pitch(cam)
	cam.rotation.x = clampf(cam.rotation.x + pitch_delta, deg_to_rad(lim.x), deg_to_rad(lim.y))

func _look_input_strength() -> float:
	# 0 = jogador parado (assist no máximo), 1 = girando a câmera com força
	# (assist quase todo desligado, pra não brigar com quem está mirando).
	var joy := Vector2.ZERO
	if not GlobalEvents.in_cutscene and not GlobalEvents.telefone_cutscene_active:
		joy = Input.get_vector("ui_look_left", "ui_look_right", "ui_look_up", "ui_look_down")
	var by_joy: float = clampf(joy.length(), 0.0, 1.0)
	var by_mouse: float = clampf(Input.get_last_mouse_velocity().length() / 900.0, 0.0, 1.0)
	return maxf(by_joy, by_mouse)
