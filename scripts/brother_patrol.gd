extends CharacterBody3D

# Patrolling brother inside the house
@export var patrol_points: Array[Vector3] = []
@export var walk_speed: float = 3.5
@export var chase_speed: float = 6.5
@export var catch_distance: float = 1.4
@export var detect_range: float = 9.0

signal player_caught

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var current_point: int = 0
var target: Node3D = null
var state: String = "patrol"
var run_time: float = 0.0
var wait_timer: float = 0.0

@onready var model: Node3D = $Model

func _ready() -> void:
	target = get_tree().get_first_node_in_group("player")
	add_to_group("chaser")

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if target == null or not is_instance_valid(target):
		target = get_tree().get_first_node_in_group("player")
		return

	var to_player: Vector3 = target.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	# State transitions
	if dist <= detect_range:
		state = "chase"
	elif state == "chase" and dist > detect_range * 1.5:
		state = "patrol"

	match state:
		"chase":
			_do_chase(delta, to_player, dist)
		"patrol":
			_do_patrol(delta)

	move_and_slide()

func _do_chase(delta: float, to_player: Vector3, dist: float) -> void:
	if dist <= catch_distance:
		emit_signal("player_caught")
		return
	var dir := to_player.normalized()
	velocity.x = dir.x * chase_speed
	velocity.z = dir.z * chase_speed
	run_time += delta * 14.0
	if model:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(dir.x, dir.z), 10.0 * delta)
		model.rotation.z = sin(run_time) * 0.1
		model.position.y = abs(sin(run_time)) * 0.14

func _do_patrol(delta: float) -> void:
	if patrol_points.is_empty():
		velocity.x = 0.0
		velocity.z = 0.0
		return

	wait_timer -= delta
	if wait_timer > 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var dest: Vector3 = patrol_points[current_point]
	var to_dest: Vector3 = dest - global_position
	to_dest.y = 0.0
	var dist: float = to_dest.length()

	if dist < 0.8:
		current_point = (current_point + 1) % patrol_points.size()
		wait_timer = randf_range(0.6, 1.8)
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		var dir := to_dest.normalized()
		velocity.x = dir.x * walk_speed
		velocity.z = dir.z * walk_speed
		run_time += delta * 8.0
		if model:
			model.rotation.y = lerp_angle(model.rotation.y, atan2(dir.x, dir.z), 8.0 * delta)
			model.rotation.z = sin(run_time) * 0.08
			model.position.y = abs(sin(run_time)) * 0.1
