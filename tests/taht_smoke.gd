extends SceneTree
## The season of the strongholds (core/hisar.gd): glory by night and by conquest, the Taht that decides
## it, prizes, title, ornament and book, everything free again, the march from a hisar to the Taht, the
## pages; the server counts with the same numbers.
## Run: godot --headless -s tests/taht_smoke.gd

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
	gs.save_path = "user://taht_smoke.json"
	gs.new_game()
	al._local()
	var f = gs.forts
	var rules: Dictionary = f.rules["season"]
	gs.stats["shield_off"] = 1
	gs.stats["raids_won"] = 1

	# The same numbers on the server.
	var sql := FileAccess.get_file_as_string("res://supabase/migrations/0022_season.sql")
	for of in f.KINDS:
		check(sql.contains("'{\"night\": %d, \"take\": %d}'" % [int(rules["night"][of]), int(rules["take"][of])]), "glory of %s on the server" % of)
	check(sql.contains("array[%s]" % ", ".join(rules["prizes"].map(func(n): return str(int(n))))), "prizes on the server")
	check(sql.contains("'[\"%s\"]'" % rules["ornament"]) and gs.ornament_def(rules["ornament"]).has("won"), "the ornament")

	var a: Dictionary = gs.alliance["alliances"][0]
	var b: Dictionary = gs.alliance["alliances"][1]
	for m in a["members"]:
		m["rank"] = "uye"
	a["members"].append({"id": "me", "rank": "lider"})
	gs.alliance["mine"] = a["id"]
	check(f.number() == 1 and f.table().is_empty() and f.past().is_empty() and f.title() == "" and not f.unseen(), "a clean slate")

	# Glory.
	var hisars: Array = gd.strongholds("hisar")
	f._take(hisars[0], a["id"], gs.now())
	f._take(hisars[1], b["id"], gs.now())
	f._take("karakol_1", b["id"], gs.now())
	check(f.fame(a["id"]) == 20 and f.fame(b["id"]) == 25 and f.table() == [b["id"], a["id"]], "taking")
	var night: float = floorf((gs.now() + 3 * 3600.0) / DAY + 1.0) * DAY - 3 * 3600.0
	_to(gs, night + 60.0)
	check(f.fame(a["id"]) == 24 and f.fame(b["id"]) == 30, "one night: %s" % f.data["fame"])
	check(f.season_end(gs.now()) == f.week_start(int(f.data["week0"]) + 12), "when it ends")

	# The eighth week: our men wait in the hisar and go on to the Taht.
	_to(gs, float(f.evening("taht", gs.now())["open"]) - 3600.0)
	f.data["holds"] = {}
	f._take(hisars[0], a["id"], gs.now())
	check(f.camps().is_empty() and f.check_march(hisars[0]) != "", "nobody there")
	f.hold(hisars[0])["men"] = {gs.cities[0]["id"]: {"yeniceri": 500, "topcu": 20}}
	check(f.camps() == [hisars[0]] and f.march_seconds(hisars[0]) < f.way_seconds("taht"), "it is nearer from there")
	check(f.check_march(hisars[0]) == "" and await f.march(hisars[0]) == "", "they set out: %s" % f.check_march(hisars[0]))
	var m: Dictionary = gs.missions.back()
	check(m["kind"] == "fort" and m["island"] == "taht" and int(m["units"]["yeniceri"]) == 500 and f.men(hisars[0]) == 0, "all of them")
	_to(gs, float(m["arrive"]) + 1.0)
	check(m["phase"] == "siege", "they stand before the Taht")
	_to(gs, float(f.evening("taht", gs.now())["open"]) + 60.0)
	check(f.ready(m), "the akın can be led")
	f._take("taht", a["id"], gs.now())
	check(f.crowned() == a["id"] and f.title() == rules["title"] and gs.realm.title() == rules["title"] and f.table()[0] == a["id"], "its lord is the Serdar")
	_to(gs, gs.now() + 3 * DAY)
	check(gs.unit_count("yeniceri") > 0 and gs.missions.filter(func(x): return x["kind"] == "fort").is_empty(), "they came home")

	# The end.
	f.data["fame"][b["id"]] = 9999
	var end: float = f.season_end(gs.now())
	_to(gs, end - 7200.0)
	f._own("taht")["by"] = a["id"]
	f._own(hisars[0])["by"] = a["id"]
	f._own(hisars[0])["men"] = {gs.cities[0]["id"]: {"azap": 77}}
	f._own(hisars[0])["chest"] = {"kereste": 500.0}
	a["hearth"]["stock"] = {"akce": 50.0}
	a["hearth"]["fed"] = gs.now()   # no daily gift of the governors within these two hours
	var azap: int = gs.unit_count("azap")
	var level: int = gs.building_level("divan") if gs.has_method("building_level") else 0
	_to(gs, end + 60.0)
	check(f.number() == 2 and f.week(gs.now()) == 1 and f.held(a["id"]).is_empty() and f.held(b["id"]).is_empty() and f.data["fame"].is_empty(), "all free again")
	var one: Dictionary = f.past()[0]
	check(one["no"] == 1 and one["taht"] and one["top"][0]["id"] == a["id"] and one["place"] == 1 and one["led"] and one["lord"] == gs.profile["name"], "the book: %s" % one)
	var stock: Dictionary = a["hearth"]["stock"]
	check(float(stock["akce"]) >= 50.0 + int(rules["prizes"][0]) and float(stock["akce"]) < 1000.0 + int(rules["prizes"][0]) and float(stock["kereste"]) >= 500.0, "prize and chest: %s" % stock)
	check(gs.owns_ornament("serdar") and gs.ornament() == "serdar" and f.title() == rules["title"], "ornament, and Serdar until the next")
	check(level == 0 or gs.building_level("divan") == level, "towns stay")
	_to(gs, gs.now() + DAY)
	check(gs.unit_count("azap") >= azap + 77, "the guards are home")
	check(f.unseen(), "to be shown")

	# Saved and read; one from before the season too.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	check(gs.from_dict(saved) and f.number() == 2 and f.past().size() == 1 and f.unseen(), "kept")
	for key in ["number", "fame", "past", "told"]:
		saved["forts"].erase(key)
	check(gs.from_dict(saved) and f.number() == 1 and f.past().is_empty() and f.fame(a["id"]) == 0, "an older save")
	f.data["past"] = [one]
	f.data["number"] = 2

	# Pages.
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var d = main.ui_hud.dialog
	d.open_forts()
	await process_frame
	check(d.find_child("SeasonCard", true, false) != null and d.find_child("Weeks", true, false) != null, "the season on the page")
	d.find_child("Season", true, false).pressed.emit()
	await process_frame
	check(d.find_child("Ended", true, false) != null and d.find_child("Book", true, false) != null and d.find_child("Fame", true, false) != null, "its page")
	check(not f.unseen(), "shown once")
	d.find_child("WearPrize", true, false).pressed.emit()
	await process_frame
	check(gs.ornament() in ["", "serdar"], "put up or taken down")
	f._take(hisars[0], gs.alliance["mine"], gs.now())
	f.hold(hisars[0])["men"] = {gs.cities[0]["id"]: {"azap": 10}}
	d.open_forts("taht")
	await process_frame
	check(d.find_child("Throne", true, false) != null and d.find_child("March_" + hisars[0], true, false) != null, "the Taht's page")
	d.close()

	# Years away: only counted, never stuck.
	var no: int = f.number()
	_to(gs, gs.now() + 400 * DAY)
	check(f.number() > no and f.past().size() <= int(rules["book"]), "after a year")
	gs.delete_save()
	print("taht_smoke: %s" % ("OK" if bad == 0 else "%d FAILED" % bad))
	quit(1 if bad > 0 else 0)
