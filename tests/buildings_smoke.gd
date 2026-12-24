extends SceneTree
## Production workshops, cost cutters, Cami, Antrepo, Sancakbeyi Konağı and corruption.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://test_buildings.json"
	gs.clock_offset = 0.0
	gs.new_game()

	# Every building has art, a summary, and a research that exists.
	for id in gd.buildings:
		var def: Dictionary = gd.building(id)
		check(not def.get("art", []).is_empty(), "art: " + id)
		check(gd.building_texture(id, 1) != null, "art loads: " + id)
		# Ten looks, each a picture of its own, also straight for the quay.
		for quay in [false, true] if def.get("plot", "land") == "land" and id != "divan" else [false]:
			var seen := {}
			for l in gd.tier_levels:
				var tex: Texture2D = gd.building_texture(id, l, quay)
				var path: String = tex.resource_path if tex else ""
				check(gd.roofs.has(("liman/" if quay else "") + "%s_lvl%d" % [id, l]), "%s knows its roof at level %d" % [id, l])
				check(path.ends_with("%s_lvl%d.png" % [id, l]) and path.contains("/liman/") == quay, "%s has its look of level %d%s" % [id, l, " by the sea" if quay else ""])
				seen[path] = true
			check(seen.size() == gd.tier_levels.size(), "all looks differ: " + id)
		if def.has("requires"):
			check(not gd.research_def(def["requires"]).is_empty(), "research exists for " + id)
	check(gd.buildings.size() >= 24, "at least 24 buildings (%d)" % gd.buildings.size())

	# Workshops only show where the island has their site.
	gs.researched.append_array(["olcu_tarti", "lonca_nizami", "kahve_ticareti", "mimarbasi", "hassa_mimarlari", "vakif_usulu", "evkaf_nezareti", "sancak_nizami"])
	var opts: Array = gs.buildable_on("slot_02")
	gs.researched.erase("sancak_nizami")
	check(gs.check_upgrade("slot_02", "palace") == gs.Result.NO_BUILDING and not gs.buildable_on("slot_02").has("palace"), "the palace waits for Sancak Nizamı")
	gs.researched.append("sancak_nizami")
	check(opts.has("baltaci_ocagi") and opts.has("tascibasi"), "wood and marble workshops on Zeytinli")
	check(not opts.has("kahve_degirmeni") and not opts.has("cinihane"), "no coffee or tile workshop without the site")
	check(not opts.has("sancakbeyi_konagi"), "no governor's house in the capital")
	check(opts.has("palace") and opts.has("cami") and opts.has("antrepo"), "palace, mosque, depot offered")

	# Production boost.
	gs.set_workers("kereste", 30)
	var wood: float = gs.rate_per_hour("kereste")
	gs.plots["slot_02"] = {"building": "baltaci_ocagi", "level": 5}
	check(is_equal_approx(gs.production_boost("kereste"), 10.0), "Baltacı 5 gives +10%")
	check(is_equal_approx(gs.rate_per_hour("kereste"), wood * 1.1), "wood output +10%")

	# Cost cutters.
	var base: Dictionary = gd.build_cost("ambar", 1)
	gs.plots["slot_03"] = {"building": "neccarhane", "level": 10}
	check(gs.cost_discount("kereste") == 10.0, "Neccarhane 10 = -10% wood")
	var cut: Dictionary = gs.next_level_cost("slot_05", "ambar")
	check(cut["kereste"] == base["kereste"] - floori(base["kereste"] * 0.1), "discounted wood")
	check(cut["mermer"] == base["mermer"], "marble untouched without Mimar Odası")
	gs.resources["kereste"] = 5000.0
	gs.resources["mermer"] = 5000.0
	check(gs.start_upgrade("slot_05", "ambar") == gs.Result.OK, "build with discount")
	check(gs.amount("kereste") == 5000 - int(cut["kereste"]), "discounted price paid")
	gs.queue.clear()

	# Antrepo needs Ambar 6.
	check(gs.check_upgrade("slot_06", "antrepo") == gs.Result.LOCKED, "Antrepo locked")
	check(gs.lock_reason("antrepo").contains("Ambar"), "lock reason names the Ambar")
	gs.plots["slot_05"] = {"building": "ambar", "level": 6}
	var cap: float = gs.storage_cap()
	check(gs.check_upgrade("slot_06", "antrepo") == gs.Result.OK, "Antrepo open")
	gs.plots["slot_06"] = {"building": "antrepo", "level": 1}
	check(gs.storage_cap() > cap + 3000.0, "Antrepo raises storage")

	# Cami.
	var happy: float = gs.happiness()
	gs.plots["slot_07"] = {"building": "cami", "level": 1}
	check(is_equal_approx(gs.happiness(), happy + 20.0), "Cami cheers the town")

	# Corruption: a colony without a governor loses output.
	check(gs.corruption() == 0.0, "no corruption with one city")
	var colony: Dictionary = gs._make_city("Test Sancağı", "ada_01", gd.island_data("ada_01")["spots"][0]["id"])
	gs.cities.append(colony)
	check(gs.corruption(0) == 0.25, "capital without palace pays for its colony")
	gs.plots["slot_09"] = {"building": "palace", "level": 1}
	check(gs.corruption(0) == 0.0, "palace ends capital corruption")
	gs.switch_city(1)
	check(gs.corruption() == 0.25, "colony without governor")
	opts = gs.buildable_on("slot_02")
	check(opts.has("sancakbeyi_konagi") and not opts.has("palace"), "governor's house only in colonies")
	check(opts.has("kahve_degirmeni") and not opts.has("tascibasi"), "colony island has coffee, not marble")
	gs.population = 60.0
	gs.set_workers("kereste", 20)
	var r: float = gs.rate_per_hour("kereste")
	gs.plots["slot_02"] = {"building": "sancakbeyi_konagi", "level": 1}
	check(gs.corruption() == 0.0, "governor ends corruption")
	check(is_equal_approx(gs.rate_per_hour("kereste"), r / 0.75), "full output again")

	gs.delete_save()
	print("Buildings: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
