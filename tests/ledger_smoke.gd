extends SceneTree
var errors := 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		errors += 1
		push_error(msg)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_ledger.json"
	gs.new_game()
	var old: Dictionary = gs.to_dict()
	for key in ["tugra", "ledger_until", "reward_level"]:
		old.profile.erase(key)
	check(gs.from_dict(old) and gs.profile.tugra == 20, "old profile migration")
	check(gs.claim_level_reward() and not gs.claim_level_reward(), "one reward per level")
	var balance: int = gs.profile.tugra
	check(gs.activate_ledger() and not gs.activate_ledger(), "no double activation")
	check(gs.load_game() and gs.ledger_active() and gs.profile.tugra == balance - gs.LEDGER_COST, "restore ledger")
	check(not gs.claim_level_reward(), "no replay after load")
	root.size = Vector2i(740, 340)
	gs.set_player_name("MuhteşemSüleyman")
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	var d: Control = hud.dialog
	for key in ["kereste", "mermer", "kahve", "cini", "guherchile", "akce"]:
		gs.resources[key] = 1255000.0
	hud._refresh_resources()
	d.open_settings("ledger")
	for i in 5:
		await process_frame
	var bar: Control = hud.get_node("TopBar")
	check(not bar.get_global_rect().intersects(hud.profile_btn.get_global_rect()), "top bar fits")
	check(d._live_labels.has("ledger_0") and gs.current == 0, "report keeps city")
	gs.clock_offset += gs.LEDGER_SECONDS + 1
	await process_frame
	await process_frame
	check(not gs.ledger_active() and not d._live_labels.has("ledger_0"), "expiry closes report")
	gs.profile.tugra = 0
	check(not gs.activate_ledger(), "insufficient funds")
	d.close()
	gs.profile.intro = true
	var menu: Control = load("res://scripts/ui/opening.gd").new()
	root.add_child(menu)
	await create_timer(3.1).timeout
	var enter: Button = menu.get_node("Entry/Enter")
	check(menu.find_child("Store", true, false) == null, "no dead sign-in button while accounts are closed")
	check(root.get_visible_rect().encloses(enter.get_global_rect()), "entry reachable")
	enter.pressed.emit()
	await create_timer(0.65).timeout
	check(not is_instance_valid(menu), "entry closes")
	gs.delete_save()
	print("Ledger failures ", errors)
	quit(errors)
