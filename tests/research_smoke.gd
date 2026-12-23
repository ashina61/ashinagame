extends SceneTree
## The research tree (about 80 steps), research effects, the new units and hamle (action points).

var errors := 0

const KNOWN_EFFECTS := ["tax_pct", "wood_pct", "marble_pct", "lux_pct", "site_pct", "science_pct", "build_time_pct",
	"build_cost_pct", "storage_pct", "travel_pct", "happiness", "growth_pct", "upkeep_pct", "corruption_pct",
	"coffee_save_pct", "safe_pct", "action_points", "ship_capacity_pct", "train_time_pct", "loot_pct", "overtime_pct", "tribute_pct",
	"naval_attack_pct", "naval_armor", "attack_pct", "armor", "morale", "wall_damage_pct", "spy_pct", "unit_cost_pct"]

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	var Battle = gs.Battle
	gs.save_path = "user://test_research.json"
	gs.clock_offset = 0.0
	gs.new_game()

	# The tree.
	check(gd.research.size() >= 80, "about 80 research steps (%d)" % gd.research.size())
	var ids := {}
	for r in gd.research:
		check(not ids.has(r["id"]), "unique id %s" % r["id"])
		ids[r["id"]] = r
	for branch in gd.branches:
		check(gd.research_in_branch(branch["id"]).size() >= 18, "branch %s is deep" % branch["id"])
	for r in gd.research:
		for q in r.get("requires", []):
			check(ids.has(q), "%s needs a real step (%s)" % [r["id"], q])
			check(int(ids.get(q, {}).get("cost", 0)) < int(r["cost"]), "%s costs more than %s" % [r["id"], q])
		for key in r.get("effects", {}):
			check(key in KNOWN_EFFECTS, "%s effect %s is used by the game" % [r["id"], key])
		check(r.get("text", "") != "", "%s has a text" % r["id"])
	for unit_id in gd.units:
		var need: String = gd.unit(unit_id).get("research", "")
		if need != "":
			check(ids.has(need), "%s research exists" % unit_id)

	# Everything can be researched in some order.
	gs.ilim = 1.0e9
	var left: int = gd.research.size()
	for pass_i in range(20):
		for r in gd.research:
			if gs.check_research(r["id"]) == gs.Research.OK:
				gs.do_research(r["id"])
	check(gs.researched.size() == left, "the whole tree can be finished (%d / %d)" % [gs.researched.size(), left])
	gs.new_game()

	# Effects.
	gs.plots["slot_05"] = {"building": "kisla", "level": 12}
	gs.plots["slot_06"] = {"building": "tersane", "level": 8}
	var special: String = gd.island_data(gs.city["island"])["resource"]
	gs.workers[special] = 5
	var lux_before: float = gs.rate_per_hour(special) + gs.coffee_use_per_hour() if special == "kahve" else gs.rate_per_hour(special)
	var cap_before: int = gs.ship_capacity()
	var cost_before: Dictionary = gs.next_level_cost("slot_05")
	var unit_before: Dictionary = gs.unit_cost("azap", 10)
	var train_before: int = gs.train_seconds("azap", 10)
	var safe_before: int = gs.safe_amount()
	var attack_before: float = Battle.attack_of("azap", gs.battle_bonus())
	var armor_before: float = Battle.armor_of("kadirga", gs.battle_bonus())
	for id in ["usta_cirak", "gemi_kerestesi", "hendese", "nizam_i_cedid", "seferberlik", "hazine_i_amire", "kilic_ustaligi", "kaptan_i_derya", "mehterhane"]:
		gs.researched.append(id)
	var lux_after: float = gs.rate_per_hour(special) + gs.coffee_use_per_hour() if special == "kahve" else gs.rate_per_hour(special)
	if special == "mermer":
		check(gs.bonus("lux_pct") == 10.0, "luxury bonus counted")
	else:
		check(lux_after > lux_before, "luxury output grows")
	check(gs.ship_capacity() == roundi(cap_before * 1.2), "şaykas carry 20% more")
	check(int(gs.next_level_cost("slot_05")["kereste"]) < int(cost_before["kereste"]), "buildings get cheaper")
	check(int(gs.unit_cost("azap", 10)["akce"]) < int(unit_before["akce"]), "soldiers get cheaper")
	check(gs.train_seconds("azap", 10) < train_before, "training gets faster")
	check(gs.safe_amount() > safe_before, "the Ambar hides more")
	check(Battle.attack_of("azap", gs.battle_bonus()) > attack_before, "research sharpens the army")
	check(Battle.armor_of("kadirga", gs.battle_bonus()) > armor_before, "and armours the fleet")
	var st: Dictionary = Battle.start({"azap": 10}, {"azap": 10}, 0, 1, gs.battle_bonus())
	check(float(st["morale"][0]) > 100.0, "the mehter lifts morale")
	gs.researched.clear()

	# New units.
	for unit_id in ["asci", "mancinik", "deli", "tufekci", "sahi"]:
		check(gs.unit_available(unit_id) == gs.Army.NEEDS_RESEARCH, "%s needs research" % unit_id)
		gs.researched.append(gd.unit(unit_id)["research"])
		check(gs.unit_available(unit_id) == gs.Army.OK, "%s after research" % unit_id)
	for unit_id in ["cektiri", "levazim", "mavna"]:
		gs.researched.append(gd.unit(unit_id)["research"])
		for q in gd.research_def(gd.unit(unit_id)["research"]).get("requires", []):
			gs.researched.append(q)
		check(gs.unit_available(unit_id) == gs.Army.OK, "%s after research" % unit_id)
	check(Battle._steadiness({"azap": 50, "asci": 10}) < Battle._steadiness({"azap": 50}), "cooks keep morale")
	var with_cooks: Dictionary = Battle.fight({"azap": 60, "asci": 15}, {"azap": 50, "kemankes": 10}, 1)
	var without: Dictionary = Battle.fight({"azap": 60}, {"azap": 50, "kemankes": 10}, 1)
	check(with_cooks["rounds"][-1]["morale"][0] >= without["rounds"][-1]["morale"][0], "an army with cooks holds its nerve")
	var walls: Dictionary = Battle.fight({"azap": 80, "sahi": 3}, {"azap": 30}, 8)
	check(walls["wall_end"] < walls["wall_start"], "the Şahi breaks walls")
	var fleet: Dictionary = Battle.fight({"kadirga": 10, "levazim": 3}, {"kadirga": 6}, 0)
	check(Battle.count(fleet["attacker"]["healed"]) > 0, "supply ships repair galleys")

	# Hamle.
	check(gs.action_points() == 2, "two moves at Divan 1 (%d)" % gs.action_points())
	var divan_plot := ""
	for plot_id in gs.plots:
		if gs.plots[plot_id]["building"] == "divan":
			divan_plot = plot_id
	gs.plots[divan_plot]["level"] = 8
	check(gs.action_points() == 4, "Divan 8 gives four")
	gs.plots[divan_plot]["level"] = 1
	var n: Dictionary = gd.island_data("zeytinli")["neighbors"][0]
	gs.ships = 20
	gs.units_home()["azap"] = 90
	check(gs.send_raid("zeytinli", n["spot"], {"azap": 30}) == gs.Mission.OK, "first move")
	check(gs.send_raid("zeytinli", n["spot"], {"azap": 30}) == gs.Mission.OK, "second move")
	check(gs.actions_free() == 0, "no moves left")
	check(gs.check_raid("zeytinli", n["spot"], {"azap": 30}) == gs.Mission.NO_ACTIONS, "a third raid must wait")
	gs.researched.append("menzil_teskilati")
	check(gs.check_raid("zeytinli", n["spot"], {"azap": 30}) == gs.Mission.OK, "Menzil Teşkilatı adds a move")

	gs.delete_save()
	print("Research: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
