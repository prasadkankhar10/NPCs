extends Node3D
## Runtime Collision Visualizer — renders all CollisionShape3D colliders in-game
## with a single-click HUD button or F4 toggle.

var _is_built: bool = false
var _vis_enabled: bool = false
var _static_group: Node3D
var _dynamic_entries: Array[Dictionary] = []

var _mat_static_wire: StandardMaterial3D
var _mat_stair_wire: StandardMaterial3D
var _mat_stair_fill: StandardMaterial3D
var _mat_actor: StandardMaterial3D

func _ready() -> void:
	visible = false
	_init_materials()

func _init_materials() -> void:
	_mat_static_wire = StandardMaterial3D.new()
	_mat_static_wire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_static_wire.albedo_color = Color(1.0, 0.38, 0.15, 0.85)
	_mat_static_wire.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_static_wire.no_depth_test = false

	_mat_stair_wire = StandardMaterial3D.new()
	_mat_stair_wire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_stair_wire.albedo_color = Color(0.1, 1.0, 0.65, 1.0)
	_mat_stair_wire.no_depth_test = false

	_mat_stair_fill = StandardMaterial3D.new()
	_mat_stair_fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_stair_fill.albedo_color = Color(0.1, 1.0, 0.65, 0.28)
	_mat_stair_fill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_stair_fill.cull_mode = BaseMaterial3D.CULL_DISABLED

	_mat_actor = StandardMaterial3D.new()
	_mat_actor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_actor.albedo_color = Color(1.0, 0.92, 0.15, 0.25)
	_mat_actor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_actor.cull_mode = BaseMaterial3D.CULL_DISABLED

func toggle() -> bool:
	_vis_enabled = not _vis_enabled
	if _vis_enabled and not _is_built:
		_build_visuals()
	visible = _vis_enabled
	set_process(_vis_enabled)
	return _vis_enabled

func is_enabled() -> bool:
	return _vis_enabled

func _process(_delta: float) -> void:
	if not _vis_enabled:
		return
	for entry in _dynamic_entries:
		var cs: CollisionShape3D = entry["cs"]
		var mi: MeshInstance3D = entry["mi"]
		if is_instance_valid(cs) and is_instance_valid(mi):
			mi.global_transform = cs.global_transform
			mi.visible = cs.is_visible_in_tree() and not cs.disabled

func _build_visuals() -> void:
	_is_built = true
	_static_group = Node3D.new()
	_static_group.name = "StaticColliders"
	add_child(_static_group)

	var static_line_verts := PackedVector3Array()
	var stair_line_verts := PackedVector3Array()
	var stair_tri_verts := PackedVector3Array()

	var root_node := get_tree().current_scene
	if not root_node:
		root_node = get_parent()
	if not root_node:
		return

	var all_shapes := root_node.find_children("*", "CollisionShape3D", true, false)
	for node in all_shapes:
		var cs := node as CollisionShape3D
		if not cs or cs.disabled or not cs.shape:
			continue
		if cs.get_parent() and cs.get_parent().name == "Ground":
			continue

		var is_dynamic := false
		var p: Node = cs.get_parent()
		while p and p != root_node:
			if p is CharacterBody3D or p is RigidBody3D:
				is_dynamic = true
				break
			p = p.get_parent()

		if is_dynamic:
			var dyn_mesh := _shape_to_mesh(cs.shape)
			if dyn_mesh:
				var mi := MeshInstance3D.new()
				mi.mesh = dyn_mesh
				mi.material_override = _mat_actor
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mi)
				mi.global_transform = cs.global_transform
				_dynamic_entries.append({"cs": cs, "mi": mi})
			continue

		var is_stair := ("stair" in cs.name.to_lower()) or (cs.get_parent() and "stair" in cs.get_parent().name.to_lower()) or (cs.get_parent() and cs.get_parent().get_parent() and "stair" in cs.get_parent().get_parent().name.to_lower())
		var xf := cs.global_transform

		if cs.shape is ConcavePolygonShape3D:
			var faces: PackedVector3Array = (cs.shape as ConcavePolygonShape3D).get_faces()
			var target_lines := stair_line_verts if is_stair else static_line_verts
			# Subsample very dense non-stair meshes slightly only if huge; keep all stair faces
			var step := 3
			var i := 0
			while i + 2 < faces.size():
				var a := xf * faces[i]
				var b := xf * faces[i + 1]
				var c := xf * faces[i + 2]
				target_lines.append(a); target_lines.append(b)
				target_lines.append(b); target_lines.append(c)
				target_lines.append(c); target_lines.append(a)
				if is_stair:
					stair_tri_verts.append(a)
					stair_tri_verts.append(b)
					stair_tri_verts.append(c)
				i += step
		elif cs.shape is BoxShape3D:
			var ext := (cs.shape as BoxShape3D).size * 0.5
			var corners := [
				Vector3(-ext.x, -ext.y, -ext.z), Vector3(ext.x, -ext.y, -ext.z),
				Vector3(ext.x, -ext.y, ext.z), Vector3(-ext.x, -ext.y, ext.z),
				Vector3(-ext.x, ext.y, -ext.z), Vector3(ext.x, ext.y, -ext.z),
				Vector3(ext.x, ext.y, ext.z), Vector3(-ext.x, ext.y, ext.z),
			]
			var edges := [[0,1],[1,2],[2,3],[3,0],[4,5],[5,6],[6,7],[7,4],[0,4],[1,5],[2,6],[3,7]]
			var target_lines := stair_line_verts if is_stair else static_line_verts
			for e in edges:
				target_lines.append(xf * corners[e[0]])
				target_lines.append(xf * corners[e[1]])
		else:
			var sm := _shape_to_mesh(cs.shape)
			if sm:
				var mi := MeshInstance3D.new()
				mi.mesh = sm
				mi.material_override = _mat_stair_fill if is_stair else _mat_static_wire
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_static_group.add_child(mi)
				mi.global_transform = xf

	if static_line_verts.size() > 0:
		_add_batched_mesh(static_line_verts, Mesh.PRIMITIVE_LINES, _mat_static_wire, "BatchedStaticLines")
	if stair_line_verts.size() > 0:
		_add_batched_mesh(stair_line_verts, Mesh.PRIMITIVE_LINES, _mat_stair_wire, "BatchedStairLines")
	if stair_tri_verts.size() > 0:
		_add_batched_mesh(stair_tri_verts, Mesh.PRIMITIVE_TRIANGLES, _mat_stair_fill, "BatchedStairFill")

func _add_batched_mesh(verts: PackedVector3Array, prim: Mesh.PrimitiveType, mat: Material, node_name: String) -> void:
	var am := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	am.add_surface_from_arrays(prim, arrays)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = am
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_static_group.add_child(mi)

func _shape_to_mesh(shape: Shape3D) -> Mesh:
	if shape is BoxShape3D:
		var bm := BoxMesh.new()
		bm.size = (shape as BoxShape3D).size
		return bm
	elif shape is CapsuleShape3D:
		var cm := CapsuleMesh.new()
		cm.radius = (shape as CapsuleShape3D).radius
		cm.height = (shape as CapsuleShape3D).height
		return cm
	elif shape is SphereShape3D:
		var sm := SphereMesh.new()
		sm.radius = (shape as SphereShape3D).radius
		sm.height = (shape as SphereShape3D).radius * 2.0
		return sm
	elif shape is CylinderShape3D:
		var cym := CylinderMesh.new()
		cym.top_radius = (shape as CylinderShape3D).radius
		cym.bottom_radius = (shape as CylinderShape3D).radius
		cym.height = (shape as CylinderShape3D).height
		return cym
	elif shape is ConvexPolygonShape3D:
		return shape.get_debug_mesh()
	return null
