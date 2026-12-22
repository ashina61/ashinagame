extends Node2D

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Sign := preload("res://scripts/ui/map_sign.gd")
## The sea with every island on a grid, the player's cities and ships under
## way. Keep island art separate from the sea so grid positions and hit tests agree.
const ART := "res://assets/map/dunya/%s.webp"
## Two looks for each special resource; the island's number picks one.
const LOOKS := {"mermer": ["mermer_a", "mermer_b"], "kahve": ["kahve_a", "kahve_b"],
	"cini": ["cini_a", "cini_b"], "guherchile": ["guherchile_a", "guherchile_b"]}
const ISLAND_WIDTH := 300.0

signal island_selected(info: Dictionary)

const TILE := Vector2(300, 200)
const CENTER := Vector2(4, 4)
const HIT_RADIUS := 110.0

var selected_id := ""
var _font: Font
var _zoom := 1.0
var _art := {}
var _drifters: Array[Dictionary] = []

func _ready() -> void:
	_font = preload("res://scripts/ui/ui_theme.gd").bold_font()
	var sea := ColorRect.new()
	sea.name = "Sea"
	sea.color = Color("0b3350")
	sea.position = Vector2(-3000, -2000)
	sea.size = Vector2(6000, 4000)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sea.show_behind_parent = true
	var water := ShaderMaterial.new()
	water.shader = preload("res://scripts/world_sea.gdshader")
	water.set_shader_parameter("waves", _tex("deniz"))
	water.set_shader_parameter("extent", sea.size)
	sea.material = water
	add_child(sea)
	_scatter()
	GameState.missions_changed.connect(queue_redraw)
	GameState.city_changed.connect(queue_redraw)

func _tex(id: String) -> Texture2D:
	if not _art.has(id):
		_art[id] = load(ART % id)
	return _art[id]

## Rocks and dolphins in the empty squares, merchants and clouds that drift by.
func _scatter() -> void:
	var taken := {}
	for id in GameData.island_ids():
		taken[Vector2i(Vector2(GameData.island_data(id).get("grid", CENTER)))] = true
	var size := 9
	var low := Node2D.new()
	low.name = "Shallows"
	low.show_behind_parent = true
	add_child(low)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	var free: Array[Vector2i] = []
	for x in range(size):
		for y in range(size):
			if not taken.has(Vector2i(x, y)):
				free.append(Vector2i(x, y))
	for i in range(free.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var cell := free[i]
		free[i] = free[j]
		free[j] = cell
	for i in range(mini(30, free.size())):
		var at := (Vector2(free[i]) - CENTER) * TILE + Vector2(rng.randf_range(-55, 55), rng.randf_range(-40, 40))
		var mirrored := rng.randf() < 0.5
		if i < 9:
			_sprite(low, "kayalik", at, rng.randf_range(90, 165), mirrored)
		elif i < 14:
			_sprite(low, "yunus", at, 115.0, mirrored)
		else:
			var ship := _sprite(low, "gemi", at, 78.0, false)
			_drifters.append({"node": ship, "home": at, "span": rng.randf_range(80, 130), "pace": rng.randf_range(0.05, 0.09), "phase": rng.randf_range(0, TAU)})
	var sky := Node2D.new()
	sky.name = "Sky"
	sky.z_index = 1
	add_child(sky)
	for i in range(7):
		var at := Vector2(-1300 + i * 430, -760 + (i * 577) % 1500)
		var shade := _sprite(sky, "bulut", at + Vector2(26, 92), 300.0 + i % 3 * 80, i % 2 == 0)
		shade.modulate = Color(0.0, 0.06, 0.1, 0.22)
		var cloud := _sprite(sky, "bulut", at, 300.0 + i % 3 * 80, i % 2 == 0)
		cloud.modulate = Color(1, 1, 1, 0.6)
		for node in [shade, cloud]:
			_drifters.append({"node": node, "home": node.position, "wind": 7.0 + i})

func _sprite(to: Node, id: String, at: Vector2, width: float, mirrored: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(id)
	s.position = at
	s.scale = Vector2.ONE * width / s.texture.get_width()
	s.flip_h = mirrored
	to.add_child(s)
	return s

func _process(_delta: float) -> void:
	if not visible:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for d in _drifters:
		var node: Sprite2D = d["node"]
		if d.has("wind"):
			node.position.x = fposmod(d["home"].x + t * d["wind"] + 1900.0, 3800.0) - 1900.0
		else:
			var a: float = t * d["pace"] + d["phase"]
			node.position = d["home"] + Vector2(sin(a) * d["span"], sin(a * 2.0) * 10.0 + sin(t * 1.4 + d["phase"]) * 1.5)
			node.flip_h = cos(a) < 0.0
	var z := get_viewport().get_canvas_transform().get_scale().x
	if not is_equal_approx(z, _zoom):
		_zoom = z
		queue_redraw()
	elif not GameState.missions.is_empty():
		queue_redraw()

func _island_art(id: String) -> Texture2D:
	var looks: Array = LOOKS.get(GameData.island_data(id).get("resource", "mermer"), LOOKS["mermer"])
	return _tex(looks[GameData.island_ids().find(id) / 4 % looks.size()])

## Words keep their size on the screen when the map is far away.
func _grow() -> float:
	return clampf(0.95 / maxf(_zoom, 0.1), 1.0, 1.5)

func island_pos(island_id: String) -> Vector2:
	return (Vector2(GameData.island_data(island_id).get("grid", CENTER)) - CENTER) * TILE

func screen_point(island_id: String) -> Vector2:
	return get_global_transform_with_canvas() * island_pos(island_id)

func select_at(viewport_point: Vector2) -> void:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_point
	var best := ""
	var best_d := HIT_RADIUS
	for id in GameData.island_ids():
		var d := local.distance_to(island_pos(id))
		if d < best_d:
			best_d = d
			best = id
	if best == "":
		return
	selected_id = best
	queue_redraw()
	island_selected.emit(info(best))

func info(island_id: String) -> Dictionary:
	var isl := GameData.island_data(island_id)
	var own: Array = GameState.cities.filter(func(c): return c["island"] == island_id)
	return {
		"kind": "island", "id": island_id, "name": isl.get("name", ""), "resource": isl.get("resource", ""),
		"neighbors": isl.get("neighbors", []).size(), "own": own.map(func(c): return c["name"]),
		"distance": GameState.travel_seconds(GameState.city.get("island", ""), island_id),
	}

func clear_selection() -> void:
	selected_id = ""
	queue_redraw()

func _draw() -> void:
	for id in GameData.island_ids():
		if id == selected_id:
			_glow(island_pos(id))
		var tex := _island_art(id)
		var size := Vector2(ISLAND_WIDTH, ISLAND_WIDTH * tex.get_height() / tex.get_width())
		draw_texture_rect(tex, Rect2(island_pos(id) - size * Vector2(0.5, 0.54), size), false)
	for m in GameState.missions:
		_route(m)
	for id in GameData.island_ids():
		_island(id)

func _glow(p: Vector2) -> void:
	for step in range(4):
		var ring := PackedVector2Array()
		for i in range(49):
			var a := TAU * i / 48.0
			ring.append(p + Vector2(cos(a) * (150.0 + step * 9.0), sin(a) * (92.0 + step * 6.0)))
		draw_colored_polygon(ring, Color("ffe7a026"))
		if step == 0:
			draw_polyline(ring, Color("ffe7a0"), 3.5, true)

func _island(id: String) -> void:
	var p := island_pos(id)
	var isl := GameData.island_data(id)
	var own := GameState.cities.filter(func(c): return c["island"] == id)
	var here: bool = id == GameState.city.get("island", "")
	if not own.is_empty():
		var g := _grow()
		var foot := p + Vector2(0, -34)
		var top := foot - Vector2(0, 74 * g)
		draw_line(foot, top, Color("3b2f25"), 5.0 * g, true)
		draw_line(foot, top, Color("d9a441"), 2.5 * g, true)
		var cloth := PackedVector2Array([top, top + Vector2(46, 11) * g, top + Vector2(0, 27) * g])
		draw_colored_polygon(cloth, GameState.flag_color())
		cloth.append(top)
		draw_polyline(cloth, Color("ffe7a0"), 1.5 * g, true)
		draw_circle(top, 4.0 * g, Color("f0c060"), true, -1.0, true)
	var res: String = isl.get("resource", "")
	Sign.paint(self, _font, p + Vector2(0, 88), isl.get("name", ""), "%d şehrin" % own.size() if not own.is_empty() else GameData.resource_name(res),
		UiTheme.resource_icon(res), here, _grow())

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
	if m["phase"] == "out":
		t = clampf(inverse_lerp(float(m["depart"]) + float(m.get("load", 0)), float(m["arrive"]), now), 0.0, 1.0)
	else:
		t = 1.0 - inverse_lerp(float(m["arrive"]), float(m["back"]), now)
	var ship := a.lerp(b, clampf(t, 0.0, 1.0))
	var dir := (b - a).normalized() * (1.0 if m["phase"] == "out" else -1.0)
	# Wake behind the ship.
	for i in range(1, 5):
		draw_circle(ship - dir * (26.0 + i * 13.0) + Vector2(0, 12), 9.0 - i * 1.6, Color(1, 1, 1, 0.4 - i * 0.08), true, -1.0, true)
	var tex := _tex("gemi_savas" if hostile or m["kind"] in ["raid", "occupy", "blockade"] else "gemi")
	var size := Vector2.ONE * 96.0 * _grow()
	size.y *= float(tex.get_height()) / tex.get_width()
	draw_set_transform(ship + Vector2(0, sin(Time.get_ticks_msec() / 500.0) * 2.0), 0.0, Vector2(-1.0 if dir.x < 0.0 else 1.0, 1.0))
	draw_texture_rect(tex, Rect2(-size * Vector2(0.5, 0.8), size), false)
	draw_set_transform(Vector2.ZERO)
