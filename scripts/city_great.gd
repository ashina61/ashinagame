extends Node2D
## The great works (core/eser.gd) stand outside the walls of the capital: the aqueduct and the
## mosque with its schools on the hill, the bazaar and the foundry by the road, the castle on
## the islet. Pictures of their three looks: tools/gorsel/sehir3d/eserler.py. A tap opens the page.
## Before a work is begun its place is staked out and carries its name, so it can be found.

const Town := preload("res://scripts/town_view.gd")
const CityAir := preload("res://scripts/city_air.gd")
const MapSign := preload("res://scripts/ui/map_sign.gd")
const DIR := "res://assets/map/eser/"
## Units of the town for a dot of the picture at size 1, and where the model stands in it.
const DOT := 0.46
const FOOT := Vector2(0.5, 0.658)

var _shown := ""
var _parts := {}      # id -> Sprite2D
var _time := 0.0
var _over: Node2D
var _sites: Node2D
var _blot: Texture2D

func _ready() -> void:
	y_sort_enabled = true
	_blot = CityAir.blot()
	_sites = Node2D.new()
	_sites.name = "Sites"
	_sites.z_index = 1
	_sites.draw.connect(_draw_sites)
	add_child(_sites)
	_over = Node2D.new()
	_over.z_index = 2
	_over.draw.connect(_draw_over)
	add_child(_over)
	for s in [GameState.works_changed, GameState.city_changed]:
		s.connect(refresh)
	GameState.plot_changed.connect(func(_p): refresh())      # the Divanhane has risen
	refresh()

func refresh() -> void:
	var now := ""
	if not Town.visiting() and GameState.current == 0:
		for id in GameState.works.data["list"]:
			now += "%s%d " % [id, GameState.works.look(id)]
	var key := "%s|%s|%s" % [now, _marked(), GameState.works.open()]
	if key == _shown:
		return
	_shown = key
	_sites.queue_redraw()
	for id in _parts:
		_parts[id].queue_free()
	_parts.clear()
	for word in now.split(" ", false):
		var id := word.left(-1)
		var def: Dictionary = GameState.works.def(id)
		var s := Sprite2D.new()
		s.name = id
		s.texture = load(DIR + "%s_%s.webp" % [id, word.right(1)])
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.offset = (Vector2(0.5, 0.5) - FOOT) * s.texture.get_size()
		s.scale = Vector2.ONE * DOT * float(def["size"])
		s.position = Vector2(def["at"][0], def["at"][1])
		add_child(s)
		_parts[id] = s
		if id == "deniz_hisari":
			# The shoal its rocks stand on.
			var shoal := Sprite2D.new()
			shoal.texture = _blot
			shoal.show_behind_parent = true
			shoal.scale = Vector2(820, 470) / _blot.get_size()
			shoal.position = Vector2(0, 14)
			shoal.modulate = Color(0.45, 0.80, 0.78, 0.75)
			s.add_child(shoal)
	_over.queue_redraw()

func _process(delta: float) -> void:
	if _parts.is_empty() or not is_visible_in_tree():
		return
	_time += delta
	if GameState.works.current() != "" and Engine.get_process_frames() % 3 == 0:
		_over.queue_redraw()

## Dust of the masons over the site, and smoke of the foundry when it stands.
func _draw_over() -> void:
	var id: String = GameState.works.current()
	if _parts.has(id) and GameState.works.building(id):
		var at: Vector2 = _parts[id].position
		for i in 7:
			var t := fposmod(_time * (0.22 + 0.03 * i) + i * 0.37, 1.0)
			var r := 10.0 + 26.0 * t
			var p := at + Vector2(sin(i * 2.4) * 74.0 + t * 16.0, cos(i * 1.7) * 30.0 - 18.0 - t * 26.0)
			_over.draw_texture_rect(_blot, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.86, 0.78, 0.62, 0.34 * sin(t * PI)))

## Are the free places shown? Not in a town of the first days: there is enough to see.
func _marked() -> bool:
	return not Town.visiting() and GameState.current == 0 and GameState.building_level("divan", 0) >= 5

## The works not begun yet, whose places lie free.
func free_places() -> Array:
	return GameState.works.rules["works"].keys().filter(func(id): return not _parts.has(id)) if _marked() else []

func place(id: String) -> Vector2:
	var at: Array = GameState.works.def(id)["at"]
	return Vector2(at[0], at[1])

## Levelled ground between four stakes and a rope, a few cut stones, and the name of the work.
func _draw_sites() -> void:
	for id in free_places():
		var at := place(id)
		var g := float(GameState.works.def(id)["size"])
		var half := Vector2(96, 50) * g
		if id == "deniz_hisari":
			_sites.draw_texture_rect(_blot, Rect2(at - Vector2(190, 108), Vector2(380, 216)), false, Color(0.45, 0.80, 0.78, 0.7))
			for r in [[-46, 10, 30], [8, -16, 38], [52, 16, 26], [-10, 24, 22]]:
				var c := at + Vector2(r[0], r[1])
				_sites.draw_set_transform(c, 0.0, Vector2(1.0, 0.62))
				_sites.draw_circle(Vector2(0, 7), r[2] + 7.0, Color(0.93, 0.98, 0.97, 0.35))
				_sites.draw_circle(Vector2.ZERO, r[2], Color("6f675a"))
				_sites.draw_circle(Vector2(-r[2] * 0.22, -r[2] * 0.3), r[2] * 0.62, Color("9b917e"))
				_sites.draw_set_transform(Vector2.ZERO)
		else:
			_sites.draw_texture_rect(_blot, Rect2(at - half * 1.9, half * 3.8), false, Color(0.72, 0.60, 0.42, 0.75))
			var ends := [at + Vector2(-half.x, 0), at + Vector2(0, -half.y), at + Vector2(half.x, 0), at + Vector2(0, half.y)]
			_sites.draw_colored_polygon(PackedVector2Array(ends), Color(0.80, 0.70, 0.52, 0.55))
			for i in 4:
				var a: Vector2 = ends[i]
				var b: Vector2 = ends[(i + 1) % 4]
				_sites.draw_line(a + Vector2(0, -15), b + Vector2(0, -15), Color("e8dcc0"), 2.0, true)
			for e in ends:
				_sites.draw_line(e + Vector2(3, 3), e + Vector2(12, 0), Color(0, 0, 0, 0.25), 4.0, true)
				_sites.draw_line(e, e + Vector2(0, -22), Color("6a4628"), 5.0, true)
			for s in [[-34, 8], [-14, 16], [-24, -2], [30, 4], [44, 12]]:
				var c: Vector2 = at + Vector2(s[0], s[1]) * g
				_sites.draw_rect(Rect2(c + Vector2(-8, -5), Vector2(17, 11)), Color("b3a68a"))
				_sites.draw_rect(Rect2(c + Vector2(-8, -10), Vector2(17, 6)), Color("d9ceb4"))
		var ready: bool = GameState.works.open()
		MapSign.stake(_sites, at + Vector2(0, -8), 1.5, not ready)
		MapSign.plate(_sites, at + Vector2(0, half.y + 12.0), GameState.works.def(id)["name"], "Ulu eser yeri" if ready else "Divanhane %d ister" % int(GameState.works.rules["divan"]), "", false, 1.25)

## The work, or its free place, under a tap, or "".
func hit(viewport_point: Vector2) -> String:
	var on_map := get_global_transform_with_canvas().affine_inverse() * viewport_point
	for id in free_places():
		if Rect2(place(id) - Vector2(105, 80), Vector2(210, 180)).has_point(on_map):
			return id
	for id in _parts:
		var s: Sprite2D = _parts[id]
		var p: Vector2 = s.get_global_transform_with_canvas().affine_inverse() * viewport_point
		var size := s.texture.get_size()
		if Rect2(-size.x * 0.30, -size.y * 0.34, size.x * 0.60, size.y * 0.50).has_point(p):
			return id
	return ""
