extends Node3D

const AnimTreeHelper = preload("res://scripts/character_anim_tree.gd")

const MODEL_PATHS: Dictionary = {
	"Karan": "res://assets/characters/Blacksmith.glb",
	"Aditya": "res://assets/characters/Farmer.glb",
	"Omkar": "res://assets/characters/Merchant.glb",
	"Aishwarya": "res://assets/characters/Healer.glb",
	"Prashant": "res://assets/characters/Guard.glb",
	"Raja Vikramaditya": "res://assets/characters/King.glb",
	"Ramesh": "res://assets/characters/Farmer.glb",
	"Meera": "res://assets/characters/Worker_Female.glb",
	"Baldev": "res://assets/characters/Casual_Male.glb",
	"Arjun": "res://assets/characters/Guard.glb",
	"Dev": "res://assets/characters/Blacksmith.glb",
	"Sita": "res://assets/characters/Healer.glb",
	"Kabir": "res://assets/characters/Hoodie_Male.glb",
	"Priya": "res://assets/characters/Casual_Female.glb",
	"Gopal": "res://assets/characters/Suit_Male.glb",
	"Tara": "res://assets/characters/Suit_Female.glb",
	"Vikram": "res://assets/characters/Guard.glb",
	"Rohan": "res://assets/characters/Medieval_Male.glb",
	"Leela": "res://assets/characters/Adventurer_Female.glb",
	"Kavya": "res://assets/characters/Punk_Female.glb",
	# Occupation fallbacks
	"Blacksmith": "res://assets/characters/Blacksmith.glb",
	"Farmer": "res://assets/characters/Farmer.glb",
	"Merchant": "res://assets/characters/Merchant.glb",
	"Healer": "res://assets/characters/Healer.glb",
	"Village Guard": "res://assets/characters/Guard.glb",
	"Guard": "res://assets/characters/Guard.glb",
	"King": "res://assets/characters/King.glb",
}

const OUTFIT_TINTS: Dictionary = {
	1: Color(1.0, 1.0, 1.0),          # Karan (original)
	2: Color(1.0, 1.0, 1.0),          # Aditya (original)
	3: Color(1.0, 1.0, 1.0),          # Omkar (original)
	4: Color(1.0, 1.0, 1.0),          # Aishwarya (original)
	5: Color(1.0, 1.0, 1.0),          # Prashant (original)
	6: Color(1.0, 0.96, 0.88),        # Raja Vikramaditya (gold-ivory)
	7: Color(0.75, 0.92, 0.72),       # Ramesh (sage green)
	8: Color(0.95, 0.78, 0.82),       # Meera (rose tint)
	9: Color(0.78, 0.82, 0.98),       # Baldev (cobalt)
	10: Color(0.78, 0.94, 0.92),      # Arjun (teal steel)
	11: Color(0.72, 0.80, 1.0),       # Dev (deep blue)
	12: Color(0.72, 1.0, 0.78),       # Sita (emerald)
	13: Color(1.0, 0.88, 0.65),       # Kabir (ochre gold)
	14: Color(1.0, 0.74, 0.68),       # Priya (terracotta)
	15: Color(0.88, 0.74, 1.0),       # Gopal (royal purple)
	16: Color(1.0, 0.72, 0.86),       # Tara (crimson rose)
	17: Color(0.74, 0.82, 0.96),      # Vikram (steel blue)
	18: Color(0.86, 0.88, 0.68),      # Rohan (olive bronze)
	19: Color(0.70, 0.96, 1.0),       # Leela (cyan)
	20: Color(0.92, 0.70, 0.72),      # Senapati (dark crimson)
}

const ROLE_PALETTES: Dictionary = {
	"Blacksmith": {
		"outline": Color(0.95, 0.45, 0.10, 1.0), # #F2731A Forge Amber
		"modulate": Color(1.0, 0.98, 0.95, 1.0), # Warm Ivory
		"ring": Color(1.0, 0.50, 0.10, 0.95)
	},
	"Farmer": {
		"outline": Color(0.30, 0.75, 0.25, 1.0), # #4DBF40 Harvest Green
		"modulate": Color(0.96, 1.0, 0.95, 1.0), # Pale White
		"ring": Color(0.35, 0.85, 0.30, 0.95)
	},
	"Merchant": {
		"outline": Color(1.0, 0.75, 0.10, 1.0), # #FFBF1A Royal Gold
		"modulate": Color(1.0, 0.98, 0.90, 1.0), # Silk Cream
		"ring": Color(1.0, 0.80, 0.10, 0.95)
	},
	"Healer": {
		"outline": Color(0.20, 0.80, 0.85, 1.0), # #33CCD9 Medicinal Teal
		"modulate": Color(0.95, 1.0, 1.0, 1.0), # Lotus White
		"ring": Color(0.25, 0.85, 0.90, 0.95)
	},
	"Village Guard": {
		"outline": Color(0.90, 0.22, 0.20, 1.0), # #E63833 Crimson Fort
		"modulate": Color(1.0, 0.95, 0.95, 1.0), # Shield Steel White
		"ring": Color(0.95, 0.25, 0.20, 0.95)
	}
}

var npc_id: int = 0
var npc_name: String = ""
var occupation: String = ""
var age: int = 25
var short_term_goal: String = ""
var long_term_goal: String = ""
var personality: Dictionary = {}
var needs: Dictionary = {}
var wallet: Dictionary = {}
var current_activity: Dictionary = {}
@export var move_speed: float = 4.5
var target_position: Vector3 = Vector3.ZERO:
	set(val):
		if target_position.distance_squared_to(val) > 0.04:
			target_position = val
			_is_arrived = false
			if _nav_agent:
				_nav_agent.target_position = val
		else:
			target_position = val

var _label_3d: Label3D
var _speech_label: Label3D
var _speech_timer: float = 0.0
var _last_speech_id: int = -1
var _selection_ring: MeshInstance3D
var _is_selected: bool = false
var _is_arrived: bool = false
var _look_center: Vector3 = Vector3.ZERO
var _has_look_center: bool = false
var _anim_var_timer: float = 0.0
var _current_var_anim: String = ""
var _last_act_key: String = ""
var _target_is_indoor: bool = false
var _model_node: Node3D
var _anim_player: AnimationPlayer
var _anim_tree_ctrl: AnimTreeHelper
var _nav_agent: NavigationAgent3D
var _safe_velocity: Vector3 = Vector3.ZERO
var _last_delta: float = 0.016
var _has_claimed_prop: bool = false
var _claimed_goal_pos: Vector3 = Vector3.ZERO
var _getting_up_timer: float = 0.0
var _was_sleeping: bool = false

func _ready() -> void:
	if npc_name == "" and name != "":
		npc_name = str(name)
	_setup_navigation_agent()
	_setup_character_model()
	_create_floating_badge()
	_create_collider()
	_create_selection_ring()
	_apply_role_styling()
	_refresh_badge()
	if target_position == Vector3.ZERO:
		target_position = position
	elif _nav_agent:
		_nav_agent.target_position = target_position
	_snap_to_ground(true)

func _setup_navigation_agent() -> void:
	_nav_agent = NavigationAgent3D.new()
	_nav_agent.name = "NavigationAgent3D"
	_nav_agent.path_desired_distance = 1.0
	_nav_agent.target_desired_distance = 1.2
	_nav_agent.radius = 0.45
	_nav_agent.neighbor_distance = 3.0
	_nav_agent.max_neighbors = 8
	_nav_agent.avoidance_enabled = true
	_nav_agent.max_speed = move_speed
	_nav_agent.velocity_computed.connect(_on_nav_velocity_computed)
	add_child(_nav_agent)

func _on_nav_velocity_computed(safe_vel: Vector3) -> void:
	_safe_velocity = safe_vel

func initialize(data: Dictionary) -> void:
	update_state(data)
	# If position was not pre-set in the scene hierarchy, use location from data
	if position == Vector3.ZERO and data.has("location"):
		var loc = data["location"]
		position = Vector3(loc.get("x", 0.0), 0.0, loc.get("z", 0.0))
	target_position = position

func update_state(data: Dictionary) -> void:
	npc_id = data.get("id", npc_id)
	npc_name = data.get("name", npc_name)
	occupation = data.get("occupation", occupation)
	age = data.get("age", age)
	short_term_goal = data.get("shortTermGoal", short_term_goal)
	long_term_goal = data.get("longTermGoal", long_term_goal)
	personality = data.get("personality", personality)
	needs = data.get("needs", needs)
	wallet = data.get("wallet", wallet)
	current_activity = data.get("activity", current_activity)
	var loc_d: Dictionary = data.get("location", {})
	if not loc_d.is_empty():
		_target_is_indoor = bool(loc_d.get("is_indoor", false))

	if is_inside_tree():
		if not _model_node or _model_node.has_meta("is_placeholder"):
			_setup_character_model()
		_apply_role_styling()
	_refresh_badge()

func get_npc_data() -> Dictionary:
	return {
		"id": npc_id,
		"name": npc_name,
		"occupation": occupation,
		"age": age,
		"shortTermGoal": short_term_goal,
		"longTermGoal": long_term_goal,
		"personality": personality,
		"needs": needs,
		"wallet": wallet,
		"activity": current_activity
	}

func set_selected(selected: bool) -> void:
	_is_selected = selected
	if _selection_ring:
		_selection_ring.visible = selected
	if _label_3d:
		_label_3d.outline_size = 8 if selected else 6

func update_routine_activity(activity: Dictionary) -> void:
	current_activity = activity
	_refresh_badge()

func update_needs(hunger: float, energy: float) -> void:
	needs["hunger"] = hunger
	needs["energy"] = energy
	_refresh_badge()

func set_look_center(center: Vector3) -> void:
	_look_center = center
	_has_look_center = true

func _apply_npc_separation(delta: float) -> void:
	var parent := get_parent()
	if not parent:
		return
	var min_dist := 1.15
	var push := Vector3.ZERO
	for other in parent.get_children():
		if other == self or not (other is Node3D):
			continue
		var diff := Vector3(global_position.x - other.global_position.x, 0.0, global_position.z - other.global_position.z)
		var d := diff.length()
		if d < min_dist:
			if d < 0.01:
				var ang := float(npc_id) * 1.2566
				diff = Vector3(cos(ang), 0.0, sin(ang))
				d = 0.01
			push += diff.normalized() * ((min_dist - d) / min_dist) * 3.5
	if push.length_squared() > 0.0001:
		position += push * delta

func _pick_varied_activity_anim(act_type: String, act_detail: String) -> String:
	var d := act_detail.to_lower()
	var pool: Array[String] = []
	if "talk" in act_type or "social" in act_type or "chat" in d:
		if "tavern" in d:
			pool = ["Idle_Talking", "Dance", "Standing_Drinking", "Cheering", "Fist_Pump", "Waving_1", "Waving_2"]
		else:
			pool = ["Idle_Talking", "Waving_1", "Waving_2", "Beckoning", "Pointing", "Look_Around_1", "Look_Around_2", "Idle"]
	elif "work" in act_type:
		if occupation == "Village Guard" or "combat" in d or "armor" in d:
			pool = ["Sword_Idle", "Sword_Attack", "Melee_Axe_Attack", "Salute", "Look_Around_1", "Look_Around_2"]
		elif occupation == "Healer" or "herb" in d or "remed" in d or "salve" in d or "tonic" in d or "treat" in d:
			pool = ["Pick_Up_Object", "Writing", "Opening_A_Lid", "Pick_Fruit", "Interact"]
		elif occupation == "Farmer" or "farm" in d or "crop" in d or "harvest" in d or "field" in d:
			pool = ["Digging", "Dig_And_Plant", "Plant_A_Plant", "Plant_Tree", "Pull_Plant", "Watering", "Pick_Fruit"]
		elif occupation == "Blacksmith" or "forge" in d or "smith" in d:
			pool = ["Melee_Axe_Attack", "Fixing_Kneeling", "Kneeling_Inspect", "Pick_Up_Object", "Pick_Up_Ground"]
		else:
			pool = ["Fixing_Kneeling", "Kneeling_Inspect", "Pick_Up_Object", "Push", "Interact"]
	elif "trade" in act_type:
		pool = ["Waving_1", "Waving_2", "Beckoning", "Pointing", "Pick_Up_Object", "Writing", "Idle_Talking"]
	elif "eat" in act_type or "sleep" in act_type or "rest" in act_type:
		# Only sit when physically seated on a seat prop; otherwise stand idle/drink
		pool = ["Standing_Drinking", "Idle", "Idle_Talking"]
	elif "patrol" in act_type:
		if "night" in d or "torch" in d:
			pool = ["Idle_Torch", "Look_Around_1", "Look_Around_2", "Sword_Idle"]
		else:
			pool = ["Salute", "Look_Around_1", "Look_Around_2", "Sword_Idle", "Idle_Talking"]
	else:
		pool = ["Idle", "Idle_Talking", "Look_Around_1"]

	var valid: Array[String] = []
	for p in pool:
		if _anim_player and _anim_player.has_animation(p):
			valid.append(p)
	if valid.is_empty():
		return "Idle"
	if valid.size() == 1:
		return valid[0]
	var pick := valid[randi() % valid.size()]
	if pick == _current_var_anim:
		pick = valid[(valid.find(pick) + 1) % valid.size()]
	return pick

func _physics_process(delta: float) -> void:
	_last_delta = delta
	var move_vec := Vector3.ZERO
	var is_moving := false

	var act_type_spd: String = str(current_activity.get("type", "")).to_lower()
	var act_det_spd: String = str(current_activity.get("detail", "")).to_lower()
	var cur_energy: float = float(needs.get("energy", 100.0))
	if "fever" in act_det_spd or cur_energy < 25.0:
		move_speed = 2.9
	elif occupation == "Village Guard" and ("alarm" in act_det_spd or "investigat" in act_det_spd or "patrol" in act_type_spd):
		move_speed = 5.1
	else:
		move_speed = 4.5

	var dist_to_goal := Vector2(target_position.x - global_position.x, target_position.z - global_position.z).length()
	if _has_claimed_prop and Vector2(target_position.x - _claimed_goal_pos.x, target_position.z - _claimed_goal_pos.z).length() > 1.2:
		_has_claimed_prop = false
	if dist_to_goal <= 1.15:
		_is_arrived = true
	elif dist_to_goal > 1.65 and not _has_claimed_prop:
		_is_arrived = false

	if not _is_arrived:
		if _nav_agent and NavigationServer3D.map_get_iteration_id(_nav_agent.get_navigation_map()) > 0:
			_nav_agent.max_speed = move_speed
			if not _nav_agent.is_navigation_finished():
				var next_pos: Vector3 = _nav_agent.get_next_path_position()
				var to_next: Vector3 = next_pos - global_position
				to_next.y = 0.0
				if to_next.length_squared() > 0.04:
					var desired_vel := to_next.normalized() * move_speed
					_nav_agent.set_velocity(desired_vel)
					move_vec = _safe_velocity if _safe_velocity.length_squared() > 0.01 else desired_vel
					is_moving = true
		else:
			# Fallback while NavMesh is still baking on startup
			var to_target: Vector3 = target_position - position
			to_target.y = 0.0
			if to_target.length() > 0.2:
				move_vec = to_target.normalized() * move_speed
				is_moving = true

	var using_seat := false
	var props_mgr: Node = get_parent().get_parent().get_node_or_null("GameplayProps") if get_parent() and get_parent().get_parent() else null
	if is_moving and move_vec.length_squared() > 0.01:
		if _was_sleeping:
			_was_sleeping = false
			_getting_up_timer = _anim_tree_ctrl.get_animation_length("Getting_Up") if _anim_tree_ctrl else 2.7
		if _getting_up_timer > 0.0:
			_getting_up_timer -= delta
			_snap_to_ground(false)
			if _anim_tree_ctrl:
				_anim_tree_ctrl.play_varied_animation("Getting_Up")
			return
		_has_claimed_prop = false
		if props_mgr and props_mgr.has_method("release_npc_claim"):
			props_mgr.release_npc_claim(npc_id)
		move_vec.y = 0.0
		position += move_vec * delta
		# Clamp minor NavMesh polygon-edge drift, but never snap backward across NavigationLink3D bridge gaps
		if _nav_agent:
			var map_rid := _nav_agent.get_navigation_map()
			if NavigationServer3D.map_get_iteration_id(map_rid) > 0:
				var nav_pt := NavigationServer3D.map_get_closest_point(map_rid, global_position)
				var edge_dist := Vector2(nav_pt.x - global_position.x, nav_pt.z - global_position.z).length()
				if edge_dist > 0.4 and edge_dist < 1.2:
					global_position.x = nav_pt.x
					global_position.z = nav_pt.z
				if absf(nav_pt.y - global_position.y) > 1.2 and edge_dist < 1.2:
					global_position.y = nav_pt.y
		_snap_to_ground(false)
		var target_rot_y := atan2(-move_vec.x, -move_vec.z)
		rotation.y = lerp_angle(rotation.y, target_rot_y, 8.0 * delta)
		if _anim_tree_ctrl:
			_anim_tree_ctrl.travel_to("Locomotion")
			var speed_ratio := clampf(move_vec.length() / maxf(move_speed, 0.1), 0.0, 1.0)
			_anim_tree_ctrl.set_locomotion_blend(0.5 * speed_ratio, delta, 8.0)
	else:
		var act_type: String = str(current_activity.get("type", "")).to_lower()
		var act_detail: String = str(current_activity.get("detail", "")).to_lower()
		if _was_sleeping and not ("sleep" in act_type):
			_was_sleeping = false
			_has_claimed_prop = false
			if props_mgr and props_mgr.has_method("release_npc_claim"):
				props_mgr.release_npc_claim(npc_id)
			_getting_up_timer = _anim_tree_ctrl.get_animation_length("Getting_Up") if _anim_tree_ctrl else 2.7
		if _getting_up_timer > 0.0:
			_getting_up_timer -= delta
			_snap_to_ground(false)
			if _anim_tree_ctrl:
				_anim_tree_ctrl.play_varied_animation("Getting_Up")
			return
		var desired_role := ""
		if "sleep" in act_type:
			desired_role = "bed"
		elif "eat" in act_type or "rest" in act_type or "drink" in act_type or "relax" in act_type:
			desired_role = "seat"
		elif "social" in act_type or "talk" in act_type or "chat" in act_detail:
			desired_role = "seat"
		elif "work" in act_type or "trade" in act_type or "craft" in act_type or "forge" in act_detail or "brew" in act_detail or "tend" in act_detail:
			match occupation:
				"Blacksmith": desired_role = "forge"
				"Merchant": desired_role = "market"
				"Healer": desired_role = "clinic"
				"Village Guard": desired_role = "guard_drill"
				"Farmer": desired_role = "farm"
		elif "patrol" in act_type and occupation == "Village Guard":
			desired_role = "guard_drill"

		var claimed: Dictionary = {}
		if desired_role != "" and props_mgr and props_mgr.has_method("claim_prop_for_npc"):
			claimed = props_mgr.claim_prop_for_npc(npc_id, desired_role, target_position, 8.5)
			if claimed.is_empty() and desired_role == "seat" and ("social" in act_type or "talk" in act_type or "chat" in act_detail):
				claimed = props_mgr.claim_prop_for_npc(npc_id, "fire", target_position, 8.5)
				if claimed.is_empty():
					claimed = props_mgr.claim_prop_for_npc(npc_id, "well", target_position, 8.5)
		elif props_mgr and props_mgr.has_method("release_npc_claim"):
			props_mgr.release_npc_claim(npc_id)

		_has_claimed_prop = not claimed.is_empty()
		if _has_claimed_prop:
			_claimed_goal_pos = target_position
			var use_pos: Vector3 = claimed.get("use_pos", global_position)
			var look_pos: Vector3 = claimed.get("look_at_pos", global_position)
			var to_use := Vector2(use_pos.x - global_position.x, use_pos.z - global_position.z)
			var walking_to_prop := to_use.length() > 0.25
			if walking_to_prop:
				var step := Vector3(to_use.x, 0.0, to_use.y).normalized() * minf(move_speed * delta, to_use.length())
				global_position += step
				rotation.y = lerp_angle(rotation.y, atan2(-step.x, -step.z), 8.0 * delta)
				if claimed.get("is_seat", false):
					global_position.y = lerpf(global_position.y, use_pos.y, clampf(delta * 10.0, 0.0, 1.0))
				else:
					_snap_to_ground(false)
				if _anim_tree_ctrl:
					_anim_tree_ctrl.travel_to("Locomotion")
					_anim_tree_ctrl.set_locomotion_blend(0.5, delta, 8.0)
			else:
				if claimed.get("is_seat", false):
					var cname := str(claimed.get("node").name) if claimed.get("node") else ""
					var is_bed := ("Bed" in cname)
					if is_bed:
						_was_sleeping = true
					var bed_y := 0.0
					if is_bed:
						bed_y = 0.48 if _current_var_anim == "Sleeping_Idle_1" else -0.18
					global_position = global_position.lerp(use_pos + Vector3(0.0, bed_y, 0.0), clampf(delta * 10.0, 0.0, 1.0))
					using_seat = true
					rotation.y = lerp_angle(rotation.y, float(claimed.get("seat_rot_y", 0.0)) + PI, 6.0 * delta)
					if _anim_tree_ctrl:
						_anim_var_timer -= delta
						if _anim_var_timer <= 0.0 or not ("Sitting" in _current_var_anim or "Sleeping" in _current_var_anim):
							var seat_pool: Array = ["Sleeping_Idle_1", "Laying_Sleeping"] if is_bed else (["Sitting_Idle", "Sitting_Drinking", "Sitting_Talking"] if ("eat" in act_type or "rest" in act_type) else ["Sitting_Idle", "Sitting_Talking", "Sitting_Drinking", "Sitting_Clap_1", "Sitting_Clap_2", "Sitting_Cheering_1", "Sitting_Cheering_2", "Sitting_Pointing"])
							_current_var_anim = str(seat_pool[randi() % seat_pool.size()])
							_anim_var_timer = maxf(_anim_tree_ctrl.get_animation_length(_current_var_anim), 3.5)
							_anim_tree_ctrl.play_varied_animation(_current_var_anim, true)
						else:
							_anim_tree_ctrl.play_varied_animation(_current_var_anim)
				else:
					var face_pos := _look_center if (occupation == "Farmer" and "work" in act_type and _has_look_center) else look_pos
					var to_prop := Vector3(face_pos.x - global_position.x, 0.0, face_pos.z - global_position.z)
					if to_prop.length_squared() > 0.04:
						rotation.y = lerp_angle(rotation.y, atan2(-to_prop.x, -to_prop.z), 6.0 * delta)
					if _anim_tree_ctrl:
						var role_name := str(claimed.get("role", ""))
						var act_key := act_type + "|" + act_detail + "|" + role_name
						_anim_var_timer -= delta
						if act_key != _last_act_key or _anim_var_timer <= 0.0:
							_last_act_key = act_key
							if role_name == "fire":
								_current_var_anim = "Kneel_Warm"
							elif role_name == "well":
								var wp := ["Watering", "Pick_Up_Ground", "Idle_Talking"]
								_current_var_anim = wp[randi() % wp.size()]
							else:
								_current_var_anim = _pick_varied_activity_anim(act_type, act_detail)
							_anim_var_timer = maxf(_anim_tree_ctrl.get_animation_length(_current_var_anim), 3.5)
							_anim_tree_ctrl.play_varied_animation(_current_var_anim, true)
						else:
							_anim_tree_ctrl.play_varied_animation(_current_var_anim)
		elif _anim_tree_ctrl:
			var act_key := act_type + "|" + act_detail
			_anim_var_timer -= delta
			if act_key != _last_act_key or _anim_var_timer <= 0.0:
				_last_act_key = act_key
				_current_var_anim = _pick_varied_activity_anim(act_type, act_detail)
				_anim_var_timer = maxf(_anim_tree_ctrl.get_animation_length(_current_var_anim), 3.5)
				_anim_tree_ctrl.play_varied_animation(_current_var_anim, true)
			else:
				_anim_tree_ctrl.play_varied_animation(_current_var_anim)
			if _has_look_center:
				var to_c := Vector3(_look_center.x - global_position.x, 0.0, _look_center.z - global_position.z)
				if to_c.length_squared() > 0.09:
					rotation.y = lerp_angle(rotation.y, atan2(-to_c.x, -to_c.z), 5.0 * delta)

	if not using_seat and not _was_sleeping:
		_apply_npc_separation(delta)
		_snap_to_ground(false)

	# Always keep NPC model & badge visible (never hide indoors)
	if _model_node:
		_model_node.visible = true
	if _label_3d:
		_label_3d.visible = true
	if _speech_label and _speech_timer > 0.0:
		_speech_timer -= delta
		if _speech_timer <= 0.0:
			_speech_label.visible = false

func _snap_to_ground(immediate: bool = false) -> void:
	if not is_inside_tree():
		return
	var target_y := global_position.y
	var found := false
	var terrain_y := -9999.0
	var has_terrain_y := false
	var root_scene := get_tree().current_scene
	if not root_scene and get_parent():
		root_scene = get_parent().get_parent()
	var terrain := root_scene.get_node_or_null("Terrain3D") if root_scene else null
	if terrain and terrain.has_method("get_data") and terrain.get_data():
		var th: float = terrain.get_data().get_height(global_position)
		if not is_nan(th) and th > -100.0:
			terrain_y = th
			has_terrain_y = true

	if immediate and has_terrain_y:
		global_position.y = terrain_y
		return

	var world := get_world_3d()
	if world and world.direct_space_state:
		var from := Vector3(global_position.x, global_position.y + 0.9, global_position.z)
		var to := Vector3(global_position.x, global_position.y - 10.0, global_position.z)
		var query := PhysicsRayQueryParameters3D.create(from, to, 1)
		query.collide_with_areas = false
		var hit := world.direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_y: float = hit["position"].y
			var on_elevated := (global_position.x >= -190.0 and global_position.x <= -88.0 and global_position.z >= -102.0 and global_position.z <= 2.0) or (absf(global_position.x - 7.9) <= 7.0 and global_position.z >= 52.0 and global_position.z <= 82.0) or (global_position.x >= 76.0 and global_position.x <= 106.0 and absf(global_position.z - (-26.3)) <= 7.0)
			var standing_on_bridge := hit_y > terrain_y + 0.5 and hit_y <= global_position.y + 0.6
			if not has_terrain_y or hit_y <= terrain_y + 0.85 or on_elevated or standing_on_bridge:
				target_y = hit_y
				found = true
	if not found and has_terrain_y:
		target_y = terrain_y
		found = true
	if found:
		if immediate:
			global_position.y = target_y
		else:
			global_position.y = lerpf(global_position.y, target_y, clampf(_last_delta * 14.0, 0.0, 1.0))

func _setup_character_model() -> void:
	if _model_node and _model_node.has_meta("is_placeholder"):
		remove_child(_model_node)
		_model_node.free()
		_model_node = null

	if not _model_node:
		var model_path: String = MODEL_PATHS.get(npc_name, MODEL_PATHS.get(occupation, ""))
		if model_path != "" and ResourceLoader.exists(model_path):
			var packed = load(model_path) as PackedScene
			if packed:
				_model_node = packed.instantiate()
				_model_node.name = "CharacterModel"
				_model_node.rotation.y = PI
				add_child(_model_node)
		else:
			_create_placeholder_mannequin()

	if _model_node:
		_anim_player = _model_node.find_child("AnimationPlayer", true, false)
		if not _anim_player:
			_anim_player = AnimationPlayer.new()
			_anim_player.name = "AnimationPlayer"
			_model_node.add_child(_anim_player)
		if _anim_player:
			if ResourceLoader.exists("res://assets/animations/Universal_Animations_Library.res"):
				var lib = load("res://assets/animations/Universal_Animations_Library.res")
				if lib is AnimationLibrary:
					var default_lib = _anim_player.get_animation_library("") if _anim_player.has_animation_library("") else null
					if default_lib:
						for anim_name in lib.get_animation_list():
							if not default_lib.has_animation(anim_name):
								default_lib.add_animation(anim_name, lib.get_animation(anim_name))
					else:
						_anim_player.add_animation_library("", lib)
			for anim_name in ["Idle", "Walk", "Walk_Alt", "Run"]:
				if _anim_player.has_animation(anim_name):
					_anim_player.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
			for jump_anim in ["Jump", "Jump_Full_Short"]:
				if _anim_player.has_animation(jump_anim):
					_anim_player.get_animation(jump_anim).loop_mode = Animation.LOOP_NONE
			_anim_tree_ctrl = AnimTreeHelper.new()
			_anim_tree_ctrl.name = "AnimTreeCtrl"
			add_child(_anim_tree_ctrl)
			_anim_tree_ctrl.setup(_model_node, _anim_player)
		_configure_model_accessories()
		_apply_outfit_tint()

func play_jump(blend_time: float = 0.15) -> void:
	if _anim_tree_ctrl:
		_anim_tree_ctrl.start_state("Jump")
	elif _anim_player and _anim_player.has_animation("Jump"):
		_anim_player.play("Jump", blend_time)

func _apply_outfit_tint() -> void:
	if not _model_node:
		return
	var tint: Color = OUTFIT_TINTS.get(npc_id, Color.WHITE)
	if tint == Color.WHITE:
		return
	for mi in _model_node.find_children("*", "MeshInstance3D", true, false):
		if not (mi is MeshInstance3D) or not mi.mesh:
			continue
		for s_idx in range(mi.mesh.get_surface_count()):
			var base_mat: Material = mi.get_active_material(s_idx)
			if base_mat is StandardMaterial3D:
				var mname := base_mat.resource_name.to_lower()
				# Only tint clothes — never tint skin, eyes, hair, eyebrows, moustache, or metal
				if "skin" in mname or "eye" in mname or "hair" in mname or "eyebrow" in mname or "moustache" in mname or "metal" in mname or "gold" in mname or "earring" in mname:
					continue
				var dup := base_mat.duplicate() as StandardMaterial3D
				dup.albedo_color = dup.albedo_color * tint
				mi.set_surface_override_material(s_idx, dup)

func _create_placeholder_mannequin() -> void:
	var mannequin = Node3D.new()
	mannequin.name = "CharacterModel"
	mannequin.set_meta("is_placeholder", true)
	add_child(mannequin)
	_model_node = mannequin

	# Tunic body
	var body = MeshInstance3D.new()
	var cap = CapsuleMesh.new()
	cap.radius = 0.32
	cap.height = 1.4
	body.mesh = cap
	body.position = Vector3(0.0, 0.75, 0.0)
	var body_mat = StandardMaterial3D.new()
	var palette = ROLE_PALETTES.get(occupation, {})
	body_mat.albedo_color = palette.get("ring", Color(0.8, 0.7, 0.6))
	body_mat.roughness = 0.85
	body.material_override = body_mat
	mannequin.add_child(body)

	# Head
	var head = MeshInstance3D.new()
	var head_mesh = SphereMesh.new()
	head_mesh.radius = 0.22
	head_mesh.height = 0.44
	head.mesh = head_mesh
	head.position = Vector3(0.0, 1.55, 0.0)
	var head_mat = StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.92, 0.82, 0.72)
	head.material_override = head_mat
	mannequin.add_child(head)

func _configure_model_accessories() -> void:
	if not _model_node:
		return

	var char_key = npc_name if npc_name != "" else occupation
	match char_key:
		"Karan", "Blacksmith":
			_hide_slot_all("handslot_l")
			_hide_slot_all("handslot_r")
		"Aditya", "Farmer":
			_hide_slot_all("handslot_l")
			_hide_slot_all("handslot_r")
		"Omkar", "Merchant":
			_hide_slot_all("handslot_r")
			_hide_slot_items("handslot_l", ["Spellbook_open"])
		"Aishwarya", "Healer":
			_hide_slot_all("handslot_l")
			_hide_slot_all("handslot_r")
		"Prashant", "Arjun", "Vikram", "Rohan", "Village Guard":
			_hide_slot_items("handslot_r", ["2H_Sword"])
			_hide_slot_items("handslot_l", ["1H_Sword_Offhand", "Rectangle_Shield", "Round_Shield", "Spike_Shield"])

	# Hide floating unattached Sword mesh present in Guard.glb
	var floating_sword := _model_node.find_child("Sword", true, false)
	if floating_sword and floating_sword is Node3D:
		floating_sword.visible = false

func _hide_slot_all(slot_name: String) -> void:
	var slot = _model_node.find_child(slot_name, true, false)
	if slot:
		for c in slot.get_children():
			if c is Node3D:
				c.visible = false

func _hide_slot_items(slot_name: String, items_to_hide: Array) -> void:
	var slot = _model_node.find_child(slot_name, true, false)
	if slot:
		for c in slot.get_children():
			if c is Node3D and c.name in items_to_hide:
				c.visible = false

func _create_floating_badge() -> void:
	if _label_3d:
		return
	_label_3d = Label3D.new()
	_label_3d.name = "StatusBadge"
	_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_3d.no_depth_test = true
	_label_3d.render_priority = 10
	_label_3d.outline_render_priority = 9
	_label_3d.font_size = 20
	_label_3d.outline_size = 6
	_label_3d.outline_modulate = Color.BLACK
	_label_3d.line_spacing = 3.0
	_label_3d.position = Vector3(0.0, 2.35, 0.0)
	add_child(_label_3d)

	_speech_label = Label3D.new()
	_speech_label.name = "SpeechBubble"
	_speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_speech_label.no_depth_test = true
	_speech_label.render_priority = 12
	_speech_label.outline_render_priority = 11
	_speech_label.font_size = 22
	_speech_label.outline_size = 7
	_speech_label.outline_modulate = Color(0.05, 0.05, 0.08, 0.95)
	_speech_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_label.width = 280.0
	_speech_label.position = Vector3(0.0, 3.05, 0.0)
	_speech_label.visible = false
	add_child(_speech_label)

func show_speech(text: String, entry_id: int, category: String = "chat") -> void:
	if text == "" or entry_id == _last_speech_id:
		return
	_last_speech_id = entry_id
	if not _speech_label:
		return
	var col := Color(0.95, 0.97, 1.0)
	match category:
		"argument":
			col = Color(1.0, 0.45, 0.40)
		"gossip":
			col = Color(0.95, 0.75, 1.0)
		"refusal":
			col = Color(1.0, 0.60, 0.30)
		"trade":
			col = Color(0.55, 1.0, 0.60)
		"event":
			col = Color(1.0, 0.90, 0.40)
	_speech_label.modulate = col
	_speech_label.text = text
	_speech_label.visible = true
	_speech_timer = 4.5

func clear_speech() -> void:
	_last_speech_id = -1
	_speech_timer = 0.0
	if _speech_label:
		_speech_label.visible = false
		_speech_label.text = ""

func _create_collider() -> void:
	if has_node("ColliderBody"):
		return
	var body = StaticBody3D.new()
	body.name = "ColliderBody"
	body.collision_layer = 2
	body.collision_mask = 0

	var col = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape = CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 2.05
	col.shape = shape
	col.position = Vector3(0.0, 1.025, 0.0)

	body.add_child(col)
	add_child(body)

func _create_selection_ring() -> void:
	if _selection_ring:
		return
	_selection_ring = MeshInstance3D.new()
	_selection_ring.name = "SelectionRing"

	var ring_mesh = TorusMesh.new()
	ring_mesh.inner_radius = 0.65
	ring_mesh.outer_radius = 0.80
	ring_mesh.rings = 48
	ring_mesh.ring_segments = 16
	_selection_ring.mesh = ring_mesh
	_selection_ring.position = Vector3(0.0, 0.06, 0.0)

	var ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring_mat.albedo_color = Color(1.0, 0.85, 0.1, 0.95)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(1.0, 0.85, 0.1)
	ring_mat.emission_energy_multiplier = 2.5
	ring_mat.render_priority = 5

	_selection_ring.material_override = ring_mat
	_selection_ring.visible = false
	add_child(_selection_ring)

func _apply_role_styling() -> void:
	var palette = ROLE_PALETTES.get(occupation, {
		"outline": Color(0.8, 0.8, 0.8, 1.0),
		"modulate": Color.WHITE,
		"ring": Color(1.0, 0.85, 0.2, 0.95)
	})

	if _label_3d:
		_label_3d.outline_modulate = palette["outline"]
		_label_3d.modulate = palette["modulate"]

	if _selection_ring and _selection_ring.material_override:
		var mat = _selection_ring.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color = palette["ring"]
			mat.emission = Color(palette["ring"].r, palette["ring"].g, palette["ring"].b)

func _refresh_badge() -> void:
	if not _label_3d:
		return

	var act_name = current_activity.get("type", "Idle")
	var act_detail = current_activity.get("detail", "")
	var hunger_val = needs.get("hunger", 0.0)
	var energy_val = needs.get("energy", 100.0)
	var gold_val = wallet.get("formatted", "0g")

	var line1 = "%s — %s" % [npc_name, occupation]
	var line2 = "%s: %s" % [act_name, act_detail] if act_detail != "" else act_name
	var line3 = "Funds: %s | Hunger: %d%% | Energy: %d%%" % [gold_val, int(hunger_val), int(energy_val)]

	_label_3d.text = "%s\n%s\n%s" % [line1, line2, line3]

func get_nav_path() -> PackedVector3Array:
	if _nav_agent:
		return _nav_agent.get_current_navigation_path()
	return PackedVector3Array()
