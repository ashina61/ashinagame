extends SceneTree
## Deniz cengi, the sea battle the player leads: the rules, every ship counted, prizes; the fleet
## waiting before a harbour, the enemy fleet off our mole, the sally against a blockade, the
## Serasker when nobody comes, the save, the screen.

var errors := 0
var Deniz: GDScript
var gs: Node

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", what)

func _test() -> void:
	gs = root.get_node("GameState")
	Deniz = load("res://scripts/core/deniz.gd")
	_rules()
	_abroad()
	_at_home()
	await _screen()
	print("DENIZ_SMOKE_OK" if errors == 0 else "DENIZ_SMOKE_FAILED: %d" % errors)
	quit(mini(errors, 1))

func new_battle(a: Dictionary, b: Dictionary, seed_ := 1, extra := {}) -> RefCounted:
	var d: RefCounted = Deniz.new()
	d.setup(a, b, {}, seed_, extra)
	return d

func play(d: RefCounted, words := true) -> void:
	d.start()
	while not d.over and d.ticks < 6000:
		d.step()
		if words and d.ticks == 120:
			d.command("borda")
		if words and d.ticks == 200:
			d.command("rampa")

func counted(d: RefCounted, a: Dictionary, b: Dictionary) -> bool:
	var r: Dictionary = d.result()
	var ok := true
	for side in [["attacker", a], ["defender", b]]:
		for id in side[1]:
			var end := int(r[side[0]]["end"].get(id, 0)) - (int(r.get("captured", {}).get(id, 0)) if (side[0] == "attacker") == r["won"] else 0)
			ok = ok and end >= 0 and end + int(r[side[0]]["lost"].get(id, 0)) == int(side[1][id])
	return ok

func _rules() -> void:
	var ours := {"kadirga": 12, "bastarda": 4, "ates_kayigi": 2, "levazim": 2}
	var theirs := {"kadirga": 8, "cektiri": 9}
	var d := new_battle(ours, theirs, 5)
	check(d.ships.size() <= 16 and d.afloat(0) == 20 and d.afloat(1) == 17, "the whole fleet is on the water")
	for i in 20:
		d.step()
	check(d.ticks == 0 and not d.command("borda"), "nothing moves before the word")
	var s: Object = d.fleet(0)[0]
	check(d.order([s], Vector2(800, 400)) == "" and d.order([s], Vector2(800, d.field.y - 200.0)) == "place", "ships are set on our own water")
	for kind in ["saf", "kama", "hilal"]:
		d.line_up(kind)
		check(d.fleet(0).all(func(x): return d.can_place(x.pos)), "the line %s lies on our water" % kind)
	d.start()
	d.step()
	check(d.order(d.fleet(0), Vector2(800, 1000)) == "sail", "the fleet sails where it is told")
	check(d.order([s], d.fleet(1)[0].pos) == "attack" and s.target == d.fleet(1)[0], "and against whom")
	check(d.command("duman") and d.on("duman", 0), "smoke")
	var left: int = d.uses["duman"]
	while d.uses["duman"] > 0:
		d.command("duman")
	check(left >= 0 and not d.command("duman"), "an order is given only so often")
	play(d)
	check(d.over and d.victory() and counted(d, ours, theirs), "the stronger fleet wins, every ship is counted")
	var twin := new_battle(ours, theirs, 9)
	var again := new_battle(ours, theirs, 9)
	play(twin)
	play(again)
	check(var_to_str(twin.result()) == var_to_str(again.result()), "the same orders, the same end")
	# Nobody wins an even battle by the side he is on: the player without a word loses more often than
	# not to an admiral who gives his orders, and wins with his own at the right moment.
	var kept := [0, 0]
	for n in 6:
		for told in 2:
			var even := new_battle({"kadirga": 12}, {"kadirga": 12}, n + 1)
			even.start()
			while not even.over:
				if told and even.ticks in [120, 200]:
					even.command("borda" if even.ticks == 120 else "rampa")
				even.step()
			kept[told] += 1 if even.victory() else 0
	check(kept[0] <= 3 and kept[1] >= 5, "an even battle is decided by the orders: %s" % [kept])
	var few := new_battle({"cektiri": 2}, {"kalyon": 3}, 3)
	play(few)
	check(not few.victory() and few.result()["attacker"]["lost"].get("cektiri", 0) > 0 and not few.result().has("captured"), "two oared boats do not beat galleons")
	var off := new_battle(ours, theirs, 5)
	off.start()
	off.step()
	off.give_up()
	check(off.over and not off.victory() and gs.Battle.count(off.result()["attacker"]["lost"]) < 6, "who turns back saves most of the fleet")
	var home := new_battle(theirs, ours, 5, {"mine": 1})
	check(home.mine == 1 and home.top == 1 and home.fleet(1).all(func(x): return x.pos.y < home.field.y / 2.0), "at home our ships lie before the quay")
	play(home)
	check(home.victory() and not home.result()["won"], "the defender's victory")
	# Who holds the sea tows some of the shattered hulls home, the beaten do not.
	var even := new_battle({"kadirga": 60}, {"kadirga": 44}, 4)
	play(even)
	check(even.victory() and even.towed(0, "kadirga", 20) == 7 and even.towed(1, "kadirga", 20) == 0 and even.towed(0, "ates_kayigi", 20) == 0, "the winner's damaged ships are towed home")
	# Hulls do not stand in each other: only who boards lies alongside.
	var run := new_battle({"kadirga": 60, "kalyon": 40}, {"kadirga": 60, "kalyon": 40}, 8)
	run.start()
	var crossed := 0
	var looks := 0
	while not run.over and run.ticks < 1200:
		run.step()
		for s1 in run.ships:
			for s2 in run.ships:
				if s1.n < s2.n and s1.out < 0.0 and s2.out < 0.0 and s1.aside != s2 and s2.aside != s1:
					looks += 1
					if run.far(s1.pos, s2.pos) < minf(s1.hull.y, s2.hull.y):
						crossed += 1
	check(crossed * 200 < looks, "ships keep clear of each other (%d of %d)" % [crossed, looks])
	# The guns of a town with a sea wall reach out to who comes near; a town without has none.
	var town := {"level": 8, "look": 3, "plots": {}, "owner": ""}
	var shore := new_battle({"kadirga": 40}, {"kalyon": 30}, 4, {"town": town})
	check(not shore.forts.is_empty() and shore.rocks.size() == 1, "guns on the sea wall")
	check(new_battle({"kadirga": 4}, {"kadirga": 4}, 4).forts.is_empty(), "none on the open sea")
	var boom := false
	shore.start()
	while not shore.over and not boom:
		shore.events.clear()
		shore.step()
		boom = shore.events.any(func(e): return e["k"] == "fort")
	check(boom, "and they fire")
	# Prizes come on top of what is left.
	var found := false
	for k in 12:
		var p := new_battle({"kadirga": 20}, {"kadirga": 10}, 50 + k)
		play(p)
		if p.result().has("captured"):
			found = true
			check(counted(p, {"kadirga": 20}, {"kadirga": 10}), "prizes are counted apart")
	check(found, "boarding wins ships now and then")

func strong_town() -> Dictionary:
	var gd: Node = root.get_node("GameData")
	for id in gd._chart:
		for n in gd.island_data(id)["neighbors"]:
			if n.get("owner", "") != "" and not n.get("camp", false) and int(n["level"]) >= 7 and gs.Battle.can_fight(gs.ai_city(id, n["spot"])["fleet"]):
				return {"island": id, "spot": n["spot"]}
	return {}

func fresh() -> void:
	gs.save_path = "user://test_deniz.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.ships = 200
	gs.plots["slot_01"]["level"] = 12
	gs.plots["slot_04"] = {"building": "iskele", "level": 10}
	gs.city["units"] = {"yeniceri": 400, "azap": 300, "topcu": 20, "kalyon": 20, "bastarda": 20}

func arrive() -> void:
	gs.clock_offset += float(gs.missions[0]["arrive"]) - gs.now() + 1.0
	gs.advance()

func _abroad() -> void:
	fresh()
	var to := strong_town()
	check(not to.is_empty(), "there is a town with galleys")
	var men := {"yeniceri": 200, "azap": 200, "topcu": 10}
	var fleet := {"kalyon": 10, "bastarda": 10}
	check(gs.send_raid(to["island"], to["spot"], men, fleet, "raid", true) == gs.Mission.OK, "the army sails")
	arrive()
	var m: Dictionary = gs.missions[0]
	check(m["phase"] == "sea" and gs.akin_waiting().get("id", "") == m["id"] and gs.army_word(m).contains("limanın önünde"), "the fleet waits before the harbour")
	gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
	m = gs.missions[0]
	check(m["phase"] == "sea" and gs.akin_waits(m["id"]), "still there after a restart")
	var d: RefCounted = gs.open_akin(m["id"])
	check(d != null and "ships" in d and d.mine == 0, "the sea battle is laid out")
	check(not d.town.is_empty() and not d.town["plots"].is_empty(), "before the town it is about")
	gs.begin_akin(m["id"])
	check(gs.akin_waiting().is_empty() and gs.open_akin(m["id"]) == null, "no second try once begun")
	play(d)
	check(d.victory(), "our galleons win")
	gs.finish_akin(m["id"], d)
	check(m["phase"] == "siege" and m["landed"] and m.get("akin", false) and gs.akin_waiting().get("id", "") == m["id"], "the army lands and waits before the walls")
	check(gs.Battle.count(gs.ai_city(to["island"], to["spot"])["fleet"]) < 3, "the town has lost its galleys")
	gs.clock_offset += 5 * 3600.0
	gs.advance()
	var r: Dictionary = gs.reports.filter(func(x): return x["kind"] == "raid")[0]
	check(not r["sea"].is_empty() and r["sea"].get("led", false) and not r["land"].is_empty(), "both battles stand in one report")
	# Nobody comes: the Serasker fights at sea, then on land.
	for mode in ["raid", "blockade"]:
		fresh()
		if mode == "raid":
			gs.send_raid(to["island"], to["spot"], men, fleet, "raid", true)
		else:
			check(gs.send_blockade(to["island"], to["spot"], fleet, true) == gs.Mission.OK, "the blockade sails to be led")
		arrive()
		check(gs.missions[0]["phase"] == "sea", "%s: the fleet waits" % mode)
		gs.clock_offset += 1000.0
		gs.advance()
		check(gs.missions.is_empty() or gs.missions[0]["phase"] != "sea", "%s: not for ever" % mode)
		if mode == "blockade":
			check(gs.missions[0]["phase"] == "station" and not gs.missions[0].has("akin") and gs.reports[0]["sea"]["won"], "the harbour is shut")
	fresh()
	gs.send_blockade(to["island"], to["spot"], fleet)
	arrive()
	check(gs.missions[0]["phase"] == "station", "without a word it is fought at once")
	fresh()
	gs.send_blockade(to["island"], to["spot"], {"bastarda": 1}, true)
	arrive()
	m = gs.missions[0]
	d = gs.open_akin(m["id"])
	gs.begin_akin(m["id"])
	d.start()
	d.step()
	d.give_up()
	var r2: Dictionary = gs.finish_akin(m["id"], d)
	check(not r2.get("won", true) and m["phase"] == "back", "beaten off, the fleet goes home")

func _at_home() -> void:
	var Cheats: GDScript = load("res://scripts/admin/cheats.gd")
	for led in [true, false]:
		fresh()
		gs.city["units"] = {"kalyon": 12, "kadirga": 10}
		check(Cheats.attack("blockade", 6, 10.0), "a fleet is on the way to shut the harbour")
		gs.clock_offset += 11.0
		gs.advance()
		var m: Dictionary = gs.akin_waiting()
		check(m.get("phase", "") == "sea" and gs.akin_word(m).contains("limanda"), "he lies off the mole")
		var n: int = gs.reports.size()
		if led:
			var d: RefCounted = gs.open_akin(m["id"])
			check(d.mine == 1 and d.afloat(1) == 22, "our warships meet him")
			check(d.town["plots"]["slot_01"] == ["divan", 12] or d.town["plots"]["slot_01"][1] == 12, "with our own town behind them")
			gs.begin_akin(m["id"])
			play(d)
			gs.city["units"]["kadirga"] = 13   # three were finished meanwhile
			var r: Dictionary = gs.finish_akin(m["id"], d)
			check(r["kind"] == "defense" and r["won"] and not gs.siege.port_shut(), "the harbour stays open")
			var end: Dictionary = d.result()["defender"]["end"]
			check(int(gs.city["units"].get("kadirga", 0)) == int(end.get("kadirga", 0)) + 3, "losses are taken, new ships stay")
		else:
			gs.clock_offset += 700.0
			gs.advance()
		check(gs.reports.size() == n + 1 and gs.missions.all(func(x): return x["phase"] != "sea"), "one report, and it is over")
	# No warship at home: the harbour is shut without a fight, as before.
	fresh()
	gs.city["units"] = {"yeniceri": 10}
	Cheats.attack("blockade", 4, 10.0)
	gs.clock_offset += 11.0
	gs.advance()
	check(gs.akin_waiting().is_empty() and gs.siege.port_shut(), "nobody to meet him")
	check(gs.naval.open_strike() == null, "no sally without ships")
	gs.city["units"] = {"kalyon": 25}
	var sally: RefCounted = gs.naval.open_strike()
	check(sally != null and sally.top == 0, "our ships come out of the harbour")
	play(sally)
	var rep: Dictionary = gs.siege.strike("port", sally.result())
	check(rep.get("won", false) and not gs.siege.port_shut(), "the blockade is broken")

func frames(n: int) -> void:
	for i in n:
		await process_frame

func _screen() -> void:
	root.size = Vector2i(720, 1280)
	fresh()
	gs.profile["intro"] = true
	gs.set_tutor(-1)
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(6)
	var hud: Control = game.ui_hud
	hud.dialog.sea_practice_wanted.emit()
	await frames(4)
	var page: Control = hud.raid_page
	check(is_instance_valid(page) and page.name == "DenizPage", "the exercise opens")
	var fleet: Dictionary = gs.city["units"].duplicate()
	check(hud.go_back(), "and closes")
	await frames(3)
	check(not is_instance_valid(hud.raid_page), "gone")
	hud.dialog.sea_practice_wanted.emit()
	await frames(4)
	page = hud.raid_page
	var tap := func(at: Vector2, on: bool):
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.pressed = on
		page._on_touch(e)
	page._look(page._eye, 0.8)
	var eye: Vector2 = page._eye
	page._look(Vector2(-300, -300), 0.8)
	eye = page._eye
	tap.call(Vector2(600, 500), true)
	var pull := InputEventMouseMotion.new()
	pull.button_mask = MOUSE_BUTTON_MASK_LEFT
	pull.position = Vector2(500, 440)
	pull.relative = Vector2(-100, -60)
	page._held = null
	page._on_touch(pull)
	tap.call(Vector2(500, 440), false)
	check(page._eye.x < eye.x and page._eye.y < eye.y and not page._follow, "a finger on the water moves the picture")
	page._zoom_at(Vector2(300, 400), 100.0)
	check(is_equal_approx(page._zoom, page.NEAREST), "it comes near")
	page._zoom_at(Vector2(300, 400), 0.001)
	check(is_equal_approx(page._zoom, page._least_zoom()), "and goes far, not past the edge")
	page._on_start()
	check(page.sim.begun, "the battle begins")
	for i in 6:
		page.go_back()
	check(not page.sim.over and not page._asked, "the phone's back key never gives it up")
	page._on_finish()
	check(page._asked and not page.sim.over and "kaybedilir" in page._hint.text if "_hint" in page else page._asked, "the button asks and says what it costs")
	page.go_back()
	check(page.sim.mine == 1 and not page.sim.town.is_empty(), "before our own quay")
	page.pick([page.sim.fleet(1)[0]])
	page._order(page.sim.fleet(0)[0].pos)
	check(page.sim.fleet(1)[0].target == page.sim.fleet(0)[0], "a tap on the enemy is an order")
	page._on_command("borda")
	for i in 2600:
		if page.sim.over:
			break
		page._process(0.1)
	check(page.sim.over, "it comes to an end")
	page._show_end()
	await frames(2)
	page.find_child("Home", true, false).pressed.emit()
	await frames(3)
	check(not is_instance_valid(hud.raid_page) and gs.city["units"] == fleet, "nobody is lost in an exercise")
	# A fleet before a harbour calls from the strip and is led to its report.
	var to := strong_town()
	gs.send_blockade(to["island"], to["spot"], {"kalyon": 15, "bastarda": 10}, true)
	arrive()
	await frames(3)
	hud._refresh_siege()
	check(hud.siege_strip.visible and hud._siege_words.text.contains("Donanma"), "the strip calls the admiral")
	hud.siege_strip.pressed.emit()
	await frames(4)
	page = hud.raid_page
	check(is_instance_valid(page) and page.name == "DenizPage", "and leads to the ships")
	page._on_start()
	check(gs.missions[0].get("akin_begun", false), "from here there is no way back")
	for i in 2600:
		if page.sim.over:
			break
		page._process(0.1)
	check(page.sim.over and not page.report.is_empty() and gs.missions[0]["phase"] == "station", "the harbour is shut")
	page._leave()
	await frames(3)
	hud.dialog.open_report(gs.reports[0]["id"])
	await frames(3)
	check(hud.dialog.visible, "the report opens")
	game.queue_free()
	await frames(2)
