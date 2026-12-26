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
	check(data.plots.size() == 25, "layout has 25 plots")
	check(gs.building_of("slot_01") == "divan" and gs.level_of("slot_01") == 1, "city starts with the Divan")
	check(gs.building_of("slot_02") == "", "other plots start empty")
	check(data.build_seconds("palace", 3) > data.build_seconds("palace", 2), "later levels take longer")
	check(data.build_seconds("palace", 20) > 18 * 3600 and data.build_seconds("palace", 12) < 3600, "the last levels are the work of days")
	check(data.build_cost("divan", 2)["kereste"] > data.build_cost("divan", 1)["kereste"], "later levels cost more")
	check(data.build_cost("divan", 3)["mermer"] == 0 and data.build_cost("divan", 4)["mermer"] > 0, "marble from level 4")
	check(data.build_cost("ambar", 1)["kereste"] % 5 == 0, "prices are multiples of 5")
	check([1, 2, 3, 4, 6, 8, 10, 12, 14, 17, 20, 30].map(data.tier_for_level) == [0, 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 9], "ten looks: levels 1, 2, 4, 6, 8, 10, 12, 14, 17, 20")
	check([1, 3, 6, 19, 20].map(data.next_look) == [2, 4, 8, 20, 0], "when the next look comes")
	for l in range(1, 20):
		check(data.tier_for_level(l + 1) > data.tier_for_level(l) or data.guests_at(l + 1) > data.guests_at(l), "level %d shows something new in the town" % (l + 1))
	check(data.building_texture("palace", 15) != null, "missing tier falls back to drawn art")
	check(gs.format_duration(65) == "1:05" and gs.format_duration(3725) == "1 sa 02 dk", "duration text")
	check(gs.format_amount(1234567) == "1.234.567" and gs.format_amount(12) == "12", "thousands separator")

	# Economy rates.
	check(gs.housing_cap() == 60.0, "Divan level 1 houses 60")
	check(gs.storage_cap() == 1500.0, "base storage without Ambar")
	check(gs.rate_per_hour("akce") == 80.0, "20 citizens pay 4 akçe each")
	check(gs.rate_per_hour("kereste") == 80.0, "20 workers cut 4 kereste each")
	gs.set_workers("kereste", 999)
	check(gs.workers["kereste"] == 40, "Koru level 1 takes 40 workers")
	gs.set_workers("mermer", 999)
	check(gs.workers["mermer"] == 0, "no free citizens left for the quarry")
	gs.set_workers("kereste", 20)
	gs.set_workers("mermer", 5)
	check(gs.rate_per_hour("mermer") == 12.5 and gs.rate_per_hour("akce") == 60.0, "quarry workers cut marble, pay no tax")
	gs.set_workers("mermer", 0)

	# Island sites: donations raise the level and the worker limit.
	check(gs.site_level("kereste") == 1 and gs.site_worker_cap("kereste") == 40, "Koru starts at level 1")
	var need: int = gs.site_next_need("kereste")
	check(gs.donate("kereste", 100) == 100 and gs.amount("kereste") == 500, "donation takes kereste")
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
	check(absf(gs.resources["kereste"] - 680.0) < 1.0, "one hour adds 80 kereste")
	check(gs.population > 40.0 and gs.population <= 60.0, "population grows toward housing")
	gs.advance(t0 + 3600.0 * 200)
	check(gs.amount("kereste") == 1500, "kereste stops at the Ambar limit")
	check(gs.amount("akce") > 1500, "akçe is not capped")
	check(gs.amount("nufus") == 60, "population stops at housing")

	# Building on empty plots.
	gs.new_game()
	var land: Array = gs.buildable_on("slot_02")
	check(land.has("ambar") and land.has("kisla") and not land.has("palace") and not land.has("tersane") and not land.has("divan"), "land menu")
	var coast: Array = gs.buildable_on("slot_23")
	check(coast.has("tersane") and coast.has("iskele") and coast.has("ambar"), "coast plot offers the harbour buildings and the rest")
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
	check(gs.rate_per_hour("ilim") == 24.0, "8 scholars make 24 ilim an hour")
	check(gs.do_research("olcu_tarti") == gs.Research.NOT_ENOUGH, "research needs ilim")
	gs.advance(gs.last_tick + 3600.0 * 4)
	check(gs.amount("ilim") == 96, "ilim accumulates over time")
	var tax_before: float = gs.rate_per_hour("akce")
	check(gs.do_research("kahve_ticareti") == gs.Research.NEEDS_PREVIOUS, "branch order is enforced")
	check(gs.do_research("olcu_tarti") == gs.Research.OK and gs.amount("ilim") == 36, "research spends ilim")
	check(absf(gs.rate_per_hour("akce") - (tax_before + gs.scholar_pay()) * 1.1 + gs.scholar_pay()) < 0.01, "Ölçü ve Tartı adds 10% tax")
	check(gs.do_research("olcu_tarti") == gs.Research.DONE, "no double research")
	var gd_research: Array = root.get_node("GameData").research
	gd_research.append({"id": "zz_later", "branch": "harp", "name": "Sonra", "cost": 1, "requires": ["talimhane"], "locked": "Sonra"})
	check(gs.check_research("zz_later") == gs.Research.NEEDS_PREVIOUS, "locked research behind its parent")
	gs.researched.append("talimhane")
	check(gs.check_research("zz_later") == gs.Research.LOCKED, "later-stage research stays locked")
	gs.researched.erase("talimhane")
	gd_research.pop_back()
	gs.researched.append("kalafatcilik")
	check(absf(gs.storage_cap() - 1650.0) < 0.01, "Kalafatçılık adds 10% storage")
	gs.ilim = 1000.0
	gs.do_research("kahve_ticareti")
	check(gs.buildable_on("slot_03").has("kahvehane"), "research unlocks Kahvehane")
	var happy: float = gs.happiness()
	gs.plots["slot_03"] = {"building": "kahvehane", "level": 2}
	check(gs.happiness() == happy + 18.0, "Kahvehane level 2 adds 18 happiness before any coffee")
	gs.do_research("kutuphane")
	gs.do_research("mimarbasi")
	check(gs.build_time("ambar", 3) == roundi(data.build_seconds("ambar", 3) * 0.9), "Mimarbaşı shortens builds")
	gs.save_game()
	gs.new_game()
	check(gs.load_game() and gs.has_research("mimarbasi") and gs.workers["ilim"] == 8, "research and scholars saved")

	# World, ships, colonies, transport, market.
	gs.new_game()
	check(data.island_ids().size() > 900 and data.first_island_ids().size() == 14 and data.home_island() == "zeytinli", "the sea has room for thousands")
	check(gs.city["island"] == "zeytinli" and gs.city_sites() == ["kereste", "mermer"], "capital on the marble island")
	var coffee_island := ""
	for id in data.island_ids():
		if data.island_data(id)["resource"] == "kahve":
			coffee_island = id
			break
	check(coffee_island != "" and gs.travel_seconds("zeytinli", coffee_island) > gs.travel_seconds("zeytinli", "zeytinli"), "farther islands take longer")
	check(not gs.can_buy_ship(), "no ships without an İskele")
	gs.plots["slot_23"] = {"building": "iskele", "level": 1}
	gs.resources["akce"] = 5000.0
	var price: int = gs.ship_price()
	check(gs.buy_ship() and gs.ships == 1 and gs.amount("akce") == 5000 - price, "ship bought for akçe")
	check(gs.ship_price() > price, "each ship costs more")
	gs.ships = 16
	check(gs.ship_price() < 13000, "but the sixteenth is no fortune: %d" % gs.ship_price())
	gs.ships = 1
	var free_spot := ""
	for sp in data.island_data(coffee_island)["spots"]:
		if gs.check_colony(coffee_island, sp["id"]) != gs.Mission.SPOT_TAKEN:
			free_spot = sp["id"]
			break
	check(gs.check_colony(coffee_island, free_spot) == gs.Mission.NO_PALACE, "colonies need the palace")
	gs.plots["slot_05"] = {"building": "palace", "level": 1}
	gs.resources["kereste"] = 1500.0
	gs.resources["akce"] = 5000.0
	gs.population = 60.0
	gs.set_workers("kereste", 0)
	check(gs.check_colony(coffee_island, free_spot) == gs.Mission.NO_SHIPS, "one ship is not enough")
	gs.ships = 2
	check(gs.check_colony(coffee_island, free_spot) == gs.Mission.OK, "colony allowed")
	check(gs.found_colony(coffee_island, free_spot) == gs.Mission.OK and gs.ships_free() == 0, "settlers sail")
	check(gs.amount("nufus") == 10, "settlers leave the capital")
	check(gs.check_colony(coffee_island, free_spot) != gs.Mission.OK, "spot reserved while sailing")
	var trip: Dictionary = gs.missions[0]
	gs.advance(float(trip["arrive"]) + 1.0)
	check(gs.cities.size() == 2 and gs.cities[1]["island"] == coffee_island, "colony founded on arrival")
	check(gs.ships_free() == 0 and gs.missions.size() == 1, "ship still sailing home")
	gs.advance(float(trip["back"]) + 1.0)
	check(gs.ships_free() == 2 and gs.missions.is_empty(), "ships back in port")
	gs.ships = 1
	check(gs.max_cities() == 2 and gs.check_colony(coffee_island, "spot_16") != gs.Mission.OK, "palace level limits cities")
	# Transport from the capital to the colony.
	gs.resources["kereste"] = 800.0
	check(gs.send_transport(1, {"kereste": 600}) == gs.Mission.NO_SHIPS, "600 needs two ships")
	check(gs.send_transport(1, {"kereste": 400}) == gs.Mission.OK and gs.amount("kereste") == 400, "goods loaded")
	gs.advance(float(gs.missions[0]["arrive"]) + 1.0)
	check(gs.cities[1]["resources"]["kereste"] >= 400.0, "goods delivered")
	# The colony works its own island: coffee.
	gs.switch_city(1)
	check(gs.city_sites() == ["kereste", "kahve"] and gs.workers.has("kahve"), "colony works coffee")
	check(gs.building_of("slot_01") == "divan" and gs.amount("nufus") >= 50, "colony starts with a Divan and 50 people")
	gs.set_workers("kahve", 10)
	# Without a Sancakbeyi Konağı a quarter of the colony's output goes to bribes.
	check(gs.corruption() == 0.25, "new colony suffers corruption")
	check(is_equal_approx(gs.rate_per_hour("kahve"), 15.0) and gs.rate_per_hour("mermer") == 0.0, "coffee produced, no marble")
	check(gs.happiness() < 180.0 + 30.0, "palace cheer stays in the capital")
	gs.switch_city(0)
	# Market.
	check(not gs.trade("kahve", 100), "no trade without a Bedesten")
	gs.plots["slot_06"] = {"building": "bedesten", "level": 1}
	var gold: int = gs.amount("akce")
	check(gs.trade("kahve", 100) and gs.amount("kahve") == 100 and absi(gs.amount("akce") - (gold - 600)) <= 1, "buy coffee")
	check(gs.trade("kahve", -100) and gs.amount("kahve") == 0 and absi(gs.amount("akce") - (gold - 600 + 300)) <= 1, "sell coffee")
	check(not gs.trade("kahve", 300), "trade limited by Bedesten level")
	# Load after load of the same good grows dear, and calms down again; it never pays to trade in circles.
	gs.resources["akce"] = 50000.0
	check(gs.trade_price("mermer", 250) == 1000 and gs.trade("mermer", 250), "the first load at the listed price")
	check(gs.trade_price("mermer", 250) > 1200 and gs.trade("mermer", 250) and gs.market_mood("mermer") > 1.4, "the second is dearer: %d" % gs.trade_price("mermer", 250))
	check(gs.trade_price("mermer", -250) <= 500, "selling back brings no more than half")
	check(gs.market_mood("kahve") == 1.0, "other goods keep their price")
	gs.save_game()
	check(gs.load_game() and absf(gs.market_heat("mermer") - 500.0) < 1.0, "the merchant remembers")
	gs.advance(gs.now() + gs.market_calm_seconds("mermer") + 1.0)
	check(gs.market_mood("mermer") == 1.0, "calm after some hours")
	for i in 4:
		gs.resources["mermer"] = 1000.0
		gs.trade("mermer", -250)
	check(gs.trade_price("mermer", -250) < 450, "a flood of goods sells for less")
	# The builders' wage.
	check(not data.build_cost("kisla", 6).has("akce") and data.build_cost("kisla", 7)["akce"] == 580 and data.build_cost("kisla", 20)["akce"] > 10000, "akçe from level 7")
	# The whole empire survives a save.
	gs.save_game()
	gs.new_game()
	check(gs.load_game() and gs.cities.size() == 2 and gs.ships == 1, "empire saved")
	check(gs.cities[1]["workers"]["kahve"] == 10, "colony workers saved")
	var v4 := {"version": 4, "plots": {"slot_01": {"building": "divan", "level": 4}}, "queue": [], "resources": {"kereste": 77}, "population": 50,
		"workers": {"kereste": 12}, "sites": {"kereste": {"level": 3, "progress": 5}}, "ilim": 9, "researched": ["kutuphane"]}
	check(gs.from_dict(v4) and gs.cities.size() == 1 and gs.level_of("slot_01") == 4 and gs.site_level("kereste") == 3, "v4 save becomes the capital")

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
	check(gs.housing_cap() == 90.0, "new level counts after the job")
	check(gs.resources["kereste"] > wood_at_save + 70.0, "offline time produces kereste")
	# Coming back to the app: pictures may only be loaded once a frame is drawn again,
	# or Android leaves them black. Nothing may finish inside the notification itself.
	gs.resources["kereste"] = 5000.0
	gs.resources["mermer"] = 5000.0
	check(gs.start_upgrade("slot_01") == gs.Result.OK, "another upgrade")
	gs.clock_offset += 90000.0
	for what in [Node.NOTIFICATION_APPLICATION_RESUMED, Node.NOTIFICATION_APPLICATION_FOCUS_IN]:
		gs.notification(what)
	check(gs.queue.size() == 1, "waking up finishes nothing by itself")
	gs.advance()
	check(gs.queue.is_empty(), "the next frame does")
	gs.clock_offset -= 90000.0
	gs.new_game()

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
	check(gs.from_dict(v1) and gs.level_of("slot_01") == 3 and gs.amount("kereste") == 600, "v1 save migrates")

	# Max level and a broken save.
	gs.new_game()
	gs.plots["slot_01"]["level"] = data.max_level("divan")
	check(gs.check_upgrade("slot_01") == gs.Result.MAX_LEVEL, "max level stops upgrades")
	gs.new_game()
	gs.ships = 7
	check(gs.save_game() and gs.load_game(), "a good opening keeps a spare save")
	for path in [gs.save_path, gs.save_path + gs.SPARE]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string("{bozuk")
		file.close()
		if path == gs.save_path:
			gs.new_game()
			check(gs.load_game() and gs.ships == 7, "a broken save opens from its spare")
			check(FileAccess.file_exists(gs.save_path + ".bozuk"), "the broken save is kept aside")
	check(not gs.load_game(), "two broken saves are rejected, not crashed")
	gs.new_game()
	var fresh := Time.get_ticks_msec()
	gs.advance(gs.last_tick + 60 * 86400.0)
	check(Time.get_ticks_msec() - fresh < 8000, "two months away open in seconds")
	check(not FileAccess.file_exists(gs.save_path + ".tmp"), "no temp file left behind")
	gs.delete_save()
	print("GameState: ", errors, " failures")
	quit(1 if errors else 0)

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		push_error(title)
