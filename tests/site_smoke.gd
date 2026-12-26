extends SceneTree
## A building site: footings, walls, then the scaffolded house; people at work on
## it and before the workshops; a cheer when the house is done.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		push_error(title)
		print("FAIL: ", title)

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://site_smoke.json"
	gs.new_game()
	root.size = Vector2i(600, 1332)
	var game: Node2D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 4:
		await process_frame
	game.get_node("UI/UiHud").dialog.close()
	var city: Node2D = game.get_node("CityMap")
	var slot: Node2D = city.slot_by_id("slot_03")
	slot.building_id = "neccarhane"
	for step in [[0.1, "temel"], [0.3, "a"], [0.7, "b"], [0.9, "iskele"]]:
		slot.set_build_progress(step[0])
		check(slot.scaffold.visible and slot.scaffold.stage == step[1], "at %.1f the site shows %s, got %s" % [step[0], step[1], slot.scaffold.stage])
		check(slot.scaffold._crew._men.size() >= 5, "people work on it")
		var own: bool = slot.half_built != null and slot.art.texture == slot.half_built and "neccarhane_1" + step[1] in slot.half_built.resource_path
		check(own == (step[1] in ["a", "b"]), "its own walls go up at %.1f" % step[0])
	check(slot.art.texture != null, "the new house stands behind the scaffolding")
	check(slot.crew._men.is_empty(), "the workshop is not at work yet")
	slot.set_build_progress(-1.0)
	check(not slot.scaffold.visible and slot.half_built == null, "the scaffolding is gone")
	gs.plots["slot_03"] = {"building": "neccarhane", "level": 1}
	city._refresh_plot("slot_03")
	game.camera.position = slot.position   # only who is seen moves
	await process_frame
	check(slot.crew._men.size() == 2, "the carpenters are at work")
	var before: Vector2 = slot.crew._men[1]["node"].position
	await create_timer(0.6).timeout
	check(before != slot.crew._men[1]["node"].position, "and they move")
	# A higher level brings a new look or one more visitor, and the new look is shown with the old one.
	gs.plots["slot_03"]["level"] = 3
	city._refresh_plot("slot_03")
	# Raised to level 4, a new look: scaffolding round the old house, then the new one half built.
	slot.set_build_progress(0.2)
	check(slot.half_built == null and slot.scaffold.stage == "iskele", "the old house in its scaffolding")
	slot.set_build_progress(0.7)
	check(slot.half_built != null and "neccarhane_3b" in slot.half_built.resource_path, "the new look goes up")
	slot.set_build_progress(-1.0)
	check(slot.art.texture == slot.art_texture, "and the finished house stands there again")
	# Every house has its half built pictures, at the quay too.
	for id in root.get_node("GameData").buildings:
		if not ResourceLoader.exists("res://assets/buildings/%s_lvl1.png" % id):
			continue
		for look in 10:
			check(slot.scaffold.half_built(id, look, "b", false) != null and slot.scaffold.half_built(id, look, "b", true) != null, "%s look %d half built" % [id, look + 1])
		check(slot.scaffold.half_built(id, 0, "a", false) != null, "%s first courses" % id)
	check(slot.crew._men.size() == 3, "a visitor comes to a house of level 3, got %d" % slot.crew._men.size())
	var hud: Control = game.get_node("UI/UiHud")
	gs.plots["slot_03"]["level"] = 4
	hud._on_job_finished({"plot": "slot_03", "building": "neccarhane", "target_level": 4})
	check(hud.celebration.has_node("NewLook"), "level 4 is a new look: before and after")
	hud._on_job_finished({"plot": "slot_03", "building": "neccarhane", "target_level": 5})
	check(hud.celebration.has_node("Banner"), "level 5 only gets the ribbon")
	hud.dialog.open_building("slot_03")
	await process_frame
	var news: Label = hud.dialog.find_child("NextLook", true, false)
	check(news != null and news.text.contains("6"), "the page tells when the next look comes")
	hud.dialog.close()
	gs.delete_save()
	print("site_smoke: %s" % ("OK" if errors == 0 else "%d FAIL" % errors))
	quit(1 if errors else 0)
