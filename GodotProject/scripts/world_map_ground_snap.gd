@tool
extends Node3D
## Snaps all child world-map props onto the real Terrain3D / physics ground surface
## both at runtime AND directly inside the Godot editor when you check "snap_now_in_editor".

@export var snap_on_ready: bool = true
@export var snap_now_in_editor: bool = false:
	set(v):
		if v:
			_snap_all()
		snap_now_in_editor = false

func _ready() -> void:
	if not Engine.is_editor_hint() and snap_on_ready:
		call_deferred("_snap_all")

func _snap_all() -> void:
	var root := get_tree().edited_scene_root if Engine.is_editor_hint() else get_tree().current_scene
	if root == null:
		return
	var terrain := root.find_child("Terrain3D", true, false)
	var space := get_world_3d().direct_space_state if get_world_3d() else null
	for child in get_children():
		if not (child is Node3D):
			continue
		var p: Vector3 = (child as Node3D).global_position
		var y_hit: float = p.y
		var found: bool = false
		if terrain and terrain.has_method("get_height"):
			var h: float = terrain.call("get_height", p)
			if is_finite(h) and not is_nan(h):
				y_hit = h
				found = true
		if not found and space:
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 40.0, p.z), Vector3(p.x, -40.0, p.z))
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				y_hit = hit.position.y
				found = true
		if found:
			(child as Node3D).global_position.y = y_hit
