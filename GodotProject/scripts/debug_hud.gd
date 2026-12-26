extends PanelContainer
class_name DebugHUD

## Live In-Game Debug Telemetry & Parameter Tuning Panel (Toggle with F3)

var _player: Node = null
var _village: Node = null

var _telemetry_label: RichTextLabel
var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}
var _defaults: Dictionary = {
	"walk_speed": 4.5,
	"sprint_speed": 8.5,
	"jump_velocity": 8.8,
	"gravity": 24.0,
	"jump_anim_speed": 1.15,
	"rotation_speed": 12.0,
	"min_zoom": 1.5,
	"max_zoom": 7.0,
	"camera_min_z": 1.1,
	"pivot_height": 1.5,
	"fov": 75.0,
	"mouse_sensitivity": 0.003,
	"sim_speed": 1.0,
	"sim_hour": 6.0,
	"npc_speed": 4.5,
}
var _npc_speed: float = 4.5

func setup(player_node: Node, village_node: Node) -> void:
	_player = player_node
	_village = village_node

func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(360, 560)

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.11, 0.90)
	style.border_color = Color(0.28, 0.65, 0.95, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", style)

	var root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 8)
	add_child(root_vbox)

	# Header
	var title = Label.new()
	title.text = "DEBUG & TUNING PANEL [F3 or \\]"
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.45, 0.82, 1.0))
	root_vbox.add_child(title)

	# Telemetry Box
	_telemetry_label = RichTextLabel.new()
	_telemetry_label.bbcode_enabled = true
	_telemetry_label.fit_content = true
	_telemetry_label.scroll_active = false
	_telemetry_label.custom_minimum_size = Vector2(330, 125)
	_telemetry_label.add_theme_font_size_override("normal_font_size", 12)
	root_vbox.add_child(_telemetry_label)

	var sep = HSeparator.new()
	root_vbox.add_child(sep)

	# Scrollable sliders
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(336, 330)
	root_vbox.add_child(scroll)

	var vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(vbox)

	_add_section(vbox, "PLAYER MOVEMENT & JUMP")
	_add_slider(vbox, "walk_speed", "Walk Speed", 1.0, 15.0, 0.1)
	_add_slider(vbox, "sprint_speed", "Sprint Speed", 2.0, 25.0, 0.1)
	_add_slider(vbox, "jump_velocity", "Jump Velocity", 0.0, 15.0, 0.1)
	_add_slider(vbox, "gravity", "Gravity", 5.0, 40.0, 0.5)
	_add_slider(vbox, "jump_anim_speed", "Jump Anim Speed", 0.3, 2.5, 0.05)
	_add_slider(vbox, "rotation_speed", "Turn Speed", 2.0, 25.0, 0.5)

	_add_section(vbox, "3RD-PERSON CAMERA")
	_add_slider(vbox, "min_zoom", "Min Zoom", 0.8, 4.0, 0.1)
	_add_slider(vbox, "max_zoom", "Max Zoom", 3.0, 15.0, 0.5)
	_add_slider(vbox, "camera_min_z", "Min Head Dist", 0.5, 3.0, 0.05)
	_add_slider(vbox, "pivot_height", "Pivot Height", 0.8, 2.2, 0.05)
	_add_slider(vbox, "fov", "Camera FOV", 45.0, 110.0, 1.0)
	_add_slider(vbox, "mouse_sensitivity", "Mouse Sens", 0.001, 0.010, 0.0005)

	_add_section(vbox, "WORLD & SIMULATION")
	_add_slider(vbox, "sim_speed", "Sim Speed", 0.0, 10.0, 0.25)
	_add_slider(vbox, "sim_hour", "Time of Day (Hr)", 0.0, 23.0, 1.0)
	_add_slider(vbox, "npc_speed", "NPC Walk Speed", 1.0, 12.0, 0.25)

	# Footer buttons
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	root_vbox.add_child(hbox)

	var reset_btn = Button.new()
	reset_btn.text = "Reset Defaults"
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.pressed.connect(_on_reset_pressed)
	hbox.add_child(reset_btn)

	var print_btn = Button.new()
	print_btn.text = "Print Values"
	print_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	print_btn.pressed.connect(_on_print_pressed)
	hbox.add_child(print_btn)

func _add_section(parent: VBoxContainer, text: String) -> void:
	var lbl = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	parent.add_child(lbl)

func _add_slider(parent: VBoxContainer, key: String, label_text: String, min_v: float, max_v: float, step_v: float) -> void:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)

	var lbl = Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(115, 0)
	lbl.add_theme_font_size_override("font_size", 12)
	row.add_child(lbl)

	var slider = HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.value = _defaults.get(key, min_v)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(val): _on_slider_changed(key, val))
	row.add_child(slider)

	var val_lbl = Label.new()
	val_lbl.custom_minimum_size = Vector2(48, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 12)
	val_lbl.text = _format_val(key, slider.value)
	row.add_child(val_lbl)

	_sliders[key] = slider
	_value_labels[key] = val_lbl

func _format_val(key: String, val: float) -> String:
	if key == "mouse_sensitivity":
		return "%.4f" % val
	elif key == "sim_hour":
		return "%02d:00" % int(val)
	return "%.2f" % val

func _on_slider_changed(key: String, val: float) -> void:
	if _value_labels.has(key):
		_value_labels[key].text = _format_val(key, val)

	if _player:
		match key:
			"walk_speed": _player.walk_speed = val
			"sprint_speed": _player.sprint_speed = val
			"jump_velocity": _player.jump_velocity = val
			"gravity": _player.gravity = val
			"jump_anim_speed": _player.jump_anim_speed = val
			"rotation_speed": _player.rotation_speed = val
			"min_zoom": _player.min_zoom = val
			"max_zoom": _player.max_zoom = val
			"camera_min_z": _player.camera_min_z = val
			"mouse_sensitivity": _player.mouse_sensitivity = val
			"pivot_height":
				if _player.camera_pivot:
					_player.camera_pivot.position.y = val
			"fov":
				if _player.camera:
					_player.camera.fov = val

	if _village:
		match key:
			"sim_speed":
				_village.sim_speed_multiplier = val
			"sim_hour":
				_village.sim_hour = int(val)
			"npc_speed":
				_npc_speed = val
				var npcs_root = _village.get_node_or_null("Villagers")
				if npcs_root:
					for npc in npcs_root.get_children():
						if "move_speed" in npc:
							npc.move_speed = val

func _on_reset_pressed() -> void:
	for key in _defaults.keys():
		if _sliders.has(key):
			_sliders[key].value = _defaults[key]

func _on_print_pressed() -> void:
	print("=== PREFERRED GAME VALUES ===")
	for key in _sliders.keys():
		print("  %s = %s" % [key, str(_sliders[key].value)])
	print("=============================")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F3 or event.keycode == KEY_BACKSLASH:
			toggle_visibility()
			get_viewport().set_input_as_handled()

func toggle_visibility() -> void:
	visible = not visible
	if _player:
		if visible and _player.has_method("release_mouse"):
			_player.release_mouse()
		elif not visible and _player.has_method("capture_mouse"):
			_player.capture_mouse()

func _process(_delta: float) -> void:
	if not visible or not _telemetry_label:
		return
	if not _player or not _player.has_method("get_debug_telemetry"):
		_telemetry_label.text = "[color=#ff7777]Player telemetry unavailable[/color]"
		return

	var t: Dictionary = _player.get_debug_telemetry()
	var floor_str = "[color=#66ff88]GROUNDED[/color]" if t.get("on_floor", true) else "[color=#ffcc44]AIRBORNE[/color]"
	_telemetry_label.text = (
		"State: %s | VelY: %.2f m/s | XZ: %.2f m/s\n" +
		"[color=#77ddff]Physics Jump:[/color] %.2f m  (Peak: [b]%.2f m[/b])\n" +
		"[color=#ffaa55]Anim Hips Lift:[/color] %.2f m  (Peak: [b]%.2f m[/b])\n" +
		"[color=#bbff77]Total Visual Jump:[/color] %.2f m  (Peak: [b]%.2f m[/b])\n" +
		"Air Time: %.2fs | Cam Dist: %.2fm\n" +
		"Anim: [b]%s[/b] (%.2f / %.2fs)"
	) % [
		floor_str, t.get("vel_y", 0.0), t.get("speed_xz", 0.0),
		t.get("live_phys_jump", 0.0), t.get("peak_phys_jump", 0.0),
		t.get("live_anim_jump", 0.0), t.get("peak_anim_jump", 0.0),
		t.get("live_total_jump", 0.0), t.get("peak_total_jump", 0.0),
		t.get("air_time", 0.0), t.get("cam_z", 0.0),
		t.get("anim_name", ""), t.get("anim_pos", 0.0), t.get("anim_len", 0.0)
	]
