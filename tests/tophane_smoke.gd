extends SceneTree
## Tophane: upgrade steps, costs, timing, battle effect, saving.

const Battle := preload("res://scripts/core/battle.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://test_tophane.json"
	gs.clock_offset = 0.0
	gs.new_game()

	check(gs.forgeable_units().has("yeniceri") and gs.forgeable_units().has("kadirga"), "land and sea units")
	check(not gs.forgeable_units().has("hafiye"), "spies are not forged")
	check(gs.check_forge("azap", "attack") == gs.Forge.NO_TOPHANE, "needs a Tophane")
	check(not gs.buildable_on("slot_02").has("tophane"), "needs research")
	gs.researched.append_array(["talimhane", "barut", "tophane_i_amire"])
	check(gs.buildable_on("slot_02").has("tophane"), "research opens the Tophane")

	gs.plots["slot_02"] = {"building": "tophane", "level": 1}
	gs.resources["akce"] = 50000.0
	gs.resources["guherchile"] = 5000.0
	check(gs.forge_cap() == 1, "level 1 forges step 1")
	var cost: Dictionary = gs.forge_cost("yeniceri", "attack")
	check(cost["akce"] == 300 + 15 * int(root.get_node("GameData").unit("yeniceri")["attack"]) and cost["guherchile"] == 120, "step 1 price (%s)" % str(cost))
	check(gs.start_forge("yeniceri", "attack") == gs.Forge.OK, "forge started")
	check(gs.amount("akce") == 50000 - int(cost["akce"]), "paid up front")
	check(gs.check_forge("azap", "armor") == gs.Forge.BUSY, "one job at a time")
	var done := []
	gs.forge_finished.connect(func(j): done.append(j["unit"]))
	gs.clock_offset += float(gs.forge_job["finish"]) - gs.now() + 1.0
	gs.advance()
	check(gs.upgrade_level("yeniceri", "attack") == 1 and done == ["yeniceri"], "step 1 done")
	check(gs.check_forge("yeniceri", "attack") == gs.Forge.LEVEL_LOW, "step 2 needs Tophane 7")
	gs.plots["slot_02"]["level"] = 13
	check(gs.forge_cap() == 3, "level 13 forges step 3")
	check(gs.forge_seconds("yeniceri", "attack") < 7200, "higher Tophane works faster")

	# Cancel gives everything back.
	var akce: int = gs.amount("akce")
	check(gs.start_forge("azap", "armor") == gs.Forge.OK, "second job")
	check(gs.cancel_forge() and gs.amount("akce") == akce and gs.forge_job.is_empty(), "cancel refunds")

	# Battle effect: upgraded janissaries beat an equal force.
	var up := {"yeniceri": {"attack": 3, "armor": 3}}
	check(is_equal_approx(Battle.attack_of("yeniceri", up), float(root.get_node("GameData").unit("yeniceri")["attack"]) * 1.3), "attack +30% at step 3")
	check(Battle.armor_of("yeniceri", up) == 7.0, "armour +3 at step 3")
	var plain := Battle.fight({"yeniceri": 40}, {"yeniceri": 40})
	var forged := Battle.fight({"yeniceri": 40}, {"yeniceri": 40}, 0, up)
	var plain_left := int(plain["attacker"]["end"].get("yeniceri", 0))
	var forged_left := int(forged["attacker"]["end"].get("yeniceri", 0))
	check(forged_left > plain_left, "upgrades keep more men alive (%d > %d)" % [forged_left, plain_left])
	check(int(forged["defender"]["end"].get("yeniceri", 0)) < int(plain["defender"]["end"].get("yeniceri", 0)), "upgrades kill more of the enemy")

	# Saving.
	gs.start_forge("kadirga", "armor")
	var saved: Dictionary = gs.to_dict()
	gs.new_game()
	check(gs.upgrades.is_empty() and gs.forge_job.is_empty(), "new game resets the Tophane")
	check(gs.from_dict(JSON.parse_string(JSON.stringify(saved))), "save loads")
	check(gs.upgrade_level("yeniceri", "attack") == 1 and gs.forge_job.get("unit", "") == "kadirga", "upgrades and job saved")

	# Fişekhane: better powder for whoever fights with it, and for nobody else.
	const Fight := preload("res://scripts/core/battle.gd")
	gs.new_game()
	var before: Dictionary = gs.battle_bonus()
	gs.plots["slot_03"] = {"building": "fisekhane", "level": 11}
	var after: Dictionary = gs.battle_bonus()
	check(Fight.attack_of("topcu", after) > Fight.attack_of("topcu", before) * 1.12 and Fight.attack_of("kalyon", after) > Fight.attack_of("kalyon", before) * 1.12, "the Fişekhane helps the guns")
	check(Fight.attack_of("yeniceri", after) == Fight.attack_of("yeniceri", before), "but not the sword")

	gs.delete_save()
	print("Tophane: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
