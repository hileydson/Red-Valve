extends Node

## TEMPORÁRIO (2026-12-09): roda a cutscene da primeira entrada na igreja
## (Cap. 2) — a Dona Nice com o Jonny (`evento_dona_nice.gd`, estado 0).
## Slot 9 (teste): a igreja destrancada e a Dona Nice ainda viva, e abre o
## interior da igreja, que dispara a chegada sozinho.

const IGREJA := "res://scenes/stages/igreja/igreja_interior.tscn"


func _ready() -> void:
	SaveManager.current_slot = 9
	Eventos.forcar(Eventos.CAP2_DONA_NICE_DERROTADA, false)
	Eventos.forcar(Eventos.CAP2_IGREJA_DESTRANCADA, true)
	SaveManager.evento_dona_nice = 0
	var ex := Node.new()
	ex.name = "rodar_nice_executor"
	ex.set_script(load("res://tools/rodar_cutscene/executor.gd"))
	ex.set("destino", IGREJA)
	ex.set("posicao", Vector3.INF)
	get_tree().root.add_child.call_deferred(ex)
