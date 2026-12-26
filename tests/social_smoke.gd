extends SceneTree
## Social features (mail, chat, rankings, market, island sites, pacts, push,
## accounts, pvp) stay locked: nothing is sent until both the build switch and the
## server switch are on. With both on, calls reach the server and goods move safely.
## The server rules are tested in tests/sql/social_test.sql.

var errors := 0
var calls: Array = []
var answers: Dictionary = {}

func _initialize() -> void:
	call_deferred("_test")

func fake(method: String, path: String, body: Variant, _headers: PackedStringArray) -> Dictionary:
	calls.append([method, path, body])
	for key in answers:
		if path.begins_with(key):
			return answers[key]
	return {"code": 200, "data": null}

func _test() -> void:
	var gs: Node = root.get_node("GameState")
	gs.save_path = "user://test_social.json"
	gs.new_game()
	var online: Node = root.get_node("Online")
	var social: Node = root.get_node("Social")
	online.transport = fake

	# 0. The build has the ready ones; the server decides when they open.
	check(social.features.size() == 12, "twelve features listed")
	var ready: Array = social.features.keys().filter(func(id): return social.built(id))
	check(ready == ["mail", "chat", "square", "rankings", "market", "island", "pacts", "pvp"], "ready in this build: %s" % [ready])
	check(ready.all(func(id): return social.why_closed(id) == social.OFFLINE_TEXT), "but shut without the server")

	# 1. Locked by the build: every feature, nothing is sent.
	for id in social.features:
		social.features[id]["enabled"] = false
	for id in social.features:
		check(not social.built(id) and not social.is_open(id), "%s locked in the build" % id)
	check(social.coming_soon().size() == 12, "all twelve coming soon")
	check(await social.mail_send("Bora", "Selam", "Merhaba") == social.LOCKED_TEXT, "mail locked")
	check(await social.chat_post("genel", "Selam") == social.LOCKED_TEXT, "chat locked")
	check(await social.report_score() == social.LOCKED_TEXT, "rankings locked")
	check(await social.market_post("kereste", 100, "mermer", 50) == social.LOCKED_TEXT, "market locked")
	check(await social.pvp_attack("ada_01", "spot_02", "yagma", {"azap": 5}, 600) == social.LOCKED_TEXT, "pvp locked")
	check(await social.link_email("a@b.com", "uzunsifre1") == social.LOCKED_TEXT, "accounts locked")
	check((await social.rankings()).is_empty() and (await social.mail_box()).is_empty(), "locked lists are empty")
	check(calls.is_empty(), "a locked game sends nothing")

	# 2. Build switch on, but offline.
	social.force_build = true
	check(await social.mail_send("Bora", "Selam", "Merhaba") == social.OFFLINE_TEXT, "needs the server")
	check(calls.is_empty(), "offline sends nothing")

	# 3. Online, but the server keeps them locked.
	online.url = "https://ornek.supabase.co"
	online.anon_key = "anon"
	online.status = online.Status.ONLINE
	answers["/rest/v1/rpc/features_state"] = {"code": 200, "data": {"mail": false, "market": false}}
	await social.refresh_features()
	check(not social.is_open("mail"), "server lock holds")
	calls.clear()
	check(await social.mail_send("Bora", "Selam", "Merhaba") == social.LOCKED_TEXT, "server-locked mail")
	check(calls.is_empty(), "server-locked sends nothing")

	# 4. Both switches on.
	var all_open := {}
	for id in social.features:
		all_open[id] = true
	answers["/rest/v1/rpc/features_state"] = {"code": 200, "data": all_open}
	await social.refresh_features()
	check(social.is_open("mail") and social.coming_soon().is_empty(), "opened by both switches")
	calls.clear()
	check(await social.mail_send(" Bora ", "Selam", "Merhaba") == "", "mail sent")
	check(calls.size() == 1 and calls[0][1] == "/rest/v1/rpc/mail_send" and calls[0][2]["p_to"] == "Bora", "mail reaches the server")
	answers["/rest/v1/rpc/chat_post"] = {"code": 400, "data": {"message": "too fast"}}
	check(await social.chat_post("genel", "Selam") == "Biraz yavaş paşam, az sonra yine dene.", "server errors in Turkish")

	# Market: goods leave the city, and come back if the server refuses.
	gs.resources["kereste"] = 1000.0
	answers["/rest/v1/rpc/market_post"] = {"code": 400, "data": {"message": "bad price"}}
	check((await social.market_post("kereste", 400, "mermer", 5000)).begins_with("Fiyat"), "bad price refused")
	check(gs.amount("kereste") == 1000, "refused offer gives the goods back")
	answers["/rest/v1/rpc/market_post"] = {"code": 200, "data": 7}
	check(await social.market_post("kereste", 400, "mermer", 200) == "", "offer posted")
	check(gs.amount("kereste") == 600, "posted goods leave the city")
	check(await social.market_post("kereste", 5000, "mermer", 2000) != "", "cannot sell what you do not have")
	answers["/rest/v1/rpc/deliveries_claim"] = {"code": 200, "data": [{"res": "mermer", "amount": 200, "reason": "Pazarda satıldı"}]}
	var mermer: int = gs.amount("mermer")
	check(await social.claim_deliveries() == 1 and gs.amount("mermer") == mermer + 200, "deliveries arrive")

	# Island donation refunds on failure.
	answers["/rest/v1/rpc/island_donate"] = {"code": 400, "data": {"message": "not on this island"}}
	check(await social.island_donate("kereste", 100) == "Bu adada şehrin yok.", "donation refused")
	check(gs.amount("kereste") == 600, "refused donation gives the wood back")

	# Score goes up as GameState counts it.
	calls.clear()
	check(await social.report_score() == "" and calls[0][2]["p_score"].has("buildings"), "score reported")

	# 5. The settings page lists what is still locked.
	social.force_build = false
	online.status = online.Status.OFFLINE
	root.size = Vector2i(873, 393)
	var game := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	for i in 3:
		await process_frame
	var hud: Control = game.get_node("UI/UiHud")
	hud.dialog.open_settings("options")
	for i in 3:
		await process_frame
	hud.dialog.body.find_child("Soon", true, false).pressed.emit()
	for i in 3:
		await process_frame
	var soon: Node = hud.dialog.body.find_child("ComingSoon", true, false)
	check(soon != null and soon.get_child_count() == 12 and soon.is_visible_in_tree(), "Yakında list in the settings")
	check(hud.dialog.body.find_child("Soon_pvp", true, false) != null, "pvp row")

	gs.delete_save()
	print("Social: %d failures" % errors)
	quit(1 if errors > 0 else 0)

func check(ok: bool, what: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL: " + what)
