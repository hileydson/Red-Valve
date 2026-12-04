extends Node

## A QUEDA DA GALERIA DA IGREJA.
##
## As galerias (o 2º andar) ficam a 9,9 m da nave. Quem pula ou escorrega lá de
## cima chega embaixo com as duas mãos no chão, fica um instante e levanta — e
## paga um quarto do sangue.
##
## Mede a altura do PULO inteiro (o ponto mais alto do voo até onde pousou), e
## só conta queda de mais de `QUEDA_MINIMA`: o degrau do coro (0,9 m), a escada
## e os bancos tombados ficam de fora.
##
## O clipe `queda_maos` é do Maycow normal (vem dos clipes do Capítulo 4,
## `tools/blender/capitulo_4/anim_capitulo_4.py`); o parasita tem outro rig e
## só leva o dano e o tranco.

const CorpoDoMaycow := preload("res://scripts/cutscenes/corpo_do_maycow.gd")
const CLIPES_CAP4 := "res://assets/3d_model/npc/capitulo_4/maycow_normal_clipes.glb"
const CLIPE := &"cap4/queda_maos"
const SOM_MAOS := preload("res://assets/sounds/igreja/tapa_chao.ogg")

const QUEDA_MINIMA := 5.0
const DANO := 0.25
## quanto do clipe ele fica sem controle (o clipe inteiro é 1,8 s)
const DURACAO := 1.7

var _player: CharacterBody3D = null
var _no_ar: bool = false
var _topo: float = 0.0
var _caindo_agora: bool = false


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
		if _player == null:
			return
	if _caindo_agora:
		return
	var y := _player.global_position.y
	if not _player.is_on_floor():
		if not _no_ar:
			_no_ar = true
			_topo = y
		_topo = maxf(_topo, y)
		return
	if not _no_ar:
		return
	_no_ar = false
	var queda := _topo - y
	# cutscene que leva o corpo (o despertar, a Dona Nice) não é queda
	if queda < QUEDA_MINIMA or GlobalEvents.in_cutscene or GlobalUtils.in_cinematic_cutscene:
		return
	_cair()


func _cair() -> void:
	_caindo_agora = true
	var p := _player
	var dano := int(ceil(float(p.get("max_health")) * DANO))
	p.take_damage(dano)
	_som(p.global_position)
	if int(p.get("current_health")) <= 0:
		# a morte cuida do resto
		_caindo_agora = false
		return
	p.velocity = Vector3.ZERO
	p.cutscene_set_player_control(false)
	var corpo = null
	# com o Jonny no colo o corpo é do colo: só o dano
	if GlobalEvents.is_maycow_normal and not bool(p.get("carregando_jonny")):
		corpo = CorpoDoMaycow.assumir(p)
		if corpo.ap and _por_clipes(corpo.ap):
			corpo.tocar(CLIPE, 0.08)
		else:
			corpo.soltar()
			corpo = null
	await get_tree().create_timer(DURACAO).timeout
	if corpo:
		corpo.soltar()
	if is_instance_valid(p):
		p.cutscene_set_player_control(true)
	_caindo_agora = false


## A biblioteca dos clipes do Capítulo 4 no AnimationPlayer do corpo. Os
## caminhos das trilhas (`Armature/Skeleton3D:...`) são os mesmos do modelo
## do player.
func _por_clipes(ap: AnimationPlayer) -> bool:
	var cena := load(CLIPES_CAP4) as PackedScene
	if cena == null:
		return false
	var inst := cena.instantiate()
	var fonte := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var ok := false
	if fonte and fonte.has_animation_library(""):
		var lib := fonte.get_animation_library("")
		if lib.has_animation(String(CLIPE).trim_prefix("cap4/")):
			ap.add_animation_library("cap4", lib)
			ok = true
	inst.free()
	return ok


func _som(onde: Vector3) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = SOM_MAOS
	s.volume_db = 2.0
	s.unit_size = 6.0
	add_child(s)
	s.global_position = onde
	s.play()
	s.finished.connect(s.queue_free)
