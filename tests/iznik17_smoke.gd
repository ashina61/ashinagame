extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func frames() -> void:
	for i in 4:
		await process_frame

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var audio: Node = root.get_node("Audio")
	gs.save_path = "user://iznik17.json"
	gs.new_game()
	gs.plots["slot_02"] = {"building":"kisla","level":1}
	gs.plots["slot_09"] = {"building":"medrese","level":1}
	gs.resources["kereste"] = 4000
	gs.resources["akce"] = 4000
	audio.set_music(true)
	check(audio._music.playing and audio._music.stream is AudioStreamOggVorbis and audio._music.stream.loop, "music loop")
	for effect in ["study", "muster", "court"]:
		check(audio._stream(audio.SFX_DIR + effect + ".ogg") != null, effect)
	root.size = Vector2i(740, 340)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames()
	var hud: Control = game.get_node("UI/UiHud")
	var d: Control = hud.dialog
	check(hud.avatar.emblem == gs.profile.emblem and hud.tugra_chip.text.contains("Berat"), "selected emblem and Berat")
	check(not hud.get_node("TopBar").get_global_rect().intersects(hud.city_panel.get_global_rect()), "city and goods overlap")
	hud.tugra_chip.pressed.emit()
	await frames()
	check(d._mode == "vip", "VIP access")
	d.open_medrese()
	d.mobile.tap(Vector2(680,42)) # List view
	await frames()
	check(d.scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER and d.body.get_node("Catalogue").get_child_count() <= 4, "swipe without scroll bar")
	check(d.body.find_child("Research_olcu_tarti", true, false).visible, "next study")
	d.body.find_child("Study_kahve_ticareti", true, false).pressed.emit()
	await frames()
	check(d.body.find_child("Research_kahve_ticareti", true, false).visible, "selected study")
	d.body.find_child("Scholars", true, false).pressed.emit()
	await frames()
	check(d.body.find_child("Workers_ilim", true, false).is_visible_in_tree(), "scholar assignment")
	check(d.card.size.x <= d.size.x, "scholar view fits")
	d.open_army("kisla")
	d.mobile.tap(Vector2(654,42)) # Detailed roster
	await frames()
	check(d.body.get_node("Unit_azap").visible, "initial soldier")
	d.body.find_child("Pick_sipahi", true, false).pressed.emit()
	await frames()
	check(d.body.get_node("Unit_sipahi").visible and not d.body.get_node("Unit_azap").visible, "soldier selection")
	d.body.find_child("Pick_azap", true, false).pressed.emit()
	await frames()
	var counter: HSlider = d.body.get_node("Unit_azap").find_child("Count", true, false)
	var previous := counter.value
	d.body.get_node("Unit_azap").find_child("Decrease", true, false).pressed.emit()
	await frames()
	check(counter.value == previous-1, "stepper")
	check(d.card.size.x <= d.size.x, "army fits")
	audio.set_music(false)
	check(not audio._music.playing, "music off")
	gs.delete_save()
	print("Iznik17 failures ", failures)
	quit(failures)
