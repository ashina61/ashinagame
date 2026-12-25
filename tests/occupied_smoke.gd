extends SceneTree
## A city occupied by a governor and a port under blockade: who comes, what stops,
## how the owner frees them. Run: godot --headless --path . --script res://tests/occupied_smoke.gd

## So long after he arrives the storm is over: he waits before the walls for the player to lead.
const GATE := 601.0

var failed := false

func check(ok: bool, what: String) -> void:
	if not ok:
		failed = true
		push_error("FAIL: " + what)
		print("FAIL: " + what)

func pass_to(gs: Node, t: float) -> void:
	gs.clock_offset += t - gs.now()
	gs.advance()

func _init() -> void:
	await process_frame
	var gs: Node = root.get_node("GameState")
	var data: Node = root.get_node("GameData")
	gs.save_path = "user://test_occupied.json"
	gs.new_game()
	var town: Dictionary = gs.city
	for id in town["plots"]:
		if town["plots"][id]["building"] == "divan":
			town["plots"][id]["level"] = 8
	gs.population = 200.0
	for res in ["akce", "kereste", "mermer", "kahve", "cini", "guherchile"]:
		gs.resources[res] = 9000.0
	gs.ships = 6
	var second: Dictionary = gs._make_city("Güzelhisar", town["island"], "spot_x")
	gs.cities.append(second)
	var isl: String = town["island"]
	var n: Dictionary = {}
	for x in data.island_data(isl)["neighbors"]:
		if n.is_empty() or int(x["level"]) > int(n["level"]):
			n = x
	n = n.duplicate()
	n["level"] = maxi(6, int(n["level"]))
	var s: RefCounted = gs.siege

	# --- What he sails for.
	check(s.goal_of(0, 6, {"kadirga": 2}, "occupy") == "occupy", "a held town pays back in kind")
	check(s.goal_of(0, 6, {}, "blockade") == "loot", "no galleys, no blockade")
	check(s.goal_of(1, 6, {"kadirga": 2}, "occupy") == "loot", "a young city is only plundered")

	# --- Occupied.
	var tax: float = gs.production_breakdown("akce")["tax"]
	var price: int = gs.unit_cost("azap", 1).values()[0]
	town["units"] = {"azap": 2}
	check(gs._schedule_revenge(n, isl, n["spot"], town["id"], gs.now(), "occupy") > 0.0, "the army is gathered")
	check(gs.incoming_attacks()[0]["goal"] == "occupy", "it comes to stay")
	var goods: float = gs.resources["kereste"]
	pass_to(gs, float(gs.incoming_attacks()[0]["arrive"]) + GATE)
	check(s.occupied(), "the city falls")
	check(gs.holder_of(0) == n["owner"], "the occupier's sancak flies")
	check(gs.city_banner(0) == gs.banner_of(n["owner"]), "with his colours")
	check(gs.resources["kereste"] >= goods, "an occupier does not plunder")
	check(gs.reports[0]["mode"] == "occupy" and not gs.reports[0]["won"], "report of the fall")
	check(s.force("held").size() > 0, "a garrison stays")
	gs.population = 200.0
	check(is_equal_approx(gs.production_breakdown("akce")["tax"], gs.citizens() * float(data.econ("tax_per_citizen_hour", 3.0)) * (1.0 + gs.bonus("tax_pct") / 100.0) * (1.0 - gs.corruption()) * 0.8), "a fifth of the tax is lost")
	check(tax > 0.0, "tax was paid")
	check(gs.unit_cost("azap", 1).values()[0] == price * 2, "drill costs double")
	town["units"] = {"azap": 5, "hafiye": 1}
	check(gs.check_raid(isl, n["spot"], {"azap": 5}) == gs.Mission.OCCUPIED, "no army leaves an occupied city")
	check(gs.check_deploy(1, {"azap": 5}) == gs.Mission.OCCUPIED, "nor moves to another")
	check(gs.check_transport(1, {"kereste": 100}) == gs.Mission.OK, "goods still sail")
	check(gs.check_spy(isl, n["spot"]) == gs.Mission.OK, "spies still slip out")
	check(gs.realm.check_rest() != "", "no retreat while the enemy is in town")

	# Saved and read back.
	var copy: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	var men: Dictionary = s.force("held").duplicate()
	check(gs.from_dict(copy), "the save is read")
	town = gs.cities[0]
	check(s.occupied(0) and s.force("held", 0) == men, "the occupation is saved")

	# A rising: too few men first, then enough.
	town["units"] = {}
	check(s.check_strike("held") != "", "nobody to rise")
	town["units"] = {"azap": 1}
	var r: Dictionary = s.strike("held")
	check(not r.is_empty() and not r["won"] and s.occupied(), "a lone man cannot free the city")
	town["units"] = {"yeniceri": 200, "topcu": 10}
	r = s.strike("held")
	check(r["won"] and not s.occupied(), "the garrison is thrown out")
	check(gs.city_banner(0) == gs.my_banner(), "our sancak is back")
	check(gs.unit_cost("azap", 1).values()[0] == price, "drill costs as before")

	# --- The port shut.
	town["units"] = {}
	gs.missions.clear()
	n["level"] = 8
	check(gs._schedule_revenge(n, isl, n["spot"], town["id"], gs.now(), "blockade") > 0.0, "the galleys gather")
	pass_to(gs, float(gs.incoming_attacks()[0]["arrive"]) + GATE)
	check(s.port_shut() and not s.occupied(), "the port is shut, the city free")
	check(gs.holder_of(0) == "", "our sancak still flies over the city")
	check(gs.check_transport(1, {"kereste": 100}) == gs.Mission.PORT_SHUT, "nothing sails out")
	check(gs.check_raid(isl, n["spot"], {"azap": 5}) == gs.Mission.PORT_SHUT, "no war by sea")
	check(not gs.trade("kereste", -10), "no trade")
	gs.current = 1
	gs.resources["kereste"] = 2000.0
	check(gs.check_transport(0, {"kereste": 1000}) == gs.Mission.PORT_SHUT, "nothing sails in")
	# A ship already on its way is turned back and loses a part.
	gs._launch("transport", isl, town["spot"], {"kereste": 1000}, 1, town["id"])
	gs.current = 0
	var m: Dictionary = gs.missions[-1]
	var here: float = gs.cities[1]["resources"]["kereste"]
	pass_to(gs, float(m["back"]) + 1.0)
	check(gs.missions.is_empty(), "the ship is home")
	check(is_equal_approx(gs.cities[1]["resources"]["kereste"], here + 800.0), "with four fifths of its cargo")
	# Break it.
	check(s.check_strike("port") != "", "no warships at home")
	town["units"] = {"kalyon": 40}
	r = s.strike("port")
	check(r["won"] and not s.port_shut(), "the galleons open the port")

	# Ransom, and time.
	s.seize(0, "port", n["owner"], {"kadirga": 3}, 6, gs.now())
	var ask: int = s.ransom("port")
	gs.resources["akce"] = float(ask) + 50.0
	check(ask > 0 and s.pay("port") and not s.port_shut(), "ransom opens the port")
	check(gs.resources["akce"] < 51.0, "and is paid")
	s.seize(0, "held", n["owner"], {"azap": 30}, 6, gs.now())
	pass_to(gs, gs.now() + 9 * 3600.0)
	check(s.occupied(), "still there after nine hours")
	pass_to(gs, gs.now() + 2 * 3600.0)
	check(not s.occupied() and town["held_by"] == "", "the enemy leaves when his bread is gone")

	# Warships at home keep the blockade off.
	gs.missions.clear()
	town["units"] = {"kalyon": 40}
	gs._schedule_revenge(n, isl, n["spot"], town["id"], gs.now(), "blockade")
	pass_to(gs, float(gs.incoming_attacks()[0]["arrive"]) + GATE)
	check(not s.port_shut() and gs.reports[0]["won"], "the fleet guards its port")

	# From the server: another player's name, no garrison known.
	gs.set_port_holder(0, "Deniz Bey", gs.now() + 500.0)
	check(s.port_shut() and s.from_server("port") and s.check_strike("port") != "" and not s.pay("port"), "a player's blockade waits for the server")
	gs.set_port_holder(0, "", 0.0)
	check(not s.port_shut(), "and ends with it")

	# The page and the strip on an upright phone.
	town["units"] = {"yeniceri": 200}
	s.seize(0, "held", n["owner"], {"azap": 30}, 6, gs.now())
	s.seize(0, "port", n["owner"], {"kadirga": 3}, 6, gs.now())
	root.size = Vector2i(600, 1332)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for k in 6:
		await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	hud.dialog.close()
	hud._process(0.0)
	check(hud.siege_strip.visible and hud._siege_words.text.contains(n["owner"]), "the strip names the enemy")
	check(not hud.siege_strip.get_global_rect().intersects(hud.queue_chip.get_global_rect()) and not hud.siege_strip.get_global_rect().intersects(hud.advisor_bar.get_global_rect()), "the strip has its own place")
	hud.siege_strip.pressed.emit()
	for k in 3:
		await process_frame
	check(hud.dialog.visible and hud.dialog.body.find_child("Holder_port", true, false) != null, "the page shows both sides")
	var rise: Button = hud.dialog.body.find_child("Strike_held", true, false)
	check(not rise.disabled, "the men can rise")
	rise.pressed.emit()
	for k in 3:
		await process_frame
	check(not s.occupied() and s.port_shut(), "the rising from the page frees the city")
	check(game.get_node("CityMap").siege != null, "the camp and the fleet are part of the city")
	gs.delete_save()
	print("occupied_smoke: ", "FAILED" if failed else "ok")
	quit(1 if failed else 0)
