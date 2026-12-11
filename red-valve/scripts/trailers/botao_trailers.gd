extends Button

## Botão "Trailers" do menu principal. Mora na VBox do menu (por isso ganha o
## mesmo estilo e o mesmo foco dos outros botões, que o `main_menu_v2.gd`
## aplica a todo Button da VBox), mas tudo o que ele faz está aqui: o menu
## principal em si não sabe que os trailers existem.

const MenuTrailers := preload("res://scripts/trailers/menu_trailers.gd")

var _menu_aberto: Control = null


func _ready() -> void:
	text = MenuTrailers.texto("botao")
	pressed.connect(abrir_menu)


func abrir_menu() -> void:
	var principal := owner
	if principal == null:
		principal = get_tree().current_scene
	if principal and principal.get("input_locked") == true:
		return
	if is_instance_valid(_menu_aberto):
		return
	GlobalUtils.play_ui_sound("res://assets/sounds/menu_itens/selecionar_item.mp3")
	var painel_do_menu := principal.get_node_or_null("UI/Control") as Control if principal else null
	if painel_do_menu:
		painel_do_menu.visible = false
	# camada própria, acima do título e do filtro de filme do menu
	var camada := CanvasLayer.new()
	camada.name = "CamadaTrailers"
	camada.layer = 110
	_menu_aberto = MenuTrailers.new()
	_menu_aberto.fechou.connect(func():
		if painel_do_menu:
			painel_do_menu.visible = true
		camada.queue_free()
		grab_focus()
	)
	camada.add_child(_menu_aberto)
	if principal:
		principal.add_child(camada)
	else:
		get_tree().root.add_child(camada)
