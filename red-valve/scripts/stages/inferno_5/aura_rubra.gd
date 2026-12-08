extends Node3D

## A AURA RUBRA (2026-12-08): o prêmio de quem rompeu os três selos do
## inferno 5.
##
## Uma chama carmesim flutuando numa bacia de pedra em cima do altar do
## santuário, na frente do coração (só se chega lá com o portão da nave
## aberto). Pegar é o ritual dos poderes da cogblade (`pulpito_do_poder.gd`):
## a cena da aura do amuleto (`cutscene_aura_amuleto.gd`) com a cor dela —
## o Maycow tira o amuleto do bolso, a chama entra nele — e, 2 s depois, a
## tela que explica o que mudou. O que ela libera é o último nível de toda
## habilidade (`Habilidades.ultimos_liberados`, pelo pickup `PICKUP_AURA`).
## Pegou uma vez, não volta.
##
## Quem monta: `inferno_5.gd` (`_por_a_aura`). `absorvida` avisa o mapa pra
## trocar a orientação do lugar.
##
## Sem `class_name` (ver [[project-class-name-travado]]): preload deste script.

signal absorvida

const CutsceneAura := preload("res://scripts/stages/inferno_4/cutscene_aura_amuleto.gd")
const AuraDoAmuleto := preload("res://scripts/systems/aura_do_amuleto.gd")
const ItemSelecionavel := preload("res://scripts/stages/hospital/item_selecionavel.gd")
const Habilidades := preload("res://scripts/systems/habilidades.gd")

const CENA_ITEM_OBTIDO := "res://scenes/ui/item_obtido.tscn"
const MAT_PEDRA := "res://assets/3d_model/stages/inferno_3/materiais/mat_pedra_clara.tres"
## O carmesim da red valve: mais fundo (e mais rosado no miolo) que o
## vermelho-alaranjado do Cut, pra não confundir as duas.
const CARMESIM := Color(0.86, 0.02, 0.16)
const CARMESIM_MIOLO := Color(1.0, 0.42, 0.5)
## A chama flutua 45 cm acima da boca da bacia, como nos púlpitos.
const ALTURA_DA_CHAMA := 0.6
const TAMANHO_DA_CHAMA := 0.16

var _selecao: Node
var _chama: Node3D


func _ready() -> void:
	_montar()
	# o "?" no mapa, como nos púlpitos: é o que o jogador vem buscar
	var ponto = load("res://scripts/ui/ponto_no_mapa.gd").new()
	ponto.name = "ponto_no_mapa"
	ponto.tipo = "interrogacao"
	ponto.sempre_visivel = true
	add_child(ponto)


func _montar() -> void:
	# a bacia: um pé curto e a boca larga, a pedra dos púlpitos
	var pedra := load(MAT_PEDRA) as Material
	for peca in [[0.16, 0.2, 0.1, 0.05], [0.3, 0.22, 0.08, 0.14]]:
		var mi := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = float(peca[0])
		cil.bottom_radius = float(peca[1])
		cil.height = float(peca[2])
		cil.radial_segments = 10
		cil.material = pedra
		mi.mesh = cil
		add_child(mi)
		mi.position.y = float(peca[3])
	var area := Area3D.new()
	area.name = "area"
	area.collision_layer = 0
	area.monitorable = false
	var fa := CollisionShape3D.new()
	var ca := BoxShape3D.new()
	ca.size = Vector3(4.4, 2.6, 4.4)
	fa.shape = ca
	area.add_child(fa)
	add_child(area)
	area.position = Vector3(0.0, 0.2, 0.0)
	_selecao = ItemSelecionavel.new()
	add_child(_selecao)
	_selecao.configurar(self, area, "PROMPT_TOCAR_AURA_RUBRA")
	_selecao.pegar.connect(_pegar_chama)
	# a chama entra DEPOIS do configurar (os quads não são malha pra contorno).
	# Sem luz: o santuário já está no limite de 8 do renderer Mobile.
	_chama = AuraDoAmuleto.chama(TAMANHO_DA_CHAMA, CARMESIM, CARMESIM_MIOLO)
	_chama.set("com_luz", false)
	add_child(_chama)
	_chama.position = Vector3.UP * ALTURA_DA_CHAMA


func _pegar_chama() -> void:
	var dono := get_parent() as Node3D
	var player := dono.get_node_or_null("Player") as CharacterBody3D if dono else null
	if player == null or not is_instance_valid(_chama):
		if is_instance_valid(_selecao):
			_selecao.disponivel = true
		return
	var antes := GlobalUtils.objetivo_texto()
	var cena = CutsceneAura.new()
	cena.name = "cutscene_aura_rubra"
	cena.evento = ""
	cena.cor_aura = CARMESIM
	dono.add_child(cena)
	cena.rodar(dono, player, _chama)
	await cena.terminou
	if not cena.entrou:
		# a cena caiu no meio: a chama continua na bacia, pra pegar de novo
		if is_instance_valid(_selecao):
			_selecao.disponivel = true
		return
	SaveManager.marcar_pickup(Habilidades.PICKUP_AURA)
	SaveManager.save_game()
	if is_instance_valid(_selecao):
		# o realce sai junto (o overlay fica na malha se ela sair acesa)
		_selecao.disponivel = false
		_selecao._pintar(null)
		_selecao.queue_free()
	if has_node("ponto_no_mapa"):
		get_node("ponto_no_mapa").queue_free()
	await get_tree().create_timer(2.0, false).timeout
	if not is_inside_tree():
		return
	_mostrar_o_que_mudou()
	await get_tree().create_timer(1.0, false).timeout
	if not is_inside_tree():
		return
	# a cena escondeu a orientação de cima: ela volta como estava
	if antes != "":
		GlobalUtils.mostrar_objetivo(antes)
	absorvida.emit()


## A tela de depois, a mesma do poder novo: o amuleto com a aura carmesim e o
## que ela libera.
func _mostrar_o_que_mudou() -> void:
	var tela: CanvasLayer = load(CENA_ITEM_OBTIDO).instantiate()
	tela.model_path = AuraDoAmuleto.modelo_atual()
	tela.aura = true
	tela.cor_aura = CARMESIM
	tela.texto = tr("AURA_RUBRA_NOVA")
	tela.destaque = tr("AURA_RUBRA_DESTAQUE")
	tela.detalhe = tr("AURA_RUBRA_DETALHE")
	get_tree().root.add_child(tela)
