extends SceneTree
## The ornaments of the feasts: sold in their feast only, bought once with Tuğra, looked at before,
## put up and taken down, kept in the save, and standing in the town and in the camp of a raid.
## Run: godot --headless -s tests/ornament_smoke.gd

var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + what)

func frames(n := 3) -> void:
	for i in n:
		await process_frame

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var data: Dictionary = root.get_node("GameData").ornaments
	var season: GDScript = load("res://scripts/core/season.gd")
	gs.save_path = "user://ornament_smoke.json"
	gs.new_game()

	# Every ornament has its feast, its price, its pictures; the server sells the same.
	var sql := FileAccess.get_file_as_string("res://supabase/migrations/0015_ornaments.sql")
	for o in data["list"]:
		if o.has("won"):
			check(not gs.SHOP.has("sus_" + o["id"]) and not sql.contains("sus_" + o["id"]) and gs.buy("sus_" + o["id"]) != "", o["id"] + " is never sold")
			continue
		check(not season.def(o["season"]).is_empty() and gs.SHOP.has(o["item"]) and o["item"] == "sus_" + o["id"], o["id"] + " feast and price")
		check(ResourceLoader.exists("res://assets/ui/etkinlik/%s.webp" % o["id"]), o["id"] + " picture")
	for s in season.list():
		check(sql.contains("('%s', %d)" % [s["id"], int(s["tugra"])]), "prize of %s on the server" % s["id"])
	var chest: Dictionary = data["chest"]
	check(sql.contains("gift int := %d;" % int(chest["tugra"])) and sql.contains("gift := gift + %d;" % int(chest["instead"])) \
		and sql.contains("interval '%d days'" % int(chest["berat_days"])), "the chest on the server is the chest on the page")
	check(season._find(Time.get_unix_time_from_datetime_string("2027-05-29T12:00:00")).get("id", "") == "fetih", "the Fetih in its days")

	# Sold only in its feast, once.
	gs.profile["tugra"] = 200
	check(gs.buy("sus_kis") != "" and gs.tugra() == 200, "not sold outside the feast")
	gs.wear_ornament("kis")
	check(gs.ornament() == "", "not worn unowned")
	season.fixed = "kis"
	check(gs.buy("sus_fetih") != "", "another feast's")
	check(gs.buy("sus_kis") == "" and gs.tugra() == 120 and gs.owns_ornament("kis") and gs.ornament() == "kis", "bought and put up")
	check(gs.buy("sus_kis") != "" and gs.tugra() == 120, "not sold twice")
	season.fixed = ""

	# Kept in the save; a made-up one is dropped.
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	saved["profile"]["ornaments"].append("yok")
	check(gs.from_dict(saved) and gs.profile["ornaments"] == ["kis"] and gs.ornament() == "kis", "kept in the save")
	saved["profile"]["ornaments"] = []
	check(gs.from_dict(saved) and gs.ornament() == "", "not worn when not owned")

	# In the town.
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(6)
	var town: Node2D = game.city_map.get_node("CityOrnament")
	var night: Node2D = game.city_map.night
	check(town.kind == "" and town._parts.is_empty(), "a plain town")
	gs.give_ornament("kis")
	await frames()
	check(town.kind == "kis" and town._parts.size() == town.SCENES["kis"].size() and town.lamps.size() > 20, "the fair stands")
	check(night._feast_air.kind == "kar", "snow in any season")
	gs.give_ornament("fetih")
	await frames(12)
	check(town.kind == "fetih" and town._band.size() > 5 and night._feast_air.kind == "", "the pavilion instead, the snow gone")
	var Camp: GDScript = load("res://scripts/ui/akin_camp.gd")
	check(Camp.mine() == "altin", "gold in the camp")
	gs.wear_ornament("")
	await frames()
	check(town.kind == "" and town._parts.is_empty() and Camp.mine() == "al" and gs.owns_ornament("fetih"), "taken down, still owned")

	# The page: a look first, then two taps.
	gs.profile["ornaments"] = []
	gs.profile["tugra"] = 100
	season.fixed = "fetih"
	var d: Control = game.ui_hud.dialog
	d.open_tasks("festival")
	await frames()
	check(d.body.find_child("FeastChest", true, false).find_child("BuyChest", true, false).disabled, "the chest is locked")
	check(d.body.find_child("Buy_sus_kis", true, false) == null and d.body.find_child("Try_kis", true, false) != null, "the winter one can only be looked at")
	d.body.find_child("Try_fetih", true, false).pressed.emit()
	await frames()
	check(gs.ornament() == "fetih" and not gs.owns_ornament("fetih") and not d.visible, "a look")
	check(gs.to_dict()["profile"]["ornament"] == "", "a look is not saved")
	game.ui_hud.get_node("TryBar").find_child("Back", true, false).pressed.emit()
	await frames()
	check(gs.ornament() == "" and d.visible and not game.ui_hud.has_node("TryBar"), "and back")
	d.body.find_child("Buy_sus_fetih", true, false).pressed.emit()
	await frames()
	check(gs.tugra() == 100, "the first tap only asks")
	d.body.find_child("Buy_sus_fetih", true, false).pressed.emit()
	await frames()
	check(gs.tugra() == 20 and gs.ornament() == "fetih", "the second buys")
	d.body.find_child("Wear_fetih", true, false).pressed.emit()
	await frames()
	check(gs.ornament() == "", "taken down from the page")
	season.fixed = ""
	gs.delete_save()
	print("ornament_smoke: %s" % ("PASS" if failures == 0 else "%d failures" % failures))
	quit(failures)
