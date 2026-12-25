extends SceneTree
## The island's square offline: talk that comes with the hours, the player's own topics and
## the neighbours' answers, news of the island told once, who may speak, the page, the save.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_meydan.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var m: RefCounted = gs.meydan
	var isl: String = gs.city["island"]
	var list: Array = m.topics(isl)
	check(list.size() >= 3 and list.size() <= 6, "the square is not empty at first (%d)" % list.size())
	check(list.all(func(x): return not "{" in x["title"] and x["posts"].all(func(l): return not "{" in l["text"] and l["name"] != "")), "the words are filled in")
	check(list[0]["last"] >= list[-1]["last"], "newest word first")
	check(m.unread(isl) == list.size(), "all of it is new")
	m.seen(isl, int(list[0]["id"]))
	check(m.unread(isl) == list.size() - 1, "until it is read")
	gs.clock_offset += 86400.0
	check(m.topics(isl).size() > list.size(), "talk goes on")
	gs.clock_offset += 86400.0 * 90
	check(m.topics(isl).size() <= 24, "a long absence does not flood it")

	check(await m.start(isl, "genel", "a", "b") != "", "a topic needs words")
	check(await m.start(isl, "ticaret", "Kereste alırım", "Fazlası olan yazsın") == "", "opens a topic")
	var mine: Dictionary = m.topics(isl)[0]
	var id := int(mine["id"])
	check(mine["me"] and mine["answers"] == 0 and not mine["fresh"], "it stands on top")
	check(await m.say(isl, id, "Hemen") != "", "not too fast")
	gs.clock_offset += 60.0
	check(m.topics(isl)[0]["answers"] >= 1 and m.topics(isl)[0]["fresh"], "a neighbour answers")
	check(await m.say(isl, id, "  ") != "" and await m.say(isl, id, "Teşekkürler") == "", "and the player him")
	check(await m.drop(isl, int(m.topics(isl)[-1]["id"])) != "", "others' topics stay")

	var other: String = root.get_node("GameData").island_ids().filter(func(i): return i != isl)[0]
	check(m.check_speak(other) != "" and await m.start(other, "genel", "Selam", "Merhaba") != "", "no voice where he has no city")

	var res: String = gs.island_sites[isl].keys()[0]
	gs.island_sites[isl][res]["level"] = 4
	var told := func() -> int: return m.topics(isl).filter(func(x): return "4. seviye" in x["title"]).size()
	check(told.call() == 1 and told.call() == 1, "the island speaks of its works, once")

	var kept: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	kept["square"]["yok"] = {"topics": []}
	kept["square"][isl]["topics"].append({"id": 5})
	var n: int = m.topics(isl).size()
	check(gs.from_dict(kept) and m.topics(isl).size() >= n and m.topics(isl).all(func(x): return x.has("title")) and not m.topic(isl, id).is_empty() and not gs.square.has("yok"), "saved; broken parts left out (%d of %d, %s)" % [m.topics(isl).size(), n, gs.square.keys()])

	# The page.
	var hud: Control = load("res://scenes/ui_hud.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	var d = hud.dialog
	d.open_square(isl)
	await process_frame
	check(d.body.find_child("NewTopic", true, false) != null and d.body.find_child("Topic_%d" % id, true, false) != null, "the page lists them")
	d.body.find_child("Topic_%d" % id, true, false).pressed.emit()
	await process_frame
	await process_frame
	check(d.body.find_child("Say", true, false) != null and d.body.find_child("Drop", true, false) != null, "a topic opens")
	check(await m.drop(isl, id) == "" and m.topic(isl, id).is_empty(), "takes down his own")
	print("Square: %d failures" % errors)
	quit(1 if errors else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error("FAIL: " + what)
