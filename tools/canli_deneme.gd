extends SceneTree
## Two made-up players on the real server: sign-in, one map, names, cloud save, alliance, and those social
## features which are open there. Both accounts are deleted at the end.
##   godot --headless --path . -s tools/canli_deneme.gd
## Behind a proxy that signs with its own certificate: HTTPS_PROXY and SSL_CERT_FILE are used.

const Client := preload("res://scripts/net/online.gd")
var errors := 0
var tls: TLSOptions
var proxy: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_test")

func check(ok: bool, what: Variant) -> void:
	print(("  ok   " if ok else "  HATA ") + str(what))
	if not ok:
		errors += 1

func _wire(o: Node) -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/online.json"))
	o.configure(cfg["url"], cfg["anon_key"])
	o.transport = func(m, p, b, h): return await _http(o, m, p, b, h)

func _http(o: Node, method: String, path: String, body: Variant, headers: PackedStringArray) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 15.0
	root.add_child(http)
	if tls:
		http.set_tls_options(tls)
	if proxy.size() == 2:
		http.set_https_proxy(proxy[0], int(proxy[1]))
	http.request(o.url + path, headers, HTTPClient.METHOD_POST if method == "POST" else HTTPClient.METHOD_GET, "" if body == null else JSON.stringify(body))
	var res: Array = await http.request_completed
	http.queue_free()
	var text: String = (res[3] as PackedByteArray).get_string_from_utf8()
	if int(res[1]) >= 300 or int(res[1]) == 0:
		print("       %s %s -> %d (%d) %s" % [method, path.left(60), res[1], res[0], text.left(200)])
	return {"code": int(res[1]), "data": JSON.parse_string(text) if text != "" else null}

func _test() -> void:
	var ca := OS.get_environment("SSL_CERT_FILE")
	if ca != "":
		var cert := X509Certificate.new()
		cert.load(ca)
		tls = TLSOptions.client(cert)
	proxy = OS.get_environment("HTTPS_PROXY").trim_prefix("http://").trim_suffix("/").split(":", false)
	var gs: Node = root.get_node("GameState")
	var a: Node = root.get_node("Online")
	var social: Node = root.get_node("Social")
	var alliance: Node = root.get_node("Alliance")
	var tail := str(randi() % 90000 + 10000)
	gs.save_path = "user://canli_a.json"
	gs.new_game()
	gs.profile["intro"] = true
	gs.profile["name"] = "Deneme Ali " + tail
	a.session_path = "user://canli_a_session.json"
	_wire(a)
	print("Giriş ve harita")
	check(await a.connect_and_sync(), "A girdi " + a.last_error)
	var gs_b: Node = load("res://scripts/core/game_state.gd").new()
	gs_b.save_path = "user://canli_b.json"
	root.add_child(gs_b)
	gs_b.new_game()
	gs_b.profile["intro"] = true
	gs_b.profile["name"] = "Deneme Bora " + tail
	var b: Node = Client.new()
	b.session_path = "user://canli_b_session.json"
	b.game_state = gs_b
	root.add_child(b)
	_wire(b)
	check(await b.connect_and_sync(), "B girdi " + b.last_error)
	check(a.user_id != b.user_id, "iki ayrı hesap")
	check(a.player_name == gs.profile["name"] and b.player_name == gs_b.profile["name"], "seçilen adlar: %s, %s" % [a.player_name, b.player_name])
	var isle: String = gs.cities[0]["island"]
	check(isle == gs_b.cities[0]["island"] and gs.cities[0]["spot"] != gs_b.cities[0]["spot"], "aynı ada (%s), ayrı yerler" % isle)
	gs_b.set_flag(3)
	gs_b.cities[0]["name"] = "Borakent"
	gs_b.cities[0]["plots"]["slot_01"]["level"] = 4
	await b.push_state()
	await a.fetch_island(isle, true)
	var seen: Dictionary = a.remote_city(isle, gs_b.cities[0]["spot"])
	check(seen.get("name") == "Borakent" and seen.get("level") == 4 and seen.get("owner") == b.player_name, "A, B'nin şehrini görüyor: %s" % seen)
	check(a.banner_of(b.player_name).slice(0, 1) == [3], "ve sancağını")

	print("Kayıt")
	gs.quest_step = 3
	gs.resources["kereste"] = 777.0
	check(await a.push_state(), "kayıt gitti")
	gs.new_game()
	a.access_token = ""
	check(await a.connect_and_sync() and gs.quest_step == 3 and gs.amount("kereste") >= 777, "telefon sıfırlandı, kayıt geri geldi")
	var r: Dictionary = await b._request("GET", "/rest/v1/saves?select=user_id", null)
	check(r["data"] is Array and r["data"].size() == 1, "B yalnız kendi kaydını okuyor")
	r = await b._request("GET", "/rest/v1/mail?select=id", null)
	check(r["code"] == 200 and r["data"] is Array and r["data"].is_empty(), "başkasının mektubu görünmüyor")

	print("İttifak")
	r = await a.call_rpc("alliance_create", {"p_tag": "D" + tail.left(3), "p_name": "Deneme " + tail, "p_about": "", "p_open": true})
	check(r["code"] < 300, "A kurdu")
	await alliance.refresh()
	var id := String(alliance.mine().get("id", "0"))
	r = await b.call_rpc("alliance_join", {"p_alliance": int(id)})
	check(r["code"] < 300, "B katıldı")
	r = await b.call_rpc("alliance_post", {"p_body": "Selam ağalar"})
	check(r["code"] < 300, "B yazdı")
	await alliance.refresh()
	var ours: Dictionary = alliance.mine()
	check(ours.get("members", []).size() == 2, "iki üye")
	check(ours.get("chat", []).any(func(c): return c["text"] == "Selam ağalar" and c["name"] == b.player_name), "A mesajı okuyor")
	r = await a.call_rpc("alliance_tasks_state", {"p_week": int(Time.get_unix_time_from_system() / 604800.0)})
	check(r["code"] < 300, "alliance_tasks_state")
	for fn in ["alliance_limits", "fort_state", "fort_season_state", "hearth_state", "hearth_all", "wallet_state", "my_standing", "ferman_state"]:
		r = await a.call_rpc(fn, {})
		check(r["code"] < 300, fn)

	print("Topluluk")
	social.force_build = true
	await social.refresh_features()
	for f in ["mail", "chat", "square", "rankings", "market", "island", "pacts", "pvp"]:
		if not social.is_open(f):
			print("  --   %s kapalı" % f)
	if social.is_open("mail"):
		check(await social.mail_send(b.player_name, "Selam", "Komşu olduk.") == "", "mektup gitti")
		r = await b._request("GET", "/rest/v1/mail?select=subject,body", null)
		check(r["data"] is Array and r["data"].size() == 1 and r["data"][0]["body"] == "Komşu olduk.", "B okudu")
	if social.is_open("chat"):
		check(await social.chat_post("genel", "Merhaba dünya") == "", "sohbete yazdı")
		r = await b._request("GET", "/rest/v1/chat_messages?select=name,body&channel=eq.genel", null)
		check(r["data"] is Array and r["data"].any(func(x): return x["body"] == "Merhaba dünya"), "B sohbeti görüyor")
		check((await social.chat_lines("genel")).size() >= 1, "A da")
	if social.is_open("square"):
		check(await social.square_open(isle, "genel", "Deneme konusu", "Kimler var?") == "", "meydanda konu")
		check((await social.square_topics(isle)).size() >= 1, "konu görünüyor")
	if social.is_open("rankings"):
		check(await social.report_score() == "", "puan gitti")
		check((await social.rankings()).size() >= 1, "sıralama")
	if social.is_open("market"):
		gs.resources["kereste"] = 5000.0
		check(await social.market_post("kereste", 200, "mermer", 200) == "", "tezgâha mal")
		r = await b.call_rpc("market_list", {})
		check(r["data"] is Array and r["data"].size() >= 1, "B teklifi görüyor")
		if r["data"] is Array and not r["data"].is_empty():
			check((await b.call_rpc("market_take", {"p_id": int(r["data"][0]["id"])}))["code"] < 300, "B aldı")
			check((await b.call_rpc("deliveries_claim", {}))["data"].size() == 1, "malı eline geçti")
	if social.is_open("island"):
		check(await social.island_donate("kereste", 50) == "", "ocağa bağış")
	if social.is_open("pvp"):
		var closed: String = await social.pvp_attack(isle, gs_b.cities[0]["spot"], "yagma", {"yeniceri": 10}, 60)
		check(closed != "", "yeni oyuncu ve aynı ittifak korunuyor: " + closed)

	print("Temizlik")
	check(await b.delete_account(), "B silindi")
	check(await a.delete_account(), "A silindi")
	gs.delete_save()
	gs_b.delete_save()
	print("Canlı deneme: %d hata" % errors)
	quit(1 if errors > 0 else 0)
