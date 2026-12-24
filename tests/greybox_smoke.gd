extends SceneTree

var game: Node2D
var camera: Camera2D
var slots: Array[Node]
var hud: Control
var panel: Control
var failures: int = 0
var viewport_size: Vector2

func _initialize() -> void:
	call_deferred("_test")

func frames() -> void:
	for i in range(3):
		await physics_frame
		await process_frame

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",detail)

func button(p: Vector2, code: int, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.button_index = code
	e.pressed = pressed
	root.push_input(e, true)

func motion(p: Vector2, rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)

func touch(p: Vector2, index: int, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.index = index
	e.pressed = pressed
	root.push_input(e, true)

func drag(p: Vector2, rel: Vector2, index: int) -> void:
	var e := InputEventScreenDrag.new()
	e.position = p
	e.relative = rel
	e.index = index
	root.push_input(e, true)

func _test() -> void:
	# Each test starts from a fresh city and never touches the player's save.
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_save.json"
	gs.clock_offset = 0.0
	gs.new_game()
	# The art checks expect the eight-building showcase city of the prototype.
	var showcase := ["palace", "divan", "bedesten", "tersane", "kisla", "medrese", "ambar", "surlar"]
	for i in range(showcase.size()):
		gs.plots["slot_%02d" % (i + 1)] = {"building": showcase[i], "level": 1}
	# Both coast buildings stand, so the last coast plot has nothing left to build.
	gs.plots["slot_23"] = {"building": "iskele", "level": 1}
	root.size = Vector2i(873, 393)
	if "--desktop" in OS.get_cmdline_user_args():
		root.size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	camera = game.get_node("Camera2D")
	slots = game.get_node("CityMap/Slots").get_children()
	hud = game.get_node("UI/UiHud")
	panel = hud.get_node("BottomPanel")
	await frames()
	viewport_size = root.get_visible_rect().size
	print("Viewport ",root.size," / ",viewport_size)
	check(slots.size() == 25, "number of slots")
	var selected_count := 0
	for slot in slots:
		camera.position = slot.position
		camera.force_update_scroll()
		await frames()
		var p: Vector2 = slot.get_global_transform_with_canvas().origin
		button(p, MOUSE_BUTTON_LEFT, true)
		await frames()
		button(p, MOUSE_BUTTON_LEFT, false)
		await frames()
		# A building gets its buttons; a free plot its build cards.
		var shown: bool = panel.visible or hud.build_sheet.visible or hud.picks.visible
		if slot.is_selected and shown and hud._active_slot == slot:
			selected_count += 1
		check(slot.is_selected and shown and hud._active_slot == slot, "select "+slot.slot_id)
		check(slots.filter(func(s: Node): return s.is_selected).size() == 1, "mutually exclusive "+slot.slot_id)
	print("Selected with pointer: ",selected_count," / ",slots.size())
	var level: int = slots[-1].building_level
	var upgrade: Button = hud.upgrade_btn
	# The last coast plot opens the build cards, which have their own closing button.
	var close: Button = hud.build_sheet.close_btn if hud.build_sheet.visible else hud.close_btn
	var p := upgrade.get_global_rect().get_center()
	button(p, MOUSE_BUTTON_LEFT, true)
	button(p, MOUSE_BUTTON_LEFT, false)
	await frames()
	check(slots[-1].building_level == level and (upgrade.disabled or not upgrade.is_visible_in_tree()), "empty plot has nothing to build yet")
	check(gs.queue.is_empty(), "disabled button starts no job")
	p = close.get_global_rect().get_center()
	button(p, MOUSE_BUTTON_LEFT, true)
	button(p, MOUSE_BUTTON_LEFT, false)
	await frames()
	check(not panel.visible and not hud.build_sheet.visible and not slots[-1].is_selected, "close clears selection")
	camera.position = Vector2.ZERO
	camera.force_update_scroll()
	await frames()
	var bg := viewport_size * Vector2(0.25, 0.35)
	var initial := camera.position
	button(bg, MOUSE_BUTTON_LEFT, true)
	motion(bg + Vector2(50, 20), Vector2(50, 20))
	button(bg + Vector2(50, 20), MOUSE_BUTTON_LEFT, false)
	await frames()
	check(camera.position.distance_to(initial) > 1, "mouse pans")
	var old_zoom := camera.zoom.x
	button(bg, MOUSE_BUTTON_WHEEL_UP, true)
	await frames()
	check(camera.zoom.x > old_zoom, "wheel zooms")
	initial = camera.position
	touch(bg, 0, true)
	drag(bg + Vector2(20, 10), Vector2(20, 10), 0)
	touch(bg + Vector2(20, 10), 0, false)
	await frames()
	check(camera.position.distance_to(initial) > 1, "one finger pans")
	old_zoom = camera.zoom.x
	touch(bg, 0, true)
	touch(bg + Vector2(100, 0), 1, true)
	drag(bg + Vector2(120, 0), Vector2(20, 0), 1)
	drag(bg + Vector2(150, 0), Vector2(30, 0), 1)
	touch(bg, 0, false)
	touch(bg + Vector2(150, 0), 1, false)
	await frames()
	check(camera.zoom.x > old_zoom, "two fingers zoom")
	camera.position = slots[0].position
	camera.force_update_scroll()
	await frames()
	var slot_point: Vector2 = slots[0].get_global_transform_with_canvas().origin
	touch(slot_point, 0, true)
	await frames()
	drag(slot_point + Vector2(90, 0), Vector2(90, 0), 0)
	touch(slot_point + Vector2(90, 0), 0, false)
	await frames()
	check(not panel.visible, "drag starting on a plot must not open the panel")
	touch(slot_point, 0, true)
	await frames()
	check(not panel.visible, "touch does not select before release")
	touch(slot_point, 0, false)
	await frames()
	check(panel.visible and slots[0].is_selected, "touch release selects")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image.save_png("/tmp/Payitaht-Greybox-873x393.png") == OK, "save screenshot")
	print("FAILURES: ",failures)
	quit(1 if failures else 0)
