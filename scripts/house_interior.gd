extends Node3D

# 5 locks to open, 5 items to collect
# House: 3 floors (each 5m tall), 20m x 14m footprint
# Items scattered across all 3 floors in different rooms

const FLOOR_H: float = 5.5
const W: float = 32.0
const D: float = 22.0

# Item -> which lock it opens
const LOCK_DATA = [
	{"key": "rusty_key",    "name": "Ржавый ключ",      "lock": "Засов",          "color": Color(0.85, 0.65, 0.1)},
	{"key": "wire_cutters", "name": "Кусачки",           "lock": "Цепной замок",   "color": Color(0.7, 0.75, 0.8)},
	{"key": "crowbar",      "name": "Фомка",             "lock": "Деревянная балка","color": Color(0.55, 0.3, 0.1)},
	{"key": "code_note",    "name": "Записка с кодом",   "lock": "Кодовый замок",  "color": Color(0.95, 0.95, 0.5)},
	{"key": "battery",      "name": "Старая батарейка",  "lock": "Электрозамок",   "color": Color(0.2, 0.9, 0.3)},
]

var inventory: Array[String] = []
var locks_opened: int = 0
var total_locks: int = LOCK_DATA.size()
var is_ended: bool = false

@onready var hud_label: Label = $HUD/HUDLabel
@onready var inventory_label: Label = $HUD/InventoryLabel
@onready var message_label: Label = $HUD/MessageLabel
@onready var end_panel: Control = $HUD/EndPanel
@onready var end_label: Label = $HUD/EndPanel/Label

func _ready() -> void:
	add_to_group("interior")
	end_panel.visible = false
	_build_house()
	_spawn_items()
	_spawn_brothers()
	_update_hud()
	# Capture mouse
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_delta: float) -> void:
	if is_ended:
		if Input.is_key_pressed(KEY_R):
			get_tree().change_scene_to_file("res://scenes/house_interior.tscn")
		elif Input.is_key_pressed(KEY_ESCAPE):
			get_tree().change_scene_to_file("res://scenes/main.tscn")
		return

	# Check if standing at exit door (floor 0 front center)
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player and locks_opened >= total_locks:
		if player.global_position.distance_to(Vector3(0, 0.5, D / 2.0 - 1.0)) < 3.0:
			_win()

func collect_item(key: String, item_name: String) -> void:
	if key in inventory:
		return
	inventory.append(key)
	# Check which lock this opens
	for ldata in LOCK_DATA:
		if ldata["key"] == key:
			locks_opened += 1
			_show_message("✓ Подобрал: " + item_name + "\n→ Открыт: " + ldata["lock"] + "  (%d/%d)" % [locks_opened, total_locks])
			break
	_update_hud()
	if locks_opened >= total_locks:
		_show_message("ВСЕ ЗАМКИ ОТКРЫТЫ! Беги к входной двери (1-й этаж, центр)!")

func _update_hud() -> void:
	hud_label.text = "🔒 Замков открыто: %d / %d\n📍 WASD+Мышь – идти  |  Esc – выйти" % [locks_opened, total_locks]
	var inv_text: String = "🎒 Инвентарь:"
	for ldata in LOCK_DATA:
		var check: String = "✓" if ldata["key"] in inventory else "○"
		inv_text += "\n  %s %s" % [check, ldata["name"]]
	inventory_label.text = inv_text

var _msg_tween: Tween = null
func _show_message(text: String) -> void:
	message_label.text = text
	message_label.modulate.a = 1.0
	if _msg_tween:
		_msg_tween.kill()
	_msg_tween = create_tween()
	_msg_tween.tween_interval(3.5)
	_msg_tween.tween_property(message_label, "modulate:a", 0.0, 1.0)

func _win() -> void:
	if is_ended:
		return
	is_ended = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var p: Node3D = get_tree().get_first_node_in_group("player")
	if p:
		p.set("is_dead", true)
	end_label.text = "🎉 ПОБЕГ УДАЛСЯ!\nТы открыл все замки и сбежал!\n\nR – заново  |  Esc – главное меню"
	end_panel.color = Color(0.02, 0.15, 0.04, 0.82)
	end_panel.visible = true

func caught() -> void:
	if is_ended:
		return
	is_ended = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var p: Node3D = get_tree().get_first_node_in_group("player")
	if p:
		p.set("is_dead", true)
	end_label.text = "😱 ПОЙМАЛИ!\nБратья схватили тебя!\n\nR – заново  |  Esc – главное меню"
	end_panel.color = Color(0.18, 0.02, 0.02, 0.82)
	end_panel.visible = true

# ─── BUILDER ──────────────────────────────────────────────────────────────────

func _make_mat(col: Color, rough: float = 0.75, emit: Color = Color.BLACK, emit_str: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emit != Color.BLACK:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_str
	return m

func _add_box(pos: Vector3, sz: Vector3, mat: Material = null, is_static: bool = true) -> Node3D:
	var body: Node3D
	if is_static:
		body = StaticBody3D.new()
	else:
		body = Node3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	if is_static:
		body.add_child(col)
	var mesh_i := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mesh_i.mesh = bm
	if mat:
		mesh_i.material_override = mat
	body.add_child(mesh_i)
	add_child(body)
	body.global_position = pos
	return body

func _add_light(pos: Vector3, col: Color, energy: float, range_: float) -> void:
	var lt := OmniLight3D.new()
	lt.light_color = col
	lt.light_energy = energy
	lt.omni_range = range_
	add_child(lt)
	lt.global_position = pos

func _add_wall(pos: Vector3, sz: Vector3, mat: Material) -> void:
	_add_box(pos, sz, mat)

func _build_floor_slab(floor_idx: int) -> void:
	var fy: float = floor_idx * FLOOR_H
	var wall_mat := _make_mat(Color(0.72, 0.65, 0.54))
	var floor_mat := _make_mat(Color(0.3, 0.17, 0.08), 0.5)
	var ceil_mat := _make_mat(Color(0.78, 0.74, 0.68))

	# Floor slab
	_add_box(Vector3(0, fy - 0.1, 0), Vector3(W, 0.2, D), floor_mat)

	# Ceiling (also next floor's underside) - only for floors 0 and 1
	if floor_idx < 2:
		_add_box(Vector3(0, fy + FLOOR_H - 0.1, 0), Vector3(W, 0.2, D), ceil_mat)

	# Outer walls: left, right, back; front has doorway on floor 0
	_add_wall(Vector3(-W/2.0, fy + FLOOR_H/2.0, 0), Vector3(0.3, FLOOR_H, D), wall_mat)
	_add_wall(Vector3(W/2.0,  fy + FLOOR_H/2.0, 0), Vector3(0.3, FLOOR_H, D), wall_mat)
	_add_wall(Vector3(0, fy + FLOOR_H/2.0, -D/2.0), Vector3(W, FLOOR_H, 0.3), wall_mat)

	if floor_idx == 0:
		# Front wall with main door gap (X in [-1.8, 1.8], Z at D/2)
		_add_wall(Vector3(-8.9, fy + FLOOR_H/2.0, D/2.0), Vector3(14.2, FLOOR_H, 0.3), wall_mat)
		_add_wall(Vector3(8.9,  fy + FLOOR_H/2.0, D/2.0), Vector3(14.2, FLOOR_H, 0.3), wall_mat)
		_add_wall(Vector3(0,    fy + FLOOR_H - 0.9, D/2.0), Vector3(3.6, 1.8, 0.3), wall_mat)
		# Glowing door frame
		var door_mat := _make_mat(Color(0.9,0.6,0.1), 0.4, Color(1.0,0.72,0.28), 3.0)
		_add_box(Vector3(0, fy + 2.1, D/2.0), Vector3(3.8, 0.25, 0.4), door_mat)
	else:
		_add_wall(Vector3(0, fy + FLOOR_H/2.0, D/2.0), Vector3(W, FLOOR_H, 0.3), wall_mat)

func _add_staircase(from_floor: int) -> void:
	var stair_mat := _make_mat(Color(0.28, 0.16, 0.08), 0.6)
	var base_y := float(from_floor) * FLOOR_H
	var num_steps: int = 14
	var step_h: float = FLOOR_H / float(num_steps)
	var step_d: float = 2.6 / float(num_steps)
	for i in range(num_steps):
		var sy: float = base_y + step_h * float(i) + step_h / 2.0
		var sz: float = -D/2.0 + 1.5 + step_d * float(i)
		var sx: float = W/2.0 - 2.5
		_add_box(Vector3(sx, sy, sz), Vector3(3.5, step_h, step_d + 0.05), stair_mat)

func _add_room_divider(floor_idx: int, x_pos: float, z_range: Array, with_door_at_z: float = INF) -> void:
	var fy: float = floor_idx * FLOOR_H
	var wall_mat := _make_mat(Color(0.72, 0.65, 0.54))
	var z_start: float = z_range[0]
	var z_end: float = z_range[1]
	var total_len: float = z_end - z_start
	if abs(with_door_at_z - INF) < 0.1:
		_add_wall(Vector3(x_pos, fy + FLOOR_H/2.0, z_start + total_len/2.0), Vector3(0.25, FLOOR_H, total_len), wall_mat)
	else:
		# Split around doorway ±0.9 from with_door_at_z
		var seg1_len: float = (with_door_at_z - 0.9) - z_start
		var seg2_len: float = z_end - (with_door_at_z + 0.9)
		if seg1_len > 0.1:
			_add_wall(Vector3(x_pos, fy + FLOOR_H/2.0, z_start + seg1_len/2.0), Vector3(0.25, FLOOR_H, seg1_len), wall_mat)
		if seg2_len > 0.1:
			_add_wall(Vector3(x_pos, fy + FLOOR_H/2.0, with_door_at_z + 0.9 + seg2_len/2.0), Vector3(0.25, FLOOR_H, seg2_len), wall_mat)
		# Door header
		_add_wall(Vector3(x_pos, fy + FLOOR_H - 0.85, with_door_at_z), Vector3(0.25, 1.7, 1.8), wall_mat)

func _build_house() -> void:
	var warm := Color(1.0, 0.72, 0.38)
	var cool := Color(0.65, 0.78, 1.0)
	var sofa_mat := _make_mat(Color(0.5, 0.1, 0.1), 0.85)
	var wood_mat := _make_mat(Color(0.28, 0.14, 0.06), 0.6)
	var book_mat := _make_mat(Color(0.15, 0.25, 0.65), 0.75)
	var book_mat2 := _make_mat(Color(0.65, 0.15, 0.15), 0.75)
	var fire_mat := _make_mat(Color(1,0.45,0.05), 0.2, Color(1,0.4,0.05), 10.0)
	var bed_mat  := _make_mat(Color(0.55, 0.72, 0.9), 0.85)
	var rug_mat  := _make_mat(Color(0.65, 0.42, 0.22), 0.9)
	var stone_mat := _make_mat(Color(0.3,0.3,0.32), 0.9)
	var curtain_mat := _make_mat(Color(0.6, 0.18, 0.18), 0.85)

	# 3 floors
	for f in range(3):
		_build_floor_slab(f)

	# Top roof (closed attic)
	var roof_mat := _make_mat(Color(0.72, 0.68, 0.60), 0.8)
	_add_box(Vector3(0, 3 * FLOOR_H - 0.1, 0), Vector3(W + 2.0, 0.4, D + 2.0), roof_mat)

	# Stairs floor 0→1 and 1→2
	_add_staircase(0)
	_add_staircase(1)

	# ── Floor 0 room dividers ──
	# Left wall (Hall | Kitchen) with door gap at z = -2
	_add_room_divider(0, -4.0, [-D/2.0, D/2.0 - 2.0], -2.0)
	# Right wall (Hall | Living room) with door gap at z = 2
	_add_room_divider(0,  5.0, [-D/2.0, D/2.0 - 2.0],  2.0)

	# ── Floor 1 room divider: Library | Bedroom ──
	_add_room_divider(1, 1.0, [-D/2.0, D/2.0], -1.5)

	# ── Floor 2 room dividers: 3 attic rooms ──
	_add_room_divider(2, -4.5, [-D/2.0, D/2.0], -2.5)
	_add_room_divider(2,  4.5, [-D/2.0, D/2.0],  3.5)

	# ═══ FLOOR 0: Entry Hall ═══════════════════════════════
	# Hat rack + coat hooks on front wall
	_add_box(Vector3(-1.5, 1.4, D/2.0 - 0.5), Vector3(2.0, 0.08, 0.3), wood_mat)
	_add_box(Vector3(1.5,  1.4, D/2.0 - 0.5), Vector3(2.0, 0.08, 0.3), wood_mat)
	# Welcome rug
	_add_box(Vector3(0.0, 0.05, D/2.0 - 2.5), Vector3(3.5, 0.06, 2.5), rug_mat)
	# Ceiling lamp hall
	_add_light(Vector3(0.0, 4.5, D/2.0 - 3.0), warm, 5.5, 12.0)

	# ═══ FLOOR 0: Living Room (right, X: 5..W/2) ════════════
	_add_box(Vector3(10.0, 0.55,  3.0), Vector3(5.0, 0.9, 1.4), sofa_mat)   # long sofa
	_add_box(Vector3(10.0, 0.55, -1.0), Vector3(2.4, 0.9, 1.3), sofa_mat)   # side sofa
	_add_box(Vector3(10.5, 0.42,  1.0), Vector3(2.0, 0.72, 1.3), wood_mat)  # coffee table
	_add_box(Vector3(10.5, 0.42,  1.0), Vector3(2.1, 0.08, 1.4), rug_mat)   # rug under table
	_add_box(Vector3(10.5, 0.4,  -4.0), Vector3(3.0, 1.2, 0.5), wood_mat)   # TV stand
	# Fireplace on right outer wall
	_add_box(Vector3(W/2.0 - 0.6, 1.4, 1.0),  Vector3(0.6, 2.8, 4.0), stone_mat)
	_add_box(Vector3(W/2.0 - 0.9, 0.5, 1.0),  Vector3(0.5, 0.8, 2.5), fire_mat)
	# Curtains on right wall
	_add_box(Vector3(W/2.0 - 0.3, 2.5, -3.5), Vector3(0.2, 3.0, 1.2), curtain_mat)
	_add_box(Vector3(W/2.0 - 0.3, 2.5,  5.0), Vector3(0.2, 3.0, 1.2), curtain_mat)
	_add_light(Vector3(W/2.0 - 1.5, 1.8, 1.0), Color(1,0.55,0.15), 8.0, 10.0)  # fireplace glow
	_add_light(Vector3(10.5, 4.5,  1.0), warm, 6.0, 14.0)
	_add_light(Vector3(10.5, 4.5, -3.5), warm, 4.0, 10.0)

	# ═══ FLOOR 0: Kitchen (left, X: -4..-W/2) ═══════════════
	# Kitchen counter along back wall
	_add_box(Vector3(-10.0, 0.6, -D/2.0 + 0.7), Vector3(10.0, 1.0, 1.4), wood_mat)
	_add_box(Vector3(-10.0, 1.1, -D/2.0 + 0.7), Vector3(10.0, 0.08, 1.5), _make_mat(Color(0.78, 0.78, 0.78), 0.3)) # counter top
	# Island
	_add_box(Vector3(-10.0, 0.6,  2.0), Vector3(4.0, 1.0, 1.8), wood_mat)
	# Dining table + chairs
	_add_box(Vector3(-8.0,  0.72,  5.5), Vector3(3.5, 1.1, 2.0), wood_mat)
	for cx in [-1.0, 1.0]:
		_add_box(Vector3(-8.0 + cx * 2.4, 0.5, 5.5), Vector3(0.9, 0.85, 0.9), _make_mat(Color(0.4,0.22,0.1), 0.75))
	# Window curtains on left wall
	_add_box(Vector3(-W/2.0 + 0.3, 3.0, -3.0), Vector3(0.2, 3.5, 1.2), curtain_mat)
	_add_box(Vector3(-W/2.0 + 0.3, 3.0,  5.0), Vector3(0.2, 3.5, 1.2), curtain_mat)
	_add_light(Vector3(-10.0, 4.5, -D/2.0 + 2.5), warm, 6.0, 12.0)
	_add_light(Vector3(-8.0,  4.5,  5.5),          warm, 5.0, 10.0)

	# ═══ FLOOR 1: Library (left, X < 1) ═════════════════════
	# 4 tall bookshelves against back wall
	for si in range(4):
		var sx: float = -13.0 + float(si) * 4.0
		_add_box(Vector3(sx, FLOOR_H + 2.5, -D/2.0 + 0.4), Vector3(3.2, 4.5, 0.6), wood_mat)
		for row in range(6):
			var col: Color = [Color(0.2,0.3,0.7), Color(0.7,0.2,0.2), Color(0.2,0.6,0.3), Color(0.6,0.5,0.1)][row % 4]
			_add_box(Vector3(sx, FLOOR_H + 0.7 + float(row)*0.65, -D/2.0 + 0.35), Vector3(2.8, 0.55, 0.45), _make_mat(col, 0.75))
	# Reading desk + lamp
	_add_box(Vector3(-8.0, FLOOR_H + 0.6,  3.0), Vector3(3.5, 1.0, 1.8), wood_mat)
	_add_box(Vector3(-8.0, FLOOR_H + 1.15, 3.0), Vector3(3.6, 0.07, 1.9), _make_mat(Color(0.2,0.55,0.2), 0.6))
	_add_light(Vector3(-8.0, FLOOR_H + 2.0, 3.0), Color(1,0.9,0.6), 4.0, 7.0)  # desk lamp
	# Reading chair
	_add_box(Vector3(-4.5, FLOOR_H + 0.55, 1.5), Vector3(1.4, 0.9, 1.4), _make_mat(Color(0.3,0.5,0.3), 0.85))
	_add_light(Vector3(-8.0, FLOOR_H + 4.5, 0.0),  warm, 5.5, 14.0)
	_add_light(Vector3(-13.0, FLOOR_H + 4.5, 0.0), warm, 4.0, 11.0)

	# ═══ FLOOR 1: Bedroom (right, X > 1) ════════════════════
	# King bed
	_add_box(Vector3(10.0, FLOOR_H + 0.65, -3.5), Vector3(5.0, 1.1, 3.5), bed_mat)
	_add_box(Vector3(10.0, FLOOR_H + 1.6, -5.5),  Vector3(5.2, 1.4, 0.4), wood_mat)  # headboard
	# Nightstands
	_add_box(Vector3(7.0,  FLOOR_H + 0.65, -4.5), Vector3(1.2, 1.1, 1.0), wood_mat)
	_add_box(Vector3(13.0, FLOOR_H + 0.65, -4.5), Vector3(1.2, 1.1, 1.0), wood_mat)
	_add_light(Vector3(7.0, FLOOR_H + 1.6, -4.5), Color(1,0.75,0.4), 2.5, 5.0)  # nightstand lamps
	_add_light(Vector3(13.0, FLOOR_H + 1.6, -4.5), Color(1,0.75,0.4), 2.5, 5.0)
	# Wardrobe
	_add_box(Vector3(13.5, FLOOR_H + 2.0, 5.0), Vector3(2.5, 3.5, 1.5), wood_mat)
	# Bedroom rug
	_add_box(Vector3(10.0, FLOOR_H + 0.05, -1.5), Vector3(6.0, 0.08, 5.0), rug_mat)
	_add_light(Vector3(10.0, FLOOR_H + 4.5, -1.5), warm, 6.0, 14.0)

	# ═══ FLOOR 2: Attic (3 sections) ════════════════════════
	# Left section: storage crates
	for ci in range(4):
		_add_box(Vector3(-12.0 + float(ci) * 2.5, 2*FLOOR_H + 0.55, -7.0), Vector3(2.0, 0.9, 2.0), wood_mat)
	for ci in range(2):
		_add_box(Vector3(-12.0 + float(ci) * 2.5, 2*FLOOR_H + 1.5, -7.0), Vector3(2.0, 0.9, 2.0), wood_mat)
	# Middle section: old furniture & junk
	_add_box(Vector3(0.0, 2*FLOOR_H + 0.55, -4.0), Vector3(3.0, 1.0, 2.0), _make_mat(Color(0.5,0.4,0.3), 0.9))
	_add_box(Vector3(0.0, 2*FLOOR_H + 0.55,  3.0), Vector3(2.0, 1.4, 1.5), wood_mat)
	_add_box(Vector3(3.0, 2*FLOOR_H + 0.55,  0.0), Vector3(2.5, 0.8, 1.8), _make_mat(Color(0.4,0.3,0.25), 0.9))
	# Right section: locked chest + tool rack
	_add_box(Vector3(10.0, 2*FLOOR_H + 0.6,  -6.0), Vector3(2.5, 1.2, 2.0), _make_mat(Color(0.4,0.22,0.08), 0.6)) # wooden chest
	_add_box(Vector3(13.0, 2*FLOOR_H + 2.5,   2.0), Vector3(0.4, 4.0, 3.5), wood_mat) # tool wall rack
	# Attic lights (dim/spooky)
	_add_light(Vector3(-10.0, 2*FLOOR_H + 3.5, -5.0), cool, 2.5, 12.0)
	_add_light(Vector3(  0.0, 2*FLOOR_H + 3.5,  0.0), warm, 2.0, 11.0)
	_add_light(Vector3( 10.0, 2*FLOOR_H + 3.5,  0.0), cool, 2.5, 12.0)

func _spawn_items() -> void:
	# Item spawn positions across all 3 floors
	var item_spawns = [
		{"key": "rusty_key",    "pos": Vector3(7.0, FLOOR_H + 0.9, -4.8),    "color": Color(0.85,0.65,0.1)},   # floor 1 nightstand
		{"key": "wire_cutters", "pos": Vector3(-11.0, 0.9, -D/2.0+2.5),      "color": Color(0.75,0.8,0.85)},   # floor 0 kitchen counter
		{"key": "crowbar",      "pos": Vector3(13.0, 2*FLOOR_H + 0.9,  2.5), "color": Color(0.5,0.28,0.1)},    # floor 2 tool rack
		{"key": "code_note",    "pos": Vector3(-8.0, FLOOR_H + 1.1,  3.2),   "color": Color(0.95,0.95,0.5)},   # floor 1 reading desk
		{"key": "battery",      "pos": Vector3(10.0, 2*FLOOR_H + 0.9, -5.5), "color": Color(0.2,0.9,0.3)},     # floor 2 locked chest
	]

	for i in range(item_spawns.size()):
		var data = item_spawns[i]
		var ldata = LOCK_DATA[i]

		var area := Area3D.new()
		area.set_script(load("res://scripts/pickup_item.gd"))
		area.set("item_name", ldata["name"])
		area.set("item_key", ldata["key"])
		area.set("item_color", data["color"])

		var col := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 0.6
		col.shape = shape
		area.add_child(col)

		var mesh_i := MeshInstance3D.new()
		mesh_i.name = "MeshInstance3D"
		var sph := SphereMesh.new()
		sph.radius = 0.28
		mesh_i.mesh = sph
		area.add_child(mesh_i)

		var lt := OmniLight3D.new()
		lt.name = "OmniLight3D"
		area.add_child(lt)

		var label := Label3D.new()
		label.name = "Label3D"
		label.text = ldata["name"]
		label.position = Vector3(0, 0.6, 0)
		label.font_size = 32
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = data["color"]
		area.add_child(label)

		add_child(area)
		area.global_position = data["pos"]

func _spawn_brothers() -> void:
	var b1_scene := load("res://assets/models/brother_blue.glb")
	var b2_scene := load("res://assets/models/brother_green.glb")

	# Floor 0 patrol brother (blue)
	var b1 := CharacterBody3D.new()
	b1.set_script(load("res://scripts/brother_patrol.gd"))
	var b1_col := CollisionShape3D.new()
	var b1_cap := CapsuleShape3D.new()
	b1_cap.radius = 0.65
	b1_cap.height = 2.6
	b1_col.shape = b1_cap
	b1_col.position = Vector3(0, 1.3, 0)
	b1.add_child(b1_col)
	var b1_model := Node3D.new()
	b1_model.name = "Model"
	if b1_scene:
		var b1_mesh = b1_scene.instantiate()
		b1_mesh.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		b1_model.add_child(b1_mesh)
	b1.add_child(b1_model)
	add_child(b1)
	b1.global_position = Vector3(-8.0, 0.5, 4.0)
	b1.set("patrol_points", [
		Vector3(-11.0, 0.5,  6.0), Vector3(10.0, 0.5,  6.0),
		Vector3(10.0,  0.5, -6.0), Vector3(-11.0, 0.5, -6.0),
	])
	b1.player_caught.connect(caught)

	# Floor 1 patrol brother (green)
	var b2 := CharacterBody3D.new()
	b2.set_script(load("res://scripts/brother_patrol.gd"))
	var b2_col := CollisionShape3D.new()
	var b2_cap := CapsuleShape3D.new()
	b2_cap.radius = 0.65
	b2_cap.height = 2.6
	b2_col.shape = b2_cap
	b2_col.position = Vector3(0, 1.3, 0)
	b2.add_child(b2_col)
	var b2_model := Node3D.new()
	b2_model.name = "Model"
	if b2_scene:
		var b2_mesh = b2_scene.instantiate()
		b2_mesh.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		b2_model.add_child(b2_mesh)
	b2.add_child(b2_model)
	add_child(b2)
	b2.global_position = Vector3(5.0, FLOOR_H + 0.5, 2.0)
	b2.set("patrol_points", [
		Vector3(-12.0, FLOOR_H+0.5, -6.0), Vector3(12.0, FLOOR_H+0.5, -6.0),
		Vector3( 12.0, FLOOR_H+0.5,  6.0), Vector3(-12.0, FLOOR_H+0.5,  6.0),
	])
	b2.player_caught.connect(caught)
