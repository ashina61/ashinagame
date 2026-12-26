extends RefCounted
## A city of the player in enemy hands: occupied by land, its port shut by sea,
## or both. The rules follow the classic island games:
##  - an occupied city keeps working for its owner, but its army may not leave the
##    gates, drilling costs more and a share of the tax goes to the occupier;
##  - through a blockaded port nothing sails: no trade, no goods in or out, no war;
##    ships that try to come in are turned back and lose part of their cargo;
##  - the owner rises against the garrison, breaks the blockade with his warships,
##    pays a ransom, or waits until the enemy's supplies run out.
## A governor whose town the player held answers in kind (goal_of).
##
## State lives in the city: "held_by", "held_until", "held_men", "held_level" and
## "port_by", "port_until", "port_ships", "port_level". Numbers: units.json, ai.hold.

const Battle := preload("res://scripts/core/battle.gd")
const TOWN := "held"
const PORT := "port"

var gs: Node

func _init(state: Node) -> void:
	gs = state

static func fresh() -> Dictionary:
	return {"held_by": "", "held_until": 0.0, "held_men": {}, "held_level": 1, "port_by": "", "port_until": 0.0, "port_ships": {}, "port_level": 1}

static func read(into: Dictionary, raw: Dictionary) -> void:
	for side in [TOWN, PORT]:
		into[side + "_by"] = String(raw.get(side + "_by", ""))
		into[side + "_until"] = float(raw.get(side + "_until", 0.0))
		into[side + "_level"] = maxi(1, int(raw.get(side + "_level", 1)))
		var key: String = force_key(side)
		into[key] = {}
		var force: Variant = raw.get(key, {})
		if typeof(force) == TYPE_DICTIONARY:
			for id in force:
				if GameData.units.has(id) and int(force[id]) > 0:
					into[key][id] = int(force[id])

static func force_key(side: String) -> String:
	return "held_men" if side == TOWN else "port_ships"

func rule(key: String, fallback := 0.0) -> float:
	return float(GameData.army.get("ai", {}).get("hold", {}).get(key, fallback))

func _city(index: int) -> Dictionary:
	var i: int = gs.current if index < 0 else index
	return gs.cities[i] if i >= 0 and i < gs.cities.size() else {}

## Who holds this side of the city, or "". While the simulation catches up it follows its clock.
func holder(side: String, index := -1) -> String:
	var c := _city(index)
	return String(c.get(side + "_by", "")) if float(c.get(side + "_until", 0.0)) > gs.realm.clock() else ""

func occupied(index := -1) -> bool:
	return holder(TOWN, index) != ""

func port_shut(index := -1) -> bool:
	return holder(PORT, index) != ""

func force(side: String, index := -1) -> Dictionary:
	return _city(index).get(force_key(side), {})

func seconds_left(side: String, index := -1) -> int:
	return maxi(0, ceili(float(_city(index).get(side + "_until", 0.0)) - gs.now()))

## Another player's hold comes from the server; his garrison is not known.
func from_server(side: String, index := -1) -> bool:
	return holder(side, index) != "" and force(side, index).is_empty()

## Tax share that goes to the occupier.
func tax_factor(index := -1) -> float:
	return 1.0 - rule("tax_pct", 20) / 100.0 if occupied(index) else 1.0

func drill_factor() -> int:
	return int(rule("drill_cost", 2)) if occupied() else 1

## Whether a mission of this kind may leave the current city.
func gate(kind: String) -> int:
	if kind == "spy":
		return gs.Mission.OK   # a lone man always finds a fishing boat
	if port_shut():
		return gs.Mission.PORT_SHUT
	if gs.goc.moving():
		return gs.Mission.MOVING
	if kind in ["raid", "occupy", "blockade"] and gs.goc.calm_left() > 0:
		return gs.Mission.SETTLING
	if occupied() and kind in ["raid", "occupy", "blockade", "deploy", "colonize"]:
		return gs.Mission.OCCUPIED
	return gs.Mission.OK

func seize(index: int, side: String, owner: String, army: Dictionary, level: int, t: float, until := -1.0) -> void:
	var c := _city(index)
	c[side + "_by"] = owner
	c[side + "_until"] = until if until >= 0.0 else t + rule("occupy_hours" if side == TOWN else "blockade_hours", 10) * 3600.0
	c[side + "_level"] = maxi(1, level)
	c[force_key(side)] = army.duplicate()
	_changed()

func release(index: int, side: String) -> void:
	var c := _city(index)
	c[side + "_by"] = ""
	c[side + "_until"] = 0.0
	c[force_key(side)] = {}
	_changed()

func _changed() -> void:
	gs._dirty = true
	gs.profile_changed.emit()
	gs.siege_changed.emit()
	gs.resources_changed.emit()

func next_event(t: float) -> float:
	var next := INF
	for c in gs.cities:
		for side in [TOWN, PORT]:
			if c.get(side + "_by", "") != "":
				next = minf(next, maxf(float(c[side + "_until"]), t))
	return next

## The enemy's bread runs out and he sails home.
func tick(t: float) -> void:
	for i in gs.cities.size():
		var c: Dictionary = gs.cities[i]
		for side in [TOWN, PORT]:
			if c.get(side + "_by", "") != "" and float(c[side + "_until"]) <= t:
				gs.add_news("serasker", ("%s askerlerini %s şehrinden çekti." if side == TOWN else "%s %s limanındaki ablukayı kaldırdı.") % [c[side + "_by"], c["name"]], t, i)
				release(i, side)

# --- The enemy comes ---------------------------------------------------------------

## What an angry governor sails for: "loot", "occupy" or "blockade".
## A held town pays back in the same coin; after a raid it is his turn of mind.
func goal_of(index: int, level: int, fleet: Dictionary, answer_to := "raid") -> String:
	if gs.building_level("divan", index) < int(rule("min_divan", 5)):
		return "loot"
	var wish: String = answer_to if answer_to != "raid" else ["loot", "occupy", "blockade"][gs._next_id % 3]
	if wish == "occupy" and level >= int(rule("occupy_from_level", 3)):
		return "occupy"
	if wish == "blockade" and not fleet.is_empty():
		return "blockade"
	return "loot"

## Enemy galleys before the harbour: the warships at home meet them.
func resolve_blockade(m: Dictionary, t := -1.0, led := {}) -> void:
	t = float(m["arrive"]) if t < 0.0 else t
	var i: int = gs.city_index(m["to"])
	if i < 0:
		return
	var home: Dictionary = _home(i, "sea") if led.is_empty() else m["stood"]
	var report: Dictionary = gs._new_report("defense", t, {
		"island": m["island"], "spot": m["spot"], "target": gs.cities[i]["name"], "owner": m.get("owner", ""), "from": m.get("town", ""),
		"mode": "blockade", "won": false, "land": {}, "sea": {}, "loot": {},
	})
	var left: Dictionary = m["fleet"]
	if Battle.can_fight(home):
		var sea: Dictionary = Battle.fight(m["fleet"], home, 0, {}, gs.battle_bonus(gs.pashas.seated(i), true)) if led.is_empty() else led
		report["sea"] = sea
		report["won"] = not sea["won"]
		_settle(i, home, sea["defender"]["end"])
		left = sea["attacker"]["end"]
	if not report["won"]:
		seize(i, PORT, m.get("owner", ""), left, int(m.get("level", 1)), t)
	m["report"] = report["id"]
	gs.pashas.fought(report, gs.pashas.seated(i))
	gs._add_report(report)
	gs.army_changed.emit()

func _home(index: int, kind: String) -> Dictionary:
	var out := {}
	var units: Dictionary = gs.cities[index]["units"]
	for id in units:
		if GameData.unit(id).get("kind", "") == kind and int(units[id]) > 0:
			out[id] = int(units[id])
	return out

func _settle(index: int, before: Dictionary, after: Dictionary) -> void:
	var units: Dictionary = gs.cities[index]["units"]
	# Ships taken from the enemy come on top; who joined while the battle went on stays.
	for id in before.merged(after):
		var left := int(units.get(id, 0)) - int(before.get(id, 0)) + int(after.get(id, 0))
		if left > 0:
			units[id] = left
		else:
			units.erase(id)

## A friendly ship meets the blockade: part of its cargo is taken, the rest goes back.
func turn_back(m: Dictionary, index: int) -> void:
	var lost := {}
	for res in m["cargo"]:
		var n := floori(int(m["cargo"][res]) * rule("seize_pct", 20) / 100.0)
		if n > 0:
			lost[res] = n
			m["cargo"][res] = int(m["cargo"][res]) - n
	m["turned"] = true
	var c: Dictionary = gs.cities[index]
	gs.add_news("kethuda" if m["kind"] == "transport" else "serasker", "%s limanı ablukada: %s." % [c["name"],
		"gemiler geri döndü, yükün bir kısmı kaptırıldı" if not lost.is_empty() else "gemiler geri döndü"], float(m["arrive"]), index)

# --- The owner strikes back ----------------------------------------------------------

## "" when the current city can rise (TOWN) or sail out (PORT), else why not.
func check_strike(side: String) -> String:
	if holder(side) == "":
		return "Şehir zaten senin elinde." if side == TOWN else "Liman zaten açık."
	if from_server(side):
		return "Bu düğüm oyuncular arası savaş açılınca çalışacak."
	if not Battle.can_fight(_strikers(side)):
		return "Şehirde savaşacak asker yok. Kışla'da asker yetiştir." if side == TOWN else "Limanda savaş gemisi yok. Tersane'de gemi yap."
	return ""

## The garrison with the allies in the town, or the warships.
func _strikers(side: String) -> Dictionary:
	return gs.allies.joined(gs.current, _home(gs.current, "land"), gs.now()) if side == TOWN else _home(gs.current, "sea")

## The garrison rises against the occupier, or the warships sail out against the
## blockade. Fought at once; what is left of the enemy stays. Returns the report or {}.
func strike(side: String, led := {}) -> Dictionary:
	gs.advance()
	if check_strike(side) != "":
		return {}
	var i: int = gs.current
	var c := _city(i)
	# A battle the player led took its time: only what sailed out in it can be missing from it.
	var ours: Dictionary = led["attacker"]["start"] if side == PORT and not led.is_empty() else _home(i, "land" if side == TOWN else "sea")
	var owner := holder(side)
	var fight: Dictionary = Battle.fight(_strikers(side), force(side), 0, gs.battle_bonus(gs.pashas.seated(i))) if led.is_empty() else led
	_settle(i, ours, gs.allies.shared(i, ours, fight["attacker"]["end"], gs.now()) if side == TOWN else fight["attacker"]["end"])
	var report: Dictionary = gs._new_report("raid", gs.now(), {
		"island": c["island"], "spot": c["spot"], "target": c["name"], "owner": owner, "level": int(c[side + "_level"]), "from": c["name"],
		"mode": "revolt" if side == TOWN else "harbour", "won": fight["won"], "landed": true,
		"land": fight if side == TOWN else {}, "sea": fight if side == PORT else {}, "loot": {},
	})
	if fight["won"]:
		release(i, side)
	else:
		c[force_key(side)] = fight["defender"]["end"]
		_changed()
	gs.pashas.fought(report, gs.pashas.seated(i))
	gs._add_report(report)
	gs.army_changed.emit()
	return report

## What the enemy asks to leave; it shrinks as his time runs out.
func ransom(side: String, index := -1) -> int:
	var c := _city(index)
	var whole := rule("occupy_hours" if side == TOWN else "blockade_hours", 10) * 3600.0
	var share := clampf(seconds_left(side, index) / whole, 0.0, 1.0)
	return ceili(int(c.get(side + "_level", 1)) * rule("ransom_per_level", 150) * (0.4 + 0.6 * share) / 10.0) * 10

func pay(side: String) -> bool:
	gs.advance()
	if holder(side) == "" or from_server(side) or gs.amount("akce") < ransom(side):
		return false
	gs.resources["akce"] -= ransom(side)
	gs.add_news("serasker", "%s fidyeyi aldı ve %s." % [holder(side), "askerlerini şehirden çekti" if side == TOWN else "limandan demir aldı"], gs.now(), gs.current)
	release(gs.current, side)
	return true

# --- Flight ------------------------------------------------------------------------------

## A town that is sacked again and again may leave: its people load everything on ships and
## found it anew, buildings and all, on a far quiet island. Three sacks in two days open the way.
func count_sack(index: int, t: float) -> void:
	var c := _city(index)
	c["sacks"] = c.get("sacks", []).filter(func(x): return t - float(x) < rule("flee_hours", 48) * 3600.0) + [t]
	if sacks(index) >= int(rule("flee_after", 3)):
		gs.add_news("divan", "%s durmadan yağmalanıyor. Halk uzak bir adaya göç etmeye hazır." % c["name"], t, index)

func sacks(index := -1) -> int:
	return _city(index).get("sacks", []).filter(func(x): return gs.now() - float(x) < rule("flee_hours", 48) * 3600.0).size()

## "" when the city may leave, else why not.
func check_flee(index := -1) -> String:
	var c := _city(index)
	var i: int = gs.current if index < 0 else index
	if sacks(index) < int(rule("flee_after", 3)):
		return "Göç için şehrin iki günde %d kez yağmalanmış olmalı." % int(rule("flee_after", 3))
	if Online.is_online():
		return "Göç, oyuncular arası savaş açılınca çalışacak."
	if occupied(i) or port_shut(i):
		return "Şehir düşman elindeyken göç edilemez."
	if gs.missions.any(func(m): return m["kind"] != "attack_in" and (m.get("from", "") == c["id"] or m.get("to", "") == c["id"])):
		return "Önce yoldaki gemilerin ve askerlerin dönsün."
	return "" if not _refuges(i).is_empty() else "Boş ada kalmamış."

## Free places on islands far away, the nearer half of the sea left out.
func _refuges(index: int) -> Array:
	var from: String = gs.cities[index]["island"]
	var ids: Array = GameData.island_ids().duplicate()
	ids.sort_custom(func(a, b): return GameData.island_distance(from, a) > GameData.island_distance(from, b))
	return ids.slice(0, maxi(1, ids.size() / 2)).filter(func(id): return id != from and not gs.settle.free_spots(id).is_empty())

## Sails away for good; returns "" or why not.
func flee(index := -1) -> String:
	var why := check_flee(index)
	if why != "":
		return why
	var i: int = gs.current if index < 0 else index
	var far := _refuges(i)
	var island: String = far[randi() % far.size()]
	gs.missions = gs.missions.filter(func(m): return not (m["kind"] == "attack_in" and m.get("to", "") == gs.cities[i]["id"]))
	gs.cities[i]["sacks"] = []
	gs.cities[i].erase("burnt_at")
	gs.move_city(i, island, gs.settle.free_spots(island)[0])
	gs.add_news("divan", "%s halkı %s üzerinde yeni yurdunu kurdu." % [gs.cities[i]["name"], GameData.island_data(island).get("name", "")], gs.now(), i)
	gs.missions_changed.emit()
	return ""
