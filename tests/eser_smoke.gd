extends SceneTree
## Ulu eserler, Şehir olayları, Fetih seferi: the rules, the save and the pages.

var fails := 0

func ok(what: String, good: bool) -> void:
	if not good:
		fails += 1
		print("FAIL ", what)

func _init() -> void:
	run.call_deferred()

func skip(gs: Node, hours: float) -> void:
	gs.clock_offset += hours * 3600.0
	gs.advance()

func run() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_eser.json"
	gs.new_game()
	var w: RefCounted = gs.works
	ok("taken out for now", w.shelved)
	w.data["list"]["su_kemeri"] = {"stage": 5, "stock": {}, "until": 0.0, "nth": 0}
	ok("helps nobody meanwhile", w.bonus("growth_pct") == 0.0 and not w.open())
	w.data = w.fresh()
	w.shelved = false
	ok("shut at first", w.begin("su_kemeri") != "")
	var divan: String = gs.plot_with("divan")
	gs.cities[0]["plots"][divan]["level"] = 14
	gs.quest_step = 40
	ok("begins", w.begin("su_kemeri") == "" and w.look("su_kemeri") == 1)
	ok("one at a time", w.begin("ulu_kulliye") != "")
	for res in gs.resources:
		gs.resources[res] = 9.0e6
	var need: Dictionary = w.need("su_kemeri")
	ok("needs goods", need.size() == 2)
	ok("never more than it needs", w.give("kereste", 99999999) == int(need["kereste"]))
	ok("waits for the rest", not w.building("su_kemeri"))
	w.give("mermer", 99999999)
	ok("masons at work", w.building("su_kemeri") and w.seconds_left("su_kemeri") > 86400)
	var before: int = w.seconds_left("su_kemeri")
	ok("imece", w.imece() == "" and before - w.seconds_left("su_kemeri") >= 10700 and w.imece() != "")
	skip(gs, 49.0)
	ok("first stage stands", w.stage("su_kemeri") == 1 and gs.bonus("growth_pct") >= 3.0)
	var housing: float = gs.housing_cap()
	for i in 4:
		for res in gs.resources:
			gs.resources[res] = 9.0e6
		for res in w.need("su_kemeri"):
			w.give(res, 99999999)
		skip(gs, 21.0 * 24.0)
	ok("finished", w.finished("su_kemeri") and w.current() == "" and w.look("su_kemeri") == 3)
	ok("more room", gs.housing_cap() > housing)
	ok("the next is dearer", w.need("ulu_kulliye")["mermer"] > need["mermer"])
	# The story of the day.
	var t: RefCounted = gs.tales
	var seen := {}
	for e in t.rules["list"]:
		seen[e["id"]] = true
		ok("one choice is free: " + e["id"], e["choices"].any(func(c): return not c.has("goods") or c["goods"].values().all(func(n): return n > 0)))
		for c in e["choices"]:
			ok("effects have hours: " + e["id"], c.has("effects") == c.has("hours"))
	ok("many stories", seen.size() >= 18)
	t.data = t.fresh()
	t._happen(gs.now(), "yangin")
	ok("it waits", t.waiting()["id"] == "yangin")
	gs.resources["akce"] = 0.0
	ok("too poor", t.check(0) != "")
	gs.resources["akce"] = 1.0e6
	var mood: float = gs.bonus("happiness")
	ok("answered", t.answer(0) == "" and gs.resources["akce"] < 1.0e6 and gs.bonus("happiness") >= mood + 25.0)
	skip(gs, 37.0)
	ok("it passes", gs.bonus("happiness") < mood + 25.0)
	t.data["now"] = {}
	t._happen(gs.now(), "salgin")
	var folk: float = gs.population
	t.data["now"]["until"] = gs.now() - 1.0
	t.tick(gs.now())
	ok("silence is an answer too", t.waiting().is_empty() and gs.population < folk)
	t._happen(gs.now(), "define")
	# Fetih.
	var c: RefCounted = gs.campaign
	ok("forty strongholds", c.total() == 40 and c.front() == 0)
	for i in c.total():
		ok("somebody holds it %d" % i, gs.Battle.count(c.force(i)) > 0 and not c.prize(i, 0, 3).is_empty())
		if i % 8 > 0:
			ok("harder %d" % i, int(c.stop(i)["level"]) >= int(c.stop(i - 1)["level"]))
	gs.city["units"] = {"yeniceri": 400, "kemankes": 200, "kadirga": 60}
	ok("in order", c.check(1, {"yeniceri": 10}) != "" and c.check(0, {"yeniceri": 10}) == "")
	ok("no more than there are", c.check(0, {"yeniceri": 4000}) != "")
	var sim: RefCounted = c.start(0, {"yeniceri": 200, "kemankes": 100})
	ok("a battle", sim != null)
	c.begin()
	var gate := Vector2(430, 1200)
	while sim.can_drop(gate):
		gate.y -= 5
	gate.y += 12
	for i in 9000:
		if sim.over:
			break
		for id in sim.hand:
			if sim.hand[id] > 0 and (sim.ticks >= 40 or id == "yeniceri"):
				sim.drop(id, gate + Vector2((sim.hand[id] * 37) % 160 - 80, 6))
		sim.step()
	ok("fought out", sim.over)
	var akce: float = gs.resources["akce"]
	var r: Dictionary = c.finish(sim)
	ok("won", r["won"] and c.front() == 1 and gs.resources["akce"] > akce)
	ok("fallen men are gone", gs.unit_count("yeniceri") == 400 - int(r["land"]["attacker"]["lost"].get("yeniceri", 0)))
	ok("scouts need time", c.check(1, {"yeniceri": 10}) != "")
	skip(gs, 3.0)
	ok("the way is found", c.check(1, {"yeniceri": 10}) == "")
	ok("haraç", c.purse() > 0 and c.collect() > 0 and c.purse() == 0)
	# A battle broken off counts.
	c.start(1, {"yeniceri": 300, "kemankes": 150})
	c.begin()
	c._live = false
	gs.load_game()
	gs.advance()
	c = gs.campaign
	ok("the Serasker finished it", c.data["open"].is_empty() and gs.reports[0].get("mode", "") == "fetih" and int(gs.reports[0]["stop"]) == 1)
	for i in 9:
		c.data["hilal"][i] = 3
	c.data["next_at"] = 0.0
	ok("a land is ours", c.taken(0) == 8 and c.bonus("loot_pct") > 0.0)
	c.data["rebel_at"] = gs.now() + 60.0
	skip(gs, 1.0)
	ok("a rising", int(c.data["rebel"]) >= 0)
	ok("the save keeps all", gs.save_game() and gs.load_game() and gs.campaign.front() == 9 and int(gs.campaign.data["rebel"]) >= 0 and gs.works.finished("su_kemeri") and gs.tales.waiting().get("id", "") == "define")
	c = gs.campaign
	# The pages.
	root.size = Vector2i(720, 1280)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 6:
		await process_frame
	var d: Control = main.ui_hud.dialog
	d.open_works()
	await process_frame
	ok("the page of the works", d.find_child("Work_su_kemeri", true, false) != null and d.find_child("Begin", true, false) != null)
	d.find_child("Begin", true, false).pressed.emit()
	await process_frame
	ok("the site", d.find_child("Rising", true, false) != null and d.find_child("Give", true, false) != null)
	d.find_child("Give", true, false).pressed.emit()
	await process_frame
	ok("they stand in the town", main.city_map.great._parts.size() == 2)
	d.open_tale()
	await process_frame
	ok("three answers", d.find_child("Choice_2", true, false) != null)
	d.find_child("Choice_1", true, false).find_child("Choose", true, false).pressed.emit()
	await process_frame
	ok("answered on the page", gs.tales.waiting().is_empty() and not d.visible)
	d.open_tale()
	await process_frame
	d.open_conquest()
	await process_frame
	ok("the map", d.find_child("Stop_9", true, false) != null)
	d.find_child("Stop_9", true, false).pressed.emit()
	await process_frame
	ok("the army page", d.find_child("Attack", true, false) != null)
	d.find_child("Attack", true, false).pressed.emit()
	for i in 4:
		await process_frame
	ok("the battle opens", is_instance_valid(main.ui_hud.raid_page))
	print("eser_smoke: ", "OK" if fails == 0 else "%d FAIL" % fails)
	quit(1 if fails > 0 else 0)
