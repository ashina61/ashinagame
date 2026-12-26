extends SceneTree
## Complaints and the desk of the Muhtesip, tried without a server: the cases, a complaint from the
## chat, the verdicts, the answer to the complainer, the helpers, and the door of a closed account.

var fails := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		push_error("FAIL: " + what)
		print("FAIL: " + what)

func frames(n := 6) -> void:
	for i in n:
		await process_frame

func _init() -> void:
	_test.call_deferred()

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var k: RefCounted = root.get_node("Social").keeper
	gs.save_path = "user://muhtesip_smoke.json"
	gs.new_game()
	root.size = Vector2i(600, 1332)
	var m: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await frames(20)
	var hud: Control = m.ui_hud
	var d: Control = hud.dialog

	# An ordinary player finds no desk.
	d.state.open("menu")
	await frames()
	check(d.body.find_child("Menu_Muhtesip", true, false) == null, "no desk for a player")

	# The desk, and a complaint of our own that falls into its box.
	k.start_trial()
	var me: String = gs.profile["name"]
	var n: int = k.waiting
	gs.talk.agree()
	var line: Dictionary = gs.talk.lines("genel").filter(func(l): return not k.trial["box"].any(func(c): return c["name"] == l["name"]))[-1]
	check(await gs.talk.report(line, "Taciz") == "" and k.waiting == n + 1, "the complaint is in the box")
	check(gs.talk.blocked(line["name"]), "and he is not seen any more")
	d.state.open("menu")
	await frames()
	d.body.find_child("Menu_Muhtesip", true, false).pressed.emit()
	await frames()
	check(d._mode == "muhtesip" and d.body.find_children("Case*", "Button", true, false).size() + d.body.find_children("@*Case*", "Button", true, false).size() >= 1, "the box is open")
	var cases: Array = d.body.find_child("Cases", true, false).get_children()
	check(cases.size() == n + 1, "all the cases lie on it: %d" % cases.size())
	var mine: Array = cases.filter(func(b): return b.get_meta("who") == line["name"])
	check(mine.size() == 1, "ours among them")
	mine[0].pressed.emit()
	await frames()
	check(line["text"] in d.body.find_child("Words", true, false).find_child("Words", true, false).text, "his words are there")
	check(d.body.find_child("Seal", true, false) == null, "nothing to seal yet")
	d.body.find_child("Verdict_sus_24", true, false).pressed.emit()
	await frames()
	var letters: int = gs.reports.size()
	d.body.find_child("Seal", true, false).pressed.emit()
	await frames(10)
	check(k.waiting == n and k.penalties is Callable, "the case is closed")
	check(gs.reports.size() == letters + 1 and "haklı" in gs.reports[0]["text"], "the complainer hears of it")
	gs.talk.block(line["name"], false)
	check(k.hushed(line["name"]) and not gs.talk.lines("genel").any(func(l): return l["name"] == line["name"]), "he is silent for everybody")

	# The other tabs; mercy; helpers.
	for t in ["ceza", "defter", "gorevli"]:
		d.body.find_child("Tab_" + t, true, false).pressed.emit()
		await frames(8)
		check(d.body.find_child({"ceza": "Penalty", "defter": "Book", "gorevli": "Man"}[t], true, false) != null, "the tab " + t)
	d.body.find_child("HelperName", true, false).text = "Selim"
	d.body.find_child("Appoint", true, false).find_child("Do", true, false).pressed.emit()
	await frames(10)
	check(k.trial["men"].size() == 2, "a helper")
	d.body.find_child("Tab_ceza", true, false).pressed.emit()
	await frames(8)
	d.body.find_child("Penalty", true, false).find_child("Do", true, false).pressed.emit()
	await frames(8)
	check(k.trial["penalties"].is_empty() and not k.hushed(line["name"]), "forgiven")
	check(k.trial["book"].size() == 3, "all three are in the book")
	k.rank = "yardimci"
	d.open_muhtesip()
	await frames(8)
	d.body.find_child("Cases", true, false).get_child(0).pressed.emit()
	await frames()
	check(d.body.find_child("Verdict_sus_1", true, false) != null and d.body.find_child("Verdict_yasak_0", true, false) == null, "a helper does not ban")
	d.close()

	# What the server says about the player himself.
	k.trial = {}
	letters = gs.reports.size()
	k.take({"rank": "", "news": [{"kind": "sus", "reason": "Taciz", "until": gs.now() + 7200}], "answers": [{"name": "Kaba", "fault": false}], "silenced": gs.now() + 7200, "banned": false, "banned_until": null, "reason": null, "waiting": 0})
	check(gs.reports.size() == letters + 2 and k.silenced > 0.0 and hud.get_node_or_null("ClosedDoor") == null, "silenced, but he plays on")
	k.take({"rank": "", "news": [{"kind": "ad", "reason": "Uygunsuz ad", "until": null}], "name": "Bey 1234", "banned": true, "banned_until": null, "reason": "Taciz"})
	check(gs.profile["name"] == "Bey 1234" and me != "Bey 1234", "a new name")
	await frames()
	check(hud.get_node_or_null("ClosedDoor") != null and "Taciz" in hud.get_node("ClosedDoor/").find_child("Words", true, false).text, "a closed account stays at the door")
	k.take({"rank": "", "banned": false})
	await frames()
	check(hud.get_node_or_null("ClosedDoor") == null, "and comes in again")

	print("FAILURES: %d" % fails)
	quit(1 if fails > 0 else 0)
