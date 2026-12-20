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
	gs.set_player_name("Adem Bey")
	gs.set_flag(1)
	gs.set_emblem("kartal")
	var ui=load("res://court.gd").new()
	game.get_node("UI").add_child(ui)
	ui.z_index=8
	ui.scale=Vector2.ONE*1.25
	for page in ["profile","crest","settings","army","sea","berat"]:
		ui.page=page
		ui.queue_redraw()
		await shot(page)
	quit()
