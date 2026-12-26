class_name ZonePlaceholder
extends Node3D

## Visual Hologram Building Placeholder for Living Realms
## Represents future 3D building plots with precise dimensions, doorways, corner pillars, and holographic billboards.

@export var zone_id: String = "building_plot"
@export var zone_title: String = "Building Plot"
@export var occupant_info: String = "Unassigned"
@export var dimensions: Vector3 = Vector3(6.0, 3.5, 6.0) # Width (X), Height (Y), Depth (Z)
@export var theme_color: Color = Color(0.9, 0.6, 0.2)
@export var door_side: String = "south" # "north", "south", "east", "west"
@export var interior_note: String = ""

var _mat_ghost: StandardMaterial3D
var _mat_pillar: StandardMaterial3D
var _mat_slab: StandardMaterial3D
var _mat_door: StandardMaterial3D
var _mat_roof_rafter: StandardMaterial3D

func _ready() -> void:
	_init_materials()
	build_visual_placeholder()

func _init_materials() -> void:
	# Translucent glowing ghost volume
	_mat_ghost = StandardMaterial3D.new()
	_mat_ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_ghost.albedo_color = Color(theme_color.r, theme_color.g, theme_color.b, 0.32)
	_mat_ghost.roughness = 0.3
	_mat_ghost.emission_enabled = true
	_mat_ghost.emission = theme_color
	_mat_ghost.emission_energy_multiplier = 0.4
	_mat_ghost.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Structural corner pillars
	_mat_pillar = StandardMaterial3D.new()
	_mat_pillar.albedo_color = Color(0.28, 0.22, 0.18)
	_mat_pillar.roughness = 0.7

	# Stone foundation slab
	_mat_slab = StandardMaterial3D.new()
	_mat_slab.albedo_color = Color(0.35, 0.34, 0.32)
	_mat_slab.roughness = 0.9

	# Glowing Doorway / Entrance Indicator
	_mat_door = StandardMaterial3D.new()
	_mat_door.albedo_color = Color(0.2, 0.9, 0.4, 0.8)
	_mat_door.emission_enabled = true
	_mat_door.emission = Color(0.2, 1.0, 0.5)
	_mat_door.emission_energy_multiplier = 1.2

	# Roof wireframe / rafters
	_mat_roof_rafter = StandardMaterial3D.new()
	_mat_roof_rafter.albedo_color = Color(0.85, 0.75, 0.55)
	_mat_roof_rafter.roughness = 0.8

func build_visual_placeholder() -> void:
	for child in get_children():
		child.queue_free()

	var w = dimensions.x
	var h = dimensions.y
	var d = dimensions.z

	# 1. Foundation Slab (Elevated 0.15m above ground, slightly wider than building)
	var slab = MeshInstance3D.new()
	var slab_mesh = BoxMesh.new()
	slab_mesh.size = Vector3(w + 0.8, 0.18, d + 0.8)
	slab.mesh = slab_mesh
	slab.position = Vector3(0.0, 0.09, 0.0)
	slab.material_override = _mat_slab
	slab.name = "FoundationSlab"
	add_child(slab)

	# 2. Main Ghost Volume (Semi-transparent stylized building volume)
	var ghost = MeshInstance3D.new()
	var ghost_mesh = BoxMesh.new()
	ghost_mesh.size = Vector3(w, h, d)
	ghost.mesh = ghost_mesh
	ghost.position = Vector3(0.0, 0.18 + (h * 0.5), 0.0)
	ghost.material_override = _mat_ghost
	ghost.name = "GhostVolume"
	add_child(ghost)

	# 3. Four Corner Wooden/Stone Support Pillars
	var pillar_thick = 0.35
	var half_w = (w * 0.5) - (pillar_thick * 0.5)
	var half_d = (d * 0.5) - (pillar_thick * 0.5)
	var corner_offsets = [
		Vector3(-half_w, 0, -half_d),
		Vector3(half_w, 0, -half_d),
		Vector3(-half_w, 0, half_d),
		Vector3(half_w, 0, half_d)
	]

	for i in range(corner_offsets.size()):
		var pillar = MeshInstance3D.new()
		var p_mesh = BoxMesh.new()
		p_mesh.size = Vector3(pillar_thick, h, pillar_thick)
		pillar.mesh = p_mesh
		pillar.position = corner_offsets[i] + Vector3(0.0, 0.18 + (h * 0.5), 0.0)
		pillar.material_override = _mat_pillar
		pillar.name = "Pillar_%d" % i
		add_child(pillar)

	# 4. Pitched Roof Silhouette Guide Rafters
	_build_roof_silhouette(w, h, d)

	# 5. Doorway / Entrance Indicator (Archway & glowing threshold)
	_build_entrance_marker(w, h, d)

	# 6. Floating 3D Holographic Info Billboard
	_build_holographic_label(w, h, d)

func _build_roof_silhouette(w: float, h: float, d: float) -> void:
	var roof_peak_h = h * 0.45
	var apex_y = 0.18 + h + roof_peak_h

	# Ridge beam along roof length
	var ridge = MeshInstance3D.new()
	var r_mesh = BoxMesh.new()
	r_mesh.size = Vector3(w + 0.4, 0.16, 0.16)
	ridge.mesh = r_mesh
	ridge.position = Vector3(0.0, apex_y, 0.0)
	ridge.material_override = _mat_roof_rafter
	add_child(ridge)

	# Front & Back triangular gable outlines
	for side in [-1.0, 1.0]:
		var z_pos = (d * 0.5) * side
		# Left slope
		var slope_left = MeshInstance3D.new()
		var sl_mesh = BoxMesh.new()
		var slope_len = sqrt(pow(w * 0.5, 2) + pow(roof_peak_h, 2))
		sl_mesh.size = Vector3(slope_len, 0.12, 0.12)
		slope_left.mesh = sl_mesh
		slope_left.position = Vector3(-w * 0.25, 0.18 + h + (roof_peak_h * 0.5), z_pos)
		slope_left.rotation.z = atan2(roof_peak_h, w * 0.5)
		slope_left.material_override = _mat_roof_rafter
		add_child(slope_left)

		# Right slope
		var slope_right = MeshInstance3D.new()
		var sr_mesh = BoxMesh.new()
		slope_right.mesh = sl_mesh
		slope_right.position = Vector3(w * 0.25, 0.18 + h + (roof_peak_h * 0.5), z_pos)
		slope_right.rotation.z = -atan2(roof_peak_h, w * 0.5)
		slope_right.material_override = _mat_roof_rafter
		add_child(slope_right)

func _build_entrance_marker(w: float, _h: float, d: float) -> void:
	var door_w = 1.3
	var door_h = 2.3
	var door_pos = Vector3.ZERO
	var rot_y = 0.0

	match door_side.to_lower():
		"south":
			door_pos = Vector3(0.0, 0.18, d * 0.5)
			rot_y = 0.0
		"north":
			door_pos = Vector3(0.0, 0.18, -d * 0.5)
			rot_y = PI
		"east":
			door_pos = Vector3(w * 0.5, 0.18, 0.0)
			rot_y = -PI * 0.5
		"west":
			door_pos = Vector3(-w * 0.5, 0.18, 0.0)
			rot_y = PI * 0.5

	# Glowing Threshold / Welcome Mat
	var mat = MeshInstance3D.new()
	var mat_mesh = BoxMesh.new()
	mat_mesh.size = Vector3(door_w + 0.4, 0.05, 1.0)
	mat.mesh = mat_mesh
	mat.position = door_pos + Vector3(0.0, 0.02, 0.0)
	mat.rotation.y = rot_y
	mat.material_override = _mat_door
	add_child(mat)

	# Doorframe Arch
	var frame = Node3D.new()
	frame.position = door_pos
	frame.rotation.y = rot_y
	add_child(frame)

	# Left jamb
	var left_jamb = MeshInstance3D.new()
	var j_mesh = BoxMesh.new()
	j_mesh.size = Vector3(0.12, door_h, 0.12)
	left_jamb.mesh = j_mesh
	left_jamb.position = Vector3(-door_w * 0.5, door_h * 0.5, 0.0)
	left_jamb.material_override = _mat_pillar
	frame.add_child(left_jamb)

	# Right jamb
	var right_jamb = MeshInstance3D.new()
	right_jamb.mesh = j_mesh
	right_jamb.position = Vector3(door_w * 0.5, door_h * 0.5, 0.0)
	right_jamb.material_override = _mat_pillar
	frame.add_child(right_jamb)

	# Lintel
	var lintel = MeshInstance3D.new()
	var l_mesh = BoxMesh.new()
	l_mesh.size = Vector3(door_w + 0.24, 0.15, 0.12)
	lintel.mesh = l_mesh
	lintel.position = Vector3(0.0, door_h, 0.0)
	lintel.material_override = _mat_pillar
	frame.add_child(lintel)

	# "ENTRANCE" 3D Label
	var ent_lbl = Label3D.new()
	ent_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ent_lbl.text = "▼ ENTRANCE"
	ent_lbl.font_size = 20
	ent_lbl.outline_size = 5
	ent_lbl.outline_modulate = Color.BLACK
	ent_lbl.modulate = Color(0.3, 1.0, 0.5)
	ent_lbl.position = door_pos + Vector3(0.0, door_h + 0.5, 0.0)
	add_child(ent_lbl)

func _build_holographic_label(w: float, h: float, d: float) -> void:
	var label_y = 0.18 + h + (h * 0.45) + 1.2

	var billboard = Label3D.new()
	billboard.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	billboard.no_depth_test = false
	billboard.font_size = 26
	billboard.outline_size = 7
	billboard.outline_modulate = Color(0.05, 0.05, 0.05, 0.9)
	billboard.modulate = Color(1.0, 0.95, 0.8)

	var txt = "✦ %s ✦\n" % zone_title.to_upper()
	txt += "Occupant: %s\n" % occupant_info
	txt += "Target: (%d, %d, %d) | Size: %.1fm × %.1fm × %.1fm" % [
		int(global_position.x), int(global_position.y), int(global_position.z),
		w, d, h
	]
	if not interior_note.is_empty():
		txt += "\nLayout: %s" % interior_note

	billboard.text = txt
	billboard.position = Vector3(0.0, label_y, 0.0)
	billboard.name = "InfoBillboard"
	add_child(billboard)
