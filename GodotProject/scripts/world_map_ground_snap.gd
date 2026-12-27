extends Node3D
## Snaps all child world-map props onto the real Terrain3D / physics ground surface on startup
## so nothing ever floats or sinks on slopes, farms, or forest edges.

@export var snap_on_ready: bool = true

func _ready() -> void:
	if snap_on_ready:
		call_deferred("_snap_all")

func _snap_all() -> void:
	var space := get_world_3d().direct_space_state if get_world_3d() else null
	if space == null:
		return
	var terrain := get_tree().current_scene.find_child("Terrain3D", true, false) if get_tree().current_scene else null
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
		if not found:
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 40.0, p.z), Vector3(p.x, -40.0, p.z))
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				y_hit = hit.position.y
				found = true
		if found:
			(child as Node3D).global_position.y = y_hit
