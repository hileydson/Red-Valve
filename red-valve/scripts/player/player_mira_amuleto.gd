extends "res://scripts/player/player_mira_granola.gd"

## A MIRA DA VISAO DO AMULETO: os mesmos dois circulos da Granola, em roxo.
##
## Com a visao aberta (segurar `ui_amuleto`), um inimigo que passa pelo miolo
## da tela prende a mira: ela sai do centro, gruda nele e pisca com um bipe
## mais baixo e mais macio que o da Granola. E' esse o inimigo que o gatilho
## marca (`player_amulet.gd` pergunta `alvo_travado()` antes do raio do
## centro). Marcado, ele sai da lista de quem a mira procura — ela solta, volta
## pro meio e vai atras do proximo ainda nao selecionado.

const COR_AMULETO := Color(0.7, 0.3, 1.0)

## A MIRA MAGNÉTICA (2026-12-06): com a visão aberta a mira não espera o
## inimigo passar pelo miolo — o mais perto dela, em quase toda a tela
## (`CAMPO_IMA`), já puxa e ela cola nele, e segue colada enquanto ele estiver
## à vista (`CAMPO_SEGUE_IMA`). Empurrar a câmera pro lado (analógico direito
## num tranco, ou o mouse num arrasto) troca pro inimigo vizinho daquele lado,
## se houver um. Sem inimigo nenhum, fica no meio como sempre.
## (Só a visão do amuleto: a Granola continua com a trava do miolo.)
const CAMPO_IMA := 0.45
const CAMPO_SEGUE_IMA := 0.62
## O tranco do analógico: passa de `TROCA_LIMIAR` pra trocar, e precisa voltar
## abaixo de `TROCA_SOLTA` pra trocar de novo.
const TROCA_LIMIAR := 0.6
const TROCA_SOLTA := 0.3
## O arrasto do mouse (px, somado e esquecido aos poucos) que conta como tranco.
const TROCA_MOUSE := 70.0
## Até onde (fração da altura da tela) o vizinho pode estar do alvo atual.
const VIZINHO_MAX := 0.6

var _troca_armada := true
var _mouse_acumulado := 0.0


func _ready() -> void:
	super._ready()
	cor_da_mira = COR_AMULETO
	_bip.volume_db = -27.0
	_bip.pitch_scale = 0.82
	_trava.volume_db = -21.0
	_trava.pitch_scale = 0.88


func _input(event: InputEvent) -> void:
	if ativa and event is InputEventMouseMotion:
		_mouse_acumulado += (event as InputEventMouseMotion).relative.x


func _process(delta: float) -> void:
	_mouse_acumulado *= exp(-6.0 * delta)
	super._process(delta)
	# a mira quadrada antiga da visao: esta toma o lugar dela
	if ativa and is_instance_valid(player.amulet_crosshair):
		player.amulet_crosshair.visible = false


func _deve_aparecer() -> bool:
	if not is_instance_valid(player) or not GlobalEvents.is_maycow_normal:
		return false
	if GlobalEvents.in_cutscene or player._cutscene_hud_hidden:
		return false
	if player.has_method("are_cutscene_inputs_blocked") and player.are_cutscene_inputs_blocked():
		return false
	return player.amulet_magic_active and player.is_first_person


## So' quem ainda nao foi selecionado, e dentro do alcance da selecao do
## amuleto.
func _vivo(no) -> bool:
	if not super._vivo(no):
		return false
	if player.amulet_selected_enemies.has(no):
		return false
	var amuleto = player.get_node_or_null("PlayerAmulet")
	var alcance: float = amuleto.MIRA_DIST_MAX if amuleto else ALCANCE
	return player.global_position.distance_to((no as Node3D).global_position) <= alcance


## Segue colado no alvo enquanto ele estiver à vista; com um tranco pro lado,
## passa pro vizinho daquele lado (se houver).
func _seguir(cam: Camera3D, centro: Vector2, altura: float) -> Node3D:
	var lado := _lado_pedido()
	var atual: Node3D = null
	if _vivo(_alvo):
		var ponto := ponto_no_alvo(_alvo)
		if not cam.is_position_behind(ponto) and cam.global_position.distance_to(ponto) <= ALCANCE \
				and cam.unproject_position(ponto).distance_to(centro) <= CAMPO_SEGUE_IMA * altura \
				and _a_vista(cam, ponto, _alvo):
			atual = _alvo
	if lado != 0 and atual != null:
		var outro := _vizinho_do_lado(cam, atual, lado, altura)
		if outro != null:
			return outro
	return atual


## O inimigo mais perto da mira, em quase toda a tela.
func _procurar(cam: Camera3D, centro: Vector2, altura: float) -> Node3D:
	var melhor: Node3D = null
	var melhor_d := CAMPO_IMA * altura
	for inimigo in get_tree().get_nodes_in_group("enemies"):
		if not _vivo(inimigo):
			continue
		var ponto := ponto_no_alvo(inimigo)
		if cam.is_position_behind(ponto):
			continue
		var dist := cam.global_position.distance_to(ponto)
		if dist < 1.5 or dist > ALCANCE:
			continue
		var d := cam.unproject_position(ponto).distance_to(centro)
		if d >= melhor_d or not _a_vista(cam, ponto, inimigo):
			continue
		melhor_d = d
		melhor = inimigo
	return melhor


## -1 / +1 no quadro do tranco pro lado (analógico ou mouse); 0 fora disso.
func _lado_pedido() -> int:
	var x := Input.get_axis("ui_look_left", "ui_look_right")
	var lado := 0
	if _troca_armada and absf(x) >= TROCA_LIMIAR:
		lado = 1 if x > 0.0 else -1
		_troca_armada = false
	elif absf(x) <= TROCA_SOLTA:
		_troca_armada = true
	if lado == 0 and absf(_mouse_acumulado) >= TROCA_MOUSE:
		lado = 1 if _mouse_acumulado > 0.0 else -1
	if lado != 0:
		_mouse_acumulado = 0.0
	return lado


## O vizinho mais perto do alvo atual, do lado pedido (na tela).
func _vizinho_do_lado(cam: Camera3D, atual: Node3D, lado: int, altura: float) -> Node3D:
	var de := cam.unproject_position(ponto_no_alvo(atual))
	var melhor: Node3D = null
	var melhor_d := VIZINHO_MAX * altura
	for inimigo in get_tree().get_nodes_in_group("enemies"):
		if inimigo == atual or not _vivo(inimigo):
			continue
		var ponto := ponto_no_alvo(inimigo)
		if cam.is_position_behind(ponto):
			continue
		var dist := cam.global_position.distance_to(ponto)
		if dist < 1.5 or dist > ALCANCE:
			continue
		var na_tela := cam.unproject_position(ponto)
		if (na_tela.x - de.x) * float(lado) < 8.0:
			continue
		var d := na_tela.distance_to(de)
		if d >= melhor_d or not _a_vista(cam, ponto, inimigo):
			continue
		melhor_d = d
		melhor = inimigo
	return melhor
