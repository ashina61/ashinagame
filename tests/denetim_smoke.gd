extends SceneTree
## Faults an outside review found (December 2026), each played through as it was reported, so that
## none of them comes back: a lesson cut short, half a save, a removed island, a double tap,
## the protection after a camp, a job that ends past midnight, guards of an alliance that was left,
## a paşa's mood and the town on screen, ships built while the battle goes on.

const DAY := 86400.0
var bad := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL: ", what)

func _initialize() -> void:
	_run.call_deferred()

func frames(n := 3) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	var gs := root.get_node("GameState")
	gs.save_path = "user://test_denetim.json"
	root.get_node("Alliance").force_local = true
	_saves(gs)
	_removed_islands(gs)
	_camp_and_protection(gs)
	_past_midnight(gs)
	await _guards(gs)
	_mood(gs)
	_ships_built_meanwhile(gs)
	_cover(gs)
	root.size = Vector2i(600, 1332)
	gs.clock_offset = 0.0
	gs.new_game()
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(4)
	await _double_tap(gs, game)
	await _lesson(gs, game)
	gs.delete_save()
	print("denetim_smoke: %d error(s)" % bad)
	quit(1 if bad else 0)

func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _divan(gs: Node) -> String:
	for id in gs.plots:
		if gs.building_of(id) == "divan":
			return id
	return ""

func _fresh(gs: Node, divan := 1) -> void:
	gs.clock_offset = 0.0
	gs.new_game()
	gs.plots[_divan(gs)]["level"] = divan

# #4: a file that can be read but has lost its towns must not pass, nor take the place of the good spare.
func _saves(gs: Node) -> void:
	gs.delete_save()
	_fresh(gs, 2)
	gs.resources["kereste"] = 506.0
	gs.save_game()
	var good: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(gs.save_path))
	check(gs.readable(good), "a whole save is readable")
	var broken := {}
	for key in ["plots", "resources"]:
		var d: Dictionary = good.duplicate(true)
		d["cities"][0].erase(key)
		broken["without " + key] = d
		d = good.duplicate(true)
		d["cities"][0][key] = "x"
		broken["with odd " + key] = d
	var odd: Dictionary = good.duplicate(true)
	odd["cities"][0]["plots"][odd["cities"][0]["plots"].keys()[0]] = 7
	broken["with an odd plot"] = odd
	odd = good.duplicate(true)
	odd["cities"] = "x"
	broken["with odd cities"] = odd
	var texts := {"cut short": JSON.stringify(good).left(900)}
	for what in broken:
		texts[what] = JSON.stringify(broken[what])
	for what in texts:
		_write(gs.save_path + gs.SPARE, JSON.stringify(good))
		_write(gs.save_path, texts[what])
		gs.new_game()
		check(gs.load_game() and gs.building_level("divan", 0) == 2 and gs.amount("kereste") >= 506, "the spare is opened: " + what)
		check(gs.readable(JSON.parse_string(FileAccess.get_file_as_string(gs.save_path + gs.SPARE))), "and stays whole: " + what)
	gs.delete_save()
	_write(gs.save_path, texts["without plots"])
	gs.open_or_begin()
	check(gs.building_level("divan", 0) == 1 and FileAccess.file_exists(gs.save_path + ".bozuk"), "without a spare it is kept aside")
	check(gs.news.any(func(n): return "kayıt" in String(n["text"]).to_lower()), "and the player is told")
	gs.delete_save()

# #7: towns of islands that are no more go to an island with the same goods; an imam is no goods.
func _removed_islands(gs: Node) -> void:
	var gd := root.get_node("GameData")
	for x in [["a_44_38", "spot_01", "cini"], ["a_44_44", "spot_02", "guherchile"]]:
		for order in [["kereste", x[2], "ilim", "imam"], ["imam", x[2], "kereste", "ilim"], ["kereste", "ilim", x[2]]]:
			_fresh(gs, 3)
			gs.population = 60.0
			var old: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
			old.erase("sea")
			old["cities"][0]["island"] = x[0]
			old["cities"][0]["spot"] = x[1]
			old["cities"][0]["resources"][x[2]] = 250
			var men := {}
			for k in order:
				men[k] = {"kereste": 10, x[2]: 5}.get(k, 0)
			old["cities"][0]["workers"] = men
			check(gs.from_dict(old), "the old sea opens")
			for turn in 2:
				check(gd.island_data(gs.city["island"])["resource"] == x[2] and int(gs.workers.get(x[2], 0)) == 5 and gs.workers["kereste"] == 10, "%s keeps its goods and men (%s, %s)" % [x[0], order, gs.workers])
				check(gs.amount(x[2]) >= 250 and gs.building_level("divan", 0) == 3, "and its stores")
				gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))

# #9: bandits beaten under the Sultan's protection do not end it, not even after a restart.
func _camp_and_protection(gs: Node) -> void:
	_fresh(gs, 4)
	gs.units_home().merge({"azap": 60, "kemankes": 20})
	gs.ships = 10
	check(gs.shielded() and gs.send_raid(gs.city["island"], "eskiya", {"azap": 60, "kemankes": 20}) == gs.Mission.OK, "off to the camp")
	gs.clock_offset += DAY
	gs.advance()
	check(int(gs.stats.get("raids_won", 0)) == 1 and gs.shielded(), "won, and still protected")
	gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
	check(gs.shielded(), "after a restart too")
	gs._drop_shield()
	gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
	check(not gs.shielded(), "drawn against a town it is gone for good")

# #10: what ends after midnight counts for the new day, whether the game was open or not.
func _past_midnight(gs: Node) -> void:
	var have := []
	for open in [true, false]:
		_fresh(gs)
		# To half a minute before midnight, at the player's own clock.
		var night: String = gs.day_key(gs.now())
		var step := 3600.0
		while step >= 1.0:
			if gs.day_key(gs.now() + step) == night:
				gs.clock_offset += step
			else:
				step /= 2.0
		gs.clock_offset -= 30.0
		gs.advance()
		gs.day_tasks()
		for res in gs.resources:
			gs.resources[res] = 5000.0
		check(gs.start_upgrade(_divan(gs)) == gs.Result.OK, "a job before midnight")
		gs.job_for(_divan(gs))["finish"] = gs.now() + 80.0
		if open:
			gs.clock_offset += 32.0
			gs.advance()
			gs.day_tasks()
			gs.clock_offset += 60.0
			gs.advance()
		else:
			var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
			gs.clock_offset += 92.0
			gs.from_dict(saved)
		gs.day_tasks()
		check(int(gs.stats["builds"]) == 1 and gs.building_level("divan", 0) == 2, "it stands")
		have.append([gs.tasks["day"] != night, gs.stats["builds"] - gs.tasks["base"].get("builds", gs.stats["builds"] - 1)])
	check(have == [[true, 1], [true, 1]], "counted for the new day in both (%s)" % str(have))
	# Several days away: each day begins anew, nothing is carried over.
	gs.clock_offset += 3 * DAY
	gs.advance()
	gs.day_tasks()
	check(gs.stats["builds"] - gs.tasks["base"].get("builds", gs.stats["builds"]) == 0, "days later the count is new")
	_fresh(gs)

# #13: who leaves an alliance takes his men home from its strongholds.
func _guards(gs: Node) -> void:
	var gd := root.get_node("GameData")
	var al := root.get_node("Alliance")
	for how in ["leave", "old save"]:
		_fresh(gs, 6)
		al._local()
		var a: Dictionary = gs.alliance["alliances"][0]
		a["members"].append({"id": "me", "rank": "uye"})
		gs.alliance["mine"] = a["id"]
		var fort: String = gd.strongholds("karakol")[0]
		gs.forts._own(fort)["by"] = a["id"]
		gs.forts._own(fort)["men"] = {gs.city["id"]: {"azap": 50}}
		gs.units_home()["azap"] = 50
		check(gs.forts.men(fort) == 50 and gs.forts.ours(fort), "fifty men on its walls")
		if how == "leave":
			check(await al.leave() == "", "he leaves")
		else:
			a["members"].pop_back()
			gs.alliance["mine"] = ""
		gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
		check(gs.forts.men(fort) == 0 and gs.missions.size() == 1, "%s: the men are on their way, once" % how)
		gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
		check(gs.missions.size() <= 1, "not twice")
		gs.resources["akce"] = 1.0e6
		gs.clock_offset += 3 * DAY
		gs.advance()
		check(gs.unit_count("azap") == 100 and gs.missions.is_empty(), "%s: all hundred are home (%d)" % [how, gs.unit_count("azap")])
	gs.new_game()

# #14: the capital pays the paşa, whichever town is on screen.
func _mood(gs: Node) -> void:
	var gd := root.get_node("GameData")
	for rich in [0, 1]:
		var moods := []
		for shown in [0, 1]:
			_fresh(gs, 10)
			var isl: String = gd.island_ids().filter(func(id): return id != gs.city["island"] and gd.island_kind(id) == "")[0]
			gs.cities.append(gs._make_city("Koloni", isl, "spot_01"))
			gs.resources["akce"] = 1.0e6
			gs.pashas._join("defter", 60.0)
			var p: Dictionary = gs.pashas.list[0]
			p["post"] = gs.cities[0]["id"]
			p["loyal"] = 60.0
			p["mood_at"] = gs.now() - DAY
			for i in 2:
				gs.cities[i]["resources"]["akce"] = 100000.0 if i == rich else 0.0
			gs.switch_city(shown)
			gs.cities[1 - rich]["resources"]["akce"] = 0.0
			gs.pashas._moods(p, gs.now())
			moods.append(p["loyal"])
		check(moods[0] == moods[1] and (moods[0] > 60.0) == (rich == 0), "the capital's purse decides (%d: %s)" % [rich, moods])
	gs.new_game()

# #15: galleys that leave the yard while the player leads the battle are not among the lost.
func _ships_built_meanwhile(gs: Node) -> void:
	_fresh(gs, 8)
	gs.units_home().merge({"kalyon": 25, "kadirga": 4})
	gs.siege.seize(0, "port", "Mehmed Ağa", {"kadirga": 2}, 3, gs.now())
	var sally: RefCounted = gs.naval.open_strike()
	check(sally != null, "out against the blockade")
	if sally == null:
		return
	gs.units_home()["kadirga"] += 3
	for i in 20000:
		if sally.over:
			break
		sally.step()
	var fight: Dictionary = sally.result()
	var end: Dictionary = fight["attacker"]["end"]
	gs.siege.strike("port", fight)
	check(gs.unit_count("kadirga") == int(end.get("kadirga", 0)) + 3 and gs.unit_count("kalyon") == int(end.get("kalyon", 0)), "the three new ones stay (%s, %s)" % [gs.units_home(), end])

# #3: the first hours begin when the player enters his town, not when he looks at the cover.
func _cover(gs: Node) -> void:
	for wait in [0.0, 5.0, 31.0]:
		_fresh(gs)
		gs.clock_offset += wait * 60.0
		gs.advance()
		gs.begin_reign()
		check(absf(gs.now() - gs.created_at) < 2.0 and gs.gifts(0).is_empty(), "after %d minutes at the cover the first half hour is whole" % int(wait))
		var began: float = gs.created_at
		gs.quest_step = 1
		gs.clock_offset += 600.0
		gs.begin_reign()
		check(gs.created_at == began, "and it does not begin twice")

# #8: a second tap on the same place never spends Tuğra.
func _double_tap(gs: Node, game: Node) -> void:
	var hud: Control = game.get_node("UI/UiHud")
	hud.dialog.close()
	gs.set_tutor(-1)
	for gap in [0.05, 0.12, 0.25]:
		gs.new_game()
		gs.set_tutor(-1)
		for res in gs.resources:
			gs.resources[res] = 5000.0
		var plot := _divan(gs)
		hud.city_map.select_at(hud.city_map.slot_by_id(plot).get_global_transform_with_canvas().origin)
		await create_timer(0.5).timeout
		var tugra: int = gs.tugra()
		var at: Vector2 = hud.upgrade_btn.get_global_rect().get_center()
		for i in 4:
			_tap(at)
			await create_timer(gap).timeout
		await frames(3)
		check(not gs.job_for(plot).is_empty() and gs.tugra() == tugra, "taps %d ms apart start the work and spend nothing (%d, %s)" % [int(gap * 1000), gs.tugra(), gs.job_for(plot)])
		await create_timer(1.0).timeout
		_tap(at)
		await create_timer(0.8).timeout
		if gs.job_for(plot).is_empty():
			check(false, "it has to ask first")
			continue
		check(gs.tugra() == tugra and "Emin misin" in hud.upgrade_btn.text, "it asks first: " + hud.upgrade_btn.text)
		_tap(at)
		await create_timer(0.3).timeout
		check(gs.job_for(plot).is_empty() and gs.tugra() == tugra - 1, "said twice it is done, paid once (%d)" % gs.tugra())

func _tap(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e)

# #1: the lesson goes on after a restart in every one of its steps.
func _lesson(gs: Node, game: Node) -> void:
	Engine.time_scale = 4.0
	var hud: Control = game.get_node("UI/UiHud")
	for from in 16:
		gs.new_game()
		gs.set_player_name("Kerem")
		if from > 5:
			gs.set_workers("kereste", 30)
		if from > 7:
			gs.claim_quest()
		hud.dialog.close()
		hud.close_panel()
		hud.build_sheet.close() if hud.build_sheet.has_method("close") else hud.build_sheet.hide()
		gs.set_tutor(from)
		game.start_lesson()
		await create_timer(0.7).timeout
		var lesson: Control = hud.get_node_or_null("Tutor")
		check(lesson != null, "the lesson goes on from %d" % from)
		var spins := 0
		while is_instance_valid(lesson) and not lesson.is_queued_for_deletion() and spins < 60:
			spins += 1
			var s: Dictionary = lesson.steps[lesson.step]
			if s.has("until") and s.get("free", false):
				if lesson._hole.has_area():
					gs.set_workers("kereste", 30)
			elif s.has("until") and lesson._hole.has_area():
				_tap(lesson._hole.get_center())
			elif lesson._next.visible:
				_tap(lesson._next.get_global_rect().get_center())
			await create_timer(0.3).timeout
		check(not hud.has_node("Tutor") and int(gs.stats.get("tutor", 0)) == 1, "from step %d to the end" % from)
		check(gs.quest_step == 1 and gs.workers["kereste"] == 30, "with its goals reached (%d, %d)" % [gs.quest_step, gs.workers["kereste"]])
		if hud.has_node("Tutor"):
			hud.get_node("Tutor").free()
	# Closing the page in the middle is no way round it either.
	gs.new_game()
	hud.dialog.close()
	gs.set_tutor(2)
	game.start_lesson()
	await create_timer(0.6).timeout
	var lesson: Control = hud.get_node("Tutor")
	for i in 12:
		if lesson.step == 4:
			break
		if lesson._hole.has_area():
			_tap(lesson._hole.get_center())
		await create_timer(0.3).timeout
	hud.dialog.close()
	await create_timer(1.2).timeout
	check(lesson.step in [2, 3] and not lesson._next.visible, "a page closed too soon: back to the Divan (%d)" % lesson.step)
	lesson.finish(false)
	Engine.time_scale = 1.0
