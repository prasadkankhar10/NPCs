class_name AIGraphPanel
extends PanelContainer

## Living Realms — Real-Time Live AI Decision Graph
## Visualizes Utility Curves, Drive Scores, Winning Decision Rationale, and GOAP Action Pipelines in Real-Time.

signal closed()

@export var selected_npc_id: int = 1

# Node references
var title_label: Label
var close_btn: Button
var npc_tab_container: HBoxContainer
var winner_badge: PanelContainer
var winner_activity_lbl: Label
var winner_reason_lbl: Label
var winner_score_lbl: Label
var utility_bars_vbox: VBoxContainer
var goap_pipeline_vbox: VBoxContainer
var vitality_lbl: Label

# Colors for Utility Drives
const DRIVE_COLORS: Dictionary = {
	"Eating": Color(0.95, 0.45, 0.15),       # Orange
	"Sleeping": Color(0.45, 0.35, 0.85),     # Royal Purple
	"Working": Color(0.20, 0.65, 0.95),      # Azure Blue
	"Trading": Color(0.95, 0.80, 0.20),      # Gold
	"Patrolling": Color(0.85, 0.25, 0.25),   # Crimson
	"Socializing": Color(0.25, 0.85, 0.45),  # Spring Green
	"Resting": Color(0.35, 0.75, 0.75),      # Teal
	"Fleeing": Color(1.00, 0.20, 0.20),      # Bright Red
	"Idle": Color(0.60, 0.60, 0.60)          # Neutral Grey
}

var _cpp_simulator: Node = null

func _ready() -> void:
	_build_ui_hierarchy()
	_bind_signals()

func set_simulator(simulator: Node) -> void:
	_cpp_simulator = simulator

func select_npc(npc_id: int) -> void:
	selected_npc_id = npc_id
	_highlight_selected_npc_tab()
	refresh_graph()

func _bind_signals() -> void:
	if close_btn:
		close_btn.pressed.connect(func():
			visible = false
			closed.emit()
		)

func _highlight_selected_npc_tab() -> void:
	if not npc_tab_container:
		return
	for child in npc_tab_container.get_children():
		if child is Button:
			var btn_id = child.get_meta("npc_id", 0)
			child.flat = (btn_id != selected_npc_id)

func refresh_graph() -> void:
	if not visible:
		return

	var ai_data: Dictionary = {}
	if _cpp_simulator and _cpp_simulator.has_method("get_npc_ai_graph"):
		ai_data = _cpp_simulator.get_npc_ai_graph(selected_npc_id)
	else:
		ai_data = _generate_fallback_ai_data(selected_npc_id)

	_update_header(ai_data)
	_update_winning_decision(ai_data)
	_update_utility_graph(ai_data)
	_update_goap_pipeline(ai_data)

func _update_header(data: Dictionary) -> void:
	var v_name = data.get("name", "Villager")
	var v_occ = data.get("occupation", "Role")
	if title_label:
		title_label.text = "🧠 LIVE AI DECISION GRAPH: %s (%s)" % [v_name.to_upper(), v_occ]

func _update_winning_decision(data: Dictionary) -> void:
	var win_act = data.get("winning_activity", "Idle")
	var win_reason = data.get("winning_reason", "Awaiting routine")
	var win_score = float(data.get("winning_score", 0.0))
	var detail = data.get("activity_detail", "")

	if winner_activity_lbl:
		winner_activity_lbl.text = "★ ACTIVE GOAL: %s (Score: %.1f)" % [win_act.to_upper(), win_score]
		var col = DRIVE_COLORS.get(win_act, Color.WHITE)
		winner_activity_lbl.modulate = col

	if winner_reason_lbl:
		winner_reason_lbl.text = "Primary Reason: \"%s\"\nCurrent Action: %s" % [win_reason, detail]

func _update_utility_graph(data: Dictionary) -> void:
	if not utility_bars_vbox:
		return

	for child in utility_bars_vbox.get_children():
		child.queue_free()

	var utility_scores: Array = data.get("utility_scores", [])
	var winning_act = data.get("winning_activity", "")

	for item in utility_scores:
		var act_name = item.get("activity", "Unknown")
		var score = float(item.get("score", 0.0))
		var normalized = float(item.get("normalized", 0.0))
		var reason = str(item.get("reason", ""))
		var is_winner = (act_name == winning_act)

		var row = VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)

		# Label row: Name + Score
		var h_header = HBoxContainer.new()
		var lbl_name = Label.new()
		lbl_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_name.text = "%s %s" % ["★ " if is_winner else "  ", act_name]
		var drive_col = DRIVE_COLORS.get(act_name, Color.WHITE)
		lbl_name.modulate = drive_col if is_winner else drive_col.lerp(Color.WHITE, 0.4)
		if is_winner:
			lbl_name.add_theme_font_size_override("font_size", 14)
		h_header.add_child(lbl_name)

		var lbl_score = Label.new()
		lbl_score.text = "%.1f pts" % score
		lbl_score.modulate = drive_col
		h_header.add_child(lbl_score)
		row.add_child(h_header)

		# Progress Bar
		var bar = ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 1.0
		bar.value = normalized
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 10 if is_winner else 6)
		
		# Custom bar styling
		var fill_style = StyleBoxFlat.new()
		fill_style.bg_color = drive_col
		fill_style.corner_radius_top_left = 3
		fill_style.corner_radius_bottom_left = 3
		bar.add_theme_stylebox_override("fill", fill_style)
		row.add_child(bar)

		# Reason subtitle
		var lbl_reason = Label.new()
		lbl_reason.text = "   ↳ %s" % reason
		lbl_reason.add_theme_font_size_override("font_size", 11)
		lbl_reason.modulate = Color(0.75, 0.75, 0.75, 0.8)
		row.add_child(lbl_reason)

		utility_bars_vbox.add_child(row)

func _update_goap_pipeline(data: Dictionary) -> void:
	if not goap_pipeline_vbox:
		return

	for child in goap_pipeline_vbox.get_children():
		child.queue_free()

	var plan_steps: Array = data.get("action_plan", [])
	var cur_step_idx = 0 # Default active first step

	for i in range(plan_steps.size()):
		var step_text = str(plan_steps[i])
		var is_active = (i == cur_step_idx)

		var step_panel = PanelContainer.new()
		var p_style = StyleBoxFlat.new()
		if is_active:
			p_style.bg_color = Color(0.18, 0.35, 0.22, 0.9)
			p_style.border_color = Color(0.3, 0.95, 0.5, 1.0)
			p_style.set_border_width_all(2)
		else:
			p_style.bg_color = Color(0.10, 0.12, 0.16, 0.75)
			p_style.border_color = Color(0.3, 0.35, 0.45, 0.4)
			p_style.set_border_width_all(1)
		p_style.set_corner_radius_all(6)
		p_style.set_content_margin_all(8)
		step_panel.add_theme_stylebox_override("panel", p_style)

		var h_box = HBoxContainer.new()
		h_box.add_theme_constant_override("separation", 10)

		var badge = Label.new()
		badge.text = "[ACTIVE]" if is_active else "[QUEUED]"
		badge.modulate = Color(0.3, 1.0, 0.5) if is_active else Color(0.6, 0.65, 0.7)
		badge.add_theme_font_size_override("font_size", 11)
		h_box.add_child(badge)

		var desc = Label.new()
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.text = step_text
		desc.add_theme_font_size_override("font_size", 13)
		if is_active:
			desc.modulate = Color.WHITE
		else:
			desc.modulate = Color(0.8, 0.85, 0.9, 0.85)
		h_box.add_child(desc)

		step_panel.add_child(h_box)
		goap_pipeline_vbox.add_child(step_panel)

		# Connector arrow between steps
		if i < plan_steps.size() - 1:
			var arrow = Label.new()
			arrow.text = "        ▼"
			arrow.modulate = Color(0.5, 0.8, 0.6, 0.7) if is_active else Color(0.4, 0.45, 0.5, 0.5)
			arrow.add_theme_font_size_override("font_size", 11)
			goap_pipeline_vbox.add_child(arrow)

func _generate_fallback_ai_data(npc_id: int) -> Dictionary:
	var names = {1: "Karan", 2: "Vikram", 3: "Omkar", 4: "Aishwarya", 5: "Prashant"}
	var occs = {1: "Blacksmith", 2: "Farmer", 3: "Merchant", 4: "Healer", 5: "Guard"}
	var v_name = names.get(npc_id, "Villager")
	var v_occ = occs.get(npc_id, "Laborer")

	return {
		"npc_id": npc_id,
		"name": v_name,
		"occupation": v_occ,
		"winning_activity": "Working",
		"winning_reason": "Scheduled occupational shift at workplace",
		"winning_score": 78.5,
		"activity_detail": "Performing trade routine in the village",
		"utility_scores": [
			{"activity": "Working", "score": 78.5, "normalized": 1.0, "reason": "Shift scheduled at workplace"},
			{"activity": "Eating", "score": 38.0, "normalized": 0.48, "reason": "Moderate hunger (35%)"},
			{"activity": "Resting", "score": 24.0, "normalized": 0.30, "reason": "Slight fatigue"},
			{"activity": "Socializing", "score": 18.5, "normalized": 0.23, "reason": "Comfortable social level"},
			{"activity": "Trading", "score": 15.0, "normalized": 0.19, "reason": "Market commerce interest"},
			{"activity": "Sleeping", "score": 6.0, "normalized": 0.08, "reason": "Energy high (85%)"},
			{"activity": "Patrolling", "score": 5.0, "normalized": 0.06, "reason": "Village secure"},
			{"activity": "Fleeing", "score": 0.0, "normalized": 0.00, "reason": "No threats present"}
		],
		"action_plan": [
			"1. Pathfind to assigned workplace location",
			"2. Inspect available tools and inventory",
			"3. Execute production task",
			"4. Assess vitality and check next goal"
		]
	}

func _build_ui_hierarchy() -> void:
	custom_minimum_size = Vector2(860, 540)
	
	var main_style = StyleBoxFlat.new()
	main_style.bg_color = Color(0.06, 0.08, 0.12, 0.94)
	main_style.border_color = Color(0.85, 0.65, 0.25, 0.9)
	main_style.set_border_width_all(2)
	main_style.set_corner_radius_all(12)
	main_style.set_content_margin_all(16)
	add_theme_stylebox_override("panel", main_style)

	var root_vbox = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	add_child(root_vbox)

	# --- TOP HEADER: Title + Close Button ---
	var header_hbox = HBoxContainer.new()
	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.text = "🧠 LIVE AI DECISION GRAPH & UTILITY BRAIN"
	title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.4))
	title_label.add_theme_font_size_override("font_size", 18)
	header_hbox.add_child(title_label)

	close_btn = Button.new()
	close_btn.text = "  ✕ Close [G]  "
	close_btn.flat = false
	header_hbox.add_child(close_btn)
	root_vbox.add_child(header_hbox)

	# --- NPC TABS BAR ---
	npc_tab_container = HBoxContainer.new()
	npc_tab_container.add_theme_constant_override("separation", 8)
	var npc_names = [
		{"id": 1, "label": "[1] Karan (Smith)"},
		{"id": 2, "label": "[2] Vikram (Farmer)"},
		{"id": 3, "label": "[3] Omkar (Merchant)"},
		{"id": 4, "label": "[4] Aishwarya (Healer)"},
		{"id": 5, "label": "[5] Prashant (Guard)"}
	]
	for n in npc_names:
		var btn = Button.new()
		btn.text = n["label"]
		btn.set_meta("npc_id", n["id"])
		var nid = n["id"]
		btn.pressed.connect(func(): select_npc(nid))
		npc_tab_container.add_child(btn)
	root_vbox.add_child(npc_tab_container)

	# --- WINNER BANNER ---
	winner_badge = PanelContainer.new()
	var w_style = StyleBoxFlat.new()
	w_style.bg_color = Color(0.12, 0.16, 0.22, 0.85)
	w_style.border_color = Color(1.0, 0.8, 0.2, 0.75)
	w_style.set_border_width_all(1)
	w_style.set_corner_radius_all(8)
	w_style.set_content_margin_all(10)
	winner_badge.add_theme_stylebox_override("panel", w_style)

	var w_vbox = VBoxContainer.new()
	winner_activity_lbl = Label.new()
	winner_activity_lbl.text = "★ ACTIVE DECISION"
	winner_activity_lbl.add_theme_font_size_override("font_size", 16)
	w_vbox.add_child(winner_activity_lbl)

	winner_reason_lbl = Label.new()
	winner_reason_lbl.text = "Evaluating AI curves..."
	winner_reason_lbl.add_theme_font_size_override("font_size", 13)
	winner_reason_lbl.modulate = Color(0.9, 0.95, 1.0)
	w_vbox.add_child(winner_reason_lbl)

	winner_badge.add_child(w_vbox)
	root_vbox.add_child(winner_badge)

	# --- MAIN SPLIT CONTENT: Utility Curves (Left) vs GOAP Pipeline (Right) ---
	var content_split = HBoxContainer.new()
	content_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_split.add_theme_constant_override("separation", 20)

	# Left Column: Utility AI Drives
	var left_col = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 8)

	var left_header = Label.new()
	left_header.text = "📊 COMPETING UTILITY DRIVES (LIVE SCORES)"
	left_header.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
	left_header.add_theme_font_size_override("font_size", 14)
	left_col.add_child(left_header)

	var scroll_left = ScrollContainer.new()
	scroll_left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	utility_bars_vbox = VBoxContainer.new()
	utility_bars_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	utility_bars_vbox.add_theme_constant_override("separation", 10)
	scroll_left.add_child(utility_bars_vbox)
	left_col.add_child(scroll_left)
	content_split.add_child(left_col)

	# Vertical Divider
	var v_sep = VSeparator.new()
	content_split.add_child(v_sep)

	# Right Column: GOAP Action Plan
	var right_col = VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 8)

	var right_header = Label.new()
	right_header.text = "⛓️ ACTIVE GOAP ACTION PLAN (PIPELINE)"
	right_header.add_theme_color_override("font_color", Color(0.4, 1.0, 0.7))
	right_header.add_theme_font_size_override("font_size", 14)
	right_col.add_child(right_header)

	var scroll_right = ScrollContainer.new()
	scroll_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	goap_pipeline_vbox = VBoxContainer.new()
	goap_pipeline_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goap_pipeline_vbox.add_theme_constant_override("separation", 6)
	scroll_right.add_child(goap_pipeline_vbox)
	right_col.add_child(scroll_right)
	content_split.add_child(right_col)

	root_vbox.add_child(content_split)
