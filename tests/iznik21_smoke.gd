extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_test")


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func frames() -> void:
	for i in 4:
		await process_frame


var d: Control


func snap(id):
	await frames()
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://" + id + ".png")


func click(x, y, end = null):
	var point = d.mobile.get_global_transform() * Vector2(x, y)
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = point if pressed or end == null else d.mobile.get_global_transform() * end
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		root.push_input(e, true)
	await frames()


func _test():
	var gs = root.get_node("GameState")
	gs.save_path = "user://test21.json"
	gs.new_game()
	root.get_node("Vip").force_local = true
	gs.set_player_name("Adem Bey")
	gs.set_flag(1)
	gs.set_emblem("kartal")
	gs.resources.merge({"kereste": 3200.0, "akce": 4500.0, "guherchile": 200.0}, true)
	for i in 3:
		gs.plots[["slot_02", "slot_09", "slot_23"][i]] = {
			"building": ["kisla", "medrese", "tersane"][i], "level": 1
		}
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames()
	d = game.get_node("UI/UiHud").dialog
	d.open_settings()
	await snap("profile")
	await click(300, 515)
	await snap("crest")
	await click(880, 208)
	await click(723, 503)
	check(gs.profile.emblem == "lale" and gs.profile.flag == 1 and d.mobile.page == "crest", "crest and color")
	await click(1055, 40)
	await click(1070, 42)
	await snap("settings")
	await click(193, 265)
	var was = gs.profile.notify.daily
	await click(1020, 424)
	check(gs.profile.notify.daily != was, "preference")
	await click(1225, 40)
	check(not d.visible, "closed")
	gs.ilim = 640.0
	d.open_medrese()
	await frames()
	var count = 0
	for i in 4:
		await click(400, 41)
		await click(436, 124 + i * 79)
		for id in d.mobile.nodes:
			var item = d.mobile.nodes[id]
			check(item[2].branch == d.mobile.branch and item[1] != null, "branch entry")
			count += 1
	check(count == 87, "all research")
	d.mobile.select_branch("iktisat")
	await click(140, 287)
	await create_timer(0.25).timeout
	await click(1020, 495)
	check(gs.has_research("olcu_tarti") and gs.ilim == 580, "research")
	await snap("study")
	await click(465, 192)
	await create_timer(0.25).timeout
	await snap("detail")
	await click(1020, 495)
	check(gs.has_research("kahve_ticareti") and gs.ilim == 400, "research cost")
	await click(810, 150, Vector2(504, 176))
	check(d.mobile.offset.x < 0 and d.mobile.selected == "", "pan without picking")
	d.open_army("kisla")
	await snap("army")
	await click(1125, 500, Vector2(150, 500))
	check(d.mobile.first > 0, "swipe units")
	await click(150, 500, Vector2(1125, 500))
	await click(141, 500)
	await click(548, 372)
	var n = d.mobile.quantity
	await click(1009, 372)
	check(gs.training_in("kisla").get("count", 0) == n and n == 9, "training")
	d.open_army("tersane")
	await frames()
	var ship = d.mobile.ids.find("kadirga")
	await click(141 + ship * 199, 500)
	await snap("sea")
	await click(1009, 372)
	check(gs.training_in("tersane").get("unit", "") == "kadirga", "shipyard")
	d.open_vip()
	await snap("berat")
	gs.profile.tugra = 100
	await click(698, 477)
	check(not gs.berat_active(), "first tap")
	await click(698, 477)
	check(gs.berat_active() and gs.tugra() == 60, "confirmed purchase")
	print("Iznik 21 failures ", failures)
	gs.delete_save()
	quit(failures)
