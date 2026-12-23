extends SceneTree
## Haste, big drafts and spending sprees breed bribery; it fades by itself, and an
## auditor clears it at once. Gifts soften a governor's grudge.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, title: String) -> void:
	if not ok:
		errors += 1
		push_error(title)
		print("FAIL: ", title)

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://graft_smoke.json"
	gs.new_game()
	check(gs.graft() == 0.0 and gs.corruption() == 0.0, "a new town is clean")

	# A little haste goes unseen, a lot does not, and there is an upper limit.
	check(gs.graft_of_haste(600) < gs.graft_of_haste(7200), "longer skips weigh more")
	check(gs.graft_of_haste(1e9) <= 0.15, "one skip cannot ruin a town")
	gs._add_graft(0.01)
	check(gs.graft() > 0.0 and gs.corruption() == 0.0, "a small bribe goes unseen")
	gs._add_graft(9.0)
	check(is_equal_approx(gs.graft(), float(gs.GameData.econ("graft", {})["cap"])) if "GameData" in gs else gs.graft() <= 0.2, "bribery has a ceiling")
	var bad: float = gs.corruption()
	check(bad > 0.05 and bad < 0.2, "corruption bites but does not kill, got %f" % bad)
	check(gs.corruption_advice() != "", "the Divan says what to do")

	# Drafting: a handful is nothing, half the town is a scandal.
	check(gs.graft_of_draft(1) == 0.0 and gs.graft_of_draft(int(gs.population * 0.6)) > 0.0, "big drafts breed bribery")
	check(gs.graft_of_spending(10.0) < gs.graft_of_spending(5000.0), "big spending breeds bribery")

	# It is kept in the save and fades hour by hour.
	check(gs.save_game() and gs.load_game() and gs.graft() > 0.1, "bribery survives a reload")
	var before: float = gs.graft()
	gs.advance(gs.last_tick + 3600.0 * 5)
	check(gs.graft() < before, "it fades with time")

	# The auditor: costs akçe, clears a share, needs a pause.
	gs.resources["akce"] = 0
	check(gs.send_audit() != "", "no akçe, no audit")
	gs.resources["akce"] = 9999
	before = gs.graft()
	check(gs.send_audit() == "" and gs.graft() < before and gs.amount("akce") < 9999, "the auditor clears a part")
	check(gs.audit_check() != "", "he does not come twice in a row")

	# Gifts go out by ship and shorten the grudge.
	gs.new_game()
	var spot := ""
	var who := ""
	var island: String = gs.city["island"]
	for n in root.get_node("GameData").island_data(island)["neighbors"]:
		spot = n["spot"]
		who = n["owner"]
		break
	check(gs.check_gift(island, spot, {"kereste": 100}) == gs.Mission.BAD_TARGET, "no grudge, no need for a gift")
	gs.plots["slot_04"] = {"building": "iskele", "level": 2}
	gs.grudges[who] = gs.now() + 36000.0
	gs.ships = maxi(int(gs.ships), 5) if "ships" in gs else 5
	check(gs.gift_worth(island, spot, {"kereste": 200}) > 0, "a gift is worth some hours")
	var grudge: int = gs.grudge_left(who)
	var sent: int = gs.send_gift(island, spot, {"kereste": 200})
	check(sent == gs.Mission.OK, "the gift ship sails, got %d" % sent)
	if sent == gs.Mission.OK:
		var hours: float = float(gs.missions[0]["arrive"]) - gs.now() + 1.0
		gs.advance(float(gs.missions[0]["arrive"]) + 1.0)
		check(gs.grudge_left(who) < grudge - hours, "the governor softens")
	gs.delete_save()
	print("graft_smoke: %s" % ("OK" if errors == 0 else "%d FAIL" % errors))
	quit(1 if errors else 0)
