extends SceneTree

var errors := 0
func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var compact := "--compact" in OS.get_cmdline_user_args()
	var capture := "--capture" in OS.get_cmdline_user_args()
	root.size = Vector2i(740, 300) if compact else Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	var panel: PanelContainer = hud.get_node("BottomPanel")
	var top: PanelContainer = hud.get_node("TopBar")
	var row: HBoxContainer = top.get_node("Margin/HBox")
	var slots: Array[Node] = game.get_node("CityMap/Slots").get_children()
	var camera: Camera2D = game.get_node("Camera2D")
	var viewport_box := root.get_visible_rect()
	check(row.get_child_count() == 4, "four resource chips")
	for chip in row.get_children():
		var item: HBoxContainer = chip.get_node("Margin/Row")
		check(item.get_node("Icon").texture != null, "loaded icon: " + str(chip.name))
		check(item.get_node("Value").text == "—", "unknown stays blank")
		check(viewport_box.encloses(item.get_global_rect()), "resource stays in frame")
	hud.set_resource_amounts({"wood": 0, "marble": 42})
	check(row.get_node("Wood/Margin/Row/Value").text == "0", "zero is known")
	check(row.get_node("Marble/Margin/Row/Value").text == "42", "model value displays")
	hud.set_resource_amounts({})
	check(not panel.visible, "inspector is hidden initially")

	camera.zoom = Vector2.ONE * 0.91
	camera.position = Vector2(0, -20)
	camera.force_update_scroll()
	await process_frame
	var p: Vector2 = slots[0].get_global_transform_with_canvas().origin
	click(p)
	await process_frame
	check(panel.visible and hud.title_label.text == "Payitaht Sarayı", "building opens real inspector")
	var thumb := hud.preview.texture as AtlasTexture
	check(thumb != null and thumb.atlas == slots[0].art_texture, "building's own atlas shown")
	check(hud.meta_label.text.contains("Seviye 1"), "current level shown")
	check(panel.get_global_rect().size.y <= viewport_box.size.y * 0.17, "inspector is below 17% of height")
	for button in [hud.upgrade_btn, hud.close_btn]:
		check(viewport_box.encloses(button.get_global_rect()), "buttons fit completely")
		check(button.get_global_rect().size.y >= 76, "logical button height has touch room")
	if capture and not compact:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama3-Saray.png") == OK, "palace screenshot")
	click(hud.upgrade_btn.get_global_rect().get_center())
	await process_frame
	check(slots[0].building_level == 2 and hud.meta_label.text.contains("Seviye 2"), "demo updates one level")
	click(hud.close_btn.get_global_rect().get_center())
	await process_frame
	check(not panel.visible and not slots[0].is_selected, "close restores map and clears selection")

	p = slots[10].get_global_transform_with_canvas().origin
	click(p)
	await process_frame
	check(panel.visible and hud.title_label.text == "Boş Arsa", "empty plot opens the inspector")
	check(hud.preview.texture.resource_path.ends_with("plot.svg"), "empty plot icon")
	check(hud.upgrade_btn.text == "İnşa Et (Demo)", "empty plot has build action")
	if capture and compact:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama3-Arsa-740x300.png") == OK, "compact screenshot")
	print("HUD ",root.size,": ",errors," failures")
	quit(1 if errors else 0)

func click(p: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = p
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		root.push_input(e, true)

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		push_error(title)
