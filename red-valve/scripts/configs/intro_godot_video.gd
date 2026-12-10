extends Node2D

@onready var video: VideoStreamPlayer = $VideoStreamPlayer
var is_fading: bool = false

func _ready() -> void:
	# Fade In
	video.modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(video, "modulate:a", 1.0, 1.5)

func _process(delta: float) -> void:
	if is_fading: return
	
	# O vídeo já sai num fade lento (5.6s a 7.8s, duração total 8.4s); a troca de cena acompanha o fim dele
	if video.stream_position >= 6.6:
		_start_fade_out()
	
	# Permite pular o video
	if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_menu_game"):
		_start_fade_out()

func _start_fade_out() -> void:
	if is_fading: return
	is_fading = true
	
	# Fade Out
	var tween = create_tween()
	tween.tween_property(video, "modulate:a", 0.0, 1.5)
	tween.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/configs/intro_pacoca_producoes.tscn"))

func _on_finished() -> void:
	# Fallback caso o vídeo termine antes do stream_position atingir o alvo por algum bug de framerate
	if not is_fading:
		_start_fade_out()
