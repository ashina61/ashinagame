extends Node
## İttifaklar: kurmak, katılmak, başvurmak, rütbeler, duyuru ve sohbet.
##
## One set of calls for two worlds:
## - Offline (no server): sample alliances made of the islands' governors, clearly
##   marked "örnek". They answer applications, apply to the player's own alliance and
##   reply in chat, so every screen and rule can be played before the server exists.
##   Kept in GameState.alliance and saved with the game.
## - Online (Online.is_online()): the same calls go to Supabase
##   (supabase/migrations/0002_alliances.sql), where the server checks every rank.
##
## Every action returns "" on success or a message for the player. Use with await.

signal changed

enum Rank { UYE, VEKIL, LIDER }
const RANK_NAMES := {"lider": "Lider", "vekil": "Vekil", "uye": "Üye"}
const CAP := 50
const TAG_MIN := 2
const TAG_MAX := 5
const NAME_MIN := 3
const NAME_MAX := 30
const TEXT_MAX := 500
const CHAT_MAX := 300
const APPLY_MAX := 3
## Offline: seconds before a sample alliance answers an application.
const ANSWER_SECONDS := 90.0
## Offline: about how often a governor asks to join the player's alliance.
const APPLICANT_SECONDS := 900.0
const REMOTE_REFRESH := 15.0

## Sample alliances: tag, name, about, open door.
const SAMPLES := [
	["HLAL", "Hilal Yoldaşları", "Ticaretle büyüyen, barışı seven kaptanlar. Herkese kapımız açık.", true],
	["SNCK", "Sancak Erleri", "Kıyıda birlik, cephede kardeşlik. Başvurular vekillerce okunur.", false],
	["LALE", "Lale Meclisi", "Kahve, şiir ve ilim. Abide işlerinde el ele.", true],
	["POYR", "Poyraz Reisleri", "Rüzgâr bizden yana; korsanlara geçit yok.", false],
	["CINI", "Çini Ustaları", "Mermer, çini ve sabır. Yavaş ama sağlam büyürüz.", true],
]
const FIRST_NAMES := ["Rüstem", "Nazlı", "Tahir", "Gülbahar", "Davud", "Şirin", "Kenan", "Melek", "Bahri", "Zeliha", "Cafer", "Peri"]
const TITLES := ["Bey", "Ağa", "Hatun", "Reis", "Efendi"]
const REPLIES := [
	"Aleykümselam paşam, hoş geldin!", "Doğru söylersin.", "Mermer lazımsa haber et, gönderelim.",
	"Korsanlar yine kıyıda dolaşıyor, dikkat.", "Abideye bu hafta bir el atalım.", "Kahve bizden!",
	"Ben de aynı fikirdeyim.", "Akşama gemiler yola çıkıyor.", "Vekilim, emrine amadeyim.",
]
const ERRORS := {
	"already in an alliance": "Zaten bir ittifaktasın.",
	"alliance closed": "Bu ittifak yalnız başvuruyla üye alıyor.",
	"alliance full": "İttifak dolu.",
	"not allowed": "Bunun için rütben yetmiyor.",
	"hand over first": "Önce liderliği başka bir üyeye devret.",
	"too fast": "Biraz yavaş yaz paşam.",
	"too many applications": "Aynı anda en fazla 3 başvuru bekletebilirsin.",
	"no such application": "Bu başvuru artık yok.",
	"not a member": "Bu kişi ittifakta değil.",
	"not in an alliance": "Bir ittifakta değilsin.",
	"empty message": "Boş mesaj gönderilmez.",
	"alliances_tag_key": "Bu kısaltma başka bir ittifakın.",
	"alliances_name_key": "Bu ad başka bir ittifakın.",
}

## Tests and the first-run guide can keep it offline even when a server is set.
var force_local := false
## Online: the last fetched state, the same shape as the offline one.
var _remote := {"mine": {}, "list": [], "applied": []}
var _remote_at := -1000.0
var _tick := 0.0

func _process(delta: float) -> void:
	_tick += delta
	if _tick < 1.0:
		return
	_tick = 0.0
	if remote():
		if Time.get_ticks_msec() / 1000.0 - _remote_at > REMOTE_REFRESH and not mine().is_empty():
			refresh()
	elif _gs().cities.size() > 0:
		_local_tick()

func remote() -> bool:
	var online := get_node_or_null("/root/Online")
	return not force_local and online != null and online.is_online()

func _gs() -> Node:
	return get_node("/root/GameState")

# --- What the page shows ---------------------------------------------------------

## The player's alliance: {id, tag, name, about, announcement, open, rank,
## members: [{id, name, rank, score, sample, me}], applications: [{id, name, message, at}],
## chat: [{name, text, at, kind, me}]} or {} when not in one.
func mine() -> Dictionary:
	if remote():
		return _remote["mine"]
	var s := _local()
	var id := String(s.get("mine", ""))
	if id == "":
		return {}
	var a := _find(id)
	if a.is_empty():
		return {}
	var out := _public(a)
	out["announcement"] = a.get("announcement", "")
	out["rank"] = my_rank_in(a)
	out["members"] = []
	for m in a["members"]:
		out["members"].append({"id": m["id"], "name": _member_name(m), "rank": m["rank"], "score": _member_score(m),
			"sample": m["id"] != "me", "me": m["id"] == "me"})
	out["members"].sort_custom(func(x, y): return _rank_order(x["rank"]) < _rank_order(y["rank"]) or (x["rank"] == y["rank"] and x["score"] > y["score"]))
	out["applications"] = s.get("applicants", []).duplicate(true) if out["rank"] != "uye" else []
	var t: float = _gs().now()
	out["chat"] = s.get("chat", {}).get(id, []).filter(func(c): return float(c["at"]) <= t)
	return out

## Alliances to look at and join: [{id, tag, name, about, open, members, score, sample}].
func listing(search := "") -> Array:
	var rows: Array = []
	if remote():
		rows = _remote["list"]
	else:
		for a in _local()["alliances"]:
			rows.append(_public(a))
		rows.sort_custom(func(x, y): return x["score"] > y["score"])
	if search.strip_edges() == "":
		return rows
	var q := search.strip_edges().to_lower()
	return rows.filter(func(r): return String(r["name"]).to_lower().contains(q) or String(r["tag"]).to_lower().contains(q))

## Alliance ids the player has applied to and is waiting on.
func applied() -> Array:
	if remote():
		return _remote["applied"]
	return _local().get("pending", []).map(func(p): return p["alliance"])

func rank() -> String:
	return String(mine().get("rank", ""))

func can_manage() -> bool:
	return rank() in ["lider", "vekil"]

## Why the player cannot found or join yet, or "".
## Like an embassy: alliances are run from the Kervansaray.
func diplomacy_points() -> int:
	var points := 0
	for i in range(_gs().cities.size()):
		var level: int = _gs().building_level("kervansaray", i)
		if level > 0:
			points += level + 2
	return points

func _capacity(a: Dictionary) -> int:
	var slots := 10 if a.get("sample", false) else 3
	for member in a.members:
		slots += int(member.get("pledge", 0))
	return mini(CAP, maxi(a.members.size(), slots))

func contribute() -> String:
	if remote():
		return await _rpc("alliance_pledge", {})
	var a := _find(str(_local().mine))
	var member := _member(a, "me")
	if member.is_empty() or _capacity(a) >= CAP:
		return ERRORS["not allowed"]
	var used := int(member.get("pledge", 0))
	if used + 1 >= diplomacy_points():
		return "Diplomasi puanı için Kervansaray’ı geliştir."
	member["pledge"] = used + 1
	_notice(a.id, "%s bir diplomasi puanı aktardı." % _me_name())
	return _done()

func requirement() -> String:
	var gs := _gs()
	for i in range(gs.cities.size()):
		if gs.building_level("kervansaray", i) >= 1:
			return ""
	return "İttifak işleri Kervansaray'dan yürür: önce bir Kervansaray kur."

static func check_tag(tag: String) -> String:
	var t := tag.strip_edges().to_upper()
	if t.length() < TAG_MIN or t.length() > TAG_MAX:
		return "Kısaltma %d–%d harf olmalı." % [TAG_MIN, TAG_MAX]
	for ch in t:
		if not (ch in "ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ0123456789QWX"):
			return "Kısaltmada yalnız harf ve rakam olur."
	return ""

static func check_name(name: String) -> String:
	var n := name.strip_edges()
	if n.length() < NAME_MIN or n.length() > NAME_MAX:
		return "Ad %d–%d harf olmalı." % [NAME_MIN, NAME_MAX]
	return ""

# --- Actions ---------------------------------------------------------------------

func create(tag: String, name: String, about := "", open := true) -> String:
	var err := requirement()
	if err == "":
		err = check_tag(tag)
	if err == "":
		err = check_name(name)
	if err != "":
		return err
	tag = tag.strip_edges().to_upper()
	name = name.strip_edges()
	about = about.strip_edges().left(TEXT_MAX)
	if remote():
		return await _rpc("alliance_create", {"p_tag": tag, "p_name": name, "p_about": about, "p_open": open})
	if not mine().is_empty():
		return ERRORS["already in an alliance"]
	for a in _local()["alliances"]:
		if String(a["tag"]) == tag:
			return ERRORS["alliances_tag_key"]
		if String(a["name"]).to_lower() == name.to_lower():
			return ERRORS["alliances_name_key"]
	var s := _local()
	var id := "p%d" % (int(s.get("next", 1)))
	s["next"] = int(s.get("next", 1)) + 1
	s["alliances"].append({"id": id, "tag": tag, "name": name, "about": about, "announcement": "", "open": open,
		"members": [{"id": "me", "rank": "lider"}]})
	_enter(id)
	_notice(id, "%s ittifakı kurdu." % _me_name())
	# The first governor knocks soon, so there is someone to accept.
	s["next_applicant"] = _gs().now() + 60.0
	return _done()

func join(id: String) -> String:
	var err := requirement()
	if err != "":
		return err
	if remote():
		return await _rpc("alliance_join", {"p_alliance": int(id)})
	if not mine().is_empty():
		return ERRORS["already in an alliance"]
	var a := _find(id)
	if a.is_empty() or not a["open"]:
		return ERRORS["alliance closed"]
	if a["members"].size() >= _capacity(a):
		return ERRORS["alliance full"]
	a["members"].append({"id": "me", "rank": "uye"})
	_enter(id)
	_notice(id, "%s ittifaka katıldı." % _me_name())
	_say_later(id, 4.0, "Hoş geldin %s! Ne lazımsa söyle." % _me_name())
	return _done()

func apply(id: String, message := "") -> String:
	var err := requirement()
	if err != "":
		return err
	message = message.strip_edges().left(200)
	if remote():
		return await _rpc("alliance_apply", {"p_alliance": int(id), "p_message": message})
	if not mine().is_empty():
		return ERRORS["already in an alliance"]
	var s := _local()
	var requested := _find(id)
	if requested.is_empty() or requested.members.size() >= _capacity(requested):
		return ERRORS["alliance full"]
	var pending: Array = s["pending"]
	for p in pending:
		if p["alliance"] == id:
			return ""
	if pending.size() >= APPLY_MAX:
		return ERRORS["too many applications"]
	pending.append({"alliance": id, "message": message, "at": _gs().now(), "answer_at": _gs().now() + ANSWER_SECONDS})
	return _done()

func withdraw(id: String) -> String:
	if remote():
		return await _rpc("alliance_withdraw", {"p_alliance": int(id)})
	var s := _local()
	s["pending"] = s["pending"].filter(func(p): return p["alliance"] != id)
	return _done()

## Officers: take in or turn away someone who applied.
func decide(user: String, accept: bool) -> String:
	if remote():
		return await _rpc("alliance_decide", {"p_user": user, "p_accept": accept})
	if not can_manage():
		return ERRORS["not allowed"]
	var s := _local()
	var found := {}
	for a in s["applicants"]:
		if a["id"] == user:
			found = a
	if found.is_empty():
		return ERRORS["no such application"]
	if accept:
		var a := _find(s["mine"])
		if a["members"].size() >= _capacity(a):
			return ERRORS["alliance full"]
		a["members"].append({"id": found["id"], "name": found["name"], "rank": "uye", "score": found.get("score", 20)})
		_notice(a["id"], "%s ittifaka katıldı." % found["name"])
		_say_later(a["id"], 3.0, "Sağ olun, ittifaka hizmet etmeye hazırım.", found["name"])
	s["applicants"].erase(found)
	return _done()

func leave() -> String:
	if remote():
		return await _rpc("alliance_leave", {})
	var a := _find(String(_local().get("mine", "")))
	if a.is_empty():
		return ERRORS["not in an alliance"]
	if my_rank_in(a) == "lider" and a["members"].size() > 1:
		return ERRORS["hand over first"]
	_drop_me(a)
	return _done()

func kick(user: String) -> String:
	if remote():
		return await _rpc("alliance_kick", {"p_user": user})
	var a := _find(String(_local().get("mine", "")))
	var m := _member(a, user)
	if m.is_empty():
		return ERRORS["not a member"]
	var mine_rank := my_rank_in(a)
	if user == "me" or m["rank"] == "lider" or not mine_rank in ["lider", "vekil"] or (m["rank"] == "vekil" and mine_rank != "lider"):
		return ERRORS["not allowed"]
	a["members"].erase(m)
	_notice(a["id"], "%s ittifaktan çıkarıldı." % _member_name(m))
	return _done()

## Leader: makes a member an officer ("vekil") or a plain member ("uye").
func set_rank(user: String, new_rank: String) -> String:
	if remote():
		return await _rpc("alliance_set_rank", {"p_user": user, "p_rank": new_rank})
	var a := _find(String(_local().get("mine", "")))
	var m := _member(a, user)
	if m.is_empty():
		return ERRORS["not a member"]
	if my_rank_in(a) != "lider" or user == "me" or not new_rank in ["vekil", "uye"]:
		return ERRORS["not allowed"]
	m["rank"] = new_rank
	_notice(a["id"], "%s %s oldu." % [_member_name(m), "vekil" if new_rank == "vekil" else "üye"])
	return _done()

## Leader: hands the alliance over and stays on as an officer.
func transfer(user: String) -> String:
	if remote():
		return await _rpc("alliance_transfer", {"p_user": user})
	var a := _find(String(_local().get("mine", "")))
	var m := _member(a, user)
	if m.is_empty() or user == "me":
		return ERRORS["not a member"]
	if my_rank_in(a) != "lider":
		return ERRORS["not allowed"]
	var me := _member(a, "me")
	me["rank"] = "vekil"
	m["rank"] = "lider"
	_notice(a["id"], "%s ittifakın lideri oldu." % _member_name(m))
	return _done()

## Officers: description, announcement, open door. Leave a key out to keep it.
func update(fields: Dictionary) -> String:
	for key in ["about", "announcement"]:
		if fields.has(key):
			fields[key] = String(fields[key]).strip_edges().left(TEXT_MAX)
	if remote():
		return await _rpc("alliance_update", {"p_about": fields.get("about"), "p_announcement": fields.get("announcement"), "p_open": fields.get("open")})
	var a := _find(String(_local().get("mine", "")))
	if a.is_empty():
		return ERRORS["not in an alliance"]
	if not my_rank_in(a) in ["lider", "vekil"]:
		return ERRORS["not allowed"]
	for key in ["about", "announcement", "open"]:
		if fields.has(key):
			a[key] = fields[key]
	if String(fields.get("announcement", "")) != "":
		_notice(a["id"], "Yeni duyuru: " + String(fields["announcement"]))
	return _done()

func disband() -> String:
	if remote():
		return await _rpc("alliance_disband", {})
	var a := _find(String(_local().get("mine", "")))
	if a.is_empty() or my_rank_in(a) != "lider":
		return ERRORS["not allowed"]
	_local()["alliances"].erase(a)
	_local()["mine"] = ""
	_local()["applicants"] = []
	return _done()

func post(text: String) -> String:
	text = text.strip_edges().left(CHAT_MAX)
	if text == "":
		return ERRORS["empty message"]
	if remote():
		return await _rpc("alliance_post", {"p_body": text})
	var id := String(_local().get("mine", ""))
	if id == "":
		return ERRORS["not in an alliance"]
	var t: float = _gs().now()
	_chat(id).append({"name": _me_name(), "text": text, "at": t, "kind": "chat", "me": true})
	# Someone answers a little later.
	var a := _find(id)
	var others: Array = a["members"].filter(func(m): return m["id"] != "me")
	if not others.is_empty():
		var n := _chat(id).size()
		var m: Dictionary = others[n % others.size()]
		_say_later(id, 3.0 + float(n % 5), REPLIES[n % REPLIES.size()], _member_name(m))
	return _done()

## Online: fetches the list, the player's alliance and its chat. Offline: no-op.
func refresh(search := "") -> String:
	if not remote():
		changed.emit()
		return ""
	_remote_at = Time.get_ticks_msec() / 1000.0
	var online := get_node("/root/Online")
	var uid: String = online.user_id
	var r: Dictionary = await online.call_rpc("alliance_list", {"p_search": search})
	if r["code"] >= 300:
		return _error_text(r)
	var rows: Array = []
	for row in r["data"]:
		rows.append({"id": str(row["id"]), "tag": row["tag"], "name": row["name"], "about": row.get("about", ""),
			"open": bool(row["open"]), "members": int(row["members"]), "score": int(row["score"]), "sample": false})
	var limits: Dictionary = await online.call_rpc("alliance_limits", {})
	if limits.code < 300 and limits.data is Dictionary:
		for group in rows:
			group["capacity"] = int(limits.data.get(group.id, CAP))
	_remote["list"] = rows
	r = await online._request("GET", "/rest/v1/alliance_applications?select=alliance_id&user_id=eq.%s" % uid, null)
	_remote["applied"] = r["data"].map(func(x): return str(x["alliance_id"])) if r["code"] < 300 and typeof(r["data"]) == TYPE_ARRAY else []
	r = await online._request("GET", "/rest/v1/alliance_members?select=alliance_id,rank&user_id=eq.%s" % uid, null)
	if r["code"] >= 300 or typeof(r["data"]) != TYPE_ARRAY or r["data"].is_empty():
		_remote["mine"] = {}
		changed.emit()
		return ""
	var aid := str(r["data"][0]["alliance_id"])
	var my_rank := String(r["data"][0]["rank"])
	r = await online._request("GET", "/rest/v1/alliances?select=*&id=eq.%s" % aid, null)
	if r["code"] >= 300 or r["data"].is_empty():
		return _error_text(r)
	var a: Dictionary = r["data"][0]
	var out := {"id": aid, "tag": a["tag"], "name": a["name"], "about": a.get("about", ""), "announcement": a.get("announcement", ""),
		"open": bool(a["open"]), "rank": my_rank, "sample": false, "members": [], "applications": [], "chat": []}
	r = await online.call_rpc("alliance_members_of", {"p_alliance": int(aid)})
	if r["code"] < 300:
		for m in r["data"]:
			out["members"].append({"id": m["user_id"], "name": m["name"], "rank": m["rank"], "score": int(m["score"]), "sample": false, "me": m["user_id"] == uid})
	out["score"] = out["members"].reduce(func(acc, m): return acc + int(m["score"]), 0)
	out["count"] = out["members"].size()
	if limits.code < 300 and limits.data is Dictionary:
		out["capacity"] = int(limits.data.get(aid, CAP))
		out["available"] = int(limits.data.get("available", 0))
	if my_rank in ["lider", "vekil"]:
		r = await online._request("GET", "/rest/v1/alliance_applications?select=user_id,message,created_at,profiles(name)&alliance_id=eq.%s" % aid, null)
		if r["code"] < 300:
			for x in r["data"]:
				out["applications"].append({"id": x["user_id"], "name": _row_name(x), "message": x.get("message", ""), "at": _time(x.get("created_at", ""))})
	r = await online._request("GET", "/rest/v1/alliance_messages?select=user_id,kind,body,created_at,profiles(name)&alliance_id=eq.%s&order=id.desc&limit=60" % aid, null)
	if r["code"] < 300:
		var lines: Array = r["data"]
		lines.reverse()
		for x in lines:
			out["chat"].append({"name": _row_name(x), "text": x["body"], "at": _time(x.get("created_at", "")), "kind": x["kind"], "me": x.get("user_id") == uid})
	_remote["mine"] = out
	changed.emit()
	return ""

# --- Offline world ------------------------------------------------------------------

func _local() -> Dictionary:
	var gs := _gs()
	var s: Dictionary = gs.alliance
	if not s.has("alliances"):
		_seed(s)
	return s

## The sample alliances: the islands' governors, grouped by a seed of this game.
func _seed(s: Dictionary) -> void:
	var gs := _gs()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(gs.game_id) + ":ittifak")
	var people: Array = []
	for island in GameData.world.get("islands", []):
		for n in island.get("neighbors", []):
			var owner := String(n.get("owner", ""))
			if owner != "" and not people.has(owner):
				people.append(owner)
	# Shuffle with the game's seed so every game has its own world.
	for i in range(people.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = people[i]
		people[i] = people[j]
		people[j] = t
	var list: Array = []
	var at := 0
	for k in range(SAMPLES.size()):
		var spec: Array = SAMPLES[k]
		var members: Array = []
		var count := rng.randi_range(4, 8)
		for m in range(count):
			if at >= people.size():
				break
			members.append({"id": "ai:" + people[at], "name": people[at], "rank": "lider" if m == 0 else ("vekil" if m == 1 else "uye"),
				"score": rng.randi_range(18, 160)})
			at += 1
		list.append({"id": "s%d" % (k + 1), "tag": spec[0], "name": spec[1], "about": spec[2], "announcement": "", "open": spec[3],
			"sample": true, "members": members})
	s["alliances"] = list
	s["mine"] = ""
	s["pending"] = []
	s["applicants"] = []
	s["chat"] = {}
	s["next"] = 1
	s["spare"] = people.slice(at)

func _local_tick() -> void:
	var s := _local()
	var t: float = _gs().now()
	var touched := false
	for p in s["pending"].duplicate():
		if t < float(p["answer_at"]):
			continue
		s["pending"].erase(p)
		touched = true
		var a := _find(p["alliance"])
		if a.is_empty() or not mine().is_empty():
			continue
		# Small empires wait a little longer for the big alliances.
		var yes: bool = a["members"].size() < _capacity(a) and (int(_gs().player_level()["level"]) >= 2 or a["members"].size() < 7)
		var leader: String = _member_name(a["members"][0]) if not a["members"].is_empty() else a["name"]
		if yes:
			a["members"].append({"id": "me", "rank": "uye"})
			_enter(a["id"])
			_notice(a["id"], "%s ittifaka katıldı." % _me_name())
			_gs()._letter(leader, "%s: başvurun kabul edildi" % a["name"], "Aramıza hoş geldin. Duyuru ve sohbet İttifak sayfasında.")
		else:
			_gs()._letter(leader, "%s: başvurun bekletiliyor" % a["name"], "Şehrin biraz daha büyüsün, sonra yine yaz.")
	# Governors knock on the door of the player's alliance.
	var id := String(s.get("mine", ""))
	if id.begins_with("p") and t >= float(s.get("next_applicant", INF)) and s["applicants"].size() < 3:
		var who := _newcomer()
		s["applicants"].append({"id": "ai:" + who, "name": who, "message": "Paşam, ittifakınıza katılmak isterim.", "at": t,
			"score": 20 + int(hash(who)) % 90})
		s["next_applicant"] = t + APPLICANT_SECONDS
		touched = true
	# A line that was waiting to be said has come due.
	if id != "" and float(s.get("due", 0.0)) > 0.0 and t >= float(s["due"]):
		s["due"] = 0.0
		touched = true
	if touched:
		_done()

## Someone not yet in any alliance: a spare governor, else a made-up newcomer.
func _newcomer() -> String:
	var s := _local()
	if not s["spare"].is_empty():
		return s["spare"].pop_front()
	var n := int(s.get("newcomers", 0))
	s["newcomers"] = n + 1
	return "%s %s" % [FIRST_NAMES[n % FIRST_NAMES.size()], TITLES[(n / FIRST_NAMES.size() + n) % TITLES.size()]]

func _enter(id: String) -> void:
	var s := _local()
	s["mine"] = id
	s["pending"] = []

func _drop_me(a: Dictionary) -> void:
	var s := _local()
	a["members"].erase(_member(a, "me"))
	if a["members"].is_empty():
		s["alliances"].erase(a)
	else:
		_notice(a["id"], "%s ittifaktan ayrıldı." % _me_name())
	s["mine"] = ""
	s["applicants"] = []

func _find(id: String) -> Dictionary:
	for a in _local()["alliances"]:
		if a["id"] == id:
			return a
	return {}

func _member(a: Dictionary, id: String) -> Dictionary:
	for m in a.get("members", []):
		if m["id"] == id:
			return m
	return {}

func my_rank_in(a: Dictionary) -> String:
	return String(_member(a, "me").get("rank", ""))

func _public(a: Dictionary) -> Dictionary:
	var score := 0
	for m in a["members"]:
		score += _member_score(m)
	return {"capacity":_capacity(a), "pledged":int(_member(a, "me").get("pledge", 0)), "id": a["id"], "tag": a["tag"], "name": a["name"], "about": a.get("about", ""), "open": bool(a["open"]),
		"members": a["members"].size(), "count": a["members"].size(), "score": score, "sample": a.get("sample", false)}

func _member_name(m: Dictionary) -> String:
	return _me_name() if m["id"] == "me" else String(m.get("name", "?"))

func _member_score(m: Dictionary) -> int:
	if m["id"] != "me":
		return int(m.get("score", 0))
	var gs := _gs()
	var total := 0
	for i in range(gs.cities.size()):
		total += maxi(1, gs.building_level("divan", i))
	return total

func _me_name() -> String:
	return String(_gs().profile.get("name", "Bey"))

static func _rank_order(r: String) -> int:
	return {"lider": 0, "vekil": 1}.get(r, 2)

func _chat(id: String) -> Array:
	var chats: Dictionary = _local()["chat"]
	if not chats.has(id):
		chats[id] = []
	return chats[id]

func _notice(id: String, text: String) -> void:
	_chat(id).append({"name": "", "text": text, "at": _gs().now(), "kind": "notice", "me": false})
	_trim(id)

func _say_later(id: String, seconds: float, text: String, who := "") -> void:
	var a := _find(id)
	if who == "":
		for m in a.get("members", []):
			if m["id"] != "me":
				who = _member_name(m)
				break
	if who == "":
		return
	var at: float = _gs().now() + seconds
	_chat(id).append({"name": who, "text": text, "at": at, "kind": "chat", "me": false})
	_local()["due"] = at
	_trim(id)

func _trim(id: String) -> void:
	var lines := _chat(id)
	while lines.size() > 200:
		lines.pop_front()

func _done() -> String:
	_gs()._dirty = true
	changed.emit()
	return ""

# --- Server helpers --------------------------------------------------------------

func _rpc(fn: String, args: Dictionary) -> String:
	var r: Dictionary = await get_node("/root/Online").call_rpc(fn, args)
	if r["code"] >= 300:
		return _error_text(r)
	await refresh()
	return ""

static func _error_text(r: Dictionary) -> String:
	var msg := ""
	if typeof(r.get("data")) == TYPE_DICTIONARY:
		msg = String(r["data"].get("message", r["data"].get("details", "")))
	for key in ERRORS:
		if msg.contains(key):
			return ERRORS[key]
	return "Sunucuya ulaşılamadı, biraz sonra yine dene." if int(r.get("code", 0)) == 0 else "Olmadı: " + msg

static func _row_name(row: Dictionary) -> String:
	var p: Variant = row.get("profiles")
	return String(p.get("name", "")) if typeof(p) == TYPE_DICTIONARY else ""

static func _time(iso: String) -> float:
	if iso == "":
		return 0.0
	return Time.get_unix_time_from_datetime_string(iso.left(19))
