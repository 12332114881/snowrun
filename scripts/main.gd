extends Node3D

@onready var player: CharacterBody3D = $SnowmanPlayer
@onready var score_label: Label = $HUD/ScoreLabel
@onready var game_over_panel: Control = $HUD/GameOverPanel

var start_z: float = 0.0
var best_distance: float = 0.0
var is_game_over: bool = false

func _ready() -> void:
	start_z = player.global_position.z
	game_over_panel.visible = false
	_build_street_environment()

	for chaser in [$BrotherBlue, $BrotherGreen]:
		if chaser:
			chaser.player_caught.connect(_on_player_caught)

func _process(_delta: float) -> void:
	if is_game_over:
		if Input.is_key_pressed(KEY_R):
			get_tree().reload_current_scene()
		return

	var dist: float = max(0.0, start_z - player.global_position.z)
	if dist > best_distance:
		best_distance = dist
	score_label.text = "SNOWRUN  |  Дистанция: %.1f м" % best_distance

func _on_player_caught() -> void:
	if is_game_over:
		return
	is_game_over = true
	player.is_dead = true
	game_over_panel.visible = true

func _build_street_environment() -> void:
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

	# Streetlamps & Forest along Z from +6 to -80
	for z_pos in range(4, -84, -8):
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

			# Pine tree behind sidewalk
			var tx: float = float(side) * randf_range(7.5, 13.0)
			var tz: float = float(z_pos) + randf_range(-2.0, 2.0)
			var tr := MeshInstance3D.new()
			var tcyl := CylinderMesh.new()
			tcyl.top_radius = 0.18
			tcyl.bottom_radius = 0.22
			tcyl.height = 1.6
			tr.mesh = tcyl
			tr.material_override = trunk_mat
			add_child(tr)
			tr.global_position = Vector3(tx, 0.8, tz)

			for layer in range(3):
				var cone := MeshInstance3D.new()
				var cm := CylinderMesh.new()
				cm.top_radius = 0.02
				cm.bottom_radius = 1.3 - layer * 0.3
				cm.height = 1.8 - layer * 0.2
				cone.mesh = cm
				cone.material_override = pine_mat
				add_child(cone)
				cone.global_position = Vector3(tx, 2.1 + layer * 1.1, tz)
