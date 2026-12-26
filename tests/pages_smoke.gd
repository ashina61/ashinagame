extends SceneTree
## The upright pages by their own buttons: buying, selling, training, forging,
## spying, piracy, study and the Berat, each one doing what it says.
## Run: godot --headless -s tests/pages_smoke.gd

var failures := 0
var d: Control

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)

func frames(n := 4) -> void:
	for i in n:
		await process_frame

## Presses the button `path` names, "Row/Button" looking for the row first.
func press(path: String) -> void:
	var at: Node = d.get_node_or_null("SancakPicker") if d.has_node("SancakPicker") else d.body
	for part in path.split("/"):
		at = at.find_child(part, true, false) if at else null
	if at == null or not (at as Button).is_visible_in_tree() or (at as Button).disabled:
		check(false, "button %s on %s" % [path, d._mode])
		return
	(at as Button).pressed.emit()
	await frames()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(600, 1332)
	var gs: Node = root.get_node("GameState")
	root.get_node("Alliance").force_local = true
	root.get_node("Vip").force_local = true
	gs.save_path = "user://pages_smoke.json"
	gs.new_game()
	var built := ["bedesten", "tophane", "iskele", "korsan_kalesi", "kervansaray", "hafiyehane", "kisla", "medrese"]
	for i in built.size():
		gs.plots["slot_%02d" % (i + 2)] = {"building": built[i], "level": 3}
	gs.plots["slot_23"] = {"building": "tersane", "level": 3}
	gs.population = 70.0
	gs.ilim = 640.0
	gs.pirate.points = 180
	gs.resources.merge({"akce": 20000.0, "kereste": 9000.0, "guherchile": 500.0, "kahve": 0.0}, true)
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames()
	d = game.get_node("UI/UiHud").dialog

	d.open_market()
	await frames()
	var gold: int = gs.amount("akce")
	await press("Buy")
	check(gs.amount("akce") < gold, "the market takes the price")
	gold = gs.amount("akce")
	await press("Sell")
	check(gs.amount("akce") > gold, "selling pays")
	d.open_iskele()
	await frames()
	await press("BuyShip")
	check(gs.ships == 1, "a şayka bought")
	d.open_tophane()
	await frames()
	await press("attack_azap")
	check(not gs.forge_job.is_empty(), "the forge works")

	d.open_army("hafiyehane")
	await frames()
	await press("Unit_hafiye/Train")
	check(not gs.training_in("hafiyehane").is_empty(), "a spy in training")
	d.open_army("kisla")
	await frames()
	await press("Unit_azap/Train")
	check(gs.training_in("kisla").get("unit", "") == "azap", "soldiers in training")
	d.open_army("tersane")
	await frames()
	await press("Pick_kadirga")
	await press("Unit_kadirga/Train")
	check(gs.training_in("tersane").get("unit", "") == "kadirga", "a galley on the slip")
	gs.spies.append({"id": "agent", "from": gs.city.id, "island": "zeytinli", "spot": "spot_05", "task": "", "since": gs.now(), "task_end": 0.0, "chance": 0.0})
	d.open_diplomacy("zeytinli", "spot_05")
	await frames()
	await press("Task_garnizon")
	check(gs.spies[0].task == "garnizon", "the spy sets to work")

	d.open_pirate()
	await frames()
	await press("Crew_5")
	check(not gs.pirate.get("convert", {}).is_empty(), "crew hired for points")

	d.open_medrese()
	await frames()
	await press("Research")
	check(gs.researched.size() == 1 and gs.ilim < 640.0, "a study paid for")

	d.open_settings("crest")
	await frames()
	await press("PickSign")
	await press("Emblem_lale")
	await press("Pick_renk")
	await press("Flag_1")
	await press("Done")
	check(gs.profile.emblem == "lale" and int(gs.profile.flag) == 1, "arma and colour")
	gs.profile.tugra = 100
	d.open_vip("berat")
	await frames()
	await press("Buy_berat_7")
	check(not gs.berat_active(), "the first tap only asks")
	await press("Buy_berat_7")
	check(gs.berat_active() and gs.tugra() < 100, "the second tap buys")

	# An occupying army is called home only after a second tap.
	gs._launch("transport", "zeytinli", "spot_05", {"kereste": 3}, 1, "")
	var m: Dictionary = gs.missions[0]
	m.phase = "station"
	m.kind = "occupy"
	m.units = {"azap": 10}
	m.station_at = gs.now()
	d.open_missions()
	await frames()
	await press("Recall")
	check(m.phase == "station", "recall asks first")
	await press("Recall")
	check(m.phase == "back", "the army comes home")
	gs.missions.clear()
	for win in [true, false]:
		var battle: Dictionary = gs.Battle.fight({"azap": 100 if win else 2}, {"azap": 2 if win else 100})
		var report: Dictionary = gs._new_report("raid", gs.now(), {"from": "Payitaht", "target": "Kayalar", "won": battle.won, "land": battle, "sea": {}, "loot": {}})
		gs.reports.push_front(report)
		d.open_report(report.id)
		await frames()
		check(d.title_label.text.begins_with("Zafer" if win else "Yenilgi"), "the report names the outcome")

	gs.delete_save()
	print("pages_smoke: %s" % ("PASS" if failures == 0 else "%d failures" % failures))
	quit(failures)
