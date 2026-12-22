extends SceneTree
## Fingers: the map slides, glides on, gives way at its edge and pinches around
## the fingers; lists scroll wherever the finger lands and buttons let go.

var errors := 0
var camera: Camera2D

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_touch.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.quest_step = 0
	root.size = Vector2i(600, 1332)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(4)
	var hud: Control = game.get_node("UI/UiHud")
	camera = game.get_node("Camera2D")
	hud.dialog.close()
	await frames(2)
	var view := hud.get_viewport_rect().size
	var mid := view * 0.5
	camera._apply_zoom(1.0)
	camera.position = Vector2.ZERO

	# Slide: the ground stays under the finger.
	var at := camera.position
	touch(0, mid, true)
	drag(0, mid, mid + Vector2(40, 60))
	drag(0, mid + Vector2(40, 60), mid + Vector2(80, 120))
	check(camera.position.distance_to(at - Vector2(80, 120)) < 1.0, "the map follows the finger (%s)" % camera.position)
	touch(0, mid + Vector2(80, 120), false)
	at = camera.position
	await frames(6)
	check(camera.position.y < at.y - 2.0, "a throw glides on")
	touch(0, mid, true)
	at = camera.position
	await frames(4)
	check(camera.position.is_equal_approx(at), "a finger stops the glide")
	touch(0, mid, false)
	hud.close_panel()

	# A lost release does not turn the next slide into a pinch.
	camera._touches[3] = Vector2(10, 10)
	var z := camera.zoom.x
	at = camera.position
	touch(0, mid, true)
	drag(0, mid, mid + Vector2(0, -50))
	check(is_equal_approx(camera.zoom.x, z) and camera.position.y > at.y + 40.0, "a lost finger is forgotten")
	touch(0, mid + Vector2(0, -50), false, true)
	camera.stop()

	# The edge gives way, then springs back.
	camera.position = Vector2(9999, 0)
	camera._clamp_position()
	touch(0, mid, true)
	drag(0, mid, mid + Vector2(-120, 0))
	check(camera.offset.x > 5.0, "the edge gives way (%s)" % camera.offset)
	touch(0, mid + Vector2(-120, 0), false, true)
	await create_timer(1.6).timeout
	check(camera.offset.length() < 1.0, "and springs back (%s)" % camera.offset)

	# Pinch keeps the ground between the fingers in place.
	camera._apply_zoom(0.8)
	camera.position = Vector2.ZERO
	camera.force_update_scroll()
	var a := mid + Vector2(-120, -200)
	var b := mid + Vector2(40, -200)
	var centre := (a + b) * 0.5
	var ground := camera.position + (centre - mid) / camera.zoom.x
	touch(0, a, true)
	touch(1, b, true)
	drag(1, b, b + Vector2(40, 0))
	drag(0, a, a - Vector2(40, 0))
	check(camera.zoom.x > 0.85, "two fingers zoom in")
	check((camera.position + (centre - mid) / camera.zoom.x).distance_to(ground) < 4.0, "around the point between them")
	touch(0, a, false)
	touch(1, b, false)

	# A slide that starts on a small button moves the map and does not press it.
	camera.position = Vector2.ZERO
	var on_menu: Vector2 = hud.menu_btn.get_global_rect().get_center()
	touch(0, on_menu, true)
	drag(0, on_menu, on_menu + Vector2(0, 90))
	check(camera.position.y < -60.0, "a slide may start on a round button")
	touch(0, on_menu + Vector2(0, 90), false, true)

	# Lists: the finger lands on a button.
	hud.dialog.open_help()
	await frames(6)
	var scroll: ScrollContainer = hud.dialog.scroll
	var bar := scroll.get_v_scroll_bar()
	if bar.max_value - bar.page < 80.0:
		hud.dialog.open_help("buildings")
		await frames(6)
	check(bar.max_value - bar.page > 80.0, "a page long enough to scroll")
	var button: Button
	for c in hud.dialog.body.find_children("*", "Button", true, false):
		if c.is_visible_in_tree() and scroll.get_global_rect().has_point(c.get_global_rect().get_center()) and not c.disabled:
			button = c
	check(button != null, "a button on the page")
	var fired := [0]
	button.pressed.connect(func(): fired[0] += 1)
	var p := button.get_global_rect().get_center()
	mouse(p, true)
	motion(p, p + Vector2(0, -30))
	motion(p + Vector2(0, -30), p + Vector2(0, -80))
	check(scroll.scroll_vertical >= 45, "the page follows the finger (%d)" % scroll.scroll_vertical)
	mouse(p + Vector2(0, -80), false)
	check(fired[0] == 0, "the button under the slide does not fire")
	var there := scroll.scroll_vertical
	await frames(5)
	check(scroll.scroll_vertical >= there, "a throw carries on")
	game.queue_free()
	gs.delete_save()
	print("Touch: %d failures" % errors)
	quit(1 if errors else 0)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func touch(i: int, p: Vector2, down: bool, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	e.canceled = canceled
	root.push_input(e, true)

func drag(i: int, from: Vector2, to: Vector2) -> void:
	OS.delay_msec(12)
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = to
	e.relative = to - from
	root.push_input(e, true)

func mouse(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.global_position = p
	e.pressed = down
	root.push_input(e, true)

func motion(from: Vector2, to: Vector2) -> void:
	OS.delay_msec(12)
	var e := InputEventMouseMotion.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	e.position = to
	e.global_position = to
	e.relative = to - from
	root.push_input(e, true)

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		print("FAIL: ", title)
