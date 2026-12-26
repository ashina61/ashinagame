extends RefCounted
## The strongholds of the sea: sixteen karakols, eight Büyük Hisars over the straits and the Taht.
##  - They open one after another in a season of twelve weeks and are fought for on one evening of
##    the week each. A member sends an army there and leads his own akın when the horn sounds; what
##    he breaks wears the stronghold down. When it falls, the alliance that broke most of it plants
##    its sancak there, and nobody may come for three days.
##  - Who holds one has its power in every town of the alliance, pays its keep from the common purse
##    each week, and may leave soldiers in it.
##  - A held hisar takes a toll from cargo that sails by within three tiles. A ship may always go
##    round or try it by night; warships cannot pay. What is taken lies in its chest until midnight,
##    then goes into the purse; if the hisar falls first, the chest is the victor's.
##  - Every night in a stronghold and every one taken writes glory (şan) for the alliance. After twelve
##    weeks who holds the Taht has won the season: his leader is Cihan Serdarı, his people get an
##    ornament no Tuğra buys, the first three purses a prize. Then every stronghold stands free again
##    and the next season begins. Towns are not touched.
## Offline the other alliances are led by the computer; online the server keeps all of it
## (supabase/migrations/0021_forts.sql, 0022_season.sql). Numbers: data/hisar.json.

const Battle := preload("res://scripts/core/battle.gd")
const Akin := preload("res://scripts/core/akin.gd")
const Yurt := preload("res://scripts/core/yurt.gd")
const DAY := 86400.0
const HOUR := 3600.0
const WEEK := 604800.0
const SPOT := "hisar"
const KINDS := ["karakol", "hisar", "taht"]

var gs: Node
var rules: Dictionary = {}
## {"week0": the week the season began in, "step": how far the evenings and days are told,
##  "holds": {stronghold: see fresh()}, "goal": {kind: where our people go}, "drill": {"open", "close"},
##  "number": of the season, "fame": {alliance: glory}, "past": the seasons that are over, newest first,
##  "told": how many of them the player has been shown}
var data: Dictionary = {}
## What the player chose for the straits on the page he sends from: "" the usual, "pay", "round", "sneak", "pass".
var choice := ""
var _mark := {}

func _init(state: Node) -> void:
	gs = state
	rules = GameData.forts
	data = _blank(0, 0.0)

static func _blank(week0: int, t: float) -> Dictionary:
	return {"week0": week0, "step": t, "holds": {}, "goal": {}, "drill": {}, "number": 1, "fame": {}, "past": [], "told": 0}

static func fresh() -> Dictionary:
	return {"by": "", "since": 0.0, "str": 1.0, "safe": 0.0, "worn": 0, "hits": {}, "last": {}, "chest": {}, "toll": int(GameData.forts["toll"]["start"]), "friends": [], "shut": [], "men": {}, "mates": 0}

func begin(t: float) -> void:
	data = _blank(Yurt._week(t), t)
	_mark = {}

func read(raw: Variant, t: float) -> void:
	begin(t)
	if not raw is Dictionary or not raw.has("week0"):
		return
	data["week0"] = mini(int(raw["week0"]), Yurt._week(t))
	data["step"] = minf(t, float(raw.get("step", t)))
	for key in ["goal", "drill", "fame"]:
		if raw.get(key) is Dictionary:
			data[key] = raw[key].duplicate(true)
	data["number"] = maxi(1, int(raw.get("number", 1)))
	if raw.get("past") is Array:
		data["past"] = raw["past"].filter(func(one): return one is Dictionary and one.get("top") is Array and not one["top"].is_empty()).duplicate(true)
	data["told"] = maxi(0, int(raw.get("told", 0)))
	if raw.get("holds") is Dictionary:
		for id in raw["holds"]:
			if GameData.island_kind(id) == "" or not raw["holds"][id] is Dictionary:
				continue
			var h := fresh()
			for key in h:
				if raw["holds"][id].has(key) and (typeof(raw["holds"][id][key]) == typeof(h[key]) or typeof(h[key]) in [TYPE_INT, TYPE_FLOAT] and typeof(raw["holds"][id][key]) in [TYPE_INT, TYPE_FLOAT]):
					h[key] = raw["holds"][id][key].duplicate(true) if raw["holds"][id][key] is Dictionary or raw["holds"][id][key] is Array else raw["holds"][id][key]
			data["holds"][id] = h

func to_dict() -> Dictionary:
	return data.duplicate(true)

func _al() -> Node:
	return gs.yurt._al()

func _online() -> bool:
	return gs.yurt._online()

# --- Who holds what ---------------------------------------------------------------------------

func kind(id: String) -> Dictionary:
	return rules["kinds"].get(GameData.island_kind(id), {})

func _holds() -> Dictionary:
	return _al()._remote.get("forts", {}) if _online() else data["holds"]

## What is known of a stronghold; one nobody has touched is whole and free.
func hold(id: String) -> Dictionary:
	return _holds().get(id, {}) if _holds().has(id) else fresh()

## The same, to be written into.
func _own(id: String) -> Dictionary:
	if not _holds().has(id):
		_holds()[id] = fresh()
	return _holds()[id]

func mine() -> String:
	if _online():
		return String(_al()._remote.get("mine", {}).get("id", ""))
	return String(gs.alliance.get("mine", ""))

func by(id: String) -> String:
	return String(_holds().get(id, {}).get("by", ""))

func ours(id: String) -> bool:
	return by(id) != "" and by(id) == mine()

## {"id", "tag", "name", "flag", "emblem"} of the alliance in it, or {}.
func holder(id: String) -> Dictionary:
	var who := by(id)
	return {} if who == "" else alliance(who)

func alliance(id: String) -> Dictionary:
	if _online():
		for a in _al()._remote.get("list", []):
			if String(a.get("id", "")) == id:
				return a
		return {}
	for a in gs.alliance.get("alliances", []):
		if a["id"] == id:
			return a
	return {}

## Strongholds an alliance has, of one kind or all.
func held(who: String, of := "") -> Array:
	var out := []
	if who != "":
		for id in GameData.strongholds(of):
			if by(id) == who:
				out.append(id)
	return out

func power(id: String) -> Dictionary:
	return rules["powers"].get(id, kind(id).get("effects", {}))

func bonus(key: String) -> float:
	var sum := 0.0
	var me := mine()
	if me == "":
		return 0.0
	for id in _holds():
		if _holds()[id]["by"] == me and power(id).has(key):
			sum += float(power(id)[key]) * (float(rules["worn_power"]) if int(_holds()[id]["worn"]) > 0 else 1.0)
	return sum

## How whole it can be: a keep that is not paid lets it fall apart.
func _full(h: Dictionary) -> float:
	return maxf(0.25, 1.0 - float(rules["worn_strength"]) * int(h["worn"]))

func strength(id: String) -> float:
	return float(hold(id)["str"])

## The week's keep of one stronghold for an alliance that holds so many.
func keep(id: String, count: int) -> int:
	return roundi(int(kind(id)["upkeep"]) * (1.0 + float(rules["upkeep_more"]) * maxi(0, count - 1)))

func keep_of(who: String) -> int:
	var all := held(who)
	return all.reduce(func(n, id): return n + keep(id, all.size()), 0)

# --- The calendar ------------------------------------------------------------------------------------

func _week0() -> int:
	return int(_al()._remote.get("season0", data["week0"])) if _online() else int(data["week0"])

## 1..12: the week of the season a moment lies in.
func week(t: float) -> int:
	return posmod(Yurt._week(t) - _week0(), int(rules["season_weeks"])) + 1

static func week_start(n: int) -> float:
	return n * WEEK + 4.0 * DAY - 3.0 * HOUR

func _fits(of: String, week_: int) -> bool:
	var k: Dictionary = rules["kinds"][of]
	return float(week_) in k["weeks"] if k.has("weeks") else week_ >= int(k["week"])

## The evening of a kind that is on, or the next one: {"open", "close"}.
func evening(of: String, t: float) -> Dictionary:
	var k: Dictionary = rules["kinds"][of]
	var drill: Dictionary = data["drill"]
	if not drill.is_empty() and float(drill["close"]) > t:
		return drill
	var n: int = Yurt._week(t)
	for i in int(rules["season_weeks"]) + 1:
		var start := week_start(n + i) + int(k["day"]) * DAY
		if start + int(k["hours"][1]) * HOUR > t and _fits(of, posmod(n + i - _week0(), int(rules["season_weeks"])) + 1):
			return {"open": start + int(k["hours"][0]) * HOUR, "close": start + int(k["hours"][1]) * HOUR}
	return {"open": INF, "close": INF}

func fighting(of: String, t := -1.0) -> bool:
	t = gs.now() if t < 0.0 else t
	return float(evening(of, t)["open"]) <= t

## "Bu akşam sürüyor · 2:10" or "Çarşamba 18:00 · 2 gün".
func evening_words(of: String) -> String:
	var t: float = gs.now()
	var e := evening(of, t)
	if float(e["open"]) == INF:
		return "Bu sezon bitti"
	if float(e["open"]) <= t:
		return "Savaş sürüyor: %s kaldı" % gs.format_span(int(float(e["close"]) - t))
	return "%s · %s sonra" % [when(float(e["open"])), gs.format_span(int(float(e["open"]) - t))]

const DAYS := ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]

static func when(t: float) -> String:
	var into := fposmod(t + 3.0 * HOUR - 4.0 * DAY, WEEK)
	return "%s %02d:%02d" % [DAYS[int(into / DAY)], int(fmod(into, DAY) / HOUR), int(fmod(into, HOUR) / 60.0)]

# --- Who stands in it ------------------------------------------------------------------------------------

func level(id: String) -> int:
	return int(kind(id).get("level", 1))

## The men on its walls: its own guard, thinner as it wears down, and who the holders left there.
func force(id: String) -> Dictionary:
	var h := hold(id)
	var out: Dictionary = gs._ai_base(GameData.home_island(), level(id))["units"].duplicate()
	for unit in out:
		out[unit] = maxi(1, roundi(int(out[unit]) * (0.4 + 0.6 * float(h["str"]))))
	out["azap"] = int(out.get("azap", 0)) + int(h["mates"])
	for city in h["men"]:
		for unit in h["men"][city]:
			out[unit] = int(out.get(unit, 0)) + int(h["men"][city][unit])
	return out

func wall(id: String) -> int:
	return maxi(1, roundi(int(kind(id)["wall"]) * (0.5 + 0.5 * strength(id))))

func town(id: String) -> Dictionary:
	var View: GDScript = load("res://scripts/town_view.gd")
	var plots: Dictionary = View.plots_of("hisar:" + id, level(id))
	var gate: String = View.plot_of(plots, "surlar")
	if gate != "":
		plots[gate][1] = wall(id)
	return {"name": GameData.island_brief(id)["name"], "owner": owner_name(id), "plots": plots, "wall": wall(id), "look": load("res://scripts/city_wall.gd").look_of(wall(id))}

func owner_name(id: String) -> String:
	var a := holder(id)
	return "[%s] %s" % [a["tag"], a["name"]] if not a.is_empty() else "Başıboş levent"

## The place as a target, in the shape of a governor's town.
func as_town(id: String) -> Dictionary:
	return {"spot": SPOT, "city": GameData.island_brief(id)["name"], "owner": owner_name(id), "level": level(id), "fort": true}

# --- Sending an army ----------------------------------------------------------------------------------------

## job: "raid" to break it, "guard" to stand in it.
func check(id: String, army: Dictionary, job := "raid", pasha := "") -> String:
	var why := closed(id) if job == "raid" else "" if ours(id) else "Burası sizin değil."
	if why != "":
		return why
	if gs.siege.gate("raid") != gs.Mission.OK:
		return "Bu şehirden şimdi asker çıkamaz."
	if gs.shielded() and job == "raid":
		return "Sultan'ın himayesi altındasın; himaye kalkmadan hisara gidilmez."
	if Battle.count(army) <= 0:
		return "Gönderilecek birlik seç."
	for unit in army:
		if int(army[unit]) < 0 or int(army[unit]) > gs.unit_count(unit) or GameData.unit(unit).get("kind", "") != "land":
			return "Bu kadar birliğin yok."
	if job == "raid" and not Battle.can_fight(army):
		return "Savaşacak birlik yok."
	if gs.ships_for_troops(army) > gs.ships_free():
		return "Bu kadar asker için boşta şayka yok."
	if gs.actions_free() <= 0:
		return "Hamlen kalmadı."
	if job == "raid":
		var e := evening(GameData.island_kind(id), gs.now())
		if gs.now() + way_seconds(id, pasha) > float(e["close"]):
			return "Ordun bu akşama yetişmez."
	return gs.pashas.check_lead(pasha) if pasha != "" else ""

## Why nobody of us may break it now, or "".
func closed(id: String) -> String:
	var of := GameData.island_kind(id)
	var k := kind(id)
	if k.is_empty():
		return "Burası hisar değil."
	if mine() == "":
		return "Hisarlar ittifakların işidir. Önce bir ittifaka katıl."
	if ours(id):
		return "Burası zaten sizin."
	if of == "taht" and held(mine(), "hisar").is_empty():
		return "Taht'a yalnız Büyük Hisar tutan ittifaklar saldırabilir."
	if held(mine(), of).size() >= int(k["most"]):
		return "İttifakınız en fazla %d %s tutabilir." % [int(k["most"]), k["name"]]
	if float(hold(id)["safe"]) > gs.now():
		return "Yeni alındı: %s daha kimse saldıramaz." % gs.format_span(int(float(hold(id)["safe"]) - gs.now()))
	var e := evening(of, gs.now())
	if float(e["open"]) == INF:
		return "Bu sezon için savaşlar bitti."
	if float(e["open"]) - gs.now() > float(rules["early_hours"]) * HOUR:
		return "Savaş akşamı: %s. Ordu en erken %d saat önceden yola çıkar." % [when(float(e["open"])), int(rules["early_hours"])]
	return ""

func way_seconds(id: String, pasha := "") -> int:
	var here: String = gs.city["island"]
	var t := roundi(gs.travel_seconds(here, id) * factor(here, id, true))
	return int(gs.pashas.way(t, pasha)) if pasha != "" else t

func send(id: String, army: Dictionary, job := "raid", pasha := "") -> String:
	gs.advance()
	var why := check(id, army, job, pasha)
	if why != "":
		return why
	var sent: Dictionary = gs._take_home(army)
	gs._launch("fort", id, SPOT, {}, gs.ships_for_troops(sent), "")
	var m: Dictionary = gs.missions[-1]
	m["units"] = sent
	m["fleet"] = {}
	m["job"] = job
	gs.pashas.lead(pasha, m)
	gs.army_changed.emit()
	gs.missions_changed.emit()
	return ""

func arrive(m: Dictionary) -> void:
	var id: String = m["island"]
	var t := float(m["arrive"])
	var city: int = gs.city_index(m["from"])
	var name_: String = GameData.island_brief(id)["name"]
	if m.get("job", "raid") == "guard":
		if not ours(id):
			gs.add_news("serasker", "%s artık bizim değil; muhafızlar geri dönüyor." % name_, t, city)
			return
		var men: Dictionary = hold(id)["men"].get(m["from"], {})
		for unit in m["units"]:
			men[unit] = int(men.get(unit, 0)) + int(m["units"][unit])
		hold(id)["men"][m["from"]] = men
		if _online():
			_al()._rpc("fort_guard", {"p_fort": id, "p_city": m["from"], "p_units": m["units"]})
		m["units"] = {}
		gs.add_news("serasker", "Muhafızların %s surlarında yerini aldı." % name_, t, city)
		return
	if mine() == "" or ours(id) or float(hold(id)["safe"]) > t:
		gs.add_news("serasker", "%s önünde savaş bitmiş; ordun geri dönüyor." % name_, t, city)
		return
	var e := evening(GameData.island_kind(id), t)
	m["battle"] = Battle.start(m["units"], force(id), wall(id), level(id), gs.battle_bonus(gs.pashas.leader(m)))
	m["phase"] = "siege"
	m["akin"] = true
	m["next_round"] = float(e["close"])
	gs.add_news("serasker", "Ordun %s önünde otağ kurdu. %s" % [name_, "Akını yönetmeye gel!" if float(e["open"]) <= t else "Savaş borusu %s çalacak." % when(float(e["open"]))], t, city)

## The army stands there and may begin.
func ready(m: Dictionary) -> bool:
	return fighting(GameData.island_kind(m["island"]))

func open(m: Dictionary) -> RefCounted:
	if not ready(m):
		return null
	var id: String = m["island"]
	var a := Akin.new()
	a.setup(m["units"], force(id), level(id), gs.battle_bonus(gs.pashas.leader(m)), hash(m["id"]) % 100000, town(id), gs.battle_sky(m["id"]))
	return a

## The evening is over and nobody came to lead: the Serasker did.
func alone(m: Dictionary, t: float) -> void:
	finish(m, t, Battle.fight(m["units"], force(m["island"]), wall(m["island"]), gs.battle_bonus(gs.pashas.leader(m)), {}, level(m["island"])))

## An akın on a stronghold is over: what it broke counts for our alliance.
func finish(m: Dictionary, t: float, fight: Dictionary) -> void:
	var id: String = m["island"]
	var pct := 0.0
	var points := 0
	if fight.has("akin"):
		pct = float(fight["akin"]["pct"])
		points = roundi(pct * float(rules["led_points"]))
	else:
		pct = 100.0 if fight["won"] else 60.0 * Battle.count(fight["defender"]["lost"]) / maxf(1.0, Battle.count(fight["defender"]["start"]))
		points = roundi(pct * float(rules["auto_points"]))
	for key in ["led", "akin", "akin_begun", "battle", "sea"]:
		m.erase(key)
	m["units"] = fight["attacker"]["end"]
	m["phase"] = "back"
	m["back"] = t + gs._home_trip(m)
	var city: int = gs.city_index(m["from"])
	var name_: String = GameData.island_brief(id)["name"]
	var foe := owner_name(id)
	var fell := false
	if _online():
		_al()._rpc("fort_raid", {"p_fort": id, "p_points": points})
	elif not ours(id) and float(hold(id)["safe"]) <= t:
		fell = _hit(id, mine(), points, t)
	var words := "%s surlarından %d gedik puanı söktün. Kalan güç: %%%d." % [name_, points, ceili(strength(id) * 100.0)]
	if fell:
		words = "%s düştü! " % name_ + ("Burcuna ittifakının sancağı dikildi." if ours(id) else "En çok yıkan [%s] oldu, sancak onların." % holder(id).get("tag", "?"))
	var report: Dictionary = gs._new_report("raid", t, {
		"island": id, "spot": SPOT, "target": name_, "owner": foe, "level": level(id), "from": gs.cities[city]["name"] if city >= 0 else "",
		"mode": "hisar", "won": fight["won"], "landed": true, "land": fight, "sea": {}, "loot": {}, "words": words, "points": points, "taken": fell and ours(id)})
	m["report"] = report["id"]
	gs.pashas.fought(report, gs.pashas.leader(m))
	gs._add_report(report)
	gs._dirty = true
	gs.missions_changed.emit()
	gs.army_changed.emit()

## Brings our soldiers home from a stronghold.
func recall(id: String) -> void:
	gs.advance()
	if _online():
		var r: Dictionary = await _al().get_node("/root/Online").call_rpc("fort_recall", {"p_fort": id})
		if r["code"] >= 300 or not r["data"] is Dictionary:
			return
		_own(id)["men"] = r["data"]
	_send_home(id, gs.now())
	gs.missions_changed.emit()

func _send_home(id: String, t: float) -> void:
	var h := hold(id)
	for city in h["men"]:
		var i: int = gs.city_index(city)
		if i < 0 or Battle.count(h["men"][city]) == 0:
			continue
		var way: int = gs.travel_seconds(id, gs.cities[i]["island"])
		gs.missions.append({"id": "m_%d" % gs._next_id, "kind": "fort", "job": "guard", "from": city, "to": "", "island": id, "spot": SPOT, "cargo": {}, "ships": 0,
			"units": h["men"][city], "fleet": {}, "depart": t, "load": 0, "arrive": t, "back": t + way, "phase": "back"})
		gs._next_id += 1
	h["men"] = {}
	gs._dirty = true

## Our soldiers have no business in a stronghold that is not ours: who left his alliance gets them back.
func bring_back() -> void:
	if _online():
		return      # the server says who comes home
	for id in data["holds"]:
		if not hold(id)["men"].is_empty() and not ours(id):
			_send_home(id, gs.now())

func men(id: String) -> int:
	return hold(id)["men"].values().reduce(func(n, army): return n + Battle.count(army), 0)

## Where the members go on the evenings: the leader and the Kethüda show it.
func check_goal(id: String) -> String:
	if not gs.yurt.keeper():
		return "Hedefi lider ya da Kethüda gösterir."
	var why := closed(id)
	return "" if why.begins_with("Savaş akşamı") else why

func set_goal(id: String) -> String:
	var why := check_goal(id)
	if why != "":
		return why
	if _online():
		return await _al()._rpc("fort_goal", {"p_fort": id})
	data["goal"][GameData.island_kind(id)] = id
	_al()._notice(mine(), "Bu haftanın hedefi: %s. Savaş akşamı: %s." % [GameData.island_brief(id)["name"], when(float(evening(GameData.island_kind(id), gs.now())["open"]))])
	_changed()
	return ""

func goal(of: String) -> String:
	return String((_al()._remote.get("fort_goals", {}) if _online() else data["goal"]).get(of, ""))

# --- The evening -----------------------------------------------------------------------------------------------

## Breaks a piece out of it for an alliance; true when it fell.
func _hit(id: String, who: String, points: int, t: float) -> bool:
	if who == "" or points <= 0:
		return false
	var h := _own(id)
	h["hits"][who] = int(h["hits"].get(who, 0)) + points
	h["str"] = float(h["str"]) - points / float(kind(id)["strength"])
	if float(h["str"]) > 0.0:
		return false
	# The one who broke most, unless he has as many as he may.
	var best := ""
	for a in h["hits"]:
		if held(a, GameData.island_kind(id)).size() < int(kind(id)["most"]) and (best == "" or int(h["hits"][a]) > int(h["hits"][best])):
			best = a
	if best == "":
		h["str"] = 0.05
		return false
	_take(id, best, t)
	return true

func _take(id: String, who: String, t: float) -> void:
	var h := _own(id)
	var was: String = h["by"]
	var name_: String = GameData.island_brief(id)["name"]
	if was == mine() and was != "":
		_send_home(id, t)
		gs.add_news("serasker", "%s elimizden çıktı! Sağ kalan muhafızlar eve dönüyor." % name_, t)
	fame_for(who, int(rules["season"]["take"][GameData.island_kind(id)]))
	h.merge({"by": who, "since": t, "str": float(rules["new_strength"]), "safe": t + float(rules["calm_days"]) * DAY, "worn": 0, "last": h["hits"], "hits": {}, "men": {}, "mates": 0,
		"toll": int(rules["toll"]["start"]), "friends": [], "shut": []}, true)
	if data["goal"].get(GameData.island_kind(id), "") == id:
		data["goal"].erase(GameData.island_kind(id))
	if who == mine():
		var line := "%s alındı: burcunda ittifakımızın sancağı dalgalanıyor!" % name_
		gs.add_news("serasker", line, t)
		_al()._notice(who, line)
	else:
		gs.add_news("serasker", "%s düştü: artık [%s] %s ittifakının." % [name_, alliance(who).get("tag", "?"), alliance(who).get("name", "")], t)
	_lift(id, t)
	_changed()

## Whoever still stood before its walls goes home.
func _lift(id: String, t: float) -> void:
	for m in gs.missions:
		if m["kind"] == "fort" and m["island"] == id and m["phase"] == "siege" and not m.has("led"):
			for key in ["akin", "akin_begun", "battle"]:
				m.erase(key)
			m["phase"] = "back"
			m["back"] = t + gs._home_trip(m)

## Where the computer's people go: near their yurt, not where they may not.
func _aim(who: String, of: String, t: float) -> String:
	if who == mine() and goal(of) != "" and by(goal(of)) != who and float(hold(goal(of))["safe"]) <= t:
		return goal(of)
	if held(who, of).size() >= int(rules["kinds"][of]["most"]) or of == "taht" and held(who, "hisar").is_empty():
		return ""
	var home: String = alliance(who).get("hearth", {}).get("island", "")
	var best := ""
	var least := INF
	var mood: int = gs.fermans.mood(who)
	var serdar := crowned_at(t)
	for id in GameData.strongholds(of):
		if by(id) == who or float(hold(id)["safe"]) > t:
			continue
		var d := (GameData.island_distance(home, id) if home != "" else 20.0) + absi(hash("%s:%s:%d" % [who, id, week(t)])) % 9 + (6.0 if by(id) != "" else 0.0) + (float(gs.fermans.rules["grudge_tiles"]) * mood if by(id) != "" and by(id) == serdar else 0.0)
		if d < least:
			least = d
			best = id
	return best

## One hour of an evening: the governors of every alliance break a little.
func _assault(of: String, t: float) -> void:
	for a in gs.alliance.get("alliances", []):
		var men_: int = a["members"].filter(func(m): return m["id"] != "me").size()
		var at := _aim(a["id"], of, t)
		if men_ == 0 or at == "":
			continue
		var points: float = men_ * float(rules["ai"]["points"]) * randf_range(0.6, 1.3) * (1.0 + float(rules["ai"]["per_week"]) * week(t)) * (float(rules["ai"]["taht"]) if of == "taht" else 1.0) * gs.fermans.weight(a["id"])
		var h := hold(at)
		if h["by"] != "":
			# Who stands inside makes it dearer.
			points /= 1.0 + (gs._force({"azap": int(h["mates"])}) + _men_force(h)) / maxf(1.0, gs._force(gs._ai_base(GameData.home_island(), level(at))["units"]))
		if ours(at):
			_bleed(h, points)
		_hit(at, a["id"], roundi(points), t)

func _men_force(h: Dictionary) -> float:
	return h["men"].values().reduce(func(n, army): return n + gs._force(army), 0.0)

func _bleed(h: Dictionary, points: float) -> void:
	var share := points / 100.0 * float(rules["guard"]["dies_pct"]) / 100.0
	for city in h["men"]:
		for unit in h["men"][city]:
			h["men"][city][unit] = maxi(0, int(h["men"][city][unit]) - roundi(int(h["men"][city][unit]) * share + randf() * 0.49))

func _close(of: String, t: float) -> void:
	for id in GameData.strongholds(of):
		if not data["holds"].has(id):
			continue
		var h := hold(id)
		if h["by"] != "" and not ours(id):
			# Who came against them finds their strait shut until the next evening.
			h["shut"] = [mine()] if h["hits"].has(mine()) and mine() != "" else []
		if h["hits"].is_empty():
			continue
		var name_: String = GameData.island_brief(id)["name"]
		if ours(id):
			gs.add_news("serasker", "%s bu akşam dayandı. Kalan gücü %%%d, muhafızların %d." % [name_, ceili(float(h["str"]) * 100.0), men(id)], t)
		elif h["hits"].has(mine()):
			gs.add_news("serasker", "%s düşmedi ama gücü %%%d kaldı. İttifakımız %d gedik puanı söktü." % [name_, ceili(float(h["str"]) * 100.0), int(h["hits"][mine()])], t)
		h["last"] = h["hits"]
		h["hits"] = {}
	_changed()

# --- Straits -------------------------------------------------------------------------------------------------------

## The first held hisar whose waters the straight way crosses: {"id", "ours", "free", "shut", "toll"} or {}.
func strait(from: String, to: String) -> Dictionary:
	if from == to or from == "" or to == "":
		return {}
	var a := Vector2(GameData.island_grid(from))
	var b := Vector2(GameData.island_grid(to))
	var best := ""
	var near := INF
	for id in GameData.strongholds("hisar"):
		if by(id) == "" or id == to or id == from:
			continue
		var at := Vector2(GameData.island_grid(id))
		var on := Geometry2D.get_closest_point_to_segment(at, a, b)
		if on.distance_to(at) <= float(rules["toll"]["radius"]) and on.distance_to(a) < near:
			near = on.distance_to(a)
			best = id
	if best == "":
		return {}
	var h := hold(best)
	return {"id": best, "ours": ours(best), "free": ours(best) or mine() in h["friends"] or gs.shielded(), "shut": not ours(best) and mine() != "" and mine() in h["shut"], "toll": int(h["toll"])}

## The ways past it: [{"id", "name", "about", "factor"}]. Going round is always open.
func ways(s: Dictionary, war: bool) -> Array:
	if s.is_empty() or s["ours"]:
		return []
	var r: Dictionary = rules["toll"]
	var out := []
	if war:
		if not s["shut"]:
			out.append({"id": "pass", "name": "Boğazdan geç", "about": "Yol %20 uzar, hisarın sahibi haber alır", "factor": float(r["pass"])})
	elif not s["shut"]:
		out.append({"id": "pay", "name": "Boğazdan geç", "about": "Sizden vergi alınmaz" if s["free"] or s["toll"] == 0 else "Yükün %%%d'i vergi" % s["toll"], "factor": 1.0})
	out.append({"id": "round", "name": "Dolaş", "about": "Yol %25 uzar" + (", kimse görmez" if war else ", vergi yok"), "factor": float(r["round"])})
	if not war and not s["free"] and not s["shut"]:
		out.append({"id": "sneak", "name": "Gece sız", "about": "Yakalanırsan yükün %%%d'i gider" % int(r["fine"]), "factor": 1.0})
	return out

func way(s: Dictionary, war: bool, wish := "") -> Dictionary:
	var all := ways(s, war)
	for w in all:
		if w["id"] == (wish if wish != "" else choice):
			return w
	return all[0] if not all.is_empty() else {}

## What the straits do to the length of a voyage.
func factor(from: String, to: String, war: bool) -> float:
	var s := strait(from, to)
	return 1.0 if s.is_empty() else float(rules["toll"]["own"]) if s["ours"] else float(way(s, war)["factor"])

const CARGO := ["transport", "gift"]
const WAR := ["raid", "occupy", "blockade", "deploy", "support", "fort"]

## A voyage sets out: pays, goes round or steals by. Changes the mission.
func sail(m: Dictionary, from: String, t: float) -> void:
	var war: bool = m["kind"] in WAR
	if not war and not m["kind"] in CARGO:
		return
	var s := strait(from, m["island"])
	if s.is_empty():
		choice = ""
		return
	var w := way(s, war)
	choice = ""
	m["arrive"] = float(m["depart"]) + float(m["load"]) + (float(m["arrive"]) - float(m["depart"]) - float(m["load"])) * (float(rules["toll"]["own"]) if s["ours"] else float(w["factor"]))
	m["back"] = float(m["arrive"]) + (float(m["arrive"]) - float(m["depart"]) - float(m["load"]))
	if s["ours"] or w["id"] == "round":
		return
	if w["id"] == "pass":
		m["warned"] = s["id"]
		return
	if s["free"]:
		return
	var pct := int(s["toll"])
	var word := "vergi"
	if w["id"] == "sneak":
		if randf() >= float(rules["toll"]["caught"]):
			m["strait"] = [s["id"], "gece", {}]
			return
		pct = int(rules["toll"]["fine"])
		word = "ceza"
	var lost := {}
	for res in m["cargo"]:
		var n := floori(int(m["cargo"][res]) * pct / 100.0)
		if n > 0:
			m["cargo"][res] = int(m["cargo"][res]) - n
			lost[res] = n
			if not _online():
				hold(s["id"])["chest"][res] = float(hold(s["id"])["chest"].get(res, 0.0)) + n
	if _online() and not lost.is_empty():
		_al()._rpc("fort_pay", {"p_fort": s["id"], "p_goods": lost})
	m["strait"] = [s["id"], word, lost]

## Told when the ship is in: what the strait cost.
func landed(m: Dictionary, t: float) -> void:
	if not m.has("strait"):
		return
	var name_: String = GameData.island_brief(m["strait"][0])["name"]
	var lost: Dictionary = m["strait"][2]
	var goods := ", ".join(lost.keys().map(func(r): return "%s %s" % [gs.format_amount(int(lost[r])), GameData.resource_name(r).to_lower()]))
	var city: int = gs.city_index(m["from"])
	if m["strait"][1] == "gece":
		gs.add_news("kethuda", "Şaykan gece karanlığında %s önünden görünmeden geçti." % name_, t, city)
	elif goods != "":
		gs.add_news("kethuda", ("%s önünde vergi ödendi: %s." if m["strait"][1] == "vergi" else "%s nöbetçileri şaykayı yakaladı: ceza %s.") % [name_, goods], t, city)
	m.erase("strait")

## Men of a town whose friends saw the army in their strait stand ready.
func warned(m: Dictionary, units: Dictionary) -> Dictionary:
	var friends: Array = alliance(by(m.get("warned", ""))).get("members", []) if m.has("warned") else []
	var owner_: String = gs.neighbor_at(m["island"], m["spot"]).get("owner", "")
	if owner_ == "" or not friends.any(func(f): return f["id"] == "ai:" + owner_ or f.get("name", "") == owner_):
		return units
	var out := units.duplicate()
	for unit in out:
		out[unit] = ceili(int(out[unit]) * (1.0 + float(rules["toll"]["warned_pct"]) / 100.0))
	return out

## An enemy fleet that comes for us through a strait of ours is seen, and slowed.
func watch(m: Dictionary) -> void:
	var s := strait(m["origin"], m["island"])
	if s.is_empty() or not s["ours"]:
		return
	var way_: float = float(gs.travel_seconds(m["origin"], m["island"])) * (float(rules["toll"]["pass"]) - 1.0)
	m["arrive"] = float(m["arrive"]) + way_
	m["back"] = m["arrive"]
	gs.add_news("serasker", "Düşman filosu boğazda! %s %s önünden geçiyor; hisarın topları yolunu %s uzattı." % [m["owner"], GameData.island_brief(s["id"])["name"], gs.format_span(int(way_))], float(m["depart"]), gs.city_index(m["to"]))

## The leader's orders for a strait: how much, who is free, who may not pass.
func check_orders(id: String) -> String:
	if not ours(id) or GameData.island_kind(id) != "hisar":
		return "Burası sizin değil."
	return "" if gs.yurt._leader() else "Boğazın emrini lider verir."

func order(id: String, toll: int, friends: Array, shut: Array) -> String:
	var why := check_orders(id)
	if why != "":
		return why
	toll = clampi(toll, 0, int(rules["toll"]["most"]))
	if _online():
		why = await _al()._rpc("fort_orders", {"p_fort": id, "p_toll": toll, "p_friends": friends, "p_shut": shut})
		if why != "":
			return why
	hold(id).merge({"toll": toll, "friends": friends.duplicate(), "shut": shut.filter(func(a): return not a in friends)}, true)
	_changed()
	return ""

## Is one of the evenings on this very day?
func war_day(t: float) -> bool:
	return KINDS.any(func(of): return floorf((float(evening(of, t)["open"]) + 3.0 * HOUR) / DAY) == floorf((t + 3.0 * HOUR) / DAY))

## What a day of ships brings at this toll: a dear strait is a quiet one, and friends and foes stay away.
func traffic(id: String) -> Dictionary:
	var h := hold(id)
	var r: Dictionary = rules["toll"]
	var toll := int(h["toll"])
	var share := toll / 5.0 * (1.0 - 0.04 * toll) / 0.8 * maxf(0.2, 1.0 - 0.12 * (h["friends"].size() + h["shut"].size()))
	var goods: Array = Yurt.GOODS.slice(1)
	return {"akce": roundi(float(r["traffic"]["akce"]) * share), goods[absi(hash(id)) % goods.size()]: roundi(float(r["traffic"]["good"]) * share)}

# --- Time ------------------------------------------------------------------------------------------------------------

## The next moment after `t` at which something happens: {"at", "do": [[what, kind], ...]}.
func _next(t: float) -> Dictionary:
	var six := (floorf((t + 3.0 * HOUR) / (6.0 * HOUR)) + 1.0) * 6.0 * HOUR - 3.0 * HOUR
	var out := {"at": six, "do": [["watch", ""]]}
	for of in KINDS:
		var e := evening(of, t)
		if float(e["open"]) == INF:
			continue
		var at := float(e["open"])
		var what := "open"
		if at <= t:
			at = minf(float(e["close"]), float(e["open"]) + (floorf((t - float(e["open"])) / HOUR) + 1.0) * HOUR)
			what = "close" if at >= float(e["close"]) else "hour"
		if at < float(out["at"]):
			out = {"at": at, "do": [[what, of]]}
		elif at == float(out["at"]):
			out["do"].append([what, of])
	return out

func _coming() -> Dictionary:
	if _mark.is_empty():
		_mark = _next(float(data["step"]))
	return _mark

func next_event(t: float) -> float:
	return INF if _online() else maxf(t, float(_coming()["at"]))

func tick(t: float) -> void:
	if _online():
		return
	if t - float(data["step"]) > 60.0 * DAY:
		# Away for months: the last sixty days are told, and of what lay before only that a season ended.
		var from := t - 60.0 * DAY
		if Yurt._week(from) - int(data["week0"]) >= int(rules["season_weeks"]):
			end_season(week_start(int(data["week0"]) + int(rules["season_weeks"])))
			data["week0"] = Yurt._week(from) - (week(from) - 1)
		data["step"] = from
		_mark = {}
	while float(_coming()["at"]) <= t:
		var m := _coming()
		var at := float(m["at"])
		for one in m["do"]:
			match one[0]:
				"open":
					_open(one[1], at)
				"hour":
					_assault(one[1], at)
				"close":
					_assault(one[1], at)
					_close(one[1], at)
				"watch":
					_watch(at)
		data["step"] = at
		if not data["drill"].is_empty() and float(data["drill"]["close"]) <= at:
			data["drill"] = {}
		_mark = {}

func _open(of: String, t: float) -> void:
	if mine() == "" or t < gs.now() - 5.0 * HOUR:
		return
	var at := _aim(mine(), of, t)
	gs.add_news("serasker", "Savaş borusu çaldı! %s savaşları başladı%s." % [{"karakol": "Karakol", "hisar": "Büyük Hisar", "taht": "Taht"}[of], ", bizimkiler %s önünde" % GameData.island_brief(at)["name"] if at != "" else ""], t)

## Every six hours the ships' tolls fall into the chests; at midnight they go to the purses, the
## walls are mended, and on Monday the keep is paid.
func _watch(t: float) -> void:
	var midnight := is_zero_approx(fposmod(t + 3.0 * HOUR, DAY))
	for id in data["holds"]:
		var h: Dictionary = data["holds"][id]
		if h["by"] != "" and alliance(h["by"]).is_empty():
			h["by"] = ""
		if not h["men"].is_empty() and not ours(id):
			_send_home(id, t)      # we left the alliance
		if h["by"] != "" and GameData.island_kind(id) == "hisar":
			var came := traffic(id)
			for res in came:
				h["chest"][res] = float(h["chest"].get(res, 0.0)) + float(came[res]) / 4.0
		if midnight:
			if h["by"] != "":
				fame_for(h["by"], int(rules["season"]["night"][GameData.island_kind(id)]))
				_empty_chest(id, h, t)
				h["mates"] = mini(int(h["mates"]) + int(rules["ai"]["mates"]) * alliance(h["by"]).get("members", []).size(), int(gs._ai_base(GameData.home_island(), level(id))["units"]["azap"]))
			h["str"] = minf(maxf(_full(h), float(h["str"])), float(h["str"]) + float(rules["heal_per_day"]))
	if midnight and is_zero_approx(fposmod(t - week_start(0), WEEK)):
		if week(t) == 1 and Yurt._week(t) > int(data["week0"]):
			end_season(t)
		else:
			_pay_keep(t)
	if midnight:
		gs.fermans.night(t)

func _empty_chest(id: String, h: Dictionary, t: float) -> void:
	var a := alliance(h["by"])
	if a.is_empty():
		return
	var purse: Dictionary = gs.yurt.hearth(a)
	for res in h["chest"]:
		var n := int(h["chest"][res])
		if n > 0:
			gs.yurt._put(purse, "", "%s vergisi" % GameData.island_brief(id)["name"], res, n, t)
	h["chest"] = {}

func _pay_keep(t: float) -> void:
	for a in gs.alliance.get("alliances", []):
		var all := held(a["id"])
		for id in all:
			var bill := {"akce": keep(id, all.size())}
			var purse: Dictionary = gs.yurt.hearth(a)
			var h := hold(id)
			var name_: String = GameData.island_brief(id)["name"]
			if gs.yurt.has(purse, bill):
				gs.yurt._spend(purse, bill, "%s bakımı" % name_, t)
				h["worn"] = maxi(0, int(h["worn"]) - 1)
			else:
				h["worn"] = mini(3, int(h["worn"]) + 1)
				h["str"] = minf(float(h["str"]), _full(h))
				if a["id"] == mine():
					gs.add_news("defterdar", "%s bakımı ödenemedi! Kasada %s akçe yok; surları dökülüyor, faydası yarıya indi." % [name_, gs.format_amount(int(bill["akce"]))], t)

# --- The season -------------------------------------------------------------------------------------------------------

func number() -> int:
	return int(_al()._remote.get("season_no", 1)) if _online() else int(data["number"])

## When the season is over.
func season_end(t: float) -> float:
	return week_start(Yurt._week(t) - week(t) + 1 + int(rules["season_weeks"]))

func _fame() -> Dictionary:
	return _al()._remote.get("fame", {}) if _online() else data["fame"]

func fame(who: String) -> int:
	return int(_fame().get(who, 0))

func fame_for(who: String, n: int) -> void:
	if who != "" and n > 0:
		data["fame"][who] = int(data["fame"].get(who, 0)) + n

## The alliances with any glory, the first first. Who holds the Taht stands above all.
func table() -> Array:
	var out: Array = _fame().keys().filter(func(id): return int(_fame()[id]) > 0 and not alliance(id).is_empty())
	var lord := by("taht")
	out.sort_custom(func(a, b): return a == lord if (a == lord) != (b == lord) else fame(a) > fame(b) if fame(a) != fame(b) else a < b)
	return out

## The seasons that are over, newest first: {"no", "at", "taht": was it held, "lord": the leader's name,
## "top": [{"id", "tag", "name", "flag", "emblem", "fame"}], "place": ours, 0 if we were not in it, "led": did we lead}.
func past() -> Array:
	return _al()._remote.get("seasons", []) if _online() else data["past"]

## The alliance whose leader is Cihan Serdarı: it holds the Taht, or won the last season and nobody has the Taht yet.
func crowned() -> String:
	return crowned_at(gs.clock())

func crowned_at(t: float) -> String:
	var lord := by("taht")
	if lord != "" or past().is_empty() or week(t) >= int(rules["kinds"]["taht"]["week"]):
		return lord
	return String(past()[0]["top"][0]["id"])

## The player's title, or "".
func title() -> String:
	return String(rules["season"]["title"]) if mine() != "" and gs.yurt._leader() and crowned() == mine() else ""

func _head_of(a: Dictionary) -> String:
	for m in a.get("members", []):
		if m.get("rank", "") == "lider":
			return gs.profile["name"] if m["id"] == "me" else _al()._member_name(m)
	return a.get("name", "")

## Twelve weeks are over: the Serdar is named, the purses get their prizes, everything stands free again.
func end_season(t: float) -> void:
	var best := table()
	var me := mine()
	if not best.is_empty():
		var prizes: Array = rules["season"]["prizes"]
		var one := {"no": int(data["number"]), "at": t, "taht": by("taht") != "", "lord": _head_of(alliance(best[0])), "top": [], "place": best.find(me) + 1, "led": best[0] == me and gs.yurt._leader()}
		for i in mini(prizes.size(), best.size()):
			var a := alliance(best[i])
			one["top"].append({"id": a["id"], "tag": a["tag"], "name": a["name"], "flag": int(a.get("flag", -1)), "emblem": String(a.get("emblem", "")), "fame": fame(best[i])})
			gs.yurt._put(gs.yurt.hearth(a), "", "%d. sezon ödülü" % one["no"], "akce", int(prizes[i]), t)
		data["past"].push_front(one)
		if data["past"].size() > int(rules["season"]["book"]):
			data["past"].resize(int(rules["season"]["book"]))
		gs.add_news("serasker", "%d. sezon bitti! %s [%s] %s ittifakının. Lideri %s artık %s." % [one["no"], "Taht" if one["taht"] else "Taht boş kaldı; zafer en şanlı", one["top"][0]["tag"], one["top"][0]["name"], one["lord"], rules["season"]["title"]], t)
		if best[0] == me and me != "":
			gs.give_ornament(rules["season"]["ornament"])
	for id in data["holds"]:
		if ours(id):
			_empty_chest(id, hold(id), t)
		if not hold(id)["men"].is_empty():
			_send_home(id, t)
		_lift(id, t)
	data.merge({"holds": {}, "goal": {}, "fame": {}, "number": int(data["number"]) + 1}, true)
	gs.add_news("serasker", "%d. sezon başladı: bütün hisarlar başıboş. Şehirler olduğu gibi duruyor." % int(data["number"]), t)
	_changed()

## A season ended and the player has not been shown it yet.
func unseen() -> bool:
	return not past().is_empty() and int(past()[0]["no"]) > int(data["told"])

func seen() -> void:
	if unseen():
		data["told"] = int(past()[0]["no"])
		gs._dirty = true

## Our hisars from which our own soldiers can go on to the Taht: [stronghold, ...].
func camps() -> Array:
	return held(mine(), "hisar").filter(func(id): return men(id) > 0)

func march_seconds(from: String) -> int:
	return gs.travel_seconds(from, "taht")

func check_march(from: String) -> String:
	if not ours(from) or men(from) == 0:
		return "%s içinde askerin yok." % GameData.island_brief(from)["name"]
	var why := closed("taht")
	if why != "":
		return why
	if not hold(from)["men"].values().any(func(army): return Battle.can_fight(army)):
		return "Savaşacak birlik yok."
	if gs.now() + march_seconds(from) > float(evening("taht", gs.now())["close"]):
		return "Askerlerin bu akşama yetişmez."
	return ""

## The guards of a held hisar set out for the Taht: a short way, and no ships of the town are needed.
func march(from: String) -> String:
	gs.advance()
	var why := check_march(from)
	if why != "":
		return why
	if _online():
		var r: Dictionary = await _al().get_node("/root/Online").call_rpc("fort_recall", {"p_fort": from})
		if r["code"] >= 300 or not r["data"] is Dictionary:
			return "Bağlantı yok."
		_own(from)["men"] = r["data"]
	var h := hold(from)
	var t: float = gs.now()
	for city in h["men"]:
		if gs.city_index(city) < 0 or Battle.count(h["men"][city]) == 0:
			continue
		gs.missions.append({"id": "m_%d" % gs._next_id, "kind": "fort", "job": "raid", "from": city, "to": "", "island": "taht", "spot": SPOT, "cargo": {}, "ships": 0,
			"units": h["men"][city], "fleet": {}, "depart": t, "load": 0, "arrive": t + march_seconds(from), "back": t + march_seconds(from) * 2, "phase": "out"})
		gs._next_id += 1
	h["men"] = {}
	gs._dirty = true
	gs.missions_changed.emit()
	_changed()
	return ""

func _changed() -> void:
	gs._memo.clear()
	gs._dirty = true
	if _al() != null:
		_al().changed.emit()

## The admin panel: war horns at once, for two hours.
func drill() -> void:
	gs.advance()
	data["drill"] = {"open": gs.now(), "close": gs.now() + 2.0 * HOUR}
	_mark = {}
	_changed()

## The admin panel: the season is over this very moment, and the next one begins with this week.
func drill_end() -> void:
	gs.advance()
	end_season(gs.now())
	data["week0"] = Yurt._week(gs.now())
	_mark = {}
