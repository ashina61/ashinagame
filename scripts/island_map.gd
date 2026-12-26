extends Node2D

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Sign := preload("res://scripts/ui/map_sign.gd")
## The island around the player's city, drawn upright so that it fills a phone:
## 16 city places along the shore, and between them the shared Koru, the
## island's special site, the monument and the bandits. The ground (3D models of
## tools/gorsel/sehir3d/ada.py) has a clearing at every place of data/world.json;
## the open sea round it is the moving water of the world map.

signal element_selected(info: Dictionary)

const WorldMap := preload("res://scripts/world_map.gd")
const Air := preload("res://scripts/island_air.gd")
const Sancak := preload("res://scripts/sancak.gd")
## How much of the map the picture of the ground covers.
const GROUND_WIDTH := 1600.0
## Every model stands in a square of this size at (50 %, 70.3 %).
const MODEL := 256.0
const MODEL_FOOT := Vector2(0.5, 0.703)
const HIT_RADIUS := 92.0
const INK := Color("4a3a26")
const C_ALLY := Color("58c07a")
const C_REMOTE := Color("3f7a5a")
const GOODS := ["mermer", "kahve", "cini", "guherchile"]

var elements: Array[Dictionary] = []   # {"kind", "id", "pos", ...}
var island_id := ""
var selected_id := ""
var _ground: Sprite2D
var _towns: Array[Texture2D] = []
var _monuments: Dictionary = {}
var _camp: Texture2D
var _tents: Texture2D
var air: Node2D
var _zoom := 1.0
var _sites := {}
## The alliance whose home this island is (core/yurt.gd), {} for none, and the pictures of its külliye.
var _yurt := {}
var _court: Array[Texture2D] = []
const Yurt := preload("res://scripts/ui/yurt_page.gd")
const YURT := Vector2(0, 304)
## Where sancaks stand by the roads of a whole yurt.
const POSTS := [Vector2(-430, -250), Vector2(420, -250), Vector2(-452, 170), Vector2(462, 170), Vector2(-60, 60), Vector2(70, 640), Vector2(-300, 700), Vector2(330, 690)]

func _ready() -> void:
	add_to_group("signs")
	var ocean := ColorRect.new()
	ocean.name = "Ocean"
	ocean.color = Color("26707f")
	ocean.position = Vector2(-2600, -3000)
	ocean.size = Vector2(5200, 6000)
	ocean.material = WorldMap.water(ocean.size)
	ocean.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ocean.show_behind_parent = true
	add_child(ocean)
	_ground = Sprite2D.new()
	_ground.name = "Ground"
	_ground.show_behind_parent = true
	add_child(_ground)
	for size in range(1, 5):
		_towns.append(load("res://assets/map/town_%d.webp" % size))
	_camp = load("res://assets/map/eskiya.webp")
	_tents = load("res://assets/map/cadir.webp")
	air = Air.new()
	air.name = "Air"
	add_child(air)
	island_id = GameData.home_island()
	_apply_ground()
	_rebuild()
	GameState.site_changed.connect(func(_r): queue_redraw())
	GameState.abide_changed.connect(func(_i): queue_redraw())
	GameState.missions_changed.connect(_rebuild)
	GameState.city_changed.connect(_rebuild)
	GameState.siege_changed.connect(_rebuild)
	var alliances := get_node_or_null("/root/Alliance")
	if alliances:
		alliances.changed.connect(_rebuild)
	var online := get_node_or_null("/root/Online")
	if online:
		online.remote_cities_changed.connect(func(id: String):
			if id == island_id:
				_rebuild())
	queue_redraw()

## Asks the server for other players on this island (no-op offline).
func _fetch_remote() -> void:
	var online := get_node_or_null("/root/Online")
	if online and online.is_online():
		online.fetch_island(island_id)

## Shows another island; the map keeps the same layout for every island.
func show_island(id: String) -> void:
	if GameData.island_data(id).is_empty():
		return
	island_id = id
	selected_id = ""
	_apply_ground()
	_rebuild()
	_fetch_remote()

func _remote(spot: String) -> Dictionary:
	var online := get_node_or_null("/root/Online")
	return online.remote_city(island_id, spot) if online else {}

## Each special good has its own ground: marble rocks, coffee rows, red clay or dry salt flats.
func _apply_ground() -> void:
	var res: String = GameData.island_data(island_id).get("resource", "mermer")
	_ground.texture = load("res://assets/map/ada/%s.webp" % (res if res in GOODS else "mermer"))
	_ground.scale = Vector2.ONE * GROUND_WIDTH / _ground.texture.get_width()

var _second := 0

## Names keep their size on the screen when the whole island is in view.
func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	# The time left over the settlers' tents.
	var second := int(GameState.now())
	if second != _second and (elements.any(func(e): return e["kind"] == "settling") or not GameState.army_under_way().is_empty()):
		_second = second
		queue_redraw()
	var z := get_global_transform_with_canvas().get_scale().x
	if absf(z - _zoom) > _zoom * 0.04:
		_zoom = z
		queue_redraw()

## A whole yurt has paved roads: the grey map of the roads lays stones over the ground.
func _pave() -> void:
	if not _yurt.get("whole", false):
		_ground.material = null
		return
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/tas_yol.gdshader")
	var res: String = GameData.island_brief(island_id).get("resource", "mermer")
	m.set_shader_parameter("roads", load("res://assets/map/kulliye/yol_%s.png" % (res if res in GOODS else "mermer")))
	_ground.material = m

func _monument_texture() -> Texture2D:
	var id: String = GameData.island_abide(island_id).get("id", "")
	if not _monuments.has(id):
		var path := "res://assets/map/abide_%s.webp" % id
		_monuments[id] = load(path) if ResourceLoader.exists(path) else null
	return _monuments[id]

## Kept in _sites: a texture that only lives inside _draw() is gone before the frame is drawn.
func _site_texture(res: String) -> Texture2D:
	if not _sites.has(res):
		var path := "res://assets/map/yer_%s.webp" % res
		_sites[res] = load(path) if ResourceLoader.exists(path) else null
	return _sites[res]

func _rebuild() -> void:
	_build_elements()
	if air:
		air.show_over(elements, island_id)
	queue_redraw()

func _build_elements() -> void:
	elements.clear()
	var island := GameData.island_data(island_id)
	var by_spot := {}
	for n in island.get("neighbors", []):
		by_spot[n["spot"]] = n
	var sailing := {}
	for m in GameState.missions:
		if m["kind"] == "colonize" and m["island"] == island_id and m["phase"] == "out":
			sailing[m["spot"]] = m
	for spot in island.get("spots", []):
		var info := {"id": spot["id"], "pos": spot["pos"], "island": island_id}
		var own: Dictionary = GameState.city_at(island_id, spot["id"])
		if not own.is_empty():
			info.merge({"kind": "player", "name": own["name"], "city_index": GameState.city_index(own["id"]),
				"fleet": GameState.siege.holder("port", GameState.city_index(own["id"])), "camp": GameState.holder_of(GameState.city_index(own["id"]))})
		elif by_spot.has(spot["id"]):
			var n: Dictionary = by_spot[spot["id"]]
			info.merge({"kind": "neighbor", "name": n["city"], "owner": n["owner"], "level": int(n["level"]),
				"held": GameState.stationed_at(island_id, spot["id"]).get("kind", "")})
			info["band"] = _band(n["owner"])
			if info["held"] == "occupy":
				info["camp"] = GameState.ME
			if not GameState.stationed_at(island_id, spot["id"], "blockade").is_empty():
				info["fleet"] = GameState.ME
		elif not _remote(spot["id"]).is_empty():
			var r := _remote(spot["id"])
			info.merge({"kind": "remote", "name": r["name"], "owner": r["owner"], "level": int(r["level"]), "band": _band(r["owner"])})
			if r.get("holder", "") != "":
				info["holder"] = r["holder"]
				info["camp"] = r["holder"]
			info["fleet"] = r.get("port", "")
		elif sailing.has(spot["id"]):
			info.merge({"kind": "settling", "name": GameState._clean_name(String(sailing[spot["id"]].get("name", ""))), "arrive": float(sailing[spot["id"]]["arrive"])})
			if info["name"] == "":
				info["name"] = "Yeni sancak"
		else:
			info.merge({"kind": "empty", "name": "Boş şehir yeri"})
		elements.append(info)
	for site in island.get("sites", []):
		elements.append({"kind": "site", "id": site["id"], "pos": site["pos"], "name": site["name"], "resource": site["resource"], "island": island_id})
	_yurt = GameState.yurt.on(island_id)
	if not _yurt.is_empty():
		elements.append({"kind": "kulliye", "id": "kulliye", "pos": YURT, "name": "%s Külliyesi" % _yurt["tag"], "island": island_id, "yurt": _yurt})
		_court = Yurt.layers(_yurt["works"], int(_yurt["stage"]))
	_pave()
	var camp: Dictionary = island.get("camp", {})
	if not camp.is_empty():
		elements.append({"kind": "camp", "id": camp["id"], "pos": camp["pos"], "name": camp["name"], "island": island_id,
			"level": GameState.camp_level(island_id)})
	var m: Dictionary = island.get("monument", {})
	if not m.is_empty():
		elements.append({"kind": "monument", "id": m["id"], "pos": m["pos"], "name": m["name"], "island": island_id})

## The alliance of a ruler, {} for none: his tag is written beside his name, and our own people stand out.
func _band(owner: String) -> Dictionary:
	var al := get_node_or_null("/root/Alliance")
	return al.of_owner(owner) if al else {}

func element(id: String) -> Dictionary:
	for e in elements:
		if e["id"] == id:
			return e
	return {}

func select_at(viewport_point: Vector2) -> void:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_point
	var best: Dictionary = {}
	var best_d := HIT_RADIUS
	for e in elements:
		var d := local.distance_to(e["pos"]) * (0.6 if e["kind"] == "kulliye" else 1.0)
		if d < best_d:
			best_d = d
			best = e
	if best.is_empty():
		return
	select(best["id"])

func select(id: String) -> void:
	var e := element(id)
	if e.is_empty():
		return
	selected_id = id
	queue_redraw()
	element_selected.emit(e)

func clear_selection() -> void:
	selected_id = ""
	queue_redraw()

func _named(e: Dictionary) -> String:
	return e["owner"] + (" [%s]" % e["band"]["tag"] if not e["band"].is_empty() else "")

## Screen point of an element, for tests and tutorials.
func screen_point(id: String) -> Vector2:
	return get_global_transform_with_canvas() * Vector2(element(id).get("pos", Vector2.ZERO))

func _draw() -> void:
	air.flags.clear()
	var g := clampf(0.95 / maxf(_zoom, 0.1), 0.8, 2.0)
	# Back to front so nearer towns overlap the ones behind them.
	var order := elements.duplicate()
	order.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)
	for e in order:
		var p: Vector2 = e["pos"]
		if e.get("camp", "") != "":
			_ring(p + Vector2(0, 6), Vector2(126, 74), WAR if e["kind"] == "player" else HELD)
		elif e.get("band", {}).get("ours", false):
			_ring(p + Vector2(0, 6), Vector2(120, 70), C_ALLY)
		if e["id"] == selected_id:
			_ring(p + Vector2(0, 4), Vector2(116, 68))
		match e["kind"]:
			"player":
				_town(p, 4 if e["city_index"] == 0 else 3, GameState.city_banner(e["city_index"]))
			"remote":
				_town(p, clampi(1 + e["level"] / 2, 1, 4), GameState.banner_of(e.get("holder", e["owner"])))
			"neighbor":
				_town(p, clampi(1 + e["level"] / 2, 1, 4), GameState.my_banner() if e["held"] == "occupy" else GameState.banner_of(e["owner"]))
			"settling":
				_seat(_tents, p)
			"empty":
				Sign.stake(self, p, g)
			"site":
				_seat(_site_texture(e["resource"]), p)
			"camp":
				_seat(_camp, p)
			"kulliye":
				var size := Yurt.KULLIYE
				for tex in _court:
					draw_texture_rect(tex, Rect2(p - size * Yurt.FOOT, size), false)
				var look: Dictionary = Alliance.banner_of(_yurt)
				air.flags.append([p + Vector2(0, -150 if _yurt["stage"] > 1 else -120), look["color"], Sancak.arma(look["emblem"])])
				if _yurt["whole"]:
					for post in POSTS:
						air.flags.append([post + Vector2(0, -44), look["color"], Sancak.arma(look["emblem"])])
			"monument":
				if GameState.abide_active_left(island_id) > 0:
					draw_circle(p + Vector2(0, -34), 92.0, Color("ffd76a48"))
				_seat(_monument_texture(), p)
	# Names last, so no building covers them; from close by they say more.
	var near := _zoom > 0.8
	for e in order:
		var at: Vector2 = e["pos"] + Vector2(0, 56)
		match e["kind"]:
			"player":
				Sign.plate(self, at, e["name"], _state_of_city(e, near), "", true, g)
			"settling":
				Sign.plate(self, at, e["name"], "Varış " + GameState.format_duration(maxi(0, ceili(e["arrive"] - GameState.now()))), "", true, g)
			"remote":
				var mate: bool = e["band"].get("ours", false)
				Sign.plate(self, at, e["name"], "%s · %s" % [_named(e), "müttefik" if mate else "Oyuncu"] if near else "müttefik" if mate else "", str(e["level"]), false, g, C_ALLY if mate else C_REMOTE)
			"neighbor":
				var held := "senin işgalinde" if e["held"] == "occupy" else "senin ablukanda" if e["held"] == "blockade" else ""
				if e["held"] == "occupy" and e.has("fleet"):
					held = "şehir ve liman senin"
				var friend: bool = GameState.allies.is_ally(e["owner"])
				if friend:
					held = "yardım istiyor" if GameState.allies.call_().get("owner", "") == e["owner"] else "müttefik"
				Sign.plate(self, at, e["name"], _army_at(e, (_named(e) + (" · " + held if held != "" else "")) if near else held), str(e["level"]), held != "" and not friend, g, C_ALLY if friend else Sign.GOLD)
			"kulliye":
				Sign.plate(self, p_low(e), e["name"], "İttifakının yurdu" if _yurt["ours"] else "Tam Yurt" if _yurt["whole"] else "", "", _yurt["ours"], g, C_ALLY if _yurt["ours"] else Sign.GOLD)
			"camp":
				Sign.plate(self, at, e["name"], _army_at(e, "Eşkıyalar" if near else ""), str(e["level"]), false, g, Color("b23a2a"))
			"site":
				Sign.plate(self, at, "%s %d" % [e["name"], GameState.site_level(e["resource"], island_id)], "", UiTheme.resource_icon(e["resource"]), false, g)
			"monument":
				Sign.plate(self, at, e["name"], "Bereket sürüyor" if GameState.abide_active_left(island_id) > 0 else "", str(GameState.abide_level(island_id)), false, g)

static func p_low(e: Dictionary) -> Vector2:
	return e["pos"] + Vector2(0, 104)

## Our own army on its way there says so on the plate.
func _army_at(e: Dictionary, otherwise: String) -> String:
	var m: Dictionary = GameState.army_under_way(island_id, e["id"])
	return otherwise if m.is_empty() else GameState.army_word(m)

func _state_of_city(e: Dictionary, near: bool) -> String:
	if GameState.holder_of(e["city_index"]) != "":
		return "işgal altında"
	if e["fleet"] != "":
		return "limanı ablukada"
	return "" if not near else "Bu şehir" if e["city_index"] == GameState.current else "Senin şehrin"

## A model standing on its clearing.
func _seat(tex: Texture2D, p: Vector2) -> void:
	if tex:
		draw_texture_rect(tex, Rect2(p - MODEL_FOOT * MODEL, Vector2.ONE * MODEL), false)

const WAR := Color("e0402c")
const HELD := Color("e8a33c")

func _ring(c: Vector2, r: Vector2, color := Color("ffe7a0")) -> void:
	var pts := PackedVector2Array()
	for i in range(41):
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, Color(color, 0.25))
	draw_polyline(pts, color, 4.0, true)

## Where the flag of a town flies: over the roofs of its middle.
static func flag_top(p: Vector2, size: int) -> Vector2:
	return p + Vector2(0, [-74.0, -84.0, -104.0, -112.0][clampi(size, 1, 4) - 1])

## Houses for the town's size; its flag waves in the air layer above.
## banner: {"color", "emblem"} of whoever holds the town.
func _town(c: Vector2, size: int, banner: Dictionary) -> void:
	_seat(_towns[clampi(size, 1, 4) - 1], c)
	air.flags.append([flag_top(c, size), banner["color"], Sancak.arma(banner["emblem"])])
