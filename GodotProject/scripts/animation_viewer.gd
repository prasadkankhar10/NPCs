class_name AnimationViewer
extends Node3D

## KayKit Character Animation Studio & Selector
## Interactive previewer to inspect, scrub, test, and select from all 120+ animations.

const ANIM_PACKS: Dictionary = {
	"Movement Basic": "res://assets/animations/Rig_Medium_MovementBasic.glb",
	"Movement Advanced": "res://assets/animations/Rig_Medium_MovementAdvanced.glb",
	"Combat Melee": "res://assets/animations/Rig_Medium_CombatMelee.glb",
	"Combat Ranged": "res://assets/animations/Rig_Medium_CombatRanged.glb",
	"General": "res://assets/animations/Rig_Medium_General.glb",
	"Simulation": "res://assets/animations/Rig_Medium_Simulation.glb",
	"Tools": "res://assets/animations/Rig_Medium_Tools.glb",
	"Special": "res://assets/animations/Rig_Medium_Special.glb"
}

const MANNEQUIN_PATH: String = "res://assets/characters/Mannequin_Medium.glb"
const SAVE_PATH: String = "res://selected_animations.txt"

# 3D Node references
@onready var character_anchor: Node3D = $CharacterAnchor
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

# UI Node references
@onready var category_option: OptionButton = $UI/TopBar/HBox/CategoryOption
@onready var search_edit: LineEdit = $UI/TopBar/HBox/SearchEdit
@onready var anim_list_container: VBoxContainer = $UI/Sidebar/Scroll/AnimList
@onready var current_anim_label: Label = $UI/BottomBar/VBox/InfoHBox/CurrentAnimLabel
@onready var timeline_slider: HSlider = $UI/BottomBar/VBox/TimelineHBox/TimelineSlider
@onready var time_label: Label = $UI/BottomBar/VBox/TimelineHBox/TimeLabel
@onready var play_pause_btn: Button = $UI/BottomBar/VBox/ControlsHBox/PlayPauseBtn
@onready var prev_btn: Button = $UI/BottomBar/VBox/ControlsHBox/PrevBtn
@onready var next_btn: Button = $UI/BottomBar/VBox/ControlsHBox/NextBtn
@onready var loop_check: CheckBox = $UI/BottomBar/VBox/ControlsHBox/LoopCheck
@onready var speed_option: OptionButton = $UI/BottomBar/VBox/ControlsHBox/SpeedOption
@onready var selected_count_label: Label = $UI/RightPanel/VBox/SelectedCountLabel
@onready var save_btn: Button = $UI/RightPanel/VBox/SaveBtn
@onready var toast_label: Label = $UI/ToastLabel

# State
var _character_instance: Node3D = null
var _anim_player: AnimationPlayer = null
var _all_animations: Array[Dictionary] = [] # Array of { id, name, category, length, full_key }
var _filtered_animations: Array[Dictionary] = []
var _current_index: int = -1
var _selected_anim_ids: Dictionary = {} # id -> true
var _is_playing: bool = true
var _playback_speed: float = 1.0
var _is_scrubbing: bool = false

# Orbit camera state
var _cam_yaw: float = 0.0
var _cam_pitch: float = deg_to_rad(-10.0)
var _cam_dist: float = 2.8
var _cam_height: float = 0.9
var _is_dragging_cam: bool = false
var _is_panning_cam: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	_setup_character()
	_load_all_animation_packs()
	_setup_ui()
	_update_orbit_camera()
	print("[AnimationViewer] Character loaded: ", _character_instance != null)
	print("[AnimationViewer] Total animations loaded: %d across %d packs" % [_all_animations.size(), ANIM_PACKS.size()])
	
	if _filtered_animations.size() > 0:
		_play_animation_by_index(0)

func _setup_character() -> void:
	if not ResourceLoader.exists(MANNEQUIN_PATH):
		push_error("Mannequin model not found at: " + MANNEQUIN_PATH)
		return
	
	var scene = load(MANNEQUIN_PATH) as PackedScene
	if scene:
		_character_instance = scene.instantiate()
		character_anchor.add_child(_character_instance)
		_anim_player = _character_instance.find_child("AnimationPlayer", true, false)
		if not _anim_player:
			_anim_player = AnimationPlayer.new()
			_character_instance.add_child(_anim_player)

func _load_all_animation_packs() -> void:
	if not _anim_player:
		return
	
	_all_animations.clear()
	
	for cat_name in ANIM_PACKS:
		var path: String = ANIM_PACKS[cat_name]
		if not ResourceLoader.exists(path):
			continue
		
		var pack_scene = load(path) as PackedScene
		if not pack_scene:
			continue
		
		var pack_inst = pack_scene.instantiate()
		var sub_player = pack_inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if sub_player:
			var lib_names = sub_player.get_animation_library_list()
			for lib_name in lib_names:
				var lib: AnimationLibrary = sub_player.get_animation_library(lib_name)
				if lib:
					for anim_name in lib.get_animation_list():
						if anim_name == "T-Pose":
							continue # Skip repetitive T-poses
						
						var anim = lib.get_animation(anim_name).duplicate()
						var unique_key = "%s_%s" % [cat_name.replace(" ", "_"), anim_name]
						
						# Add to our anim player's default library
						var default_lib: AnimationLibrary
						if _anim_player.has_animation_library(""):
							default_lib = _anim_player.get_animation_library("")
						else:
							default_lib = AnimationLibrary.new()
							_anim_player.add_animation_library("", default_lib)
						
						default_lib.add_animation(unique_key, anim)
						
						_all_animations.append({
							"id": unique_key,
							"name": anim_name,
							"category": cat_name,
							"length": anim.length,
							"full_key": unique_key
						})
		pack_inst.queue_free()
	
	# Initial filter
	_filter_animations()

func _setup_ui() -> void:
	# Category dropdown
	category_option.clear()
	category_option.add_item("All Categories (%d)" % _all_animations.size(), 0)
	var cat_idx = 1
	for cat in ANIM_PACKS.keys():
		var count = 0
		for a in _all_animations:
			if a["category"] == cat: count += 1
		category_option.add_item("%s (%d)" % [cat, count], cat_idx)
		cat_idx += 1
	
	category_option.item_selected.connect(_on_category_selected)
	search_edit.text_changed.connect(_on_search_changed)
	
	# Playback buttons
	play_pause_btn.pressed.connect(_toggle_play_pause)
	prev_btn.pressed.connect(_prev_animation)
	next_btn.pressed.connect(_next_animation)
	loop_check.toggled.connect(_on_loop_toggled)
	
	# Speed option
	speed_option.clear()
	speed_option.add_item("0.25x Slow", 0)
	speed_option.add_item("0.5x Slow", 1)
	speed_option.add_item("1.0x Normal", 2)
	speed_option.add_item("1.5x Fast", 3)
	speed_option.add_item("2.0x Double", 4)
	speed_option.select(2)
	speed_option.item_selected.connect(_on_speed_selected)
	
	# Scrubber
	timeline_slider.drag_started.connect(func(): _is_scrubbing = true)
	timeline_slider.drag_ended.connect(func(_val): _is_scrubbing = false)
	timeline_slider.value_changed.connect(_on_slider_value_changed)
	
	# Right panel buttons
	save_btn.pressed.connect(_save_selected_animations)
	$UI/RightPanel/VBox/SelectJumpsBtn.pressed.connect(_select_all_jumps)
	$UI/RightPanel/VBox/ClearBtn.pressed.connect(_clear_selection)
	$UI/TopBar/HBox/BackBtn.pressed.connect(_on_back_pressed)
	
	_update_selected_count_ui()

func _filter_animations() -> void:
	var selected_cat_idx = category_option.selected if category_option else 0
	var current_cat = ""
	if selected_cat_idx > 0:
		current_cat = ANIM_PACKS.keys()[selected_cat_idx - 1]
	
	var filter_text = search_edit.text.strip_edges().to_lower() if search_edit else ""
	
	_filtered_animations.clear()
	for a in _all_animations:
		if current_cat != "" and a["category"] != current_cat:
			continue
		if filter_text != "" and not a["name"].to_lower().contains(filter_text) and not a["category"].to_lower().contains(filter_text):
			continue
		_filtered_animations.append(a)
	
	_rebuild_sidebar_ui()

func _rebuild_sidebar_ui() -> void:
	for child in anim_list_container.get_children():
		child.queue_free()
	
	for i in range(_filtered_animations.size()):
		var a = _filtered_animations[i]
		var hbox = HBoxContainer.new()
		hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		# Checkbox for selection
		var cb = CheckBox.new()
		cb.button_pressed = _selected_anim_ids.has(a["id"])
		cb.toggled.connect(func(pressed: bool):
			if pressed:
				_selected_anim_ids[a["id"]] = a
			else:
				_selected_anim_ids.erase(a["id"])
			_update_selected_count_ui()
		)
		hbox.add_child(cb)
		
		# Button to play
		var btn = Button.new()
		btn.text = "%s  (%.2fs)" % [a["name"], a["length"]]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if i == _current_index:
			btn.modulate = Color(0.3, 1.0, 0.4) # Highlight active
		else:
			btn.modulate = Color.WHITE
		
		var index_copy = i
		btn.pressed.connect(func(): _play_animation_by_index(index_copy))
		hbox.add_child(btn)
		
		anim_list_container.add_child(hbox)

func _play_animation_by_index(index: int) -> void:
	if index < 0 or index >= _filtered_animations.size():
		return
	
	_current_index = index
	var a = _filtered_animations[index]
	var full_key = a["full_key"]
	
	if _anim_player and _anim_player.has_animation(full_key):
		var anim = _anim_player.get_animation(full_key)
		anim.loop_mode = Animation.LOOP_LINEAR if loop_check.button_pressed else Animation.LOOP_NONE
		_anim_player.play(full_key)
		_anim_player.speed_scale = _playback_speed
		_is_playing = true
		play_pause_btn.text = "Pause [Space]"
		print("[AnimationViewer] Playing animation: ", full_key, " (length: ", anim.length, "s)")
		
		timeline_slider.max_value = anim.length
		timeline_slider.value = 0.0
		current_anim_label.text = "[ %s ]  %s  (%.2f s)" % [a["category"], a["name"], a["length"]]
	
	# Update highlights in list
	var children = anim_list_container.get_children()
	for i in range(children.size()):
		var btn = children[i].get_child(1) as Button
		if btn:
			btn.modulate = Color(0.3, 1.0, 0.4) if i == _current_index else Color.WHITE

func _process(_delta: float) -> void:
	if _anim_player and _anim_player.is_playing() and not _is_scrubbing:
		var cur_pos = _anim_player.current_animation_position
		var cur_len = _anim_player.current_animation_length
		timeline_slider.value = cur_pos
		time_label.text = "%.2f / %.2f s" % [cur_pos, cur_len]

func _toggle_play_pause() -> void:
	if not _anim_player: return
	if _anim_player.is_playing():
		_anim_player.pause()
		_is_playing = false
		play_pause_btn.text = "Play [Space]"
	else:
		_anim_player.play()
		_is_playing = true
		play_pause_btn.text = "Pause [Space]"

func _prev_animation() -> void:
	if _filtered_animations.is_empty(): return
	var next_idx = _current_index - 1
	if next_idx < 0: next_idx = _filtered_animations.size() - 1
	_play_animation_by_index(next_idx)

func _next_animation() -> void:
	if _filtered_animations.is_empty(): return
	var next_idx = (_current_index + 1) % _filtered_animations.size()
	_play_animation_by_index(next_idx)

func _on_loop_toggled(pressed: bool) -> void:
	if _anim_player and _anim_player.current_animation != "":
		var anim = _anim_player.get_animation(_anim_player.current_animation)
		if anim:
			anim.loop_mode = Animation.LOOP_LINEAR if pressed else Animation.LOOP_NONE

func _on_speed_selected(idx: int) -> void:
	var speeds = [0.25, 0.5, 1.0, 1.5, 2.0]
	_playback_speed = speeds[idx]
	if _anim_player:
		_anim_player.speed_scale = _playback_speed

func _on_slider_value_changed(val: float) -> void:
	if _is_scrubbing and _anim_player:
		_anim_player.seek(val, true)
		time_label.text = "%.2f / %.2f s" % [val, _anim_player.current_animation_length]

func _on_category_selected(_idx: int) -> void:
	_filter_animations()
	if not _filtered_animations.is_empty():
		_play_animation_by_index(0)

func _on_search_changed(_text: String) -> void:
	_filter_animations()

func _update_selected_count_ui() -> void:
	selected_count_label.text = "Selected: %d / %d" % [_selected_anim_ids.size(), _all_animations.size()]

func _select_all_jumps() -> void:
	for a in _all_animations:
		if a["name"].to_lower().contains("jump") or a["name"].to_lower().contains("land") or a["name"].to_lower().contains("fall"):
			_selected_anim_ids[a["id"]] = a
	_update_selected_count_ui()
	_rebuild_sidebar_ui()
	_show_toast("Selected all Jump / Fall animations!")

func _clear_selection() -> void:
	_selected_anim_ids.clear()
	_update_selected_count_ui()
	_rebuild_sidebar_ui()
	_show_toast("Cleared all selections.")

func _save_selected_animations() -> void:
	if _selected_anim_ids.is_empty():
		_show_toast("No animations selected yet! Check boxes first.")
		return
	
	var lines: Array[String] = []
	lines.append("==================================================")
	lines.append("     LIVING REALMS — SELECTED ANIMATIONS")
	lines.append("==================================================")
	lines.append("Total Selected: %d" % _selected_anim_ids.size())
	lines.append("Saved at: %s\n" % Time.get_datetime_string_from_system())
	
	# Group by category
	var by_cat: Dictionary = {}
	for id in _selected_anim_ids:
		var a = _selected_anim_ids[id]
		var cat = a["category"]
		if not by_cat.has(cat):
			by_cat[cat] = []
		by_cat[cat].append(a)
	
	for cat in by_cat:
		lines.append("\n[%s]" % cat)
		for a in by_cat[cat]:
			lines.append("  - %s (Length: %.2fs, ID: %s)" % [a["name"], a["length"], a["id"]])
	
	var content = "\n".join(lines)
	
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(content)
		file.close()
		_show_toast("Saved %d animations to %s!" % [_selected_anim_ids.size(), SAVE_PATH])
	else:
		_show_toast("Failed to write to " + SAVE_PATH)

func _show_toast(msg: String) -> void:
	toast_label.text = msg
	toast_label.visible = true
	var tween = create_tween()
	toast_label.modulate.a = 1.0
	tween.tween_interval(2.5)
	tween.tween_property(toast_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): toast_label.visible = false)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/village_level.tscn")

# ----------------- Orbit Camera Control -----------------
func _unhandled_input(event: InputEvent) -> void:
	# Keyboard shortcuts
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			_toggle_play_pause()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_LEFT or event.keycode == KEY_A:
			_prev_animation()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			_next_animation()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_R:
			_reset_camera()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			_on_back_pressed()
			get_viewport().set_input_as_handled()
	
	# Mouse look / Orbit
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_is_dragging_cam = true
				_last_mouse_pos = event.position
			else:
				_is_dragging_cam = false
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_panning_cam = event.pressed
			_last_mouse_pos = event.position
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = clampf(_cam_dist - 0.25, 0.8, 6.5)
			_update_orbit_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = clampf(_cam_dist + 0.25, 0.8, 6.5)
			_update_orbit_camera()
	
	if event is InputEventMouseMotion:
		var delta = event.position - _last_mouse_pos
		_last_mouse_pos = event.position
		
		if _is_dragging_cam:
			_cam_yaw -= delta.x * 0.008
			_cam_pitch -= delta.y * 0.008
			_cam_pitch = clampf(_cam_pitch, deg_to_rad(-80.0), deg_to_rad(60.0))
			_update_orbit_camera()
		elif _is_panning_cam:
			_cam_height = clampf(_cam_height + delta.y * 0.005, 0.2, 2.5)
			_update_orbit_camera()

func _update_orbit_camera() -> void:
	if not camera_pivot or not camera: return
	camera_pivot.position = Vector3(0, _cam_height, 0)
	camera_pivot.rotation = Vector3(_cam_pitch, _cam_yaw, 0)
	camera.position = Vector3(0, 0, _cam_dist)

func _reset_camera() -> void:
	_cam_yaw = 0.0
	_cam_pitch = deg_to_rad(-10.0)
	_cam_dist = 2.8
	_cam_height = 0.9
	_update_orbit_camera()
