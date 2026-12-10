extends "res://scripts/stages/inferno/pulpito_do_poder.gd"

## O PÚLPITO DE UMA AURA DAS ARMAS (2026-12-10, `auras_das_armas.gd`).
##
## O mesmo altar dos poderes da cogblade (`pulpito_do_poder.gd`), com a chama
## da cor da aura. Tocar a chama é a mesma cena da aura do amuleto, sem evento
## da história: a aura entra em `SaveManager.auras_obtidas` e a tela de aura
## nova lembra que ela se põe numa arma pela aba AURAS.
##
## Quem monta: os santuários (`santuario.gd`), no fim de cada um.

const AurasDasArmas := preload("res://scripts/systems/auras_das_armas.gd")

signal absorvida

## "fogo", "gelo" ou "luz".
var aura_id := ""


func _ready() -> void:
	if AurasDasArmas.obtida(aura_id):
		queue_free()
		return
	var a: Dictionary = AurasDasArmas.AURAS.get(aura_id, {})
	cor = a.get("cor", cor)
	cor_miolo = a.get("miolo", cor_miolo)
	prompt = "PROMPT_TOCAR_AURA_" + aura_id.to_upper()
	super._ready()


func _pegar_chama() -> void:
	var dono := get_parent() as Node3D
	var player := dono.get_node_or_null("Player") as CharacterBody3D if dono else null
	if player == null or not is_instance_valid(_chama):
		if is_instance_valid(_selecao):
			_selecao.disponivel = true
		return
	var antes := GlobalUtils.objetivo_texto()
	var cena = CutsceneAura.new()
	cena.name = "cutscene_aura_" + aura_id
	cena.evento = ""
	cena.cor_aura = cor
	dono.add_child(cena)
	cena.rodar(dono, player, _chama)
	await cena.terminou
	if not cena.entrou:
		if is_instance_valid(_selecao):
			_selecao.disponivel = true
		return
	AurasDasArmas.obter(aura_id)
	SaveManager.save_game()
	if is_instance_valid(_selecao):
		_selecao.disponivel = false
		_selecao._pintar(null)
		_selecao.queue_free()
	if has_node("ponto_no_mapa"):
		get_node("ponto_no_mapa").queue_free()
	await get_tree().create_timer(2.0, false).timeout
	if not is_inside_tree():
		return
	_mostrar_poder_novo()
	await get_tree().create_timer(1.0, false).timeout
	if not is_inside_tree():
		return
	if antes != "":
		GlobalUtils.mostrar_objetivo(antes)
	absorvida.emit()


func _mostrar_poder_novo() -> void:
	var tela: CanvasLayer = load(CENA_ITEM_OBTIDO).instantiate()
	tela.model_path = AuraDoAmuleto.modelo_atual()
	tela.aura = true
	tela.cor_aura = cor
	tela.texto = tr("AURA_NOVA")
	tela.destaque = tr(String(AurasDasArmas.AURAS[aura_id]["nome"]))
	tela.detalhe = tr("AURA_NOVA_DETALHE")
	get_tree().root.add_child(tela)
