@tool
extends EditorScript

## Select any Node3D(s) (props, buildings, markers) in the Godot Editor
## and press Ctrl+Shift+X (File -> Run) to snap them onto the terrain,
## Castle plinth, or Pier surface below. Supports Ctrl+Z Undo.

func _run() -> void:
	var sel := EditorInterface.get_selection().get_selected_nodes()
	if sel.is_empty():
		print("[SnapToGround] Nothing selected. Select one or more Node3D nodes first.")
		return

	var edited_root := EditorInterface.get_edited_scene_root()
	if not edited_root:
		print("[SnapToGround] No edited scene open.")
		return

	var terrain := edited_root.find_child("Terrain3D", true, false)
	var space := (edited_root as Node3D).get_world_3d().direct_space_state if edited_root is Node3D else null

	# Exclude colliders inside the selected nodes so they don't snap onto themselves
	var exclude: Array[RID] = []
	for n in sel:
		if n is Node:
			for sb in (n as Node).find_children("*", "StaticBody3D", true, false):
				if sb is StaticBody3D:
					exclude.append((sb as StaticBody3D).get_rid())

	var undo := EditorInterface.get_editor_undo_redo()
	undo.create_action("Snap Selected Nodes to Ground")
	var snapped_count := 0

	for n in sel:
		if not (n is Node3D):
			continue
		var node3d := n as Node3D
		var pos := node3d.global_position
		var th := pos.y
		var has_terrain := false
		if terrain and terrain.has_method("get_data") and terrain.get_data():
			var h: float = terrain.get_data().get_height(pos)
			if not is_nan(h) and h > -100.0:
				th = h
				has_terrain = true

		var target_y := th
		if space:
			var from := Vector3(pos.x, maxf(th, pos.y) + 8.0, pos.z)
			var to := Vector3(pos.x, (th if has_terrain else -15.0) - 4.0, pos.z)
			var q := PhysicsRayQueryParameters3D.create(from, to, 1, exclude)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var hy: float = hit["position"].y
				if not has_terrain or (hy > th + 0.15 and hy < th + 8.5):
					target_y = hy

		var old_pos := node3d.global_position
		var new_pos := Vector3(old_pos.x, target_y, old_pos.z)
		undo.add_do_property(node3d, "global_position", new_pos)
		undo.add_undo_property(node3d, "global_position", old_pos)
		snapped_count += 1

	undo.commit_action()
	print("[SnapToGround] Snapped %d node(s) to ground (Ctrl+Z to undo)." % snapped_count)
