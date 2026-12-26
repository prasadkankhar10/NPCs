@tool
extends Marker3D

## Temporary Movable Coordinate Probe:
## Drag this Marker3D anywhere in the Godot 3D Editor to read its exact (X, Y, Z) coordinates
## both on the floating 3D label and in the Inspector (`coords_text`).

@export var coords_text: String = "(0.0, -2.4, 0.0)"
@export var print_to_output: bool = false:
	set(val):
		if val:
			print("[TempCoordProbe] ", coords_text, "  |  C++ Vector3(%.2ff, %.2ff, %.2ff)" % [global_position.x, global_position.y, global_position.z])

var _label: Label3D
var _last_pos: Vector3 = Vector3(99999, 99999, 99999)

func _ready() -> void:
	gizmo_extents = 1.5
	_ensure_visuals()
	_refresh_coords()

func _process(_delta: float) -> void:
	if global_position.distance_squared_to(_last_pos) > 0.0001:
		_refresh_coords()

func _ensure_visuals() -> void:
	if not get_node_or_null("Beacon"):
		var mi := MeshInstance3D.new()
		mi.name = "Beacon"
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.15
		cyl.bottom_radius = 0.40
		cyl.height = 4.0
		mi.mesh = cyl
		mi.position = Vector3(0.0, 2.0, 0.0)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.15, 0.95, 1.0, 0.85)
		mi.material_override = mat
		add_child(mi)

	_label = get_node_or_null("CoordLabel") as Label3D
	if not _label:
		_label = Label3D.new()
		_label.name = "CoordLabel"
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.font_size = 34
		_label.outline_size = 8
		_label.modulate = Color(0.2, 0.98, 1.0)
		_label.outline_modulate = Color.BLACK
		_label.position = Vector3(0.0, 4.8, 0.0)
		add_child(_label)

func _refresh_coords() -> void:
	_last_pos = global_position
	coords_text = "(%.2f, %.2f, %.2f)" % [global_position.x, global_position.y, global_position.z]
	if _label:
		_label.text = "PROBE\n%s" % coords_text
