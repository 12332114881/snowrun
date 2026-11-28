extends Node3D

@onready var player: CharacterBody3D = $SnowmanPlayer
@onready var score_label: Label = $HUD/ScoreLabel
@onready var game_over_panel: Control = $HUD/GameOverPanel
@onready var victory_panel: Control = $HUD/VictoryPanel

const HOUSE_DOOR_Z: float = -85.0

var start_z: float = 0.0
var best_distance: float = 0.0
var is_ended: bool = false

func _ready() -> void:
	start_z = player.global_position.z
	game_over_panel.visible = false
	victory_panel.visible = false
	_build_impassable_forest_and_street()
	_build_target_house()

	for chaser in [$BrotherBlue, $BrotherGreen]:
		if chaser:
			chaser.player_caught.connect(_on_player_caught)

func _process(_delta: float) -> void:
	if is_ended:
		if Input.is_key_pressed(KEY_R):
			get_tree().reload_current_scene()
		return

	var dist: float = max(0.0, start_z - player.global_position.z)
	if dist > best_distance:
		best_distance = dist
	var total_goal: float = abs(HOUSE_DOOR_Z - start_z)
	score_label.text = "SNOWRUN  |  До дома: %.1f м" % max(0.0, total_goal - dist)

	# Player enters the house doorway
	if player.global_position.z <= HOUSE_DOOR_Z and abs(player.global_position.x) <= 2.2:
		_enter_house()

func _on_player_caught() -> void:
	if is_ended:
		return
	is_ended = true
	player.is_dead = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game_over_panel.visible = true

func _enter_house() -> void:
	if is_ended:
		return
	is_ended = true
	player.is_dead = true
	get_tree().change_scene_to_file("res://scenes/house_interior.tscn")

func _add_static_box(pos: Vector3, sz: Vector3, mat: Material = null) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	body.add_child(col)

	if mat != null:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = sz
		mesh.mesh = box
		mesh.material_override = mat
		body.add_child(mesh)

	add_child(body)
	body.global_position = pos

func _build_target_house() -> void:
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.32, 0.18, 0.09)
	wall_mat.roughness = 0.85

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.92, 0.95, 0.99)
	roof_mat.roughness = 0.7

	var win_mat := StandardMaterial3D.new()
	win_mat.albedo_color = Color(1.0, 0.82, 0.4)
	win_mat.emission_enabled = true
	win_mat.emission = Color(1.0, 0.72, 0.28)
	win_mat.emission_energy_multiplier = 5.0

	var door_glow_mat := StandardMaterial3D.new()
	door_glow_mat.albedo_color = Color(1.0, 0.78, 0.35)
	door_glow_mat.emission_enabled = true
	door_glow_mat.emission = Color(1.0, 0.70, 0.25)
	door_glow_mat.emission_energy_multiplier = 3.5

	# House sits across Z = -85.5 to -95.5, X = -6 to +6, with open doorway at X in [-1.8, 1.8]
	_add_static_box(Vector3(-3.9, 2.5, -85.5), Vector3(4.2, 5.0, 0.5), wall_mat)
	_add_static_box(Vector3(3.9, 2.5, -85.5), Vector3(4.2, 5.0, 0.5), wall_mat)
	_add_static_box(Vector3(0.0, 4.4, -85.5), Vector3(3.6, 1.2, 0.5), wall_mat)
	_add_static_box(Vector3(0.0, 2.5, -95.5), Vector3(12.0, 5.0, 0.5), wall_mat)
	_add_static_box(Vector3(-6.0, 2.5, -90.5), Vector3(0.5, 5.0, 10.0), wall_mat)
	_add_static_box(Vector3(6.0, 2.5, -90.5), Vector3(0.5, 5.0, 10.0), wall_mat)

	# Pitched snow roof (prism-like stacked slabs)
	_add_static_box(Vector3(0.0, 5.4, -90.5), Vector3(13.2, 0.8, 11.2), roof_mat)
	_add_static_box(Vector3(0.0, 6.2, -90.5), Vector3(9.0, 0.9, 10.6), roof_mat)
	_add_static_box(Vector3(0.0, 7.0, -90.5), Vector3(4.5, 0.9, 10.0), roof_mat)

	# Glowing front windows
	for sx in [-3.8, 3.8]:
		var w := MeshInstance3D.new()
		var wb := BoxMesh.new()
		wb.size = Vector3(1.6, 1.4, 0.15)
		w.mesh = wb
		w.material_override = win_mat
		add_child(w)
		w.global_position = Vector3(sx, 2.4, -85.2)

	# Warm glowing doorway floor & beacon light so player clearly sees where to run!
	var entry_pad := MeshInstance3D.new()
	var ep_box := BoxMesh.new()
	ep_box.size = Vector3(3.4, 0.08, 2.5)
	entry_pad.mesh = ep_box
	entry_pad.material_override = door_glow_mat
	add_child(entry_pad)
	entry_pad.global_position = Vector3(0.0, 0.04, -86.2)

	var porch_light := OmniLight3D.new()
	porch_light.light_color = Color(1.0, 0.75, 0.35)
	porch_light.light_energy = 12.0
	porch_light.omni_range = 20.0
	add_child(porch_light)
	porch_light.global_position = Vector3(0.0, 3.6, -84.2)

func _build_impassable_forest_and_street() -> void:
	# Invisible impassable collision walls along forest edges (X = -5.5 and +5.5) and behind start (Z = +12)
	_add_static_box(Vector3(-5.8, 3.0, -42.0), Vector3(1.0, 6.0, 115.0))
	_add_static_box(Vector3(5.8, 3.0, -42.0), Vector3(1.0, 6.0, 115.0))
	_add_static_box(Vector3(0.0, 3.0, 12.0), Vector3(14.0, 6.0, 1.0))

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(0.05, 0.05, 0.06)
	lamp_mat.metallic = 0.8

	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.8, 0.45)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.72, 0.32)
	bulb_mat.emission_energy_multiplier = 6.0

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.18, 0.1, 0.05)

	var pine_mat := StandardMaterial3D.new()
	pine_mat.albedo_color = Color(0.04, 0.16, 0.07)

	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.32, 0.35, 0.40)
	rock_mat.roughness = 0.9

	# Streetlamps every 10m
	for z_pos in range(4, -84, -10):
		for side in [-1, 1]:
			var post := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.08
			cyl.bottom_radius = 0.08
			cyl.height = 4.6
			post.mesh = cyl
			post.material_override = lamp_mat
			add_child(post)
			post.global_position = Vector3(side * 4.5, 2.3, z_pos)

			var bulb := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.22
			bulb.mesh = sph
			bulb.material_override = bulb_mat
			add_child(bulb)
			bulb.global_position = Vector3(side * 3.8, 4.4, z_pos)

			var lt := OmniLight3D.new()
			lt.light_color = Color(1.0, 0.72, 0.35)
			lt.light_energy = 4.5
			lt.omni_range = 12.0
			add_child(lt)
			lt.global_position = Vector3(side * 3.8, 4.1, z_pos)

	# Dense impassable multi-row pine forest on both sides!
	for z_pos in range(10, -98, -3):
		for side in [-1, 1]:
			for row in range(3):
				var tx: float = float(side) * (6.2 + float(row) * 3.0 + randf_range(-0.6, 0.8))
				var tz: float = float(z_pos) + randf_range(-1.2, 1.2)
				var sc: float = randf_range(0.9, 1.45)

				var tr := MeshInstance3D.new()
				var tcyl := CylinderMesh.new()
				tcyl.top_radius = 0.18 * sc
				tcyl.bottom_radius = 0.22 * sc
				tcyl.height = 1.6 * sc
				tr.mesh = tcyl
				tr.material_override = trunk_mat
				add_child(tr)
				tr.global_position = Vector3(tx, 0.8 * sc, tz)

				for layer in range(3):
					var cone := MeshInstance3D.new()
					var cm := CylinderMesh.new()
					cm.top_radius = 0.02
					cm.bottom_radius = (1.35 - layer * 0.3) * sc
					cm.height = (1.85 - layer * 0.2) * sc
					cone.mesh = cm
					cone.material_override = pine_mat
					add_child(cone)
					cone.global_position = Vector3(tx, (2.1 + layer * 1.1) * sc, tz)

	# A few snowy boulders/logs on the road to jump over or dodge
	for oz in [-18.0, -34.0, -52.0, -68.0]:
		var ox: float = randf_range(-2.6, 2.6)
		_add_static_box(Vector3(ox, 0.45, oz), Vector3(1.5, 0.9, 1.2), rock_mat)
