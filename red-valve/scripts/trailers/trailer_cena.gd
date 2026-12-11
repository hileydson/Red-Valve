extends Node

## Cena de entrada de um trailer (scenes/trailers/*.tscn). Só cria o diretor na
## root (ele sobrevive às trocas de cena) e entrega o roteiro.

const Diretor := preload("res://scripts/trailers/trailer_diretor.gd")

## Script do roteiro (trailer_cinematico.gd / trailer_gameplay.gd).
@export var roteiro: Script


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color.BLACK)
	var d: Node = Diretor.new()
	get_tree().root.add_child.call_deferred(d)
	await get_tree().process_frame
	await get_tree().process_frame
	d.call("comecar", roteiro)
