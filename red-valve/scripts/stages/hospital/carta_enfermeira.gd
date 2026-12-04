extends Node3D

## A CARTA DA ENFERMEIRA, sozinha no balcão do hall do hospital escuro.
##
## É o que sobrou de quem ficou até o fim: uma enfermeira conta o que viu
## andar pelos corredores (ela não sabe o nome deles e não usa nome nenhum) e
## avisa que espalhou pelos quartos as balas que o guarda deixou. Pegar a
## carta abre a tela de leitura (`leitura_diario.gd`), página por página, e
## libera o arquivo "carta_da_enfermeira" na aba ARQUIVOS do menu.
##
## Quem cria é `lekrosos_e_itens_hospital.gd`, junto com o resto do hospital
## escuro, e só enquanto o arquivo não foi lido: depois disso a carta é do
## Maycow (está no menu), como a da Dona Nice.

const ItemSelecionavel := preload("res://scripts/stages/hospital/item_selecionavel.gd")
const LeituraDiario := preload("res://scripts/ui/leitura_diario.gd")
const MODELO := "res://scenes/stages/hospital/carta_enfermeira.tscn"
const ARQUIVO := "carta_da_enfermeira"


func _ready() -> void:
	add_child((load(MODELO) as PackedScene).instantiate())

	# a mesma área folgada dos itens do balcão (a cápsula para longe do tampo)
	var area := Area3D.new()
	area.collision_layer = 0
	area.monitorable = false
	area.position.y = 0.25
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 2.4, 2.6)
	forma.shape = box
	area.add_child(forma)
	add_child(area)

	var selecao := ItemSelecionavel.new()
	add_child(selecao)
	selecao.configurar(self, area, "PROMPT_LER_CARTA")
	selecao.pegar.connect(_ler)


func _ler() -> void:
	# o prompt some antes da tela (tween não anda com o jogo pausado)
	await get_tree().create_timer(0.55).timeout
	var tela = LeituraDiario.new()
	tela.arquivo = ARQUIVO
	tela.model_path = MODELO
	tela.tamanho_modelo = LeituraDiario.TAMANHO_CARTA
	get_tree().root.add_child(tela)
	visible = false
	await tela.fechado

	if SaveManager.desbloquear_arquivo(ARQUIVO):
		GlobalUtils.show_new_file_message(ARQUIVO)
	queue_free()
