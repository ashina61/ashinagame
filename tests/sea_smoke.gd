extends SceneTree
## World map, İskele, colony founding and city switching through the screens.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_sea.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.plots["slot_02"] = {"building": "palace", "level": 1}
	gs.plots["slot_23"] = {"building": "iskele", "level": 1}
	gs.plots["slot_03"] = {"building": "bedesten", "level": 1}
	gs.resources["akce"] = 6000.0
	gs.resources["kereste"] = 1400.0
	gs.population = 60.0
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	var city: Node2D = game.get_node("CityMap")
	var island: Node2D = game.get_node("IslandMap")
	var world: Node2D = game.get_node("WorldMap")
	var camera: Camera2D = game.get_node("Camera2D")
	var view := root.get_visible_rect()
	for b in hud.nav.get_children():
		check(view.encloses(b.get_global_rect()), "menu button on screen: " + b.name)

	# İskele -> buy a ship.
	await _tap_plot(camera, city, "slot_23")
	check(hud.manage_btn.visible, "İskele can be managed")
	click(hud.manage_btn.get_global_rect().get_center())
	await frames()
	check(hud.dialog.visible and hud.dialog.title_label.text.begins_with("İskele"), "İskele dialog")
	click(hud.dialog.body.find_child("BuyShip", true, false).get_global_rect().get_center())
	await frames()
	check(gs.ships == 1, "ship bought from the dialog")
	hud.dialog.close()

	# Bedesten -> buy coffee.
	await _tap_plot(camera, city, "slot_03")
	click(hud.manage_btn.get_global_rect().get_center())
	await frames()
	var buy: Button = hud.dialog.body.get_node("Trade_kahve").find_child("Buy", true, false)
	click(buy.get_global_rect().get_center())
	await frames()
	check(gs.amount("kahve") == 100, "coffee bought at the Bedesten")
	check(view.encloses(hud.dialog.card.get_global_rect()), "market fits on screen")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama4-Bedesten.png")
	hud.dialog.close()
	hud.close_panel()

	# World map (from the island) -> another island -> found a colony.
	check(not hud.world_btn.visible, "the city menu keeps three medallions")
	click(hud.view_btn.get_global_rect().get_center())
	await frames()
	check(hud.world_btn.visible, "the island offers the world map")
	click(hud.world_btn.get_global_rect().get_center())
	await frames()
	check(world.visible and not island.visible and not city.visible, "world view")
	var target := ""
	for id in root.get_node("GameData").island_ids():
		if id != "zeytinli":
			target = id
			break
	camera.position = world.island_pos(target)
	camera.force_update_scroll()
	await frames()
	click(world.screen_point(target))
	await frames()
	check(hud.bottom_panel.visible and hud.upgrade_btn.text == "Adaya git", "island card on the world map")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama4-Dunya.png")
	click(hud.upgrade_btn.get_global_rect().get_center())
	await frames()
	check(island.visible and island.island_id == target, "visiting another island")
	var empty := ""
	for e in island.elements:
		if e["kind"] == "empty":
			empty = e["id"]
			break
	camera.position = island.element(empty)["pos"]
	camera.force_update_scroll()
	await frames()
	click(island.screen_point(empty))
	await frames()
	check(hud.upgrade_btn.text == "Sancak kur", "empty spot offers a colony")
	click(hud.upgrade_btn.get_global_rect().get_center())
	await frames()
	var found: Button = hud.dialog.body.find_child("Found", true, false)
	check(hud.dialog.visible and not found.disabled, "colony dialog ready")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama4-Sancak.png")
	click(found.get_global_rect().get_center())
	await frames()
	check(gs.missions.size() == 1 and island.element(empty)["kind"] == "settling", "settlers under way")
	check(hud.missions_btn.badge == "1/2", "missions counter shows hamle")
	gs.clock_offset += float(gs.missions[0]["arrive"]) - gs.now() + 1.0
	await frames()
	check(gs.cities.size() == 2 and island.element(empty)["kind"] == "player", "colony stands on the island")
	check(hud.city_badge.text.ends_with("▾"), "city switcher appears")

	# Switch city through the badge.
	click(hud.city_badge.get_global_rect().get_center())
	await frames()
	var go: Button = hud.dialog.body.get_node("City_1").find_child("Go", true, false)
	click(go.get_global_rect().get_center())
	await frames()
	check(gs.current == 1 and hud.city_badge.text.begins_with(gs.cities[1]["name"]), "switched to the colony")
	check(gs.city_sites().size() == 2 and gs.city_sites()[0] == "kereste", "colony uses its own island")
	# Rename the colony.
	click(hud.city_badge.get_global_rect().get_center())
	await frames()
	var field: LineEdit = hud.dialog.body.find_child("NameField", true, false)
	field.text = "Yeni Bursa"
	click(hud.dialog.body.find_child("Rename", true, false).get_global_rect().get_center())
	await frames()
	check(gs.city["name"] == "Yeni Bursa" and hud.city_badge.text.begins_with("Yeni Bursa"), "city renamed")
	check(not gs.rename_city(gs.current, " x "), "too short name refused")
	hud.dialog.close()
	gs.delete_save()
	print("Sea ", root.size, ": ", errors, " failures")
	quit(1 if errors else 0)

func frames() -> void:
	for i in 3:
		await process_frame

func _tap_plot(camera: Camera2D, city: Node2D, plot_id: String) -> void:
	var slot: Node2D = city.slot_by_id(plot_id)
	camera.position = slot.position
	camera.force_update_scroll()
	await frames()
	click(slot.get_global_transform_with_canvas().origin)
	await frames()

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
