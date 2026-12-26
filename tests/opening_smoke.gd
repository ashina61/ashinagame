extends SceneTree
## The way into the game: the light first scene loads the town behind the cover, the
## cover tells the truth about the server, and a new player leaves it with a name, a
## colour and an arma.
var errors := 0
var gs: Node
var net: Node

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ", what)

func _initialize() -> void:
	call_deferred("_run")

func frames(n := 3) -> void:
	for i in n:
		await process_frame

func until(done: Callable, seconds := 20.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while not done.call():
		if Time.get_ticks_msec() > end:
			return false
		await process_frame
	return true

func boot() -> Node:
	var b: Node = load("res://scenes/boot.tscn").instantiate()
	root.add_child(b)
	return b

func _run() -> void:
	gs = root.get_node("GameState")
	net = root.get_node("Online")
	gs.save_path = "user://test_opening_%d.json" % OS.get_process_id()
	gs.new_game()
	root.size = Vector2i(540, 1200)
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/boot.tscn", "the game starts with the light scene")
	await _new_player()
	await _back_again()
	await _with_server()
	gs.delete_save()
	print("opening_smoke errors=", errors)
	quit(1 if errors > 0 else 0)

func _new_player() -> void:
	var b := boot()
	var gone: WeakRef = weakref(b)   # a lambda must not hold what is freed
	await frames()
	var o: Control = b.opening
	check(o._bar.value < 0.9 and b.main == null, "the cover is there before the town")
	check(await until(func(): return o._entry != null), "the loading ends")
	check(b.main != null and not b.main.visible and not b.main.get_node("UI").visible, "the town sleeps behind the cover")
	check(o._pill.get_node("Row/State").text == "Hazırlanıyor", "no made-up server state")
	check(o._entry.has_node("Law") and not o._entry.has_node("Who"), "a new player sees the policy line")
	check(b._layer != null and root.get_visible_rect().encloses(o._entry.get_global_rect()), "everything is on the screen")
	for page in ["news", "servers", "account", "law"]:
		o.call("open_" + page)
		await frames()
		var paper: Control = o._sheet.get_node("Page")
		check(root.get_visible_rect().encloses(paper.get_global_rect()), page + " fits the screen")
		check(o.go_back() and o._sheet == null, page + " closes with back")
	check(not o._unread(), "read news stay read")
	check(not o.go_back(), "then back leaves the game")
	o._entry.get_node("Enter").pressed.emit()
	await frames()
	var story: Control = o.get_node("Prologue")
	check(story._film != null, "the siege plays")
	story.find_child("Skip", true, false).pressed.emit()
	check(await until(func(): return story._talk != null, 3.0), "the Vezir comes")
	for i in 4:
		story._say()
	await frames()
	check(story._pick != null, "then name and sancak")
	check(gs._clean_name(story._name_edit.text) != "", "the offered name is a good one")
	for e in story.EPITHETS:
		for n in story.NAMES:
			check(gs._clean_name("%s %s" % [e, n]) != "", "good name %s %s" % [e, n])
	var card: Control = story._pick.get_node("Card")
	check(root.get_visible_rect().encloses(card.get_global_rect()), "the card fits the screen")
	story._name_edit.text = "!"
	story.find_child("Go", true, false).pressed.emit()
	check(not bool(gs.profile.get("intro", false)), "a bad name does not pass")
	story._name_edit.text = "Yaman Elif"
	story.find_child("PickColour", true, false).pressed.emit()
	await frames()
	story.find_child("Flag_3", true, false).pressed.emit()
	story.find_child("Emblem_lale", true, false).pressed.emit()
	story.get_node("SancakPicker").close()
	await frames()
	story.find_child("Go", true, false).pressed.emit()
	check(await until(func(): return gone.get_ref() == null, 5.0), "the cover leaves")
	var main: Node = current_scene
	check(main != null and main.visible and main.get_node("UI").visible, "the town is awake")
	check(gs.profile["name"] == "Yaman Elif" and int(gs.profile["flag"]) == 3 and gs.profile["emblem"] == "lale", "name and sancak are kept")
	check(main.ui_hud.has_node("Tutor"), "the first lesson begins")
	main.free()

func _back_again() -> void:
	gs.set_tutor(-1)
	var b := boot()
	var gone: WeakRef = weakref(b)   # a lambda must not hold what is freed
	await frames()
	var o: Control = b.opening
	check(await until(func(): return o._entry != null), "it loads again")
	check(o._entry.has_node("Who") and not o._entry.has_node("Law"), "a returning player sees the own town")
	o._entry.get_node("Enter").pressed.emit()
	check(await until(func(): return gone.get_ref() == null, 5.0), "straight into the town")
	check(not current_scene.ui_hud.has_node("Tutor"), "without the story")
	# "Start again" goes back to the cover.
	gs.new_game()
	change_scene_to_file("res://scenes/boot.tscn")
	check(await until(func(): return current_scene != null and "opening" in current_scene and current_scene.name == "Boot", 5.0), "a new game starts at the cover")
	var again: Node = current_scene
	check(await until(func(): return again.opening._entry != null), "and loads the new town")
	check(again.opening._entry.has_node("Law"), "as a new player")
	again.free()
	current_scene.free()
	gs.profile["intro"] = true
	gs.set_tutor(-1)

## A server that is down: the player is asked, and may play on without it.
func _with_server() -> void:
	net.session_path = "user://test_opening_session.json"
	net.configure("http://test", "key")
	net.transport = func(_m, _p, _b, _h): return {"code": 0, "data": null}
	var b := boot()
	var gone: WeakRef = weakref(b)   # a lambda must not hold what is freed
	await frames()
	var o: Control = b.opening
	check(await until(func(): return o._entry != null), "it loads with a server too")
	o._entry.get_node("Enter").pressed.emit()
	check(await until(func(): return o._sheet != null, 5.0), "a dead server is told")
	check(o._pill.get_node("Row/State").text == "Ulaşılamıyor", "and shown on the cover")
	o.find_child("Again", true, false).pressed.emit()
	await frames(1)
	check(await until(func(): return o._sheet != null, 5.0), "trying again asks again")
	o.find_child("Offline", true, false).pressed.emit()
	check(await until(func(): return gone.get_ref() == null, 5.0), "the game goes on without it")
	current_scene.free()
	net.configure("", "")
