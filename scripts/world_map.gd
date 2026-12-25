extends Node2D
## The wide sea: a thousand islands on coordinates 1..80 both ways. Only the
## islands near the camera are drawn; the player's cities, the ships under way
## and how far each island is are shown on top.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Sign := preload("res://scripts/ui/map_sign.gd")
const Sancak := preload("res://scripts/sancak.gd")
const ART := "res://assets/map/dunya/%s.webp"
const LOOKS := ["a", "b"]
## Width of an island's picture; the land itself fills about four fifths of it.
const ISLAND_WIDTH := 236.0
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
var _seen := Rect2()               # what was drawn last, wider than the screen
var _shown: Array[String] = []     # islands in it, back to front
var _drifters: Array[Dictionary] = []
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
	_raise_clouds()
	GameState.missions_changed.connect(queue_redraw)
	GameState.city_changed.connect(queue_redraw)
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
		_art[id] = load(ART % id)
	return _art[id]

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

func _process(_delta: float) -> void:
	if not visible:
		return
	var view := _view()
	_follow(view)
	var t := Time.get_ticks_msec() / 1000.0
	for d in _drifters:
		var node: Sprite2D = d["node"]
		var a: float = t * d["pace"] + d["phase"]
		node.position = d["home"] + Vector2(sin(a) * d["span"], sin(a * 2.0) * 8.0 + sin(t * 1.4 + d["phase"]) * 1.5)
		node.flip_h = cos(a) < 0.0
	var mid := view.get_center()
	for d in _clouds:
		var p: Vector2 = d["home"] + Vector2(t * d["wind"], 0) - mid
		d["node"].position = mid + Vector2(fposmod(p.x + 1200.0, 2400.0) - 1200.0, fposmod(p.y + 1300.0, 2600.0) - 1300.0)

## The part of the sea on the screen.
func _view() -> Rect2:
	var to := get_viewport().get_canvas_transform().affine_inverse()
	return to * get_viewport_rect()

## Draws again when the camera leaves what was drawn, comes closer or goes away.
func _follow(view: Rect2) -> void:
	var cell := cell_at(view.get_center())
	if cell != centre:
		centre = cell
		centre_changed.emit(cell)
	var z := get_viewport().get_canvas_transform().get_scale().x
	if not _seen.encloses(view) or absf(z - _zoom) > 0.02:
		_zoom = z
		_look(view.grow(TILE.x * 2.0))
	elif not GameState.missions.is_empty():
		queue_redraw()

func _look(area: Rect2) -> void:
	_seen = area
	_shown.clear()
	for node in _low.get_children():
		node.queue_free()
	_drifters.clear()
	var from := cell_at(area.position) - Vector2i.ONE
	var to := cell_at(area.end) + Vector2i.ONE
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var cell := Vector2i(x, y)
			var id := GameData.island_at(cell)
			if id != "":
				_shown.append(id)
			elif _open_water(cell):
				_strew(cell)
	_shown.sort_custom(func(a, b): return island_pos(a).y < island_pos(b).y)
	queue_redraw()

func _open_water(cell: Vector2i) -> bool:
	for y in [-1, 0, 1]:
		for x in [-1, 0, 1]:
			if GameData.island_at(cell + Vector2i(x, y)) != "":
				return false
	return true

## Rocks, dolphins and merchants on the open water, always the same in one place.
func _strew(cell: Vector2i) -> void:
	var dice := absi(hash(cell))
	var at := (Vector2(cell) - CENTER) * TILE
	match dice % 7:
		0, 1:
			_sprite(_low, "kayalik", at, 78.0 + dice % 30, false)
		2:
			_sprite(_low, "yunus", at, 70.0, dice % 2 == 0)
		3, 4, 5:
			_drifters.append({"node": _sprite(_low, "gemi", at, 74.0, false), "home": at, "span": 30.0 + dice % 25,
				"pace": 0.05 + (dice % 5) * 0.01, "phase": float(dice % 62) / 10.0})

## The picture of an island: its good decides the kind, its place the look.
static func picture(id: String) -> Texture2D:
	var good: String = GameData.island_brief(id).get("resource", "mermer")
	return load(ART % ("%s_%s" % [good, LOOKS[_dice(id) % LOOKS.size()]]))

static func _dice(id: String) -> int:
	var cell := GameData.island_grid(id)
	return absi(cell.x * 7 + cell.y * 13 + cell.x * cell.y)

## Words keep their size on the screen when the map is far away.
func _grow() -> float:
	return clampf(0.95 / maxf(_zoom, 0.1), 0.8, 1.7)

static func cell_at(point: Vector2) -> Vector2i:
	return Vector2i((point / TILE + CENTER).round())

static func cell_pos(cell: Vector2i) -> Vector2:
	return (Vector2(cell) - CENTER) * TILE

## An island lies a little beside the middle of its coordinate, as in nature.
static func island_pos(island_id: String) -> Vector2:
	var dice := _dice(island_id)
	return cell_pos(GameData.island_grid(island_id)) + Vector2(dice % 5 - 2, dice / 5 % 5 - 2) * 8.0

func screen_point(island_id: String) -> Vector2:
	return get_global_transform_with_canvas() * island_pos(island_id)

func select_at(viewport_point: Vector2) -> void:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_point
	var best := ""
	var best_d := HIT_RADIUS
	var middle := cell_at(local)
	for y in range(-2, 3):
		for x in range(-2, 3):
			var id := GameData.island_at(middle + Vector2i(x, y))
			if id == "":
				continue
			var d := local.distance_to(island_pos(id))
			if d < best_d:
				best_d = d
				best = id
	if best == "":
		return
	select(best)

func select(island_id: String) -> void:
	selected_id = island_id
	queue_redraw()
	island_selected.emit(info(island_id))

func info(island_id: String) -> Dictionary:
	var isl := GameData.island_brief(island_id)
	var own: Array = GameState.cities.filter(func(c): return c["island"] == island_id)
	var governors: int = isl.get("neighbors", []).size()
	return {
		"kind": "island", "id": island_id, "name": isl.get("name", ""), "resource": isl.get("resource", ""),
		"cell": GameData.island_grid(island_id), "free": GameData.world.get("spot_layout", []).size() - governors - own.size(),
		"neighbors": governors, "own": own.map(func(c): return c["name"]),
		"distance": GameState.travel_seconds(GameState.city.get("island", ""), island_id),
	}

func clear_selection() -> void:
	selected_id = ""
	queue_redraw()

func _draw() -> void:
	_chart_lines()
	for id in _shown:
		if id == selected_id:
			_glow(island_pos(id))
		var tex := _tex("%s_%s" % [GameData.island_brief(id).get("resource", "mermer"), LOOKS[_dice(id) % LOOKS.size()]])
		var size := Vector2(ISLAND_WIDTH, ISLAND_WIDTH * tex.get_height() / tex.get_width())
		draw_texture_rect(tex, Rect2(island_pos(id) - size * 0.5, size), false)
	for m in GameState.missions:
		if m["phase"] != "station":
			_route(m)
	for id in _shown:
		_island(id)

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

func _glow(p: Vector2) -> void:
	for step in range(4):
		var ring := PackedVector2Array()
		for i in range(49):
			var a := TAU * i / 48.0
			ring.append(p + Vector2(cos(a) * (118.0 + step * 7.0), sin(a) * (74.0 + step * 5.0)))
		draw_colored_polygon(ring, Color("ffe7a026"))
		if step == 0:
			draw_polyline(ring, Color("ffe7a0"), 3.5, true)

func _island(id: String) -> void:
	var p := island_pos(id)
	var own := GameState.cities.filter(func(c): return c["island"] == id)
	var here: bool = id == GameState.city.get("island", "")
	if not own.is_empty():
		var g := _grow()
		var foot := p + Vector2(0, -26)
		var top := foot - Vector2(0, 58 * g)
		draw_line(foot, top, Color("3b2f25"), 5.0 * g, true)
		draw_line(foot, top, Color("d9a441"), 2.5 * g, true)
		var cloth := PackedVector2Array([top, top + Vector2(46, 11) * g, top + Vector2(0, 27) * g])
		draw_colored_polygon(cloth, GameState.flag_color())
		cloth.append(top)
		draw_polyline(cloth, Color("ffe7a0"), 1.5 * g, true)
		draw_circle(top, 4.0 * g, Color("f0c060"), true, -1.0, true)
		draw_texture_rect(Sancak.arma(), Rect2(top + Vector2(3, 3) * g, Vector2(20, 20) * g), false)
	var isl := GameData.island_brief(id)
	var cell := GameData.island_grid(id)
	var line := ""
	if _zoom >= CLOSE:
		line = "%d:%d · %s" % [cell.x, cell.y, "Buradasın" if here else GameState.format_span(GameState.travel_seconds(GameState.city.get("island", ""), id))]
	_held(id)
	Sign.plate(self, p + Vector2(0, 50), isl.get("name", ""), line, UiTheme.resource_icon(isl.get("resource", "")), not own.is_empty(), _grow())

## Swords and anchors over the islands where a town or a port is held, by us or against us.
func _held(id: String) -> void:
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
		var at := island_pos(id) + Vector2((k - (marks.size() - 1) * 0.5) * 46.0 * g, -4)
		draw_circle(at + Vector2(0, 2) * g, 21.0 * g, Color(0, 0, 0, 0.35), true, -1.0, true)
		draw_circle(at, 20.0 * g, marks[k][1], true, -1.0, true)
		draw_circle(at, 16.5 * g, Color("fbeecb"), true, -1.0, true)
		draw_texture_rect(marks[k][0], Rect2(at - Vector2.ONE * 13.0 * g, Vector2.ONE * 26.0 * g), false)

## Islands where someone of our alliance lives.
var _friends := {}

func _find_friends() -> void:
	_friends.clear()
	for m in Alliance.mine().get("members", []):
		if not m["me"] and m.has("island"):
			_friends[m["island"]] = true
	queue_redraw()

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
	draw_dashed_line(a, b, Color("d0563ccc") if hostile else Color("e5b76d99"), 3.0, 14.0)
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
		draw_circle(ship - dir * (26.0 + i * 13.0) + Vector2(0, 12), 9.0 - i * 1.6, Color(1, 1, 1, 0.4 - i * 0.08), true, -1.0, true)
	var tex := _tex("gemi_savas" if hostile or m["kind"] in ["raid", "occupy", "blockade"] else "gemi")
	var size := Vector2.ONE * 84.0 * _grow()
	size.y *= float(tex.get_height()) / tex.get_width()
	draw_set_transform(ship + Vector2(0, sin(Time.get_ticks_msec() / 500.0) * 2.0), 0.0, Vector2(-1.0 if dir.x < 0.0 else 1.0, 1.0))
	draw_texture_rect(tex, Rect2(-size * Vector2(0.5, 0.8), size), false)
	draw_set_transform(Vector2.ZERO)
