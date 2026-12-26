extends SceneTree
## Faults the review of 0.76 found, played through as they were reported: a torn save that took the
## place of its good spare, a "sure?" that outlived its page, its town or its list, and a suggestion
## to sail with ships that cannot sail.

var bad := 0
var gs: Node

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL: ", what)

func _initialize() -> void:
	_run.call_deferred()

func frames(n := 3) -> void:
	for i in n:
		await process_frame

func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)

func _run() -> void:
	gs = root.get_node("GameState")
	gs.save_path = "user://test_onay.json"
	root.get_node("Alliance").force_local = true
	gs.clock_offset = 0.0
	_torn()
	_sails()
	_gift_words()
	root.size = Vector2i(600, 1332)
	gs.new_game()
	gs.set_tutor(-1)
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(4)
	var d: Control = game.get_node("UI/UiHud").dialog
	d.close()
	await _two_towns(d, game.get_node("UI/UiHud"))
	await _letters(d)
	await _pages(d)
	game.queue_free()
	await frames()
	gs.delete_save()
	print("onay_smoke: %d error(s)" % bad)
	quit(1 if bad else 0)

# --- The save ----------------------------------------------------------------------------------

func _torn() -> void:
	gs.delete_save()
	gs.new_game()
	var divan: String = gs.plot_with("divan")
	gs.plots[divan]["level"] = 8
	gs.plots["slot_03"] = {"building": "ambar", "level": 7}
	gs.resources["kereste"] = 777.0
	gs.save_game()
	var text := _text(gs.save_path)
	check(gs.seal_fits(text) and JSON.parse_string(text) is Dictionary, "the save carries its fingerprint and is still plain JSON")
	check(not gs.seal_fits(text.replace("777", "778")), "one changed number shows")
	var good: Dictionary = JSON.parse_string(text)
	check(gs.whole(good), "a new save is whole")
	var broken := {}
	for what in ["divan empty", "divan gone", "ambar empty", "unknown building", "town on an unknown island"]:
		var b: Dictionary = good.duplicate(true)
		var plots: Dictionary = b["cities"][0]["plots"]
		match what:
			"divan empty": plots[divan] = {}
			"divan gone": plots.erase(divan)
			"ambar empty": plots["slot_03"] = {}
			"unknown building": plots["slot_03"]["building"] = "uydurma"
			"town on an unknown island":
				b["cities"].append(b["cities"][0].duplicate(true))
				b["cities"][1]["id"] = "city_9"
				b["cities"][1]["island"] = "yok_boyle_ada"
		broken[what] = b
	for old in [false, true]:   # with the fingerprint, and as the versions before wrote it
		for what in broken:
			var b: Dictionary = broken[what].duplicate(true)
			var whole := good.duplicate(true)
			if old:
				b.erase("muhur")
				whole.erase("muhur")
			var spare := JSON.stringify(whole) if old else text
			_write(gs.save_path + gs.SPARE, spare)
			_write(gs.save_path, JSON.stringify(b))
			gs.new_game()
			check(gs.load_game() and gs.building_level("divan", 0) == 8 and gs.building_level("ambar", 0) == 7 and gs.cities.size() == 1 and gs.amount("kereste") >= 777, "%s: the spare is opened (old %s)" % [what, old])
			check(_text(gs.save_path + gs.SPARE) == spare, "%s: and stays as it was (old %s)" % [what, old])
			check(_text(gs.save_path + ".bozuk") == JSON.stringify(b), "%s: the torn file is kept aside (old %s)" % [what, old])
	# No whole copy anywhere: what can be read is better than a new game.
	gs.delete_save()
	_write(gs.save_path, JSON.stringify(broken["divan empty"]))
	gs.new_game()
	check(gs.load_game() and gs.building_level("ambar", 0) == 7 and gs.building_level("divan", 0) >= 1, "alone, it is read for what is left of it")
	check(FileAccess.file_exists(gs.save_path + ".bozuk") and gs.news.any(func(n): return "hasar" in n["text"]), "it is kept and the player is told")
	gs.save_game()
	check(gs.whole(JSON.parse_string(_text(gs.save_path + gs.SPARE))), "from then on the spare is whole")
	# A torn save never becomes a spare, however old the spare is.
	gs.delete_save()

# --- The suggestions ------------------------------------------------------------------------------

func _tip_ids() -> Array:
	return load("res://scripts/core/kesif.gd")._tips(gs).filter(func(t): return t["id"] in ["gemi", "devriye"])

func _sails() -> void:
	gs.new_game()
	gs.set_tutor(-1)
	gs.plots["slot_05"] = {"building": "tersane", "level": 6}
	check(_tip_ids().map(func(t): return t["id"]) == ["gemi"], "a dockyard without a ship: the first ship")
	gs.city["training"].append({"unit": "kadirga", "count": 1, "start": gs.now(), "finish": gs.now() + 900.0})
	check(_tip_ids().is_empty(), "on the slips: neither the first ship nor the horizon")
	gs.city["training"].clear()
	gs.cities.append(gs._make_city("Bursa", "zeytinli", "spot_10"))
	gs.cities[1]["units"]["kadirga"] = 1
	var t: Dictionary = _tip_ids()[0]
	check(t["id"] == "devriye" and t["city"] == 1 and "Bursa" in t["text"], "in another town: that town is named: %s" % t)
	gs.switch_city(1)
	check(gs.patrol.check(0, {"kadirga": 1}) == "" and not "Bursa" in _tip_ids()[0]["text"], "there it can sail")
	gs.cities[1]["units"]["kadirga"] = 0
	check(_tip_ids().is_empty() or _tip_ids()[0]["id"] == "gemi", "no ship left: nothing about the horizon")
	gs.cities[1]["units"]["kadirga"] = 1
	gs.realm.data["rest_since"] = gs.now()
	check(gs.realm.resting() and _tip_ids().is_empty(), "nobody is sent to sea while he rests")

func _gift_words() -> void:
	gs.new_game()
	gs.set_tutor(-1)
	gs.quest_step = root.get_node("GameData").quests.map(func(q): return q["id"]).find("q_kese")
	var bag := {"plot": "slot_02", "res": "kereste", "amount": 5}
	var box := {"plot": "slot_03", "res": gs.CHEST, "amount": 0}
	var K = load("res://scripts/core/kesif.gd")
	for x in [[[bag], "1 kese binaların"], [[box], "1 sandık binaların"], [[box, bag], "1 kese ve 1 sandık"], [[bag, bag, bag, box], "3 kese ve 1 sandık"]]:
		gs.city["gifts"] = x[0]
		check(gs.quest_hint(gs.current_quest()).begins_with(x[1]), "%s: %s" % [x[1], gs.quest_hint(gs.current_quest())])
	gs.city["gifts"] = [box, bag]
	check(K.gift_plot(gs) == "slot_02", "the bag is shown before the chest")
	gs.city["gifts"] = []

# --- What asks twice ---------------------------------------------------------------------------------

func _two_towns(d: Control, hud: Control) -> void:
	gs.new_game()
	gs.set_tutor(-1)
	gs.profile["tugra"] = 100
	gs.cities.append(gs._make_city("Bursa", "zeytinli", "spot_10"))
	for i in 2:
		gs.cities[i]["plots"]["slot_02"] = {"building": "medrese", "level": 2}
		gs.cities[i]["queue"] = [{"plot": "slot_02", "building": "medrese", "target_level": 3, "start": gs.now() - 50.0, "finish": gs.now() + [550.0, 1550.0][i], "cost": {}}]
	d.open_medrese()
	await frames()
	var finish := func() -> Button: return d.find_child("Finish", true, false)
	finish.call().pressed.emit()
	await frames()
	check(gs.tugra() == 100 and "Emin misin" in finish.call().text, "asked in the first town")
	d.close()
	gs.switch_city(1)
	await create_timer(0.6).timeout
	d.open_medrese()
	await frames()
	check(not "Emin misin" in finish.call().text, "the second town was not asked yet: " + finish.call().text)
	finish.call().pressed.emit()
	await create_timer(0.6).timeout
	check(gs.tugra() == 100 and gs.level_of("slot_02") == 2, "its first tap spends nothing")
	d.close()
	d.open_medrese()
	await frames()
	finish.call().pressed.emit()
	await create_timer(0.6).timeout
	check(gs.tugra() == 100, "closed and opened again it asks again")
	finish.call().pressed.emit()
	await frames()
	check(gs.tugra() == 98 and gs.level_of("slot_02") == 3, "the second tap that is meant does it (%d)" % gs.tugra())
	# Dearer than what was agreed to: asked anew.
	var sure = load("res://scripts/ui/sure.gd").new()
	var job := {"plot": "slot_02", "building": "medrese", "target_level": 4, "start": gs.now() - 50.0, "finish": gs.now() + 550.0}
	check(not sure.finish(gs, job), "asked")
	job["finish"] = gs.now() + 5000.0
	await create_timer(0.6).timeout
	check(not sure.finish_asked(gs, job) and not sure.finish(gs, job), "the price rose: asked again")
	await create_timer(0.6).timeout
	check(sure.finish(gs, job), "and then it is meant")
	# Tearing down a level: the same plot of another town.
	for i in 2:
		gs.cities[i]["queue"] = []
	d._plot_id = "slot_02"
	d._works_armed = "slot_02"
	gs.switch_city(0)
	check(d._works_armed == "", "to tear down is asked in each town")

func _letters(d: Control) -> void:
	gs.reports.clear()
	for x in [["r1", "spy"], ["r2", "letter"]]:
		gs.reports.append({"id": x[0], "kind": x[1], "time": gs.now(), "read": false, "from": "Kerem Bey", "text": "Selam", "subject": "Selam", "city": "Bursa", "won": true, "owner": "Ali", "target": "Bursa", "title": "Selam"})
	var key := func() -> Button: return d.find_child("ClearAll", true, false)
	d.open_reports("spy")
	await frames()
	key.call().pressed.emit()
	await frames()
	check("Evet" in key.call().text and d.body.find_children("*", "Label", true, false).any(func(l): return l.text == "1 hafiye raporu silinsin mi?"), "it says what goes")
	d.close()
	d.open_reports("all")
	await frames()
	check(key.call().text == "Temizle", "opened anew nothing is armed: " + key.call().text)
	key.call().pressed.emit()
	await frames()
	check(gs.reports.size() == 2, "the first tap throws nothing away")
	gs.reports.push_front({"id": "r3", "kind": "letter", "time": gs.now(), "read": false, "from": "Ali", "text": "Yeni", "subject": "Yeni"})
	gs.reports_changed.emit()
	await frames()
	key.call().pressed.emit()
	await frames()
	check(gs.reports.size() == 1 and gs.reports[0]["id"] == "r3", "a letter that came in between stays (%d)" % gs.reports.size())
	d.close()

## Pages that used to run long, and the picture of a house by the water.
func _pages(d: Control) -> void:
	var data := root.get_node("GameData")
	var Scaffold = load("res://scripts/scaffold.gd")
	var quay := ""
	var land := ""
	for p in data.plots:
		if p["kind"] == "coast":
			quay = p["id"]
		elif p["kind"] == "land":
			land = p["id"]
	var job := {"plot": quay, "building": "ambar", "target_level": 5}
	check(data.straight_at(quay) and not data.straight_at(land) and not data.straight_at(""), "which plots stand straight")
	check("liman/" in Scaffold.picture_of({"plot": quay, "building": "ambar", "target_level": 1}, 0.5).atlas.resource_path, "the half built house by the quay is the straight one")
	check(not "liman/" in Scaffold.picture_of({"plot": land, "building": "ambar", "target_level": 1}, 0.5).atlas.resource_path, "the one on land is not")
	check("liman/" in d._upright._building_pic("ambar", int(job["target_level"]), quay).atlas.resource_path, "so is the finished one on its page")
	var most := 0
	d._branch = ""
	d.open_medrese()
	for b in data.branches:
		d._branch = b["id"]
		d._rebuild()
		await frames(2)
		var waiting: int = data.research_in_branch(b["id"]).filter(func(r): return d._research_rank(r) == 1).size()
		if waiting > d.WAITING:
			most += 1
			var more: Button = d.body.find_child("Waiting", true, false)
			check(more != null, "the long wait stands behind one line: " + b["id"])
			if more:
				more.pressed.emit()
				await frames(2)
				check(d.body.find_child("Waiting", true, false) == null, "and opens at a tap")
			d._waiting_open = false
	check(most > 0, "some branch has a long wait")
	d.open_medrese()
	check(data.research_in_branch(d._branch).any(func(r): return d._research_rank(r) == 0) or not data.branches.any(func(b): return data.research_in_branch(b["id"]).any(func(r): return d._research_rank(r) == 0)), "Medrese opens where something can be studied")
	gs.city["units"].clear()
	gs.city["units"]["yeniceri"] = 3
	d.open_tophane()
	await frames(2)
	check(d.body.find_child("Forge_yeniceri", true, false) != null and d.body.find_child("Forge_azap", true, false) == null, "Tophane shows the units he has first")
	d.body.find_child("OtherUnits", true, false).pressed.emit()
	await frames(2)
	check(d.body.find_child("Forge_azap", true, false) != null, "and the rest at a tap")
	d.close()
