extends Node3D

const NPCCharacter3D = preload("res://scripts/npc_character_3d.gd")
const VILLAGER_IDS: Array[int] = [1, 2, 3, 4, 5]

@onready var camera = $Camera3D
@onready var world_env = $WorldEnvironment
@onready var sun_light = $DirectionalLight3D

# UI Nodes
@onready var time_label = $UI/TopPanel/HBox/TimeLabel
@onready var date_label = $UI/TopPanel/HBox/DateLabel
@onready var inspector_panel = $UI/InspectorPanel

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

var _npcs_by_id: Dictionary = {}
var _selected_npc: Node3D = null

# Simulation state
var sim_minute: int = 0
var sim_hour: int = 6
var sim_day: int = 1
var sim_speed_multiplier: float = 1.0
var sim_paused: bool = false
var _accumulated_time: float = 0.0
var _cpp_simulator: Node = null

func _ready() -> void:
	_bind_ui_elements()

	# Connect Native C++ GDExtension LivingRealmsSimulator if registered
	if ClassDB.class_exists("LivingRealmsSimulator"):
		_cpp_simulator = ClassDB.instantiate("LivingRealmsSimulator")
		add_child(_cpp_simulator)
		print("[VillageManager] Native C++ LivingRealmsSimulator connected successfully.")

	if not has_node("VillageStructures"):
		_build_village_environment()

	_load_initial_world_state()

	if camera and camera.has_signal("npc_selected"):
		camera.npc_selected.connect(_on_npc_selected)

	if inspector_panel:
		inspector_panel.visible = false
		var close_btn = inspector_panel.find_child("CloseBtn", true, false)
		if close_btn and not close_btn.pressed.is_connected(deselect_villager):
			close_btn.pressed.connect(deselect_villager)

func _bind_ui_elements() -> void:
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
			KEY_ESCAPE:
				deselect_villager()
				get_viewport().set_input_as_handled()
			KEY_F:
				focus_camera_on_selected()
				get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not sim_paused:
		_accumulated_time += delta * sim_speed_multiplier
		if _accumulated_time >= 1.0: # 1 real second = 5 simulation minutes
			var minutes_to_advance = int(_accumulated_time) * 5
			_accumulated_time = fmod(_accumulated_time, 1.0)
			_advance_simulation(minutes_to_advance)

	if _selected_npc and is_instance_valid(_selected_npc):
		_update_inspector_ui(_selected_npc.get_npc_data())

func _advance_simulation(minutes: int) -> void:
	if _cpp_simulator != null:
		# 100% C++ Engine Stepping
		_cpp_simulator.step_simulation(minutes)
		_sync_from_cpp_simulator()
	else:
		sim_minute += minutes
		while sim_minute >= 60:
			sim_minute -= 60
			sim_hour += 1
			if sim_hour >= 24:
				sim_hour = 0
				sim_day += 1

		_update_sun_and_lighting()

		if time_label:
			time_label.text = "%02d:%02d (%s)" % [sim_hour, sim_minute, _get_time_of_day_name()]
		if date_label:
			date_label.text = "Day %d" % sim_day

func _sync_from_cpp_simulator() -> void:
	if not _cpp_simulator:
		return
	var clock = _cpp_simulator.get_clock_info()
	sim_hour = int(clock.get("hour", 6))
	sim_minute = int(clock.get("minute", 0))
	sim_day = int(clock.get("day", 1))

	var npcs_data = _cpp_simulator.get_all_npcs()
	for data in npcs_data:
		var nid = int(data.get("id", 0))
		if _npcs_by_id.has(nid):
			var npc = _npcs_by_id[nid]
			if is_instance_valid(npc):
				var loc = data.get("location", {})
				npc.target_position = Vector3(loc.get("x", 0.0), loc.get("y", 0.0), loc.get("z", 0.0))
				npc.update_routine_activity(data.get("activity", {}))
				var needs = data.get("needs", {})
				npc.update_needs(float(needs.get("hunger", 0.0)), float(needs.get("energy", 100.0)))

	_update_sun_and_lighting()

	if time_label:
		time_label.text = "%02d:%02d (%s)" % [sim_hour, sim_minute, clock.get("timeOfDay", "Day")]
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

	# Light intensity & color
	if sim_hour >= 6 and sim_hour < 18:
		sun_light.light_energy = 1.4
		sun_light.light_color = Color(1.0, 0.95, 0.88)
	elif sim_hour >= 18 and sim_hour < 20: # Dusk
		sun_light.light_energy = 0.8
		sun_light.light_color = Color(1.0, 0.6, 0.3)
	elif sim_hour >= 5 and sim_hour < 6: # Dawn
		sun_light.light_energy = 0.6
		sun_light.light_color = Color(1.0, 0.7, 0.5)
	else: # Night
		sun_light.light_energy = 0.15
		sun_light.light_color = Color(0.4, 0.5, 0.8)

func _load_world_state_from_json() -> void:
	var path = "res://world_state.json"
	if not FileAccess.file_exists(path):
		return
	var file = FileAccess.open(path, FileAccess.READ)
	if not file:
		return
	var json = JSON.new()
	if json.parse(file.get_as_text()) != OK:
		return
	var data = json.data
	if not data is Dictionary:
		return

	var clock = data.get("clock", {})
	if clock is Dictionary:
		if time_label:
			time_label.text = "%s (%s)" % [clock.get("formattedTime", "06:00"), clock.get("timeOfDay", "Dawn")]
		if date_label:
			date_label.text = str(clock.get("formattedDate", "Day 1"))

	var npcs_data = data.get("npcs", [])
	for npc_data in npcs_data:
		var nid = int(npc_data.get("id", 0))
		if _npcs_by_id.has(nid):
			var npc = _npcs_by_id[nid]
			if is_instance_valid(npc):
				var loc = npc_data.get("location", {})
				npc.target_position = Vector3(loc.get("x", 0.0), loc.get("y", 0.0), loc.get("z", 0.0))
				npc.update_routine_activity(npc_data.get("activity", {}))
				var needs = npc_data.get("needs", {})
				npc.update_needs(float(needs.get("hunger", 0.0)), float(needs.get("energy", 100.0)))
				var wallet = npc_data.get("wallet", {})
				if npc.has_node("WalletLabel3D"):
					npc.get_node("WalletLabel3D").text = str(wallet.get("formatted", ""))

## Reconciled Initial State Loader (Handles both pre-serialized & dynamic nodes)
func _load_initial_world_state() -> void:
	var villagers_node = get_node_or_null("Villagers")
	if villagers_node == null:
		villagers_node = Node3D.new()
		villagers_node.name = "Villagers"
		add_child(villagers_node)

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

	if npcs_data.is_empty():
		_spawn_default_villagers()
		return

	for data in npcs_data:
		_bind_or_spawn_npc(data)

	if _cpp_simulator != null:
		_sync_from_cpp_simulator()
	else:
		_load_world_state_from_json()

func _bind_or_spawn_npc(data: Dictionary) -> void:
	var villagers_node = get_node_or_null("Villagers")
	if villagers_node == null:
		villagers_node = Node3D.new()
		villagers_node.name = "Villagers"
		add_child(villagers_node)

	var nid: int = int(data.get("id", 0))
	var nname: String = str(data.get("name", ""))
	var npc: Node3D = null

	if nname != "" and villagers_node.has_node(nname):
		npc = villagers_node.get_node(nname)
	else:
		npc = Node3D.new()
		npc.name = nname if nname != "" else "NPC_%d" % nid
		npc.set_script(NPCCharacter3D)
		villagers_node.add_child(npc)

	if npc.has_method("initialize"):
		npc.initialize(data)
	_npcs_by_id[nid] = npc

func _spawn_default_villagers() -> void:
	var list = [
		{
			"id": 1, "name": "Karan", "age": 35, "occupation": "Blacksmith",
			"home": "residential_karan", "workplace": "blacksmith_workshop",
			"shortTermGoal": "Complete customer orders",
			"longTermGoal": "Expand workshop to be the premier smithy",
			"personality": {"hardworking": 0.85, "honesty": 0.75, "courage": 0.65, "greed": 0.45, "sociability": 0.45, "aggression": 0.3},
			"wallet": {"formatted": "35g 0s 0c", "gold": 35},
			"needs": {"hunger": 15.0, "energy": 95.0, "social": 75.0, "safety": 95.0},
			"location": {"x": -18.0, "y": 0.0, "z": 8.0},
			"activity": {"type": "Working", "detail": "Warming forge hearth"}
		},
		{
			"id": 2, "name": "Aditya", "age": 28, "occupation": "Farmer",
			"home": "farmhouse", "workplace": "farm_fields",
			"shortTermGoal": "Maintain food production",
			"longTermGoal": "Expand farmland and purchase cattle",
			"personality": {"hardworking": 0.8, "honesty": 0.85, "courage": 0.55, "greed": 0.3, "sociability": 0.75, "aggression": 0.15},
			"wallet": {"formatted": "12g 0s 0c", "gold": 12},
			"needs": {"hunger": 15.0, "energy": 95.0, "social": 75.0, "safety": 95.0},
			"location": {"x": 25.0, "y": 0.0, "z": -20.0},
			"activity": {"type": "Working", "detail": "Inspecting seed baskets"}
		},
		{
			"id": 3, "name": "Omkar", "age": 42, "occupation": "Merchant",
			"home": "residential_omkar", "workplace": "marketplace",
			"shortTermGoal": "Increase daily trading margin",
			"longTermGoal": "Become the wealthiest merchant in the region",
			"personality": {"hardworking": 0.7, "honesty": 0.55, "courage": 0.5, "greed": 0.85, "sociability": 0.9, "aggression": 0.3},
			"wallet": {"formatted": "60g 0s 0c", "gold": 60},
			"needs": {"hunger": 15.0, "energy": 95.0, "social": 75.0, "safety": 95.0},
			"location": {"x": 14.0, "y": 0.0, "z": 5.0},
			"activity": {"type": "Trading", "detail": "Reviewing trade manifests"}
		},
		{
			"id": 4, "name": "Aishwarya", "age": 30, "occupation": "Healer",
			"home": "residential_aishwarya", "workplace": "healing_house",
			"shortTermGoal": "Maintain herb supplies",
			"longTermGoal": "Establish respected Ayurvedic healing center",
			"personality": {"hardworking": 0.75, "honesty": 0.9, "courage": 0.65, "greed": 0.15, "sociability": 0.8, "aggression": 0.1},
			"wallet": {"formatted": "25g 0s 0c", "gold": 25},
			"needs": {"hunger": 15.0, "energy": 95.0, "social": 75.0, "safety": 95.0},
			"location": {"x": -12.0, "y": 0.0, "z": -15.0},
			"activity": {"type": "Working", "detail": "Sorting dried tulsi & neem"}
		},
		{
			"id": 5, "name": "Prashant", "age": 33, "occupation": "Village Guard",
			"home": "residential_prashant", "workplace": "guard_barracks",
			"shortTermGoal": "Ensure village safety",
			"longTermGoal": "Become the most trusted guard captain",
			"personality": {"hardworking": 0.85, "honesty": 0.85, "courage": 0.9, "greed": 0.25, "sociability": 0.55, "aggression": 0.35},
			"wallet": {"formatted": "20g 0s 0c", "gold": 20},
			"needs": {"hunger": 15.0, "energy": 95.0, "social": 75.0, "safety": 95.0},
			"location": {"x": 0.0, "y": 0.0, "z": 25.0},
			"activity": {"type": "Patrolling", "detail": "Polishing brass spearhead"}
		}
	]
	for npc_data in list:
		_bind_or_spawn_npc(npc_data)

## Public Selection API (Used by Input & Automated Tests)
func select_villager(id: int) -> bool:
	if not _npcs_by_id.has(id):
		return false
	var npc = _npcs_by_id[id]
	if not is_instance_valid(npc):
		return false
	_set_selected_npc(npc)
	return true

func select_villager_by_index(idx: int) -> bool:
	if idx >= 0 and idx < VILLAGER_IDS.size():
		return select_villager(VILLAGER_IDS[idx])
	elif idx >= 1 and idx <= VILLAGER_IDS.size():
		return select_villager(VILLAGER_IDS[idx - 1])
	return false

func cycle_villager(forward: bool = true) -> Node3D:
	if VILLAGER_IDS.is_empty():
		return null

	var current_idx = -1
	if _selected_npc and is_instance_valid(_selected_npc):
		current_idx = VILLAGER_IDS.find(_selected_npc.npc_id)

	var next_idx = 0
	if current_idx != -1:
		var step = 1 if forward else -1
		next_idx = (current_idx + step + VILLAGER_IDS.size()) % VILLAGER_IDS.size()

	select_villager(VILLAGER_IDS[next_idx])
	return _selected_npc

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
	elif camera and camera.has_method("focus_on_position"):
		camera.focus_on_position(_selected_npc.global_position)

func get_selected_villager() -> Node3D:
	return _selected_npc

func is_inspector_open() -> bool:
	return inspector_panel != null and inspector_panel.visible

func _on_npc_selected(npc_node: Node3D) -> void:
	_set_selected_npc(npc_node)

func _set_selected_npc(npc_node: Node3D) -> void:
	if _selected_npc and is_instance_valid(_selected_npc):
		_selected_npc.set_selected(false)

	_selected_npc = npc_node
	if _selected_npc and is_instance_valid(_selected_npc):
		_selected_npc.set_selected(true)
		if inspector_panel:
			inspector_panel.visible = true
		_update_inspector_ui(_selected_npc.get_npc_data())

## Rich Inspector Panel Update
func _update_inspector_ui(data: Dictionary) -> void:
	var v_name = data.get("name", "Unknown")
	var v_age = data.get("age", 0)
	var v_occ = data.get("occupation", "Villager")
	var wallet_data = data.get("wallet", {})
	var act = data.get("activity", {})
	var act_type = act.get("type", "Idle")
	var act_detail = act.get("detail", "")

	if inspector_name:
		inspector_name.text = "%s (%d yrs)" % [v_name, v_age]
	if inspector_occ:
		inspector_occ.text = "Role: %s" % v_occ
	if inspector_loc:
		inspector_loc.text = "Location: %s" % _get_friendly_location_name(_selected_npc)
	if inspector_wallet:
		inspector_wallet.text = "Funds: %s" % wallet_data.get("formatted", "0g")
	if inspector_act:
		inspector_act.text = "Routine: %s\nDetail: %s" % [act_type, act_detail]
	if inspector_dialogue:
		inspector_dialogue.text = _get_villager_dialogue(v_name, v_occ, act_type)
	if inspector_goals:
		inspector_goals.text = "Short-term: %s\nLong-term: %s" % [
			data.get("shortTermGoal", "-"),
			data.get("longTermGoal", "-")
		]
	if inspector_personality:
		var p = data.get("personality", {})
		inspector_personality.text = "Work: %.2f | Honest: %.2f | Brave: %.2f\nGreed: %.2f | Social: %.2f | Aggro: %.2f" % [
			p.get("hardworking", 0.5), p.get("honesty", 0.5), p.get("courage", 0.5),
			p.get("greed", 0.5), p.get("sociability", 0.5), p.get("aggression", 0.5)
		]

	var n = data.get("needs", {})
	var hunger_val = n.get("hunger", 0.0)
	var energy_val = n.get("energy", 100.0)
	var social_val = n.get("social", 50.0)

	if health_bar:
		health_bar.value = clamp(100.0 - (hunger_val * 0.3), 0.0, 100.0)
	if hunger_bar:
		hunger_bar.value = hunger_val
	if energy_bar:
		energy_bar.value = energy_val
	if social_bar:
		social_bar.value = social_val

func _get_friendly_location_name(npc: Node3D) -> String:
	if not npc: return "Village"
	var pos = npc.global_position
	if pos.distance_to(Vector3(0, 0, 0)) < 7.0:
		return "Town Square Well Plaza"
	elif pos.distance_to(Vector3(-18, 0, 8)) < 8.0:
		return "Karan's Blacksmith Forge"
	elif pos.distance_to(Vector3(25, 0, -20)) < 12.0:
		return "Aditya's Farmland & Farmhouse"
	elif pos.distance_to(Vector3(14, 0, 5)) < 8.0:
		return "Omkar's Marketplace Bazaar"
	elif pos.distance_to(Vector3(-12, 0, -15)) < 8.0:
		return "Aishwarya's Healing Clinic & Garden"
	elif pos.distance_to(Vector3(0, 0, 25)) < 10.0:
		return "Prashant's Guard Barracks & Watchtower"
	return "Village Grounds (%.1f, %.1f)" % [pos.x, pos.z]

func _get_villager_dialogue(v_name: String, occ: String, act_type: String) -> String:
	match occ:
		"Blacksmith":
			if act_type == "Eating": return "\"Hearty roti fuels a long day at the anvil.\""
			elif act_type == "Sleeping": return "\"Zzz... (hammer clinking softly in dreams)...\""
			elif act_type == "Socializing": return "\"The iron ore from the ridge has been remarkably clean.\""
			return "\"The forge fire never lies. Hard steel takes patience and heat.\""
		"Farmer":
			if act_type == "Eating": return "\"Nothing beats fresh lentils after a morning behind the plough.\""
			elif act_type == "Sleeping": return "\"Zzz... (dreaming of rain clouds over wheat fields)...\""
			elif act_type == "Socializing": return "\"The monsoon came just at the right hour for our seedlings.\""
			return "\"The soil provides for those who wake before the sun.\""
		"Merchant":
			if act_type == "Eating": return "\"Rich saffron spices make even simple food feel like a feast.\""
			elif act_type == "Sleeping": return "\"Zzz... (counting brass and silver coins)...\""
			elif act_type == "Socializing": return "\"Fascinating news from the southern river caravan today.\""
			return "\"Every spice and silk has a story, and every story has a fair price.\""
		"Healer":
			if act_type == "Eating": return "\"Warm herbal broth restores balance to body and mind.\""
			elif act_type == "Sleeping": return "\"Zzz... (surrounded by dried lavender and tulsi)...\""
			elif act_type == "Socializing": return "\"Prevention and gentle care preserve life best, friends.\""
			return "\"From neem leaves to mountain herbs, nature offers relief to all.\""
		"Village Guard":
			if act_type == "Eating": return "\"A quick meal between patrols. Discipline keeps us sharp.\""
			elif act_type == "Sleeping": return "\"Zzz... (spear within arm's reach)...\""
			elif act_type == "Socializing": return "\"Perimeter reports confirm peaceful roads tonight.\""
			return "\"A sharp spear and a vigilant eye keep our homes peaceful.\""
	return "\"Greetings, traveler. May peace be upon our village.\""

# Speed control signals
func _on_pause_pressed() -> void:
	sim_paused = !sim_paused

func _on_speed_1x_pressed() -> void:
	sim_speed_multiplier = 1.0
	sim_paused = false

func _on_speed_5x_pressed() -> void:
	sim_speed_multiplier = 5.0
	sim_paused = false

func _on_speed_10x_pressed() -> void:
	sim_speed_multiplier = 10.0
	sim_paused = false

# Procedural 3D Medieval Indian Village Generation (Fallback when VillageStructures is not present)
func _build_village_environment() -> void:
	var world_root = Node3D.new()
	world_root.name = "VillageStructures"
	add_child(world_root)

	var ground = MeshInstance3D.new()
	var ground_mesh = PlaneMesh.new()
	ground_mesh.size = Vector2(160.0, 160.0)
	ground.mesh = ground_mesh
	var ground_mat = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.32, 0.45, 0.22)
	ground_mat.roughness = 0.95
	ground.material_override = ground_mat
	world_root.add_child(ground)

	_build_town_square(world_root, Vector3(0.0, 0.0, 0.0))
	_build_blacksmith(world_root, Vector3(-18.0, 0.0, 8.0))
	_build_farmland(world_root, Vector3(25.0, 0.0, -20.0))
	_build_marketplace(world_root, Vector3(14.0, 0.0, 5.0))
	_build_healing_house(world_root, Vector3(-12.0, 0.0, -15.0))
	_build_guard_barracks(world_root, Vector3(0.0, 0.0, 25.0))
	_build_perimeter_forest(world_root)

func _build_town_square(parent: Node3D, pos: Vector3) -> void:
	var plaza = MeshInstance3D.new()
	var plaza_mesh = CylinderMesh.new()
	plaza_mesh.top_radius = 8.0
	plaza_mesh.bottom_radius = 8.0
	plaza_mesh.height = 0.15
	plaza.mesh = plaza_mesh
	plaza.position = pos + Vector3(0.0, 0.075, 0.0)
	var stone_mat = StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.65, 0.60, 0.52)
	plaza.material_override = stone_mat
	parent.add_child(plaza)

	var well = MeshInstance3D.new()
	var well_mesh = CylinderMesh.new()
	well_mesh.top_radius = 1.4
	well_mesh.bottom_radius = 1.5
	well_mesh.height = 1.1
	well.mesh = well_mesh
	well.position = pos + Vector3(0.0, 0.6, 0.0)
	var well_mat = StandardMaterial3D.new()
	well_mat.albedo_color = Color(0.45, 0.42, 0.40)
	well.material_override = well_mat
	parent.add_child(well)

	var roof = MeshInstance3D.new()
	var roof_mesh = CylinderMesh.new()
	roof_mesh.top_radius = 0.1
	roof_mesh.bottom_radius = 1.8
	roof_mesh.height = 1.0
	roof.mesh = roof_mesh
	roof.position = pos + Vector3(0.0, 2.5, 0.0)
	var roof_mat = StandardMaterial3D.new()
	roof_mat.albedo_color = Color(0.65, 0.35, 0.20)
	roof.material_override = roof_mat
	parent.add_child(roof)

func _build_blacksmith(parent: Node3D, pos: Vector3) -> void:
	var house = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(7.0, 4.0, 6.0)
	house.mesh = box
	house.position = pos + Vector3(0.0, 2.0, 0.0)
	var wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.38, 0.35, 0.34)
	house.material_override = wall_mat
	parent.add_child(house)

	var chimney = MeshInstance3D.new()
	var chim_mesh = BoxMesh.new()
	chim_mesh.size = Vector3(1.2, 5.5, 1.2)
	chimney.mesh = chim_mesh
	chimney.position = pos + Vector3(2.5, 2.75, 1.5)
	var chim_mat = StandardMaterial3D.new()
	chim_mat.albedo_color = Color(0.25, 0.23, 0.22)
	chimney.material_override = chim_mat
	parent.add_child(chimney)

	var anvil = MeshInstance3D.new()
	var anvil_mesh = BoxMesh.new()
	anvil_mesh.size = Vector3(1.0, 0.9, 0.6)
	anvil.mesh = anvil_mesh
	anvil.position = pos + Vector3(0.0, 0.45, 4.2)
	var anvil_mat = StandardMaterial3D.new()
	anvil_mat.albedo_color = Color(0.18, 0.18, 0.20)
	anvil_mat.metallic = 0.8
	anvil.material_override = anvil_mat
	parent.add_child(anvil)

	_create_location_sign(parent, pos + Vector3(0.0, 4.5, 3.1), "Karan's Blacksmith Forge")

func _build_farmland(parent: Node3D, pos: Vector3) -> void:
	var cottage = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(6.0, 3.5, 5.0)
	cottage.mesh = box
	cottage.position = pos + Vector3(-7.0, 1.75, 4.0)
	var mud_mat = StandardMaterial3D.new()
	mud_mat.albedo_color = Color(0.68, 0.52, 0.38)
	cottage.material_override = mud_mat
	parent.add_child(cottage)

	for i in range(3):
		for j in range(2):
			var plot = MeshInstance3D.new()
			var plot_mesh = BoxMesh.new()
			plot_mesh.size = Vector3(4.5, 0.2, 5.5)
			plot.mesh = plot_mesh
			plot.position = pos + Vector3(i * 6.0, 0.1, -j * 7.0)
			var soil_mat = StandardMaterial3D.new()
			soil_mat.albedo_color = Color(0.28, 0.18, 0.12)
			plot.material_override = soil_mat
			parent.add_child(plot)

	_create_location_sign(parent, pos + Vector3(0.0, 3.5, 4.0), "Aditya's Agricultural Fields")

func _build_marketplace(parent: Node3D, pos: Vector3) -> void:
	var shop = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(8.0, 4.0, 5.0)
	shop.mesh = box
	shop.position = pos + Vector3(0.0, 2.0, 0.0)
	var wood_mat = StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.55, 0.40, 0.28)
	shop.material_override = wood_mat
	parent.add_child(shop)

	var canopy = MeshInstance3D.new()
	var can_mesh = BoxMesh.new()
	can_mesh.size = Vector3(7.5, 0.1, 3.5)
	canopy.mesh = can_mesh
	canopy.position = pos + Vector3(0.0, 3.0, 3.5)
	canopy.rotation_degrees.x = 15.0
	var canopy_mat = StandardMaterial3D.new()
	canopy_mat.albedo_color = Color(0.92, 0.45, 0.15)
	canopy.material_override = canopy_mat
	parent.add_child(canopy)

	_create_location_sign(parent, pos + Vector3(0.0, 4.5, 3.0), "Omkar's Trading Bazaar")

func _build_healing_house(parent: Node3D, pos: Vector3) -> void:
	var clinic = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(7.0, 3.8, 6.0)
	clinic.mesh = box
	clinic.position = pos + Vector3(0.0, 1.9, 0.0)
	var white_mat = StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.92, 0.90, 0.85)
	clinic.material_override = white_mat
	parent.add_child(clinic)

	var herb_bed = MeshInstance3D.new()
	var bed_mesh = BoxMesh.new()
	bed_mesh.size = Vector3(5.0, 0.3, 3.0)
	herb_bed.mesh = bed_mesh
	herb_bed.position = pos + Vector3(0.0, 0.15, 5.0)
	var herb_mat = StandardMaterial3D.new()
	herb_mat.albedo_color = Color(0.20, 0.55, 0.35)
	herb_bed.material_override = herb_mat
	parent.add_child(herb_bed)

	_create_location_sign(parent, pos + Vector3(0.0, 4.2, 3.5), "Aishwarya's Healing House")

func _build_guard_barracks(parent: Node3D, pos: Vector3) -> void:
	var barracks = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(8.0, 4.5, 6.0)
	barracks.mesh = box
	barracks.position = pos + Vector3(0.0, 2.25, 0.0)
	var stone_mat = StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.48, 0.46, 0.45)
	barracks.material_override = stone_mat
	parent.add_child(barracks)

	var tower = MeshInstance3D.new()
	var tower_mesh = CylinderMesh.new()
	tower_mesh.top_radius = 2.0
	tower_mesh.bottom_radius = 2.4
	tower_mesh.height = 9.0
	tower.mesh = tower_mesh
	tower.position = pos + Vector3(6.5, 4.5, 0.0)
	tower.material_override = stone_mat
	parent.add_child(tower)

	_create_location_sign(parent, pos + Vector3(0.0, 5.2, 3.2), "Prashant's Guard Post & Watchtower")

func _build_perimeter_forest(parent: Node3D) -> void:
	var tree_mat = StandardMaterial3D.new()
	tree_mat.albedo_color = Color(0.18, 0.40, 0.15)
	var trunk_mat = StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.35, 0.25, 0.18)

	for i in range(35):
		var angle = (i / 35.0) * TAU
		var dist = randf_range(45.0, 65.0)
		var tree_pos = Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)

		var trunk = MeshInstance3D.new()
		var t_mesh = CylinderMesh.new()
		t_mesh.top_radius = 0.3
		t_mesh.bottom_radius = 0.4
		t_mesh.height = 3.0
		trunk.mesh = t_mesh
		trunk.position = tree_pos + Vector3(0.0, 1.5, 0.0)
		trunk.material_override = trunk_mat
		parent.add_child(trunk)

		var foliage = MeshInstance3D.new()
		var f_mesh = CylinderMesh.new()
		f_mesh.top_radius = 0.1
		f_mesh.bottom_radius = 2.2
		f_mesh.height = 4.5
		foliage.mesh = f_mesh
		foliage.position = tree_pos + Vector3(0.0, 4.5, 0.0)
		foliage.material_override = tree_mat
		parent.add_child(foliage)

func _create_location_sign(parent: Node3D, pos: Vector3, label_text: String) -> void:
	var sign_lbl = Label3D.new()
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_lbl.no_depth_test = false
	sign_lbl.font_size = 28
	sign_lbl.outline_size = 6
	sign_lbl.outline_modulate = Color.BLACK
	sign_lbl.modulate = Color(1.0, 0.9, 0.7)
	sign_lbl.text = label_text
	sign_lbl.position = pos
	parent.add_child(sign_lbl)
