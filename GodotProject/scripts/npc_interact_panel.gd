extends PanelContainer
class_name NPCInteractPanel

## Player-to-NPC Interaction, Trading, Gossip, Work & Quests Panel (Press E near any NPC)

var _sim: Node = null
var _village: Node = null
var _npc_id: int = 0
var _npc_data: Dictionary = {}

var _title_lbl: Label
var _dialogue_lbl: RichTextLabel
var _player_lbl: Label
var _quest_lbl: Label

func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(520, 440)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.09, 0.14, 0.95)
	st.border_color = Color(0.45, 0.82, 1.0, 0.9)
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.set_content_margin_all(14)
	add_theme_stylebox_override("panel", st)
	_build_ui()

func setup(sim_node: Node, village_node: Node) -> void:
	_sim = sim_node
	_village = village_node

func open_for_npc(npc_data: Dictionary) -> void:
	_npc_data = npc_data
	_npc_id = int(npc_data.get("id", 0))
	visible = true
	if _sim and _sim.has_method("player_talk_to_npc"):
		var msg: String = _sim.player_talk_to_npc(_npc_id)
		_dialogue_lbl.text = msg
	_refresh_info()
	var p = _village.get_node_or_null("Player") if _village else null
	if p and p.has_method("release_mouse"):
		p.release_mouse()

func close_panel() -> void:
	visible = false
	var p = _village.get_node_or_null("Player") if _village else null
	if p and p.has_method("capture_mouse"):
		p.capture_mouse()

func _build_ui() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	add_child(vb)

	var hdr := HBoxContainer.new()
	_title_lbl = Label.new()
	_title_lbl.text = "Talk to Villager [E]"
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	hdr.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.pressed.connect(close_panel)
	hdr.add_child(close_btn)
	vb.add_child(hdr)

	_player_lbl = Label.new()
	_player_lbl.add_theme_font_size_override("font_size", 12)
	_player_lbl.add_theme_color_override("font_color", Color(0.65, 0.95, 0.72))
	vb.add_child(_player_lbl)

	_dialogue_lbl = RichTextLabel.new()
	_dialogue_lbl.bbcode_enabled = true
	_dialogue_lbl.custom_minimum_size = Vector2(0, 95)
	_dialogue_lbl.fit_content = false
	vb.add_child(_dialogue_lbl)

	var row1 := HFlowContainer.new()
	row1.add_theme_constant_override("h_separation", 6)
	row1.add_theme_constant_override("v_separation", 4)
	vb.add_child(row1)

	_btn(row1, "Ask Rumor", func():
		if _sim:
			_dialogue_lbl.text = _sim.player_talk_to_npc(_npc_id)
			_refresh_info()
	)
	_btn(row1, "Gift (10c)", func():
		if _sim and _sim.player_gift_npc(_npc_id, 10):
			_dialogue_lbl.text = "You gifted 10c! They appreciate your generosity."
		else:
			_dialogue_lbl.text = "Not enough coin to gift 10c."
		_refresh_info()
	)
	_btn(row1, "Spread Gossip", func():
		if _sim and _sim.player_spread_rumor_to_npc(_npc_id):
			_dialogue_lbl.text = "You whispered a village rumor to %s." % _npc_data.get("name", "them")
		_refresh_info()
	)
	_btn(row1, "Buy Meal", func():
		if _sim and _sim.player_buy_from_npc(_npc_id, "cooked_meal"):
			_dialogue_lbl.text = "Bought cooked_meal!"
		else:
			_dialogue_lbl.text = "They have no cooked_meal in stock (or not enough coin)."
		_refresh_info()
	)
	_btn(row1, "Sell Wheat", func():
		if _sim and _sim.player_sell_to_npc(_npc_id, "wheat_grain"):
			_dialogue_lbl.text = "Sold wheat_grain!"
		else:
			_dialogue_lbl.text = "You have no wheat_grain to sell."
		_refresh_info()
	)
	_btn(row1, "Sell Sickle", func():
		if _sim and _sim.player_sell_to_npc(_npc_id, "iron_sickle"):
			_dialogue_lbl.text = "Sold iron_sickle!"
		else:
			_dialogue_lbl.text = "You have no iron_sickle to sell."
		_refresh_info()
	)

	var row2 := HFlowContainer.new()
	row2.add_theme_constant_override("h_separation", 6)
	row2.add_theme_constant_override("v_separation", 4)
	vb.add_child(row2)

	_btn(row2, "Work: Forge (+25c)", func():
		if _sim and _sim.player_do_work("forge"):
			_dialogue_lbl.text = "Helped Karan at the forge! Earned +25c & 1 iron_sickle."
		_refresh_info()
	)
	_btn(row2, "Work: Harvest (+18c)", func():
		if _sim and _sim.player_do_work("harvest"):
			_dialogue_lbl.text = "Helped harvest crops! Earned +18c & 2 wheat_grain."
		_refresh_info()
	)
	_btn(row2, "Forage Herbs", func():
		if _sim and _sim.player_do_work("forage"):
			_dialogue_lbl.text = "Gathered +2 medicinal_herbs from the woods!"
		_refresh_info()
	)
	_btn(row2, "Work: Watch (+20c)", func():
		if _sim and _sim.player_do_work("patrol"):
			_dialogue_lbl.text = "Assisted the village watch! Earned +20c."
		_refresh_info()
	)

	_quest_lbl = Label.new()
	_quest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_lbl.add_theme_font_size_override("font_size", 12)
	vb.add_child(_quest_lbl)

	var q_row := HFlowContainer.new()
	q_row.add_theme_constant_override("h_separation", 6)
	vb.add_child(q_row)
	for qid in [1, 2, 3, 4]:
		_btn(q_row, "Complete Q%d" % qid, func():
			if _sim and _sim.player_complete_quest(qid):
				_dialogue_lbl.text = "Quest #%d completed! Reward collected." % qid
			else:
				_dialogue_lbl.text = "Quest #%d not ready yet (check required item)." % qid
			_refresh_info()
		)

func _btn(parent: Node, txt: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = txt
	b.pressed.connect(cb)
	parent.add_child(b)

func _refresh_info() -> void:
	if not _sim:
		return
	var npc_name := str(_npc_data.get("name", "Villager"))
	var occ := str(_npc_data.get("occupation", ""))
	_title_lbl.text = "%s — %s [E / Esc]" % [npc_name, occ]

	if _sim.has_method("get_player_status"):
		var ps: Dictionary = _sim.get_player_status()
		_player_lbl.text = "Player Funds: %s  |  Quests Done: %d  |  Bag: %s" % [
			str(ps.get("formatted", "0c")),
			int(ps.get("completed_quests", 0)),
			str(ps.get("inventory_summary", "Empty"))
		]
		var qlines := PackedStringArray()
		for q in ps.get("quests", []):
			var mark := "[DONE]" if q.get("completed", false) else ("[ACTIVE]" if q.get("accepted", false) else "[OPEN]")
			qlines.append("Q%d %s %s (%dc)" % [int(q.get("id", 0)), mark, str(q.get("title", "")), int(q.get("reward_copper", 0))])
		_quest_lbl.text = "\n".join(qlines)
