extends SceneTree
## The line at the Kışla with the Berat, clearing reports, what the next level brings,
## and picking an army on the upright raid page.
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
	gs.save_path = "user://test_line_%d.json" % OS.get_process_id()
	gs.clock_offset = 0.0
	gs.new_game()
	gs.plots["slot_05"] = {"building": "kisla", "level": 4}
	gs.plots["slot_06"] = {"building": "ambar", "level": 20}
	for res in ["kereste", "akce"]:
		gs.resources[res] = 9000.0
	gs.population = 300.0
	# Without the Berat one batch, with it more behind.
	check(gs.train("azap", 5) == gs.Army.OK, "a batch goes to drill")
	check(gs.train("azap", 5) == gs.Army.BUSY, "without the Berat nothing waits")
	gs.profile["berat_until"] = int(gs.now()) + 864000
	for i in gs.TRAIN_LINE:
		check(gs.train("azap", 2 + i) == gs.Army.OK, "batch %d waits" % (i + 1))
	check(gs.train("azap", 1) == gs.Army.BUSY, "the line has an end")
	var line: Array = gs.training_line("kisla")
	for i in range(1, line.size()):
		check(absf(float(line[i]["start"]) - float(line[i - 1]["finish"])) < 0.01, "batch %d begins when the one before ends" % i)
	var last := float(line[-1]["finish"])
	var length := float(line[2]["finish"]) - float(line[2]["start"])
	var people: float = gs.population
	check(gs.cancel_training("kisla", 2) and absf(float(gs.training_line("kisla")[-1]["finish"]) - (last - length)) < 0.5, "those behind move up")
	check(gs.population > people, "the people go home")
	check(not gs.cancel_training("kisla", 9), "no such batch")
	gs.profile["berat_until"] = 0
	gs.clock_offset += last - gs.now() + 5.0
	gs.advance()
	check(gs.training_line("kisla").is_empty() and int(gs.city["units"].get("azap", 0)) == 5 + 2 + 4 + 5, "the whole line is trained")
	# Reports.
	gs.reports.clear()
	for kind in ["letter", "letter", "spy", "raid", "defense"]:
		gs.reports.append({"id": "r%d" % gs.reports.size(), "kind": kind, "time": gs.now(), "read": false})
	check(gs.delete_report("r0") and not gs.delete_report("r0"), "one report is thrown away")
	check(gs.clear_reports("letter") == 1 and gs.reports.size() == 3, "only the letters go")
	check(gs.clear_reports() == 3 and gs.reports.is_empty(), "all go")
	# Every building has something to say about every next level, and no blanks.
	var next: GDScript = load("res://scripts/ui/next_level.gd")
	for id in gd.buildings:
		for level in range(1, int(gd.building(id).get("max_level", 20))):
			for one in next.lines(gs, id, level):
				check(String(one["text"]).length() > 5 and not "%s" in one["text"] and not "_" in one["text"], "%s %d: %s" % [id, level, one["text"]])
	check(next.lines(gs, "baruthane", 3).size() > 0, "Baruthane tells what its next level brings")
	check(next.lines(gs, "kisla", 20).size() >= 0, "the last level does not break it")
	# Picking an army.
	root.size = Vector2i(540, 1200)
	gs.city["units"] = {"azap": 60, "yeniceri": 12}
	gs.ships = 20
	var d: Control = load("res://scripts/ui/city_dialog.gd").new()
	root.add_child(d)
	await process_frame
	gs.profile["shield_until"] = 0.0
	d.open_raid(gs.city["island"], gd.island_data(gs.city["island"])["neighbors"][0]["spot"])
	await process_frame
	var row: Control = d.body.find_child("Send_azap", true, false)
	check(row != null, "a row for the Azap")
	if row:
		var number: LineEdit = row.find_child("Number", true, false)
		var slider: Slider = row.find_child("Count", true, false)
		number.text = "37"
		number.text_changed.emit("37")
		check(int(slider.value) == 37, "a typed number counts")
		number.text = "9999"
		number.text_changed.emit("9999")
		check(int(slider.value) == 60, "no more than there are")
	d.free()
	gs.delete_save()
	print("line_smoke errors=", errors)
	quit(1 if errors > 0 else 0)
