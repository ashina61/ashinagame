extends SceneTree
## Governors of occupied towns, customs of a blockade, both at once, the rising, the visit.
var errors := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ", what)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://test_vali_%d.json" % OS.get_process_id()
	gs.clock_offset = 0.0
	gs.new_game()
	gs.plots["slot_01"] = {"building": "divan", "level": 9}
	gs.plots["slot_02"] = {"building": "ambar", "level": 9}
	gs.resources["akce"] = 50000.0
	gs.ships = 20
	gs.city["units"] = {"yeniceri": 400, "kadirga": 60, "topcu": 20}
	var isl: String = gs.city["island"]
	var n: Dictionary = gd.island_data(isl)["neighbors"][0]
	var spot: String = n["spot"]
	# The port first, then the town while the ships lie there.
	check(gs.send_blockade(isl, spot, {"kadirga": 20}) == gs.Mission.OK, "ships sail")
	gs.clock_offset += float(gs.missions[-1]["arrive"]) - gs.now() + 1.0
	gs.advance()
	var ships: Dictionary = gs.stationed_at(isl, spot, "blockade")
	check(not ships.is_empty(), "the port is shut")
	gs.clock_offset += 3600.0 * 6.0
	gs.advance()
	var got: Dictionary = gs.vali.gathered(ships, gs.now())
	check(int(got.get("akce", 0)) > 0 and int(got.get("kereste", 0)) > 0, "customs and goods come in (%s)" % got)
	check(gs.vali.room(ships) >= int(got.values().reduce(func(a, b): return a + b, 0)), "no more than the holds take")
	check(gs.check_raid(isl, spot, {"yeniceri": 100}, {}, "occupy") == gs.Mission.OK, "a blockaded town can be occupied")
	check(gs.send_raid(isl, spot, {"yeniceri": 200}, {}, "occupy") == gs.Mission.OK, "army sails")
	for i in 60:
		gs.clock_offset += 120.0
		gs.advance()
	var m: Dictionary = gs.stationed_at(isl, spot, "occupy")
	check(not m.is_empty(), "the town is ours")
	check(not gs.stationed_at(isl, spot, "blockade").is_empty() and gs.vali.both(m), "town and port together")
	check(gs.check_blockade(isl, spot, {"kadirga": 1}) == gs.Mission.BAD_TARGET, "no second blockade")
	check(gs.vali.holdings().size() == 2, "both are listed")
	# The governor.
	check(gs.vali.set_tax(m, "agir") != "", "no orders without a governor")
	var before: float = gs.vali.rate(m)["akce"]
	var purse: int = gs.amount("akce")
	check(gs.vali.post(m, "nobody") != "" and gs.vali.post(m, "defterdar") == "", "a governor is sent")
	check(gs.amount("akce") < purse, "his post costs akçe")
	check(gs.vali.rate(m)["akce"] > before, "the treasurer brings more")
	check(gs.vali.set_tax(m, "agir") == "" and gs.vali.set_order(m, "iltizam") == "", "tax and order")
	gs.clock_offset += 3600.0 * 2.0
	gs.advance()
	m = gs.stationed_at(isl, spot, "occupy")
	var rage: float = gs.vali.unrest(m, gs.now())
	check(rage > 20.0, "hard rule angers them (%.1f)" % rage)
	check(gs.vali.deed(m, "ekmek") == "" and gs.vali.unrest(m, gs.now()) < rage, "bread calms")
	check(gs.vali.deed(m, "ekmek") != "", "not twice at once")
	var men: int = gs.Battle.count(m["units"])
	check(gs.vali.deed(m, "asker") == "" and gs.Battle.count(m["units"]) > men, "recruits")
	# Kept in the save.
	gs.save_game()
	check(gs.load_game(), "loads")
	m = gs.stationed_at(isl, spot, "occupy")
	check(gs.vali.has(m) and m["vali"]["tax"] == "agir" and m["vali"]["order"] == "iltizam", "the save keeps the governor")
	# Sending home what was gathered.
	var stock: float = gs.resources["akce"]
	check(not gs.vali.collect(m).is_empty() and gs.resources["akce"] > stock, "collected")
	check(gs.vali.gathered(m, gs.now()).is_empty(), "and nothing is counted twice")
	# The visit.
	var Town: Script = load("res://scripts/town_view.gd")
	var town: Dictionary = Town.of_governor(isl, spot)
	check(town["plots"].size() >= 4 and town == Town.of_governor(isl, spot), "the same town every time")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main.visit(isl, spot)
	await process_frame
	check(Town.visiting() and main.visit_bar.visible and not main.ui_hud.visible, "we look at it")
	check(main.city_map.slot_by_id("slot_01").building_level == int(n["level"]), "his palace")
	check(main.city_map.siege._town == gs.ME and main.city_map.siege._port == gs.ME, "our tents and ships")
	main.go_back()
	await process_frame
	check(not Town.visiting() and main.ui_hud.visible and main.city_map.slot_by_id("slot_01").building_level == 9, "home again")
	main.ui_hud.dialog.open_governor(m["id"])
	await process_frame
	check(main.ui_hud.dialog.find_child("tax_agir", true, false) != null, "the governor's page")
	# Everything is done on the page itself.
	var d: Control = main.ui_hud.dialog
	d.find_child("tax_hafif", true, false).pressed.emit()
	check(m["vali"]["tax"] == "hafif", "a tap on the coins sets the tax")
	d.find_child("order_vakif", true, false).pressed.emit()
	await process_frame
	check(m["vali"]["order"] == "iltizam", "the medal only shows what it would do")
	d.find_child("SetOrder", true, false).pressed.emit()
	await process_frame
	check(m["vali"]["order"] == "vakif" and d.find_child("SetOrder", true, false) == null, "then it is set up")
	check(d.find_child("Do_ekmek", true, false).disabled and not d.find_child("Do_ambar", true, false).disabled, "an order just given has to wait")
	d.find_child("ChangeVali", true, false).pressed.emit()
	await process_frame
	d.find_child("Vali_kadi", true, false).pressed.emit()
	await process_frame
	d.find_child("Post_kadi", true, false).pressed.emit()
	await process_frame
	check(m["vali"]["who"] == "kadi" and d.find_child("Deeds", true, false) != null, "another man in office, and back to his page")
	main.ui_hud.dialog.open_cities()
	await process_frame
	check(main.ui_hud.dialog.find_child("Held_" + m["id"], true, false) != null, "listed with our cities")
	# A handful of men cannot hold an angry town.
	main.visit(isl, spot)
	m["units"] = {"azap": 2}
	m["vali"].merge({"who": "defterdar", "tax": "agir", "order": "iltizam"}, true)
	m["vali"]["unrest"] = 99.0
	m["vali"]["at"] = gs.now()
	gs.clock_offset += 3600.0 * 3.0
	gs.advance()
	check(gs.stationed_at(isl, spot, "occupy").is_empty(), "they rise and win")
	check(gs.reports.any(func(r): return r.get("mode", "") == "rising" and not r["won"]), "and a report tells it")
	await process_frame
	check(not Town.visiting(), "the visit ends with it")
	var bad: Dictionary = gs.vali.read({"who": "x"})
	check(bad.is_empty() and gs.vali.read({"who": "kadi", "tax": 3, "unrest": 900})["unrest"] == 100.0, "a spoiled save does no harm")
	main.queue_free()
	await process_frame
	gs.delete_save()
	print("vali_smoke errors=", errors)
	quit(1 if errors > 0 else 0)
