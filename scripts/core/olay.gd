extends RefCounted
## Şehir olayları: every couple of days something happens in one of the towns, a fire, a caravan,
## a stork on the roof, and the ruler decides. One choice is always free. Who does not answer in a
## day gets the last choice. Goods are shares of the town's stores, so a story weighs the same on
## a village and on a capital. While the player is away nothing piles up. Numbers: data/olaylar.json.

var gs: Node
var rules: Dictionary = {}
## {"next": when the next one comes, "now": {"id", "city", "until"} or {}, "past": ids,
##  "marks": [{"id", "city", "until", "effects"}]} : what earlier choices still do.
var data: Dictionary = {}

func _init(state: Node) -> void:
	gs = state
	rules = GameData.tales
	data = fresh()

static func fresh() -> Dictionary:
	return {"next": 0.0, "now": {}, "past": [], "marks": []}

func read(raw: Variant) -> void:
	data = fresh()
	if not raw is Dictionary:
		return
	data["next"] = float(raw.get("next", 0.0))
	if raw.get("now") is Dictionary and not def(String(raw["now"].get("id", ""))).is_empty() and gs.city_index(String(raw["now"].get("city", ""))) >= 0:
		data["now"] = {"id": String(raw["now"]["id"]), "city": String(raw["now"]["city"]), "until": float(raw["now"].get("until", 0.0))}
	if raw.get("past") is Array:
		for id in raw["past"]:
			if not def(String(id)).is_empty():
				data["past"].append(String(id))
	if raw.get("marks") is Array:
		for m in raw["marks"]:
			# What a mark does comes from the rules, never from the save.
			if m is Dictionary and data["marks"].size() < 12 and not def(String(m.get("id", ""))).is_empty():
				var pick := clampi(int(m.get("pick", 0)), 0, def(m["id"])["choices"].size() - 1)
				data["marks"].append({"id": String(m["id"]), "pick": pick, "city": String(m.get("city", "")), "until": float(m.get("until", 0.0))})

func def(id: String) -> Dictionary:
	for e in rules["list"]:
		if e["id"] == id:
			return e
	return {}

## The story that waits for an answer, or {}.
func waiting() -> Dictionary:
	return data["now"]

func seconds_left() -> int:
	return maxi(0, ceili(float(data["now"].get("until", 0.0)) - gs.now()))

func choice(id: String, i: int) -> Dictionary:
	var list: Array = def(id).get("choices", [])
	return list[i] if i >= 0 and i < list.size() else {}

## Goods of a choice in this town: {res: amount}, minus what is asked.
func goods(c: Dictionary, city_i: int) -> Dictionary:
	return gs.with_city(city_i, func():
		var out := {}
		for res in c.get("goods", {}):
			var n: float = float(c["goods"][res]) / 100.0 * gs.storage_cap()
			out[res] = int(signf(n) * maxf(10.0, snappedf(absf(n), 10.0)))
		return out)

func people(c: Dictionary, city_i: int) -> int:
	return roundi(float(gs.cities[city_i]["population"]) * float(c.get("people", 0)) / 100.0)

## İlim given by a choice: so many hundredths of what the whole realm learns in a hundred hours.
func learning(c: Dictionary) -> int:
	if not c.has("ilim"):
		return 0
	var per_hour := 0.0
	for i in gs.cities.size():
		per_hour += float(gs.with_city(i, func(): return gs.rate_per_hour("ilim")))
	return maxi(10, roundi(per_hour * float(c["ilim"]) * 0.2))

func check(i: int) -> String:
	var now_: Dictionary = data["now"]
	if now_.is_empty():
		return "Bekleyen bir iş yok."
	var c := choice(now_["id"], i)
	if c.is_empty():
		return "Böyle bir yol yok."
	var city_i: int = gs.city_index(now_["city"])
	var g := goods(c, city_i)
	for res in g:
		if int(g[res]) < 0 and float(gs.cities[city_i]["resources"].get(res, 0.0)) < -int(g[res]):
			return "%s yetmiyor." % GameData.resource_name(res)
	if c.has("soldiers") and gs.Battle.count(gs.cities[city_i]["units"]) < int(c["soldiers"]):
		return "Şehirde %d asker yok." % int(c["soldiers"])
	return ""

func answer(i: int) -> String:
	gs.advance()
	var why := check(i)
	if why != "":
		return why
	_settle(i, gs.now())
	return ""

func _settle(i: int, t: float) -> void:
	var now_: Dictionary = data["now"]
	var c := choice(now_["id"], i)
	var city_i: int = gs.city_index(now_["city"])
	data["now"] = {}
	data["past"].append(now_["id"])
	while data["past"].size() > int(rules["remember"]):
		data["past"].pop_front()
	if city_i < 0:
		return
	var town: Dictionary = gs.cities[city_i]
	var g := goods(c, city_i)
	for res in g:
		var room: float = INF if res == "akce" else maxf(float(town["resources"].get(res, 0.0)), gs.with_city(city_i, func(): return gs.storage_cap()))
		town["resources"][res] = clampf(float(town["resources"].get(res, 0.0)) + int(g[res]), 0.0, room)
	town["population"] = maxf(10.0, float(town["population"]) + people(c, city_i))
	gs.ilim += learning(c)
	if c.has("graft"):
		town["graft"] = clampf(float(town.get("graft", 0.0)) + float(c["graft"]), 0.0, float(gs._graft_rule("cap")))
	if c.has("effects"):
		data["marks"].append({"id": now_["id"], "pick": i, "city": now_["city"], "until": t + float(c["hours"]) * 3600.0})
	gs.add_news("kethuda", "%s · %s: %s" % [town["name"], def(now_["id"])["name"], c["after"]], t, city_i)
	gs._dirty = true
	gs._memo.clear()
	gs.resources_changed.emit()
	gs.tale_changed.emit()

## What earlier choices still do in a town: [{"name", "until", "effects"}].
func marks_of(city_id: String, t: float) -> Array:
	var out := []
	for m in data["marks"]:
		if m["city"] == city_id and float(m["until"]) > t:
			out.append({"name": def(m["id"])["name"], "until": m["until"], "effects": choice(m["id"], m["pick"]).get("effects", {})})
	return out

func bonus(key: String) -> float:
	if data["marks"].is_empty() or gs.city.is_empty():
		return 0.0
	var total := 0.0
	for m in marks_of(gs.city["id"], gs.clock()):
		total += float(m["effects"].get(key, 0.0))
	return total

# --- Time ------------------------------------------------------------------------------------

func next_event(t: float) -> float:
	var next := INF
	if not data["now"].is_empty():
		next = maxf(t, float(data["now"]["until"]))
	elif float(data["next"]) > t:
		next = float(data["next"])
	for m in data["marks"]:
		if float(m["until"]) > t:
			next = minf(next, float(m["until"]))
	return next

func tick(t: float) -> void:
	data["marks"] = data["marks"].filter(func(m): return float(m["until"]) > t)
	if not data["now"].is_empty():
		if float(data["now"]["until"]) <= t or gs.city_index(data["now"]["city"]) < 0:
			_settle(def(data["now"]["id"])["choices"].size() - 1, t)
		return
	if float(data["next"]) <= 0.0:
		_later(t)
	if float(data["next"]) > t:
		return
	_later(t)
	# Nothing happens behind the back of one who is away, nor in the first days.
	if gs.now() - t > 3600.0 or gs.quest_step < 6 or gs.building_level("divan", 0) < int(rules["divan"]):
		return
	_happen(t)

func _later(t: float) -> void:
	var span: Array = rules["every_hours"]
	data["next"] = t + randf_range(float(span[0]), float(span[1])) * 3600.0

## Something happens in one of the towns; `id` only for trials.
func _happen(t: float, id := "") -> void:
	var towns: Array = range(gs.cities.size()).filter(func(i): return not gs.siege.occupied(i) and gs.building_level("divan", i) >= int(rules["divan"]))
	if towns.is_empty():
		return
	if id == "":
		var fresh_: Array = rules["list"].filter(func(e): return not e["id"] in data["past"])
		id = fresh_.pick_random()["id"]
	data["now"] = {"id": id, "city": gs.cities[towns.pick_random()]["id"], "until": t + float(rules["open_hours"]) * 3600.0}
	gs._dirty = true
	gs.tale_changed.emit()
