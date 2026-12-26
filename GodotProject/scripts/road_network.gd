class_name RoadNetwork
extends Node3D

## Scalable Medieval Road Network Generator for Living Realms
## Generates clean paved road ribbons, stone curbs, street lanterns, and junction roundabouts.
## Can be scaled or extended dynamically in code or via exported road definitions.

enum RoadType {
	MAIN_COBBLESTONE,  # 4.0m wide main village thoroughfare
	SECONDARY_DIRT,    # 2.8m wide neighborhood alley / packed earth
	NARROW_TRAIL,      # 1.6m wide garden / farm trail
	EXPANSION_STUB     # Dashed/highlighted road marker pointing to future village expansions
}

# Default Village Road Network Graph
# Each segment defines: start point, end point, width, type, and whether it has street lanterns.
const DEFAULT_ROADS: Array[Dictionary] = [
	# --- CENTRAL ARTERIES (Origin: Town Square [0, 0, 0]) ---
	{
		"id": "square_to_blacksmith",
		"from": Vector3(0.0, 0.0, 0.0),
		"to": Vector3(-18.0, 0.0, 8.0),
		"type": RoadType.MAIN_COBBLESTONE,
		"width": 3.8,
		"lanterns": true,
		"label": "West Forge Way"
	},
	{
		"id": "blacksmith_to_residence",
		"from": Vector3(-18.0, 0.0, 8.0),
		"to": Vector3(-22.0, 0.0, 8.0),
		"type": RoadType.SECONDARY_DIRT,
		"width": 2.2,
		"lanterns": false,
		"label": "Smith's Quarters Alley"
	},
	{
		"id": "forge_to_forest_trail",
		"from": Vector3(-18.0, 0.0, 8.0),
		"to": Vector3(-35.0, 0.0, -30.0),
		"type": RoadType.NARROW_TRAIL,
		"width": 1.8,
		"lanterns": false,
		"label": "Forest Trail"
	},
	{
		"id": "square_to_market",
		"from": Vector3(0.0, 0.0, 0.0),
		"to": Vector3(14.0, 0.0, 5.0),
		"type": RoadType.MAIN_COBBLESTONE,
		"width": 4.2,
		"lanterns": true,
		"label": "Grand Bazaar Avenue"
	},
	{
		"id": "market_to_merchant_house",
		"from": Vector3(14.0, 0.0, 5.0),
		"to": Vector3(14.0, 0.0, 8.0),
		"type": RoadType.SECONDARY_DIRT,
		"width": 2.4,
		"lanterns": false,
		"label": "Merchant Court"
	},
	{
		"id": "market_to_farmhouse",
		"from": Vector3(14.0, 0.0, 5.0),
		"to": Vector3(18.0, 0.0, -16.0),
		"type": RoadType.SECONDARY_DIRT,
		"width": 3.0,
		"lanterns": true,
		"label": "Harvesters' Road"
	},
	{
		"id": "farmhouse_to_fields",
		"from": Vector3(18.0, 0.0, -16.0),
		"to": Vector3(25.0, 0.0, -20.0),
		"type": RoadType.NARROW_TRAIL,
		"width": 2.2,
		"lanterns": false,
		"label": "Field Furrow Trail"
	},
	{
		"id": "square_to_healer",
		"from": Vector3(0.0, 0.0, 0.0),
		"to": Vector3(-12.0, 0.0, -15.0),
		"type": RoadType.MAIN_COBBLESTONE,
		"width": 3.4,
		"lanterns": true,
		"label": "Healing Lane"
	},
	{
		"id": "healer_to_cottage",
		"from": Vector3(-12.0, 0.0, -15.0),
		"to": Vector3(-12.0, 0.0, -19.0),
		"type": RoadType.SECONDARY_DIRT,
		"width": 2.0,
		"lanterns": false,
		"label": "Herb Garden Walk"
	},
	{
		"id": "square_to_barracks",
		"from": Vector3(0.0, 0.0, 0.0),
		"to": Vector3(0.0, 0.0, 25.0),
		"type": RoadType.MAIN_COBBLESTONE,
		"width": 4.5,
		"lanterns": true,
		"label": "Royal Guard Way"
	},
	{
		"id": "barracks_to_watchtower",
		"from": Vector3(0.0, 0.0, 25.0),
		"to": Vector3(3.0, 0.0, 27.0),
		"type": RoadType.SECONDARY_DIRT,
		"width": 2.4,
		"lanterns": true,
		"label": "Tower Ramp"
	},
	{
		"id": "barracks_to_residence",
		"from": Vector3(0.0, 0.0, 25.0),
		"to": Vector3(-4.0, 0.0, 25.0),
		"type": RoadType.SECONDARY_DIRT,
		"width": 2.0,
		"lanterns": false,
		"label": "Guard Quarters Lane"
	},
	{
		"id": "square_to_tavern",
		"from": Vector3(0.0, 0.0, 0.0),
		"to": Vector3(10.0, 0.0, 18.0),
		"type": RoadType.MAIN_COBBLESTONE,
		"width": 3.6,
		"lanterns": true,
		"label": "Tavern Walk"
	},
	{
		"id": "market_to_tavern_crossroad",
		"from": Vector3(14.0, 0.0, 5.0),
		"to": Vector3(10.0, 0.0, 18.0),
		"type": RoadType.SECONDARY_DIRT,
		"width": 2.6,
		"lanterns": false,
		"label": "East Market-Tavern Connector"
	},

	# --- SCALABLE FUTURE EXPANSION STUBS ---
	{
		"id": "expansion_north_gate",
		"from": Vector3(0.0, 0.0, -18.0),
		"to": Vector3(0.0, 0.0, -45.0),
		"type": RoadType.EXPANSION_STUB,
		"width": 4.0,
		"lanterns": true,
		"label": "--> North Highway (To Capital / Future Expansion)"
	},
	{
		"id": "expansion_east_farms",
		"from": Vector3(25.0, 0.0, -20.0),
		"to": Vector3(50.0, 0.0, -25.0),
		"type": RoadType.EXPANSION_STUB,
		"width": 2.8,
		"lanterns": false,
		"label": "--> East Valley Fields (Future Expansion)"
	},
	{
		"id": "expansion_south_pass",
		"from": Vector3(0.0, 0.0, 25.0),
		"to": Vector3(0.0, 0.0, 50.0),
		"type": RoadType.EXPANSION_STUB,
		"width": 4.0,
		"lanterns": true,
		"label": "--> Southern Mountain Pass (Future Expansion)"
	}
]

# Materials cache
var _mat_cobblestone: StandardMaterial3D
var _mat_dirt: StandardMaterial3D
var _mat_trail: StandardMaterial3D
var _mat_curb: StandardMaterial3D
var _mat_expansion: StandardMaterial3D
var _mat_lantern_post: StandardMaterial3D
var _mat_lantern_glow: StandardMaterial3D

func _ready() -> void:
	_init_materials()
	build_road_network()

func _init_materials() -> void:
	# Main Cobblestone: Warm sandstone tone with subtle roughness
	_mat_cobblestone = StandardMaterial3D.new()
	_mat_cobblestone.albedo_color = Color(0.62, 0.58, 0.50)
	_mat_cobblestone.roughness = 0.9

	# Secondary Dirt: Rich packed earth
	_mat_dirt = StandardMaterial3D.new()
	_mat_dirt.albedo_color = Color(0.50, 0.40, 0.30)
	_mat_dirt.roughness = 0.95

	# Narrow Trail: Sandy path
	_mat_trail = StandardMaterial3D.new()
	_mat_trail.albedo_color = Color(0.58, 0.48, 0.36)
	_mat_trail.roughness = 0.98

	# Raised Curbs: Weathered border stones
	_mat_curb = StandardMaterial3D.new()
	_mat_curb.albedo_color = Color(0.42, 0.40, 0.38)
	_mat_curb.roughness = 0.85

	# Expansion Stub: Glowing ethereal path with striped marker
	_mat_expansion = StandardMaterial3D.new()
	_mat_expansion.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_expansion.albedo_color = Color(0.3, 0.8, 1.0, 0.45)
	_mat_expansion.emission_enabled = true
	_mat_expansion.emission = Color(0.2, 0.6, 0.9)
	_mat_expansion.emission_energy_multiplier = 0.8

	# Street Lantern Posts
	_mat_lantern_post = StandardMaterial3D.new()
	_mat_lantern_post.albedo_color = Color(0.25, 0.22, 0.20)
	_mat_lantern_post.metallic = 0.6
	_mat_lantern_post.roughness = 0.4

	_mat_lantern_glow = StandardMaterial3D.new()
	_mat_lantern_glow.albedo_color = Color(1.0, 0.85, 0.45)
	_mat_lantern_glow.emission_enabled = true
	_mat_lantern_glow.emission = Color(1.0, 0.75, 0.25)
	_mat_lantern_glow.emission_energy_multiplier = 2.5

## Builds all road segments and junction plazas
func build_road_network(road_list: Array[Dictionary] = DEFAULT_ROADS) -> void:
	# Clear previous geometry
	for child in get_children():
		child.queue_free()

	# 1. Build Central Town Square Plaza
	_build_junction_plaza(Vector3.ZERO, 9.0, _mat_cobblestone, "Town Square Plaza")

	# 2. Build Market Plaza Junction
	_build_junction_plaza(Vector3(14.0, 0.0, 5.0), 6.5, _mat_cobblestone, "Bazaar Plaza")

	# 3. Build Barracks Muster Ground
	_build_junction_plaza(Vector3(0.0, 0.0, 25.0), 5.5, _mat_cobblestone, "Guard Outpost Courtyard")

	# 4. Generate All Road Ribbons & Curbs
	for road_data in road_list:
		_create_road_segment(road_data)

## Programmatic API: Add a new custom road segment at runtime or in tool mode
func add_road_connection(id: String, from_pos: Vector3, to_pos: Vector3, width: float = 3.0, road_type: int = RoadType.MAIN_COBBLESTONE, has_lanterns: bool = false, label: String = "") -> void:
	var data = {
		"id": id,
		"from": from_pos,
		"to": to_pos,
		"type": road_type,
		"width": width,
		"lanterns": has_lanterns,
		"label": label if not label.is_empty() else id
	}
	_create_road_segment(data)

func _create_road_segment(data: Dictionary) -> void:
	var from_p: Vector3 = data.get("from", Vector3.ZERO)
	var to_p: Vector3 = data.get("to", Vector3.ZERO)
	var width: float = float(data.get("width", 3.0))
	var road_type: int = int(data.get("type", RoadType.MAIN_COBBLESTONE))
	var has_lanterns: bool = bool(data.get("lanterns", false))
	var label: String = str(data.get("label", ""))

	var delta = to_p - from_p
	var length = delta.length()
	if length < 0.1:
		return

	var center = (from_p + to_p) * 0.5
	var angle_y = atan2(delta.x, delta.z)

	var road_node = Node3D.new()
	road_node.name = "Road_" + str(data.get("id", "segment"))
	add_child(road_node)

	# Pick material
	var road_mat = _mat_cobblestone
	if road_type == RoadType.SECONDARY_DIRT:
		road_mat = _mat_dirt
	elif road_type == RoadType.NARROW_TRAIL:
		road_mat = _mat_trail
	elif road_type == RoadType.EXPANSION_STUB:
		road_mat = _mat_expansion

	# Main Pavement Slab (Elevated Y = 0.02 to avoid z-fighting with terrain)
	var road_mesh_inst = MeshInstance3D.new()
	var road_mesh = BoxMesh.new()
	road_mesh.size = Vector3(width, 0.04, length)
	road_mesh_inst.mesh = road_mesh
	road_mesh_inst.position = center + Vector3(0.0, 0.02, 0.0)
	road_mesh_inst.rotation.y = angle_y
	road_mesh_inst.material_override = road_mat
	road_node.add_child(road_mesh_inst)

	# Raised Stone Curbs (Left & Right borders)
	if road_type != RoadType.NARROW_TRAIL and road_type != RoadType.EXPANSION_STUB:
		var curb_w = 0.18
		var curb_h = 0.12
		var offset_x = (width * 0.5) + (curb_w * 0.5)

		# Left Curb
		var left_curb = MeshInstance3D.new()
		var curb_mesh = BoxMesh.new()
		curb_mesh.size = Vector3(curb_w, curb_h, length)
		left_curb.mesh = curb_mesh
		var left_offset = Vector3(-cos(angle_y), 0, sin(angle_y)) * offset_x
		left_curb.position = center + left_offset + Vector3(0.0, curb_h * 0.5, 0.0)
		left_curb.rotation.y = angle_y
		left_curb.material_override = _mat_curb
		road_node.add_child(left_curb)

		# Right Curb
		var right_curb = MeshInstance3D.new()
		right_curb.mesh = curb_mesh
		var right_offset = Vector3(cos(angle_y), 0, -sin(angle_y)) * offset_x
		right_curb.position = center + right_offset + Vector3(0.0, curb_h * 0.5, 0.0)
		right_curb.rotation.y = angle_y
		right_curb.material_override = _mat_curb
		road_node.add_child(right_curb)

	# Street Lanterns placed periodically along long main avenues
	if has_lanterns and length >= 12.0:
		var step_dist = 14.0
		var num_lanterns = int(length / step_dist)
		for i in range(1, num_lanterns + 1):
			var t = float(i) / float(num_lanterns + 1)
			var lantern_pos = from_p.lerp(to_p, t)
			var side_offset = Vector3(-cos(angle_y), 0, sin(angle_y)) * (width * 0.5 + 0.6)
			_spawn_street_lantern(road_node, lantern_pos + side_offset)

	# Label for expansion stubs or prominent avenues
	if road_type == RoadType.EXPANSION_STUB:
		var lbl = Label3D.new()
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.text = label
		lbl.font_size = 32
		lbl.outline_size = 8
		lbl.outline_modulate = Color.BLACK
		lbl.modulate = Color(0.4, 0.9, 1.0)
		lbl.position = to_p + Vector3(0.0, 1.5, 0.0)
		road_node.add_child(lbl)

func _build_junction_plaza(center: Vector3, radius: float, mat: StandardMaterial3D, plaza_name: String) -> void:
	var plaza = MeshInstance3D.new()
	var cyl = CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.06
	plaza.mesh = cyl
	plaza.position = center + Vector3(0.0, 0.03, 0.0)
	plaza.material_override = mat
	plaza.name = "Plaza_" + plaza_name.replace(" ", "_")
	add_child(plaza)

	# Circular Curb Ring
	var ring = MeshInstance3D.new()
	var ring_mesh = TorusMesh.new()
	ring_mesh.inner_radius = radius - 0.2
	ring_mesh.outer_radius = radius + 0.1
	ring.mesh = ring_mesh
	ring.position = center + Vector3(0.0, 0.05, 0.0)
	ring.material_override = _mat_curb
	add_child(ring)

func _spawn_street_lantern(parent: Node3D, pos: Vector3) -> void:
	var post = MeshInstance3D.new()
	var post_mesh = CylinderMesh.new()
	post_mesh.top_radius = 0.07
	post_mesh.bottom_radius = 0.12
	post_mesh.height = 2.6
	post.mesh = post_mesh
	post.position = pos + Vector3(0.0, 1.3, 0.0)
	post.material_override = _mat_lantern_post
	parent.add_child(post)

	# Crossbar arm
	var arm = MeshInstance3D.new()
	var arm_mesh = BoxMesh.new()
	arm_mesh.size = Vector3(0.6, 0.06, 0.06)
	arm.mesh = arm_mesh
	arm.position = pos + Vector3(0.2, 2.5, 0.0)
	arm.material_override = _mat_lantern_post
	parent.add_child(arm)

	# Glowing Lantern Lamp
	var lamp = MeshInstance3D.new()
	var lamp_mesh = BoxMesh.new()
	lamp_mesh.size = Vector3(0.25, 0.35, 0.25)
	lamp.mesh = lamp_mesh
	lamp.position = pos + Vector3(0.4, 2.3, 0.0)
	lamp.material_override = _mat_lantern_glow
	parent.add_child(lamp)

	# Warm Point Light
	var light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.45)
	light.light_energy = 0.9
	light.omni_range = 8.0
	light.position = pos + Vector3(0.4, 2.2, 0.0)
	parent.add_child(light)
