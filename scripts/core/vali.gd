extends RefCounted
## Towns of others in the player's hands. An occupying army may be given a governor (vali):
## he sets the tax and the order of the town and carries out orders in it. The people bear
## it for a while; when their unrest is full they rise against the garrison. A fleet that
## shuts a port takes the customs of the harbour and the goods of the ships it stops.
##
## All state lives in the station mission: "vali": {"who", "tax", "order", "unrest", "at", "done"},
## and "paid": what was gathered up to "paid_at", before the last change of rate. Numbers: data/vali.json.

const Battle := preload("res://scripts/core/battle.gd")
const FULL := 100.0

var gs: Node
var rules: Dictionary = {}

func _init(state: Node) -> void:
	gs = state
	rules = GameData.vali

func _of(list: String, id: String) -> Dictionary:
	for x in rules.get(list, []):
		if x["id"] == id:
			return x
	return {}

func level_of(m: Dictionary) -> int:
	return int(gs.neighbor_at(m["island"], m["spot"]).get("level", 1))

func has(m: Dictionary) -> bool:
	return not m.get("vali", {}).is_empty()

func who(m: Dictionary) -> Dictionary:
	return _of("valis", String(m.get("vali", {}).get("who", "")))

func tax(m: Dictionary) -> Dictionary:
	return _of("taxes", String(m.get("vali", {}).get("tax", "orta")))

func order(m: Dictionary) -> Dictionary:
	return _of("orders_of_state", String(m.get("vali", {}).get("order", "eski")))

## The town and its port are both ours.
func both(m: Dictionary) -> bool:
	return not gs.stationed_at(m["island"], m["spot"], "occupy").is_empty() and not gs.stationed_at(m["island"], m["spot"], "blockade").is_empty()

# --- What it brings --------------------------------------------------------------

## What this army or fleet gathers in an hour: {res: n}.
func rate(m: Dictionary) -> Dictionary:
	var level := level_of(m)
	var out := {}
	if m["kind"] == "occupy":
		var pct := 100.0
		if has(m):
			for x in [who(m), tax(m), order(m)]:
				pct += float(x.get("tribute_pct", 0))
		if both(m):
			pct += float(rules["both_sides_pct"])
		pct += gs.bonus("tribute_pct")
		out["akce"] = level * float(GameData.army.get("ai", {}).get("station", {}).get("tribute_per_level_hour", 25)) * maxf(pct, 10.0) / 100.0
		if has(m):
			for res in order(m).get("goods", {}):
				out[res] = float(order(m)["goods"][res]) * level
	elif m["kind"] == "blockade":
		var c: Dictionary = rules["customs"]
		out["akce"] = level * float(c["akce_per_level_hour"])
		out["kereste"] = level * float(c["goods_per_level_hour"])
		out[String(GameData.island_data(m["island"]).get("resource", "mermer"))] = level * float(c["special_per_level_hour"])
	return out

## The room for it: the şaykas of an army, the holds of the warships.
func room(m: Dictionary) -> int:
	if m["kind"] == "blockade":
		return Battle.count(m.get("fleet", {})) * int(rules["customs"]["room_per_ship"])
	return int(m["ships"]) * gs.ship_capacity()

## Everything gathered so far and still to be carried home, plunder not counted.
func gathered(m: Dictionary, t: float) -> Dictionary:
	if m.get("phase", "") != "station" or not m["kind"] in ["occupy", "blockade"]:
		return {}
	var hours := maxf(0.0, t - float(m.get("paid_at", m.get("station_at", t)))) / 3600.0
	if m["kind"] == "blockade":
		hours = _watches(hours)
	var free := room(m)
	for res in m.get("cargo", {}):
		free -= int(m["cargo"][res])
	var paid: Dictionary = m.get("paid", {})
	for res in paid:
		free -= int(paid[res])
	var out: Dictionary = paid.duplicate()
	var by := rate(m)
	var sum := 0.0
	for res in by:
		sum += by[res] * hours
	var share := clampf(free / sum, 0.0, 1.0) if sum > 0.0 else 0.0
	for res in by:
		var n := floori(by[res] * hours * share)
		if n > 0:
			out[res] = int(out.get(res, 0)) + n
	return out

## A merchant is caught every few hours, not every minute.
func _watches(hours: float) -> float:
	var step := float(rules["customs"]["seized_every_hours"])
	return floorf(hours / step + 0.0001) * step

## Before a rate changes, what the old one brought is written down.
func settle(m: Dictionary, t: float) -> void:
	var since := float(m.get("paid_at", m.get("station_at", t)))
	m["paid"] = gathered(m, t)
	m["paid_at"] = t if m["kind"] == "occupy" else since + _watches(maxf(0.0, t - since) / 3600.0) * 3600.0
	if has(m):
		m["vali"]["unrest"] = unrest(m, t)
		m["vali"]["at"] = t

## Sends what was gathered home with the ships that go anyway: into the stores of the city that holds it.
func collect(m: Dictionary) -> Dictionary:
	var t: float = gs.now()
	var got := gathered(m, t)
	if got.is_empty():
		return {}
	settle(m, t)
	m["paid"] = {}
	var i: int = gs.city_index(m["from"])
	if i < 0:
		return {}
	var store: Dictionary = gs.cities[i]["resources"]
	for res in got:
		store[res] = float(store.get(res, 0.0)) + int(got[res])
	gs._dirty = true
	gs.resources_changed.emit()
	gs.missions_changed.emit()
	return got

# --- The people -------------------------------------------------------------------

func unrest_rate(m: Dictionary) -> float:
	if not has(m):
		return 0.0
	var r := 0.0
	for x in [who(m), tax(m), order(m)]:
		r += float(x.get("unrest", 0.0))
	# A garrison that is large for the town keeps it quiet, a handful of men does not.
	var men := float(Battle.count(m.get("units", {}))) / maxf(1.0, level_of(m) * 6.0)
	return r + clampf(1.0 - men, -1.0, 1.0)

func unrest(m: Dictionary, t: float) -> float:
	if not has(m):
		return 0.0
	var v: Dictionary = m["vali"]
	return clampf(float(v["unrest"]) + unrest_rate(m) * maxf(0.0, t - float(v["at"])) / 3600.0, 0.0, FULL)

func rises_at(m: Dictionary) -> float:
	if m.get("phase", "") != "station" or not has(m):
		return INF
	var r := unrest_rate(m)
	var v: Dictionary = m["vali"]
	if float(v["unrest"]) >= FULL:
		return float(v["at"])
	return float(v["at"]) + (FULL - float(v["unrest"])) / r * 3600.0 if r > 0.0 else INF

func next_event(t: float) -> float:
	var next := INF
	for m in gs.missions:
		next = minf(next, maxf(rises_at(m), t))
	return next

func tick(t: float) -> void:
	for m in gs.missions.duplicate():
		if rises_at(m) <= t + 0.001:
			_rise(m, t)

func rebels(m: Dictionary) -> int:
	var r: Dictionary = rules["rising"]
	var pct := 100.0
	for x in [who(m), order(m)]:
		pct += float(x.get("rising_pct", 0))
	return maxi(1, roundi((int(r["from"]) + level_of(m) * float(r["azap_per_level"])) * maxf(pct, 20.0) / 100.0))

func _rise(m: Dictionary, t: float) -> void:
	var n: Dictionary = gs.neighbor_at(m["island"], m["spot"])
	var fight := Battle.fight({"azap": rebels(m)}, m["units"], 0, {}, gs.battle_bonus())
	var before := gathered(m, t)
	m["units"] = fight["defender"]["end"]
	var report: Dictionary = gs._new_report("defense", t, {
		"island": m["island"], "spot": m["spot"], "target": n.get("city", ""), "owner": "%s halkı" % n.get("city", ""), "from": n.get("city", ""),
		"mode": "rising", "won": not fight["won"] and Battle.count(m["units"]) > 0, "land": fight, "loot": {}})
	var i: int = gs.city_index(m["from"])
	if report["won"]:
		m["paid"] = before
		m["paid_at"] = t
		m["vali"]["unrest"] = float(rules["rising"]["share_after"])
		m["vali"]["at"] = t
		gs.add_news("serasker", "%s halkı ayaklandı, garnizonun isyanı bastırdı." % n.get("city", ""), t, i)
	else:
		# The gates are lost and so is the haraç; whoever got away sails home.
		m["paid"] = {}
		m["paid_at"] = t
		m.erase("vali")
		gs._leave_station(m, t)
		gs.add_news("serasker", "%s isyanla elinden çıktı. Vali ve sağ kalan askerler dönüyor." % n.get("city", ""), t, i)
	gs._add_report(report)
	gs.missions_changed.emit()

# --- Orders ------------------------------------------------------------------------

func post_cost(m: Dictionary) -> int:
	return int(rules["post_akce_per_level"]) * level_of(m)

func change_cost(m: Dictionary) -> int:
	return int(rules["change_akce_per_level"]) * level_of(m)

func _pay(akce: int) -> bool:
	if gs.amount("akce") < akce:
		return false
	gs.resources["akce"] -= akce
	gs.resources_changed.emit()
	return true

func _done() -> String:
	gs._dirty = true
	gs.missions_changed.emit()
	return ""

func _mine(m: Dictionary) -> bool:
	return m.get("phase", "") == "station" and m.get("kind", "") == "occupy"

## Every order returns "" when it was carried out, else why not.
func post(m: Dictionary, id: String) -> String:
	gs.advance()
	if not _mine(m) or _of("valis", id).is_empty():
		return "Bu şehre vali atanamaz."
	if String(m.get("vali", {}).get("who", "")) == id:
		return "Bu vali zaten görevde."
	if not _pay(post_cost(m)):
		return "Akçe yetmiyor."
	settle(m, gs.now())
	if has(m):
		m["vali"]["who"] = id
	else:
		m["vali"] = {"who": id, "tax": "orta", "order": "eski", "unrest": 10.0, "at": gs.now(), "done": {}}
	return _done()

func set_tax(m: Dictionary, id: String) -> String:
	gs.advance()
	if not _mine(m) or not has(m) or _of("taxes", id).is_empty():
		return "Önce vali ata."
	if m["vali"]["tax"] == id:
		return ""
	settle(m, gs.now())
	m["vali"]["tax"] = id
	return _done()

func set_order(m: Dictionary, id: String) -> String:
	gs.advance()
	if not _mine(m) or not has(m) or _of("orders_of_state", id).is_empty():
		return "Önce vali ata."
	if m["vali"]["order"] == id:
		return "Şehirde zaten bu düzen var."
	if not _pay(change_cost(m)):
		return "Akçe yetmiyor."
	settle(m, gs.now())
	m["vali"]["order"] = id
	m["vali"]["unrest"] = minf(FULL - 1.0, float(m["vali"]["unrest"]) + float(rules["change_unrest"]))
	return _done()

func deed_wait(m: Dictionary, id: String) -> int:
	return maxi(0, ceili(float(m.get("vali", {}).get("done", {}).get(id, 0.0)) - gs.now()))

func deed_cost(m: Dictionary, id: String) -> int:
	return int(_of("deeds", id).get("akce_per_level", 0)) * level_of(m)

func deed(m: Dictionary, id: String) -> String:
	gs.advance()
	var d := _of("deeds", id)
	if not _mine(m) or not has(m) or d.is_empty():
		return "Önce vali ata."
	if deed_wait(m, id) > 0:
		return "Vali bu emri yeni yerine getirdi. Biraz bekle."
	if id == "ambar":
		if _empty_store(m).is_empty():
			return "Ambarda alınacak mal ya da gemilerde yer kalmamış."
	if not _pay(deed_cost(m, id)):
		return "Akçe yetmiyor."
	var t: float = gs.now()
	settle(m, t)
	if id == "ambar":
		var take := _empty_store(m)
		var town: Dictionary = gs.ai_city(m["island"], m["spot"], t)
		for res in take:
			m["cargo"][res] = int(m["cargo"].get(res, 0)) + take[res]
			town["stock"][res] = int(town["stock"][res]) - take[res]
		gs.ai_cities["%s:%s" % [m["island"], m["spot"]]] = {"units": town["units"], "fleet": town["fleet"], "stock": town["stock"], "at": t}
	elif id == "asker":
		m["units"]["azap"] = int(m["units"].get("azap", 0)) + recruits(m)
	m["vali"]["unrest"] = clampf(float(m["vali"]["unrest"]) + float(d["unrest"]), 0.0, FULL - 1.0)
	m["vali"]["done"][id] = t + float(d["wait_hours"]) * 3600.0
	return _done()

func recruits(m: Dictionary) -> int:
	return maxi(2, roundi(level_of(m) * float(_of("deeds", "asker").get("men_per_level", 1.0))))

## Half of what lies open in the town's stores, as far as the ships have room.
func _empty_store(m: Dictionary) -> Dictionary:
	var town: Dictionary = gs.ai_city(m["island"], m["spot"])
	var free := room(m)
	for part in [m.get("cargo", {}), gathered(m, gs.now())]:
		for res in part:
			free -= int(part[res])
	var out := {}
	var sum := 0
	for res in town["stock"]:
		var n := floori(maxi(0, int(town["stock"][res]) - int(town["protected"])) * 0.5)
		if n > 0:
			out[res] = n
			sum += n
	if free <= 0 or sum <= 0:
		return {}
	var share := minf(1.0, float(free) / sum)
	for res in out.keys():
		out[res] = floori(out[res] * share)
		if out[res] <= 0:
			out.erase(res)
	return out

## Towns and ports of others in our hands, the towns first.
func holdings() -> Array:
	var out: Array = gs.missions.filter(func(m): return m["phase"] == "station" and m["kind"] == "occupy")
	return out + gs.missions.filter(func(m): return m["phase"] == "station" and m["kind"] == "blockade")

## From a save: only what fits the rules.
func read(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY or _of("valis", str(raw.get("who", ""))).is_empty():
		return {}
	var done := {}
	if typeof(raw.get("done")) == TYPE_DICTIONARY:
		for id in raw["done"]:
			if not _of("deeds", String(id)).is_empty():
				done[String(id)] = float(raw["done"][id])
	return {"who": str(raw["who"]), "tax": str(raw.get("tax", "orta")) if not _of("taxes", str(raw.get("tax", ""))).is_empty() else "orta",
		"order": str(raw.get("order", "eski")) if not _of("orders_of_state", str(raw.get("order", ""))).is_empty() else "eski",
		"unrest": clampf(float(raw.get("unrest", 0.0)), 0.0, FULL), "at": float(raw.get("at", 0.0)), "done": done}
