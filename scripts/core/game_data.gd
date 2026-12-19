extends Node
## Read-only game tables loaded from res://data. Nothing here changes at runtime.

const BUILDINGS_PATH := "res://data/buildings.json"
const LAYOUT_PATH := "res://data/city_layout.json"
const ECONOMY_PATH := "res://data/economy.json"
const ISLAND_PATH := "res://data/island.json"
const RESEARCH_PATH := "res://data/research.json"
const PLOT_KIND_NAMES := {"land": "Kara arsası", "coast": "Kıyı arsası", "wall": "Sur hattı"}

var buildings: Dictionary = {}
var plots: Array[Dictionary] = []
var tier_levels: Array[int] = [1]
var economy: Dictionary = {}
var island: Dictionary = {}
var branches: Array = []
var research: Array = []
var _textures: Dictionary = {}

func _init() -> void:
	var table: Dictionary = _read_json(BUILDINGS_PATH)
	buildings = table.get("buildings", {})
	tier_levels.assign(table.get("tier_levels", [1]))
	economy = _read_json(ECONOMY_PATH)
	island = _read_json(ISLAND_PATH)
	var tree := _read_json(RESEARCH_PATH)
	branches = tree.get("branches", [])
	research = tree.get("research", [])
	for key in ["spots", "sites"]:
		for item in island.get(key, []):
			item["pos"] = _vec(item["pos"])
	if island.has("monument"):
		island["monument"]["pos"] = _vec(island["monument"]["pos"])
	for raw in _read_json(LAYOUT_PATH).get("plots", []):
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

func max_level(building_id: String) -> int:
	return int(building(building_id).get("max_level", 1))

## Seconds needed to reach target_level (1 = constructing on an empty plot).
func build_seconds(building_id: String, target_level: int) -> int:
	var def := building(building_id)
	if def.is_empty() or target_level < 1:
		return 0
	var base := float(def.get("base_seconds", 30))
	var growth := float(def.get("time_growth", 1.3))
	return maxi(1, roundi(base * pow(growth, target_level - 1)))

## Resources needed to reach target_level, e.g. {"kereste": 92, "mermer": 0}.
## Every value is rounded up to a multiple of 5 so prices read cleanly.
func build_cost(building_id: String, target_level: int) -> Dictionary:
	var cost := {}
	for res in building(building_id).get("cost", {}):
		var rule: Dictionary = building(building_id)["cost"][res]
		var from := int(rule.get("from_level", 1))
		var amount := 0
		if target_level >= from:
			amount = ceili(float(rule["base"]) * pow(float(rule["growth"]), target_level - from) / 5.0) * 5
		cost[res] = amount
	return cost

## Value of a building effect at a level: base + per_level * (level - 1); 0 when not built.
func effect(building_id: String, key: String, level: int) -> float:
	var rule: Array = building(building_id).get("effects", {}).get(key, [])
	if rule.is_empty() or level < 1:
		return 0.0
	return float(rule[0]) + float(rule[1]) * (level - 1)

func research_def(research_id: String) -> Dictionary:
	for r in research:
		if r["id"] == research_id:
			return r
	return {}

func research_in_branch(branch_id: String) -> Array:
	return research.filter(func(r): return r["branch"] == branch_id)

func resource_name(res: String) -> String:
	return economy.get("resource_names", {}).get(res, res)

func econ(key: String, fallback: Variant = 0.0) -> Variant:
	return economy.get(key, fallback)

## Visual tier index (0-based) for a level, e.g. 1-5 -> 0, 6-12 -> 1, 13+ -> 2.
func tier_for_level(level: int) -> int:
	var tier := 0
	for i in range(tier_levels.size()):
		if level >= tier_levels[i]:
			tier = i
	return tier

## The art for the level's tier, falling back to the highest tier drawn so far.
func building_texture(building_id: String, level: int) -> Texture2D:
	var art: Array = building(building_id).get("art", [])
	if art.is_empty():
		return null
	var path: String = art[mini(tier_for_level(maxi(level, 1)), art.size() - 1)]
	if not _textures.has(path):
		_textures[path] = load(path)
	return _textures[path]

func plot(plot_id: String) -> Dictionary:
	for p in plots:
		if p["id"] == plot_id:
			return p
	return {}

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
