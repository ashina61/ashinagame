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
const Sohbet := preload("res://scripts/core/sohbet.gd")
const Isim := preload("res://scripts/core/isim.gd")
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
## What the leader may leave to his officers, with the words of the page.
const RIGHTS := {"decide": "Başvuruları kabul eder", "kick": "Üye çıkarır", "announce": "Duyuru ve tanıtımı yazar", "banner": "Sancağı değiştirir"}
const RIGHTS_FIRST := ["decide", "kick", "announce"]
## The posts of an alliance, one holder each, given by the leader. The holder is an officer, may do
## his own work whatever the officers' rights are, and while the post is filled every member gains
## a little ("perk", worked out in scripts/core/allies.gd).
const OFFICES := {
	"kethuda": {"name": "Kethüda", "icon": "yonet", "rights": ["decide", "kick"], "about": "Üye işlerine bakar: davet eder, başvuru alır, üye çıkarır.", "perk": "Yardımlar bağı %20 daha çok güçlendirir."},
	"serasker": {"name": "Serasker", "icon": "harp", "rights": ["announce"], "about": "Savaşı yönetir: ittifaka savaş duyurusu yazar.", "perk": "Müttefiklerden gelen destek askeri %20 fazla."},
	"reis": {"name": "Reisülküttap", "icon": "mektup", "rights": ["decide", "banner"], "about": "Dışişlerine bakar: davet eder, sancağı ve yazışmaları yürütür.", "perk": "Müttefiklerle takas sınırı %20 fazla."},
}
const OFFICE_GAIN := 1.2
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
	"purse too light": "Kasada yeterli mal yok.",
	"island is a home": "Bu ada zaten bir ittifakın yurdu.",
	"too few members there": "Yurt için adada en az 3 üye yaşamalı.",
	"already building": "Külliyede aynı anda bir yapı yükselir.",
	"already prepared": "Zaten hazır.",
	"already aided": "Bu hafta onarım yardımı aldın.",
	"not the war hour": "Savaş akşamı bitti; bu akın sayılmadı.",
	"already raided": "Bir akın daha için biraz bekle.",
	"fort is ours": "Burası zaten sizin.",
	"fort is safe": "Yeni alındı: üç gün kimse saldıramaz.",
	"too many forts": "İttifakınız bundan fazlasını tutamaz.",
	"needs a hisar": "Taht'a yalnız Büyük Hisar tutan ittifaklar saldırabilir.",
	"alliances_tag_key": "Bu kısaltma başka bir ittifakın.",
	"alliances_name_key": "Bu ad başka bir ittifakın.",
}

## Tests and the first-run guide can keep it offline even when a server is set.
var force_local := false
## Invitations, ours and theirs.
var invites: RefCounted = preload("res://scripts/net/invites.gd").new(self)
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
		var clock := Time.get_ticks_msec() / 1000.0
		if clock - _remote_at > REMOTE_REFRESH and not mine().is_empty():
			refresh()
		if clock - _flush_at > TASK_FLUSH and not mine().is_empty():
			_flush_tasks()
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
	out["office"] = _member(a, "me").get("office", "")
	out["members"] = []
	for m in a["members"]:
		out["members"].append({"id": m["id"], "name": _member_name(m), "rank": m["rank"], "score": _member_score(m),
			"sample": m["id"] != "me", "me": m["id"] == "me", "office": m.get("office", "")})
		out["members"][-1].merge(_home_of(m))
	out["members"].sort_custom(func(x, y): return _rank_order(x["rank"]) < _rank_order(y["rank"]) or (x["rank"] == y["rank"] and x["score"] > y["score"]))
	out["applications"] = s.get("applicants", []).duplicate(true) if out["rank"] != "uye" else []
	var t: float = _gs().now()
	out["chat"] = s.get("chat", {}).get(id, []).filter(func(c): return float(c["at"]) <= t)
	return out

## Any alliance as a visitor sees it, in the shape of mine(): members by rank and
## score, no applications. Online only the public line is known.
func look_at(id: String) -> Dictionary:
	if remote():
		for r in _remote["list"]:
			if r["id"] == id:
				var line: Dictionary = r.duplicate(true)
				line.merge({"rank": "", "announcement": "", "applications": [], "chat": [], "count": r["members"]})
				line["members"] = []
				return line
		return {}
	var a := _find(id)
	if a.is_empty():
		return {}
	var out := _public(a)
	out.merge({"rank": my_rank_in(a), "announcement": a.get("announcement", ""), "applications": [], "chat": []})
	out["members"] = a["members"].map(func(m): return _home_of(m).merged({"id": m["id"], "name": _member_name(m), "rank": m["rank"], "score": _member_score(m), "sample": m["id"] != "me", "me": m["id"] == "me", "office": m.get("office", "")}))
	out["members"].sort_custom(func(x, y): return _rank_order(x["rank"]) < _rank_order(y["rank"]) or (x["rank"] == y["rank"] and x["score"] > y["score"]))
	for i in mini(3, out["members"].size()):
		out["chat"].append({"name": out["members"][i]["name"], "text": REPLIES[(i * 2 + 2) % REPLIES.size()], "at": _gs().now() - 900.0 * (3 - i), "kind": "chat", "me": false})
	return out

## Where a member's town stands: {island, spot, city, level}, or {} for one without a town on the map.
func _home_of(m: Dictionary) -> Dictionary:
	var gs := _gs()
	if m["id"] == "me":
		var seat: Dictionary = gs.cities[0] if not gs.cities.is_empty() else {}
		return {} if seat.is_empty() else {"island": seat["island"], "spot": seat["spot"], "city": seat["name"], "level": maxi(1, gs.building_level("divan", 0))}
	var t: Dictionary = gs.allies.town_of(String(m.get("name", "")))
	return {} if t.is_empty() else {"island": t["island"], "spot": t["spot"], "city": t["city"], "level": t["level"]}

## The alliance a governor or player belongs to: {id, tag, name, ours}, or {}.
func of_owner(who: String) -> Dictionary:
	if who == "":
		return {}
	if remote():
		var tag: Dictionary = get_node("/root/Online").alliance_of(who)
		return {} if tag.is_empty() else tag.merged({"ours": tag["id"] == String(mine().get("id", ""))})
	var s := _local()
	for a in [_find(String(s.get("mine", "")))] + s["alliances"]:
		if not _member(a, "ai:" + who).is_empty():
			return {"id": a["id"], "tag": a["tag"], "name": a["name"], "ours": a["id"] == String(s.get("mine", ""))}
	return {}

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

## Whether the player may do this in his alliance: the leader everything, an officer what he was given.
func can(right: String) -> bool:
	var m := mine()
	return m.get("rank", "") == "lider" or m.get("rank", "") == "vekil" and (right in m["rights"] or right in OFFICES.get(m.get("office", ""), {}).get("rights", []))

## Who holds a post of our alliance: his row in mine()["members"], or {}.
func holder_of(office: String) -> Dictionary:
	for m in mine().get("members", []):
		if m.get("office", "") == office:
			return m
	return {}

## 1.2 while a post of our alliance is filled, else 1.
func office_gain(office: String) -> float:
	return OFFICE_GAIN if not holder_of(office).is_empty() else 1.0

## "Kethüda", or the rank of who has no post.
func title_of(m: Dictionary) -> String:
	return OFFICES[m["office"]]["name"] if OFFICES.has(m.get("office", "")) else RANK_NAMES.get(m["rank"], "")

## Leader: gives a member a post ("" takes it back). The holder becomes an officer; the post's old
## holder stays one without it.
func set_office(user: String, office: String) -> String:
	if remote():
		return await _rpc("alliance_set_office", {"p_user": user, "p_office": office})
	var a := _find(String(_local().get("mine", "")))
	var m := _member(a, user)
	if m.is_empty():
		return ERRORS["not a member"]
	if my_rank_in(a) != "lider" or user == "me" or office != "" and not OFFICES.has(office):
		return ERRORS["not allowed"]
	_seat(a, m, office)
	return _done()

func _seat(a: Dictionary, m: Dictionary, office: String) -> void:
	for x in a["members"]:
		if office != "" and x.get("office", "") == office:
			x.erase("office")
	if office == "":
		m.erase("office")
		return
	m["office"] = office
	m["rank"] = "vekil"
	_notice(a["id"], "%s ittifakın %s makamına getirildi." % [_member_name(m), OFFICES[office]["name"]])

## The sancak of an alliance: chosen by its people, or one of its own from its letters.
static func banner_of(a: Dictionary) -> Dictionary:
	var h := absi(hash(String(a["tag"])))
	var flag := int(a.get("flag", -1))
	var emblem := String(a.get("emblem", ""))
	return {"color": Color(GameState.FLAG_COLORS[flag if flag >= 0 and flag < GameState.FLAG_COLORS.size() else h % GameState.FLAG_COLORS.size()]),
		"emblem": emblem if emblem in GameState.EMBLEMS else GameState.EMBLEMS[(h / 13) % GameState.EMBLEMS.size()]}

func set_banner(flag: int, emblem: String) -> String:
	if not can("banner"):
		return ERRORS["not allowed"]
	if flag < 0 or flag >= GameState.FLAG_COLORS.size() or not emblem in GameState.EMBLEMS:
		return ERRORS["not allowed"]
	if remote():
		return await _rpc("alliance_set_banner", {"p_flag": flag, "p_emblem": emblem})
	var a := _find(String(_local()["mine"]))
	a["flag"] = flag
	a["emblem"] = emblem
	_notice(a["id"], "%s ittifakın sancağını değiştirdi." % _me_name())
	return _done()

## Leader: gives his officers a right or takes it back.
func set_right(right: String, on: bool) -> String:
	if rank() != "lider" or not RIGHTS.has(right):
		return ERRORS["not allowed"]
	var now_: Array = mine()["rights"].filter(func(r): return r != right)
	if on:
		now_.append(right)
	if remote():
		return await _rpc("alliance_set_rights", {"p_rights": now_})
	_find(String(_local()["mine"]))["rights"] = now_
	return _done()

## A line in the alliance's chat by one of its governors (scripts/core/allies.gd).
func say_as(who: String, text: String, at: float) -> void:
	var id := String(_local().get("mine", ""))
	if id != "":
		_chat(id).append({"name": who, "text": text, "at": at, "kind": "chat", "me": false})
		_trim(id)
		changed.emit()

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
	var slots: int = (10 if a.get("sample", false) else 3) + _gs().yurt.places(a)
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
	if Isim.clean(n, NAME_MIN, NAME_MAX) == "":
		return "Adda harf, rakam, boşluk, - ' ve . olur; en az bir harf ister."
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
	name = Isim.clean(name, NAME_MIN, NAME_MAX)
	about = about.strip_edges().left(TEXT_MAX)
	if remote():
		return await _rpc("alliance_create", {"p_tag": tag, "p_name": name, "p_about": about, "p_open": open})
	if not mine().is_empty():
		return ERRORS["already in an alliance"]
	for a in _local()["alliances"]:
		if String(a["tag"]) == tag:
			return ERRORS["alliances_tag_key"]
		if Isim.key(a["name"]) == Isim.key(name):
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
	if not can("decide"):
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
		_gs().allies.settle_up()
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
	if user == "me" or m["rank"] == "lider" or not can("kick") or (m["rank"] == "vekil" and mine_rank != "lider"):
		return ERRORS["not allowed"]
	a["members"].erase(m)
	_notice(a["id"], "%s ittifaktan çıkarıldı." % _member_name(m))
	_gs().allies.settle_up()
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
	if new_rank == "uye":
		m.erase("office")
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
	m.erase("office")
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
	if not can("announce"):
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
	_gs().allies.settle_up()
	return _done()

func post(text: String) -> String:
	text = Sohbet.clean(text.strip_edges().left(CHAT_MAX))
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
	# The sancaks are read beside the list, so that an older server still answers.
	if not rows.is_empty():
		var looks: Dictionary = await online._request("GET", "/rest/v1/alliances?select=id,flag,emblem&id=in.(%s)" % ",".join(rows.map(func(x): return x["id"])), null)
		if looks["code"] < 300 and typeof(looks["data"]) == TYPE_ARRAY:
			for x in looks["data"]:
				for row in rows:
					if row["id"] == str(x["id"]):
						row["flag"] = int(x["flag"])
						row["emblem"] = str(x["emblem"])
	_remote["list"] = rows
	# Yurts of the sea; a server from before them has none.
	var yurts: Dictionary = await online.call_rpc("hearth_all", {})
	_remote["yurts"] = {}
	if yurts["code"] < 300 and yurts["data"] is Dictionary:
		for island in yurts["data"]:
			var x: Dictionary = yurts["data"][island]
			_remote["yurts"][island] = x.merged({"ours": x["id"] == String(_remote["mine"].get("id", "")), "stage": _gs().yurt.stage(x)})
	# Strongholds; a server from before them has none, and nobody holds anything.
	var forts: Dictionary = await online.call_rpc("fort_state", {})
	var back := []
	if forts["code"] < 300 and forts["data"] is Dictionary and forts["data"].get("forts") is Dictionary:
		_remote["forts"] = forts["data"]["forts"]
		_remote["fort_goals"] = forts["data"].get("goals", {})
		_remote["season0"] = int(forts["data"].get("season0", 0))
		_gs().forts.data["drill"] = forts["data"].get("drill", {})
		back = forts["data"].get("home", [])
		var run: Dictionary = await online.call_rpc("fort_season_state", {})
		if run["code"] < 300 and run["data"] is Dictionary:
			_remote["season_no"] = int(run["data"].get("no", 1))
			_remote["fame"] = run["data"].get("fame", {})
			_remote["seasons"] = run["data"].get("past", [])
		run = await online.call_rpc("ferman_state", {})
		if run["code"] < 300 and run["data"] is Dictionary:
			_remote["serdar"] = run["data"].get("serdar", "")
			_remote["fermans"] = run["data"].get("given", {})
	var calls: Dictionary = await online.call_rpc("alliance_invites_state", {})
	for side in ["sent", "got"]:
		_remote[side] = []
		if calls["code"] < 300 and typeof(calls["data"]) == TYPE_DICTIONARY:
			for x in calls["data"].get(side, []):
				_remote[side].append(x.merged({"alliance": str(x.get("alliance", "")), "at": _time(String(x.get("at", "")))}, true))
	for id in back:
		await _gs().forts.recall(id)      # it fell, or we left them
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
		"open": bool(a["open"]), "rank": my_rank, "sample": false, "flag": int(a.get("flag", -1)), "emblem": str(a.get("emblem", "")), "rights": a.get("rights", RIGHTS_FIRST), "members": [], "applications": [], "chat": []}
	r = await online.call_rpc("alliance_members_of", {"p_alliance": int(aid)})
	if r["code"] < 300:
		for m in r["data"]:
			out["members"].append({"id": m["user_id"], "name": m["name"], "rank": m["rank"], "score": int(m["score"]), "sample": false, "me": m["user_id"] == uid, "office": str(m["office"]) if m.get("office") != null else ""})
			if m["user_id"] == uid:
				out["office"] = out["members"][-1]["office"]
			if m.get("island_id") != null:   # an older server does not tell
				out["members"][-1].merge({"island": String(m["island_id"]), "spot": String(m["spot"]), "city": String(m["city"]), "level": int(m["city_level"])})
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
			out["chat"].append({"name": _row_name(x), "text": Sohbet.clean(str(x["body"])), "at": _time(x.get("created_at", "")), "kind": x["kind"], "me": x.get("user_id") == uid})
	r = await online.call_rpc("hearth_state", {})
	if r["code"] < 300 and r["data"] is Dictionary and r["data"].has("island"):
		out["hearth"] = r["data"].merged({"fed": 0.0})
		for island in _remote["yurts"]:
			_remote["yurts"][island]["ours"] = _remote["yurts"][island]["id"] == aid
		if int(out["hearth"].get("share", 0)) > 0:
			r = await online.call_rpc("hearth_take", {})
			if r["code"] < 300 and int(r["data"]) > 0:
				_gs().yurt.take_share(int(r["data"]))
	_remote["mine"] = out
	changed.emit()
	return ""

# --- Offline world ------------------------------------------------------------------

func _local() -> Dictionary:
	var gs := _gs()
	var s: Dictionary = gs.alliance
	if not s.has("alliances"):
		_seed(s)
	if not s.has("gathered") and not gs.cities.is_empty():
		gs.yurt.gather(s)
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
		var count := rng.randi_range(2, 3)   # yurt.gd gathers a few more; about a third of the governors stay free
		# Few governors: leave at least two for each alliance still to come.
		count = mini(count, maxi(1, people.size() - at - 2 * (SAMPLES.size() - 1 - k)))
		for m in range(count):
			if at >= people.size():
				break
			members.append({"id": "ai:" + people[at], "name": people[at], "rank": "lider" if m == 0 else ("vekil" if m == 1 else "uye"),
				"score": rng.randi_range(18, 160)})
			if m == 1:
				members[-1]["office"] = "kethuda"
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
	touched = invites.tick(t) or touched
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
	_gs().allies.settle_up()

func _drop_me(a: Dictionary) -> void:
	var s := _local()
	a["members"].erase(_member(a, "me"))
	if a["members"].is_empty():
		s["alliances"].erase(a)
	else:
		_notice(a["id"], "%s ittifaktan ayrıldı." % _me_name())
	s["mine"] = ""
	s["applicants"] = []
	_gs().allies.settle_up()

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
		"members": a["members"].size(), "count": a["members"].size(), "score": score, "sample": a.get("sample", false),
		"flag": int(a.get("flag", -1)), "emblem": a.get("emblem", ""), "rights": a.get("rights", RIGHTS_FIRST), "hearth": a.get("hearth", {})}

## The tag of the alliance of a governor, "" when he is in none. Offline only.
func tag_of(who: String) -> String:
	if remote():
		return ""
	if _tags.is_empty() or _tags["at"] != _local()["alliances"].size():
		_tags = {"at": _local()["alliances"].size()}
		for a in _local()["alliances"]:
			for m in a["members"]:
				_tags[_member_name(m)] = a["tag"]
	return _tags.get(who, "")

var _tags := {}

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
	var more: Dictionary = preload("res://scripts/net/invites.gd").ERRORS
	for key in more:
		if msg.contains(key):
			return more[key]
	return "Sunucuya ulaşılamadı, biraz sonra yine dene." if int(r.get("code", 0)) == 0 else "Olmadı: " + msg

static func _row_name(row: Dictionary) -> String:
	var p: Variant = row.get("profiles")
	return String(p.get("name", "")) if typeof(p) == TYPE_DICTIONARY else ""

static func _time(iso: String) -> float:
	if iso == "":
		return 0.0
	return Time.get_unix_time_from_datetime_string(iso.left(19))

# --- Haftalık ittifak görevleri ----------------------------------------------------
# Every week the alliance gets three goals from data/alliance_tasks.json: the treasury
# goal and two more picked from the alliance and the week. Members' deeds (builds,
# training, research, donations, trade, victories) add up toward each goal; when a goal
# is reached, everyone who did at least a quarter of one member's share takes the reward.
# Offline the sample members work at their own pace through the week.
# Online the totals and claims live in supabase/migrations/0006_alliance_tasks.sql.

const TASKS_PATH := "res://data/alliance_tasks.json"
## Fixed order the second and third goals are picked from; the server uses the same list.
const TASK_POOL := ["builds", "trained", "researched", "donated", "trades", "raids_won"]
const TASK_FLUSH := 60.0
const TASK_ERRORS := {
	"task not done": "Bu görev henüz tamamlanmadı.",
	"share too small": "Ödül için önce kendi payını yap.",
	"already claimed": "Bu ödülü zaten aldın.",
	"wrong week": "Hafta değişti, görevler yenilendi.",
}

var _task_defs: Dictionary = {}
var _flush_at := 0.0

func _ready() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.counted.connect(_on_counted)

func task_rules() -> Dictionary:
	if _task_defs.is_empty():
		var f := FileAccess.open(TASKS_PATH, FileAccess.READ)
		var data: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
		_task_defs = data if data is Dictionary else {"tasks": [], "bonus": {}, "min_share": 0.25}
	return _task_defs

func _task_def(key: String) -> Dictionary:
	for t in task_rules().get("tasks", []):
		if t["key"] == key:
			return t
	return {}

## A number for any alliance id: "s3" → 3, the player's own "p2" → 102, online ids as they are.
static func alliance_number(id: String) -> int:
	var n := int(id.trim_prefix("s").trim_prefix("p"))
	return n + 100 if id.begins_with("p") else n

## This week's three task keys for an alliance.
static func week_keys(id: String, week: int) -> Array:
	var n := alliance_number(id)
	var a := posmod(n * 7 + week * 3, TASK_POOL.size())
	var b := (a + 1 + posmod(n + week, TASK_POOL.size() - 1)) % TASK_POOL.size()
	return ["hazine", TASK_POOL[a], TASK_POOL[b]]

## What the Görevler tab shows, or {} outside an alliance:
## {week, left, list: [{key, title, text, unit, icon, reward, goal, total, mine, need, state}],
##  bonus: {reward, state}, board: [{name, amount, me}]}. state: open, short, ready, claimed.
## of: a visited alliance (look_at) instead of the player's own.
func tasks(of := {}) -> Dictionary:
	var m: Dictionary = mine() if of.is_empty() else of
	if m.is_empty():
		return {}
	var gs := _gs()
	var week: int = gs.week_number()
	var st := _task_state()
	var count := maxi(3, int(m["members"].size()))
	var rows: Dictionary = {}
	var board: Array = []
	if remote():
		var r: Dictionary = _remote.get("tasks", {})
		if int(r.get("week", -1)) == week:
			rows = r.get("rows", {})
			board = r.get("board", [])
	else:
		var pair := _sample_progress(m, week, count)
		rows = pair[0]
		board = pair[1]
	var claimed: Array = st.get("claimed", [])
	var out := {"week": week, "left": gs.week_left(), "list": [], "board": board}
	var all_claimed := true
	for key in week_keys(String(m["id"]), week):
		var def := _task_def(key)
		var goal := int(def.get("per_member", 1)) * count
		var row: Dictionary = rows.get(key, {})
		var unsent := int(st["unsent"].get(key, 0))
		var own := int(row.get("mine", 0)) + unsent if remote() else int(st["mine"].get(key, 0))
		var total := int(row.get("total", 0)) + unsent if remote() else int(row.get("others", 0)) + own
		var need := ceili(float(def.get("per_member", 1)) * float(task_rules().get("min_share", 0.25)))
		var state := "open"
		if claimed.has(key):
			state = "claimed"
		elif total >= goal:
			state = "ready" if own >= need else "short"
		if state != "claimed":
			all_claimed = false
		out["list"].append({"key": key, "title": def.get("title", key), "text": def.get("text", ""), "unit": def.get("unit", ""),
			"icon": def.get("icon", "gorev"), "reward": def.get("reward", {}), "goal": goal, "total": mini(total, goal),
			"mine": own, "need": need})
		out["list"][-1]["state"] = state
	out["bonus"] = {"reward": task_rules().get("bonus", {}),
		"state": "claimed" if claimed.has("bonus") else ("ready" if all_claimed else "open")}
	return out

## Offline: how far the other members have come this week, and their share each.
func _sample_progress(m: Dictionary, week: int, count: int) -> Array:
	var gs := _gs()
	var others: Array = m["members"].filter(func(x): return not x["me"])
	var weight := 0
	for x in others:
		weight += maxi(1, int(x["score"]))
	var frac := clampf(1.0 - float(gs.week_left()) / 604800.0, 0.0, 1.0)
	var n := alliance_number(String(m["id"]))
	var rows := {}
	var done_by := {}
	var keys := week_keys(String(m["id"]), week)
	for i in range(keys.size()):
		var key: String = keys[i]
		var goal := int(_task_def(key).get("per_member", 1)) * count
		# Each alliance works at its own pace: 75%–102% of its share by the week's end.
		var pace := 0.75 + 0.03 * float(posmod(n * 13 + week * 7 + i * 5, 10))
		var share := float(others.size()) / float(count) if count > 0 else 0.0
		var total := floori(goal * pace * share * frac)
		rows[key] = {"others": total}
		for x in others:
			var part := floori(float(total) * maxi(1, int(x["score"])) / float(maxi(1, weight)))
			var unit_value := maxf(1.0, float(_task_def(key).get("per_member", 1)) / 10.0)
			done_by[x["name"]] = float(done_by.get(x["name"], 0.0)) + float(part) / unit_value
	var board: Array = []
	for name in done_by:
		board.append({"name": name, "amount": roundi(done_by[name]), "me": false})
	board.append({"name": _me_name(), "amount": _my_points(keys), "me": true})
	board.sort_custom(func(x, y): return x["amount"] > y["amount"])
	return [rows, board]

## Contribution points: tenths of one member's share, summed over the week's goals.
func _my_points(keys: Array) -> int:
	var st := _task_state()
	var total := 0.0
	for key in keys:
		total += float(st["mine"].get(key, 0)) / maxf(1.0, float(_task_def(key).get("per_member", 1)) / 10.0)
	return roundi(total)

func _task_state() -> Dictionary:
	var s: Dictionary = _local() if not remote() else _gs().alliance
	var week: int = _gs().week_number()
	var id := String(mine().get("id", ""))
	var st: Dictionary = s.get("tasks", {})
	if int(st.get("week", -1)) != week:
		if did_share(int(st.get("week", -1))):
			s["did_week"] = int(st["week"])
		st = {"week": week, "alliance": id, "mine": {}, "claimed": [], "unsent": {}}
		s["tasks"] = st
	elif String(st.get("alliance", "")) != id:
		# A new alliance: earlier deeds stay with the old one; rewards taken stay taken.
		st["alliance"] = id
		st["mine"] = {}
		st["unsent"] = {}
	return st

## Whether the player did his part of at least one of that week's goals.
func did_share(week: int) -> bool:
	var s: Dictionary = _gs().alliance
	var st: Dictionary = s.get("tasks", {})
	if int(s.get("did_week", -2)) == week:
		return true
	var least := float(task_rules().get("min_share", 0.25))
	return st.has("mine") and int(st.get("week", -1)) == week and st["mine"].keys().any(func(key): return float(st["mine"][key]) >= float(_task_def(key).get("per_member", 1)) * least)

func _on_counted(key: String, n: int) -> void:
	if n <= 0 or not (key in TASK_POOL):
		return
	_note_deed(key, n)

func _note_deed(key: String, n: int) -> void:
	var m := mine()
	if m.is_empty() or not (key in week_keys(String(m["id"]), _gs().week_number())):
		return
	var before := _task_total(key)
	var st := _task_state()
	st["mine"][key] = int(st["mine"].get(key, 0)) + n
	if remote():
		st["unsent"][key] = int(st["unsent"].get(key, 0)) + n
	var after := _task_total(key)
	var goal := _task_goal(key)
	if before < goal and after >= goal and not remote():
		_notice(String(m["id"]), "Görev tamamlandı: %s. Payını yapan herkes ödülünü alabilir." % _task_def(key).get("title", key))
	_done()

func _task_total(key: String) -> int:
	for t in tasks().get("list", []):
		if t["key"] == key:
			return int(t["total"])
	return 0

func _task_goal(key: String) -> int:
	return int(_task_def(key).get("per_member", 1)) * maxi(3, int(mine().get("members", []).size()))

## Gives akçe to the common purse, which is also the week's treasury goal.
func give_treasury(amount: int) -> String:
	var m := mine()
	if m.is_empty():
		return ERRORS["not in an alliance"]
	var err: String = await _gs().yurt.give("akce", amount)
	if err != "":
		return err
	if remote():
		await _flush_tasks()
	return ""

func claim_task(key: String) -> String:
	var t := {}
	for row in tasks().get("list", []):
		if row["key"] == key:
			t = row
	if t.is_empty():
		return TASK_ERRORS["wrong week"]
	match String(t["state"]):
		"claimed":
			return TASK_ERRORS["already claimed"]
		"short":
			return TASK_ERRORS["share too small"]
		"open":
			return TASK_ERRORS["task not done"]
	if remote():
		await _flush_tasks()
		var err := await _task_rpc("alliance_task_claim", {"p_week": int(_gs().week_number()), "p_key": key})
		if err != "":
			return err
	return _take_reward(key, t["reward"])

func claim_bonus() -> String:
	var b: Dictionary = tasks().get("bonus", {})
	if String(b.get("state", "")) != "ready":
		return TASK_ERRORS["already claimed"] if String(b.get("state", "")) == "claimed" else "Önce haftanın üç görevini tamamla."
	if remote():
		var err := await _task_rpc("alliance_task_claim", {"p_week": int(_gs().week_number()), "p_key": "bonus"})
		if err != "":
			return err
	var err_ := _take_reward("bonus", b["reward"])
	_promote_me()
	return err_

## Offline: whoever finishes a whole week's goals is given a post by the governor who leads.
func _promote_me() -> void:
	var a := _find(String(_local().get("mine", ""))) if not remote() else {}
	var me := _member(a, "me")
	if me.is_empty() or me["rank"] == "lider" or me.get("office", "") != "":
		return
	for office in ["serasker", "reis"]:
		if not a["members"].any(func(x): return x.get("office", "") == office):
			_seat(a, me, office)
			_gs()._letter(_member_name(a["members"][0]), "Sana bir makam verdim", "Haftanın bütün görevlerini tamamladın. Bundan böyle ittifakımızda %s makamı senindir." % OFFICES[office]["name"])
			_done()
			return

func _take_reward(key: String, reward: Dictionary) -> String:
	_task_state()["claimed"].append(key)
	_gs()._pay(reward)
	return _done()

func _task_rpc(fn: String, args: Dictionary) -> String:
	var r: Dictionary = await get_node("/root/Online").call_rpc(fn, args)
	if r["code"] >= 300:
		var msg := ""
		if typeof(r.get("data")) == TYPE_DICTIONARY:
			msg = String(r["data"].get("message", ""))
		for k in TASK_ERRORS:
			if msg.contains(k):
				return TASK_ERRORS[k]
		return _error_text(r)
	return ""

## Online: sends this player's counted deeds, then reads the alliance's totals.
func _flush_tasks() -> void:
	if not remote() or mine().is_empty():
		return
	_flush_at = Time.get_ticks_msec() / 1000.0
	var st := _task_state()
	var week: int = _gs().week_number()
	for key in st["unsent"].keys():
		var n := int(st["unsent"][key])
		if n <= 0:
			continue
		var r: Dictionary = await get_node("/root/Online").call_rpc("alliance_task_add", {"p_week": week, "p_key": key, "p_amount": n})
		if r["code"] < 300:
			st["unsent"].erase(key)
	await _fetch_tasks()

func _fetch_tasks() -> void:
	var week: int = _gs().week_number()
	var r: Dictionary = await get_node("/root/Online").call_rpc("alliance_tasks_state", {"p_week": week})
	if r["code"] >= 300 or typeof(r.get("data")) != TYPE_DICTIONARY:
		return
	var rows := {}
	for x in r["data"].get("rows", []):
		rows[String(x["key"])] = {"total": int(x["total"]), "mine": int(x["mine"])}
	var st := _task_state()
	for key in r["data"].get("claimed", []):
		if not st["claimed"].has(String(key)):
			st["claimed"].append(String(key))
	_remote["tasks"] = {"week": week, "rows": rows, "board": r["data"].get("board", []).map(func(x): return {"name": String(x["name"]), "amount": int(x["amount"]), "me": bool(x["me"])})}
	changed.emit()
