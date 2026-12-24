extends SceneTree

var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		failures += 1

func frames():
	for i in 4:
		await process_frame

func touch(p: Vector2):
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=p
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,true)
	await frames()

func run():
	var gs=root.get_node("GameState")
	var al=root.get_node("Alliance")
	al.force_local=true
	gs.save_path="user://test22.json"
	gs.new_game()
	var game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames()
	var hud=game.get_node("UI/UiHud")
	var city=game.get_node("CityMap")
	var d=hud.dialog
	for resolution in [Vector2i(873,393),Vector2i(1280,720)]:
		root.size=resolution
		await frames()
		city._on_slot_selected(city.slot_by_id("slot_01"))
		await frames()
		var wood=gs.amount("kereste")
		var review=hud.picks.get_node("Review")
		for child in hud.picks.get_children():
			check(root.get_visible_rect().encloses(child.get_global_rect()),"inside phone: "+child.name)
		await touch(review.get_global_rect().get_center())
		check(hud.bottom_panel.visible and not hud.picks.visible,"upgrade review")
		check(gs.amount("kereste")==wood and gs.job_for("slot_01").is_empty(),"no automatic purchase")
		hud.close_panel()
	gs.delete_save()
	print("Iznik22 failures ",failures)
	quit(failures)
