extends SceneTree
## Guilds, the lighthouse, the sarraf's exchange and titles.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FAIL: ", what)

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var vip: Node = root.get_node("Vip")
	vip.force_local = true
	gs.save_path = "user://test_guild.json"
	gs.clock_offset = 0.0
	gs.new_game()
	var r: RefCounted = gs.realm

	# Guilds: favour from the chest, a bond that works everywhere and cools when forgotten.
	check(r.check_guild("dulger") != "", "a young town has no guilds")
	gs.plots["slot_01"]["level"] = 6
	check(r.check_guild("dulger").begins_with("Himmet"), "favour first")
	r.earn_favour("chest", 3)
	check(r.favour() == 60, "the chest brings favour")
	var before: int = gs.build_time("ambar", 5)
	check(r.give_guild("dulger", 25) == "" and r.guild_level("dulger") == 2 and r.favour() == 35, "a gift raises the bond")
	check(gs.build_time("ambar", 5) < before, "carpenters build faster")
	check(r.give_guild("dulger", 1) == "" and r.favour() == 25, "ten is the smallest gift")
	check(r.check_guild("silahci") != "", "later guilds wait for the Divan")
	check(r.guild_calm("dulger") > 6 * 86400, "a week of calm")
	gs.clock_offset += 7 * 86400 + 60
	gs.advance()
	check(r.guild_level("dulger") == 1, "a forgotten guild cools by one level")
	gs.clock_offset += 30 * 86400
	gs.advance()
	check(r.guild_level("dulger") == 0 and r.guild_gift("dulger") == 0, "and is lost in the end")

	# The lighthouse lifts every site of the island.
	gs.profile["tugra"] = 100
	var pct: float = gs.bonus("site_pct")
	check(await vip.buy("fener") == "" and gs.tugra() == 60, "the lighthouse costs 40")
	check(is_equal_approx(gs.bonus("site_pct"), pct + 10.0) and r.light_left(gs.city["island"]) > 13 * 86400, "ten percent for two weeks")
	await vip.buy("fener")
	check(r.light_left(gs.city["island"]) > 27 * 86400, "two in a row add up")

	# Saved and loaded.
	r.earn_favour("achievement")
	r.give_guild("ocakci", 10)
	gs.save_game()
	gs.load_game()
	check(r.guild_level("ocakci") == 1 and r.light_left(gs.city["island"]) > 0, "kept in the save")
	gs.clock_offset += 29 * 86400
	gs.advance()
	check(r.light_left(gs.city["island"]) == 0 and is_equal_approx(gs.bonus("site_pct"), pct), "the light goes out")

	# The sarraf.
	gs.resources["kereste"] = 800.0
	gs.resources["kahve"] = 0.0
	check(r.check_swap("kereste", "kereste", 5) != "" and r.check_swap("akce", "kahve", 5) != "", "only different goods")
	check(r.check_swap("kereste", "kahve", 5000) != "", "no more than there is")
	check(r.swap("kereste", "kahve", 500) == "" and gs.amount("kahve") >= 500 and gs.amount("kereste") < 400, "one for one")

	# Titles.
	check(r.set_title("divan_10") != "", "titles are earned")
	gs.plots["slot_01"]["level"] = 10
	check(not gs.claim_achievement("divan_10").is_empty(), "achievement")
	check(r.set_title("divan_10") == "" and gs.full_name().begins_with("Kurucu "), "worn before the name")
	check(r.set_title("") == "" and gs.full_name() == gs.profile["name"], "taken off")

	# The pages.
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 5:
		await process_frame
	var d: Control = game.get_node("UI/UiHud").dialog
	r.data["favour"] = 100
	d.state.open("guilds")
	await process_frame
	var give: Button = d.body.find_child("Guild_ocakci", true, false)
	check(give != null and not give.disabled, "gift button")
	give.pressed.emit()
	await process_frame
	check(r.guild_level("ocakci") >= 1, "given from the page")
	d.state.open("titles")
	await process_frame
	d.body.find_child("Title_divan_10", true, false).pressed.emit()
	check(r.title() == "Kurucu", "title from the page")
	for a in gs.ACHIEVEMENTS:
		check(d._medal(a["id"]) != null, "medal of " + a["id"])
	d.state.open("swap")
	await process_frame
	check(d.body.find_child("Swap", true, false) != null, "exchange page")
	gs.delete_save()
	print("Guild: ", errors, " failures")
	quit(1 if errors else 0)
