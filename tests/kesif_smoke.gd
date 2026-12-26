extends SceneTree
## What waits on the road: the openings of the Divanhane come from the data, the bags say when the
## next one comes, one suggestion at a time while the player waits, and nothing is told twice.

var errors := 0
var gs: Node

func _initialize() -> void:
	call_deferred("_test")

func _divan(level: int) -> void:
	gs.cities[0]["plots"][gs.plot_with("divan")]["level"] = level

func _test() -> void:
	gs = root.get_node("GameState")
	var data: Node = root.get_node("GameData")
	var K = load("res://scripts/core/kesif.gd")
	load("res://scripts/day_light.gd").fixed_hour = 14.0
	load("res://scripts/day_light.gd").fixed_rain = 0.0
	gs.save_path = "user://test_kesif.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.set_tutor(-1)
	gs.stats["chests"] = gs.CHESTS.size()

	# The road.
	var fetih := int(gs.campaign.rules["divan"])
	var slots: Array = gs.pashas.rules["slots"]
	var opens: Dictionary = load("res://scripts/ui/state_page.gd").OPENS
	check(opens["Fetih seferi"] == fetih and opens["Paşalar"] == int(slots[0]), "the menu opens with the same levels as the rules")
	for g in gs.realm.rules["guilds"]["list"]:
		check(K.at_level(gs, int(g["divan"])).any(func(o): return o["name"].contains(g["name"])), "%s is on the road" % g["name"])
	_divan(fetih - 1)
	check(K.ahead(gs)[0][0]["go"] == "conquest" and K.ahead(gs)[0][0]["level"] == fetih, "before the campaign: the campaign")
	check(K.ahead(gs)[1][0]["go"] == "pashas" and K.ahead(gs)[1][0]["level"] == int(slots[0]), "and then the first paşa")
	_divan(fetih)
	check(K.ahead(gs)[0][0]["name"] == "İlk paşa yeri", "after it the first paşa comes first")
	_divan(int(slots[0]))
	check(K.ahead(gs)[0][0]["level"] > int(slots[0]), "nothing behind is promised again")
	_divan(int(slots[-1]) - 1)
	check(K.ahead(gs)[0][0]["name"] == "Beşinci paşa yeri" and K.ahead(gs)[0][0]["level"] == 25, "the last paşa")
	_divan(int(slots[-1]))
	check(K.ahead(gs).all(func(l): return l[0]["go"] != "pashas"), "and no sixth")
	_divan(data.max_level("divan"))
	check(K.ahead(gs).is_empty(), "nothing at the end of the road")
	_divan(1)

	# The bags.
	var at: int = data.quests.map(func(q): return q["id"]).find("q_kese")
	gs.quest_step = at
	gs.stats.erase("gifts")
	gs.cities[0]["gifts"] = []
	gs.cities[0]["gift_at"] = gs.now() + 90.0
	var q: Dictionary = gs.current_quest()
	check(K.waits(gs) and K.next_gift(gs) in [89, 90] and gs.quest_hint(q).contains("yok") and gs.quest_hint(q, true).begins_with("yeni kese"), "no bag: when the next one comes")
	gs.clock_offset += 95.0
	gs.advance()
	check(not K.waits(gs) and K.gift_plot(gs) != "" and gs.quest_hint(q).begins_with("1 kese"), "a bag waits: it says so")
	gs.plots["slot_02"] = {"building": "neccarhane", "level": 1}
	gs.plots["slot_03"] = {"building": "ambar", "level": 1}
	gs.clock_offset += gs.GIFT_EVERY * 5
	gs.advance()
	check(gs.gifts().size() == gs.GIFT_MAX and K.next_gift(gs) == 0 and gs.quest_hint(q).begins_with("3 kese"), "three wait: no other is counted down")
	gs.stats["gifts"] = 5
	check(gs.quest_hint(q) == "", "all picked up before: no hint")

	# One suggestion while the soldiers are trained.
	gs.quest_step = data.quests.map(func(x): return x["id"]).find("q_azap")
	gs.plots["slot_04"] = {"building": "kisla", "level": 2}
	gs.cities[0]["resources"]["kereste"] = 3000.0
	gs.cities[0]["resources"]["akce"] = 3000.0
	gs.cities[0]["resources"]["nufus"] = 60.0
	check(not K.waits(gs), "nothing is on its way yet")
	check(gs.train("azap", 10) == gs.Army.OK, "ten azaps")
	check(K.waits(gs) and K.tip(gs).is_empty(), "he waits, and the Serasker has not asked yet")
	gs.practice_asked()
	var t: Dictionary = K.tip(gs)
	check(t.get("id", "") == "talim", "the exercise put off is offered: %s" % t)
	root.size = Vector2i(600, 1066)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(6)
	var hud: Control = game.get_node("UI/UiHud")
	hud.dialog.close()
	await create_timer(1.3).timeout
	check(hud.tip_chip.is_visible_in_tree() and root.get_visible_rect().encloses(hud.tip_chip.get_global_rect()), "the strip over the Vezir")
	for part in [hud.nav_bar, hud.chat_strip, hud.menu_btn, hud.daily_btn, hud.advisor_bar, hud.world_btn]:
		check(not part.is_visible_in_tree() or not part.get_global_rect().intersects(hud.tip_chip.get_global_rect()), "%s is clear of it" % part.name)
	hud.tip_chip.pressed.emit()
	await frames(3)
	check(hud.has_node("PracticeCard") and gs.cities[0]["training"].size() == 1, "it asks before it begins, and the training goes on")
	var had: Dictionary = gs.cities[0]["resources"].duplicate()
	hud.get_node("PracticeCard").answer(false)
	await create_timer(1.3).timeout
	check(not hud.has_node("PracticeCard") and K.tip(gs).get("id", "") != "talim" and hud.quest_chip.visible, "put off: not said again, the advice stays")
	check(absf(float(gs.cities[0]["resources"]["kereste"]) - float(had["kereste"])) < 20.0 and gs.current_quest()["id"] == "q_azap", "nothing was spent")
	hud.dialog.state.open("drill")
	await frames(2)
	check(hud.dialog.find_child("PracticeGo", true, false) != null, "the exercise can still be found in Talim")

	# Each suggestion opens its page.
	gs.stats["raids_won"] = 1
	_divan(5)
	gs.plots["slot_05"] = {"building": "medrese", "level": 2}
	gs.ilim = 900.0
	var seen := []
	for i in 10:
		var one: Dictionary = K.tip(gs)
		if one.is_empty():
			break
		check(not one["id"] in seen, "%s is said once" % one["id"])
		seen.append(one["id"])
		hud.dialog.tip_wanted.emit(one)
		await frames(2)
		var mode: String = {"ilim": "medrese", "fetih": "conquest", "pasa": "pashas", "ittifak": "alliance"}.get(one["id"], "")
		check(mode == "" or hud.dialog.visible and hud.dialog._mode == mode, "%s opens %s" % [one["id"], hud.dialog._mode])
	check("ilim" in seen and "fetih" in seen and "pasa" in seen and not "gemi" in seen and not "sancak" in seen, "only what can be done: %s" % [seen])

	# The pages.
	hud.dialog.open_divan()
	await frames(3)
	check(hud.dialog.find_child("Ahead", true, false) != null, "the people's page shows what comes")
	hud.dialog.find_child("Road", true, false).pressed.emit()
	await frames(3)
	check(hud.dialog._mode == "road" and hud.dialog.find_child("Step_25", true, false) != null, "and the whole road")
	_divan(data.max_level("divan"))
	hud.dialog.open_divan()
	await frames(3)
	check(hud.dialog.find_child("Ahead", true, false) == null, "no empty line at the end")

	# Two openings while away are told once each; an old ruler hears nothing of what is behind him.
	gs.news.clear()
	_divan(3)
	for level in [fetih, int(slots[0])]:
		gs._tell_opening(level, gs.now())
	check(gs.news.map(func(n): return n.get("go", "")) == ["pashas", "conquest"], "the Serasker tells of both")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	gs.news.clear()
	check(gs.from_dict(saved) and gs.news.size() >= 2 and gs.news.any(func(n): return n.get("go", "") == "conquest"), "the way is kept in the save")
	check(int(gs.stats["tip_talim"]) == 1, "and what was put off")
	hud.dialog.open_advisor("serasker")
	await frames(3)
	var see: Node = hud.dialog.find_child("See", true, false)
	check(see != null, "with a button to it")
	if see:
		see.pressed.emit()
		await frames(2)
		check(hud.dialog._mode in ["pashas", "conquest"], "that opens the page")
	game.queue_free()
	await frames(2)
	print("kesif_smoke: %s" % ("OK" if errors == 0 else "%d FAILED" % errors))
	quit(1 if errors else 0)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
