extends SceneTree
## Help and encyclopedia: the guide, every building's level table, every unit's card, the "?" button.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://test_help.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var capture := "--capture" in OS.get_cmdline_user_args()
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames()
	var hud: Control = game.get_node("UI/UiHud")
	hud.dialog.open_settings()
	await frames()
	hud.dialog.body.find_child("Help", true, false).pressed.emit()
	await frames()
	check(hud.dialog.title_label.text == "Yardım ve ansiklopedi", "help opens from the profile page")
	check(hud.dialog.body.get_child_count() > 15, "the guide has sections")
	_press(hud, "Help_buildings")
	await frames()
	check(hud.dialog.body.find_child("List", true, false).get_child_count() == gd.buildings.size(), "every building listed")
	for id in gd.buildings:
		hud.dialog.open_help("buildings", id)
		await process_frame
		var levels: GridContainer = hud.dialog.body.find_child("Levels", true, false)
		check(levels != null and levels.get_child_count() == levels.columns * (1 + int(gd.building(id).get("max_level", 20))), "%s level table" % id)
	hud.dialog.open_help("buildings", "ambar")
	await frames()
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Ansiklopedi.png")
	for id in gd.units:
		hud.dialog.open_help("units", id)
		await process_frame
		check(hud.dialog.body.find_child("Stats", true, false) != null, "%s card" % id)
	hud.dialog.open_help("units", "topcu")
	await frames()
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Ansiklopedi-Birlik.png")
	_press(hud, "Back")
	await frames()
	check(hud.dialog.body.find_child("List", true, false) != null, "back to the list")
	hud.close_panel()
	await frames()
	# The "?" on a selected building.
	var map: Node = game.get_node("CityMap")
	var slot: Node2D = null
	for plot_id in gs.plots:
		if gs.plots[plot_id]["building"] == "divan":
			slot = map.slot_by_id(plot_id)
	hud.show_slot_info(slot)
	await frames()
	check(hud.info_btn.visible, "? shows for a building")
	hud.info_btn.pressed.emit()
	await frames()
	check(hud.dialog.visible and hud.dialog._mode == "building", "? opens the building's window")
	var more: Button = hud.dialog.body.find_child("Encyclopedia", true, false)
	more.pressed.emit()
	await frames()
	check(hud.dialog.visible and hud.dialog._help_item == "divan", "the window leads to the encyclopedia page")

	gs.delete_save()
	print("Help: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func _press(hud: Control, node_name: String) -> void:
	(hud.dialog.body.find_child(node_name, true, false) as Button).pressed.emit()

func frames() -> void:
	for i in 3:
		await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
