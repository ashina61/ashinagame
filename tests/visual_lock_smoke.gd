extends SceneTree

var errors := 0
func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var map: Node2D = game.get_node("CityMap")
	var slots := map.get_node("Slots").get_children()
	var hud: Control = game.get_node("UI/UiHud")
	var panel: Control = hud.get_node("BottomPanel")
	var camera: Camera2D = game.get_node("Camera2D")
	var art: Sprite2D = slots[0].get_node("Art")
	check(slots.size() == 24, "24 plots unchanged")
	check(art.texture != null and art.texture.get_size() == Vector2(256,256), "256x256 palace")
	var sprite_image := art.texture.get_image()
	check(sprite_image.get_pixel(0, 0).a == 0.0, "transparent sprite corner")
	check(sprite_image.get_pixel(128, 180).a > 0.9, "opaque at palace wall")
	check((art.position + art.scale * slots[0].art_anchor).length() < 0.01, "foundation anchor equals plot origin")
	check(absf(art.scale.x * slots[0].art_footprint_width - 130.0) < 0.01, "standard on-map width")
	check(not slots[0].get_node("Box").visible, "palace alone replaces cube")
	var island: Sprite2D = map.get_node("IslandArt")
	check(island.visible and island.texture.get_size() == Vector2(1536, 1024), "island art below slots")
	for i in range(1, slots.size()):
		check(slots[i].get_node("Art").texture == null, "no other building artwork: %d" % i)
		check(slots[i].get_node("Box").visible, "grey fallback: %d" % i)
	camera.zoom = Vector2.ONE * 0.65
	camera.force_update_scroll()
	await process_frame
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama2-Ada.png") == OK, "island capture")
	camera.zoom = Vector2.ONE * 1.31
	camera.position = slots[0].position + Vector2(0,-25)
	camera.force_update_scroll()
	await process_frame
	var roof_position := art.get_global_transform_with_canvas() * Vector2(128,138)
	check(not slots[0].hit_base(roof_position) and slots[0].hit_art(roof_position), "roof clickable outside base")
	click(roof_position, true)
	check(not panel.visible, "does not select before release")
	click(roof_position, false)
	await process_frame
	check(panel.visible and slots[0].is_selected, "palace roof opens the panel and highlights")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama2-Saray.png") == OK, "palace capture")
	print("Visual lock smoke: ",errors," failures")
	quit(1 if errors else 0)

func click(p: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.position = p
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	root.push_input(e, true)

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		push_error(title)
