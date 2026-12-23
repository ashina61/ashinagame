extends SceneTree
## Upright phones: the city opens close, the menu sits under the thumb, a tapped
## building opens one sheet at the bottom and every page fits the width.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", what)

func frames(n := 5) -> void:
	for i in n:
		await process_frame

## Words that would vanish on the parchment: light ink on a light ground.
func faint(node: Node, ground := Color("f1e4c8")) -> Array:
	var out := []
	for c in node.get_children():
		if not c is Control or not c.visible:
			continue
		var under := ground
		var look: StyleBox = null
		if c is PanelContainer:
			look = c.get_theme_stylebox("panel")
		elif c is Button:
			look = c.get_theme_stylebox("disabled" if c.disabled else "normal")
		elif c is Label:
			look = c.get_theme_stylebox("normal")
		if look is StyleBoxFlat and look.bg_color.a > 0.5:
			under = look.bg_color
		elif c is Button:
			under = Color("1b3355")   # painted buttons and medallions are dark
		if (c is Label or c is Button) and c.text.strip_edges() != "":
			var word: Color = c.get_theme_color("font_disabled_color" if c is Button and c.disabled else "font_color")
			var a := maxf(word.get_luminance(), under.get_luminance()) + 0.05
			var b := minf(word.get_luminance(), under.get_luminance()) + 0.05
			if a / b < 1.7:
				out.append("%s '%s'" % [c.name, c.text.left(24)])
		out.append_array(faint(c, under))
	return out

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_portrait.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var put := {"slot_02": "medrese", "slot_06": "kisla", "slot_07": "bedesten", "slot_04": "iskele", "slot_24": "tersane", "slot_14": "tophane", "slot_10": "hafiyehane"}
	for p in put:
		gs.plots[p] = {"building": put[p], "level": 2}
	for size in [Vector2i(393, 873), Vector2i(360, 640)]:
		root.size = size
		var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(game)
		await frames()
		var hud: Control = game.get_node("UI/UiHud")
		var d: Control = hud.dialog
		d.close()
		await frames()
		var view := hud.get_viewport_rect().size
		var screen := Rect2(Vector2.ZERO, view).grow(1.0)
		check(is_equal_approx(view.x, 600.0), "upright reference view is 600 wide (%s)" % view)
		var city: Node2D = game.get_node("CityMap")
		var slot: Node2D = city.slot_by_id("slot_06")
		var wide: float = slot.footprint().x * slot.get_global_transform_with_canvas().get_scale().x
		check(wide > view.x * 0.13, "a plot is big enough for a thumb (%d)" % wide)
		# The town is wider than the phone: it opens on the Divan and the plots around it.
		var home: Vector2 = city.slot_by_id("slot_01").get_global_transform_with_canvas().origin
		check(absf(home.x - view.x * 0.5) < 30.0 and home.y > view.y * 0.3 and home.y < view.y * 0.7, "the Divan is in the middle (%s)" % home)
		var seen := 0
		for s in city.get_node("Slots").get_children():
			var at: Vector2 = s.get_global_transform_with_canvas().origin
			if at.x > 0 and at.x < view.x and at.y > 100 and at.y < view.y - 100:
				seen += 1
		check(seen >= 7, "the plots around the Divan are in reach (%d)" % seen)
		for part in [hud.get_node("TopBar"), hud.city_panel, hud.queue_chip, hud.nav, hud.nav_bar, hud.advisor_bar]:
			check(screen.encloses(part.get_global_rect()), "%s stays on screen at %s %s" % [part.name, size, part.get_global_rect()])
		check(not hud.city_panel.get_global_rect().intersects(hud.queue_chip.get_global_rect()), "plaque and builder do not overlap")
		check(hud.nav.get_global_rect().position.y > view.y * 0.75, "menu is at the bottom")
		check(hud.nav_bar in game.camera.blocking_controls, "the menu bar stops map taps")
		# One tap on a building: one sheet with everything on it.
		city._on_slot_selected(slot)
		await create_timer(0.4).timeout
		check(hud.bottom_panel.visible and not hud.picks.visible, "a building opens the sheet")
		check(hud.upgrade_btn.is_visible_in_tree() and hud.manage_btn.is_visible_in_tree(), "upgrade and manage on one sheet")
		check(absf(hud.bottom_panel.get_global_rect().end.y - view.y) < 2.0 and is_equal_approx(hud.bottom_panel.size.x, view.x), "sheet covers the bottom edge")
		var at: Vector2 = slot.get_global_transform_with_canvas().origin
		check(at.y < hud.bottom_panel.get_global_rect().position.y and at.y > 0.0, "the building stays in view above its sheet")
		hud.close_panel()
		# The builder is busy: the second one is offered right there.
		gs.start_upgrade("slot_06")
		city._on_slot_selected(city.slot_by_id("slot_01"))
		await frames()
		check(hud.berat_btn.visible == (not gs.berat_active() and gs.check_upgrade("slot_01") == gs.Result.BUSY), "second builder offered while the first is busy")
		hud.close_panel()
		gs.cancel_job("slot_06")
		var free := ""
		for plot in gs.plots:
			if free == "" and gs.building_of(plot) == "" and not gs.buildable_on(plot).is_empty():
				free = plot
		city._on_slot_selected(city.slot_by_id(free))
		await create_timer(0.4).timeout
		check(hud.build_sheet.visible and screen.encloses(hud.build_sheet.sheet.get_global_rect()), "empty plot opens the build sheet")
		hud.close_panel()
		await frames()
		check(hud.nav_bar.visible and hud.nav.visible, "menu comes back")
		var isl: String = gs.city.island
		var nb: String = ""
		for spot in range(20):
			for id in [str(spot), "spot_%02d" % spot, "spot_%d" % spot]:
				if nb == "" and not gs.neighbor_at(isl, id).is_empty():
					nb = id
		var pages := {
			"divan": func(): d.open_divan(), "workers": func(): d.open_divan("isciler"), "medrese": func(): d.open_medrese(),
			"army": func(): d.open_army("kisla"), "navy": func(): d.open_army("tersane"), "spies": func(): d.open_army("hafiyehane"),
			"market": func(): d.open_market(), "harbour": func(): d.open_iskele(), "tophane": func(): d.open_tophane(),
			"pirate": func(): d.open_pirate(), "abide": func(): d.open_abide(), "coffee": func(): d.open_kahvehane(),
			"tasks": func(): d.open_tasks("gunluk"), "festival": func(): d.open_tasks("festival"), "medals": func(): d.open_tasks("basari"),
			"daily": func(): d.open_daily(), "quest": func(): d.open_quest(), "missions": func(): d.open_missions(), "reports": func(): d.open_reports(),
			"cities": func(): d.open_cities(), "site": func(): d.open_site("kereste"), "building": func(): d.open_building("slot_06"),
			"resource": func(): d.open_resource("kereste"), "empire": func(): d.open_empire(), "empire buildings": func(): d.open_empire("buildings"), "empire army": func(): d.open_empire("army"),
			"treaties": func(): d.open_treaties(), "advisor": func(): d.open_advisor("kethuda"), "berat": func(): d.open_vip("berat"), "ferman": func(): d.open_vip("ferman"),
			"rank": func(): d.open_vip("rutbe"), "wallet": func(): d.open_vip("cuzdan"), "profile": func(): d.open_settings("profile"), "crest": func(): d.open_settings("crest"),
			"options": func(): d.open_settings("options"), "alliances": func(): d.open_alliance(), "found": func(): d.open_alliance("kur"), "help": func(): d.open_help("guide"),
			"help building": func(): d.open_help("buildings", "medrese"), "help unit": func(): d.open_help("units", "azap"),
		}
		for key in d.state.TITLES:
			pages["state " + key] = func(): d.state.open(key)
		for key in ["nizam", "kemal", "sira", "not", "inziva"]:
			pages["devlet " + key] = func(): d.state.open("state", key)
		check(hud.menu_btn.is_visible_in_tree() and hud.menu_btn in game.camera.blocking_controls, "menu button on the city")
		for part in [hud.menu_btn, hud.daily_btn, hud.festival_btn]:
			check(not part.is_visible_in_tree() or not part.get_global_rect().intersects(hud.quest_chip.get_global_rect()), "%s is clear of the Vezir" % part.name)
		# A busy builder: the next upgrade waits in the plan.
		gs.start_upgrade("slot_06")
		var plans: int = gs.realm.plan().size()
		city._on_slot_selected(city.slot_by_id("slot_02"))
		await frames()
		check(hud.upgrade_btn.text.contains("Sıraya ekle") and not hud.upgrade_btn.disabled, "a second upgrade can be lined up")
		hud.upgrade_btn.pressed.emit()
		check(gs.realm.plan().size() == plans + 1, "it is in the plan")
		gs.realm.remove_plan(plans)
		gs.cancel_job("slot_06")
		hud.close_panel()
		# The page of a building shows its level and raises it.
		gs.city["resources"]["kereste"] = 5000.0
		gs.city["resources"]["mermer"] = 5000.0
		d.open_market()
		await frames()
		var shop: String = gs.plot_with("bedesten")
		var up: Button = d.find_child("LevelUp", true, false)
		check(up != null and up.text == "Yükselt" and not up.disabled, "the Bedesten page offers the next level")
		if up:
			up.pressed.emit()
			await frames()
			check(not gs.job_for(shop).is_empty(), "the level is under way")
			check(d.find_child("Finish", true, false) != null, "the page shows the running work")
			gs.cancel_job(shop)
		d.close()
		# Moving a building: choose the new plot on the map.
		gs.city["resources"]["akce"] = 1200.0
		d.move_wanted.emit("slot_10")
		city._on_slot_selected(city.slot_by_id(free))
		check(gs.building_of(free) == "hafiyehane" and gs.building_of("slot_10") == "", "a building moves to the tapped plot")
		gs.realm.move_building(free, "slot_10")
		hud.close_panel()
		# The rehearsal plays in portrait inside the screen.
		d.state._troops = {"azap": 80, "yeniceri": 20}
		d.state.open("drill")
		await frames()
		d.find_child("LandReplay", true, false).pressed.emit()
		await frames()
		var replay: Control = game.find_child("BattleReplay", true, false)
		for b in [replay.previous, replay.auto, replay.forward, replay.leave]:
			check(screen.encloses(b.get_global_rect()) and b.is_visible_in_tree(), "replay button %s on screen" % b.name)
		replay.queue_free()
		d.close()
		check(nb != "", "a neighbour to test with")
		if nb != "":
			pages["raid"] = func(): d.open_raid(isl, nb)
			pages["diplomacy"] = func(): d.open_diplomacy(isl, nb)
		for key in pages:
			pages[key].call()
			await create_timer(0.45).timeout   # the sheet has slid in
			check(d.mobile == null and d.folio == null, "%s uses the upright page" % key)
			var room: float = d.scroll.size.x
			check(d.body.get_combined_minimum_size().x <= room + 1.0, "%s fits the width at %s (%d > %d)" % [key, size, d.body.get_combined_minimum_size().x, room])
			check(screen.encloses(d.card.get_global_rect()), "%s card on screen %s" % [key, d.card.get_global_rect()])
			var lost := faint(d.body)
			check(lost.is_empty(), "%s can be read: %s" % [key, lost.slice(0, 4)])
			var close: Control = d.find_child("CloseButton", true, false)
			check(screen.encloses(close.get_global_rect()) and close.size.y >= 56.0, "%s can be closed" % key)
			d.close()
		game.queue_free()
		await frames()
	gs.delete_save()
	print("portrait_smoke errors=", errors)
	quit(1 if errors > 0 else 0)
