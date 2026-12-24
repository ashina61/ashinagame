extends SceneTree
## The film of a battle tells the truth: as many figures fall as the report says,
## the wall comes down in its round, everybody stays on the field, and a siege that
## goes on is watched round by round to its end.
var errors := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ", what)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	var B: GDScript = gs.Battle
	gs.save_path = "user://test_film_%d.json" % OS.get_process_id()
	gs.new_game()
	root.size = Vector2i(540, 1200)
	var fights := {
		"field": [B.fight({"azap": 60, "yeniceri": 40, "kemankes": 40, "tufekci": 20, "sipahi": 12, "topcu": 4, "cerrah": 5}, {"azap": 70, "deli": 14, "humbaraci": 12, "mancinik": 3}), false, false],
		"breach": [B.fight({"azap": 80, "yeniceri": 90, "kemankes": 40, "topcu": 14, "sahi": 6, "sipahi": 10}, {"azap": 90, "yeniceri": 50, "kemankes": 40, "topcu": 3, "deli": 20}, 2, {}, {}, 20), false, false],
		"defence": [B.fight({"azap": 60, "mancinik": 14}, {"azap": 60, "kemankes": 50, "asci": 3}, 5), false, true],
		"sea": [B.fight({"kadirga": 14, "bastarda": 4, "ates_kayigi": 4}, {"cektiri": 10, "mavna": 3, "kalyon": 1}), true, false],
		"tiny": [B.fight({"azap": 3}, {"kemankes": 1}), false, false],
	}
	for key in fights:
		var fight: Dictionary = fights[key][0]
		var before := fight.duplicate(true)
		var replay: Control = load("res://scripts/ui/battle_replay.gd").new()
		root.add_child(replay)
		replay.show_rounds(fight, fights[key][1], fights[key][2], gs.banner_of("Vali"))
		await process_frame
		replay.set_process(false)
		var film: Control = replay.film
		check(film._men.size() > 0 and film._men.size() <= 60, "%s has figures (%d)" % [key, film._men.size()])
		# As many of every unit are left at the end as the report says.
		var last: int = fight["rounds"].size()
		for side in 2:
			var army: Dictionary = fight["attacker" if side == 0 else "defender"]
			for id in army["start"]:
				var all: Array = film._men.filter(func(a): return a.side == side and a.id == id)
				var lost := 0
				for one in fight["rounds"]:
					lost += int(one.get(("attacker" if side == 0 else "defender") + "_lost", {}).get(id, 0))
				var alive: int = all.filter(func(a): return a.dies >= last).size()
				check(not all.is_empty(), "%s: somebody stands for %s" % [key, id])
				check((alive == 0) == (lost >= int(army["start"][id])), "%s: %s wiped out only if the report says so" % [key, id])
		check(film.phase == "intro" and replay.turn == 0, "%s begins with the march" % key)
		var fell := false
		var steps := 0
		while film.phase != "over" and steps < 4000:
			replay._process(0.05)
			steps += 1
			fell = fell or film._down
			# No horse on a wall, and guns only where there is room for them.
			if film.siege and film._men.any(func(a): return a.up and a.role == "flank"):
				check(false, "%s: a rider stands on the wall" % key)
				break
			for a in film._men:
				if film.phase == "round" and not a.gone and not a.hidden and a.falling < 0.0 and not film.on_field(a.pos):
					check(false, "%s: %s left the field at %s" % [key, a.id, a.pos])
					steps = 4000
					break
		check(film.phase == "over", "%s comes to its end" % key)
		if film._breach:
			check(film._breach.modulate.a == (1.0 if fell else 0.0), "%s: the breach is seen whole" % key)
		check(fell == (int(fight["wall_start"]) > 0 and int(fight["wall_end"]) == 0), "%s: the wall falls only if it fell" % key)
		check(replay.turn == last - 1 and replay.auto.text == "Baştan", "%s can be watched again" % key)
		replay.auto.pressed.emit()
		check(replay.turn == 0 and replay.playing and film.phase == "intro", "%s starts over" % key)
		replay._seek(last - 1)
		check(film.turn == last - 1 and film.phase == "round", "%s jumps to a round" % key)
		check(fight == before, "%s: the report is not touched" % key)
		replay.free()
	await _siege_goes_on(gs, gd)
	gs.delete_save()
	print("battle_film_smoke errors=", errors)
	quit(1 if errors > 0 else 0)

func _siege_goes_on(gs: Node, gd: Node) -> void:
	gs.profile["shield_until"] = 0.0
	gs.ships = 20
	for i in 12:
		gs.researched.append("x%d" % i)
	gs.city["units"] = {"azap": 260, "yeniceri": 60, "kemankes": 60}
	gs.city["resources"]["akce"] = 9000.0
	var nb: Dictionary = gd.island_data(gs.city["island"])["neighbors"][0]
	var d: Control = load("res://scripts/ui/city_dialog.gd").new()
	root.add_child(d)
	await process_frame
	gs.missions.append({"id": "m_film", "kind": "raid", "phase": "siege", "island": gs.city["island"], "spot": nb["spot"], "from": gs.city["id"],
		"ships": 4, "units": {"azap": 90}, "fleet": {}, "arrive": gs.last_tick, "sea": {}, "landed": true, "next_round": gs.last_tick + 600.0,
		"battle": B_start(gs)})
	var m: Dictionary = gs.missions[-1]
	gs.Battle.step(m["battle"])
	d.open_missions()
	await process_frame
	await process_frame
	var see: Button = d.find_child("Watch", true, false)
	check(see != null, "a siege under way can be watched")
	if see == null:
		return
	see.pressed.emit()
	await process_frame
	var replay: Control = d._replay
	replay.set_process(false)
	for i in 200:
		replay._process(0.05)
	check(replay.live and replay.film.phase == "over" and replay.report["rounds"].size() == 1, "the film waits for the next round")
	gs.Battle.step(m["battle"])
	for i in 8:
		replay._process(0.1)
	check(replay.report["rounds"].size() == 2 and replay.turn == 1 and replay.film.phase == "round", "the next round plays when it is fought")
	gs._siege_round(m, gs.last_tick)
	while m.has("battle"):
		gs._siege_round(m, gs.last_tick)
	for i in 1600:
		replay._process(0.1)
		if replay._ended:
			break
	check(not replay.live and replay._ended, "the end of the siege is shown")
	d.free()

func B_start(gs: Node) -> Dictionary:
	return gs.Battle.start({"azap": 90}, {"azap": 70, "kemankes": 20}, 1, 4)
