extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func frames() -> void:
	for i in 4:
		await process_frame

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var al: Node = root.get_node("Alliance")
	gs.save_path = "user://iznik18.json"
	al.force_local = true
	gs.new_game()
	for i in 3:
		var event: Dictionary = gs.festival()
		check(event.points == 0, "weekly reset")
		gs._count(event.key, 600 if event.key == "donated" else 24)
		check(gs.claim_festival(event.week, 0), "reward")
		check(gs.save_game() and gs.load_game(), "save")
		check(not gs.claim_festival(event.week, 0), "no double reward")
		gs.clock_offset += 604800
		check(not gs.claim_festival(event.week, 1), "expired event")
	gs.plots["slot_06"] = {"building":"kervansaray","level":1}
	check(await al.create("KAY","Kayı Beyliği","",false) == "", "found")
	check(await al.contribute() == "", "first point")
	check(await al.contribute() == "", "second point")
	check(await al.contribute() != "", "reserve membership")
	check(gs.save_game() and gs.load_game() and al.mine().capacity == 5, "capacity saved")
	gs.plots["slot_09"] = {"building":"medrese","level":1}
	root.size = Vector2i(740,340)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames()
	var d: Control = game.get_node("UI/UiHud").dialog
	d.open_medrese()
	d.mobile.tap(Vector2(680,42)) # List view
	await frames()
	d.body.find_child("StudyNext",true,false).pressed.emit()
	await frames()
	check(d._study_page == 1, "page two")
	d.open_tasks("festival")
	await frames()
	check(d.body.find_child("Milestone0",true,false) != null, "festival")
	var input := LineEdit.new()
	root.add_child(input)
	input.text = "Üsküdar"
	input.caret_column = 7
	input.grab_focus()
	await frames()
	var mirror: Node = game.get_node("WritingStrip")
	check(mirror.strip.visible and mirror.preview.text == "Üsküdar│", "Turkish input")
	input.secret = true
	await frames()
	check(not mirror.strip.visible, "private input")
	print("Failures ", failures)
	quit(failures)
