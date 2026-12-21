extends SceneTree

var errors := 0
func _initialize() -> void:
	call_deferred("_test")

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
	# With every unlocked land building standing, an empty plot has nothing left to build.
	gs.plots["slot_20"] = {"building": "kervansaray", "level": 1}
	gs.plots["slot_21"] = {"building": "antrepo", "level": 1}
	gs.resources["kereste"] = 5000.0
	gs.resources["mermer"] = 5000.0
	var compact := "--compact" in OS.get_cmdline_user_args()
	var capture := "--capture" in OS.get_cmdline_user_args()
	root.size = Vector2i(740, 300) if compact else Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	var panel: PanelContainer = hud.get_node("BottomPanel")
	var top: PanelContainer = hud.get_node("TopBar")
	var row: HBoxContainer = top.get_node("Margin/HBox")
	var slots: Array[Node] = game.get_node("CityMap/Slots").get_children()
	var camera: Camera2D = game.get_node("Camera2D")
	var viewport_box := root.get_visible_rect()
	check(row.get_child_count() == 6, "one chip per good")
	for chip in row.get_children():
		var item: HBoxContainer = chip.get_node("Margin/Row")
		check(viewport_box.encloses(item.get_global_rect()), "resource stays in frame")
		check(item.get_node("Icon").texture != null, "loaded icon: " + str(chip.name))
		check(item.get_node("Col/Value").text != "—", "economy fills every chip")
	check(hud.people_btn.text.contains("/"), "city panel shows people")
	check(hud.city_panel.find_child("Mood", true, false) == null and hud.city_panel.find_child("HamleButton",true,false)==null, "no duplicate mission or mood in profile")
	hud.set_resource_amounts({"wood": 0, "marble": 42})
	check(row.get_node("Wood/Margin/Row/Col/Value").text == "0", "zero is known")
	check(row.get_node("Marble/Margin/Row/Col/Value").text == "42", "model value displays")
	hud.set_resource_amounts({})
	check(not panel.visible, "inspector is hidden initially")

	camera.zoom = Vector2.ONE * 0.91
	camera.position = Vector2(0, -20)
	camera.force_update_scroll()
	await process_frame
	var p: Vector2 = slots[0].get_global_transform_with_canvas().origin
	click(p)
	await process_frame
	check(panel.visible and hud.title_label.text == "Payitaht Sarayı", "building opens real inspector")
	await process_frame
	var ground: Vector2 = slots[0].get_global_transform_with_canvas().origin
	for i in 20:
		await process_frame   # the card slides in, the map glides
	ground = slots[0].get_global_transform_with_canvas().origin
	check(hud.ribbon.visible and hud.ribbon.get_global_rect().size.y > 0.0, "name ribbon on the card")
	check(hud.meta_label.text.contains("Seviye 1"), "current level shown")
	# The card hangs on the right third; the selected building stays in view beside it.
	check(viewport_box.grow(1.0).encloses(panel.get_global_rect()), "card fits on screen")
	check(panel.get_global_rect().size.x <= viewport_box.size.x * 0.36, "card takes about a third of the width")
	check(ground.x < panel.get_global_rect().position.x, "selected building is not under the card")
	check(panel.get_node("Body/Art").visible, "card shows the building's picture")
	for button in [hud.upgrade_btn, hud.close_btn]:
		check(viewport_box.encloses(button.get_global_rect()), "buttons fit completely")
		check(button.get_global_rect().size.y >= 52, "logical button height has touch room")
	if capture and not compact:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama3-Saray.png") == OK, "palace screenshot")
	check(hud.upgrade_btn.text.begins_with("Yükselt · ") and not hud.upgrade_btn.disabled, "upgrade shows its duration")
	click(hud.upgrade_btn.get_global_rect().get_center())
	await process_frame
	var job: Dictionary = gs.job_for(slots[0].slot_id)
	check(not job.is_empty() and job["target_level"] == 2, "upgrade queues a timed job")
	check(slots[0].building_level == 1 and slots[0].build_progress >= 0.0, "level waits for the timer")
	check(hud.upgrade_btn.text.contains("Bitir") and not hud.upgrade_btn.text.begins_with("Yükselt"), "a running job offers to finish now")
	check(viewport_box.encloses(hud.upgrade_btn.get_global_rect()), "countdown text fits")
	await process_frame
	check(hud.queue_chip.visible and viewport_box.encloses(hud.queue_chip.get_global_rect()), "construction chip on screen")
	check(hud.toast.visible and hud.toast.get_child(0).text.contains("inşaatı başladı"), "start is confirmed by a toast")
	check(not hud.nav.visible or not hud.nav.get_global_rect().intersects(hud.bottom_panel.get_global_rect()), "menu dock steps aside for the panel")
	check(not hud.quest_chip.visible or not hud.quest_chip.get_global_rect().intersects(hud.bottom_panel.get_global_rect()), "Vezir scroll sits above the panel")
	check(not hud.city_badge.get_global_rect().intersects(row.get_child(0).get_global_rect()), "city name clears the resources")
	check(not hud.queue_chip.get_global_rect().intersects(top.get_global_rect()), "chip sits below the top bar")
	for b in hud.nav.get_children():
		if not b.visible:
			continue
		# 52 logical px at the phone scale is the same ~34 dp as 62 px used to be.
		check(b.get_global_rect().size.y >= 52, "menu buttons are thumb sized")
	if capture and not compact:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama0-Insaat.png") == OK, "construction screenshot")
	gs.resources["kahve"] = 500.0   # Saray level 3 asks for coffee
	gs.clock_offset += root.get_node("GameData").build_seconds("palace", 2) + 1
	await process_frame
	await process_frame
	check(slots[0].building_level == 2 and hud.meta_label.text.contains("Seviye 2"), "timer completes one level")
	check(slots[0].build_progress < 0.0 and not hud.upgrade_btn.disabled, "progress bar and button reset")
	click(hud.close_btn.get_global_rect().get_center())
	await process_frame
	check(not panel.visible and not slots[0].is_selected, "close restores map and clears selection")

	p = slots[10].get_global_transform_with_canvas().origin
	click(p)
	await process_frame
	check(panel.visible and hud.title_label.text == "Boş Arsa", "empty plot opens the inspector")
	check(hud.upgrade_btn.text == "Kurulacak bina yok" and hud.upgrade_btn.disabled, "empty plot has no build yet")
	if capture and compact:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama3-Arsa-740x300.png") == OK, "compact screenshot")
	print("HUD ",root.size,": ",errors," failures")
	quit(1 if errors else 0)

func click(p: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = p
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		root.push_input(e, true)

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		push_error(title)
