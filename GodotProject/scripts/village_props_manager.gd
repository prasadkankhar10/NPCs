class_name VillagePropsManager
extends Node3D

## Manages CC0 village props placement, colliders, night lighting,
## seating, sleeping, and NPC/player prop interactions across the village.

const PROP_DIRS := [
	"res://assets/props/kaykit_tools/",
	"res://assets/props/kaykit_dungeon/",
	"res://assets/props/medieval_village/",
	"res://assets/props/fantasy_megakit/",
]

var _scene_cache: Dictionary = {}
var _interactive_props: Array[Dictionary] = []
var _npc_usable_props: Array[Dictionary] = []
var _claims_by_npc: Dictionary = {} # npc_id -> prop_index
var _seat_slots_by_prop: Dictionary = {} # instance_id -> Array[Dictionary]
var _prop_rids: Array[RID] = []

func populate_village(terrain: Node, night_lanterns: Array[OmniLight3D]) -> void:
	if get_child_count() > 0:
		_register_existing_props(night_lanterns)
		return
	_interactive_props.clear()
	_npc_usable_props.clear()
	_claims_by_npc.clear()
	_seat_slots_by_prop.clear()
	_prop_rids.clear()
	var space := get_world_3d().direct_space_state if is_inside_tree() and get_world_3d() else null

	# 1. Town Square & Marketplace (0.0, -65.46) — West (-8..-1) & South (+2..+7) are open
	var tsq := Vector3(0.0, 0.0, -65.46)
	_spawn_prop("Stall_Empty", tsq + Vector3(-2.6, 0.0, -1.6), 25.0, terrain, space, true, "inspect", "Market Stall", "Omkar's spice & provision stall — fresh apples, grain sacks, and copper coins.", "market")
	_spawn_prop("Pouch_Large", tsq + Vector3(-5.0, 0.895, 5.4), 0.0, terrain, space, false)
	_spawn_prop("Coin_Pile", tsq + Vector3(-4.5, 0.895, 5.0), 15.0, terrain, space, false)
	_spawn_prop("MarketStand_2", tsq + Vector3(-7.0, 0.0, -2.5), 40.0, terrain, space, true, "inspect", "Covered Provision Stall", "Fresh bread, textiles, and traveling merchant wares.", "market")
	_spawn_prop("Stall_Cart_Empty", tsq + Vector3(-5.2, 0.0, 0.8), 65.0, terrain, space, true, "inspect", "Trader Cart", "Loaded with village harvest crates for morning trade.", "market")
	_spawn_prop("Barrel_Apples", tsq + Vector3(-1.1, 0.0, -1.2), 15.0, terrain, space, true, "inspect", "Apple Barrel", "Crisp orchard apples — villagers often snack here between errands.")
	_spawn_prop("FarmCrate_Carrot", tsq + Vector3(-4.2, 0.0, -2.4), -15.0, terrain, space, true)
	_spawn_prop("Crate_Wooden", tsq + Vector3(-4.8, 0.0, -1.4), 20.0, terrain, space, true)
	_spawn_prop("crates_stacked", tsq + Vector3(-7.6, 0.0, 0.6), 15.0, terrain, space, true)
	_spawn_prop("Bag", tsq + Vector3(-3.6, 0.0, -0.5), 45.0, terrain, space, false)
	_spawn_prop("Vase_2", tsq + Vector3(-5.8, 0.0, -3.4), 0.0, terrain, space, true)
	_spawn_prop("Vase_4", tsq + Vector3(-6.7, 0.0, -3.7), 20.0, terrain, space, true)
	_spawn_prop("Bench", tsq + Vector3(-2.4, 0.0, 3.6), 160.0, terrain, space, true, "seat", "Plaza Bench", "Sit and watch villagers gather in the Town Square.", "seat")
	_spawn_prop("Bench", tsq + Vector3(2.4, 0.0, 3.6), -160.0, terrain, space, true, "seat", "Plaza Bench", "Sit and rest in the Town Square.", "seat")
	_spawn_prop("BookStand", tsq + Vector3(0.0, 0.0, 4.8), 180.0, terrain, space, true, "inspect", "Village Notice Stand", "Town Charter: Market opens at dawn, Tavern at dusk, Guards patrol all gates.")
	_spawn_prop("Book_7", tsq + Vector3(0.0, 0.88, 4.8), 180.0, terrain, space, false)
	_spawn_prop("Bell", tsq + Vector3(2.2, 0.0, 5.4), 180.0, terrain, space, true, "inspect", "Village Alarm Bell", "CLANG! Rings across the plaza to call villagers together.")
	_spawn_prop("Workbench", tsq + Vector3(-4.8, 0.0, 5.2), 160.0, terrain, space, true)
	_spawn_prop("map", tsq + Vector3(-4.8, 0.895, 5.2), 160.0, terrain, space, false, "inspect", "Village Survey Map", "Shows trade roads, farms, bridges, and guard posts.")
	_spawn_prop("compass_base", tsq + Vector3(-5.3, 0.895, 5.0), 25.0, terrain, space, false)
	_spawn_prop("magnifying_glass", tsq + Vector3(-4.3, 0.895, 5.3), -15.0, terrain, space, false)
	_spawn_prop("Banner_1", tsq + Vector3(-6.0, 0.0, 3.2), 90.0, terrain, space, true)
	_spawn_prop("Banner_1", tsq + Vector3(5.2, 0.0, 3.2), -90.0, terrain, space, true)
	_spawn_prop("Banner_2_Cloth", tsq + Vector3(-2.0, 0.0, 6.2), 180.0, terrain, space, true)
	_spawn_light_prop("Torch_Metal", tsq + Vector3(-4.2, 0.0, 4.6), 0.0, terrain, space, night_lanterns, 1.5, 13.0)
	_spawn_light_prop("Torch_Metal", tsq + Vector3(4.2, 0.0, 4.6), 0.0, terrain, space, night_lanterns, 1.5, 13.0)
	_spawn_light_prop("CandleStick_Triple", tsq + Vector3(-5.6, 0.895, 5.1), 0.0, terrain, space, night_lanterns, 0.45, 9.0)
	_spawn_prop("Well", tsq + Vector3(-0.4, 0.0, 0.6), 0.0, terrain, space, true, "inspect", "Village Well", "Cool spring water drawn from beneath the plaza. Villagers gather here for water and news.", "well")
	_spawn_light_prop("Bonfire_Lit", tsq + Vector3(0.4, 0.0, 2.3), 0.0, terrain, space, night_lanterns, 0.8, 12.0, "inspect", "Plaza Bonfire", "Warm hearth fire where villagers gather at dusk.", "fire")

	# 2. Blacksmith Workshop (47.11, -109.61) — North & Center are open (South +2..+4 is building)
	var bsm := Vector3(47.11, 0.0, -109.61)
	_spawn_prop("Anvil_Log", bsm + Vector3(0.0, 0.0, -1.2), 15.0, terrain, space, true, "inspect", "Blacksmith Anvil", "Karan's heavy iron anvil — still warm from forging tools and blades.", "forge")
	_spawn_prop("Whetstone", bsm + Vector3(1.8, 0.0, -1.4), -35.0, terrain, space, true, "inspect", "Grinding Whetstone", "Used to sharpen guard swords and farm sickles.", "forge")
	_spawn_prop("grindstone", bsm + Vector3(1.4, 0.0, -2.6), -20.0, terrain, space, true, "inspect", "Grinding Wheel", "Spinning stone wheel used by Karan and Dev to sharpen swords and farm tools.", "forge")
	_spawn_prop("Workbench", bsm + Vector3(-2.2, 0.0, -1.8), 80.0, terrain, space, true, "", "", "", "forge")
	_spawn_prop("Sword_Bronze", bsm + Vector3(-2.1, 0.895, -1.6), 45.0, terrain, space, false)
	_spawn_prop("Axe_Bronze", bsm + Vector3(-2.3, 0.895, -2.1), -30.0, terrain, space, false)
	_spawn_prop("hammer", bsm + Vector3(-2.0, 0.895, -1.9), 25.0, terrain, space, false)
	_spawn_prop("chisel", bsm + Vector3(-2.4, 0.895, -1.5), -15.0, terrain, space, false)
	_spawn_prop("mallet", bsm + Vector3(-2.1, 0.895, -2.3), 10.0, terrain, space, false)
	_spawn_prop("handdrill", bsm + Vector3(-1.9, 0.895, -1.3), -40.0, terrain, space, false)
	_spawn_prop("blueprint", bsm + Vector3(-2.5, 0.895, -1.8), 80.0, terrain, space, false, "inspect", "Forge Blueprints", "Weapon & armor tempering schematics.")
	_spawn_prop("Shelf_Simple", bsm + Vector3(-3.8, 0.0, -2.4), 90.0, terrain, space, true)
	_spawn_prop("Peg_Rack", bsm + Vector3(-3.8, 0.0, -0.8), 90.0, terrain, space, true)
	_spawn_prop("Crate_Metal", bsm + Vector3(3.2, 0.0, -3.2), 15.0, terrain, space, true, "inspect", "Iron Ore Crate", "Heavy iron-bound crate packed with raw ore ingots.")
	_spawn_prop("Chain_Coil", bsm + Vector3(2.2, 0.0, -3.4), 0.0, terrain, space, false)
	_spawn_prop("WeaponStand", bsm + Vector3(2.8, 0.0, -0.4), -110.0, terrain, space, true, "inspect", "Weapon Rack", "Freshly tempered bronze blades and shields for the village guard.")
	_spawn_prop("Bucket_Metal", bsm + Vector3(0.9, 0.0, -0.4), 0.0, terrain, space, false)
	_spawn_prop("bucket_metal", bsm + Vector3(0.5, 0.0, -2.4), 20.0, terrain, space, false)
	_spawn_prop("Barrel", bsm + Vector3(-2.4, 0.0, -0.2), 0.0, terrain, space, true)
	_spawn_prop("axe", bsm + Vector3(-1.4, 0.0, -3.0), 40.0, terrain, space, false)
	_spawn_light_prop("Torch_Metal", bsm + Vector3(3.4, 0.0, -2.2), 0.0, terrain, space, night_lanterns, 1.5, 13.0)

	# 3. Tavern (36.36, -98.03) — Open courtyard
	var tav := Vector3(36.36, 0.0, -98.03)
	_spawn_prop("Table_Large", tav + Vector3(0.0, 0.0, 0.0), 0.0, terrain, space, true)
	_spawn_prop("Bench", tav + Vector3(0.0, 0.0, 1.25), 180.0, terrain, space, true, "seat", "Tavern Bench", "Sit at the tavern table.", "seat")
	_spawn_prop("Bench", tav + Vector3(0.0, 0.0, -1.25), 0.0, terrain, space, true, "seat", "Tavern Bench", "Sit at the tavern table.", "seat")
	_spawn_prop("Chair_1", tav + Vector3(1.95, 0.0, 0.0), -90.0, terrain, space, true, "seat", "Tavern Chair", "Sit at the head of the tavern table.", "seat")
	_spawn_prop("Stool", tav + Vector3(-1.95, 0.0, 0.35), 90.0, terrain, space, true, "seat", "Tavern Stool", "Sit on a wooden tavern stool.", "seat")
	_spawn_prop("Mug", tav + Vector3(0.45, 0.815, 0.2), 20.0, terrain, space, false)
	_spawn_prop("Mug", tav + Vector3(-0.55, 0.815, -0.2), -35.0, terrain, space, false)
	_spawn_prop("Chalice", tav + Vector3(0.0, 0.815, 0.0), 0.0, terrain, space, false)
	_spawn_prop("Pot_1", tav + Vector3(-0.95, 0.815, 0.22), 0.0, terrain, space, false)
	_spawn_prop("Table_Plate", tav + Vector3(0.45, 0.815, -0.2), 0.0, terrain, space, false)
	_spawn_prop("Table_Plate", tav + Vector3(-0.45, 0.815, 0.2), 0.0, terrain, space, false)
	_spawn_prop("Table_Fork", tav + Vector3(0.65, 0.815, -0.2), 0.0, terrain, space, false)
	_spawn_prop("Table_Knife", tav + Vector3(0.25, 0.815, -0.2), 0.0, terrain, space, false)
	_spawn_prop("Table_Spoon", tav + Vector3(-0.65, 0.815, 0.2), 0.0, terrain, space, false)
	_spawn_prop("Candle_1", tav + Vector3(0.15, 0.815, 0.25), 0.0, terrain, space, false)
	_spawn_prop("Candle_2", tav + Vector3(-0.2, 0.815, -0.25), 0.0, terrain, space, false)
	# Second Banquet Table in Tavern courtyard
	_spawn_prop("table_long_tablecloth", tav + Vector3(0.0, 0.0, 4.2), 0.0, terrain, space, true, "inspect", "Banquet Table", "Long oak banquet table set for tavern feasts.")
	_spawn_prop("Bench", tav + Vector3(0.0, 0.0, 5.4), 180.0, terrain, space, true, "seat", "Banquet Bench", "Sit at the banquet table.", "seat")
	_spawn_prop("keg_decorated", tav + Vector3(-3.3, 0.0, 0.4), 50.0, terrain, space, true, "inspect", "Reserve Ale Keg", "Fine spiced ale reserved for evening celebrations.")
	_spawn_prop("Barrel_Holder", tav + Vector3(-3.3, 0.0, -1.8), 35.0, terrain, space, true, "inspect", "Ale Keg", "Oak-aged cider & ale kegs kept cool for evening gatherings.")
	_spawn_prop("Barrel", tav + Vector3(-4.2, 0.0, -1.0), 0.0, terrain, space, true)
	_spawn_prop("Chest_Wood", tav + Vector3(3.2, 0.0, -1.6), -30.0, terrain, space, true, "inspect", "Tavern Supply Chest", "Contains spare mugs, salted provisions, and innkeeper ledgers.")
	_spawn_prop("BookGroup_Medium_1", tav + Vector3(3.2, 0.695, -1.6), -30.0, terrain, space, false)
	_spawn_light_prop("CandleStick_Stand", tav + Vector3(2.4, 0.0, 1.8), 0.0, terrain, space, night_lanterns, 1.2, 12.0)
	_spawn_light_prop("CandleStick_Triple", tav + Vector3(0.0, 1.00, 4.2), 0.0, terrain, space, night_lanterns, 0.45, 10.0)
	_spawn_light_prop("Bonfire_Lit", tav + Vector3(-3.6, 0.0, 2.6), 0.0, terrain, space, night_lanterns, 0.8, 13.0, "inspect", "Tavern Hearth Fire", "Crackling courtyard fire for evening music, ale, and stories.", "fire")

	# 4. Healing Houses — placed on verified open sides
	# Heal1 (5.91, -1.81): West (-4..0) is open
	var h1 := Vector3(5.91, 0.0, -1.81)
	_spawn_clinic_cluster(h1, Vector3(-1.8, 0.0, 0.0), Vector3(-1.6, 0.0, 2.0), Vector3(-2.6, 0.0, -1.8), Vector3(-4.0, 0.0, -2.6), 90.0, terrain, space, night_lanterns)
	# Heal2 (78.18, -81.00): South (0..+4) is open
	var h2 := Vector3(78.18, 0.0, -81.00)
	_spawn_clinic_cluster(h2, Vector3(1.6, 0.0, 1.4), Vector3(-1.6, 0.0, 1.6), Vector3(0.0, 0.0, 2.6), Vector3(-3.4, 0.0, 3.0), 180.0, terrain, space, night_lanterns)
	# Heal3 (-81.59, -123.57): West & South (-6..0, -2..+6) are open
	var h3 := Vector3(-81.59, 0.0, -123.57)
	_spawn_clinic_cluster(h3, Vector3(-1.8, 0.0, 1.2), Vector3(-0.2, 0.0, 2.8), Vector3(-2.0, 0.0, -1.4), Vector3(-4.2, 0.0, 2.4), 90.0, terrain, space, night_lanterns)

	# 5. Guard Barracks (66.63, -71.73) — Courtyard open at (0..+1.5, 0..+1.5) and (-4..0, +3..+5)
	var bar := Vector3(66.63, 0.0, -71.73)
	_spawn_prop("Dummy", bar + Vector3(0.8, 0.0, 0.8), 25.0, terrain, space, true, "inspect", "Training Dummy", "Straw-stuffed sparring dummy scarred by guard sword drills.", "guard_drill")
	_spawn_prop("WeaponStand", bar + Vector3(-0.2, 0.0, 3.6), 0.0, terrain, space, true, "inspect", "Guard Armory Rack", "Standard-issue shields and bronze swords for patrol shifts.", "guard_drill")
	_spawn_prop("Chest_Wood", bar + Vector3(-2.4, 0.0, 3.8), 35.0, terrain, space, true, "inspect", "Barracks Footlocker", "Guard patrol rosters, spare lantern oil, and rations.")
	_spawn_prop("Key_Gold", bar + Vector3(-2.2, 0.695, 3.7), 20.0, terrain, space, false, "inspect", "Gatehouse Master Key", "Brass key for the village watchtower and lockboxes.")
	_spawn_prop("journal_open", bar + Vector3(-2.5, 0.695, 3.9), 20.0, terrain, space, false)
	_spawn_prop("Cage_Small", bar + Vector3(-3.8, 0.0, 5.0), 15.0, terrain, space, true, "inspect", "Transport Cage", "Guard holding cage for stray wolves or contraband.")
	_spawn_prop("Crate_Metal", bar + Vector3(-1.4, 0.0, 5.2), 0.0, terrain, space, true)
	_spawn_prop("Chain_Coil", bar + Vector3(-2.6, 0.0, 5.4), 0.0, terrain, space, false)
	_spawn_prop("Bench", bar + Vector3(-2.8, 0.0, 4.4), 0.0, terrain, space, true, "seat", "Barracks Bench", "Sit and rest near the guard barracks.", "seat")
	_spawn_safe("Banner_2", bar + Vector3(-1.8, 0.0, 4.6), 90.0, terrain, space, true)
	_spawn_prop("Banner_2_Cloth", bar + Vector3(-0.8, 0.0, 4.6), 180.0, terrain, space, true)
	_spawn_light_prop("Torch_Metal", bar + Vector3(-1.5, 0.0, 4.2), 0.0, terrain, space, night_lanterns, 1.5, 14.0)
	_spawn_light_prop("lantern", bar + Vector3(-1.3, 0.0, 3.2), 0.0, terrain, space, night_lanterns, 0.5, 11.0)

	# 6. Farmhouse (123.0, -17.0) — South & East (0..+4.5, -1..+4.5) are open
	var farm := Vector3(123.0, 0.0, -17.0)
	_spawn_prop("FarmCrate_Apple", farm + Vector3(1.8, 0.0, 0.6), 12.0, terrain, space, true, "", "", "", "farm")
	_spawn_prop("FarmCrate_Carrot", farm + Vector3(2.8, 0.0, 0.2), -20.0, terrain, space, true, "", "", "", "farm")
	_spawn_prop("FarmCrate_Empty", farm + Vector3(2.2, 0.0, -0.5), 30.0, terrain, space, true)
	_spawn_safe("crates_stacked", farm + Vector3(-1.8, 0.0, 3.2), -15.0, terrain, space, true)
	_spawn_prop("Bucket_Wooden_1", farm + Vector3(-0.6, 0.0, 2.2), 0.0, terrain, space, false, "", "", "", "farm")
	_spawn_prop("bucket_metal", farm + Vector3(-1.1, 0.0, 2.8), 10.0, terrain, space, false)
	_spawn_prop("Rope_1", farm + Vector3(-1.2, 0.0, 2.4), 40.0, terrain, space, false)
	_spawn_prop("Rope_2", farm + Vector3(0.4, 0.0, 2.4), -20.0, terrain, space, false)
	_spawn_prop("Pickaxe_Bronze", farm + Vector3(-0.3, 0.0, 2.6), 70.0, terrain, space, false)
	_spawn_prop("axe", farm + Vector3(1.2, 0.0, 2.6), 30.0, terrain, space, false)
	_spawn_prop("mallet", farm + Vector3(1.5, 0.0, 2.3), -45.0, terrain, space, false)
	_spawn_prop("Bench", farm + Vector3(-0.6, 0.0, 3.6), 180.0, terrain, space, true, "seat", "Farmhouse Bench", "Sit and enjoy the breeze by the farmhouse.", "seat")
	_spawn_prop("Barrel", farm + Vector3(2.8, 0.0, 1.4), 0.0, terrain, space, true)
	_spawn_prop("Cart", farm + Vector3(4.2, 0.0, 1.8), -35.0, terrain, space, true, "inspect", "Harvest Cart", "Wooden farm cart for hauling apples, carrots, and grain to the Town Square.", "farm")
	_spawn_prop("Hay", farm + Vector3(3.6, 0.0, -1.2), 15.0, terrain, space, true)
	_spawn_prop("Hay", farm + Vector3(4.6, 0.0, -0.4), 75.0, terrain, space, true)
	_spawn_prop("Fence", farm + Vector3(1.5, 0.0, 4.4), 0.0, terrain, space, true)
	_spawn_light_prop("Torch_Metal", farm + Vector3(-1.8, 0.0, 3.4), 0.0, terrain, space, night_lanterns, 1.5, 13.0)

	# 7. Residential cottages — placed on verified open sides!
	# ResKaran (16.50, -98.93): West & North (-5..0, -5..0) are open
	var rk := Vector3(16.50, 0.0, -98.93)
	_spawn_prop("Bench", rk + Vector3(-2.6, 0.0, -1.6), 135.0, terrain, space, true, "seat", "Karan's Porch Bench", "Sit outside Karan's cottage.", "seat")
	_spawn_prop("Bed_Twin1", rk + Vector3(-4.2, 0.0, -3.8), 90.0, terrain, space, true, "seat", "Porch Cot", "Rest or sleep on the outdoor cot.", "seat")
	_spawn_prop("Nightstand_Shelf", rk + Vector3(-4.2, 0.0, -2.1), 90.0, terrain, space, true)
	_spawn_prop("Barrel", rk + Vector3(-1.6, 0.0, -3.2), 0.0, terrain, space, true)

	# ResOmkar (-18.47, -46.11): North (-5..+5, -5..-1) is open
	var ro := Vector3(-18.47, 0.0, -46.11)
	_spawn_prop("Bench", ro + Vector3(2.4, 0.0, -2.8), -35.0, terrain, space, true, "seat", "Omkar's Bench", "Take a quiet seat outside Omkar's cottage.", "seat")
	_spawn_prop("Cabinet", ro + Vector3(-1.8, 0.0, -3.6), 0.0, terrain, space, true, "inspect", "Spice Cabinet", "Omkar's merchant spice & ledger cabinet.")
	_spawn_prop("chest_gold", ro + Vector3(-3.2, 0.0, -3.4), 25.0, terrain, space, true, "inspect", "Merchant Strongbox", "Locked strongbox holding trade coins and contracts.")
	_spawn_prop("Barrel", ro + Vector3(3.6, 0.0, -2.0), 0.0, terrain, space, true)

	# ResAishwarya (-93.09, -129.14): South (-5..+5, +2..+5) is open
	var ra := Vector3(-93.09, 0.0, -129.14)
	_spawn_prop("Bench", ra + Vector3(-2.0, 0.0, 3.2), 180.0, terrain, space, true, "seat", "Aishwarya's Bench", "Sit outside the herbalist's cottage.", "seat")
	_spawn_prop("Bookcase_2", ra + Vector3(2.2, 0.0, 3.6), 180.0, terrain, space, true, "inspect", "Herbal Archive", "Medical treatises and pressed botanical specimens.")
	_spawn_prop("Vase_4", ra + Vector3(0.8, 0.0, 3.4), 0.0, terrain, space, true)
	_spawn_prop("Barrel", ra + Vector3(-3.6, 0.0, 2.8), 0.0, terrain, space, true)

	# 8. Royal Castle Keep (-137.5, -50.6) & Outer Courtyard (-146..-131, -66..-39) & Gatehouse (-137.5, -94.1)
	var ck := Vector3(-137.5, 0.0, -50.6)
	_spawn_prop("Table_Large", ck + Vector3(0.0, 0.0, 0.0), 0.0, terrain, space, true, "inspect", "Royal Council Table", "Maps of the island, royal seals, and trade ledgers laid out for Raja Vikramaditya.")
	_spawn_prop("BookGroup_Medium_1", ck + Vector3(-0.3, 0.815, 0.1), 15.0, terrain, space, false)
	_spawn_prop("Scroll_1", ck + Vector3(0.35, 0.815, -0.1), -20.0, terrain, space, false, "inspect", "Royal Proclamation", "Sealed decree ordering tighter patrols on the bridges and North Pier.")
	_spawn_light_prop("CandleStick_Triple", ck + Vector3(0.0, 0.815, 0.0), 0.0, terrain, space, night_lanterns, 0.45, 10.0)
	_spawn_prop("Chair_1", ck + Vector3(0.0, 0.0, -1.2), 0.0, terrain, space, true, "seat", "Royal Seat", "Sit at the royal council table.", "seat")
	_spawn_prop("Chair_1", ck + Vector3(0.0, 0.0, 1.2), 180.0, terrain, space, true, "seat", "Advisor's Seat", "Sit across the royal council table.", "seat")
	# Outer Castle Courtyard open plinths (verified clear via _spawn_safe)
	_spawn_safe("Banner_1", Vector3(-143.0, 0.0, -60.0), 90.0, terrain, space, true)
	_spawn_safe("Banner_2", Vector3(-140.0, 0.0, -63.0), -90.0, terrain, space, true)
	_spawn_safe("WeaponStand", Vector3(-134.0, 0.0, -66.0), 0.0, terrain, space, true, "inspect", "Royal Armory Rack", "Ceremonial blades and shields of the Castle Guard.", "guard_drill")
	_spawn_light_prop("Torch_Metal", Vector3(-137.0, 0.0, -60.0), 0.0, terrain, space, night_lanterns, 1.5, 15.0)
	_spawn_light_prop("Torch_Metal", Vector3(-137.0, 0.0, -45.0), 0.0, terrain, space, night_lanterns, 1.5, 15.0)

	# Castle Gatehouse (-137.5, -94.1) — open front/rear approaches
	var cg := Vector3(-137.5, 0.0, -94.1)
	_spawn_prop("Chest_Wood", cg + Vector3(-1.2, 0.0, 2.5), 25.0, terrain, space, true, "inspect", "Gatehouse Strongbox", "Locked iron-bound chest holding bridge toll receipts and gate keys.")
	_spawn_prop("Key_Gold", cg + Vector3(-1.0, 0.695, 2.5), 10.0, terrain, space, false, "inspect", "Royal Gate Key", "Heavy brass key for the western castle barbican.")
	_spawn_prop("journal_open", cg + Vector3(-1.4, 0.695, 2.6), 25.0, terrain, space, false, "inspect", "Gatehouse Entry Log", "Lists every merchant cart and messenger entering the castle.")
	_spawn_prop("Crate_Wooden", cg + Vector3(1.2, 0.0, 2.5), -15.0, terrain, space, true)
	_spawn_safe("Barrel", cg + Vector3(0.8, 0.0, -3.5), 0.0, terrain, space, true)
	_spawn_safe("Banner_2_Cloth", cg + Vector3(-1.2, 0.0, -3.6), 180.0, terrain, space, true)
	_spawn_light_prop("lantern", cg + Vector3(0.0, 0.0, -2.6), 0.0, terrain, space, night_lanterns, 0.5, 12.0)

	# 9. North Fishing Piers — strictly centered on West Pier (X=-32) & East Pier (X=-22)
	var np_west := Vector3(-32.0, 0.0, -242.0)
	_spawn_prop("Crate_Wooden", np_west + Vector3(0.0, 0.0, 5.5), 0.0, terrain, space, true, "inspect", "Harbormaster Post", "Shipping manifests, tide charts, and customs stamps.")
	_spawn_prop("Scroll_1", np_west + Vector3(0.0, 1.125, 5.5), 10.0, terrain, space, false)
	_spawn_prop("Crate_Wooden", np_west + Vector3(0.0, 0.0, -1.5), 15.0, terrain, space, true, "inspect", "Harbor Cargo Crate", "Salted fish and imported cloth waiting for Omkar's cart.")
	_spawn_prop("journal_open", np_west + Vector3(0.0, 1.125, -1.5), 15.0, terrain, space, false, "inspect", "Ship Arrival Ledger", "Notes a delayed merchant vessel spotted near the eastern reef.")
	_spawn_safe("Barrel", np_west + Vector3(0.0, 0.0, -3.5), 0.0, terrain, space, true, "", "", "", "", true)
	_spawn_prop("Rope_1", np_west + Vector3(0.0, 0.0, -5.0), 30.0, terrain, space, false)
	_spawn_prop("Bench", np_west + Vector3(0.0, 0.0, 2.2), 0.0, terrain, space, true, "seat", "West Pier Bench", "Sit overlooking the northern sea.", "seat")
	_spawn_safe_light("lantern", np_west + Vector3(0.0, 0.0, -7.2), 0.0, terrain, space, night_lanterns, 0.5, 12.0, "", "", "", "", true)

	var np_east := Vector3(-22.0, 0.0, -242.0)
	_spawn_safe("Barrel_Apples", np_east + Vector3(0.0, 0.0, -0.5), 0.0, terrain, space, true, "inspect", "Export Provision Barrel", "Fresh village apples packed for outbound ships.", "", true)
	_spawn_prop("Bucket_Wooden_1", np_east + Vector3(0.0, 0.0, 1.6), 0.0, terrain, space, true)
	_spawn_prop("Rope_1", np_east + Vector3(0.0, 0.0, -2.6), -20.0, terrain, space, false)
	_spawn_safe("Bag", np_east + Vector3(0.0, 0.0, 3.4), 40.0, terrain, space, true, "", "", "", "", true)
	_spawn_safe_light("lantern", np_east + Vector3(0.0, 0.0, -5.0), 0.0, terrain, space, night_lanterns, 0.5, 12.0, "", "", "", "", true)
	_spawn_light_prop("Torch_Metal", np_east + Vector3(0.0, 0.0, 5.2), 0.0, terrain, space, night_lanterns, 1.5, 14.0)

	# 10. NE Hilltop Watchtower (140.0, -242.0) — open West/SW side
	var wt := Vector3(140.0, 0.0, -242.0)
	_spawn_light_prop("Bonfire_Lit", wt + Vector3(-2.6, 0.0, -1.2), 0.0, terrain, space, night_lanterns, 0.8, 15.0, "inspect", "Watchtower Signal Beacon", "Emergency beacon lit to warn the village of ships or raiders.", "fire")
	_spawn_prop("WeaponStand", wt + Vector3(-0.6, 0.0, 1.6), 90.0, terrain, space, true, "inspect", "Lookout Spear Rack", "Weapons kept ready by Arjun during coastal watches.", "guard_drill")
	_spawn_prop("Crate_Wooden", wt + Vector3(-2.2, 0.0, 1.4), 15.0, terrain, space, true)
	_spawn_prop("journal_open", wt + Vector3(-2.2, 1.125, 1.4), 15.0, terrain, space, false, "inspect", "Lookout Sighting Log", "Records distant sails on the northern horizon and lantern signals.")
	_spawn_safe("Bench", wt + Vector3(-3.8, 0.0, -2.6), 0.0, terrain, space, true, "seat", "Watchtower Bench", "Rest beside the coastal watchtower.", "seat")
	_spawn_light_prop("Torch_Metal", wt + Vector3(-2.6, 0.0, 2.4), 0.0, terrain, space, night_lanterns, 1.5, 14.0)

	# 11. South Farmhouse (15.0, 96.0), Bridge Checkpoints & Farm Field Edges
	var sf := Vector3(15.0, 0.0, 96.0)
	_spawn_prop("FarmCrate_Carrot", sf + Vector3(-2.2, 0.0, 0.8), 20.0, terrain, space, true, "", "", "", "farm")
	_spawn_prop("FarmCrate_Apple", sf + Vector3(-1.8, 0.0, -1.4), -15.0, terrain, space, true, "", "", "", "farm")
	_spawn_prop("Barrel", sf + Vector3(2.2, 0.0, 1.2), 0.0, terrain, space, true)
	_spawn_prop("Bucket_Wooden_1", sf + Vector3(1.5, 0.0, -1.6), 0.0, terrain, space, true)
	_spawn_prop("Bench", sf + Vector3(2.0, 0.0, -0.2), -90.0, terrain, space, true, "seat", "South Farm Bench", "Sit near the southern crop fields.", "seat")
	_spawn_light_prop("lantern", sf + Vector3(-1.2, 0.0, 2.0), 0.0, terrain, space, night_lanterns, 0.5, 12.0)

	# Bridge Checkpoints (flat road west of East Bridge & north of South Bridge)
	var eb_chk := Vector3(77.5, 0.0, -26.3)
	_spawn_safe("Crate_Wooden", eb_chk + Vector3(0.0, 0.0, -1.2), 10.0, terrain, space, true, "inspect", "East Bridge Toll Post", "Guard checkpoint monitoring harvest carts crossing the East Bridge.")
	_spawn_safe("Barrel", eb_chk + Vector3(0.8, 0.0, -1.8), 0.0, terrain, space, true)
	_spawn_safe("Banner_1", eb_chk + Vector3(0.0, 0.0, 1.4), 90.0, terrain, space, true)

	var sb_chk := Vector3(7.8, 0.0, 52.0)
	_spawn_prop("Crate_Wooden", sb_chk + Vector3(-2.2, 0.0, 0.2), -15.0, terrain, space, true, "inspect", "South Gate Sentry Post", "Rohan's checkpoint watching the road to the South Farms.")
	_spawn_prop("Barrel", sb_chk + Vector3(2.2, 0.0, 0.4), 0.0, terrain, space, true)
	_spawn_prop("Bench", sb_chk + Vector3(-2.4, 0.0, 1.8), 90.0, terrain, space, true, "seat", "South Bridge Bench", "Rest beside the South Bridge sentry post.", "seat")

	# Farm Field Perimeter Props (placed just outside field AABBs)
	var field_edges := [
		["FarmCrate_Empty", Vector3(171.5, 0.0, -40.0), 10.0],
		["Barrel", Vector3(171.5, 0.0, -62.0), 0.0],
		["Bucket_Wooden_1", Vector3(193.5, 0.0, -51.0), 0.0],
		["FarmCrate_Carrot", Vector3(169.5, 0.0, 58.0), -20.0],
		["FarmCrate_Apple", Vector3(189.5, 0.0, 58.0), 15.0],
		["Barrel", Vector3(53.5, 0.0, 125.0), 0.0],
		["FarmCrate_Empty", Vector3(34.5, 0.0, 125.0), 25.0],
		["Bucket_Wooden_1", Vector3(15.5, 0.0, 125.0), 0.0],
	]
	for fe in field_edges:
		_spawn_prop(fe[0], fe[1], fe[2], terrain, space, true, "", "", "", "farm")

	# 12. Three Outer Forest Story Discovery Spots
	# East Woods (212.37, 24.04) — Herbalist Clearing (open West/NW offsets)
	var fe_hub := Vector3(210.37, 0.0, 22.04)
	_spawn_prop("Cauldron", fe_hub + Vector3(0.0, 0.0, 0.0), 0.0, terrain, space, true, "inspect", "Forest Herbalist Shrine", "A hidden stone clearing where wild fever-root and healing herbs are brewed.")
	_spawn_prop("Potion_1", fe_hub + Vector3(-0.9, 0.0, 0.4), 15.0, terrain, space, false)
	_spawn_prop("Potion_2", fe_hub + Vector3(-0.7, 0.0, -0.5), -20.0, terrain, space, false)
	_spawn_prop("Bag", fe_hub + Vector3(0.8, 0.0, -0.8), 35.0, terrain, space, true, "inspect", "Forager's Satchel", "Bundles of dried forest herbs bound with twine.")
	_spawn_light_prop("lantern", fe_hub + Vector3(-1.3, 0.0, -1.0), 0.0, terrain, space, night_lanterns, 0.5, 11.0)

	# SE Woods (136.0, 109.0) — Flat Abandoned Caravan Camp
	var fse_hub := Vector3(136.0, 0.0, 109.0)
	_spawn_prop("Crate_Wooden", fse_hub + Vector3(-1.2, 0.0, -0.8), 25.0, terrain, space, true, "inspect", "Abandoned Caravan Goods", "Unclaimed merchant crate bearing the Town Square bazaar mark.")
	_spawn_prop("journal_open", fse_hub + Vector3(-1.2, 1.125, -0.8), 25.0, terrain, space, false, "inspect", "Torn Caravan Ledger", "Last entry mentions strange lights near the South Bridge before the driver fled.")
	_spawn_safe("Barrel", fse_hub + Vector3(1.5, 0.0, -0.8), 0.0, terrain, space, true)
	_spawn_prop("Bag", fse_hub + Vector3(0.5, 0.0, 1.2), -30.0, terrain, space, true)
	_spawn_prop("Bonfire_Lit", fse_hub + Vector3(0.0, 0.0, 0.0), 0.0, terrain, space, true, "inspect", "Cold Campfire", "Ashes are still faintly warm — someone camped here recently.")

	# West Woods (-206.0, 62.0) — Smuggler's Stash (open at (-208, 60))
	var fw_hub := Vector3(-208.0, 0.0, 60.0)
	_spawn_prop("Chest_Wood", fw_hub + Vector3(0.0, 0.0, 0.0), -40.0, terrain, space, true, "inspect", "Hidden Smuggler's Cache", "A weathered chest tucked behind the western castle woods.")
	_spawn_prop("Key_Gold", fw_hub + Vector3(0.1, 0.695, 0.0), 15.0, terrain, space, false)
	_spawn_prop("Barrel_Holder", fw_hub + Vector3(-1.4, 0.0, 0.8), 20.0, terrain, space, true)
	_spawn_prop("Rope_1", fw_hub + Vector3(-0.8, 0.0, -0.9), 0.0, terrain, space, false)
	_spawn_light_prop("lantern", fw_hub + Vector3(1.0, 0.0, -0.9), 0.0, terrain, space, night_lanterns, 0.5, 11.0)

	# Bridge road torches (raycasted onto bridge decks!)
	var road_torches := [
		Vector3(7.9, 0.0, 58.0),
		Vector3(88.0, 0.0, -26.3),
	]
	for rt in road_torches:
		_spawn_light_prop("Torch_Metal", rt, 0.0, terrain, space, night_lanterns, 1.5, 14.0)

	# 13. Extra Village-Wide Prop Instances (auto-validated for flat, open, non-overlapping ground)
	_populate_extra_instances(terrain, space, night_lanterns)

func _spawn_clinic_cluster(
	base: Vector3,
	table_off: Vector3,
	cauldron_off: Vector3,
	chair_off: Vector3,
	bed_off: Vector3,
	yaw: float,
	terrain: Node,
	space: PhysicsDirectSpaceState3D,
	night_lanterns: Array[OmniLight3D]
) -> void:
	_spawn_prop("Workbench_Drawers", base + table_off, yaw, terrain, space, true, "", "", "", "clinic")
	_spawn_prop("Shelf_Small_Bottles", base + table_off + Vector3(0.0, 0.895, 0.2), yaw, terrain, space, false)
	_spawn_safe("Shelf_Arch", base + table_off + Vector3(-1.4, 0.0, 0.4), yaw, terrain, space, true)
	_spawn_prop("Potion_1", base + table_off + Vector3(-0.2, 0.895, -0.25), 0.0, terrain, space, false)
	_spawn_prop("Potion_2", base + table_off + Vector3(0.15, 0.895, -0.15), 15.0, terrain, space, false)
	_spawn_prop("Potion_4", base + table_off + Vector3(0.3, 0.895, 0.1), 0.0, terrain, space, false)
	_spawn_prop("SmallBottles_1", base + table_off + Vector3(-0.3, 0.895, 0.05), 10.0, terrain, space, false)
	_spawn_prop("Scroll_1", base + table_off + Vector3(0.1, 0.895, 0.35), 25.0, terrain, space, false, "inspect", "Herbalist Notes", "Remedies for seasonal fever, fatigue, and minor scrapes.")
	_spawn_prop("journal_open", base + table_off + Vector3(-0.3, 0.895, 0.25), yaw, terrain, space, false)
	_spawn_prop("Cauldron", base + cauldron_off, 0.0, terrain, space, true, "inspect", "Herbal Cauldron", "Simmering medicinal salves and fever tonics prepared by the village healers.", "clinic")
	_spawn_prop("Chair_1", base + chair_off, yaw + 180.0, terrain, space, true, "seat", "Clinic Chair", "Rest here while visiting the healing house.", "seat")
	_spawn_prop("Bed_Twin2", base + bed_off, yaw, terrain, space, true, "seat", "Patient Bed", "Rest or sleep on the clinic bed to recover strength.", "seat")
	_spawn_light_prop("CandleStick_Stand", base + cauldron_off + Vector3(-1.1, 0.0, -0.4), 0.0, terrain, space, night_lanterns, 1.2, 11.0)

func _has_free_seat(prop_node: Node3D, for_occupant: String = "") -> bool:
	if not prop_node:
		return false
	var pid := prop_node.get_instance_id()
	if not _seat_slots_by_prop.has(pid):
		return false
	for s in _seat_slots_by_prop[pid]:
		var occ := str(s.get("occupant", ""))
		if occ == "" or (for_occupant != "" and occ == for_occupant):
			return true
	return false

func claim_seat_for_player(prop_node: Node3D) -> Dictionary:
	release_player_seat()
	if not prop_node:
		return {}
	var pid := prop_node.get_instance_id()
	if not _seat_slots_by_prop.has(pid):
		return {}
	for s in _seat_slots_by_prop[pid]:
		if str(s.get("occupant", "")) == "":
			s["occupant"] = "player"
			return {
				"seat_pos": s["seat_pos"],
				"seat_rot_y": s["seat_rot_y"],
				"is_bed": ("Bed" in prop_node.name),
			}
	return {}

func release_player_seat() -> void:
	for pid in _seat_slots_by_prop:
		for s in _seat_slots_by_prop[pid]:
			if str(s.get("occupant", "")) == "player":
				s["occupant"] = ""

func get_nearby_interactive_props(player_pos: Vector3, max_dist: float = 3.5) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in _interactive_props:
		var n: Node3D = entry.get("node", null)
		if not is_instance_valid(n):
			continue
		if entry.get("type", "") == "seat" and not _has_free_seat(n, "player"):
			continue
		var d := player_pos.distance_to(n.global_position)
		if d < max_dist:
			var item := entry.duplicate()
			item["dist"] = d
			out.append(item)
	return out

func get_nearest_interactive_prop(player_pos: Vector3, max_dist: float = 3.2) -> Dictionary:
	var best: Dictionary = {}
	var best_d := max_dist
	for entry in _interactive_props:
		var n: Node3D = entry.get("node", null)
		if not is_instance_valid(n):
			continue
		if entry.get("type", "") == "seat" and not _has_free_seat(n, "player"):
			continue
		var d := player_pos.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			best = entry
	return best

func release_npc_claim(npc_id: int) -> void:
	_claims_by_npc.erase(npc_id)
	var occ_tag := "npc:" + str(npc_id)
	for pid in _seat_slots_by_prop:
		for s in _seat_slots_by_prop[pid]:
			if str(s.get("occupant", "")) == occ_tag:
				s["occupant"] = ""

func claim_prop_for_npc(npc_id: int, role: String, near_pos: Vector3, max_dist: float = 14.0) -> Dictionary:
	var occ_tag := "npc:" + str(npc_id)
	if _claims_by_npc.has(npc_id):
		var cur_idx: int = _claims_by_npc[npc_id]
		if cur_idx >= 0 and cur_idx < _npc_usable_props.size():
			var cur: Dictionary = _npc_usable_props[cur_idx]
			var cn: Node3D = cur.get("node", null)
			if cur.get("role", "") == role and is_instance_valid(cn) and cn.global_position.distance_to(near_pos) <= max_dist:
				if role == "seat" or role == "bed":
					var pid := cn.get_instance_id()
					if _seat_slots_by_prop.has(pid):
						for s in _seat_slots_by_prop[pid]:
							if str(s.get("occupant", "")) == occ_tag:
								var res := cur.duplicate()
								res["use_pos"] = s["seat_pos"]
								res["look_at_pos"] = s["look_at_pos"]
								res["seat_rot_y"] = s["seat_rot_y"]
								return res
				else:
					return cur
		release_npc_claim(npc_id)

	var taken := {}
	for k in _claims_by_npc:
		if k != npc_id:
			taken[_claims_by_npc[k]] = true

	var best_idx := -1
	var best_d := max_dist
	for i in range(_npc_usable_props.size()):
		var entry: Dictionary = _npc_usable_props[i]
		if entry.get("role", "") != role:
			continue
		var n: Node3D = entry.get("node", null)
		if not is_instance_valid(n):
			continue
		if role == "seat" or role == "bed":
			if not _has_free_seat(n, occ_tag):
				continue
		elif taken.has(i):
			continue
		var d := n.global_position.distance_to(near_pos)
		if d < best_d:
			best_d = d
			best_idx = i

	if best_idx >= 0:
		_claims_by_npc[npc_id] = best_idx
		var chosen: Dictionary = _npc_usable_props[best_idx]
		if role == "seat" or role == "bed":
			var cn: Node3D = chosen.get("node", null)
			var pid := cn.get_instance_id()
			if _seat_slots_by_prop.has(pid):
				for s in _seat_slots_by_prop[pid]:
					var occ := str(s.get("occupant", ""))
					if occ == "" or occ == occ_tag:
						s["occupant"] = occ_tag
						var res := chosen.duplicate()
						res["use_pos"] = s["seat_pos"]
						res["look_at_pos"] = s["look_at_pos"]
						res["seat_rot_y"] = s["seat_rot_y"]
						return res
		return chosen
	return {}

func _load_prop(prop_name: String) -> PackedScene:
	if _scene_cache.has(prop_name):
		return _scene_cache[prop_name]
	for dir_path in PROP_DIRS:
		for ext in [".gltf", ".glb"]:
			var path: String = dir_path + prop_name + ext
			if ResourceLoader.exists(path):
				var packed := load(path) as PackedScene
				_scene_cache[prop_name] = packed
				return packed
	return null

func _get_surface_y(pos: Vector3, terrain: Node, space: PhysicsDirectSpaceState3D) -> float:
	var th := pos.y
	var has_terrain := false
	if terrain and terrain.has_method("get_data") and terrain.get_data():
		var h: float = terrain.get_data().get_height(pos)
		if not is_nan(h) and h > -100.0:
			th = h
			has_terrain = true
	if space:
		var from := Vector3(pos.x, maxf(th, 0.0) + 6.0, pos.z)
		var to := Vector3(pos.x, (th if has_terrain else -5.0) - 4.0, pos.z)
		var q := PhysicsRayQueryParameters3D.create(from, to, 1, _prop_rids)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var hy: float = hit["position"].y
			if not has_terrain or (hy > th + 0.15 and hy < th + 8.5):
				return hy
	return th

func _spawn_prop(
	prop_name: String,
	pos: Vector3,
	yaw_deg: float,
	terrain: Node,
	space: PhysicsDirectSpaceState3D,
	with_collider: bool = true,
	interact_type: String = "",
	label: String = "",
	message: String = "",
	npc_role: String = ""
) -> Node3D:
	var packed := _load_prop(prop_name)
	if not packed:
		return null
	var inst := packed.instantiate() as Node3D
	if not inst:
		return null
	inst.name = prop_name if not has_node(prop_name) else "%s_%d" % [prop_name, get_child_count() + 1]
	var surface_y := _get_surface_y(pos, terrain, space)
	inst.position = Vector3(pos.x, surface_y + pos.y, pos.z)
	inst.rotation_degrees.y = yaw_deg
	add_child(inst)

	if with_collider:
		_add_box_collider(inst)

	if interact_type != "":
		inst.set_meta("interact_type", interact_type)
		inst.set_meta("label", label)
		inst.set_meta("message", message)
	if npc_role != "":
		inst.set_meta("npc_role", npc_role)

	_register_prop_node(inst, interact_type, label, message, npc_role)
	return inst

func _register_prop_node(inst: Node3D, interact_type: String, label: String, message: String, npc_role: String) -> void:
	var fwd := inst.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		fwd = Vector3(0, 0, 1)
	fwd = fwd.normalized()

	var is_seat := (interact_type == "seat" or npc_role == "seat")
	var is_bed := ("Bed" in inst.name)
	var seat_y := 0.0
	var right := inst.global_transform.basis.x
	right.y = 0.0
	if right.length_squared() < 0.001:
		right = Vector3(1, 0, 0)
	right = right.normalized()
	var seat_pos := inst.global_position if is_bed else (inst.global_position + Vector3(0.0, seat_y, 0.0) + fwd * 0.25)
	var work_pos := inst.global_position + fwd * 1.15

	if is_seat or is_bed:
		var offsets: Array = [-0.65, 0.65] if ("Bench" in inst.name) else [0.0]
		var slots: Array[Dictionary] = []
		for xo in offsets:
			var sp: Vector3 = inst.global_position if is_bed else (inst.global_position + Vector3(0.0, seat_y, 0.0) + fwd * 0.25 + right * float(xo))
			slots.append({
				"seat_pos": sp,
				"seat_rot_y": inst.rotation.y,
				"look_at_pos": sp + fwd,
				"occupant": "",
			})
		_seat_slots_by_prop[inst.get_instance_id()] = slots

	if interact_type != "":
		_interactive_props.append({
			"node": inst,
			"type": interact_type,
			"label": label,
			"message": message,
			"seat_pos": seat_pos,
			"seat_rot_y": inst.rotation.y,
			"look_at_pos": inst.global_position,
			"is_bed": is_bed,
		})

	if npc_role != "":
		var effective_role := "bed" if is_bed else npc_role
		_npc_usable_props.append({
			"node": inst,
			"role": effective_role,
			"use_pos": seat_pos if (is_seat or is_bed) else work_pos,
			"look_at_pos": (seat_pos + fwd) if (is_seat or is_bed) else inst.global_position,
			"is_seat": is_seat or is_bed,
			"is_bed": is_bed,
			"seat_rot_y": inst.rotation.y,
		})

func _needs_auto_collider(prop_name: String) -> bool:
	var no_col := [
		"Pouch_Large", "Coin_Pile", "Book_7", "BookGroup_", "Candle_", "CandleStick_Triple",
		"Mug", "Chalice", "Pot_1", "Table_Plate", "Table_Fork", "Table_Knife", "Table_Spoon",
		"Potion_", "SmallBottles_", "Scroll_", "journal_open", "Key_Gold", "Rope_", "Chain_Coil",
		"Sword_Bronze", "Axe_Bronze", "hammer", "chisel", "mallet", "handdrill", "axe",
		"Pickaxe_Bronze", "blueprint", "map", "compass_base", "magnifying_glass",
		"Bucket_Metal", "bucket_metal", "Shelf_Small_Bottles",
	]
	for prefix in no_col:
		if prop_name == prefix or prop_name.begins_with(prefix):
			return false
	return true

func _register_existing_props(night_lanterns: Array[OmniLight3D]) -> void:
	_interactive_props.clear()
	_npc_usable_props.clear()
	_seat_slots_by_prop.clear()
	_prop_rids.clear()
	for child in get_children():
		if not (child is Node3D):
			continue
		var inst := child as Node3D
		if inst.find_children("*", "StaticBody3D", true, false).is_empty() and _needs_auto_collider(inst.name):
			_add_box_collider(inst)
		var interact_type := str(inst.get_meta("interact_type", ""))
		var label := str(inst.get_meta("label", inst.name))
		var message := str(inst.get_meta("message", ""))
		var npc_role := str(inst.get_meta("npc_role", ""))
		_register_prop_node(inst, interact_type, label, message, npc_role)
		for l in inst.find_children("*", "OmniLight3D", true, false):
			if l is OmniLight3D:
				(l as OmniLight3D).visible = false
				night_lanterns.append(l as OmniLight3D)

func _spawn_light_prop(
	prop_name: String,
	pos: Vector3,
	yaw_deg: float,
	terrain: Node,
	space: PhysicsDirectSpaceState3D,
	night_lanterns: Array[OmniLight3D],
	light_y_offset: float,
	omni_range: float,
	interact_type: String = "",
	label: String = "",
	message: String = "",
	npc_role: String = ""
) -> Node3D:
	var inst := _spawn_prop(prop_name, pos, yaw_deg, terrain, space, true, interact_type, label, message, npc_role)
	if not inst:
		return null
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.30)
	light.light_energy = 2.6
	light.omni_range = omni_range
	light.position = Vector3(0.0, light_y_offset, 0.0)
	light.visible = false
	inst.add_child(light)
	night_lanterns.append(light)
	return inst

func _add_box_collider(inst: Node3D) -> void:
	var merged := AABB()
	var has_aabb := false
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		if mi is MeshInstance3D and (mi as MeshInstance3D).mesh:
			var a: AABB = (mi as MeshInstance3D).get_aabb()
			if not has_aabb:
				merged = a
				has_aabb = true
			else:
				merged = merged.merge(a)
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
	_prop_rids.append(sb.get_rid())

func _is_spot_safe(pos: Vector3, terrain: Node, space: PhysicsDirectSpaceState3D, min_spacing: float = 1.35, allow_pier: bool = false) -> bool:
	for child in get_children():
		if child is Node3D:
			var cp := (child as Node3D).position
			if Vector2(cp.x - pos.x, cp.z - pos.z).length() < min_spacing:
				return false
	var sy := _get_surface_y(pos, terrain, space)
	if not allow_pier and sy < -4.2:
		return false
	if not space:
		return true
	var min_fy := 9999.0
	var max_fy := -9999.0
	var check_pts := [
		Vector2(pos.x, pos.z),
		Vector2(pos.x + 0.65, pos.z + 0.65),
		Vector2(pos.x - 0.65, pos.z + 0.65),
		Vector2(pos.x + 0.65, pos.z - 0.65),
		Vector2(pos.x - 0.65, pos.z - 0.65),
	]
	for pt2 in check_pts:
		var qr := PhysicsRayQueryParameters3D.create(Vector3(pt2.x, sy + 10.0, pt2.y), Vector3(pt2.x, sy + 0.30, pt2.y), 1, _prop_rids)
		var hr := space.intersect_ray(qr)
		if not hr.is_empty():
			return false
		var qf := PhysicsRayQueryParameters3D.create(Vector3(pt2.x, sy + 0.5, pt2.y), Vector3(pt2.x, sy - 2.5, pt2.y), 1, _prop_rids)
		var hf := space.intersect_ray(qf)
		var fy := sy
		if not hf.is_empty():
			fy = float(hf["position"].y)
		elif terrain and terrain.has_method("get_data") and terrain.get_data():
			var th_pt := float(terrain.get_data().get_height(Vector3(pt2.x, 0.0, pt2.y)))
			if not is_nan(th_pt) and th_pt > -100.0:
				fy = th_pt
			else:
				return false
		min_fy = minf(min_fy, fy)
		max_fy = maxf(max_fy, fy)
	return (max_fy - min_fy) <= 0.18

func _spawn_safe(
	prop_name: String,
	pos: Vector3,
	yaw_deg: float,
	terrain: Node,
	space: PhysicsDirectSpaceState3D,
	with_collider: bool = true,
	interact_type: String = "",
	label: String = "",
	message: String = "",
	npc_role: String = "",
	allow_pier: bool = false
) -> Node3D:
	if not _is_spot_safe(pos, terrain, space, 1.35, allow_pier):
		return null
	return _spawn_prop(prop_name, pos, yaw_deg, terrain, space, with_collider, interact_type, label, message, npc_role)

func _spawn_safe_light(
	prop_name: String,
	pos: Vector3,
	yaw_deg: float,
	terrain: Node,
	space: PhysicsDirectSpaceState3D,
	night_lanterns: Array[OmniLight3D],
	light_y_offset: float,
	omni_range: float,
	interact_type: String = "",
	label: String = "",
	message: String = "",
	npc_role: String = "",
	allow_pier: bool = false
) -> Node3D:
	if not _is_spot_safe(pos, terrain, space, 1.35, allow_pier):
		return null
	return _spawn_light_prop(prop_name, pos, yaw_deg, terrain, space, night_lanterns, light_y_offset, omni_range, interact_type, label, message, npc_role)

func _populate_extra_instances(terrain: Node, space: PhysicsDirectSpaceState3D, night_lanterns: Array[OmniLight3D]) -> void:
	# A. Castle Outer Courtyard & Baileys (verified flat plinth spots)
	var castle_extras := [
		["Barrel", Vector3(-143.0, 0.0, -63.0), 0.0],
		["Crate_Wooden", Vector3(-143.0, 0.0, -66.0), 25.0],
		["Bench", Vector3(-146.0, 0.0, -60.0), 90.0],
		["Banner_1", Vector3(-146.0, 0.0, -57.0), 90.0],
		["Banner_2", Vector3(-146.0, 0.0, -45.0), 90.0],
		["WeaponStand", Vector3(-134.0, 0.0, -63.0), -30.0],
		["Barrel_Holder", Vector3(-131.0, 0.0, -63.0), 15.0],
		["Bench", Vector3(-131.0, 0.0, -54.0), -90.0],
		["Crate_Metal", Vector3(-131.0, 0.0, -48.0), 40.0],
		["Chest_Wood", Vector3(-134.0, 0.0, -39.0), 180.0],
		["Banner_1", Vector3(-140.0, 0.0, -39.0), 180.0],
		["Crate_Wooden", Vector3(-146.0, 0.0, -42.0), -20.0],
	]
	for ce in castle_extras:
		var itype := "seat" if ce[0] == "Bench" else ""
		var lbl := "Castle Courtyard Bench" if ce[0] == "Bench" else ""
		var msg := "Rest in the Royal Castle courtyard." if ce[0] == "Bench" else ""
		var role := "seat" if ce[0] == "Bench" else ""
		_spawn_safe(ce[0], ce[1], ce[2], terrain, space, true, itype, lbl, msg, role)
	for cl in [Vector3(-146.0, 0.0, -66.0), Vector3(-131.0, 0.0, -60.0), Vector3(-146.0, 0.0, -39.0), Vector3(-131.0, 0.0, -39.0)]:
		_spawn_safe_light("Torch_Metal", cl, 0.0, terrain, space, night_lanterns, 1.5, 14.0)

	# B. North Fishing Piers (West X=-32 & East X=-22, Z=-236..-253)
	var pier_extras := [
		["Barrel", Vector3(-32.0, 0.0, -238.5), 0.0],
		["Crate_Wooden", Vector3(-32.0, 0.0, -251.0), 10.0],
		["Bucket_Wooden_1", Vector3(-32.0, 0.0, -253.0), 0.0],
		["Crate_Wooden", Vector3(-22.0, 0.0, -237.0), -15.0],
		["Barrel", Vector3(-22.0, 0.0, -249.0), 0.0],
		["Bench", Vector3(-22.0, 0.0, -251.5), 180.0],
		["Rope_1", Vector3(-22.0, 0.0, -253.2), 25.0],
	]
	for pe in pier_extras:
		var is_b: bool = pe[0] == "Bench"
		_spawn_safe(pe[0], pe[1], pe[2], terrain, space, pe[0] != "Rope_1", "seat" if is_b else "", "East Pier Bench" if is_b else "", "Watch the northern sea." if is_b else "", "seat" if is_b else "", true)
	_spawn_safe_light("lantern", Vector3(-32.0, 0.0, -254.0), 0.0, terrain, space, night_lanterns, 0.5, 12.0, "", "", "", "", true)
	_spawn_safe_light("lantern", Vector3(-22.0, 0.0, -254.2), 0.0, terrain, space, night_lanterns, 0.5, 12.0, "", "", "", "", true)

	# C. Village Avenues, Plaza Edges & Crossroads (street lanterns, barrels, crates, sacks, benches, vases)
	var street_lantern_pts := [
		Vector3(0.0, 0.0, -52.0),
		Vector3(0.0, 0.0, -35.0),
		Vector3(0.0, 0.0, -18.0),
		Vector3(12.0, 0.0, -65.5),
		Vector3(24.0, 0.0, -76.0),
		Vector3(24.0, 0.0, -92.0),
		Vector3(42.0, 0.0, -86.0),
		Vector3(56.0, 0.0, -76.0),
		Vector3(62.0, 0.0, -56.0),
		Vector3(70.0, 0.0, -40.0),
		Vector3(-14.0, 0.0, -65.5),
		Vector3(-28.0, 0.0, -65.5),
		Vector3(-44.0, 0.0, -75.0),
		Vector3(-60.0, 0.0, -95.0),
		Vector3(-72.0, 0.0, -112.0),
		Vector3(12.0, 0.0, 12.0),
		Vector3(10.0, 0.0, 32.0),
		Vector3(108.0, 0.0, -24.0),
	]
	for slp in street_lantern_pts:
		_spawn_safe_light("Torch_Metal", slp, 0.0, terrain, space, night_lanterns, 1.5, 13.0)

	var street_clutter := [
		["Barrel", Vector3(6.5, 0.0, -60.0), 0.0],
		["Crate_Wooden", Vector3(8.0, 0.0, -61.0), 20.0],
		["Bag", Vector3(7.2, 0.0, -63.0), -15.0],
		["Bench", Vector3(8.5, 0.0, -66.0), -90.0],
		["Vase_2", Vector3(-9.5, 0.0, -61.0), 0.0],
		["Barrel_Apples", Vector3(-9.0, 0.0, -68.0), 30.0],
		["FarmCrate_Carrot", Vector3(14.0, 0.0, -68.0), -10.0],
		["Crate_Wooden", Vector3(16.0, 0.0, -67.0), 40.0],
		["Barrel", Vector3(28.0, 0.0, -94.0), 0.0],
		["Bench", Vector3(31.0, 0.0, -95.0), 180.0],
		["Barrel_Holder", Vector3(40.0, 0.0, -104.0), 25.0],
		["Crate_Wooden", Vector3(52.0, 0.0, -104.0), -20.0],
		["Barrel", Vector3(58.0, 0.0, -78.0), 0.0],
		["Bench", Vector3(54.0, 0.0, -72.0), 90.0],
		["Crate_Wooden", Vector3(72.0, 0.0, -76.0), 15.0],
		["Vase_4", Vector3(-12.0, 0.0, -52.0), 0.0],
		["Barrel", Vector3(-24.0, 0.0, -54.0), 0.0],
		["Bench", Vector3(-30.0, 0.0, -68.0), 0.0],
		["Crate_Wooden", Vector3(-48.0, 0.0, -82.0), 30.0],
		["Barrel", Vector3(-68.0, 0.0, -106.0), 0.0],
		["Bench", Vector3(-76.0, 0.0, -118.0), 45.0],
		["Crate_Wooden", Vector3(4.0, 0.0, -24.0), 15.0],
		["Barrel", Vector3(6.0, 0.0, 14.0), 0.0],
		["Bench", Vector3(4.0, 0.0, 28.0), 90.0],
		["Crate_Wooden", Vector3(110.0, 0.0, -22.0), -10.0],
		["Barrel", Vector3(114.0, 0.0, -20.0), 0.0],
		["Cart", Vector3(116.0, 0.0, -23.0), 20.0],
	]
	for sc in street_clutter:
		var is_b: bool = sc[0] == "Bench"
		_spawn_safe(sc[0], sc[1], sc[2], terrain, space, sc[0] != "Bag", "seat" if is_b else "", "Street Bench" if is_b else "", "Sit and watch the village go by." if is_b else "", "seat" if is_b else "")

	# D. Extra Farm Field & Farmhouse Props
	var farm_extras := [
		["Hay", Vector3(171.5, 0.0, -44.0), 15.0],
		["FarmCrate_Apple", Vector3(171.5, 0.0, -36.0), -20.0],
		["Hay", Vector3(171.5, 0.0, -58.0), 60.0],
		["FarmCrate_Carrot", Vector3(171.5, 0.0, -66.0), 30.0],
		["Barrel", Vector3(193.5, 0.0, -47.0), 0.0],
		["Hay", Vector3(193.5, 0.0, -55.0), -40.0],
		["Hay", Vector3(169.5, 0.0, 54.0), 25.0],
		["Bucket_Wooden_1", Vector3(169.5, 0.0, 62.0), 0.0],
		["Barrel", Vector3(189.5, 0.0, 54.0), 0.0],
		["Hay", Vector3(189.5, 0.0, 62.0), 70.0],
		["FarmCrate_Carrot", Vector3(53.5, 0.0, 121.0), 15.0],
		["Hay", Vector3(34.5, 0.0, 121.0), -30.0],
		["FarmCrate_Apple", Vector3(15.5, 0.0, 121.0), 20.0],
		["Hay", Vector3(18.0, 0.0, 99.0), 10.0],
		["Cart", Vector3(11.5, 0.0, 94.0), -45.0],
		["Barrel_Apples", Vector3(119.0, 0.0, -19.0), 0.0],
		["FarmCrate_Carrot", Vector3(120.0, 0.0, -14.0), 25.0],
	]
	for fex in farm_extras:
		_spawn_safe(fex[0], fex[1], fex[2], terrain, space, true, "", "", "", "farm")

	# E. Extra Outer Forest Props
	var forest_extras := [
		["Bench", Vector3(208.5, 0.0, 22.0), 90.0],
		["Barrel", Vector3(211.5, 0.0, 20.5), 0.0],
		["Crate_Wooden", Vector3(138.0, 0.0, 108.0), -25.0],
		["Bench", Vector3(135.5, 0.0, 107.2), 180.0],
		["Barrel", Vector3(-210.0, 0.0, 61.5), 0.0],
		["Crate_Wooden", Vector3(-206.5, 0.0, 58.5), 35.0],
		["WeaponStand", Vector3(-209.5, 0.0, 58.5), 45.0],
	]
	# F. Home & Outpost Beds so every villager has a real bed for Sleeping
	var home_beds := [
		["Bed_Twin1", Vector3(-16.0, 0.0, -49.5), 0.0],
		["Bed_Twin2", Vector3(-95.5, 0.0, -126.0), 90.0],
		["Bed_Twin1", Vector3(63.2, 0.0, -68.0), 0.0],
		["Bed_Twin2", Vector3(39.8, 0.0, -96.0), -90.0],
		["Bed_Twin1", Vector3(121.0, 0.0, -19.5), 0.0],
		["Bed_Twin2", Vector3(13.0, 0.0, 98.5), 90.0],
		["Bed_Twin1", Vector3(137.0, 0.0, -240.0), 90.0],
	]
	for hb in home_beds:
		_spawn_safe(hb[0], hb[1], hb[2], terrain, space, true, "seat", "Cottage Bed", "Rest or sleep on the bed.", "bed")
	for fx in forest_extras:
		var is_b: bool = fx[0] == "Bench"
		_spawn_safe(fx[0], fx[1], fx[2], terrain, space, true, "seat" if is_b else "", "Forest Bench" if is_b else "", "Rest in the quiet forest clearing." if is_b else "", "seat" if is_b else "")
