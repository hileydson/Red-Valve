extends Node

## TEMPORÁRIO (2026-12-09): roda a cutscene "O Resgate" (Cap. 5) — a jaula
## aberta, o abraço e a saída pela ponte (`cutscene_resgate_jimmy.gd`).
## Slot 9 (teste): o caminho até o portal do inferno 2 feito e o Jimmy ainda
## preso (assim a battlefield_3 monta a jaula), abre a arena 3 e chama o
## `_fim_da_luta` dela, que é quem dispara a cena no jogo. No fim, como no
## jogo de verdade, a arena salva e vai pra oficina.

const ARENA_3 := "res://scenes/stages/battlefield/battlefield_3.tscn"


func _ready() -> void:
	SaveManager.current_slot = 9
	Eventos.forcar(Eventos.CAP5_JIMMY_RESGATADO, false)
	Eventos.forcar(Eventos.CAP5_PORTAL_INFERNO_2, true)
	var ex := Node.new()
	ex.name = "rodar_resgate_executor"
	ex.set_script(load("res://tools/rodar_cutscene/executor_fim_da_luta.gd"))
	ex.set("destino", ARENA_3)
	get_tree().root.add_child.call_deferred(ex)
