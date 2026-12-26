class_name CharacterAnimTree
extends Node

## Reusable AnimationTree StateMachine + BlendSpace1D for Player and NPCs.
## Smoothly blends Idle <-> Walk <-> Run and handles Jump / Talk / Interact states.

var anim_tree: AnimationTree
var state_machine: AnimationNodeStateMachinePlayback
var _current_blend: float = 0.0
var _anim_player: AnimationPlayer
var _action_a_node: AnimationNodeAnimation
var _action_b_node: AnimationNodeAnimation
var _use_action_b: bool = false
var _current_action_anim: String = ""

func setup(parent_node: Node, anim_player: AnimationPlayer) -> bool:
	if not anim_player or not is_instance_valid(anim_player):
		return false

	_anim_player = anim_player
	# Ensure loop modes are set properly before building tree
	for loop_name in ["Idle", "Walk", "Walk_Alt", "Walk_Formal", "Run", "Idle_Talking", "Sitting_Idle", "Sitting_Talking", "Fixing_Kneeling", "Idle_Torch", "Dance", "Sword_Idle", "Spell_Simple_Idle", "Push"]:
		if anim_player.has_animation(loop_name):
			anim_player.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
	for once_name in ["Jump", "Interact", "Roll", "PickUp_Table", "Sword_Attack", "Spell_Simple_Shoot", "Punch_Jab", "Sitting_Enter", "Sitting_Exit"]:
		if anim_player.has_animation(once_name):
			anim_player.get_animation(once_name).loop_mode = Animation.LOOP_NONE

	anim_tree = AnimationTree.new()
	anim_tree.name = "CharacterAnimationTree"
	parent_node.add_child(anim_tree)

	var sm = AnimationNodeStateMachine.new()

	# 1. Locomotion BlendSpace1D: 0.0 = Idle, 0.5 = Walk, 1.0 = Run
	var bs = AnimationNodeBlendSpace1D.new()
	bs.min_space = 0.0
	bs.max_space = 1.0
	bs.blend_mode = AnimationNodeBlendSpace1D.BLEND_MODE_INTERPOLATED

	var idle_node = AnimationNodeAnimation.new()
	idle_node.animation = "Idle" if anim_player.has_animation("Idle") else "Walk"
	bs.add_blend_point(idle_node, 0.0, -1, "idle")

	var walk_node = AnimationNodeAnimation.new()
	walk_node.animation = "Walk" if anim_player.has_animation("Walk") else idle_node.animation
	bs.add_blend_point(walk_node, 0.5, -1, "walk")

	var run_node = AnimationNodeAnimation.new()
	run_node.animation = "Run" if anim_player.has_animation("Run") else walk_node.animation
	bs.add_blend_point(run_node, 1.0, -1, "run")

	sm.add_node("Locomotion", bs, Vector2(200, 100))

	# 2. Jump state with live TimeScale
	var jump_bt = AnimationNodeBlendTree.new()
	var jump_anim = AnimationNodeAnimation.new()
	jump_anim.animation = "Jump" if anim_player.has_animation("Jump") else idle_node.animation
	var jump_ts = AnimationNodeTimeScale.new()
	jump_bt.add_node("JumpAnim", jump_anim, Vector2(0, 0))
	jump_bt.add_node("TimeScale", jump_ts, Vector2(220, 0))
	jump_bt.connect_node("TimeScale", 0, "JumpAnim")
	jump_bt.connect_node("output", 0, "TimeScale")
	sm.add_node("Jump", jump_bt, Vector2(460, 20))

	# 3. Talk state (for NPCs / dialogue)
	var talk_node = AnimationNodeAnimation.new()
	talk_node.animation = "Idle_Talking" if anim_player.has_animation("Idle_Talking") else idle_node.animation
	sm.add_node("Talk", talk_node, Vector2(460, 140))

	# 4. Interact state (trading / picking up / clinic)
	var interact_node = AnimationNodeAnimation.new()
	if anim_player.has_animation("Interact"):
		interact_node.animation = "Interact"
	elif anim_player.has_animation("PickUp_Table"):
		interact_node.animation = "PickUp_Table"
	else:
		interact_node.animation = idle_node.animation
	sm.add_node("Interact", interact_node, Vector2(460, 240))

	# 5. Kneel / Work state (farming / blacksmithing)
	var kneel_node = AnimationNodeAnimation.new()
	kneel_node.animation = "Fixing_Kneeling" if anim_player.has_animation("Fixing_Kneeling") else interact_node.animation
	sm.add_node("Kneel", kneel_node, Vector2(460, 340))

	# 6. Sit / Rest state (eating / resting / sleeping)
	var sit_node = AnimationNodeAnimation.new()
	sit_node.animation = "Sitting_Idle" if anim_player.has_animation("Sitting_Idle") else idle_node.animation
	sm.add_node("Sit", sit_node, Vector2(200, 340))

	# 7. Torch / Night Patrol state
	var torch_node = AnimationNodeAnimation.new()
	torch_node.animation = "Idle_Torch" if anim_player.has_animation("Idle_Torch") else idle_node.animation
	sm.add_node("Torch", torch_node, Vector2(200, 240))

	# 8. Ping-pong ActionA / ActionB slots for smooth 0.35s crossfade between varied clips
	_action_a_node = AnimationNodeAnimation.new()
	_action_a_node.animation = idle_node.animation
	sm.add_node("ActionA", _action_a_node, Vector2(680, 100))

	_action_b_node = AnimationNodeAnimation.new()
	_action_b_node.animation = idle_node.animation
	sm.add_node("ActionB", _action_b_node, Vector2(680, 220))

	# Transitions
	_add_transition(sm, "Start", "Locomotion", 0.0)
	_add_transition(sm, "Locomotion", "Jump", 0.08)
	_add_transition(sm, "Jump", "Locomotion", 0.15)
	_add_transition(sm, "Locomotion", "Talk", 0.2)
	_add_transition(sm, "Talk", "Locomotion", 0.2)
	_add_transition(sm, "Locomotion", "Interact", 0.2)
	_add_transition(sm, "Interact", "Locomotion", 0.2)
	_add_transition(sm, "Locomotion", "Kneel", 0.2)
	_add_transition(sm, "Kneel", "Locomotion", 0.2)
	_add_transition(sm, "Locomotion", "Sit", 0.2)
	_add_transition(sm, "Sit", "Locomotion", 0.2)
	_add_transition(sm, "Locomotion", "Torch", 0.2)
	_add_transition(sm, "Torch", "Locomotion", 0.2)
	_add_transition(sm, "Locomotion", "ActionA", 0.3)
	_add_transition(sm, "ActionA", "Locomotion", 0.25)
	_add_transition(sm, "Locomotion", "ActionB", 0.3)
	_add_transition(sm, "ActionB", "Locomotion", 0.25)
	_add_transition(sm, "ActionA", "ActionB", 0.35)
	_add_transition(sm, "ActionB", "ActionA", 0.35)

	anim_tree.tree_root = sm
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.active = true

	state_machine = anim_tree.get("parameters/playback")
	if state_machine:
		state_machine.start("Locomotion")
	return true

func _add_transition(sm: AnimationNodeStateMachine, from_s: String, to_s: String, xfade: float) -> void:
	var tr = AnimationNodeStateMachineTransition.new()
	tr.xfade_time = xfade
	sm.add_transition(from_s, to_s, tr)

func set_locomotion_blend(target_blend: float, delta: float, lerp_speed: float = 10.0) -> void:
	if not anim_tree:
		return
	_current_blend = lerpf(_current_blend, clampf(target_blend, 0.0, 1.0), clampf(delta * lerp_speed, 0.0, 1.0))
	anim_tree.set("parameters/Locomotion/blend_position", _current_blend)

func set_jump_speed(speed: float) -> void:
	if anim_tree:
		anim_tree.set("parameters/Jump/TimeScale/scale", speed)

func get_animation_length(anim_name: String) -> float:
	if _anim_player and _anim_player.has_animation(anim_name):
		return _anim_player.get_animation(anim_name).length
	return 0.0

func play_varied_animation(anim_name: String, force_restart: bool = false) -> bool:
	if not state_machine or not _anim_player or not _anim_player.has_animation(anim_name):
		return false
	var cur := str(state_machine.get_current_node())
	if not force_restart and anim_name == _current_action_anim and (cur == "ActionA" or cur == "ActionB"):
		return true
	_current_action_anim = anim_name
	_use_action_b = not _use_action_b
	if _use_action_b and _action_b_node:
		_action_b_node.animation = anim_name
		state_machine.travel("ActionB")
	elif _action_a_node:
		_action_a_node.animation = anim_name
		state_machine.travel("ActionA")
	return true

func travel_to(state_name: String) -> void:
	if state_machine and state_machine.get_current_node() != state_name:
		state_machine.travel(state_name)

func start_state(state_name: String) -> void:
	if state_machine:
		state_machine.start(state_name)

func get_current_state() -> String:
	if state_machine:
		return str(state_machine.get_current_node())
	return ""
