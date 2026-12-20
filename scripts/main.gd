extends Node2D

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

const BOUNDS := {
	"city": Rect2(-983, -553, 1966, 1106),
	"island": Rect2(-850, -500, 1700, 1000),
	"world": Rect2(-1450, -1000, 2900, 2000),
}

@onready var city_map: Node2D = $CityMap
@onready var island_map: Node2D = $IslandMap
@onready var world_map: Node2D = $WorldMap
@onready var ui_hud: Control = $UI/UiHud
@onready var camera: Camera2D = $Camera2D

var _camera_memory := {"city": Vector2(0, 0), "island": Vector2.ZERO, "world": Vector2.ZERO}
## The city opens close enough to read the buildings on a phone.
var _zoom_memory := {"city": 1.25, "island": 1.0, "world": 1.0}

func _ready() -> void:
	UiTheme.apply_phone_scale(get_window())
	get_window().size_changed.connect(func(): UiTheme.apply_phone_scale(get_window()))
	_center_island_camera()
	camera.map_bounds = BOUNDS["city"]
	camera.position = _camera_memory["city"]
	camera._apply_zoom(_zoom_memory["city"])
	city_map.active_slot_changed.connect(ui_hud.show_slot_info)
	island_map.element_selected.connect(ui_hud.show_island_info)
	world_map.island_selected.connect(ui_hud.show_island_info)
	camera.map_tapped.connect(_on_map_tapped)
	camera.blocking_controls.assign([ui_hud.get_node("TopBar"), ui_hud.get_node("BottomPanel"), ui_hud.dialog, ui_hud.nav, ui_hud.queue_chip, ui_hud.quest_chip, ui_hud.city_badge])
	ui_hud.selection_closed.connect(_clear_selection)
	ui_hud.view_requested.connect(show_view)
	ui_hud.island_requested.connect(show_island)
	ui_hud.focus_plot_requested.connect(focus_plot)
	GameState.city_changed.connect(_on_city_changed)

## Start between home and the island centre so the sites are in view too.
func _center_island_camera() -> void:
	var home: Dictionary = island_map.element(GameState.city.get("spot", ""))
	_camera_memory["island"] = Vector2(home.get("pos", Vector2.ZERO)) * 0.5
	_camera_memory["world"] = world_map.island_pos(GameState.city.get("island", ""))

func current_view() -> String:
	if world_map.visible:
		return "world"
	return "island" if island_map.visible else "city"

## Switches between the city, the island and the world; each keeps its own camera spot.
func show_view(view: String, keep_island := false) -> void:
	if view == "island" and not keep_island and island_map.island_id != GameState.city.get("island", ""):
		show_island(GameState.city.get("island", ""))
		return
	if view == current_view():
		return
	_camera_memory[current_view()] = camera.position
	_zoom_memory[current_view()] = camera.zoom.x
	ui_hud.close_panel()
	city_map.visible = view == "city"
	island_map.visible = view == "island"
	world_map.visible = view == "world"
	camera.map_bounds = BOUNDS[view]
	camera.position = _camera_memory[view]
	camera._apply_zoom(_zoom_memory[view])
	camera.force_update_scroll()
	ui_hud.set_view(view)

## Opens any island, e.g. from the world map.
func show_island(island_id: String) -> void:
	var changed: bool = island_map.island_id != island_id
	island_map.show_island(island_id)
	if changed:
		var own: Dictionary = GameState.city_at(island_id, GameState.city.get("spot", "")) if island_id == GameState.city.get("island") else {}
		_camera_memory["island"] = Vector2(island_map.element(own.get("spot", "")).get("pos", Vector2.ZERO)) * 0.5
		if current_view() == "island":
			camera.position = _camera_memory["island"]
	if current_view() != "island":
		show_view("island", true)

func _on_map_tapped(p: Vector2) -> void:
	match current_view():
		"world":
			world_map.select_at(p)
		"island":
			island_map.select_at(p)
		_:
			city_map.select_at(p)

func _clear_selection() -> void:
	city_map.clear_selection()
	island_map.clear_selection()
	world_map.clear_selection()

func _on_city_changed() -> void:
	ui_hud.close_panel()
	_center_island_camera()
	if current_view() == "island":
		show_island(GameState.city.get("island", ""))

## Shows a city plot and opens its panel, e.g. from the construction chip.
func focus_plot(plot_id: String) -> void:
	show_view("city")
	var slot: Node2D = city_map.slot_by_id(plot_id)
	if slot:
		camera.position = slot.position
		camera.force_update_scroll()
		city_map._on_slot_selected(slot)
