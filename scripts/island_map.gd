extends Node2D

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Sign := preload("res://scripts/ui/map_sign.gd")
## The island around the player's city: 16 city spots, the shared Koru and
## the island's special site, and the monument. The ground is an SVG made by
## tools/art/island_plan.py around the same coordinates as data/world.json.

signal element_selected(info: Dictionary)

## Ground SVGs are rasterised at 1.5x for sharp zooming.
const GROUND_SCALE := 1.0 / 1.5
const TOWN_RECT := Rect2(-80, -90, 160, 130)
const MONUMENT_RECT := Rect2(-60, -120, 120, 150)
const HIT_RADIUS := 62.0
const INK := Color("4a3a26")
const C_PLAYER := Color("a0523a")
const C_NEIGHBOR := Color("6f7f8c")
const C_REMOTE := Color("3f7a5a")

var elements: Array[Dictionary] = []   # {"kind", "id", "pos", ...}
var island_id := ""
var selected_id := ""
var _font: Font
var _ground: Sprite2D
var _towns: Array[Texture2D] = []
var _monuments: Dictionary = {}
var _camp: Texture2D
var _empty: Texture2D
var _sites := {}

func _ready() -> void:
	_font = preload("res://scripts/ui/ui_theme.gd").bold_font()
	var ocean := ColorRect.new()
	ocean.name = "Ocean"
	ocean.color = Color("0b4452")
	ocean.position = Vector2(-1600, -1000)
	ocean.size = Vector2(3200, 2000)
	ocean.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ocean.show_behind_parent = true
	add_child(ocean)
	_ground = Sprite2D.new()
	_ground.name = "Ground"
	_ground.scale = Vector2.ONE * GROUND_SCALE
	_ground.show_behind_parent = true
	add_child(_ground)
	for size in range(1, 5):
		_towns.append(load(UiTheme.art_path("res://assets/map/town_%d.svg" % size)))
	_camp = load(UiTheme.art_path("res://assets/map/eskiya.svg"))
	_empty = load("res://assets/map/bos_yer.webp") if ResourceLoader.exists("res://assets/map/bos_yer.webp") else null
	island_id = GameData.home_island()
	_apply_ground()
	_build_elements()
	GameState.site_changed.connect(func(_r): queue_redraw())
	GameState.abide_changed.connect(func(_i): queue_redraw())
	GameState.missions_changed.connect(_rebuild)
	GameState.city_changed.connect(_rebuild)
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

## Each special resource has its own ground: quarry, coffee garden, clay pits or saltpetre flats.
func _apply_ground() -> void:
	var res: String = GameData.island_data(island_id).get("resource", "mermer")
	var path := "res://assets/map/island_%s.svg" % res
	_ground.texture = load(UiTheme.art_path(path if ResourceLoader.exists(path) else "res://assets/map/island_mermer.svg"))

func _monument_texture() -> Texture2D:
	var id: String = GameData.island_abide(island_id).get("id", "")
	if not _monuments.has(id):
		var path := "res://assets/map/abide_%s.svg" % id
		_monuments[id] = load(UiTheme.art_path(path)) if ResourceLoader.exists(path) else null
	return _monuments[id]

## Kept in _sites: a texture that only lives inside _draw() is gone before the frame is drawn.
func _site_texture(res: String) -> Texture2D:
	if not _sites.has(res):
		var path := "res://assets/map/yer_%s.webp" % res
		_sites[res] = load(path) if ResourceLoader.exists(path) else null
	return _sites[res]

func _rebuild() -> void:
	_build_elements()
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
			sailing[m["spot"]] = true
	for spot in island.get("spots", []):
		var info := {"id": spot["id"], "pos": spot["pos"], "island": island_id}
		var own: Dictionary = GameState.city_at(island_id, spot["id"])
		if not own.is_empty():
			info.merge({"kind": "player", "name": own["name"], "city_index": GameState.city_index(own["id"])})
		elif by_spot.has(spot["id"]):
			var n: Dictionary = by_spot[spot["id"]]
			info.merge({"kind": "neighbor", "name": n["city"], "owner": n["owner"], "level": int(n["level"]),
				"held": GameState.stationed_at(island_id, spot["id"]).get("kind", "")})
		elif not _remote(spot["id"]).is_empty():
			var r := _remote(spot["id"])
			info.merge({"kind": "remote", "name": r["name"], "owner": r["owner"], "level": int(r["level"])})
		elif sailing.has(spot["id"]):
			info.merge({"kind": "settling", "name": "Yerleşimciler yolda"})
		else:
			info.merge({"kind": "empty", "name": "Boş şehir yeri"})
		elements.append(info)
	for site in island.get("sites", []):
		elements.append({"kind": "site", "id": site["id"], "pos": site["pos"], "name": site["name"], "resource": site["resource"], "island": island_id})
	var camp: Dictionary = island.get("camp", {})
	if not camp.is_empty():
		elements.append({"kind": "camp", "id": camp["id"], "pos": camp["pos"], "name": camp["name"], "island": island_id,
			"level": GameState.camp_level(island_id)})
	var m: Dictionary = island.get("monument", {})
	if not m.is_empty():
		elements.append({"kind": "monument", "id": m["id"], "pos": m["pos"], "name": m["name"], "island": island_id})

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
		var d := local.distance_to(e["pos"])
		if d < best_d:
			best_d = d
			best = e
	if best.is_empty():
		return
	selected_id = best["id"]
	queue_redraw()
	element_selected.emit(best)

func clear_selection() -> void:
	selected_id = ""
	queue_redraw()

## Screen point of an element, for tests and tutorials.
func screen_point(id: String) -> Vector2:
	return get_global_transform_with_canvas() * Vector2(element(id).get("pos", Vector2.ZERO))

func _draw() -> void:
	# Back to front so nearer towns overlap the ones behind them.
	var order := elements.duplicate()
	order.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)
	for e in order:
		var p: Vector2 = e["pos"]
		if e["id"] == selected_id:
			_ring(p + Vector2(0, 4), Vector2(84, 42))
		match e["kind"]:
			"player":
				_town(p, 4 if e["city_index"] == 0 else 3, GameState.flag_color())
			"remote":
				_town(p, clampi(1 + e["level"] / 2, 1, 4), C_REMOTE)
			"settling":
				_tent(p)
			"empty":
				var plot := _empty
				if plot:
					var wide := Vector2(150, 150.0 * plot.get_height() / plot.get_width())
					draw_texture_rect(plot, Rect2(p + Vector2(-75.0, 46.0 - wide.y), wide), false)
			"neighbor":
				_town(p, clampi(1 + e["level"] / 2, 1, 4), GameState.flag_color() if e["held"] != "" else C_NEIGHBOR)
			"site":
				var place := _site_texture(e["resource"])
				if place:
					var size := Vector2(210, 210.0 * place.get_height() / place.get_width())
					draw_texture_rect(place, Rect2(p + Vector2(-size.x * 0.5, 34.0 - size.y), size), false)
			"camp":
				draw_texture_rect(_camp, Rect2(p + TOWN_RECT.position, TOWN_RECT.size), false)
			"monument":
				if GameState.abide_active_left(island_id) > 0:
					draw_circle(p + Vector2(0, -40), 62.0, Color("ffd76a48"))
				var tex := _monument_texture()
				if tex:
					draw_texture_rect(tex, Rect2(p + MONUMENT_RECT.position, MONUMENT_RECT.size), false)
	# Names last, so no building covers them.
	for e in order:
		var p: Vector2 = e["pos"]
		match e["kind"]:
			"player":
				_caption(p, e["name"], "Bu şehir" if e["city_index"] == GameState.current else "Senin şehrin", C_PLAYER)
			"settling":
				_caption(p, e["name"], "Sancak kuruluyor", Color("e5b76d"))
			"remote":
				_caption(p, e["name"], "%s · Oyuncu" % e["owner"], C_REMOTE)
			"neighbor":
				var sub := "%s · Sv. %d" % [e["owner"], e["level"]]
				if e["held"] != "":
					sub += " · " + ("işgalde" if e["held"] == "occupy" else "ablukada")
				_caption(p, e["name"], sub, C_PLAYER if e["held"] != "" else C_NEIGHBOR)
			"camp":
				_caption(p, e["name"], "Eşkıyalar · Sv. %d" % e["level"], Color("8c3b2c"))
			"site":
				_caption(p, e["name"], "Seviye %d" % GameState.site_level(e["resource"], island_id), Color("8a6a3a"), UiTheme.resource_icon(e["resource"]))
			"monument":
				_caption(p, e["name"], "Abide · Sv. %d%s" % [GameState.abide_level(island_id), " · bereket" if GameState.abide_active_left(island_id) > 0 else ""], Color("c9a04a"))

func _ring(c: Vector2, r: Vector2) -> void:
	var pts := PackedVector2Array()
	for i in range(41):
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, Color("ffe7a040"))
	draw_polyline(pts, Color("ffe7a0"), 3.0, true)

## An SVG house cluster for the town's size and a flag in the owner's colour.
func _town(c: Vector2, size: int, flag: Color) -> void:
	draw_texture_rect(_towns[clampi(size, 1, 4) - 1], Rect2(c + TOWN_RECT.position, TOWN_RECT.size), false)
	var top := c + Vector2(0, -62)
	draw_line(top + Vector2(0, 34), top, INK, 3.5, true)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(32, 8), top + Vector2(0, 18)]), flag)
	draw_circle(top, 3.0, Color("f0c060"), true, -1.0, true)

func _tent(c: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 10), c + Vector2(0, -22), c + Vector2(26, 10)]), Color("e8dcc0"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -22), c + Vector2(26, 10), c + Vector2(6, 10)]), Color("c9b98f"))
	draw_line(c + Vector2(0, -22), c + Vector2(0, -38), INK, 2.0, true)

func _caption(c: Vector2, title: String, sub: String, accent: Color, icon: Texture2D = null) -> void:
	Sign.paint(self, _font, c + Vector2(0, 50), title, sub, icon, accent == C_PLAYER, 1.0, accent.lightened(0.25))
