extends SceneTree
## Luxury economy: Kahvehane serves coffee, Medrese experiments eat çini,
## güherçile in soldiers, luxury costs and their discount buildings.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://test_luxury.json"
	gs.clock_offset = 0.0
	gs.new_game()

	# Coffee serving.
	check(gs.coffee_max() == 0 and not gs.set_coffee(1), "no Kahvehane, no coffee")
	gs.plots["slot_03"] = {"building": "kahvehane", "level": 5}
	check(gs.set_coffee(3) and gs.coffee_step() == 3, "serve at step 3")
	check(not gs.set_coffee(6), "not above the Kahvehane's level")
	check(gs.coffee_use(1) < gs.coffee_use(3) and gs.coffee_use(3) < gs.coffee_use(5), "higher steps drink more")
	gs.resources["kahve"] = 0.0
	var dry: float = gs.happiness()
	check(not gs.coffee_serving(), "empty stores, no serving")
	gs.resources["kahve"] = 100.0
	check(gs.coffee_serving() and is_equal_approx(gs.happiness(), dry + 60.0), "three steps cheer +60")
	var use: float = gs.coffee_use_per_hour()
	check(gs.rate_per_hour("kahve") < 0.0, "coffee falls without a coffee site")
	gs.last_tick -= 3600.0
	gs.advance()
	check(absf(gs.resources["kahve"] - (100.0 - use)) < 0.5, "an hour drinks its share")
	gs.last_tick -= 3600.0 * 20.0
	gs.advance()
	check(gs.resources["kahve"] == 0.0, "stores never go below zero")
	check(not gs.coffee_serving() and gs.coffee_happiness() == 0.0, "serving stops when coffee runs out")
	gs.plots["slot_05"] = {"building": "kilerhane", "level": 10}
	check(gs.coffee_save_pct() == 10.0 and gs.coffee_use(3) < use, "Kilerhane saves coffee")

	# The Vezir asks for coffee.
	var ikram := {}
	for q in gd.quests:
		if q["id"] == "q_ikram":
			ikram = q
	gs.resources["kahve"] = 0.0
	check(gs.quest_progress(ikram)[0] == 0, "no cups, no quest")
	gs.resources["kahve"] = 20.0
	check(gs.quest_progress(ikram)[0] == 1, "serving counts for the quest")

	# Save keeps the step.
	gs.resources["kahve"] = 50.0
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	gs.new_game()
	check(gs.from_dict(saved) and gs.coffee_step() == 3, "coffee step saved")

	# Medrese experiment.
	gs.new_game()
	check(not gs.can_experiment(), "needs a Medrese")
	gs.plots["slot_02"] = {"building": "medrese", "level": 3}
	gs.resources["cini"] = 1000.0
	var cost: int = gs.experiment_cost()["cini"]
	var ilim: float = gs.ilim
	check(gs.run_experiment(), "experiment done")
	check(gs.resources["cini"] == 1000.0 - cost and gs.ilim == ilim + gs.experiment_gain(), "çini becomes ilim")
	gs.plots["slot_06"] = {"building": "nakkashane", "level": 10}
	check(gs.experiment_cost()["cini"] < cost, "Nakkaşhane lowers the çini cost")
	gs.resources["cini"] = 0.0
	check(not gs.run_experiment(), "no çini, no experiment")

	# Luxury in costs.
	gs.new_game()
	check(gd.build_cost("palace", 2).get("kahve", 0) == 0, "low Saray needs no coffee")
	check(gd.build_cost("palace", 3).get("kahve", 0) > 0, "Saray 3 needs coffee")
	check(gd.build_cost("palace", 7).get("guherchile", 0) > 0, "Saray 7 needs güherçile")
	check(gd.build_cost("cami", 1).get("cini", 0) > 0, "Cami needs çini")
	check(int(gd.unit("yeniceri")["cost"].get("guherchile", 0)) > 0, "Yeniçeri needs güherçile")
	check(int(gd.unit("cerrah")["cost"].get("cini", 0)) > 0, "Cerrah needs çini")
	var sulfur: int = gs.unit_cost("yeniceri", 10)["guherchile"]
	gs.plots["slot_07"] = {"building": "fisekhane", "level": 20}
	check(gs.unit_cost("yeniceri", 10)["guherchile"] < sulfur, "Fişekhane saves güherçile on soldiers")
	check(gs.next_level_cost("slot_07", "fisekhane").has("kereste"), "Fişekhane can grow")
	for b in ["nakkashane", "fisekhane", "kilerhane"]:
		check(gd.building_texture(b, 1) != null, "art: " + b)

	# Kahvehane screen.
	gs.new_game()
	gs.plots["slot_03"] = {"building": "kahvehane", "level": 4}
	gs.resources["kahve"] = 200.0
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	var dialog: Control = hud.dialog
	dialog.open_kahvehane()
	await process_frame
	check(dialog.body.find_child("Coffee_4", true, false) != null and dialog.body.find_child("Coffee_5", true, false) == null, "one button per step")
	dialog.body.find_child("Coffee_2", true, false).pressed.emit()
	await process_frame
	check(gs.coffee_step() == 2, "step chosen on screen")
	check(dialog._live_labels["coffee_state"].text.contains("Memnuniyet +40"), "screen shows the cheer")
	await process_frame
	check(root.get_visible_rect().encloses(dialog.card.get_global_rect()), "fits on a phone")
	dialog.open_divan()
	await process_frame
	check(dialog.body.find_child("Stat_kahve", true, false).text.contains("+40"), "Divan shows the coffee")

	gs.delete_save()
	print("Luxury: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
