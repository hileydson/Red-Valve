extends Node

## TEMPORÁRIO (2026-12-09): abre a escola já na luta com o Grizzolito (Cap. 1),
## no slot 9 (teste), pra ver a cabeça dele caindo.

const ESCOLA := "res://scenes/stages/escola/escola.tscn"


func _ready() -> void:
	SaveManager.current_slot = 9
	Eventos.forcar(Eventos.CAP1_GRIZZOLITO_DERROTADO, false)
	Eventos.forcar(Eventos.CAP1_ESCOLA_TRANSFORMADA, true)
	var ex := Node.new()
	ex.name = "rodar_luta_executor"
	ex.set_script(load("res://tools/rodar_cutscene/executor.gd"))
	ex.set("destino", ESCOLA)
	ex.set("posicao", Vector3.INF)
	get_tree().root.add_child.call_deferred(ex)
