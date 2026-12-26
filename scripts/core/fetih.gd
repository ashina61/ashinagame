extends RefCounted
## Fetih seferi: five lands, eight strongholds in each, taken one after another with the real army
## of the town the player stands in. The army is there at once, the player leads it himself (akın or
## sea battle), and who falls has fallen. Every stronghold gives its prize once per hilâl; it then
## pays haraç into the purse of the campaign, and now and then one of them rises again.
## After each conquest the scouts need hours to find the way to the next. Numbers: data/fetih.json.

const Battle := preload("res://scripts/core/battle.gd")
const Akin := preload("res://scripts/core/akin.gd")
const Deniz := preload("res://scripts/core/deniz.gd")
const STOPS := 8

var gs: Node
var rules: Dictionary = {}
## {"hilal": [0..3 for each stop], "next_at": when the next is found, "purse": akçe, "since": time,
##  "rebel": stop or -1, "rebel_at": when the next one rises, "open": the battle under way or {}}
var data: Dictionary = {}
## The battle is on the screen; one found in a save when the game opens is not.
var _live := false

func _init(state: Node) -> void:
	gs = state
	rules = GameData.conquest
	data = fresh()

static func fresh() -> Dictionary:
	var h := []
	h.resize(GameData.conquest.get("lands", []).size() * STOPS)
	h.fill(0)
	return {"hilal": h, "next_at": 0.0, "purse": 0.0, "since": 0.0, "rebel": -1, "rebel_at": 0.0, "open": {}}

func read(raw: Variant) -> void:
	data = fresh()
	if not raw is Dictionary:
		return
	if raw.get("hilal") is Array:
		for i in mini(raw["hilal"].size(), total()):
			var h := clampi(int(raw["hilal"][i]), 0, 3)
			if h == 0:
				break       # nobody stands behind a wall that still holds
			data["hilal"][i] = h
	for key in ["next_at", "purse", "since", "rebel_at"]:
		data[key] = maxf(0.0, float(raw.get(key, 0.0)))
	data["purse"] = minf(data["purse"], purse_cap())
	var r := int(raw.get("rebel", -1))
	data["rebel"] = r if r >= 0 and r < front() else -1
	var o: Variant = raw.get("open")
	if o is Dictionary and (o.get("begun", false) or _live) and o.get("army") is Dictionary and int(o.get("stop", -1)) in range(total()):
		data["open"] = {"stop": int(o["stop"]), "city": String(o.get("city", "")), "pasha": String(o.get("pasha", "")), "seed": int(o.get("seed", 1)), "begun": bool(o.get("begun", false)), "army": {}}
		for id in o["army"]:
			if GameData.units.has(id):
				data["open"]["army"][id] = maxi(0, int(o["army"][id]))

# --- The map -----------------------------------------------------------------------------

func total() -> int:
	return rules["lands"].size() * STOPS

func land(i: int) -> Dictionary:
	return rules["lands"][i]

func stop(i: int) -> Dictionary:
	return rules["lands"][i / STOPS]["stops"][i % STOPS]

func hilals(i: int) -> int:
	return int(data["hilal"][i])

## The first stronghold that still holds; total() when all have fallen.
func front() -> int:
	var i: int = data["hilal"].find(0)
	return total() if i < 0 else i

## How many strongholds of a land have fallen.
func taken(land_i: int) -> int:
	return clampi(front() - land_i * STOPS, 0, STOPS)

func all_hilals() -> int:
	return data["hilal"].reduce(func(a, b): return a + b, 0)

func open() -> bool:
	return gs.building_level("divan", 0) >= int(rules["divan"])

func wait_left() -> int:
	return maxi(0, ceili(float(data["next_at"]) - gs.now()))

func rises(i: int) -> bool:
	return int(data["rebel"]) == i

func bonus(key: String) -> float:
	var out := 0.0
	for l in rules["lands"].size():
		if taken(l) >= STOPS:
			out += float(land(l)["done"].get(key, 0.0))
	return out

# --- Who holds it --------------------------------------------------------------------------

## The men (or ships) in it, always the same for one stronghold.
func force(i: int) -> Dictionary:
	var s := stop(i)
	var base: Dictionary = gs._ai_base(GameData.home_island(), int(s["level"]), s["kind"] == "oba")
	var out: Dictionary = base["fleet" if s["kind"] == "deniz" else "units"].duplicate()
	if i % STOPS == STOPS - 1:
		for id in out:
			out[id] = ceili(int(out[id]) * 1.2)     # the lord's own guard
	return out

func wall(i: int) -> int:
	return clampi(roundi(int(stop(i)["level"]) * 0.6), 2, GameData.max_level("surlar")) if stop(i)["kind"] == "kale" else 0

func _town(i: int) -> Dictionary:
	if stop(i)["kind"] != "kale":
		return {}
	var plots: Dictionary = load("res://scripts/town_view.gd").plots_of("fetih:%d" % i, int(stop(i)["level"]))
	var gate: String = load("res://scripts/town_view.gd").plot_of(plots, "surlar")
	plots[gate][1] = wall(i)
	return {"name": stop(i)["name"], "owner": land(i / STOPS)["lord"], "plots": plots, "wall": wall(i), "look": load("res://scripts/city_wall.gd").look_of(wall(i))}

## What is won with the hilâls from `had` (not counted) up to `now_`.
func prize(i: int, had: int, now_: int) -> Dictionary:
	var stock: Dictionary = gs._ai_base(GameData.home_island(), int(stop(i)["level"]))["stock"]
	var share := 0.0
	if rises(i) and had >= 1:
		share = float(rules["rebel"]["prize"]) if now_ > 0 else 0.0
	for h in range(had, now_):
		share += float(rules["hilal_share"][h])
	if i % STOPS == STOPS - 1:
		share *= float(rules["boss"])
	var out := {}
	for res in stock:
		if roundi(int(stock[res]) * share) > 0:
			out[res] = roundi(int(stock[res]) * share)
	return out

# --- Going there ------------------------------------------------------------------------------

func kind_of(i: int) -> String:
	return "sea" if stop(i)["kind"] == "deniz" else "land"

func check(i: int, army := {}, pasha := "") -> String:
	if not open():
		return "Fetih seferi Divanhane %d. seviyede açılır." % int(rules["divan"])
	if i < 0 or i >= total() or i > front():
		return "Önce önündeki hedefler düşmeli."
	if i == front() and wait_left() > 0:
		return "Keşif kolu yolu arıyor: %s." % gs.format_span(wait_left())
	if gs.siege.occupied(gs.current):
		return "Bu şehir işgal altında; önce onu kurtar."
	if gs.realm.resting():
		return "İnzivadayken sefere çıkılmaz."
	if army.is_empty():
		return "Gönderilecek birlik seç."
	for id in army:
		if int(army[id]) > gs.unit_count(id) or GameData.unit(id)["kind"] != kind_of(i):
			return "Bu kadar birliğin yok."
	if not Battle.can_fight(army):
		return "Savaşacak birlik yok."
	return gs.pashas.check_lead(pasha) if pasha != "" else ""

## The battle ready to be played, or null.
func start(i: int, army: Dictionary, pasha := "") -> RefCounted:
	gs.advance()
	if check(i, army, pasha) != "":
		return null
	var dice := randi() % 100000
	data["open"] = {"stop": i, "army": army.duplicate(), "city": gs.city["id"], "pasha": pasha, "seed": dice, "begun": false}
	_live = true
	var up: Dictionary = gs.battle_bonus(gs.pashas.of(pasha))
	if kind_of(i) == "sea":
		var d := Deniz.new()
		d.setup(army, force(i), up, dice, {"foe": land(i / STOPS)["lord"]})
		return d
	var a := Akin.new()
	a.setup(army, force(i), int(stop(i)["level"]), up, dice, _town(i), gs.battle_sky("fetih%d" % dice))
	return a

## The first man is down: walking away from here is a battle lost or won without the player.
func begin() -> void:
	if not data["open"].is_empty():
		data["open"]["begun"] = true
		gs._dirty = true
		gs.save_game()

## The battle is over. Returns its report.
func finish(sim: RefCounted) -> Dictionary:
	var o: Dictionary = data["open"]
	if o.is_empty():
		return {}
	var fight: Dictionary = sim.result()
	if not "ships" in sim:
		fight["akin"]["orders"] = sim.orders.duplicate(true)
		fight["akin"]["seed"] = int(o["seed"])
		fight["akin"]["up"] = sim.bonus_used()
	return _settle(fight, sim.hilals() if not "ships" in sim else sea_hilals(fight))

func sea_hilals(fight: Dictionary) -> int:
	if not fight["won"]:
		return 0
	var lost := 100.0 * Battle.count(fight["attacker"]["lost"]) / maxf(1.0, Battle.count(fight["attacker"]["start"]))
	return 3 if lost <= float(rules["sea_hilal"][0]) else 2 if lost <= float(rules["sea_hilal"][1]) else 1

## A battle that was broken off by closing the game: the Serasker fought it to the end.
func _abandoned() -> void:
	var o: Dictionary = data["open"]
	if o.is_empty():
		return
	if not o["begun"] or gs.city_index(o["city"]) < 0:
		data["open"] = {}
		return
	var fight: Dictionary = Battle.fight(o["army"], force(o["stop"]), wall(o["stop"]), gs.battle_bonus(gs.pashas.of(o["pasha"])), {}, int(stop(o["stop"])["level"]))
	_settle(fight, 1 if fight["won"] else 0)

func _settle(fight: Dictionary, got: int) -> Dictionary:
	var o: Dictionary = data["open"]
	data["open"] = {}
	var i: int = o["stop"]
	var t: float = gs.now()
	var city_i := maxi(0, gs.city_index(o["city"]))
	var had := hilals(i)
	gs.siege._settle(city_i, o["army"], fight["attacker"]["end"])
	_accrue(t)
	var loot := prize(i, had, maxi(had, got)) if got > 0 else {}
	for res in loot:
		gs.cities[city_i]["resources"][res] = float(gs.cities[city_i]["resources"].get(res, 0.0)) + int(loot[res])
	var words := "%s hâlâ onların. Ordunu topla, yine dene." % stop(i)["name"]
	if got > 0:
		words = "%s senin. Artık sefer kesene haraç öder." % stop(i)["name"] if had == 0 else "%s yine senin." % stop(i)["name"]
		data["hilal"][i] = maxi(had, got)
		if rises(i):
			data["rebel"] = -1
			_next_rebel(t)
		if had == 0:
			data["next_at"] = t + float(land(i / STOPS)["march_hours"]) * 3600.0
			if front() == int(rules["rebel"]["from"]):
				_next_rebel(t)
			if i % STOPS == STOPS - 1:
				words = "%s düştü, %s diz çöktü!" % [stop(i)["name"], land(i / STOPS)["lord"]]
				gs.add_news("serasker", "%s baştan başa senin: %s diz çöktü." % [land(i / STOPS)["name"], land(i / STOPS)["lord"]], t)
	var sea := kind_of(i) == "sea"
	var report: Dictionary = gs._new_report("raid", t, {
		"island": gs.cities[city_i]["island"], "spot": "", "target": stop(i)["name"], "owner": land(i / STOPS)["lord"], "level": int(stop(i)["level"]), "from": gs.cities[city_i]["name"],
		"mode": "fetih", "won": got > 0, "landed": true, "land": {} if sea else fight, "sea": fight if sea else {}, "loot": loot, "words": words, "hilal": got, "stop": i})
	gs.pashas.fought(report, gs.pashas.of(o["pasha"]))
	gs._add_report(report)
	gs._memo.clear()
	gs._dirty = true
	gs.army_changed.emit()
	gs.resources_changed.emit()
	gs.conquest_changed.emit()
	return report

# --- Haraç -----------------------------------------------------------------------------------

func tribute_per_hour() -> float:
	var out := 0.0
	for i in front():
		if not rises(i):
			out += int(stop(i)["level"]) * float(rules["tribute_per_level"]) * hilals(i) / 3.0
	return out

func purse_cap() -> float:
	return tribute_per_hour() * float(rules["purse_hours"])

func purse(t := -1.0) -> int:
	t = gs.now() if t < 0.0 else t
	if float(data["since"]) <= 0.0:
		return int(data["purse"])
	return int(maxf(float(data["purse"]), minf(purse_cap(), float(data["purse"]) + tribute_per_hour() * maxf(0.0, t - float(data["since"])) / 3600.0)))

func _accrue(t: float) -> void:
	data["purse"] = float(purse(t))
	data["since"] = t

func collect() -> int:
	gs.advance()
	_accrue(gs.now())
	var n := int(data["purse"])
	data["purse"] = 0.0
	gs.resources["akce"] = float(gs.resources["akce"]) + n
	gs._dirty = true
	gs.resources_changed.emit()
	gs.conquest_changed.emit()
	return n

# --- Time ---------------------------------------------------------------------------------------

func _next_rebel(t: float) -> void:
	var span: Array = rules["rebel"]["hours"]
	data["rebel_at"] = t + randf_range(float(span[0]), float(span[1])) * 3600.0

func next_event(t: float) -> float:
	if not _live and not data["open"].is_empty():
		return t
	var next := INF
	if front() < total() and float(data["next_at"]) > t:
		next = float(data["next_at"])
	if int(data["rebel"]) < 0 and float(data["rebel_at"]) > t:
		next = minf(next, float(data["rebel_at"]))
	return next

func tick(t: float) -> void:
	if not _live:
		_abandoned()
	if float(data["next_at"]) > 0.0 and float(data["next_at"]) <= t:
		data["next_at"] = 0.0
		if front() < total():
			gs.add_news("serasker", "Fetih seferi: keşif kolu %s yolunu buldu." % stop(front())["name"], t)
			gs.conquest_changed.emit()
	if int(data["rebel"]) < 0 and float(data["rebel_at"]) > 0.0 and float(data["rebel_at"]) <= t:
		var i := randi() % front()
		_accrue(t)
		data["rebel"] = i
		data["rebel_at"] = 0.0
		gs.add_news("serasker", "%s ayaklandı! Bastırılana kadar haraç ödemez." % stop(i)["name"], t)
		gs.conquest_changed.emit()

func to_dict() -> Dictionary:
	return data.duplicate(true)
