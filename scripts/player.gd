extends CharacterBody3D

@export var speed: float = 8.5
@export var jump_velocity: float = 6.5
@export var trail_interval: float = 0.22

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var waddle_time: float = 0.0
var trail_timer: float = 0.0
var is_dead: bool = false

@onready var model: Node3D = $Model

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input_dir.x, 0.0, input_dir.y).normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		if model:
			# Face movement direction
			var target_angle := atan2(direction.x, direction.z)
			model.rotation.y = lerp_angle(model.rotation.y, target_angle, 10.0 * delta)
			# Waddle animation
			waddle_time += delta * 12.0
			model.rotation.z = sin(waddle_time) * 0.12
			model.position.y = abs(sin(waddle_time)) * 0.12

		# Spawn snow trail behind snowman
		trail_timer += delta
		if is_on_floor() and trail_timer >= trail_interval:
			trail_timer = 0.0
			_spawn_trail_mark()
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, speed * 8.0 * delta)
		if model:
			model.rotation.z = lerp(model.rotation.z, 0.0, 10.0 * delta)
			model.position.y = lerp(model.position.y, 0.0, 10.0 * delta)

	move_and_slide()

func _spawn_trail_mark() -> void:
	var mark := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.45
	cyl.height = 0.04
	mark.mesh = cyl

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.82, 0.94, 0.85)
	mat.roughness = 0.9
	mark.material_override = mat

	get_parent().add_child(mark)
	mark.global_position = Vector3(global_position.x, 0.02, global_position.z)

	# Fade out and free after 6 seconds
	var tween := create_tween()
	tween.tween_interval(4.5)
	tween.tween_property(mark, "scale", Vector3(0.01, 1.0, 0.01), 1.5)
	tween.tween_callback(mark.queue_free)
