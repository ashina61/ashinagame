extends SceneTree
## Rules of scripts/core/realm.gd: order, mastery, charity, black market, routes,
## build plan, demolish, move, abandon, rest, ranking and saving them.
var errors := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ", what)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.set_process(false)
	gs.save_path = "user://realm_smoke.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var r = gs.realm
	var rich := func():
		for res in gs.resources:
			gs.resources[res] = 100000.0
	rich.call()
	gs.plots["slot_02"] = {"building": "ambar", "level": gd.max_level("ambar")}
	rich.call()

	# Order: research gate, price, unrest, then the effect.
	check(r.set_order("ilim") != "", "a locked order is refused")
	gs.researched.append("kutuphane")
	var before: float = gs.bonus("science_pct")
	check(r.set_order("ilim") == "", "the order changes")
	check(gs.amount("akce") <= 100000 - r.order_cost() + 5, "the change is paid")
	check(gs.bonus("site_pct") == -20.0, "unrest lowers output")
	check(r.set_order("kadim") != "", "no second change during unrest")
	gs.clock_offset += r.order_seconds() + 1
	gs.advance()
	check(gs.bonus("science_pct") == before + 10.0 and gs.bonus("site_pct") == 0.0, "the order works after unrest")

	# Mastery only after the whole branch, and it costs more each time.
	gs.ilim = 1e9
	check(r.master("harp") != "", "mastery waits for the branch")
	for def in gd.research_in_branch("harp"):
		if not def["id"] in gs.researched:
			gs.researched.append(def["id"])
	var price: int = r.mastery_cost("harp")
	check(r.master("harp") == "" and r.mastery_level("harp") == 1, "mastery rises")
	check(r.mastery_cost("harp") > price, "the next step costs more")

	# Charity.
	check(r.start_charity("sebil") != "", "charity needs its building")
	gs.plots["slot_03"] = {"building": "vakif_dairesi", "level": 1}
	var mood: float = gs.happiness()
	check(r.start_charity("sebil") == "", "charity starts")
	check(gs.happiness() > mood + 30.0, "the people are happier")
	check(r.start_charity("imaret") != "", "one at a time")
	gs.clock_offset += r.charity_hours() * 3600.0 + 1
	gs.advance()
	check(r.data["charity"].is_empty(), "charity ends")

	# Black market: today's lots, one purchase each, selling and discharge.
	check(r.lots().is_empty(), "no market, no lots")
	gs.plots["slot_05"] = {"building": "karaborsa", "level": 2}
	rich.call()
	var lots: Array = r.lots()
	check(lots.size() == 3 and lots == r.lots(), "three steady lots")
	check(r.buy_lot(0) == "" and gs.unit_count(lots[0]["unit"]) == lots[0]["count"], "mercenaries join")
	check(r.buy_lot(0) != "", "a lot is sold once")
	var u: String = lots[0]["unit"]
	check(int(lots[0]["price"]) > r.sale_price(u, lots[0]["count"]), "selling never beats buying")
	check(r.sell_units(u, 1) == "" and r.dismiss_units(u, 1) == "", "sell and discharge")
	check(r.sell_units(u, 9999) != "", "cannot sell what is not there")

	# Build plan: waits for the free master, then starts by itself in order.
	gs.city["units"].clear()
	gs.queue.clear()
	gs.plots["slot_06"] = {"building": "", "level": 0}
	check(gs.start_upgrade("slot_02") == gs.Result.MAX_LEVEL, "top level stays")
	check(gs.start_upgrade("slot_01") == gs.Result.OK, "a job runs")
	check(gs.check_upgrade("slot_01") == gs.Result.BUSY, "one job per plot")
	check(r.add_plan("slot_06", "medrese") == "", "an empty plot can be planned")
	check(r.add_plan("slot_07", "medrese") != "", "not the same building twice")
	check(r.add_plan("slot_06") == "" and r.plan().size() == 2, "its next level too")
	check(r.add_plan("slot_06") == "" and r.plan().size() == 3, "three may wait")
	check(r.add_plan("slot_01") != "", "the list is short without Berat")
	check(r.remove_plan(2) and r.plan().size() == 2, "one taken off")
	rich.call()
	gs.clock_offset += 86400.0 * 2
	gs.advance()
	check(gs.building_of("slot_06") == "medrese" and gs.level_of("slot_06") == 2 and r.plan().is_empty(), "the plan ran while away")

	# Demolish and move.
	check(r.demolish("slot_01") != "", "the Divan stays")
	check(r.demolish("slot_06") == "" and gs.level_of("slot_06") == 1, "one level down")
	check(r.move_building("slot_06", "slot_08") != "", "not onto the wall's place")
	check(r.move_building("slot_06", "slot_07") == "" and gs.building_of("slot_07") == "medrese" and gs.building_of("slot_06") == "", "the building moves")
	check(r.demolish("slot_07") == "" and gs.building_of("slot_07") == "", "the last level empties the plot")

	# Standing route to a second city.
	check(r.add_route(1, "kereste", 300, 24) != "", "a route needs two cities")
	var spots: Array = gd.island_data(gd.home_island())["spots"]
	var free := ""
	for s in spots:
		if gs.city_at(gd.home_island(), s["id"]).is_empty() and gs.neighbor_at(gd.home_island(), s["id"]).is_empty():
			free = s["id"]
	var c: Dictionary = gs._make_city("Deneme", gd.home_island(), free)
	gs.cities.append(c)
	gs.plots["slot_04"] = {"building": "iskele", "level": 1}
	gs.ships = 2
	rich.call()
	check(r.add_route(1, "kereste", 300, 24) == "" and gs.missions.size() == 1, "the first ship sails at once")
	check(r.add_route(1, "mermer", 300, 24) != "", "routes are limited by the İskele")
	gs.clock_offset += 86400.0 * 3 + 60
	gs.advance()
	check(int(c["resources"]["kereste"]) >= 900, "it sailed every day (%d)" % int(c["resources"]["kereste"]))
	check(gs.current == 0, "the screen's city did not change")

	# Save and load keep all of it.
	r.data["notes"] = "Not"
	r.add_plan("slot_08", "surlar")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	check(gs.from_dict(saved), "loads")
	check(r.data["order"] == "ilim" and r.mastery_level("harp") == 1 and r.data["routes"].size() == 1 and r.data["notes"] == "Not", "state affairs are saved")
	check(gs.from_dict({"version": 10, "cities": saved["cities"], "realm": "bozuk"}) and r.data["order"] == "kadim", "a broken block is ignored")
	gs.from_dict(saved)

	# Rest: only with ships home; nothing grows; two days at least.
	gs.clock_offset += 7200
	gs.advance()
	r.data["routes"].clear()
	gs.missions.clear()
	check(r.start_rest() == "", "rest starts: " + r.check_rest())
	var akce: float = gs.resources["akce"]
	check(r.end_rest() != "", "not before two days")
	gs.clock_offset += 86400.0 * 3
	gs.advance()
	check(gs.resources["akce"] == akce, "nothing is made or eaten")
	check(gs.actions_free() == 0, "no missions during rest")
	check(r.end_rest() == "" and not r.resting(), "rest ends")

	# Abandon the second city.
	check(r.abandon(0) != "", "the capital stays")
	check(r.abandon(1) == "" and gs.cities.size() == 1, "the colony is left")

	var rank: Array = r.ranking()
	check(rank.filter(func(x): return x["me"]).size() == 1 and rank[0]["points"] >= rank[-1]["points"], "ranking")
	gs.delete_save()
	print("realm_smoke errors=", errors)
	quit(1 if errors else 0)
