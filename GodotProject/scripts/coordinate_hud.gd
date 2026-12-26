class_name CoordinateHUD
extends PanelContainer

## Living Realms — Real-Time Coordinate & Navigation System
## Displays precise 3D World Coordinates (X, Y, Z), Compass Heading (Cardinal + Degrees),
## and Nearest Landmark Tracking with [C] hotkey toggle.

var coord_label: Label
var heading_label: Label
var landmark_label: Label
var compass_tape: Label

var _player_node: CharacterBody3D = null
var _camera_node: Camera3D = null
var _village_level: Node3D = null
var is_hud_visible: bool = true

const CARDINAL_DIRS: Array[String] = [
	"N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
	"S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"
]

func _ready() -> void:
	name = "CoordinateHUD"
	_build_ui_hierarchy()
	_setup_styling()
	_locate_dependencies()

func _setup_styling() -> void:
	# Clean glassmorphism dark aesthetic matching LivingRealms UI
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.12, 0.88)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.25, 0.65, 0.95, 0.70)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	style.shadow_size = 6
	add_theme_stylebox_override("panel", style)

func _build_ui_hierarchy() -> void:
	if get_child_count() > 0:
		return

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)

	# Row 1: Header + Compass Tape
	var row1 = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	vbox.add_child(row1)

	var title_lbl = Label.new()
	title_lbl.text = "🧭 COORDINATES [C]"
	title_lbl.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
	title_lbl.add_theme_font_size_override("font_size", 12)
	row1.add_child(title_lbl)

	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(spacer)

	compass_tape = Label.new()
	compass_tape.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50))
	compass_tape.add_theme_font_size_override("font_size", 12)
	compass_tape.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row1.add_child(compass_tape)

	# Row 2: World XYZ Coordinates
	var row2 = HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	vbox.add_child(row2)

	coord_label = Label.new()
	coord_label.text = "X: +00.00  |  Y: +00.00  |  Z: +00.00"
	coord_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	coord_label.add_theme_font_size_override("font_size", 14)
	row2.add_child(coord_label)

	# Row 3: Heading & Nearest Landmark
	var row3 = HBoxContainer.new()
	row3.add_theme_constant_override("separation", 12)
	vbox.add_child(row3)

	heading_label = Label.new()
	heading_label.text = "Facing: North (000°)"
	heading_label.add_theme_color_override("font_color", Color(0.70, 0.88, 0.70))
	heading_label.add_theme_font_size_override("font_size", 12)
	row3.add_child(heading_label)

	landmark_label = Label.new()
	landmark_label.text = "📍 Near: Town Square (0.0m)"
	landmark_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.35))
	landmark_label.add_theme_font_size_override("font_size", 12)
	row3.add_child(landmark_label)

func _locate_dependencies() -> void:
	var tree_root = get_tree().current_scene
	if tree_root:
		_village_level = tree_root
		_player_node = tree_root.find_child("Player", true, false) as CharacterBody3D
		_camera_node = tree_root.find_child("Camera3D", true, false) as Camera3D

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_C or event.keycode == KEY_F3:
			toggle_visibility()
			get_viewport().set_input_as_handled()

func toggle_visibility() -> void:
	is_hud_visible = not is_hud_visible
	visible = is_hud_visible

func _process(_delta: float) -> void:
	if not visible:
		return

	if not _player_node or not is_instance_valid(_player_node):
		_locate_dependencies()
		if not _player_node:
			return

	var pos: Vector3 = _player_node.global_position
	
	# Determine forward facing vector (prefer camera view direction for navigation)
	var forward: Vector3 = -_player_node.global_transform.basis.z
	var player_cam = _player_node.find_child("Camera3D", true, false) as Camera3D
	if player_cam and player_cam.current:
		forward = -player_cam.global_transform.basis.z
	elif _camera_node and _camera_node.current:
		forward = -_camera_node.global_transform.basis.z
		pos = _camera_node.global_position # in top-down view, display camera focus

	# Calculate compass angle (0° = North -Z, 90° = East +X, 180° = South +Z, 270° = West -X)
	var angle_rad = atan2(forward.x, -forward.z)
	var angle_deg = fposmod(rad_to_deg(angle_rad), 360.0)

	var dir_idx = int(round(angle_deg / 22.5)) % 16
	var cardinal_str = CARDINAL_DIRS[dir_idx]

	# Update Coordinates Label
	if coord_label:
		coord_label.text = "X: %+.2f  |  Y: %+.2f  |  Z: %+.2f" % [pos.x, pos.y, pos.z]

	# Update Compass Heading
	if heading_label:
		heading_label.text = "Facing: %s (%03.0f°)" % [cardinal_str, angle_deg]

	# Generate rotating compass tape strip
	if compass_tape:
		compass_tape.text = _generate_compass_tape(angle_deg)

	# Find Nearest Landmark / Village Zone
	if landmark_label and _village_level:
		var nearest = _find_nearest_plot(pos)
		if nearest.has("title"):
			landmark_label.text = "📍 Near: %s (%.1fm)" % [nearest["title"], nearest["dist"]]

func _generate_compass_tape(heading: float) -> String:
	# Panoramic compass tape centered on current heading
	var tape = ""
	var offsets = [-45, -30, -15, 0, 15, 30, 45]
	for off in offsets:
		var sample_deg = fposmod(heading + off, 360.0)
		var idx = int(round(sample_deg / 22.5)) % 16
		var mark = CARDINAL_DIRS[idx]
		if off == 0:
			tape += "【%s】" % mark
		elif abs(off) == 45:
			tape += " %s " % mark
		elif off % 30 == 0:
			tape += " • "
		else:
			tape += " · "
	return tape

func _find_nearest_plot(player_pos: Vector3) -> Dictionary:
	var plots = VillageLevel.VILLAGE_PLOTS if "VILLAGE_PLOTS" in VillageLevel else []
	if plots.is_empty():
		return {}

	var closest_plot: Dictionary = {}
	var min_dist: float = INF

	for plot in plots:
		var plot_pos: Vector3 = plot.get("pos", Vector3.ZERO)
		var dist = player_pos.distance_to(plot_pos)
		if dist < min_dist:
			min_dist = dist
			closest_plot = {
				"title": plot.get("title", "Unknown"),
				"dist": dist
			}

	return closest_plot
