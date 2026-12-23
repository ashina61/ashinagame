extends SceneTree
## The wide sea: every island has its own coordinate, first players get close
## islands, the sheet of coordinates finds its way, only what is seen is drawn.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		push_error(title)
		print("FAIL: ", title)

func _test() -> void:
	var data: Node = root.get_node("GameData")
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://sea_smoke.json"
	gs.new_game()
	var ids: Array = data.island_ids()
	check(ids.size() >= 500, "room for hundreds of governors, got %d islands" % ids.size())
	var cells := {}
	var spots := 0
	for id in ids:
		var cell: Vector2i = data.island_grid(id)
		check(not cells.has(cell), "two islands on %s" % cell)
		cells[cell] = id
		check(Rect2i(Vector2i.ONE, data.sea_size()).has_point(cell), "%s lies outside the sea" % id)
		check(data.island_at(cell) == id, "%s is not found by its coordinate" % id)
	for good in ["mermer", "kahve", "cini", "guherchile"]:
		var n := 0
		for id in ids:
			n += int(data.island_brief(id).get("resource", "") == good)
		check(n > ids.size() / 6, "enough %s islands" % good)
	# Nearer is quicker, and even the far corner can be reached.
	var home: String = gs.city["island"]
	var near := ""
	var far := ""
	for id in ids:
		if id == home:
			continue
		var d: float = Vector2(data.island_grid(id) - data.island_grid(home)).length()
		if near == "" or d < Vector2(data.island_grid(near) - data.island_grid(home)).length():
			near = id
		if far == "" or d > Vector2(data.island_grid(far) - data.island_grid(home)).length():
			far = id
	check(gs.travel_seconds(home, near) < gs.travel_seconds(home, far), "far islands take longer")

	var game: Node2D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 5:
		await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	hud.dialog.close()
	var chart: Control = hud.sea_chart
	check(not chart.visible, "no coordinates over the city")
	game.show_view("world")
	await process_frame
	var here: Vector2i = data.island_grid(home)
	check(chart.visible and chart.chip.text == "%d : %d" % [here.x, here.y], "the sea opens at home, chip says %s" % chart.chip.text)
	await chart.toggle()
	check(chart.panel.visible, "the chart opens")
	chart.field_x.text = str(data.island_grid(far).x)
	chart.field_y.text = str(data.island_grid(far).y)
	chart._go_typed()
	for i in 3:
		await process_frame
	check(not chart.panel.visible and chart._centre.distance_to(data.island_grid(far)) < 6.0, "a typed coordinate is reached, now at %s" % chart._centre)
	check(hud.bottom_panel.visible, "the island there is chosen")
	hud.upgrade_btn.pressed.emit()
	for i in 3:
		await process_frame
	check(game.current_view() == "island" and game.get_node("IslandMap").island_id == far, "and can be visited")
	check(not chart.visible, "the coordinates stay on the sea")
	gs.delete_save()
	print("sea_smoke: %s" % ("OK" if errors == 0 else "%d FAIL" % errors))
	quit(1 if errors else 0)
