extends SceneTree
func _initialize():
	call_deferred("run")
func shot(id):
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/"+OS.get_cmdline_user_args()[0]+id+".png")
func run():
	var gs = root.get_node("GameState")
	gs.save_path="user://preview.json"
	gs.new_game()
	gs.resources.merge({"mermer":1280,"kereste":3170,"guherchile":310,"cini":425,"kahve":540,"akce":5620},true)
	gs.plots["slot_09"]={"building":"medrese","level":1}
	gs.plots["slot_02"]={"building":"kisla","level":1}
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	root.content_scale_factor=1.25
	var d = game.get_node("UI/UiHud").dialog
	d.z_index = 3
	game.get_node("UI/UiHud").hand.modulate.a=0
	gs.ilim=640
	gs.researched.append("olcu_tarti")
	var tree=load("res://tree21.gd").new()
	game.get_node("UI").add_child(tree)
	tree.z_index=8
	tree.scale=Vector2.ONE*1.25
	tree.size=Vector2(1280,576)
	await shot("tree")
	for i in 91:
		tree.touch=0
		if i<=10:
			tree.touch_at=Vector2(465,192)
			tree.touch=1-i/10.0
		if i==6:tree.pick("kahve_ticareti")
		if i>=6 and i<=17:tree.panel=ease((i-6)/11.0,0.3)
		if i==18:await shot("pick")
		if i>=20 and i<=30:
			tree.touch_at=Vector2(1050,493)
			tree.touch=1-(i-20)/10.0
		if i==27:
			tree.buy()
			assert(tree.selected=="" and gs.ilim==460)
		if i>=34:
			var f=smoothstep(34,79,i)
			tree.move_to(Vector2(-361*f,-3*f))
			tree.touch_at=Vector2(732,301)+tree.offset
			tree.touch=0.8*(1-smoothstep(63,79,i))
		tree.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("/tmp/vid21/%03d.jpg"%i,0.96)
	await shot("end")
	quit()
