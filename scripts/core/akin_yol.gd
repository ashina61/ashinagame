extends RefCounted
## The ways through a battlefield (scripts/core/akin.gd): a net of small cells, shut where a
## building, a house of the neighbourhood, the wall or the sea is. Soldiers go round, through the
## streets and the breaches. The houses of a town come from data/akin_yollar.json
## (tools/gorsel/sehir3d/yollar.py). Whole numbers and fixed order only: a battle played again
## must take the same ways.

const Battle := preload("res://scripts/core/battle.gd")
const FREE := 0
const SHUT := 1
const FENCE := 2
## No straight stretch of a way is longer than this many cells.
const STRIDE := 10

static var _plans := {}

var cell := 6.0
var columns := 0
var rows := 0
var _shut := PackedByteArray()
var _net := AStarGrid2D.new()
var _pieces := {}      # {number of a stretch of the wall: its cells}

func setup(field: Vector2, plan := {}, stage := 0) -> void:
	if plan.is_empty():
		columns = ceili(field.x / cell)
		rows = ceili(field.y / cell)
	else:
		columns = int(plan["columns"])
		rows = int(plan["rows"])
		cell = field.x / columns
	_shut.resize(columns * rows)
	_net.region = Rect2i(0, 0, columns, rows)
	_net.cell_size = Vector2.ONE
	_net.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_net.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_net.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_net.update()
	if not plan.is_empty():
		var bits := Marshalls.base64_to_raw(plan["stages"][clampi(stage, 0, plan["stages"].size() - 1)])
		for i in columns * rows:
			if bits[i >> 3] >> (i & 7) & 1:
				_close(i % columns, i / columns, SHUT)

static func town_plan() -> Dictionary:
	if _plans.is_empty():
		_plans = JSON.parse_string(FileAccess.get_file_as_string("res://data/akin_yollar.json"))
	return _plans

func _close(x: int, y: int, how: int) -> void:
	if x < 0 or y < 0 or x >= columns or y >= rows or _shut[y * columns + x] == SHUT:
		return
	_shut[y * columns + x] = how
	_net.set_point_solid(Vector2i(x, y))

## Harder going here: one goes round when the way round is not long.
func weigh(cell_: int, how: float) -> void:
	_net.set_point_weight_scale(Vector2i(cell_ % columns, cell_ / columns), how)

func at(p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(p.x / cell), 0, columns - 1), clampi(floori(p.y / cell), 0, rows - 1))

func spot(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * cell

func open(p: Vector2) -> bool:
	return _shut[clampi(floori(p.y / cell), 0, rows - 1) * columns + clampi(floori(p.x / cell), 0, columns - 1)] == FREE

## A building stands here; gap: how far a point lies outside its outline, wide: no further than this.
func build(middle: Vector2, wide: float, gap: Callable) -> void:
	var from := at(middle - Vector2(wide, wide))
	var to := at(middle + Vector2(wide, wide))
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if gap.call(spot(Vector2i(x, y))) <= 0.0:
				_close(x, y, SHUT)

## A stretch of the wall from a to b.
func fence(n: int, a: Vector2, b: Vector2) -> void:
	var cells: Array[Vector2i] = []
	var many := ceili(a.distance_to(b) / cell * 3.0)
	var last := Vector2i(-1, -1)
	for i in many + 1:
		var c := at(a.lerp(b, float(i) / many))
		if c == last:
			continue
		# No slipping through between two corners.
		for q in [c, Vector2i(c.x, last.y)] if last.x >= 0 else [c]:
			if _shut[q.y * columns + q.x] != SHUT:
				_close(q.x, q.y, FENCE)
				cells.append(q)
		last = c
	_pieces[n] = cells

## Corners nobody can get to, even with the whole wall down, are shut too.
func close_pockets(from: Vector2) -> void:
	var seen := PackedByteArray()
	seen.resize(columns * rows)
	var c := at(nearest(from))
	var line := PackedInt32Array([c.y * columns + c.x])
	seen[line[0]] = 1
	var i := 0
	while i < line.size():
		var n := line[i]
		i += 1
		var x := n % columns
		for q in [n - 1 if x > 0 else -1, n + 1 if x < columns - 1 else -1, n - columns, n + columns]:
			if q >= 0 and q < seen.size() and seen[q] == 0 and _shut[q] != SHUT:
				seen[q] = 1
				line.append(q)
	for n in seen.size():
		if seen[n] == 0 and _shut[n] == FREE:
			_close(n % columns, n / columns, SHUT)

func breach(n: int) -> void:
	for c in _pieces.get(n, []):
		if _shut[c.y * columns + c.x] == FENCE:
			_shut[c.y * columns + c.x] = FREE
			_net.set_point_solid(c, false)

## The first free cell from p in this direction, or the nearest one.
func way_out(p: Vector2, way: Vector2) -> Vector2:
	var go := way.normalized() * cell * 0.5
	var q := p
	for i in 60:
		if open(q):
			return q
		q += go
	return nearest(p)

func nearest(p: Vector2) -> Vector2:
	if open(p):
		return p
	var c := at(p)
	for r in range(1, 40):
		var best := Vector2i(-1, -1)
		var least := 1 << 30
		for y in range(maxi(0, c.y - r), mini(rows, c.y + r + 1)):
			for x in range(maxi(0, c.x - r), mini(columns, c.x + r + 1)):
				if maxi(absi(x - c.x), absi(y - c.y)) == r and _shut[y * columns + x] == FREE:
					var d := (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y)
					if d < least:
						least = d
						best = Vector2i(x, y)
		if best.x >= 0:
			return spot(best)
	return p

func clear(a: Vector2, b: Vector2) -> bool:
	var many := ceili(a.distance_to(b) / cell * 2.5)
	for i in range(many, -1, -1):
		if not open(a.lerp(b, float(i) / maxi(1, many))):
			return false
	return true

## The way from here to there, or as near as one can get.
func find(from: Vector2, to: Vector2) -> PackedVector2Array:
	var cells := _net.get_id_path(at(nearest(from)), at(to), true)
	var out := PackedVector2Array()
	if cells.is_empty():
		return out
	# Straight on for as long as nothing stands between, then the next corner.
	var here := from
	var i := 0
	while i < cells.size() - 1:
		var next := i + 1
		while next < cells.size() - 1 and next - i < STRIDE and clear(here, spot(cells[next + 1])):
			next += 1
		i = next
		here = spot(cells[i])
		out.append(here)
	if cells[-1] == at(to):
		out.append(to)
	return out
