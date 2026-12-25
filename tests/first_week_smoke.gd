extends SceneTree
## What a new ruler meets in the first week: welcome chests, a word before the
## people lose heart, a menu that opens with the Divanhane, a mended clock.
## Run: godot --headless -s tests/first_week_smoke.gd

var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)

func frames(n := 4) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(600, 1332)
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://first_week.json"
	gs.new_game()
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames()
	var hud: Control = game.get_node("UI/UiHud")
	var d: Control = hud.dialog
	var divan: String = gs.plot_with("divan")

	# The chests come one at a time and wait over the Divanhane.
	d.open_tasks("gunluk")
	await frames()
	check(d.body.find_child("WelcomeChest", true, false) != null, "the tasks page tells of the next chest")
	d.close()
	var got := 0
	for i in 60:
		gs.clock_offset += 3600.0
		gs.advance()
		var bag: Dictionary = gs.gift_on(divan)
		if bag.get("res", "") == gs.CHEST:
			gs.advance()
			check(gs.gifts().filter(func(g): return g["res"] == gs.CHEST).size() == 1, "one chest at a time")
			var saved: Dictionary = gs.to_dict()
			check(gs.from_dict(JSON.parse_string(JSON.stringify(saved))) and gs.gift_on(divan).get("res", "") == gs.CHEST, "the chest is kept in the save")
			var before: int = gs.amount("kereste")
			var g: Dictionary = game.city_map.collect_gift(divan)
			hud.show_gift(g, Vector2(300, 600))
			check(gs.amount("kereste") >= before + int(gs.CHESTS[got][1]["kereste"]), "chest %d holds its timber" % got)
			got += 1
	check(got == gs.CHESTS.size() and gs.chest_left() < 0.0, "all %d chests came (%d)" % [gs.CHESTS.size(), got])
	check(gs.gifts().size() <= gs.gift_max(), "ordinary bags keep their limit")

	# The Kethüda speaks before the people leave, once, with a remedy.
	gs.new_game()
	await frames()
	gs.news.clear()
	var fell := [0]
	gs.mood_fell.connect(func(_i): fell[0] += 1)
	gs.population = gs.happiness() + gs.population - 20.0
	check(gs.happiness() > 0.0 and gs.mood_low(), "low, not yet below nothing")
	gs.clock_offset += 60.0
	gs.advance()
	gs.clock_offset += 60.0
	gs.advance()
	check(fell[0] == 1 and gs.news.filter(func(n): return "keyfi" in n["text"]).size() == 1, "one warning")
	check(load("res://scripts/core/advisors.gd").warnings("kethuda").any(func(w): return "keyfi" in w["text"]), "the Kethüda keeps saying it")
	check("Kahve Ticareti" in gs.mood_advice(), "first the study: " + gs.mood_advice())
	gs.researched.append("kahve_ticareti")
	check(gs.mood_advice() == "Kahvehane kur", gs.mood_advice())
	gs.plots["slot_05"] = {"building": "kahvehane", "level": 2}
	gs.resources["kahve"] = 50.0
	check("ikram" in gs.mood_advice(), gs.mood_advice())
	gs.city["coffee"] = 2
	check("Vakıf Usulü" in gs.mood_advice(), gs.mood_advice())

	# The menu opens step by step.
	gs.new_game()
	await frames()
	var count := []
	for level in [1, 4, 8]:
		gs.plots[divan]["level"] = level
		d.state.open("menu")
		await frames()
		count.append(d.body.find_children("Menu_*", "Button", true, false).size())
		check((d.body.find_child("NextDoors", true, false) != null) == (level < 7), "what comes next at level %d" % level)
	check(count[0] <= 6 and count[1] > count[0] and count[2] == 18, "the menu grows: %s" % [count])
	d.close()

	# A clock that ran a month ahead and was put right does not freeze the town.
	gs.start_upgrade(gs.plots.keys().filter(func(p): return gs.buildable_on(p).has("ambar"))[0], "ambar")
	var ahead: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	var wait: float = gs.queue[0]["finish"] - gs.now()
	gs.clock_offset -= 30.0 * 86400.0
	check(gs.from_dict(ahead), "loads")
	check(absf(gs.last_tick - gs.now()) < 5.0 and absf(gs.queue[0]["finish"] - gs.now() - wait) < 5.0, "times came back with the clock")
	gs.clock_offset += wait + 10.0
	gs.advance()
	check(gs.building_level("ambar") == 1, "and the works go on")

	# Every quest asks for something that can be done.
	for q in gd.quests:
		if q["goal"]["type"] == "building":
			check(not gd.building(q["goal"]["building"]).is_empty(), q["id"])
	gs.delete_save()
	print("first_week_smoke: %s" % ("PASS" if failures == 0 else "%d failures" % failures))
	quit(failures)
