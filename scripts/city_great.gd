extends Node2D
## The great works (core/eser.gd) stand outside the walls of the capital: the aqueduct and the
## mosque with its schools on the hill, the bazaar and the foundry by the road, the castle on
## the islet. Pictures of their three looks: tools/gorsel/sehir3d/eserler.py. A tap opens the page.

const Town := preload("res://scripts/town_view.gd")
const CityAir := preload("res://scripts/city_air.gd")
const DIR := "res://assets/map/eser/"
## Units of the town for a dot of the picture at size 1, and where the model stands in it.
const DOT := 0.46
const FOOT := Vector2(0.5, 0.658)

var _shown := ""
var _parts := {}      # id -> Sprite2D
var _time := 0.0
var _over: Node2D
var _blot: Texture2D

func _ready() -> void:
	y_sort_enabled = true
	_blot = CityAir.blot()
	_over = Node2D.new()
	_over.z_index = 2
	_over.draw.connect(_draw_over)
	add_child(_over)
	for s in [GameState.works_changed, GameState.city_changed]:
		s.connect(refresh)
	refresh()

func refresh() -> void:
	var now := ""
	if not Town.visiting() and GameState.current == 0:
		for id in GameState.works.data["list"]:
			now += "%s%d " % [id, GameState.works.look(id)]
	if now == _shown:
		return
	_shown = now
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

## The work under a tap, or "".
func hit(viewport_point: Vector2) -> String:
	for id in _parts:
		var s: Sprite2D = _parts[id]
		var p: Vector2 = s.get_global_transform_with_canvas().affine_inverse() * viewport_point
		var size := s.texture.get_size()
		if Rect2(-size.x * 0.30, -size.y * 0.34, size.x * 0.60, size.y * 0.50).has_point(p):
			return id
	return ""
