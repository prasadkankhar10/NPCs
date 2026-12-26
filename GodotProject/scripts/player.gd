class_name Player
extends CharacterBody3D

## Living Realms — Player Character Controller
## Smooth 3rd-Person Character with WASD Movement, Mouse Look, SpringArm, and Jump.

const AnimTreeHelper = preload("res://scripts/character_anim_tree.gd")

@export var walk_speed: float = 4.5
@export var sprint_speed: float = 8.5
@export var jump_velocity: float = 8.8
@export var gravity: float = 24.0
@export var max_step_height: float = 0.55
@export var jump_anim_speed: float = 1.15
@export var mouse_sensitivity: float = 0.003
@export var rotation_speed: float = 12.0
@export var min_zoom: float = 1.5
@export var max_zoom: float = 7.0
@export var camera_min_z: float = 1.1

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var visual_model: Node3D = $VisualModel

var _anim_player: AnimationPlayer
var _anim_tree_ctrl: AnimTreeHelper
var _skeleton: Skeleton3D
var _hips_idx: int = -1
var _idle_hips_y: float = 1.125
var _camera_pitch: float = 0.0
var _camera_yaw: float = 0.0
var _target_zoom: float = 3.5
var _is_mouse_captured: bool = true

# Live Jump Telemetry
var _jump_start_y: float = 0.0
var _current_air_time: float = 0.0
var live_physics_jump_height: float = 0.0
var peak_physics_jump_height: float = 0.0
var live_anim_jump_height: float = 0.0
var peak_anim_jump_height: float = 0.0
var live_total_jump_height: float = 0.0
var peak_total_jump_height: float = 0.0
var last_air_time: float = 0.0
var _is_seated: bool = false

func is_seated() -> bool:
	return _is_seated

var _seated_anim: String = "Sitting_Enter"
var _prop_action_timer: float = 0.0
var _seat_base_pos: Vector3 = Vector3.ZERO

func sit_on_prop(seat_pos: Vector3, seat_rot_y: float, seat_anim: String = "Sitting_Enter") -> void:
	_is_seated = true
	_prop_action_timer = 0.0
	_seated_anim = seat_anim
	_seat_base_pos = seat_pos
	velocity = Vector3.ZERO
	if has_node("CollisionShape3D"):
		$CollisionShape3D.disabled = true
	var y_off := 0.0
	var extra_yaw := 0.0
	if seat_anim == "Sleeping_Idle_1":
		y_off = 0.55
		extra_yaw = -PI * 0.5
	elif seat_anim == "Laying_Sleeping":
		y_off = -0.52
		extra_yaw = 0.0
	global_position = seat_pos + Vector3(0.0, y_off, 0.0)
	if visual_model:
		visual_model.rotation.y = (seat_rot_y + PI + extra_yaw) - rotation.y
	if _anim_tree_ctrl:
		_anim_tree_ctrl.play_varied_animation(_seated_anim)

func play_prop_interact(look_at_pos: Vector3, anim_name: String = "Interact") -> void:
	if visual_model:
		var dir := Vector3(look_at_pos.x - global_position.x, 0.0, look_at_pos.z - global_position.z)
		if dir.length_squared() > 0.01:
			visual_model.rotation.y = atan2(-dir.x, -dir.z) - rotation.y
	if _anim_tree_ctrl:
		_anim_tree_ctrl.play_varied_animation(anim_name, true)
		_prop_action_timer = maxf(_anim_tree_ctrl.get_animation_length(anim_name), 1.0)

func stand_up() -> void:
	if not _is_seated:
		return
	_is_seated = false
	if has_node("CollisionShape3D"):
		$CollisionShape3D.disabled = false
	global_position = _seat_base_pos
	if camera_pivot:
		_camera_yaw = rotation.y + camera_pivot.rotation.y
		camera_pivot.rotation.y = 0.0
	rotation.y = _camera_yaw
	if _anim_tree_ctrl:
		if _seated_anim == "Sleeping_Idle_1" or _seated_anim == "Laying_Sleeping":
			_anim_tree_ctrl.play_varied_animation("Getting_Up", true)
			_prop_action_timer = maxf(_anim_tree_ctrl.get_animation_length("Getting_Up"), 2.0)
		else:
			_anim_tree_ctrl.travel_to("Locomotion")
	_seated_anim = "Sitting_Enter"

func _ready() -> void:
	floor_max_angle = deg_to_rad(50.0)
	floor_constant_speed = true
	capture_mouse()
	if spring_arm:
		spring_arm.spring_length = _target_zoom
		spring_arm.add_excluded_object(get_rid())
	_setup_animation()

func _setup_animation() -> void:
	if visual_model:
		_anim_player = visual_model.find_child("AnimationPlayer", true, false)
		if _anim_player:
			# Load extra Humanoid animations (e.g. Idle, Idle_Talking) without overwriting Mixamo Jump/Run/Walk
			if ResourceLoader.exists("res://assets/animations/Universal_Animations_Library.res"):
				var lib = load("res://assets/animations/Universal_Animations_Library.res")
				if lib is AnimationLibrary:
					var default_lib = _anim_player.get_animation_library("")
					if default_lib:
						for anim_name in lib.get_animation_list():
							if not default_lib.has_animation(anim_name):
								default_lib.add_animation(anim_name, lib.get_animation(anim_name))
					else:
						_anim_player.add_animation_library("", lib)
					print("[Player] Merged extra Humanoid animations (preserving Mixamo clips)")

			for anim_name in ["Idle", "Walk", "Walk_Alt", "Run"]:
				if _anim_player.has_animation(anim_name):
					_anim_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
			for jump_anim in ["Jump", "Roll"]:
				if _anim_player.has_animation(jump_anim):
					_anim_player.get_animation(jump_anim).loop_mode = Animation.LOOP_NONE

			_anim_tree_ctrl = AnimTreeHelper.new()
			_anim_tree_ctrl.name = "AnimTreeCtrl"
			add_child(_anim_tree_ctrl)
			_anim_tree_ctrl.setup(visual_model, _anim_player)
			_anim_tree_ctrl.set_jump_speed(jump_anim_speed)
		_skeleton = visual_model.find_child("GeneralSkeleton", true, false)
		if not _skeleton:
			var skels = visual_model.find_children("*", "Skeleton3D", true, false)
			if skels.size() > 0:
				_skeleton = skels[0]
		if _skeleton:
			_hips_idx = _skeleton.find_bone("Hips")
			if _hips_idx >= 0 and _anim_player and _anim_player.has_animation("Idle"):
				_anim_player.advance(0.05)
				_idle_hips_y = _skeleton.get_bone_pose_position(_hips_idx).y

func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_is_mouse_captured = true

func release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_is_mouse_captured = false

func is_mouse_captured() -> bool:
	return _is_mouse_captured

func _unhandled_input(event: InputEvent) -> void:
	# Mouse look (orbit camera only when seated or playing a prop animation)
	if event is InputEventMouseMotion and _is_mouse_captured:
		_camera_yaw -= event.relative.x * mouse_sensitivity
		_camera_pitch -= event.relative.y * mouse_sensitivity
		_camera_pitch = clampf(_camera_pitch, deg_to_rad(-70.0), deg_to_rad(65.0))
		var lock_body := _is_seated or _prop_action_timer > 0.0
		if camera_pivot:
			camera_pivot.rotation.x = _camera_pitch
			if lock_body:
				camera_pivot.rotation.y = _camera_yaw - rotation.y
			else:
				camera_pivot.rotation.y = 0.0
		if not lock_body:
			rotation.y = _camera_yaw
		get_viewport().set_input_as_handled()
		return

	# Zoom with scroll wheel
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_zoom = maxf(_target_zoom - 0.4, min_zoom)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_zoom = minf(_target_zoom + 0.4, max_zoom)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT and not _is_mouse_captured:
			# Click on game view to re-capture mouse
			capture_mouse()
			get_viewport().set_input_as_handled()

	# Escape to toggle mouse capture
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _is_mouse_captured:
				release_mouse()
			else:
				capture_mouse()
			get_viewport().set_input_as_handled()

func _play_anim(anim_name: String, blend_time: float = 0.2) -> void:
	if _anim_player and _anim_player.has_animation(anim_name):
		if _anim_player.current_animation != anim_name:
			_anim_player.play(anim_name, blend_time)

func _physics_process(delta: float) -> void:
	# Smooth camera zoom & prevent clipping into player head
	_target_zoom = clampf(_target_zoom, min_zoom, max_zoom)
	if spring_arm:
		spring_arm.spring_length = lerpf(spring_arm.spring_length, _target_zoom, delta * 10.0)
	if camera and camera.position.z < camera_min_z:
		camera.position.z = camera_min_z

	# Apply Gravity & Floor Snapping
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		floor_snap_length = 0.3

	# Get WASD input direction
	var input_dir := Vector2.ZERO
	if _is_mouse_captured:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_dir.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_dir.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_dir.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_dir.x += 1.0
		input_dir = input_dir.normalized()

	var wants_jump = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_SPACE)
	if _is_seated:
		if wants_jump and _is_mouse_captured:
			stand_up()
		else:
			velocity = Vector3.ZERO
			if _anim_tree_ctrl:
				_anim_tree_ctrl.play_varied_animation(_seated_anim)
			return

	# Sprint check
	var is_sprinting = Input.is_key_pressed(KEY_SHIFT)
	var current_speed = sprint_speed if is_sprinting else walk_speed

	# Move relative to character's facing direction
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()

	# Handle Jump
	var just_jumped := false
	if is_on_floor() and wants_jump and _is_mouse_captured:
		velocity.y = jump_velocity
		floor_snap_length = 0.0 # Disable snap so jump takes off immediately
		just_jumped = true
		_jump_start_y = global_position.y
		_current_air_time = 0.0
		peak_physics_jump_height = 0.0
		peak_anim_jump_height = 0.0
		peak_total_jump_height = 0.0

	if direction != Vector3.ZERO:
		var accel = 12.0 if is_on_floor() else 6.0
		velocity.x = lerpf(velocity.x, direction.x * current_speed, delta * accel)
		velocity.z = lerpf(velocity.z, direction.z * current_speed, delta * accel)
		
		# Rotate visual model towards movement
		if visual_model:
			var target_rot = atan2(-input_dir.x, -input_dir.y)
			visual_model.rotation.y = lerp_angle(visual_model.rotation.y, target_rot, delta * rotation_speed)
	else:
		var friction = 10.0 if is_on_floor() else 2.0
		velocity.x = lerpf(velocity.x, 0.0, delta * friction)
		velocity.z = lerpf(velocity.z, 0.0, delta * friction)

	var was_on_floor := is_on_floor()
	var prev_pos := global_position
	var prev_vel_xz := Vector3(velocity.x, 0.0, velocity.z)

	move_and_slide()

	if was_on_floor and not just_jumped and direction != Vector3.ZERO:
		_try_step_up(prev_pos, prev_vel_xz, delta)

	# Animation State Machine
	if _anim_tree_ctrl and _anim_tree_ctrl.anim_tree:
		if not is_on_floor() or just_jumped:
			_prop_action_timer = 0.0
			if camera_pivot and camera_pivot.rotation.y != 0.0:
				_camera_yaw = rotation.y + camera_pivot.rotation.y
				camera_pivot.rotation.y = 0.0
				rotation.y = _camera_yaw
			_anim_tree_ctrl.set_jump_speed(jump_anim_speed)
			if just_jumped:
				_anim_tree_ctrl.start_state("Jump")
			else:
				_anim_tree_ctrl.travel_to("Jump")
		elif direction != Vector3.ZERO:
			_prop_action_timer = 0.0
			if camera_pivot and camera_pivot.rotation.y != 0.0:
				_camera_yaw = rotation.y + camera_pivot.rotation.y
				camera_pivot.rotation.y = 0.0
				rotation.y = _camera_yaw
			_anim_tree_ctrl.travel_to("Locomotion")
			_anim_tree_ctrl.set_locomotion_blend(1.0 if is_sprinting else 0.5, delta, 10.0)
		elif _prop_action_timer > 0.0:
			_prop_action_timer -= delta
			if _prop_action_timer <= 0.0 and camera_pivot and camera_pivot.rotation.y != 0.0:
				_camera_yaw = rotation.y + camera_pivot.rotation.y
				camera_pivot.rotation.y = 0.0
				rotation.y = _camera_yaw
		else:
			_anim_tree_ctrl.travel_to("Locomotion")
			_anim_tree_ctrl.set_locomotion_blend(0.0, delta, 10.0)
	elif _anim_player:
		if not is_on_floor() or just_jumped:
			var jump_anim = "Jump" if _anim_player.has_animation("Jump") else ""
			if jump_anim != "" and _anim_player.current_animation != jump_anim:
				_anim_player.play(jump_anim, 0.08, jump_anim_speed)
		elif direction != Vector3.ZERO:
			if is_sprinting and _anim_player.has_animation("Run"):
				_play_anim("Run", 0.15)
			elif _anim_player.has_animation("Walk"):
				_play_anim("Walk", 0.15)
		else:
			_play_anim("Idle", 0.15)

	# Update live jump & animation telemetry
	var anim_lift := 0.0
	if _skeleton and _hips_idx >= 0:
		anim_lift = maxf(0.0, _skeleton.get_bone_pose_position(_hips_idx).y - _idle_hips_y)
	live_anim_jump_height = anim_lift

	if not is_on_floor() or just_jumped:
		_current_air_time += delta
		last_air_time = _current_air_time
		live_physics_jump_height = maxf(0.0, global_position.y - _jump_start_y)
		live_total_jump_height = live_physics_jump_height + live_anim_jump_height
		peak_physics_jump_height = maxf(peak_physics_jump_height, live_physics_jump_height)
		peak_anim_jump_height = maxf(peak_anim_jump_height, live_anim_jump_height)
		peak_total_jump_height = maxf(peak_total_jump_height, live_total_jump_height)
	else:
		live_physics_jump_height = 0.0
		live_total_jump_height = live_anim_jump_height

func _try_step_up(prev_pos: Vector3, prev_vel_xz: Vector3, delta: float) -> void:
	var horiz_motion := prev_vel_xz * delta
	var desired_dist := horiz_motion.length()
	if desired_dist < 0.001:
		return
	var actual_horiz := Vector2(global_position.x - prev_pos.x, global_position.z - prev_pos.z).length()
	if not is_on_wall() and actual_horiz >= desired_dist * 0.75:
		return

	# Ensure enough forward probe distance to catch the stair tread lip
	var probe_horiz := horiz_motion.normalized() * maxf(desired_dist, 0.18)
	var xf := Transform3D(global_transform.basis, prev_pos)
	var up_res := KinematicCollision3D.new()
	var up_motion := Vector3.UP * max_step_height
	var hit_up := test_move(xf, up_motion, up_res)
	var up_dist := up_res.get_travel().length() if hit_up else max_step_height
	if up_dist < 0.05:
		return

	xf.origin = prev_pos + Vector3.UP * up_dist
	var fwd_res := KinematicCollision3D.new()
	if test_move(xf, probe_horiz, fwd_res):
		xf.origin += fwd_res.get_travel()
	else:
		xf.origin += probe_horiz

	var stepped_horiz := Vector2(xf.origin.x - prev_pos.x, xf.origin.z - prev_pos.z).length()
	if stepped_horiz <= actual_horiz + 0.01:
		return

	var down_res := KinematicCollision3D.new()
	if test_move(xf, Vector3.DOWN * up_dist, down_res):
		if down_res.get_normal().y >= 0.68:
			var land_pos := xf.origin + down_res.get_travel()
			var gained_y := land_pos.y - prev_pos.y
			if gained_y > 0.02 and gained_y <= max_step_height + 0.05:
				global_position = land_pos
				velocity.x = prev_vel_xz.x
				velocity.z = prev_vel_xz.z
				velocity.y = 0.0

func get_debug_telemetry() -> Dictionary:
	var current_anim := ""
	var anim_pos := 0.0
	var anim_len := 0.0
	if _anim_tree_ctrl and _anim_tree_ctrl.anim_tree:
		current_anim = _anim_tree_ctrl.get_current_state()
		if current_anim == "Locomotion":
			current_anim += " (%.2f)" % _anim_tree_ctrl._current_blend
	elif _anim_player:
		current_anim = _anim_player.current_animation
		if current_anim != "":
			anim_pos = _anim_player.current_animation_position
			anim_len = _anim_player.current_animation_length
	return {
		"on_floor": is_on_floor(),
		"vel_y": velocity.y,
		"speed_xz": Vector2(velocity.x, velocity.z).length(),
		"live_phys_jump": live_physics_jump_height,
		"peak_phys_jump": peak_physics_jump_height,
		"live_anim_jump": live_anim_jump_height,
		"peak_anim_jump": peak_anim_jump_height,
		"live_total_jump": live_total_jump_height,
		"peak_total_jump": peak_total_jump_height,
		"air_time": last_air_time,
		"anim_name": current_anim,
		"anim_pos": anim_pos,
		"anim_len": anim_len,
		"cam_z": camera.position.z if camera else 0.0,
		"target_zoom": _target_zoom,
	}
