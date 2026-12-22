extends SceneTree

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gd = root.get_node("GameData")
	var gs = root.get_node("GameState")
	gs.save_path = "user://plot_fit_test.json"
	gs.new_game()
	var city = load("res://scenes/city_map.tscn").instantiate()
	root.add_child(city)
	var checked := {}
	var count := 0
	var failures := 0
	for p in gd.plots:
		var slot = city.slot_by_id(p.id)
		for other in city.get_node("Slots").get_children():
			if other == slot:
				continue
			var delta: Vector2 = (slot.position - other.position).abs()
			if Vector2(delta.x, 2 * delta.y).length() < (slot.footprint().x + other.footprint().x) / 2:
				print("FAIL: overlap ", p.id, other.slot_id)
				failures += 1
		for id in gd.buildings:
			if not gd.fits_plot(id, p.id) or (id == "divan") != (p.id == "slot_01"):
				continue
			count += 1
			for level in [1, 6, 13]:
				var tex = gd.building_texture(id, level)
				slot.apply_state(id, level, id, "", tex)
				if not tex or not tex.resource_path.ends_with(".png") or not slot.art.position.is_equal_approx(-Vector2(128,186)*slot.art.scale*tex.get_width()/256.0) or not is_equal_approx(slot.art.scale.x*180*tex.get_width()/256.0, slot.footprint().x):
					print("FAIL: anchor ", id, p.id)
					failures += 1
					continue
				if not checked.has(tex):
					checked[tex] = true
					var img = tex.get_image()
					if img.is_compressed():
						img.decompress()
					var outside := 0
					var used: Rect2i = img.get_used_rect()
					var k: float = img.get_width() / 256.0   # 1x art is 256 wide, 2x is 512
					var harbour: bool = gd.buildings[id].plot == "coast"   # slipway and jetty run down into the sea
					for y in range(used.position.y, used.end.y, 2):
						for x in range(used.position.x, used.end.x, 2):
							var down := 0.0 if harbour else 2 * maxf(0, y/k-186)
							if Vector2(x/k-128, down).length_squared()>8100 and img.get_pixel(x,y).a>0.1:
								outside += 1
					if outside or used.size.x < 120 * k:
						print("FAIL: pixels ", id, outside)
						failures += 1
				for other in city.get_node("Slots").get_children():
					if other != slot and slot.hit_art(other.get_global_transform_with_canvas().origin):
						print("FAIL: obscured ", id, p.id, other.slot_id)
						failures += 1
	print("placements ",count," textures ",checked.size()," failures ",failures)
	quit(1 if failures or checked.size()!=3*gd.buildings.size() or count!=555 else 0)
