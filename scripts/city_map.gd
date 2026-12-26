extends Node2D

const Town := preload("res://scripts/town_view.gd")
signal active_slot_changed(slot: Node2D)

const BUILDING_SLOT_SCENE: PackedScene = preload("res://scenes/building_slot.tscn")

@onready var island_art: Sprite2D = $IslandArt
@onready var slots_container: Node2D = $Slots
var _current_selected: Node2D = null
var _marks_at := 0.0
var _slots: Dictionary = {}   # plot_id -> slot
var growth: Node
var life: Node2D
## The enemy camp and his blockade.
var siege: Node2D
var wall: Node2D
var air: Node2D
## The guard posts and batteries in the streets.
var works: Node2D
## The great works outside the walls.
var great: Node2D
## Lamps after sunset and the rain.
var night: Node2D
var fire: Node2D

func _ready() -> void:
	if "--greybox" in OS.get_cmdline_user_args():
		island_art.hide()
	$IslandGround.visible = not island_art.visible
	# Houses, people and buildings share one depth order; the ground lies under all.
	y_sort_enabled = true
	for flat in [$OceanBG, $IslandGround, island_art]:
		flat.z_index = -1
	island_art.scale = Vector2.ONE * GameData.town_size.x / island_art.texture.get_width()
	if island_art.visible:
		growth = preload("res://scripts/city_growth.gd").new()
		growth.name = "CityGrowth"
		add_child(growth)
		growth.lay(island_art)
		wall = _layer("CityWall", preload("res://scripts/city_wall.gd"))
		life = _layer("CityLife", preload("res://scripts/city_life.gd"))
		_layer("CityTroop", preload("res://scripts/city_troop.gd"))
		works = _layer("CityWorks", preload("res://scripts/city_works.gd"))
		if not GameState.works.shelved:
			great = _layer("CityGreat", preload("res://scripts/city_great.gd"))
		siege = _layer("CitySiege", preload("res://scripts/city_siege.gd"))
		_layer("CityOrnament", preload("res://scripts/city_ornament.gd"))
		fire = _layer("CityFire", preload("res://scripts/city_fire.gd"))
		air = _layer("CityAir", preload("res://scripts/city_air.gd"))
		night = _layer("CityNight", preload("res://scripts/city_night.gd"))
	_spawn_slots()
	_refresh_ground()
	GameState.plot_changed.connect(_refresh_plot)
	GameState.plot_changed.connect(func(_p): _refresh_ground())
	GameState.city_changed.connect(_refresh_ground)
	GameState.queue_changed.connect(_refresh_progress)
	GameState.gifts_changed.connect(_refresh_gifts)
	GameState.city_changed.connect(_refresh_gifts)
	GameState.plot_changed.connect(func(_p): _refresh_gifts())
	# A study may open a plot.
	GameState.research_changed.connect(func():
		for id in _slots:
			_slots[id].queue_redraw())
	_refresh_gifts()

func _layer(id: String, script: Script) -> Node2D:
	var n := Node2D.new()
	n.name = id
	n.set_script(script)
	add_child(n)
	return n

## Level seals and free-plot signs keep a readable size when the town is far away.
func _scale_marks() -> void:
	var z := get_global_transform_with_canvas().get_scale().x
	if z <= 0.0 or absf(z - _marks_at) <= _marks_at * 0.03:
		return
	_marks_at = z
	for plot_id in _slots:
		_slots[plot_id].set_mark_scale(clampf(0.95 / z, 0.7, 2.1))

const NAMES_FOR := 6.0
const Dress := preload("res://scripts/building_dress.gd")
var _names_left := NAMES_FOR

## A finger on the town rolls the names of the buildings out again.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton:
		_names_left = NAMES_FOR

func _roll_names(delta: float) -> void:
	if not is_visible_in_tree():
		_names_left = NAMES_FOR
	_names_left -= delta
	var to := 1.0 if _names_left > 0.0 else 0.0
	if Dress.names != to:
		Dress.names = move_toward(Dress.names, to, delta * 5.0)
		for plot_id in _slots:
			_slots[plot_id].redraw_name()

func _process(delta: float) -> void:
	_roll_names(delta)
	if not is_visible_in_tree():
		return
	_scale_marks()
	_refresh_progress()
	# One plot in a picture: all at once were a blink every half second.
	var ids := _slots.keys()
	_show_ready(ids[Engine.get_process_frames() % ids.size()])

## Green levels: these can go up right now.
func _refresh_ready() -> void:
	for plot_id in _slots:
		_show_ready(plot_id)

func _show_ready(plot_id: String) -> void:
	_slots[plot_id].set_ready_up(not Town.visiting() and GameState.check_upgrade(plot_id) == GameState.Result.OK)

## Plot positions come from data/city_layout.json; contents from GameState.
func _spawn_slots() -> void:
	for data in GameData.plots:
		var slot: Area2D = BUILDING_SLOT_SCENE.instantiate()
		slot.slot_id = data["id"]
		slot.position = data["pos"]
		slot.size_scale = float(data.get("size", 1.0))
		slot.straight = data["kind"] in ["coast", "wall"]
		slot.show_empty_footprint = island_art.visible
		if island_art.visible:
			slot.position = data.get("art_pos", slot.position)
		_slots[slot.slot_id] = slot
		_refresh_plot(slot.slot_id)
		slots_container.add_child(slot)
	_refresh_progress()

## The town grows with its Divan: some houses, lanes and wall at every level.
func _refresh_ground() -> void:
	var level := Town.building_level("divan")
	if life:
		life.stage = GameData.ground_stage(level)
		air.stage = life.stage
		air.refresh()
		growth.set_level(level)

func slot_by_id(plot_id: String) -> Node2D:
	return _slots.get(plot_id)

func _refresh_plot(plot_id: String) -> void:
	var slot: Node2D = _slots.get(plot_id)
	if slot == null:
		return
	var building := Town.building_of(plot_id)
	var level := Town.level_of(plot_id)
	var category: String = GameData.building(building).get("category", GameData.plot_kind_name(GameData.plot(plot_id).get("kind", "")))
	var texture: Texture2D = GameData.building_texture(building, level, slot.straight) if island_art.visible and level > 0 else null
	slot.apply_state(building, level, GameData.building_name(building), category, texture)

func _refresh_progress() -> void:
	for plot_id in _slots:
		var job := GameState.job_for(plot_id) if not Town.visiting() else {}
		_slots[plot_id].set_build_progress(GameState.job_progress(job) if not job.is_empty() else -1.0)

func _refresh_gifts() -> void:
	for plot_id in _slots:
		_slots[plot_id].set_gift(String(GameState.gift_on(plot_id).get("res", "")) if not Town.visiting() else "")

## Shows the town of another that our army holds ({} = home again). Call it while the city
## is out of sight: everything changes at once, nothing is seen to grow.
func visit(town: Dictionary) -> void:
	Town.guest = town
	clear_selection()
	for plot_id in _slots:
		var slot: Node2D = _slots[plot_id]
		_refresh_plot(plot_id)
		slot.visible = not Town.visiting() or slot.building_level > 0
	_refresh_ground()
	wall.show_now()
	for layer in [life, works, great, siege, night, fire]:
		if layer:
			layer.refresh()
	preload("res://scripts/sancak.gd").dye()
	_refresh_progress()
	_refresh_ready()
	_refresh_gifts()

## The building under a tap: its plot, or "".
func plot_at(viewport_point: Vector2) -> String:
	for test in ["hit_base", "hit_art"]:
		for slot in slots_container.get_children():
			if slot.building_level > 0 and slot.call(test, viewport_point):
				return slot.slot_id
	return ""

## The plot whose gift bubble is under a tap, or "".
func gift_at(viewport_point: Vector2) -> String:
	for plot_id in _slots:
		if _slots[plot_id].gift.hit(viewport_point):
			return plot_id
	return ""

## Collects a gift: the bubble pops and the goods fly to the top bar.
func collect_gift(plot_id: String) -> Dictionary:
	var slot: Node2D = _slots.get(plot_id)
	var g := GameState.collect_gift(plot_id)
	if slot and not g.is_empty():
		slot.gift.pop()
	return g

func _on_slot_selected(slot: Node2D) -> void:
	if _current_selected and _current_selected != slot:
		_current_selected.set_selected(false)
	_current_selected = slot
	_current_selected.set_selected(true)
	active_slot_changed.emit(slot)


func select_at(viewport_point: Vector2) -> void:
	# Give other plots' real footprints priority over a protruding roof.
	for slot in slots_container.get_children():
		if slot.hit_base(viewport_point):
			_on_slot_selected(slot)
			return
	for slot in slots_container.get_children():
		if slot.hit_art(viewport_point):
			_on_slot_selected(slot)
			return


func clear_selection() -> void:
	if is_instance_valid(_current_selected):
		_current_selected.set_selected(false)
	_current_selected = null
