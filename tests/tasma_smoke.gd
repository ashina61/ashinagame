extends SceneTree
## Nothing on an upright phone may be wider than the screen: the building card of
## every building at a high level (its price has the most goods) and the İttifak pages.

var errors := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(720, 1280)
	await process_frame
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	var al: Node = root.get_node("Alliance")
	gs.save_path = "user://test_tasma.json"
	gs.new_game()
	gs.quest_step = 99
	gs.stats["practice_asked"] = 1
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 5:
		await process_frame
	var hud: Node = game.get_node("UI/UiHud")
	var plots: Array = gs.plots.keys()
	var wide: float = hud.get_viewport_rect().size.x
	for id in gd.buildings:
		# Every building in turn on one plot: the card only asks what stands there.
		var plot: String = gs.plot_with(id)
		if plot == "":
			plot = plots[0]
		var was: Dictionary = gs.plots[plot].duplicate()
		gs.plots[plot] = {"building": id, "level": 24}
		gs.plot_changed.emit(plot)
		for rich in [0.0, 900000.0]:
			for res in gs.resources:
				gs.resources[res] = rich
			game.focus_plot(plot)
			await create_timer(0.02 if hud.bottom_panel.modulate.a == 1.0 else 0.25).timeout   # it slides in once
			for i in 3:
				await process_frame
			if hud.bottom_panel.visible:
				check(hud.bottom_panel.get_combined_minimum_size().x <= wide + 0.5, "%s: the card is %d wide" % [id, hud.bottom_panel.get_combined_minimum_size().x])
				check(hud.bottom_panel.position.y + hud.bottom_panel.size.y <= hud.get_viewport_rect().size.y + 1.0, "%s: the card stands on the screen" % id)
				check(hud.cost_row.get_global_rect().end.y <= hud.upgrade_btn.get_global_rect().position.y + 1.0, "%s: the price is above the button" % id)
		gs.plots[plot] = was
		gs.plot_changed.emit(plot)
	hud._close_context()

	for res in gs.resources:
		gs.resources[res] = 90000.0
	gs.plots[plots.filter(func(x): return gs.plots[x]["level"] == 0)[0]] = {"building": "kervansaray", "level": 6}
	for at in ["liste", "kur"]:
		await page(hud, at)
	check(await al.create("GENIS", "Uzun Adlı Denizci Yoldaşları", "Birlikte güçlüyüz, her gün giren arkadaş arıyoruz.", true) == "", "an alliance")
	for x in al._find(al.mine()["id"])["members"]:
		x["rank"] = "lider"
	for i in 6:
		al._find(al.mine()["id"])["members"].append({"id": "ai:X%d" % i, "name": "Abdurrahman Efendi", "rank": "uye", "score": 100000 + i})
	for at in ["genel", "gorev", "uyeler", "yardim", "liste", "yonet"]:
		await page(hud, at)
	hud.dialog._alliance.inviting = true
	hud.dialog._alliance.art._member = "ai:X2"
	hud.dialog._alliance._naming = "ai:X2"
	hud.dialog._alliance.art._post = "reis"
	hud.dialog._alliance.art._rules_open = true
	await page(hud, "gorev")
	await page(hud, "uyeler")
	gs.delete_save()
	print("tasma_smoke: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func page(hud: Node, at: String) -> void:
	hud.dialog.open_alliance(at)
	for i in 4:
		await process_frame
	var body: Control = hud.dialog.body
	for c in body.get_children():
		check(c.get_combined_minimum_size().x <= hud.dialog._room() + 0.5, "%s: %s is %d wide, room for %d" % [at, c.name, c.get_combined_minimum_size().x, hud.dialog._room()])

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error("FAIL: " + what)
