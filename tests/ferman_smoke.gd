extends SceneTree
## The orders of Cihan Serdarı (core/ferman.gd): who may give them, one honour for one man, blows and
## their mercy, what they do, how the governors take them, a foreign Serdar, the fall of the Taht, the
## save, the pages; the server has the same numbers.
## Run: godot --headless -s tests/ferman_smoke.gd

var bad := 0
const DAY := 86400.0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL: ", what)

func _initialize() -> void:
	_run.call_deferred()

func _to(gs: Node, t: float) -> void:
	gs.clock_offset += t - gs.now()
	gs.advance()

func _run() -> void:
	root.size = Vector2i(720, 1280)
	var gs := root.get_node("GameState")
	var gd := root.get_node("GameData")
	var al := root.get_node("Alliance")
	al.force_local = true
	gs.save_path = "user://ferman_smoke.json"
	gs.new_game()
	al._local()
	var f = gs.forts
	var o = gs.fermans
	gs.stats["shield_off"] = 1

	# The rules, and the same ones on the server.
	check(o.ids("honour").size() == 6 and o.ids("blow").size() == 3, "six and three")
	var words: GDScript = load("res://scripts/ui/state_page.gd")
	for id in o.ids():
		var key: String = o.def(id)["effects"].keys()[0]
		check((float(o.def(id)["effects"][key]) > 0.0) == ((key in words.LOWER) == (o.def(id)["kind"] == "blow")), "%s helps or harms as it says" % id)
	var sql := FileAccess.get_file_as_string("res://supabase/migrations/0023_fermans.sql")
	check(sql.contains("in ('%s')" % "', '".join(o.ids())), "the server knows them")
	check(sql.contains("p_order in ('%s')" % "', '".join(o.ids("blow"))), "and the blows")
	for key in ["honour_days", "blow_days", "spared_days", "again_hours"]:
		check(sql.contains("\"%s\": %d" % [key, int(o.rules[key])]), "%s on the server" % key)
	check(sql.contains("_fort_week() < %d" % int(f.rules["kinds"]["taht"]["week"])), "the week of the Taht")

	var a: Dictionary = gs.alliance["alliances"][0]
	var b: Dictionary = gs.alliance["alliances"][1]
	for m in a["members"]:
		m["rank"] = "uye"
	a["members"].append({"id": "me", "rank": "lider"})
	gs.alliance["mine"] = a["id"]
	var find := func(of: String, n := 0) -> Dictionary: return o.people().filter(func(p): return p["of"] == of and p["id"] != "me")[n]
	var self_: Dictionary = o.people().filter(func(p): return p["id"] == "me")[0]
	check(self_["ours"] and self_["name"] == gs.profile["name"], "the player is one of them")
	check(o.serdar().is_empty() and not o.can() and await o.give("mimar", self_) != "", "nobody rules")

	# We hold the Taht.
	f._take("taht", a["id"], gs.now())
	check(o.can() and o.serdar()["name"] == gs.profile["name"], "we are the Serdar")
	var before: int = gs.build_time("ambar", 5)
	check(await o.give("mimar", self_) == "" and o.on("me") == ["mimar"], "one for himself")
	check(gs.build_time("ambar", 5) < before and gs.bonus("build_time_pct") <= -10.0, "it builds faster")
	check(await o.give("aga", self_) != "", "only one for one man")
	check(await o.give("mimar", find.call(a["id"])) != "" and o.rest("mimar") > 23 * 3600, "it rests for a day")
	check(await o.give("aga", find.call(a["id"])) == "" and o.weight(a["id"]) > 1.0, "one of ours")
	check(await o.give("harac", find.call(a["id"], 1)) != "", "never our own people")
	var foe: Dictionary = find.call(b["id"])
	check(await o.give("harac", foe) == "" and o.mood(b["id"]) == -1 and o.weight(b["id"]) < 1.0, "a rival is struck")
	check(await o.give("yol", foe) != "", "once is enough")
	check(await o.take("harac") == "" and o.given("harac").is_empty() and o.mood(b["id"]) == 0, "forgiven")
	check(o.rest("harac") > 0 and await o.give("yol", foe) != "", "still in peace")
	check(await o.give("derya", find.call(b["id"], 1)) == "" and o.mood(b["id"]) == 1, "an honour for a stranger")

	# A grudge: whom the Serdar struck comes for his hisar, whom he honoured stays away.
	var hisars: Array = gd.strongholds("hisar")
	f.data["holds"] = {}
	f._take("taht", a["id"], gs.now())
	for id in hisars.slice(0, 7):
		f._take(id, a["id"] if id == hisars[0] else "nobody_%s" % id, gs.now())
		f.hold(id)["safe"] = 0.0
	f._take(hisars[7], "nobody", gs.now())
	f.hold(hisars[7])["safe"] = 0.0
	o.data["given"].erase("derya")
	b["hearth"] = {"island": hisars[0], "stock": {}, "week": 0.0, "log": []}.merged(b.get("hearth", {}), false)
	o._write("harac", foe, gs.now())
	check(f._aim(b["id"], "hisar", gs.now()) == hisars[0], "the struck come for us")
	o.data["given"].erase("harac")
	o._write("derya", foe, gs.now())
	check(f._aim(b["id"], "hisar", gs.now()) != hisars[0], "the honoured do not")
	f.data["holds"] = {}
	f._take("taht", a["id"], gs.now())

	# Saved and read; an older save has none.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	check(gs.from_dict(saved) and o.on("me") == ["mimar"] and gs.bonus("build_time_pct") <= -10.0, "kept")
	a = gs.alliance["alliances"].filter(func(x): return x["id"] == gs.alliance["mine"])[0]
	b = gs.alliance["alliances"].filter(func(x): return x["id"] == b["id"])[0]

	# It runs out.
	_to(gs, gs.now() + 7 * DAY + 60.0)
	check(o.on("me").is_empty() and o.rest("mimar") == 0, "a week is over")

	# Pages while we rule.
	f.data["holds"] = {}
	f._take("taht", a["id"], gs.now())
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var d = main.ui_hud.dialog
	d.open_forts()
	await process_frame
	d.find_child("Serdar", true, false).find_child("Orders", true, false).pressed.emit()
	await process_frame
	check(d.find_child("Grid_honour", true, false).get_child_count() == 6 and d.find_child("Grid_blow", true, false).get_child_count() == 3, "the board")
	d.find_child("Order_molla", true, false).pressed.emit()
	await process_frame
	var give: Button = d.find_child("Person_me", true, false).find_child("Give", true, false)
	check(not give.disabled, "somebody to choose")
	give.pressed.emit()
	await process_frame
	check("molla" in o.on("me") and d.find_child("Grid_honour", true, false) != null, "given on the page")
	d.find_child("Order_molla", true, false).pressed.emit()
	await process_frame
	d.find_child("Take", true, false).pressed.emit()
	await process_frame
	check(o.on("me").is_empty() and d.find_child("Give", true, false) == null, "taken back, and it rests")
	d.close()

	# The Taht falls: a stranger's Serdar gives his at midnight, ours are void.
	await o.give("usta", o.people().filter(func(p): return p["of"] == b["id"])[0])
	f._take("taht", b["id"], gs.now())
	gs.advance()
	_to(gs, gs.now() + 60.0)
	check(o.given("usta").is_empty() and not o.can() and o.serdar()["alliance"]["id"] == b["id"], "void")
	var hit := 0
	var kind := 0
	for i in 60:
		f._own("taht")["by"] = b["id"]
		f._own(hisars[1])["by"] = gs.alliance["alliances"][2]["id"]
		_to(gs, gs.now() + DAY)
		if not o.on("me", "blow").is_empty():
			hit += 1
		kind += o.ids("honour").filter(func(id): return o.given(id).get("of", "") == b["id"]).size()
	check(kind > 100, "his own people carry the honours: %d" % kind)
	check(hit > 0 and hit <= 20, "the player is struck now and then: %d days of 60" % hit)
	d.open_forts("ferman")
	await process_frame
	check(d.find_child("Give", true, false) == null, "only to look at")
	d.close()
	gs.delete_save()
	print("ferman_smoke: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(1 if bad > 0 else 0)
