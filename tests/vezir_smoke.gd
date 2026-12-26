extends SceneTree
## Vezir advice chip and dialog, diplomacy dialog, spy report, through the screens.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_vezir.json"
	gs.clock_offset = 0.0
	gs.new_game()
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames()
	var hud: Control = game.get_node("UI/UiHud")
	var island: Node2D = game.get_node("IslandMap")
	var camera: Camera2D = game.get_node("Camera2D")
	var view := root.get_visible_rect()

	# Vezir chip.
	check(hud.quest_chip.visible, "Vezir chip shown")
	check(view.encloses(hud.quest_chip.get_global_rect()), "Vezir chip on screen")
	check(not hud.quest_chip.get_global_rect().intersects(hud.nav.get_global_rect()), "chip clear of the menu")
	check(hud._quest_state.text.ends_with("20 / 30"), "chip shows progress")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama6-Sehir.png")
	click(hud.quest_chip.get_global_rect().get_center())
	await frames()
	check(hud.dialog.visible and hud.dialog.title_label.text == "Vezir'in tavsiyesi", "Vezir dialog")
	check(not hud.quest_chip.visible, "chip hides under dialogs")
	var claim: Button = hud.dialog.body.find_child("Claim", true, false)
	check(claim.disabled, "cannot claim yet")
	gs.set_workers("kereste", 30)
	await frames()
	check(not claim.disabled, "claim ready")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama6-Vezir.png")
	click(claim.get_global_rect().get_center())
	await frames()
	check(gs.quest_step == 1, "reward claimed from the dialog")
	check(hud.dialog.title_label.text == "Vezir'in tavsiyesi" and hud.dialog.body.find_child("Claim", true, false).disabled, "next advice shown")
	hud.dialog.close()
	await frames()
	check(hud.quest_chip.visible and hud._quest_title.text == "Ambar kur", "chip moves on")

	# Diplomacy with a neighbour: treaty and spy.
	gs.plots["slot_05"] = {"building": "kervansaray", "level": 1}
	gs.plots["slot_06"] = {"building": "hafiyehane", "level": 1}
	gs.units_home()["hafiye"] = 1
	click(hud.view_btn.get_global_rect().get_center())
	await frames()
	var target := {}
	for e in island.elements:
		if e["kind"] == "neighbor":
			target = e
			break
	camera.position = target["pos"]
	camera.force_update_scroll()
	await frames()
	click(island.screen_point(target["id"]))
	await frames()
	await create_timer(0.4).timeout   # the sheet slides in
	check(hud.city_sheet.visible and view.encloses(hud.city_sheet.sheet.get_global_rect()), "neighbour opens the city panel")
	click(hud.city_sheet._more.get_global_rect().get_center())
	await frames()
	check(hud.dialog.visible and hud.dialog.title_label.text.begins_with("Diplomasi"), "diplomacy dialog")
	var treaty: Button = hud.dialog.body.find_child("Treaty", true, false)
	check(not treaty.disabled and treaty.text == "Anlaşma öner", "treaty can be offered")
	check(view.encloses(hud.dialog.card.get_global_rect()), "diplomacy fits on screen")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama6-Diplomasi.png")
	click(treaty.get_global_rect().get_center())
	await frames()
	check(gs.has_treaty(target["owner"]), "treaty signed from the dialog")
	treaty = hud.dialog.body.find_child("Treaty", true, false)
	check(treaty.text == "Anlaşmayı boz", "button flips to cancel")
	click(hud.dialog.body.find_child("Spy", true, false).get_global_rect().get_center())
	await frames()
	check(gs.missions.size() == 1 and gs.missions[0]["kind"] == "spy", "spy sent from the dialog")
	gs.clock_offset += float(gs.missions[0]["back"]) - gs.now() + 1.0
	await frames()
	check(gs.missions.is_empty() and gs.reports[0]["kind"] == "spy", "spy report arrived")
	hud.close_panel()
	click(hud.reports_btn.get_global_rect().get_center())
	await frames()
	click(hud.dialog.body.find_child("Report_0", true, false).get_global_rect().get_center())
	await frames()
	check(hud.dialog.title_label.text.begins_with("Hafiye"), "spy report opened")
	check(view.encloses(hud.dialog.card.get_global_rect()), "spy report fits on screen")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama6-Hafiye.png")
	hud.dialog.open_report(gs.reports[1]["id"])
	await frames()
	check(hud.dialog._mode == "report" and hud.dialog.body.find_children("*", "Label", true, false).any(func(l): return l.text.contains("anlaşması")), "treaty letter opens")
	gs.delete_save()
	print("Vezir ", root.size, ": ", errors, " failures")
	quit(1 if errors else 0)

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

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", title)
