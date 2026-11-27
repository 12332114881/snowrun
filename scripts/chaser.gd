extends CharacterBody3D

@export var chase_speed: float = 6.2
@export var catch_distance: float = 1.65

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var run_time: float = 0.0
var target: Node3D = null

@onready var model: Node3D = $Model

signal player_caught

func _ready() -> void:
	target = get_parent().get_node_or_null("SnowmanPlayer")

func _physics_process(delta: float) -> void:
	if target == null or target.get("is_dead"):
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var dist := to_target.length()

	if dist <= catch_distance:
		emit_signal("player_caught")
		return

	var dir := to_target.normalized()
	velocity.x = dir.x * chase_speed
	velocity.z = dir.z * chase_speed

	if model:
		var target_angle := atan2(dir.x, dir.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_angle, 8.0 * delta)

		run_time += delta * 14.0
		model.rotation.z = sin(run_time) * 0.1
		model.position.y = abs(sin(run_time)) * 0.18

	move_and_slide()
