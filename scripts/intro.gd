extends Control

@onready var video_player: VideoStreamPlayer = $VideoStreamPlayer

var skipped: bool = false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	video_player.finished.connect(_go_to_game)
	video_player.play()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("jump"):
		_go_to_game()
	elif event is InputEventMouseButton and event.pressed:
		_go_to_game()

func _go_to_game() -> void:
	if skipped:
		return
	skipped = true
	video_player.stop()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
