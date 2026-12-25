extends SceneTree
## Kışla dialog, raid from the island view and the battle report, through the screens.

## So long after he arrives the storm is over: he waits before the walls for the player to lead.
const GATE := 601.0

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_war.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.plots["slot_05"] = {"building": "kisla", "level": 4}
	gs.plots["slot_23"] = {"building": "iskele", "level": 1}
	gs.resources["akce"] = 9000.0
	gs.resources["kereste"] = 1400.0
	gs.resources["mermer"] = 600.0
	gs.population = 200.0
	gs.ships = 6
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	var city: Node2D = game.get_node("CityMap")
	var island: Node2D = game.get_node("IslandMap")
	var camera: Camera2D = game.get_node("Camera2D")
	var view := root.get_visible_rect()
	for b in hud.nav.get_children():
		check(view.encloses(b.get_global_rect()), "menu button on screen: " + b.name)

	_balance(gs, root.get_node("GameData"))

	# Kışla -> train Azaps.
	await _tap_plot(camera, city, "slot_05")
	check(hud.manage_btn.visible, "Kışla can be managed")
	click(hud.pick_manage.get_global_rect().get_center())
	await frames()
	check(hud.dialog.visible and hud.dialog.title_label.text.begins_with("Kışla"), "Kışla dialog")
	var azap: Control = hud.dialog.body.get_node("Unit_azap")
	var train: Button = azap.find_child("Train", true, false)
	check(not train.disabled and train.text == "Yetiştir 10", "ten Azaps by default")
	var slider: HSlider = azap.find_child("Count", true, false)
	slider.value = 30
	await frames()
	check(train.text == "Yetiştir 30", "slider sets the batch")
	var locked: Button = hud.dialog.body.get_node("Unit_sipahi").find_child("Train", true, false)
	check(locked.disabled and locked.text == "Kapalı", "Sipahi needs Kışla 6")
	check(hud.dialog.body.get_node("Unit_sipahi").find_child("Count", true, false) == null, "no slider on locked units")
	click(train.get_global_rect().get_center())
	await frames()
	check(not gs.training_in("kisla").is_empty(), "training started from the dialog")
	check(hud.dialog.body.find_child("Batch", true, false) != null, "batch row shown")
	check(view.encloses(hud.dialog.card.get_global_rect()), "Kışla dialog fits on screen")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama5-Kisla.png")
	gs.clock_offset += float(gs.training_in("kisla")["finish"]) - gs.now() + 1.0
	await frames()
	check(gs.unit_count("azap") == 30, "30 Azaps ready")
	check(hud.dialog.body.find_child("Batch", true, false) == null, "batch row gone")
	hud.dialog.close()
	hud.close_panel()
	gs.units_home()["kemankes"] = 15

	# Island -> neighbour -> raid.
	click(hud.view_btn.get_global_rect().get_center())
	await frames()
	var target := ""
	for e in island.elements:
		if e["kind"] == "neighbor" and int(e["level"]) <= 3:
			target = e["id"]
			break
	camera.position = island.element(target)["pos"]
	camera.force_update_scroll()
	await frames()
	click(island.screen_point(target))
	await frames()
	await create_timer(0.4).timeout   # the sheet slides in
	check(hud.city_sheet.visible, "neighbour offers a raid")
	click(hud.city_sheet.tiles["raid"].get_global_rect().get_center())
	await frames()
	check(hud.dialog.visible and hud.dialog.title_label.text.begins_with("Yağma"), "raid dialog")
	check(hud.dialog.body.get_node("Send_azap").find_child("Count", true, false).value == 30, "all soldiers picked")
	var go: Button = hud.dialog.body.find_child("Raid", true, false)
	check(not go.disabled, "raid ready")
	hud.dialog.scroll.ensure_control_visible(go)
	await frames()
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama5-Yagma.png")
	click(go.get_global_rect().get_center())
	await frames()
	check(gs.missions.size() == 1 and gs.missions[0]["kind"] == "raid", "raid at sea")
	gs.clock_offset += float(gs.missions[0]["arrive"]) - gs.now() + 1.0
	await frames()
	check(gs.missions[0]["phase"] == "siege", "the siege goes on for a while")
	hud.dialog.open_missions()
	await frames()
	check(hud.dialog._mode == "missions" and hud.dialog.visible, "the siege is on the missions page")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Kusatma.png")
	hud.close_panel()
	while gs.missions[0]["phase"] == "siege":
		gs.clock_offset += float(gs.missions[0]["next_round"]) - gs.now() + 1.0
		await frames()
	check(gs.reports.size() == 1, "report written")
	check(hud.reports_btn.badge == "1", "unread report on the menu")

	# Report.
	hud.close_panel()
	click(hud.reports_btn.get_global_rect().get_center())
	await frames()
	check(hud.dialog.title_label.text == "Raporlar ve mektuplar", "reports list")
	click(hud.dialog.body.get_node("Report_0").find_child("Open", true, false).get_global_rect().get_center())
	await frames()
	check(hud.dialog.title_label.text.begins_with("Zafer") or hud.dialog.title_label.text.begins_with("Yenilgi"), "report opened")
	check(gs.unread_reports() == 0 and hud.reports_btn.badge == "", "report marked read")
	check(view.grow(1).encloses(hud.dialog.card.get_global_rect()), "report fits on screen")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama5-Rapor.png")

	# The governor strikes back.
	hud.dialog.close()
	check(gs.incoming_attacks().size() == 1, "revenge attack on its way")
	click(hud.missions_btn.get_global_rect().get_center())
	await frames()
	var found_attack := false
	for l in hud.dialog.body.find_children("*", "Label", true, false):
		if l.text.begins_with("Düşman saldırısı"):
			found_attack = true
	check(found_attack, "incoming attack listed")
	hud.dialog.close()
	gs.clock_offset += float(gs.incoming_attacks()[0]["arrive"]) - gs.now() + GATE
	await frames()
	check(gs.reports[0]["kind"] == "defense", "defense report")
	hud.dialog.open_report(gs.reports[0]["id"])
	await frames()
	check(hud.dialog.title_label.text.begins_with("Savunma") or hud.dialog.title_label.text.begins_with("Şehir yağmalandı"), "defense report opened")
	check(view.encloses(hud.dialog.card.get_global_rect()), "defense report fits on screen")
	if capture:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama6-Savunma.png")
	gs.delete_save()
	print("War ", root.size, ": ", errors, " failures")
	quit(1 if errors else 0)

func frames() -> void:
	for i in 3:
		await process_frame

func _tap_plot(camera: Camera2D, city: Node2D, plot_id: String) -> void:
	var slot: Node2D = city.slot_by_id(plot_id)
	camera.position = slot.position
	camera.force_update_scroll()
	await frames()
	click(slot.get_global_transform_with_canvas().origin)
	await frames()

## The Serasker's forecast says what the battle then does; great towns grow faster than their level.
func _balance(gs: Node, data: Node) -> void:
	var camp: Dictionary = gs.ai_city("zeytinli", "eskiya")
	check(camp.get("camp", false), "there is a camp on the island")
	check(gs.forecast("zeytinli", "eskiya", {}).is_empty(), "no army, no forecast")
	check(gs.forecast("zeytinli", "eskiya", {"yeniceri": 200})["won"], "two hundred yeniçeri beat a small camp")
	check(not gs.forecast("zeytinli", "eskiya", {"azap": 1})["won"], "one azap does not")
	for i in range(1, 17):
		var spot := "spot_%02d" % i
		if not gs.neighbor_at("zeytinli", spot).is_empty() and gs.intel("zeytinli", spot).is_empty():
			check(gs.forecast("zeytinli", spot, {"yeniceri": 50}).is_empty(), "a town nobody spied on stays unknown")
			break
	var ten: Dictionary = gs._ai_base("zeytinli", 10)
	var thirty: Dictionary = gs._ai_base("zeytinli", 30)
	check(int(thirty["units"]["azap"]) > 3 * int(ten["units"]["azap"]) and int(thirty["stock"]["akce"]) > 3 * int(ten["stock"]["akce"]), "late towns are stronger and richer")
	check(thirty["fleet"].has("kalyon") and not ten["fleet"].has("kalyon"), "and keep great ships")
	# Big armies of the same worth: the better unit holds its ground and loses the smaller share.
	var worth := func(id: String) -> float:
		var sum := 0.0
		for r in data.unit(id)["cost"]:
			sum += int(data.unit(id)["cost"][r]) * float({"akce": 1.0, "kereste": 1.0, "mermer": 2.0, "guherchile": 3.5}[r])
		return sum
	for pair in [["yeniceri", "azap"], ["kalyon", "kadirga"], ["bastarda", "kadirga"]]:
		var a := {pair[0]: int(40000.0 / worth.call(pair[0]))}
		var b := {pair[1]: int(40000.0 / worth.call(pair[1]))}
		var out: Dictionary = gs.Battle.fight(a, b, 0, {}, {}, 14)
		var home: Dictionary = gs.Battle.fight(b, a, 0, {}, {}, 14)
		var share := func(x: String, y: String, army: Dictionary) -> float:
			return float(gs.Battle.count(out[x]["lost"]) + gs.Battle.count(home[y]["lost"])) / gs.Battle.count(army)
		check(not home["won"], "%s holds against %s of the same worth" % pair)
		check(share.call("attacker", "defender", a) < share.call("defender", "attacker", b), "%s loses less than %s" % pair)

func click(p: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = p
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		root.push_input(e, true)

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", title)
