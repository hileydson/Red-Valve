extends Node

## Harness descartável: abre a sala de teste, solta cada criatura a 7 m do
## Maycow e deixa brigar. O Maycow é curado a cada segundo; a criatura leva
## tiro de tempos em tempos (defesas, cambaleio) e morre no fim.
##
##     CRIATURAS=bizentty,rukist SAIDA=/dir CRIATURA_LOG=1 \
##     Godot_v4.6.1 --path red-valve res://tools/criaturas/teste_luta.tscn

var _sala: Node


func _ready() -> void:
	SaveManager.current_slot = 9
	var exec := Node.new()
	exec.name = "executor_teste"
	exec.set_script(load("res://tools/criaturas/teste_luta_exec.gd"))
	get_tree().root.add_child.call_deferred(exec)
