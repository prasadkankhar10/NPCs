@tool
extends Node3D
## Switch between the 4 curated Town Square layout presets directly inside the real Town Square.
## Nothing in your existing GameplayProps is deleted or modified.

@export_enum("None (Hide All)", "1 - Classic Market Circle", "2 - Grand Fountain Plaza", "3 - Bustling Trade Alley", "4 - Evening Gathering Square")
var active_preset: int = 1:
	set(v):
		active_preset = v
		_apply_preset()

func _ready() -> void:
	_apply_preset()

func _apply_preset() -> void:
	var names := [
		"",
		"Preset_1_Market_Circle",
		"Preset_2_Fountain_Plaza",
		"Preset_3_Trade_Alley",
		"Preset_4_Evening_Square",
	]
	for i in range(1, names.size()):
		var n := get_node_or_null(names[i])
		if n:
			n.visible = (i == active_preset)
