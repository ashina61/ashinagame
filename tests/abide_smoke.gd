extends SceneTree
## Island monuments: donations, levels, blessings, imams, saving.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://test_abide.json"
	gs.clock_offset = 0.0
	gs.new_game()

	check(gd.abides.get("abides", []).size() == 8, "eight monuments")
	var kinds := {}
	for isl in gd.world["islands"]:
		var def: Dictionary = gd.island_abide(isl["id"])
		check(not def.is_empty(), "monument known on " + isl["id"])
		kinds[def.get("id", "")] = true
	check(kinds.size() == 8, "every monument stands somewhere")

	var home: String = gs.city["island"]
	var def: Dictionary = gd.island_abide(home)
	check(gs.abide_level() == 1 and gs.abide_next_need() == 2500, "starts at level 1")
	check(gs.check_abide() == gs.Abide.NO_CAMI, "needs a Cami")

	# Donations level the monument.
	gs.resources["kereste"] = 3000.0
	check(gs.donate_abide(5000) == 3000, "gives what the city has")
	check(gs.abide_level() == 2 and int(gs.abide_progress()) == 500, "level 2 with 500 left over")

	# Blessing: the island's bonus key rises while it lasts.
	gs.plots["slot_02"] = {"building": "cami", "level": 1}
	var key: String = def["key"]
	var before: float = gs.bonus(key)
	check(gs.activate_abide() == gs.Abide.OK, "blessing called")
	check(is_equal_approx(gs.bonus(key), before + float(def["values"][1])), "bonus at level 2 (%s)" % key)
	check(gs.check_abide() == gs.Abide.ACTIVE, "cannot call twice")
	check(gs.abide_active_left() == int(def["hours"][1]) * 3600, "lasts the level's hours")
	gs.clock_offset += float(def["hours"][1]) * 3600.0 + 1.0
	gs.advance()
	check(is_equal_approx(gs.bonus(key), before), "bonus ends")
	check(gs.check_abide() == gs.Abide.RESTING, "monument rests")

	# Imams shorten the rest.
	var full: int = gs.abide_cooldown_seconds()
	gs.population = 100.0
	gs.set_workers("imam", 10)
	check(int(gs.workers["imam"]) == 4, "Cami 1 keeps four imams")
	check(gs.abide_cooldown_seconds() == roundi(full * 0.96), "four imams cut 4%")
	gs.plots["slot_02"]["level"] = 20
	gs.set_workers("imam", 80)
	check(gs.imam_cut_pct() == 50.0, "imam cut capped at 50%")

	# Production blessing works inside the simulation (Bereket Ambarı island).
	var bereket := ""
	for isl in gd.world["islands"]:
		if gd.island_abide(isl["id"]).get("key") == "site_pct":
			bereket = isl["id"]
	check(bereket != "", "a production monument exists")

	# Neighbours donate over time.
	var progress: float = gs.abide_progress()
	gs.clock_offset += 3600.0
	gs.advance()
	check(gs.abide_progress() > progress, "neighbours donate")

	# Saving.
	var saved: Dictionary = gs.to_dict()
	gs.new_game()
	check(gs.abide_level(home) == 1, "new game resets monuments")
	check(gs.from_dict(JSON.parse_string(JSON.stringify(saved))), "save loads")
	check(gs.abide_level(home) == 2 and gs.abide_ready_left(home) > 0, "monument state saved")
	check(int(gs.workers["imam"]) > 0, "imams saved")

	gs.delete_save()
	print("Abide: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
