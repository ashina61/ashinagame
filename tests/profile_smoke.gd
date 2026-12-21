extends SceneTree
## Profile and settings: player name, city name, flag colour, notifications, score, save.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_profile.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var capture := "--capture" in OS.get_cmdline_user_args()

	check(gs.profile["name"] == "Bey" and int(gs.profile["flag"]) == 0, "default profile")
	check(not gs.set_player_name("A"), "too short")
	check(not gs.set_player_name("Bu ad yirmi harften çok uzun"), "too long")
	check(not gs.set_player_name("<script>"), "no odd marks")
	check(gs.set_player_name("  Kara   Murat  "), "a good name")
	check(gs.profile["name"] == "Kara Murat", "spaces tidied")
	check(gs.rename_city(0, "Yeni Saray"), "rename the city")
	check(gs.city["name"] == "Yeni Saray", "city renamed")
	gs.cities.append(gs._make_city("Kumbağ", "zeytinli", "spot_10"))
	check(not gs.rename_city(1, "Yeni Saray"), "two cities cannot share a name")
	gs.set_flag(3)
	check(gs.flag_color() == Color(gs.FLAG_COLORS[3]), "flag colour")
	gs.set_notify("attack", false)
	gs.set_emblem("kartal")
	gs.set_emblem("yok-boyle")
	check(gs.profile["emblem"] == "kartal", "arma chosen, unknown ignored")
	var lv: Dictionary = gs.player_level()
	check(int(lv["level"]) >= 1 and float(lv["progress"]) >= 0.0 and float(lv["progress"]) <= 1.0 and int(lv["need"]) > int(lv["have"]), "level from the score")
	var s: Dictionary = gs.score()
	check(int(s["total"]) == int(s["buildings"]) + int(s["research"]) + int(s["army"]) + int(s["cities"]) and int(s["total"]) > 0, "score adds up")
	var saved: Dictionary = gs.to_dict()
	gs.new_game()
	check(gs.profile["name"] == "Bey", "new game resets the profile")
	check(gs.from_dict(JSON.parse_string(JSON.stringify(saved))), "save loads")
	check(gs.profile["name"] == "Kara Murat" and int(gs.profile["flag"]) == 3 and not gs.profile["notify"]["attack"] and gs.profile["emblem"] == "kartal", "profile saved")
	check(gs.city["name"] == "Yeni Saray", "city name saved")

	# Screen.
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames()
	var hud: Control = game.get_node("UI/UiHud")
	click(hud.profile_btn.get_global_rect().get_center())
	await frames()
	check(hud.dialog.visible and hud.dialog.mobile.page=="profile", "profile page opens")
	var body: Control = hud.dialog.body
	hud.dialog.mobile.tap(Vector2(1080,42))
	hud.dialog.mobile.tap(Vector2(780,137))
	hud.dialog.mobile.tap(Vector2(640,510))
	await frames()
	check(body.find_child("Music", true, false).is_visible_in_tree(), "options tab")
	for node_name in ["PlayerName", "CityName", "Flags", "Sfx", "Music", "Notify_build", "Notify_attack", "Privacy", "Reset"]:
		check(body.find_child(node_name, true, false) != null, "has %s" % node_name)
	check(body.find_child("Notify_attack", true, false).text == "Kapalı", "notification choice shown")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Profil.png")
	hud.dialog.open_settings()
	hud.dialog.mobile.tap(Vector2(1110,140))
	await frames()
	var edit: LineEdit = body.get_node("CityName/Edit")
	edit.text = "Gülşehir"
	body.get_node("CityName/Save").pressed.emit()
	await frames()
	check(gs.city["name"] == "Gülşehir", "rename from the page")
	check(hud.avatar.emblem == "kartal" and hud.avatar.level == int(gs.player_level()["level"]), "plaque shows arma and level")
	check(hud.dialog.visible, "city rename keeps profile open")
	hud.dialog.scroll.scroll_vertical = 0
	await frames()
	click(body.get_node("Tabs/Tab_crest").get_global_rect().get_center())
	await frames()
	click(hud.dialog.mobile.get_global_transform() * Vector2(880,208))
	await frames()
	check(gs.profile["emblem"] == "lale" and hud.avatar.emblem == "lale", "arma from the page reaches the plaque")
	click(hud.dialog.mobile.get_global_transform() * Vector2(723,503))
	await frames()
	check(int(gs.profile["flag"]) == 1, "flag from the page")
	check(hud.dialog.visible and hud.dialog._profile_tab == "crest", "arma and colour keep editor open")
	hud.dialog.open_settings("options")
	hud.dialog.mobile.tap(Vector2(780,137))
	hud.dialog.mobile.tap(Vector2(640,510))
	await frames()
	var reset: Button = hud.dialog.body.find_child("Reset", true, false)
	reset.pressed.emit()
	check(reset.text.begins_with("Emin"), "reset asks first")

	gs.delete_save()
	print("Profile: %d failures" % errors)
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
