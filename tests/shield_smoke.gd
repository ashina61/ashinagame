extends SceneTree
## The Sultan's protection: the Vezir asks before the Divan level that ends it, on every road to
## that level; when it stands he says so once, and the protection never comes back.

var errors := 0
var gs: Node
var hud: Node
var game: Node
var divan := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(720, 1280)
	await process_frame
	gs = root.get_node("GameState")
	gs.save_path = "user://test_shield.json"
	gs.new_game()
	gs.quest_step = 99
	gs.stats["practice_asked"] = 1
	divan = gs.plot_with("divan")
	var last: int = gs.shield_divan()
	_rich(last - 2)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await frames(5)
	hud = game.get_node("UI/UiHud")
	hud.dialog.close()
	await frames(2)

	# Two levels before: no question. In line behind it: a question.
	check(gs.shielded() and not gs.ends_shield(divan), "nobody warns too early")
	game.focus_plot(divan)
	await frames(3)
	hud.upgrade_btn.pressed.emit()
	await frames(2)
	check(not hud.has_node("ShieldCard") and gs.job_for(divan)["target_level"] == last - 1, "an earlier level just starts")
	check(gs.ends_shield(divan), "the next one in the line is the last")
	gs.cancel_job(divan)

	# On the building card: no is no, yes starts it.
	_rich(last - 1)
	game.focus_plot(divan)
	await frames(3)
	hud.upgrade_btn.pressed.emit()
	await frames(3)
	var card := _card()
	check(card != null and gs.job_for(divan).is_empty(), "the card asks first")
	if card == null:
		return _done()
	check(root.get_visible_rect().encloses(card.find_child("Card", true, false).get_global_rect()), "it is on the screen")
	check(hud.go_back() and gs.job_for(divan).is_empty(), "the back key says no")
	await frames(2)
	check(not hud.has_node("ShieldCard") and gs.shielded(), "and all is as it was")

	# On the Divan's own page.
	hud.dialog.open_building(divan)
	await frames(3)
	hud.dialog.body.find_child("LevelUp", true, false).pressed.emit()
	await frames(2)
	card = _card()
	check(card != null and gs.job_for(divan).is_empty(), "the page asks too")
	if card == null:
		return _done()
	check(card.get_index() > hud.dialog.get_index(), "over the page")
	card.find_child("Later", true, false).pressed.emit()
	await frames(2)
	hud.dialog.close()

	# Into the line when the goods are missing.
	for res in gs.resources:
		gs.resources[res] = 0.0
	game.focus_plot(divan)
	await frames(3)
	hud.upgrade_btn.pressed.emit()
	await frames(2)
	card = _card()
	check(card != null and gs.realm.planned_levels(divan) == 0, "the line asks as well")
	if card == null:
		return _done()
	card.find_child("Go", true, false).pressed.emit()
	await frames(2)
	check(gs.realm.planned_levels(divan) == 1 and not gs.ends_shield(divan), "agreed: it waits in the line, asked once")
	gs.realm.remove_plan(0)
	_rich(last - 1)
	hud.upgrade_btn.pressed.emit()
	await frames(2)
	_card().find_child("Go", true, false).pressed.emit()
	await frames(2)
	check(not gs.job_for(divan).is_empty() and gs.shielded(), "at work, still protected")
	hud.close_panel()

	# It stands: said once, for good.
	gs.clock_offset += float(gs.job_for(divan)["finish"]) - gs.now() + 1.0
	gs.advance()
	check(not gs.shielded() and gs.shield_word_due(), "the protection ends with the level")
	var kept: Dictionary = gs.to_dict()
	hud._refresh_quick()
	await frames(2)
	card = _card()
	check(card != null and card.over and not gs.shield_word_due(), "the player is told")
	if card:
		card.answer(false)
	await frames(2)
	hud._refresh_quick()
	check(_card() == null, "once")
	gs.plots[divan]["level"] = 3
	check(not gs.shielded(), "it does not come back")
	gs.from_dict(kept)
	check(gs.shield_word_due(), "a player who was away hears it when he returns")
	gs.shield_word_said()
	kept["stats"].erase("shield_off")
	kept["stats"].erase("shield_word")
	gs.from_dict(kept)
	check(not gs.shield_word_due() and not gs.shielded(), "an old grown state hears nothing")
	_done()

func _rich(level: int) -> void:
	gs.plots[divan]["level"] = level
	gs.plot_changed.emit(divan)
	for res in gs.resources:
		gs.resources[res] = 90000.0

func _card() -> Control:
	return hud.get_node_or_null("ShieldCard")

func _done() -> void:
	gs.delete_save()
	print("shield_smoke: %d failures" % errors)
	quit(1 if errors else 0)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error("FAIL: " + what)
