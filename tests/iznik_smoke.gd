extends SceneTree

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://iznik_test.json"
	gs.new_game()
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var d: Control = game.get_node("UI/UiHud").dialog
	d.open_empire("inventory")
	await process_frame
	check(d._live_labels.has("stock_akce"), "inventory")
	for mode in ["inventory", "market", "pirate", "advisor"]:
		if mode == "market":
			d.open_market()
		if mode == "pirate":
			d.open_pirate()
			check(d._hero_texture().resource_path.ends_with("reis_boy.webp"), "pirate art")
		if mode == "advisor":
			d.open_advisor("serasker")
		await process_frame
		await process_frame
		check(d.card.size.x + d._center.offset_left <= d.size.x + 1, mode + " card")
		check(d.body.size.x <= d.scroll.size.x + 1, mode + " width")
	for kind in ["sea", "land", "siege"]:
		var sea: bool = kind == "sea"
		var force := {"kadirga": 30} if sea else {"azap": 50, "kemankes": 22}
		var report: Dictionary = gs.Battle.fight(force, force.duplicate(), 3 if kind == "siege" else 0)
		var original := report.duplicate(true)
		d._add_replay(report, sea, kind == "siege")
		d.body.get_node("SeaReplay" if sea else "LandReplay").pressed.emit()
		await process_frame
		var replay: Control = d._replay
		if sea:
			check(replay.scene == null and replay.film.find_child("Place", true, false) != null, "the sea behind the ships")
		else:
			check(replay.scene.resource_path.ends_with(("kusatma" if kind == "siege" else "meydan") + ".webp"), "backdrop")
		for i in range(report.rounds.size()):
			check(replay.turn == i, "turn")
			replay.forward.pressed.emit()
		check(replay.turn == 0 and report == original, "replay must not modify report")
		d.open_market()
		await process_frame
		check(not is_instance_valid(replay), "close replay")
	d.close()
	root.get_node("Audio")._ambient.stop()
	await create_timer(0.6).timeout
	game.queue_free()
	await process_frame
	await process_frame
	print("Iznik failures ", errors)
	quit(errors)
