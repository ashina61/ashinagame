extends SceneTree

var errors := 0
func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	# Each test starts from a fresh city and never touches the player's save.
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_save.json"
	gs.clock_offset = 0.0
	gs.new_game()
	# The art checks expect the eight-building showcase city of the prototype.
	var showcase := ["palace", "divan", "bedesten", "tersane", "kisla", "medrese", "ambar", "surlar"]
	for i in range(showcase.size()):
		gs.plots["slot_%02d" % (i + 1)] = {"building": showcase[i], "level": 12 if i == 0 else 1}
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
	check(slots.size() == 25, "25 plots unchanged")
	check(art.texture != null and art.texture.get_size() == Vector2(640,640), "640x640 palace")
	var sprite_image := art.texture.get_image()
	check(sprite_image.get_pixel(0, 0).a == 0.0, "transparent sprite corner")
	check(sprite_image.get_pixel(320, 450).a > 0.9, "opaque at palace wall")
	check((art.position + art.scale * slots[0].art_anchor).length() < 0.01, "foundation anchor equals plot origin")
	check(absf(art.scale.x * slots[0].art_footprint_width - 264.0 * slots[0].size_scale) < 0.01, "standard on-map width")
	check(not slots[0].get_node("Box").visible, "palace replaces cube")
	var island: Sprite2D = map.get_node("IslandArt")
	check(island.visible and island.texture.resource_path.begins_with("res://assets/map/city_ground"), "city ground art below slots")
	var by_index := {0: "palace", 1: "divan", 2: "bedesten", 3: "tersane", 4: "kisla", 5: "medrese", 6: "ambar", 7: "surlar"}
	for i in range(slots.size()):
		var slot := slots[i]
		var sprite: Sprite2D = slot.get_node("Art")
		var box: Control = slot.get_node("Box")
		var label: Label = slot.get_node("Label")
		if by_index.has(i):
			var expected := "res://assets/buildings/%s_lvl%d.png" % [by_index[i], 12 if i == 0 else 1]
			check(sprite.texture != null and sprite.texture.resource_path == expected, "correct art %d" % i)
			# Harbour art is taller: its jetty runs out into the sea.
			var tall := 830 if by_index[i] in ["tersane", "iskele"] else 640
			check(sprite.texture.get_size() == (Vector2(1280, 1280) if by_index[i] == "divan" else Vector2(640, tall)), "uniform PNG %d" % i)
			check(sprite.texture.get_image().get_pixel(0,0).a == 0.0, "transparent PNG %d" % i)
			check(absf(sprite.scale.x * slot.art_footprint_width - 264.0 * slot.size_scale) < 0.01, "uniform scene footprint %d" % i)
			check((sprite.position + sprite.scale * slot.art_anchor).length() < 0.01, "uniform anchor %d" % i)
			check(not box.visible and not label.visible, "no grey box over art %d" % i)
			for j in range(slots.size()):
				if i != j:
					var other_center: Vector2 = slots[j].get_global_transform_with_canvas().origin
					check(not slot.hit_art(other_center), "sprite %d must not cover neighbor %d center" % [i,j])
		elif slot.building_level == 0:
			check(sprite.texture == null and not box.visible and not label.visible, "uncluttered empty site %d" % i)
			var at: Transform2D = slot.get_global_transform_with_canvas()
			check(slot.hit_base(at * Vector2(80,0)), "inside the kerb %d" % i)
			check(not slot.hit_base(at * (Vector2(98, 40) if slot.straight else Vector2(80, 35))), "outside the kerb %d" % i)
		else:
			check(sprite.texture == null and box.visible, "special plots remain greyboxes %d" % i)
	check(slots[3].position.x > 0.0 and slots[3].position.y > 0.0, "shipyard is southeast")
	var shipyard: Sprite2D = slots[3].get_node("Art")
	check(slots[3].position.y > 250.0, "harbour plots sit on the southern quay")
	check(slots[7].position.y < -800, "gate stands at the northern edge")
	camera.zoom = Vector2.ONE * 0.65
	camera.force_update_scroll()
	await process_frame
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama2-Tamam.png") == OK, "island capture")
	camera.zoom = Vector2.ONE * 1.10
	camera.position = slots[0].position + Vector2(0,-25)
	camera.force_update_scroll()
	await process_frame
	var roof_position := art.get_global_transform_with_canvas() * (Vector2(0.5, 0.45) * art.texture.get_width())
	check(not slots[0].hit_base(roof_position) and slots[0].hit_art(roof_position), "roof clickable outside base")
	click(roof_position, true)
	check(not panel.visible, "does not select before release")
	click(roof_position, false)
	await process_frame
	check(panel.visible and slots[0].is_selected, "palace roof opens the panel and highlights")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama2-Sehir.png") == OK, "palace capture")
	if "--capture" in OS.get_cmdline_user_args():
		camera.zoom = Vector2.ONE * 1.26
		camera.position = slots[3].position + Vector2(25, -25)
		camera.force_update_scroll()
		await process_frame
		var dock_click := shipyard.get_global_transform_with_canvas() * Vector2(190, 208)
		click(dock_click, true)
		click(dock_click, false)
		await RenderingServer.frame_post_draw
		check(panel.visible and slots[3].is_selected, "dock itself opens Tersane")
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Asama2-Tersane.png") == OK, "shipyard capture")
	print("Visual lock smoke: ",errors," failures")
	quit(1 if errors else 0)

func land_or_sea(img: Image, ground: Sprite2D, point: Vector2) -> Color:
	var image_point := Vector2i(ground.to_local(point) + Vector2(img.get_size()) * 0.5)
	return img.get_pixelv(image_point)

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
