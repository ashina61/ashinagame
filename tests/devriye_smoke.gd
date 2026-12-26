extends SceneTree
## Deniz devriyesi (core/devriye.gd): who is out there, the battle, the prize, the rank with its
## ships, the hours until the next sails, a battle broken off, the pages.

var errors := 0
var gs: Node

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", what)

func _test() -> void:
	gs = root.get_node("GameState")
	gs.save_path = "user://test_devriye.json"
	_rules()
	await _screen()
	print("DEVRIYE_SMOKE_OK" if errors == 0 else "DEVRIYE_SMOKE_FAILED: %d" % errors)
	quit(mini(errors, 1))

func fresh() -> void:
	gs.clock_offset = 0.0
	gs.new_game()
	gs.plots["slot_01"]["level"] = 12
	gs.plots["slot_04"] = {"building": "tersane", "level": 6}
	gs.city["units"] = {"kalyon": 12, "kadirga": 10}
	gs._memo.clear()

func play(d: RefCounted) -> void:
	d.start()
	while not d.over and d.ticks < 6000:
		d.step()

func _rules() -> void:
	fresh()
	var c: RefCounted = gs.patrol
	check(c.open() and c.wait_left() == 0, "a town with a yard sees them")
	check(c.level(0) < c.level(1) and c.level(1) < c.level(2), "from weak to strong")
	check(gs._force(c.force(0)) < gs._force(c.force(2)), "the far fleet is the stronger one")
	check(range(3).map(c.name_of).size() == 3 and c.name_of(0) != c.name_of(1) and c.name_of(1) != c.name_of(2), "three names")
	check(c.check(1, {}) != "" and c.check(1, {"kalyon": 40}) != "" and c.start(1, {"yeniceri": 1}) == null, "only ships that are there")
	var before := float(gs.resources["akce"])
	var d: RefCounted = c.start(1, {"kalyon": 12, "kadirga": 10})
	check(d != null and "ships" in d and d.town.is_empty() and d.foe_name == c.name_of(1), "out on the open sea")
	c.begin()
	play(d)
	check(d.victory(), "our galleons win")
	var r: Dictionary = c.finish(d)
	check(r["won"] and r["mode"] == "devriye" and gs.reports[0] == r and gs.report_title(r).contains("yenildi") if gs.has_method("report_title") else r["won"], "a report")
	check(float(gs.resources["akce"]) > before and not r["loot"].is_empty(), "the prize is ours")
	check(int(c.data["points"]) == 2 and c.wait_left() > 7 * 3600, "two points, and the horizon is empty")
	check(c.start(1, {"kalyon": 1}) == null, "nobody to fight")
	# The save keeps it; the next sails come up.
	gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
	check(int(c.data["points"]) == 2 and c.wait_left() > 7 * 3600, "saved")
	gs.clock_offset += 8 * 3600.0 + 5.0
	gs.advance()
	check(c.wait_left() == 0 and gs.news.any(func(n): return String(n.get("text", "")).contains("yelken")), "new sails, and somebody says so")
	# A rank brings ships, once.
	c.data["points"] = 5
	var had := int(gs.city["units"].get("cektiri", 0))
	gs.city["units"]["kalyon"] = 30
	d = c.start(0, {"kalyon": 20})
	c.begin()
	play(d)
	r = c.finish(d)
	var taken := int(d.result().get("captured", {}).get("cektiri", 0))
	check(c.rank() == 1 and int(gs.city["units"].get("cektiri", 0)) == had + 2 + taken, "the rank gives two boats")
	# Beaten: ships are lost, no points.
	gs.clock_offset += 9 * 3600.0
	gs.advance()
	gs.city["units"] = {"cektiri": 2}
	d = c.start(2, {"cektiri": 2})
	c.begin()
	play(d)
	r = c.finish(d)
	check(not r["won"] and r["loot"].is_empty() and int(c.data["points"]) == 6, "nothing for the beaten")
	# The game was closed in the middle: the Serasker fought on.
	gs.clock_offset += 9 * 3600.0
	gs.advance()
	gs.city["units"] = {"kalyon": 20}
	d = c.start(1, {"kalyon": 20})
	c.begin()
	c._live = false
	var n: int = gs.reports.size()
	gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
	gs.advance()
	check(c.data["open"].is_empty() and gs.reports.size() == n + 1 and c.wait_left() > 0, "a battle broken off is fought to the end")
	c.read({"points": "x", "open": 3, "wave": -4})
	check(c.data["open"].is_empty() and c.data["wave"] == 0, "a spoilt save does no harm")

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
	hud.dialog.open_patrol()
	await frames(3)
	check(hud.dialog.find_child("Horizon", true, false) != null and hud.dialog.find_child("Doors", true, false) != null, "the horizon stands behind the campaigns' door")
	for i in 3:
		check(hud.dialog.find_child("Foe_%d" % i, true, false) != null, "fleet %d" % i)
	hud.dialog.find_child("Foe_1", true, false).pressed.emit()
	await frames(3)
	var go: Button = hud.dialog.find_child("Attack", true, false)
	check(go != null and go.disabled, "nobody chosen yet")
	hud.dialog._raid_counts["kalyon"] = 12
	hud.dialog.patrol_wanted.emit(1, {"kalyon": 12}, "")
	await frames(5)
	var page: Control = hud.raid_page
	check(is_instance_valid(page) and page.name == "DenizPage", "out to sea")
	page._on_start()
	check(gs.patrol.data["open"].get("begun", false), "from here there is no way back")
	for i in 2600:
		if page.sim.over:
			break
		page._process(0.1)
	check(page.sim.over and page.report.get("mode", "") == "devriye", "fought to the end")
	page._leave()
	await frames(4)
	check(hud.dialog.visible and hud.dialog.find_child("Horizon", true, false) != null and hud.dialog.find_child("Foe_0", true, false) == null, "back to an empty horizon")
	hud.dialog.open_report(gs.reports[0]["id"])
	await frames(3)
	check(hud.dialog.visible, "the report opens")
	game.queue_free()
	await frames(2)
