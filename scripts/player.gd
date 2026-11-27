extends CharacterBody3D

@export var speed: float = 9.0
@export var jump_velocity: float = 6.8
@export var trail_interval: float = 0.22
@export var mouse_sensitivity: float = 0.003

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var waddle_time: float = 0.0
var trail_timer: float = 0.0
var is_dead: bool = false
var yaw: float = 0.0
var pitch: float = -0.35

@onready var model: Node3D = $Model
@onready var camera_pivot: Node3D = $CameraPivot

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sensitivity
		pitch = clamp(pitch - event.relative.y * mouse_sensitivity, -0.75, 0.15)
		if camera_pivot:
			camera_pivot.rotation.y = yaw
			camera_pivot.rotation.x = pitch
	elif event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not is_dead:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# Also allow holding Left Mouse Button to run forward in the mouse direction
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and input_dir == Vector2.ZERO:
		input_dir = Vector2(0, -1)

	var basis := Basis(Vector3.UP, yaw)
	var direction := (basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		if model:
			var target_angle := atan2(direction.x, direction.z)
			model.rotation.y = lerp_angle(model.rotation.y, target_angle, 10.0 * delta)
			waddle_time += delta * 12.0
			model.rotation.z = sin(waddle_time) * 0.12
			model.position.y = abs(sin(waddle_time)) * 0.12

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

	var tween := create_tween()
	tween.tween_interval(4.5)
	tween.tween_property(mark, "scale", Vector3(0.01, 1.0, 0.01), 1.5)
	tween.tween_callback(mark.queue_free)
