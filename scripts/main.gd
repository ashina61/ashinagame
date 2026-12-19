extends Node2D

@onready var city_map: Node2D = $CityMap
@onready var island_map: Node2D = $IslandMap
@onready var ui_hud: Control = $UI/UiHud
@onready var camera: Camera2D = $Camera2D

var _camera_memory := {"city": Vector2.ZERO, "island": Vector2.ZERO}

func _ready() -> void:
	city_map.active_slot_changed.connect(ui_hud.show_slot_info)
	island_map.element_selected.connect(ui_hud.show_island_info)
	camera.map_tapped.connect(_on_map_tapped)
	camera.blocking_controls.assign([ui_hud.get_node("TopBar"), ui_hud.get_node("BottomPanel"), ui_hud.dialog, ui_hud.view_btn])
	ui_hud.selection_closed.connect(_clear_selection)
	ui_hud.view_requested.connect(show_view)

func current_view() -> String:
	return "island" if island_map.visible else "city"

## Switches between the city and the island; each keeps its own camera spot.
func show_view(view: String) -> void:
	if view == current_view():
		return
	_camera_memory[current_view()] = camera.position
	ui_hud.close_panel()
	city_map.visible = view == "city"
	island_map.visible = view == "island"
	camera.position = _camera_memory[view]
	camera.force_update_scroll()
	ui_hud.set_view(view)

func _on_map_tapped(p: Vector2) -> void:
	if island_map.visible:
		island_map.select_at(p)
	else:
		city_map.select_at(p)

func _clear_selection() -> void:
	city_map.clear_selection()
	island_map.clear_selection()
