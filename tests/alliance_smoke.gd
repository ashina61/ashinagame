extends SceneTree
## Alliances offline: sample alliances, the Kervansaray rule, joining an open one,
## applying to a closed one, founding one's own, applicants, ranks, hand-over,
## announcement, chat with answers, leaving; and that it all survives a save.
## The server's own rules are tested in tests/sql/alliance_test.sql.

var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var al: Node = root.get_node("Alliance")
	al.force_local = true
	gs.save_path = "user://test_alliance.json"
	gs.clock_offset = 0.0
	gs.new_game()

	var list: Array = al.listing()
	check(list.size() == 5, "five sample alliances")
	check(list.all(func(a): return a["sample"] and a["members"] >= 1), "samples are marked and have members")
	check(list[0]["score"] >= list[-1]["score"], "biggest first")
	check(al.listing("lale").size() == 1, "search by name")
	check(al.mine().is_empty(), "no alliance at the start")
	var open_id := ""
	var closed_id := ""
	for a in list:
		if a["open"] and open_id == "":
			open_id = a["id"]
		if not a["open"] and closed_id == "":
			closed_id = a["id"]

	# The Kervansaray comes first.
	check(al.requirement() != "", "needs a Kervansaray")
	check(await al.join(open_id) != "", "cannot join without a Kervansaray")
	gs.plots["slot_06"] = {"building": "kervansaray", "level": 1}
	check(al.requirement() == "", "a Kervansaray opens alliances")

	# Open door.
	check(await al.join(closed_id) != "", "a closed alliance cannot be joined directly")
	check(await al.join(open_id) == "", "joins an open alliance")
	var m: Dictionary = al.mine()
	check(m["id"] == open_id and m["rank"] == "uye", "member of the alliance")
	check(m["members"].any(func(x): return x["me"]), "listed among the members")
	check(m["applications"].is_empty(), "plain members see no applications")
	check(await al.update({"announcement": "Saldırın!"}) != "", "members cannot post announcements")
	check(await al.kick(m["members"][0]["id"]) != "", "members cannot remove anyone")
	check(await al.join(closed_id) != "", "one alliance at a time")
	# Chat: the line is there at once, the answer a little later.
	check(await al.post("Selamün aleyküm") == "", "chat line sent")
	var lines: int = al.mine()["chat"].size()
	gs.clock_offset += 10.0
	check(al.mine()["chat"].size() > lines, "someone answers")
	check(await al.post("   ") != "", "an empty line is refused")
	check(await al.leave() == "", "a member can leave")
	check(al.mine().is_empty(), "left the alliance")

	# Closed door: apply, wait for the answer.
	check(await al.apply(closed_id, "Beni de alın") == "", "applies")
	check(al.applied().has(closed_id), "the application waits")
	gs.clock_offset += al.ANSWER_SECONDS + 1.0
	al._local_tick()
	var answered: bool = not al.mine().is_empty() or not al.applied().has(closed_id)
	check(answered, "the alliance answers")
	check(gs.reports.any(func(r): return r["kind"] == "letter" and String(r.get("title", "")).contains("başvurun")), "the answer comes as a letter")
	if not al.mine().is_empty():
		check(await al.leave() == "", "leaves the closed alliance")

	# Founding one's own.
	check(await al.create("x", "Ad", "", true) != "", "a too-short tag is refused")
	check(await al.create("HLAL", "Başka Ad", "", true) != "", "a taken tag is refused")
	check(await al.create("ŞAHN", "Şahin Kanadı", "Deniz ve ticaret", false) == "", "founds an alliance")
	m = al.mine()
	check(m["rank"] == "lider" and m["tag"] == "ŞAHN" and not m["open"], "leader of a closed alliance")
	check(await al.update({"announcement": "Cuma toplanıyoruz", "open": true}) == "", "the leader posts an announcement")
	check(al.mine()["announcement"] == "Cuma toplanıyoruz" and al.mine()["open"], "announcement and door saved")
	check(al.mine()["chat"].any(func(c): return c["kind"] == "notice" and String(c["text"]).contains("Cuma")), "the announcement shows in the chat")
	# A governor knocks; the leader takes them in.
	gs.clock_offset += 120.0
	al._local_tick()
	var apps: Array = al.mine()["applications"]
	check(apps.size() == 1, "a governor applies")
	if apps.size() == 1:
		var who: String = apps[0]["id"]
		check(await al.decide(who, true) == "", "the application is accepted")
		check(al.mine()["members"].size() == 2, "the governor joined")
		check(await al.leave() != "", "the leader cannot leave while others remain")
		check(await al.set_rank(who, "vekil") == "", "the leader names an officer")
		check(al.mine()["members"].any(func(x): return x["id"] == who and x["rank"] == "vekil"), "the officer's rank is set")
		check(await al.transfer(who) == "", "the leader hands over")
		check(al.rank() == "vekil", "the old leader becomes an officer")
		check(await al.kick(who) != "", "an officer cannot remove the leader")
		check(await al.disband() != "", "an officer cannot disband")

	# Everything survives a save.
	var before: Dictionary = al.mine()
	gs.save_game()
	gs.new_game()
	check(al.mine().is_empty(), "a new game starts outside alliances")
	check(gs.load_game(), "the save loads")
	check(al.mine().get("id", "") == before["id"] and al.rank() == before["rank"], "the alliance survives a save")
	check(al.mine()["members"].size() == before["members"].size(), "the members survive a save")

	# The page.
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var ui: Node = game.get_node("UI/UiHud")
	var btn: Node = ui.find_child("AllianceButton", true, false)
	check(btn != null, "the menu has an alliance button")
	ui.dialog.open_alliance()
	await process_frame
	check(ui.dialog.visible and ui.dialog.find_child("Crest", true, false) != null, "the page shows the alliance")
	# Everyone's town is known, and the row leads to it.
	var mate: Dictionary = {}
	for one in al.mine()["members"]:
		check(one["me"] or one.has("island") != gs.allies.town_of(one["name"]).is_empty(), "%s's town is told" % one["name"])
	for isl in root.get_node("GameData").world["islands"]:
		for n in isl["neighbors"]:
			if mate.is_empty() and al.of_owner(n["owner"]).is_empty():
				mate = {"owner": n["owner"], "island": isl["id"], "spot": n["spot"]}
	check(not mate.is_empty(), "a governor without an alliance")
	check(await al.invites.invite("Kimse Yok") != "", "nobody of that name")
	check(await al.invites.invite(mate["owner"]) == "" and al.invites.waiting(mate["owner"]), "a governor is invited")
	check(await al.invites.invite(mate["owner"]) != "", "not twice")
	gs.treaties.append(mate["owner"])
	for i in 40:   # his answer depends on the day
		gs.clock_offset += 90000.0
		al._local_tick()
		if al.of_owner(mate["owner"]).get("ours", false):
			break
		await al.invites.invite(mate["owner"])
	check(al.of_owner(mate["owner"]).get("ours", false), "in the end he comes")
	check(al.mine()["members"].any(func(x): return x["name"] == mate["owner"] and x["spot"] == mate["spot"]), "his town is in the list")
	ui.dialog.open_alliance("uyeler")
	await process_frame
	var row: Node = ui.dialog.find_child("Member_ai_" + String(mate["owner"]).replace(" ", "_"), true, false)
	check(row != null, "his sancak is there")
	if row:
		row.pressed.emit()
		await process_frame
		ui.dialog.find_child("Chosen", true, false).find_child("GoTown", true, false).pressed.emit()
		await process_frame
		check(game.current_view() == "island" and game.island_map.island_id == mate["island"] and game.island_map.selected_id == mate["spot"], "the row leads to his town")
		check(game.island_map.element(mate["spot"])["band"]["ours"], "his town is marked as ours")
	for one in al._find(al.mine()["id"])["members"]:
		one["rank"] = "lider" if one["id"] == "me" else "uye"
	# Posts: one holder each, and the alliance gains by them.
	var swap: int = gs.allies.swap_most(mate["owner"])
	check(await al.set_office("ai:" + mate["owner"], "reis") == "" and al.holder_of("reis")["name"] == mate["owner"], "a post is given")
	check(gs.allies.swap_most(mate["owner"]) == roundi(swap * 1.2), "the reis widens the swap")
	check(await al.set_office("ai:" + mate["owner"], "serasker") == "" and al.holder_of("reis").is_empty(), "he moves to another post")
	check(await al.set_rank("ai:" + mate["owner"], "uye") == "" and al.holder_of("serasker").is_empty(), "a plain member keeps no post")
	check(await al.kick("ai:" + mate["owner"]) == "", "and he goes")
	for tab in ["gorev", "uyeler", "yardim", "liste", "yonet"]:
		ui.dialog.open_alliance(tab)
		await process_frame
		var back: Node = ui.dialog.find_child("Back", true, false)
		check(back != null, "page %s opens" % tab)
		back.pressed.emit()
		await process_frame
		check(ui.dialog.find_child("GoTasks", true, false) != null, "and leads back to the camp")
	# The seat of the leader: the sancak above, the governors at the door in one line each.
	al._local()["applicants"] = []
	for i in 6:
		al._local()["applicants"].append({"id": "ai:Kapı %d" % i, "name": "Kapı %d" % i, "message": "Paşam, ittifakınıza katılmak isterim.", "at": gs.now()})
	ui.dialog.open_alliance("yonet")
	for i in 3:
		await process_frame
	var knocks: Control = ui.dialog.find_child("Knocks", true, false)
	check(ui.dialog.find_child("Powers", true, false).global_position.y < knocks.global_position.y, "the sancak stands above the letters")
	check(knocks.find_children("Application_*", "", true, false).size() == 4 and knocks.size.y < 420.0, "four short lines (%d)" % knocks.size.y)
	knocks.find_child("AllKnocks", true, false).pressed.emit()
	await process_frame
	check(ui.dialog.find_children("Application_*", "", true, false).size() == 6, "the rest on demand")
	ui.dialog.find_child("Application_ai_Kapı_0", true, false).find_child("Reject", true, false).pressed.emit()
	for i in 3:
		await process_frame
	check(al.mine()["applications"].size() == 5, "a letter is turned down")
	al._local()["applicants"] = []
	gs.talk.agree()
	ui.dialog.open_alliance("sohbet")
	await process_frame
	var edit: LineEdit = ui.chat.find_child("ChatEdit", true, false)
	check(edit != null, "the chat has a box")
	if edit:
		edit.text = "Kervanlar yola çıktı"
		ui.chat.find_child("ChatSend", true, false).emit_signal("pressed")
		await process_frame
		await process_frame
		check(al.mine()["chat"].any(func(c): return c["text"] == "Kervanlar yola çıktı"), "the chat box sends")

	# Alliances write to a ruler who has none.
	gs.new_game()
	gs.plots["slot_06"] = {"building": "kervansaray", "level": 1}
	al._local_tick()
	check(al.invites.got().is_empty(), "no call at once")
	gs.clock_offset += 1000.0
	al._local_tick()
	check(al.invites.got().size() == 1, "an alliance calls")
	var called: String = al.invites.got()[0]["alliance"]
	check(await al.invites.answer(called, true) == "" and al.mine()["id"] == called and al.invites.got().is_empty(), "the call is accepted")

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_alliance.json"))
	print("FAILURES: %d" % errors)
	quit(1 if errors > 0 else 0)

func check(cond: bool, what: String) -> void:
	if not cond:
		errors += 1
		print("FAIL: " + what)
