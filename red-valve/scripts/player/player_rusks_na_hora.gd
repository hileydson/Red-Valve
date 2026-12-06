extends Node

## IRON RUSKS NA HORA (Capítulo 5 — 2026-12-04).
##
## Todo inimigo já soma os rusks dele ao morrer (`SaveManager.add_iron_rusks`),
## mas o contador do canto só andava na volta da arena (a contagem no meio da
## tela que voa pro canto, `player_amulet._play_iron_rusks_tally`). No
## Capítulo 5 a contagem roda logo depois da morte, fora da arena: juntadas as
## mortes de um mesmo instante, `JUNTAR` segundos depois da última.
## Desde 2026-12-06 vale em todo capítulo (o Maycow normal matando na cidade
## também vê os rusks entrarem); só o prólogo, sem contador, fica de fora.

const JUNTAR := 0.8

var player: Node
var _pendente_antes := 0
var _espera := 0.0
var _contando := false


func _ready() -> void:
	player = get_parent()


func _process(delta: float) -> void:
	var leo := GlobalEvents.luta_no_esquema_do_cap5
	if _contando or not SaveManager.prolog_finished:
		return
	var pendente := SaveManager.iron_rusks_pending
	if pendente <= 0:
		_pendente_antes = 0
		return
	var cena := get_tree().current_scene
	if cena == null or (cena.scene_file_path.contains("battlefield") and not leo) or not player.is_inside_tree() \
			or not player.can_process() or player.get("is_playing_return_effect") == true:
		return
	if pendente != _pendente_antes:
		_pendente_antes = pendente
		_espera = JUNTAR
		return
	_espera -= delta
	if _espera > 0.0 or GlobalEvents.in_cutscene:
		return
	var amuleto := player.get_node_or_null("PlayerAmulet")
	if amuleto == null or not amuleto.has_method("_play_iron_rusks_tally"):
		return
	# a volta da arena já está contando: não abre uma segunda contagem
	if amuleto.get("contando_rusks") == true:
		return
	_contando = true
	await amuleto.call("_play_iron_rusks_tally")
	_contando = false
	_pendente_antes = SaveManager.iron_rusks_pending
