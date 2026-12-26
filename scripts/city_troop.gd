extends Node2D
## The garrison on its rounds: a file of janissaries, and from a grown Kışla on horsemen, go
## through the streets from one end to the other and then turn up in another street. While the
## town is occupied they stay in. Purely visual; the pictures are assets/map/halk/kol.webp
## (tools/gorsel/sehir3d/kol.py), the streets those of data/city_layout.json.

const Town := preload("res://scripts/town_view.gd")
const Sight := preload("res://scripts/sight.gd")
const Life := preload("res://scripts/city_life.gd")
const Growth := preload("res://scripts/city_growth.gd")
const SHEET := preload("res://assets/map/halk/kol.webp")
const CELL := Vector2(176, 168)
const FOOT := 20.0
const STEPS := 6
const SIZE := 0.17
## Row on the sheet, how many men at first and at most, levels of the Kışla to one more man, the
## Kışla it takes, room between two men, pace, length of a stride.
const KINDS := [
	{"row": 0, "least": 4, "most": 8, "per": 4, "from": 1, "gap": 15.0, "pace": 17.0, "stride": 13.0},
	{"row": 1, "least": 2, "most": 4, "per": 6, "from": 7, "gap": 30.0, "pace": 34.0, "stride": 26.0},
]
## Streets shorter than this are not worth the march.
const LONG := 420.0

var files: Array = []      # {"kind", "line", "length", "d", "men": [Sprite2D], "wait"}
var _streets: Array = []
var _time := 0.0
var _part := 0.0
var _state := ""
var _shade: Node2D
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	y_sort_enabled = true
	_rng.seed = 1361
	_shade = Node2D.new()
	_shade.z_index = -1
	_shade.material = Growth.behind_flat
	_shade.draw.connect(_draw_shadows)
	add_child(_shade)
	for raw in GameData.city_life.get("streets", []):
		var line := PackedVector2Array()
		for p in raw:
			line.append(Vector2(p[0], p[1]))
		if _length(line) >= LONG:
			_streets.append(line)
	GameState.city_changed.connect(refresh)
	GameState.plot_changed.connect(func(_plot: String): refresh())
	GameState.siege_changed.connect(refresh)
	refresh()

func refresh() -> void:
	var barracks: int = Town.building_level("kisla")
	var now_ := "%s %d %s" % [Town.key(), barracks, Town.occupied()]
	if now_ == _state or _streets.is_empty():
		return
	_state = now_
	for f in files:
		for m in f["men"]:
			m.queue_free()
	files.clear()
	if Town.occupied():
		return
	for kind in KINDS:
		if barracks < int(kind["from"]):
			continue
		var file := {"kind": kind, "men": [], "wait": 0.0}
		for i in mini(int(kind["most"]), int(kind["least"]) + (barracks - int(kind["from"])) / int(kind["per"])):
			var s := Sprite2D.new()
			s.texture = SHEET
			s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			s.region_enabled = true
			s.region_rect = Rect2(Vector2(0, int(kind["row"])) * CELL, CELL)
			s.centered = false
			s.offset = Vector2(-CELL.x * 0.5, FOOT - CELL.y)
			s.scale = Vector2.ONE * SIZE
			s.material = Growth.behind
			add_child(s)
			file["men"].append(s)
		_send(file)
		file["d"] = _rng.randf() * float(file["length"])
		files.append(file)
		_march(file, 0.0)

## Off through another street, from either end.
func _send(file: Dictionary) -> void:
	var line: PackedVector2Array = _streets[_rng.randi_range(0, _streets.size() - 1)].duplicate()
	if _rng.randf() < 0.5:
		line.reverse()
	file["line"] = line
	file["length"] = _length(line)
	file["d"] = 0.0

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_part += delta
	if _part < Sight.STEP or Sight.covered:
		return
	for f in files:
		_march(f, _part)
	_part = 0.0
	_shade.queue_redraw()

func _march(file: Dictionary, delta: float) -> void:
	var kind: Dictionary = file["kind"]
	var men: Array = file["men"]
	if file["wait"] > 0.0:
		file["wait"] -= delta
		return
	file["d"] += float(kind["pace"]) * delta
	var gap := float(kind["gap"])
	if file["d"] > float(file["length"]) + gap * men.size():
		_send(file)
		file["wait"] = _rng.randf_range(2.0, 7.0)
	for i in men.size():
		var s: Sprite2D = men[i]
		# Two and two, the second half a step behind.
		var d: float = file["d"] - floorf(i / 2.0) * gap - (i % 2) * gap * 0.22
		var end: float = minf(d, float(file["length"]) - d)
		s.visible = end > 0.0
		if not s.visible:
			continue
		s.modulate.a = clampf(end / 22.0, 0.0, 1.0)   # out of a gate, into a gate
		var at := _at(file["line"], d)
		var way := _at(file["line"], d + 4.0) - _at(file["line"], d - 4.0)
		var side := way.normalized().orthogonal() * Vector2(1.0, 0.6) * (4.6 if i % 2 else -4.6)
		s.position = at + side
		if absf(way.x) > 0.4:
			s.flip_h = way.x < 0.0
		var step := int(fposmod(file["d"] / float(kind["stride"]) + (i % 2) * 0.08, 1.0) * STEPS)
		s.region_rect.position.x = (step + (STEPS if way.y < -absf(way.x) * 0.25 else 0)) * CELL.x

func _draw_shadows() -> void:
	var view := Sight.view(self).grow(40.0)
	for f in files:
		var r := 5.0 if int(f["kind"]["row"]) == 0 else 11.0
		for m in f["men"]:
			if m.visible and view.has_point(m.position):
				Life.shade(_shade, m.position, r, m.modulate.a)

static func _length(line: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, line.size()):
		total += line[i - 1].distance_to(line[i])
	return total

static func _at(line: PackedVector2Array, d: float) -> Vector2:
	for i in range(1, line.size()):
		var seg := line[i - 1].distance_to(line[i])
		if d <= seg or i == line.size() - 1:
			return line[i - 1].lerp(line[i], clampf(d / maxf(seg, 0.001), 0.0, 1.0))
		d -= seg
	return line[0]
