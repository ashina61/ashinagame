extends RefCounted
## Invitations into an alliance, both ways: ours to a governor or a player, and another
## alliance's to us. Offline the governors answer by how they stand to the player; online the
## same calls go to supabase/migrations/0016_alliance_invites.sql. Kept by scripts/net/alliance.gd.

const WAITING_MAX := 5
const ANSWER := 120.0            # seconds until a governor answers
const AGAIN := 86400.0           # who said no is not asked again for a day
const FIRST_CALL := 900.0        # the first alliance writes to a player without one
const CALL_EVERY := 86400.0
const NEAR := 6.0                # how far governors are looked for, in sea squares
const CALL_LASTS := 172800.0
const ERRORS := {
	"already invited": "Ona zaten davet yazdın, cevabı bekleniyor.",
	"too many invitations": "Aynı anda en fazla %d davet bekletebilirsin." % WAITING_MAX,
	"no such invitation": "Bu davet artık yok.",
	"no such player": "Bu adda bir oyuncu yok.",
	"not yourself": "Kendini davet edemezsin.",
	"member already": "Zaten ittifakınızda.",
}

var al: Node   # /root/Alliance

func _init(alliance: Node) -> void:
	al = alliance

func _gs() -> Node:
	return al._gs()

func _box(key: String) -> Array:
	var s: Dictionary = al._local()
	if typeof(s.get(key)) != TYPE_ARRAY:
		s[key] = []
	return s[key]

# --- Ours -------------------------------------------------------------------------

## Waiting invitations of our alliance: [{name, at}].
func sent() -> Array:
	return al._remote.get("sent", []) if al.remote() else _box("invites")

func waiting(who: String) -> bool:
	return sent().any(func(x): return x["name"] == who)

## Why this governor cannot be invited now, or "". Online the server decides.
func check(who: String) -> String:
	var m: Dictionary = al.mine()
	if m.is_empty():
		return al.ERRORS["not in an alliance"]
	if not al.can("decide"):
		return al.ERRORS["not allowed"]
	if m["members"].any(func(x): return x["name"] == who):
		return ERRORS["member already"]
	if waiting(who):
		return ERRORS["already invited"]
	if int(m["members"].size()) >= int(m.get("capacity", al.CAP)):
		return "İttifakta boş yer yok. Genel sekmesinden diplomasi puanı aktarıp yer aç."
	if sent().size() >= WAITING_MAX:
		return ERRORS["too many invitations"]
	if not al.remote() and _gs().now() < float(al._local().get("refused", {}).get(who, 0.0)):
		return "Davetini yeni geri çevirdi; yarın yine sorabilirsin."
	return ""

## Percent: a governor on our islands, a treaty and a big alliance help; a grudge does not.
## Whoever leads another alliance stays with it.
func chance(who: String) -> int:
	var gs := _gs()
	var theirs: Dictionary = al.of_owner(who)
	if not theirs.is_empty() and al._member(al._find(theirs["id"]), "ai:" + who).get("rank", "uye") != "uye":
		return 0
	var c := 40
	if gs.has_treaty(who):
		c += 30
	var town: Dictionary = gs.allies.town_of(who)
	if not town.is_empty() and gs.cities.any(func(x): return x["island"] == town["island"]):
		c += 15
	c += mini(20, int(al.mine().get("members", []).size()) * 2)
	if not theirs.is_empty():
		c -= 30
	if gs.grudge_left(who) > 0:
		c -= 60
	return clampi(c, 0, 95)

static func chance_word(pct: int) -> String:
	return "Gelmez" if pct <= 0 else "Zor gelir" if pct < 35 else "Kararsız" if pct < 65 else "Gelmesi yakın"

## Governors who could be called, the likeliest first: [{owner, city, island, level, chance, tag}].
func candidates(most := 6) -> Array:
	var gs := _gs()
	var here := {}
	for c in gs.cities:
		here[c["island"]] = true
	var out: Array = []
	var members: Array = al.mine().get("members", []).map(func(x): return x["name"])
	for isl in GameData.world.get("islands", []):
		if not here.has(isl["id"]) and GameData.island_distance(gs.city.get("island", ""), isl["id"]) > NEAR:
			continue
		for n in isl.get("neighbors", []):
			var who := String(n["owner"])
			if who in members or waiting(who) or out.any(func(x): return x["owner"] == who) or gs.now() < float(al._local().get("refused", {}).get(who, 0.0)):
				continue
			var c := chance(who)
			if c > 0:
				out.append({"owner": who, "city": n["city"], "island": isl["id"], "level": int(n["level"]), "chance": c, "tag": al.of_owner(who).get("tag", "")})
	out.sort_custom(func(a, b): return a["chance"] > b["chance"] or a["chance"] == b["chance"] and a["level"] > b["level"])
	return out.slice(0, most)

func invite(who: String) -> String:
	who = who.strip_edges()
	if who == "":
		return "Kimi davet edeceğini yaz."
	var err := check(who)
	if err != "":
		return err
	if al.remote():
		return await al._rpc("alliance_invite", {"p_name": who})
	if _gs().allies.town_of(who).is_empty():
		return ERRORS["no such player"]
	var t: float = _gs().now()
	_box("invites").append({"name": who, "at": t, "answer_at": t + ANSWER})
	al._notice(al.mine()["id"], "%s ittifaka davet edildi." % who)
	return al._done()

func take_back(who: String) -> String:
	if al.remote():
		return await al._rpc("alliance_uninvite", {"p_name": who})
	al._local()["invites"] = _box("invites").filter(func(x): return x["name"] != who)
	return al._done()

# --- Theirs -----------------------------------------------------------------------

## Alliances that called us: [{alliance, tag, name, by, at}].
func got() -> Array:
	if al.remote():
		return al._remote.get("got", [])
	var out: Array = []
	for c in _box("calls"):
		var a: Dictionary = al._find(c["alliance"])
		if not a.is_empty():
			out.append({"alliance": a["id"], "tag": a["tag"], "name": a["name"], "by": c["by"], "at": c["at"], "flag": int(a.get("flag", -1)), "emblem": a.get("emblem", "")})
	return out

func answer(id: String, yes: bool) -> String:
	if al.remote():
		return await al._rpc("alliance_answer_invite", {"p_alliance": int(id), "p_accept": yes})
	if not _box("calls").any(func(c): return c["alliance"] == id):
		return ERRORS["no such invitation"]
	if yes:
		var err: String = al.requirement()
		if err != "":
			return err
		if not al.mine().is_empty():
			return al.ERRORS["already in an alliance"]
		var a: Dictionary = al._find(id)
		if a["members"].size() >= al._capacity(a):
			return al.ERRORS["alliance full"]
		a["members"].append({"id": "me", "rank": "uye"})
		al._enter(id)
		al._notice(id, "%s ittifaka katıldı." % al._me_name())
		al._say_later(id, 4.0, "Davetimizi kırmadın, hoş geldin %s!" % al._me_name())
		al._local()["calls"] = []
	else:
		al._local()["calls"] = _box("calls").filter(func(c): return c["alliance"] != id)
	return al._done()

# --- The governors' side -----------------------------------------------------------

## True when something changed.
func tick(t: float) -> bool:
	var s: Dictionary = al._local()
	var touched := false
	for x in _box("invites").duplicate():
		if t < float(x["answer_at"]):
			continue
		s["invites"].erase(x)
		touched = true
		_reply(x["name"], t)
	if String(s.get("mine", "")) == "" and al.requirement() == "":
		if not s.has("next_call"):
			s["next_call"] = t + FIRST_CALL
		if t >= float(s["next_call"]):
			s["next_call"] = t + CALL_EVERY
			touched = _call(t) or touched
	var stale := _box("calls").filter(func(c): return t - float(c["at"]) > CALL_LASTS or String(s.get("mine", "")) != "")
	if not stale.is_empty():
		s["calls"] = _box("calls").filter(func(c): return not c in stale)
		touched = true
	return touched

func _reply(who: String, t: float) -> void:
	var a: Dictionary = al._find(String(al._local().get("mine", "")))
	if a.is_empty():
		return
	var yes: bool = posmod(hash("%s:%s:%d" % [_gs().game_id, who, int(t / AGAIN)]), 100) < chance(who) and a["members"].size() < al._capacity(a)
	if not yes:
		var no: Dictionary = al._local().get("refused", {})
		no[who] = t + AGAIN
		al._local()["refused"] = no
		_gs()._letter(who, "İttifak davetine cevap", "Davetin için sağ ol paşam, ama şimdilik kendi yolumda kalacağım." if _gs().grudge_left(who) <= 0 else "Dün toprağıma göz dikenin sofrasına oturmam.")
		return
	var score := 40
	var theirs: Dictionary = al.of_owner(who)
	if not theirs.is_empty():
		var old: Dictionary = al._find(theirs["id"])
		var row: Dictionary = al._member(old, "ai:" + who)
		score = int(row.get("score", score))
		old["members"].erase(row)
	al._local().get("spare", []).erase(who)
	a["members"].append({"id": "ai:" + who, "name": who, "rank": "uye", "score": score})
	al._notice(a["id"], "%s ittifaka katıldı." % who)
	al._say_later(a["id"], 3.0, "Davetinize geldim. Bu sancağın altında birlikteyiz.", who)
	_gs()._letter(who, "Davetini kabul ettim", "Artık aynı ittifaktayız. Şehrimi Üyeler sekmesinde bulursun.")
	_gs().allies.settle_up()

## The alliance with the most members on our islands writes first.
func _call(t: float) -> bool:
	var gs := _gs()
	var best := {}
	var most := -1
	for a in al._local()["alliances"]:
		if a["members"].is_empty() or a["members"].size() >= al._capacity(a) or _box("calls").any(func(c): return c["alliance"] == a["id"]):
			continue
		var near: int = a["members"].filter(func(m):
			var town: Dictionary = gs.allies.town_of(String(m.get("name", "")))
			return not town.is_empty() and gs.cities.any(func(c): return c["island"] == town["island"])).size()
		if near > most:
			most = near
			best = a
	if best.is_empty():
		return false
	var by: String = al._member_name(best["members"][0])
	_box("calls").append({"alliance": best["id"], "by": by, "at": t})
	gs._letter(by, "%s ittifakından davet" % best["name"], "Şehrinin namını duyduk paşam. Sancağımızın altına gelirsen birbirimizi koruruz. Cevabını İttifak sayfasından verebilirsin.")
	return true
