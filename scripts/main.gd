extends Node2D

const Sancak := preload("res://scripts/sancak.gd")
const Sight := preload("res://scripts/sight.gd")
const CloudVeil := preload("res://scripts/ui/cloud_veil.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Town := preload("res://scripts/town_view.gd")

const BOUNDS := {
	"city": Rect2(-1290, -1640, 2580, 3140),
	"island": Rect2(-780, -1330, 1560, 2660),
}

## The town is wider than the screen: it shrinks until it fills the height of it.
const MIN_ZOOM := {"city": 0.40, "island": 0.4, "world": 0.36}
## Upright, no closer than the paintings stay crisp.
const MAX_ZOOM := {"city": 1.1, "island": 1.35, "world": 1.5}

@onready var city_map: Node2D = $CityMap
@onready var island_map: Node2D = $IslandMap
@onready var world_map: Node2D = $WorldMap
@onready var ui_hud: Control = $UI/UiHud
@onready var camera: Camera2D = $Camera2D

var _camera_memory := {"city": Vector2(0, 0), "island": Vector2.ZERO, "world": Vector2.ZERO}
## An upright screen opens on the Divan and the ring of plots around it; the
## finger finds the rest of the town.
const HOME_ZOOM := 0.62
var _zoom_memory := {"city": 0.0, "island": 1.0, "world": 1.0}
var _pan: Tween
var _pan_at := Vector2.ZERO
var _veil: Control
## Shown over the town of another while we look at it.
var visit_bar: Control = preload("res://scripts/ui/visit_bar.gd").new()
var _came_from := "city"

## The town sits between the header and the menu bar, not behind them.
func _fit_bars() -> void:
	if Town.visiting():
		camera.inset_top = visit_bar.top.size.y
		camera.inset_bottom = visit_bar.low.size.y
		return
	var on: bool = ui_hud.header.visible
	camera.inset_top = ui_hud.header.size.y - 10.0 if on else 0.0
	camera.inset_bottom = ui_hud.nav_bar.size.y - 10.0 if on else 0.0
	camera._clamp_position()

var _leave_at := 0
var opening: Control      # the cover (scripts/boot.gd), while it is on screen
## The trial builds' panel for trying things out. The store package has no scripts/admin.
const ADMIN := "res://scripts/admin/panel.gd"
var admin: Control

## Android's back button (and Esc at the desk). It never shuts the game by surprise.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		go_back()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()

## Page, then map, then home; from the town itself the second press within two seconds leaves.
func go_back() -> void:
	if is_instance_valid(opening):
		return    # the cover has its own back (scripts/boot.gd)
	if is_instance_valid(admin) and admin.go_back():
		return
	if Town.visiting():
		end_visit()
		return
	if not ui_hud.has_node("Tutor"):
		if ui_hud.go_back():
			return
		if current_view() != "city":
			show_view("city")
			return
	if Time.get_ticks_msec() < _leave_at:
		leave()
		return
	_leave_at = Time.get_ticks_msec() + 2000
	ui_hud.show_toast("Çıkmak için bir daha bas")

func leave() -> void:
	GameState.save_game()
	get_tree().quit()

func _ready() -> void:
	get_tree().quit_on_go_back = false
	var sky: CanvasModulate = preload("res://scripts/day_light.gd").new()
	add_child(sky)
	sky.relit.connect(func(): get_tree().call_group("signs", "queue_redraw"))
	if city_map.night:
		city_map.night.sky = sky
	Sight.cover(get_viewport(), false)
	for map in [city_map, island_map, world_map]:
		map.visibility_layer = 2   # Sight.MAPS: not drawn while a page covers the screen
	add_child(preload("res://scripts/ui/writing_strip.gd").new())
	add_child(preload("res://scripts/ui/touch_scroll.gd").new())
	_use_cutout_area()
	UiTheme.apply_phone_scale(get_window())
	get_window().size_changed.connect(func():
		UiTheme.apply_phone_scale(get_window())
		_fit_bars.call_deferred())
	_veil = CloudVeil.new()
	ui_hud.get_parent().add_child(_veil)
	ui_hud.get_parent().move_child(_veil, ui_hud.get_index())
	city_map.life.gathered.connect(ui_hud.warn_unrest)
	_center_island_camera()
	if UiTheme.tall(get_viewport_rect().size):
		_zoom_memory = {"city": HOME_ZOOM, "island": 0.62, "world": 0.85}
	_camera_memory["city"] = GameData.plot(GameState.plot_with("divan")).get("pos", Vector2.ZERO)
	camera.min_zoom = MIN_ZOOM["city"]
	camera.max_zoom = _max_zoom("city")
	camera.map_bounds = BOUNDS["city"]
	camera.position = _camera_memory["city"]
	camera._apply_zoom(_zoom_memory["city"])
	_fit_bars.call_deferred()
	if UiTheme.tall(get_viewport_rect().size):
		# The bars are measured now: the Divan stands in the middle of the space between them.
		(func():
			camera._apply_zoom(HOME_ZOOM)
			camera.position.y -= (camera.inset_top - camera.inset_bottom) * 0.5 / camera.zoom.y).call_deferred()
	city_map.active_slot_changed.connect(ui_hud.show_slot_info)
	island_map.element_selected.connect(ui_hud.show_island_info)
	island_map.element_selected.connect(_show_town)
	world_map.island_selected.connect(ui_hud.show_island_info)
	camera.map_tapped.connect(_on_map_tapped)
	ui_hud.city_map = city_map
	city_map.active_slot_changed.connect(_bring_into_view)
	camera.blocking_controls.assign([ui_hud.get_node("TopBar"), ui_hud.bottom_panel, ui_hud.dialog, ui_hud.nav, ui_hud.nav_bar,
		ui_hud.queue_chip, ui_hud.quest_chip, ui_hud.tip_chip, ui_hud.city_panel, ui_hud.advisor_bar,
		ui_hud.build_sheet.sheet, ui_hud.city_sheet.sheet, ui_hud.online_btn, ui_hud.tugra_chip, ui_hud.menu_btn, ui_hud.daily_btn, ui_hud.festival_btn, ui_hud.shield_btn, ui_hud.siege_strip, ui_hud.world_btn, ui_hud.square_btn, ui_hud.header,
		ui_hud.sea_chart.chip, ui_hud.sea_chart.home_btn, ui_hud.sea_chart.panel, ui_hud.place_bar, ui_hud.chat, ui_hud.chat_strip, ui_hud.chat_strip.pill, ui_hud.view_btn, ui_hud.celebration.town_card])
	camera.soft_controls.assign([ui_hud.queue_chip, ui_hud.quest_chip, ui_hud.tip_chip, ui_hud.advisor_bar, ui_hud.online_btn,
		ui_hud.menu_btn, ui_hud.daily_btn, ui_hud.festival_btn, ui_hud.shield_btn, ui_hud.world_btn, ui_hud.square_btn])
	for command in ui_hud.picks.get_children():
		if command is BaseButton:
			camera.blocking_controls.append(command)
	ui_hud.selection_closed.connect(_clear_selection)
	ui_hud.selection_closed.connect(_release_card_room)
	ui_hud.view_requested.connect(show_view)
	ui_hud.island_requested.connect(show_island)
	ui_hud.town_requested.connect(show_town)
	ui_hud.visit_requested.connect(visit)
	ui_hud.dialog.visit_wanted.connect(visit)
	ui_hud.get_parent().add_child(visit_bar)
	camera.blocking_controls.append_array([visit_bar.top, visit_bar.low])
	visit_bar.home.connect(end_visit)
	visit_bar.govern.connect(func():
		var held: Dictionary = GameState.stationed_at(Town.guest["island"], Town.guest["spot"], "occupy")
		var friend: String = Town.guest["owner"] if Town.friendly() else ""
		end_visit()
		if friend != "":
			ui_hud.dialog.open_ally(friend)
		elif not held.is_empty():
			ui_hud.dialog.open_governor(held["id"]))
	GameState.missions_changed.connect(func():
		if Town.visiting() and GameState.stationed_at(Town.guest["island"], Town.guest["spot"], "occupy").is_empty() and not Town.friendly():
			end_visit()   # they rose, or the army was called home
		)
	ui_hud.sea_chart.cell_wanted.connect(go_to_cell)
	world_map.centre_changed.connect(ui_hud.sea_chart.show_centre)
	ui_hud.focus_plot_requested.connect(focus_plot)
	ui_hud.town_wanted.connect(func():
		show_view("city")
		camera._apply_zoom(MIN_ZOOM["city"] * 1.12))
	ui_hud.look_requested.connect(func(at: Vector2): _glide(at))
	GameState.city_changed.connect(_on_city_changed)
	Sancak.arma()
	for s: Signal in [GameState.city_changed, GameState.profile_changed]:
		if not s.is_connected(Sancak.dye):   # a static call outlives the scene
			s.connect(Sancak.dye)   # a new colour dyes every banner
	if OS.is_debug_build() and ResourceLoader.exists(ADMIN):
		admin = load(ADMIN).new()
		admin.hud = ui_hud
		ui_hud.get_parent().add_child(admin)
		camera.blocking_controls.append_array([admin.button, admin.page])
		camera.soft_controls.append(admin.button)

## The cover opens on the town from high up; the eye comes down to the Divan.
func arrive() -> void:
	_fit_bars()
	if current_view() != "city" or not UiTheme.tall(get_viewport_rect().size):
		return
	var from := maxf(camera.min_zoom, HOME_ZOOM * 0.68)
	camera._apply_zoom(from)
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_method(camera._apply_zoom, from, HOME_ZOOM, 1.5)

## The Vezir's first lesson, if there is one to give or to go on with.
func start_lesson() -> void:
	if GameState.tutor_step() < 0 or ui_hud.has_node("Tutor"):
		return
	show_view("city")
	ui_hud.close_panel()
	var lesson: Control = load("res://scripts/ui/tutor.gd").new(ui_hud)
	ui_hud.add_child(lesson)
	camera.gate = lesson.lets
	lesson.done.connect(func(): camera.gate = Callable())

## Phones with a camera notch: draw behind it too, instead of leaving a black
## strip on that side (Android 9+; on 15+ edge_to_edge in the export already does).
## The HUD keeps its buttons inside the safe area.
func _use_cutout_area() -> void:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return
	var version = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if version == null or int(version.SDK_INT) < 28:
		return
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity == null:
		return
	activity.runOnUiThread(runtime.createRunnableFromGodotCallable(func():
		var window = activity.getWindow()
		var params = window.getAttributes()
		# LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES = 1; the field has no setter.
		params.getClass().getField("layoutInDisplayCutoutMode").setInt(params, 1)
		window.setAttributes(params)))

## Start between home and the island centre so the sites are in view too.
func _center_island_camera() -> void:
	var home: Dictionary = island_map.element(GameState.city.get("spot", ""))
	_camera_memory["island"] = Vector2(home.get("pos", Vector2.ZERO)) * _home_pull()
	_camera_memory["world"] = world_map.island_pos(GameState.city.get("island", ""))

## An upright screen is narrow: it looks closer to home.
func _home_pull() -> float:
	return 0.8 if UiTheme.tall(get_viewport_rect().size) else 0.5

func _max_zoom(view: String) -> float:
	return MAX_ZOOM[view] if UiTheme.tall(get_viewport_rect().size) else 1.65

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
	camera.map_bounds = world_map.bounds() if view == "world" else BOUNDS[view]
	camera.min_zoom = MIN_ZOOM[view]
	camera.max_zoom = _max_zoom(view)
	camera.edge_give = 36.0 if view == "city" else 18.0
	camera.stop()
	camera.position = _camera_memory[view]
	camera._apply_zoom(_zoom_memory[view])
	camera.force_update_scroll()
	ui_hud.set_view(view)
	_veil.part()

## Opens any island, e.g. from the world map.
func show_island(island_id: String) -> void:
	var changed: bool = island_map.island_id != island_id
	island_map.show_island(island_id)
	ui_hud.shown_island = island_id
	ui_hud._refresh_square()
	if changed:
		var own: Dictionary = GameState.city_at(island_id, GameState.city.get("spot", "")) if island_id == GameState.city.get("island") else {}
		_camera_memory["island"] = Vector2(island_map.element(own.get("spot", "")).get("pos", Vector2.ZERO)) * _home_pull()
		if current_view() == "island":
			camera.position = _camera_memory["island"]
	if current_view() != "island":
		show_view("island", true)

## Goes to one town on an island and opens its card.
func show_town(island_id: String, spot: String) -> void:
	ui_hud.dialog.close()
	show_island(island_id)
	camera.stop()
	camera.position = Vector2(island_map.element(spot).get("pos", Vector2.ZERO))
	camera._clamp_position()
	camera.force_update_scroll()
	island_map.select(spot)

## Looks at a coordinate of the sea; an island there is chosen too.
func go_to_cell(cell: Vector2i) -> void:
	if current_view() != "world":
		show_view("world")
	var id := GameData.island_at(cell)
	camera.stop()
	camera.position = world_map.island_pos(id) if id != "" else world_map.cell_pos(cell)
	if camera.zoom.x < 0.7:
		camera._apply_zoom(0.85)
	camera._clamp_position()
	camera.force_update_scroll()
	if id != "":
		world_map.select(id)
	else:
		ui_hud.close_panel()

## The town of a governor that our army holds, seen as our own.
func visit(island_id: String, spot: String) -> void:
	var town := Town.of_governor(island_id, spot)
	if town.is_empty() or GameState.stationed_at(island_id, spot, "occupy").is_empty() and not GameState.allies.is_ally(town["owner"]):
		return
	ui_hud.dialog.close()
	ui_hud.close_panel()
	_came_from = current_view()
	if _came_from == "city":
		_camera_memory["city"] = camera.position
		_zoom_memory["city"] = camera.zoom.x
	city_map.visible = false
	_swap_town(town)
	if _came_from != "city":
		show_view("city")
	city_map.visible = true
	ui_hud.hide()
	if is_instance_valid(admin):
		admin.hide()
	visit_bar.safe = ui_hud._safe
	visit_bar.open()
	(func():
		_fit_bars()
		camera._apply_zoom(HOME_ZOOM)
		camera.position = GameData.plot("slot_01")["pos"]
		camera._clamp_position()).call_deferred()
	_veil.part()

func _swap_town(town: Dictionary) -> void:
	city_map.visit(town)
	Sancak.dye()

func end_visit() -> void:
	if not Town.visiting():
		return
	visit_bar.hide()
	city_map.visible = false
	_swap_town({})
	ui_hud.show()
	if is_instance_valid(admin):
		admin.show()
	_fit_bars()
	city_map.visible = true
	if _came_from != "city":
		show_view(_came_from, true)
		_zoom_memory["city"] = HOME_ZOOM
	else:
		camera._apply_zoom(_zoom_memory["city"])
		camera.position = _camera_memory["city"]
		camera._clamp_position()
	_veil.part()

func _on_map_tapped(p: Vector2) -> void:
	if Town.visiting():
		var plot: String = city_map.plot_at(p)
		if plot != "":
			visit_bar.say("%s · Seviye %d" % [GameData.building_name(Town.building_of(plot)), Town.level_of(plot)])
		return
	match current_view():
		"world":
			world_map.select_at(p)
		"island":
			island_map.select_at(p)
		_:
			if ui_hud.placing():
				ui_hud.place_tower(city_map.works.site_at(p))
				return
			var gift_plot: String = city_map.gift_at(p)
			if gift_plot != "":
				ui_hud.show_gift(city_map.collect_gift(gift_plot), p)
				return
			if city_map.fire and city_map.fire.tap(p):
				Audio.play("suya", -6.0)
				ui_hud.show_toast("Tulumbacılar yetişti, yangın sönüyor.")
				return
			var great: String = city_map.great.hit(p) if city_map.great else ""
			if great != "" and city_map.plot_at(p) == "":
				ui_hud.dialog.open_works(great)
				return
			if city_map.works and city_map.works.hit(p) and city_map.plot_at(p) == "":
				ui_hud.dialog.open_towers()
				return
			city_map.select_at(p)

func _clear_selection() -> void:
	city_map.clear_selection()
	island_map.clear_selection()
	world_map.clear_selection()

func _on_city_changed() -> void:
	end_visit()
	ui_hud.close_panel()
	_center_island_camera()
	if current_view() == "island":
		show_island(GameState.city.get("island", ""))

## A selected plot near an edge glides toward the middle, so its name and
## buttons (or the build cards below) have room around it.
func _bring_into_view(slot: Node2D) -> void:
	var view := get_viewport_rect().size
	var at: Vector2 = slot.get_global_transform_with_canvas().origin
	var empty: bool = slot.building_id == ""
	if UiTheme.tall(view):
		# The sheet covers the lower part: the plot moves to the upper middle.
		camera.pad_bottom = view.y * 0.36
		if not Rect2(view * Vector2(0.25, 0.26), view * Vector2(0.5, 0.2)).has_point(at):
			_glide(camera.position + (at - view * Vector2(0.5, 0.38)) / camera.zoom)
		return
	# The build cards cover the lowest third: an empty plot stays above them.
	# A building's card covers the right third: the building moves to the left part.
	camera.pad_right = 0.0 if empty else ui_hud.card_width() + 16.0
	var goal := Vector2(view.x * 0.5, view.y * 0.38) if empty else Vector2(view.x * 0.34, view.y * 0.5)
	var room := Rect2(view * Vector2(0.22, 0.18), view * Vector2(0.56, 0.4)) if empty else Rect2(view * Vector2(0.08, 0.28), view * Vector2(0.5, 0.5))
	if room.has_point(at):
		return
	_glide(camera.position + (at - goal) / camera.zoom)

## A foreign town stays in sight above its tall sheet.
func _show_town(info: Dictionary) -> void:
	if not ui_hud.city_sheet.visible or not info.has("pos"):
		return
	var view := get_viewport_rect().size
	camera.pad_bottom = view.y * (0.55 if UiTheme.tall(view) else 0.4)
	_glide(Vector2(info["pos"]) - (view * Vector2(0.5, 0.36 if UiTheme.tall(view) else 0.3) - view * 0.5) / camera.zoom)

func _glide(target: Vector2) -> void:
	camera.stop()
	if _pan:
		_pan.kill()
	_pan = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_pan_at = camera.position
	_pan.tween_method(_pan_step, camera.position, target, 0.3)

## The card is gone: the map glides back inside its normal edges.
func _release_card_room() -> void:
	if camera.pad_bottom > 0.0:
		var down := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		down.tween_method(func(v: float):
			camera.pad_bottom = v
			camera._clamp_position(), camera.pad_bottom, 0.0, 0.3)
	if camera.pad_right <= 0.0:
		return
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float):
		camera.pad_right = v
		camera._clamp_position(), camera.pad_right, 0.0, 0.3)

## One step of the glide; a drag (or any other move) by the player stops it.
func _pan_step(p: Vector2) -> void:
	if camera.position.distance_to(_pan_at) > 0.5:
		_pan.kill()
		return
	camera.position = p
	camera._clamp_position()
	_pan_at = camera.position

## Shows a city plot and opens its panel, e.g. from the construction chip.
func focus_plot(plot_id: String) -> void:
	show_view("city")
	var slot: Node2D = city_map.slot_by_id(plot_id)
	if slot:
		camera.position = slot.position
		camera.force_update_scroll()
		city_map._on_slot_selected(slot)
