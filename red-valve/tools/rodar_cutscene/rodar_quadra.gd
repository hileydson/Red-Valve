extends Node

## TEMPORÁRIO (2026-12-09): roda a cutscene "O Raio da Dona Nice" (Cap. 1).
## Slot 9 (teste), eventos do Cap. 1 até a conversa da 107, abre a escola e
## põe o Maycow no pátio, que é o gatilho da cena da quadra.

const ESCOLA := "res://scenes/stages/escola/escola.tscn"
const NO_PATIO := Vector3(25.5, 0.6, 24.0)


func _ready() -> void:
	SaveManager.current_slot = 9
	Eventos.forcar(Eventos.CAP1_ESCOLA_TRANSFORMADA, false)
	Eventos.forcar(Eventos.CAP1_FALOU_DO_JONNY, true)
	var ex := Node.new()
	ex.name = "rodar_quadra_executor"
	ex.set_script(load("res://tools/rodar_cutscene/executor.gd"))
	ex.set("destino", ESCOLA)
	ex.set("posicao", NO_PATIO)
	get_tree().root.add_child.call_deferred(ex)
