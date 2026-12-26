extends RefCounted
## The home island of an alliance (yurt), the walled külliye in its middle and the common purse (kasa).
##  - Where three members live the leader raises the alliance's sancak: the free places of the
##    island are then for members only. One yurt per alliance, one alliance per yurt.
##  - Four houses rise in the külliye, one at a time, over weeks, paid from the purse; every member
##    has their gift: full in a town on the yurt or close by, half in one far away.
##  - An island with nobody but members on it is a whole yurt (tam yurt): paved roads and a gift more.
##  - Donations stay in the purse. The leader and the Kethüda spend them; nobody can take them home.
##    A fifth of the akçe that came in is shared out at the week's end among who did his share.
## Offline all of it stands in the alliance's record under "hearth" (scripts/net/alliance.gd); online
## the server keeps it (supabase/migrations/0020_hearth.sql). Numbers: data/yurt.json.

const GOODS := ["akce", "kereste", "mermer", "kahve", "cini", "guherchile"]
const DAY := 86400.0

var gs: Node
var rules: Dictionary = {}

func _init(state: Node) -> void:
	gs = state
	rules = GameData.hearth

static func fresh(t: float) -> Dictionary:
	return {"island": "", "stock": {}, "works": {}, "now": {}, "log": [], "week": 0.0, "week_no": -1, "boosts": {}, "aided": {}, "fed": t, "gave": 0}

# --- Whose ------------------------------------------------------------------------------------

func _al() -> Node:
	return gs.get_node_or_null("/root/Alliance") if gs.is_inside_tree() else null

func _online() -> bool:
	return _al() != null and _al().remote()

## The record of our alliance: the kept one offline, the last fetched one online; {} without one.
func _record() -> Dictionary:
	if _online():
		return _al()._remote["mine"]
	var id := String(gs.alliance.get("mine", ""))
	if id != "":
		for a in gs.alliance.get("alliances", []):
			if a["id"] == id:
				return a
	return {}

## The hearth of a record, put right where something is missing.
func hearth(a: Dictionary) -> Dictionary:
	if a.is_empty():
		return fresh(gs.now())
	if not a.get("hearth") is Dictionary:
		a["hearth"] = fresh(gs.now())
	var h: Dictionary = a["hearth"]
	if not h.has("fed") or not h.has("boosts"):
		h.merge(fresh(gs.now()))
	return h

func ours() -> Dictionary:
	return hearth(_record())

func home() -> String:
	return String(ours()["island"])

## Every yurt of the sea: {island: {"id", "tag", "name", "flag", "emblem", "ours", "stage", "whole", "works"}}.
func all() -> Dictionary:
	if _online():
		return _al()._remote.get("yurts", {})
	var out := {}
	for a in gs.alliance.get("alliances", []):
		var h: Dictionary = a.get("hearth", {})
		if String(h.get("island", "")) != "":
			out[h["island"]] = {"id": a["id"], "tag": a["tag"], "name": a["name"], "flag": int(a.get("flag", -1)), "emblem": a.get("emblem", ""),
				"ours": a["id"] == String(gs.alliance.get("mine", "")), "stage": stage(h), "whole": whole(a), "works": h["works"]}
	return out

func on(island: String) -> Dictionary:
	return all().get(island, {})

## Free places of another alliance's yurt are not for us.
func reserved(island: String) -> bool:
	if _online():
		var y := on(island)
		return not y.is_empty() and not y["ours"]
	for a in gs.alliance.get("alliances", []):
		if a["id"] != String(gs.alliance.get("mine", "")) and a.get("hearth", {}).get("island", "") == island:
			return true
	return false

## Members with a town on an island; the player counts once, wherever his towns there stand.
func living(a: Dictionary, island: String) -> int:
	var n := 0
	for m in a.get("members", []):
		if m["id"] == "me" or m.get("me", false):
			n += 1 if gs.cities.any(func(c): return c["island"] == island) else 0
		elif _online():
			n += 1 if m.get("island", "") == island else 0
		else:
			n += 1 if island in _isles(String(m["id"]).trim_prefix("ai:")) else 0
	return n

## Every island a governor has a town on.
var _where := {}
func _isles(owner: String) -> Array:
	if _where.is_empty():
		for id in GameData.first_island_ids():
			for n in GameData.island_brief(id).get("neighbors", []):
				if not _where.has(n["owner"]):
					_where[n["owner"]] = []
				if not id in _where[n["owner"]]:
					_where[n["owner"]].append(id)
	return _where.get(owner, [])

## Nobody but members on the island: every governor there and we, if we live there.
func whole(a: Dictionary) -> bool:
	if _online():
		return bool(hearth(a).get("whole", false))
	var island := String(a.get("hearth", {}).get("island", ""))
	if island == "" or living(a, island) < int(rules["need"]):
		return false
	var ids := {}
	for m in a["members"]:
		ids[m["id"]] = true
	if not ids.has("me") and gs.cities.any(func(c): return c["island"] == island):
		return false
	return strangers(a, island).is_empty()

## Governors of the island who are not in the alliance.
func strangers(a: Dictionary, island: String) -> Array:
	var out: Array = []
	for n in GameData.island_data(island).get("neighbors", []):
		var who := String(n["owner"])
		if not a.get("members", []).any(func(m): return m["id"] == "ai:" + who or m.get("name", "") == who):
			out.append(who)
	return out

# --- The külliye ----------------------------------------------------------------------------------

func work(id: String) -> Dictionary:
	for w in rules["works"]:
		if w["id"] == id:
			return w
	return {}

func level(h: Dictionary, id: String) -> int:
	return int(h.get("works", {}).get(id, 0))

func levels(h: Dictionary) -> int:
	return rules["works"].reduce(func(n, w): return n + level(h, w["id"]), 0)

## 1 tents behind a palisade, 2 the stone külliye, 3 the great külliye with its sancaks.
func stage(h: Dictionary) -> int:
	var n := levels(h)
	return rules["stages"].filter(func(need): return n >= int(need)).size()

func cost(id: String, to: int) -> Dictionary:
	var out := {}
	for res in work(id).get("cost", {}):
		out[res] = roundi(float(work(id)["cost"][res]) * pow(float(rules["growth"]), to - 1))
	return out

func seconds(to: int) -> float:
	return float(rules["days"][clampi(to, 1, rules["days"].size()) - 1]) * DAY

func has(h: Dictionary, bill: Dictionary) -> bool:
	for res in bill:
		if float(h["stock"].get(res, 0.0)) < float(bill[res]):
			return false
	return true

## More places for members in the Kervansaray of the külliye.
func places(a: Dictionary) -> int:
	return level(a.get("hearth", {}), "kervansaray") * int(work("kervansaray")["effects"]["members"])

# --- What it gives ----------------------------------------------------------------------------------

## The gift of the külliye for the town on the screen, war preparations and the whole yurt included.
func bonus(key: String) -> float:
	var a := _record()
	var h: Dictionary = a.get("hearth", {})
	if h.is_empty():
		return 0.0
	var sum := 0.0
	var here := String(gs.city.get("island", "")) if not gs.cities.is_empty() else ""
	for w in rules["works"]:
		if w["effects"].has(key):
			sum += float(w["effects"][key]) * level(h, w["id"]) * reach(h, here)
	for pr in rules["prep"]:
		if pr["effects"].has(key) and float(h["boosts"].get(pr["id"], 0.0)) > gs.now():
			sum += float(pr["effects"][key])
	if rules["whole"].has(key) and here == h["island"] and here != "" and whole(a):
		sum += float(rules["whole"][key])
	return sum

## 1 for a town on the yurt or beside it, half for one far away, 0 without a yurt.
func reach(h: Dictionary, island: String) -> float:
	if String(h.get("island", "")) == "":
		return 0.0
	return 1.0 if GameData.island_distance(island, h["island"]) <= float(rules["near"]) else float(rules["far_share"])

# --- Who may -------------------------------------------------------------------------------------------

## The leader and the Kethüda hold the keys of the purse.
func keeper() -> bool:
	var m: Dictionary = _al().mine() if _al() != null else {}
	return m.get("rank", "") == "lider" or m.get("office", "") == "kethuda"

func _leader() -> bool:
	return _al() != null and _al().rank() == "lider"

const NOT_YOU := "Kasanın anahtarı liderle Kethüda'da."

# --- Raising the sancak ------------------------------------------------------------------------------

## What an island needs to become our yurt: [{"name", "ok"}].
func needs(island: String) -> Array:
	var a := _record()
	var other := on(island)
	return [
		{"id": "lider", "name": "Yurdu ittifakın lideri ilan eder", "ok": _leader()},
		{"id": "uye", "name": "Adada en az %d üye yaşasın (şimdi %d)" % [int(rules["need"]), living(a, island)], "ok": living(a, island) >= int(rules["need"])},
		{"id": "bos", "name": "Ada başka bir ittifakın yurdu olmasın" + (": [%s]" % other["tag"] if not other.is_empty() and not other["ours"] else ""), "ok": other.is_empty()},
	]

## Islands with members on them, the fullest first: [{"island", "members"}].
func candidates() -> Array:
	var a := _record()
	var seen := {}
	for m in a.get("members", []):
		var at: Array = gs.cities.map(func(c): return c["island"]) if m["id"] == "me" or m.get("me", false) else [m.get("island", "")] if _online() else _isles(String(m["id"]).trim_prefix("ai:"))
		for id in at:
			if id != "" and GameData.island_kind(id) == "" and id != home():
				seen[id] = living(a, id)
	var ids := seen.keys()
	ids.sort_custom(func(x, y): return seen[x] > seen[y] or seen[x] == seen[y] and x < y)
	return ids.map(func(id): return {"island": id, "members": seen[id]})

func check_declare(island: String) -> String:
	if _record().is_empty():
		return "Bir ittifakta değilsin."
	if GameData.island_data(island).is_empty() or GameData.island_kind(island) != "":
		return "Burası yurt olmaz."
	for n in needs(island):
		if not n["ok"]:
			return n["name"] + "."
	if home() != "" and float(ours()["stock"].get("akce", 0.0)) < move_price():
		return "Taşınmak için kasada %s akçe olmalı." % gs.format_amount(move_price())
	return ""

## The first yurt costs nothing; to move it, külliye and all, is dear.
func move_price() -> int:
	return int(rules["move"]["akce"]) + levels(ours()) * int(rules["move"]["per_level"])

func declare(island: String) -> String:
	var why := check_declare(island)
	if why != "":
		return why
	if _online():
		return await _al()._rpc("hearth_declare", {"p_island": island})
	var a := _record()
	var h := hearth(a)
	var first: bool = h["island"] == ""
	if not first:
		_spend(h, {"akce": move_price()}, "Yurdun taşınması")
	h["island"] = island
	var isle: String = GameData.island_brief(island)["name"]
	_al()._notice(a["id"], ("%s ittifakımızın yurdu oldu. Boş yerleri artık yalnız bizim üyelerimizin." if first else "Yurdumuz ve külliyemiz %s adasına taşındı.") % isle)
	_changed()
	return ""

# --- The purse --------------------------------------------------------------------------------------------

func stock(res: String) -> int:
	return floori(float(ours()["stock"].get(res, 0.0)))

## Goods or akçe from the town on the screen into the purse. Akçe also fills the week's treasury task.
func give(res: String, n: int) -> String:
	var a := _record()
	if a.is_empty():
		return "Bir ittifakta değilsin."
	if not res in GOODS or n <= 0:
		return "Ne kadar vereceğini seç."
	if gs.amount(res) < n:
		return "Elinde o kadar %s yok paşam." % GameData.resource_name(res)
	if res != "akce" and (gs.siege.occupied() or gs.siege.port_shut()):
		return "Limanın ya da şehrin düşman elinde."
	if _online():
		gs.resources[res] -= float(n)
		var why: String = await _al()._rpc("hearth_give", {"p_res": res, "p_amount": n})
		if why != "":
			gs.resources[res] += float(n)
			return why
	else:
		gs.resources[res] -= float(n)
		_put(hearth(a), _al()._me_name(), "bağışladı", res, n, gs.now())
	if res == "akce":
		_al()._note_deed("hazine", n)
	_changed()
	return ""

## Into the purse, with a line in its book.
func _put(h: Dictionary, who: String, what: String, res: String, n: int, t: float) -> void:
	h["stock"][res] = float(h["stock"].get(res, 0.0)) + n
	if res == "akce":
		h["week"] = float(h["week"]) + n
	_note(h, t, who, what, {res: n}, 1)

func _spend(h: Dictionary, bill: Dictionary, what: String, t := -1.0, who := "") -> void:
	for res in bill:
		h["stock"][res] = float(h["stock"].get(res, 0.0)) - float(bill[res])
	_note(h, gs.now() if t < 0.0 else t, who, what, bill, -1)

## A line of the book: {"at", "who", "what", "goods", "way": 1 in, -1 out}. Newest first.
func _note(h: Dictionary, t: float, who: String, what: String, goods: Dictionary, way: int) -> void:
	h["log"].push_front({"at": t, "who": who, "what": what, "goods": goods.duplicate(), "way": way})
	while h["log"].size() > int(rules["log"]):
		h["log"].pop_back()

func check_begin(id: String) -> String:
	var h := ours()
	var to := level(h, id) + 1
	if work(id).is_empty() or _record().is_empty():
		return "Böyle bir yapı yok."
	if h["island"] == "":
		return "Önce ittifakın yurdu ilan edilmeli."
	if to > int(rules["top"]):
		return "En yüksek seviyede."
	if not h["now"].is_empty():
		return "Külliyede aynı anda bir yapı yükselir."
	if not keeper():
		return NOT_YOU
	if not has(h, cost(id, to)):
		return "Kasada yeterli mal yok."
	return ""

func begin(id: String) -> String:
	var why := check_begin(id)
	if why != "":
		return why
	if _online():
		return await _al()._rpc("hearth_begin", {"p_work": id})
	_start(_record(), id, gs.now())
	_changed()
	return ""

func _start(a: Dictionary, id: String, t: float) -> void:
	var h := hearth(a)
	var to := level(h, id) + 1
	_spend(h, cost(id, to), "%s %d. seviye" % [work(id)["name"], to], t)
	h["now"] = {"id": id, "start": t, "until": t + seconds(to)}

func left() -> int:
	return maxi(0, ceili(float(ours()["now"].get("until", 0.0)) - gs.now()))

func prep(id: String) -> Dictionary:
	for x in rules["prep"]:
		if x["id"] == id:
			return x
	return {}

func boost_left(id: String) -> int:
	return maxi(0, ceili(float(ours()["boosts"].get(id, 0.0)) - gs.now()))

func prepare(id: String) -> String:
	var h := ours()
	if prep(id).is_empty() or _record().is_empty():
		return "Böyle bir hazırlık yok."
	if boost_left(id) > 0:
		return "Zaten hazır."
	if not keeper():
		return NOT_YOU
	if not has(h, prep(id)["cost"]):
		return "Kasada yeterli mal yok."
	if _online():
		return await _al()._rpc("hearth_prepare", {"p_kind": id})
	_spend(h, prep(id)["cost"], prep(id)["name"])
	h["boosts"][id] = gs.now() + float(prep(id)["hours"]) * 3600.0
	_al()._notice(_record()["id"], "%s kuruldu: bir gün boyunca bütün üyelerin ordusuna." % prep(id)["name"])
	_changed()
	return ""

## A town of ours was sacked: the purse sends goods to mend it, so often a week. Returns what came.
func mend(city: int, t: float) -> Dictionary:
	var a := _record()
	var h := ours()
	if a.is_empty():
		return {}
	if _online():
		_mend_online(city)
		return {}
	var week := _week(t)
	var book: Dictionary = h["aided"]
	if int(book.get("week", -1)) != week:
		book = {"week": week, "n": {}}
		h["aided"] = book
	if int(book["n"].get("me", 0)) >= int(rules["aid"]["per_week"]) or not has(h, rules["aid"]["goods"]):
		return {}
	book["n"]["me"] = int(book["n"].get("me", 0)) + 1
	_spend(h, rules["aid"]["goods"], "Onarım yardımı: %s" % _al()._me_name(), t)
	for res in rules["aid"]["goods"]:
		gs.cities[city]["resources"][res] = float(gs.cities[city]["resources"].get(res, 0.0)) + float(rules["aid"]["goods"][res])
	gs.add_news("kethuda", "İttifak kasasından %s için onarım malzemesi geldi." % gs.cities[city]["name"], t, city)
	return rules["aid"]["goods"]

func _mend_online(city: int) -> void:
	if await _al()._rpc("hearth_aid", {}) == "" and city < gs.cities.size():
		for res in rules["aid"]["goods"]:
			gs.cities[city]["resources"][res] = float(gs.cities[city]["resources"].get(res, 0.0)) + float(rules["aid"]["goods"][res])
		gs.add_news("kethuda", "İttifak kasasından %s için onarım malzemesi geldi." % gs.cities[city]["name"], -1.0, city)
		_changed()

# --- Time -------------------------------------------------------------------------------------------------------

static func _week(t: float) -> int:
	return floori((t + 3 * 3600 - 4 * DAY) / 604800.0)

func next_event(t: float) -> float:
	var h: Dictionary = _record().get("hearth", {})
	if h.is_empty():
		return INF
	var next := INF
	if not h["now"].is_empty():
		next = maxf(t, float(h["now"]["until"]))
	for id in h["boosts"]:
		if float(h["boosts"][id]) > t:
			next = minf(next, float(h["boosts"][id]))
	return next

func tick(t: float) -> void:
	if _online():
		return
	var mine := String(gs.alliance.get("mine", ""))
	for a in gs.alliance.get("alliances", []):
		if a.get("hearth") is Dictionary:
			_live(a, t, a["id"] == mine)

## Days of an alliance: governors bring their gifts, houses are finished, the week is shared out.
func _live(a: Dictionary, t: float, own: bool) -> void:
	var h := hearth(a)
	h["fed"] = maxf(float(h["fed"]), t - float(rules["ai"]["catch_up_days"]) * DAY)
	while true:
		var done := float(h["now"].get("until", INF))
		var dawn := float(h["fed"]) + DAY
		if minf(done, dawn) > t:
			break
		if done <= dawn:
			_finish(a, h, done, own)
		else:
			h["fed"] = dawn
			_feed(a, h, dawn)
		_ai_builds(a, h, minf(done, dawn))
	var week := _week(t)
	if int(h["week_no"]) != week:
		if int(h["week_no"]) >= 0:
			_share(a, h, t, own)
		h["week_no"] = week
		h["week"] = 0.0

func _finish(a: Dictionary, h: Dictionary, t: float, own: bool) -> void:
	var id: String = h["now"]["id"]
	var before := stage(h)
	h["works"][id] = level(h, id) + 1
	h["now"] = {}
	if own:
		var grown := stage(h) > before
		gs.add_news("kethuda", "İttifak külliyesinde %s %d. seviye oldu.%s" % [work(id)["name"], level(h, id), " Külliye büyüdü!" if grown else ""], t)
		_al()._notice(a["id"], "%s %d. seviyeye çıktı." % [work(id)["name"], level(h, id)])

## The governors' daily gift: a little akçe and one good, in turn.
func _feed(a: Dictionary, h: Dictionary, t: float) -> void:
	var men: Array = a["members"].filter(func(m): return m["id"] != "me")
	if men.is_empty():
		return
	var who: String = men[int(h["gave"]) % men.size()].get("name", "Üyeler")
	var good: String = GOODS[1 + int(h["gave"]) % (GOODS.size() - 1)]
	h["gave"] = int(h["gave"]) + 1
	_put(h, who if men.size() == 1 else "%s ve arkadaşları" % who, "bağışladı", "akce", int(rules["ai"]["akce"]) * men.size(), t)
	_put(h, who if men.size() == 1 else "%s ve arkadaşları" % who, "bağışladı", good, int(rules["ai"]["good"]) * men.size(), t)

## A governor who leads spends as soon as something can be paid, the smallest house first.
func _ai_builds(a: Dictionary, h: Dictionary, t: float) -> void:
	if h["island"] == "" or not h["now"].is_empty() or not a["members"].any(func(m): return m["rank"] == "lider" and m["id"] != "me"):
		return
	var ids: Array = rules["works"].map(func(w): return w["id"]).filter(func(id): return level(h, id) < int(rules["top"]))
	ids.sort_custom(func(x, y): return level(h, x) < level(h, y))
	for id in ids:
		if has(h, cost(id, level(h, id) + 1)):
			_start(a, id, t)
			return

## Part of the week's akçe goes back to who did his share of the week's tasks.
func _share(a: Dictionary, h: Dictionary, t: float, own: bool) -> void:
	var pot := floori(float(h["week"]) * float(rules["share"]))
	var earned: bool = own and _al() != null and _al().did_share(int(h["week_no"]))
	var heads: int = a["members"].filter(func(m): return m["id"] != "me").size() + int(earned)
	if pot < heads or heads == 0 or float(h["stock"].get("akce", 0.0)) < pot:
		return
	_spend(h, {"akce": pot}, "Haftanın payı: %d üye" % heads, t)
	if earned:
		take_share(pot / heads, t)

## Our part of the week, into the payitaht.
func take_share(part: int, t := -1.0) -> void:
	gs.cities[0]["resources"]["akce"] = float(gs.cities[0]["resources"].get("akce", 0.0)) + part
	gs.add_news("defterdar", "İttifak kasasından haftanın payı geldi: %s akçe." % gs.format_amount(part), t, 0)
	gs._dirty = true

func _changed() -> void:
	gs._dirty = true
	gs.resources_changed.emit()
	if _al() != null:
		_al().changed.emit()

# --- The governors' own yurts ---------------------------------------------------------------------------

## Once in a game every sample alliance gathers: three of its people live on one island, its yurt,
## and its külliye has begun. Governors come from those who are free.
func gather(s: Dictionary) -> void:
	if s.has("gathered"):
		return
	s["gathered"] = true
	var taken := {GameData.home_island(): true}
	for c in gs.cities:
		taken[c["island"]] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(gs.game_id) + ":yurt")
	for a in s["alliances"]:
		if not a.get("sample", false) or String(a.get("hearth", {}).get("island", "")) != "":
			continue
		var best := ""
		var most := 0
		for island in GameData.world.get("islands", []):
			if taken.has(island["id"]):
				continue
			var there := 0
			var seen := {}
			for n in island["neighbors"]:
				if seen.has(n["owner"]):
					continue
				seen[n["owner"]] = true
				if a["members"].any(func(m): return m["id"] == "ai:" + n["owner"]):
					there += 10
				elif n["owner"] in s["spare"]:
					there += 1 if there % 10 < 3 else 0
			if there > most and there / 10 + there % 10 >= int(rules["need"]):
				most = there
				best = island["id"]
		if best == "":
			continue
		taken[best] = true
		for n in GameData.island_data(best)["neighbors"]:
			if living(a, best) < int(rules["need"]) and n["owner"] in s["spare"]:
				s["spare"].erase(n["owner"])
				a["members"].append({"id": "ai:" + n["owner"], "name": n["owner"], "rank": "uye", "score": rng.randi_range(18, 160)})
		var h := hearth(a)
		h["island"] = best
		var span: Array = rules["ai"]["start_levels"]
		for i in rng.randi_range(int(span[0]), int(span[1])):
			var id: String = rules["works"][rng.randi_range(0, rules["works"].size() - 1)]["id"]
			h["works"][id] = mini(2, level(h, id) + 1)
