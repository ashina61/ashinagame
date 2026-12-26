extends SceneTree
## The first lesson walked through with real taps on an upright phone; the calm
## first advice; the Sultan's protection; the sancak with a picture of his own.

var errors := 0
var shots := ""

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
	var gs: Node = root.get_node("GameState")
	var data: Node = root.get_node("GameData")
	gs.save_path = "user://test_tutor.json"
	gs.clock_offset = 0.0
	gs.new_game()
	_advice(gs, data)
	_shield(gs)
	gs.new_game()
	_arma(gs)
	gs.new_game()
	gs.set_player_name("Kerem")
	root.size = Vector2i(600, 1332)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(4)
	var hud: Control = game.get_node("UI/UiHud")
	hud.dialog.close()
	gs.set_tutor(0)
	game.start_lesson()
	await frames(3)
	var lesson: Control = hud.get_node("Tutor")
	check(lesson != null, "the lesson starts")
	var wood: float = gs.amount("kereste")
	var seen := []
	for i in 40:
		if not is_instance_valid(lesson) or lesson.is_queued_for_deletion():
			break
		var step: int = lesson.step
		if not step in seen:
			seen.append(step)
			await create_timer(0.5).timeout
			if shots != "":
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%st%02d.png" % [shots, step])
			step = lesson.step
		check(root.get_visible_rect().encloses(lesson._box.get_rect()), "box on screen in step %d" % step)
		check(not lesson._box.get_rect().intersects(lesson._hole) or lesson.steps[step].get("free", false), "box clear of the lit place in step %d" % step)
		if step > 0 and step < lesson.steps.size() - 1:
			check(lesson._hole.has_area(), "step %d points at something" % step)
		if lesson.steps[step].has("until"):
			if lesson.steps[step].get("free", false):
				gs.set_workers("kereste", 30)
			else:
				await tap(lesson._hole.get_center())
		else:
			# A tap beside the lesson does nothing.
			var was: String = hud.selected_plot()
			await tap(Vector2(300, 900) if not lesson._box.get_rect().has_point(Vector2(300, 900)) else Vector2(300, 400))
			check(hud.selected_plot() == was and not hud.dialog.visible, "nothing else can be touched in step %d" % step)
			await tap(lesson._next.get_global_rect().get_center())
		await create_timer(0.45).timeout
	check(seen.size() == 16, "every step was shown (%s)" % str(seen))
	check(not hud.has_node("Tutor") and gs.tutor_step() == -1, "the lesson ends")
	check(gs.quest_step == 1 and gs.queue.any(func(j): return j["building"] == "ambar"), "first advice done, Ambar under way")
	check(gs.stats.get("tutor", 0) == 1, "the gift is given")
	check(not game.get_node("Camera2D").gate.is_valid(), "the map is free again")
	gs.delete_save()
	print("tutor_smoke: %d error(s)" % errors)
	quit(1 if errors else 0)

func _advice(gs: Node, data: Node) -> void:
	var ids: Array = data.quests.map(func(q): return q["id"])
	check(ids[-1] == "q_yagma" and ids.find("q_surlar") < ids.find("q_divan5"), "the first raid is the last advice, walls come before the protection ends")
	for q in data.quests:
		check(gs.quest_progress(q)[1] >= 1, "%s has a goal the game counts" % q["id"])
	# Nothing that needs days of ilim stands before the first building advices, and a reward may hold ilim.
	check(ids.find("q_divan4") < ids.find("q_kahvehane") and ids.find("q_iskele") < ids.find("q_kahvehane"), "building advice comes before the first long research")
	gs.quest_step = ids.find("q_alim")
	gs.plots["slot_02"] = {"building": "medrese", "level": 1}
	gs.population = maxf(gs.population, 60.0)
	gs.set_workers("ilim", 4)
	var ilim: float = gs.ilim
	check(gs.claim_quest() and gs.ilim >= ilim + 60.0 and not gs.resources.has("ilim"), "ilim from a reward goes to the Medrese")
	# An old save keeps the advice it was on.
	var old: Dictionary = gs.to_dict()
	old.erase("quest")
	old["quest_step"] = 8
	gs.from_dict(old)
	check(gs.current_quest()["id"] == "q_kisla", "old save stays at its advice")
	gs.from_dict(gs.to_dict())
	check(gs.current_quest()["id"] == "q_kisla", "new save too")
	old["quest_step"] = 17
	gs.from_dict(old)
	check(gs.current_quest().is_empty(), "a finished chain stays finished")
	gs.new_game()

func _shield(gs: Node) -> void:
	check(gs.shielded(), "a new state is protected")
	var isl: String = gs.city["island"]
	var town: Dictionary = root.get_node("GameData").island_data(isl)["neighbors"].filter(func(n): return not n.get("camp", false))[0]
	check(gs._schedule_revenge(town, isl, town["spot"], gs.city["id"], gs.now()) == 0.0 and gs.incoming_attacks().is_empty(), "nobody attacks it")
	var plot := ""
	for id in gs.plots:
		if gs.building_of(id) == "divan":
			plot = id
	gs.plots[plot]["level"] = gs.shield_divan()
	check(not gs.shielded(), "a grown Divan ends it")
	gs.plots[plot]["level"] = 2
	gs.city["units"] = {"azap": 60}
	gs.ships = 10
	check(gs.send_raid(isl, town["spot"], {"azap": 20}) == gs.Mission.OK and not gs.shielded(), "so does drawing the sword")
	gs.from_dict(gs.to_dict())
	check(not gs.shielded(), "for good")

func _arma(gs: Node) -> void:
	for id in gs.EMBLEMS:
		check(ResourceLoader.exists("res://assets/ui/emblems/%s.webp" % id) and gs.EMBLEM_NAMES.has(id), "arma %s has a picture and a name" % id)
	check(gs.EMBLEMS.size() >= 60 and gs.FLAG_COLORS.size() == gs.FLAG_NAMES.size(), "plenty to choose from")
	var laid := []
	for group in gs.EMBLEM_GROUPS.values():
		laid.append_array(group)
	laid.sort()
	var all: Array = gs.EMBLEMS.duplicate()
	all.sort()
	check(laid == all, "the picker shows every arma once")
	var img := Image.create(300, 200, false, Image.FORMAT_RGB8)
	img.fill(Color.GREEN)
	check(gs.set_own_arma(img.save_png_to_buffer()) != "" and not gs.own_arma(), "his own picture needs the berat")
	gs.profile["berat_until"] = int(gs.now()) + 1000
	check(gs.set_own_arma("not a picture at all".to_utf8_buffer()) != "", "a text file is refused")
	check(gs.set_own_arma(img.save_jpg_to_buffer()) == "" and gs.my_banner()["emblem"] == "ozel", "a photo goes on the sancak")
	var tex: Texture2D = load("res://scripts/sancak.gd").arma("ozel")
	var cut := tex.get_image()
	check(cut.get_size() == Vector2i(128, 128) and cut.get_pixel(0, 0).a == 0.0 and cut.get_pixel(64, 64).g > 0.8, "cut to a medallion")
	gs.from_dict(gs.to_dict())
	check(gs.own_arma(), "kept with the save")
	gs.profile["berat_until"] = 0
	check(gs.my_banner()["emblem"] == "hilal", "without the berat the painted arma flies again")
	gs.profile["berat_until"] = int(gs.now()) + 1000
	gs.set_emblem("kurt")
	check(gs.my_banner()["emblem"] == "kurt", "choosing a painted arma takes it down")
	gs.drop_own_arma()
	check(not FileAccess.file_exists(gs.OwnArma.PATH), "and it can be deleted")

func tap(p: Vector2) -> void:
	var at := root.get_final_transform() * p
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		Input.parse_input_event(e)
		await process_frame
		await process_frame

func frames(n: int) -> void:
	for i in n:
		await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
