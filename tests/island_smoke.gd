extends SceneTree
## City <-> island switch, site management and neighbour info on the island.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_island.json"
	gs.clock_offset = 0.0
	gs.new_game()
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	var island: Node2D = game.get_node("IslandMap")
	var city: Node2D = game.get_node("CityMap")
	var camera: Camera2D = game.get_node("Camera2D")
	var view := root.get_visible_rect()

	check(view.encloses(hud.view_btn.get_global_rect()), "island button on screen")
	click(hud.view_btn.get_global_rect().get_center())
	await process_frame
	check(island.visible and not city.visible and hud.view_btn.text == "Şehir", "switches to the island")
	check(island.elements.size() == 20, "16 spots, 2 sites, 1 monument, 1 bandit camp")

	# Koru -> manage -> donate.
	await _focus(camera, island, "koru")
	click(island.screen_point("koru"))
	await process_frame
	check(hud.bottom_panel.visible and hud.title_label.text == "Koru" and hud.upgrade_btn.text == "Yönet", "Koru panel")
	if capture:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama2-Ada.png") == OK, "island screenshot")
	click(hud.upgrade_btn.get_global_rect().get_center())
	await process_frame
	await process_frame
	check(hud.dialog.visible and hud.dialog.title_label.text.begins_with("Koru"), "site dialog opens")
	var donate: Button = hud.dialog.body.find_child("Donate100", true, false)
	click(donate.get_global_rect().get_center())
	await process_frame
	check(gs.site_progress("kereste") >= 100.0 and gs.amount("kereste") <= 500, "donation from the dialog")
	check(view.encloses(hud.dialog.card.get_global_rect()), "site dialog fits")
	if capture:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama2-Koru.png") == OK, "site screenshot")
	hud.dialog.close()

	# Neighbour city: garrison estimate and a raid.
	await _focus(camera, island, "spot_03")
	click(island.screen_point("spot_03"))
	await process_frame
	var foreign: Control = hud.city_sheet
	check(foreign.visible and foreign.title_label.text == "Çamlıca" and foreign.meta_label.text.contains("Mehmed Ağa"), "neighbour info")
	check(foreign.tiles.keys() == ["raid", "occupy", "blockade", "spy", "gift", "letter", "visit", "govern", "support", "ally"] and not foreign.tiles["visit"].visible, "every order for a foreign city")
	check(foreign.guard_label.text.contains("bilinmiyor") and not foreign.guard_label.text.contains("Sur "), "garrison and wall stay hidden without a spy")
	var isl: String = gs.city["island"]
	gs._add_report(gs._new_report("spy", gs.now(), {"island": isl, "spot": "spot_03", "target": "Çamlıca", "won": true, "town": {"wall": 3}}))
	foreign._refresh()
	check(foreign.guard_label.text.contains("Sur: 3") and foreign.guard_label.text.contains("Asker: Bilinmiyor"), "a spy shows what he saw, no more")
	gs.reports.clear()
	var talk: String = gs.talk.with("Mehmed Ağa")
	check(gs.write_letter("Mehmed Ağa", "Çamlıca", "  ") != "", "an empty letter stays home")
	var sent: String = gs.write_letter("Mehmed Ağa", "Çamlıca", "Barış yapalım")
	gs.clock_offset += 10.0      # he takes a moment to write back
	check(sent == "" and gs.talk.lines(talk).size() == 2 and gs.talk.lines(talk)[0]["text"] == "Barış yapalım" and gs.reports.is_empty(), "a governor answers a letter")
	check(gs.write_letter("Mehmed Ağa", "Çamlıca", "Yine ben") != "", "one letter at a time")
	foreign.close()
	await process_frame
	check(hud.nav.visible and island.selected_id == "", "closing the panel frees the map")

	# Own city -> back to the city view.
	await _focus(camera, island, "spot_06")
	click(island.screen_point("spot_06"))
	await process_frame
	check(hud.upgrade_btn.visible and hud.upgrade_btn.text == "Şehre git", "own city offers going home")
	click(hud.upgrade_btn.get_global_rect().get_center())
	await process_frame
	check(city.visible and not island.visible and not hud.bottom_panel.visible, "back in the city")
	check(hud.view_btn.text == "Ada", "button flips back")
	gs.delete_save()
	print("Island ", root.size, ": ", errors, " failures")
	quit(1 if errors else 0)

func _focus(camera: Camera2D, island: Node2D, id: String) -> void:
	camera.position = island.element(id)["pos"]
	camera.force_update_scroll()
	await process_frame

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
