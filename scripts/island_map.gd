extends Node2D
## The island around the player's city: 16 city spots, the shared Koru and
## the island's special site, and the monument. Drawn with placeholder shapes
## until the island art arrives (asset list, stage 2).

signal element_selected(info: Dictionary)

const ISLAND_ART: Texture2D = preload("res://assets/map/island_ground.webp")
const HIT_RADIUS := 62.0
const INK := Color("4a3a26")
const C_PLAYER := Color("a0523a")
const C_NEIGHBOR := Color("6f7f8c")
const C_REMOTE := Color("3f7a5a")

var elements: Array[Dictionary] = []   # {"kind", "id", "pos", ...}
var island_id := ""
var selected_id := ""
var _font: Font

func _ready() -> void:
	_font = preload("res://scripts/ui/ui_theme.gd").bold_font()
	var ocean := ColorRect.new()
	ocean.name = "Ocean"
	ocean.color = Color(0.08, 0.12, 0.16, 1.0)
	ocean.position = Vector2(-1600, -1000)
	ocean.size = Vector2(3200, 2000)
	ocean.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ocean.show_behind_parent = true
	add_child(ocean)
	var ground := Sprite2D.new()
	ground.name = "Ground"
	ground.texture = ISLAND_ART
	ground.modulate = Color(0.93, 1.0, 0.9)
	ground.show_behind_parent = true
	add_child(ground)
	island_id = GameData.home_island()
	_build_elements()
	GameState.site_changed.connect(func(_r): queue_redraw())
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
	_rebuild()
	_fetch_remote()

func _remote(spot: String) -> Dictionary:
	var online := get_node_or_null("/root/Online")
	return online.remote_city(island_id, spot) if online else {}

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
			info.merge({"kind": "neighbor", "name": n["city"], "owner": n["owner"], "level": int(n["level"])})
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
	for e in elements:
		var p: Vector2 = e["pos"]
		if e["id"] == selected_id:
			_diamond(p + Vector2(0, 8), Vector2(150, 75), Color("e5b76d55"), Color("e5b76d"), 2.5)
		match e["kind"]:
			"player":
				_town(p, 4, C_PLAYER)
				_caption(p, e["name"], "Bu şehir" if e["city_index"] == GameState.current else "Senin şehrin")
			"remote":
				_town(p, clampi(1 + e["level"] / 2, 1, 4), C_REMOTE)
				_caption(p, e["name"], "%s · Oyuncu" % e["owner"])
			"settling":
				_diamond(p, Vector2(96, 48), Color("e5b76d40"), Color("e5b76d"), 2.0)
				_caption(p, e["name"], "Sancak kuruluyor")
			"neighbor":
				_town(p, clampi(1 + e["level"] / 2, 1, 4), C_NEIGHBOR)
				_caption(p, e["name"], "%s · Sv. %d" % [e["owner"], e["level"]])
			"empty":
				_diamond(p, Vector2(96, 48), Color("d4bd8e30"), Color("66563bb0"), 1.6)
			"site":
				_site(p, e["resource"])
				_caption(p, e["name"], "Seviye %d" % GameState.site_level(e["resource"], island_id))
			"monument":
				_tower(p)
				_caption(p, e["name"], "Ada abidesi")

func _diamond(c: Vector2, size: Vector2, fill: Color, line: Color, width: float) -> void:
	var h := size * 0.5
	var pts := PackedVector2Array([c + Vector2(-h.x, 0), c + Vector2(0, -h.y), c + Vector2(h.x, 0), c + Vector2(0, h.y)])
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, line, width, true)

## A cluster of small isometric houses; flag colour marks the owner.
func _town(c: Vector2, houses: int, flag: Color) -> void:
	_diamond(c + Vector2(0, 6), Vector2(120, 60), Color("cdb58a70"), Color("66563b80"), 1.2)
	var offsets := [Vector2(0, -6), Vector2(-30, 8), Vector2(30, 8), Vector2(0, 20)]
	for i in range(houses):
		var o: Vector2 = c + offsets[i]
		draw_colored_polygon(PackedVector2Array([o + Vector2(-14, 0), o + Vector2(0, 7), o + Vector2(14, 0), o + Vector2(14, -16), o + Vector2(0, -9), o + Vector2(-14, -16)]), Color("e6d6b4"))
		draw_colored_polygon(PackedVector2Array([o + Vector2(-16, -15), o + Vector2(0, -26), o + Vector2(16, -15), o + Vector2(0, -7)]), Color("b4593c"))
	draw_line(c + Vector2(0, -6), c + Vector2(0, -50), INK, 2.0, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -50), c + Vector2(22, -44), c + Vector2(0, -38)]), flag)

func _site(c: Vector2, res: String) -> void:
	if res != "kereste" and res != "mermer":
		_crop(c, res)
		return
	if res == "kereste":
		for o in [Vector2(-26, -4), Vector2(0, -14), Vector2(24, -2), Vector2(-8, 12), Vector2(18, 14)]:
			draw_rect(Rect2(c + o + Vector2(-2, 0), Vector2(4, 12)), Color("5a3f26"))
			draw_circle(c + o, 14, Color("4f6b3a"), true, -1.0, true)
			draw_circle(c + o + Vector2(-4, -4), 7, Color("6d8a4c"), true, -1.0, true)
	else:
		for o in [Vector2(-22, 4), Vector2(4, -8), Vector2(22, 8), Vector2(-4, 16)]:
			var q: Vector2 = c + o
			draw_colored_polygon(PackedVector2Array([q + Vector2(-14, 0), q + Vector2(0, -12), q + Vector2(14, 0), q + Vector2(0, 8)]), Color("e8e2d6"))
			draw_colored_polygon(PackedVector2Array([q + Vector2(-14, 0), q + Vector2(0, 8), q + Vector2(0, 16), q + Vector2(-14, 8)]), Color("b7afa0"))

## Placeholder look for coffee, tile and saltpetre sites.
func _crop(c: Vector2, res: String) -> void:
	var col: Color = {"kahve": Color("6b3f2a"), "cini": Color("3d6f9c"), "guherchile": Color("d9d2c3")}.get(res, Color.GRAY)
	for o in [Vector2(-24, 2), Vector2(0, -10), Vector2(24, 4), Vector2(-6, 16), Vector2(18, 18)]:
		draw_circle(c + o, 11, col.darkened(0.25), true, -1.0, true)
		draw_circle(c + o + Vector2(-3, -3), 6, col, true, -1.0, true)

func _tower(c: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-12, 10), c + Vector2(-8, -44), c + Vector2(8, -44), c + Vector2(12, 10)]), Color("e6d6b4"))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-12, -44), c + Vector2(0, -60), c + Vector2(12, -44)]), Color("8b6a3e"))
	draw_circle(c + Vector2(0, -36), 4, Color("f3c86a"), true, -1.0, true)

func _caption(c: Vector2, title: String, sub: String) -> void:
	var y := c.y + 44
	_text(Vector2(c.x, y), title, 22, Color("2d2216"))
	_text(Vector2(c.x, y + 20), sub, 17, Color("5a4630"))

func _text(at: Vector2, text: String, size: int, color: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	# A soft light outline keeps names readable on any ground colour.
	draw_string_outline(_font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.93, 0.88, 0.74, 0.55))
	draw_string(_font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
