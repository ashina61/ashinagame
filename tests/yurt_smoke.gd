extends SceneTree
## The home of an alliance: declaring it, its külliye, the purse, the week's share, reserved places,
## the whole yurt and the page.

var bad := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL: ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(720, 1280)
	var gs := root.get_node("GameState")
	var gd := root.get_node("GameData")
	var al := root.get_node("Alliance")
	al.force_local = true
	gs.new_game()
	al._local()
	var y = gs.yurt
	check(y.home() == "" and y.bonus("travel_pct") == 0.0, "nothing without an alliance")
	check(await y.give("akce", 100) != "", "no purse without an alliance")
	# The governors' alliances have homes of their own.
	var all: Dictionary = y.all()
	check(all.size() >= 3, "sample alliances have yurts: %d" % all.size())
	for island in all:
		var a: Dictionary = al._find(all[island]["id"])
		check(island != gd.home_island() and y.living(a, island) >= 3, "%s lives together" % a["tag"])
		check(y.reserved(island), "its places are kept")
		var spot: String = gs.settle.free_spots(island)[0] if not gs.settle.free_spots(island).is_empty() else ""
		if spot != "":
			check(gs.settle.check(island, spot) == gs.Mission.RESERVED, "a stranger cannot settle in a yurt")
	check(gs.settle.places(3).all(func(p): return not all.has(p["island"])), "places on offer are not reserved")

	# Our own alliance.
	var home: String = gd.home_island()
	var s: Dictionary = gs.alliance
	var own := {"id": "p1", "tag": "BIZ", "name": "Bizimkiler", "about": "", "announcement": "", "open": true, "members": [{"id": "me", "rank": "lider"}]}
	s["alliances"].append(own)
	s["mine"] = "p1"
	check(y.check_declare(home) != "", "one man is no yurt")
	var folk := []
	for n in gd.island_data(home)["neighbors"]:
		if not n["owner"] in folk:
			folk.append(n["owner"])
	for a in s["alliances"]:
		if a["id"] != "p1":
			a["members"] = a["members"].filter(func(m): return not m.get("name", "") in folk)
	for who in folk.slice(0, 2):
		own["members"].append({"id": "ai:" + who, "name": who, "rank": "uye", "score": 30})
	check(y.candidates()[0]["island"] == home and y.candidates()[0]["members"] == 3, "home comes first")
	check(await y.declare(home) == "", "declared")
	check(y.home() == home and not y.reserved(home) and y.on(home)["ours"], "ours now")
	check(y.stage(y.ours()) == 1 and y.check_declare(home) != "", "tents first, and not twice")

	# The purse.
	gs.advance()
	gs.resources["akce"] = 60000.0
	var before: int = y.stock("akce")
	check(await al.give_treasury(20000) == "" and y.stock("akce") == before + 20000, "the treasury goes into the purse")
	check(int(al.tasks()["list"][0]["mine"]) == 20000, "and fills the week's goal")
	check(await y.give("mermer", 99999999) != "" and await y.give("akce", 0) != "", "only what there is")
	check(y.ours()["log"][0]["way"] == 1, "the book knows")
	var h: Dictionary = y.ours()
	for res in y.GOODS:
		h["stock"][res] = 0.0
	check(y.check_begin("kosk") != "", "an empty purse builds nothing")
	for res in y.GOODS:
		h["stock"][res] = 40000.0
	own["members"][0]["rank"] = "uye"
	check(y.check_begin("kosk") == y.NOT_YOU and await y.prepare("hekim") == y.NOT_YOU, "members have no key")
	own["members"][0]["office"] = "kethuda"
	check(y.check_begin("kosk") == "", "the Kethüda has")
	own["members"][0].erase("office")
	own["members"][0]["rank"] = "lider"
	check(await y.begin("kosk") == "" and y.check_begin("medrese") != "", "one house at a time")
	check(int(h["stock"]["kereste"]) == 20000, "paid from the purse")
	check(y.bonus("travel_pct") == 0.0, "nothing before it stands")
	gs.clock_offset += 3.0 * 86400.0 + 5.0
	gs.advance()
	check(y.level(h, "kosk") == 1 and h["now"].is_empty(), "the house stands after three days")
	check(y.bonus("travel_pct") == -3.0, "ships are faster")
	check(y.reach(h, "hisar_1") == 0.5, "half as much far away")
	check(gs.news.any(func(n): return "Kaptan Köşkü" in n["text"]), "news of it")
	check(int(h["stock"]["kahve"]) > 40000 or int(h["stock"]["mermer"]) > 40000, "governors give too")
	h["works"]["kervansaray"] = 2
	check(al._capacity(own) == 3 + 6, "more places for members")
	h["works"] = {"kosk": 3, "medrese": 3, "kisla": 3, "kervansaray": 3}
	check(y.stage(h) == 3, "the great külliye")

	# War preparations.
	h["stock"]["akce"] = 50000.0
	check(await y.prepare("hekim") == "" and await y.prepare("hekim") != "", "prepared once")
	check(float(gs.battle_bonus()["_bonus"]["mercy_pct"]) == 20.0, "the army knows")
	var Battle = load("res://scripts/core/battle.gd")
	var plain: Dictionary = Battle.ledger({"azap": 100}, {"azap": 50})
	var cared: Dictionary = Battle.ledger({"azap": 100}, {"azap": 50}, gs.battle_bonus())
	check(int(cared["end"]["azap"]) == int(plain["end"]["azap"]) + 10, "a fifth of the fallen come back")
	gs.clock_offset += 86400.0 + 5.0
	gs.advance()
	check(y.bonus("mercy_pct") == 0.0, "for a day")

	# Help for the sacked, once a week.
	var wood: float = gs.cities[0]["resources"]["kereste"]
	check(not y.mend(0, gs.now()).is_empty() and gs.cities[0]["resources"]["kereste"] > wood, "goods to mend the town")
	check(y.mend(0, gs.now()).is_empty(), "once a week")

	# The week's share.
	al._note_deed("hazine", 3000)
	gs.resources["akce"] = 0.0
	h["stock"]["akce"] = 100000.0
	h["week"] = 30000.0
	gs.clock_offset += gs.week_left() + 10.0
	gs.advance()
	check(gs.news.any(func(n): return "haftanın payı" in n["text"]), "the share came")
	check(h["log"].any(func(l): return String(l["what"]).begins_with("Haftanın payı")), "and stands in the book")

	# A whole yurt.
	check(not y.whole(own) and not y.strangers(own, home).is_empty(), "strangers still live here")
	for who in y.strangers(own, home):
		own["members"].append({"id": "ai:" + who, "name": who, "rank": "uye", "score": 30})
	check(y.whole(own) and y.bonus("site_pct") >= 5.0, "all ours: a whole yurt")

	# Moving it is dear.
	var price: int = y.move_price()
	check(price == 100000 + 12 * 25000, "price of moving: %d" % price)

	# Saved and read again.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	gs.from_dict(kept)
	check(y.home() == home and y.level(y.ours(), "kosk") == 3, "kept in the save")

	# Joining a governor's alliance: göç leads to its yurt first.
	s = gs.alliance
	al._drop_me(al._find("p1"))
	var other: Dictionary = {}
	for a in s["alliances"]:
		if a["id"] != "p1" and a.get("hearth", {}).get("island", "") != "":
			other = a
			break
	other["members"].append({"id": "me", "rank": "uye"})
	s["mine"] = other["id"]
	check(gs.goc.goals()[0]["island"] == other["hearth"]["island"] and gs.goc.goals()[0]["yurt"], "the yurt is the first goal")

	# Pages and the map.
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var d = main.ui_hud.dialog
	for tab in ["kulliye", "kasa", "defter"]:
		d.open_yurt(tab)
		await process_frame
		check(d.visible and d.body.get_child_count() > 1, "page " + tab)
	d.open_yurt()
	await process_frame
	check(d.find_child("Work_kosk", true, false) != null, "the houses are listed")
	check(d.find_child("Begin", true, false) == null, "no button for who has no key")
	main.show_island(other["hearth"]["island"])
	await process_frame
	check(not main.island_map.element("kulliye").is_empty(), "the külliye stands on the island")
	d.close()
	main.island_map.select("kulliye")
	await process_frame
	check(d.visible and d._mode == "yurt", "a tap opens its page")
	main.show_island(home)
	await process_frame
	check(main.island_map.element("kulliye").is_empty() == y.on(home).is_empty(), "only on a yurt")
	print("yurt_smoke: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(1 if bad > 0 else 0)
