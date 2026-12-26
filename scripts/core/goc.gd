extends RefCounted
## Göç: a town takes up everything it has and sails to live beside its alliance. No spell and no
## tuğra: the ships need half a day to a day, the town can be attacked all the while, and it can
## send nobody out. The first move of a ruler, once he is in an alliance, costs nothing; every
## later one costs twice the last and two weeks must lie between. For a day after it lands the
## town starts no war. Numbers: economy.json, "goc". (The flight of a sacked town is siege.gd's.)

var gs: Node
## {"count": moves made, "last": when the last began, "now": {} or {"city", "island", "spot", "start",
##  "end", "price"}, "calm": {city: until when it starts no war}}
var data := fresh()

func _init(state: Node) -> void:
	gs = state

static func fresh() -> Dictionary:
	return {"count": 0, "last": 0.0, "now": {}, "calm": {}}

func read(raw: Variant) -> void:
	data = fresh()
	if not raw is Dictionary:
		return
	data["count"] = clampi(int(raw.get("count", 0)), 0, 99)
	data["last"] = maxf(0.0, float(raw.get("last", 0.0)))
	if raw.get("calm") is Dictionary:
		for id in raw["calm"]:
			data["calm"][String(id)] = float(raw["calm"][id])
	var n: Variant = raw.get("now")
	if n is Dictionary and gs.city_index(String(n.get("city", ""))) >= 0 and _is_place(String(n.get("island", "")), String(n.get("spot", ""))):
		data["now"] = {"city": String(n["city"]), "island": n["island"], "spot": n["spot"], "start": float(n.get("start", 0.0)), "end": float(n.get("end", 0.0)), "price": maxi(0, int(n.get("price", 0)))}

func rule(key: String, fallback: Variant = 0) -> Variant:
	return GameData.econ("goc", {}).get(key, fallback)

static func _is_place(island: String, spot: String) -> bool:
	return GameData.island_data(island).get("spots", []).any(func(s): return s["id"] == spot)

# --- What is under way ----------------------------------------------------------------------

func moving(index := -1) -> bool:
	return not data["now"].is_empty() and data["now"]["city"] == gs.cities[gs.current if index < 0 else index]["id"]

func holds(island: String, spot: String) -> bool:
	return data["now"].get("island", "") == island and data["now"].get("spot", "") == spot

func seconds_left() -> int:
	return maxi(0, ceili(float(data["now"].get("end", 0.0)) - gs.now()))

## Seconds until a town that has just landed may go to war again.
func calm_left(index := -1) -> int:
	return maxi(0, ceili(float(data["calm"].get(gs.cities[gs.current if index < 0 else index]["id"], 0.0)) - gs.now()))

# --- Where to --------------------------------------------------------------------------------

func _alliance() -> Node:
	return gs.get_node_or_null("/root/Alliance")

func in_alliance() -> bool:
	return _alliance() != null and not _alliance().mine().is_empty()

## How many of our alliance live on each island, without the player.
func mates() -> Dictionary:
	var out := {}
	if in_alliance():
		for m in _alliance().mine()["members"]:
			if not m["me"] and m.has("island"):
				out[m["island"]] = int(out.get(m["island"], 0)) + 1
	return out

## Islands a town may move to: where the alliance lives, most of its people first, then the islands
## beside those. [{"island", "resource", "spots", "mates", "seconds"}]
func goals(index := -1) -> Array:
	var from: String = gs.cities[gs.current if index < 0 else index]["island"]
	var home := mates()
	var out: Array = []
	var ids: Array = home.keys()
	ids.sort_custom(func(a, b): return [-home[a], GameData.island_distance(from, a), a] < [-home[b], GameData.island_distance(from, b), b])
	# The yurt comes first, and with it the islands beside it.
	var yurt: String = gs.yurt.home()
	if yurt != "":
		ids.erase(yurt)
		ids.push_front(yurt)
	var beside: Array = []
	for id in ids:
		var cell := GameData.island_grid(id)
		var reach := int(rule("beside", 3))
		for y in range(-reach, reach + 1):
			for x in range(-reach, reach + 1):
				var near := GameData.island_at(cell + Vector2i(x, y))
				if near != "" and Vector2(x, y).length() <= reach and not home.has(near) and not near in beside:
					beside.append(near)
	for id in ids + beside:
		if id == from or out.size() >= int(rule("goals", 10)) or gs.yurt.reserved(id):
			continue
		var spots: Array = gs.settle.free_spots(id)
		if not spots.is_empty():
			out.append({"island": id, "resource": GameData.island_brief(id)["resource"], "spots": spots, "mates": maxi(int(home.get(id, 0)), gs.yurt.living(gs.yurt._record(), id) if id == yurt else 0), "yurt": id == yurt, "seconds": duration(from, id)})
	return out

func duration(from: String, to: String) -> int:
	var span: Array = rule("hours", [12, 24])
	return roundi(clampf(float(span[0]) + GameData.island_distance(from, to) * float(rule("hours_per_tile", 0.3)), float(span[0]), float(span[1])) * 3600.0)

func price() -> int:
	return 0 if int(data["count"]) == 0 else int(rule("price", 50000)) * (1 << mini(int(data["count"]) - 1, 20))

## Seconds until the next move is allowed, 0 when it is.
func rest_left() -> int:
	return 0 if int(data["count"]) == 0 else maxi(0, ceili(float(data["last"]) + float(rule("days", 14)) * 86400.0 - gs.now()))

## The mines of the new island give another good: [old, new], or [] when the good stays.
func good_change(index: int, island: String) -> Array:
	var old: String = GameData.island_brief(gs.cities[index]["island"]).get("resource", "")
	var new: String = GameData.island_brief(island).get("resource", "")
	return [] if old == new else [old, new]

# --- Setting out -------------------------------------------------------------------------------

## What the town needs before it can leave: [{"id", "name", "ok"}].
func needs(index := -1) -> Array:
	var i: int = gs.current if index < 0 else index
	var c: Dictionary = gs.cities[i]
	var out: Array = [
		{"id": "ittifak", "name": "Bir ittifakta ol", "ok": in_alliance()},
		{"id": "gemi", "name": "Gemilerin ve askerlerin evde olsun", "ok": not gs.missions.any(func(m): return m["kind"] != "attack_in" and (m.get("from", "") == c["id"] or m.get("to", "") == c["id"]))},
		{"id": "huzur", "name": "Şehre saldıran ya da el koyan olmasın", "ok": not gs.siege.occupied(i) and not gs.siege.port_shut(i) and not _attacked(c["id"])},
	]
	if gs.forts.war_day(gs.now()):
		out.append({"id": "savas", "name": "Hisar savaşının olduğu gün göç edilmez; yarını bekle", "ok": false})
	if rest_left() > 0:
		out.append({"id": "ara", "name": "Son göçten sonra %d gün geçsin: %s kaldı" % [int(rule("days", 14)), gs.format_span(rest_left())], "ok": false})
	if price() > 0:
		out.append({"id": "akce", "name": "%s akçe" % gs.format_amount(price()), "ok": float(c["resources"].get("akce", 0.0)) >= price()})
	return out

func _attacked(city_id: String) -> bool:
	return gs.missions.any(func(m): return m["kind"] == "attack_in" and m["to"] == city_id and m["phase"] != "back")

## Why the town on the screen cannot move there, or "".
func check(island: String, spot: String) -> String:
	if not data["now"].is_empty():
		return "Zaten yolda bir göç var."
	for n in needs():
		if not n["ok"]:
			return n["name"] + "."
	if gs.realm.resting():
		return "İnzivadayken göç edilmez."
	if not goals().any(func(g): return g["island"] == island):
		return "Yalnız ittifakının yaşadığı adalara ve yanlarına göç edilir."
	return "" if _is_place(island, spot) and not gs.settle.taken(island, spot) else "Bu yer dolu."

func start(island: String, spot: String) -> String:
	gs.advance()
	var why := check(island, spot)
	if why != "":
		return why
	var cost := price()
	gs.resources["akce"] -= float(cost)
	var t: float = gs.now()
	data["now"] = {"city": gs.city["id"], "island": island, "spot": spot, "start": t, "end": t + duration(gs.city["island"], island), "price": cost}
	gs.add_news("kethuda", "%s göçe hazırlanıyor. Yeni yurdu %s; varana kadar şehir savunmasız değil ama kimseyi yola çıkaramaz." % [gs.city["name"], GameData.island_brief(island)["name"]], t, gs.current)
	_changed()
	return ""

## The move is called off: the akçe comes back, the right to move is not used up.
func call_off() -> void:
	var n: Dictionary = data["now"]
	var i: int = gs.city_index(n.get("city", ""))
	if i >= 0:
		gs.cities[i]["resources"]["akce"] = float(gs.cities[i]["resources"].get("akce", 0.0)) + int(n["price"])
	data["now"] = {}
	_changed()

func _changed() -> void:
	gs._dirty = true
	gs.resources_changed.emit()
	gs.missions_changed.emit()

# --- Time -----------------------------------------------------------------------------------------

func next_event(t: float) -> float:
	return maxf(t, float(data["now"]["end"])) if not data["now"].is_empty() else INF

func tick(t: float) -> void:
	var n: Dictionary = data["now"]
	if n.is_empty() or float(n["end"]) > t:
		return
	var i: int = gs.city_index(n["city"])
	if i < 0:
		data["now"] = {}
		return
	# Nobody sails out from under an enemy's hands: he is waited for.
	if gs.siege.occupied(i) or gs.siege.port_shut(i) or _attacked(n["city"]):
		n["end"] = t + 600.0
		return
	data["now"] = {}
	if gs.settle.taken(n["island"], n["spot"]):
		var free: Array = gs.settle.free_spots(n["island"])
		if free.is_empty():
			gs.cities[i]["resources"]["akce"] = float(gs.cities[i]["resources"].get("akce", 0.0)) + int(n["price"])
			gs.add_news("kethuda", "%s göç edemedi: %s adasında yer kalmamış. Akçe geri verildi." % [gs.cities[i]["name"], GameData.island_brief(n["island"])["name"]], t, i)
			_changed()
			return
		n["spot"] = free[0]
	data["count"] = int(data["count"]) + 1
	data["last"] = float(n["start"])
	data["calm"][n["city"]] = t + float(rule("calm_hours", 24)) * 3600.0
	gs.move_city(i, n["island"], n["spot"])
	gs.add_news("kethuda", "%s yeni yurdunda: %s. Bir gün boyunca buradan savaşa çıkılmaz." % [gs.cities[i]["name"], GameData.island_brief(n["island"])["name"]], t, i)
	_changed()

# --- Saves from before the wheel of the sea ------------------------------------------------------

## The sea was drawn anew once: towns that stood where the strongholds are now, or where a governor
## has settled since, find a new place on an island of the same good; voyages to nowhere turn home.
static func mend(raw: Dictionary, t: float) -> int:
	var moved := 0
	var used := {}
	for c in raw.get("cities", []):
		if c is Dictionary:
			used["%s:%s" % [c.get("island", ""), c.get("spot", "")]] = true
	for c in raw.get("cities", []):
		if not c is Dictionary or _livable(String(c.get("island", "")), String(c.get("spot", ""))):
			continue
		var good := _good_of(raw, c)
		var to := _room(good, used)
		used["%s:%s" % to] = true
		c["island"] = to[0]
		c["spot"] = to[1]
		moved += 1
		for m in raw.get("missions", []):
			if m is Dictionary and m.get("to", "") == c.get("id", "?"):
				m["island"] = to[0]
				m["spot"] = to[1]
	for m in raw.get("missions", []):
		if not m is Dictionary or String(m.get("spot", "")) == "" or m.get("kind", "") in ["attack_in", "transport", "deploy"]:
			continue
		var island := String(m.get("island", ""))
		if m.get("kind", "") == "colonize":
			if m.get("phase", "") == "out" and not _livable(island, m["spot"]):
				var to := _room("", used)
				used["%s:%s" % to] = true
				m["island"] = to[0]
				m["spot"] = to[1]
		elif GameData.island_data(island).is_empty() or m["spot"] != "eskiya" and not GameData.island_data(island)["neighbors"].any(func(n): return n["spot"] == m["spot"]):
			m["island"] = GameData.home_island()
			m["spot"] = GameData.island_data(GameData.home_island())["neighbors"][0]["spot"]
			m["phase"] = "back"
			m["back"] = t
	for key in ["island_sites", "abides"]:
		if raw.get(key) is Dictionary:
			for id in raw[key].keys():
				if GameData.island_data(id).is_empty():
					raw[key].erase(id)
	if raw.get("spies") is Array:
		raw["spies"] = raw["spies"].filter(func(s): return s is Dictionary and (String(s.get("island", "")) == "" or not GameData.island_data(String(s["island"])).is_empty()))
	return moved

## The special good of a town's old island: its men worked there, or the island's site is in the save.
static func _good_of(raw: Dictionary, c: Dictionary) -> String:
	var sites: Variant = raw["island_sites"].get(c.get("island", "")) if raw.get("island_sites") is Dictionary else null
	for from in [c.get("workers"), sites]:
		for res in GameData.world["site_names"]:
			if res != "kereste" and from is Dictionary and from.has(res):
				return res
	return ""

static func _livable(island: String, spot: String) -> bool:
	return _is_place(island, spot) and not GameData.island_data(island)["neighbors"].any(func(n): return n["spot"] == spot)

static func _room(good: String, used: Dictionary) -> Array:
	var home := GameData.home_island()
	var ids: Array = GameData.island_ids().filter(func(id): return GameData.island_kind(id) == "" and (good == "" or GameData.island_brief(id)["resource"] == good))
	ids.sort_custom(func(a, b): return GameData.island_distance(home, a) < GameData.island_distance(home, b))
	for id in ids:
		for s in GameData.island_data(id)["spots"]:
			if _livable(id, s["id"]) and not used.has("%s:%s" % [id, s["id"]]):
				return [id, s["id"]]
	return _room("", used)
