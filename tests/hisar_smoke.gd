extends SceneTree
## The strongholds of the sea (core/hisar.gd): the calendar, an akın on one, taking it, its power,
## keep, garrison, toll and chest, the straits, the other alliances and the page.

var bad := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL: ", what)

func _initialize() -> void:
	_run.call_deferred()

## Winds the clock to a moment in one go.
func _to(gs: Node, t: float) -> void:
	gs.clock_offset += t - gs.now()
	gs.advance()

func _run() -> void:
	root.size = Vector2i(720, 1280)
	var gs := root.get_node("GameState")
	var gd := root.get_node("GameData")
	var al := root.get_node("Alliance")
	al.force_local = true
	gs.new_game()
	al._local()
	var f = gs.forts
	var DAY := 86400.0
	check(f.week(gs.now()) == 1 and f.week(gs.now() + 7 * DAY) == 2 and f.week(gs.now() + 84 * DAY) == 1, "twelve weeks")
	var start: float = f.week_start(int(f.data["week0"]))
	var e: Dictionary = f.evening("karakol", gs.now())
	check(is_equal_approx(e["open"], start + 7 * DAY + 2 * DAY + 18 * 3600.0), "karakols from the second week, on Wednesday at six")
	check(f.when(e["open"]) == "Çarşamba 18:00" and f.when(f.evening("hisar", gs.now())["open"]) == "Cumartesi 18:00", "said so")
	check(is_equal_approx(f.evening("hisar", gs.now())["open"], start + 26 * DAY + 18 * 3600.0), "hisars from the fourth, on Saturday")
	check(is_equal_approx(f.evening("taht", gs.now())["open"], start + 55 * DAY + 18 * 3600.0), "the Taht in the eighth, on Sunday")
	check(f.check("karakol_1", {"azap": 1}).contains("ittifak"), "not for one man alone")

	# Into an alliance, as its leader, with an army.
	var a: Dictionary = gs.alliance["alliances"][0]
	for m in a["members"]:
		m["rank"] = "uye"
	a["members"].append({"id": "me", "rank": "lider"})
	gs.alliance["mine"] = a["id"]
	gs.stats["shield_off"] = 1
	gs.stats["raids_won"] = 1
	gs.ships = 60
	var army := {"yeniceri": 300, "azap": 100, "topcu": 20}
	gs.cities[0]["units"] = {"yeniceri": 1200, "azap": 800, "topcu": 60}
	var goal: String = gd.strongholds("karakol")[0]
	for id in gd.strongholds("karakol"):
		if gd.island_distance(gs.city["island"], id) < gd.island_distance(gs.city["island"], goal):
			goal = id
	check(f.check(goal, army).begins_with("Savaş akşamı"), "too early to march")
	check(f.check_goal(goal) == "" and await f.set_goal(goal) == "" and f.goal("karakol") == goal, "the leader shows the goal")
	check(f.force(goal).size() > 2 and f.wall(goal) == 5, "somebody is on its walls")
	_to(gs, float(e["open"]) - 6 * 3600.0)
	gs.cities[0]["units"] = {"yeniceri": 1200, "azap": 800, "topcu": 60}
	check(f.check(goal, army) == "" and f.check(goal, {"azap": 99999}) != "" and f.check(goal, {}) != "", "six hours before: %s" % f.check(goal, army))
	check(f.send(goal, army) == "" and gs.unit_count("yeniceri") == 900, "they march")
	var m: Dictionary = gs.missions[-1]
	_to(gs, float(m["arrive"]) + 1.0)
	check(m["phase"] == "siege" and not gs.akin_waits(m["id"]) and gs.open_akin(m["id"]) == null, "they camp and wait for the horn")
	_to(gs, float(e["open"]) + 60.0)
	check(f.fighting("karakol") and gs.akin_waits(m["id"]) and gs.akin_waiting()["id"] == m["id"], "the horn sounds")
	var sim: RefCounted = gs.open_akin(m["id"])
	check(sim != null and sim.town.get("name", "") == gd.island_brief(goal)["name"], "the akın is on the stronghold")
	# Nobody comes to lead: the Serasker does at the end, and our people were there too.
	f.rules["kinds"]["karakol"]["strength"] = 9000      # nobody else fells it tonight
	var whole: float = f.strength(goal)
	_to(gs, float(e["close"]) + 60.0)
	check(gs.reports.any(func(r): return r.get("mode", "") == "hisar" and r["island"] == goal and int(r["points"]) > 0), "a report")
	check(f.strength(goal) < whole or f.by(goal) != "", "it wore down")
	check(m["phase"] == "back" or not m in gs.missions, "and home again")
	_to(gs, float(m["back"]) + 5.0)
	check(gs.unit_count("yeniceri") > 900, "the living are home")

	# Taking it.
	f.rules["kinds"]["karakol"]["strength"] = 400
	if f.by(goal) != "" :
		f._own(goal)["by"] = ""
	f._own(goal).merge({"safe": 0.0, "hits": {}, "str": 0.1}, true)
	for id in f.held(a["id"], "karakol"):
		f._own(id)["by"] = ""
	check(f._hit(goal, a["id"], 400, gs.now()) and f.ours(goal), "it falls to us")
	check(f.bonus("site_pct") == 4.0 and gs.bonus("site_pct") >= 4.0, "its power")
	check(f.closed(goal) != "" and float(f.hold(goal)["safe"]) > gs.now() + 2.9 * DAY, "three days of peace")
	check(f.closed(gd.strongholds("taht")[0]).contains("Büyük Hisar"), "the Taht only from a hisar")

	# Soldiers in it, and home again.
	check(f.send(goal, {"azap": 50}, "guard") == "", "guards go")
	_to(gs, float(gs.missions[-1]["arrive"]) + 1.0)
	check(f.men(goal) == 50, "they stand on the walls")
	f.recall(goal)
	check(f.men(goal) == 0 and gs.missions.any(func(x): return x["kind"] == "fort" and x["phase"] == "back" and int(x["units"].get("azap", 0)) == 50), "called back")

	# The keep, paid on Monday or not.
	var h: Dictionary = f.hold(goal)
	var purse: Dictionary = gs.yurt.ours()
	purse["stock"]["akce"] = 500000.0
	var bill: int = f.keep_of(a["id"])
	check(bill == 4000, "the keep of one karakol: %d" % bill)
	f._pay_keep(gs.now())
	check(int(purse["stock"]["akce"]) == 500000 - bill and int(h["worn"]) == 0, "paid from the purse")
	purse["stock"]["akce"] = 0.0
	f._pay_keep(gs.now())
	check(int(h["worn"]) == 1 and f.bonus("site_pct") == 2.0 and float(h["str"]) <= 0.75, "unpaid: it falls apart")
	h["worn"] = 0

	# A hisar and its strait.
	var hisar: String = gd.strongholds("hisar")[0]
	f._take(hisar, a["id"], gs.now())
	check(f.ours(hisar) and f.held(a["id"]).size() == 2 and f.keep_of(a["id"]) == roundi(4000 * 1.5) + roundi(15000 * 1.5), "more places, dearer keep")
	check(f.closed(gd.strongholds("hisar")[1]) != "", "one hisar at most")
	h = f.hold(hisar)
	var traffic: Dictionary = f.traffic(hisar)
	check(int(traffic["akce"]) == 1200, "tolls of a day: %s" % traffic)
	var other: String = gs.alliance["alliances"][1]["id"]
	check(await f.order(hisar, 10, [other], []) == "" and int(h["toll"]) == 10 and int(f.traffic(hisar)["akce"]) < 1800, "the leader's orders")
	h["chest"] = {"akce": 900.0}
	var stock: float = purse["stock"]["akce"]
	f._watch(floorf(gs.now() / DAY) * DAY + 21 * 3600.0)
	check(h["chest"].is_empty() and float(purse["stock"]["akce"]) > stock + 900, "at midnight the chest goes into the purse")
	# Our own ships are faster past it.
	var here := Vector2(gd.island_grid(hisar))
	var ends := []
	for x in gd.world_ids() if gd.has_method("world_ids") else gd._chart.keys():
		if gd.island_kind(x) == "" and Vector2(gd.island_grid(x)).distance_to(here) > 6.0 and Vector2(gd.island_grid(x)).distance_to(here) < 14.0:
			ends.append(x)
	var from := ""
	var to := ""
	for x in ends:
		for z in ends:
			if from == "" and f.strait(x, z).get("id", "") == hisar:
				from = x
				to = z
	check(from != "", "somebody's way leads past it")
	check(f.strait(from, to)["ours"] and f.factor(from, to, false) == 0.85 and f.ways(f.strait(from, to), true).is_empty(), "free and faster for us")
	f._own(hisar).merge({"by": other, "toll": 8, "friends": [], "shut": [], "chest": {}}, true)
	var s: Dictionary = f.strait(from, to)
	check(not s["ours"] and f.ways(s, false).size() == 3 and f.ways(s, true).size() == 2, "a stranger's strait: pay, go round, steal by")
	check(f.factor(from, to, false) == 1.0 and is_equal_approx(f.factor(from, to, true), 1.2), "war fleets are slowed")
	var voyage := func(kind: String, wish: String) -> Dictionary:
		f.choice = wish
		var v := {"kind": kind, "from": gs.city["id"], "island": to, "spot": "", "cargo": {"kereste": 1000}, "depart": 0.0, "load": 100, "arrive": 1100.0, "back": 2100.0}
		f.sail(v, from, gs.now())
		return v
	var v: Dictionary = voyage.call("transport", "pay")
	check(int(v["cargo"]["kereste"]) == 920 and int(h["chest"]["kereste"]) == 80 and v["arrive"] == 1100.0, "the toll goes into the chest")
	f.landed(v, gs.now())
	check("vergi" in gs.news[0]["text"] or gs.news.any(func(n): return "vergi ödendi" in n["text"]), "and is told")
	v = voyage.call("transport", "round")
	check(int(v["cargo"]["kereste"]) == 1000 and v["arrive"] == 1350.0 and v["back"] == 2600.0, "going round takes longer")
	var caught := 0
	for i in 300:
		caught += 1 if int(voyage.call("transport", "sneak")["cargo"]["kereste"]) == 850 else 0
	check(caught > 60 and caught < 150, "stealing by is a gamble: %d" % caught)
	h["shut"] = [a["id"]]
	v = voyage.call("transport", "pay")
	check(v["arrive"] == 1350.0 and f.ways(f.strait(from, to), false).size() == 1, "a shut strait leaves the way round")
	h["shut"] = []
	v = voyage.call("raid", "")
	check(v["arrive"] == 1300.0 and v["warned"] == hisar, "a fleet that passes is seen")
	# Who takes the hisar takes the chest.
	h["chest"] = {"mermer": 700.0}
	f._take(hisar, a["id"], gs.now())
	check(int(f.hold(hisar)["chest"]["mermer"]) == 700, "the chest is the victor's")

	# Saved and read again.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	gs.from_dict(kept)
	check(f.ours(hisar) and f.ours(goal) and f.goal("karakol") == "", "kept in the save")
	a = gs.alliance["alliances"][0]

	# Leaving the alliance: the men come home.
	f._own(goal)["men"] = {gs.city["id"]: {"azap": 7}}
	al._drop_me(a)
	gs.alliance["mine"] = ""
	check(f.bonus("site_pct") == 0.0, "no more power")
	f._watch(gs.now())
	check(f.hold(goal)["men"].is_empty(), "nor men in it")

	# Months go by: the others fight over them too.
	var t0 := Time.get_ticks_msec()
	_to(gs, gs.now() + 70 * DAY)
	print("70 days: %d ms" % (Time.get_ticks_msec() - t0))
	var karakols := 0
	for x in gd.strongholds("karakol"):
		karakols += 1 if f.by(x) != "" else 0
	print("held: %d karakol, %d hisar" % [karakols, gd.strongholds("hisar").filter(func(x): return f.by(x) != "").size()])
	check(karakols >= 3 and karakols <= 10, "the alliances hold some")
	for who in gs.alliance["alliances"]:
		check(f.held(who["id"], "karakol").size() <= 2 and f.held(who["id"], "hisar").size() <= 1, "nobody has more than he may")

	# Pages and the map.
	a["members"].append({"id": "me", "rank": "lider"})
	gs.alliance["mine"] = a["id"]
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var d = main.ui_hud.dialog
	for job in [["", ""], [goal, ""], [goal, "raid"], [hisar, ""], ["taht", ""]]:
		d.open_forts(job[0], job[1])
		await process_frame
		check(d.visible and d.body.get_child_count() > 1, "page %s" % [job])
	if not f.ours(hisar):
		f._take(hisar, a["id"], gs.now())
	d.open_forts(hisar)
	await process_frame
	check(d.find_child("SetToll", true, false) != null and d.find_child("Guard", true, false) != null, "the lord of a strait gives orders")
	d.open_alliance()
	await process_frame
	check(d.find_child("GoForts", true, false) != null, "the alliance page leads there")
	d.close()
	main.show_view("world", true)
	main.world_map.select(goal)
	await process_frame
	check(main.ui_hud.upgrade_btn.text == "Hisara bak" and not main.ui_hud.upgrade_btn.disabled, "the map leads there")
	print("hisar_smoke: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(1 if bad > 0 else 0)
