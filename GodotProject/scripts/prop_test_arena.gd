extends Node3D

## Standalone Prop Test Arena for testing 36 new props with Player + 2 controllable NPCs.

const AnimTreeHelper = preload("res://scripts/character_anim_tree.gd")

const PROP_DIRS := [
	"res://assets/props/kaykit_tools/",
	"res://assets/props/kaykit_dungeon/",
	"res://assets/props/medieval_village/",
	"res://assets/props/fantasy_megakit/",
]

# [prop_file, label, category, npc_anim_pool, player_msg]
const TEST_PROPS := [
	["Bed_Twin2", "Twin Bed", "sleep", ["Sleeping_Idle_1", "Laying_Sleeping"], "Trying to sleep -> deep sleep -> Getting_Up on stand."],
	["Bookcase_2", "Library Bookcase", "read", ["Look_Around_1", "Look_Around_2", "Pick_Up_Object"], "Browsing village chronicles & herbalist books."],
	["BookStand", "Reading Lectern", "read", ["Writing", "Pointing"], "Reading & annotating the open tome on the lectern."],
	["Book_7", "Open Lore Tome", "read", ["Writing", "Pointing"], "Writing notes on ancient village recipes."],
	["BookGroup_Medium_1", "Book Stack", "read", ["Pick_Up_Object", "Writing"], "Sorting & writing in stacked ledgers."],
	["Cabinet", "Supply Cabinet", "loot", ["Opening_A_Lid", "Pick_Up_Object"], "Opening cabinet doors to check stored rations."],
	["Cage_Small", "Iron Cage", "loot", ["Kneeling_Inspect", "Look_Around_1", "Look_Around_2"], "Kneeling & inspecting the guard's transport cage."],
	["CandleStick_Triple", "Triple Candelabra", "light", ["Interact", "Pick_Up_Object"], "Toggled candelabra candles."],
	["Chandelier", "Iron Chandelier", "light", ["Pulling_Lever", "Pointing"], "Toggled chandelier hall lights."],
	["Crate_Metal", "Reinforced Crate", "loot", ["Opening_A_Lid", "Push"], "Opening & inspecting iron-bound supply crate."],
	["Nightstand_Shelf", "Nightstand", "loot", ["Opening_A_Lid", "Pick_Up_Object"], "Checking bedside drawer and shelf."],
	["Peg_Rack", "Coat & Tool Rack", "craft", ["Pick_Up_Object", "Waving_1"], "Hanging or grabbing gear from the wall rack."],
	["Chain_Coil", "Iron Chain Coil", "craft", ["Kneeling_Inspect", "Pick_Up_Ground"], "Kneeling & checking heavy chain links."],
	["Rope_2", "Coiled Rope", "craft", ["Kneeling_Inspect", "Pick_Up_Ground"], "Testing hemp rope tension on the ground."],
	["Shelf_Arch", "Apothecary Arch Shelf", "alchemy", ["Pick_Up_Object", "Pick_Fruit"], "Picking dried herbs and vials from the arch shelf."],
	["Shelf_Simple", "Workshop Shelf", "craft", ["Pick_Up_Object", "Pointing"], "Organizing tools and spare parts on the shelf."],
	["SmallBottles_1", "Potion Vial Rack", "alchemy", ["Pick_Up_Object", "Standing_Drinking"], "Inspecting & sampling small tonic vials."],
	["Potion_4", "Elixir Flask", "alchemy", ["Standing_Drinking", "Cheering", "Fist_Pump"], "Drinking herbal elixir & cheering!"],
	["Vase_2", "Clay Amphora", "loot", ["Pick_Up_Ground", "Kneeling_Inspect"], "Inspecting hand-thrown clay storage jar."],
	["Vase_4", "Painted Vase", "loot", ["Pick_Up_Object", "Look_Around_1"], "Admiring glazed village pottery."],
	["Key_Gold", "Golden Key", "loot", ["Pick_Up_Ground", "Pick_Up_Object"], "Picked up & inspected ornate master key."],
	["Banner_2_Cloth", "Guild Banner", "loot", ["Salute", "Pointing", "Cheering"], "Saluting the village guild crest banner."],
	["map", "Village Map", "read", ["Pointing", "Writing", "Look_Around_1"], "Pointing out trade routes & writing notes on the map."],
	["blueprint", "Builder Blueprint", "read", ["Writing", "Pointing"], "Drafting & writing architectural plans."],
	["compass_base", "Drafting Compass", "alchemy", ["Look_Around_1", "Look_Around_2", "Pointing"], "Surveying angles and looking around."],
	["magnifying_glass", "Magnifying Glass", "alchemy", ["Look_Around_1", "Look_Around_2", "Kneeling_Inspect"], "Inspecting fine details and clues."],
	["axe", "Woodcutter Axe", "craft", ["Melee_Axe_Attack", "Digging"], "Testing woodcutter axe horizontal swing!"],
	["mallet", "Carpenter Mallet", "craft", ["Melee_Axe_Attack", "Kneeling_Inspect"], "Hammering timber joints with the mallet."],
	["handdrill", "Hand Drill", "craft", ["Dig_And_Plant", "Kneeling_Inspect"], "Boring timber holes with the hand drill."],
	["bucket_metal", "Quench Bucket", "craft", ["Watering", "Pick_Up_Ground"], "Pouring / watering from the metal bucket."],
	["chest_gold", "Ornate Gold Chest", "loot", ["Opening_A_Lid", "Pick_Up_Ground"], "Opening the locked treasure chest lid!"],
	["keg_decorated", "Reserve Ale Keg", "loot", ["Pulling_Lever", "Standing_Drinking", "Cheering", "Fist_Pump"], "Pulling keg tap, drinking ale & cheering!"],
	["crates_stacked", "Cargo Stack", "loot", ["Pick_Fruit", "Pick_Up_Object", "Push"], "Picking fruit/cargo & stacking crates."],
	["table_long_tablecloth", "Banquet Table", "seat", ["Sitting_Drinking", "Sitting_Cheering_1", "Sitting_Cheering_2", "Sitting_Clap_1", "Sitting_Clap_2", "Sitting_Pointing"], "Sitting: drinking, cheering, clapping & pointing!"],
	["Bell", "Village Alarm Bell", "loot", ["Pulling_Lever", "Waving_1", "Waving_2"], "CLANG! Pulling bell rope & waving!"],
	["MarketStand_2", "Covered Market Stall", "loot", ["Waving_1", "Waving_2", "Beckoning", "Pick_Up_Object"], "Waving & beckoning customers to the stall!"],
]

@onready var player: Node3D = $Player
var _props_root: Node3D
var _prop_entries: Array[Dictionary] = []
var _test_npcs: Array[Dictionary] = []

var _nearby_props: Array[Dictionary] = []
var _selected_prop_idx: int = 0
var _toast_timer: float = 0.0
var _toast_text: String = ""

# UI Controls
var _interact_label: Label
var _npc_select: OptionButton
var _prop_select: OptionButton
var _status_label: Label
var _auto_tour_btn: Button
var _auto_tour: bool = false
var _auto_timer: float = 0.0
var _auto_idx: int = 0

func _ready() -> void:
	_props_root = Node3D.new()
	_props_root.name = "ArenaProps"
	add_child(_props_root)
	_spawn_all_props()
	_spawn_test_npcs()
	_build_hud()

func _load_prop(prop_name: String) -> PackedScene:
	for dir_path in PROP_DIRS:
		for ext in [".gltf", ".glb"]:
			var p: String = dir_path + prop_name + ext
			if ResourceLoader.exists(p):
				return load(p) as PackedScene
	return null

func _spawn_all_props() -> void:
	var cols := 9
	var spacing_x := 4.2
	var spacing_z := 5.5
	var start_x := -float(cols - 1) * spacing_x * 0.5
	var start_z := -6.0

	for i in range(TEST_PROPS.size()):
		var spec: Array = TEST_PROPS[i]
		var pname: String = spec[0]
		var label_txt: String = spec[1]
		var cat: String = spec[2]
		var anim_pool: Array = spec[3]
		var msg: String = spec[4]

		var packed := _load_prop(pname)
		if not packed:
			continue
		var inst := packed.instantiate() as Node3D
		if not inst:
			continue

		var row := i / cols
		var col := i % cols
		var pos := Vector3(start_x + col * spacing_x, 0.0, start_z - row * spacing_z)
		if pname == "Chandelier":
			pos.y = 2.2
		inst.name = "%02d_%s" % [i + 1, pname]
		inst.position = pos
		_props_root.add_child(inst)

		# Collider for non-ceiling props
		if pname != "Chandelier":
			_add_collider(inst)

		# Optional toggleable light for light props
		var light: OmniLight3D = null
		if cat == "light":
			light = OmniLight3D.new()
			light.light_color = Color(1.0, 0.78, 0.35)
			light.light_energy = 3.0
			light.omni_range = 8.0
			light.position = Vector3(0.0, 1.0 if pname != "Chandelier" else -0.4, 0.0)
			inst.add_child(light)

		# Floating 3D nameplate
		var lbl := Label3D.new()
		lbl.text = "%d. %s\n[%s]" % [i + 1, label_txt, cat.to_upper()]
		lbl.position = Vector3(0.0, 2.3 if pname != "Chandelier" else 0.9, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 28
		lbl.outline_size = 6
		lbl.modulate = Color(1.0, 0.94, 0.65)
		inst.add_child(lbl)

		var use_pos := Vector3(pos.x, 0.0, pos.z + 1.15)
		if cat == "seat":
			use_pos = Vector3(pos.x, 0.0, pos.z + 0.35)
		elif cat == "sleep":
			use_pos = Vector3(pos.x, 0.0, pos.z)

		_prop_entries.append({
			"idx": i,
			"name": pname,
			"label": label_txt,
			"cat": cat,
			"anim_pool": anim_pool,
			"msg": msg,
			"node": inst,
			"pos": Vector3(pos.x, 0.0, pos.z),
			"use_pos": use_pos,
			"light": light,
		})

func _add_collider(inst: Node3D) -> void:
	var merged := AABB()
	var has_aabb := false
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		if mi is MeshInstance3D and (mi as MeshInstance3D).mesh:
			var a: AABB = (mi as MeshInstance3D).get_aabb()
			merged = a if not has_aabb else merged.merge(a)
			has_aabb = true
	if not has_aabb or merged.size.length_squared() < 0.001:
		return
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(merged.size.x, 0.25), maxf(merged.size.y, 0.25), maxf(merged.size.z, 0.25))
	cs.shape = box
	cs.position = merged.position + merged.size * 0.5
	sb.add_child(cs)
	inst.add_child(sb)

func _spawn_test_npcs() -> void:
	var specs := [
		{"name": "Aarav (Test Male)", "model": "res://assets/characters/Casual_Male.glb", "pos": Vector3(-3.0, 0.0, 2.0)},
		{"name": "Ananya (Test Female)", "model": "res://assets/characters/Casual_Female.glb", "pos": Vector3(3.0, 0.0, 2.0)},
	]
	var lib = load("res://assets/animations/Universal_Animations_Library.res") if ResourceLoader.exists("res://assets/animations/Universal_Animations_Library.res") else null

	for s in specs:
		var root_n := Node3D.new()
		root_n.name = s["name"]
		root_n.position = s["pos"]
		add_child(root_n)

		var packed := load(s["model"]) as PackedScene
		var model := packed.instantiate() as Node3D
		model.rotation.y = PI
		root_n.add_child(model)

		var ap := AnimationPlayer.new()
		ap.name = "AnimationPlayer"
		model.add_child(ap)
		if lib is AnimationLibrary:
			ap.add_animation_library("", lib)
		for l_anim in ["Idle", "Walk", "Idle_Talking"]:
			if ap.has_animation(l_anim):
				ap.get_animation(l_anim).loop_mode = Animation.LOOP_LINEAR

		var at := AnimTreeHelper.new()
		root_n.add_child(at)
		at.setup(model, ap)

		var lbl := Label3D.new()
		lbl.text = s["name"]
		lbl.position = Vector3(0.0, 2.15, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 28
		lbl.outline_size = 6
		lbl.modulate = Color(0.55, 0.92, 1.0)
		root_n.add_child(lbl)

		_test_npcs.append({
			"name": s["name"],
			"node": root_n,
			"home": s["pos"],
			"target_pos": s["pos"],
			"look_pos": s["pos"] + Vector3(0, 0, -1),
			"anim_ctrl": at,
			"prop_pool": ["Idle"],
			"prop_anim": "Idle",
			"anim_timer": 3.0,
			"prop_label": "Center",
			"prop_cat": "",
			"prop_idx": -1,
			"interacted": false,
			"getting_up_timer": 0.0,
			"state": "idle",
		})

func _build_hud() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)

	_interact_label = Label.new()
	_interact_label.visible = false
	_interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_interact_label.add_theme_font_size_override("font_size", 17)
	_interact_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	_interact_label.add_theme_constant_override("outline_size", 6)
	_interact_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	ui.add_child(_interact_label)
	_interact_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_interact_label.offset_top = -130.0
	_interact_label.offset_bottom = -40.0

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 14.0
	panel.offset_top = 14.0
	panel.offset_right = 370.0
	ui.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "PROP TEST ARENA (36 Props + 2 NPCs)\n[Tab / Esc] Toggle Mouse  |  [Q] Switch  |  [E] Use"
	title.add_theme_font_size_override("font_size", 13)
	vbox.add_child(title)

	_npc_select = OptionButton.new()
	_npc_select.add_item("NPC A: Aarav")
	_npc_select.add_item("NPC B: Ananya")
	_npc_select.add_item("Both NPCs")
	vbox.add_child(_npc_select)

	var hbox_nav := HBoxContainer.new()
	vbox.add_child(hbox_nav)
	var prev_btn := Button.new()
	prev_btn.text = "<"
	prev_btn.pressed.connect(func(): _step_prop(-1))
	hbox_nav.add_child(prev_btn)

	_prop_select = OptionButton.new()
	_prop_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for e in _prop_entries:
		_prop_select.add_item("%d. %s" % [int(e["idx"]) + 1, str(e["label"])])
	hbox_nav.add_child(_prop_select)

	var next_btn := Button.new()
	next_btn.text = ">"
	next_btn.pressed.connect(func(): _step_prop(1))
	hbox_nav.add_child(next_btn)

	var hbox_act := HBoxContainer.new()
	vbox.add_child(hbox_act)
	var send_btn := Button.new()
	send_btn.text = "Send NPC to Prop"
	send_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	send_btn.pressed.connect(_on_send_npc_pressed)
	hbox_act.add_child(send_btn)

	var home_btn := Button.new()
	home_btn.text = "Return Center"
	home_btn.pressed.connect(_on_return_center)
	hbox_act.add_child(home_btn)

	_auto_tour_btn = Button.new()
	_auto_tour_btn.text = "Auto-Tour All Props: OFF"
	_auto_tour_btn.pressed.connect(_toggle_auto_tour)
	vbox.add_child(_auto_tour_btn)

	_status_label = Label.new()
	_status_label.text = "Status: Ready"
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(_status_label)

func _step_prop(delta_idx: int) -> void:
	if _prop_entries.is_empty():
		return
	var n := _prop_select.item_count
	_prop_select.selected = (_prop_select.selected + delta_idx + n) % n
	_on_send_npc_pressed()

func _is_prop_busy(p_idx: int, self_npc_idx: int) -> bool:
	if p_idx < 0 or p_idx >= _prop_entries.size():
		return false
	if _prop_entries[p_idx]["cat"] == "seat":
		return false
	for j in range(_test_npcs.size()):
		if j != self_npc_idx and int(_test_npcs[j]["prop_idx"]) == p_idx:
			return true
	return false

func _on_send_npc_pressed() -> void:
	if _prop_entries.is_empty():
		return
	var base_idx := clampi(_prop_select.selected, 0, _prop_entries.size() - 1)
	var who := _npc_select.selected
	var n_props := _prop_entries.size()
	for i in range(_test_npcs.size()):
		if who == 2 or who == i:
			var p_idx := base_idx
			if _is_prop_busy(p_idx, i):
				for step in range(1, n_props):
					var cand := (base_idx + step) % n_props
					if not _is_prop_busy(cand, i):
						p_idx = cand
						break
			if _test_npcs[i]["prop_cat"] == "sleep" and _test_npcs[i]["prop_idx"] != p_idx:
				var at_old: AnimTreeHelper = _test_npcs[i]["anim_ctrl"]
				_test_npcs[i]["getting_up_timer"] = at_old.get_animation_length("Getting_Up") if at_old else 2.7
			var entry: Dictionary = _prop_entries[p_idx]
			var offset := Vector3(-0.65 if (entry["cat"] == "seat" and who == 2 and i == 0) else (0.65 if (entry["cat"] == "seat" and who == 2 and i == 1) else 0.0), 0.0, 0.0)
			_test_npcs[i]["target_pos"] = entry["use_pos"] + offset
			_test_npcs[i]["look_pos"] = entry["pos"]
			var pool: Array = entry["anim_pool"]
			var chosen_a := str(pool[0]) if entry["cat"] == "sleep" else str(pool[randi() % pool.size()])
			var at_npc: AnimTreeHelper = _test_npcs[i]["anim_ctrl"]
			var dur := at_npc.get_animation_length(chosen_a) if at_npc else 4.0
			_test_npcs[i]["prop_pool"] = pool
			_test_npcs[i]["prop_anim"] = chosen_a
			_test_npcs[i]["anim_timer"] = maxf(dur, 3.0)
			_test_npcs[i]["prop_label"] = entry["label"]
			_test_npcs[i]["prop_cat"] = entry["cat"]
			_test_npcs[i]["prop_idx"] = p_idx
			_test_npcs[i]["interacted"] = false
			_test_npcs[i]["state"] = "moving"

func _on_return_center() -> void:
	_auto_tour = false
	_auto_tour_btn.text = "Auto-Tour All Props: OFF"
	for npc in _test_npcs:
		if npc["prop_cat"] == "sleep":
			var at_old: AnimTreeHelper = npc["anim_ctrl"]
			npc["getting_up_timer"] = at_old.get_animation_length("Getting_Up") if at_old else 2.7
		npc["target_pos"] = npc["home"]
		npc["look_pos"] = npc["home"] + Vector3(0, 0, -1)
		npc["prop_pool"] = ["Idle"]
		npc["prop_anim"] = "Idle"
		npc["prop_label"] = "Center"
		npc["prop_cat"] = ""
		npc["prop_idx"] = -1
		npc["interacted"] = false
		npc["state"] = "moving"

func _toggle_auto_tour() -> void:
	_auto_tour = not _auto_tour
	_auto_tour_btn.text = "Auto-Tour All Props: " + ("ON" if _auto_tour else "OFF")
	_auto_timer = 0.2

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB:
				if player and player.has_method("is_mouse_captured"):
					if player.is_mouse_captured():
						player.release_mouse()
					else:
						player.capture_mouse()
				get_viewport().set_input_as_handled()
			KEY_Q:
				if _nearby_props.size() > 1:
					_selected_prop_idx = (_selected_prop_idx + 1) % _nearby_props.size()
					_refresh_prompt()
				get_viewport().set_input_as_handled()
			KEY_E:
				if player and player.has_method("is_seated") and player.is_seated():
					player.stand_up()
				elif not _nearby_props.is_empty():
					var p: Dictionary = _nearby_props[clampi(_selected_prop_idx, 0, _nearby_props.size() - 1)]
					var pool: Array = p["anim_pool"]
					var chosen_anim := str(pool[randi() % pool.size()])
					if (p["cat"] == "seat" or p["cat"] == "sleep") and player and player.has_method("sit_on_prop"):
						player.sit_on_prop(p["use_pos"], 0.0, chosen_anim)
					else:
						if p["cat"] == "light" and p["light"]:
							(p["light"] as OmniLight3D).visible = not (p["light"] as OmniLight3D).visible
						if player and player.has_method("play_prop_interact"):
							player.play_prop_interact(p["pos"], chosen_anim)
						_toast_text = "%s (%s): %s" % [p["label"], chosen_anim, p["msg"]]
						_toast_timer = 3.5
				get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	# Auto-tour cycling (waits for the full animation duration + travel time)
	if _auto_tour and not _prop_entries.is_empty():
		_auto_timer -= delta
		if _auto_timer <= 0.0:
			_prop_select.selected = _auto_idx % _prop_entries.size()
			_npc_select.selected = 2
			_on_send_npc_pressed()
			var dur := 5.0
			if not _test_npcs.is_empty():
				var at0: AnimTreeHelper = _test_npcs[0]["anim_ctrl"]
				if at0:
					dur = maxf(at0.get_animation_length(str(_test_npcs[0]["prop_anim"])) + 2.5, 5.5)
			_auto_timer = dur
			_auto_idx += 1

	# Move & animate Test NPCs
	var status_lines: Array[String] = []
	for npc in _test_npcs:
		var n: Node3D = npc["node"]
		var target: Vector3 = npc["target_pos"]
		var at: AnimTreeHelper = npc["anim_ctrl"]
		var to_t := Vector3(target.x - n.position.x, 0.0, target.z - n.position.z)
		if float(npc["getting_up_timer"]) > 0.0:
			npc["getting_up_timer"] = float(npc["getting_up_timer"]) - delta
			n.position.y = lerpf(n.position.y, 0.0, clampf(delta * 8.0, 0.0, 1.0))
			at.play_varied_animation("Getting_Up")
			npc["state"] = "Getting_Up from bed"
		elif to_t.length() > 0.2:
			var step := to_t.normalized() * minf(3.2 * delta, to_t.length())
			n.position += step
			n.position.y = lerpf(n.position.y, 0.0, clampf(delta * 10.0, 0.0, 1.0))
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-step.x, -step.z), 8.0 * delta)
			at.travel_to("Locomotion")
			at.set_locomotion_blend(0.5, delta, 8.0)
			npc["state"] = "walking -> %s" % npc["prop_label"]
		else:
			if not bool(npc["interacted"]) and int(npc["prop_idx"]) >= 0:
				npc["interacted"] = true
				var p_entry: Dictionary = _prop_entries[int(npc["prop_idx"])]
				if p_entry["cat"] == "light" and p_entry["light"]:
					(p_entry["light"] as OmniLight3D).visible = not (p_entry["light"] as OmniLight3D).visible
					_toast_text = "%s toggled %s %s!" % [npc["name"].split(" ")[0], p_entry["label"], ("ON" if (p_entry["light"] as OmniLight3D).visible else "OFF")]
					_toast_timer = 3.0
			var target_y := 0.0
			var sleep_yaw := 0.0
			if npc["prop_cat"] == "sleep":
				if str(npc["prop_anim"]) == "Sleeping_Idle_1":
					target_y = 0.52
					sleep_yaw = -PI * 0.5
				else:
					target_y = -0.35
					sleep_yaw = PI
			n.position.y = lerpf(n.position.y, target_y, clampf(delta * 8.0, 0.0, 1.0))
			var lp: Vector3 = npc["look_pos"]
			var to_p := Vector3(lp.x - n.position.x, 0.0, lp.z - n.position.z)
			if npc["prop_cat"] == "sleep":
				n.rotation.y = lerp_angle(n.rotation.y, sleep_yaw, 6.0 * delta)
			elif to_p.length_squared() > 0.01:
				var aim := atan2(-to_p.x, -to_p.z)
				if npc["prop_cat"] == "seat":
					aim += PI
				n.rotation.y = lerp_angle(n.rotation.y, aim, 6.0 * delta)
			npc["anim_timer"] = float(npc["anim_timer"]) - delta
			if float(npc["anim_timer"]) <= 0.0:
				var pool: Array = npc["prop_pool"]
				if npc["prop_cat"] == "sleep":
					npc["prop_anim"] = "Laying_Sleeping"
				elif pool.size() > 1:
					var next_a := str(pool[randi() % pool.size()])
					if next_a == str(npc["prop_anim"]):
						next_a = str(pool[(pool.find(next_a) + 1) % pool.size()])
					npc["prop_anim"] = next_a
				npc["anim_timer"] = maxf(at.get_animation_length(str(npc["prop_anim"])), 3.0)
				at.play_varied_animation(str(npc["prop_anim"]), true)
			else:
				at.play_varied_animation(str(npc["prop_anim"]))
			npc["state"] = "%s (%s)" % [npc["prop_label"], npc["prop_anim"]]
		status_lines.append("%s: %s" % [npc["name"].split(" ")[0], npc["state"]])
	if _status_label:
		_status_label.text = "\n".join(status_lines)

	# Nearby prop prompt for Player
	if _toast_timer > 0.0:
		_toast_timer -= delta
	_nearby_props.clear()
	if player:
		for e in _prop_entries:
			var d := player.global_position.distance_to(e["pos"])
			if d < 3.2:
				var item := e.duplicate()
				item["dist"] = d
				_nearby_props.append(item)
		_nearby_props.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))
	_refresh_prompt()

func _refresh_prompt() -> void:
	if not _interact_label:
		return
	if player and player.has_method("is_seated") and player.is_seated():
		_interact_label.text = "[E] or [Space] Stand up"
		_interact_label.visible = true
	elif _toast_timer > 0.0:
		_interact_label.text = _toast_text
		_interact_label.visible = true
	elif not _nearby_props.is_empty():
		var idx := clampi(_selected_prop_idx, 0, _nearby_props.size() - 1)
		var p: Dictionary = _nearby_props[idx]
		var verb := "Sit on" if p["cat"] == "seat" else ("Toggle" if p["cat"] == "light" else "Use")
		var txt := "[E] %s %s" % [verb, p["label"]]
		if _nearby_props.size() > 1:
			var shorts: Array[String] = []
			for i in range(mini(_nearby_props.size(), 4)):
				shorts.append(("▶ " + str(_nearby_props[i]["label"])) if i == idx else str(_nearby_props[i]["label"]))
			txt += "\n[Q] Switch (%d/%d):  %s" % [idx + 1, _nearby_props.size(), "  |  ".join(shorts)]
		_interact_label.text = txt
		_interact_label.visible = true
	else:
		_interact_label.visible = false
