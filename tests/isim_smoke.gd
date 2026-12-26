extends SceneTree
## Names that can be seen and told apart (core/isim.gd): players, towns, alliances; old saves with
## names nobody can read; and words with signs that are not seen (core/sohbet.gd).

const ZW := "\u200b"
const HIDDEN := ["\u200b\u200b\u200b", "\u2800\u2800\u2800", "\u3164\u3164", "\u00ad\u00ad\u00ad", "\u200d\u2060\ufeff", "\u202e\u202e\u202e", "\u00a0\u00a0", "\u0301\u0301", "...", "- -"]
var bad := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL: ", what)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var gs := root.get_node("GameState")
	var al := root.get_node("Alliance")
	var gd := root.get_node("GameData")
	al.force_local = true
	gs.save_path = "user://test_isim.json"
	gs.new_game()
	for x in HIDDEN:
		check(not gs.set_player_name(x) and gs.profile["name"] == "Bey", "a player nobody can read: %s" % x.uri_encode())
		check(not gs.rename_city(0, x), "nor a town: %s" % x.uri_encode())
		check(al.check_name(x + x) != "", "nor an alliance: %s" % x.uri_encode())
	for x in ["Gül" + ZW + "şehir", "Paşa\u202e", "Кemal", "Ali😀", "<b>Ali"]:
		check(not gs.set_player_name(x), "no hidden or foreign signs: %s" % x.uri_encode())
	for x in ["Gülşehir", "ÇĞİÖŞÜ çğıöşü", "Lâle Hâtun", "Ali'nin Yurdu", "Kara-Murat 2.", "Ağa", "José"]:
		check(gs.set_player_name(x) and gs.profile["name"] == x, "a good name: " + x)
	check(gs.set_player_name("Gu\u0308ls\u0327ehir") and gs.profile["name"] == "Gülşehir", "letters written in two pieces become one")
	check(gs.set_player_name("Ali\u2019nin") and gs.profile["name"] == "Ali'nin", "the phone's own apostrophe too")

	# Towns.
	var isl: String = gd.island_ids().filter(func(id): return id != gs.city["island"] and gd.island_kind(id) == "")[0]
	gs.cities.append(gs._make_city("Kumbağ", isl, "spot_10"))
	check(gs.rename_city(0, "Gülşehir"), "the first one")
	for x in ["Gülşehir", "GÜLŞEHİR", "gülşehir", " Gülşehir ", "Gu\u0308ls\u0327ehir", "Gülşehir" + ZW]:
		check(not gs.rename_city(1, x), "no second one: %s" % x.uri_encode())
	check(gs.rename_city(1, "Işık") and not gs.rename_city(0, "IŞIK") and not gs.rename_city(0, "ışık"), "with the letters of Turkish")
	check(gs.rename_city(0, "GÜLŞEHİR") and gs.city["name"] == "GÜLŞEHİR", "its own name may be written anew")

	# Settlers with a name that is taken or cannot be read.
	for x in ["ışık", ZW + ZW + ZW]:
		gs.cities.resize(2)
		gs.settle.land({"island": isl, "spot": "spot_12", "name": x, "cargo": {}, "arrive": gs.now()})
		check(gs.cities.size() == 3 and gs.cities[2]["name"].ends_with("Sancağı"), "they find another: " + gs.cities[2]["name"])

	# An old save heals, and nothing but the names changes.
	var old: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	old["profile"]["name"] = ZW + ZW + ZW
	old["cities"][0]["name"] = "Gül" + ZW + "şehir"
	old["cities"][1]["name"] = "Gülşehir"
	old["cities"][2]["name"] = "\u2800\u2800"
	for turn in 2:
		check(gs.from_dict(old), "it opens")
		var names: Array = gs.cities.map(func(c): return c["name"])
		check(gs.profile["name"] == "Bey" and names[0] == "Gülşehir" and names[1] == "Gülşehir 2" and names[2].length() > 3, "names that can be read: %s" % [names])
		old = JSON.parse_string(JSON.stringify(gs.to_dict()))
	old["profile"]["name"] = "Ali" + ZW
	gs.from_dict(old)
	check(gs.profile["name"] == "Ali", "what can be read of a name stays")

	# Alliances.
	gs.new_game()
	gs.plots["slot_05"] = {"building": "kervansaray", "level": 3}
	var there: String = al._local()["alliances"][0]["name"]
	check(await al.create("YENI", there.to_upper().replace("I", "İ")) != "", "the name of another alliance")
	check(await al.create("YENI", ZW + ZW + ZW + ZW) != "", "or one that cannot be read")
	check(await al.create("YENI", "Yeni Yoldaşlar") == "", "a good one")

	# Words.
	gs.talk.data["agreed"] = true
	var chat: String = "dunya" if not "WORLD" in gs.talk else gs.talk.WORLD
	var lines: int = gs.talk.lines(chat).size()
	await gs.talk.say(chat, ZW + ZW + "\u2800")
	check(gs.talk.lines(chat).size() == lines, "no line without a word in it")
	check(gs.write_letter("Ali Efendi", "Kayalar", "\u2800" + ZW) != "", "no letter either")
	check(gs.talk.clean("si" + ZW + "k" + ZW + "tir") == gs.talk.clean("siktir") and gs.talk.clean("siktir") != "siktir", "hidden signs hide no foul word")
	check(gs.talk.clean("Selamün aleyküm 😀 ağalar") == "Selamün aleyküm 😀 ağalar", "and honest words stay as they are")
	gs.delete_save()
	print("isim_smoke: %d error(s)" % bad)
	quit(1 if bad else 0)
