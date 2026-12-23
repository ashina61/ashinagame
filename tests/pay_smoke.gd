extends SceneTree
## Wages, overtime at the sites, loading at the harbour and deserting soldiers.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_pay.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.population = 200.0
	gs.workers["kereste"] = 0

	# A scholar costs the tax he no longer pays and his wage.
	var before: float = gs.rate_per_hour("akce")
	gs.workers["ilim"] = 10
	check(absf(before - gs.rate_per_hour("akce") - 60.0) < 0.01, "ten scholars cost 30 tax and 30 wage")
	check(absf(gs.production_breakdown("akce")["scholars"] - 30.0) < 0.01, "the wage shows in the breakdown")
	gs.workers["ilim"] = 0

	# Overtime: half as many again, a quarter of the yield.
	var cap: int = gs.site_worker_cap("kereste")
	check(gs.max_workers("kereste") == cap, "no overtime before the research")
	gs.workers["kereste"] = cap
	var full: float = gs.rate_per_hour("kereste")
	gs.researched.append("timar_defteri")
	full *= 1.1
	check(gs.max_workers("kereste") == cap + cap / 2, "half as many hands again")
	gs.workers["kereste"] = cap + cap / 2
	check(absf(gs.rate_per_hour("kereste") - full * 1.125) < 0.01, "the extra hands do a quarter")
	gs.workers["kereste"] = 0

	# Loading: a bigger İskele is quicker, and the voyage waits for it.
	check(gs.loading_seconds({"kereste": 500}) == 300, "100 goods a minute without a harbour")
	gs.plots["slot_23"] = {"building": "iskele", "level": 1}
	var small: int = gs.loading_seconds({"kereste": 500})
	gs.plots["slot_23"]["level"] = 10
	check(small < 300 and gs.loading_seconds({"kereste": 500}) < small, "porters speed it up")
	gs.cities.append(gs._make_city("Kumbağ", "zeytinli", "spot_10"))
	gs.ships = 2
	gs.resources["kereste"] = 600.0
	check(gs.send_transport(1, {"kereste": 500}) == gs.Mission.OK, "the cargo leaves")
	var m: Dictionary = gs.missions[-1]
	check(int(m["load"]) > 0 and is_equal_approx(m["arrive"] - m["depart"], m["load"] + gs.travel_seconds("zeytinli", "zeytinli")), "loading comes before sailing")

	# An empty treasury: soldiers wait a while, then some leave.
	gs.missions.clear()
	gs.city["units"] = {"yeniceri": 400}
	gs.resources["akce"] = 0.0
	gs.population = 10.0
	check(gs.rate_per_hour("akce") < 0.0, "the army costs more than the town earns")
	gs._unpaid_army(3.0)
	check(gs.city["units"]["yeniceri"] == 400, "three hours unpaid: they still stand")
	gs._unpaid_army(1.0)
	check(gs.city["units"]["yeniceri"] == 360, "then a tenth leaves")
	check(gs.news_of("serasker")[0]["text"].contains("firar") or gs.news_of("serasker")[-1]["text"].contains("firar"), "the Serasker says so")
	gs.resources["akce"] = 100.0
	gs._unpaid_army(5.0)
	check(gs.city["units"]["yeniceri"] == 360 and gs.city["unpaid"] == 0.0, "a paid army stays")
	gs.delete_save()
	print("Pay: %d failures" % errors)
	quit(1 if errors else 0)

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		print("FAIL: ", title)
