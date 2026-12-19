extends Node2D

@onready var city_map: Node2D = $CityMap
@onready var ui_hud: Control = $UI/UiHud
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	if city_map and ui_hud:
		city_map.active_slot_changed.connect(ui_hud.show_slot_info)
		camera.map_tapped.connect(city_map.select_at)
		camera.blocking_controls.assign([ui_hud.get_node("TopBar"), ui_hud.get_node("BottomPanel"), ui_hud.dialog])
		ui_hud.selection_closed.connect(city_map.clear_selection)
