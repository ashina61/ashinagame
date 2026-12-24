extends SceneTree
## Moving troops and warships between own cities, the spy-mission screens and the living town.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://test_deploy.json"
	gs.clock_offset = 0.0
	gs.new_game()
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	gs.new_game()
	var hud: Control = game.get_node("UI/UiHud")
	var life: Node2D = game.get_node_or_null("CityMap/CityLife")
	check(life != null and life._walkers.size() >= 6 and life._streets.size() > 5, "townsfolk walk the streets")
	var dialog: Control = hud.dialog

	# A second city on another island.
	var island_id := ""
	var spot := ""
	for isl in gd.island_ids():
		var data: Dictionary = gd.island_data(isl)
		if isl == gs.city["island"]:
			continue
		for s in data["spots"]:
			if gs.neighbor_at(isl, s["id"]).is_empty():
				island_id = isl
				spot = s["id"]
				break
		if spot != "":
			break
	check(spot != "", "found a free spot")
	var colony: Dictionary = gs._make_city("Test Sancağı", island_id, spot)
	gs.cities.append(colony)

	var home: Dictionary = gs.units_home()
	home["azap"] = 30
	home["kadirga"] = 2
	gs.ships = 1
	check(gs.check_deploy(0, {"azap": 5}) == gs.Mission.BAD_TARGET, "cannot deploy to the same city")
	check(gs.check_deploy(1, {}) == gs.Mission.NO_TROOPS, "something must be sent")
	check(gs.check_deploy(1, {"azap": 31}) == gs.Mission.NOT_ENOUGH, "not more than at home")
	check(gs.check_deploy(1, {"kadirga": 1}) == gs.Mission.NOT_ENOUGH, "warships go in the fleet list")
	check(gs.check_deploy(1, {}, {"kadirga": 2}) == gs.Mission.OK, "warships sail on their own")
	gs.ships = 0
	check(gs.check_deploy(1, {"azap": 5}) == gs.Mission.NO_SHIPS, "soldiers need şaykas")
	gs.ships = 1
	check(gs.send_deploy(1, {"azap": 20}, {"kadirga": 2}) == gs.Mission.OK, "deployment sent")
	check(gs.unit_count("azap") == 10 and gs.unit_count("kadirga") == 0, "units left home")
	var m: Dictionary = gs.missions[0]
	check(m["kind"] == "deploy" and m["to"] == colony["id"], "mission to the colony")
	gs.clock_offset += float(m["arrive"]) - gs.now() + 1.0
	gs.advance()
	check(int(gs.cities[1]["units"].get("azap", 0)) == 20 and int(gs.cities[1]["units"].get("kadirga", 0)) == 2, "units joined the colony")
	if not gs.missions.is_empty():
		gs.clock_offset += float(gs.missions[0]["back"]) - gs.now() + 1.0
		gs.advance()
	check(gs.missions.is_empty() and gs.ships_free() == 1, "şayka came home empty")
	check(gs.unit_count("azap") == 10, "nothing came back")

	# Deploy screen from the city list.
	dialog.open_cities()
	await process_frame
	var send: Button = dialog.body.get_node("City_1").find_child("Deploy", true, false)
	check(send != null, "city list offers sending troops")
	send.pressed.emit()
	await process_frame
	check(dialog._mode == "deploy" and dialog.body.find_child("DeployGo", true, false) != null, "deploy screen opens")
	check(dialog.body.find_child("Send_azap", true, false) != null, "sliders for units at home")

	# Spy missions in the diplomacy screen.
	var target := {}
	for n in gd.island_data(gs.city["island"])["neighbors"]:
		target = n
		break
	gs.spies.append({"id": "s_ui", "from": gs.city["id"], "island": gs.city["island"], "spot": target["spot"],
		"since": gs.now(), "task": "", "task_end": 0.0, "chance": 0.0})
	gs.resources["akce"] = 1000.0
	dialog.open_diplomacy(gs.city["island"], target["spot"])
	await process_frame
	var task: Button = dialog.body.find_child("Task_garnizon", true, false)
	check(task != null and not task.disabled, "planted spy offers tasks")
	task.pressed.emit()
	await process_frame
	await process_frame
	check(gs.spies[0]["task"] == "garnizon", "task started from the screen")
	check(dialog.body.find_child("Recall", true, false).disabled, "busy spy cannot be recalled")
	check(dialog.body.find_child("Task_ambar", true, false).disabled, "one task at a time")

	# A page about a sancak closes when that sancak is gone.
	for mode in ["transport", "deploy"]:
		if gs.cities.size() < 2:
			gs.cities.append(gs._make_city("Kayıp Sancak", gs.cities[0]["island"], "spot_09"))
		gs.current = 0
		var last_city: int = gs.cities.size() - 1
		hud.dialog.call("open_" + mode, last_city)
		await process_frame
		check(hud.dialog.visible, mode + " page opens")
		gs.cities.pop_back()
		await process_frame
		await process_frame
		check(not hud.dialog.visible, mode + " page closes with its city")
	gs.delete_save()
	print("Deploy: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
