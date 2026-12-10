extends Node

## A RISADA DE PALHAÇO DA DONA NICE (2026-12-10).
##
## Durante a briga (as duas fases), de tempos em tempos, a esmo, ela solta uma
## gargalhada de velha maluca — a risada de palhaço (`risada_velha_N`, de
## `tools/audio/gerar_sons_igreja.py nice_gritos`). Nunca por cima do resmungo
## dela (fase 1) e nunca a mesma risada duas vezes seguidas.
##
## O boss cria este nó no `_ready` e chama `preparar(self)`; o relógio só anda
## com ela ativa (`_ativa`) e viva (`dead`).

const SOM := "res://assets/sounds/igreja/risada_velha_%d.ogg"
const N_RISADAS := 5
## Segundos entre uma risada e outra (sorteado a cada vez).
const INTERVALO := Vector2(7.0, 15.0)
## A primeira não vem logo de cara.
const PRIMEIRA := Vector2(4.0, 8.0)

var _dono: Node3D
var _voz: AudioStreamPlayer3D
var _falta := 0.0
var _ultima := -1


func preparar(dono: Node3D, altura_da_boca: float = 1.6) -> void:
	_dono = dono
	_voz = AudioStreamPlayer3D.new()
	_voz.name = "risada"
	_voz.unit_size = 8.0
	_voz.max_distance = 60.0
	_voz.volume_db = 3.0
	_voz.position = Vector3.UP * altura_da_boca
	dono.add_child.call_deferred(_voz)
	_falta = randf_range(PRIMEIRA.x, PRIMEIRA.y)


func _process(delta: float) -> void:
	if not is_instance_valid(_dono) or _voz == null or not _voz.is_inside_tree():
		return
	if bool(_dono.get("dead")):
		if _voz.playing:
			_voz.stop()
		set_process(false)
		return
	if not bool(_dono.get("_ativa")) or GlobalEvents.in_cutscene:
		return
	_falta -= delta
	if _falta > 0.0:
		return
	# não fala por cima do resmungo dela
	var resmungo = _dono.get("_voz")
	if resmungo is AudioStreamPlayer3D and (resmungo as AudioStreamPlayer3D).playing:
		_falta = 1.0
		return
	_rir()


func _rir() -> void:
	_falta = randf_range(INTERVALO.x, INTERVALO.y)
	var i := randi() % N_RISADAS
	if i == _ultima:
		i = (i + 1) % N_RISADAS
	_ultima = i
	_voz.stream = load(SOM % (i + 1))
	_voz.pitch_scale = randf_range(0.95, 1.07)
	_voz.play()
