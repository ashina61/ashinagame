extends SceneTree
## Members of one alliance: nobody attacks a friend, goods and soldiers go to his town,
## the islands' goods are swapped one for one, his men guard ours, a call for help is
## fought out side by side; the alliance's sancak and the officers' rights; and the save.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var al: Node = root.get_node("Alliance")
	var data: Node = root.get_node("GameData")
	al.force_local = true
	gs.save_path = "user://test_allies.json"
	gs.clock_offset = 0.0
	gs.new_game()
	gs.plots["slot_01"]["level"] = 8
	gs.plots["slot_06"] = {"building": "kervansaray", "level": 3}
	gs.plots["slot_05"] = {"building": "kisla", "level": 5}
	gs.plots["slot_04"] = {"building": "iskele", "level": 5}
	gs.ships = 60
	for res in ["akce", "kereste", "mermer", "kahve", "cini", "guherchile"]:
		gs.resources[res] = 5000.0
	gs.city["units"] = {"yeniceri": 400}
	check(gs.allies.towns().is_empty() and gs.allies.next_event(gs.now()) == INF, "nobody helps without an alliance")
	for a in al.listing():
		if a["open"]:
			check(await al.join(a["id"]) == "", "joins")
			break
	var list: Array = gs.allies.towns()
	check(list.size() >= 2, "allies with towns (%d)" % list.size())
	var t: Dictionary = list[0]
	var owner: String = t["owner"]
	var isl: String = t["island"]
	var spot: String = t["spot"]
	check(gs.allies.is_ally(owner) and not gs.allies.is_ally("Kimse"), "a friend is known")
	# No war among friends.
	var men := {"yeniceri": 50}
	check(gs.check_raid(isl, spot, men) == gs.Mission.BAD_TARGET and gs.check_raid(isl, spot, men, {}, "occupy") == gs.Mission.BAD_TARGET, "no raid on an ally")
	check(gs.check_spy(isl, spot) == gs.Mission.BAD_TARGET, "no spy at an ally's")
	check(gs._schedule_revenge(gs.neighbor_at(isl, spot), isl, spot, gs.city["id"], gs.now()) == 0.0, "an ally takes no revenge")

	# Goods.
	var bond: int = gs.allies.bond(owner)
	check(gs.send_gift(isl, spot, {"mermer": 1500}) == gs.Mission.OK, "goods sail to an ally without a grudge")
	run(gs, 86400.0)
	check(gs.allies.bond(owner) > bond, "goods strengthen the bond")
	check(gs.missions.is_empty(), "and the ships are home")

	# One for one.
	var want: String = gs.allies.wares(owner)[0]
	var give := "mermer" if want != "mermer" else "kahve"
	var have: int = gs.amount(want)
	gs.resources[give] = 3000.0
	check(gs.allies.swap(owner, give, want, gs.allies.swap_most(owner) + 1) != "", "not more than the bond allows")
	check(gs.allies.swap(owner, give, want, 100) == "", "a swap sets sail")
	check(gs.allies.swap_left(owner) == gs.allies.swap_most(owner) - 100, "and counts for today")
	var trip: Dictionary = gs.missions[-1]
	gs.clock_offset += float(trip["back"]) - gs.now() + 1.0
	gs.advance()
	check(gs.missions.is_empty() and gs.amount(want) >= mini(have + 100, gs.capacity(want) if gs.has_method("capacity") else have + 100), "the goods come home (%d -> %d)" % [have, gs.amount(want)])

	# A call for help, answered.
	var s: Dictionary = gs.allies.state()
	s["next_call"] = gs.now() + 1.0
	run(gs, 2.0)
	var c: Dictionary = gs.allies.call_()
	check(not c.is_empty() and gs.allies.is_ally(c["owner"]), "an ally calls")
	check(al.mine()["chat"].any(func(l): return l["name"] == c["owner"]), "in the alliance's chat too")
	var there: Dictionary = gs.allies.town_of(c["owner"])
	gs.city["units"] = {"yeniceri": 900}
	check(gs.allies.send_support(there["island"], there["spot"], {"yeniceri": 800}) == gs.Mission.OK, "soldiers set out")
	c["at"] = float(gs.missions[-1]["arrive"]) + 60.0
	gs.clock_offset += float(c["at"]) - gs.now() - 30.0
	gs.advance()
	check(gs.allies.men_at(there) == 800, "they stand at his walls")
	check(gs.stationed_at(there["island"], there["spot"]).is_empty(), "as friends, not as holders")
	check(gs.march_seconds(there["island"]) < gs.travel_seconds(gs.city["island"], there["island"]), "his town is a bridgehead")
	# The save keeps them.
	var kept: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	check(gs.from_dict(kept) and gs.allies.men_at(there) == 800 and not gs.allies.call_().is_empty(), "saved and read")
	var akce: int = gs.amount("akce")
	bond = gs.allies.bond(there["owner"])
	run(gs, 60.0)
	check(gs.allies.call_().is_empty(), "the fight is over")
	var r: Dictionary = {}
	for x in gs.reports:
		if x.get("mode", "") == "support":
			r = x
	check(r.get("won", false), "won side by side")
	check(gs.amount("akce") > akce and gs.allies.bond(there["owner"]) > bond, "and thanked for it")
	var alive: int = gs.allies.men_at(there)
	check(alive > 100, "most of them live")
	check(gs.recall_station(gs.missions[-1]["id"]), "called home")
	run(gs, 86400.0 * 2)
	check(gs.unit_count("yeniceri") >= mini(alive, 200), "home again (%d of %d)" % [gs.unit_count("yeniceri"), alive])

	# His men on our walls.
	var friend: String = list[1]["owner"]
	s = gs.allies.state()
	s["bond"][friend] = 100
	s["next_call"] = gs.now() + 9e6
	check(gs.allies.ask(friend) == "", "asks for men (%s)" % gs.allies.check_ask(friend))
	check(gs.allies.check_ask(friend) != "" and gs.allies.bond(friend) == 80, "once, and it costs")
	var g: Dictionary = gs.allies.guests()[0]
	gs.clock_offset += float(g["at"]) - gs.now() + 1.0
	gs.advance()
	var home := {"yeniceri": 10}
	var all: Dictionary = gs.allies.joined(0, home, gs.now())
	check(gs.Battle.count(all) > 10, "they join the garrison")
	var half := {}
	for id in all:
		half[id] = int(all[id]) / 2
	var before: int = gs.Battle.count(g["units"])
	var mine: Dictionary = gs.allies.shared(0, home, half, gs.now())
	check(int(mine["yeniceri"]) <= 6 and gs.Battle.count(gs.allies.guests()[0]["units"]) < before, "and share the losses")
	gs.clock_offset += 13 * 3600.0
	gs.advance()
	check(gs.allies.guests().is_empty(), "they leave after half a day")

	# Leaving the alliance ends it all.
	gs.city["units"] = {"yeniceri": 100}
	check(gs.allies.send_support(isl, spot, {"yeniceri": 50}) == gs.Mission.OK, "men go once more")
	gs.clock_offset += float(gs.missions[-1]["arrive"]) - gs.now() + 1.0
	gs.advance()
	check(gs.allies.men_at(t) == 50, "arrived")
	check(await al.leave() == "" and gs.missions[-1]["phase"] == "back", "who leaves takes his men home")
	check(gs.allies.towns().is_empty() and gs.check_raid(isl, spot, {"yeniceri": 10}) == gs.Mission.OK, "and is a stranger again")

	# The alliance's sancak and the officers' rights.
	check(await al.create("ŞAHN", "Şahin Kanadı") == "", "founds one")
	check(await al.set_banner(3, "kartal") == "", "the leader paints the sancak")
	var look: Dictionary = al.banner_of(al.mine())
	check(look["emblem"] == "kartal" and look["color"] == Color(gs.FLAG_COLORS[3]), "it shows")
	check(await al.set_banner(99, "kartal") != "", "only known colours")
	var a: Dictionary = al._find(al._local()["mine"])
	check(await al.set_right("announce", false) == "" and not "announce" in al.mine()["rights"], "takes a right back")
	a["members"][0]["rank"] = "vekil"
	check(not al.can("announce") and al.can("decide") and not al.can("banner"), "an officer has what is left")
	check(await al.update({"about": "x"}) != "" and await al.set_banner(1, "lale") != "", "and no more")
	check(al.listing().all(func(x): return al.banner_of(x)["emblem"] in gs.EMBLEMS), "every alliance has a sancak")
	print("Allies: %d failures" % errors)
	quit(1 if errors else 0)

func run(gs: Node, seconds: float) -> void:
	gs.clock_offset += seconds
	gs.advance()

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		push_error("FAIL: " + what)
