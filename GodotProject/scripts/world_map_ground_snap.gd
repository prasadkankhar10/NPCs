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
	if not is_inside_tree() or get_tree() == null:
		return
	var root: Node = get_tree().edited_scene_root if Engine.is_editor_hint() else get_tree().current_scene
	if root == null:
		root = owner if owner != null else get_tree().root
	if root == null:
		return
	var terrain := root.find_child("Terrain3D", true, false)
	var t_data = terrain.get_data() if (terrain and terrain.has_method("get_data")) else null
	var space := get_world_3d().direct_space_state if get_world_3d() else null

	var exclude_rids: Array[RID] = []
	for sb in find_children("*", "StaticBody3D", true, false):
		if sb is StaticBody3D:
			var rid: RID = (sb as StaticBody3D).get_rid()
			if rid.is_valid():
				exclude_rids.append(rid)

	for child in get_children():
		if not (child is Node3D):
			continue
		var child_node := child as Node3D
		var p: Vector3 = child_node.global_position
		var th: float = NAN
		var has_terrain: bool = false
		if t_data:
			var h: float = float(t_data.get_height(p))
			if is_finite(h) and not is_nan(h) and h > -100.0:
				th = h
				has_terrain = true

		var y_hit: float = p.y
		var found: bool = has_terrain
		if has_terrain:
			y_hit = th

		if space:
			var from_y: float = maxf(th, p.y) + 8.0 if has_terrain else maxf(p.y, 0.0) + 40.0
			var to_y: float = th - 4.0 if has_terrain else minf(p.y, 0.0) - 40.0
			var q := PhysicsRayQueryParameters3D.create(
				Vector3(p.x, from_y, p.z),
				Vector3(p.x, to_y, p.z),
				1,
				exclude_rids
			)
			var hit: Dictionary = space.intersect_ray(q)
			if not hit.is_empty():
				var hy: float = float((hit["position"] as Vector3).y)
				var hny: float = float((hit["normal"] as Vector3).y)
				if is_finite(hy) and not is_nan(hy) and hny >= 0.75:
					if not has_terrain:
						y_hit = hy
						found = true
					elif hy > th + 0.12 and hy < th + 8.5:
						y_hit = hy
						found = true

		if found:
			child_node.global_position.y = y_hit
