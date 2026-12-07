extends Node

## OS ATALHOS DO DIRECIONAL — trocar o item equipado sem abrir o menu.
##
## Existe por causa de uma regra: o Maycow normal só carrega UM equipável por vez
## (`SaveManager.EQUIPAMENTO_EXCLUSIVO`), porque as armas disputam o mesmo
## botão de mira. Sem um atalho, trocar de uma para a outra no meio da rua
## custaria abrir o menu, achar o item, abrir o menu de ação e equipar — quatro
## passos para uma decisão que o jogo pede no susto.
##
## Quem AMARRA o item a uma direção é o menu (aba inventário > ação "Atalho").
## Aqui só se lê o que foi amarrado.
##
## ==========================================================================
## POR QUE AÇÕES NOVAS, E NÃO `ui_left`/`ui_right`
##
## `ui_left` e companhia são as ações de INTERFACE: é o que navega nos menus, e
## nelas está tudo junto — D-pad, analógico esquerdo, A e seta do teclado. Usar
## elas aqui faria o Maycow trocar de item toda vez que andasse de lado.
##
## Por isso `ui_atalho_*` são ações próprias, e propositalmente estreitas:
##   - no controle, SÓ o D-pad;
##   - no teclado, os números 1 a 4 — tanto os de cima das letras quanto os do
##     teclado numérico: 1 = cima, 2 = direita, 3 = baixo, 4 = esquerda (as
##     setas também andam, então não servem).
##
## E o caminho de volta: ANDAR não lê mais `ui_left`. O `player.gd` e o
## `player_dash.gd` leem `ui_mover_*`, que é a mesma coisa SEM o D-pad —
## analógico esquerdo, WASD e setas. Assim o D-pad é só atalho fora do menu, e
## continua navegando dentro dele.

const DIRECOES := {
	"ui_atalho_esquerda": "esquerda",
	"ui_atalho_cima": "cima",
	"ui_atalho_direita": "direita",
	"ui_atalho_baixo": "baixo",
}

const HudAtalhos := preload("res://scripts/ui/hud_atalhos.gd")

var player: CharacterBody3D
## A cruz do direcional no canto inferior esquerdo (`hud_atalhos.gd`): mostra
## por um instante o que está em cada direção e acende a apertada. Ela é que
## diz o que foi equipado (antes era um "Equipado: X" no meio da tela).
var _hud: CanvasLayer


func _ready() -> void:
	player = get_parent()
	_hud = HudAtalhos.new()
	_hud.name = "HudAtalhos"
	_hud.player = player
	add_child(_hud)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or GlobalEvents.in_cutscene:
		return
	if not is_instance_valid(player) or player.are_cutscene_inputs_blocked():
		return
	if player.carregando_jonny:
		return
	# levando o Jimmy ao hospital ele não pega arma nenhuma
	if Eventos.levando_jimmy():
		return
	# No meio do ultimate da cogblade a tela é toda dela: trocar de item ali
	# deixaria o jogador sem entender o que aconteceu.
	if player.is_using_ultimate or player.camera_bullet_time_ON:
		return
	# Troca de arma só depois que a recarga termina: no meio do gesto a arma
	# sumiria da mão com o pente (ou o cartucho) ainda no ar.
	if player.is_reloading:
		return

	for acao in DIRECOES.keys():
		if event.is_action_pressed(acao):
			get_viewport().set_input_as_handled()
			_equipar_do_atalho(String(DIRECOES[acao]))
			return


func _equipar_do_atalho(direcao: String) -> void:
	var item_id := SaveManager.item_do_atalho(direcao)
	# a cruz aparece em todo aperto, até no direcional vazio: é ela que mostra
	# o que mora em cada direção
	if is_instance_valid(_hud):
		_hud.mostrar(direcao)
	if item_id == "":
		return
	# Atalho para item que ele não tem (ou perdeu) não faz nada — nem barulho de
	# erro: o atalho pode ter sido criado para um item de mais adiante no jogo.
	if not SaveManager.tem_item(item_id):
		return
	if item_id == "cogblade" and GlobalEvents.is_maycow_normal:
		return
	if SaveManager.is_equipped(item_id):
		return

	SaveManager.equip_item(item_id)
	SaveManager.gravar_ajuste()

	if is_instance_valid(player):
		player.update_ammo_ui()
		player.update_equipment_visuals()

	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	# depois de equipar: o pente e a caixa da arma nova já valem
	if is_instance_valid(_hud):
		_hud.mostrar(direcao)
