extends Node3D
## Reusable interactive metadata + lighting + collision controller for custom Town Square props.

@export_enum("none", "sit", "light_toggle", "water", "notice", "market", "guard", "inspect")
var interact_type: String = "inspect"
@export var display_name: String = "Town Prop"
@export_multiline var description: String = ""
@export var npc_role: String = ""
@export var has_light: bool = false
@export var light_offset: Vector3 = Vector3(0.0, 2.7, 0.0)
@export var light_color: Color = Color(1.0, 0.62, 0.22)
@export var light_energy: float = 2.6
@export var light_range: float = 8.0
@export var is_lit: bool = true
@export var add_collision: bool = true
@export var collision_size: Vector3 = Vector3(1.2, 1.2, 1.2)
@export var collision_offset: Vector3 = Vector3(0.0, 0.6, 0.0)

var _light: OmniLight3D = null
var _flicker_phase: float = 0.0

func _ready() -> void:
	if not can_process():
		return
	_flicker_phase = randf() * TAU
	if add_collision and not has_node("AutoCollider"):
		var body := StaticBody3D.new()
		body.name = "AutoCollider"
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = collision_size
		col.shape = box
		col.position = collision_offset
		body.add_child(col)
		add_child(body)

	if has_light and not has_node("PropLight"):
		_light = OmniLight3D.new()
		_light.name = "PropLight"
		_light.position = light_offset
		_light.light_color = light_color
		_light.light_energy = light_energy if is_lit else 0.0
		_light.omni_range = light_range
		add_child(_light)

	# Register metadata so existing player [E] & NPC systems can query this prop directly
	set_meta("interact_type", interact_type)
	set_meta("display_name", display_name)
	set_meta("description", description)
	set_meta("npc_role", npc_role)
	set_meta("is_lit", is_lit)
	set_meta("use_pos", global_position + global_transform.basis.z * 1.05)

func _process(delta: float) -> void:
	if _light and is_lit:
		_flicker_phase += delta * 5.2
		_light.light_energy = light_energy + sin(_flicker_phase) * 0.18 + cos(_flicker_phase * 2.3) * 0.09

func interact() -> String:
	match interact_type:
		"light_toggle":
			is_lit = not is_lit
			set_meta("is_lit", is_lit)
			if _light:
				_light.light_energy = light_energy if is_lit else 0.0
			return "%s: %s" % [display_name, "Lit" if is_lit else "Extinguished"]
		"water":
			return "%s: You draw cool fresh water." % display_name
		"notice":
			return "%s: %s" % [display_name, description if description != "" else "Village notices posted here."]
		"market":
			return "%s: %s" % [display_name, description if description != "" else "Fresh village goods for trade."]
		"sit":
			return "%s: Ready to sit and rest." % display_name
		"guard":
			return "%s: Town guard watch post." % display_name
		_:
			return "%s: %s" % [display_name, description]
