extends RefCounted
## Deniz devriyesi: harami fleets show on the horizon, three at a time, and the player sails out
## against one of them with the warships of the town he stands in and leads the battle himself
## (core/deniz.gd). What is lost is lost, what is taken is his. After a battle the others slip
## away; new sails come up some hours later. Wins give points, points a rank, a rank gives ships
## once. Numbers: data/devriye.json.

const Battle := preload("res://scripts/core/battle.gd")
const Deniz := preload("res://scripts/core/deniz.gd")

var gs: Node
var rules: Dictionary = {}
## {"points", "won": battles won, "wave": which three are out there, "next_at": when the next come up
##  (0 = they are there), "open": the battle under way or {}}
var data: Dictionary = {}
var _live := false

func _init(state: Node) -> void:
	gs = state
	rules = GameData.patrol
	data = fresh()

static func fresh() -> Dictionary:
	return {"points": 0, "won": 0, "wave": 1, "next_at": 0.0, "open": {}}

func read(raw: Variant) -> void:
	data = fresh()
	if not raw is Dictionary:
		return
	for key in ["points", "won", "wave"]:
		data[key] = clampi(int(raw.get(key, data[key])), 0, 1 << 30)
	data["next_at"] = maxf(0.0, float(raw.get("next_at", 0.0)))
	var o: Variant = raw.get("open")
	if o is Dictionary and (o.get("begun", false) or _live) and o.get("army") is Dictionary and int(o.get("foe", -1)) in range(foes().size()):
		data["open"] = {"foe": int(o["foe"]), "city": String(o.get("city", "")), "pasha": String(o.get("pasha", "")), "begun": bool(o.get("begun", false)), "army": {}}
		for id in o["army"]:
			if GameData.units.has(id):
				data["open"]["army"][id] = maxi(0, int(o["army"][id]))

func to_dict() -> Dictionary:
	return data.duplicate(true)

# --- Who is out there ------------------------------------------------------------------------

func foes() -> Array:
	return rules["foes"]

func open() -> bool:
	return range(gs.cities.size()).any(func(i): return gs.building_level("tersane", i) >= int(rules["tersane"]))

func wait_left() -> int:
	return maxi(0, ceili(float(data["next_at"]) - gs.now()))

func level(i: int) -> int:
	return clampi(roundi(float(rules["base"]) + sqrt(float(data["points"])) * float(rules["climb"])) + int(foes()[i]["step"]), 1, int(rules["most"]))

func name_of(i: int) -> String:
	var names: Array = rules["names"]
	return names[(absi(hash(int(data["wave"]))) + i * 4) % names.size()]

func force(i: int) -> Dictionary:
	var l := level(i)
	var swell := 1.0 + maxi(0, l - int(rules["swell_from"])) * float(rules["swell_pct"]) / 100.0
	var out := {}
	for id in rules["fleet"]:
		var r: Array = rules["fleet"][id]
		if l >= int(r[0]):
			out[id] = ceili((l - int(r[0]) + 1) * float(r[1]) * swell)
	return out

func prize(i: int) -> Dictionary:
	var stock: Dictionary = gs._ai_base(GameData.home_island(), level(i))["stock"]
	var out := {}
	for res in stock:
		if roundi(int(stock[res]) * float(foes()[i]["share"])) > 0:
			out[res] = roundi(int(stock[res]) * float(foes()[i]["share"]))
	return out

# --- Rank --------------------------------------------------------------------------------------

func rank(points := -1) -> int:
	points = int(data["points"]) if points < 0 else points
	var out := 0
	for i in rules["ranks"].size():
		if points >= int(rules["ranks"][i]["at"]):
			out = i
	return out

func title() -> String:
	return rules["ranks"][rank()]["name"]

## The rank after this one, or {}.
func ahead() -> Dictionary:
	return rules["ranks"][rank() + 1] if rank() + 1 < rules["ranks"].size() else {}

# --- Going there ---------------------------------------------------------------------------------

func check(i: int, army := {}, pasha := "") -> String:
	if not open():
		return "Devriye için bir şehrinde Tersane gerek."
	if i < 0 or i >= foes().size():
		return "Böyle bir filo yok."
	if wait_left() > 0:
		return "Ufuk boş. Yeni yelkenler %s sonra görünür." % gs.format_span(wait_left())
	if gs.siege.occupied(gs.current):
		return "Bu şehir işgal altında; önce onu kurtar."
	if gs.siege.port_shut(gs.current):
		return "Bu şehrin limanı ablukada; önce ablukayı kır."
	if gs.realm.resting():
		return "İnzivadayken denize çıkılmaz."
	if army.is_empty():
		return "Gönderilecek gemileri seç."
	for id in army:
		if int(army[id]) > gs.unit_count(id) or GameData.unit(id)["kind"] != "sea":
			return "Bu kadar gemin yok."
	if not Battle.can_fight(army):
		return "Savaşacak gemi yok."
	return gs.pashas.check_lead(pasha) if pasha != "" else ""

## The battle ready to be played, or null.
func start(i: int, army: Dictionary, pasha := "") -> RefCounted:
	gs.advance()
	if check(i, army, pasha) != "":
		return null
	data["open"] = {"foe": i, "army": army.duplicate(), "city": gs.city["id"], "pasha": pasha, "begun": false}
	_live = true
	var d := Deniz.new()
	d.setup(army, force(i), gs.battle_bonus(gs.pashas.of(pasha)), randi() % 100000, {"foe": name_of(i)})
	return d

func begin() -> void:
	if not data["open"].is_empty():
		data["open"]["begun"] = true
		gs._dirty = true
		gs.save_game()

func finish(sim: RefCounted) -> Dictionary:
	return _settle(sim.result()) if not data["open"].is_empty() else {}

## A battle broken off by closing the game: the Serasker fought it to the end.
func _abandoned() -> void:
	var o: Dictionary = data["open"]
	if o.is_empty():
		return
	if not o["begun"] or gs.city_index(o["city"]) < 0:
		data["open"] = {}
		return
	_settle(Battle.fight(o["army"], force(o["foe"]), 0, gs.battle_bonus(gs.pashas.of(o["pasha"]))))

func _settle(fight: Dictionary) -> Dictionary:
	var o: Dictionary = data["open"]
	data["open"] = {}
	var i: int = o["foe"]
	var t: float = gs.now()
	var city_i := maxi(0, gs.city_index(o["city"]))
	var town: Dictionary = gs.cities[city_i]
	gs.siege._settle(city_i, o["army"], fight["attacker"]["end"])
	var who := name_of(i)
	var strong := level(i)
	var loot := prize(i) if fight["won"] else {}
	var words := "%s elinden kaçtı. Gemilerini onar, yeni yelkenler yakında görünür." % who
	if fight["won"]:
		for res in loot:
			town["resources"][res] = float(town["resources"].get(res, 0.0)) + int(loot[res])
		var had := rank()
		data["points"] = int(data["points"]) + int(foes()[i]["points"])
		data["won"] = int(data["won"]) + 1
		words = "%s yenildi: ambarındaki mal senin, +%d devriye puanı." % [who, foes()[i]["points"]]
		for r in range(had + 1, rank() + 1):
			var up: Dictionary = rules["ranks"][r]
			for id in up.get("gift", {}):
				town["units"][id] = int(town["units"].get(id, 0)) + int(up["gift"][id])
			words += " Artık %s sayılırsın: %s donanmana katıldı." % [up["name"], ships(up.get("gift", {}))]
			gs.add_news("serasker", "Denizdeki rütben yükseldi: %s. Armağan: %s." % [up["name"], ships(up.get("gift", {}))], t, city_i)
	data["wave"] = int(data["wave"]) + 1
	data["next_at"] = t + float(rules["hours"]) * 3600.0
	var report: Dictionary = gs._new_report("raid", t, {
		"island": town["island"], "spot": "", "target": who, "owner": foes()[i]["kind"], "level": strong, "from": town["name"],
		"mode": "devriye", "won": fight["won"], "landed": true, "land": {}, "sea": fight, "loot": loot, "words": words})
	gs.pashas.fought(report, gs.pashas.of(o["pasha"]))
	gs._add_report(report)
	gs._memo.clear()
	gs._dirty = true
	gs.army_changed.emit()
	gs.resources_changed.emit()
	return report

static func ships(of: Dictionary) -> String:
	return ", ".join(of.keys().map(func(id): return "%d %s" % [of[id], GameData.unit_name(id)]))

# --- Time ------------------------------------------------------------------------------------------

func next_event(t: float) -> float:
	if not _live and not data["open"].is_empty():
		return t
	return float(data["next_at"]) if float(data["next_at"]) > t else INF

func tick(t: float) -> void:
	if not _live:
		_abandoned()
	if float(data["next_at"]) > 0.0 and float(data["next_at"]) <= t:
		data["next_at"] = 0.0
		if open():
			gs.add_news("serasker", "Ufukta yabancı yelkenler var: %s. Seferler › Devriye'den üstlerine gidebilirsin." % ", ".join(range(foes().size()).map(name_of)), t)
