extends SceneTree
## Göç (core/goc.gd): a town moves to where its alliance lives.

var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	root.size = Vector2i(720, 1280)
	var data: Node = root.get_node("GameData")
	var gs: Node = root.get_node("GameState")
	var al: Node = root.get_node("Alliance")
	al.force_local = true
	gs.save_path = "user://goc_test.json"
	gs.new_game()
	var goc = gs.goc
	check(goc.goals().is_empty() and goc.check("ada_01", "spot_07").contains("ittifak"), "no alliance, no move: %s" % goc.check("ada_01", "spot_07"))
	al._local()
	gs.alliance["alliances"][0]["members"].append({"id": "me", "rank": "uye"})
	gs.alliance["mine"] = gs.alliance["alliances"][0]["id"]
	var goals: Array = goc.goals()
	check(goals.size() > 2 and int(goals[0]["mates"]) >= 1, "the islands of the alliance come first: %s" % [goals.slice(0, 2)])
	check(goals.all(func(g): return not g["spots"].is_empty() and g["island"] != gs.city["island"] and data.island_kind(g["island"]) == ""), "only islands with room")
	check(goals.all(func(g): return g["seconds"] >= 12 * 3600 and g["seconds"] <= 24 * 3600), "the way takes half a day to a day")
	var to: Dictionary = goals.filter(func(g): return g["resource"] != data.island_brief(gs.city["island"])["resource"])[0]
	check(goc.check("a_70_70", "spot_01") != "" , "not to a strange island")
	check(goc.price() == 0, "the first move is free")
	check(goc.good_change(0, to["island"]).size() == 2, "the page can warn of the other good")
	# An army away, an enemy on his way, an occupier: the town stays.
	gs.missions.append({"id": "m_9", "kind": "attack_in", "from": "", "owner": "Biri", "to": gs.city["id"], "island": gs.city["island"], "spot": gs.city["spot"], "phase": "out", "arrive": gs.now() + 100000.0, "back": gs.now() + 200000.0, "depart": gs.now(), "units": {"azap": 1}, "fleet": {}, "cargo": {}, "ships": 0})
	check(goc.check(to["island"], to["spots"][0]) != "", "no flight from an attack")
	gs.missions.clear()
	gs.resources["kereste"] = 777.0
	var plots: String = JSON.stringify(gs.plots)
	var spot: String = to["spots"][0]
	check(goc.start(to["island"], spot) == "", "the town sets out")
	check(gs.settle.taken(to["island"], spot), "its new place is kept")
	check(gs.siege.gate("raid") == gs.Mission.MOVING and gs.siege.gate("transport") == gs.Mission.MOVING, "nobody leaves a town that packs")
	check(goc.start(to["island"], to["spots"][-1]) != "", "one move at a time")
	# Called off: nothing is lost, not even the free right.
	goc.call_off()
	check(goc.data["now"].is_empty() and goc.price() == 0 and goc.rest_left() == 0, "called off without loss")
	goc.start(to["island"], spot)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	check(gs.from_dict(saved) and goc.holds(to["island"], spot), "a save keeps the voyage")
	# An enemy before the walls when it is time: it waits for him.
	gs.siege.seize(0, "held", "Biri", {"azap": 50}, 3, gs.now(), gs.now() + to["seconds"] + 7200.0)
	gs.clock_offset += to["seconds"] + 60.0
	gs.advance()
	check(gs.city["island"] != to["island"] and not goc.data["now"].is_empty(), "no sailing out of an enemy's hands")
	gs.siege.release(0, "held")
	gs.clock_offset += 700.0
	gs.advance()
	check(gs.city["island"] == to["island"] and gs.city["spot"] == spot, "the town has landed at %s" % gs.city["island"])
	check(JSON.stringify(gs.plots) == plots, "every building came along")
	check(gs.workers.has(to["resource"]) and not goc.moving(), "the works of the new island are open")
	check(gs.siege.gate("raid") == gs.Mission.SETTLING and gs.siege.gate("transport") == gs.Mission.OK, "a day without war, trade is free")
	gs.clock_offset += 25 * 3600.0
	check(gs.siege.gate("raid") == gs.Mission.OK, "after a day the army may march")
	# The next ones cost more and more, and two weeks must pass.
	var next: Dictionary = goc.goals()[0]
	check(goc.price() == 50000 and goc.rest_left() > 12 * 86400 and goc.check(next["island"], next["spots"][0]) != "", "the second one waits")
	goc.data["last"] = gs.now() - 15 * 86400.0
	gs.advance()
	gs.resources["akce"] = 60000.0
	check(goc.start(next["island"], next["spots"][0]) == "" and gs.resources["akce"] < 10500.0, "the second one is paid")
	goc.call_off()
	check(gs.resources["akce"] >= 60000.0, "and paid back when called off")
	goc.data["count"] = 3
	check(goc.price() == 200000, "each costs twice the last")
	goc.data["count"] = 0
	# The page, at every step, on the narrow phone.
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for i in 8:
		await process_frame
	var d: Control = game.ui_hud.dialog
	d.open_goc()
	await process_frame
	check(d.title_label.text.begins_with("Göç") and d.body.find_child("Goal_*", true, false) != null, "the page lists the islands")
	d.body.find_child("Choose", true, false).pressed.emit()
	await process_frame
	check(d.body.find_child("Choice", true, false) != null, "an island is chosen")
	var go: Button = d.body.find_child("Go", true, false)
	check(not go.disabled, "the way is open")
	go.pressed.emit()
	await process_frame
	check(goc.data["now"].is_empty(), "the first press only asks")
	d.body.find_child("Go", true, false).pressed.emit()
	for i in 3:
		await process_frame
	check(not goc.data["now"].is_empty() and d.body.find_child("Voyage", true, false) != null, "the second one starts it")
	for c in d.body.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and c.get_global_rect().end.x > 721.0:
			check(false, "%s runs out of the screen" % c.name)
			break
	game.show_view("world", true)
	for i in 4:
		await process_frame
	print("goc_smoke: ", "ok" if failures == 0 else "%d failures" % failures)
	quit(1 if failures > 0 else 0)
