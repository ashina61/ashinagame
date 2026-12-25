extends SceneTree
## The town grows like the player expects: the square changes with the
## Divan level, houses and trees fill the empty land, and the people gather
## before the Divan when the city is badly ruled.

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
	check(gd.ground_stages.size() == 6, "six ground stages")
	check(gd.ground_stage(1) == 0 and gd.ground_stage(5) == 1 and gd.ground_stage(12) == 2 and gd.ground_stage(30) == 5, "stage by Divan level")

	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames()
	var city: Node2D = game.get_node("CityMap")
	var ground: Array = city.get_node("CityGrowth").halves
	check(ground.size() == 2 and ground[0].texture.resource_path.ends_with("city_ground_1l.webp") and ground[1].texture.resource_path.ends_with("city_ground_1r.webp") and city.get_node("CityLife").stage == 0, "a young town starts small")
	var growth: Node = city.get_node("CityGrowth")
	var few: int = growth.count(growth.level)
	check(few < 12, "bare land around a new Divan, got %d things" % few)
	var before := few
	for lv in range(2, 25):
		var now: int = growth.count(lv)
		check(now > before and now - before < 110, "level %d adds a little, not a whole town (%d)" % [lv, now - before])
		before = now
	var life: Node2D = city.get_node("CityLife")
	check(life.crowd.is_empty(), "a new town is quiet")
	check(life._guards.is_empty(), "no finished wall, no watch")
	check(city.wall.moat == 0 and not city.wall._chain.visible, "no moat and no chain yet")
	var troop: Node2D = city.get_node("CityTroop")
	check(troop.files.is_empty(), "no Kışla, no soldiers in the streets")
	check(city.wall.look == 0, "a dry moat lies where the wall will stand")
	if capture:
		await snap("Buyume-1")

	# Grow: Divan 16, buildings at levels 1, 6 and 13 around the square.
	var divan_plot: String = gs.plot_with("divan")
	gs.plots[divan_plot]["level"] = 16
	var picks := [["slot_02", "kisla", 1], ["slot_03", "medrese", 6], ["slot_05", "ambar", 13], ["slot_04", "tersane", 13], ["slot_07", "bedesten", 6]]
	gs.plots["slot_08"] = {"building": "surlar", "level": 1}
	gs.plot_changed.emit("slot_08")
	check(city.wall.look == 1 and life._guards.is_empty(), "the first Surlar close the ring with a low wall")
	gs.plots["slot_08"]["level"] = 13
	for p in picks:
		gs.plots[p[0]] = {"building": p[1], "level": p[2]}
		gs.plot_changed.emit(p[0])
	gs.plot_changed.emit(divan_plot)
	await frames()
	check(troop.files.size() == 1 and troop.files[0]["men"].size() == 4, "a young Kışla sends its janissaries round the town")
	check(ground[0].texture.resource_path.ends_with("city_ground_4l.webp") and city.get_node("CityLife").stage == 3, "a great town has the grand ground")
	var low: Node2D = city.slot_by_id("slot_02")
	var mid: Node2D = city.slot_by_id("slot_03")
	var high: Node2D = city.slot_by_id("slot_05")
	check(low.tier == 0 and mid.tier == 3 and high.tier == 6, "tiers follow the level")
	check(high.art.scale == low.art.scale, "a grown building keeps its footprint")
	check(mid.dress.visible and mid.dress.level == 6, "a level 6 building shows its level")
	check(ground[1].material.get_shader_parameter("bare").resource_path.ends_with("city_ground_3r.webp"), "the town of the stage before lies under it")
	check(mid.dress.title == "Medrese", "the plate names the building")
	check(growth.count(growth.level) > few + 100, "the land fills with houses and trees, got %d" % growth.count(growth.level))
	check(city.wall.moat == 1 and city.wall._moat.visible and city.wall._chain.visible, "a grown wall has its moat, and a chain closes the harbour")
	gs.plots["slot_08"]["level"] = 16
	gs.plot_changed.emit("slot_08")
	check(city.wall.moat == 2, "later the moat is full of water")
	gs.plots["slot_08"]["level"] = 13
	gs.plot_changed.emit("slot_08")
	check(city.wall.look == 3 and city.get_node("CityLife")._guards.size() >= 3, "janissaries walk the finished wall")

	# The clock of the phone lights the town: white at noon, dark with lamps at night.
	var sky: Script = load("res://scripts/day_light.gd")
	check(sky.light_at(12.0) == Color.WHITE and sky.dusk(12.0) == 0.0, "noon is clear")
	check(sky.light_at(23.0).get_luminance() < 0.7 and sky.dusk(23.0) == 1.0, "the night is dark and lit by lamps")
	check(sky.light_at(23.99).is_equal_approx(sky.light_at(0.0)) or absf(sky.light_at(23.99).r - sky.light_at(0.0).r) < 0.01, "midnight joins")
	var lamps: int = city.night._lamps.size()
	check(lamps > 100, "houses and buildings have lamps, got %d" % lamps)

	# Two sancaks and no Saray to watch over them: bribery brings the people out.
	var warned := []
	life.gathered.connect(func(why: String): warned.append(why))
	for i in 2:
		gs.cities.append(gs._make_city("Sancak %d" % i, "ada_01", "spot_%02d" % (i + 1)))
	check(gs.corruption() > 0.0, "two sancaks without a Saray are corrupt")
	life.refresh()
	check(life.crowd.size() >= 8 and life.cause == "yolsuzluk" and warned == ["yolsuzluk"], "the people gather before the Divan")
	var plaza: Vector2 = gd.plot(divan_plot)["pos"]
	check(life.crowd.all(func(s: Node2D): return s.position.distance_to(plaza) < 300.0 and s.position.y > plaza.y), "they stand in front of its door")
	gs.plots["slot_06"] = {"building": "palace", "level": 2}
	check(gs.corruption() == 0.0, "a Saray ends the bribery")
	life.refresh()
	check(life.crowd.is_empty(), "the people go home")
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
