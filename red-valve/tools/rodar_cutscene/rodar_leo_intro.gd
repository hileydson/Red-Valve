extends Node

## TEMPORÁRIO (2026-12-09): roda a cutscene "O Riso no Pináculo" (Cap. 4) —
## o Leo Weaky fala, salta na grelha e puxa a labareda. Slot 9 (teste),
## eventos até o portal do inferno 3 (arena 2 não vencida), abre a
## battlefield_2 e põe o Maycow dentro do raio do gatilho (15 m do adro).

const ARENA_2 := "res://scenes/stages/battlefield/battlefield_2.tscn"
const PERTO_DO_ADRO := Vector3(0.0, 3.0, 14.0)


func _ready() -> void:
	SaveManager.current_slot = 9
	Eventos.forcar(Eventos.CAP4_ARENA_2, false)
	Eventos.forcar(Eventos.CAP4_PORTAL_INFERNO_3, true)
	var ex := Node.new()
	ex.name = "rodar_leo_intro_executor"
	ex.set_script(load("res://tools/rodar_cutscene/executor.gd"))
	ex.set("destino", ARENA_2)
	ex.set("posicao", PERTO_DO_ADRO)
	get_tree().root.add_child.call_deferred(ex)
