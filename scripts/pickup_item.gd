extends Area3D

@export var item_name: String = "Предмет"
@export var item_key: String = "item"
@export var item_color: Color = Color(1, 0.8, 0.2)
@export var glow_strength: float = 4.0

var collected: bool = false

@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var label_3d: Label3D = $Label3D
@onready var omni: OmniLight3D = $OmniLight3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if mesh:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = item_color
		mat.emission_enabled = true
		mat.emission = item_color
		mat.emission_energy_multiplier = glow_strength
		mesh.material_override = mat
	if omni:
		omni.light_color = item_color
		omni.light_energy = 2.5
		omni.omni_range = 3.5

func _process(delta: float) -> void:
	if not collected:
		rotation.y += delta * 1.8
		position.y += sin(Time.get_ticks_msec() * 0.003) * 0.0015

func _on_body_entered(body: Node3D) -> void:
	if collected:
		return
	if body.is_in_group("player"):
		collected = true
		var interior = get_tree().get_first_node_in_group("interior")
		if interior:
			interior.collect_item(item_key, item_name)
		queue_free()
