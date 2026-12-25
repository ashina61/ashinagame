extends SceneTree
## Nothing for nothing: works called off count for no prize, paid bonuses last to their last
## second while the game is closed, the phone's clock wins no time, and a broken save costs
## minutes, not hours.

const T := 1800000000.0
var errors := 0
var gs: Node

func _initialize() -> void:
	call_deferred("_test")

func at(t: float) -> void:
	gs.clock_offset = T + t - Time.get_unix_time_from_system()

func fresh() -> void:
	at(0.0)
	gs.new_game()

func reopen() -> void:
	check(gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict()))), "the save opens")

func _test() -> void:
	gs = root.get_node("GameState")
	gs.set_process(false)
	gs.save_path = "user://test_fair.json"
	gs.delete_save()
	_called_off()
	_bonuses()
	_clock()
	_spares()
	gs.delete_save()
	gs.clock_offset = 0.0
	print("FAIR_SMOKE_OK" if errors == 0 else "FAIR_SMOKE_FAILED: %d" % errors)
	quit(mini(errors, 1))

func _called_off() -> void:
	fresh()
	for i in 10:
		check(gs.start_upgrade("slot_02", "ambar") == gs.Result.OK and gs.cancel_job("slot_02"), "begun and called off")
	check(int(gs.stats.get("builds", 0)) == 0 and gs.claim_achievement("builds_10").is_empty(), "counts for nothing")
	gs.start_upgrade("slot_02", "ambar")
	at(100.0)
	gs.advance()
	check(int(gs.stats.get("builds", 0)) == 1, "what stands counts once")
	gs.plots["slot_03"] = {"building": "kisla", "level": 3}
	gs.population = 200.0
	gs.resources["akce"] = 50000.0
	gs.resources["kereste"] = 1400.0
	check(gs.train("azap", 5) == gs.Army.OK and gs.cancel_training("kisla"), "a drill called off")
	check(int(gs.stats.get("trained", 0)) == 0, "makes no soldier")
	gs.train("azap", 5)
	at(100000.0)
	gs.advance()
	check(int(gs.stats.get("trained", 0)) == 5 and gs.unit_count("azap") == 5, "five who finished count")

## Goods after two hours when a bonus ran out after the first, in one go or in two.
func _bonuses() -> void:
	for kind in ["berat", "ferman"]:
		var ends: Array = []
		for halves in [true, false]:
			fresh()
			if kind == "berat":
				gs.profile["berat_until"] = int(T) + 3600
			else:
				gs.profile["boosts"] = {"kereste": int(T) + 3600}
			if halves:
				at(3599.0)
				gs.advance()
			at(7200.0)
			gs.advance()
			ends.append([gs.resources["kereste"], gs.resources["akce"]])
		check(absf(ends[0][0] - ends[1][0]) < 0.1 and absf(ends[0][1] - ends[1][1]) < 1.0, "%s: away or not, the same %s" % [kind, ends])
		check(ends[1][0] > 760.0 + 7.0, "%s was paid for while the game was closed: %s" % [kind, ends])

func _clock() -> void:
	# On and back: the month's gold is owed, and paid by standing still while away.
	fresh()
	at(30.0 * 86400.0)
	reopen()
	check(not gs.claim_daily().is_empty(), "a present of that day")
	var rich: float = gs.resources["akce"]
	at(60.0)
	reopen()
	check(absf(gs.last_tick - gs.now()) < 5.0 and absf(gs.time_debt["owed"] - 30.0 * 86400.0) < 100.0, "a month owed: %s" % gs.time_debt)
	check(gs.claim_daily().is_empty(), "today's present is not taken again")
	check(gs.news.any(func(n): return n["text"].begins_with("Telefonun saati")), "the player is told")
	at(60.0 + 100.0)
	gs.advance()
	check(gs.resources["akce"] > rich, "the town works while it is played")
	rich = gs.resources["akce"]
	at(86400.0)
	reopen()
	check(gs.resources["akce"] - rich < 5.0, "but not while the player is away")
	at(30.0 * 86400.0 + 86400.0)
	reopen()
	check(gs.time_debt["owed"] <= 0.0 and gs.resources["akce"] - rich < 2.2 * 86400.0 / 3600.0 * 200.0, "after the month it is even: %s %s" % [gs.time_debt, gs.resources["akce"] - rich])
	# Back and on: that wins nothing either, but the real hours in between do.
	fresh()
	at(-30.0 * 86400.0)
	reopen()
	var before: float = gs.resources["akce"]
	at(2.0 * 3600.0)
	reopen()
	check(absf(gs.resources["akce"] - before - 254.0) < 10.0, "two hours are two hours: %s" % (gs.resources["akce"] - before))
	check(absf(gs.last_tick - gs.now()) < 5.0, "and the clock is right")

func _spares() -> void:
	fresh()
	gs.delete_save()
	check(gs.save_game() and FileAccess.file_exists(gs.save_path + gs.SPARE), "the first save has a spare")
	gs.quest_step = 5
	gs.save_game()
	gs._keep_spare(true)
	_break(gs.save_path)
	gs.new_game()
	check(gs.load_game() and gs.quest_step == 5, "the newest spare opens")
	check(gs.news.any(func(n): return n["text"].begins_with("Kayıt dosyası")), "and says so")
	gs.save_game()
	DirAccess.copy_absolute(gs.save_path, gs.save_path + gs.SPARE_OLD)
	_break(gs.save_path)
	_break(gs.save_path + gs.SPARE)
	gs.new_game()
	check(gs.load_game() and gs.quest_step == 5, "or the one before it")
	_break(gs.save_path)
	gs._keep_spare()
	check(gs._read_save(gs.save_path + gs.SPARE_OLD), "a broken save never becomes the spare")

func _break(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{")
	f.close()

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error("FAIL: " + what)
