extends Node

## NADA NA MÃO EM CUTSCENE (2026-12-04): as cenas do Capítulo 5 (o púlpito, a
## red valve da oficina, a viagem dos portais) param a física do Maycow, e a
## regra que escondia as mãos e a cogblade mora no `_physics_process` dele —
## parada junto. Este nó roda SEMPRE e chama a regra a cada quadro
## (`player._esconder_o_que_tem_na_mao`).

var player: Node


func _ready() -> void:
	player = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if is_instance_valid(player) and player.has_method("_esconder_o_que_tem_na_mao"):
		player._esconder_o_que_tem_na_mao(GlobalEvents.in_cutscene and not bool(player.get("maos_na_vitoria")))
