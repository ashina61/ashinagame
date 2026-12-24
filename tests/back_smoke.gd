extends SceneTree
## The phone's back button closes what is on top, step by step, and never shuts the game at once.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://back_save.json"
	gs.new_game()
	gs.profile["tutor"] = -1
	root.size = Vector2i(600, 1332)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 3:
		await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	var back := func(): game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not quit_on_go_back, "the engine does not quit by itself")
	hud.dialog.close()
	hud.dialog.open_cities()
	back.call()
	check(not hud.dialog.visible, "back closes the page")
	game.show_view("world")
	await create_timer(0.8).timeout
	hud.sea_chart.panel.show()
	back.call()
	check(not hud.sea_chart.panel.visible and game.current_view() == "world", "back closes the chart first")
	back.call()
	await create_timer(0.8).timeout
	check(game.current_view() == "city", "then it leads home")
	game.city_map._on_slot_selected(game.city_map.slot_by_id("slot_01"))
	await process_frame
	back.call()
	check(not hud.bottom_panel.visible and not hud.picks.visible, "back lets go of the building")
	hud.celebration.founded("Gül Limanı", "Kahveli Ada", func(): pass)
	back.call()
	check(not hud.celebration.town_card.visible, "back answers the new town card")
	back.call()
	check(game._leave_at > Time.get_ticks_msec(), "in the town the first press only asks")
	gs.delete_save()
	print("back button: ", "OK" if errors == 0 else "%d errors" % errors)
	quit(mini(errors, 1))

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error(what)
