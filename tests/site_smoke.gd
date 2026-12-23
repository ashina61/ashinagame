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
	var game: Node2D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 4:
		await process_frame
	game.get_node("UI/UiHud").dialog.close()
	var city: Node2D = game.get_node("CityMap")
	var slot: Node2D = city.slot_by_id("slot_03")
	slot.building_id = "neccarhane"
	for step in [[0.1, "temel"], [0.5, "duvar"], [0.9, "iskele"]]:
		slot.set_build_progress(step[0])
		check(slot.scaffold.visible and slot.scaffold.stage == step[1], "at %.1f the site shows %s, got %s" % [step[0], step[1], slot.scaffold.stage])
		check(slot.scaffold._crew._men.size() >= 5, "people work on it")
	check(slot.art.texture != null, "the new house stands behind the scaffolding")
	check(slot.crew._men.is_empty(), "the workshop is not at work yet")
	slot.set_build_progress(-1.0)
	check(not slot.scaffold.visible, "the scaffolding is gone")
	gs.plots["slot_03"] = {"building": "neccarhane", "level": 1}
	city._refresh_plot("slot_03")
	await process_frame
	check(slot.crew._men.size() == 2, "the carpenters are at work")
	var before: Vector2 = slot.crew._men[1]["node"].position
	await create_timer(0.6).timeout
	check(before != slot.crew._men[1]["node"].position, "and they move")
	gs.delete_save()
	print("site_smoke: %s" % ("OK" if errors == 0 else "%d FAIL" % errors))
	quit(1 if errors else 0)
