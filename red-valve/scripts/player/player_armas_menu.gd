extends Node

## A RODA DE ARMAS (2026-12-06): o mesmo círculo dos poderes da cogblade, mas
## com as armas, no botão do INVENTÁRIO.
##
##   - TOQUE no botão do inventário (Y / T): abre o menu, como sempre (agora ao
##     soltar — é o soltar que diz que não era pra segurar);
##   - SEGURAR: o tempo fica lento e aparece o círculo com as armas que ele
##     tem — a cogblade no topo (só o parasita), depois pistola, caçadeira, MK3
##     e Granola. Aponta com o analógico ESQUERDO (ou o mouse) e, ao SOLTAR, a
##     apontada vai pra mão.
##
## O `SaveManager._unhandled_input` deixa o botão pra cá quando
## `cuida_do_botao()` diz que sim; o toque curto volta pra ele
## (`SaveManager.abrir_menu_do_jogo`).
##
## Os dois TUTORIAIS (na primeira luta na arena com o parasita, do Capítulo 1
## em diante): primeiro o LB que saca a cogblade e, uns 10 s de luta depois,
## o segurar do inventário que abre esta roda.

const HOLD_MS: int = 260
const MENU_TIME_SCALE: float = 0.02
const MENU_AUDIO_SCALE: float = 0.5
const SELECT_DEADZONE: float = 0.35
const ORDEM := ["cogblade", "pistol", "shotgun", "mk3", "granola"]
const COR := {
	"cogblade": Color(0.35, 0.9, 1.0),
	"pistol": Color(1.0, 0.72, 0.3),
	"shotgun": Color(1.0, 0.45, 0.25),
	"mk3": Color(0.5, 1.0, 0.45),
	"granola": Color(1.0, 0.32, 0.62),
}
## A munição de cada arma (o pente mora no player, a reserva no inventário).
const MUNICAO := {"pistol": ["clip_pistol_ammo", "pistol_ammo"], "shotgun": ["clip_shotgun_ammo", "shotgun_ammo"],
	"mk3": ["clip_mk3_ammo", "mk3_ammo"], "granola": ["clip_granola_ammo", "granola_ammo"]}
const SOM_ABRE := "res://assets/sounds/menu_itens/mudar_selecao.mp3"
const SOM_EQUIPA := "res://assets/sounds/player/load_gun.mp3"
const SOM_COGBLADE := "res://assets/sounds/player/blade_in.mp3"

const TUTORIAL_LB := "tutorial_cogblade_lb"
const TUTORIAL_RODA := "tutorial_roda_de_armas"
## Segundos de luta (sem pausa nem cutscene) antes de cada tutorial.
const LB_DEPOIS := 2.5
const RODA_DEPOIS := 10.0

var player: CharacterBody3D
var _pressing := false
var _press_ms := 0
var _menu = null
var _menu_layer: CanvasLayer = null
var _options: Array = []
var _selected := -1
var _point_vec := Vector2.ZERO
var _mouse_vec := Vector2.ZERO
var _luta := 0.0
var _tutorial_rodando := false


func _ready() -> void:
	player = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	if is_instance_valid(player) and player.armas_menu_open:
		player.armas_menu_open = false
		Engine.time_scale = 1.0
		AudioServer.playback_speed_scale = 1.0


## Este jogador é o que está em uso agora (na arena a cidade fica escondida na
## árvore com o Maycow dela)?
func _ativo() -> bool:
	return is_instance_valid(player) and player.is_inside_tree() and player.is_visible_in_tree() \
		and player.can_process()


## O botão do inventário é desta roda? (senão o SaveManager abre o menu na hora)
## Só o Maycow parasita tem a roda (2026-12-06); o normal abre o menu na hora.
func cuida_do_botao() -> bool:
	return _ativo() and not GlobalEvents.is_maycow_normal and SaveManager.prolog_finished \
		and not Eventos.levando_jimmy() and not GlobalEvents.in_cutscene


func _input(event: InputEvent) -> void:
	# com a roda aberta o mouse escolhe em vez de girar a câmera
	if is_instance_valid(player) and player.armas_menu_open and event is InputEventMouseMotion:
		_mouse_vec += (event as InputEventMouseMotion).relative * 0.012
		if _mouse_vec.length() > 1.5:
			_mouse_vec = _mouse_vec.normalized() * 1.5
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_vigiar_tutoriais(delta)
	if Input.is_action_just_pressed("ui_menu_game"):
		# o toque é sempre do menu; só o SEGURAR depende de poder trocar de arma
		_pressing = cuida_do_botao() and not get_tree().paused
		_press_ms = Time.get_ticks_msec()
	if _pressing and not player.armas_menu_open and _pode_usar() \
			and Time.get_ticks_msec() - _press_ms >= HOLD_MS:
		_abrir()
	if player.armas_menu_open:
		if not _pode_ficar_aberto():
			_fechar(false)
		else:
			_atualizar_selecao()
	if Input.is_action_just_released("ui_menu_game"):
		if player.armas_menu_open:
			_fechar(true)
		elif _pressing:
			# foi um toque: o menu de sempre
			SaveManager.abrir_menu_do_jogo(false)
		_pressing = false


func _pode_usar() -> bool:
	if not _ativo() or get_tree().paused:
		return false
	if GlobalEvents.in_cutscene or player.are_cutscene_inputs_blocked():
		return false
	if player.is_using_ultimate or player.cogblade_menu_open or player.is_reloading:
		return false
	if player.get("carregando_jonny") == true:
		return false
	return true


func _pode_ficar_aberto() -> bool:
	if GlobalEvents.in_cutscene or get_tree().paused or player.is_using_ultimate:
		return false
	return _ativo()


# ------------------------------------------------------------------ a roda

func _abrir() -> void:
	player.armas_menu_open = true
	_selected = -1
	_point_vec = Vector2.ZERO
	_mouse_vec = Vector2.ZERO
	if GlobalUtils.current_time_tween and GlobalUtils.current_time_tween.is_valid():
		GlobalUtils.current_time_tween.kill()
	Engine.time_scale = MENU_TIME_SCALE
	AudioServer.playback_speed_scale = MENU_AUDIO_SCALE
	_options = _montar_opcoes()
	_menu_layer = CanvasLayer.new()
	_menu_layer.name = "RodaDeArmasLayer"
	_menu_layer.layer = 130
	_menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	player.add_child(_menu_layer)
	_menu = load("res://scripts/ui/cogblade_radial_menu.gd").new()
	_menu.options = _options
	_menu.titulo_centro = tr("ARMAS_RODA_TITULO")
	_menu.vazio_txt = tr("ARMAS_RODA_VAZIA")
	_menu_layer.add_child(_menu)
	GlobalUtils.play_ui_sound(SOM_ABRE)
	GlobalUtils.vibrate_controller(Input, 0.15, 0.15, 0.1)


func _montar_opcoes() -> Array:
	var lista: Array = []
	for id in ORDEM:
		if not SaveManager.tem_item(id):
			continue
		var info: Dictionary = SaveManager.item_db.get(id, {})
		var icone: Texture2D = null
		var caminho := String(info.get("icon_path", ""))
		if caminho != "" and ResourceLoader.exists(caminho):
			icone = load(caminho)
		var atual := SaveManager.cogblade_como_arma() if id == "cogblade" \
			else (SaveManager.is_equipped(id) and not SaveManager.cogblade_como_arma())
		lista.append({
			"id": id,
			"name": tr(String(info.get("name_key", id))),
			"desc": _descricao(id),
			"enabled": true,
			"cor": COR.get(id, Color.WHITE),
			"icon": icone,
			"atual": atual,
		})
	return lista


func _descricao(id: String) -> String:
	if id == "cogblade":
		return tr("ARMAS_RODA_COGBLADE")
	var m: Array = MUNICAO.get(id, [])
	if m.is_empty():
		return ""
	return tr("ARMAS_RODA_MUNICAO") % [int(player.get(String(m[0]))), SaveManager.get_item_amount(String(m[1]))]


func _atualizar_selecao() -> void:
	if not is_instance_valid(_menu):
		return
	var stick := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if stick.length() > SELECT_DEADZONE:
		_point_vec = stick
		_mouse_vec = Vector2.ZERO
	elif _mouse_vec.length() > SELECT_DEADZONE:
		_point_vec = _mouse_vec
	elif stick.length() <= 0.05 and _mouse_vec.length() <= 0.05:
		_point_vec = Vector2.ZERO
	var antes := _selected
	_selected = _indice(_point_vec)
	if _selected != antes and _selected >= 0:
		GlobalUtils.vibrate_controller(Input, 0.1, 0.1, 0.05)
		GlobalUtils.play_ui_sound(SOM_ABRE)
	_menu.selected = _selected
	_menu.point_dir = _point_vec


func _indice(dir: Vector2) -> int:
	if dir.length() < SELECT_DEADZONE or _options.is_empty():
		return -1
	var setor := TAU / float(_options.size())
	var rel := fposmod(atan2(dir.y, dir.x) + PI * 0.5 + setor * 0.5, TAU)
	return clampi(int(rel / setor), 0, _options.size() - 1)


func _fechar(executar: bool) -> void:
	var escolhida: int = _selected if executar else -1
	player.armas_menu_open = false
	_selected = -1
	_point_vec = Vector2.ZERO
	_mouse_vec = Vector2.ZERO
	if is_instance_valid(_menu):
		_menu.fade_out()
	if is_instance_valid(_menu_layer):
		var camada := _menu_layer
		var t := create_tween()
		t.set_ignore_time_scale(true)
		t.tween_interval(0.13)
		t.tween_callback(func() -> void:
			if is_instance_valid(camada):
				camada.queue_free())
	_menu = null
	_menu_layer = null
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0
	if escolhida < 0 or escolhida >= _options.size():
		return
	_equipar(String(_options[escolhida]["id"]))


## A mesma troca dos atalhos do direcional: equipa, grava e redesenha as mãos.
func _equipar(id: String) -> void:
	if player.is_reloading or not SaveManager.tem_item(id):
		return
	if id == "cogblade":
		if SaveManager.cogblade_como_arma():
			return
	elif SaveManager.is_equipped(id) and not SaveManager.cogblade_como_arma():
		return
	SaveManager.equip_item(id)
	SaveManager.gravar_ajuste()
	player.update_ammo_ui()
	player.update_equipment_visuals()
	GlobalUtils.play_ui_sound(SOM_COGBLADE if id == "cogblade" else SOM_EQUIPA)


# ---------------------------------------------------------------- tutoriais

func _vigiar_tutoriais(delta: float) -> void:
	if _tutorial_rodando or GlobalEvents.is_maycow_normal or not _ativo():
		return
	if SaveManager.tutorial_visto(TUTORIAL_LB) and SaveManager.tutorial_visto(TUTORIAL_RODA):
		return
	if not SaveManager.prolog_finished or not SaveManager.tem_item("cogblade"):
		return
	if not PlayerGrabScript.na_arena(get_tree()):
		return
	if get_tree().paused or GlobalEvents.in_cutscene or player.are_cutscene_inputs_blocked() \
			or player.is_using_ultimate or player.cogblade_menu_open or player.armas_menu_open:
		return
	_luta += delta / maxf(Engine.time_scale, 0.01)
	if not SaveManager.tutorial_visto(TUTORIAL_LB):
		if _luta >= LB_DEPOIS:
			_mostrar_tutorial(TUTORIAL_LB, "cogblade", [
				tr("TUTORIAL_COGBLADE_LB_PAD" if GlobalEvents.usando_controle else "TUTORIAL_COGBLADE_LB_KEY"),
				tr("TUTORIAL_COGBLADE_LB_2")])
		return
	# (2026-12-08) a roda só se explica com uma arma de fogo no bolso (a
	# pistola do Jimmy é a primeira); até lá o relógio fica parado no do LB
	if not SaveManager.tem_item("pistol"):
		_luta = minf(_luta, LB_DEPOIS)
		return
	if _luta >= LB_DEPOIS + RODA_DEPOIS:
		_mostrar_tutorial(TUTORIAL_RODA, "pistol", [
			tr("TUTORIAL_RODA_1_PAD" if GlobalEvents.usando_controle else "TUTORIAL_RODA_1_KEY"),
			tr("TUTORIAL_RODA_2_PAD" if GlobalEvents.usando_controle else "TUTORIAL_RODA_2_KEY"),
			tr("TUTORIAL_RODA_3")])


const PlayerGrabScript := preload("res://scripts/player/player_grab.gd")


func _mostrar_tutorial(chave: String, item_da_imagem: String, textos: Array) -> void:
	# outra tela de tutorial/diálogo na frente: espera ela sair
	if not GlobalUtils.active_messages.is_empty():
		return
	_tutorial_rodando = true
	SaveManager.marcar_tutorial(chave)
	var caminho := String(SaveManager.item_db.get(item_da_imagem, {}).get("icon_path", ""))
	var textura: Texture2D = load(caminho) if caminho != "" and ResourceLoader.exists(caminho) else null
	var overlay = load("res://scripts/ui/tutorial_overlay.gd").new()
	overlay.name = "Tutorial_" + chave
	get_tree().root.add_child(overlay)
	await overlay.mostrar(textura, textos)
	_tutorial_rodando = false
