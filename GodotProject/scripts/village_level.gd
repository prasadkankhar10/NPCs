class_name VillageLevel
extends Node3D

## Living Realms — Village Level Controller
## Orchestrates Native C++ Simulation Engine, Scalable Road Network, and Visual Building Placeholders.

const NPCCharacter3D = preload("res://scripts/npc_character_3d.gd")
const ZonePlaceholderScript = preload("res://scripts/zone_placeholder.gd")
const RoadNetworkScript = preload("res://scripts/road_network.gd")
const AIGraphPanelScript = preload("res://scripts/ai_graph_panel.gd")
const CoordinateHUDScript = preload("res://scripts/coordinate_hud.gd")
const DebugHUDScript = preload("res://scripts/debug_hud.gd")
const CollisionVisualizerScript = preload("res://scripts/collision_visualizer.gd")
const ChroniclePanelScript = preload("res://scripts/chronicle_panel.gd")
const NPCInteractPanelScript = preload("res://scripts/npc_interact_panel.gd")
const VillagePropsManagerScript = preload("res://scripts/village_props_manager.gd")

var _props_manager: Node3D = null
var _nearby_prop: Dictionary = {}
var _nearby_targets: Array[Dictionary] = []
var _selected_target_idx: int = 0
var _prop_toast_timer: float = 0.0
var _prop_toast_text: String = ""

var _collision_visualizer: Node3D
var _collision_btn: Button
var _nav_region: NavigationRegion3D
var _nav_debug_mesh: MeshInstance3D
var _nav_btn: Button
var _rebake_btn: Button
var _npc_path_mesh: MeshInstance3D
var _paths_btn: Button
var _show_npc_paths: bool = true
var _paths_timer: float = 0.0
var _poll_timer: float = 0.0

const VILLAGER_IDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20]

# Node references
@onready var camera = get_node_or_null("Camera3D")
@onready var sun_light = $DirectionalLight3D
@onready var road_network: Node3D = get_node_or_null("RoadNetwork")
@onready var structures_root: Node3D = get_node_or_null("VillageStructures")
@onready var villagers_root: Node3D = $Villagers

@export_group("Environment Map")
@export_range(0.2, 3.0, 0.05) var map_scale: float = 1.0:
	set(val):
		map_scale = val
		_apply_map_scale()

# UI Nodes
@onready var time_label: Label = $UI/TopPanel/HBox/TimeLabel
@onready var date_label: Label = $UI/TopPanel/HBox/DateLabel
@onready var inspector_panel: Panel = $UI/InspectorPanel

var _ai_graph_panel: PanelContainer = null
var _coordinate_hud: PanelContainer = null
var _debug_hud: PanelContainer = null
var _chronicle_panel: PanelContainer = null
var _chronicle_btn: Button = null
var _interact_panel: PanelContainer = null
var _interact_prompt: Label = null
var _nearby_npc: Node3D = null
var _rain_particles: CPUParticles3D = null
var _night_lanterns: Array[OmniLight3D] = []
var _ambient_player: AudioStreamPlayer = null
var _ambient_playback: AudioStreamGeneratorPlayback = null
var _current_weather: String = "Clear"

var inspector_name: Label
var inspector_occ: Label
var inspector_loc: Label
var inspector_wallet: Label
var inspector_act: Label
var inspector_dialogue: Label
var inspector_goals: Label
var inspector_personality: Label
var health_bar: ProgressBar
var hunger_bar: ProgressBar
var energy_bar: ProgressBar
var social_bar: ProgressBar

# State
var _cpp_simulator: Node = null
var _npcs_by_id: Dictionary = {}
var _selected_npc: Node3D = null

var sim_minute: int = 0
var sim_hour: int = 6
var sim_day: int = 1
var sim_speed_multiplier: float = 1.0
var sim_paused: bool = false
var _accumulated_time: float = 0.0

var _placeholders_visible: bool = false

# Comprehensive Village Building & Expansion Plot Definitions
const VILLAGE_PLOTS: Array[Dictionary] = [
	# --- 1. TOWN SQUARE CENTERPIECE ---
	{
		"id": "town_square_well",
		"title": "Town Square & Well",
		"occupant": "Community Gathering Plaza",
		"pos": Vector3(0.0, -2.4, -65.46),
		"dim": Vector3(4.0, 3.2, 4.0),
		"color": Color(0.9, 0.85, 0.4),
		"door": "south",
		"note": "Central stone well, water buckets, circular cobblestone rim"
	},

	# --- 2. BLACKSMITH GUILD ---
	{
		"id": "blacksmith_workshop",
		"title": "Blacksmith Forge",
		"occupant": "Karan (Master Blacksmith)",
		"pos": Vector3(47.11, -2.4, -109.61),
		"dim": Vector3(8.0, 4.2, 6.0),
		"color": Color(0.95, 0.38, 0.15),
		"door": "south",
		"note": "Open furnace, brick chimney, anvil, metal quenching tub"
	},
	{
		"id": "residential_karan",
		"title": "Smith's Residence",
		"occupant": "Karan (Living Quarters)",
		"pos": Vector3(16.50, -2.4, -98.93),
		"dim": Vector3(5.0, 3.2, 5.0),
		"color": Color(0.85, 0.50, 0.30),
		"door": "east",
		"note": "Clay-tiled cottage, weapon racks, bed, hearth"
	},

	# --- 3. COMMERCIAL BAZAAR ---
	{
		"id": "marketplace",
		"title": "Marketplace Bazaar",
		"occupant": "Omkar (Merchant Prince) & Traders",
		"pos": Vector3(0.0, -2.4, -65.46),
		"dim": Vector3(12.0, 3.8, 8.0),
		"color": Color(1.0, 0.75, 0.20),
		"door": "west",
		"note": "Timber market stalls, spice crates, silk canopies, scales"
	},
	{
		"id": "residential_omkar",
		"title": "Merchant's Manor",
		"occupant": "Omkar (Living Quarters)",
		"pos": Vector3(-18.47, -2.4, -46.11),
		"dim": Vector3(6.0, 5.5, 6.0),
		"color": Color(0.9, 0.65, 0.30),
		"door": "south",
		"note": "Two-story shopfront: Vault & accounting downstairs, loft upstairs"
	},

	# --- 4. AGRICULTURE & HARVEST ---
	{
		"id": "farmhouse",
		"title": "Vikram's Farmhouse",
		"occupant": "Aditya (Farmer)",
		"pos": Vector3(123.0, -3.0, -17.0),
		"dim": Vector3(7.0, 3.6, 6.0),
		"color": Color(0.75, 0.60, 0.25),
		"door": "west",
		"note": "Thatch roof, grain silo, tool shed, wooden plow"
	},
	{
		"id": "farm_fields",
		"title": "Agricultural Crop Fields",
		"occupant": "Crops & Irrigation",
		"pos": Vector3(182.0, -2.4, -40.0),
		"dim": Vector3(16.0, 1.2, 20.0),
		"color": Color(0.28, 0.75, 0.32),
		"door": "west",
		"note": "Tilled soil beds, perimeter split-rail fence, irrigation trenches"
	},

	# --- 5. HEALING & MEDICINE ---
	{
		"id": "healing_house",
		"title": "Ayurvedic Healing Clinic",
		"occupant": "Aishwarya (Ayurvedic Healer)",
		"pos": Vector3(5.91, -2.4, -1.81),
		"dim": Vector3(7.0, 3.6, 7.0),
		"color": Color(0.20, 0.85, 0.75),
		"door": "south",
		"note": "Examination cots, dried herb mortar & pestle, potion shelf"
	},
	{
		"id": "residential_aishwarya",
		"title": "Healer's Cottage",
		"occupant": "Aishwarya (Living Quarters)",
		"pos": Vector3(-93.09, -2.4, -129.14),
		"dim": Vector3(5.0, 3.2, 5.0),
		"color": Color(0.35, 0.75, 0.65),
		"door": "south",
		"note": "Serene herbal residence, tea brewing table, bed"
	},

	# --- 6. DEFENSE & WATCH ---
	{
		"id": "guard_barracks",
		"title": "Royal Guard Barracks",
		"occupant": "Prashant (Village Protector) & Garrison",
		"pos": Vector3(66.63, -2.4, -71.73),
		"dim": Vector3(8.0, 4.2, 6.0),
		"color": Color(0.35, 0.45, 0.85),
		"door": "north",
		"note": "Fortified stone facade, armor stands, muster yard, archery targets"
	},
	{
		"id": "watchtower",
		"title": "Village Watchtower",
		"occupant": "Sentry Lookout",
		"pos": Vector3(140.0, 0.2, -242.0),
		"dim": Vector3(3.5, 9.0, 3.5),
		"color": Color(0.50, 0.50, 0.60),
		"door": "west",
		"note": "3-tier lookout tower, alarm bell, 360-degree observation deck"
	},
	{
		"id": "residential_prashant",
		"title": "Guard's Quarters",
		"occupant": "Prashant (Living Quarters)",
		"pos": Vector3(66.63, -2.4, -71.73),
		"dim": Vector3(5.0, 3.2, 5.0),
		"color": Color(0.40, 0.45, 0.70),
		"door": "east",
		"note": "Sturdy stone dwelling, shield rack, simple cot"
	},

	# --- 7. SOCIAL INN ---
	{
		"id": "tavern",
		"title": "Village Tavern & Inn",
		"occupant": "Innkeeper & Gathering Patrons",
		"pos": Vector3(36.36, -2.4, -98.03),
		"dim": Vector3(10.0, 5.8, 8.0),
		"color": Color(0.85, 0.55, 0.20),
		"door": "west",
		"note": "Two-story inn: Taproom, fireplace, long benches, upstairs lodging"
	},

	# --- 8. EXPANSION PLOTS (READY FOR FUTURE ADDITIONS) ---
	{
		"id": "expansion_plot_north",
		"title": "Expansion Plot #1: Temple / Library",
		"occupant": "Reserved for Future Construction",
		"pos": Vector3(0.0, 0.0, -32.0),
		"dim": Vector3(9.0, 5.0, 9.0),
		"color": Color(0.6, 0.4, 0.9),
		"door": "south",
		"note": "Elevated terrace suitable for a sacred temple, library, or council hall"
	},
	{
		"id": "expansion_plot_east",
		"title": "Expansion Plot #2: Windmill & Granary",
		"occupant": "Reserved for Future Construction",
		"pos": Vector3(32.0, 0.0, -5.0),
		"dim": Vector3(8.0, 7.5, 8.0),
		"color": Color(0.85, 0.75, 0.4),
		"door": "west",
		"note": "High ground plot ideal for a rotating windmill and communal bakery"
	},
	{
		"id": "expansion_plot_southwest",
		"title": "Expansion Plot #3: Training Arena",
		"occupant": "Reserved for Future Construction",
		"pos": Vector3(-20.0, 0.0, 22.0),
		"dim": Vector3(12.0, 2.5, 10.0),
		"color": Color(0.7, 0.3, 0.3),
		"door": "east",
		"note": "Combat sparring grounds, dummy targets, and archery range"
	}
]

func _ready() -> void:
	_bind_ui()
	_connect_cpp_simulator()
	_setup_terrain3d()
	_setup_map_collision()
	_setup_navigation()
	_setup_grass_spawner()
	_setup_ai_graph_panel()
	_setup_coordinate_hud()
	_setup_debug_hud()
	_setup_collision_visualizer()
	_setup_chronicle_panel()
	_setup_interact_panel()
	_setup_weather_and_lanterns()
	_setup_village_props()
	_setup_ambient_audio()
	_load_initial_world_state()

	if camera and camera.has_signal("npc_selected"):
		camera.npc_selected.connect(_on_npc_selected)

	if inspector_panel:
		inspector_panel.visible = false
		var close_btn = inspector_panel.find_child("CloseBtn", true, false)
		if close_btn:
			close_btn.pressed.connect(deselect_villager)

func _setup_terrain3d() -> void:
	var terrain = get_node_or_null("Terrain3D")
	if not terrain:
		return
	_ensure_terrain_assets(terrain)
	_ensure_terrain_assets.call_deferred(terrain)
	var player = get_node_or_null("Player")
	if player and player.has_node("CameraPivot/SpringArm3D/Camera3D"):
		var cam = player.get_node("CameraPivot/SpringArm3D/Camera3D")
		if terrain.has_method("set_camera"):
			terrain.set_camera(cam)
	print("[VillageLevel] Terrain3D initialized with region data.")

func _ensure_terrain_assets(terrain: Node) -> void:
	if not is_instance_valid(terrain):
		return
	var current_assets = terrain.get_assets() if terrain.has_method("get_assets") else null
	if current_assets == null or current_assets.get_texture_count() == 0:
		var loaded_assets = ResourceLoader.load("res://terrain_data/terrain_assets.tres")
		if loaded_assets and terrain.has_method("set_assets"):
			terrain.set_assets(loaded_assets)

func _setup_grass_spawner() -> void:
	if not has_node("GrassSpawner"):
		var spawner_script = load("res://GrassSpawner.gd")
		if spawner_script:
			var spawner = Node3D.new()
			spawner.name = "GrassSpawner"
			spawner.set_script(spawner_script)
			add_child(spawner)
			print("[VillageLevel] Dynamic GrassSpawner initialized.")

func _setup_map_collision() -> void:
	var map = get_node_or_null("MedievalVillageMap")
	if not map:
		return
	map.scale = Vector3(map_scale, map_scale, map_scale)
	var all_meshes = map.find_children("*", "MeshInstance3D", true, false)
	var col_count: int = 0
	for child in all_meshes:
		if child is MeshInstance3D and child.mesh:
			if "Water" in child.name or "People" in child.name or "NPC" in child.name or "Grass" in child.name:
				continue
			# Farm crop fields do not need collisions (farmers & player walk freely through crops)
			if child.name.begins_with("Farm_Placed_") or child.name.begins_with("Farm_NW_") or child.name.begins_with("Farm_North_") or child.name.begins_with("Farm_NE_") or child.name.begins_with("Farm_SE_"):
				for sub in child.get_children():
					if sub is StaticBody3D:
						sub.queue_free()
				continue
			var has_collision := false
			if child.get_parent() is StaticBody3D:
				has_collision = true
			else:
				for sub in child.get_children():
					if sub is StaticBody3D or sub is CollisionShape3D:
						has_collision = true
						break
			if not has_collision:
				child.create_trimesh_collision()
				col_count += 1
	print("[VillageLevel] MedievalVillageMap: %d meshes found, %d collisions generated, scaled to %s." % [all_meshes.size(), col_count, map_scale])

func _setup_navigation() -> void:
	var map = get_node_or_null("MedievalVillageMap")
	if not map:
		return

	_nav_region = NavigationRegion3D.new()
	_nav_region.name = "VillageNavRegion"
	add_child(_nav_region)

	var nav_mesh_path := "res://terrain_data/village_navmesh.tres"
	if ResourceLoader.exists(nav_mesh_path):
		var cached := ResourceLoader.load(nav_mesh_path) as NavigationMesh
		if cached and cached.get_polygon_count() > 0:
			_nav_region.navigation_mesh = cached
			_add_bridge_nav_links()
			print("[VillageLevel] Loaded pre-baked NavMesh! Polygons: ", cached.get_polygon_count())
			return

	rebake_navigation()
	_add_bridge_nav_links()

func _add_bridge_nav_links() -> void:
	var bridges := [
		["EastBridgeLink", Vector3(96.5, -1.6, -21.2), Vector3(102.5, -1.4, -21.2)],
		["SouthBridgeLink", Vector3(7.8, -1.6, 54.5), Vector3(8.2, -1.75, 57.8)],
	]
	for b in bridges:
		if has_node(b[0]):
			continue
		var link := NavigationLink3D.new()
		link.name = b[0]
		link.bidirectional = true
		link.start_position = b[1]
		link.end_position = b[2]
		link.navigation_layers = 1
		add_child(link)
	print("[VillageLevel] Added East & South Bridge NavigationLink3D connectors.")

func rebake_navigation() -> void:
	var map = get_node_or_null("MedievalVillageMap")
	if not map or not _nav_region:
		return
	var terrain = get_node_or_null("Terrain3D")
	map.add_to_group("nav_source")
	if terrain:
		terrain.add_to_group("nav_source")

	var nav_mesh = NavigationMesh.new()
	nav_mesh.cell_size = 0.5
	nav_mesh.cell_height = 0.25
	nav_mesh.agent_radius = 0.5
	nav_mesh.agent_height = 1.75
	nav_mesh.agent_max_climb = 0.5
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.filter_baking_aabb = AABB(Vector3(-290, -20, -330), Vector3(560, 70, 540))
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_collision_mask = 1
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav_mesh.geometry_source_group_name = &"nav_source"

	var source_data = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav_mesh, source_data, self)
	if terrain and terrain.has_method("generate_nav_mesh_source_geometry"):
		var t_faces: PackedVector3Array = terrain.generate_nav_mesh_source_geometry(nav_mesh.filter_baking_aabb, true)
		if t_faces.size() > 0:
			source_data.add_faces(t_faces, Transform3D.IDENTITY)
	NavigationServer3D.bake_from_source_geometry_data(nav_mesh, source_data)
	_strip_roof_polygons(nav_mesh, terrain)
	_nav_region.navigation_mesh = nav_mesh
	ResourceSaver.save(nav_mesh, "res://terrain_data/village_navmesh.tres")
	if _nav_debug_mesh:
		var was_vis := _nav_debug_mesh.visible
		_nav_debug_mesh.queue_free()
		_nav_debug_mesh = null
		if was_vis:
			toggle_navmesh_view()
	print("[VillageLevel] Full-map NavMesh baked & saved! Polygons: ", nav_mesh.get_polygon_count(), ", Vertices: ", nav_mesh.get_vertices().size())

func _strip_roof_polygons(nav_mesh: NavigationMesh, terrain: Node) -> void:
	if not terrain or not terrain.has_method("get_data") or not terrain.get_data():
		return
	var t_data = terrain.get_data()
	var verts: PackedVector3Array = nav_mesh.get_vertices()
	var kept_polys: Array[PackedInt32Array] = []
	for p_idx in range(nav_mesh.get_polygon_count()):
		var poly := nav_mesh.get_polygon(p_idx)
		if poly.size() < 3:
			continue
		var center := Vector3.ZERO
		for vi in poly:
			center += verts[vi]
		center /= float(poly.size())
		var th: float = t_data.get_height(center)
		if is_nan(th) or th < -100.0:
			continue
		# Allow elevated walkable areas: Castle Foundation/Courtyard, South/East Gate Bridges, North Piers
		var on_castle := (center.x >= -190.0 and center.x <= -88.0 and center.z >= -102.0 and center.z <= 2.0 and center.y <= 3.5)
		var on_south_bridge := (absf(center.x - 7.9) <= 7.0 and center.z >= 52.0 and center.z <= 82.0)
		var on_east_bridge := (center.x >= 76.0 and center.x <= 106.0 and absf(center.z - (-26.3)) <= 7.0)
		var on_north_pier := (center.x >= -38.0 and center.x <= -16.0 and center.z <= -230.0)
		if center.y <= th + 0.85 or on_castle or on_south_bridge or on_east_bridge or on_north_pier:
			kept_polys.append(poly)
	nav_mesh.clear_polygons()
	for kp in kept_polys:
		nav_mesh.add_polygon(kp)

func _apply_map_scale() -> void:
	var map = get_node_or_null("MedievalVillageMap")
	if map and is_inside_tree():
		map.scale = Vector3(map_scale, map_scale, map_scale)

func _setup_ai_graph_panel() -> void:
	_ai_graph_panel = AIGraphPanelScript.new()
	_ai_graph_panel.name = "AIGraphPanel"
	_ai_graph_panel.visible = false
	if has_node("UI"):
		$UI.add_child(_ai_graph_panel)
		_ai_graph_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_ai_graph_panel.set_simulator(_cpp_simulator)
		_ai_graph_panel.closed.connect(func():
			var player = get_node_or_null("Player")
			if player and player.has_method("capture_mouse"):
				player.capture_mouse()
		)

func _setup_coordinate_hud() -> void:
	_coordinate_hud = CoordinateHUDScript.new()
	_coordinate_hud.name = "CoordinateHUD"
	if has_node("UI"):
		$UI.add_child(_coordinate_hud)
		_coordinate_hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_coordinate_hud.offset_left = 20.0
		_coordinate_hud.offset_top = 65.0
		_coordinate_hud.offset_right = 380.0
		_coordinate_hud.offset_bottom = 150.0
		print("[VillageLevel] Coordinate HUD navigation system initialized.")

func _setup_debug_hud() -> void:
	_debug_hud = DebugHUDScript.new()
	_debug_hud.name = "DebugHUD"
	if has_node("UI"):
		$UI.add_child(_debug_hud)
		_debug_hud.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_debug_hud.offset_left = -380.0
		_debug_hud.offset_top = 65.0
		_debug_hud.offset_right = -20.0
		_debug_hud.offset_bottom = 640.0
		var player = get_node_or_null("Player")
		_debug_hud.setup(player, self)

		# Always-accessible toggle button in top-right corner
		var dbg_btn = Button.new()
		dbg_btn.name = "DebugToggleBtn"
		dbg_btn.text = "Debug [F3 / \\]"
		$UI.add_child(dbg_btn)
		dbg_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		dbg_btn.offset_left = -135.0
		dbg_btn.offset_top = 18.0
		dbg_btn.offset_right = -20.0
		dbg_btn.offset_bottom = 48.0
		dbg_btn.pressed.connect(_debug_hud.toggle_visibility)

		print("[VillageLevel] Debug & Tuning HUD initialized (Press F3 or \\ to toggle).")

func _setup_collision_visualizer() -> void:
	_collision_visualizer = CollisionVisualizerScript.new()
	_collision_visualizer.name = "CollisionVisualizer"
	add_child(_collision_visualizer)
	if has_node("UI"):
		_collision_btn = Button.new()
		_collision_btn.name = "CollisionToggleBtn"
		_collision_btn.text = "Collisions: OFF [F4]"
		$UI.add_child(_collision_btn)
		_collision_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_collision_btn.offset_left = -170.0
		_collision_btn.offset_top = 56.0
		_collision_btn.offset_right = -20.0
		_collision_btn.offset_bottom = 86.0
		_collision_btn.pressed.connect(toggle_collisions_view)

		_nav_btn = Button.new()
		_nav_btn.name = "NavMeshToggleBtn"
		_nav_btn.text = "NavMesh: OFF [F5]"
		$UI.add_child(_nav_btn)
		_nav_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_nav_btn.offset_left = -170.0
		_nav_btn.offset_top = 92.0
		_nav_btn.offset_right = -20.0
		_nav_btn.offset_bottom = 122.0
		_nav_btn.pressed.connect(toggle_navmesh_view)

		_rebake_btn = Button.new()
		_rebake_btn.name = "RebakeNavMeshBtn"
		_rebake_btn.text = "Rebake Nav [Shift+F5]"
		$UI.add_child(_rebake_btn)
		_rebake_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_rebake_btn.offset_left = -170.0
		_rebake_btn.offset_top = 128.0
		_rebake_btn.offset_right = -20.0
		_rebake_btn.offset_bottom = 158.0
		_rebake_btn.pressed.connect(rebake_navigation)

		_paths_btn = Button.new()
		_paths_btn.name = "NPCPathsToggleBtn"
		_paths_btn.text = "NPC Paths: ON [F6]"
		_paths_btn.modulate = Color(0.45, 1.0, 0.45)
		$UI.add_child(_paths_btn)
		_paths_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_paths_btn.offset_left = -170.0
		_paths_btn.offset_top = 164.0
		_paths_btn.offset_right = -20.0
		_paths_btn.offset_bottom = 194.0
		_paths_btn.pressed.connect(toggle_npc_paths_view)

		_chronicle_btn = Button.new()
		_chronicle_btn.name = "ChronicleToggleBtn"
		_chronicle_btn.text = "Chronicle [F7]"
		_chronicle_btn.modulate = Color(1.0, 0.90, 0.55)
		$UI.add_child(_chronicle_btn)
		_chronicle_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_chronicle_btn.offset_left = -170.0
		_chronicle_btn.offset_top = 200.0
		_chronicle_btn.offset_right = -20.0
		_chronicle_btn.offset_bottom = 230.0
		_chronicle_btn.pressed.connect(toggle_chronicle_panel)

func _setup_chronicle_panel() -> void:
	if not has_node("UI"):
		return
	_chronicle_panel = ChroniclePanelScript.new()
	_chronicle_panel.name = "ChroniclePanel"
	_chronicle_panel.visible = false
	$UI.add_child(_chronicle_panel)
	_chronicle_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_chronicle_panel.setup(_cpp_simulator, self)

func toggle_chronicle_panel() -> void:
	if not _chronicle_panel:
		return
	if _chronicle_panel.has_method("toggle_visibility"):
		_chronicle_panel.toggle_visibility()
	else:
		_chronicle_panel.visible = not _chronicle_panel.visible
	var player = get_node_or_null("Player")
	if _chronicle_panel.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if player and player.has_method("release_mouse"):
			player.release_mouse()
	elif player and player.has_method("capture_mouse"):
		player.capture_mouse()

func toggle_npc_paths_view() -> void:
	_show_npc_paths = not _show_npc_paths
	if _npc_path_mesh:
		_npc_path_mesh.visible = _show_npc_paths
	if _paths_btn:
		_paths_btn.text = "NPC Paths: ON [F6]" if _show_npc_paths else "NPC Paths: OFF [F6]"
		_paths_btn.modulate = Color(0.45, 1.0, 0.45) if _show_npc_paths else Color(1.0, 1.0, 1.0)

func toggle_navmesh_view() -> void:
	if not _nav_region or not _nav_region.navigation_mesh:
		return
	if not _nav_debug_mesh:
		var nm := _nav_region.navigation_mesh
		var verts := nm.get_vertices()
		var tri_verts := PackedVector3Array()
		for p_idx in range(nm.get_polygon_count()):
			var poly := nm.get_polygon(p_idx)
			if poly.size() < 3:
				continue
			for k in range(1, poly.size() - 1):
				tri_verts.append(verts[poly[0]] + Vector3.UP * 0.08)
				tri_verts.append(verts[poly[k]] + Vector3.UP * 0.08)
				tri_verts.append(verts[poly[k + 1]] + Vector3.UP * 0.08)
		var am := ArrayMesh.new()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = tri_verts
		if tri_verts.size() > 0:
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.15, 0.75, 1.0, 0.35)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_nav_debug_mesh = MeshInstance3D.new()
		_nav_debug_mesh.name = "NavMeshDebugOverlay"
		_nav_debug_mesh.mesh = am
		_nav_debug_mesh.material_override = mat
		_nav_debug_mesh.visible = false
		add_child(_nav_debug_mesh)
	_nav_debug_mesh.visible = not _nav_debug_mesh.visible
	var on := _nav_debug_mesh.visible
	var terrain = get_node_or_null("Terrain3D")
	if terrain and terrain.has_method("set_show_navigation"):
		terrain.set_show_navigation(on)
	if _nav_btn:
		_nav_btn.text = "NavMesh: ON [F5]" if on else "NavMesh: OFF [F5]"
		_nav_btn.modulate = Color(0.35, 0.85, 1.0) if on else Color(1.0, 1.0, 1.0)

func toggle_collisions_view() -> void:
	if not _collision_visualizer:
		return
	var on: bool = _collision_visualizer.toggle()
	if _collision_btn:
		_collision_btn.text = "Collisions: ON [F4]" if on else "Collisions: OFF [F4]"
		_collision_btn.modulate = Color(0.4, 1.0, 0.7) if on else Color(1.0, 1.0, 1.0)

func _connect_cpp_simulator() -> void:
	if ClassDB.class_exists("LivingRealmsSimulator"):
		_cpp_simulator = ClassDB.instantiate("LivingRealmsSimulator")
		add_child(_cpp_simulator)
		if _cpp_simulator.has_signal("simulation_stepped"):
			_cpp_simulator.simulation_stepped.connect(_poll_cpp_simulator_state)
		print("[VillageLevel] Native C++ LivingRealmsSimulator connected successfully.")
	else:
		print("[VillageLevel] Running in standalone fallback mode.")

func _bind_ui() -> void:
	# Bind Speed buttons
	var b1 = find_child("Btn1x", true, false) as Button
	if b1: b1.pressed.connect(set_speed_1x)
	var b2 = find_child("Btn2x", true, false) as Button
	if b2: b2.pressed.connect(set_speed_2x)
	var b5 = find_child("Btn5x", true, false) as Button
	if b5: b5.pressed.connect(set_speed_5x)
	var bp = find_child("BtnPause", true, false) as Button
	if bp: bp.pressed.connect(toggle_pause)

	# Bind AI Graph button
	var bg = find_child("BtnAIGraph", true, false) as Button
	if bg: bg.pressed.connect(toggle_ai_graph)

	# Bind Animation Viewer button
	var b_anim = find_child("BtnAnimViewer", true, false) as Button
	if b_anim:
		b_anim.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/animation_viewer.tscn"))

	# Bind Villager Hotbar buttons
	var bk = find_child("BtnKaran", true, false) as Button
	if bk: bk.pressed.connect(func(): select_villager(1))
	var bv = find_child("BtnVikram", true, false) as Button
	if bv: bv.pressed.connect(func(): select_villager(2))
	var bo = find_child("BtnOmkar", true, false) as Button
	if bo: bo.pressed.connect(func(): select_villager(3))
	var ba = find_child("BtnAishwarya", true, false) as Button
	if ba: ba.pressed.connect(func(): select_villager(4))
	var bpr = find_child("BtnPrashant", true, false) as Button
	if bpr: bpr.pressed.connect(func(): select_villager(5))

	if not inspector_panel:
		return
	inspector_name = inspector_panel.find_child("NameLabel", true, false) as Label
	inspector_occ = inspector_panel.find_child("OccLabel", true, false) as Label
	inspector_loc = inspector_panel.find_child("LocationLabel", true, false) as Label
	inspector_wallet = inspector_panel.find_child("WalletLabel", true, false) as Label
	inspector_act = inspector_panel.find_child("ActivityLabel", true, false) as Label
	inspector_dialogue = inspector_panel.find_child("DialogueLabel", true, false) as Label
	inspector_goals = inspector_panel.find_child("GoalsLabel", true, false) as Label
	inspector_personality = inspector_panel.find_child("PersonalityLabel", true, false) as Label
	health_bar = inspector_panel.find_child("HealthBar", true, false) as ProgressBar
	hunger_bar = inspector_panel.find_child("HungerBar", true, false) as ProgressBar
	energy_bar = inspector_panel.find_child("EnergyBar", true, false) as ProgressBar
	social_bar = inspector_panel.find_child("SocialBar", true, false) as ProgressBar

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_0, KEY_QUOTELEFT:
				focus_player()
				get_viewport().set_input_as_handled()
			KEY_1, KEY_KP_1:
				select_villager(1)
				get_viewport().set_input_as_handled()
			KEY_2, KEY_KP_2:
				select_villager(2)
				get_viewport().set_input_as_handled()
			KEY_3, KEY_KP_3:
				select_villager(3)
				get_viewport().set_input_as_handled()
			KEY_4, KEY_KP_4:
				select_villager(4)
				get_viewport().set_input_as_handled()
			KEY_5, KEY_KP_5:
				select_villager(5)
				get_viewport().set_input_as_handled()
			KEY_TAB:
				cycle_villager(!event.shift_pressed)
				get_viewport().set_input_as_handled()
			KEY_G:
				toggle_ai_graph()
				get_viewport().set_input_as_handled()
			KEY_H:
				toggle_placeholders_visibility()
				get_viewport().set_input_as_handled()
			KEY_M:
				_toggle_top_down_view()
				get_viewport().set_input_as_handled()
			KEY_C:
				if _coordinate_hud:
					_coordinate_hud.toggle_visibility()
				get_viewport().set_input_as_handled()
			KEY_V:
				get_tree().change_scene_to_file("res://scenes/animation_viewer.tscn")
			KEY_Q:
				if _nearby_targets.size() > 1:
					_selected_target_idx = (_selected_target_idx + 1) % _nearby_targets.size()
					_refresh_interact_prompt_text()
					get_viewport().set_input_as_handled()
			KEY_E:
				var player = get_node_or_null("Player")
				if _interact_panel and _interact_panel.visible:
					_interact_panel.close_panel()
					get_viewport().set_input_as_handled()
				elif player and player.has_method("is_seated") and player.is_seated():
					player.stand_up()
					if _props_manager and _props_manager.has_method("release_player_seat"):
						_props_manager.release_player_seat()
					_refresh_interact_prompt_text()
					get_viewport().set_input_as_handled()
				elif not _nearby_targets.is_empty():
					var idx := clampi(_selected_target_idx, 0, _nearby_targets.size() - 1)
					var target: Dictionary = _nearby_targets[idx]
					if target.get("kind", "") == "npc":
						var npc_node: Node3D = target.get("node", null)
						if npc_node and is_instance_valid(npc_node) and _interact_panel:
							_interact_panel.open_for_npc(npc_node.get_npc_data())
					elif target.get("kind", "") == "prop":
						var p_data: Dictionary = target.get("prop", {})
						if p_data.get("type", "") == "seat" and player and player.has_method("sit_on_prop"):
							var claimed_slot: Dictionary = _props_manager.claim_seat_for_player(p_data.get("node", null)) if (_props_manager and _props_manager.has_method("claim_seat_for_player")) else {}
							if not claimed_slot.is_empty():
								var seat_anim := "Sitting_Enter"
								if claimed_slot.get("is_bed", false):
									seat_anim = "Sleeping_Idle_1" if (randi() % 2 == 0) else "Laying_Sleeping"
								player.sit_on_prop(claimed_slot.get("seat_pos", player.global_position), float(claimed_slot.get("seat_rot_y", 0.0)), seat_anim)
						else:
							if player and player.has_method("play_prop_interact"):
								var lbl := str(p_data.get("label", "")).to_lower()
								var p_anim := "Interact"
								if "chest" in lbl or "cabinet" in lbl or "strongbox" in lbl or "footlocker" in lbl:
									p_anim = "Opening_A_Lid"
								elif "bell" in lbl or "keg" in lbl:
									p_anim = "Pulling_Lever"
								elif "book" in lbl or "notes" in lbl or "blueprint" in lbl or "archive" in lbl:
									p_anim = "Writing"
								elif "map" in lbl:
									p_anim = "Pointing"
								elif "bonfire" in lbl or "fire" in lbl:
									p_anim = "Kneel_Warm"
								elif "anvil" in lbl or "whetstone" in lbl or "grind" in lbl:
									p_anim = "Fixing_Kneeling"
								player.play_prop_interact(p_data.get("look_at_pos", player.global_position), p_anim)
							_notify_sim_player_prop_action(p_data)
							_prop_toast_text = "%s: %s" % [str(p_data.get("label", "Prop")), str(p_data.get("message", ""))]
							_prop_toast_timer = 4.0
						_refresh_interact_prompt_text()
					elif target.get("kind", "") == "ts_prop":
						var ts_node: Node3D = target.get("node", null)
						if ts_node and is_instance_valid(ts_node):
							var itype: String = str(target.get("interact_type", ""))
							if itype == "sit" and player and player.has_method("sit_on_prop"):
								var seat_info: Dictionary = _find_clear_ts_seat(ts_node, player)
								var safe_seat_pos: Vector3 = seat_info.get("pos", ts_node.global_position)
								var seat_rot_y: float = float(seat_info.get("rot_y", 0.0))
								_prop_toast_timer = 0.0
								player.sit_on_prop(safe_seat_pos, seat_rot_y, "Sitting_Enter")
								_refresh_interact_prompt_text()
							else:
								var msg: String = str(ts_node.interact()) if ts_node.has_method("interact") else ""
								if player and player.has_method("play_prop_interact"):
									var p_anim := "Interact"
									var dname_l := str(target.get("short", "")).to_lower()
									if itype == "light_toggle" and ("campfire" in dname_l or "fire" in dname_l or "brazier" in dname_l):
										p_anim = "Kneel_Warm"
									elif itype == "notice":
										p_anim = "Writing"
									player.play_prop_interact(ts_node.global_position, p_anim)
								_prop_toast_text = msg
								_prop_toast_timer = 4.0
								_refresh_interact_prompt_text()
					get_viewport().set_input_as_handled()
			KEY_F4:
				toggle_collisions_view()
				get_viewport().set_input_as_handled()
			KEY_F5:
				if event.shift_pressed:
					rebake_navigation()
				else:
					toggle_navmesh_view()
				get_viewport().set_input_as_handled()
			KEY_F6:
				toggle_npc_paths_view()
				get_viewport().set_input_as_handled()
			KEY_F7:
				toggle_chronicle_panel()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if _interact_panel and _interact_panel.visible:
					_interact_panel.close_panel()
					get_viewport().set_input_as_handled()
				elif _chronicle_panel and _chronicle_panel.visible:
					toggle_chronicle_panel()
					get_viewport().set_input_as_handled()
				elif _ai_graph_panel and _ai_graph_panel.visible:
					_ai_graph_panel.visible = false
					var player = get_node_or_null("Player")
					if player and player.has_method("capture_mouse"):
						player.capture_mouse()
					get_viewport().set_input_as_handled()
				elif is_inspector_open():
					deselect_villager()
					focus_player()
					get_viewport().set_input_as_handled()

func focus_player() -> void:
	var player = get_node_or_null("Player")
	if player:
		var p_cam = player.find_child("Camera3D", true, false) as Camera3D
		if p_cam:
			p_cam.current = true
		if player.has_method("capture_mouse"):
			player.capture_mouse()
	deselect_villager()

func toggle_ai_graph() -> void:
	if _ai_graph_panel:
		_ai_graph_panel.visible = not _ai_graph_panel.visible
		var player = get_node_or_null("Player")
		if _ai_graph_panel.visible:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			if player and player.has_method("release_mouse"):
				player.release_mouse()
			var cur_id = 1
			if _selected_npc and is_instance_valid(_selected_npc):
				cur_id = int(_selected_npc.get_npc_data().get("id", 1))
			_ai_graph_panel.select_npc(cur_id)
			_ai_graph_panel.refresh_graph()
		else:
			if player and player.has_method("capture_mouse"):
				player.capture_mouse()

func toggle_placeholders_visibility() -> void:
	_placeholders_visible = not _placeholders_visible
	if structures_root:
		structures_root.visible = _placeholders_visible
	print("[VillageLevel] Structures visibility:", _placeholders_visible)

func _toggle_top_down_view() -> void:
	var player = get_node_or_null("Player")
	if camera:
		if camera.current:
			focus_player()
		else:
			camera.position = Vector3(0.0, 95.0, 45.0)
			camera.rotation_degrees = Vector3(-70.0, 0.0, 0.0)
			camera.current = true
			if player and player.has_method("release_mouse"):
				player.release_mouse()

func _process(delta: float) -> void:
	_paths_timer += delta
	if _paths_timer >= 0.25:
		_paths_timer = 0.0
		_update_npc_paths_visual()
		_update_nearby_npc_prompt()
	_update_rain_follow()
	_fill_ambient_audio()
	if _cpp_simulator != null:
		_cpp_simulator.set_paused(sim_paused)
		_cpp_simulator.set_speed_multiplier(sim_speed_multiplier)
		return
	if sim_paused:
		return

	_accumulated_time += delta * sim_speed_multiplier
	if _accumulated_time >= 1.5:
		var sim_minutes_to_advance = int(_accumulated_time / 1.5)
		_accumulated_time -= float(sim_minutes_to_advance) * 1.5
		_advance_simulation_step(sim_minutes_to_advance)

func _advance_simulation_step(minutes: int) -> void:
	if _cpp_simulator != null:
		_cpp_simulator.step_simulation(minutes)
		_poll_cpp_simulator_state()
	else:
		sim_minute += minutes
		while sim_minute >= 60:
			sim_minute -= 60
			sim_hour += 1
			if sim_hour >= 24:
				sim_hour = 0
				sim_day += 1
		_update_sun_and_lighting()
		_update_hud_clock()
		if _ai_graph_panel and _ai_graph_panel.visible:
			_ai_graph_panel.refresh_graph()

func _poll_cpp_simulator_state() -> void:
	if _cpp_simulator == null:
		return

	var clock: Dictionary = _cpp_simulator.get_clock_info()
	sim_minute = clock.get("minute", 0)
	sim_hour = clock.get("hour", 6)
	sim_day = clock.get("day", 1)

	var npcs_data: Array = _cpp_simulator.get_all_npcs()
	# Group NPCs sharing the same target location so they stand in a natural circle instead of stacking
	var loc_groups := {}
	for data in npcs_data:
		var lid := str(data.get("location", {}).get("id", ""))
		if not loc_groups.has(lid):
			loc_groups[lid] = []
		loc_groups[lid].append(int(data.get("id", 0)))

	for data in npcs_data:
		var nid = int(data.get("id", 0))
		if _npcs_by_id.has(nid):
			var npc = _npcs_by_id[nid]
			if is_instance_valid(npc):
				if _cpp_simulator.has_method("set_npc_world_position"):
					_cpp_simulator.set_npc_world_position(nid, npc.global_position)
				var loc = data.get("location", {})
				var lid := str(loc.get("id", ""))
				var slot_offset := _get_group_slot_offset(nid, loc_groups.get(lid, []))
				var new_target := Vector3(loc.get("x", 0.0), loc.get("y", 0.0), loc.get("z", 0.0)) + slot_offset
				if npc.target_position.distance_squared_to(new_target) > 0.64:
					npc.target_position = new_target
				var look_target := Vector3(loc.get("x", 0.0), loc.get("y", 0.0), loc.get("z", 0.0))
				if _cpp_simulator.has_method("get_npc_last_speech") and npc.has_method("show_speech"):
					var speech: Dictionary = _cpp_simulator.get_npc_last_speech(nid)
					if not speech.is_empty():
						var sp_id := int(speech.get("entry_id", speech.get("tick", -1)))
						npc.show_speech(str(speech.get("text", "")), sp_id, str(speech.get("category", "chat")))
						var pid_talk := int(speech.get("partner_id", 0))
						if pid_talk > 0 and _npcs_by_id.has(pid_talk) and is_instance_valid(_npcs_by_id[pid_talk]):
							look_target = (_npcs_by_id[pid_talk] as Node3D).global_position
				var player_node := get_node_or_null("Player") as Node3D
				if player_node and is_instance_valid(player_node) and npc.global_position.distance_to(player_node.global_position) < 3.8:
					look_target = player_node.global_position
				if npc.has_method("set_look_center"):
					npc.set_look_center(look_target)
				npc.update_state(data)
				npc.update_routine_activity(data.get("activity", {}))
				var needs = data.get("needs", {})
				npc.update_needs(float(needs.get("hunger", 0.0)), float(needs.get("energy", 100.0)))
				var wallet = data.get("wallet", {})
				if npc.has_node("WalletLabel3D"):
					npc.get_node("WalletLabel3D").text = str(wallet.get("formatted", ""))

	_update_sun_and_lighting()
	_update_hud_clock(clock)
	if _cpp_simulator.has_method("get_world_status"):
		var wst: Dictionary = _cpp_simulator.get_world_status()
		_update_weather_visuals(str(wst.get("weather", "Clear")))

	if _selected_npc and is_instance_valid(_selected_npc):
		_update_inspector_ui(_selected_npc.get_npc_data())

	if _ai_graph_panel and _ai_graph_panel.visible:
		_ai_graph_panel.refresh_graph()

func _update_hud_clock(clock: Dictionary = {}) -> void:
	if time_label:
		var tod = clock.get("timeOfDay", _get_time_of_day_name())
		time_label.text = "%02d:%02d (%s)" % [sim_hour, sim_minute, tod]
	if date_label:
		date_label.text = str(clock.get("formattedDate", "Day %d" % sim_day))

func _get_time_of_day_name() -> String:
	if sim_hour >= 5 and sim_hour < 7: return "Dawn"
	elif sim_hour >= 7 and sim_hour < 12: return "Morning"
	elif sim_hour >= 12 and sim_hour < 14: return "Noon"
	elif sim_hour >= 14 and sim_hour < 18: return "Afternoon"
	elif sim_hour >= 18 and sim_hour < 20: return "Dusk"
	return "Night"

func _update_sun_and_lighting() -> void:
	if not sun_light:
		return
	var day_fraction = (sim_hour * 60 + sim_minute) / 1440.0
	var sun_angle = (day_fraction * 360.0) - 90.0
	sun_light.rotation_degrees.x = sun_angle

	if sim_hour >= 6 and sim_hour < 18:
		sun_light.light_energy = 1.3
		sun_light.light_color = Color(1.0, 0.95, 0.88)
	elif sim_hour >= 18 and sim_hour < 20:
		sun_light.light_energy = 0.8
		sun_light.light_color = Color(1.0, 0.6, 0.3)
	elif sim_hour >= 5 and sim_hour < 6:
		sun_light.light_energy = 0.6
		sun_light.light_color = Color(1.0, 0.7, 0.5)
	else:
		sun_light.light_energy = 0.15
		sun_light.light_color = Color(0.4, 0.5, 0.8)

	var is_night := (sim_hour >= 18 or sim_hour < 6)
	for l in _night_lanterns:
		if is_instance_valid(l):
			l.visible = is_night

func _load_initial_world_state() -> void:
	if not villagers_root:
		villagers_root = Node3D.new()
		villagers_root.name = "Villagers"
		add_child(villagers_root)

	var npcs_data: Array = []
	if _cpp_simulator != null:
		npcs_data = _cpp_simulator.get_all_npcs()
	else:
		var path = "res://world_state.json"
		if FileAccess.file_exists(path):
			var file = FileAccess.open(path, FileAccess.READ)
			if file:
				var json = JSON.new()
				if json.parse(file.get_as_text()) == OK:
					npcs_data = json.data.get("npcs", [])

	for data in npcs_data:
		var nid = int(data.get("id", 0))
		var npc_node: Node3D = null

		if villagers_root.has_node("NPC_%d" % nid):
			npc_node = villagers_root.get_node("NPC_%d" % nid)
		else:
			npc_node = _spawn_npc_character(nid, data)
			villagers_root.add_child(npc_node)

		if npc_node:
			_npcs_by_id[nid] = npc_node
			npc_node.initialize(data)
			var loc = data.get("location", {})
			var spawn_pos = Vector3(loc.get("x", 0.0), loc.get("y", 0.0), loc.get("z", 0.0))
			var terrain = get_node_or_null("Terrain3D")
			if terrain and terrain.has_method("get_data") and terrain.get_data():
				var th: float = terrain.get_data().get_height(spawn_pos)
				if not is_nan(th) and th > -100.0:
					spawn_pos.y = th
			npc_node.global_position = spawn_pos
			npc_node.target_position = spawn_pos
			if npc_node.has_method("_snap_to_ground"):
				npc_node._snap_to_ground(true)

	_update_hud_clock()

func _spawn_npc_character(nid: int, _data: Dictionary) -> Node3D:
	var root = Node3D.new()
	root.name = "NPC_%d" % nid
	root.set_script(NPCCharacter3D)
	return root

func select_villager(villager_id: int) -> void:
	if _npcs_by_id.has(villager_id):
		var target = _npcs_by_id[villager_id]
		if is_instance_valid(target):
			_set_selected_npc(target)
			focus_camera_on_selected()
	if _ai_graph_panel and _ai_graph_panel.visible:
		_ai_graph_panel.select_npc(villager_id)

func cycle_villager(forward: bool = true) -> void:
	if VILLAGER_IDS.is_empty():
		return
	var current_idx = -1
	if _selected_npc and is_instance_valid(_selected_npc):
		var data = _selected_npc.get_npc_data()
		var cur_id = int(data.get("id", -1))
		current_idx = VILLAGER_IDS.find(cur_id)

	var next_idx = 0
	if current_idx >= 0:
		if forward:
			next_idx = (current_idx + 1) % VILLAGER_IDS.size()
		else:
			next_idx = (current_idx - 1 + VILLAGER_IDS.size()) % VILLAGER_IDS.size()

	select_villager(VILLAGER_IDS[next_idx])

func deselect_villager() -> void:
	if _selected_npc and is_instance_valid(_selected_npc):
		_selected_npc.set_selected(false)
	_selected_npc = null
	if inspector_panel:
		inspector_panel.visible = false

func focus_camera_on_selected() -> void:
	if not _selected_npc or not is_instance_valid(_selected_npc):
		return
	if camera and camera.has_method("focus_on_node"):
		camera.focus_on_node(_selected_npc)
	elif camera:
		camera.position = _selected_npc.global_position + Vector3(0.0, 4.5, 7.5)
		camera.look_at(_selected_npc.global_position + Vector3(0.0, 1.0, 0.0))

func is_inspector_open() -> bool:
	return inspector_panel != null and inspector_panel.visible

func _on_npc_selected(npc_node: Node3D) -> void:
	_set_selected_npc(npc_node)
	if _ai_graph_panel and _ai_graph_panel.visible and npc_node and npc_node.has_method("get_npc_data"):
		var cur_id = int(npc_node.get_npc_data().get("id", 1))
		_ai_graph_panel.select_npc(cur_id)

func _set_selected_npc(npc_node: Node3D) -> void:
	if _selected_npc and is_instance_valid(_selected_npc):
		_selected_npc.set_selected(false)

	_selected_npc = npc_node
	if _selected_npc and is_instance_valid(_selected_npc):
		_selected_npc.set_selected(true)
		if inspector_panel:
			inspector_panel.visible = true
		_update_inspector_ui(_selected_npc.get_npc_data())

func _update_inspector_ui(data: Dictionary) -> void:
	if not inspector_panel or not inspector_panel.visible:
		return
	var v_name = data.get("name", "Unknown")
	var v_age = data.get("age", 0)
	var v_occ = data.get("occupation", "Villager")
	var wallet_data = data.get("wallet", {})
	var act = data.get("activity", {})
	var act_type = act.get("type", "Idle")
	var act_detail = act.get("detail", "")

	if inspector_name: inspector_name.text = "%s (%d yrs)" % [v_name, v_age]
	if inspector_occ: inspector_occ.text = "Role: %s" % v_occ
	if inspector_wallet: inspector_wallet.text = "Funds: %s" % wallet_data.get("formatted", "0g")
	var loc_d: Dictionary = data.get("location", {})
	var loc_id: String = str(loc_d.get("id", "-"))
	if inspector_loc:
		inspector_loc.text = "Target: %s (%.0f, %.0f)" % [loc_id, float(loc_d.get("x", 0.0)), float(loc_d.get("z", 0.0))]
	var next_act: Dictionary = data.get("next_activity", {})
	var next_line := ""
	if not next_act.is_empty():
		next_line = "\nNEXT (%s): %s @ %s\n  -> %s" % [
			next_act.get("time", ""),
			next_act.get("type", ""),
			next_act.get("location", ""),
			next_act.get("detail", "")
		]
	if inspector_act:
		inspector_act.text = "NOW: %s\n  %s%s" % [act_type, act_detail, next_line]
	if inspector_goals:
		inspector_goals.text = "Short-term: %s\nLong-term: %s" % [
			data.get("shortTermGoal", "-"),
			data.get("longTermGoal", "-")
		]
	var n = data.get("needs", {})
	if health_bar: health_bar.value = float(n.get("health", 100.0))
	if hunger_bar: hunger_bar.value = float(n.get("hunger", 0.0))
	if energy_bar: energy_bar.value = float(n.get("energy", 100.0))
	if social_bar: social_bar.value = float(n.get("social", 50.0))

func _update_npc_paths_visual() -> void:
	if not _show_npc_paths:
		return
	if not _npc_path_mesh:
		_npc_path_mesh = MeshInstance3D.new()
		_npc_path_mesh.name = "NPCPathOverlay"
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.2, 1.0, 0.35, 0.95)
		mat.no_depth_test = true
		_npc_path_mesh.material_override = mat
		_npc_path_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_npc_path_mesh)

	var line_verts := PackedVector3Array()
	var targets: Array = []
	if _selected_npc and is_instance_valid(_selected_npc):
		targets = [_selected_npc]
	else:
		targets = _npcs_by_id.values()

	for npc in targets:
		if not is_instance_valid(npc) or not npc.has_method("get_nav_path"):
			continue
		var path: PackedVector3Array = npc.get_nav_path()
		if path.size() >= 2:
			for i in range(path.size() - 1):
				line_verts.append(path[i] + Vector3.UP * 0.22)
				line_verts.append(path[i + 1] + Vector3.UP * 0.22)
			# Draw a small cross marker at destination
			var dst: Vector3 = path[path.size() - 1] + Vector3.UP * 0.25
			line_verts.append(dst + Vector3(-0.6, 0, 0)); line_verts.append(dst + Vector3(0.6, 0, 0))
			line_verts.append(dst + Vector3(0, 0, -0.6)); line_verts.append(dst + Vector3(0, 0, 0.6))
			line_verts.append(dst); line_verts.append(dst + Vector3.UP * 1.4)

	if line_verts.is_empty():
		_npc_path_mesh.mesh = null
		return
	var am := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = line_verts
	am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	_npc_path_mesh.mesh = am

func clear_all_npc_speech() -> void:
	for npc in _npcs_by_id.values():
		if is_instance_valid(npc) and npc.has_method("clear_speech"):
			npc.clear_speech()

func _setup_interact_panel() -> void:
	if not has_node("UI"):
		return
	_interact_panel = NPCInteractPanelScript.new()
	_interact_panel.name = "NPCInteractPanel"
	_interact_panel.visible = false
	$UI.add_child(_interact_panel)
	_interact_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_interact_panel.setup(_cpp_simulator, self)

	_interact_prompt = Label.new()
	_interact_prompt.name = "InteractPrompt"
	_interact_prompt.visible = false
	_interact_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_prompt.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_interact_prompt.add_theme_font_size_override("font_size", 16)
	_interact_prompt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	_interact_prompt.add_theme_constant_override("outline_size", 6)
	_interact_prompt.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.92))
	$UI.add_child(_interact_prompt)
	_interact_prompt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_interact_prompt.offset_top = -175.0
	_interact_prompt.offset_bottom = -95.0

func _update_nearby_npc_prompt() -> void:
	var player = get_node_or_null("Player")
	if not player or not _interact_prompt:
		return
	if player.has_method("is_seated") and not player.is_seated():
		if _props_manager and _props_manager.has_method("release_player_seat"):
			_props_manager.release_player_seat()
	var prev_key := ""
	if not _nearby_targets.is_empty() and _selected_target_idx >= 0 and _selected_target_idx < _nearby_targets.size():
		prev_key = str(_nearby_targets[_selected_target_idx].get("key", ""))

	_nearby_targets.clear()
	for npc in _npcs_by_id.values():
		if not is_instance_valid(npc):
			continue
		var d: float = player.global_position.distance_to(npc.global_position)
		if d < 4.8:
			var nd: Dictionary = npc.get_npc_data()
			var nname := str(nd.get("name", "Villager"))
			_nearby_targets.append({
				"kind": "npc",
				"key": "npc:" + str(npc.get_instance_id()),
				"dist": d,
				"node": npc,
				"short": nname,
				"prompt": "[E] Talk to %s (%s)" % [nname, str(nd.get("occupation", ""))],
			})
	if _props_manager and _props_manager.has_method("get_nearby_interactive_props"):
		var props: Array[Dictionary] = _props_manager.get_nearby_interactive_props(player.global_position, 3.5)
		for p in props:
			var pn: Node3D = p.get("node", null)
			var plabel := str(p.get("label", "Prop"))
			var verb := "Sit on" if p.get("type", "") == "seat" else "Inspect"
			_nearby_targets.append({
				"kind": "prop",
				"key": "prop:" + (str(pn.get_instance_id()) if pn else plabel),
				"dist": float(p.get("dist", 99.0)),
				"prop": p,
				"short": plabel,
				"prompt": "[E] %s %s" % [verb, plabel],
			})
	for container_name in ["WorldMapProps", "TownSquarePresets"]:
		var container := get_node_or_null(container_name)
		if not container or not is_instance_valid(container):
			continue
		if container is Node3D and not (container as Node3D).is_visible_in_tree():
			continue
		if not container.can_process():
			continue
		for child in container.find_children("*", "Node3D", true, false):
			if not (child is Node3D):
				continue
			var n := child as Node3D
			if not is_instance_valid(n) or not n.has_method("interact"):
				continue
			if _is_under_world_map_palette(n):
				continue
			if not n.is_visible_in_tree() or not n.can_process():
				continue
			var itype: String = str(n.get("interact_type")) if n.get("interact_type") != null else str(n.get_meta("interact_type", "inspect"))
			if itype == "" or itype == "none":
				continue
			var d: float = player.global_position.distance_to(n.global_position)
			if d <= 3.5:
				var dname_val = n.get("display_name")
				var dname: String = str(dname_val) if dname_val != null and str(dname_val) != "" else str(n.get_meta("display_name", ""))
				if dname == "":
					var lbl_val = n.get("label")
					dname = str(lbl_val) if lbl_val != null and str(lbl_val) != "" else str(n.get_meta("label", n.name))
				var verb := _get_ts_interact_verb(itype)
				_nearby_targets.append({
					"kind": "ts_prop",
					"key": "ts_prop:" + str(n.get_instance_id()),
					"dist": d,
					"node": n,
					"interact_type": itype,
					"short": dname,
					"prompt": "[E] %s %s" % [verb, dname],
				})

	_nearby_targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))
	if prev_key != "":
		var kept := -1
		for i in range(_nearby_targets.size()):
			if str(_nearby_targets[i].get("key", "")) == prev_key:
				kept = i
				break
		_selected_target_idx = kept if kept >= 0 else 0
	else:
		_selected_target_idx = 0

	if _prop_toast_timer > 0.0:
		_prop_toast_timer -= 0.25
	_refresh_interact_prompt_text()

func _is_under_world_map_palette(n: Node) -> bool:
	var cur: Node = n
	while cur != null:
		if cur.name == "WorldMapPalette":
			return true
		if cur == self:
			break
		cur = cur.get_parent()
	return false

func _get_ts_interact_verb(itype: String) -> String:
	match itype:
		"sit":
			return "Sit on"
		"light_toggle":
			return "Toggle"
		"water":
			return "Draw water from"
		"market":
			return "Browse"
		"guard":
			return "Inspect"
		"notice":
			return "Read"
		"inspect":
			return "Inspect"
		_:
			return "Inspect"

func _find_clear_ts_seat(ts_node: Node3D, player: Node3D) -> Dictionary:
	var fwd := Vector3(ts_node.global_transform.basis.z.x, 0.0, ts_node.global_transform.basis.z.z)
	if fwd.length_squared() < 0.0001:
		fwd = Vector3(0.0, 0.0, 1.0)
	else:
		fwd = fwd.normalized()
	var right: Vector3 = Vector3.UP.cross(fwd).normalized()

	var col_sz: Variant = ts_node.get("collision_size")
	var col_x: float = float((col_sz as Vector3).x) if col_sz is Vector3 else 1.5
	var col_z: float = float((col_sz as Vector3).z) if col_sz is Vector3 else 0.6
	var diag_dir_p: Vector3 = (fwd + right).normalized()
	var diag_dir_m: Vector3 = (fwd - right).normalized()
	var diag_dist: float = maxf(col_x, col_z) * 0.5 + 0.45

	var candidates: Array[Dictionary] = [
		{"dir": fwd, "dist": col_z * 0.5 + 0.42},
		{"dir": -fwd, "dist": col_z * 0.5 + 0.42},
		{"dir": right, "dist": col_x * 0.5 + 0.42},
		{"dir": -right, "dist": col_x * 0.5 + 0.42},
		{"dir": fwd, "dist": col_z * 0.5 + 0.58},
		{"dir": -fwd, "dist": col_z * 0.5 + 0.58},
		{"dir": diag_dir_p, "dist": diag_dist},
		{"dir": diag_dir_m, "dist": diag_dist},
	]

	var base_pos: Vector3 = ts_node.global_position
	var world_3d: World3D = get_world_3d()
	var space: PhysicsDirectSpaceState3D = world_3d.direct_space_state if world_3d else null
	var terrain: Node = get_node_or_null("Terrain3D")
	var t_data = terrain.get_data() if (terrain and terrain.has_method("get_data")) else null

	var exclude_rids: Array[RID] = []
	if player is CollisionObject3D:
		var player_rid: RID = (player as CollisionObject3D).get_rid()
		if player_rid.is_valid():
			exclude_rids.append(player_rid)

	var cap_shape := CapsuleShape3D.new()
	cap_shape.radius = 0.36
	cap_shape.height = 1.75

	var fallback_pos: Vector3 = base_pos + fwd * (col_z * 0.5 + 0.42)
	var fallback_rot: float = atan2(fwd.x, fwd.z)

	var base_th: float = NAN
	var has_base_terrain: bool = false
	if t_data:
		var bh: float = float(t_data.get_height(base_pos))
		if is_finite(bh) and not is_nan(bh) and bh > -100.0:
			base_th = bh
			has_base_terrain = true
	var on_elevated_deck: bool = (not has_base_terrain) or (base_pos.y > base_th + 0.15)

	for c in candidates:
		var dir: Vector3 = c["dir"]
		var dist: float = float(c["dist"])
		var cand: Vector3 = base_pos + dir * dist

		var ground_y: float = base_pos.y
		var has_ground: bool = false
		if t_data:
			var ch: float = float(t_data.get_height(cand))
			if is_finite(ch) and not is_nan(ch) and ch > -100.0:
				ground_y = ch
				has_ground = true
		if space and on_elevated_deck:
			var ray_q := PhysicsRayQueryParameters3D.create(
				Vector3(cand.x, base_pos.y + 1.5, cand.z),
				Vector3(cand.x, base_pos.y - 1.5, cand.z),
				1,
				exclude_rids
			)
			var ray_hit: Dictionary = space.intersect_ray(ray_q)
			if not ray_hit.is_empty():
				var hy: float = float((ray_hit["position"] as Vector3).y)
				var hny: float = float((ray_hit["normal"] as Vector3).y)
				if is_finite(hy) and not is_nan(hy) and hny >= 0.75 and absf(hy - base_pos.y) <= 0.45:
					ground_y = hy
					has_ground = true
		if has_ground:
			if absf(ground_y - base_pos.y) > 0.45:
				continue
			cand.y = ground_y

		if space:
			var shape_q := PhysicsShapeQueryParameters3D.new()
			shape_q.shape = cap_shape
			shape_q.transform = Transform3D(Basis.IDENTITY, cand + Vector3(0.0, 0.90, 0.0))
			shape_q.collision_mask = 1
			shape_q.exclude = exclude_rids
			var hits: Array[Dictionary] = space.intersect_shape(shape_q, 1)
			if hits.is_empty():
				return {"pos": cand, "rot_y": atan2(dir.x, dir.z)}
		else:
			return {"pos": cand, "rot_y": atan2(dir.x, dir.z)}

	return {"pos": fallback_pos, "rot_y": fallback_rot}

func _refresh_interact_prompt_text() -> void:
	var player = get_node_or_null("Player")
	if not player or not _interact_prompt:
		return
	if _interact_panel and _interact_panel.visible:
		_interact_prompt.visible = false
		return
	if player.has_method("is_seated") and player.is_seated():
		_interact_prompt.text = "[E] or [Space] Stand up"
		_interact_prompt.visible = true
	elif _prop_toast_timer > 0.0:
		_interact_prompt.text = _prop_toast_text
		_interact_prompt.visible = true
	elif not _nearby_targets.is_empty():
		var idx := clampi(_selected_target_idx, 0, _nearby_targets.size() - 1)
		var main_txt := str(_nearby_targets[idx].get("prompt", ""))
		if _nearby_targets.size() > 1:
			var labels: Array[String] = []
			for i in range(mini(_nearby_targets.size(), 4)):
				var s := str(_nearby_targets[i].get("short", ""))
				labels.append(("▶ " + s) if i == idx else s)
			main_txt += "\n[Q] Switch Target (%d/%d):  %s" % [idx + 1, _nearby_targets.size(), "  |  ".join(labels)]
		_interact_prompt.text = main_txt
		_interact_prompt.visible = true
	else:
		_interact_prompt.visible = false

func _setup_weather_and_lanterns() -> void:
	_rain_particles = CPUParticles3D.new()
	_rain_particles.name = "WeatherRain"
	_rain_particles.emitting = false
	_rain_particles.amount = 350
	_rain_particles.lifetime = 0.85
	_rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain_particles.emission_box_extents = Vector3(18.0, 1.0, 18.0)
	_rain_particles.direction = Vector3(0.08, -1.0, 0.04)
	_rain_particles.spread = 3.0
	_rain_particles.initial_velocity_min = 18.0
	_rain_particles.initial_velocity_max = 22.0
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.04, 0.65, 0.04)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.88, 1.0, 0.45)
	mesh.material = mat
	_rain_particles.mesh = mesh
	add_child(_rain_particles)

	var lantern_pts := [
		Vector3(0.0, 0.5, -65.46),
		Vector3(36.36, 0.5, -98.03),
		Vector3(47.11, 0.5, -109.61),
		Vector3(66.63, 0.5, -71.73),
		Vector3(-137.5, 3.2, -50.6),
	]
	for p in lantern_pts:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.72, 0.32)
		l.light_energy = 2.8
		l.omni_range = 14.0
		l.position = p
		l.visible = false
		add_child(l)
		_night_lanterns.append(l)

func _update_weather_visuals(weather_str: String) -> void:
	_current_weather = weather_str
	if not _rain_particles:
		return
	if weather_str == "Heavy Rain":
		_rain_particles.amount = 650
		_rain_particles.emitting = true
	elif weather_str == "Light Rain":
		_rain_particles.amount = 260
		_rain_particles.emitting = true
	else:
		_rain_particles.emitting = false

func _update_rain_follow() -> void:
	if _rain_particles and _rain_particles.emitting:
		var player = get_node_or_null("Player")
		if player:
			_rain_particles.global_position = player.global_position + Vector3(0.0, 14.0, 0.0)

func _setup_village_props() -> void:
	var existing := get_node_or_null("GameplayProps")
	if existing and existing.has_method("populate_village"):
		_props_manager = existing
	else:
		_props_manager = VillagePropsManagerScript.new()
		_props_manager.name = "GameplayProps"
		add_child(_props_manager)
	_props_manager.populate_village(get_node_or_null("Terrain3D"), _night_lanterns)

func _setup_ambient_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientVillageAudio"
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.35
	_ambient_player.stream = gen
	_ambient_player.volume_db = -22.0
	add_child(_ambient_player)
	_ambient_player.play()
	_ambient_playback = _ambient_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _fill_ambient_audio() -> void:
	if not _ambient_playback:
		return
	var frames := _ambient_playback.get_frames_available()
	if frames <= 0:
		return
	var amp := 0.04 if ("Rain" in _current_weather) else 0.012
	for _i in range(mini(frames, 512)):
		var s := randf_range(-amp, amp)
		_ambient_playback.push_frame(Vector2(s, s))

func _get_group_slot_offset(nid: int, group_ids: Array) -> Vector3:
	if group_ids.size() <= 1:
		return Vector3.ZERO
	var idx := group_ids.find(nid)
	if idx < 0:
		return Vector3.ZERO
	var radius := 2.2 if group_ids.size() >= 3 else 1.6
	var angle := (float(idx) / float(group_ids.size())) * TAU
	return Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)

func snap_all_npcs_to_targets() -> void:
	if _cpp_simulator == null:
		return
	var terrain = get_node_or_null("Terrain3D")
	var npcs_data: Array = _cpp_simulator.get_all_npcs()
	var loc_groups := {}
	for data in npcs_data:
		var lid := str(data.get("location", {}).get("id", ""))
		if not loc_groups.has(lid):
			loc_groups[lid] = []
		loc_groups[lid].append(int(data.get("id", 0)))
	for data in npcs_data:
		var nid := int(data.get("id", 0))
		if not _npcs_by_id.has(nid):
			continue
		var npc = _npcs_by_id[nid]
		if not is_instance_valid(npc):
			continue
		var loc: Dictionary = data.get("location", {})
		var lid := str(loc.get("id", ""))
		var center := Vector3(float(loc.get("x", 0.0)), float(loc.get("y", 0.0)), float(loc.get("z", 0.0)))
		var p := center + _get_group_slot_offset(nid, loc_groups.get(lid, []))
		if terrain and terrain.has_method("get_data") and terrain.get_data():
			var th: float = terrain.get_data().get_height(p)
			if not is_nan(th) and th > -100.0:
				p.y = th
		npc.global_position = p
		npc.target_position = p
		if npc.has_method("set_look_center"):
			npc.set_look_center(center)
		if npc.has_method("_snap_to_ground"):
			npc._snap_to_ground(true)

# Speed controls
func set_speed_1x() -> void: sim_speed_multiplier = 1.0; sim_paused = false
func set_speed_2x() -> void: sim_speed_multiplier = 2.0; sim_paused = false
func set_speed_5x() -> void: sim_speed_multiplier = 5.0; sim_paused = false
func toggle_pause() -> void: sim_paused = not sim_paused

func _notify_sim_player_prop_action(p_data: Dictionary) -> void:
	if not _cpp_simulator or not _cpp_simulator.has_method("report_player_action"):
		return
	var lbl := str(p_data.get("label", "")).to_lower()
	var tag := ""
	var loc_id := "town_square"
	if "alarm bell" in lbl:
		tag = "alarm_bell"
		loc_id = "town_square"
	elif "signal beacon" in lbl:
		tag = "watchtower_beacon"
		loc_id = "ne_watchtower"
	elif "smuggler" in lbl:
		tag = "smuggler_cache"
		loc_id = "forest_3"
	elif "caravan ledger" in lbl or "caravan goods" in lbl:
		tag = "caravan_ledger"
		loc_id = "forest_2"
	elif "gatehouse strongbox" in lbl or "gatehouse entry log" in lbl:
		tag = "gatehouse_strongbox"
		loc_id = "castle_gate"
	elif "ship arrival ledger" in lbl or "harbormaster" in lbl:
		tag = "ship_ledger"
		loc_id = "north_pier"
	elif "royal proclamation" in lbl:
		tag = "royal_proclamation"
		loc_id = "castle_keep"
	if tag != "":
		_cpp_simulator.report_player_action(tag, loc_id)
