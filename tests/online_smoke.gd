extends SceneTree
## Online play against an in-memory stand-in for Supabase: two players join,
## meet on one island, see each other's cities, sync saves and race for a spot.
## The real SQL is tested separately (tests/sql/online_test.sql).

var errors := 0

## Just enough of Supabase's auth and REST API for the client, with the same rules as the SQL.
class FakeSupabase:
	var users := {}        # token -> user id
	var banners := {}
	var held := {}
	var port := {}
	var armas := {}        # user id -> picture, approved
	var profiles := {}     # user id -> name
	var cities := {}       # "island:spot" -> row
	var saves := {}        # user id -> data
	var spots: Array = []  # [island, spot] in rank order
	var next_user := 1
	var calls := 0

	func _init(world: Dictionary) -> void:
		for island in world["islands"]:
			var taken := {}
			for n in island.get("neighbors", []):
				taken[n["spot"]] = true
			for s in world["spot_layout"]:
				if not taken.has(s["id"]):
					spots.append([island["id"], s["id"]])

	## Everything goes through JSON, as on the real way: numbers come out as 1.0.
	func handle(method: String, path: String, body: Variant, headers: PackedStringArray) -> Dictionary:
		var r := _answer(method, path, JSON.parse_string(JSON.stringify(body)) if body != null else null, headers)
		return {"code": r["code"], "data": JSON.parse_string(JSON.stringify(r["data"])) if r["data"] != null else null}

	func _answer(method: String, path: String, body: Variant, headers: PackedStringArray) -> Dictionary:
		calls += 1
		var uid := ""
		for h in headers:
			if h.begins_with("Authorization: Bearer "):
				uid = users.get(h.trim_prefix("Authorization: Bearer "), "")
		if path == "/auth/v1/signup":
			var id := "user-%d" % next_user
			next_user += 1
			users["tok-" + id] = id
			return {"code": 200, "data": {"access_token": "tok-" + id, "refresh_token": "ref-" + id, "expires_in": 3600, "user": {"id": id}}}
		if path.begins_with("/auth/v1/token"):
			var id: String = String(body["refresh_token"]).trim_prefix("ref-")
			users["tok-" + id] = id
			return {"code": 200, "data": {"access_token": "tok-" + id, "refresh_token": "ref-" + id, "expires_in": 3600, "user": {"id": id}}}
		if uid == "":
			return {"code": 401, "data": {"message": "JWT"}}
		if path == "/rest/v1/rpc/join_world":
			for key in cities:
				if cities[key]["user_id"] == uid and cities[key]["is_capital"]:
					return {"code": 200, "data": [{"island_id": cities[key]["island_id"], "spot": cities[key]["spot"]}]}
			profiles[uid] = body["player_name"]
			var best: Array = []
			var best_count := -1
			for s in spots:
				if cities.has("%s:%s" % s):
					continue
				var count := cities.values().filter(func(c): return c["island_id"] == s[0]).size()
				if count > best_count:
					best = s
					best_count = count
			cities["%s:%s" % best] = {"island_id": best[0], "spot": best[1], "user_id": uid, "city_id": "city_1", "name": "Payitaht", "level": 1, "is_capital": true}
			return {"code": 200, "data": [{"island_id": best[0], "spot": best[1]}]}
		if path == "/rest/v1/rpc/claim_spot":
			var key := "%s:%s" % [body["p_island"], body["p_spot"]]
			if cities.has(key):
				return {"code": 200, "data": false}
			cities[key] = {"island_id": body["p_island"], "spot": body["p_spot"], "user_id": uid, "city_id": body["p_city_id"], "name": body["p_name"], "level": 1, "is_capital": false}
			return {"code": 200, "data": true}
		if path == "/rest/v1/rpc/keep_cities":
			if not cities.values().any(func(c): return c["user_id"] == uid):
				return {"code": 204, "data": null}
			var ids: Array = body["p_cities"].map(func(c): return c["city_id"])
			for key in cities.keys():
				if cities[key]["user_id"] == uid and not cities[key]["city_id"] in ids:
					cities.erase(key)
			for c in body["p_cities"]:
				var key := "%s:%s" % [c["island"], c["spot"]]
				if not cities.has(key) and not cities.values().any(func(x): return x["user_id"] == uid and x["city_id"] == c["city_id"]):
					cities[key] = {"island_id": c["island"], "spot": c["spot"], "user_id": uid, "city_id": c["city_id"], "name": c["name"], "level": 1, "is_capital": false}
			for c in cities.values():
				if c["user_id"] == uid:
					c["is_capital"] = c["city_id"] == body["p_capital"]
			return {"code": 204, "data": null}
		if path == "/rest/v1/rpc/report_cities":
			for c in body["p_cities"]:
				for key in cities:
					if cities[key]["user_id"] == uid and cities[key]["city_id"] == c["city_id"]:
						cities[key]["name"] = c["name"]
						cities[key]["level"] = int(c["level"])
			return {"code": 204, "data": null}
		if path == "/rest/v1/rpc/set_player_name":
			for id in profiles:
				if id != uid and profiles[id].to_lower() == body["p_name"].to_lower():
					return {"code": 200, "data": "taken"}
			profiles[uid] = body["p_name"]
			return {"code": 200, "data": "ok"}
		if path == "/rest/v1/rpc/set_banner":
			banners[uid] = [body["p_flag"], body["p_emblem"]]
			return {"code": 204, "data": null}
		if path == "/rest/v1/rpc/set_own_arma":
			armas[uid] = body["p_picture"]
			return {"code": 204, "data": null}
		if path == "/rest/v1/rpc/own_armas":
			var found := []
			for id in armas:
				if profiles[id] in body["p_names"] and armas[id] != "":
					found.append({"name": profiles[id], "picture": armas[id]})
			return {"code": 200, "data": found}
		if path.begins_with("/rest/v1/saves"):
			if method == "POST":
				if body["user_id"] != uid:
					return {"code": 403, "data": {"message": "row level security"}}
				saves[uid] = body["data"]
				return {"code": 201, "data": null}
			return {"code": 200, "data": [{"data": saves[uid]}] if saves.has(uid) else []}
		if path.begins_with("/rest/v1/cities"):
			var island := path.get_slice("island_id=eq.", 1)
			var rows: Array = []
			for key in cities:
				var c: Dictionary = cities[key]
				if c["island_id"] == island:
					rows.append({"spot": c["spot"], "name": c["name"], "level": c["level"], "user_id": c["user_id"], "profiles": {"name": profiles.get(c["user_id"], ""),
						"flag": banners.get(c["user_id"], [0])[0], "emblem": banners.get(c["user_id"], [0, "hilal"])[1]}})
					if held.has(key):
						rows[-1]["held_until"] = "2099-01-01T00:00:00+00:00"
						rows[-1]["holder"] = {"name": profiles[held[key]], "flag": banners[held[key]][0], "emblem": banners[held[key]][1]}
					if port.has(key):
						rows[-1]["port_until"] = "2099-01-01T00:00:00+00:00"
						rows[-1]["port"] = {"name": profiles[port[key]], "flag": 1, "emblem": "nar"}
			return {"code": 200, "data": rows}
		return {"code": 404, "data": {"message": path}}

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(873, 393)
	var gs: Node = root.get_node("GameState")
	var online: Node = root.get_node("Online")
	var gd: Node = root.get_node("GameData")
	check(not online.enabled() and online.status == online.Status.OFFLINE, "offline without a project URL")
	var server := FakeSupabase.new(gd.world)
	gs.save_path = "user://test_online_a.json"
	gs.clock_offset = 0.0
	gs.new_game()

	# Player A.
	online.configure("https://test.supabase.co/", "anon")
	online.session_path = "user://test_online_a_session.json"
	online.forget_session()
	online.transport = server.handle
	check(await online.connect_and_sync(), "A connects: " + online.last_error)
	check(online.is_online() and online.user_id == "user-1", "A signed in anonymously")
	var home_a := [gs.cities[0]["island"], gs.cities[0]["spot"]]
	check(home_a == ["zeytinli", "spot_01"], "A gets the first free spot of the first island (%s)" % [home_a])
	check(gs.city_sites() == ["kereste", "mermer"], "capital uses its new island")
	check(server.saves.has("user-1"), "A's save uploaded")

	# The server is down for a while: the account waits, no new one is made.
	online.access_token = ""
	online.transport = func(_m, _p, _b, _h): return {"code": 503, "data": null}
	check(not await online.connect_and_sync(), "no connection while the server is down")
	online.transport = server.handle
	check(await online.connect_and_sync() and online.user_id == "user-1" and server.next_user == 2, "A comes back to the same account")

	# Player B: a second phone with its own game.
	var gs_b: Node = load("res://scripts/core/game_state.gd").new()
	gs_b.save_path = "user://test_online_b.json"
	gs_b.delete_save()
	root.add_child(gs_b)
	gs_b.new_game()
	var online_b: Node = load("res://scripts/net/online.gd").new()
	online_b.session_path = "user://test_online_b_session.json"
	online_b.game_state = gs_b
	root.add_child(online_b)
	online_b.configure("https://test.supabase.co", "anon")
	online_b.forget_session()
	online_b.transport = server.handle
	check(await online_b.connect_and_sync(), "B connects")
	check(gs_b.cities[0]["island"] == "zeytinli" and gs_b.cities[0]["spot"] != home_a[1], "B lands next to A")

	# They see each other.
	await online.fetch_island("zeytinli", true)
	var seen: Dictionary = online.remote_city("zeytinli", gs_b.cities[0]["spot"])
	check(seen.get("owner", "") == online_b.player_name, "A sees B's city and name")
	check(online.remote_city("zeytinli", home_a[1]).is_empty(), "own city is not remote")
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var island: Node2D = game.get_node("IslandMap")
	var hud: Control = game.get_node("UI/UiHud")
	island.show_island("zeytinli")
	await process_frame
	check(island.element(gs_b.cities[0]["spot"]).get("kind", "") == "remote", "B's city drawn on A's island")
	check(island.element(home_a[1]).get("kind", "") == "player", "A's city drawn as own")
	hud.view_btn.emit_signal("pressed")
	await process_frame
	island.show_island("zeytinli")
	var camera: Camera2D = game.get_node("Camera2D")
	camera.position = island.element(gs_b.cities[0]["spot"])["pos"]
	camera.force_update_scroll()
	await process_frame
	hud.show_island_info(island.element(gs_b.cities[0]["spot"]))
	check(hud.city_sheet.visible and hud.city_sheet.meta_label.text.begins_with(online_b.player_name), "remote city card")
	check(hud.online_btn.visible and hud.online_btn.text.contains("Çevrimiçi"), "online badge")
	if "--capture" in OS.get_cmdline_user_args():
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/Payitaht-Asama7-Oyuncular.png")
	check(gs.check_colony("zeytinli", gs_b.cities[0]["spot"]) == gs.Mission.SPOT_TAKEN, "cannot settle on a player")

	# The name each chose for himself; the second one with the same name is told so.
	gs.profile["intro"] = true
	gs_b.profile["intro"] = true
	gs.set_player_name("Kara Murat")
	await process_frame
	check(server.profiles["user-1"] == "Kara Murat" and online.player_name == "Kara Murat", "the chosen name reaches the server")
	var was: String = online_b.player_name
	var letters: int = gs_b.reports.size()
	gs_b.set_player_name("kara murat")
	await process_frame
	await online_b.push_state()
	check(server.profiles[online_b.user_id] == was and online_b.player_name == was, "a name in use is not taken twice")
	check(gs_b.reports.size() == letters + 1, "and he is told once")
	gs_b.set_player_name("Bora Bey")
	await process_frame
	check(online_b.player_name == "Bora Bey", "the next choice goes through")

	# Names and sizes reach the map.
	gs_b.cities[0]["name"] = "Bora Kalesi"
	gs_b.cities[0]["plots"]["slot_01"]["level"] = 5
	gs_b.set_flag(3)
	gs_b.set_emblem("lale")
	await online_b.push_state()
	await online.fetch_island("zeytinli", true)
	seen = online.remote_city("zeytinli", gs_b.cities[0]["spot"])
	check(seen["name"] == "Bora Kalesi" and seen["level"] == 5, "renamed and grown city on the map")
	server.held["zeytinli:%s" % gs.cities[0]["spot"]] = online_b.user_id
	await online.fetch_island("zeytinli", true)
	check(gs.holder_of(0) == seen["owner"] and gs.city_banner() == gs.banner_of(seen["owner"]), "the occupier's sancak flies over a held city")
	server.held.clear()
	await online.fetch_island("zeytinli", true)
	check(gs.holder_of(0) == "" and gs.city_banner() == gs.my_banner(), "my own sancak is back when he leaves")
	check(gs.banner_of(seen["owner"]) == {"color": Color(gs.FLAG_COLORS[3]), "emblem": "lale"}, "the other player's sancak is seen")
	server.port["zeytinli:%s" % gs.cities[0]["spot"]] = online_b.user_id
	await online.fetch_island("zeytinli", true)
	check(gs.siege.port_shut(0) and gs.holder_of(0) == "", "a player's galleys shut the port, not the city")
	server.port.clear()
	await online.fetch_island("zeytinli", true)
	check(not gs.siege.port_shut(0), "and sail away")
	# Pictures of their own: locked, then sent and seen.
	gs.profile["berat_until"] = int(gs.now()) + 100000
	var drawn := Image.create(64, 64, false, Image.FORMAT_RGB8)
	drawn.fill(Color.BLUE)
	check(gs.set_own_arma(drawn.save_png_to_buffer()) == "", "a picture on my sancak")
	await online.push_state()
	check(server.armas.is_empty(), "it stays on the phone while the feature is locked")
	var social: Node = root.get_node("Social")
	social.force_build = true
	social.server_state["own_arma"] = true
	await online.push_state()
	check(server.armas.has("user-1"), "sent once it is open")
	server.armas[online_b.user_id] = server.armas["user-1"]
	await online.fetch_island("zeytinli", true)
	check(gs.banner_of(seen["owner"])["emblem"] == "ozel:" + seen["owner"], "another ruler's own picture is seen")
	check(load("res://scripts/sancak.gd").arma("ozel:" + seen["owner"]).get_width() == 128, "and drawn")
	gs.drop_own_arma()
	await online.push_state()
	check(server.armas["user-1"] == "", "taken down again")
	social.force_build = false
	social.server_state.clear()

	# Racing for a colony spot.
	var free := ""
	for s in server.spots:
		if s[0] == "ada_03" and not server.cities.has("%s:%s" % s):
			free = s[1]
			break
	check(await online_b.claim_spot("ada_03", free, gs_b.reserve_city_id(), "B Sancağı"), "B claims a spot")
	check(not await online.claim_spot("ada_03", free, gs.reserve_city_id(), "A Sancağı"), "A loses the race")

	# A claim whose settlers never sailed gives its spot back with the next save.
	online_b.claim_done()
	await online_b.push_state()
	check(not server.cities.has("ada_03:" + free), "an unused claim is given back")
	# A sancak founded and made the capital: the map follows, and a new connection keeps it there.
	var second: Dictionary = gs._make_city("Yeni Payitaht", "ada_03", free)
	second["plots"]["slot_05"] = {"building": "sancakbeyi_konagi", "level": 1}
	gs.cities.append(second)
	await online.push_state()
	check(server.cities["ada_03:" + free]["user_id"] == "user-1", "a sancak founded away from the server gets its spot")
	gs.switch_city(1)
	gs.resources["akce"] = 20000.0
	check(gs.settle.take_seat() == "" and gs.cities[0]["name"] == "Yeni Payitaht", "a new capital: " + gs.settle.check_seat())
	check(await online.connect_and_sync() and gs.cities[0]["spot"] == free and gs.cities[1]["spot"] == home_a[1], "every city stays where it is")
	check(server.cities["ada_03:" + free]["is_capital"] and server.cities.values().filter(func(c): return c["user_id"] == "user-1" and c["is_capital"]).size() == 1, "one capital on the map")
	# And back, the old way round; then the sancak is left.
	gs.switch_city(1)
	gs.plots["slot_05"] = {"building": "sancakbeyi_konagi", "level": 1}
	gs.resources["akce"] = 20000.0
	check(gs.settle.take_seat() == "" and gs.realm.abandon(1) == "", "moved back, and the sancak left")
	await online.push_state()
	check(not server.cities.has("ada_03:" + free), "its spot is free for others")

	# Cloud save: A's progress comes back on a new phone.
	gs.quest_step = 3
	gs.resources["kereste"] = 777.0
	await online.push_state()
	gs.new_game()
	online.access_token = ""
	check(await online.connect_and_sync(), "A reconnects on a fresh install")
	check(gs.quest_step == 3 and gs.amount("kereste") >= 777, "cloud save restored (%d, %d)" % [gs.quest_step, gs.amount("kereste")])
	check(gs.cities[0]["spot"] == home_a[1], "same home after restore")
	check(server.cities.values().filter(func(c): return c["user_id"] == "user-1" and c["is_capital"]).size() == 1, "no second capital")

	# The cloud save cannot be read: nothing is sent over it, whatever the reason.
	for answer in [{"code": 503, "data": null}, {"code": 0, "data": null}, {"code": 200, "data": {}}, {"code": 200, "data": [{"data": {"version": 999}}]}]:
		var kept: Dictionary = server.saves["user-1"].duplicate(true)
		gs.new_game()
		online.access_token = ""
		online.transport = func(m, p, b, h): return answer if m == "GET" and p.begins_with("/rest/v1/saves") else server.handle(m, p, b, h)
		check(not await online.connect_and_sync() and online.status == online.Status.ERROR, "no connection without the cloud save: %s" % [answer])
		check(server.saves["user-1"] == kept, "and it is left alone")
	online.transport = server.handle
	online._process(online.RETRY_LONGEST + 1.0)   # it tries again by itself
	await process_frame
	check(online.is_online() and gs.quest_step == 3 and gs.amount("kereste") >= 777, "then it comes back whole")
	# Another phone played on: its game wins although this one was opened later.
	var other: Dictionary = server.saves["user-1"].duplicate(true)
	other["mark"] = "other"
	other["quest_step"] = 9
	other["quest"] = gd.quests[9]["id"]
	other["last_tick"] = float(other["last_tick"]) - 1000.0
	server.saves["user-1"] = other
	check(await online.connect_and_sync() and gs.quest_step == 9, "the game that has come further goes on")
	gs.quest_step = 10
	await online.push_state()
	server.saves["user-1"]["quest_step"] = 99   # the same mark: nobody else has played
	check(await online.connect_and_sync() and gs.quest_step == 10, "this phone's own upload does not come back over it")
	gs.quest_step = 3
	await online.push_state()

	# Deleting the account: only when the server really did it.
	online.transport = func(_m, _p, _b, _h): return {"code": 503, "data": null}
	check(not await online.delete_account() and online.refresh_token != "", "no server: the account stays")
	var asked := []
	online.transport = func(m, p, b, h):
		if p.ends_with("/delete_account"):
			asked.append(h)
			return {"code": 204, "data": null}
		return server.handle(m, p, b, h)
	check(await online.delete_account() and asked.size() == 1, "the account goes")
	check(online.refresh_token == "" and not FileAccess.file_exists(online.session_path), "the phone forgets it")
	check(online.status == online.Status.OFFLINE, "and is offline")

	# Bad session falls back to a fresh sign-in error, not a crash.
	var dead := func(_m, _p, _b, _h): return {"code": 0, "data": null}
	online.transport = dead
	online.access_token = ""
	online.refresh_token = ""
	check(not await online.connect_and_sync() and online.status == online.Status.ERROR, "no network: error status")
	check(online.last_error != "", "error explained")

	online.forget_session()
	online_b.forget_session()
	online.configure("", "")
	online.transport = online._http
	gs.delete_save()
	gs_b.delete_save()
	print("Online: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
