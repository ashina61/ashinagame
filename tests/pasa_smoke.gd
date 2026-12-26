extends SceneTree
## Paşalar: places at court, deeds that win a heart, loyalty, prisoners, skills, sitting in a town, leading an
## army (shorter way, harder blows, the shout in an akın), learning, wounds, the save, the pages.

var errors := 0
var gs: Node
var gd: Node
var court: RefCounted

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: ", what)

func _test() -> void:
	gs = root.get_node("GameState")
	gd = root.get_node("GameData")
	court = gs.pashas
	gs.save_path = "user://test_pasa.json"
	gs.new_game()
	_hire()
	_skills()
	_town()
	_war()
	_akin()
	_heart()
	_save()
	await _screen()
	print("PASA_SMOKE_OK" if errors == 0 else "PASA_SMOKE_FAILED: %d" % errors)
	quit(mini(errors, 1))

func divan(level: int) -> void:
	for id in gs.cities[0]["plots"]:
		if gs.cities[0]["plots"][id]["building"] == "divan":
			gs.cities[0]["plots"][id]["level"] = level

func _hire() -> void:
	check(gd.pashas["who"].size() == 12, "twelve faces")
	for id in gd.pashas["who"]:
		check(ResourceLoader.exists("res://assets/ui/pasalar/%s.webp" % id), "a portrait for " + id)
		check(court.deeds(id).size() == 2 and court.def(id)["say"] != "", "he says what he wants: " + id)
	divan(4)
	gs.resources["akce"] = 40000.0
	check(court.slots() == 0 and court.next_slot() == 5, "no place before the fifth level")
	check(court.seek("barut") != "", "nobody listens to a small town")
	divan(10)
	check(court.slots() == 2, "two places at the tenth")
	check(court.hire("barut") != "" and court.list.is_empty(), "money alone brings nobody")
	check(court.seek("kartal") != "", "the great ones look for a greater Divan")
	check(court.seek("kimse") != "" and court.hire("kimse") != "", "a stranger is not found")
	# What was done before he was asked does not count, nor what he did not ask for.
	court.did("towns", 3)
	check(court.seek("barut") == "" and court.done("barut") == [0, 0], "word is sent")
	gs._count("trades", 5)
	check(court.done("barut") == [0, 0], "he does not care for trade")
	gs._add_report(_report(true, 60, {}))
	check(court.done("barut")[0] == 1 and court.done("barut")[1] == 60, "a town and sixty men")
	gs._add_report(_report(false, 40, {}))
	check(court.done("barut")[0] == 1 and court.done("barut")[1] == 100, "a lost battle still felled men")
	# Turning to another keeps what was done.
	check(court.seek("defter") == "" and court.done("defter") == [0, 40000], "his gold is seen at once")
	gs._count("trades", 50)
	gs.resources["akce"] = 60000.0
	court.tick(gs.now())
	check(court.ready("defter") and court.done("defter") == [12, 50000], "never more than he asked")
	gs.resources["akce"] = 55000.0
	check(court.ready("defter") and court.done("barut")[1] == 100, "once seen, seen")
	check(court.calls() == 1, "the page calls")
	var first: int = court.hire_cost()
	check(court.hire("defter") == "" and gs.resources["akce"] <= 55000.0 - first + 1.0, "welcomed with a robe")
	check(court.list[0]["loyal"] == 60.0 and court.seeking == "" and court.calls() == 1, "he has a point to spend")
	check(court.hire_cost() > first, "the next one asks more")
	check(court.seek("defter") != "" and court.hire("defter") != "", "nobody comes twice")
	check(court.pay() > 0.0 and gs.upkeep() >= court.pay(), "the capital pays him")

func _report(won: bool, fallen: int, more: Dictionary) -> Dictionary:
	var r: Dictionary = gs._new_report("raid", gs.now(), {"island": "x", "spot": "y", "target": "Kaleönü", "owner": "Vali", "level": 5, "mode": "raid", "camp": false, "won": won, "sea": {}, "loot": {},
		"land": {"won": won, "rounds": [], "wall_start": 0, "wall_end": 0, "attacker": {"start": {"azap": 100}, "end": {"azap": 100}, "lost": {}}, "defender": {"start": {"azap": fallen}, "end": {}, "lost": {"azap": fallen}}}})
	r.merge(more, true)
	return r

## Warmth and cold, the robe of honour, the one who leaves; prisoners on both sides.
func _heart() -> void:
	var p: Dictionary = court.list[0]
	var id: String = p["id"]
	p["loyal"] = 60.0
	p["post"] = ""
	p["mission"] = ""
	p["mood_at"] = gs.now() - 86400.0 * 40
	gs.resources["akce"] = 1.0e6
	court.tick(gs.now())
	check(is_equal_approx(p["loyal"], 45.0), "idle for weeks he cools, and no further")
	check(court.zeal(p) < 1.0 and court.mood(p) == "Gönülsüz", "and gives less")
	p["post"] = gs.cities[0]["id"]
	p["mood_at"] = gs.now() - 86400.0 * 4
	court.tick(gs.now())
	check(is_equal_approx(p["loyal"], 51.0), "a seat warms him")
	gs.resources["akce"] = 0.0
	p["mood_at"] = gs.now() - 86400.0 * 60
	court.tick(gs.now())
	check(p["loyal"] >= 25.0 and p["loyal"] < 30.0 and not court.sulking(p), "an empty chest cools him, but he waits for his ruler")
	gs.resources["akce"] = 1.0e6
	check(court.kaftan(id) == "" and p["loyal"] > 37.0 and court.kaftan(id) != "", "a robe, and not two the same day")
	p["loyal"] = 90.0
	check(court.zeal(p) > 1.0, "the devoted give more than they have")
	p["loyal"] = 20.0
	court.tick(gs.now())
	check(court.sulking(p) and court.check_lead(id) != "" and court.leaves_at(p) < INF and court.next_event(gs.now()) < INF, "he sulks and leads nobody")
	p["gift_at"] = 0.0
	check(court.kaftan(id) == "" and court.leaves_at(p) == INF, "won back")
	# Routed before a town: with enough tries he is caught once.
	p["loyal"] = 60.0
	p["mission"] = ""
	for i in 60:
		if p["held"].is_empty():
			p["hurt"] = 0.0
			var lost := _report(false, 5, {"island": "ada_x", "spot": "spot_07"})
			lost["land"]["attacker"]["lost"] = {"azap": 80}
			court.fought(lost, p)
			p["loyal"] = 60.0
	check(not p["held"].is_empty() and court.check_lead(id) != "" and court.seated(0).is_empty(), "a prisoner leads and governs nobody")
	check(court.dismiss(id) != "" and court.calls() >= 1, "he is not sent away from there")
	gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())))
	p = court.list[0]
	check(p["held"].get("spot", "") == "spot_07", "still there after loading")
	court.saw(_report(true, 5, {"island": "ada_x", "spot": "spot_08"}))
	check(not p["held"].is_empty(), "another town does not help")
	court.saw(_report(true, 5, {"island": "ada_x", "spot": "spot_07"}))
	check(p["held"].is_empty() and p["loyal"] == 75.0, "his prison is taken: he will not forget it")
	p["held"] = {"town": "Kaleönü", "island": "a", "spot": "b", "until": gs.now() + 99.0}
	var had: float = gs.resources["akce"]
	check(court.ransom(id) == "" and p["held"].is_empty() and gs.resources["akce"] < had, "or he is paid for")
	p["held"] = {"town": "Kaleönü", "island": "a", "spot": "b", "until": gs.now() - 1.0}
	court.tick(gs.now())
	check(p["held"].is_empty() and p["loyal"] < 75.0, "or he runs, and bears a grudge")
	# Theirs in our hands.
	court.captive = {}
	for i in 40:
		if court.captive.is_empty():
			gs._add_report(_report(true, 5, {"level": 9}))
	var c: Dictionary = court.captive
	check(not c.is_empty() and court.of(c["id"]).is_empty(), "sooner or later one is caught")
	had = gs.resources["akce"]
	check(court.sell_captive() == "" and gs.resources["akce"] == had + c["ransom"] and court.sell_captive() != "", "sold once")
	court.captive = {"id": "kaplan", "town": "Kaleönü", "until": gs.now() + 99.0, "ransom": 5000}
	check(court.free_captive() == "" and "kaplan" in court.friends and court.progress("kaplan") >= 0.6, "set free, he thinks well of us")
	court.captive = {"id": "sessiz", "town": "Kaleönü", "until": gs.now() + 99.0, "ransom": 5000}
	gs.resources["akce"] = 1.0e6
	check(court.check_enlist() == "" and court.enlist_captive() == "" and court.of("sessiz")["loyal"] == 30.0, "taken into service with half a heart")
	court.captive = {"id": "kalem", "town": "Kaleönü", "until": gs.now() - 1.0, "ransom": 5000}
	check(court.enlist_captive() != "" and court.captive.is_empty(), "no place left, and his people came for him")
	# One who leaves comes back as he was.
	var s: Dictionary = court.of("sessiz")
	s["level"] = 7
	s["loyal"] = 10.0
	s["sulk"] = gs.now() - 8.0 * 86400.0
	court.tick(gs.now())
	check(court.of("sessiz").is_empty() and court.gone["sessiz"] == 7, "a week of sulking and he is gone")
	court.seek("sessiz")
	court.did("hafiye", 99)
	court.did("towns", 99)
	check(court.hire("sessiz") == "" and court.of("sessiz")["level"] == 7 and court.of("sessiz")["points"] == 7 and court.of("sessiz")["loyal"] == 45.0, "won again he knows what he knew")
	check(court.dismiss("sessiz") == "" and court.list.size() == 1, "sent home")

func _skills() -> void:
	var p: Dictionary = court.list[0]
	check(p["points"] == 1 and court.teach(p["id"], "hucum") == "", "the first point")
	check(court.teach(p["id"], "hucum") != "", "no second without a level")
	court.learn(p, court.need(1) + court.need(2), gs.now())
	check(p["level"] == 3 and p["points"] == 2, "two levels, two points")
	court.learn(p, 1.0e9, gs.now())
	check(p["level"] == int(gd.pashas["max_level"]) and p["xp"] == 0.0, "the last level is the last")
	for i in 9:
		court.teach(p["id"], "hucum")
	check(p["skills"]["hucum"] == 5, "five steps in a skill")
	gs.resources["akce"] = 1.0e6
	check(court.forget(p["id"]) == "" and p["points"] == 20 and p["skills"].is_empty(), "all points back")

func _town() -> void:
	var p: Dictionary = court.list[0]
	var before: float = gs.bonus("tax_pct")
	for i in 5:
		court.teach(p["id"], "hazine")
	check(is_equal_approx(gs.bonus("tax_pct"), before), "without a seat he helps no town")
	check(court.post(p["id"], gs.cities[0]["id"]) == "" and court.seated(0) == p, "he sits down")
	check(gs.bonus("tax_pct") >= before + 15.0, "the taxes rise")
	p["hurt"] = gs.now() + 100.0
	check(court.seated(0).is_empty() and gs.bonus("tax_pct") <= before + 0.01, "a wounded man governs nothing")
	p["hurt"] = 0.0
	p["level"] = 5
	p["xp"] = 0.0
	p["since"] = gs.now() - 7300.0
	court.tick(gs.now())
	check(is_equal_approx(p["xp"], 2.0 * float(gd.pashas["xp"]["post_hour"])), "the office teaches by the hour")
	check(court.next_event(gs.now()) == INF, "nothing to wait for")

func _war() -> void:
	var p: Dictionary = court.list[0]
	p["points"] = 20
	for i in 5:
		for s in ["hucum", "ruzgar", "bekci"]:
			court.teach(p["id"], s)
	var plain: Dictionary = gs.battle_bonus()
	var led: Dictionary = gs.battle_bonus(p)
	var guard: Dictionary = gs.battle_bonus(p, true)
	check(led["_bonus"]["attack_pct"] >= float(plain.get("_bonus", {}).get("attack_pct", 0.0)) + 15.0, "he drives the men")
	check(guard["_bonus"]["attack_pct"] >= led["_bonus"]["attack_pct"] + 25.0, "more so behind his own walls")
	gs.missions.clear()
	gs.ships = 60
	gs.cities[0]["units"] = {"azap": 200, "yeniceri": 200, "topcu": 20}
	var camp := {}
	for n in gd.island_data(gs.city["island"])["neighbors"]:
		if not n.get("camp", false):
			camp = n
	var slow: int = gs.march_seconds(gs.city["island"], camp["spot"])
	check(gs.send_raid(gs.city["island"], camp["spot"], {"yeniceri": 150, "topcu": 20}, {}, "raid", false, p["id"]) == gs.Mission.OK, "the army leaves")
	var m: Dictionary = gs.missions[-1]
	check(m["pasha"] == p["id"] and p["mission"] == m["id"], "with him at its head")
	check(m["arrive"] - m["depart"] < slow * 0.85, "the way is shorter")
	check(court.check_lead(p["id"]) != "" and court.seated(0).is_empty(), "he is nowhere else")
	check(court.dismiss(p["id"]) != "", "nobody is dismissed on the march")
	var ai: Dictionary = gs.ai_city(gs.city["island"], camp["spot"])
	gs.ai_cities["%s:%s" % [gs.city["island"], camp["spot"]]] = {"units": {"azap": 60}, "fleet": {}, "stock": ai["stock"], "at": gs.now()}
	var xp: float = p["xp"] + 0.0
	var level: int = p["level"]
	m["arrive"] = gs.now() - 1.0
	gs.advance()
	for i in 40:
		if m["phase"] == "siege":
			m["next_round"] = gs.now() - 1.0
			gs.advance()
	var r: Dictionary = gs.reports[0]
	check(r["won"] and r.get("pasha", {}).get("id", "") == p["id"], "won, and the report names him")
	check(p["level"] > level or p["xp"] > xp, "he learnt from it")
	m["back"] = gs.now() - 1.0
	gs.advance()
	check(p["mission"] == "" and court.seated(0) == p, "home, and back on his seat")
	var lost := {"kind": "raid", "time": gs.now(), "won": false, "land": {"attacker": {"start": {"azap": 50}, "lost": {"azap": 50}}, "defender": {"lost": {"azap": 3}}}, "sea": {}}
	court.fought(lost, p)
	check(court.hurt(p) and lost["pasha"]["hurt"] and court.check_lead(p["id"]) != "", "a defeat keeps him in bed")
	check(court.next_event(gs.now()) < INF, "his recovery is waited for")
	check(not gs.battle_bonus(p).get("_bonus", {}).has("pasha"), "a wounded man leads nobody")
	p["hurt"] = 0.0

func _akin() -> void:
	var p: Dictionary = court.list[0]
	var Akin: GDScript = load("res://scripts/core/akin.gd")
	var bare: RefCounted = Akin.new()
	bare.setup({"azap": 60}, {"azap": 20}, 3, {}, 5)
	check(not "pasa" in bare.commands() and bare.pasha() == "", "no paşa, no shout")
	var a: RefCounted = Akin.new()
	a.setup({"azap": 60}, {"azap": 20}, 3, gs.battle_bonus(p), 5)
	check("pasa" in a.commands() and a.pasha() == p["id"], "the fifth order")
	for i in 5:
		a.drop("azap", Vector2(0, 700) + Vector2(i * 20, 0))
	for i in 5:
		a.step()
	var man: Object = null
	for m in a.men:
		if m.side == a.mine:
			man = m
	check(man != null, "men on the field")
	if man == null:
		return
	man.hp = man.full * 0.5
	check(a.command("pasa"), "he shouts")
	check(man.hp > man.full * 0.6, "the men gather themselves")
	var before: float = man.hp
	a._hurt(man, 2.0, null)
	check(is_equal_approx(before - man.hp, 1.0), "and take half of every blow")
	check(not a.command("pasa"), "only once")

func _save() -> void:
	var p: Dictionary = court.list[0]
	var data: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	var level: int = p["level"]
	gs.from_dict(data)
	check(court.list.size() == 1 and court.list[0]["level"] == level and court.list[0]["post"] == gs.cities[0]["id"], "saved and read")
	check(court.list[0]["skills"].values().reduce(func(a, b): return a + b, 0) + court.list[0]["points"] == level and not court.list[0]["skills"].is_empty(), "with what he knows")
	data["pashas"] = [{"id": "kimse"}, {"id": "kartal", "level": 999, "skills": {"hucum": 77, "yok": 3}, "post": "nowhere"}, {"id": "kartal"}, 5]
	gs.from_dict(data)
	check(court.list.size() == 1 and court.list[0]["level"] == 20 and court.list[0]["loyal"] == 70.0 and court.list[0]["skills"] == {"hucum": 5} and court.list[0]["post"] == "", "a crooked save is put right")
	data.erase("pashas")
	gs.from_dict(data)
	check(court.list.is_empty(), "old saves have none")
	data["pashas"] = {"list": [{"id": "molla", "level": 3}], "seeking": "yok", "seen": {"barut": [1], "defter": [2, 3]}, "friends": ["x", "celik"], "gone": {"kalem": 99}, "captive": {"id": "yok"}, "near": -4}
	gs.from_dict(data)
	check(court.seeking == "" and court.seen == {"defter": [2, 3]} and court.friends == ["celik"] and court.gone == {"kalem": 20} and court.captive.is_empty() and court.near == 0, "and so is the rest")
	data["pashas"] = []
	gs.from_dict(data)

func _screen() -> void:
	root.size = Vector2i(720, 1280)
	divan(12)
	gs.resources["akce"] = 1.0e6
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for i in 5:
		await process_frame
	var d: Control = game.ui_hud.dialog
	d.open_pashas()
	await process_frame
	check(d.find_children("Stranger_*", "", true, false).size() == 12, "twelve who are not here yet")
	d.find_child("Stranger_barut", true, false).pressed.emit()
	await process_frame
	d.find_child("Seek", true, false).pressed.emit()
	await process_frame
	check(court.seeking == "barut" and d.find_child("Hire", true, false) == null, "word is sent by the button")
	court.did("towns", 99)
	court.did("fallen", 9999)
	d.open_pashas()
	await process_frame
	check(d.find_child("Sought", true, false) != null, "the sought one on the first page")
	d.find_child("Hire", true, false).pressed.emit()
	await process_frame
	check(court.list.size() == 1, "welcomed by the button")
	var id: String = court.list[0]["id"]
	check(d.find_child("Pasha_" + id, true, false) != null, "his niche")
	court.captive = {"id": "kaplan", "town": "Kaleönü", "until": gs.now() + 99.0, "ransom": 5000}
	d.open_pashas()
	await process_frame
	d.find_child("Captive", true, false).find_child("Free", true, false).pressed.emit()
	await process_frame
	check(court.captive.is_empty() and "kaplan" in court.friends, "set free by the button")
	d.open_pashas(id)
	await process_frame
	d.find_child("Skill_hucum", true, false).find_child("Teach", true, false).pressed.emit()
	await process_frame
	check(court.list[0]["skills"].get("hucum", 0) == 1, "taught by the button")
	d.find_child("Kaftan", true, false).pressed.emit()
	await process_frame
	check(court.list[0]["loyal"] > 70.0, "a robe by the button")
	d.find_child("Seat_" + gs.cities[0]["id"], true, false).pressed.emit()
	await process_frame
	check(court.list[0]["post"] == gs.cities[0]["id"], "seated by the button")
	gs.cities[0]["units"] = {"azap": 50}
	gs.missions.clear()
	for n in gd.island_data(gs.city["island"])["neighbors"]:
		if not n.get("camp", false):
			d.open_raid(gs.city["island"], n["spot"], "raid")
			break
	await process_frame
	var face: Button = d.find_child("PashaPick", true, false).find_child("Pasha_" + id, true, false)
	face.pressed.emit()
	await process_frame
	check(d._raid.get("pasha", "") == id, "picked on the expedition page")
	game.queue_free()
	await process_frame
