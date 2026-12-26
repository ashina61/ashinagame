extends Node
## Everything players do with each other: mail, chat, rankings, the players'
## market, shared island sites, alliance pacts, push devices, account linking
## and attacks on real players.
##
## Every feature is LOCKED until two switches are on:
##   1. data/features.json  ("enabled": true)  - the game build allows it,
##   2. public.features      (enabled = true)   - the server opened it
##      (supabase/migrations/0004_social.sql).
## While locked, every call returns LOCKED_TEXT and sends nothing.
## The server rules live in the SQL; this side only asks and shows.
##
## Actions return "" on success or a message for the player. Use with await.

signal changed

const FEATURES_PATH := "res://data/features.json"
const LOCKED_TEXT := "Bu özellik yakında açılacak."
const OFFLINE_TEXT := "Bunun için çevrimiçi olmalısın."
const SCORE_SECONDS := 600.0
const RANKINGS := ["total", "buildings", "research", "army", "cities"]
const Sohbet := preload("res://scripts/core/sohbet.gd")
const ERRORS := {
	"feature locked": LOCKED_TEXT,
	"no such player": "Bu adda bir oyuncu yok.",
	"not yourself": "Kendine olmaz.",
	"too fast": "Biraz yavaş paşam, az sonra yine dene.",
	"not on this island": "Bu adada şehrin yok.",
	"too many offers": "Aynı anda en çok 5 teklifin olabilir.",
	"bad price": "Fiyat çok uçuk: istenen, verilenin dörtte biri ile dört katı arasında olmalı.",
	"no such offer": "Bu teklif artık yok.",
	"score jump": "Puanın sunucuya göre çok hızlı arttı; bir süre sonra yine gönderilecek.",
	"not allowed": "Buna yetkin yok.",
	"no such topic": "Bu konu artık yok.",
	"not in an alliance": "Bir ittifakta değilsin.",
	"no such pact": "Böyle bir anlaşma yok.",
	"no such alliance": "Böyle bir ittifak yok.",
	"newcomer protected": "Bu oyuncu Sultan'ın himayesinde; henüz saldırılamaz.",
	"same alliance": "Kendi ittifakına saldıramazsın.",
	"pact protects": "Aranızdaki anlaşma buna izin vermiyor.",
	"too many attacks": "Aynı anda en çok 10 seferin olabilir.",
	"no such battle": "Bu sefer artık yok.",
	"silenced": "Muhtesip seni susturdu; ceza bitene kadar yazamazsın.",
	"banned": "Hesabın kapalı.",
	"no such penalty": "Bu ceza zaten bitmiş.",
	"no reason": "Bir sebep seç.",
	"bad verdict": "Bu ceza verilemez.",
	"empty army": "Ordusuz sefer olmaz.",
}

## id -> {"enabled", "name", "about"} from data/features.json.
var features: Dictionary = {}
## id -> bool, as the server last said (features_state).
var server_state: Dictionary = {}
## Tests turn this on to skip the build switch (never the server one).
var force_build := false
var _score_timer := 0.0
## Complaints and penalties (scripts/net/muhtesip.gd).
var keeper: RefCounted = preload("res://scripts/net/muhtesip.gd").new()

func _ready() -> void:
	var file := FileAccess.open(FEATURES_PATH, FileAccess.READ)
	if file:
		var data: Variant = JSON.parse_string(file.get_as_text())
		if typeof(data) == TYPE_DICTIONARY:
			features = data.get("features", {})
	var online := get_node_or_null("/root/Online")
	if online:
		online.status_changed.connect(func(_s):
			if online.is_online():
				refresh_features())

func _process(delta: float) -> void:
	_score_timer += delta
	if _score_timer >= SCORE_SECONDS:
		_score_timer = 0.0
		if is_open("rankings"):
			report_score()
		if _online():
			keeper.ask()

# --- Locks -----------------------------------------------------------------

## The game build allows the feature (data/features.json).
func built(id: String) -> bool:
	return force_build or bool(features.get(id, {}).get("enabled", false))

## Usable right now: allowed by the build, online, and opened on the server.
func is_open(id: String) -> bool:
	return built(id) and _online() and bool(server_state.get(id, false))

## "" when the feature can be used, otherwise why not.
func why_closed(id: String) -> String:
	if not built(id):
		return LOCKED_TEXT
	if not _online():
		return OFFLINE_TEXT
	if not bool(server_state.get(id, false)):
		return LOCKED_TEXT
	return ""

## The locked features as [{"id", "name", "about"}] for the "Yakında" list.
func coming_soon() -> Array:
	var out: Array = []
	for id in features:
		if not is_open(id):
			out.append({"id": id, "name": String(features[id].get("name", id)), "about": String(features[id].get("about", ""))})
	return out

func refresh_features() -> void:
	if not _online():
		return
	var r: Dictionary = await _online_node().call_rpc("features_state", {})
	if r["code"] < 300 and typeof(r["data"]) == TYPE_DICTIONARY:
		server_state = r["data"]
		changed.emit()
	await keeper.ask()

# --- Mail ------------------------------------------------------------------

func mail_send(to: String, subject: String, body: String) -> String:
	subject = Sohbet.clean(subject.strip_edges().left(80))
	body = Sohbet.clean(body.strip_edges().left(2000))
	if to.strip_edges() == "" or subject == "" or body == "":
		return "Alıcı, konu ve mektup boş olmasın."
	return await _call("mail", "mail_send", {"p_to": to.strip_edges(), "p_subject": subject, "p_body": body})

## Newest first: [{"id", "from", "to", "subject", "body", "sent_at", "read"}].
func mail_box() -> Array:
	if why_closed("mail") != "":
		return []
	var r: Dictionary = await _fetch("/rest/v1/mail?select=id,sender,recipient,subject,body,sent_at,read_at&order=sent_at.desc&limit=100")
	return r["data"] if r["code"] < 300 and typeof(r["data"]) == TYPE_ARRAY else []

## Letters after `after_id` in both directions, oldest first, as the private talks show them:
## [{"id", "who", "me", "text", "at"}]. They count as read.
func mail_talk(after_id := 0) -> Array:
	if why_closed("mail") != "":
		return []
	var r: Dictionary = await _online_node().call_rpc("mail_talk", {"p_after": after_id})
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_ARRAY:
		return []
	return r["data"].map(func(x): return {"id": int(x["id"]), "who": String(x["who"]), "me": bool(x["me"]), "text": Sohbet.clean(String(x["body"])), "at": float(x["at"])})

func mail_read(id: int) -> String:
	return await _call("mail", "mail_read", {"p_id": id})

func mail_delete(id: int) -> String:
	return await _call("mail", "mail_delete", {"p_id": id})

func block(player: String, on := true) -> String:
	return await _call("mail", "block_player", {"p_name": player, "p_on": on})

func report(player: String, reason: String, context := "", feature := "mail") -> String:
	return await _call(feature, "report_player", {"p_name": player, "p_reason": reason.left(300), "p_context": context.left(1000)})

# --- Chat ------------------------------------------------------------------

## "genel" or the island channel of the current city.
func island_channel() -> String:
	return "ada:" + String(_gs().city.get("island", ""))

func chat_post(channel: String, text: String) -> String:
	if text.strip_edges() == "":
		return ""
	return await _call("chat", "chat_post", {"p_channel": channel, "p_body": text.strip_edges().left(300)})

## Lines after after_id, oldest first, in the shape scripts/core/sohbet.gd shows them.
func chat_lines(channel: String, after_id := 0) -> Array:
	if why_closed("chat") != "":
		return []
	var r: Dictionary = await _fetch("/rest/v1/chat_messages?select=id,user_id,name,body,at&channel=eq.%s&id=gt.%d&order=id.desc&limit=50"
		% [channel.uri_encode(), after_id])
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_ARRAY:
		return []
	var rows: Array = r["data"]
	rows.reverse()
	var me: String = _online_node().user_id
	return rows.map(func(x): return {"id": int(x["id"]), "name": str(x["name"]), "text": Sohbet.clean(str(x["body"])), "at": _when(x["at"]), "me": x["user_id"] == me})

# --- The island's square ----------------------------------------------------

## Topics of an island in the shape scripts/core/meydan.gd gives them, newest word first.
func square_topics(island: String) -> Array:
	if why_closed("square") != "":
		return []
	var r: Dictionary = await _fetch("/rest/v1/square_topics?select=*&island_id=eq.%s&order=last_at.desc&limit=60" % island.uri_encode())
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_ARRAY:
		return []
	var me: String = _online_node().user_id
	return r["data"].map(func(x): return {"id": int(x["id"]), "kind": str(x["kind"]), "title": Sohbet.clean(str(x["title"])), "by": str(x["name"]), "me": x["user_id"] == me,
		"at": _when(x["at"]), "last": _when(x["last_at"]), "last_by": str(x["last_by"]), "answers": int(x["answers"]), "fresh": false})

func square_posts(topic: int) -> Array:
	var r: Dictionary = await _fetch("/rest/v1/square_posts?select=user_id,name,body,at&topic_id=eq.%d&order=id.asc&limit=200" % topic)
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_ARRAY:
		return []
	var me: String = _online_node().user_id
	return r["data"].map(func(x): return {"name": str(x["name"]), "text": Sohbet.clean(str(x["body"])), "at": _when(x["at"]), "me": x["user_id"] == me})

func _when(iso: String) -> float:
	return Time.get_unix_time_from_datetime_string(iso.left(19))

func square_open(island: String, kind: String, title: String, body: String) -> String:
	return await _call("square", "square_open", {"p_island": island, "p_kind": kind, "p_title": title, "p_body": body})

func square_say(topic: int, body: String) -> String:
	return await _call("square", "square_say", {"p_topic": topic, "p_body": body})

func square_drop(topic: int) -> String:
	return await _call("square", "square_drop", {"p_topic": topic})

# --- Rankings --------------------------------------------------------------

func report_score() -> String:
	return await _call("rankings", "report_score", {"p_score": _gs().score()})

## One page of a ranking: [{"place", "name", "tag", "value", "is_me"}].
func rankings(kind := "total", offset := 0) -> Array:
	if why_closed("rankings") != "" or not kind in RANKINGS:
		return []
	var r: Dictionary = await _online_node().call_rpc("rankings", {"p_kind": kind, "p_offset": offset, "p_limit": 50})
	return r["data"] if r["code"] < 300 and typeof(r["data"]) == TYPE_ARRAY else []

# --- Players' market -------------------------------------------------------

## Puts goods of the current city on the island market. They leave the city
## now and come back if the offer fails or is withdrawn.
func market_post(give: String, give_amount: int, want: String, want_amount: int) -> String:
	var closed := why_closed("market")
	if closed != "":
		return closed
	var gs := _gs()
	if give_amount < 1 or want_amount < 1 or give == want:
		return "Teklif eksik."
	if gs.amount(give) < give_amount:
		return "Elinde o kadar %s yok." % GameData.resource_name(give)
	gs.resources[give] = float(gs.resources.get(give, 0.0)) - give_amount
	var err := await _call("market", "market_post", {"p_island": String(gs.city.get("island", "")),
		"p_give": give, "p_give_amount": give_amount, "p_want": want, "p_want_amount": want_amount})
	if err != "":
		gs.resources[give] = float(gs.resources.get(give, 0.0)) + give_amount
	return err

## Every open offer with its seller's name, our own marked.
func market_list() -> Array:
	if why_closed("market") != "":
		return []
	var r: Dictionary = await _online_node().call_rpc("market_list", {})
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_ARRAY:
		return []
	return r["data"].map(func(o): return {"id": int(o["id"]), "owner": String(o["seller"]), "island": String(o["island_id"]), "mine": bool(o["mine"]),
		"give_res": String(o["give_res"]), "give_amount": int(o["give_amount"]), "want_res": String(o["want_res"]), "want_amount": int(o["want_amount"]), "until": 0.0})

## Pays for an offer from the current city; the goods arrive as a delivery.
func market_take(offer: Dictionary) -> String:
	var closed := why_closed("market")
	if closed != "":
		return closed
	var gs := _gs()
	var res := String(offer["want_res"])
	var price := int(offer["want_amount"])
	if gs.amount(res) < price:
		return "Elinde o kadar %s yok." % GameData.resource_name(res)
	gs.resources[res] = float(gs.resources.get(res, 0.0)) - price
	var err := await _call("market", "market_take", {"p_id": int(offer["id"])})
	if err != "":
		gs.resources[res] = float(gs.resources.get(res, 0.0)) + price
		return err
	await claim_deliveries()
	return ""

func market_cancel(id: int) -> String:
	var err := await _call("market", "market_cancel", {"p_id": id})
	if err == "":
		await claim_deliveries()
	return err

## Adds every waiting delivery to the current city; returns how many came.
func claim_deliveries() -> int:
	if why_closed("market") != "":
		return 0
	var r: Dictionary = await _online_node().call_rpc("deliveries_claim", {})
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_ARRAY:
		return 0
	var gs := _gs()
	for d in r["data"]:
		var res := String(d["res"])
		gs.resources[res] = float(gs.resources.get(res, 0.0)) + int(d["amount"])
		gs._letter("Pazar", String(d.get("reason", "Pazar")), "%s %s şehrine ulaştı." % [gs.format_amount(int(d["amount"])), GameData.resource_name(res)])
	if not r["data"].is_empty():
		gs._dirty = true
		changed.emit()
	return r["data"].size()

# --- Shared island sites ---------------------------------------------------

## Donates kereste of the current city to the shared koru ("kereste") or ocak ("special").
func island_donate(kind: String, amount: int) -> String:
	var closed := why_closed("island")
	if closed != "":
		return closed
	var gs := _gs()
	if amount < 1 or gs.amount("kereste") < amount:
		return "Elinde o kadar kereste yok."
	gs.resources["kereste"] = float(gs.resources.get("kereste", 0.0)) - amount
	var err := await _call("island", "island_donate", {"p_island": String(gs.city.get("island", "")), "p_kind": kind, "p_amount": amount})
	if err != "":
		gs.resources["kereste"] = float(gs.resources.get("kereste", 0.0)) + amount
	return err

# --- Alliance pacts --------------------------------------------------------

func pact_propose(alliance_id: int, kind: String) -> String:
	return await _call("pacts", "pact_propose", {"p_other": alliance_id, "p_kind": kind})

func pact_answer(id: int, yes: bool) -> String:
	return await _call("pacts", "pact_answer", {"p_id": id, "p_yes": yes})

func pact_cancel(id: int) -> String:
	return await _call("pacts", "pact_cancel", {"p_id": id})

# --- Push ------------------------------------------------------------------

## The phone's push token (from the notification plugin, once it is added).
func push_register(token: String, topics: Array = ["insaat", "saldiri", "mektup"]) -> String:
	return await _call("push", "push_register", {"p_token": token, "p_platform": "ios" if OS.get_name() == "iOS" else "android", "p_topics": topics})

# --- Accounts --------------------------------------------------------------

## Turns the anonymous account into one with e-mail and password, so the game
## can be opened on another phone.
func link_email(email: String, password: String) -> String:
	var closed := why_closed("accounts")
	if closed != "":
		return closed
	if not email.contains("@") or password.length() < 8:
		return "Geçerli bir e-posta ve en az 8 harfli bir şifre gir."
	var r: Dictionary = await _online_node()._request("PUT", "/auth/v1/user", {"email": email, "password": password})
	return "" if r["code"] < 300 else _error_text(r)

# --- Attacks on real players -----------------------------------------------

func pvp_attack(target_island: String, target_spot: String, kind: String, army: Dictionary, seconds: int) -> String:
	return await _call("pvp", "pvp_attack", {"p_from": String(_gs().city.get("island", "")), "p_island": target_island,
		"p_spot": target_spot, "p_kind": kind, "p_army": army, "p_seconds": seconds})

## Attacks on this player that have arrived and wait for the battle.
func pvp_waiting() -> Array:
	if why_closed("pvp") != "":
		return []
	var online := _online_node()
	var r: Dictionary = await _fetch("/rest/v1/pvp_attacks?select=*&status=eq.yolda&defender=eq.%s" % online.user_id)
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_ARRAY:
		return []
	var now := Time.get_unix_time_from_system()
	return r["data"].filter(func(a): return Time.get_unix_time_from_datetime_string(String(a["arrive_at"]).left(19)) <= now)

func pvp_resolve(id: int, result: Dictionary) -> String:
	return await _call("pvp", "pvp_resolve", {"p_id": id, "p_result": result})

func pvp_recall(id: int) -> String:
	return await _call("pvp", "pvp_recall", {"p_id": id})

# --- Helpers ---------------------------------------------------------------

func _call(feature: String, fn: String, args: Dictionary) -> String:
	var closed := why_closed(feature)
	if closed != "":
		return closed
	var r: Dictionary = await _online_node().call_rpc(fn, args)
	if r["code"] >= 300:
		return _error_text(r)
	changed.emit()
	return ""

func _fetch(path: String) -> Dictionary:
	return await _online_node()._request("GET", path, null)

func _online_node() -> Node:
	return get_node_or_null("/root/Online")

func _online() -> bool:
	var online := _online_node()
	return online != null and online.is_online()

func _gs() -> Node:
	return get_node("/root/GameState")

static func _error_text(r: Dictionary) -> String:
	var msg := ""
	if typeof(r.get("data")) == TYPE_DICTIONARY:
		msg = String(r["data"].get("message", r["data"].get("msg", r["data"].get("details", ""))))
	for key in ERRORS:
		if msg.contains(key):
			return ERRORS[key]
	return "Sunucuya ulaşılamadı, biraz sonra yine dene." if int(r.get("code", 0)) == 0 else "Olmadı: " + msg
