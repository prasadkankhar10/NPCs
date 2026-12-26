extends Node3D

@export var grass_mesh_scene: PackedScene = preload("res://Grass_Tuft.glb")
@export var transforms_bin_path: String = "res://grass_transforms.bin"
@export var grass_shader: Shader = preload("res://grass_wind.gdshader")
@export var max_draw_distance: float = 135.0

func _ready() -> void:
	var mesh := _extract_mesh(grass_mesh_scene)
	if mesh == null:
		push_error("GrassSpawner: Could not find Mesh inside Grass_Tuft.glb")
		return

	var file := FileAccess.open(transforms_bin_path, FileAccess.READ)
	if file == null:
		push_error("GrassSpawner: Could not open " + transforms_bin_path)
		return

	var count := file.get_32()
	if count <= 0:
		return

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count

	var rng := RandomNumberGenerator.new()
	rng.seed = 42

	for i in range(count):
		var gx := file.get_float()
		var gy := file.get_float()
		var gz := file.get_float()
		var rot_y := file.get_float()
		var scl := file.get_float()

		var inst_basis := Basis(Vector3.UP, rot_y).scaled(Vector3(scl, scl * rng.randf_range(0.85, 1.2), scl))
		mm.set_instance_transform(i, Transform3D(inst_basis, Vector3(gx, gy, gz)))

		# Subtle organic color variation per tuft
		var tint := rng.randf_range(0.82, 1.15)
		mm.set_instance_color(i, Color(tint * rng.randf_range(0.95, 1.05), tint, tint * rng.randf_range(0.90, 1.02), 1.0))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CityGrassMultiMesh"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = max_draw_distance
	mmi.visibility_range_end_margin = 10.0

	var mat := ShaderMaterial.new()
	mat.shader = grass_shader
	mmi.material_override = mat

	add_child(mmi)
	print("GrassSpawner: Spawned ", count, " animated grass tufts in 1 draw call.")

func _extract_mesh(scene: PackedScene) -> Mesh:
	if scene == null:
		return null
	var inst := scene.instantiate()
	var found: Mesh = _find_mesh_recursive(inst)
	inst.queue_free()
	return found

func _find_mesh_recursive(node: Node) -> Mesh:
	if node is MeshInstance3D and node.mesh != null:
		return node.mesh
	for c in node.get_children():
		var m := _find_mesh_recursive(c)
		if m != null:
			return m
	return null
