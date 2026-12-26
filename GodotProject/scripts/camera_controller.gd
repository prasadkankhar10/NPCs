extends Camera3D

signal npc_selected(npc_node: Node3D)
signal npc_deselected()

@export var move_speed: float = 20.0
@export var fast_multiplier: float = 2.5
@export var look_sensitivity: float = 0.003
@export var character_collision_mask: int = 2 # Layer 2: Characters
@export var focus_lerp_speed: float = 6.0
@export var focus_distance: float = 7.5
@export var focus_height_offset: float = 4.5

var _is_looking: bool = false
var _yaw: float = 0.0
var _pitch: float = -0.6

# Smooth focus state
var _is_focusing: bool = false
var _focus_target_pos: Vector3 = Vector3.ZERO
var _focus_target_pitch: float = -0.45
var _focus_target_yaw: float = 0.0

func _ready() -> void:
	rotation.x = _pitch
	rotation.y = _yaw

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_is_looking = event.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _is_looking else Input.MOUSE_MODE_VISIBLE
			if _is_looking:
				cancel_focus()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not _is_looking:
			_raycast_select_npc(event.position)

	elif event is InputEventMouseMotion and _is_looking:
		_yaw -= event.relative.x * look_sensitivity
		_pitch = clamp(_pitch - event.relative.y * look_sensitivity, -1.4, 0.4)
		rotation.y = _yaw
		rotation.x = _pitch
		cancel_focus()

func _process(delta: float) -> void:
	# 1. Manual flight controls
	var move_vec = Vector3.ZERO
	if Input.is_key_pressed(KEY_W): move_vec -= transform.basis.z
	if Input.is_key_pressed(KEY_S): move_vec += transform.basis.z
	if Input.is_key_pressed(KEY_A): move_vec -= transform.basis.x
	if Input.is_key_pressed(KEY_D): move_vec += transform.basis.x
	if Input.is_key_pressed(KEY_E): move_vec += Vector3.UP
	if Input.is_key_pressed(KEY_Q): move_vec -= Vector3.UP

	if move_vec.length_squared() > 0.0:
		cancel_focus()
		move_vec = move_vec.normalized()
		var speed = move_speed * (fast_multiplier if Input.is_key_pressed(KEY_SHIFT) else 1.0)
		position += move_vec * speed * delta

	# 2. Camera Focus Interpolation
	if _is_focusing:
		position = position.lerp(_focus_target_pos, focus_lerp_speed * delta)
		_pitch = lerp(_pitch, _focus_target_pitch, focus_lerp_speed * delta)
		_yaw = lerp_angle(_yaw, _focus_target_yaw, focus_lerp_speed * delta)
		rotation.x = _pitch
		rotation.y = _yaw

		if position.distance_to(_focus_target_pos) < 0.05:
			position = _focus_target_pos
			_pitch = _focus_target_pitch
			_yaw = _focus_target_yaw
			rotation.x = _pitch
			rotation.y = _yaw
			_is_focusing = false

## Click Raycast Picking
func _raycast_select_npc(screen_pos: Vector2) -> void:
	if not is_inside_tree():
		return
	var w3d = get_world_3d()
	if not w3d:
		return
	var space_state = w3d.direct_space_state
	if not space_state:
		return

	var from = project_ray_origin(screen_pos)
	var to = from + project_ray_normal(screen_pos) * 1000.0
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = character_collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var result = space_state.intersect_ray(query)

	if result and result.has("collider") and result.collider:
		var target: Node = result.collider
		while target != null and target != get_tree().root:
			if target.has_method("get_npc_data"):
				npc_selected.emit(target)
				return
			target = target.get_parent()

## Programmatic camera focus
func focus_on_node(target: Node3D) -> void:
	if not target or not is_instance_valid(target):
		return
	focus_on_position(target.global_position)

func focus_on_position(target_pos: Vector3) -> void:
	_is_focusing = true
	# Frame target at chest level (+1.2m) from elevated rear offset
	_focus_target_pos = target_pos + Vector3(0.0, focus_height_offset, focus_distance)
	_focus_target_pitch = -atan2(focus_height_offset - 1.2, focus_distance)
	_focus_target_yaw = 0.0

func cancel_focus() -> void:
	_is_focusing = false
