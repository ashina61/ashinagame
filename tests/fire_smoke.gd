extends SceneTree
## Fires in the town: a sacked town burns for an hour and it is kept in the save, a small
## fire goes out by itself or at a tap, a young town is spared.
var errors := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ", what)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_fire_%d.json" % OS.get_process_id()
	gs.clock_offset = 0.0
	gs.new_game()
	gs.plots["slot_01"] = {"building": "divan", "level": 12}
	gs.plots["slot_05"] = {"building": "kisla", "level": 4}
	root.size = Vector2i(540, 1200)
	var fire: Node2D = load("res://scripts/city_fire.gd").new()
	root.add_child(fire)
	await process_frame
	fire.set_process(false)
	check(gs.burning() == 0.0 and fire.fires.is_empty(), "a quiet town does not burn")
	gs.city["burnt_at"] = gs.now()
	fire.refresh()
	var most: int = fire.fires.size()
	check(most >= 5, "a sacked town burns (%d)" % most)
	gs.save_game()
	gs.load_game()
	check(gs.burning() > 0.9, "the save remembers it")
	gs.clock_offset += 2700.0
	fire.refresh()
	check(fire.fires.size() < most and not fire.fires.is_empty(), "the fires grow fewer")
	gs.clock_offset += 1000.0
	fire.refresh()
	check(fire.fires.is_empty() and gs.burning() == 0.0, "after an hour all are out")
	# A small one.
	var small: Dictionary = fire.break_out(Vector2(270, 600))
	fire._process(2.0)
	check(not fire.tap(Vector2(20, 20)), "a tap elsewhere is no help")
	check(fire.tap(Vector2(270, 580)), "a tap calls the pump crew")
	check(not fire.tap(Vector2(270, 580)), "once is enough")
	for i in 30:
		fire._process(0.2)
	check(fire.fires.is_empty(), "it goes out")
	small = fire.break_out()
	check(not small.is_empty(), "a house somewhere")
	for i in 100:
		fire._process(1.0)
	check(not fire.fires.has(small), "it burns out by itself")
	gs.plots["slot_01"]["level"] = 1
	for f in fire.fires:
		fire._dismiss(f)
	fire.fires.clear()
	fire._next = 1.0
	fire._process(2.0)
	check(fire.fires.is_empty(), "a young town is spared")
	fire.free()
	# Sacked three times in two days: the people may sail away with everything.
	gs.plots["slot_05"] = {"building": "kisla", "level": 4}
	var was: String = gs.city["island"]
	check(gs.siege.flee() != "" and gs.city["island"] == was, "not without need")
	for k in 3:
		gs.siege.count_sack(0, gs.now() - k * 3600.0)
	check(gs.siege.sacks() == 3 and gs.siege.check_flee() == "", "three sacks open the way (%s)" % gs.siege.check_flee())
	check(gs.siege.flee() == "" and gs.city["island"] != was, "a new home")
	check(gs.level_of("slot_05") == 4 and gs.siege.sacks() == 0, "with all its buildings")
	check(gs.city["workers"].has(root.get_node("GameData").island_data(gs.city["island"])["resource"]), "and the quarry of the new island")
	gs.delete_save()
	print("fire_smoke errors=", errors)
	quit(1 if errors > 0 else 0)
