extends RefCounted

## AS REGRAS DOS INFERNOS 1 E 2 (2026-12-06), só com o Maycow parasita:
##
##   - seringa de sangue/magia pega no chão é usada NA HORA se a barra não
##     está cheia; só vai pro inventário quando está (`ao_pegar`);
##   - o sangue acabou e há seringa no inventário: uma é usada sozinha e ele
##     não morre (`salvar_da_morte`, chamado pelo `player.take_damage`);
##   - falta magia pra algo e há seringa de magia: uma é usada sozinha e a
##     ação sai (`garantir_magia`) — ter reserva nunca é motivo pra negar.
## (A realidade do amuleto não troca ali: o inferno 2 saiu da lista
## `SaveManager.CENAS_REALIDADE_NOS_INFERNOS`.)
##
##     const RegrasDosInfernos := preload("res://scripts/stages/inferno/regras_dos_infernos.gd")

## (2026-12-07: o inferno 5, o da red valve da capela, joga igual aos dois.)
const CENAS := ["res://scenes/stages/inferno/inferno.tscn", "res://scenes/stages/inferno_2/inferno_2.tscn",
	"res://scenes/stages/inferno_5/inferno_5.tscn",
	# (2026-12-10) os santuários das auras jogam como o inferno 5
	"res://scenes/stages/santuarios/forja_afogada.tscn", "res://scenes/stages/santuarios/torre_do_raio.tscn",
	"res://scenes/stages/santuarios/poco_gelado.tscn"]
const SERINGA := "seringa_adrenalina"
const SERINGA_MAGIA := "seringa_magia"
const SOM_SERINGA := "res://assets/sounds/player/blood_out.mp3"


## Está num dos dois infernos (qualquer Maycow).
static func no_inferno_1_ou_2(arvore: SceneTree) -> bool:
	if arvore == null or arvore.current_scene == null:
		return false
	return CENAS.has(arvore.current_scene.scene_file_path)


## As regras valem agora? (inferno 1 ou 2 e o Maycow parasita)
static func valem(arvore: SceneTree) -> bool:
	return no_inferno_1_ou_2(arvore) and not GlobalEvents.is_maycow_normal


## Acabou de entrar no inventário: com o Maycow PARASITA (em qualquer mapa,
## 2026-12-07), a seringa é usada na hora se a barra dela está abaixo de
## `USA_NA_HORA_ABAIXO_DE` (80%) — nem chega a ficar no inventário. Cheia o
## bastante, vai pro bolso.
const USA_NA_HORA_ABAIXO_DE := 0.8

static func ao_pegar(arvore: SceneTree, item_id: String) -> void:
	if GlobalEvents.is_maycow_normal or (item_id != SERINGA and item_id != SERINGA_MAGIA):
		return
	if _fracao(arvore, item_id) >= USA_NA_HORA_ABAIXO_DE:
		return
	if SaveManager.usar_item(item_id):
		_aviso_de_uso(arvore, item_id)


## Quanto a barra da seringa está cheia (0..1).
static func _fracao(arvore: SceneTree, item_id: String) -> float:
	if item_id == SERINGA_MAGIA:
		return SaveManager.current_mp / maxf(1.0, SaveManager.max_mp)
	var jogador: Node = arvore.get_first_node_in_group("player") if arvore else null
	if jogador == null:
		return 1.0
	return float(jogador.get("current_health")) / maxf(1.0, float(jogador.get("max_health")))


## O golpe ia matar: com seringa no inventário, usa uma e fica de pé.
## true = salvou (o sangue já foi reposto).
static func salvar_da_morte(arvore: SceneTree, jogador: Node) -> bool:
	if not valem(arvore) or SaveManager.get_item_amount(SERINGA) <= 0:
		return false
	jogador.set("current_health", 0)
	if not SaveManager.usar_item(SERINGA):
		return false
	_aviso_de_uso(arvore, SERINGA)
	return true


## Há magia (somando a reserva do inventário) pra `custo`?
static func tem_magia(arvore: SceneTree, custo: float) -> bool:
	if SaveManager.current_mp >= custo:
		return true
	return valem(arvore) and SaveManager.get_item_amount(SERINGA_MAGIA) > 0


## Antes de gastar `custo`: se não dá e há seringa de magia, usa quantas forem
## precisas. true = agora dá.
static func garantir_magia(arvore: SceneTree, custo: float) -> bool:
	if SaveManager.current_mp >= custo:
		return true
	if not valem(arvore):
		return false
	while SaveManager.current_mp < custo and SaveManager.get_item_amount(SERINGA_MAGIA) > 0:
		if not SaveManager.usar_item(SERINGA_MAGIA):
			break
		_aviso_de_uso(arvore, SERINGA_MAGIA)
	return SaveManager.current_mp >= custo


static func _aviso_de_uso(arvore: SceneTree, item_id: String) -> void:
	var nome := tr_do_item(item_id)
	GlobalUtils.mostrar_aviso_no_mapa(TranslationServer.translate("AVISO_SERINGA_USADA") % nome)
	GlobalUtils.play_ui_sound(SOM_SERINGA)
	if arvore:
		arvore.call_group("player", "update_ammo_ui")


static func tr_do_item(item_id: String) -> String:
	return TranslationServer.translate(String(SaveManager.item_db.get(item_id, {}).get("name_key", item_id)))
