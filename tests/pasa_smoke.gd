extends SceneTree
## Paşalar: places at court, the week's candidates, hiring, skills, sitting in a town, leading an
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
	divan(4)
	check(court.slots() == 0 and court.next_slot() == 5, "no place before the fifth level")
	var all: Array = court.candidates()
	check(all.size() == 3 and all == court.candidates(), "the same three all week")
	gs.resources["akce"] = 1.0e6
	check(court.hire(all[0]) != "", "no place, no paşa")
	divan(10)
	check(court.slots() == 2, "two places at the tenth")
	var first: int = court.hire_cost()
	check(court.hire(all[0]) == "" and gs.resources["akce"] <= 1.0e6 - first + 1.0, "hired and paid")
	check(court.hire_cost() > first, "the next one asks more")
	check(court.hire(all[0]) != "", "nobody is hired twice")
	check(court.hire("kimse") != "", "a stranger is not hired")
	check(court.pay() > 0.0 and gs.upkeep() >= court.pay(), "the capital pays him")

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
	check(court.list.size() == 1 and court.list[0]["level"] == 20 and court.list[0]["skills"] == {"hucum": 5} and court.list[0]["post"] == "", "a crooked save is put right")
	data.erase("pashas")
	gs.from_dict(data)
	check(court.list.is_empty(), "old saves have none")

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
	check(d.find_children("Candidate_*", "", true, false).size() == 3, "three candidates on the page")
	d.find_child("Hire", true, false).pressed.emit()
	await process_frame
	check(court.list.size() == 1, "hired by the button")
	var id: String = court.list[0]["id"]
	check(d.find_child("Pasha_" + id, true, false) != null, "his card")
	d.open_pashas(id)
	await process_frame
	d.find_child("Skill_hucum", true, false).find_child("Teach", true, false).pressed.emit()
	await process_frame
	check(court.list[0]["skills"].get("hucum", 0) == 1, "taught by the button")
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
