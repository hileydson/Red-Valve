extends Node

## A TRILHA DO CAPÍTULO 5, do amuleto quebrado até a última luta. Fica pendurada
## no GlobalUtils e, a cada troca de cena e a cada evento da história, escolhe a
## faixa (a música atravessa as cenas: `GlobalUtils.tocar_musica`, que não
## reinicia a mesma faixa):
##
##   1. a ORIENTAÇÃO (amuleto quebrado -> a red valve da oficina): o teclado da
##      cutscene do amuleto (`cutscene_amuleto_quebrado.gd`) continua tocando
##      em toda cena — cidade, casas, oficina;
##   2. entrou na red valve da oficina (o vórtice puxa: `CAP5_RED_VALVE_OFICINA`)
##      até chegar na última luta: metalcore RÁPIDO (os infernos 1 e 2, e o que
##      vier no meio);
##   3. a arena 3 (a luta do Jimmy na jaula): metalcore pesado e mais LENTO, em
##      laço; acaba quando o último cai (`battlefield_3._fim_da_luta`).
##
## Depois do resgate a trilha é das cenas do fim (a oficina, o hospital, os
## créditos). Fora do jogo (menu principal, telas sem cena de fase) não mexe
## em nada — o menu para a música sozinho.

const TECLADO := "res://assets/sounds/musicas/teclado_amuleto.ogg"
const METAL_RAPIDO := "res://assets/sounds/musicas/inferno_metal_rapido.ogg"
const METAL_LENTO := "res://assets/sounds/musicas/batalha_final_metal.ogg"
const VOLUME := {TECLADO: -8.0, METAL_RAPIDO: -13.0, METAL_LENTO: -11.0}

const INFERNOS := [
	"res://scenes/stages/inferno/inferno.tscn",
	"res://scenes/stages/inferno_2/inferno_2.tscn",
]
const ARENA_3 := "res://scenes/stages/battlefield/battlefield_3.tscn"
## Só as fases contam (o menu, o trailer e os harness ficam de fora).
const FASES := "res://scenes/stages/"
const COM_MUSICA_PROPRIA := ["res://scenes/stages/capela/capela.tscn",
	"res://scenes/stages/inferno_5/inferno_5.tscn",
	"res://scenes/stages/santuarios/forja_afogada.tscn", "res://scenes/stages/santuarios/torre_do_raio.tscn",
	"res://scenes/stages/santuarios/poco_gelado.tscn"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().scene_changed.connect(_avaliar)
	Eventos.mudou.connect(func(_id: String, _feito: bool) -> void: _avaliar.call_deferred())


func _avaliar() -> void:
	var cena := get_tree().current_scene
	# no meio da troca de cena (a cena velha já saiu): não corta nada
	if cena == null or not cena.scene_file_path.begins_with(FASES):
		return
	var faixa := faixa_da_cena(cena)
	if faixa != "":
		GlobalUtils.tocar_musica(faixa, VOLUME[faixa], 2.5)
	elif GlobalUtils.musica_atual in VOLUME:
		GlobalUtils.parar_musica(2.5)


## A faixa do Capítulo 5 pra esta cena agora, ou "" (nenhuma destas).
static func faixa_da_cena(cena: Node) -> String:
	if Eventos.capitulo_atual() != Eventos.CAPITULO_5 or not Eventos.caminho_do_jimmy():
		return ""
	var caminho := cena.scene_file_path
	# a capela dos ossos e o inferno 5 tocam o órgão deles (2026-12-07)
	if caminho in COM_MUSICA_PROPRIA:
		return ""
	if caminho == ARENA_3:
		return "" if cena.get("_luta_acabou") == true else METAL_LENTO
	if not Eventos.feito(Eventos.CAP5_AMALDICOADO):
		return ""
	if caminho in INFERNOS or Eventos.feito(Eventos.CAP5_RED_VALVE_OFICINA):
		return METAL_RAPIDO
	return TECLADO
