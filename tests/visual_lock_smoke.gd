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
	check(absf(art.scale.x * slots[0].art_footprint_width - 169.0) < 0.01, "standard on-map width")
	check(not slots[0].get_node("Box").visible, "palace replaces cube")
	var island: Sprite2D = map.get_node("IslandArt")
	check(island.visible and island.texture.get_size() == Vector2(1536, 1024), "island art below slots")
	var by_index := {0: "palace", 1: "divan", 2: "bedesten", 4: "kisla", 5: "medrese", 6: "ambar"}
	for i in range(slots.size()):
		var slot := slots[i]
		var sprite: Sprite2D = slot.get_node("Art")
		var box: Control = slot.get_node("Box")
		var label: Label = slot.get_node("Label")
		if by_index.has(i):
			var expected := "res://assets/buildings/%s_lvl1.png" % by_index[i]
			check(sprite.texture != null and sprite.texture.resource_path == expected, "correct art %d" % i)
			check(sprite.texture.get_size() == Vector2(256,256), "uniform PNG %d" % i)
			check(sprite.texture.get_image().get_pixel(0,0).a == 0.0, "transparent PNG %d" % i)
			check(absf(sprite.scale.x * slot.art_footprint_width - 169.0) < 0.01, "uniform scene footprint %d" % i)
			check((sprite.position + sprite.scale * slot.art_anchor).length() < 0.01, "uniform anchor %d" % i)
			check(not box.visible and not label.visible, "no grey box over art %d" % i)
			for j in range(slots.size()):
				if i != j:
					var other_center: Vector2 = slots[j].get_global_transform_with_canvas().origin
					check(not slot.hit_art(other_center), "sprite %d must not cover neighbor %d center" % [i,j])
		elif slot.building_level == 0:
			check(sprite.texture == null and not box.visible and not label.visible, "uncluttered empty diamond %d" % i)
			var at: Transform2D = slot.get_global_transform_with_canvas()
			check(slot.hit_base(at * Vector2(80,0)), "diamond edge %d" % i)
			check(not slot.hit_base(at * Vector2(80,35)), "outside diamond corner %d" % i)
		else:
			check(sprite.texture == null and box.visible, "special plots remain greyboxes %d" % i)
	camera.zoom = Vector2.ONE * 0.65
	camera.force_update_scroll()
	await process_frame
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Ilk-Parti-Ada.png") == OK, "island capture")
	camera.zoom = Vector2.ONE * 1.10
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
		check(root.get_texture().get_image().save_png("/tmp/Payitaht-Ilk-Parti-Yakin.png") == OK, "palace capture")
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
