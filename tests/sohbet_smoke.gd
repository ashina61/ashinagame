extends SceneTree
## The general talk offline: lines that come with time, the player's words and their answer, the filter,
## silence and complaint, the save, the sheet and the strip on the screen.

var fails := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		push_error("FAIL: " + what)
		print("FAIL: " + what)

func _init() -> void:
	_test.call_deferred()

## Every text in a data file.
func _texts(x: Variant, out: Array) -> void:
	if x is String:
		out.append(x)
	elif x is Array:
		for y in x:
			_texts(y, out)
	elif x is Dictionary:
		for k in x:
			_texts(x[k], out)

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	var gd: Node = root.get_node("GameData")
	gs.save_path = "user://sohbet_smoke.json"
	gs.new_game()
	var t: RefCounted = gs.talk
	var isl: String = t.island_channel()

	# The filter: foul words in any dress, numbers, links; clean words stay as they are.
	for w in ["siktir", "SİKTİR", "SIKTIR", "s1kt1r", "siiiktir", "s.i.k.t.i.r", "orospu", "Oruspular", "amk", "piç", "Göt!", "o r o s p u"]:
		check(t.clean(w) == "•••", "blotted: %s → %s" % [w, t.clean(w)])
	for w in ["sıkıntı yok", "sık sık", "SIK SIK SIKIŞTI", "sikke", "amca", "4m derinlik, 5g", "götür beni", "ama şu an", "şık", "100 000 akçe", "pisti", "a b c", "24.12.2026 saat 18:30"]:
		check(t.clean(w) == w, "left alone: %s → %s" % [w, t.clean(w)])
	check(not "0532" in t.clean("ara 0532 111 22 33") and not "+90" in t.clean("+90 532 111 22 33").trim_prefix("+"), "no telephone numbers")
	check(not "hile" in t.clean("gel www.hile.com ve hile.net/x"), "no links")
	check(t.clean("bir\niki") == "bir\niki", "a letter keeps its lines")
	var words: Array = []
	for f in DirAccess.get_files_at("res://data"):
		if f.ends_with(".json"):
			var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/" + f))
			if f == "sohbet.json":
				raw.erase("bad")
			_texts(raw, words)
	var wrong := {}
	for s in words:
		for w in s.split(" ", false):
			if t.foul(w):
				wrong[w] = true
	check(wrong.is_empty(), "the game's own words pass: %s" % [wrong.keys()])

	# Offline the governors talk.
	var first: Array = t.lines("genel")
	check(first.size() >= 6, "the world is not silent (%d)" % first.size())
	for c in ["genel", isl]:
		for i in t.lines(c).size():
			var l: Dictionary = t.lines(c)[i]
			check(not "{" in l["text"] and l["name"] != "" and float(l["at"]) <= gs.now(), "a whole line: %s" % l["text"])
			check(i == 0 or float(l["at"]) >= float(t.lines(c)[i - 1]["at"]), "in order")
	check(t.lines(isl).all(func(l): return "ada:" + l["island"] == isl), "neighbours talk on the island")
	check(t.unread("genel") > 0 and not t.last().is_empty(), "unread at first")
	t.seen("genel")
	check(t.unread("genel") == 0, "until they are seen")
	gs.clock_offset += 3600.0
	check(t.unread("genel") > 0, "talk goes on")
	gs.clock_offset += 86400.0 * 90
	var began := Time.get_ticks_msec()
	check(t.lines("genel").size() <= 120 and Time.get_ticks_msec() - began < 100, "a long absence is not a flood")

	# Speaking.
	check(await t.say("genel", "Selam") != "", "first the rules")
	t.agree()
	check(await t.say("genel", "Selam ağalar") == "", "speaks")
	check(t.lines("genel")[-1]["me"] and t.lines("genel")[-1]["text"] == "Selam ağalar", "his words are there")
	check(await t.say("genel", "Bir daha") != "", "not too fast")
	check(await t.say("genel", "   ") == "", "nothing said, nothing sent")
	gs.clock_offset += 30.0
	var answer: Dictionary = t.lines("genel")[-1]
	check(not answer["me"], "somebody answers")
	check(await t.say("ittifak", "Selam") != "", "no alliance, no room")

	# Silence and complaint.
	var who: String = answer["name"]
	check(await t.block(who) == "" and t.lines("genel").all(func(l): return l["name"] != who), "a silenced one is not seen")
	check(await t.block(who, false) == "" and t.lines("genel").any(func(l): return l["name"] == who), "and is seen again")
	check(await t.report(answer, "Taciz") == "" and t.blocked(who), "a complaint silences too")

	# The save.
	t.show_strip(false)
	var n: int = t.lines("genel").size()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(t.data))
	t.read(kept)
	check(t.lines("genel").size() == n and t.blocked(who) and t.data["agreed"] and not t.data["strip"], "all of it is kept")
	t.read({"rooms": {"genel": {"lines": [3, {"x": 1}]}}, "blocked": 5, "seen": []})
	check(t.lines("genel").size() > 0 and t.data["blocked"].is_empty(), "a broken save does no harm")
	t.read(null)
	gs.square = {}
	check(await gs.meydan.start(gs.city["island"], "genel", "Duyuru var", "siktir git") == "", "the square takes it")
	check(gs.meydan.posts(gs.meydan.topics(gs.city["island"]).filter(func(x): return x["me"])[0])[0]["text"] == "••• git", "but not the foul word")

	# The screen.
	root.size = Vector2i(720, 1560)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 12:
		await process_frame
	var hud: Node = main.ui_hud
	if hud.has_node("Tutor"):
		hud.get_node("Tutor").free()
	hud._refresh_chat()
	check(not hud.chat_strip.visible, "a new town is not troubled with it")
	for plot in gs.city["plots"].values():
		if plot["building"] == "divan":
			plot["level"] = 3
	hud._refresh_chat()
	check(hud.chat_strip.visible, "the strip shows the last word")
	check(not hud.quest_chip.visible or not hud.quest_chip.get_global_rect().intersects(hud.chat_strip.get_global_rect()), "the advice stands above it")
	for page in [hud.dialog, hud.build_sheet, hud.city_sheet, hud.chat]:
		check(page.get_index() > hud.chat_strip.get_index(), "%s lies over the strip" % page.name)
	hud.chat_strip.pressed.emit()
	await create_timer(0.4).timeout
	var c: Control = hud.chat
	var view := c.get_viewport_rect()
	check(c.visible and view.grow(1).encloses(c.sheet.get_global_rect()), "the sheet fits the screen %s" % c.sheet.get_global_rect())
	check(c._oath.is_visible_in_tree() and not c.row.is_visible_in_tree(), "the rules first")
	c._oath.find_child("Agree", true, false).pressed.emit()
	check(c.row.is_visible_in_tree(), "then the pen")
	c.edit.text = "Merhaba " + "uzunbirkelime".repeat(12)
	await c.send()
	for i in 6:
		await process_frame
	check(c.edit.text == "", "sent")
	for b in c.list.find_children("Bubble", "", true, false):
		check(b.get_global_rect().end.x <= view.size.x and b.get_global_rect().position.x >= 0.0, "a bubble stays on the screen %s" % b.get_global_rect())
	c.show_who(gs.talk.lines("genel").filter(func(l): return not l["me"])[-1])
	for i in 6:
		await process_frame
	check(view.encloses(c._who.get_global_rect()), "the card fits")
	var to: String = gs.talk.lines("genel").filter(func(l): return not l["me"])[-1]["name"]
	c._who.find_child("Letter", true, false).pressed.emit()
	for i in 6:
		await process_frame
	check(c.visible and gs.talk.partner(c.channel) == to and c.row.is_visible_in_tree(), "a private talk from the open one: %s" % c.channel)
	hud.open_chat("genel")
	await c._silence(gs.talk.lines("genel").filter(func(l): return not l["me"])[-1], "")
	check(c.list.find_child("Blocked", true, false) != null, "the silenced can be found")
	c.show_blocked()
	c._who.find_child("Free", true, false).pressed.emit()
	await process_frame
	check(gs.talk.data["blocked"].is_empty(), "and freed")
	c.go_back()
	check(not c.visible, "back shuts it")
	print("sohbet_smoke: %s" % ("OK" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
