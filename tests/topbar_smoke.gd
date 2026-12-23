extends SceneTree
## Top bar: each resource opens its breakdown, the Ambar fill bar, hamle on the missions button.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_topbar.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var capture := "--capture" in OS.get_cmdline_user_args()
	gs.workers["kereste"] = 10
	gs.resources["kereste"] = gs.storage_cap() * 0.95
	# A second city so the empire table shows.
	gs.cities.append(gs._make_city("Kumbağ", "zeytinli", "spot_10"))

	var b: Dictionary = gs.production_breakdown("kereste")
	check(int(b["workers"]) == 10 and b["base"] > 0.0, "breakdown counts workers")
	check(absf(float(b["net"]) - gs.rate_per_hour("kereste")) < 0.01, "breakdown adds up to the rate")
	var a: Dictionary = gs.production_breakdown("akce")
	check(absf(float(a["tax"]) - float(a["upkeep"]) - gs.rate_per_hour("akce")) < 0.01, "gold is tax minus upkeep")
	check(gs.with_city(1, func(): return gs.city["name"]) == "Kumbağ" and gs.current == 0, "with_city puts the city back")

	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames()
	var hud: Control = game.get_node("UI/UiHud")
	var row: HBoxContainer = hud.get_node("TopBar/Margin/HBox")
	check(row.find_child("Fill", true, false) == null, "resource strip without fill bars")
	check(hud.missions_btn.badge == "0/2", "hamle on the missions button")
	click(row.get_node("Wood").get_global_rect().get_center())
	await frames()
	check(hud.dialog.visible and hud.dialog.title_label.text.begins_with("Kereste"), "wood chip opens its details")
	check(hud.dialog.body.get_node_or_null("Detail_kereste") != null, "breakdown rows")
	check(hud.dialog.body.get_node_or_null("Cities") != null, "every city at a glance")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Kaynak.png")
	hud.dialog.close()
	await frames()
	gs.resources["kahve"] = 0.0
	gs.resources["cini"] = 0.0
	gs.resources["guherchile"] = 0.0
	hud._refresh_resources()
	await frames()
	check(row.get_child_count()==6 and row.find_child("Rate",true,false)==null,"six resources on one line")
	for chip in row.get_children():
		check(chip.is_visible_in_tree(),"empty resources stay visible")
	check(row.get_node("Kahve/Margin/Row/Col/Value").text=="0","empty coffee")
	gs.resources["kahve"] = 40.0
	hud._refresh_resources()
	await frames()
	await create_timer(0.8).timeout   # the counter runs up
	check(row.get_node("Kahve").visible and row.get_node("Cini").visible and row.get_node("Kahve/Margin/Row/Col/Value").text=="40", "stock changes in place")
	click(row.get_node("Kahve").get_global_rect().get_center())
	await frames()
	check(hud.dialog.title_label.text.begins_with("Kahve"), "coffee chip opens its details")
	hud.dialog.close()
	await frames()
	check(hud.city_badge.text.contains("(1/2) ▾"), "city name shows which of the cities")
	click(hud.people_btn.get_global_rect().get_center())
	await frames()
	check(hud.dialog.visible and hud.dialog._mode == "divan", "people open the Divan")
	hud.dialog.close()
	await frames()
	click(hud.missions_btn.get_global_rect().get_center())
	await frames()
	check(hud.dialog.visible and hud.dialog.title_label.text.begins_with("Sefer"), "Hamle opens the missions")
	hud.dialog.close()
	await frames()
	click(row.get_node("Gold").get_global_rect().get_center())
	await frames()
	check(hud.dialog.title_label.text.begins_with("Akçe"), "gold chip")

	gs.delete_save()
	print("TopBar: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func frames() -> void:
	for i in 3:
		await process_frame

func click(p: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = p
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		root.push_input(e, true)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
