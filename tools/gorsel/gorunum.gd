extends SceneTree
## All ten looks of every building in one small sheet for the building page, and the painted
## part of every building picture. Run again after a building picture changes:
##   godot --headless -s tools/gorsel/gorunum.gd
## -> assets/ui/gorunum/<building>.webp (five looks to a row), data/building_bounds.json

const CELL := Vector2i(200, 160)

func _initialize() -> void:
	_draw.call_deferred()

func _draw() -> void:
	var gd: Node = root.get_node("GameData")
	var bounds := {}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui/gorunum"))
	for id in gd.buildings:
		if gd.building(id).get("art", []).is_empty():
			continue
		var sheet := Image.create_empty(CELL.x * 5, CELL.y * ceili(gd.tier_levels.size() / 5.0), false, Image.FORMAT_RGBA8)
		for i in gd.tier_levels.size():
			for sea in [false, true]:
				var path: String = gd.building_art_path(id, gd.tier_levels[i], sea)
				if bounds.has(path.trim_prefix(gd.ART_DIR)):
					continue
				var img := Image.load_from_file(path)
				img.convert(Image.FORMAT_RGBA8)
				var r := img.get_used_rect()
				r = r.grow(6).intersection(Rect2i(Vector2i.ZERO, img.get_size())) if r.has_area() else Rect2i(Vector2i.ZERO, img.get_size())
				bounds[path.trim_prefix(gd.ART_DIR)] = [r.position.x, r.position.y, r.size.x, r.size.y]
			var file: String = gd.building_art_path(id, gd.tier_levels[i])
			var b: Array = bounds[file.trim_prefix(gd.ART_DIR)]
			var pic := Image.load_from_file(file)
			pic.convert(Image.FORMAT_RGBA8)
			pic = pic.get_region(Rect2i(b[0], b[1], b[2], b[3]))
			var k := minf((CELL.x - 4.0) / pic.get_width(), (CELL.y - 4.0) / pic.get_height())
			pic.resize(roundi(pic.get_width() * k), roundi(pic.get_height() * k), Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i(i % 5, i / 5) * CELL + (CELL - pic.get_size()) / 2)
		sheet.save_webp("res://assets/ui/gorunum/%s.webp" % id, true, 0.92)
	var out := FileAccess.open("res://data/building_bounds.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(bounds, "", true).replace("],", "],\n") + "\n")
	print(bounds.size(), " pictures")
	quit()
