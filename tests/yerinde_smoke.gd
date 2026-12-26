extends SceneTree
## 0.71: plenty (stores, sites, şayka), the doors of the menu, private talks, ranks in the talk, the alarm, the places
## of the great works and the living strongholds.

var fails := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)

func frames(n := 6) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://yerinde_smoke.json"
	gs.new_game()
	gs.stats["practice_asked"] = 1
	gs.stats["shield_said"] = 1
	gs.quest_step = 99
	var divan: String = gs.plot_with("divan")

	# Plenty: late stores and what is safe in them grow faster than early ones.
	check(gd.effect("ambar", "storage", 25) > 900000.0, "a full store holds a fortune: %d" % gd.effect("ambar", "storage", 25))
	check(gd.effect("ambar", "storage", 2) < 4000.0, "the first ones stay small")
	for level in range(1, 25):
		check(gd.effect("ambar", "storage", level + 1) > gd.effect("ambar", "storage", level) and gd.effect("ambar", "safe", level + 1) < gd.effect("ambar", "storage", level + 1), "stores grow at %d" % level)
	for res in ["kereste", gd.island_data(gs.city["island"])["resource"]]:
		check(gs.site_max_level(res) == 16, "sixteen levels: %s" % res)
		check(is_equal_approx(gs.site_yield(res), 1.0), "a small site gives no more")
	gs.island_sites[gs.city["island"]]["kereste"]["level"] = 16
	check(is_equal_approx(gs.site_yield("kereste"), 1.96), "a great one nearly twice as much")
	check(gs.market_limit(20) > 20 * int(gd.econ("market", {})["units_per_level"]) and gs.market_limit(4) == 4 * int(gd.econ("market", {})["units_per_level"]), "the bazaar carries more later")
	var hold: int = gs.ship_capacity()
	var men: int = gs.ship_places()
	var free: Array = gs.plots.keys().filter(func(p): return gs.buildable_on(p).has("iskele"))
	gs.plots[free[0]] = {"building": "iskele", "level": 15}
	check(gs.ship_capacity() > hold * 2, "a great İskele loads the şayka deeper: %d" % gs.ship_capacity())
	check(gs.ship_places() > men * 4, "and with more men: %d" % gs.ship_places())
	var words: Array = load("res://scripts/ui/next_level.gd").lines(gs, "iskele", 15)
	check(words.any(func(w): return String(w["text"]).begins_with("Her şayka")) and not words.any(func(w): return "ship_load" in w["text"]), "and the card says so")

	# The screen.
	gs.plots[divan]["level"] = 12
	root.size = Vector2i(600, 1332)
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await frames()
	var hud: Control = m.ui_hud
	var d: Control = hud.dialog
	gs.ships = 1
	gs.units_home()["azap"] = 900
	d.open_raid(gs.city["island"], gd.island_data(gs.city["island"])["neighbors"][0]["spot"])
	await frames()
	check(d.body.find_child("ShipsShort", true, false).visible, "it says that ships are missing")
	d.body.find_child("FitArmy", true, false).pressed.emit()
	await frames()
	check(gs.ships_for_troops(d._raid_army("land")) == 1 and not d.body.find_child("ShipsShort", true, false).visible, "and takes those who fit")
	gs.units_home().erase("azap")
	d.state.open("menu")
	await frames()
	for door in ["Door_sefer", "Door_carsi", "Door_devlet"]:
		check(d.body.find_child(door, true, false) != null, "the door " + door)
	d.open_missions()
	await frames()
	check(d.body.find_child("Doors", true, false) != null, "tabs over the campaigns")
	for page in ["conquest", "pashas", "routes", "drill", "guilds", "plan", "divan", "treaties", "state"]:
		d.state.enter(page)
		await frames(3)
		check(d.visible and d.body.get_child_count() > 0, "the page " + page)

	# The great works are put away for now: no layer, no tab, and their old tap leads nowhere.
	check(m.city_map.great == null and gs.works.shelved, "nothing is staked out before the walls")
	d.state.enter("treaties")
	await frames()
	check(d.body.find_child("Doors", true, false).find_child("*works*", true, false) == null, "no tab of theirs")
	d.close()

	# Private talks.
	check(gs.write_letter("Hasan Bey", "Zeytinlik", "Barış yapalım") == "", "a letter goes")
	gs.clock_offset += 10.0      # he takes a moment to write back
	var room: String = gs.talk.with("Hasan Bey")
	check(gs.talk.lines(room).size() == 2 and gs.talk.lines(room)[0]["me"] and not gs.talk.lines(room)[1]["me"], "both sides stand in the private talk")
	check(gs.talk.partners().size() == 1 and gs.talk.unread(gs.talk.PRIVATE) == 1, "his answer waits to be read")
	gs.talk.data["agreed"] = true
	hud.open_chat(gs.talk.PRIVATE)
	await frames()
	check(not hud.chat.visible and d.visible and d._mode == "reports", "nobody chosen: the Ulak with the letters")
	var talk: Control = d.body.find_child("Talk*", true, false)
	check(talk != null, "the talk lies there as a card")
	for down in [true, false]:
		var finger := InputEventMouseButton.new()
		finger.button_index = MOUSE_BUTTON_LEFT
		finger.pressed = down
		talk.gui_input.emit(finger)
	await frames()
	check(hud.chat.visible and hud.chat.channel == room and hud.chat.row.is_visible_in_tree() and hud.chat.find_child("BackToLetters", true, false).is_visible_in_tree(), "a tap opens it, with the way back over it")
	check(gs.talk.unread(gs.talk.PRIVATE) == 0, "read")
	hud.chat.go_back()
	await frames()
	check(not hud.chat.visible and d.visible and d._mode == "reports", "back to the Ulak")
	d.close()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	check(gs.from_dict(saved) and gs.talk.lines(room).size() == 2, "kept with the game")
	hud.chat.close()
	# The letter page itself: the tuğra comes down and the talk opens.
	d.open_letter({"name": "Çınarlı", "owner": "Zeynep Hatun", "island": "", "id": "", "kind": "neighbor"})
	await frames()
	d.body.find_child("Opening_*", true, false).pressed.emit()
	var press: Button = d.body.find_child("SendLetter", true, false)
	check(not press.disabled, "the letter can go")
	press.pressed.emit()
	await create_timer(1.2).timeout
	check(not d.visible and hud.chat.visible and gs.talk.partner(hud.chat.channel) == "Zeynep Hatun", "and lands in the private talk")
	hud.chat.close()

	# Ranks in the talk.
	check(gs.fermans.rank_of("Hasan Bey").is_empty(), "no Serdar yet")
	root.get_node("Alliance")._local()
	var al: Dictionary = gs.alliance["alliances"][1]
	gs.forts._take("taht", al["id"], gs.now())
	var lord: String = gs.fermans.serdar().get("name", "")
	check(lord != "" and gs.fermans.rank_of(lord).get("lord", false), "the Serdar bears his title")

	# The alarm.
	var cheats: Script = load("res://scripts/admin/cheats.gd")
	gs.missions.clear()
	cheats.attack("loot", 6, 600.0)
	check(hud.alarms().size() == 1 and hud.alarms()[0]["kind"] == "coming", "someone comes")
	hud._watch_alarms()
	await frames()
	check(hud.has_node("AlarmCard"), "and the player is told")
	hud.get_node("AlarmCard").free()
	hud._watch_alarms()
	check(not hud.has_node("AlarmCard"), "once")
	gs.missions.clear()
	hud._watch_alarms()
	cheats.attack("blockade", 6, 600.0)
	hud._watch_alarms()
	check(hud.has_node("AlarmCard"), "the next one is told as well")
	hud.get_node("AlarmCard").free()
	gs.missions.clear()

	# The strongholds live.
	var Fort: Script = load("res://scripts/world_fort.gd")
	for picture in ["taht", "hisar_a", "hisar_b", "karakol_a", "karakol_b"]:
		var marks: Array = Fort.places(picture)
		for what in ["tabya", "namlu", "talim", "iskele", "yol"]:
			check(marks.any(func(x): return x[0] == what), "%s knows its %s" % [picture, what])
		check(marks.any(func(x): return x[0] in ["sancak", "burc"]), "%s has a place for the sancak" % picture)
	m.show_view("world")
	m.camera.position = m.world_map.island_pos("taht")
	await create_timer(0.5).timeout
	var fort: Node2D = m.world_map._forts.get(gd.island_grid("taht"))
	check(fort != null and fort.cloth == root.get_node("Alliance").banner_of(gs.forts.holder("taht"))["color"], "the Taht flies its holder's colour")
	gs.forts.data["hold"] = gs.forts.data.get("hold", {})
	print("yerinde_smoke: %s" % ("OK" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
