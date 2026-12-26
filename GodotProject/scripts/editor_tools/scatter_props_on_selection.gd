@tool
extends EditorScript

## Select any Node3D anchor in the Godot 3D viewport and press Ctrl+Shift+X
## (File -> Run) to scatter natural props around it, snapped to ground.

const SCATTER_POOL := [
	"res://assets/props/fantasy_megakit/Barrel.gltf",
	"res://assets/props/fantasy_megakit/Crate_Wooden.gltf",
	"res://assets/props/fantasy_megakit/Bag.gltf",
	"res://assets/props/fantasy_megakit/FarmCrate_Empty.gltf",
	"res://assets/props/fantasy_megakit/Bucket_Wooden_1.gltf",
	"res://assets/props/medieval_village/Hay.glb",
]

func _run() -> void:
	var sel := EditorInterface.get_selection().get_selected_nodes()
	if sel.is_empty() or not (sel[0] is Node3D):
		print("[ScatterProps] Select a Node3D anchor in the 3D viewport first.")
		return

	var anchor := sel[0] as Node3D
	var edited_root := EditorInterface.get_edited_scene_root()
	if not edited_root:
		return
	var gp := edited_root.get_node_or_null("GameplayProps")
	if not gp:
		gp = edited_root

	var terrain := edited_root.find_child("Terrain3D", true, false)
	var space := (edited_root as Node3D).get_world_3d().direct_space_state
	var undo := EditorInterface.get_editor_undo_redo()
	undo.create_action("Scatter Props Around Selection")

	var spawned := 0
	var center := anchor.global_position
	for i in range(8):
		var angle := randf() * TAU
		var dist := randf_range(2.2, 6.0)
		var p := Vector3(center.x + cos(angle) * dist, center.y, center.z + sin(angle) * dist)

		var th := p.y
		if terrain and terrain.has_method("get_data") and terrain.get_data():
			var h: float = terrain.get_data().get_height(p)
			if not is_nan(h) and h > -100.0:
				th = h

		# Skip steep slopes or buildings overhead
		var q_roof := PhysicsRayQueryParameters3D.create(Vector3(p.x, th + 10.0, p.z), Vector3(p.x, th + 0.35, p.z), 1)
		if not space.intersect_ray(q_roof).is_empty():
			continue

		var path: String = SCATTER_POOL[randi() % SCATTER_POOL.size()]
		var packed := load(path) as PackedScene
		if not packed:
			continue
		var inst := packed.instantiate() as Node3D
		if not inst:
			continue
		inst.name = "%s_%d" % [path.get_file().get_basename(), randi() % 9000 + 1000]
		inst.position = Vector3(p.x, th, p.z)
		inst.rotation_degrees.y = randf_range(0.0, 360.0)
		var sc := randf_range(0.92, 1.08)
		inst.scale = Vector3(sc, sc, sc)

		undo.add_do_method(gp, "add_child", inst)
		undo.add_do_property(inst, "owner", edited_root)
		undo.add_undo_method(gp, "remove_child", inst)
		spawned += 1

	undo.commit_action()
	print("[ScatterProps] Scattered %d props around %s (Ctrl+Z to undo)." % [spawned, anchor.name])
