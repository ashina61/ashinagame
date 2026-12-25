extends SceneTree
## Building pictures: every one has its painted part written down and its ten looks on a small
## sheet, big paintings are compressed on the graphics chip, and pages do not hoard pictures.

const BIG := ["map/city_ground", "map/city_ground_0l", "map/city_ground_6r", "map/ada/mermer", "map/world_sea", "map/sur/sur_3", "map/sur/sur_5"]
var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gd: Node = root.get_node("GameData")
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://looks_save.json"
	gs.new_game()
	for id in gd.buildings:
		if gd.building(id).get("art", []).is_empty():
			continue
		check(FileAccess.file_exists("res://assets/ui/gorunum/%s.webp" % id), "small looks of " + id)
		var one: Texture2D = gd.look_picture(id, 9)
		check(one is AtlasTexture and Rect2(Vector2.ZERO, one.atlas.get_size()).encloses(one.region), "last look on the sheet: " + id)
		for level in gd.tier_levels:
			for sea in [false, true]:
				var path: String = gd.building_art_path(id, level, sea)
				check(gd.art_bounds.has(path.trim_prefix(gd.ART_DIR)), "painted part of " + path)
	# Two pictures measured afresh: the written numbers belong to today's art.
	for path in ["cami_lvl20.png", "liman/ambar_lvl8.png"]:
		var img := Image.load_from_file(gd.ART_DIR + path)
		var r := img.get_used_rect().grow(6).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		var b: Array = gd.art_bounds[path]
		check(r == Rect2i(b[0], b[1], b[2], b[3]), "bounds are up to date: " + path)
	for name in BIG:
		var set := ConfigFile.new()
		set.load("res://assets/%s.webp.import" % name)
		check(int(set.get_value("params", "compress/mode", 0)) == 2, "%s is compressed on the chip" % name)
	for id in gd.buildings:
		for level in gd.tier_levels:
			gd.building_texture(id, level)
	check(gd._recent.size() <= gd.RECENT_ART, "only the last pictures are kept")
	gs.delete_save()
	print("looks: ", "OK" if errors == 0 else "%d errors" % errors)
	quit(mini(errors, 1))

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error(what)
