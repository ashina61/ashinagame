extends SceneTree
## Saving, loading, offline progress and queue rules of GameState.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var data: Node = root.get_node("GameData")
	gs.save_path = "user://test_state.json"
	gs.clock_offset = 0.0
	gs.delete_save()
	gs.new_game()

	check(data.plots.size() == 24, "layout has 24 plots")
	check(gs.building_of("slot_01") == "palace" and gs.level_of("slot_01") == 1, "palace starts at level 1")
	check(gs.building_of("slot_09") == "" and gs.level_of("slot_09") == 0, "slot_09 starts empty")
	check(data.build_seconds("palace", 3) > data.build_seconds("palace", 2), "later levels take longer")
	check(data.tier_for_level(5) == 0 and data.tier_for_level(6) == 1 and data.tier_for_level(13) == 2, "tiers 1-5, 6-12, 13+")
	check(data.building_texture("palace", 15) != null, "missing tier falls back to drawn art")
	check(gs.format_duration(65) == "1:05" and gs.format_duration(3725) == "1 sa 02 dk", "duration text")

	check(gs.start_upgrade("slot_01") == gs.Result.OK, "upgrade starts")
	check(gs.start_upgrade("slot_02") == gs.Result.BUSY, "one construction at a time")
	check(gs.check_upgrade("slot_09", "tersane") == gs.Result.WRONG_PLOT, "shipyard needs a coast plot")
	check(gs.check_upgrade("nope") == gs.Result.UNKNOWN_PLOT, "unknown plot")
	gs.process_queue()
	check(gs.level_of("slot_01") == 1, "not done before the timer")

	# Close the game mid-build, stay away longer than the build, come back.
	check(gs.save_game(), "save written")
	var finish: float = gs.queue[0]["finish"]
	gs.new_game()
	check(gs.queue.is_empty(), "fresh state before load")
	gs.clock_offset = finish - Time.get_unix_time_from_system() + 5.0
	check(gs.load_game(), "save loads")
	check(gs.level_of("slot_01") == 2 and gs.queue.is_empty(), "offline time finishes the job")

	# Save and load keep a job that is still running.
	gs.clock_offset = 0.0
	gs.new_game()
	gs.start_upgrade("slot_07")
	gs.save_game()
	gs.new_game()
	check(gs.load_game() and gs.job_for("slot_07").get("target_level") == 2, "running job survives a reload")
	check(gs.level_of("slot_07") == 1, "level unchanged while running")

	# Max level and a broken save.
	gs.plots["slot_02"]["level"] = data.max_level("divan")
	gs.queue.clear()
	check(gs.check_upgrade("slot_02") == gs.Result.MAX_LEVEL, "max level stops upgrades")
	var file := FileAccess.open(gs.save_path, FileAccess.WRITE)
	file.store_string("{bozuk")
	file.close()
	check(not gs.load_game(), "corrupt save is rejected, not crashed")
	check(not FileAccess.file_exists(gs.save_path + ".tmp"), "no temp file left behind")
	gs.delete_save()
	print("GameState: ", errors, " failures")
	quit(1 if errors else 0)

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		push_error(title)
