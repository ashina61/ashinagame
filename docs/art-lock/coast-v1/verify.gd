extends SceneTree
const Layout = preload("coast_layout.gd")
func _initialize():
	var folder := get_script().resource_path.get_base_dir() as String
	var data = JSON.parse_string(FileAccess.get_file_as_string(folder + "/coast.json"))
	assert(FileAccess.get_sha256(folder + "/coast.png") == data.sha256)
	var count := 0
	var centers := []
	for plot in data.plots:
		var c := Vector2(plot.center[0],plot.center[1])
		assert(Layout.map_point(c).distance_to(Vector2(plot.godot_center[0],plot.godot_center[1])) < 0.002)
		for p in plot.diamond:
			assert(Layout.hit(Vector2(p[0],p[1]),c))
		for other in centers:
			var delta := (c - Vector2(other)).abs()/Layout.BASE
			assert(delta.x + delta.y > 1.0)
			count += 1
		centers.append(c)
	assert(count == 300)
	print("OK: ",centers.size()," centers, ",count," pairs")
	quit()
