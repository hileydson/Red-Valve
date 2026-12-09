extends Node

## TEMPORÁRIO (2026-12-09): roda a cutscene "O Reencontro" (fim do Cap. 5) —
## Jimmy e Jonny abraçados, o fade e os créditos (`cutscene_final.gd`,
## `creditos.gd`). Slot 9 (teste): a conversa da oficina feita e o fim não
## (`Eventos.levando_jimmy`), abre o hospital e, montado o diretor do Cap. 5,
## chama o reencontro dele na porta da cirurgia do 2º andar.

const HOSPITAL := "res://scenes/stages/hospital/hospital.tscn"


func _ready() -> void:
	SaveManager.current_slot = 9
	Eventos.forcar(Eventos.CAP5_FIM, false)
	Eventos.forcar(Eventos.CAP5_CONVERSA_OFICINA, true)
	var ex := Node.new()
	ex.name = "rodar_reencontro_executor"
	ex.set_script(load("res://tools/rodar_cutscene/executor_reencontro.gd"))
	ex.set("destino", HOSPITAL)
	get_tree().root.add_child.call_deferred(ex)
