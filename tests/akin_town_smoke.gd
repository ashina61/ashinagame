extends SceneTree
## Akın against a governor's town: its own plots, its wall, its towers and the sea; the army
## waiting before it, plunder, the report, and the screen the finger pushes about.

var errors := 0
var Akin: GDScript

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	Akin = load("res://scripts/core/akin.gd")
	_town_battle()
	await _town_mission()
	print("AKIN_TOWN_SMOKE_OK" if errors == 0 else "AKIN_TOWN_SMOKE_FAILED: %d" % errors)
	quit(mini(errors, 1))

## The nearest governor's town of about this level: [island, spot, level].
func town_of(level: int) -> Array:
	var gd: Node = root.get_node("GameData")
	var out := []
	var best := 99
	for isl in gd._chart:
		for n in gd.island_data(isl)["neighbors"]:
			if not n.get("camp", false) and n.get("owner", "") != "" and absi(int(n["level"]) - level) < best:
				best = absi(int(n["level"]) - level)
				out = [isl, n["spot"], int(n["level"])]
		if best == 0:
			break
	return out

var on_roofs := 0      # how often somebody stood on a house, in the wall or in the sea

## Outside the wall on its western side.
func west(a: RefCounted) -> Vector2:
	var at: Vector2 = a.from_town(Vector2(-1000, -200))
	while not a.can_drop(at):
		at.x -= 4
	return at - Vector2(8, 0)

func storm(a: RefCounted) -> void:
	var at := west(a)
	while not a.over:
		for id in a.hand:
			if a.hand[id] > 0 and (a.ticks >= 40 or id in ["yeniceri", "azap", "lagimci"]):
				a.drop(id, at + Vector2(-6, (a.hand[id] * 37) % 160 - 80))
		a.step()
		for m in a.men:
			if m.out < 0.0 and not m.seat and m.climb < 0.0 and not a.yol.open(m.pos):
				on_roofs += 1

func _town_battle() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	var View: GDScript = load("res://scripts/town_view.gd")
	for look in 4:
		var spot := town_of([1, 5, 10, 18][look])
		var town: Dictionary = View.for_akin(spot[0], spot[1])
		check(int(town["look"]) == look, "level %d has wall %d" % [spot[2], look])
		var c: RefCounted = Akin.new()
		c.setup({"azap": 10}, gs._ai_base(spot[0], spot[2])["units"], spot[2], {}, 3, town)
		check(c.fence.size() == c.ring.size() and c.seconds_left() == 180.0, "the wall goes all round")
		check(c.fence.filter(func(h): return h.kind == "surkapi").size() == (2 if look > 0 else 0), "with the two gates of the town")
		check(c.fence.any(func(h): return h.rule.has("shot")) == (look >= 2), "towers shoot from the second wall on")
		var stands: Array = c.houses.slice(c.fence.size())
		check(stands.size() == town["plots"].values().filter(func(b): return b[0] != "" and b[0] != "surlar").size(), "every building of the town is there")
		for h in stands:
			var coast: bool = gd.plot(h.plot)["kind"] == "coast"
			check(c.inside(h.pos) != coast, "%s stands on its side of the wall" % h.look)
			check(not c.can_drop(h.pos), "nobody is set down on %s" % h.look)
		for h in c.fence:
			check(c.inside(h.pos + h.inward * 12.0) and not c.inside(h.pos - h.inward * 12.0), "the wall knows its inner side")
		check(stands.filter(func(h): return h.rule.has("chief")).size() == 1, "one Divanhane")
		for h in c.houses:
			check(not c.yol.open(h.pos), "nobody walks over %s" % h.kind)
		check(c.men.all(func(m): return m.seat or c.yol.open(m.pos)), "the guards stand in the streets")
		var road: PackedVector2Array = c.yol.find(west(c), c.from_town(Vector2(0, -60)))
		check(c.inside(west(c)) or not c.inside(road[-1]), "no way in while the wall stands")
		c._hurt(c._in_the_way(west(c), c.from_town(Vector2(0, -60))), 1e9, null)
		road = c.yol.find(west(c), c.from_town(Vector2(-200, 60)))
		check(c.inside(road[-1]) and road.size() > 3, "through the breach there is one")
		var last: Vector2 = west(c)
		for p in road:
			check(c.yol.clear(last, p), "the way leads round the houses")
			last = p
		check(not c.can_drop(c.from_town(Vector2(0, 1300))) and c.can_drop(west(c)), "land, not water")
		check(c.to_town(c.from_town(Vector2(120, -40))).distance_to(Vector2(120, -40)) < 0.01, "town and field agree")
		c.let_go()
	var at := town_of(5)
	var t: Dictionary = View.for_akin(at[0], at[1])
	var guard: Dictionary = gs._ai_base(at[0], at[2])["units"]
	var army := {"yeniceri": 90, "azap": 60, "kemankes": 60, "lagimci": 16, "cerrah": 5}
	var a: RefCounted = Akin.new()
	a.setup(army, guard, at[2], {}, 7, t)
	storm(a)
	var r: Dictionary = a.result()
	check(r["won"] and r["akin"]["hilal"] >= 2 and r["akin"]["town"] == t, "a good army takes the town (%%%d)" % r["akin"]["pct"])
	check(gs.Battle.count(r["attacker"]["end"]) + gs.Battle.count(r["attacker"]["lost"]) == gs.Battle.count(army), "every man is counted")
	var b: RefCounted = Akin.new()
	b.setup(army, guard, at[2], {}, 7, t)
	b.replay(a.orders)
	check(b.ticks == a.ticks and var_to_str(b.result()) == var_to_str(r), "a town played again ends the same")
	var few: RefCounted = Akin.new()
	few.setup({"azap": 8}, guard, at[2], {}, 7, t)
	storm(few)
	check(not few.result()["won"], "eight men do not take a town")
	check(on_roofs == 0, "nobody walks over a house (%d)" % on_roofs)
	var w: RefCounted = Akin.new()
	w.setup({"lagimci": 4, "deli": 6}, guard, at[2], {}, 7, t)
	for id in ["lagimci", "deli"]:
		w.drop(id, west(w))
	w.step()
	for m in w.men:
		if m.side == 0:
			w._look_round(m)
			if m.unit == "lagimci":
				check(m.target in w.fence, "the sapper goes for the wall")
			else:
				check(m.target.rule.has("chief"), "the deli for the Divanhane")
	for x in [a, b, few, w]:
		x.let_go()

func _town_mission() -> void:
	var gs: Node = root.get_node("GameState")
	root.size = Vector2i(600, 1300)
	gs.save_path = "user://test_akin_town.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.profile["story_seen"] = true
	gs.profile["tutor"] = "done"
	gs.plots["slot_01"]["level"] = 6
	gs.plots["slot_04"] = {"building": "iskele", "level": 4}
	gs.ships = 60
	var isl: String = gs.city["island"]
	var spot := ""
	for n in root.get_node("GameData").island_data(isl)["neighbors"]:
		if not n.get("camp", false) and n.get("owner", "") != "" and gs.Battle.count(gs.ai_city(isl, n["spot"])["units"]) < 120:
			spot = n["spot"]
	check(spot != "", "a town next door")
	var army := {"yeniceri": 150, "azap": 60, "kemankes": 60, "lagimci": 16}
	var fleet := {"kadirga": 40}
	gs.city["units"] = army.merged(fleet)
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(6)
	var hud: Control = game.ui_hud
	hud.dialog._raid = {"island": isl, "spot": spot, "kind": "occupy"}
	hud.dialog._open("raid")
	await frames(3)
	check(hud.dialog.body.find_child("Akin", true, false) == null, "an occupation is the Serasker's")
	hud.dialog._raid = {"island": isl, "spot": spot, "kind": "raid"}
	hud.dialog._open("raid")
	await frames(3)
	check(hud.dialog.body.find_child("Akin", true, false) != null, "a town can be led too")
	hud.dialog.close()
	# Beaten at sea there is no akın.
	var strong := town_of(8)
	check(gs.Battle.count(gs.ai_city(strong[0], strong[1])["fleet"]) > 0, "a town with galleys")
	check(gs.send_raid(strong[0], strong[1], {"azap": 5}, {}, "raid", true) == gs.Mission.OK, "sent without a fleet")
	arrive(gs)
	check(gs.missions[0]["phase"] == "back" and not gs.missions[0].has("akin") and gs.akin_waiting().is_empty(), "who never landed leads nothing")
	gs.clock_offset += float(gs.missions[0]["back"]) - gs.now() + 1.0
	gs.advance()
	gs.ai_cities.clear()
	gs.city["units"] = army.merged(fleet)
	check(gs.send_raid(isl, spot, army, fleet, "raid", true) == gs.Mission.OK, "the army sails")
	arrive(gs)
	var id: String = gs.akin_waiting().get("id", "")
	check(id != "" and gs.army_word(gs.missions[0]).contains("surların önünde"), "it waits before the wall")
	hud.open_akin(id)
	await frames(4)
	var page: Control = hud.raid_page
	check(page != null and page.sim.town.get("name", "") == gs.neighbor_at(isl, spot)["city"] and page._arts.size() > 4, "the town itself is on the screen")
	var k: float = page.size.x / 600.0
	check(page.sim.field.x * page._zoom >= 600.0 - 0.1, "no edge of the ground shows")
	check(not page._flight.is_empty() and page._zoom > page._least_zoom(), "it opens over the Divanhane and draws back")
	check(page._show.folk.size() > 10, "people walk the streets")
	# A slide moves the picture and sets nobody down; a short tap does.
	page._zoom_at(Vector2(300, 400) * k, 1.6)
	var eye: Vector2 = page._eye
	press(page, Vector2(300, 400) * k, true)
	for i in 6:
		var move := InputEventMouseMotion.new()
		move.position = Vector2(300 + (i + 1) * 20, 400) * k
		move.relative = Vector2(20, 0) * k
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		page._on_touch(move)
	press(page, Vector2(420, 400) * k, false)
	check(page._eye.x > eye.x + 60.0 and not page.sim.begun, "a slide pushes the town about")
	check(page._flight.is_empty(), "the finger takes the picture over")
	page._look(Vector2.ZERO, page._least_zoom())
	var ground: Vector2 = west(page.sim)
	var tap: Vector2 = (page._eye + ground * page._zoom) * k
	check(page._on_field(tap).distance_to(ground) < 1.0, "the finger finds its spot")
	press(page, tap, true)
	press(page, tap, false)
	check(page.sim.begun and page.sim.men.filter(func(m): return m.side == 0).size() > 0, "a tap sets men down")
	for kind in page._cards:
		page.pick(kind)
		var n := 0
		while page.sim.hand[kind] > 0:
			n += 1
			page.touch_field(ground + Vector2(-6, n * 37 % 160 - 80))
	for i in 4:
		page._process(0.05)
	check(page._show.folk.all(func(s): return s.flees), "everybody runs")
	var ran := 0
	var burnt := 0
	check(page._quarter.huts.size() > 20 and page._quarter.huts.all(func(h): return page._quarter._bytes[h.n * 3 + 2] > 0), "the houses round the great ones are known")
	for i in 1900:
		if page.sim.over:
			break
		page._process(0.1)
		ran = maxi(ran, page._show.folk.size())
		burnt = maxi(burnt, page._quarter.huts.filter(func(h): return h.burns()).size())
	await frames(2)
	check(page.sim.over and page._fallen > 0, "the wall opened")
	check(ran > 20 and ran <= page._show.MOST_FOLK, "people pour out of the burning houses (%d)" % ran)
	check(burnt > 0 and burnt <= page._quarter.MOST_FIRES, "houses burn (%d at once)" % burnt)
	var down: Array = page._quarter.huts.filter(func(h): return not h.up())
	check(down.size() == page._quarter.fallen and down.size() > 3 and down.size() < page._quarter.huts.size() * 0.7, "a part of them comes down (%d of %d)" % [down.size(), page._quarter.huts.size()])
	for i in 30:
		page._process(0.1)
	check(down.all(func(h): return page._quarter._bytes[h.n * 3] == 255), "and lies in ruins on the picture")
	check(page._show.folk.is_empty(), "the streets are empty when it is over")
	check(page.sim.houses.all(func(h): return h.up() or page._show._falls.has(h)), "whatever fell was seen to fall")
	check(page._show._show > 0.0 or page._show.fireworks.size() > 0, "rockets over the bay")
	page._show_end()
	page._process(0.1)
	await frames(3)
	check(page.find_child("Moons", true, false) != null, "the crescents drop into place")
	var r: Dictionary = gs.reports[0]
	check(r["won"] and r["land"]["akin"].has("town") and gs.Battle.count(r["loot"]) > 0, "the town is plundered")
	hud.go_back()
	await frames(2)
	gs.save_game()
	gs.load_game()
	var land: Dictionary = gs.reports.filter(func(x): return x["id"] == r["id"])[0]["land"]
	check(Akin.can_replay(land["akin"]), "it can be watched again")
	var old: Dictionary = land["akin"].duplicate()
	old.erase("rules")
	check(not Akin.can_replay(old), "a raid under older rules cannot")
	var again: RefCounted = gs.akin_again(land)
	again.replay(land["akin"]["orders"])
	check(again.result()["akin"]["pct"] == r["land"]["akin"]["pct"] and again.result()["attacker"]["lost"] == r["land"]["attacker"]["lost"], "the report plays the same battle after a save")
	again.let_go()
	game.queue_free()
	await frames(2)

func press(page: Control, at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	page._on_touch(e)

func arrive(gs: Node) -> void:
	gs.clock_offset += float(gs.missions[0]["arrive"]) - gs.now() + 1.0
	gs.advance()

func frames(n: int) -> void:
	for i in n:
		await process_frame

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", what)
