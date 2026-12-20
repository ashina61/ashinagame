extends SceneTree
## Empire overview: resources, buildings and army of every city in one window.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_empire.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var capture := "--capture" in OS.get_cmdline_user_args()
	gs.cities.append(gs._make_city("Kumbağ", "zeytinli", "spot_10"))
	gs.cities[1]["plots"]["slot_05"] = {"building": "kisla", "level": 3}
	gs.cities[0]["units"]["azap"] = 40
	gs.cities[1]["units"]["kemankes"] = 12

	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames()
	var hud: Control = game.get_node("UI/UiHud")
	hud.dialog.open_cities()
	await frames()
	hud.dialog.body.find_child("Overview", true, false).pressed.emit()
	await frames()
	check(hud.dialog.title_label.text.begins_with("Genel bakış"), "overview opens from the city list")
	var table: GridContainer = hud.dialog.body.get_node("Table")
	check(table.columns == 2 + gd_resources(), "a column per resource")
	check(table.get_child_count() == table.columns * 4, "header, two cities and totals")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-GenelBakis.png")
	_press(hud, "Tab_buildings")
	await frames()
	table = hud.dialog.body.get_node("Table")
	check(table.columns == 3, "a column per city")
	var texts := table.get_children().map(func(l): return l.text)
	check(texts.has("Kışla") and texts.has("3"), "Kumbağ's Kışla level shown")
	_press(hud, "Tab_army")
	await frames()
	table = hud.dialog.body.get_node("Table")
	texts = table.get_children().map(func(l): return l.text)
	check(texts.has("40") and texts.has("12"), "soldiers per city")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-GenelBakis-Ordu.png")
	hud.dialog.open_advisor("kethuda")
	await frames()
	hud.dialog.body.find_child("Overview", true, false).pressed.emit()
	await frames()
	check(hud.dialog.title_label.text.begins_with("Genel bakış") and hud.dialog._empire_tab == "buildings", "Kethüda opens the building list")

	gs.delete_save()
	print("Empire: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func gd_resources() -> int:
	return root.get_node("GameData").econ("resources", []).size()

func _press(hud: Control, node_name: String) -> void:
	(hud.dialog.body.find_child(node_name, true, false) as Button).pressed.emit()

func frames() -> void:
	for i in 3:
		await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
