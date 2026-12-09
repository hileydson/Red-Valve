extends Node

## TEMPORÁRIO (2026-12-09): roda a cutscene "O Fogo da Boca" (fim do Cap. 4)
## — o Maycow de joelhos na grelha queimando em câmera lenta
## (`cutscene_fogo_arena_2.gd`). Slot 9 (teste): marca a arena 2 como feita
## (assim a battlefield_2 abre sem o Leo nem a luta), abre a arena e chama o
## `_fim_da_luta` dela, que é quem dispara a cena no jogo. No fim, como no
## jogo de verdade, a arena salva e vai pra igreja.

const ARENA_2 := "res://scenes/stages/battlefield/battlefield_2.tscn"


func _ready() -> void:
	SaveManager.current_slot = 9
	Eventos.forcar(Eventos.CAP4_CONCLUIDO, false)
	Eventos.forcar(Eventos.CAP4_ARENA_2, true)
	var ex := Node.new()
	ex.name = "rodar_fogo_executor"
	ex.set_script(load("res://tools/rodar_cutscene/executor_fim_da_luta.gd"))
	ex.set("destino", ARENA_2)
	get_tree().root.add_child.call_deferred(ex)
