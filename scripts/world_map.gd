extends Node2D
## The wide sea: a thousand islands on coordinates 1..80 both ways. Only the
## islands near the camera are drawn; the player's cities, the ships under way
## and how far each island is are shown on top.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Sight := preload("res://scripts/sight.gd")
const Sign := preload("res://scripts/ui/map_sign.gd")
const Sancak := preload("res://scripts/sancak.gd")
const ART := "res://assets/map/dunya/%s.webp"
const LOOKS := ["a", "b"]
## Width of an island's picture; the land itself fills about four fifths of it.
const ISLAND_WIDTH := 236.0
## The strongholds stand out from afar.
const WorldFort := preload("res://scripts/world_fort.gd")
const FORT_WIDTH := {"taht": 760.0, "hisar": 390.0, "karakol": 262.0}
const FORT_COLOUR := {"taht": Color("d0402c"), "hisar": Color("e0a52e"), "karakol": Color("4d9a5c")}
## Size of one coordinate on the map.
const TILE := Vector2(112, 104)
const CENTER := Vector2(40, 40)
const HIT_RADIUS := 105.0
## Farther out than this the second line of the signs is left away.
const CLOSE := 0.62

signal island_selected(info: Dictionary)
## The coordinate in the middle of the screen has changed.
signal centre_changed(cell: Vector2i)

var selected_id := ""
var centre := Vector2i.ZERO
var _zoom := 1.0
var _art := {}
var _seen := Rect2()               # where the chart's lines are drawn, wider than the screen
## What stands on the sea, by coordinate: {"nodes": [...], "id": island or "", "sign": its sign, "drift": a ship}.
## A coordinate gets its nodes when the camera comes near and loses them when it is far away, a few in a
## frame: the whole sea is never drawn at once.
var _cells := {}
var _waiting: Array[Vector2i] = []
var _stale: Array[Vector2i] = []   # signs whose words or size must be written again
var _span := Rect2i()
var _signed := 1.0                 # the zoom the signs are written for
var _land: Node2D
var _ways: Node2D
var _signs: Node2D
const NEAR := 4.5                  # so many coordinates beyond the screen are ready
const FAR := 7.5
## Pictures and signs may take so many microseconds of one frame.
const SPARE := 1500
var _clouds: Array[Dictionary] = []
var _low: Node2D

func _ready() -> void:
	add_to_group("signs")
	var sea := ColorRect.new()
	sea.name = "Sea"
	sea.color = Color("26707f")
	var room := bounds().grow(1600.0)
	sea.position = room.position
	sea.size = room.size
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sea.show_behind_parent = true
	sea.material = water(room.size)
	add_child(sea)
	_low = Node2D.new()
	_low.name = "Ships"
	_low.show_behind_parent = true
	add_child(_low)
	_land = Node2D.new()
	_land.name = "Land"
	_land.y_sort_enabled = true
	add_child(_land)
	_ways = Node2D.new()
	_ways.name = "Ways"
	_ways.draw.connect(_draw_ways)
	add_child(_ways)
	_signs = Node2D.new()
	_signs.name = "Signs"
	add_child(_signs)
	_raise_clouds()
	GameState.missions_changed.connect(_write_again)
	GameState.city_changed.connect(_write_again)
	Alliance.changed.connect(_find_friends)
	_find_friends()

## Moving open water for a surface of this size; the island view uses it too.
static func water(size: Vector2) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = preload("res://scripts/world_sea.gdshader")
	out.set_shader_parameter("waves", load(ART % "deniz"))
	out.set_shader_parameter("extent", size)
	return out

## The part of the sea the camera may show.
static func bounds() -> Rect2:
	var size := Vector2(GameData.sea_size())
	return Rect2((Vector2.ONE - CENTER) * TILE, (size - Vector2.ONE) * TILE).grow(260.0)

func _tex(id: String) -> Texture2D:
	if not _art.has(id):
		if id == _coming:
			_art[id] = ResourceLoader.load_threaded_get(ART % id)
			_coming = ""
		else:
			_art[id] = load(ART % id)
	return _art[id]

## The pictures of the sea are read one after the other while the player is still in his town:
## read at the moment an island comes in sight, each of them would stop the hand for a blink.
var _coming := ""
var _drifters := {}        # coordinate -> a ship that tacks to and fro
var _forts := {}           # coordinate -> the living part of a stronghold (world_fort.gd)
var _under_way := false    # a way was drawn last time
var _idle := 0.0

func _fetch(delta: float) -> void:
	if _coming != "":
		if ResourceLoader.load_threaded_get_status(ART % _coming) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_tex(_coming)
		return
	_idle += delta
	if _idle < 2.0:
		return
	for id in _all_pictures():
		if not _art.has(id):
			if ResourceLoader.load_threaded_request(ART % id) == OK:
				_coming = id
			else:
				_art[id] = load(ART % id)
			return
	_idle = -INF   # all are here

static func _all_pictures() -> Array:
	var out := ["gemi", "gemi_savas", "kayalik", "yunus", "taht"]
	for kind in ["mermer", "kahve", "cini", "guherchile", "karakol", "hisar"]:
		for look in LOOKS:
			out.append("%s_%s" % [kind, look])
	return out

func _sprite(to: Node, id: String, at: Vector2, width: float, mirrored: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(id)
	s.position = at
	s.scale = Vector2.ONE * width / s.texture.get_width()
	s.flip_h = mirrored
	to.add_child(s)
	return s

## A few clouds that travel with the camera's part of the sea.
func _raise_clouds() -> void:
	var sky := Node2D.new()
	sky.name = "Sky"
	sky.z_index = 1
	add_child(sky)
	for i in range(4):
		var at := Vector2(-900 + i * 560, -640 + (i * 577) % 1500)
		var shade := _sprite(sky, "bulut", at + Vector2(20, 70), 200.0 + i % 3 * 50, i % 2 == 0)
		shade.modulate = Color(0.0, 0.06, 0.1, 0.18)
		var cloud := _sprite(sky, "bulut", at, 200.0 + i % 3 * 50, i % 2 == 0)
		cloud.modulate = Color(1, 1, 1, 0.4)
		for node in [shade, cloud]:
			_clouds.append({"node": node, "home": node.position, "wind": 6.0 + i})

func _process(delta: float) -> void:
	if _idle > -1.0:
		_fetch(delta)
	if not visible or Sight.covered:
		return
	var view := _view()
	_follow(view)
	var t := Time.get_ticks_msec() / 1000.0
	for d in _drifters.values():
		var node: Sprite2D = d["node"]
		if view.grow(120.0).has_point(d["home"]):
			var a: float = t * d["pace"] + d["phase"]
			node.position = d["home"] + Vector2(sin(a) * d["span"], sin(a * 2.0) * 8.0 + sin(t * 1.4 + d["phase"]) * 1.5)
			node.flip_h = cos(a) < 0.0
	for c in _forts:
		var fort: Node2D = _forts[c]
		if view.grow(fort.wide * 0.6).has_point(fort.position):
			fort.live(delta, fort.wide * _zoom > 200.0)
	var mid := view.get_center()
	for d in _clouds:
		var p: Vector2 = d["home"] + Vector2(t * d["wind"], 0) - mid
		d["node"].position = mid + Vector2(fposmod(p.x + 1200.0, 2400.0) - 1200.0, fposmod(p.y + 1300.0, 2600.0) - 1300.0)

## The part of the sea on the screen.
func _view() -> Rect2:
	var to := get_viewport().get_canvas_transform().affine_inverse()
	return to * get_viewport_rect()

## Sets out what the camera comes near to, takes away what it has left behind.
func _follow(view: Rect2) -> void:
	var cell := cell_at(view.get_center())
	if cell != centre:
		centre = cell
		centre_changed.emit(cell)
	_zoom = get_viewport().get_canvas_transform().get_scale().x
	var resized := absf(_zoom / _signed - 1.0) > 0.06 or (_zoom >= CLOSE) != (_signed >= CLOSE)
	if resized:
		_signed = _zoom
		_write_again()
	if resized or not _seen.encloses(view):
		_seen = view.grow(TILE.x * 6.0)
		queue_redraw()
	var span := _around(view, NEAR)
	if span != _span:
		_span = span
		var keep := _around(view, FAR)
		for c in _cells.keys():
			if not keep.has_point(c):
				_clear_cell(c)
		_waiting.clear()
		# What is on the screen now cannot wait; the rest comes in the next frames.
		var now := _around(view, 1.0)
		for y in range(span.position.y, span.end.y):
			for x in range(span.position.x, span.end.x):
				var c := Vector2i(x, y)
				if _cells.has(c):
					continue
				if now.has_point(c) or _reaches(c, view):
					_set_cell(c)
				else:
					_waiting.append(c)
	var start := Time.get_ticks_usec()
	while not _waiting.is_empty() and Time.get_ticks_usec() - start < SPARE:
		_set_cell(_waiting.pop_back())
	while not _stale.is_empty() and Time.get_ticks_usec() - start < SPARE:
		var c: Vector2i = _stale.pop_back()
		if _cells.has(c) and _cells[c].has("sign"):
			_cells[c]["sign"].queue_redraw()
			start -= 250   # it is drawn after this
	if not GameState.missions.is_empty() or not GameState.goc.data["now"].is_empty() or _under_way:
		_ways.queue_redraw()

static func _around(view: Rect2, more: float) -> Rect2i:
	var from := cell_at(view.position - TILE * more)
	return Rect2i(from, cell_at(view.end + TILE * more) - from + Vector2i.ONE)

## The great strongholds are wider than their coordinate.
func _reaches(c: Vector2i, view: Rect2) -> bool:
	var id := GameData.island_at(c)
	return id != "" and view.grow(_width(id) * 0.5).has_point(cell_pos(c))

## All signs are written anew, those on the screen first.
func _write_again() -> void:
	_stale.assign(_cells.keys().filter(func(c): return _cells[c].has("sign")))
	var mid := Vector2(centre)
	_stale.sort_custom(func(a, b): return Vector2(a).distance_squared_to(mid) > Vector2(b).distance_squared_to(mid))
	_ways.queue_redraw()

func _clear_cell(c: Vector2i) -> void:
	for n in _cells[c]["nodes"]:
		n.queue_free()
	_cells.erase(c)
	_drifters.erase(c)
	_forts.erase(c)

func _set_cell(c: Vector2i) -> void:
	_cells[c] = {"nodes": []}
	var id := GameData.island_at(c)
	if id == "":
		if _open_water(c):
			_strew(c)
		return
	for layer in [_land, _signs]:
		var n := Node2D.new()
		n.position = island_pos(id)
		n.draw.connect((_draw_land if layer == _land else _draw_sign).bind(n, id))
		layer.add_child(n)
		_cells[c]["nodes"].append(n)
	_cells[c]["sign"] = _cells[c]["nodes"][1]
	if GameData.island_kind(id) != "":
		var fort := WorldFort.new()
		fort.setup(GameData.island_kind(id), _picture_name(id), _width(id))
		fort.position = island_pos(id)
		add_child(fort)
		move_child(fort, _ways.get_index())
		_cells[c]["nodes"].append(fort)
		_forts[c] = fort

func _draw_land(on: Node2D, id: String) -> void:
	if id == selected_id:
		_glow(on, _width(id) / ISLAND_WIDTH)
	var tex := _tex(_picture_name(id))
	var size := Vector2(1.0, float(tex.get_height()) / tex.get_width()) * _width(id)
	on.draw_texture_rect(tex, Rect2(-size * 0.5, size), false)

func _open_water(cell: Vector2i) -> bool:
	for y in [-1, 0, 1]:
		for x in [-1, 0, 1]:
			if GameData.island_at(cell + Vector2i(x, y)) != "":
				return false
	return true

## Rocks, dolphins and merchants on the open water, always the same in one place.
func _strew(cell: Vector2i) -> void:
	var dice := absi(hash(cell))
	# Off the grid, or the open sea looks like wallpaper.
	var at := (Vector2(cell) - CENTER + Vector2(dice / 7 % 60 - 30, dice / 431 % 60 - 30) * 0.013) * TILE
	for id in GameData.strongholds():
		var off := (at - island_pos(id)) / _width(id)
		if absf(off.x) < 0.8 and absf(off.y) < 0.68:
			return      # there the galleys of the stronghold sail
	var node: Sprite2D
	match dice % 15:
		0, 1:
			node = _sprite(_low, "kayalik", at, 78.0 + dice % 30, false)
		2:
			node = _sprite(_low, "yunus", at, 70.0, dice % 2 == 0)
		3, 4:
			node = _sprite(_low, "gemi", at, 74.0, false)
			_drifters[cell] = {"node": node, "home": at, "span": 30.0 + dice % 25, "pace": 0.05 + (dice % 5) * 0.01, "phase": float(dice % 62) / 10.0}
	if node:
		_cells[cell]["nodes"].append(node)

## The picture of an island: its good decides the kind, its place the look.
static func picture(id: String) -> Texture2D:
	return load(ART % _picture_name(id))

static func _picture_name(id: String) -> String:
	var kind := GameData.island_kind(id)
	if kind == "taht":
		return "taht"
	if kind != "":
		return "%s_%s" % [kind, LOOKS[GameData.island_brief(id)["region"] % 2]]
	var good: String = GameData.island_brief(id).get("resource", "mermer")
	return "%s_%s" % [good, LOOKS[_dice(id) % LOOKS.size()]]

static func _width(id: String) -> float:
	return FORT_WIDTH.get(GameData.island_kind(id), ISLAND_WIDTH)

static func _dice(id: String) -> int:
	var cell := GameData.island_grid(id)
	return absi(cell.x * 7 + cell.y * 13 + cell.x * cell.y)

## Words keep their size on the screen when the map is far away.
func _grow() -> float:
	return clampf(0.95 / maxf(_signed, 0.1), 0.8, 1.7)

static func cell_at(point: Vector2) -> Vector2i:
	return Vector2i((point / TILE + CENTER).round())

static func cell_pos(cell: Vector2i) -> Vector2:
	return (Vector2(cell) - CENTER) * TILE

## An island lies a little beside the middle of its coordinate, as in nature.
static func island_pos(island_id: String) -> Vector2:
	if GameData.island_kind(island_id) != "":
		return cell_pos(GameData.island_grid(island_id))
	var dice := _dice(island_id)
	return cell_pos(GameData.island_grid(island_id)) + Vector2(dice % 5 - 2, dice / 5 % 5 - 2) * 8.0

func screen_point(island_id: String) -> Vector2:
	return get_global_transform_with_canvas() * island_pos(island_id)

func select_at(viewport_point: Vector2) -> void:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_point
	var best := ""
	var best_d := HIT_RADIUS
	var middle := cell_at(local)
	for y in range(-3, 4):
		for x in range(-3, 4):
			var id := GameData.island_at(middle + Vector2i(x, y))
			if id == "":
				continue
			var d := local.distance_to(island_pos(id)) * ISLAND_WIDTH / _width(id)
			if d < best_d:
				best_d = d
				best = id
	if best == "":
		return
	select(best)

func select(island_id: String) -> void:
	_light(island_id)
	island_selected.emit(info(island_id))

func info(island_id: String) -> Dictionary:
	var isl := GameData.island_brief(island_id)
	var own: Array = GameState.cities.filter(func(c): return c["island"] == island_id)
	var governors: int = isl.get("neighbors", []).size()
	if isl.has("kind"):
		return {"kind": "fort", "id": island_id, "name": isl["name"], "fort": isl["kind"], "region": isl["region"], "cell": GameData.island_grid(island_id),
			"distance": GameState.travel_seconds(GameState.city.get("island", ""), island_id)}
	return {
		"kind": "island", "id": island_id, "name": isl.get("name", ""), "resource": isl.get("resource", ""),
		"cell": GameData.island_grid(island_id), "free": GameData.world.get("spot_layout", []).size() - governors - own.size(),
		"neighbors": governors, "own": own.map(func(c): return c["name"]),
		"distance": GameState.travel_seconds(GameState.city.get("island", ""), island_id),
	}

func clear_selection() -> void:
	_light("")

## The glow goes from one island to another.
func _light(id: String) -> void:
	var before := selected_id
	selected_id = id
	for one in [before, id]:
		var c := GameData.island_grid(one) if one != "" else Vector2i.ZERO
		if one != "" and _cells.has(c):
			_cells[c]["nodes"][0].queue_redraw()

func _draw() -> void:
	_chart_lines()
	_rings()

func _draw_ways() -> void:
	_under_way = false
	for m in GameState.missions:
		if m["phase"] != "station":
			_route(m)
			_under_way = true
	var move: Dictionary = GameState.goc.data["now"]
	if not move.is_empty():
		_route({"kind": "goc", "phase": "out", "from": move["city"], "island": move["island"], "depart": move["start"], "arrive": move["end"], "back": move["end"]})
		_under_way = true

## A sea chart's thin lines every five coordinates, with their numbers.
func _chart_lines() -> void:
	var line := Color(1, 1, 1, 0.09)
	var font := UiTheme.bold_font()
	var size := roundi(15 * _grow())
	var from := cell_at(_seen.position)
	var to := cell_at(_seen.end)
	for x in range(from.x - posmod(from.x, 5), to.x + 1, 5):
		var px := cell_pos(Vector2i(x, 0)).x
		draw_line(Vector2(px, _seen.position.y), Vector2(px, _seen.end.y), line, 1.5)
	for y in range(from.y - posmod(from.y, 5), to.y + 1, 5):
		var py := cell_pos(Vector2i(0, y)).y
		draw_line(Vector2(_seen.position.x, py), Vector2(_seen.end.x, py), line, 1.5)
		for x in range(from.x - posmod(from.x, 5), to.x + 1, 5):
			if GameData.island_at(Vector2i(x, y)) == "" and Rect2i(Vector2i.ONE, GameData.sea_size()).has_point(Vector2i(x, y)):
				draw_string(font, cell_pos(Vector2i(x, y)) + Vector2(5, -5), "%d:%d" % [x, y], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, 0.34))

## The sea is a wheel: nobody lives in the waters of the Taht (red), nobody starts in those of
## the great hisars (gold).
func _rings() -> void:
	for pair in [["empty", FORT_COLOUR["taht"]], ["start_from", FORT_COLOUR["hisar"]]]:
		var r := GameData.ring(pair[0])
		var line := PackedVector2Array()
		for i in 181:
			line.append((GameData.middle() + Vector2.from_angle(TAU * i / 180.0) * r - CENTER) * TILE)
		for i in range(0, 180, 2):
			if _seen.has_point(line[i]) or _seen.has_point(line[i + 1]):
				draw_line(line[i], line[i + 1], Color(pair[1], 0.55), 4.0 * _grow(), true)

func _glow(on: Node2D, wide := 1.0) -> void:
	for step in range(4):
		var ring := PackedVector2Array()
		for i in range(49):
			var a := TAU * i / 48.0
			ring.append(Vector2(cos(a) * (118.0 + step * 7.0), sin(a) * (74.0 + step * 5.0)) * wide)
		on.draw_colored_polygon(ring, Color("ffe7a026"))
		if step == 0:
			on.draw_polyline(ring, Color("ffe7a0"), 3.5, true)

## The sign of an island and the flags over it, written round the island's middle.
func _draw_sign(on: Node2D, id: String) -> void:
	if GameData.island_kind(id) != "":
		_fort(on, id)
		return
	var p := Vector2.ZERO
	var own := GameState.cities.filter(func(c): return c["island"] == id)
	var here: bool = id == GameState.city.get("island", "")
	if _yurts.has(id):
		var look: Dictionary = _yurts[id]
		_banner(on, p + (Vector2(0, -26) if own.is_empty() else Vector2(38, -20) * _grow()), look["color"], Sancak.arma(look["emblem"]), 1.0)
	if not own.is_empty():
		var g := _grow()
		var foot := p + Vector2(0, -26)
		var top := foot - Vector2(0, 58 * g)
		on.draw_line(foot, top, Color("3b2f25"), 5.0 * g, true)
		on.draw_line(foot, top, Color("d9a441"), 2.5 * g, true)
		var cloth := PackedVector2Array([top, top + Vector2(46, 11) * g, top + Vector2(0, 27) * g])
		on.draw_colored_polygon(cloth, GameState.flag_color())
		cloth.append(top)
		on.draw_polyline(cloth, Color("ffe7a0"), 1.5 * g, true)
		on.draw_circle(top, 4.0 * g, Color("f0c060"), true, -1.0, true)
		on.draw_texture_rect(Sancak.arma(), Rect2(top + Vector2(3, 3) * g, Vector2(20, 20) * g), false)
	var isl := GameData.island_brief(id)
	var cell := GameData.island_grid(id)
	var line := ""
	if _signed >= CLOSE:
		line = "%d:%d · %s" % [cell.x, cell.y, "Buradasın" if here else GameState.format_span(GameState.travel_seconds(GameState.city.get("island", ""), id))]
	_held(on, id)
	Sign.plate(on, p + Vector2(0, 50), isl.get("name", ""), line, UiTheme.resource_icon(isl.get("resource", "")), not own.is_empty(), _grow())

## The square sancak of an alliance on its gilt pole.
func _banner(on: Node2D, foot: Vector2, colour: Color, emblem: Texture2D, size := 1.0) -> void:
	sancak(on, foot, colour, emblem, _grow() * size)

static func sancak(on: CanvasItem, foot: Vector2, colour: Color, emblem: Texture2D, g: float) -> void:
	var top := foot - Vector2(0, 72 * g)
	on.draw_line(foot, top, Color("3b2f25"), 5.5 * g, true)
	on.draw_line(foot, top, Color("d9a441"), 3.0 * g, true)
	var cloth := PackedVector2Array([top + Vector2(0, 2) * g, top + Vector2(46, 6) * g, top + Vector2(40, 21) * g, top + Vector2(46, 38) * g, top + Vector2(0, 35) * g])
	on.draw_colored_polygon(cloth, colour)
	cloth.append(cloth[0])
	on.draw_polyline(cloth, Color("ffe7a0"), 2.0 * g, true)
	on.draw_circle(top, 4.5 * g, Color("f0c060"), true, -1.0, true)
	on.draw_texture_rect(emblem, Rect2(top + Vector2(7, 7) * g, Vector2(25, 25) * g), false)

func _fort(on: Node2D, id: String) -> void:
	var kind := GameData.island_kind(id)
	var cell := GameData.island_grid(id)
	var g := _grow() * (1.25 if kind == "taht" else 1.1 if kind == "hisar" else 1.0)
	var line := ""
	if _signed >= CLOSE:
		line = "%d:%d · %s" % [cell.x, cell.y, GameState.format_span(GameState.travel_seconds(GameState.city.get("island", ""), id))]
	var who: Dictionary = GameState.forts.holder(id)
	var fort: Node2D = _forts.get(cell)
	var look: Dictionary = Alliance.banner_of(who) if not who.is_empty() else {}
	if fort:
		fort.cloth = look.get("color", Color.TRANSPARENT)
		fort.arma = Sancak.arma(look["emblem"]) if not who.is_empty() else null
		fort.big = g
		fort.fighting = GameState.forts.fighting(kind)
	if GameState.forts.fighting(kind):
		var at := Vector2(0, _width(id) * 0.08)
		on.draw_circle(at, 25.0 * g, Color("c22f20"), true, -1.0, true)
		on.draw_circle(at, 21.0 * g, Color("fbeecb"), true, -1.0, true)
		on.draw_texture_rect(SWORDS, Rect2(at - Vector2.ONE * 17.0 * g, Vector2.ONE * 34.0 * g), false)
	Sign.plate(on, Vector2(0, _width(id) * ((fort.pier() if fort else 0.33) + 0.035)), GameData.island_brief(id)["name"], line, Sancak.arma(look["emblem"]) if not who.is_empty() else UiTheme.icon("ada"), kind != "karakol", g)

## Swords and anchors over the islands where a town or a port is held, by us or against us.
func _held(on: Node2D, id: String) -> void:
	var marks := []
	for m in GameState.missions:
		if m["phase"] == "station" and m["island"] == id:
			marks.append([SWORDS if m["kind"] == "occupy" else ANCHOR if m["kind"] == "blockade" else SHIELD, Color("2f8f57")])
	for i in GameState.cities.size():
		if GameState.cities[i]["island"] == id:
			for side in ["held", "port"]:
				if GameState.siege.holder(side, i) != "":
					marks.append([SWORDS if side == "held" else ANCHOR, Color("c22f20")])
	if _friends.has(id):
		marks.append([FRIEND, Color("2f8f57")])
	var g := _grow()
	for k in marks.size():
		var at := Vector2((k - (marks.size() - 1) * 0.5) * 46.0 * g, -4)
		on.draw_circle(at + Vector2(0, 2) * g, 21.0 * g, Color(0, 0, 0, 0.35), true, -1.0, true)
		on.draw_circle(at, 20.0 * g, marks[k][1], true, -1.0, true)
		on.draw_circle(at, 16.5 * g, Color("fbeecb"), true, -1.0, true)
		on.draw_texture_rect(marks[k][0], Rect2(at - Vector2.ONE * 13.0 * g, Vector2.ONE * 26.0 * g), false)

## Islands where someone of our alliance lives.
var _friends := {}
## Sancaks of the alliances over their home islands.
var _yurts := {}

func _find_friends() -> void:
	_friends.clear()
	_yurts.clear()
	var all: Dictionary = GameState.yurt.all()
	for id in all:
		_yurts[id] = Alliance.banner_of(all[id])
	for m in Alliance.mine().get("members", []):
		if not m["me"] and m.has("island"):
			_friends[m["island"]] = true
	_write_again()

const FRIEND := preload("res://assets/ui/icons/anlasma.webp")
const SWORDS := preload("res://assets/ui/icons/saldir.webp")
const SHIELD := preload("res://assets/ui/icons/destek.webp")
const ANCHOR := preload("res://assets/ui/emblems/capa.webp")

func _route(m: Dictionary) -> void:
	var hostile: bool = m["kind"] == "attack_in"
	var a: Vector2
	if hostile:
		a = island_pos(m.get("origin", m["island"]))
	else:
		var from_index := GameState.city_index(m["from"])
		if from_index < 0:
			return
		a = island_pos(GameState.cities[from_index]["island"])
	var b := island_pos(m["island"])
	_ways.draw_dashed_line(a, b, Color("d0563ccc") if hostile else Color("e5b76d99"), 3.0, 14.0)
	var t: float
	var now := GameState.now()
	if m["phase"] in ["siege", "gate", "sea"]:
		t = 1.0
	elif m["phase"] == "out":
		t = clampf(inverse_lerp(float(m["depart"]) + float(m.get("load", 0)), float(m["arrive"]), now), 0.0, 1.0)
	else:
		t = 1.0 - inverse_lerp(float(m["arrive"]), float(m["back"]), now)
	var ship := a.lerp(b, clampf(t, 0.0, 1.0))
	var dir := (b - a).normalized() * (1.0 if m["phase"] == "out" else -1.0)
	# Wake behind the ship.
	for i in range(1, 5):
		_ways.draw_circle(ship - dir * (26.0 + i * 13.0) + Vector2(0, 12), 9.0 - i * 1.6, Color(1, 1, 1, 0.4 - i * 0.08), true, -1.0, true)
	var tex := _tex("gemi_savas" if hostile or m["kind"] in ["raid", "occupy", "blockade", "fort"] else "gemi")
	var size := Vector2.ONE * 84.0 * _grow()
	size.y *= float(tex.get_height()) / tex.get_width()
	_ways.draw_set_transform(ship + Vector2(0, sin(Time.get_ticks_msec() / 500.0) * 2.0), 0.0, Vector2(-1.0 if dir.x < 0.0 else 1.0, 1.0))
	_ways.draw_texture_rect(tex, Rect2(-size * Vector2(0.5, 0.8), size), false)
	_ways.draw_set_transform(Vector2.ZERO)
