extends SceneTree
## The rulers' market without a server: the governors' stalls stay the same until their hour is
## over, a taken offer sails like a swap, our own offers sell by their price or come home, and
## it all survives a save. The server's side: tests/sql/social_test.sql.

var errors := 0

func _initialize() -> void:
	_test.call_deferred()

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_pazar.json"
	gs.new_game()
	var bz: RefCounted = gs.bazaar
	check((await bz.offers()).size() > 5, "the stalls are filled")
	var first: Array = (await bz.offers()).map(func(o): return o["id"])
	gs.clock_offset += 30.0
	check((await bz.offers()).map(func(o): return o["id"]) == first, "and stay")
	for o in await bz.offers():
		var r: float = bz.ratio(o["give_res"], o["give_amount"], o["want_res"], o["want_amount"])
		check(r > 0.7 and r < 2.0 and float(o["until"]) > gs.now(), "a fair price: %.2f %s" % [r, o])
	check(bz.check_take((await bz.offers())[0]) != "", "a Bedesten is needed")
	gs.plots["slot_03"] = {"building": "bedesten", "level": 6}
	for res in gs.resources:
		gs.resources[res] = 60000.0
	gs.ships = 60
	var o: Dictionary = (await bz.offers("kereste") + await bz.offers("mermer") + await bz.offers("akce"))[0]
	var had: float = gs.resources[o["give_res"]]
	var paid: float = gs.resources[o["want_res"]]
	check(await bz.take(o) == "", "an offer is taken")
	check(absf(paid - gs.resources[o["want_res"]] - o["want_amount"]) < 1.0, "the price is paid")
	check(not (await bz.offers()).any(func(x): return x["id"] == o["id"]), "it is off the stall")
	check(await bz.take(o) != "", "not twice")
	var m: Dictionary = gs.missions[-1]
	var back: float = m["back"]
	gs.clock_offset += float(m["arrive"]) - gs.now() + 1.0
	gs.advance()
	check(int(m["cargo"].get(o["give_res"], 0)) == int(o["give_amount"]), "the goods are aboard: %s" % m["cargo"])
	var before: float = gs.resources[o["give_res"]]
	gs.clock_offset += back - gs.now() + 1.0
	gs.advance()
	check(gs.resources[o["give_res"]] >= before + o["give_amount"] - 5000 and gs.missions.is_empty(), "and come home (%s, %s)" % [had, before])

	# Our own: a fair price sells, a dear one comes back.
	check(await bz.post("kereste", 999999, "akce", 10) != "", "not more than one has")
	check(await bz.post("kereste", 100, "akce", 9000) != "", "no mad prices")
	gs.resources["cini"] = 5000.0
	gs.resources["kahve"] = 5000.0
	var gold: float = gs.resources["akce"]
	check(await bz.post("kahve", 1000, "akce", 3000) == "" and gs.amount("kahve") <= 4000, "coffee is put up")
	check(await bz.post("cini", 1000, "akce", 20000) == "", "tiles too dear")
	check(bz.hours_to_sell("cini", 1000, "akce", 20000) == 0.0 and bz.hours_to_sell("kahve", 1000, "akce", 3000) < bz.hours_to_sell("kahve", 1000, "akce", 5000), "the price decides the time")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	check(gs.from_dict(saved) and gs.pazar["mine"].size() == 2, "the offers are in the save")
	gs.clock_offset += 40000.0
	gs.advance()
	check(gs.pazar["mine"].size() == 1 and gs.pazar["mine"][0]["give_res"] == "cini", "the coffee is sold")
	check(gs.amount("akce") > gold + 2000, "and paid")
	var tiles: int = gs.amount("cini")
	gs.clock_offset += 4.0 * 86400.0
	gs.advance()
	check(gs.pazar["mine"].is_empty() and gs.amount("cini") >= tiles + 900, "the tiles are home again")
	check(await bz.post("cini", 500, "kahve", 600) == "" and await bz.cancel(gs.pazar["mine"][0]["id"]) == "" and gs.pazar["mine"].is_empty(), "taken back by hand")

	# The page.
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.size = Vector2i(720, 1280)
	root.add_child(game)
	await process_frame
	var ui: Node = game.get_node("UI/UiHud")
	for tab in ["pazar", "benim", "tuccar"]:
		ui.dialog._upright.market_tab = tab
		ui.dialog.open_market()
		await process_frame
		var what: String = {"pazar": "Filter", "benim": "Desk", "tuccar": "Trade_kereste"}[tab]
		check(ui.dialog.find_child(what, true, false) != null, "tab %s" % tab)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_pazar.json"))
	print("FAILURES: %d" % errors)
	quit(1 if errors > 0 else 0)

func check(cond: bool, what: String) -> void:
	if not cond:
		errors += 1
		print("FAIL: " + what)
