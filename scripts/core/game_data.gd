extends Node
## Read-only game tables loaded from res://data. Nothing here changes at runtime.

const BUILDINGS_PATH := "res://data/buildings.json"
const LAYOUT_PATH := "res://data/city_layout.json"
const ECONOMY_PATH := "res://data/economy.json"
const WORLD_PATH := "res://data/world.json"
## The rest of the wide sea (tools/make_islands.py).
const ISLANDS_PATH := "res://data/islands.json"
const SPECIAL_SITE_IDS := {"mermer": "tas_ocagi", "kahve": "kahve_bahcesi", "cini": "cini_atolyesi", "guherchile": "guherchile_ocagi"}
const RESEARCH_PATH := "res://data/research.json"
const UNITS_PATH := "res://data/units.json"
const QUESTS_PATH := "res://data/quests.json"
const PIRACY_PATH := "res://data/piracy.json"
const ABIDES_PATH := "res://data/abides.json"
const REALM_PATH := "res://data/realm.json"
const PLOT_KIND_NAMES := {"land": "Kara arsası", "coast": "Liman arsası", "wall": "Sur kapısı", "pirate": "Korsan burnu"}

var buildings: Dictionary = {}
var plots: Array[Dictionary] = []
var tier_levels: Array[int] = [1]
var economy: Dictionary = {}
## The home island in the old single-island shape (spots, sites, neighbours).
var island: Dictionary = {}
var world: Dictionary = {}
var _islands: Dictionary = {}
## Every island as written in the data, its coordinate, and the way back.
var _chart: Dictionary = {}
var _places: Dictionary = {}
var _cells: Dictionary = {}
var branches: Array = []
var research: Array = []
## Whole units.json: "units", "roles", "battle", "ai".
var army: Dictionary = {}
var units: Dictionary = {}
## Vezir advice chain, in order.
var quests: Array = []
var advisor := ""
## Korsan Kalesi: cruises, crew, rival captains, season rewards.
var piracy: Dictionary = {}
## Island monuments: levels, donations, blessings.
var abides: Dictionary = {}
## State affairs (scripts/core/realm.gd): orders, charity, routes, black market.
var realm: Dictionary = {}
## Streets, piers and the sea lane for the animated town (world units).
var city_life: Dictionary = {}
var roofs: Dictionary = {}
## What the Divan's levels bring to the town: [kind, x, y, from level, look].
var growth: Array = []
## Governors of occupied towns (scripts/core/vali.gd).
var vali: Dictionary = {}
## Talk on the islands' squares (scripts/core/meydan.gd).
var square: Dictionary = {}
## Words of the general talk and its filter (scripts/core/sohbet.gd).
var talk: Dictionary = {}
## What allies do for each other (scripts/core/allies.gd).
var allies: Dictionary = {}
var pazar: Dictionary = {}
var pashas: Dictionary = {}
var works: Dictionary = {}
var hearth: Dictionary = {}   # ittifak yurdu, külliye, kasa
var forts: Dictionary = {}    # karakol, hisar, taht, boğaz vergisi
var fermans: Dictionary = {}  # Cihan Serdarı'nın rütbeleri ve cezaları
var tales: Dictionary = {}
var conquest: Dictionary = {}
var patrol: Dictionary = {}
var ornaments: Dictionary = {}  # what the feasts sell for the town (data/ornaments.json)
var akin: Dictionary = {}       # the raid led by the player, scripts/core/akin.gd
var deniz: Dictionary = {}      # the sea battle led by the player, scripts/core/deniz.gd
## World size of the painted ground.
var town_size := Vector2(1320, 2923)
var island_size := Vector2(1200, 2160)
## The town's ground art by Divan level: few houses and dirt roads at first,
## stone streets, then walls with towers, then a grand flagged city.
var ground_stages: Array = []
## Where the two sharper pictures of the town lie on it (scripts/town_ground.gd).
var ground_halves: Array[Rect2] = []
const ART_DIR := "res://assets/buildings/"
const RECENT_ART := 10
var art_bounds: Dictionary = {}
var _recent: Array[Texture2D] = []
var _research_by_id: Dictionary = {}
var _workshops: Dictionary = {}
var _forts: Array = []

func _init() -> void:
	var table: Dictionary = _read_json(BUILDINGS_PATH)
	buildings = table.get("buildings", {})
	tier_levels.assign(table.get("tier_levels", [1]))
	economy = _read_json(ECONOMY_PATH)
	if FileAccess.file_exists("res://data/building_bounds.json"):
		art_bounds = _read_json("res://data/building_bounds.json")
	world = _read_json(WORLD_PATH)
	island_size = _vec(world.get("island_size", [1200, 2160]))
	abides = _read_json(ABIDES_PATH)
	realm = _read_json(REALM_PATH)
	_chart_islands()
	island = island_data(home_island())
	var tree := _read_json(RESEARCH_PATH)
	branches = tree.get("branches", [])
	research = tree.get("research", [])
	army = _read_json(UNITS_PATH)
	units = army.get("units", {})
	var quest_file := _read_json(QUESTS_PATH)
	quests = quest_file.get("quests", [])
	advisor = quest_file.get("advisor", "Vezir")
	piracy = _read_json(PIRACY_PATH)
	var layout := _read_json(LAYOUT_PATH)
	city_life = layout.get("life", {})
	roofs = _read_json("res://data/roofs.json")
	vali = _read_json("res://data/vali.json")
	square = _read_json("res://data/meydan.json")
	talk = _read_json("res://data/sohbet.json")
	allies = _read_json("res://data/yardim.json")
	pazar = _read_json("res://data/pazar.json")
	pashas = _read_json("res://data/pasalar.json")
	hearth = _read_json("res://data/yurt.json")
	forts = _read_json("res://data/hisar.json")
	fermans = _read_json("res://data/ferman.json")
	works = _read_json("res://data/eserler.json")
	tales = _read_json("res://data/olaylar.json")
	conquest = _read_json("res://data/fetih.json")
	patrol = _read_json("res://data/devriye.json")
	akin = _read_json("res://data/akin.json")
	deniz = _read_json("res://data/deniz.json")
	ornaments = _read_json("res://data/ornaments.json")
	growth = layout.get("growth", [])
	town_size = _vec(layout.get("size", [1320, 2923]))
	ground_stages = layout.get("ground_stages", [])
	for r in layout.get("ground_halves", []):
		ground_halves.append(Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]))
	for raw in layout.get("plots", []):
		var plot: Dictionary = raw.duplicate(true)
		plot["pos"] = _vec(plot["pos"])
		if plot.has("art_pos"):
			plot["art_pos"] = _vec(plot["art_pos"])
		plots.append(plot)

func has_building(building_id: String) -> bool:
	return buildings.has(building_id)

func building(building_id: String) -> Dictionary:
	return buildings.get(building_id, {})

func building_name(building_id: String) -> String:
	return building(building_id).get("name", "Boş Arsa")

## For the name plates of the map: one or two short words.
func short_name(building_id: String) -> String:
	return building(building_id).get("short", building_name(building_id))

func max_level(building_id: String) -> int:
	return int(building(building_id).get("max_level", 1))

## Seconds needed to reach target_level (1 = constructing on an empty plot).
func build_seconds(building_id: String, target_level: int) -> int:
	var def := building(building_id)
	if def.is_empty() or target_level < 1:
		return 0
	var base := float(def.get("base_seconds", 30))
	var growth := float(def.get("time_growth", 1.3))
	# The upper levels take days, the last of them weeks: a town should last for many months.
	var late: Dictionary = econ("late", {})
	var from := int(late.get("from_level", 99))
	var to := int(late.get("to_level", 99))
	var more := pow(float(late.get("time", 1.0)), maxi(0, mini(target_level, to) - from)) * pow(float(late.get("then", 1.0)), maxi(0, target_level - to))
	return maxi(1, roundi(base * pow(growth, target_level - 1) * more))

## Resources needed to reach target_level, e.g. {"kereste": 92, "mermer": 0}.
## Every value is rounded up to a multiple of 5 so prices read cleanly.
func build_cost(building_id: String, target_level: int) -> Dictionary:
	var cost := {}
	# A grown town handles far more goods, and its works swallow them; what comes from
	# other islands grows less, for it has to be carried or bought.
	var late: Dictionary = econ("late", {})
	var bend := int(late.get("cost_to", 99))
	var swell := pow(float(late.get("cost", 1.0)), maxi(0, mini(target_level, bend) - int(late.get("cost_from", 99)))) \
		* pow(float(late.get("cost_then", 1.0)), maxi(0, target_level - bend))
	for res in building(building_id).get("cost", {}):
		var rule: Dictionary = building(building_id)["cost"][res]
		var from := int(rule.get("from_level", 1))
		var amount := 0
		if target_level >= from:
			amount = ceili(float(rule["base"]) * pow(float(rule["growth"]), target_level - from) * pow(swell, float(late.get({"kereste": "cost_wood", "mermer": "cost_stone"}.get(res, "cost_far"), 1.0))) / 5.0) * 5
		cost[res] = amount
	var wage := build_wage(target_level)
	if wage > 0:
		cost["akce"] = int(cost.get("akce", 0)) + wage
	return cost

## Usta yevmiyesi: from `wage.from_level` on the builders also want akçe, the same for every building.
func build_wage(target_level: int) -> int:
	var rule: Dictionary = econ("wage", {})
	if rule.is_empty() or target_level < int(rule["from_level"]):
		return 0
	return ceili(float(rule["base"]) * pow(float(rule["growth"]), target_level - int(rule["from_level"])) / 10.0) * 10

## Value of a building effect at a level: base + per_level * (level - 1), or with a
## third number base + per_level * (level - 1)^curve so later levels give more, and
## with a fourth the whole of it swells by that much with every level above the tenth;
## 0 when not built.
func effect(building_id: String, key: String, level: int) -> float:
	var rule: Array = building(building_id).get("effects", {}).get(key, [])
	if rule.is_empty() or level < 1:
		return 0.0
	if rule.size() > 2:
		var late := pow(float(rule[3]), maxi(0, level - 10)) if rule.size() > 3 else 1.0
		return float(roundi((float(rule[0]) + float(rule[1]) * pow(level - 1, float(rule[2]))) * late))
	return float(rule[0]) + float(rule[1]) * (level - 1)

func research_def(research_id: String) -> Dictionary:
	if _research_by_id.size() != research.size():
		for r in research:
			_research_by_id[r["id"]] = r
	return _research_by_id.get(research_id, {})

## Buildings whose `kind` ("boosts" or "discounts") is this resource.
func workshops(kind: String, res: String) -> Array:
	var key := kind + res
	if not _workshops.has(key):
		_workshops[key] = buildings.keys().filter(func(id): return building(id).get(kind, "") == res)
	return _workshops[key]

func research_in_branch(branch_id: String) -> Array:
	return research.filter(func(r): return r["branch"] == branch_id)

# --- Army ------------------------------------------------------------------

func unit(unit_id: String) -> Dictionary:
	return units.get(unit_id, {})

func unit_name(unit_id: String) -> String:
	return unit(unit_id).get("name", unit_id)

## Units trained in a building, in the order they unlock.
func units_of(building_id: String) -> Array[String]:
	var out: Array[String] = []
	for unit_id in units:
		if units[unit_id].get("building", "") == building_id:
			out.append(unit_id)
	out.sort_custom(func(a, b): return int(units[a]["min_level"]) < int(units[b]["min_level"]))
	return out

func battle_rule(key: String, fallback: Variant = null) -> Variant:
	return army.get("battle", {}).get(key, fallback)

func role_name(role: String) -> String:
	return army.get("roles", {}).get(role, role)

# --- World -------------------------------------------------------------------

func home_island() -> String:
	return world.get("home_island", "")

## Every island of the sea; the first ones come first, then outwards from them.
func island_ids() -> Array:
	return _chart.keys()

## The waters every game starts in: the islands written by hand in world.json.
func first_island_ids() -> Array:
	return world.get("islands", []).map(func(raw): return raw["id"])

## The whole island. A thousand of them would be slow to lay out at the start,
## so each is laid out when someone first asks for it.
func island_data(island_id: String) -> Dictionary:
	if not _islands.has(island_id):
		if not _chart.has(island_id):
			return {}
		_islands[island_id] = _expand_island(_chart[island_id])
	return _islands[island_id]

## Name, place ("pos"), good, monument and governors, without the places on it.
func island_brief(island_id: String) -> Dictionary:
	return _chart.get(island_id, {})

## Coordinates on the sea, 1..sea_size() both ways.
func island_grid(island_id: String) -> Vector2i:
	return _places.get(island_id, Vector2i.ZERO)

## The island at a coordinate, or "" for open water.
func island_at(cell: Vector2i) -> String:
	return _cells.get(cell, "")

## What stands on an island that nobody lives on: "taht", "hisar", "karakol"; "" for all others.
func island_kind(island_id: String) -> String:
	return _chart.get(island_id, {}).get("kind", "")

## The strongholds of the sea of one kind, or all of them, region after region.
func strongholds(kind := "") -> Array:
	return _forts if kind == "" else _forts.filter(func(id): return _chart[id]["kind"] == kind)

## Middle of the sea, where the Taht stands.
func middle() -> Vector2:
	return _vec(world.get("middle", [40, 40]))

func from_middle(island_id: String) -> float:
	return Vector2(island_grid(island_id)).distance_to(middle())

func ring(key: String) -> float:
	return float(world.get("rings", {}).get(key, 0.0))

## The eighth of the sea a coordinate lies in, 0..7 clockwise from the east; -1 at the Taht.
func region_of(cell: Vector2i) -> int:
	var off := Vector2(cell) - middle()
	return -1 if off == Vector2.ZERO else int(fposmod(off.angle(), TAU) / (TAU / 8.0)) % 8

func region_name(region: int) -> String:
	return "%s sularında" % world["regions"][region] if region >= 0 else "Dünyanın ortasında"

func sea_size() -> Vector2i:
	return Vector2i(_vec(world.get("size", [80, 80])))

func _chart_islands() -> void:
	for raw in world.get("islands", []):
		_chart[raw["id"]] = raw
	var wide := _read_json(ISLANDS_PATH)
	var goods: Array = wide.get("goods", [])
	var monuments: Array = wide.get("monuments", [])
	for row in wide.get("rows", []):
		var neighbors: Array = []
		for n in row[5]:
			neighbors.append({"spot": n[0], "city": n[1], "owner": n[2], "level": int(n[3])})
		var id := "a_%02d_%02d" % [int(row[0]), int(row[1])]
		_chart[id] = {"id": id, "name": row[4], "pos": [row[0], row[1]], "resource": goods[int(row[2])],
			"monument": monuments[int(row[3])], "neighbors": neighbors}
	for row in wide.get("special", []):
		var kind: String = row[2]
		var id: String = kind if kind == "taht" else "%s_%d" % [kind, strongholds(kind).size() + 1]
		_chart[id] = {"id": id, "name": row[4], "pos": [row[0], row[1]], "resource": "", "monument": "", "neighbors": [], "kind": kind, "region": int(row[3])}
		_forts.append(id)
	for id in _chart:
		var cell := Vector2i(_vec(_chart[id]["pos"]))
		_places[id] = cell
		_cells[cell] = id

## The n inhabited islands next to this one, itself first.
func near_islands(island_id: String, n: int) -> Array:
	if _near.get("of", "") != island_id or _near["n"] != n:
		var all := _chart.keys().filter(func(id): return not _chart[id]["neighbors"].is_empty())
		var here := Vector2(island_grid(island_id))
		all.sort_custom(func(a, b): return here.distance_squared_to(_places[a]) < here.distance_squared_to(_places[b]))
		_near = {"of": island_id, "n": n, "list": all.slice(0, n)}
	return _near["list"]

var _near := {}

## Grid distance between two islands in world tiles.
func island_distance(a: String, b: String) -> float:
	return Vector2(island_grid(a)).distance_to(Vector2(island_grid(b)))

func site_name(res: String) -> String:
	return world.get("site_names", {}).get(res, res)

## Every island shares one spot layout; only names, resource and neighbours differ.
func _expand_island(raw: Dictionary) -> Dictionary:
	if raw.has("kind"):   # a stronghold: no towns, no works, only its walls
		return {"id": raw["id"], "name": raw["name"], "grid": _vec(raw["pos"]), "resource": "", "kind": raw["kind"], "region": raw["region"],
			"spots": [], "neighbors": [], "sites": [], "camp": {}, "monument": {}, "player_spot": "", "player_city": ""}
	var spots: Array = []
	for s in world.get("spot_layout", []):
		spots.append({"id": s["id"], "pos": _vec(s["pos"])})
	var site_pos: Dictionary = world.get("site_positions", {})
	var special: String = raw.get("resource", "mermer")
	var monument_id: String = raw.get("monument", "kandil_kulesi")
	return {
		"id": raw["id"], "name": raw["name"], "grid": _vec(raw["pos"]), "resource": special,
		"spots": spots, "neighbors": raw.get("neighbors", []),
		"sites": [
			{"id": "koru", "resource": "kereste", "name": site_name("kereste"), "pos": _vec(site_pos.get("kereste", [0, 0]))},
			{"id": SPECIAL_SITE_IDS.get(special, special), "resource": special, "name": site_name(special), "pos": _vec(site_pos.get("special", [0, 0]))},
		],
		"camp": {"id": "eskiya", "name": army.get("ai", {}).get("camp", {}).get("name", "Eşkıya Yatağı"), "pos": _vec(world.get("camp_pos", [0, 150]))},
		"monument": {"id": monument_id, "name": abide(monument_id).get("name", monument_id), "pos": _vec(world.get("monument_pos", [0, 0]))},
		"player_spot": world.get("home_spot", "") if raw["id"] == world.get("home_island") else "",
		"player_city": world.get("home_city", "Payitaht"),
	}

func resource_name(res: String) -> String:
	return economy.get("resource_names", {}).get(res, res)

func econ(key: String, fallback: Variant = 0.0) -> Variant:
	return economy.get(key, fallback)

## Visual tier index (0-based) for a level: the last step of `tier_levels` that the level has reached.
func tier_for_level(level: int) -> int:
	var tier := 0
	for i in range(tier_levels.size()):
		if level >= tier_levels[i]:
			tier = i
	return tier

## The level at which a building next changes its look, 0 when it wears its last one.
func next_look(level: int, top := 999) -> int:
	for l in tier_levels:
		if l > level:
			return l if l <= top else 0
	return 0

## People who come and go before a building: one more at each level that brings no new look.
func guests_at(level: int) -> int:
	return maxi(level, 1) - 1 - tier_for_level(level) if level > 0 else 0

## Where the roof begins in a picture of a building, 0 at the top edge and 1 at the bottom.
func roof_top(picture: Texture2D) -> float:
	return roofs.get(picture.resource_path.trim_prefix("res://assets/buildings/").get_basename(), 0.18)

## The art for the level's tier, falling back to the highest tier drawn so far.
## On the harbour plots a building stands straight along the quay (`by_the_sea`).
func building_texture(building_id: String, level: int, by_the_sea := false) -> Texture2D:
	var path := building_art_path(building_id, level, by_the_sea)
	if path == "":
		return null
	# What the town shows stays loaded by itself; of the rest only the last few are kept,
	# or a stroll through the building pages would fill the phone's memory.
	var tex: Texture2D = load(path)
	_recent.erase(tex)
	_recent.push_front(tex)
	if _recent.size() > RECENT_ART:
		_recent.pop_back()
	return tex

## The small picture of one of a building's looks, from its sheet (tools/gorsel/gorunum.gd).
func look_picture(building_id: String, look: int) -> Texture2D:
	var path := "res://assets/ui/gorunum/%s.webp" % building_id
	if not ResourceLoader.exists(path):
		return building_texture(building_id, tier_levels[look])
	var out := AtlasTexture.new()
	out.atlas = load(path)
	var rows := ceili(tier_levels.size() / 5.0)
	var cell := out.atlas.get_size() / Vector2(5, rows)
	out.region = Rect2(Vector2(look % 5, look / 5) * cell, cell)
	return out

## The part of a building picture that holds paint, with a small rim. Written down beforehand:
## reading it back from the graphics chip makes a phone stutter.
func painted_part(tex: Texture2D) -> Rect2:
	var b: Array = art_bounds.get(tex.resource_path.trim_prefix(ART_DIR), [])
	return Rect2(b[0], b[1], b[2], b[3]) if b.size() == 4 else Rect2(Vector2.ZERO, tex.get_size())

func building_art_path(building_id: String, level: int, by_the_sea := false) -> String:
	var art: Array = building(building_id).get("art", [])
	if art.is_empty():
		return ""
	var tier := tier_for_level(maxi(level, 1))
	var path: String = _delivered(art[mini(tier, art.size() - 1)])
	# A delivered tier painting (e.g. divan_lvl8.png next to divan_lvl1.png) is
	# picked up by its name alone; otherwise the highest lower tier is used.
	var first: String = art[0]
	if first.contains("_lvl1."):
		for t in range(tier, 0, -1):
			var stem := first.get_base_dir().path_join(first.get_file().get_slice("_lvl1.", 0) + "_lvl%d" % tier_levels[t])
			var found := ""
			for ext in [".png", ".webp", ".svg"]:
				if ResourceLoader.exists(stem + ext):
					found = stem + ext
					break
			if found != "":
				path = _delivered(found)
				break
	if by_the_sea:
		var straight := path.get_base_dir().path_join("liman").path_join(path.get_file())
		if ResourceLoader.exists(straight):
			path = straight
	return path

## A delivered painting (PNG/WebP with the same name) replaces its SVG placeholder.
func _delivered(path: String) -> String:
	if path.ends_with(".svg"):
		for ext in [".png", ".webp"]:
			if ResourceLoader.exists(path.get_basename() + ext):
				return path.get_basename() + ext
	return path

## 0-based ground stage for a Divan level.
func ground_stage(divan_level: int) -> int:
	var stage := 0
	for i in ground_stages.size():
		if divan_level >= int(ground_stages[i]["level"]):
			stage = i
	return stage

func abide(abide_id: String) -> Dictionary:
	for a in abides.get("abides", []):
		if a["id"] == abide_id:
			return a
	return {}

## The monument standing on an island.
func island_abide(island_id: String) -> Dictionary:
	return abide(island_data(island_id).get("monument", {}).get("id", ""))

func cruise(cruise_id: String) -> Dictionary:
	for c in piracy.get("cruises", []):
		if c["id"] == cruise_id:
			return c
	return {}

func captain(captain_id: String) -> Dictionary:
	for c in piracy.get("captains", []):
		if c["id"] == captain_id:
			return c
	return {}

## True where houses stand straight along the quay or the wall, in the town and in every picture of them.
func straight_at(plot_id: String) -> bool:
	return plot(plot_id).get("kind", "") in ["coast", "wall"]

func plot(plot_id: String) -> Dictionary:
	for p in plots:
		if p["id"] == plot_id:
			return p
	return {}

## Any town building stands on any free plot, on land or by the sea. Only what
## needs the water (shipyard, quay), the wall and the pirate cape keep their place.
func fits_plot(building_id: String, plot_id: String) -> bool:
	var needs := String(building(building_id).get("plot", "land"))
	var kind := String(plot(plot_id).get("kind", "land"))
	return needs == kind or (needs == "land" and kind == "coast")

func plot_kind_name(kind: String) -> String:
	return PLOT_KIND_NAMES.get(kind, "Arsa")

static func _vec(value: Array) -> Vector2:
	return Vector2(value[0], value[1])

static func _read_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Veri dosyası okunamadı: " + path)
		return {}
	return parsed
