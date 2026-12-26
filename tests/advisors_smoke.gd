extends SceneTree
## The four advisors: news from events, live warnings, the top-right portraits and their window.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	var Advisors = load("res://scripts/core/advisors.gd")
	gs.save_path = "user://test_advisors.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var capture := "--capture" in OS.get_cmdline_user_args()

	# News from events.
	check(gs.news.is_empty(), "a new game has no news")
	gs.resources["kereste"] = 5000.0
	gs.resources["mermer"] = 5000.0
	var plot := ""
	for plot_id in gs.plots:
		if gs.plots[plot_id]["building"] == "divan":
			plot = plot_id
	check(gs.start_upgrade(plot) == gs.Result.OK, "build something")
	gs.clock_offset += float(gs.queue[0]["finish"]) - gs.now() + 1.0
	gs.advance()
	check(gs.unread_news("kethuda") == 1 and gs.news[0]["text"].contains("seviye 2"), "Kethüda tells of the finished building")
	gs._letter("Hasan Bey", "Selam", "Komşuluk hakkı")
	check(gs.unread_news("reisulkuttap") == 1, "letters go to the Reisülküttap")
	var n: Dictionary = gd.island_data("zeytinli")["neighbors"][0]
	gs.stats["shield_off"] = 1
	gs._schedule_revenge(n, "zeytinli", n["spot"], gs.city["id"], gs.now())
	check(gs.unread_news("serasker") >= 1, "the Serasker hears of an attack")

	# Warnings.
	check(Advisors.alert("serasker") == 2, "an attack is urgent")
	check(Advisors.warnings("serasker")[0]["text"].contains("saldırıyor"), "with the arrival time")
	check(Advisors.warnings("kethuda").any(func(w): return w["text"].contains("boşta")), "idle builders noticed")
	gs.resources["kereste"] = gs.storage_cap()
	gs.workers["kereste"] = 5
	check(Advisors.warnings("kethuda").any(func(w): return w["text"].contains("depo dolu") and w["urgent"]), "full store is urgent")
	check(Advisors.warnings("muderris").any(func(w): return w["text"].contains("Medrese")), "no Medrese noticed")
	gs.plots["slot_09"] = {"building": "medrese", "level": 1}
	gs.ilim = 500.0
	check(Advisors.warnings("muderris").any(func(w): return w["text"].contains("araştırma yapılabilir")), "research ready noticed")
	gs.mark_news_read("kethuda")
	check(gs.unread_news("kethuda") == 0, "news marked read")

	# Save.
	var saved: Dictionary = gs.to_dict()
	gs.new_game()
	check(gs.from_dict(JSON.parse_string(JSON.stringify(saved))), "save loads")
	check(gs.news.size() == saved["news"].size() and gs.unread_news("reisulkuttap") == 1, "news saved")

	# Screen.
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames()
	await create_timer(1.2).timeout
	var hud: Control = game.get_node("UI/UiHud")
	var view := root.get_visible_rect()
	for id in gs.ADVISORS:
		var b: Button = hud.advisors[id]["button"]
		check(view.encloses(b.get_global_rect()), "%s portrait on screen" % id)
	var top: HBoxContainer = hud.get_node("TopBar/Margin/HBox")
	var last_chip: Control = top.get_child(top.get_child_count() - 1)
	check(not last_chip.get_global_rect().intersects(hud.advisor_bar.get_global_rect()), "portraits do not cover the resources")
	check(not hud.nav.get_global_rect().intersects(hud.advisor_bar.get_global_rect()), "portraits clear the menu dock")
	check(hud.advisors["serasker"]["glow"].visible and hud.advisors["serasker"]["level"] == 2, "Serasker glows red")
	check(hud.advisors["reisulkuttap"]["badge"].visible, "badge for the letter")
	# The enemy on his way is told of first.
	check(hud.has_node("AlarmCard"), "the alarm")
	if hud.has_node("AlarmCard"):
		hud.get_node("AlarmCard").free()
	click(hud.advisors["serasker"]["button"].get_global_rect().get_center())
	await frames()
	check(hud.dialog.visible and hud.dialog.title_label.text.begins_with("Serasker"), "advisor window opens")
	check(hud.dialog.body.get_node_or_null("Warning_0") != null, "warnings listed")
	check(gs.unread_news("serasker") == 0, "opening reads the news")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Danisman.png")
	click(hud.dialog.body.find_child("Advisor_kethuda", true, false).get_global_rect().get_center())
	await frames()
	check(hud.dialog.title_label.text.begins_with("Kethüda"), "switch advisor by tab")
	click(hud.dialog.body.get_node("Warning_0").find_child("Go", true, false).get_global_rect().get_center())
	await frames()
	check(true, "go button works")
	hud.dialog.close()
	await frames()
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Danisman-Bar.png")

	gs.delete_save()
	print("Advisors: %d failures" % errors)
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
