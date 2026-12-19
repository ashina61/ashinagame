extends SceneTree
## Daily reward: 7-day streak, one claim per day, a missed day starts over,
## save and the reward screen.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_daily.json"
	gs.clock_offset = 0.0
	gs.new_game()
	check(gs.daily_rewards().size() == 7, "seven days of rewards")
	check(gs.can_claim_daily() and gs.daily_day() == 1, "day one is open")
	var wood: float = gs.resources["kereste"]
	var r: Dictionary = gs.claim_daily()
	check(int(r.get("kereste", 0)) == 300 and gs.resources["kereste"] >= wood + 300, "day one paid")
	check(not gs.can_claim_daily() and gs.claim_daily().is_empty(), "only once a day")
	check(gs.daily_day() == 1, "today stays day one")

	# Next days climb the row.
	for day in range(2, 8):
		gs.clock_offset += 86400.0
		check(gs.daily_day() == day, "day %d next" % day)
		check(not gs.claim_daily().is_empty(), "claim day %d" % day)
	gs.clock_offset += 86400.0
	check(gs.daily_day() == 1, "after a week the row starts again")
	gs.claim_daily()
	gs.clock_offset += 86400.0
	check(gs.daily_day() == 2, "and keeps going")

	# A missed day resets the streak.
	gs.clock_offset += 2 * 86400.0
	check(gs.daily_day() == 1, "missed day starts over")

	# A bigger Divan pays more.
	gs.plots["slot_01"] = {"building": "divan", "level": 6}
	check(int(gs.daily_reward(1)["kereste"]) == 600, "reward grows with the Divan")
	gs.plots["slot_01"] = {"building": "divan", "level": 1}

	# Save.
	gs.claim_daily()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	gs.new_game()
	check(gs.can_claim_daily(), "new game is fresh")
	check(gs.from_dict(saved), "save loads")
	check(not gs.can_claim_daily() and int(gs.daily["streak"]) == 1, "streak saved")

	# Screen: offered on start after the first advice, claim from the dialog.
	gs.new_game()
	gs.quest_step = 1
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var dialog: Control = game.get_node("UI/UiHud").dialog
	check(dialog.visible and dialog._mode == "daily", "reward offered at start")
	check(dialog.body.find_child("Day_7", true, false) != null, "seven cards")
	check(root.get_visible_rect().encloses(dialog.card.get_global_rect()), "fits on a phone")
	var claim: Button = dialog.body.find_child("ClaimDaily", true, false)
	check(not claim.disabled, "claim button ready")
	claim.pressed.emit()
	await process_frame
	check(not dialog.visible and not gs.can_claim_daily(), "claimed from the screen")

	gs.delete_save()
	print("Daily: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
