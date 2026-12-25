extends SceneTree
## Akın, the raid the player leads: the camp and its palisade, setting men down, each kind's
## own work, commands, crescents, the same orders giving the same battle; the army waiting
## before the camp, the Serasker taking over, plunder by what fell, the save, the screen.

var errors := 0
var Akin: GDScript

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	Akin = load("res://scripts/core/akin.gd")
	_battle()
	await _missions()
	await _screen()
	print("AKIN_SMOKE_OK" if errors == 0 else "AKIN_SMOKE_FAILED: %d" % errors)
	quit(mini(errors, 1))

## Everything set down at the gate, the way a hasty player does it.
func fight(a: RefCounted) -> void:
	var at := gate(a)
	while not a.over:
		for id in a.hand:
			if a.hand[id] > 0 and (a.ticks >= 40 or id in ["yeniceri", "azap", "lagimci"]):
				a.drop(id, at + Vector2((a.hand[id] * 37) % 160 - 80, 6))
		a.step()

func gate(a: RefCounted) -> Vector2:
	var at := Vector2(430, 1200)
	while a.can_drop(at):
		at.y -= 5
	return at + Vector2(0, 12)

func _battle() -> void:
	var gs: Node = root.get_node("GameState")
	var guard: Dictionary = gs._ai_base("zeytinli", 5, true)["units"]
	var army := {"yeniceri": 60, "azap": 40, "kemankes": 40, "lagimci": 12, "cerrah": 5}
	for lv in [1, 3, 5, 8, 12, 18, 30]:
		var c: RefCounted = Akin.new()
		c.setup(army, guard, lv, {}, 3)
		check(c.fence.size() > 20 and c.fence.filter(func(h): return h.kind == "kapi").size() == 1, "camp %d has a palisade with one gate" % lv)
		for h in c.houses.slice(c.fence.size()):
			check(c.inside(h.pos), "%s of camp %d stands inside" % [h.kind, lv])
		for h in c.fence:
			check(c.inside(h.pos + h.inward * 12.0) and not c.inside(h.pos - h.inward * 12.0), "the palisade knows its inner side")
		check(c.men.all(func(m): return m.seat or c.yol.open(m.pos)), "no bandit stands in a tent")
		c.let_go()
	var a: RefCounted = Akin.new()
	a.setup(army, guard, 5, {}, 7)
	check(not a.can_drop(Vector2(430, 700)) and not a.drop("azap", Vector2(430, 700)), "nobody is set down inside")
	check(not a.command("yagmur", Vector2(430, 700)), "no command before the first man")
	for i in 20:
		a.step()
	check(a.time == 0.0 and a.seconds_left() == 150.0, "the glass waits for the first man")
	check(a.drop("azap", gate(a)) and a.begun and not a.drop("topcu", gate(a)), "only who came along")
	check(a.command("yagmur", Vector2(430, 640)) and a.uses["yagmur"] == 1, "the guns speak")
	check(a.command("boru") and not a.command("boru"), "the horn is blown once")
	for i in 60:
		a.step()
	check(a.houses.any(func(h): return h.hp < h.full), "the shells hit something")
	fight(a)
	var r: Dictionary = a.result()
	check(r["akin"]["pct"] == 100 and r["akin"]["hilal"] == 3 and r["won"], "a good army takes the camp whole (%%%d)" % r["akin"]["pct"])
	check(r["attacker"]["end"].values().all(func(n): return n > 0) and gs.Battle.count(r["attacker"]["end"]) + gs.Battle.count(r["attacker"]["lost"]) == gs.Battle.count(army), "every man is counted")
	check(a.fence.any(func(h): return not h.up()), "there is a breach")
	# The same orders, the same end.
	var b: RefCounted = Akin.new()
	b.setup(army, guard, 5, {}, 7)
	b.replay(a.orders)
	check(b.ticks == a.ticks and var_to_str(b.result()) == var_to_str(r), "played again it ends the same")
	# Too few men, and turning back in time.
	var few: RefCounted = Akin.new()
	few.setup({"azap": 8}, guard, 5, {}, 7)
	fight(few)
	check(not few.result()["won"] and few.result()["defender"]["end"].size() > 0, "eight men do not take a camp")
	var off: RefCounted = Akin.new()
	off.setup(army, guard, 5, {}, 7)
	off.drop("azap", gate(off))
	off.finish()
	check(off.over and off.result()["attacker"]["lost"].is_empty(), "called off at once nobody is lost")
	# Each to his own work.
	var w: RefCounted = Akin.new()
	w.setup({"lagimci": 4, "sipahi": 6, "topcu": 1, "kemankes": 5}, guard, 5, {}, 7)
	for id in ["lagimci", "sipahi", "topcu", "kemankes"]:
		w.drop(id, gate(w) + Vector2(0, 40))
	w.step()
	var goals := {}
	for m in w.men:
		if m.side == 0:
			w._look_round(m)
			goals[m.unit] = m
	check(goals["lagimci"].target in w.fence, "the sapper goes for the palisade")
	check(goals["sipahi"].target.kind == "ambar", "the sipahi for the stores")
	check(goals["topcu"].target.kind in ["kule", "topyeri"], "the gun for the towers")
	check(goals["kemankes"].target == null or goals["kemankes"].target is Object, "the archer for men")
	for x in [a, b, few, off, w]:
		x.let_go()

func _missions() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_akin.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.plots["slot_01"]["level"] = 6
	gs.plots["slot_04"] = {"building": "iskele", "level": 4}
	gs.ships = 40
	var isl: String = gs.city["island"]
	var army := {"yeniceri": 80, "azap": 40, "kemankes": 40, "lagimci": 10}
	gs.city["units"] = army.duplicate()
	var level: int = gs.camp_level(isl)
	check(gs.send_raid(isl, "eskiya", army, {}, "raid", true) == gs.Mission.OK and gs.missions[0].get("akin", false), "sent to be led")
	var id: String = gs.missions[0]["id"]
	arrive(gs)
	check(gs.missions[0]["phase"] == "siege" and gs.akin_waiting().get("id", "") == id and gs.missions[0]["battle"]["rounds"].is_empty(), "the army waits before the camp")
	check(gs.army_word(gs.missions[0]).contains("obanın önünde"), "and says so")
	gs.save_game()
	gs.load_game()
	check(gs.akin_waits(id) and float(gs.missions[0]["next_round"]) - gs.now() > 500.0, "still there after a restart")
	var a: RefCounted = gs.open_akin(id)
	check(a != null and a.hand.has("lagimci") and a.level == level, "the battle is laid out")
	gs.begin_akin(id)
	check(gs.akin_waiting().is_empty() and gs.akin_waits(id) and gs.open_akin(id) == null, "no second try once begun")
	fight(a)
	var r: Dictionary = gs.finish_akin(id, a)
	check(r.get("won", false) and r["land"]["akin"]["hilal"] == 3 and gs.Battle.count(r["loot"]) > 0, "camp taken, goods on the ships")
	check(gs.missions[0]["phase"] == "back" and not gs.missions[0].has("akin") and not gs.missions[0].has("battle"), "the army goes home")
	check(gs.camp_level(isl) == level + 1, "the camp comes back stronger")
	var again: RefCounted = gs.akin_again(r["land"])
	again.replay(r["land"]["akin"]["orders"])
	check(again.result()["akin"]["pct"] == r["land"]["akin"]["pct"] and again.result()["attacker"] == r["land"]["attacker"], "the report plays the same battle")
	gs.save_game()
	gs.load_game()
	var saved: Dictionary = gs.reports.filter(func(x): return x["id"] == r["id"])[0]
	var third: RefCounted = gs.akin_again(saved["land"])
	third.replay(saved["land"]["akin"]["orders"])
	check(third.result()["akin"]["pct"] == r["land"]["akin"]["pct"] and third.result()["attacker"]["lost"] == r["land"]["attacker"]["lost"], "and after a save too")
	for x in [a, again, third]:
		x.let_go()
	gs.clock_offset += float(gs.missions[0]["back"]) - gs.now() + 1.0
	gs.advance()
	check(gs.missions.is_empty() and gs.unit_count("yeniceri") > 40, "home again")
	# Half a camp, half the goods.
	var whole := {"stock": {"akce": 1000}, "protected": 0}
	check(gs._plunder(whole.duplicate(true), 5000, 0.5) == {"akce": 500} and gs._plunder(whole.duplicate(true), 5000) == {"akce": 1000}, "plunder goes by what fell")
	# Nobody comes: the Serasker fights it.
	for begun in [false, true]:
		gs.ai_cities.clear()
		gs.city["units"] = {"yeniceri": 300}
		gs.send_raid(isl, "eskiya", {"yeniceri": 300}, {}, "raid", true)
		arrive(gs)
		var m: Dictionary = gs.missions[0]
		if begun:
			gs.begin_akin(m["id"])
		var n: int = gs.reports.size()
		gs.clock_offset += 2000.0
		gs.advance()
		check(gs.reports.size() == n + 1 and not gs.reports[0]["land"].has("akin") and not gs.reports[0]["land"]["rounds"].is_empty(), "the Serasker leads it%s" % (" after a broken start" if begun else ""))
		gs.clock_offset += 2000.0
		gs.advance()
	# The old way is still there.
	gs.city["units"] = {"yeniceri": 300}
	gs.send_raid(isl, "eskiya", {"yeniceri": 300})
	check(not gs.missions[0].has("akin"), "without a word the Serasker leads")
	await process_frame

func arrive(gs: Node) -> void:
	gs.clock_offset += float(gs.missions[0]["arrive"]) - gs.now() + 1.0
	gs.advance()

func _screen() -> void:
	var gs: Node = root.get_node("GameState")
	root.size = Vector2i(600, 1300)
	gs.new_game()
	gs.profile["story_seen"] = true
	gs.profile["tutor"] = "done"
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(6)
	var hud: Control = game.ui_hud
	gs.plots["slot_01"]["level"] = 6
	gs.ships = 40
	var army := {"yeniceri": 60, "azap": 40, "kemankes": 40, "lagimci": 10}
	gs.city["units"] = army.duplicate()
	var isl: String = gs.city["island"]
	hud.dialog._raid = {"island": isl, "spot": "eskiya", "kind": "raid"}
	hud.dialog._open("raid")
	await frames(3)
	var lead: Button = hud.dialog.body.find_child("Akin", true, false)
	check(lead != null and hud.dialog.body.find_child("Raid", true, false) != null, "lead it yourself, or leave it to the Serasker")
	lead.pressed.emit()
	await frames(3)
	check(gs.missions.size() == 1 and gs.missions[0].get("akin", false), "the army set out to be led")
	arrive(gs)
	await frames(3)
	hud._refresh_siege()
	check(hud.siege_strip.visible and hud._siege_words.text.contains("Akını yönet"), "the strip calls the captain")
	hud.dialog.open_missions()
	await frames(3)
	var row: Button = hud.dialog.body.find_child("Lead", true, false)
	check(row != null, "so does the page of voyages")
	row.pressed.emit()
	await frames(3)
	var page: Control = hud.raid_page
	check(is_instance_valid(page) and not hud.dialog.visible, "the camp fills the screen")
	check(page._cards.size() == 4 and page._tools["!ordugah"].visible and page.picked == "!ordugah", "a card for every kind, the pavilion before them")
	check(hud.go_back() and gs.akin_waits(gs.missions[0]["id"]), "only looked: the army goes on waiting")
	await frames(3)
	check(not is_instance_valid(hud.raid_page), "the page is gone")
	hud.siege_strip.pressed.emit()
	await frames(3)
	page = hud.raid_page
	# The camp first: pavilion, a breastwork, the ranks; then the word is given.
	check(not page._start.visible and page._line.visible and not page._spells["boru"][0].visible, "before the camp there is nothing to begin")
	page.touch_field(Vector2(430, 700))
	check(page.sim.camp.is_empty(), "no pavilion among the bandits")
	page._on_line()
	check(not page.sim.camp.is_empty() and page._start.visible and page.picked == "azap", "it is pitched for him")
	page._process(0.1)
	page._process(0.1)
	check(page._camp.things.size() > 10, "tents and the band are seen")
	page._on_start()
	check(not page.sim.begun, "nobody attacks without men")
	page.pick("!metris")
	page.touch_field(page.sim.camp["at"] + page.sim.camp["way"] * 60.0)
	page._on_line()
	check(not page.sim.begun and page._left_to_set() == 0 and page._line.disabled, "the whole army stands in its ranks")
	check(hud.go_back() and gs.akin_waits(gs.missions[0]["id"]), "even now he may ride home and come back")
	await frames(3)
	hud.siege_strip.pressed.emit()
	await frames(3)
	page = hud.raid_page
	page.pick("azap")
	page.touch_field(Vector2(430, 700))
	check(not page.sim.begun, "a tap on the camp sets nobody down")
	var at := gate(page.sim)
	page.touch_field(at)
	check(page.sim.begun and page.sim.men[-1].unit == "azap" and gs.missions[0].get("akin_begun", false), "a tap on the ground does")
	page.pick("lagimci")
	while page.sim.hand["lagimci"] > 0:
		page.touch_field(at)
	check(page.picked != "lagimci" and page.picked != "", "an empty card gives way to the next")
	await frames(3)
	page._on_command("yagmur")
	check(page.armed == "yagmur", "the guns ask where")
	page.touch_field(Vector2(430, 660))
	check(page.armed == "" and page.sim.uses["yagmur"] == 1, "and are told")
	page._on_command("boru")
	check(page.sim.uses["boru"] == 0, "the horn needs no place")
	for id in page._cards:
		page.pick(id)
		while page.sim.hand[id] > 0:
			page.touch_field(at + Vector2(randf_range(-80, 80), 20))
	page._process(0.05)
	for i in 1600:
		if page.sim.over:
			break
		page._process(0.1)
	check(page.sim.over and not page.report.is_empty(), "fought to the end")
	page._show_end()
	await frames(2)
	check(page.find_child("Home", true, false) != null, "the way home")
	page.find_child("Home", true, false).pressed.emit()
	await frames(3)
	check(not is_instance_valid(hud.raid_page) and gs.missions[0]["phase"] == "back", "the army sails")
	hud.dialog.open_report(gs.reports[0]["id"])
	await frames(3)
	var film: Button = hud.dialog.body.find_child("AkinReplay", true, false)
	check(film != null, "the report has the akın")
	film.pressed.emit()
	await frames(3)
	page = hud.raid_page
	check(is_instance_valid(page) and page._replaying and page.sim.begun, "watched again")
	page.find_child("Pace", true, false).pressed.emit()
	for i in 1600:
		if page.sim.over:
			break
		page._process(0.1)
	check(page.sim.result()["akin"]["pct"] == gs.reports[0]["land"]["akin"]["pct"], "to the same end")
	hud.go_back()
	await frames(2)
	check(not is_instance_valid(hud.raid_page) and hud.dialog.visible, "back at the report")
	game.queue_free()
	await frames(2)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", what)
