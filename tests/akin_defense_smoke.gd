extends SceneTree
## The player's own town under attack: the enemy waits before the walls, the garrison is set
## inside, ladders, the sancak, the townsfolk, night and weather, the outcome and its report.

var errors := 0
var Akin: GDScript
var gs: Node

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)

func _test() -> void:
	gs = root.get_node("GameState")
	gs.save_path = "user://test_akin_defense.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var Sky: GDScript = load("res://scripts/day_light.gd")
	Sky.fixed_hour = 12.0
	Sky.fixed_rain = 0.0
	Akin = load("res://scripts/core/akin.gd")
	_rules()
	_sky(Sky)
	_ladders()
	await _at_the_gate()
	print("AKIN_DEFENSE_SMOKE_OK" if errors == 0 else "AKIN_DEFENSE_SMOKE_FAILED: %d" % errors)
	quit(mini(errors, 1))

func enemy_town(level: int) -> Dictionary:
	var gd: Node = root.get_node("GameData")
	for isl in gd._chart:
		for n in gd.island_data(isl)["neighbors"]:
			if not n.get("camp", false) and n.get("owner", "") != "" and int(n["level"]) == level:
				return load("res://scripts/town_view.gd").for_akin(isl, n["spot"])
	return {}

func set_men(a: RefCounted) -> void:
	var mid: Vector2 = a.from_town(Vector2(0, -60)).lerp(a.camps()[0][0], 0.6)
	for id in a.hand:
		for k in 400:
			if int(a.hand[id]) <= 0:
				break
			a.drop(id, mid + Vector2.from_angle(k * 2.4) * (4.0 + k * 1.5) * Vector2(1, 0.6))

func _rules() -> void:
	var town := enemy_town(6)
	var foe := {"yeniceri": 12, "azap": 14, "kemankes": 10, "lagimci": 3}
	var home := {"yeniceri": 14, "azap": 16, "kemankes": 16}
	var a: RefCounted = Akin.new()
	a.setup(foe, home, 6, {}, 4, town, {"defend": true})
	check(a.hilals() == 3 and a.camps().size() >= 1, "nothing is lost yet, and the enemy is seen")
	check(not a.can_drop(a.camps()[0][0]) and not a.drop("azap", a.camps()[0][0]), "nobody is set outside the walls")
	set_men(a)
	check(a.hand.values().all(func(n): return n == 0) and not a.begun, "the garrison is set before it begins")
	check(not a.command("sancak", a.from_town(Vector2.ZERO)), "no orders before the storm")
	for i in 5:
		a.step()
	check(a.time == 0.0, "the glass does not run yet")
	a.start()
	a.finish()
	check(not a.over, "a town is not called off")
	var told := false
	while not a.over:
		a.step()
		if a.ticks == 120:
			var n: int = a.men.size()
			check(not a.command("halk", a.camps()[0][0] if not a.camps().is_empty() else Vector2(30, 300)), "the people do not gather outside")
			told = a.command("halk", a.from_town(Vector2(0, 60))) and a.command("sancak", a.from_town(Vector2(0, 60)))
			check(a.men.filter(func(m): return m.folk).size() == 5 and a.men.size() >= n + 5, "the people come with their poles")
		for m in a.men:
			if m.folk and m.out < 0.0 and a.time > 14.0 and a.time < 14.2:
				check(a.inside(m.pos), "they stay inside")
	check(told, "both orders were heard")
	var r: Dictionary = a.result()
	check(not r["won"] and a.hilals() >= 1, "a fair garrison holds the town (%%%d)" % r["akin"]["pct"])
	check(gs.Battle.count(r["defender"]["start"]) == 46 and gs.Battle.count(r["defender"]["end"]) + gs.Battle.count(r["defender"]["lost"]) == 46, "the people stand in no muster roll")
	var b: RefCounted = Akin.new()
	b.setup(foe, home, 6, {}, 4, town, r["akin"])
	b.replay(a.orders)
	check(b.ticks == a.ticks and var_to_str(b.result()) == var_to_str(r), "a defence played again ends the same")
	var c: RefCounted = Akin.new()
	c.setup({"yeniceri": 60, "azap": 60, "kemankes": 40, "lagimci": 12, "topcu": 4}, {"azap": 4}, 6, {}, 4, town, {"defend": true})
	c.start()
	while not c.over:
		c.step()
	check(c.result()["won"] and c.hilals() == 0, "four men do not hold it (%%%d)" % roundi(c.broken * 100))
	for x: RefCounted in [a, b, c]:
		x.let_go()

func _sky(Sky: GDScript) -> void:
	var town := enemy_town(10)
	var all := []
	for sky in [{}, {"night": true}, {"air": "yagmur"}, {"night": true, "air": "sis"}]:
		var a: RefCounted = Akin.new()
		a.setup({"kemankes": 20, "tufekci": 10, "azap": 10}, {"kemankes": 10}, 10, {}, 3, town, sky)
		var at: Vector2 = a.from_town(Vector2(-1000, -200))
		while not a.can_drop(at):
			at.x -= 4
		for id in a.hand:
			a.drop(id, at)
		var bow: Object = a.men.filter(func(m): return m.side == 0 and m.unit == "kemankes")[0]
		var gun: Object = a.men.filter(func(m): return m.side == 0 and m.unit == "tufekci")[0]
		var spear: Object = a.men.filter(func(m): return m.side == 0 and m.unit == "azap")[0]
		all.append([bow.reach, gun.tempo, spear.reach, a.houses.filter(func(h): return h.kind == "burc")[0].range])
		a.let_go()
	var day: Array = all[0]
	var walls: RefCounted = Akin.new()
	walls.setup({"azap": 20}, {"kemankes": 20}, 10, {}, 3, town, {"defend": true})
	check(walls.men.any(func(m): return m.side == 1 and m.seat != null), "archers stand on the towers by themselves")
	walls.let_go()
	check(all[1][0] < day[0] and all[1][3] < day[3] and all[1][2] == day[2], "by night bows and towers see less, a spear is as long as ever")
	check(all[2][1] > day[1] and all[2][0] == day[0], "rain wets the powder, not the bows")
	check(all[3][0] < all[1][0], "fog by night is worse")
	Sky.fixed_hour = 23.0
	check(gs.battle_sky("x")["night"], "at eleven it is night")
	Sky.fixed_rain = 1.0
	check(gs.battle_sky("x")["air"] == "yagmur", "the rain over the town falls on the battle")
	Sky.fixed_hour = 12.0
	Sky.fixed_rain = 0.0
	check(gs.battle_sky("x") == {"night": false, "air": ""}, "a clear noon")

func _ladders() -> void:
	var town := enemy_town(10)
	var a: RefCounted = Akin.new()
	a.setup({"yeniceri": 60}, {"azap": 5}, 10, {}, 3, town)
	var at: Vector2 = a.from_town(Vector2(-1000, -200))
	while not a.can_drop(at):
		at.x -= 4
	for i in 30:
		a.drop("yeniceri", at + Vector2(-4, i * 5 - 75))
	var over := 0
	while not a.over and a.time < 60.0:
		a.step()
		if over == 0 and a.men.any(func(m): return m.side == 0 and m.climb < 0.0 and m.out < 0.0 and a.inside(m.pos)):
			over = a.fence.filter(func(h): return not h.up()).size() + 1
	check(a.fence.any(func(h): return h.ladder >= 1.0), "ladders are raised")
	check(over == 1, "men come over a wall that still stands")
	a.command("sancak", a.from_town(Vector2(0, 0)))
	check(not a.flag.is_empty() and a.uses["sancak"] == 2, "the sancak is planted")
	a.let_go()

func _at_the_gate() -> void:
	gs.city["units"] = {"yeniceri": 40, "azap": 40, "kemankes": 40}
	gs.resources["akce"] = 500.0
	var Cheats: GDScript = load("res://scripts/admin/cheats.gd")
	var n: int = gs.reports.size()
	check(Cheats.attack("loot", 3, 10.0), "an enemy is on the way")
	gs.clock_offset += 11.0
	gs.advance()
	var m: Dictionary = gs.akin_waiting()
	check(m.get("phase", "") == "gate" and gs.akin_word(m) == "Düşman kapıda", "he waits before the walls")
	check(gs.incoming_attacks().size() == 1 and gs.reports.size() == n, "nothing is decided yet")
	gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
	m = gs.akin_waiting()
	check(m.get("phase", "") == "gate", "he is still there after a restart")
	var a: RefCounted = gs.open_akin(m["id"])
	check(a != null and a.defend and a.town["owner"] == gs.ME, "the battle is laid out in the player's own town")
	var page: Control = load("res://scripts/ui/akin_page.gd").new()
	root.add_child(page)
	page.setup(a, m["id"])
	await process_frame
	page._on_line()
	check(a.hand.values().all(func(n): return int(n) == 0) and a.men.filter(func(m): return m.side == a.mine).all(func(m): return a.inside(m.pos) or a.wall_at(m.pos) >= 0.0), "the garrison takes its places by itself")
	gs.clock_offset += gs.akin_left(m["id"]) - 30.0
	page._watch_wait()
	check(not a.begun and page._patience < 31.0, "the last minute is counted down")
	gs.clock_offset += 28.0
	page._watch_wait()
	check(a.begun and gs.akin_left(m["id"]) > 100.0, "when the time is up the battle begins with the player")
	check(gs.akin_waiting().is_empty() and gs.open_akin(m["id"]) == null, "no second try once begun")
	page.go_back()
	check(is_instance_valid(page) and not page.is_queued_for_deletion(), "nobody leaves his own walls")
	var purse: float = gs.resources["akce"]
	var steps := 0
	while not a.over and steps < 4000:
		page._process(0.1)
		steps += 1
	check(a.time < 175.0, "the last few run away, nobody waits for the glass (%d s)" % a.time)
	check(a.over and gs.reports.size() == n + 1, "it ends in a report")
	var r: Dictionary = gs.reports[0]
	check(r["kind"] == "defense" and r["won"] and r["land"]["akin"]["defend"], "a strong garrison holds (%%%d, %s)" % [r["land"]["akin"]["pct"], r["land"]["attacker"]["start"]])
	check(int(r.get("spoils", 0)) > 0 and gs.resources["akce"] > purse + int(r["spoils"]) - 50.0, "and gleans the field (%s, %s)" % [r.get("spoils", 0), gs.resources["akce"]])
	var lost: int = gs.Battle.count(r["land"]["defender"]["lost"])
	check(gs.Battle.count(gs.units_home()) == 120 - lost, "the fallen are gone from the barracks (%d)" % lost)
	check(gs.incoming_attacks().is_empty(), "the enemy is gone")
	# The beaten band throws down its drums, runs and is gone; the winners play on.
	var beaten: String = "mavi" if a.hilals() > 0 else page.Camp.mine()
	check(page._camp.things.any(func(t): return t.key == "" and t.tone == beaten and t.runs < INF), "the losers' band stops")
	for i in 80:
		page._camp.step(0.1)
	check(page._camp.things.all(func(t): return t.man < 0) and page._camp.things.filter(func(t): return t.left >= 0).size() == 16, "sixteen men ran, their drums lie there")
	check(page._camp.things.all(func(t): return t.tone == beaten or t.runs == INF), "the others stay")
	page._show_end()
	await process_frame
	check(page.find_child("Home", true, false) != null, "the last word")
	page._leave()
	await process_frame
	var again: RefCounted = gs.akin_again(JSON.parse_string(JSON.stringify(r["land"])))
	again.replay(r["land"]["akin"]["orders"])
	check(again.hilals() == int(r["land"]["akin"]["hilal"]) and roundi(again.time) == int(r["land"]["akin"]["seconds"]), "the report can be watched again")
	again.let_go()
	# Nobody comes to lead: the Serasker decides when the time is up.
	Cheats.attack("loot", 3, 10.0)
	gs.clock_offset += 11.0
	gs.advance()
	gs.clock_offset += Akin.rule("gate_seconds") + 1.0
	gs.advance()
	check(gs.reports.size() == n + 2 and not gs.reports[0]["land"].has("akin") and gs.incoming_attacks().is_empty(), "without him the Serasker leads")
	# A fleet does not wait, and an exercise costs nothing.
	Cheats.attack("blockade", 3, 10.0)
	gs.clock_offset += 11.0
	gs.advance()
	check(gs.akin_waiting().is_empty() and gs.reports.size() == n + 3, "a blockade is met at sea at once")
	var men: int = gs.Battle.count(gs.units_home())
	var d: RefCounted = gs.drill_defense(1.0)
	d.start()
	while not d.over:
		d.step()
	check(gs.Battle.count(gs.units_home()) == men and gs.reports.size() == n + 3, "an exercise costs nobody")
	d.let_go()
