extends PanelContainer
## Live 2-Hour Simulation Chronicle, Relationship Matrix & Debug Controls (F7)

var _sim: Node = null
var _village: Node = null

var _status_label: Label
var _summary_label: Label
var _feed_text: RichTextLabel
var _rel_text: RichTextLabel
var _refresh_timer: float = 0.0
var _shown_complete_banner: bool = false

func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(540, 560)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.13, 0.94)
	style.border_color = Color(0.9, 0.7, 0.28, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", style)
	_build_ui()

func setup(sim_node: Node, village_node: Node) -> void:
	_sim = sim_node
	_village = village_node

func toggle_visibility() -> void:
	visible = not visible
	if visible:
		refresh()
		if _village and _village.get_node_or_null("Player"):
			var p = _village.get_node("Player")
			if p.has_method("release_mouse"):
				p.release_mouse()
	else:
		if _village and _village.get_node_or_null("Player"):
			var p = _village.get_node("Player")
			if p.has_method("capture_mouse"):
				p.capture_mouse()

func _process(delta: float) -> void:
	if not _sim:
		return
	_refresh_timer += delta
	if _refresh_timer >= 1.0:
		_refresh_timer = 0.0
		var st: Dictionary = _sim.get_world_status()
		if st.get("is_complete", false) and not _shown_complete_banner:
			_shown_complete_banner = true
			save_report()
			visible = true
			refresh()
		elif visible:
			refresh()

func _build_ui() -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	add_child(vb)

	# Header
	var hdr := HBoxContainer.new()
	var title := Label.new()
	title.text = "2-HR EMERGENT CHRONICLE & DEBUG [F7]"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.pressed.connect(toggle_visibility)
	hdr.add_child(close_btn)
	vb.add_child(hdr)

	_status_label = Label.new()
	_status_label.text = "Seed: - | Weather: - | Market: 1.00x | Progress: 0/4800m"
	_status_label.add_theme_font_size_override("font_size", 12)
	vb.add_child(_status_label)

	# Debug trigger buttons
	var dbg_row := HFlowContainer.new()
	dbg_row.add_theme_constant_override("h_separation", 6)
	dbg_row.add_theme_constant_override("v_separation", 4)
	vb.add_child(dbg_row)

	_add_btn(dbg_row, "Event", func(): if _sim: _sim.trigger_random_event(); _sync_and_refresh())
	_add_btn(dbg_row, "Chat Now", func():
		if _sim:
			var a := (randi() % 5) + 1
			var b := ((a + (randi() % 4)) % 5) + 1
			_sim.trigger_encounter(a, b)
			_sync_and_refresh()
	)
	_add_btn(dbg_row, "+1h", func(): if _sim: _sim.fast_forward_minutes(60); _snap_and_refresh())
	_add_btn(dbg_row, "+6h", func(): if _sim: _sim.fast_forward_minutes(360); _snap_and_refresh())
	_add_btn(dbg_row, "+24h", func(): if _sim: _sim.fast_forward_minutes(1440); _snap_and_refresh())
	_add_btn(dbg_row, "Sim 2hr", func():
		if _sim:
			var st: Dictionary = _sim.get_world_status()
			var rem := int(st.get("target_minutes", 4800)) - int(st.get("elapsed_minutes", 0))
			if rem > 0: _sim.fast_forward_minutes(rem)
			_shown_complete_banner = true
			save_report()
			_snap_and_refresh()
	)
	_add_btn(dbg_row, "New Seed", func():
		if _sim:
			_shown_complete_banner = false
			if _village and _village.has_method("clear_all_npc_speech"):
				_village.clear_all_npc_speech()
			_sim.reset_simulation(randi() % 90000 + 1000)
			_snap_and_refresh()
	)
	_add_btn(dbg_row, "Save Report", save_report)

	# Tabs
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(tabs)

	_feed_text = RichTextLabel.new()
	_feed_text.name = "Chronicle Feed"
	_feed_text.bbcode_enabled = true
	_feed_text.scroll_following = false
	tabs.add_child(_feed_text)

	var rel_box := VBoxContainer.new()
	rel_box.name = "Summary & Relations"
	tabs.add_child(rel_box)

	_summary_label = Label.new()
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_label.add_theme_font_size_override("font_size", 12)
	rel_box.add_child(_summary_label)

	_rel_text = RichTextLabel.new()
	_rel_text.bbcode_enabled = true
	_rel_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rel_box.add_child(_rel_text)

func _add_btn(parent: Node, label: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.pressed.connect(cb)
	parent.add_child(b)

func _sync_and_refresh() -> void:
	if _village and _village.has_method("_poll_cpp_simulator_state"):
		_village._poll_cpp_simulator_state()
	refresh()

func _snap_and_refresh() -> void:
	if _village and _village.has_method("snap_all_npcs_to_targets"):
		_village.snap_all_npcs_to_targets()
	_sync_and_refresh()

func refresh() -> void:
	if not _sim:
		return
	var st: Dictionary = _sim.get_world_status()
	var elapsed := int(st.get("elapsed_minutes", 0))
	var target := int(st.get("target_minutes", 4800))
	var pct := clampf(float(elapsed) / maxf(float(target), 1.0) * 100.0, 0.0, 100.0)
	_status_label.text = "Seed #%d | %s | Market %.2fx | Sick: %s | %d/%dm (%.1f%%)%s" % [
		int(st.get("seed", 0)),
		str(st.get("weather", "Clear")),
		float(st.get("price_mult", 1.0)),
		str(st.get("sick_npc", "None")),
		elapsed, target, pct,
		" [COMPLETE]" if st.get("is_complete", false) else ""
	]

	# Chronicle feed
	var entries: Array = _sim.get_chronicle_entries(60)
	var lines := PackedStringArray()
	for e in entries:
		var cat: String = str(e.get("category", "chat"))
		var col := "#d0d7de"
		match cat:
			"event": col = "#ffd866"
			"gossip": col = "#d2a8ff"
			"argument": col = "#ff7b72"
			"refusal": col = "#ffa657"
			"trade": col = "#7ee787"
			"chat": col = "#79c0ff"
			"decision": col = "#a5d6ff"
		lines.append("[color=#8b949e]%s[/color] [color=%s][%s][/color] %s" % [
			str(e.get("time", "")), col, cat.to_upper(), str(e.get("text", ""))
		])
	_feed_text.text = "\n".join(lines)

	# Run Summary
	var sum: Dictionary = _sim.get_run_summary()
	_summary_label.text = "Richest: %s (%dc)  |  Best Friends: %s  |  Biggest Rivalry: %s\nChats: %d  |  Gossip: %d  |  Trades: %d  |  Refusals: %d  |  Arguments: %d  |  Events: %d  |  Detours: %d" % [
		str(sum.get("richest", "-")), int(sum.get("richest_copper", 0)),
		str(sum.get("best_friends", "-")), str(sum.get("biggest_rivalry", "-")),
		int(sum.get("conversations", 0)), int(sum.get("gossip_shares", 0)),
		int(sum.get("trades", 0)), int(sum.get("trade_refusals", 0)),
		int(sum.get("arguments", 0)), int(sum.get("world_events", 0)),
		int(sum.get("deviations", 0))
	]

	# Relationship Matrix
	var mat: Array = _sim.get_relationship_matrix()
	var rlines := PackedStringArray()
	for row in mat:
		var s := "[b]%s[/b]: " % str(row.get("name", ""))
		var parts := PackedStringArray()
		for r in row.get("relations", []):
			var tr := float(r.get("trust", 0.5))
			var fr := float(r.get("friendship", 0.5))
			var tc := "#7ee787" if tr >= 0.6 else ("#ff7b72" if tr < 0.36 else "#e3b341")
			parts.append("%s [color=%s]T:%.2f F:%.2f[/color]" % [str(r.get("target", "")), tc, tr, fr])
		rlines.append(s + "  |  ".join(parts))
	_rel_text.text = "\n".join(rlines)

func save_report() -> void:
	if not _sim:
		return
	var report := {
		"status": _sim.get_world_status(),
		"summary": _sim.get_run_summary(),
		"relationships": _sim.get_relationship_matrix(),
		"chronicle": _sim.get_chronicle_entries(250),
	}
	var f := FileAccess.open("user://simulation_chronicle.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(report, "\t"))
		f.close()
		var abs_path := ProjectSettings.globalize_path("user://simulation_chronicle.json")
		if _status_label:
			_status_label.text = "Saved: " + abs_path
		print("[Chronicle] Saved report to ", abs_path)
