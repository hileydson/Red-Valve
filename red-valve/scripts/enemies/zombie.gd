

extends CharacterBody3D

@onready var player = get_tree().get_first_node_in_group("player")

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var health_bar_sprite: Sprite3D = $HealthBarSprite
@onready var animation_tree: AnimationTree = $"zombie/AnimationTree"
@onready var health_bar: ProgressBar = $HealthBarViewport/HealthBar
@onready var blood_out: AudioStreamPlayer3D = $blood_out
@onready var collision_shape_3d: CollisionShape3D = $CollisionShape3D
@onready var growl_1: AudioStreamPlayer3D = $growl_1
@onready var growl_2: AudioStreamPlayer3D = $growl_2
@onready var steps: AudioStreamPlayer3D = $steps
@onready var growl_3: AudioStreamPlayer3D = $growl_3
@onready var drop_dead: AudioStreamPlayer3D = $drop_dead

const SPEED = 2.0
const ACCEL = 4.0

@export var distance_to_aproach = 15

@export var max_health = 50
@export var iron_rusks_value: int = 2
var current_health = max_health
var update_timer = 0.0

signal died

var playback
var dead:bool = false
var cutscene_mode:bool = false

func _ready() -> void:
	playback = animation_tree["parameters/playback"]
	# Configura os valores iniciais da barra
	health_bar.max_value = max_health
	health_bar.value = current_health
	# Opcional: esconder a barra se estiver com vida cheia
	health_bar_sprite.hide()

func _physics_process(delta: float) -> void:
	
	if dead: 
		steps.stop()
		return
	
	# 1. Gravidade sempre ativa
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0

	# Modo cutscene: só olha para o player, sem movimento/ataque
	if cutscene_mode:
		if player:
			var look_pos = player.global_position
			look_pos.y = global_position.y
			if global_position.distance_to(look_pos) > 0.5:
				look_at(look_pos, Vector3.UP)
		move_and_slide()
		return

	var distancia_to_player = self.global_position.distance_to(player.global_position)
	
	if player and nav_agent:
		
		# 2. Atualiza o destino apenas 5 vezes por segundo (Economiza CPU)
		update_timer += delta
		if update_timer >= 0.2:
			nav_agent.target_position = player.global_position
			update_timer = 0.0
		
		# 3. Calcula o movimento se ainda não chegou no alvo
		if not nav_agent.is_navigation_finished() and (distancia_to_player<distance_to_aproach):
			
			#ataca se tiver perto
			if distancia_to_player < 5:
				steps.stop()
				growl_1.play()
				playback.travel("attack_2")
			else:
				var next_p = nav_agent.get_next_path_position()
				var direction = (next_p - global_position)
				
				direction.y = 0 # FORÇA o inimigo a não subir
				direction = direction.normalized()
				
				# Aplica a velocidade suavemente
				velocity.x = lerp(velocity.x, direction.x * SPEED, delta * ACCEL)
				velocity.z = lerp(velocity.z, direction.z * SPEED, delta * ACCEL)
				
				# 4. Rotação (Olha para o player, mas mantém o corpo reto)
				var look_pos = player.global_position
				look_pos.y = global_position.y
				if global_position.distance_to(look_pos) > 0.5:
					look_at(look_pos, Vector3.UP)
				
				if steps.playing == false and !dead: 
					steps.play()
					playback.travel("walk")
		else:
			steps.stop()			
			playback.travel("idle")
			# Para gradualmente ao chegar
			velocity.x = move_toward(velocity.x, 0, SPEED)
			velocity.z = move_toward(velocity.z, 0, SPEED)

	# 5. Move o corpo físico
	move_and_slide()
	
	
func take_damage(amount):
	if growl_3.playing == false: growl_3.play()
	blood_out.play()
	current_health -= amount
	current_health = clamp(current_health, 0, max_health)
	
	# a barra de vida do inimigo só aparece com o Maycow parasita
	# (a mesma regra da `global_enemy_health.gd`)
	if not GlobalEvents.is_maycow_normal:
		health_bar_sprite.show()
	
	# Animação suave da barra diminuindo
	var tween = create_tween()
	tween.tween_property(health_bar, "value", current_health, 0.2).set_trans(Tween.TRANS_SINE)
	
	if current_health <= 0 and not dead:
		die()

func die():
	dead = true
	died.emit()
	growl_2.play()
	SaveManager.add_iron_rusks(iron_rusks_value)
	health_bar_sprite.hide()
	# Seu código de morte aqui
	playback.travel("dead")
	
	if not is_inside_tree() or get_tree() == null: return
	await get_tree().create_timer(3.7).timeout
	drop_dead.play()
	
	if not is_inside_tree() or get_tree() == null: return
	await get_tree().create_timer(1.0).timeout
	self.set_collision_layer_value(3,false)
	
	if not is_inside_tree() or get_tree() == null: return
	await get_tree().create_timer(15.0).timeout
	queue_free()


func _on_timer_timeout() -> void:
	if !dead:
		growl_1.play()


func _on_attack_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		
		# 1. Calcula a direção oposta ao impacto
		var direcao = (body.global_position - global_position).normalized()
		direcao.y = 0 # Mantém no chão
		
		# 2. Define o ponto de destino (ex: 3 metros para trás)
		var destino = body.global_position + (direcao * 3.0)
		
		# 3. Cria o movimento suave
		var tween = create_tween()
		tween.tween_property(body, "global_position", destino, 0.2).set_trans(Tween.TRANS_QUAD)
		
		# 4. Chama o tremor de tela
		GlobalUtils.shake_camera(0.2, 0.2)
		
		#lanca damage no player
		
