extends SceneTree
## The invitation to the first raid and the raid itself, walked through with real taps where the
## Serasker points; nothing of the player's is touched and the gift comes once.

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
	load("res://scripts/day_light.gd").fixed_hour = 14.0
	load("res://scripts/day_light.gd").fixed_rain = 0.0
	gs.save_path = "user://test_practice.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.set_tutor(-1)
	var after: int = data.quests.map(func(q): return q["id"]).find(gs.PRACTICE_AFTER) + 1
	gs.quest_step = after - 1
	check(not gs.practice_due(), "not before the advice of the bags")
	gs.quest_step = after
	check(gs.practice_due(), "then the Serasker asks")
	gs.stats["raids_won"] = 1
	check(not gs.practice_due(), "but not him who has fought")
	gs.stats.erase("raids_won")
	# Won with and without orders, whatever the dice say.
	for i in 6:
		var a: RefCounted = gs.practice_raid()
		a.pitch(a.best_pitch())
		a.line_up("saf")
		a.start()
		while not a.over:
			a.step()
		check(a.hilals() == 3, "the practice can be won by anyone (%d)" % i)
	root.size = Vector2i(600, 1332)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(4)
	var hud: Control = game.get_node("UI/UiHud")
	if hud.dialog.visible:
		hud.dialog.close()
	else:
		hud.dialog.open_reports()
		await frames(2)
		check(not hud.has_node("PracticeCard"), "never over an open page")
		hud.dialog.close()
	await frames(4)
	check(hud.has_node("PracticeCard"), "the invitation comes when the page is closed")
	if not hud.has_node("PracticeCard"):
		return _done(gs)
	await create_timer(0.4).timeout
	await snap("0_davet")
	var card: Control = hud.get_node("PracticeCard")
	check(root.get_visible_rect().encloses(card.find_child("Card", true, false).get_global_rect()), "the invitation is on the screen")
	check(game.get_node("UI/UiHud").go_back() and card.is_queued_for_deletion() and not gs.practice_due(), "the back key says later, and he does not ask twice")
	await frames(3)
	# From the menu, whenever he likes.
	hud.dialog.practice_wanted.emit()
	for i in 200:
		await process_frame
		if is_instance_valid(hud.raid_page) and hud.raid_page.has_node("Coach"):
			break
	var page: Control = hud.raid_page
	check(is_instance_valid(page) and page.practice, "the practice opens")
	var coach: Control = page.get_node("Coach")
	var wood: float = gs.amount("kereste")
	var units: Dictionary = gs.units_home().duplicate()
	var seen := []
	for i in 400:
		if not coach.visible or page.sim.over:
			break
		if not coach.step in seen:
			seen.append(coach.step)
			if coach.step == 3:
				await create_timer(2.5).timeout
			await create_timer(0.6).timeout
			await snap("%d_adim" % (coach.step + 1))
			check(root.get_visible_rect().encloses(coach._box.get_global_rect()), "words on the screen in step %d" % coach.step)
			check(not coach._box.get_global_rect().intersects(coach._hole), "words beside the lit place in step %d" % coach.step)
		if coach._hole.has_area():
			await tap(coach._hole.get_center())
		await create_timer(0.15).timeout
	check(seen == [0, 1, 2, 3, 4, 5, 6], "every word was said (%s)" % str(seen))
	page._speed = 24.0
	for i in 200:
		if page.sim.over:
			break
		await create_timer(0.1).timeout
	await create_timer(2.8).timeout
	await snap("9_son")
	check(page.sim.hilals() == 3 and not coach.visible, "won, and the Serasker is silent")
	check(gs.amount("kereste") >= wood + gs.PRACTICE_GIFT["kereste"] and gs.stats["practice"] == 1, "the first practice has its gift")
	check(gs.units_home() == units and gs.shielded() and int(gs.stats.get("raids_won", 0)) == 0 and gs.missions.is_empty(), "nothing of the player's was touched")
	wood = gs.amount("kereste")
	check(gs.finish_practice(page.sim).is_empty() and gs.amount("kereste") < wood + 100.0, "only once")
	page._leave()
	await frames(3)
	check(not is_instance_valid(hud.raid_page) and not hud.has_node("PracticeCard"), "back in the town")
	_done(gs)

func _done(gs: Node) -> void:
	gs.delete_save()
	print("practice_smoke: %d error(s)" % errors)
	quit(1 if errors else 0)

func snap(what: String) -> void:
	if shots != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s%s.png" % [shots, what])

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
