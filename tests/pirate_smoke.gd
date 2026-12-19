extends SceneTree
## Korsan Kalesi: cruises, crew, raids on rival captains, attacks, seasons, saving.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://test_pirate.json"
	gs.clock_offset = 0.0
	gs.new_game()

	check(gd.piracy.get("cruises", []).size() >= 6, "cruise table loaded")
	check(gd.piracy.get("captains", []).size() >= 6, "rival captains loaded")
	check(gs.pirate_level() == 0 and gs.check_cruise("kolacan") == gs.Pirate.NO_FORTRESS, "no fortress, no cruise")
	var pirate_plot := ""
	for p in gd.plots:
		if p.get("kind") == "pirate":
			pirate_plot = p["id"]
	check(pirate_plot != "", "the city has a pirate plot")
	check(not gs.buildable_on(pirate_plot).has("korsan_kalesi"), "fortress needs research")
	gs.researched.append("kalafatcilik")
	gs.researched.append("korsan_ocagi")
	check(gs.buildable_on(pirate_plot) == ["korsan_kalesi"], "only the fortress fits the cape")

	gs.plots[pirate_plot] = {"building": "korsan_kalesi", "level": 1}
	gs.resources["akce"] = 10000.0
	gs.advance()
	check(gs.pirate_level() == 1, "fortress level 1")
	check(gs.crew_cap() == 40, "crew cap from the fortress")
	check(float(gs.pirate.get("season_start", 0.0)) > 0.0, "season started")
	check(float(gs.pirate.get("next_attack", 0.0)) > gs.now(), "a rival will come later")
	check(gs.check_cruise("pusu") == gs.Pirate.LEVEL_LOW, "bigger cruises need levels")

	# Cruise.
	var akce: int = gs.amount("akce")
	check(gs.start_cruise("sandal") == gs.Pirate.OK, "cruise started")
	check(gs.amount("akce") == akce - 60, "cruise paid")
	check(gs.check_cruise("kolacan") == gs.Pirate.BUSY, "one cruise at a time")
	var got := []
	gs.cruise_finished.connect(func(c): got.append(c["id"]))
	gs.clock_offset += 451.0
	gs.advance()
	check(gs.pirate_points() == 8, "cruise points (%d)" % gs.pirate_points())
	check(got == ["sandal"], "cruise finished signal")
	check(gs.amount("akce") >= akce - 60 + 70, "cruise loot")
	check(gs.pirate.get("cruise", {}).is_empty(), "harbour free again")

	# Crew.
	check(gs.check_convert(2) == gs.Pirate.NOT_ENOUGH, "8 points buy one sailor only")
	check(gs.max_convert() == 1, "max convert by points")
	gs.pirate["points"] = 300.0
	check(gs.check_convert(41) == gs.Pirate.FULL, "crew cap holds")
	check(gs.start_convert(10) == gs.Pirate.OK, "crew training")
	check(gs.pirate_points() == 240, "points spent on crew")
	gs.clock_offset += gs.crew_seconds() * 3 + 1.0
	check(gs.pirate_crew() == 3, "crew arrives one by one (%d)" % gs.pirate_crew())
	check(gs.cancel_convert(), "training stopped")
	check(gs.pirate_crew() == 3 and gs.pirate_points() == 240 + 7 * 6, "unused points refunded")

	# Raid on a rival.
	check(gs.check_pirate_raid("cakir_ali") == gs.Pirate.LEVEL_LOW, "raids need fortress level 3")
	gs.plots[pirate_plot]["level"] = 5
	gs.pirate["crew"] = 100
	var before: float = gs.captain_state("cakir_ali")["points"]
	check(gs.send_pirate_raid("cakir_ali") == gs.Pirate.OK, "raid sent")
	check(gs.pirate_crew() == 0, "whole crew at sea")
	check(gs.check_pirate_raid("sari_kemal") == gs.Pirate.BUSY, "one raid at a time")
	var points: int = gs.pirate_points()
	gs.clock_offset += 901.0
	gs.advance()
	var r: Dictionary = gs.reports[0]
	check(r["kind"] == "pirate_raid" and r["won"], "a big crew beats a small captain")
	check(gs.pirate_points() == points + int(r["stolen"]) and int(r["stolen"]) > 0, "points taken")
	check(gs.captain_state("cakir_ali")["points"] < before + 5.0, "captain lost points")
	check(gs.pirate_crew() == 100 - int(r["crew_lost"]), "survivors home")
	check(gs.check_pirate_raid("cakir_ali") == gs.Pirate.COOLDOWN, "captain on guard after a raid")

	# A rival comes: the crew at home defends.
	gs.pirate["points"] = 500.0
	gs.pirate["attacker"] = "firtina"
	gs.pirate["crew"] = 0
	gs.clock_offset += float(gs.pirate["next_attack"]) - gs.now() + 1.0
	gs.advance()
	var d: Dictionary = gs.reports[0]
	check(d["kind"] == "pirate_defense" and not d["won"], "an empty fortress falls")
	check(gs.pirate_points() == 450, "attackers take a tenth")
	check(float(gs.pirate["next_attack"]) > gs.now(), "next attack planned")

	# Save and load.
	var saved: Dictionary = gs.to_dict()
	gs.new_game()
	check(gs.pirate_points() == 0, "new game resets piracy")
	check(gs.from_dict(JSON.parse_string(JSON.stringify(saved))), "save loads")
	check(gs.pirate_points() == 450 and gs.pirate_level() == 5, "piracy saved")

	# Season end: reward and reset.
	gs.pirate["points"] = 100000.0
	var mermer: int = gs.amount("mermer")
	gs.pirate["next_attack"] = gs.season_end() + 3600.0
	gs.clock_offset += gs.season_end() - gs.now() + 1.0
	gs.advance()
	check(gs.pirate_points() == 0 and int(gs.pirate["season"]) == 2, "new season")
	check(gs.amount("mermer") > mermer, "season reward paid")
	check(gs.reports[0]["kind"] == "letter", "season letter")

	gs.delete_save()
	print("Pirate: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
