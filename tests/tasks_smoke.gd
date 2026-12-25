extends SceneTree
## Daily tasks and achievements: three tasks a day, counters move them, the
## chest pays once; achievements pay once; the Görevler page shows them all.
## Also the celebrations: a finished building drops a banner, a level-up bursts.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_tasks.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var list: Array = gs.day_tasks()
	check(list.size() == 3, "three tasks a day")
	check(list[0]["id"] == "gifts", "the gift task is always there")
	for t in list:
		check(t["have"] == 0 and not t["done"], "tasks start at zero")
		check(not t["id"] in ["trained", "trades", "researched"], "only tasks the new town can do")
	check(not gs.can_claim_tasks(), "the chest stays shut")
	check(gs.claim_tasks().is_empty(), "a shut chest pays nothing")
	for t in list:
		gs._count(t["id"], int(t["need"]))
	check(gs.tasks_done(), "counters finish the tasks")
	check(gs.rewards_waiting() >= 1, "a waiting reward is counted")
	var before: int = gs.amount("akce")
	var got: Dictionary = gs.claim_tasks()
	check(not got.is_empty() and gs.amount("akce") == before + int(got["akce"]), "the chest pays")
	check(gs.claim_tasks().is_empty(), "the chest pays once a day")
	# Tomorrow brings new tasks from fresh counters.
	gs.clock_offset += 86400.0
	for t in gs.day_tasks():
		check(t["have"] == 0, "tomorrow's tasks start again")
	check(not bool(gs.tasks.get("claimed", true)), "tomorrow's chest is shut")
	# Achievements.
	gs._count("gifts", 25)
	var ach: Dictionary = {}
	for a in gs.achievement_list():
		if a["id"] == "gifts_25":
			ach = a
	check(ach.get("done", false) and not ach.get("claimed", true), "an achievement is reached")
	check(gs.achievement_list()[0]["done"], "reached achievements come first")
	before = gs.amount("akce")
	check(not gs.claim_achievement("gifts_25").is_empty() and gs.amount("akce") > before, "an achievement pays")
	check(gs.claim_achievement("gifts_25").is_empty(), "an achievement pays once")
	check(gs.claim_achievement("divan_10").is_empty(), "an unreached achievement pays nothing")
	# Counters come from play.
	var builds := int(gs.stats.get("builds", 0))
	gs.resources["kereste"] = 5000.0
	gs.resources["mermer"] = 5000.0
	gs.resources["akce"] = 50000.0
	gs.start_upgrade("slot_01")
	check(int(gs.stats.get("builds", 0)) == builds, "an upgrade does not count while it is being built")
	gs.finish_now("slot_01")
	check(int(gs.stats.get("builds", 0)) == builds + 1, "a finished upgrade counts")
	gs.save_game()
	var saved_tasks: Dictionary = gs.tasks.duplicate(true)
	gs.new_game()
	check(gs.load_game(), "the save loads")
	check(gs.tasks == saved_tasks, "today's tasks survive a save")
	check("gifts_25" in gs.achievements, "claimed achievements survive a save")
	# The page.
	root.size = Vector2i(1280, 720)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 4:
		await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	var btn: Control = hud.nav.get_node("TasksButton")
	check(btn.is_visible_in_tree(), "Görevler is in the menu")
	btn.pressed.emit()
	for i in 3:
		await process_frame
	var dlg: Control = hud.dialog
	check(dlg.visible and dlg.is_page(), "Görevler opens as a page")
	check(dlg.find_child("Task_gifts", true, false) != null, "today's tasks are listed")
	check(dlg.find_child("Chest", true, false) != null, "the chest is shown")
	var tab: Button = dlg.find_child("Tab_basari", true, false)
	tab.pressed.emit()
	for i in 2:
		await process_frame
	check(dlg.find_child("Ach_divan_3", true, false) != null, "achievements are listed")
	# Celebrations.
	var cel: Control = hud.celebration
	hud._on_job_finished({"building": "divan", "target_level": 3, "plot": "slot_01", "city_index": gs.current, "city": "x"})
	await process_frame
	check(cel.get_node_or_null("Banner") != null, "a finished building drops a banner")
	cel.level_up(4)
	await process_frame
	check(cel.get_node_or_null("LevelUp") != null, "a level-up shows the burst")
	gs.delete_save()
	print("tasks_smoke: %s" % ("OK" if errors == 0 else "%d FAIL" % errors))
	quit(errors)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FAIL: ", what)
