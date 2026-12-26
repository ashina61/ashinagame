extends SceneTree
## Weekly alliance tasks offline: three goals (treasury first), deeds counting toward
## them, the members' own pace, the personal share rule, rewards, the week's chest,
## no double rewards after leaving and joining again, a fresh week, saving, and the tab.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var al: Node = root.get_node("Alliance")
	al.force_local = true
	gs.save_path = "user://test_alliance_tasks.json"
	gs.clock_offset = 0.0
	gs.new_game()
	check(al.tasks().is_empty(), "no tasks outside an alliance")

	# Picking: the treasury plus two different goals, the same every time.
	for id in ["s1", "s2", "p1", "42"]:
		for week in range(2900, 2912):
			var keys: Array = al.week_keys(id, week)
			check(keys.size() == 3 and keys[0] == "hazine" and keys[1] != keys[2] and keys[1] != "hazine", "three goals for %s/%d" % [id, week])
	check(al.week_keys("s3", 2905) == al.week_keys("s3", 2905), "same pick every time")

	gs.plots["slot_06"] = {"building": "kervansaray", "level": 1}
	var open_id := ""
	for a in al.listing():
		if a["open"] and open_id == "":
			open_id = a["id"]
	check(await al.join(open_id) == "", "joins an alliance")
	# Start of the week: the others have not begun yet.
	gs.clock_offset += float(604800 - gs.week_left()) * -1.0 + 60.0
	var t: Dictionary = al.tasks()
	check(t["list"].size() == 3 and t["list"][0]["key"] == "hazine", "three tasks, treasury first")
	check(t["left"] > 600000, "a fresh week")
	var members: int = al.mine()["members"].size()
	check(t["list"][0]["goal"] == 3000 * maxi(3, members), "goal grows with the members")
	check(t["list"].all(func(x): return x["state"] == "open" and x["mine"] == 0), "nothing done yet")

	# Treasury: akçe goes in, the share grows.
	gs.resources["akce"] = 10000.0
	check(await al.give_treasury(2000) == "", "gives to the treasury")
	check(gs.amount("akce") == 8000, "akçe taken")
	check(al.tasks()["list"][0]["mine"] == 2000, "share counted")
	check(await al.give_treasury(999999) != "", "cannot give more than the purse")
	check(await al.claim_task("hazine") != "", "an open goal pays nothing")

	# Deeds of the week count; others do not.
	var k1: String = t["list"][1]["key"]
	var other := ""
	for k in al.TASK_POOL:
		if not k in al.week_keys(open_id, gs.week_number()):
			other = k
	gs._count(k1, 1)
	check(al.tasks()["list"][1]["mine"] == 1, "a deed of the week counts")
	gs._count(other, 5)
	check(al.tasks()["list"].all(func(x): return x["key"] != other), "other deeds are not goals")

	# End of the week: the others have done most of it.
	gs.clock_offset += float(gs.week_left()) - 120.0
	t = al.tasks()
	check(t["list"].all(func(x): return x["total"] > x["goal"] / 2), "the members worked through the week")
	check(t["board"].size() == members and t["board"].any(func(x): return x["me"]), "everyone on the board")
	# Fill each goal; the treasury share is already enough.
	for row in t["list"]:
		var missing: int = int(row["goal"]) - int(row["total"])
		if row["key"] == "hazine":
			if missing > 0:
				gs.resources["akce"] = float(missing + 10)
				check(await al.give_treasury(missing) == "", "treasury filled")
		elif missing > 0:
			gs._count(row["key"], missing)
	t = al.tasks()
	check(t["list"].all(func(x): return x["total"] >= x["goal"]), "every goal reached")
	check(al.mine()["chat"].any(func(c): return String(c["text"]).begins_with("Görev tamamlandı")), "the chat hears of it")
	# Personal share: a goal reached by the others alone pays only those who helped.
	var weak := ""
	for row in t["list"]:
		if row["state"] == "short":
			weak = row["key"]
	if weak != "":
		check(await al.claim_task(weak) != "", "no reward without a share")
		gs._count(weak, int(al.tasks()["list"].filter(func(x): return x["key"] == weak)[0]["need"]))
	check(al.tasks()["list"].all(func(x): return x["state"] == "ready"), "all ready to claim")
	check(al.tasks()["bonus"]["state"] == "open", "chest waits for the three")
	var before: int = gs.amount("akce")
	check(await al.claim_task("hazine") == "", "treasury reward")
	check(await al.claim_task("hazine") != "", "only once")
	check(await al.claim_task(t["list"][1]["key"]) == "" and await al.claim_task(t["list"][2]["key"]) == "", "the other two")
	check(gs.amount("akce") > before, "rewards paid")
	check(al.tasks()["bonus"]["state"] == "ready", "chest ready")
	check(await al.claim_bonus() == "", "chest opened")
	check(await al.claim_bonus() != "", "chest only once")

	# Leaving and coming back does not pay twice.
	check(await al.leave() == "", "leaves")
	check(await al.join(open_id) == "", "joins again")
	check(al.tasks()["list"].all(func(x): return x["state"] == "claimed"), "rewards stay taken this week")

	# Saved with the game.
	gs.save_game()
	gs.load_game()
	check(al.tasks()["bonus"]["state"] == "claimed", "kept after loading")

	# A new week: new goals, a clean slate.
	gs.clock_offset += 600.0
	t = al.tasks()
	check(t["left"] > 600000 and t["list"].all(func(x): return x["state"] == "open" and x["mine"] == 0), "a new week starts clean")

	# The tab.
	var hud: Node = load("res://scenes/ui_hud.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	var dialog: Control = hud.dialog
	dialog.open_alliance()
	await process_frame
	for place in ["GoTasks", "GoMembers", "GoYurt", "GoForts", "GoAid", "GoChat", "GoPurse", "GoSearch", "GoManage"]:
		check(dialog.body.find_child(place, true, false) != null, "the camp leads to " + place)
	check(dialog.body.find_child("GoTasks", true, false) != null, "overview points to the tasks")
	dialog.body.find_child("GoTasks", true, false).pressed.emit()
	await process_frame
	dialog.body.find_child("Goal_hazine", true, false).pressed.emit()
	await process_frame
	check(dialog.body.find_child("Task_hazine", true, false) != null, "treasury card")
	check(dialog.body.find_child("Task_bonus", true, false) != null, "chest card")
	check(dialog.body.find_child("Board", true, false) != null, "contribution board")
	gs.resources["akce"] = 5000.0
	var give: Button = dialog.body.find_child("Give_500", true, false)
	check(give != null and not give.disabled, "give button")
	give.pressed.emit()
	await process_frame
	await process_frame
	check(gs.amount("akce") == 4500, "button gives akçe")

	gs.delete_save()
	print("Alliance tasks: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
