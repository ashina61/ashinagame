extends SceneTree
## Economy, construction, saving and offline progress of GameState.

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

	# Tables and formulas.
	check(data.plots.size() == 24, "layout has 24 plots")
	check(gs.building_of("slot_01") == "divan" and gs.level_of("slot_01") == 1, "city starts with the Divan")
	check(gs.building_of("slot_02") == "", "other plots start empty")
	check(data.build_seconds("palace", 3) > data.build_seconds("palace", 2), "later levels take longer")
	check(data.build_cost("divan", 2)["kereste"] > data.build_cost("divan", 1)["kereste"], "later levels cost more")
	check(data.build_cost("divan", 5)["mermer"] == 0 and data.build_cost("divan", 6)["mermer"] > 0, "marble from level 6")
	check(data.build_cost("ambar", 1)["kereste"] % 5 == 0, "prices are multiples of 5")
	check(data.tier_for_level(5) == 0 and data.tier_for_level(6) == 1 and data.tier_for_level(13) == 2, "tiers 1-5, 6-12, 13+")
	check(data.building_texture("palace", 15) != null, "missing tier falls back to drawn art")
	check(gs.format_duration(65) == "1:05" and gs.format_duration(3725) == "1 sa 02 dk", "duration text")
	check(gs.format_amount(1234567) == "1.234.567" and gs.format_amount(12) == "12", "thousands separator")

	# Economy rates.
	check(gs.housing_cap() == 60.0, "Divan level 1 houses 60")
	check(gs.storage_cap() == 1500.0, "base storage without Ambar")
	check(gs.rate_per_hour("akce") == 60.0, "20 citizens pay 3 akçe each")
	check(gs.rate_per_hour("kereste") == 40.0, "20 workers cut 2 kereste each")
	gs.set_workers("kereste", 999)
	check(gs.workers["kereste"] == 40, "Koru level 1 takes 40 workers")
	gs.set_workers("mermer", 999)
	check(gs.workers["mermer"] == 0, "no free citizens left for the quarry")
	gs.set_workers("kereste", 20)
	gs.set_workers("mermer", 5)
	check(gs.rate_per_hour("mermer") == 5.0 and gs.rate_per_hour("akce") == 45.0, "quarry workers cut marble, pay no tax")
	gs.set_workers("mermer", 0)

	# Island sites: donations raise the level and the worker limit.
	check(gs.site_level("kereste") == 1 and gs.site_worker_cap("kereste") == 40, "Koru starts at level 1")
	var need: int = gs.site_next_need("kereste")
	check(gs.donate("kereste", 100) == 100 and gs.amount("kereste") == 300, "donation takes kereste")
	check(absf(gs.site_progress("kereste") - 100.0) < 1.0, "donation counts toward the next level")
	gs.resources["kereste"] = 5000.0
	gs.donate("kereste", need)
	check(gs.site_level("kereste") == 2 and gs.site_worker_cap("kereste") == 60, "site levels up with enough kereste")
	check(gs.donate("kereste", 999999) <= 5000, "cannot donate more than owned")
	gs.new_game()
	var t_site: float = gs.last_tick
	gs.advance(t_site + 3600.0 * 10)
	check(absf(gs.site_progress("mermer") - 250.0) < 1.0, "neighbours donate while away")
	gs.new_game()

	# Time passes: resources and population grow, storage caps goods, not gold.
	var t0: float = gs.last_tick
	gs.advance(t0 + 3600.0)
	check(absf(gs.resources["kereste"] - 440.0) < 1.0, "one hour adds 40 kereste")
	check(gs.population > 40.0 and gs.population <= 60.0, "population grows toward housing")
	gs.advance(t0 + 3600.0 * 200)
	check(gs.amount("kereste") == 1500, "kereste stops at the Ambar limit")
	check(gs.amount("akce") > 1500, "akçe is not capped")
	check(gs.amount("nufus") == 60, "population stops at housing")

	# Building on empty plots.
	gs.new_game()
	var land: Array = gs.buildable_on("slot_02")
	check(land.has("ambar") and land.has("palace") and not land.has("tersane") and not land.has("divan"), "land menu")
	check(gs.buildable_on("slot_23") == ["tersane"], "coast plot offers the shipyard")
	check(gs.buildable_on("slot_01").is_empty(), "built plot has no menu")
	check(gs.check_upgrade("slot_02", "tersane") == gs.Result.WRONG_PLOT, "shipyard needs a coast plot")
	check(gs.check_upgrade("nope") == gs.Result.UNKNOWN_PLOT, "unknown plot")
	var wood_before: float = gs.resources["kereste"]
	check(gs.start_upgrade("slot_02", "ambar") == gs.Result.OK, "Ambar construction starts")
	check(absf(gs.resources["kereste"] - (wood_before - data.build_cost("ambar", 1)["kereste"])) < 1.0, "cost is paid up front")
	check(gs.check_upgrade("slot_03", "ambar") != gs.Result.OK, "one Ambar per city")
	check(gs.start_upgrade("slot_01") == gs.Result.BUSY, "one construction at a time")
	check(gs.cancel_job("slot_02") and absf(gs.resources["kereste"] - wood_before) < 1.0, "cancel refunds the cost")
	gs.resources["kereste"] = 10.0
	check(gs.check_upgrade("slot_01") == gs.Result.NOT_ENOUGH, "not enough kereste")
	gs.resources["kereste"] = 1000.0
	gs.start_upgrade("slot_02", "ambar")
	gs.advance(float(gs.queue[0]["finish"]) + 1.0)
	check(gs.building_of("slot_02") == "ambar" and gs.level_of("slot_02") == 1, "Ambar finished")
	check(gs.storage_cap() == 3000.0, "Ambar raises storage")

	# Medrese, scholars and research.
	gs.new_game()
	check(gs.max_workers("ilim") == 0, "no scholars without a Medrese")
	check(not gs.buildable_on("slot_02").has("kahvehane"), "Kahvehane locked before research")
	gs.plots["slot_02"] = {"building": "medrese", "level": 1}
	gs.set_workers("ilim", 99)
	check(gs.workers["ilim"] == 8, "Medrese level 1 seats 8 scholars")
	check(gs.rate_per_hour("ilim") == 16.0, "8 scholars make 16 ilim an hour")
	check(gs.do_research("olcu_tarti") == gs.Research.NOT_ENOUGH, "research needs ilim")
	gs.advance(gs.last_tick + 3600.0 * 4)
	check(gs.amount("ilim") == 64, "ilim accumulates over time")
	var tax_before: float = gs.rate_per_hour("akce")
	check(gs.do_research("kahve_ticareti") == gs.Research.NEEDS_PREVIOUS, "branch order is enforced")
	check(gs.do_research("olcu_tarti") == gs.Research.OK and gs.amount("ilim") == 4, "research spends ilim")
	check(absf(gs.rate_per_hour("akce") - tax_before * 1.1) < 0.01, "Ölçü ve Tartı adds 10% tax")
	check(gs.do_research("olcu_tarti") == gs.Research.DONE, "no double research")
	check(gs.check_research("pusula") == gs.Research.NEEDS_PREVIOUS, "locked research behind its parent")
	gs.researched.append("kalafatcilik")
	check(gs.check_research("pusula") == gs.Research.LOCKED, "later-stage research stays locked")
	check(absf(gs.storage_cap() - 1650.0) < 0.01, "Kalafatçılık adds 10% storage")
	gs.ilim = 1000.0
	gs.do_research("kahve_ticareti")
	check(gs.buildable_on("slot_03").has("kahvehane"), "research unlocks Kahvehane")
	var happy: float = gs.happiness()
	gs.plots["slot_03"] = {"building": "kahvehane", "level": 2}
	check(gs.happiness() == happy + 37.0, "Kahvehane level 2 adds 37 happiness")
	gs.do_research("kutuphane")
	gs.do_research("mimarbasi")
	check(gs.build_time("ambar", 3) == roundi(data.build_seconds("ambar", 3) * 0.9), "Mimarbaşı shortens builds")
	gs.save_game()
	gs.new_game()
	check(gs.load_game() and gs.has_research("mimarbasi") and gs.workers["ilim"] == 8, "research and scholars saved")

	# Close the game mid-build, stay away longer than the build, come back.
	gs.clock_offset = 0.0
	gs.new_game()
	check(gs.start_upgrade("slot_01") == gs.Result.OK, "Divan upgrade starts")
	check(gs.save_game(), "save written")
	var finish: float = gs.queue[0]["finish"]
	var wood_at_save: float = gs.resources["kereste"]
	gs.new_game()
	gs.clock_offset = finish - Time.get_unix_time_from_system() + 7200.0
	check(gs.load_game(), "save loads")
	check(gs.level_of("slot_01") == 2 and gs.queue.is_empty(), "offline time finishes the job")
	check(gs.housing_cap() == 100.0, "new level counts after the job")
	check(gs.resources["kereste"] > wood_at_save + 70.0, "offline time produces kereste")

	# Save and load keep a job that is still running and the economy.
	gs.clock_offset = 0.0
	gs.new_game()
	gs.start_upgrade("slot_01")
	gs.set_workers("kereste", 33)
	gs.resources["kereste"] = 3000.0
	gs.donate("mermer", 1000)
	gs.save_game()
	gs.new_game()
	check(gs.load_game() and gs.job_for("slot_01").get("target_level") == 2, "running job survives a reload")
	check(gs.level_of("slot_01") == 1 and gs.workers["kereste"] == 33, "level and workers kept")
	check(gs.site_level("mermer") == 2, "site level kept")
	var v2 := {"version": 2, "plots": {}, "queue": [], "resources": {"kereste": 10}, "population": 50, "wood_workers": 17}
	check(gs.from_dict(v2) and gs.workers["kereste"] == 17 and gs.amount("kereste") == 10, "v2 save migrates workers")

	# Version 1 saves (no economy) still load.
	var v1 := {"version": 1, "plots": {"slot_01": {"building": "palace", "level": 3}}, "queue": []}
	check(gs.from_dict(v1) and gs.level_of("slot_01") == 3 and gs.amount("kereste") == 400, "v1 save migrates")

	# Max level and a broken save.
	gs.new_game()
	gs.plots["slot_01"]["level"] = data.max_level("divan")
	check(gs.check_upgrade("slot_01") == gs.Result.MAX_LEVEL, "max level stops upgrades")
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
