extends SceneTree
## The trial builds' admin panel: every key does what it says, the player's own game
## comes back afterwards, and the store package leaves the panel out.
var errors := 0
var gs: Node
var main: Node
var panel: Control

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		print("FAIL ", what)

func _initialize() -> void:
	call_deferred("_run")

func frames(n := 3) -> void:
	for i in n:
		await process_frame

func tab(id: String) -> void:
	panel._tabs.get_node("Tab_" + id).pressed.emit()
	await frames(2)

func press(id: String) -> void:
	var b: Button = panel._lines.find_child(id, true, false)
	check(b != null, "key " + id)
	if b:
		b.pressed.emit()

func _run() -> void:
	gs = root.get_node("GameState")
	gs.save_path = "user://test_admin_%d.json" % OS.get_process_id()
	root.size = Vector2i(540, 1200)
	var cheats: GDScript = load("res://scripts/admin/cheats.gd")
	if cheats.kept():
		DirAccess.remove_absolute(cheats.BACKUP)
	gs.new_game()
	gs.profile["intro"] = true
	gs.set_tutor(-1)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(5)
	panel = main.admin
	check(panel != null and panel.button.visible, "the button is on the map")
	panel.button.pressed.emit()
	await frames()
	check(panel.page.visible and root.get_visible_rect().encloses(panel.page.get_global_rect()), "the page fits the screen")
	var wood: float = gs.resources["kereste"]
	press("Goods10")
	check(gs.resources["kereste"] >= wood + 10000.0, "goods")
	check(cheats.kept(), "the player's own game is kept")
	press("Tugra1000")
	check(gs.tugra() >= 1000, "Tuğra")
	press("Berat")
	check(gs.berat_active(), "Berat")
	press("Rank")
	check(gs.vip_rank() == 1, "rank")
	press("NoBerat")
	check(not gs.berat_active(), "Berat off")
	await _time()
	await _town_and_army()
	await _trouble()
	await tab("mal")
	press("Restore")
	check(gs.tugra() >= 1000, "asks before it takes the trials away")
	press("Restore")
	check(gs.tugra() < 1000 and gs.clock_offset == 0.0 and not cheats.kept(), "the own game is back")
	check(absf(gs.resources["kereste"] - wood) < 100.0, "with its goods")
	check(gs.researched.is_empty(), "and its learning")
	main.go_back()
	check(not panel.page.visible, "back closes the panel")
	# A server keeps the game: no tricks there.
	var net: Node = root.get_node("Online")
	net.configure("http://test", "key")
	check(not cheats.allowed(), "not on a server's game")
	net.configure("", "")
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for part in presets.get_sections():
		if presets.get_value(part, "name", "") == "Google Play":
			check("scripts/admin/*" in presets.get_value(part, "exclude_filter"), "not in the store package")
	main.free()
	gs.delete_save()
	print("admin_smoke errors=", errors)
	quit(1 if errors > 0 else 0)

func _time() -> void:
	await tab("zaman")
	var divan: String = gs.plot_with("divan")
	var before: int = gs.level_of(divan)
	gs.begin_upgrade(divan, "divan", gs.now())
	press("Builds")
	check(gs.level_of(divan) == before + 1, "builds end")
	var start: float = gs.last_tick
	press("Hour8")
	check(gs.last_tick >= start + 8 * 3600.0 - 1.0, "eight hours pass")
	gs.daily["last"] = gs.day_key(gs.now())
	press("NewDay")
	check(gs.can_claim_daily(), "a new day's chest")
	press("Feast")

func _town_and_army() -> void:
	await tab("sehir")
	press("Learn")
	check(gs.researched.size() > 60, "all learning")
	press("BuildAll")
	press("Level10")
	await frames(3)
	var empty := 0
	for id in gs.plots:
		if gs.building_of(id) == "":
			empty += 1
		else:
			check(gs.level_of(id) == mini(10, root.get_node("GameData").max_level(gs.building_of(id))), "level of " + id)
	check(empty == 0 or gs.plots.keys().all(func(id): return gs.buildable_on(id).is_empty()), "the town is full")
	press("People")
	await tab("ordu")
	press("Army100")
	check(gs.unit_count("yeniceri") == 100 and gs.unit_count("kadirga") == 20, "an army and a fleet")
	press("yeniceri_10")
	check(gs.unit_count("yeniceri") == 110, "ten more")
	gs.train("azap", 5)
	await tab("zaman")
	press("Training")
	check(gs.unit_count("azap") >= 105 and gs.training().is_empty(), "drills end")

func _trouble() -> void:
	await tab("olay")
	press("Raid3")
	check(gs.incoming_attacks().size() == 1, "an enemy is on the way")
	await tab("zaman")
	var n: int = gs.reports.size()
	press("Trips")
	check(gs.akin_waiting().get("phase", "") == "gate", "he waits before the walls")
	press("Trips")
	check(gs.incoming_attacks().is_empty() and gs.reports.size() == n + 1, "he came and there is a report")
	await tab("olay")
	press("Held")
	press("Port")
	await frames()
	check(gs.siege.occupied() and gs.siege.port_shut(), "town and port are held")
	press("Free")
	check(not gs.siege.occupied() and not gs.siege.port_shut(), "and free again")
	press("Graft")
	check(gs.corruption() > 0.2, "corruption")
	press("Clean")
	check(gs.graft() < 0.01, "and clean")
	for t in ["Raid12", "Occupy", "Blockade"]:
		press(t)
	await tab("zaman")
	press("Trips")
	await frames()
