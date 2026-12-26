extends SceneTree
## Kışla and Tersane training, upkeep, the battle engine, raids, reports and save v6.

## So long after he arrives the storm is over: he waits before the walls for the player to lead.
const GATE := 601.0

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	var Battle = gs.Battle
	gs.save_path = "user://test_army.json"
	gs.clock_offset = 0.0
	gs.new_game()

	# Data.
	check(gd.units_of("kisla").size() == 13, "thirteen land units")
	check(gd.units_of("tersane").size() == 7, "seven ships")
	check(gd.units_of("kisla")[0] == "azap", "Azap unlocks first")
	for unit_id in gd.units:
		var u: Dictionary = gd.units[unit_id]
		for key in ["name", "kind", "role", "building", "cost", "attack", "hp", "seconds"]:
			check(u.has(key), "%s has %s" % [unit_id, key])
		if u.has("research"):
			check(not gd.research_def(u["research"]).is_empty(), "%s research exists" % unit_id)

	# Availability.
	check(gs.unit_available("azap") == gs.Army.NO_BUILDING, "no Kışla, no soldiers")
	gs.plots["slot_05"] = {"building": "kisla", "level": 1}
	check(gs.unit_available("azap") == gs.Army.OK, "Azap at Kışla 1")
	check(gs.unit_available("yeniceri") == gs.Army.LEVEL_LOW, "Yeniçeri needs a bigger Kışla")
	gs.plots["slot_05"]["level"] = 8
	check(gs.unit_available("topcu") == gs.Army.NEEDS_RESEARCH, "Topçu needs Barut")

	# Training.
	gs.resources["kereste"] = 1400.0
	gs.resources["akce"] = 2000.0
	gs.population = 100.0
	var akce_before: float = gs.resources["akce"]
	var people_before: float = gs.population
	check(gs.check_train("azap", 0) == gs.Army.BAD_COUNT, "zero is not a batch")
	check(gs.max_trainable("azap") == 35, "kereste limits Azap to 35 (got %d)" % gs.max_trainable("azap"))
	check(gs.train("azap", 20) == gs.Army.OK, "train 20 Azap")
	check(absf(gs.resources["akce"] - (akce_before - 400.0)) < 1.0, "paid akçe")
	check(absf(gs.population - (people_before - 20.0)) < 0.5, "citizens became soldiers")
	check(gs.check_train("kemankes", 5) == gs.Army.BUSY, "one batch per Kışla")
	check(gs.cancel_training("kisla"), "cancel batch")
	check(absf(gs.resources["akce"] - akce_before) < 1.0, "cancel refunds")
	check(gs.train("azap", 20) == gs.Army.OK, "train again")
	var batch: Dictionary = gs.training_in("kisla")
	var secs := float(batch["finish"]) - float(batch["start"])
	check(secs < 20 * 60.0, "higher Kışla trains faster (%d s)" % secs)
	gs.clock_offset += secs + 1.0
	gs.advance()
	check(gs.unit_count("azap") == 20, "batch joined the garrison")
	check(gs.training_in("kisla").is_empty(), "Kışla free again")
	check(gs.upkeep() == 20.0, "20 Azap cost 20 akçe an hour")
	var tax: float = gs.citizens() * float(gd.econ("tax_per_citizen_hour", 3.0))
	check(absf(gs.rate_per_hour("akce") - (tax - 20.0)) < 0.01, "upkeep comes off the tax")

	# Battle engine.
	var even: Dictionary = Battle.fight({"azap": 10}, {"azap": 10})
	check(not even["won"], "a draw goes to the defender")
	var big: Dictionary = Battle.fight({"azap": 60, "kemankes": 20}, {"azap": 10, "kemankes": 5})
	check(big["won"], "a big army wins")
	check(big["defender"]["end"].is_empty(), "defender wiped out")
	check(big["attacker"]["lost"].get("kemankes", 0) == 0, "archers safe behind the front line")
	var walled: Dictionary = Battle.fight({"azap": 40}, {"azap": 20}, 0)
	var walled2: Dictionary = Battle.fight({"azap": 40}, {"azap": 20}, 5)
	check(Battle.count(walled["attacker"]["lost"]) < Battle.count(walled2["attacker"]["lost"]), "walls make attacks costlier")
	var guns: Dictionary = Battle.fight({"azap": 40, "topcu": 6}, {"azap": 20}, 5)
	check(guns["wall_end"] < guns["wall_start"], "guns break the wall")
	var healed: Dictionary = Battle.fight({"azap": 60, "cerrah": 5}, {"azap": 20})
	check(Battle.count(healed["attacker"]["healed"]) > 0, "cerrahs save the wounded")
	check(Battle.fight({"azap": 5}, {"azap": 5}) == Battle.fight({"azap": 5}, {"azap": 5}), "battles are repeatable")

	# Raids.
	var target_island := "zeytinli"
	var weak := _neighbour(gd, target_island, func(l): return l <= 3)
	var strong := _neighbour(gd, "", func(l): return l >= 7)
	check(not weak.is_empty() and not strong.is_empty(), "neighbours to raid")
	var weak_town: Dictionary = gs.ai_city(weak["island"], weak["spot"])
	check(Battle.count(weak_town["units"]) > 0, "neighbour has a garrison")
	check(Battle.count(gs.ai_city(strong["island"], strong["spot"])["fleet"]) > 0, "big towns have galleys")
	check(gs.check_raid(weak["island"], weak["spot"], {}) == gs.Mission.NO_TROOPS, "need soldiers")
	check(gs.check_raid(weak["island"], weak["spot"], {"azap": 99}) == gs.Mission.NOT_ENOUGH, "cannot send more than you have")
	check(gs.check_raid(weak["island"], weak["spot"], {"azap": 20}) == gs.Mission.NO_SHIPS, "soldiers need şaykas")
	check(gs.check_raid(target_island, gd.world["home_spot"], {"azap": 20}) == gs.Mission.BAD_TARGET, "own town is not a target")
	gs.ships = 3
	gs.units_home()["azap"] = 120
	gs.units_home()["kemankes"] = 40
	var army := {"azap": 120, "kemankes": 40}
	check(gs.ships_for_troops(army) == 4, "160 soldiers need 4 şaykas")
	check(gs.ships_for_raid(army) == 3 + 1 and gs.check_raid(weak["island"], weak["spot"], army) == gs.Mission.NO_SHIPS, "three are not enough")
	gs.ships = 8
	check(gs.ships_for_raid(army) == 7 and gs.ships_for_raid(army, 0) == 4 and gs.ships_for_raid(army, 99) == 8, "empty şaykas go along for the plunder")
	check(gs.send_raid(weak["island"], weak["spot"], army) == gs.Mission.OK, "raid sets sail")
	check(gs.unit_count("azap") == 0, "soldiers left the town")
	check(gs.ships_free() == 1, "transports are at sea")
	check(gs.upkeep() > 0.0, "soldiers at sea still cost upkeep")
	var kereste_before: int = gs.amount("kereste")
	var m: Dictionary = gs.missions[0]
	gs.clock_offset += float(m["arrive"]) - gs.now() + 1.0
	gs.advance()
	check(m["phase"] == "siege" or m["phase"] == "back", "the siege starts on landing")
	_finish_sieges(gs)
	check(gs.reports.size() == 1 and gs.unread_reports() == 1, "battle report written")
	var report: Dictionary = gs.reports[0]
	check(report["won"], "big army beats a small town")
	check(not report["loot"].is_empty(), "plunder taken")
	check(gs.amount("kereste") == kereste_before or gs.amount("kereste") <= gs.storage_cap(), "plunder not home yet")
	check(gs.incoming_attacks().size() == 1, "the governor sails for revenge")
	check(float(report.get("revenge_at", 0.0)) > float(m["arrive"]) + 3 * 3600.0 - 1.0, "revenge comes hours later")
	var raided: Dictionary = gs.ai_city(weak["island"], weak["spot"])
	check(Battle.count(raided["units"]) < Battle.count(weak_town["units"]), "town lost its garrison")
	gs.clock_offset += float(m["back"]) - gs.now() + 1.0
	gs.advance()
	check(gs.missions.filter(func(x): return x["kind"] == "raid").is_empty(), "raid came home")
	check(gs.unit_count("azap") > 0 and gs.unit_count("azap") <= 120, "survivors are back")
	var loot_kereste := int(report["loot"].get("kereste", 0))
	check(loot_kereste > 0 and gs.amount("kereste") >= kereste_before, "plunder unloaded")
	gs.clock_offset += 9 * 3600.0
	gs.advance()
	check(Battle.count(gs.ai_city(weak["island"], weak["spot"])["units"]) == Battle.count(weak_town["units"]), "town rebuilds in 8 hours")
	check(gs.missions.is_empty(), "revenge attack arrived")
	check(gs.reports[0]["kind"] == "defense" and gs.reports[0]["won"], "a strong garrison holds the city")

	# An empty city is plundered, but the Ambar keeps a safe share.
	var keep_units: Dictionary = gs.units_home().duplicate()
	gs.units_home().clear()
	gs.resources["kereste"] = 1200.0
	gs.resources["mermer"] = 50.0
	var n_info: Dictionary = gs.neighbor_at(weak["island"], weak["spot"])
	gs._schedule_revenge(n_info, weak["island"], weak["spot"], gs.city["id"], gs.now())
	gs.clock_offset += float(gs.incoming_attacks()[0]["arrive"]) - gs.now() + GATE
	gs.advance()
	check(not gs.reports[0]["won"] and gs.reports[0]["loot"].has("kereste"), "undefended city loses goods")
	check(not gs.reports[0]["loot"].has("mermer"), "goods under the safe amount stay")
	check(gs.amount("kereste") >= gs.safe_amount(), "safe share kept")
	gs.units_home().merge(keep_units)

	# A tiny force loses, and galleys stop a landing.
	gs.units_home()["azap"] = 3
	check(gs.send_raid(weak["island"], weak["spot"], {"azap": 3}) == gs.Mission.OK, "small raid")
	gs.clock_offset += float(gs.missions[0]["arrive"]) - gs.now() + 1.0
	gs.advance()
	_finish_sieges(gs)
	check(not gs.reports[0]["won"], "a handful of Azaps lose")
	check(gs.reports[0]["loot"].is_empty(), "no plunder after a defeat")
	gs.clock_offset += float(gs.missions[0]["back"]) - gs.now() + 1.0
	gs.advance()
	gs.units_home()["azap"] = 50
	check(gs.send_raid(strong["island"], strong["spot"], {"azap": 50}) == gs.Mission.OK, "raid a port with galleys")
	gs.clock_offset += float(gs.missions[0]["arrive"]) - gs.now() + 1.0
	gs.advance()
	check(not gs.reports[0]["landed"], "no fleet, no landing")
	gs.clock_offset += float(gs.missions[0]["back"]) - gs.now() + 1.0
	gs.advance()
	check(gs.unit_count("azap") == 50, "soldiers who never landed come back")

	# Save v6.
	gs.mark_report_read(gs.reports[0]["id"])
	gs.units_home()["kadirga"] = 2
	gs.train("azap", 1)
	var saved: Dictionary = gs.to_dict()
	check(int(saved["version"]) >= 6, "save version 6 or later")
	gs.new_game()
	check(gs.from_dict(JSON.parse_string(JSON.stringify(saved))), "v6 save loads")
	check(gs.unit_count("kadirga") == 2, "units saved")
	check(not gs.training_in("kisla").is_empty(), "training saved")
	check(gs.reports.size() == 5, "reports saved (%d)" % gs.reports.size())
	check(not gs.ai_cities.is_empty(), "raided towns saved")
	check(gs.unread_reports() == 4, "read marks saved")

	gs.delete_save()
	print("Army: %d failures" % errors)
	quit(1 if errors > 0 else 0)

## Plays every running siege to its end, round by round.
func _finish_sieges(gs: Node) -> void:
	for i in range(40):
		var next := INF
		for m in gs.missions:
			if m["phase"] == "siege":
				next = minf(next, float(m["next_round"]))
		if next == INF:
			return
		gs.clock_offset += next - gs.now() + 1.0
		gs.advance()

## First neighbour (on `island_id`, or anywhere when empty) whose level passes `test`.
func _neighbour(gd: Node, island_id: String, test: Callable) -> Dictionary:
	for id in gd.island_ids():
		if island_id != "" and id != island_id:
			continue
		for n in gd.island_data(id).get("neighbors", []):
			if test.call(int(n["level"])):
				return {"island": id, "spot": n["spot"], "level": int(n["level"])}
	return {}

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
