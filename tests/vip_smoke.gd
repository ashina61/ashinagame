extends SceneTree
## VIP offline: Tuğra history, the Berat (second builder, bonuses, Defter, faster builds),
## fermans that stack, speed-ups with their price, loyalty ranks and their perks,
## the chest's Tuğra; the page and the building card; and that the shop's prices
## match the server's (supabase/migrations/0003_wallet.sql).

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var vip: Node = root.get_node("Vip")
	vip.force_local = true
	gs.save_path = "user://test_vip.json"
	gs.clock_offset = 0.0
	gs.new_game()

	# The phone and the server sell at the same prices.
	var sql := FileAccess.get_file_as_string("res://supabase/migrations/0003_wallet.sql") \
		+ FileAccess.get_file_as_string("res://supabase/migrations/0010_lighthouse_and_swap.sql") \
		+ FileAccess.get_file_as_string("res://supabase/migrations/0015_ornaments.sql")
	for item in gs.SHOP:
		check(sql.contains("('%s', %d, %d)" % [item, gs.SHOP[item]["cost"], gs.SHOP[item]["days"]]), "server price of " + item)
	for i in range(gs.VIP_RANKS.size()):
		check(sql.contains("p_points >= %d then %d" % [gs.VIP_RANKS[i]["points"], i]) or i == 0, "server rank %d" % i)

	check(gs.tugra() == 20 and gs.vip_rank() == 0, "starts with 20 Tuğra at the first rank")
	check(not gs.berat_active() and gs.queue_slots() == 1, "one builder without the Berat")
	check(await vip.buy("berat_7") != "", "the Berat costs more than the start gift")
	check(gs.tugra() == 20, "a refused purchase takes nothing")

	# A ferman.
	var base: float = gs.rate_per_hour("kereste")
	check(await vip.buy("ferman_kereste") == "", "buys a ferman")
	check(gs.tugra() == 10 and gs.vip_points() == 10, "the ferman's price is taken and counted")
	check(gs.ferman_left("kereste") > 6 * 86400, "seven days of ferman")
	check(gs.rate_per_hour("kereste") > base, "the ferman raises wood")
	check(await vip.buy("ferman_kereste") == "", "a second ferman")
	check(gs.ferman_left("kereste") > 13 * 86400, "fermans stack")
	check(gs.tugra() == 0 and gs.vip_rank() == 1, "the Ağa rank at 20 points")
	check(gs.gift_max() == gs.GIFT_MAX + 1, "Ağa: one more gift bag")
	check(gs.profile["tugra_log"].size() >= 2 and int(gs.profile["tugra_log"][0]["amount"]) == -10, "history lines")

	# The Berat.
	gs.profile["tugra"] = 200
	var safe_before: int = gs.safe_amount()
	var time_before: int = gs.build_time("ambar", 2)
	check(await vip.buy("berat_7") == "", "buys the Berat")
	check(gs.berat_active() and gs.queue_slots() == 2, "a second builder")
	check(gs.ledger_active(), "the Berat opens the Defter")
	check(gs.safe_amount() > safe_before, "more goods kept safe")
	check(gs.build_time("ambar", 2) < time_before, "faster building")
	check(gs.shop_check("ledger_7") != "", "the Defter is not sold twice")
	var left: int = gs.berat_left()
	check(await vip.buy("berat_30") == "", "the Berat is extended")
	check(gs.berat_left() >= left + 30 * 86400 - 2, "extensions add up")
	# Two builds at once.
	gs.resources["kereste"] = 50000.0
	gs.resources["mermer"] = 50000.0
	gs.resources["akce"] = 50000.0
	check(gs.start_upgrade("slot_01", "ambar") == gs.Result.OK, "first builder")
	check(gs.start_upgrade("slot_02", "medrese") == gs.Result.OK or gs.start_upgrade("slot_03", "kisla") == gs.Result.OK, "second builder")
	check(gs.queue.size() == 2, "two jobs at once")

	# Speed-up: one Tuğra per started quarter hour, free when short with the Berat.
	var job: Dictionary = gs.job_for("slot_01")
	var target := int(job["target_level"])
	var secs: int = gs.seconds_left(job)
	check(gs.speedup_cost(job) == (0 if secs <= gs.SPEEDUP_FREE_SECONDS else ceili(secs / 900.0)), "speed-up price")
	var money: int = gs.tugra()
	var price: int = gs.speedup_cost(job)
	check(await vip.speed_up("slot_01") == "", "speeds up")
	check(gs.job_for("slot_01").is_empty() and gs.level_of("slot_01") == target, "the building is done")
	check(gs.tugra() == money - price, "the speed-up price is taken")
	check(await vip.speed_up("slot_01") != "", "nothing to speed up")

	# The chest pays the same with and without the Berat; the server gives as much for a level.
	check(gs.chest_tugra() == gs.CHEST_TUGRA, "the Berat does not pay for itself")
	check(sql.contains("(p_level - w.reward_level) * %d," % gs.TUGRA_PER_LEVEL), "level Tuğra on the server")
	for t in gs.day_tasks():
		gs._count(t["id"], int(t["need"]))
	money = gs.tugra()
	check(not gs.claim_tasks().is_empty() and gs.tugra() == money + gs.chest_tugra(), "the chest pays Tuğra")

	# Loyalty at the top keeps the Defter.
	gs.profile["vip_points"] = 900
	gs.profile["berat_until"] = 0
	gs.profile["ledger_until"] = 0
	check(gs.vip_rank() == 5 and gs.ledger_active(), "Sadrazam keeps the Defter")
	check(gs.chest_tugra() == gs.CHEST_TUGRA + 2, "Vezir and up: more chest Tuğra")

	# The server's answer replaces the wallet.
	gs.set_wallet({"tugra": 77, "vip_points": 30, "reward_level": 3, "berat_until": int(gs.now()) + 100, "ledger_until": 0, "boosts": {"mermer": int(gs.now()) + 50, "bilinmez": 9}})
	check(gs.tugra() == 77 and gs.vip_rank() == 1 and gs.berat_active() and gs.ferman_left("mermer") > 0, "server wallet applied")
	check(not gs.profile["boosts"].has("bilinmez"), "unknown fermans ignored")

	# Survives a save.
	gs.save_game()
	var before: Dictionary = gs.profile.duplicate(true)
	gs.new_game()
	check(gs.load_game(), "the save loads")
	for key in ["tugra", "vip_points", "berat_until", "boosts"]:
		check(str(gs.profile[key]) == str(before[key]), "%s survives a save" % key)
	check(gs.profile["tugra_log"].size() == before["tugra_log"].size(), "history survives a save")

	# The page, the chip and the card.
	gs.profile["tugra"] = 100
	gs.profile["berat_until"] = 0
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var hud: Node = game.get_node("UI/UiHud")
	var chip: Button = hud.find_child("TugraChip", true, false)
	check(chip != null and chip.text=="Berat" and chip.tooltip_text.contains("100"), "compact Berat with Tuğra balance in tooltip")
	chip.pressed.emit()
	await process_frame
	check(hud.dialog.visible and hud.dialog._mode == "vip", "the chip opens the VIP page")
	for tab in ["berat", "ferman", "rutbe", "cuzdan"]:
		hud.dialog.open_vip(tab)
		await process_frame
		check(hud.dialog.find_child("VipTabs", true, false) != null, "tab %s opens" % tab)
		check(hud.dialog.find_child("Packs", true, false) == null, "no purses for sale while the store is closed")
	gs.profile["berat_until"] = int(gs.now()) + 5000
	hud.dialog.open_vip("berat")
	await process_frame
	hud.dialog.find_child("GoLedger", true, false).pressed.emit()
	await process_frame
	check(hud.dialog._mode == "settings" and hud.dialog._live_labels.has("ledger_0"), "the Berat's door opens the Divan Defteri")
	gs.profile["berat_until"] = 0
	hud.dialog.open_vip("berat")
	await process_frame
	var buy: Button = hud.dialog.find_child("Buy_berat_7", true, false)
	check(buy != null and not buy.disabled, "the Berat can be bought")
	buy.pressed.emit()
	await process_frame
	check(not gs.berat_active(), "the first tap only asks")
	buy = hud.dialog.find_child("Buy_berat_7", true, false)
	buy.pressed.emit()
	for i in 3:
		await process_frame
	check(gs.berat_active() and gs.tugra() == 60, "the second tap buys")
	hud.dialog.close()
	# The building card offers to finish a running job.
	gs.resources["kereste"] = 50000.0
	gs.resources["mermer"] = 50000.0
	var plot := ""
	for p in ["slot_04", "slot_05", "slot_06", "slot_07"]:
		if gs.building_of(p) == "" and gs.start_upgrade(p, "kisla") == gs.Result.OK:
			plot = p
			break
	if plot == "":
		for p in ["slot_04", "slot_05", "slot_06", "slot_07", "slot_08"]:
			if gs.building_of(p) == "" and not gs.buildable_on(p).is_empty() and gs.start_upgrade(p, gs.buildable_on(p)[0]) == gs.Result.OK:
				plot = p
				break
	check(plot != "", "a job to speed up")
	if plot != "":
		var city: Node = game.get_node("CityMap")
		city._on_slot_selected(city.slot_by_id(plot))
		await process_frame
		check(hud.upgrade_btn.text.contains("Bitir"), "the card offers to finish")
		hud.upgrade_btn.pressed.emit()
		for i in 3:
			await process_frame
		check(gs.job_for(plot).is_empty(), "the card finishes the job")

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_vip.json"))
	print("FAILURES: %d" % errors)
	quit(1 if errors > 0 else 0)

func check(cond: bool, what: String) -> void:
	if not cond:
		errors += 1
		print("FAIL: " + what)
