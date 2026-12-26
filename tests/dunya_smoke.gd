extends SceneTree
## The wheel of the sea (data/world.json "rings", tools/make_islands.py): the Taht in the middle,
## eight hisars, sixteen karakols, homes in the green ring; and saves from before it.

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
	gs.save_path = "user://dunya_test.json"
	gs.new_game()
	check(data.strongholds("taht") == ["taht"] and data.from_middle("taht") == 0.0, "the Taht stands alone in the middle")
	check(data.strongholds("hisar").size() == 8 and data.strongholds("karakol").size() == 16, "eight hisars and sixteen karakols")
	for kind in {"hisar": 1, "karakol": 2}:
		var per := {}
		for id in data.strongholds(kind):
			per[data.region_of(data.island_grid(id))] = int(per.get(data.region_of(data.island_grid(id)), 0)) + 1
			check(data.island_brief(id)["region"] == data.region_of(data.island_grid(id)), "%s knows its waters" % id)
		check(per.size() == 8 and per.values().all(func(n): return n == {"hisar": 1, "karakol": 2}[kind]), "every region has its own %s: %s" % [kind, per])
	for id in data.strongholds():
		check(gs.settle.free_spots(id).is_empty() and gs.settle.check(id, "spot_01") == gs.Mission.BAD_TARGET, "nobody founds a town on %s" % id)
		for other in data.island_ids():
			if other != id and data.island_distance(id, other) < (7.4 if id == "taht" else 2.3 if data.island_kind(id) == "hisar" else 1.4):
				check(false, "%s lies too close to %s" % [other, id])
	for id in data.first_island_ids():
		var r: float = data.from_middle(id)
		check(r >= data.ring("start_from") and r <= data.ring("start_to"), "%s is a home island in the green ring, not at %.1f" % [id, r])
	# The first islands are still neighbours of each other.
	check(data.island_distance("zeytinli", "ada_01") < 3.0, "the home islands moved together")
	# The map shows them and tells what they are.
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for i in 8:
		await process_frame
	game.show_view("world", true)
	for id in ["taht", "hisar_3", "karakol_5"]:
		game.go_to_cell(data.island_grid(id))
		for i in 3:
			await process_frame
		check(game.world_map.selected_id == id, "a tap on the coordinate of %s chooses it" % id)
		check(game.world_map.info(id)["kind"] == "fort", "%s is a fort on the map" % id)
		check(game.world_map.picture(id) != null, "%s has its picture" % id)
	game.queue_free()
	await process_frame
	# A save from before: a town where a stronghold stands now, one on a place a governor took, an army on its way to nowhere.
	gs.new_game()
	gs.cities.append(gs._make_city("Eski", "zeytinli", "spot_01"))
	var old: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	old.erase("sea")
	old["cities"][1]["island"] = "a_50_44"
	old["cities"][1]["workers"] = {"kereste": 3, "cini": 2, "ilim": 0}
	old["missions"] = [{"id": "m_1", "kind": "raid", "from": old["cities"][0]["id"], "to": "", "island": "a_41_35", "spot": "spot_02", "cargo": {}, "ships": 0,
		"depart": gs.now() - 100.0, "load": 0, "arrive": gs.now() + 5000.0, "back": gs.now() + 9000.0, "phase": "out", "units": {"azap": 4}, "fleet": {}}]
	var men: int = gs.unit_count("azap")
	check(gs.from_dict(old), "the old save opens")
	check(gs.cities.size() == 2 and data.island_brief(gs.cities[1]["island"]).get("resource", "") == "cini", "the lost town found an island of the same good: %s" % gs.cities[-1]["island"])
	check(gs.settle.taken(gs.cities[1]["island"], gs.cities[1]["spot"]) and not data.island_data(gs.cities[1]["island"])["neighbors"].any(func(n): return n["spot"] == gs.cities[1]["spot"]), "it stands on a place of its own")
	gs.advance()
	check(gs.missions.is_empty() and gs.unit_count("azap") == men + 4, "the army that sailed to nowhere is home again")
	var again: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	var where: String = gs.cities[1]["island"]
	gs.from_dict(again)
	check(gs.cities[1]["island"] == where, "a new save is left as it is")
	print("dunya_smoke: ", "ok" if failures == 0 else "%d failures" % failures)
	quit(1 if failures > 0 else 0)
