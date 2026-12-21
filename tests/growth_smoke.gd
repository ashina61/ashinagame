extends SceneTree
## The town grows like the player expects: the ground art changes with the
## Divan level, buildings get flags, aprons and lanterns at levels 6 and 13.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://test_growth.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var capture := "--capture" in OS.get_cmdline_user_args()
	check(gd.ground_stages.size() == 4, "four ground stages")
	check(gd.ground_stage(1) == 0 and gd.ground_stage(5) == 1 and gd.ground_stage(12) == 2 and gd.ground_stage(30) == 3, "stage by Divan level")

	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames()
	var city: Node2D = game.get_node("CityMap")
	var ground: Sprite2D = city.get_node("IslandArt")
	check(ground.texture.resource_path.ends_with("city_ground_bosphorus.webp") and city.district.stage == 0, "a young town starts small")
	check(ground.texture.get_size() == Vector2(2560,1440), "painted terrain scale")
	for a in city.get_node("Slots").get_children():
		for b in city.get_node("Slots").get_children():
			if a == b:
				continue
			var diff: Vector2 = (a.position - b.position).abs()
			check(diff.x + 2.0 * diff.y >= 84.5 * (a.size_scale + b.size_scale), "separate plots %s %s" % [a.slot_id,b.slot_id])
	if capture:
		await snap("Buyume-1")

	# Grow: Divan 16, buildings at levels 1, 6 and 13 around the square.
	var divan_plot: String = gs.plot_with("divan")
	gs.plots[divan_plot]["level"] = 16
	var picks := [["slot_02", "kisla", 1], ["slot_03", "medrese", 6], ["slot_05", "ambar", 13], ["slot_06", "tersane", 13], ["slot_07", "bedesten", 6]]
	for p in picks:
		gs.plots[p[0]] = {"building": p[1], "level": p[2]}
		gs.plot_changed.emit(p[0])
	gs.plot_changed.emit(divan_plot)
	await frames()
	check(ground.texture.resource_path.ends_with("city_ground_bosphorus.webp") and city.district.stage == 3, "a great town has the grand ground")
	var low: Node2D = city.slot_by_id("slot_02")
	var mid: Node2D = city.slot_by_id("slot_03")
	var high: Node2D = city.slot_by_id("slot_05")
	check(low.tier == 0 and mid.tier == 1 and high.tier == 2, "tiers follow the level")
	check(high.art.scale.x > low.art.scale.x, "a grown building is a little bigger")
	check(mid.dress.visible and mid.dress.tier == 1 and mid.dress.level == 6, "flags and medallion on a level 6 building")
	if capture:
		var cam: Camera2D = game.get_node("Camera2D") if game.has_node("Camera2D") else null
		await snap("Buyume-4")
	gs.delete_save()
	print("Growth: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/Payitaht-%s.png" % name)

func frames() -> void:
	for i in 4:
		await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
