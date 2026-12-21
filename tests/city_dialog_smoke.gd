extends SceneTree
## Build menu on an empty plot and Divan worker controls, from a fresh city.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_dialog.json"
	gs.clock_offset = 0.0
	gs.new_game()
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var map: Node2D = game.get_node("CityMap")
	var hud: Control = game.get_node("UI/UiHud")
	var camera: Camera2D = game.get_node("Camera2D")
	var dialog: Control = hud.dialog
	var view := root.get_visible_rect()

	# Empty plot -> picture cards along the bottom -> Ambar.
	var sheet: Control = hud.build_sheet
	var plot: Node2D = map.slot_by_id("slot_07")
	await _tap(camera, plot)
	await process_frame
	await create_timer(0.35).timeout   # the strip slides up
	check(sheet.visible and not hud.bottom_panel.visible, "empty land plot opens the build cards")
	var row: Control = sheet.cards.get_node_or_null("Row_ambar")
	check(row != null and sheet.cards.get_node_or_null("Row_tersane") == null, "land menu lists Ambar, not Tersane")
	check(sheet.cards.get_node_or_null("Row_divan") == null, "existing Divan is not offered again")
	check(view.grow(1.0).encloses(sheet.sheet.get_global_rect()), "build cards fit on screen")
	check(sheet.sheet.get_global_rect().size.y <= view.size.y * 0.34, "the cards take under a third of the screen")
	check(row.find_child("Need_kereste", true, false) != null, "price shown as pictures")
	if capture:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama1-InsaMenusu.png") == OK, "menu screenshot")
	sheet.scroll.ensure_control_visible(row)
	await process_frame
	click(row.get_global_rect().get_center())
	await process_frame
	check(not sheet.visible, "cards close after building")
	check(gs.job_for("slot_07").get("building") == "ambar", "Ambar construction queued")
	check(hud.cancel_btn.visible and hud.upgrade_btn.text.contains("Bitir"), "cancel and finish-now offered while building")
	var wood_after: int = gs.amount("kereste")
	click(hud.cancel_btn.get_global_rect().get_center())
	await process_frame
	check(gs.queue.is_empty() and gs.amount("kereste") > wood_after, "cancel refunds and clears")

	# Divan -> manage workers.
	click(hud.close_btn.get_global_rect().get_center())
	await process_frame
	await _tap(camera, map.slot_by_id("slot_01"))
	check(hud.picks.visible and not hud.bottom_panel.visible,"contextual actions")
	check(view.encloses(hud.pick_manage.get_global_rect()),"city command inside viewport")
	check(hud.manage_btn.visible and hud.title_label.text == "Divan-ı Hümayun", "Divan shows manage button")
	check(hud.meta_label.text.contains("Nüfus sınırı 60"), "Divan shows housing")
	check(hud.cost_row.find_child("Need_kereste", true, false) != null and hud.cost_row.find_child("Time", true, false) != null, "upgrade cost shown as pictures")
	click(hud.pick_manage.get_global_rect().get_center())
	await process_frame
	await process_frame
	check(dialog.visible and dialog.title_label.text.contains("Halk ve işçiler"), "Divan dialog opens")
	var before: int = gs.workers["kereste"]
	var plus: Button = dialog.body.find_child("Plus_kereste", true, false)
	click(plus.get_global_rect().get_center())
	await process_frame
	check(gs.workers["kereste"] == before + 1, "plus adds a worker")
	dialog.body.find_child("Tab_halk", true, false).pressed.emit()
	await process_frame
	check(dialog.body.find_child("Stat_vergi", true, false).text.contains("akçe / saat"), "tax shown")
	check(view.encloses(dialog.card.get_global_rect()), "Divan dialog fits on screen")
	if capture:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama1-Divan.png") == OK, "divan screenshot")
	# A page has no outside: its round close button (top right) closes it.
	click(dialog.find_child("CloseButton", true, false).get_global_rect().get_center())
	await process_frame
	check(not dialog.visible, "the close button closes the page")

	# Medrese -> research.
	gs.plots["slot_09"] = {"building": "medrese", "level": 1}
	map._refresh_plot("slot_09")
	gs.ilim = 100.0
	hud.close_panel()
	await _tap(camera, map.slot_by_id("slot_09"))
	check(hud.manage_btn.visible and hud.meta_label.text.contains("8 âlim yeri"), "Medrese offers management")
	click(hud.pick_manage.get_global_rect().get_center())
	await process_frame
	await process_frame
	check(dialog.mobile.page=="medrese","tree opens from the Medrese")
	dialog.mobile.tap(Vector2(680,42))
	await process_frame
	await process_frame
	check(dialog.visible and dialog.title_label.text.begins_with("Medrese"), "Medrese dialog opens")
	var research_row: Control = dialog.body.find_child("Research_olcu_tarti", true, false)
	var research_btn: Button = research_row.find_child("Research", true, false)
	check(not research_btn.disabled and research_btn.text == "Araştır", "affordable research is offered")
	check(dialog.body.find_child("Research_pusula", true, false) == null, "other branches wait behind their tab")
	check(dialog.body.find_child("Research_kahve_ticareti", true, false).find_child("Research", true, false).disabled, "locked research disabled")
	if capture:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama3-Medrese.png") == OK, "medrese screenshot")
	click(research_btn.get_global_rect().get_center())
	await process_frame
	check(gs.has_research("olcu_tarti") and research_btn.text == "Tamamlandı", "research done from the dialog")
	click(dialog.body.find_child("Branch_denizcilik", true, false).get_global_rect().get_center())
	await process_frame
	await process_frame
	check(dialog.body.find_child("Research_pusula", true, false) != null, "branch tab shows its research")
	dialog.close()
	gs.delete_save()
	print("Dialogs ", root.size, ": ", errors, " failures")
	quit(1 if errors else 0)

func _tap(camera: Camera2D, slot: Node2D) -> void:
	camera.position = slot.position
	camera.force_update_scroll()
	await process_frame
	click(slot.get_global_transform_with_canvas().origin)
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
