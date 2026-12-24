extends SceneTree
## Gift bags: one appears soon in a new game, more every 20 minutes (also while
## away, at most three), a tap on the bubble pays it and they survive a save.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_gift.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.stats["chests"] = gs.CHESTS.size()   # the welcome chests have their own test
	gs.plots["slot_02"] = {"building": "medrese", "level": 1}
	gs.plots["slot_03"] = {"building": "ambar", "level": 2}
	gs.advance()
	check(gs.gifts().is_empty(), "no gift at the very start")
	gs.clock_offset += gs.GIFT_FIRST + 1.0
	gs.advance()
	check(gs.gifts().size() == 1, "the first gift comes quickly")
	gs.clock_offset += gs.GIFT_EARLY_EVERY * 2 + 1.0
	gs.advance()
	check(gs.gifts().size() == 3, "a new ruler can pick up three bags in the first minutes")
	gs.clock_offset += gs.GIFT_EVERY * 10
	gs.advance()
	check(gs.gifts().size() == gs.GIFT_MAX, "a long absence fills the bags up to the limit")
	var plots := {}
	for g in gs.gifts():
		plots[g["plot"]] = true
		check(int(g["amount"]) > 0, "a gift holds something")
		check(gs.level_of(g["plot"]) > 0, "gifts sit over buildings")
	check(plots.size() == gs.gifts().size(), "one gift per building")
	var g: Dictionary = gs.gifts()[0]
	var before: int = gs.amount(g["res"])
	var got: Dictionary = gs.collect_gift(g["plot"])
	check(got == g, "collecting returns the bag")
	check(gs.amount(g["res"]) == before + int(g["amount"]), "the goods are paid")
	check(gs.gifts().size() == gs.GIFT_MAX - 1, "the bag is gone")
	check(gs.collect_gift(g["plot"]).is_empty(), "a bag cannot be taken twice")
	check(int(gs.stats.get("gifts", 0)) == 1, "gifts are counted")
	gs.save_game()
	var saved: Array = gs.gifts().duplicate(true)
	gs.new_game()
	check(gs.load_game(), "the save loads")
	check(gs.gifts() == saved, "waiting gifts survive a save")
	# On the map: the bubble shows over its building and a tap on it pays.
	root.size = Vector2i(1280, 720)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 5:
		await process_frame
	var city: Node2D = game.get_node("CityMap")
	var plot: String = gs.gifts()[0]["plot"]
	var slot: Node2D = city.slot_by_id(plot)
	check(slot.gift.visible, "the bubble is shown over the building")
	var cam: Camera2D = game.get_node("Camera2D")
	cam.position = slot.global_position
	for i in 3:
		await process_frame
	var at: Vector2 = slot.gift.get_global_transform_with_canvas().origin
	check(city.gift_at(at) == plot, "a tap on the bubble finds the gift")
	var count: int = gs.gifts().size()
	game._on_map_tapped(at)
	check(gs.gifts().size() == count - 1, "tapping the bubble collects it")
	check(not game.get_node("UI/UiHud").bottom_panel.visible, "collecting does not open the building card")
	gs.delete_save()
	print("gift_smoke: %s" % ("OK" if errors == 0 else "%d FAIL" % errors))
	quit(errors)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FAIL: ", what)
