@tool
extends Node3D

## In-Editor Level Design Toolkit for VillageLevel.
## Scrub Time of Day in the Inspector and toggle Location Zone gizmos.

@export_range(0.0, 24.0, 0.25) var preview_hour: float = 10.0:
	set(value):
		preview_hour = value
		if Engine.is_editor_hint() and is_inside_tree():
			_apply_editor_lighting(preview_hour)

@export var show_location_zones: bool = false:
	set(value):
		show_location_zones = value
		if Engine.is_editor_hint() and is_inside_tree():
			_rebuild_zone_gizmos()

const ZONE_COORDS := {
	"town_square": Vector3(0.0, -2.4, -65.46),
	"blacksmith_workshop": Vector3(47.11, -2.4, -109.61),
	"tavern": Vector3(36.36, -2.4, -98.03),
	"guard_barracks": Vector3(66.63, -2.4, -71.73),
	"healing_house": Vector3(5.91, -2.4, -1.81),
	"healing_house_2": Vector3(78.18, -2.4, -81.00),
	"healing_house_3": Vector3(-81.59, -2.4, -123.57),
	"farmhouse": Vector3(123.0, -3.0, -17.0),
	"south_farmhouse": Vector3(15.0, -3.0, 96.0),
	"castle_keep": Vector3(-137.5, 3.5, -50.6),
	"castle_gate": Vector3(-137.5, 0.9, -94.1),
	"north_pier": Vector3(-27.0, -3.27, -242.0),
	"ne_watchtower": Vector3(140.0, 0.2, -242.0),
	"forest_east": Vector3(210.37, 5.5, 22.04),
	"forest_se": Vector3(136.0, 5.2, 109.0),
	"forest_west": Vector3(-208.0, -1.2, 60.0),
}

func _ready() -> void:
	if not Engine.is_editor_hint():
		# Hide editor-only gizmos and patrol guides during live gameplay
		var gz := get_node_or_null("_ZoneGizmos")
		if gz:
			gz.visible = false
		var pr := get_node_or_null("PatrolRoutes")
		if pr:
			pr.visible = false

func _apply_editor_lighting(hour: float) -> void:
	var root := get_parent()
	if not root:
		return
	var sun := root.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
	if sun:
		var t := clampf((hour - 6.0) / 12.0, 0.0, 1.0)
		var is_day := (hour >= 6.0 and hour <= 18.5)
		sun.rotation_degrees.x = lerpf(-15.0, -165.0, t) if is_day else 30.0
		sun.light_energy = sin(t * PI) * 1.4 + 0.15 if is_day else 0.12
		sun.light_color = Color(1.0, 0.94, 0.84) if (hour > 7.5 and hour < 17.0) else Color(1.0, 0.68, 0.42)
	var night := (hour < 6.5 or hour >= 18.5)
	var gp := root.get_node_or_null("GameplayProps")
	if gp:
		for l in gp.find_children("*", "OmniLight3D", true, false):
			if l is OmniLight3D:
				(l as OmniLight3D).visible = night

func _rebuild_zone_gizmos() -> void:
	var old := get_node_or_null("_ZoneGizmos")
	if old:
		old.queue_free()
	if not show_location_zones:
		return
	var container := Node3D.new()
	container.name = "_ZoneGizmos"
	add_child(container)
	for zname in ZONE_COORDS.keys():
		var pos: Vector3 = ZONE_COORDS[zname]
		var lbl := Label3D.new()
		lbl.text = zname
		lbl.position = pos + Vector3(0.0, 3.2, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 48
		lbl.modulate = Color(0.3, 0.95, 1.0)
		container.add_child(lbl)
