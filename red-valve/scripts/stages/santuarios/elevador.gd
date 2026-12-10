extends AnimatableBody3D

## O ELEVADOR DOS SANTUÁRIOS (2026-12-10): a plataforma de ferro que corre no
## poço entre dois andares, como os elevadores do Doom.
##
##   - pisou nela parado: depois de um instante ela vai pro outro andar;
##   - chegou e ele desceu dela: depois de `VOLTA` s ela volta pro andar de
##     DESCANSO (o de quem chega primeiro);
##   - quem está no outro andar, na beira do poço, CHAMA: ela vem buscar.
##
## Corre por Tween na física (`sync_to_physics` leva o jogador junto — ver
## [[project-animatable-tween-fisica]]); o poço e as bordas são da cena gerada.
## Quem monta: `santuario.gd`, com os dados do .json.

const LAYER_CHAO := 2
const ESPERA := 0.7
const VOLTA := 4.0
const VELOCIDADE := 2.2      # m/s
const ESPESSURA := 0.35
const SOM := "res://assets/sounds/escola/zumbido_eletrico.ogg"

var x0 := 0.0
var z0 := 0.0
var x1 := 4.0
var z1 := 4.0
var y0 := 0.0
var y1 := 5.0
## 0 = descansa embaixo, 1 = em cima.
var descanso := 0
var bloqueado := false

var _em := 0                   # 0 embaixo, 1 em cima
var _movendo := false
var _pisado := 0.0
var _fora := 0.0
var _player: Node3D
var _area: Area3D
var _dentro := false
## Chegou com ele em cima: só anda de novo depois que ele sair e pisar outra vez.
var _precisa_sair := false
var _som: AudioStreamPlayer3D
var _luz: OmniLight3D


func _ready() -> void:
	process_physics_priority = -10
	sync_to_physics = true
	collision_layer = LAYER_CHAO
	collision_mask = 0
	var w := x1 - x0 - 0.12
	var d := z1 - z0 - 0.12
	var mesh := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(w, ESPESSURA, d)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.30, 0.26)
	mat.metallic = 0.7
	mat.roughness = 0.55
	caixa.material = mat
	mesh.mesh = caixa
	mesh.position = Vector3.DOWN * ESPESSURA * 0.5
	add_child(mesh)
	# as faixas de aviso nas bordas
	var faixa_mat := StandardMaterial3D.new()
	faixa_mat.albedo_color = Color(0.95, 0.7, 0.1)
	faixa_mat.emission_enabled = true
	faixa_mat.emission = Color(0.95, 0.6, 0.1)
	faixa_mat.emission_energy_multiplier = 0.6
	for lado in [-1.0, 1.0]:
		var f := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(w, 0.04, 0.18)
		b.material = faixa_mat
		f.mesh = b
		f.position = Vector3(0, 0.02, lado * (d * 0.5 - 0.12))
		add_child(f)
	var forma := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(w, ESPESSURA, d)
	forma.shape = bx
	forma.position = Vector3.DOWN * ESPESSURA * 0.5
	add_child(forma)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.monitorable = false
	var fa := CollisionShape3D.new()
	var ba := BoxShape3D.new()
	ba.size = Vector3(w - 0.4, 1.6, d - 0.4)
	fa.shape = ba
	fa.position = Vector3.UP * 0.9
	_area.add_child(fa)
	add_child(_area)
	_area.body_entered.connect(func(c: Node3D) -> void:
		if c.is_in_group("player"):
			_dentro = true)
	_area.body_exited.connect(func(c: Node3D) -> void:
		if c.is_in_group("player"):
			_dentro = false)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.7, 0.3)
	_luz.light_energy = 1.0
	_luz.omni_range = 4.0
	_luz.position = Vector3.UP * 0.6
	add_child(_luz)
	_som = AudioStreamPlayer3D.new()
	if ResourceLoader.exists(SOM):
		_som.stream = load(SOM)
	_som.volume_db = -2.0
	_som.unit_size = 6.0
	_som.max_distance = 30.0
	add_child(_som)
	_em = descanso
	global_position = Vector3((x0 + x1) * 0.5, y1 if _em == 1 else y0, (z0 + z1) * 0.5)


func _physics_process(delta: float) -> void:
	if _movendo or bloqueado:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	if _dentro:
		_fora = 0.0
		if _precisa_sair:
			return
		_pisado += delta
		if _pisado >= ESPERA:
			_ir(1 - _em)
		return
	_pisado = 0.0
	_precisa_sair = false
	# alguém chamando do outro andar, na beira do poço
	var outro_y := y1 if _em == 0 else y0
	var meio := Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)
	var p := Vector2(_player.global_position.x, _player.global_position.z)
	var meia := maxf(x1 - x0, z1 - z0) * 0.5
	if absf(_player.global_position.y - 1.0 - outro_y) < 1.4 and p.distance_to(meio) < meia + 2.6:
		_ir(1 - _em)
		return
	# vazia longe do descanso: volta
	if _em != descanso:
		_fora += delta
		if _fora >= VOLTA:
			_ir(descanso)


func _ir(para: int) -> void:
	_movendo = true
	_pisado = 0.0
	_fora = 0.0
	var alvo := y1 if para == 1 else y0
	var dur := absf(alvo - global_position.y) / VELOCIDADE
	if _som.stream:
		_som.play()
	var t := create_tween()
	t.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_property(self, "global_position:y", alvo, maxf(dur, 0.3)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		_em = para
		_movendo = false
		_precisa_sair = _dentro
		_som.stop()
		GlobalUtils.shake_camera(0.08, 0.15))
