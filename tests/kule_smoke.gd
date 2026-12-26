extends SceneTree
## The towers inside the wall: sites free of buildings, the price that multiplies, the save, the battle, the page.

var Kule: GDScript
var Akin: GDScript
var View: GDScript
var fails := 0
var gd: Node

func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		push_error("FAIL: " + what)
		print("FAIL: " + what)

func _init() -> void:
	_test.call_deferred()

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gd = root.get_node("GameData")
	Kule = load("res://scripts/core/kule.gd")
	Akin = load("res://scripts/core/akin.gd")
	View = load("res://scripts/town_view.gd")
	gs.save_path = "user://kule_smoke.json"
	gs.new_game()
	var t: RefCounted = gs.towers
	# No site lies on a plot, and what a computer's town has stands on the same sites.
	for i in Kule.sites().size():
		for p in gd.plots:
			var off: Vector2 = (Kule.site(i) - p["pos"]).abs()
			var big := float(p.get("size", 1.0))
			check(off.x / (132.0 * big + 24.0) + off.y / (76.0 * big + 14.0) >= 1.0, "site %d is clear of %s" % [i, p["id"]])
		for j in i:
			check(Kule.site(i).distance_to(Kule.site(j)) > 120.0, "sites %d and %d lie apart" % [i, j])
	check(Kule.given(20).size() == Akin.works_of(20).size() and Akin.works_of(20).size() == 10, "every tower of a computer's town has a site")
	check(t.count() == 0 and t.room() == 0 and t.check("karakol") != "", "a new town has neither wall nor tower")
	var wall := ""
	for p in gd.plots:
		if p["kind"] == "wall":
			wall = p["id"]
	gs.plots[wall] = {"building": "surlar", "level": 6}
	check(t.room() == 3 and t.next_room() == 7 and t.check("tabya") != "", "a wall of level 6 shelters three, no battery yet")
	gs.plots[wall]["level"] = 20
	check(t.room() == 10 and t.next_room() == 0, "the greatest wall shelters ten")
	gs.plots[gs.plot_with("divan")]["level"] = 20
	# Ten towers, each dearer and slower than the last.
	var was := 0
	var slow := 0
	for n in 10:
		for res in gs.resources:
			gs.resources[res] = 1.0e9
		var kind := "tabya" if n % 3 == 2 else "karakol"
		var price: Dictionary = t.cost("karakol")
		check(int(price["kereste"]) >= was * 1.6 and t.seconds("karakol") > slow * 1.7, "tower %d costs much more" % (n + 1))
		was = int(price["kereste"])
		slow = t.seconds("karakol")
		var before: float = gs.resources["mermer"]
		var asks := int(t.cost(kind)["mermer"])
		check(t.build(kind, n) == "" and before - float(gs.resources["mermer"]) == asks, "tower %d is paid" % (n + 1))
		check(t.build(kind, 15) != "" and not n in t.free_sites(), "one at a time")
		check(t.list().size() == n, "it does not stand yet")
		gs.clock_offset += t.seconds_left() + 1
		gs.advance()
		check(t.list().size() == n + 1 and t.job().is_empty(), "tower %d stands" % (n + 1))
	print("onuncu kule: ", was, " kereste, ", slow / 3600, " saat")
	check(t.check("karakol") != "" and t.cost("karakol")["kereste"] > 0, "no room for an eleventh")
	check(not t.keeps("karakol", 0).is_empty() or gs.level_of("slot_10") == 0, "a tower knows whom it keeps")
	# The battle takes them from here.
	var home: Dictionary = View.for_home(gs.current)
	check(home["works"].size() == 10 and Akin.posts_of(home).size() == 10, "the battle has the towers of the ruler")
	check(Akin.posts_of({"wall": 9}).size() == 5, "a computer's town has those of its wall")
	# Moving and razing.
	gs.resources["akce"] = 1.0e6
	check(t.move(0, 12) == "" and t.list().has("12") and not t.list().has("0") and gs.resources["akce"] < 1.0e6, "a tower moves for akçe")
	check(t.move(12, 1) != "", "not onto another")
	var dear: int = t.cost("karakol")["kereste"]
	check(t.raze(12) == "" and t.count() == 9 and t.cost("karakol")["kereste"] < dear, "one less, and the next is cheaper")
	t.build("karakol", 14)
	# The save.
	var kept: Dictionary = t.list().duplicate()
	var data: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	gs.new_game()
	gs.from_dict(data)
	check(gs.towers.list() == kept and gs.towers.job().get("site", "") == "14", "the towers come back from the save")
	# A save from before: the wall's own towers stay the ruler's.
	for c in data["cities"]:
		c.erase("towers")
	gs.from_dict(data)
	check(gs.towers.list() == Kule.given(20), "an old town keeps what its wall had brought")
	data["cities"][0]["towers"] = {"list": {"3": "kale", "99": "karakol", "x": "tabya", "4": "tabya"}, "job": {"site": "4", "kind": "karakol"}}
	gs.from_dict(data)
	check(gs.towers.list() == {"4": "tabya"} and gs.towers.job().is_empty(), "nonsense in a save is left out")
	# The screen: page, sites, a tap.
	root.size = Vector2i(600, 1332)
	var game: Node2D = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 4:
		await process_frame
	for res in gs.resources:
		gs.resources[res] = 1.0e9
	var hud: Control = game.get_node("UI/UiHud")
	hud.dialog.open_towers()
	await process_frame
	var go: Button = hud.dialog.body.find_child("Offer_karakol", true, false).find_child("Build", true, false)
	check(go != null and hud.dialog.body.find_child("Tower_4", true, false) != null, "the page offers and lists")
	go.pressed.emit()
	await process_frame
	check(hud.placing() and hud.place_bar.visible and not hud.dialog.visible, "the town waits for a site")
	check(hud.place_bar.size.y < 110.0, "the bar is one line high, got %d" % hud.place_bar.size.y)
	var works: Node2D = game.city_map.works
	game.camera.position = Kule.site(1)
	game.camera.force_update_scroll()
	await process_frame
	var at: Vector2 = works.get_global_transform_with_canvas() * Kule.site(1)
	check(works.site_at(at) == 1, "the site under the finger")
	game._on_map_tapped(at)
	check(gs.towers.job().get("site", "") == "1" and not hud.placing(), "a tap starts it")
	hud.start_tower("karakol", 4)
	check(hud.go_back() and not hud.placing(), "back gives it up")
	check(works.hit(works.get_global_transform_with_canvas() * (Kule.site(1) - Vector2(0, 40))), "a tower can be tapped")
	print("kule_smoke: ", "OK" if fails == 0 else "%d FAIL" % fails)
	quit(mini(fails, 1))
