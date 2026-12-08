extends Node

## O CAPÍTULO 5 NA CIDADE.
##
## A porta da oficina (reaberta enquanto o Jimmy está do outro lado) é do
## próprio stage_1 (`Eventos.local_aberto("oficina")`); aqui ela só ganha o
## "?" do mapa. Esta peça cuida do fim do capítulo, LEVANDO O JIMMY
## (`Eventos.levando_jimmy`) da oficina ao Jonny, no hospital:
##
##  - o Jimmy segue o Maycow por onde ele for (`jimmy_segue.gd`);
##  - a cidade fica sem amuleto, de graça e sem volta — a de gente, no fim de
##    tarde, com carro de verdade, sem monstro nem sombra
##    (`SaveManager.realidade_normal`); o R3 e o LB só avisam que o amuleto
##    não responde mais; o spawner nem nasce (stage_1);
##  - todo lugar fechado menos o hospital: a porta de cada um diz "Preciso ir
##    ao hospital" (`Eventos.aviso_local_fechado`), e a floresta também;
##  - o "?" do mapa fica no hospital.
##
## Saindo da oficina depois da conversa (`chegando_da_conversa`), a tela abre
## bem devagar do preto — é o fim do fade longo da cena de lá.

const JimmySegue := preload("res://scripts/npcs/jimmy/jimmy_segue.gd")
const ShadowRoads := preload("res://scripts/npcs/shadow_roads.gd")
const PontoNoMapa := preload("res://scripts/ui/ponto_no_mapa.gd")

## Do lado de fora da porta da oficina (o mesmo ponto onde o Capítulo 1 começa).
const MARCA_OFICINA := "itens_caminho_jimmy/auto_pecas_jimmy/maykow_capitulo_1_inicio"
const NO_HOSPITAL := "locais_importantes/hospital_exterior"
## O fade longo da chegada: o preto segura um pouco e abre devagar.
const PRETO_SEGURA := 1.6
const PRETO_ABRE := 5.5

## Ligado pela oficina no fim da conversa: a cidade abre do preto bem devagar.
static var chegando_da_conversa := false

var cidade: Node3D
var player: CharacterBody3D
var jimmy: Node3D


## Fora da volta da oficina do Capítulo 5 nada acontece.
static func posicionar_na_porta_da_oficina(dono: Node3D, jogador: Node3D) -> void:
	var marca := dono.get_node_or_null(MARCA_OFICINA) as Node3D
	if marca == null or jogador == null:
		return
	jogador.global_position = marca.global_position
	# como no começo do Capítulo 1: de costas pra porta, de frente pra rua
	jogador.global_rotation.y = marca.global_rotation.y + PI
	if dono.has_method("_pousar_no_chao"):
		dono.call_deferred("_pousar_no_chao", jogador, marca.global_position)


func iniciar(dono: Node3D) -> void:
	cidade = dono
	player = cidade.get_node_or_null("Player") as CharacterBody3D
	if Eventos.oficina_aberta():
		var marca := cidade.get_node_or_null(MARCA_OFICINA) as Node3D
		if marca:
			_interrogacao(marca.global_position, "MAP_POI_OFICINA_JIMMY")
	if not Eventos.levando_jimmy():
		chegando_da_conversa = false
		return
	# sem arma na mão até o fim (2026-12-06)
	SaveManager.desarmar_pro_fim()
	if is_instance_valid(player) and player.has_method("update_equipment_visuals"):
		player.call_deferred("update_equipment_visuals")
		player.call_deferred("update_ammo_ui")
	var da_conversa := chegando_da_conversa
	chegando_da_conversa = false
	if da_conversa:
		_abrir_do_preto()
	_marcar_hospital()
	_trazer_jimmy()
	_mostrar_objetivo(PRETO_SEGURA + PRETO_ABRE + 1.0 if da_conversa else 2.5)


# ==============================================================================
# O JIMMY
# ==============================================================================

## Nasce atrás do Maycow (de onde ele acabou de sair), quando o chão da cidade
## já tem colisão — o Terrain3D monta ela uns quadros depois da cena abrir.
func _trazer_jimmy() -> void:
	jimmy = JimmySegue.new()
	jimmy.name = "jimmy_seguindo"
	jimmy.visible = false
	cidade.add_child(jimmy)
	for _i in 12:
		await get_tree().physics_frame
	if not is_instance_valid(player) or not is_instance_valid(jimmy):
		return
	var atras := player.global_basis.z
	atras.y = 0.0
	atras = atras.normalized() if atras.length() > 0.01 else Vector3.BACK
	var lado := Vector3.UP.cross(atras).normalized()
	jimmy.jogador = player
	jimmy.plantar(player.global_position + atras * 1.6 + lado * 0.7 + Vector3.DOWN * 0.9)
	jimmy.visible = true


# ==============================================================================
# O MAPA E O OBJETIVO
# ==============================================================================

func _marcar_hospital() -> void:
	var hospital := cidade.get_node_or_null(NO_HOSPITAL) as Node3D
	if hospital == null:
		return
	var area := hospital.get_node_or_null("area_entrada") as Node3D
	_interrogacao(area.global_position if area else hospital.global_position, "MAP_POI_HOSPITAL")


func _interrogacao(onde: Vector3, chave: String) -> void:
	var marca := Node3D.new()
	marca.name = "interrogacao_capitulo_5"
	cidade.add_child(marca)
	marca.global_position = onde
	var ponto = PontoNoMapa.new()
	ponto.tipo = "interrogacao"
	ponto.chave = chave
	ponto.sempre_visivel = true
	marca.add_child(ponto)


func _mostrar_objetivo(espera: float) -> void:
	await get_tree().create_timer(espera, false).timeout
	if not is_inside_tree() or not Eventos.levando_jimmy():
		return
	GlobalUtils.mostrar_objetivo(tr("OBJ_CAP5_HOSPITAL"), 45.0)


## O fim do fade longo da oficina: o preto segura e abre devagar.
func _abrir_do_preto() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 120
	add_child(camada)
	var preto := ColorRect.new()
	preto.color = Color.BLACK
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(preto)
	await get_tree().create_timer(PRETO_SEGURA, false).timeout
	if not is_instance_valid(preto):
		return
	var t := create_tween()
	t.tween_property(preto, "color:a", 0.0, PRETO_ABRE).set_trans(Tween.TRANS_SINE)
	t.tween_callback(camada.queue_free)


# ==============================================================================
# OS CORTES PRA FRENTE (2026-12-04)
# ==============================================================================
## A ida ao hospital é só ir: correndo numa reta na direção do hospital, o
## jogo CORTA (um piscar no preto) e ele já aparece bem mais à frente, ainda
## correndo pra lá, com o Jimmy atrás. Longe do hospital, de tempos em tempos.

## Correndo assim há tanto tempo (s), numa direção a menos de ~35° do hospital.
const CORTE_RETA := 2.2
const CORTE_ALINHADO := 0.82
const CORTE_VELOCIDADE := 3.2
## Quanto o corte avança, e o mínimo que sobra até o hospital.
const CORTE_SALTO := Vector2(30.0, 75.0)
const CORTE_SOBRA := 45.0
const CORTE_INTERVALO := 9.0
const SOM_FLASH_FOTO := "res://assets/sounds/capitulo_5/flash_foto.ogg"

var _reta := 0.0
var _corte_espera := 4.0
var _cortando := false


func _physics_process(delta: float) -> void:
	if _cortando or not Eventos.levando_jimmy() or not is_instance_valid(player) \
			or not is_instance_valid(jimmy) or GlobalEvents.in_cutscene or get_tree().paused:
		return
	if not cidade.visible:
		return
	_corte_espera -= delta
	var alvo := _porta_do_hospital()
	if alvo == Vector3.INF:
		return
	var para := alvo - player.global_position
	para.y = 0.0
	var vel := player.velocity
	vel.y = 0.0
	if vel.length() < CORTE_VELOCIDADE or para.length() < CORTE_SOBRA + CORTE_SALTO.x \
			or vel.normalized().dot(para.normalized()) < CORTE_ALINHADO or not player.is_on_floor():
		_reta = 0.0
		return
	_reta += delta
	if _reta >= CORTE_RETA and _corte_espera <= 0.0:
		_cortar(para)


func _porta_do_hospital() -> Vector3:
	var hospital := cidade.get_node_or_null(NO_HOSPITAL) as Node3D
	if hospital == null:
		return Vector3.INF
	var area := hospital.get_node_or_null("area_entrada") as Node3D
	return area.global_position if area else hospital.global_position


## O ponto de rua mais à frente (na direção do hospital) onde ele cai.
func _ponto_a_frente(para: Vector3) -> Vector3:
	var dir := para.normalized()
	var lado := dir.cross(Vector3.UP)
	var salto := clampf(para.length() - CORTE_SOBRA, CORTE_SALTO.x, CORTE_SALTO.y)
	var espaco := player.get_world_3d().direct_space_state
	for recuo in [0.0, 0.2, 0.4]:
		for desvio in [0.0, 4.0, -4.0, 9.0, -9.0]:
			var cand: Vector3 = player.global_position + dir * salto * (1.0 - float(recuo)) + lado * float(desvio)
			var q := PhysicsRayQueryParameters3D.create(cand + Vector3.UP * 40.0, cand + Vector3.DOWN * 40.0, 2)
			var hit := espaco.intersect_ray(q)
			if hit.is_empty():
				continue
			var p: Vector3 = hit["position"]
			if ShadowRoads.has_map() and (not ShadowRoads.is_road(p) or not ShadowRoads.esta_no_nivel_da_rua(p)):
				continue
			return p
	return Vector3.INF


func _cortar(para: Vector3) -> void:
	var destino := _ponto_a_frente(para)
	_reta = 0.0
	if destino == Vector3.INF:
		_corte_espera = 2.0
		return
	_cortando = true
	_corte_espera = CORTE_INTERVALO
	var camada := CanvasLayer.new()
	camada.layer = 110
	add_child(camada)
	var preto := ColorRect.new()
	preto.color = Color(0, 0, 0, 0)
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(preto)
	# (2026-12-07) o corte é um FLASH de foto: o clique e o estalo, a tela
	# estoura em branco e só depois apaga — uma lembrança tirada correndo
	GlobalUtils.play_ui_sound(SOM_FLASH_FOTO)
	var branco := ColorRect.new()
	branco.color = Color(1.0, 0.98, 0.94, 0.0)
	branco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	branco.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(branco)
	var flash := create_tween()
	flash.tween_property(branco, "color:a", 0.85, 0.05)
	flash.tween_property(branco, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var t := create_tween()
	t.tween_interval(0.06)
	t.tween_property(preto, "color:a", 1.0, 0.12)
	await t.finished
	if is_instance_valid(player):
		var vel := player.velocity
		var dir := para.normalized()
		player.global_position = destino + Vector3.UP * 1.0
		player.global_rotation.y = atan2(-dir.x, -dir.z)
		player.velocity = vel
		# o Jimmy atrás dele, como quando sai da oficina
		var atras := -dir
		var lado := Vector3.UP.cross(atras).normalized()
		if is_instance_valid(jimmy):
			jimmy.plantar(destino + atras * 1.8 + lado * 0.7 + Vector3.UP * 0.1)
	await get_tree().create_timer(0.14, false).timeout
	var t2 := create_tween()
	t2.tween_property(preto, "color:a", 0.0, 0.32)
	await t2.finished
	camada.queue_free()
	_cortando = false
