extends SceneTree
## The feasts of the year: right days, a present a day, the prize for coming
## often, the effect on the empire and what the town wears.
## Run: godot --headless -s tests/season_smoke.gd

var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)

func frames(n := 4) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(600, 1332)
	var gs: Node = root.get_node("GameState")
	var season: GDScript = load("res://scripts/core/season.gd")
	gs.save_path = "user://season_smoke.json"
	gs.new_game()
	check(gs.season().is_empty(), "tests live on ordinary days")

	# The calendar.
	var on := func(date: String) -> String:
		return season._find(Time.get_unix_time_from_datetime_string(date + "T12:00:00")).get("id", "")
	for pair in [["2026-12-24", "kis"], ["2027-01-09", "kis"], ["2027-01-12", ""], ["2027-03-09", "ramazan"], ["2027-03-20", "nevruz"],
			["2027-05-06", "hidirellez"], ["2027-05-16", "kurban"], ["2027-07-05", "deniz"], ["2027-09-25", "bagbozumu"], ["2030-12-31", "kis"], ["2027-06-10", ""]]:
		check(on.call(pair[0]) == pair[1], "%s: %s" % [pair[0], on.call(pair[0])])
	var late: float = Time.get_unix_time_from_datetime_string("2027-01-02T12:00:00")
	var early: float = Time.get_unix_time_from_datetime_string("2026-12-28T12:00:00")
	check(season._find(late)["key"] == season._find(early)["key"], "one fair, over the new year")
	check(season.next(Time.get_unix_time_from_datetime_string("2027-01-20T12:00:00"))[0]["id"] == "ramazan", "what comes next")
	var names: Dictionary = load("res://scripts/ui/state_page.gd").EFFECTS
	for s in season.list():
		check(s["effects"].keys().all(func(k): return names.has(k)), "%s: effects have names" % s["id"])
		check(s["daily"].keys().all(func(k): return gs.resources.has(k)) and s["prize"].keys().all(func(k): return gs.resources.has(k)), "%s: known goods" % s["id"])

	# Presents, prize, effect.
	var joy: float = gs.happiness()
	season.fixed = "ramazan"
	check(is_equal_approx(gs.happiness(), joy + 30.0), "the people rejoice")
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames()
	var d: Control = game.get_node("UI/UiHud").dialog
	d.open_tasks("festival")
	await frames()
	var gold: int = gs.amount("akce")
	d.body.find_child("SeasonGift", true, false).find_child("Claim", true, false).pressed.emit()
	await frames()
	check(gs.amount("akce") >= gold + 600, "today's present")
	check(gs.claim_season().is_empty(), "one a day")
	check(gs.claim_season_prize().is_empty(), "no prize on the first day")
	for i in 2:
		gs.clock_offset += 86400.0
		check(not gs.claim_season().is_empty(), "day %d" % (i + 2))
	check(gs.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict()))) and gs.season_state()["days"] == 3, "kept in the save")
	var tugra: int = gs.tugra()
	d.open_tasks("festival")
	await frames()
	d.body.find_child("SeasonPrize", true, false).find_child("Claim", true, false).pressed.emit()
	await frames()
	check(gs.tugra() == tugra + 5 and gs.claim_season_prize().is_empty(), "the prize, once")

	# The town dresses, and undresses.
	var night: Node2D = game.city_map.night
	var dye: ShaderMaterial = load("res://scripts/sancak.gd").dye()
	for pair in [["kis", "kar", 1.0], ["nevruz", "cicek", 0.0], ["yok", "", 0.0]]:
		season.fixed = pair[0]
		night._dress()
		await frames()
		check(night._feast_air.kind == pair[1] and float(dye.get_shader_parameter("snow")) == pair[2], "%s dress" % pair[0])
	season.fixed = ""
	gs.delete_save()
	print("season_smoke: %s" % ("PASS" if failures == 0 else "%d failures" % failures))
	quit(failures)
