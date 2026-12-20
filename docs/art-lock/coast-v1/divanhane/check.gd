extends SceneTree
func _initialize():
	var folder: String = get_script().resource_path.get_base_dir()
	var data = JSON.parse_string(FileAccess.get_file_as_string(folder+"/../coast.json"))
	for i in range(1,6):
		var texture := load(folder+"/divan_%d.png"%i) as Texture2D
		var img := texture.get_image()
		assert(img.get_size() == Vector2i(624,576))
		assert(img.get_pixel(0,0).a == 0)
		img.resize(156,144,Image.INTERPOLATE_LANCZOS)
		var hits := 0
		for plot in data.plots:
			if plot.id == "C3": continue
			var c := Vector2(plot.center[0],plot.center[1])
			for y in 144:
				for x in 156:
					var d := (Vector2(757+x,252+y)-c).abs()
					if d.x/78+d.y/35 <= 1 and img.get_pixel(x,y).a>0.2:
						hits+=1
		print(i," adjacent hits ",hits)
		assert(hits == 0)
	quit()
