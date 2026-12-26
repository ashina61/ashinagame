extends RefCounted
## What the city scene shows: the player's own city, or the occupied town of another that
## he has gone to see (guest). The layers of the city ask here instead of GameState, so
## one scene draws both.

const Siege := preload("res://scripts/core/siege.gd")

## {} at home, else {"island", "spot", "name", "owner", "level", "plots", "divan"}.
static var guest: Dictionary = {}

static func visiting() -> bool:
	return not guest.is_empty()

## A look at the town of an ally, not at one that we hold.
static func friendly() -> bool:
	return visiting() and GameState.allies.is_ally(guest["owner"])

## Our garrison or fleet at the town on show.
static func _held(kind: String) -> Dictionary:
	return GameState.stationed_at(guest["island"], guest["spot"], kind)

static func key() -> String:
	return "%s:%s" % [guest["island"], guest["spot"]] if visiting() else String(GameState.city.get("id", ""))

static func building_of(plot_id: String) -> String:
	return String(guest["plots"].get(plot_id, ["", 0])[0]) if visiting() else GameState.building_of(plot_id)

static func level_of(plot_id: String) -> int:
	return int(guest["plots"].get(plot_id, ["", 0])[1]) if visiting() else GameState.level_of(plot_id)

static func plot_with(building_id: String) -> String:
	if not visiting():
		return GameState.plot_with(building_id)
	return plot_of(guest["plots"], building_id)

static func building_level(building_id: String) -> int:
	return level_of(plot_with(building_id)) if visiting() else GameState.building_level(building_id)

## Who holds the town ("held") or its port ("port"): GameState.ME when it is we.
static func holder(side: String) -> String:
	if not visiting():
		return GameState.siege.holder(side)
	return GameState.ME if not _held("occupy" if side == Siege.TOWN else "blockade").is_empty() else ""

static func force(side: String) -> Dictionary:
	if not visiting():
		return GameState.siege.force(side)
	return _held("occupy").get("units", {}) if side == Siege.TOWN else _held("blockade").get("fleet", {})

static func occupied() -> bool:
	return holder(Siege.TOWN) != ""

static func port_shut() -> bool:
	return holder(Siege.PORT) != ""

static func banner() -> Dictionary:
	return GameState.city_banner() if not visiting() else GameState.banner_of(guest["owner"]) if friendly() else GameState.my_banner()

static func population() -> float:
	return 60.0 + int(guest["level"]) * 38.0 if visiting() else GameState.population

static func ships() -> int:
	return clampi(int(guest["level"]) / 4, 0, 4) if visiting() else GameState.ships_free()

static func rage() -> float:
	return GameState.vali.unrest(_held("occupy"), GameState.now()) / 100.0

## 0..1: how angry the crowd on the square is.
static func anger() -> float:
	if visiting():
		return clampf((rage() - 0.35) / 0.65, 0.0, 1.0) if occupied() else 0.0
	if GameState.siege.occupied():
		return 0.0   # under foreign spears nobody gathers
	return maxf(GameState.corruption(), clampf(-GameState.happiness() / 200.0, 0.0, 1.0))

static func burning() -> float:
	return clampf((rage() - 0.6) / 0.4, 0.0, 1.0) if visiting() else GameState.burning()

## The town of a governor as it must look at his level: his palace, his wall, the harbour
## and as many works as such a town has. The same every time one looks.
static func of_governor(island: String, spot: String) -> Dictionary:
	var n: Dictionary = GameState.neighbor_at(island, spot)
	if n.is_empty() or n.get("camp", false):
		return {}
	return {"island": island, "spot": spot, "name": n["city"], "owner": n["owner"], "level": n["level"], "plots": plots_of("%s:%s" % [island, spot], int(n["level"]))}

## The buildings of a town of this level: {plot: [building, level]}; the same key, the same town.
static func plots_of(key_: String, level: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key_)
	var plots := {}
	var first := {"divan": "slot_01", "surlar": "slot_08", "iskele": "slot_04", "tersane": "slot_23"}
	for id in first:
		if level >= {"divan": 1, "surlar": 2, "iskele": 1, "tersane": 4}[id]:
			plots[first[id]] = [id, clampi(level + (0 if id == "divan" else rng.randi_range(-1, 1)), 1, GameData.max_level(id))]
	var works := ["baltaci_ocagi", "ambar", "kisla", "medrese", "cami", "bedesten", "kahvehane", "hamam", "neccarhane", "kervansaray", "tophane", "nakkashane"]
	for id in GameData.buildings:
		var def: Dictionary = GameData.building(id)
		if not id in works and String(def.get("plot", "land")) == "land" and not id in ["divan", "palace"]:
			works.append(id)
	works = works.filter(func(id): return GameData.has_building(id) and GameData.building(id).get("city", "") != "capital")
	var free := GameData.plots.filter(func(p): return p["kind"] == "land" and p["id"] != "slot_01").map(func(p): return p["id"])
	for i in range(free.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: String = free[i]
		free[i] = free[j]
		free[j] = swap
	for i in mini(mini(4 + level, works.size()), free.size()):
		plots[free[i]] = [works[i], clampi(level - rng.randi_range(0, 3), 1, GameData.max_level(works[i]))]
	return plots

## The same town as the battle of an akın needs it (core/akin.gd): its plots and the look of its wall.
static func for_akin(island: String, spot: String) -> Dictionary:
	var t := of_governor(island, spot)
	if t.is_empty():
		return {}
	var wall: Array = t["plots"].get(plot_of(t["plots"], "surlar"), ["", 0])
	return {"name": t["name"], "owner": t["owner"], "plots": t["plots"], "wall": int(wall[1]), "look": preload("res://scripts/city_wall.gd").look_of(int(wall[1]))}

## A city of the player's own as its defenders see it. foe: who comes.
static func for_home(index: int, foe := "") -> Dictionary:
	var c: Dictionary = GameState.cities[index]
	var plots := {}
	var wall := 0
	for id in c["plots"]:
		var b: Dictionary = c["plots"][id]
		if String(b.get("building", "")) != "" and int(b.get("level", 0)) > 0:
			plots[id] = [b["building"], int(b["level"])]
			if b["building"] == "surlar":
				wall = int(b["level"])
	return {"name": c["name"], "owner": GameState.ME, "plots": plots, "wall": wall, "look": preload("res://scripts/city_wall.gd").look_of(wall), "foe": foe, "works": GameState.towers.standing(index)}

## The towers in the streets of the town on show: [kind, x, y, _].
static func posts() -> Array:
	return GameState.towers.standing() if not visiting() else preload("res://scripts/core/akin.gd").works_of(building_level("surlar"))

static func plot_of(plots: Dictionary, building_id: String) -> String:
	for id in plots:
		if plots[id][0] == building_id:
			return id
	return ""
