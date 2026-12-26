extends RefCounted
## The towers inside the wall: the ruler raises them himself, a guard post (karakol) or a gun battery
## (tabya), on one of the free sites of the town, none of which touches a building. The wall's level
## says how many there may be, and each one costs a good deal more than the one before. In an akın
## they shoot and keep the buildings round them (core/akin.gd). Never hurried with tuğra: they are
## fighting power. Numbers: data/akin.json "town" ("sites", "tower", and "works": what a computer's
## town of a wall level has).

const Akin := preload("res://scripts/core/akin.gd")

var gs: Node

func _init(state: Node) -> void:
	gs = state

static func rules() -> Dictionary:
	return GameData.akin["town"]["tower"]

static func sites() -> Array:
	return GameData.akin["town"]["sites"]

static func site(i: int) -> Vector2:
	return Vector2(sites()[i][0], sites()[i][1])

static func fresh() -> Dictionary:
	return {"list": {}, "job": {}}

## Reads the towers of a city; one saved before the ruler built them himself keeps those its wall had brought.
static func read(c: Dictionary, raw: Dictionary) -> void:
	c["towers"] = fresh()
	var had: Variant = raw.get("towers")
	if not had is Dictionary:
		var wall := 0
		for id in c["plots"]:
			if c["plots"][id]["building"] == "surlar":
				wall = int(c["plots"][id]["level"])
		c["towers"]["list"] = given(wall)
		return
	if had.get("list") is Dictionary:
		for i in had["list"]:
			if _known(String(i), String(had["list"][i])):
				c["towers"]["list"][String(i)] = String(had["list"][i])
	var job: Variant = had.get("job")
	if job is Dictionary and _known(String(job.get("site", "")), String(job.get("kind", ""))) and not c["towers"]["list"].has(String(job["site"])):
		c["towers"]["job"] = {"site": String(job["site"]), "kind": String(job["kind"]), "start": float(job.get("start", 0.0)), "finish": float(job.get("finish", 0.0))}

static func _known(i: String, kind: String) -> bool:
	return i.is_valid_int() and int(i) >= 0 and int(i) < sites().size() and rules()["kinds"].has(kind)

## The towers a computer's town has behind a wall of this level: {site: kind}.
static func given(wall: int) -> Dictionary:
	var out := {}
	for w in Akin.works_of(wall):
		for i in sites().size():
			if site(i) == Vector2(w[1], w[2]):
				out[str(i)] = w[0]
	return out

# --- What stands --------------------------------------------------------------------------

func _own(index := -1) -> Dictionary:
	return gs.cities[index if index >= 0 else gs.current].get_or_add("towers", fresh())

## {site: kind}
func list(index := -1) -> Dictionary:
	return _own(index)["list"]

## {} or {"site", "kind", "start", "finish"}
func job(index := -1) -> Dictionary:
	return _own(index)["job"]

func count(index := -1) -> int:
	return list(index).size() + int(not job(index).is_empty())

## The towers of one's own city as the battle and the town's scene take them: [kind, x, y, 0].
func standing(index := -1) -> Array:
	return list(index).keys().map(func(i): return [list(index)[i], site(int(i)).x, site(int(i)).y, 0])

## How many the wall may shelter.
func room(wall := -1) -> int:
	return Akin.works_of(wall if wall >= 0 else gs.building_level("surlar")).size()

## The wall level that makes room for one more; 0 when there is none.
func next_room() -> int:
	for w in GameData.akin["town"]["works"]:
		if int(w[3]) > gs.building_level("surlar"):
			return int(w[3])
	return 0

func free_sites() -> Array:
	return range(sites().size()).filter(func(i): return not list().has(str(i)) and job().get("site", "") != str(i))

## The buildings that a tower of this kind keeps from here: their plots.
func keeps(kind: String, i: int) -> Array:
	var reach := float(GameData.akin["houses"][kind]["cover"]) / float(GameData.akin["town"]["scale"])
	var out := []
	for p in GameData.plots:
		if p["kind"] != "wall" and p["kind"] != "pirate" and gs.level_of(p["id"]) > 0:
			if Akin.far(p.get("art_pos", p["pos"]), site(i)) < reach:
				out.append(p["id"])
	return out

# --- Building -------------------------------------------------------------------------------

## What the next one costs: every tower that stands makes it dearer.
func cost(kind: String) -> Dictionary:
	var out := {}
	var base: Dictionary = rules()["kinds"][kind]["cost"]
	for res in base:
		out[res] = roundi(float(base[res]) * pow(float(rules()["growth"]), count()) / 50.0) * 50
	return out

func seconds(kind: String) -> int:
	return roundi(float(rules()["kinds"][kind]["seconds"]) * pow(float(rules()["time_growth"]), count()))

func check(kind: String) -> String:
	var wall: int = gs.building_level("surlar")
	if room() == 0:
		return "İlk kule için Surlar %d. seviye olmalı." % next_room()
	if wall < int(rules()["kinds"][kind]["wall"]):
		return "%s için Surlar %d. seviye olmalı." % [rules()["kinds"][kind]["name"], int(rules()["kinds"][kind]["wall"])]
	if not job().is_empty():
		return "Önce süren kule bitmeli."
	if count() >= room():
		return "Bütün kule yerlerin dolu. Surlar %d. seviyede bir yer daha açılır." % next_room() if next_room() > 0 else "Bütün kulelerin tamam."
	if gs.siege.occupied():
		return "Şehir işgal altındayken kule kurulmaz."
	return "" if gs.can_afford(cost(kind)) else "Kaynak yetmiyor."

func build(kind: String, i: int) -> String:
	gs.advance()
	var why := check(kind)
	if why == "" and not i in free_sites():
		why = "Orası dolu."
	if why != "":
		return why
	var price := cost(kind)
	var long := seconds(kind)
	for res in price:
		gs.resources[res] -= price[res]
	_own()["job"] = {"site": str(i), "kind": kind, "start": gs.now(), "finish": gs.now() + long}
	_changed()
	return ""

func seconds_left() -> int:
	return maxi(0, ceili(float(job().get("finish", 0.0)) - gs.now()))

## How far the one under way is, 0..1.
func share() -> float:
	var j := job()
	return clampf((gs.now() - float(j["start"])) / maxf(1.0, float(j["finish"]) - float(j["start"])), 0.0, 1.0) if not j.is_empty() else 0.0

func move_price() -> Dictionary:
	return {"akce": int(rules()["move_akce"]) * list().size()}

func move(from: int, to: int) -> String:
	gs.advance()
	if not list().has(str(from)) or not to in free_sites():
		return "Orası dolu."
	if not gs.can_afford(move_price()):
		return "Taşımak için %s akçe gerek." % gs.format_amount(move_price()["akce"])
	gs.resources["akce"] -= move_price()["akce"]
	list()[str(to)] = list()[str(from)]
	list().erase(str(from))
	_changed()
	return ""

## Takes one down; nothing comes back, but the next one is cheaper again.
func raze(i: int) -> String:
	if not list().has(str(i)):
		return "Burada kule yok."
	list().erase(str(i))
	_changed()
	return ""

func _changed() -> void:
	gs._dirty = true
	gs.resources_changed.emit()
	gs.towers_changed.emit()

# --- Time -------------------------------------------------------------------------------------

func next_event(t: float) -> float:
	var next := INF
	for i in gs.cities.size():
		if not job(i).is_empty():
			next = minf(next, maxf(t, float(job(i)["finish"])))
	return next

func tick(t: float) -> void:
	var done := false
	for i in gs.cities.size():
		var j := job(i)
		if j.is_empty() or float(j["finish"]) > t:
			continue
		list(i)[j["site"]] = j["kind"]
		_own(i)["job"] = {}
		gs.add_news("serasker", "%s: yeni %s ayakta, nöbetçileri yerini aldı." % [gs.cities[i]["name"], String(rules()["kinds"][j["kind"]]["name"]).to_lower()], t, i)
		done = true
	if done:
		_changed()
