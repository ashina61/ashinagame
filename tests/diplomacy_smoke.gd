extends SceneTree
## Vezir quests, spies, culture treaties, letters and save v9.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://test_diplomacy.json"
	gs.clock_offset = 0.0
	gs.new_game()

	# Quest data: every goal type is understood and every building exists.
	check(gd.quests.size() >= 12, "a long quest chain")
	var known := ["building", "workers", "research_count", "research", "units", "ships", "raids_won", "treaties", "cities", "coffee", "gifts", "donated"]
	for q in gd.quests:
		check(q["goal"]["type"] in known, "known goal: " + q["id"])
		if q["goal"]["type"] == "building":
			check(gd.has_building(q["goal"]["building"]), "quest building exists: " + q["id"])
		check(not q.get("reward", {}).is_empty(), "quest has a reward: " + q["id"])

	# First quest: workers to the grove.
	check(gs.current_quest()["id"] == "q_koru", "chain starts at the grove")
	check(not gs.quest_done() and not gs.claim_quest(), "cannot claim an open quest")
	check(gs.quest_progress(gs.current_quest()) == [20, 30], "progress counts workers")
	gs.set_workers("kereste", 30)
	check(gs.quest_done(), "quest done")
	var wood: int = gs.amount("kereste")
	check(gs.claim_quest(), "reward claimed")
	check(gs.amount("kereste") >= wood + 150, "reward paid")
	check(gs.current_quest()["id"] == "q_ambar", "next advice")
	gs.plots["slot_03"] = {"building": "ambar", "level": 1}
	check(gs.quest_done(), "building quest sees the Ambar")

	# Spies.
	gs.plots["slot_05"] = {"building": "hafiyehane", "level": 1}
	gs.researched.append("talimhane")
	gs.researched.append("hafiye_teskilati")
	gs.resources["akce"] = 5000.0
	gs.population = 120.0
	check(gs.spy_cap() == 2, "Hafiyehane 1 keeps two spies")
	check(gs.max_trainable("hafiye") == 2, "cannot hire more than the cap")
	check(gs.check_train("hafiye", 3) == gs.Army.FULL, "cap enforced")
	check(gs.train("hafiye", 2) == gs.Army.OK, "hire two spies")
	gs.clock_offset += float(gs.training_in("hafiyehane")["finish"]) - gs.now() + 1.0
	gs.advance()
	check(gs.unit_count("hafiye") == 2, "spies ready")
	var target := {}
	for n in gd.island_data("zeytinli")["neighbors"]:
		if int(n["level"]) <= 3:
			target = n
			break
	check(gs.intel("zeytinli", target["spot"]).is_empty(), "no intel yet")
	var chance: float = gs.spy_chance("zeytinli", target["spot"])
	check(chance > 0.5 and chance < 1.0, "fair odds on a small town (%.2f)" % chance)
	check(gs.send_spy("zeytinli", target["spot"]) == gs.Mission.OK, "spy sent")
	check(gs.missions[0]["ships"] == 0, "spies need no ship")
	gs.clock_offset += float(gs.missions[0]["arrive"]) - gs.now() + 1.0
	gs.advance()
	check(gs.missions.is_empty(), "the spy does not sail home")
	var spy_report: Dictionary = gs.reports[0]
	check(spy_report["kind"] == "spy", "spy report written")
	if spy_report["won"]:
		check(gs.spies_at("zeytinli", target["spot"]).size() == 1, "spy planted in the town")
		check(gs.intel("zeytinli", target["spot"]).has("wall"), "the walls are seen at once")
		check(not gs.intel("zeytinli", target["spot"]).has("units"), "but not the garrison")
	else:
		check(gs.grudge_left(target["owner"]) > 0, "caught spy angers the governor")
		gs.spies.append({"id": "s_test", "from": gs.city["id"], "island": "zeytinli", "spot": target["spot"],
			"since": gs.now(), "task": "", "task_end": 0.0, "chance": 0.0})
	check(gs.unit_count("hafiye") == 1, "one spy at home")
	check(gs.spies_total() == 2, "planted spies count against the cap")

	# Spy missions.
	check(gs.check_spy_task("zeytinli", target["spot"], "yok") == gs.SpyTask.UNKNOWN, "unknown task")
	check(gs.check_spy_task("zeytinli", "nowhere", "garnizon") == gs.SpyTask.NO_SPY, "no spy there")
	var coins: float = gs.resources["akce"]
	check(gs.start_spy_task("zeytinli", target["spot"], "garnizon") == gs.SpyTask.OK, "garrison count started")
	check(gs.resources["akce"] < coins, "task costs akçe")
	check(gs.check_spy_task("zeytinli", target["spot"], "ambar") == gs.SpyTask.BUSY, "one task at a time")
	check(not gs.recall_spy("zeytinli", target["spot"]), "busy spy cannot be recalled")
	gs.spies[0]["chance"] = 1.0
	gs.clock_offset += gs.spy_task_left("zeytinli", target["spot"]) + 1.0
	gs.advance()
	check(gs.reports[0]["kind"] == "spy" and gs.reports[0]["won"] and gs.reports[0]["task"] == "garnizon", "garrison report")
	var seen: Dictionary = gs.intel("zeytinli", target["spot"])
	check(seen["units"] == gs.ai_city("zeytinli", target["spot"])["units"], "intel is exact")
	check(not seen.has("stock"), "only what was asked")
	check(gs.start_spy_task("zeytinli", target["spot"], "niyet") == gs.SpyTask.OK, "intent task")
	gs.spies[0]["chance"] = 1.0
	gs.clock_offset += gs.spy_task_left("zeytinli", target["spot"]) + 1.0
	gs.advance()
	check(gs.intel("zeytinli", target["spot"]).has("intent") and gs.intel("zeytinli", target["spot"]).has("units"), "reports merge")
	check(gs.start_spy_task("zeytinli", target["spot"], "ambar") == gs.SpyTask.OK, "stock task")
	var saved_spy: Dictionary = gs.to_dict()
	check(saved_spy["spies"].size() == 1 and saved_spy["spies"][0]["task"] == "ambar", "spies saved")
	gs.spies[0]["chance"] = 0.0
	gs.grudges.clear()
	gs.clock_offset += gs.spy_task_left("zeytinli", target["spot"]) + 1.0
	gs.advance()
	check(not gs.reports[0]["won"] and gs.spies.is_empty(), "caught at work: spy lost")
	check(gs.grudge_left(target["owner"]) > 0, "and the governor is angry")
	check(gs.spies_total() == 1, "a lost spy frees a place")
	gs.spies.append({"id": "s_test2", "from": gs.city["id"], "island": "zeytinli", "spot": target["spot"],
		"since": gs.now(), "task": "", "task_end": 0.0, "chance": 0.0})
	check(gs.recall_spy("zeytinli", target["spot"]), "recall an idle spy")
	check(gs.missions[0]["kind"] == "recall" and gs.spies.is_empty(), "spy sails home")
	gs.clock_offset += float(gs.missions[0]["back"]) - gs.now() + 1.0
	gs.advance()
	check(gs.unit_count("hafiye") == 2, "spy came home")
	gs.clock_offset += 7 * 3600.0
	gs.advance()
	check(gs.intel("zeytinli", target["spot"]).is_empty(), "intel goes stale")

	# Treaties.
	var owner: String = target["owner"]
	gs.grudges.clear()
	check(gs.check_treaty(owner) == gs.Diplo.NO_KERVANSARAY, "treaties need a Kervansaray")
	gs.plots["slot_06"] = {"building": "kervansaray", "level": 1}
	check(gs.max_treaties() == 1, "one treaty per level")
	var happy: float = gs.happiness()
	var letters: int = gs.reports.size()
	check(gs.propose_treaty(owner, target["city"]) == gs.Diplo.OK, "treaty signed")
	check(gs.has_treaty(owner) and gs.happiness() > happy, "treaty cheers the people")
	check(gs.reports.size() == letters + 1 and gs.reports[0]["kind"] == "letter", "letter from the governor")
	var other := ""
	for n in gd.island_data("zeytinli")["neighbors"]:
		if n["owner"] != owner:
			other = n["owner"]
			break
	check(gs.check_treaty(other) == gs.Diplo.FULL, "slots are limited")
	check(gs.check_treaty(owner) == gs.Diplo.ALREADY, "no double treaty")

	# A raid breaks the treaty and leaves a grudge.
	gs.plots["slot_07"] = {"building": "kisla", "level": 1}
	gs.units_home()["azap"] = 80
	gs.ships = 4
	check(gs.send_raid("zeytinli", target["spot"], {"azap": 80}) == gs.Mission.OK, "raid a friend")
	gs.clock_offset += float(gs.missions[0]["arrive"]) - gs.now() + 1.0
	gs.advance()
	while gs.missions[0]["phase"] == "siege":
		gs.clock_offset += float(gs.missions[0]["next_round"]) - gs.now() + 1.0
		gs.advance()
	check(not gs.has_treaty(owner), "raid ends the treaty")
	check(gs.grudge_left(owner) > 20 * 3600, "and leaves a long grudge")
	check(gs.propose_treaty(owner) == gs.Diplo.GRUDGE, "governor refuses")
	check(gs.reports[0]["kind"] == "letter" and gs.reports[0]["title"].contains("reddedildi"), "refusal letter")
	check(int(gs.stats.get("raids_won", 0)) == (1 if gs.reports[1]["won"] else 0), "raid wins counted")
	gs.clock_offset += float(gs.missions[0]["back"]) - gs.now() + 1.0
	gs.advance()

	# Save v10.
	gs.cancel_treaty(owner)
	gs.treaties.append(other)
	var saved: Dictionary = gs.to_dict()
	check(int(saved["version"]) == 10, "save version 10")
	gs.new_game()
	check(gs.quest_step == 0 and gs.treaties.is_empty(), "new game resets diplomacy")
	check(gs.from_dict(JSON.parse_string(JSON.stringify(saved))), "v10 save loads")
	check(gs.quest_step == 1, "quest step saved")
	check(gs.has_treaty(other), "treaties saved")
	check(gs.grudge_left(owner) > 0, "grudges saved")
	check(gs.unit_count("hafiye") >= 1, "spies saved")

	gs.delete_save()
	print("Diplomacy: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
