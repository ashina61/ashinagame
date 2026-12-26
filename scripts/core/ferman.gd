extends RefCounted
## The orders (ferman) of Cihan Serdarı, the lord of the Taht:
##  - Six honours. Whoever carries one is helped by it for a week; anybody may be given one, also a
##    man of another alliance, and one man carries only one.
##  - Three blows. A rival is held back for two days, and then left in peace for five. Nobody of his
##    own alliance, and nobody under the Sultan's protection.
##  - The same order can be given again after a day. When the Taht changes hands, all of them are void.
## Offline the other Serdars give theirs at midnight, the player's may fall on the governors: an
## honoured alliance is stronger at the strongholds and leaves those of the Serdar alone, a struck
## one is weaker and comes for them. Online: supabase/migrations/0023_fermans.sql. Numbers: data/ferman.json.

const DAY := 86400.0
const HOUR := 3600.0

var gs: Node
var rules: Dictionary = {}
## {"lord": the alliance whose Serdar gave them, "given": {order: {"to", "name", "tag", "of", "at", "until"}},
##  "spared": {person: until when nothing may strike him again}}
var data: Dictionary = {}

func _init(state: Node) -> void:
	gs = state
	rules = GameData.fermans
	data = _blank()

static func _blank() -> Dictionary:
	return {"lord": "", "given": {}, "spared": {}}

func read(raw: Variant) -> void:
	data = _blank()
	if not raw is Dictionary:
		return
	data["lord"] = String(raw.get("lord", ""))
	if raw.get("given") is Dictionary:
		for id in raw["given"]:
			var g: Variant = raw["given"][id]
			if rules["orders"].has(id) and g is Dictionary and g.has_all(["to", "name", "tag", "of", "at", "until"]):
				data["given"][id] = {"to": String(g["to"]), "name": String(g["name"]), "tag": String(g["tag"]), "of": String(g["of"]), "at": float(g["at"]), "until": float(g["until"])}
	if raw.get("spared") is Dictionary:
		for who in raw["spared"]:
			data["spared"][who] = float(raw["spared"][who])

func to_dict() -> Dictionary:
	return data.duplicate(true)

func _al() -> Node:
	return gs.get_node_or_null("/root/Alliance")

func _online() -> bool:
	return gs.forts._online()

func _all() -> Dictionary:
	return _al()._remote.get("fermans", {}) if _online() else data["given"]

# --- Who has what ------------------------------------------------------------------------------------

func ids(kind := "") -> Array:
	return rules["orders"].keys().filter(func(id): return kind == "" or rules["orders"][id]["kind"] == kind)

func def(id: String) -> Dictionary:
	return rules["orders"].get(id, {})

func me() -> String:
	return gs.get_node("/root/Online").user_id if _online() else "me"

## May the player give orders?
func can() -> bool:
	return gs.forts.title() != ""

## Who the Serdar is: {"name", "alliance"}, or {}.
func serdar() -> Dictionary:
	var a: Dictionary = gs.forts.alliance(gs.forts.crowned())
	if a.is_empty():
		return {}
	return {"name": String(_al()._remote.get("serdar", a.get("name", ""))) if _online() else gs.forts._head_of(a), "alliance": a}

## Who carries it now: {"to", "name", "tag", "of", "at", "until"}, or {}.
func given(id: String) -> Dictionary:
	var g: Dictionary = _all().get(id, {})
	return g if not g.is_empty() and float(g["until"]) > gs.clock() else {}

## The orders that lie on somebody, of one kind or all.
func on(who: String, kind := "") -> Array:
	return ids(kind).filter(func(id): return given(id).get("to", "") == who)

## The title somebody bears before the whole world: the Serdar's own, or the honour he gave.
## {"name", "icon", "lord"}, or {}.
func rank_of(who: String, mine := false) -> Dictionary:
	var lord := serdar()
	if not lord.is_empty() and (can() if mine else lord["name"] == who):
		return {"name": String(gs.forts.rules["season"]["title"]), "icon": "kupa", "lord": true}
	for id in ids("honour"):
		var g := given(id)
		if not g.is_empty() and (g["to"] == me() if mine else g["to"] != me() and String(g["name"]) == who):
			return {"name": def(id)["name"], "icon": def(id)["icon"], "lord": false}
	return {}

func bonus(key: String) -> float:
	var sum := 0.0
	if not _all().is_empty():
		for id in on(me()):
			sum += float(def(id)["effects"].get(key, 0.0))
	return sum

## How a governor's alliance stands to the Serdar: one for each honour, minus one for each blow.
func mood(alliance_id: String) -> int:
	var sum := 0
	for id in _all():
		if given(id).get("of", "") == alliance_id:
			sum += 1 if def(id)["kind"] == "honour" else -1
	return sum

## How much of its usual strength such an alliance brings to the strongholds.
func weight(alliance_id: String) -> float:
	var sum := 1.0
	for id in data["given"]:
		if given(id).get("of", "") == alliance_id:
			sum += float(rules["honour_points"]) if def(id)["kind"] == "honour" else -float(rules["blow_points"])
	return sum

# --- Giving ------------------------------------------------------------------------------------------

## Seconds until this one can be given anew.
func rest(id: String) -> int:
	var g: Dictionary = _all().get(id, {})
	return 0 if g.is_empty() else maxi(0, ceili(float(g["at"]) + float(rules["again_hours"]) * HOUR - gs.clock()))

## Everybody who can be given something: [{"id", "name", "tag", "of", "ours", "level"}], ours first.
func people() -> Array:
	if _online():
		return _al()._remote.get("ferman_people", [])
	var out := []
	for a in gs.alliance.get("alliances", []):
		for m in a["members"]:
			var home: Dictionary = _al()._home_of(m)
			out.append({"id": m["id"], "name": gs.profile["name"] if m["id"] == "me" else _al()._member_name(m), "tag": a["tag"], "of": a["id"],
				"ours": a["id"] == gs.forts.mine(), "level": int(home.get("level", 0))})
	out.sort_custom(func(x, y): return x["level"] > y["level"] or x["level"] == y["level"] and x["name"] < y["name"])
	return out

## Online: looks for players by name.
func look_for(text: String) -> void:
	if not _online():
		return
	var r: Dictionary = await gs.get_node("/root/Online").call_rpc("ferman_people", {"p_search": text})
	if r["code"] < 300 and r["data"] is Array:
		_al()._remote["ferman_people"] = r["data"]

func check(id: String, who: Dictionary) -> String:
	if not can():
		return "Fermanı yalnız Cihan Serdarı verir."
	if rest(id) > 0:
		return "Bu ferman yeni verildi. %s sonra başkasına verebilirsin." % gs.format_duration(rest(id))
	return _fits(id, who, gs.now())

func _fits(id: String, who: Dictionary, t: float) -> String:
	if def(id)["kind"] == "honour":
		return "%s zaten bir rütbe taşıyor." % who["name"] if not on(who["id"], "honour").is_empty() else ""
	if who["of"] == gs.forts.crowned():
		return "Kendi ittifakından kimseyi cezalandıramazsın."
	if not on(who["id"], "blow").is_empty():
		return "%s zaten cezalı." % who["name"]
	if float(who.get("spared", data["spared"].get(who["id"], 0.0))) > t:
		return "%s yeni ceza yedi, bir süre dokunulmaz." % who["name"]
	return ""

func give(id: String, who: Dictionary) -> String:
	gs.advance()
	var why := check(id, who)
	if why != "":
		return why
	if _online():
		return await _al()._rpc("ferman_give", {"p_order": id, "p_user": who["id"]})
	_write(id, who, gs.now())
	gs.forts._changed()
	return ""

## An honour is taken back, or a punished man forgiven. The order rests until its day is over.
func take(id: String) -> String:
	gs.advance()
	if not can() or given(id).is_empty():
		return "Geri alınacak bir şey yok."
	if _online():
		return await _al()._rpc("ferman_take", {"p_order": id})
	data["given"][id]["until"] = gs.now()
	gs.forts._changed()
	return ""

func _write(id: String, who: Dictionary, t: float) -> void:
	var honour: bool = def(id)["kind"] == "honour"
	var until := t + float(rules["honour_days" if honour else "blow_days"]) * DAY
	data["lord"] = gs.forts.crowned()
	data["given"][id] = {"to": who["id"], "name": who["name"], "tag": who["tag"], "of": who["of"], "at": t, "until": until}
	if not honour:
		data["spared"][who["id"]] = until + float(rules["spared_days"]) * DAY
	gs._memo.clear()

# --- Time (offline) ----------------------------------------------------------------------------------

func next_event(t: float) -> float:
	var next := INF
	if not _online():
		for id in data["given"]:
			if float(data["given"][id]["until"]) > t:
				next = minf(next, float(data["given"][id]["until"]))
	return next

func tick(t: float) -> void:
	if _online() or data["given"].is_empty() and data["lord"] == "":
		return
	if gs.forts.crowned_at(t) != data["lord"]:
		if not on("me").is_empty():
			gs.add_news("serasker", "Taht el değiştirdi: eski Serdar'ın fermanları düştü.", t)
		data["given"] = {}
		data["lord"] = ""
		gs._memo.clear()

## Midnight: a Serdar who is not the player gives what is free.
func night(t: float) -> void:
	var lord: String = gs.forts.crowned_at(t)
	if lord == "" or gs.forts.mine() == lord and gs.yurt._leader():
		return
	for who in data["spared"].keys():
		if float(data["spared"][who]) <= t:
			data["spared"].erase(who)
	var folk := people()
	var own := folk.filter(func(p): return p["of"] == lord)
	var others := folk.filter(func(p): return p["of"] != lord and _worth(p))
	var day := floori(t / DAY)
	for id in ids():
		if float(data["given"].get(id, {}).get("until", 0.0)) > t:
			continue
		var honour: bool = def(id)["kind"] == "honour"
		if not honour and absi(hash("%s/%d" % [id, day])) % 3 != 0:
			continue      # not every night
		var may: Array = (own if honour else others).filter(func(p): return _fits(id, p, t) == "")
		if may.is_empty():
			continue
		var who: Dictionary = may[absi(hash("%s:%d" % [id, day])) % may.size()]
		_write(id, who, t)
		if who["id"] != "me":
			continue
		var words: String = load("res://scripts/ui/pasa_page.gd").words(def(id)["effects"])
		gs.add_news("serasker", ("Cihan Serdarı %s seni %s yaptı! %s, bir hafta." if honour else "Cihan Serdarı %s sana ferman kesti: %s! %s, iki gün. Taht'ı elinden al, fermanı düşsün.") % [serdar().get("name", ""), def(id)["name"], words], t)

## Whom a foreign Serdar would strike: the leader of an alliance that holds a hisar, and the player once he is in the game.
func _worth(p: Dictionary) -> bool:
	if p["id"] == "me":
		return not gs.shielded()
	for a in gs.alliance["alliances"]:
		if a["id"] == p["of"]:
			return not gs.forts.held(a["id"]).is_empty() and a["members"].any(func(m): return m["id"] == p["id"] and m["rank"] == "lider")
	return false
