extends SceneTree
## Founding sancaks (core/settle.gd): what it takes, goods that sail along, a spot
## that fills up, choosing an island, moving the capital, and its pages.

var errors := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://settle_test.json"
	gs.new_game()
	gs.stats["shield_off"] = 1
	var st: RefCounted = gs.settle
	var ready := func() -> void:
		for res in gs.resources:
			gs.resources[res] = 9000.0
		gs.resources["akce"] = 60000.0
		gs.plots["slot_06"] = {"building": "ambar", "level": 20}
		gs.plots["slot_23"] = {"building": "iskele", "level": 5}
		gs.population = 200.0
		gs.ships = 12
	# The road there: research, then the Saray.
	check(not gs.buildable_on("slot_05").has("palace"), "the palace waits for its research")
	check(not st.needs().any(func(n): return n["id"] in ["study", "palace"] and n["ok"]), "nothing is ready on the first day")
	gs.researched.append_array(["kalafatcilik", "sancak_nizami"])
	gs.plots["slot_05"] = {"building": "palace", "level": 5}
	ready.call()
	check(st.needs().all(func(n): return n["ok"]), "everything is ready: " + str(st.needs().filter(func(n): return not n["ok"])))
	# Where: the nearest island of every good, the missing ones first.
	var where: Array = st.places()
	check(where.size() == 4 and where[0]["new"] and not where[-1]["new"] and where[-1]["resource"] == "mermer", "one island for every good")
	check(where.all(func(p): return gs.check_colony(p["island"], p["spots"][0]) == gs.Mission.OK), "all of them can be settled")
	# Goods sail along in ships of their own.
	var to: Dictionary = where[0]
	var spot: String = to["spots"][0]
	check(st.most_cargo("kereste") == 1350 and st.most_cargo("mermer") == 1650, "the new store sets the limit: %d %d" % [st.most_cargo("kereste"), st.most_cargo("mermer")])
	check(gs.check_colony(to["island"], spot, {"mermer": 1700}) == gs.Mission.TOO_MUCH, "more than the store holds")
	check(gs.check_colony(to["island"], spot, {"akce": 100}) == gs.Mission.BAD_TARGET, "no akçe in the hold")
	var needed: int = 2 + ceili(1200.0 / gs.ship_capacity())
	check(gs.ship_capacity() > 500 and st.ships_needed({"mermer": 1000, "kereste": 200}) == needed, "two ships and what 1200 goods need")
	var akce: int = gs.amount("akce")
	check(gs.found_colony(to["island"], spot, "", {"mermer": 1000, "kereste": 200, "kahve": 0}, "Yeni Kale") == gs.Mission.OK, "they set out")
	check(gs.amount("mermer") == 8000 and gs.amount("kereste") == 7800 and gs.amount("akce") == akce - 3000, "price and goods leave the store")
	check(gs.ships_free() == 12 - needed and gs.amount("nufus") == 150, "ships and people leave")
	check(st.taken(to["island"], spot) and gs.check_colony(to["island"], spot) == gs.Mission.SPOT_TAKEN, "the spot is kept")
	gs.save_game()
	check(gs.load_game() and gs.missions[0]["name"] == "Yeni Kale", "the voyage is saved")
	var trip: Dictionary = gs.missions[0]
	check(trip["load"] > 0, "loading takes time")
	gs.advance(float(trip["arrive"]) + 1.0)
	var town: Dictionary = gs.cities[-1]
	check(town["name"] == "Yeni Kale" and floori(town["population"]) >= 50, "the town stands")
	check(floori(town["resources"]["mermer"]) == 1000 and floori(town["resources"]["kereste"]) >= 500, "the goods are in its store")
	check(gs.news.any(func(n): return n["text"].contains("Yeni Kale") and int(n["city"]) == 1), "the news leads to it")
	gs.advance(float(trip["back"]) + 1.0)
	check(gs.ships_free() == 12, "the ships are home")
	# Each sancak asks for a greater Saray and several times the akçe of the last.
	check(st.colonies() == 1 and st.cost()["akce"] == 25000 and st.cost()["kereste"] == 4000 and st.cost(4)["akce"] == 10000000, "prices climb: " + str(st.cost(4)))
	check(st.held_by(7) == 1 and st.held_by(8) == 2 and st.held_by(22) == 4 and st.held_by(23) == 5 and st.held_by(25) == 5, "five sancaks at most")
	gs.plots["slot_05"]["level"] = 7
	check(st.next_palace() == 8 and gs.check_colony(to["island"], st.free_spots(to["island"])[0]) == gs.Mission.MAX_CITIES, "the second waits for Saray 8")
	gs.plots["slot_05"]["level"] = 9
	check(gs.realm.check_demolish("slot_05") == "", "a Saray above what it holds can shrink")
	# Someone else was faster: everything comes back.
	ready.call()
	var next: Dictionary = st.places()[0]
	check(gs.found_colony(next["island"], next["spots"][0], "", {"cini": 400}) == gs.Mission.OK, "a second voyage")
	var second: Dictionary = gs.missions[-1]
	gs.cities.append(gs._make_city("Hızlı", next["island"], next["spots"][0]))
	var people: float = gs.population
	gs.advance(float(second["arrive"]) + 1.0)
	check(gs.cities.size() == 3 and second["turned"], "no town on a full spot")
	gs.advance(float(second["back"]) + 1.0)
	check(gs.amount("akce") >= 60000 and gs.amount("cini") == 9000 and gs.population >= people + 50.0, "goods and people are home again")
	gs.cities.pop_back()
	# A new capital.
	gs.switch_city(1)
	check(gs.settle.check_seat() != "", "no Konağı, no capital")
	gs.plots["slot_05"] = {"building": "sancakbeyi_konagi", "level": 1}
	check(st.check_seat() != "", "it costs akçe")
	gs.resources["akce"] = 12000.0
	for res in gs.cities[0]["resources"]:
		gs.cities[0]["resources"][res] = 0.0
	gs.realm.data["plans"][gs.cities[0]["id"]] = [{"plot": "slot_05", "building": "palace"}]
	var old: String = gs.cities[0]["id"]
	var why: String = st.take_seat()
	check(why == "", "the capital moves: " + why)
	check(gs.is_capital() and gs.cities[0]["name"] == "Yeni Kale" and gs.cities[1]["id"] == old, "the new capital stands first")
	check(gs.building_level("palace") == 1 and gs.building_level("palace", 1) == 0 and gs.building_level("sancakbeyi_konagi") == 0, "one Saray in the empire")
	check(gs.amount("akce") <= 2001 and gs.corruption(0) == 0.0 and gs.corruption(1) == 0.25, "paid, and the old capital wants a Konağı")
	check(gs.news.any(func(n): return n["text"].contains("Yeni Kale kuruldu") and int(n["city"]) == 0), "news follow the cities")
	check(gs.realm.data["plans"][old].is_empty(), "the old Saray is off the list")
	gs.save_game()
	check(gs.load_game() and gs.cities[0]["name"] == "Yeni Kale" and gs.building_level("palace", 0) == 1, "saved")
	# Saves from before the research: a Saray means it is known.
	var before: Dictionary = gs.to_dict()
	before["researched"] = ["kalafatcilik"]
	check(gs.from_dict(before) and gs.has_research("sancak_nizami"), "old rulers know the Nizam")
	# The pages.
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 4:
		await process_frame
	ready.call()
	gs.plots["slot_05"] = {"building": "palace", "level": 10}
	var hud: Control = game.get_node("UI/UiHud")
	var d: Control = hud.dialog
	d.open_cities()
	await process_frame
	d.body.find_child("NewCity", true, false).pressed.emit()
	await process_frame
	check(d._mode == "places" and d.body.find_children("Place_*", "", true, false).size() == 4, "the list of islands")
	d.body.find_child("Choose", true, false).pressed.emit()
	await process_frame
	check(d._mode == "colony" and d.body.find_children("Need_*", "", true, false).size() == st.needs().size(), "the list of needs")
	var field: LineEdit = d.body.find_child("NameField", true, false)
	field.text = "Gül Limanı"
	field.text_changed.emit(field.text)
	d.body.find_child("Pack", true, false).pressed.emit()
	await process_frame
	var slider: HSlider = d.body.find_child("Cargo_kahve", true, false)
	slider.value = 600
	d._upright.tick()
	var go: Button = d.body.find_child("Found", true, false)
	check(slider.max_value == 1650 and not go.disabled, "goods chosen: %s %s" % [slider.max_value, d.mission_text(gs.check_colony(d._colony["island"], d._colony["spot"], {"kahve": 600}))])
	check(d.body.find_child("NameField", true, false).text == "Gül Limanı", "the name stays")
	go.pressed.emit()
	await process_frame
	check(gs.missions.size() == 1 and gs.missions[0]["name"] == "Gül Limanı" and gs.missions[0]["cargo"] == {"kahve": 600}, "they sail from the page")
	# The island shows the tents, and the card of the new town leads there.
	var isle: Node = game.island_map
	isle.show_island(gs.missions[0]["island"])
	check(isle.elements.any(func(e): return e["kind"] == "settling" and e["name"] == "Gül Limanı"), "tents on the island")
	gs.advance(float(gs.missions[0]["arrive"]) + 1.0)
	await process_frame
	check(hud.celebration.town_card.visible, "a new town is celebrated")
	hud.celebration.town_card.find_child("GoTown", true, false).pressed.emit()
	await process_frame
	check(gs.city["name"] == "Gül Limanı" and not hud.celebration.town_card.visible, "and the player goes there")
	# A save from before the limit keeps all its towns and simply founds no more.
	var crowd: Dictionary = gs.to_dict()
	while crowd["cities"].size() < 9:
		crowd["cities"].append(crowd["cities"][1].duplicate(true))
	gs.from_dict(JSON.parse_string(JSON.stringify(crowd)))
	check(gs.cities.size() == 9 and st.colonies() == 8, "nine old towns stay: %d" % gs.cities.size())
	gs.plots["slot_05"] = {"building": "palace", "level": 25}
	var free_place: Dictionary = st.places()[0]
	check(gs.check_colony(free_place["island"], free_place["spots"][0]) == gs.Mission.MAX_CITIES and st.next_palace() == 0, "no tenth")
	d.open_places()
	await process_frame
	check(d._mode == "places", "the page opens with too many towns")
	game.queue_free()
	await process_frame
	gs.delete_save()
	print("settle_smoke errors=", errors)
	quit(1 if errors else 0)
