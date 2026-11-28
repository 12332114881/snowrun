extends Node3D

@onready var status_label: Label = $HUD/StatusLabel

func _ready() -> void:
	status_label.text = "ДОМ — ГЛАВА 1: Ты забежал внутрь! Дверь заперта от братьев.\nОсмотри гостиную и кухню (R — заново)"

func _process(_delta: float) -> void:
	if Input.is_key_pressed(KEY_R):
		get_tree().change_scene_to_file("res://scenes/main.tscn")
