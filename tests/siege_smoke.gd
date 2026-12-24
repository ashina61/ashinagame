extends SceneTree
## Battle lines, ammo and morale; sieges that last over time; retreat;
## bandit camps; occupation and port blockades; save v10.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	var Battle = gs.Battle
	gs.save_path = "user://test_siege.json"
	gs.clock_offset = 0.0
	gs.new_game()

	# Battle lines.
	check(Battle.width_for(1) == 3 and Battle.width_for(30) == 7, "fields grow with the town (%d, %d)" % [Battle.width_for(1), Battle.width_for(30)])
	var on_field: Dictionary = Battle.field({"azap": 500, "kemankes": 500, "sipahi": 50}, 3)
	check(on_field["azap"] == 90, "front line holds 90 at width 3 (%d)" % on_field["azap"])
	check(on_field["kemankes"] == 90, "archer line holds 90")
	check(on_field["sipahi"] < 50, "cavalry take more room (%d)" % on_field["sipahi"])
	var wide: Dictionary = Battle.field({"azap": 500}, 7)
	check(wide["azap"] > on_field["azap"], "a wider field takes more men")
	# Reserves step in: a huge army needs more rounds than its field could kill at once.
	var crowd: Dictionary = Battle.fight({"azap": 600}, {"azap": 120}, 0, {}, {}, 1)
	check(crowd["won"], "numbers still win in the end")

	# Ammo: archers fight with knives once their arrows are gone.
	check(Battle.attack_of("kemankes", {}, true) < Battle.attack_of("kemankes"), "melee is weaker than shooting")
	var state: Dictionary = Battle.start({"kemankes": 30, "azap": 400}, {"azap": 400}, 0, 20)
	for i in range(3):
		Battle.step(state)
	check(int(state["ammo"][0]["kemankes"]) == 0, "three volleys and the quivers are empty")

	# Morale: a crushed defender gives up before the last man.
	var rout: Dictionary = Battle.fight({"azap": 200, "yeniceri": 80, "kemankes": 60}, {"azap": 40, "kemankes": 10}, 0)
	check(rout["won"], "the big army wins")
	check(rout["rounds"][-1].has("morale"), "rounds record morale")
	var routs := 0
	for pair in [[{"azap": 120, "kemankes": 30}, {"azap": 60}], [{"yeniceri": 60}, {"azap": 50, "kemankes": 30}], [{"azap": 300}, {"azap": 90}]]:
		var f: Dictionary = Battle.fight(pair[0], pair[1], 1)
		if f["fled"] == "defender":
			routs += 1
	check(routs > 0, "some defenders surrender")
	var lost: Dictionary = Battle.fight({"azap": 30}, {"yeniceri": 60, "kemankes": 30}, 3)
	check(not lost["won"], "a weak attack fails")

	# Stepped battles can be saved and go on the same way.
	var a: Dictionary = Battle.start({"azap": 120, "kemankes": 40}, {"azap": 70, "kemankes": 20}, 2, 6)
	var b: Dictionary = Battle.start({"azap": 120, "kemankes": 40}, {"azap": 70, "kemankes": 20}, 2, 6)
	Battle.step(a)
	Battle.step(b)
	b = JSON.parse_string(JSON.stringify(b))
	while not a["over"]:
		Battle.step(a)
	while not b["over"]:
		Battle.step(b)
	check(Battle.result(a)["won"] == Battle.result(b)["won"] and Battle.count(Battle.result(a)["attacker"]["end"]) == Battle.count(Battle.result(b)["attacker"]["end"]), "a saved battle ends the same way")

	# A siege lasts and can be abandoned.
	var weak := _neighbour(gd, func(l): return l <= 3)
	var strong := _neighbour(gd, func(l): return l >= 7)
	gs.ships = 30
	gs.units_home()["azap"] = 40
	check(gs.send_raid(weak["island"], weak["spot"], {"azap": 40}) == gs.Mission.OK, "raid sails")
	var m: Dictionary = gs.missions[0]
	gs.clock_offset += float(m["arrive"]) - gs.now() + 1.0
	gs.advance()
	if m["phase"] == "siege":
		check(m["battle"]["rounds"].size() == 1, "one round on landing")
		check(float(m["next_round"]) > gs.now(), "next round later")
		check(gs.retreat_battle(m["id"]), "retreat")
		check(m["phase"] == "back", "army sails home")
		check(gs.reports[0]["land"]["fled"] == "attacker", "report says we pulled back")
	else:
		check(false, "the siege should still be going (phase %s)" % m["phase"])
	gs.clock_offset += float(m["back"]) - gs.now() + 1.0
	gs.advance()
	check(gs.unit_count("azap") > 0, "survivors home")

	# A save in the middle of a siege.
	gs.units_home()["azap"] = 150
	gs.units_home()["kemankes"] = 40
	check(gs.send_raid(weak["island"], weak["spot"], {"azap": 150, "kemankes": 40}) == gs.Mission.OK, "second raid")
	m = gs.missions[0]
	gs.clock_offset += float(m["arrive"]) - gs.now() + 1.0
	gs.advance()
	var saved: Dictionary = gs.to_dict()
	check(int(saved["version"]) == 10, "save version 10")
	gs.new_game()
	check(gs.from_dict(JSON.parse_string(JSON.stringify(saved))), "v10 save loads")
	_finish(gs)
	check(gs.reports[0]["won"], "the siege is won after loading")
	gs.clock_offset += 9 * 3600.0
	gs.advance()

	# Bandit camp on every island.
	var camp: Dictionary = gs.neighbor_at(weak["island"], "eskiya")
	check(not camp.is_empty() and camp["camp"], "every island has a bandit camp")
	check(not gd.island_data(weak["island"])["camp"].is_empty(), "camp on the island map")
	var far_level: int = gs.camp_level(strong["island"])
	var start_level: int = gs.camp_level(weak["island"])
	check(far_level >= start_level, "far camps are no weaker")
	var band: Dictionary = gs.ai_city(weak["island"], "eskiya")
	check(Battle.count(band["units"]) > 0 and int(band["stock"]["akce"]) > 0, "bandits have men and loot")
	check(band["protected"] == 0, "bandits protect nothing")
	gs.units_home()["azap"] = 300
	gs.units_home()["yeniceri"] = 60
	gs.units_home()["kemankes"] = 60
	check(gs.check_raid(weak["island"], "eskiya", {"azap": 300}, {}, "occupy") == gs.Mission.BAD_TARGET, "a camp cannot be occupied")
	check(gs.send_raid(weak["island"], "eskiya", {"azap": 300, "yeniceri": 60, "kemankes": 60}) == gs.Mission.OK, "attack the camp")
	var skirmish: Dictionary = gs.missions[-1]
	var set_out: float = gs.now()
	check(float(skirmish["arrive"]) - set_out <= 180.0 and gs.army_word(gs.army_under_way()).begins_with("Ordu yolda"), "the camp is a short walk away")
	# A save from the days of ten-minute rounds does not keep the player waiting.
	skirmish["arrive"] = set_out + 3000.0
	check(gs.from_dict(gs.to_dict()) and float(gs.missions[-1]["arrive"]) - gs.now() <= 180.0, "old marches are hurried")
	var grudges_before: int = gs.grudges.size()
	_finish(gs)
	check(gs.reports[0]["time"] - set_out < 600.0, "the skirmish is over in minutes: %d s" % (gs.reports[0]["time"] - set_out))
	check(gs.reports[0]["won"] and gs.reports[0]["camp"], "camp beaten")
	check(not gs.reports[0]["loot"].is_empty(), "bandit loot")
	check(gs.camp_level(weak["island"]) == start_level + 1, "the camp comes back stronger")
	check(gs.incoming_attacks().is_empty() and gs.grudges.size() == grudges_before, "bandits take no revenge")
	_home(gs)

	# Occupation.
	gs.units_home()["azap"] = 300
	gs.units_home()["yeniceri"] = 60
	check(gs.send_raid(weak["island"], weak["spot"], {"azap": 300, "yeniceri": 60}, {}, "occupy") == gs.Mission.OK, "occupation sails")
	_finish(gs)
	m = gs.missions.filter(func(x): return x["kind"] == "occupy")[0]
	check(m["phase"] == "station", "the army holds the town")
	check(gs.reports[0].get("occupied", false), "occupation report")
	check(gs.incoming_attacks().is_empty(), "an occupied governor cannot strike back")
	check(gs.check_raid(weak["island"], weak["spot"], {"azap": 1}, {}, "occupy") == gs.Mission.BAD_TARGET, "no double occupation")
	var garrison: int = Battle.count(gs.ai_city(weak["island"], weak["spot"])["units"])
	gs.clock_offset += 3 * 3600.0
	gs.advance()
	check(Battle.count(gs.ai_city(weak["island"], weak["spot"])["units"]) == garrison, "an occupied town cannot rebuild")
	check(gs.tribute_of(m) > 0, "haraç gathers (%d)" % gs.tribute_of(m))
	var akce_before: float = gs.resources["akce"]
	check(gs.recall_station(m["id"]), "recall occupiers")
	check(int(m["cargo"].get("akce", 0)) > 0, "haraç on board")
	gs.clock_offset += float(m["back"]) - gs.now() + 1.0
	gs.advance()
	check(gs.missions.is_empty(), "occupiers home")
	check(gs.resources["akce"] > akce_before or gs.resources["akce"] >= gs.storage_cap() - 1.0, "haraç unloaded")

	# Port blockade.
	var port: Dictionary = gs.ai_city(strong["island"], strong["spot"])
	check(Battle.count(port["fleet"]) > 0, "the port has galleys")
	check(gs.send_blockade(strong["island"], strong["spot"], {}) == gs.Mission.NO_TROOPS, "a blockade needs warships")
	gs.units_home()["kalyon"] = 20
	gs.units_home()["bastarda"] = 20
	check(gs.send_blockade(strong["island"], strong["spot"], {"kalyon": 20, "bastarda": 20}) == gs.Mission.OK, "blockade sails")
	check(gs.missions[0]["ships"] == 0, "a blockade needs no transports")
	gs.clock_offset += float(gs.missions[0]["arrive"]) - gs.now() + 1.0
	gs.advance()
	var bm: Dictionary = gs.missions[0]
	check(bm["phase"] == "station" and gs.reports[0].get("blockade", false), "the port is closed")
	gs.clock_offset += 4 * 3600.0
	gs.advance()
	check(Battle.count(gs.ai_city(strong["island"], strong["spot"])["fleet"]) == 0, "no new galleys under blockade")
	gs.units_home()["azap"] = 400
	gs.units_home()["yeniceri"] = 120
	gs.units_home()["topcu"] = 20
	check(gs.send_raid(strong["island"], strong["spot"], {"azap": 400, "yeniceri": 120, "topcu": 20}) == gs.Mission.OK, "raid the blockaded port")
	_finish(gs)
	check(gs.reports[0]["sea"].is_empty() and gs.reports[0]["landed"], "no sea battle under blockade")
	check(gs.incoming_attacks().is_empty(), "a blockaded governor cannot send an army")
	_home(gs)
	check(gs.recall_station(bm["id"]), "lift the blockade")
	_home(gs)
	check(gs.unit_count("kalyon") > 0, "fleet back home")

	gs.delete_save()
	print("Siege: %d failures" % errors)
	quit(1 if errors > 0 else 0)

## Plays sailing and sieges until every raid has fought its battle.
func _finish(gs: Node) -> void:
	for i in range(60):
		var next := INF
		for m in gs.missions:
			if m["phase"] == "out":
				next = minf(next, float(m["arrive"]))
			elif m["phase"] == "siege":
				next = minf(next, float(m["next_round"]))
		if next == INF:
			return
		gs.clock_offset += maxf(0.0, next - gs.now()) + 1.0
		gs.advance()

## Brings home everything that is sailing back.
func _home(gs: Node) -> void:
	for m in gs.missions:
		if m["phase"] == "back":
			gs.clock_offset += maxf(0.0, float(m["back"]) - gs.now()) + 1.0
	gs.advance()

func _neighbour(gd: Node, test: Callable) -> Dictionary:
	for id in gd.island_ids():
		for n in gd.island_data(id).get("neighbors", []):
			if test.call(int(n["level"])):
				return {"island": id, "spot": n["spot"], "level": int(n["level"])}
	return {}

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
