extends Node2D
## A living town: townsfolk walk the streets, şaykas bob at the piers and
## merchant ships sail past. Purely visual; paths come from data/city_layout.json.

const SKIN := [Color("e8c39e"), Color("d4a77f"), Color("b98a62"), Color("f0d0ae")]
const ROBES := [Color("7a2f2a"), Color("2f4f7a"), Color("5b6b3a"), Color("8a6a3a"), Color("6d4a6e"), Color("e2d6bb"), Color("3d5a5a")]
const HATS := [Color("b8262b"), Color("f2ecdf"), Color("f2ecdf"), Color("3b2f25")]
const MIN_WALKERS := 6
const MAX_WALKERS := 36
const PEOPLE_PER_WALKER := 12.0

var stage := 0
var _streets: Array = []     # Array of PackedVector2Array
var _lengths: Array = []     # total length per street
var _piers: Array = []
var _lane := PackedVector2Array()
var _walkers: Array = []
var _sailers: Array = []
var _time := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 1453
	var life: Dictionary = GameData.city_life
	for raw in life.get("streets", []):
		var line := PackedVector2Array()
		for p in raw:
			line.append(Vector2(p[0], p[1]))
		if line.size() >= 2:
			_streets.append(line)
			_lengths.append(_length(line))
	for p in life.get("piers", []):
		_piers.append(Vector2(p[0], p[1]))
	for p in life.get("sea_lane", []):
		_lane.append(Vector2(p[0], p[1]))
	if _lane.size() >= 2:
		for i in 2:
			_sailers.append({"t": _rng.randf(), "speed": _rng.randf_range(9.0, 14.0) / _length(_lane),
				"dir": 1.0 if i == 0 else -1.0, "offset": Vector2(0, -20.0 + i * 40.0), "sail": Color("efe6d2") if i == 0 else Color("d9c9a3")})
	GameState.city_changed.connect(_sync_walkers)
	_sync_walkers()

## Busier streets in bigger towns.
func _sync_walkers() -> void:
	if _streets.is_empty():
		return
	var want := clampi(int(GameState.population / PEOPLE_PER_WALKER), MIN_WALKERS, MAX_WALKERS)
	while _walkers.size() < want:
		_walkers.append(_new_walker())
	while _walkers.size() > want:
		_walkers.pop_back()

func _new_walker() -> Dictionary:
	var s := _rng.randi_range(0, _streets.size() - 1)
	return {
		"street": s, "d": _rng.randf() * float(_lengths[s]), "dir": 1.0 if _rng.randf() < 0.5 else -1.0,
		"speed": _rng.randf_range(9.0, 16.0), "side": _rng.randf_range(-8.0, 8.0), "phase": _rng.randf() * TAU,
		"skin": SKIN[_rng.randi_range(0, SKIN.size() - 1)], "robe": ROBES[_rng.randi_range(0, ROBES.size() - 1)],
		"hat": HATS[_rng.randi_range(0, HATS.size() - 1)], "load": _rng.randf() < 0.25, "pause": 0.0,
	}

func _process(delta: float) -> void:
	_time += delta
	if Engine.get_process_frames() % 300 == 0:
		_sync_walkers()
	for w in _walkers:
		if w["pause"] > 0.0:
			w["pause"] -= delta
			continue
		var length: float = _lengths[w["street"]]
		w["d"] += w["speed"] * w["dir"] * delta
		if w["d"] < 0.0 or w["d"] > length:
			w["d"] = clampf(w["d"], 0.0, length)
			w["dir"] *= -1.0
			w["pause"] = _rng.randf_range(0.5, 3.0)
		elif _rng.randf() < delta * 0.02:
			w["pause"] = _rng.randf_range(1.0, 4.0)   # a word with a neighbour
	for s in _sailers:
		s["t"] = fposmod(s["t"] + s["speed"] * s["dir"] * delta, 1.0)
	queue_redraw()

func _draw() -> void:
	for i in stage * 4:
		var angle := (i % 4 + 0.5) * PI / 2.0 + (0.0 if i < 4 else (0.32 if i < 8 else -0.32))
		var p := Vector2(-30, -124) + Vector2(cos(angle)*233, sin(angle)*130)
		draw_circle(p, 7, Color("557333"))
		for dx in [-4, 0, 4]:
			draw_circle(p + Vector2(dx, -3), 2, Color("f8c070") if dx == 0 else Color("bc4243"))
		if stage >= 2 and i < 4:
			draw_line(p, p - Vector2(0, 19), Color("643e28"), 2)
			draw_circle(p - Vector2(0, 19), 4, Color("ad692c"))
			draw_circle(p - Vector2(0, 19), 2.5, Color("ffe19a"))

	for p in _piers.size():
		if p < mini(GameState.ships_free(), _piers.size()):
			_draw_boat(_piers[p] + Vector2(16, 10), sin(_time * 1.6 + p) * 2.0, 1.0, Color("e2d6bb"), false)
	for s in _sailers:
		var pos: Vector2 = _at(_lane, s["t"] * _length(_lane)) + s["offset"]
		_draw_boat(pos, sin(_time * 1.2 + s["t"] * 20.0) * 2.5, s["dir"], s["sail"], true)
	var order := _walkers.duplicate()
	order.sort_custom(func(a, b): return _walker_pos(a).y < _walker_pos(b).y)
	for w in order:
		_draw_walker(w)

func _walker_pos(w: Dictionary) -> Vector2:
	var line: PackedVector2Array = _streets[w["street"]]
	var p := _at(line, w["d"])
	var ahead := _at(line, minf(w["d"] + 2.0, _lengths[w["street"]])) - _at(line, maxf(w["d"] - 2.0, 0.0))
	var side: Vector2 = ahead.normalized().orthogonal() * float(w["side"]) if ahead.length() > 0.01 else Vector2.ZERO
	return p + side * Vector2(1.0, 0.5)

func _draw_walker(w: Dictionary) -> void:
	var p := _walker_pos(w)
	var moving: bool = w["pause"] <= 0.0
	var swing := sin(_time * 9.0 + w["phase"]) * 2.2 if moving else 0.0
	var face := 1.0 if w["dir"] > 0.0 else -1.0
	draw_set_transform(p, 0.0, Vector2(face, 1.0) * 1.35)
	draw_circle(Vector2(0, 0.5), 4.2, Color(0, 0, 0, 0.18))
	draw_line(Vector2(-1.2, -4), Vector2(-1.2 + swing, 0), Color("3b2f25"), 1.6)
	draw_line(Vector2(1.2, -4), Vector2(1.2 - swing, 0), Color("3b2f25"), 1.6)
	var robe: Color = w["robe"]
	draw_colored_polygon(PackedVector2Array([Vector2(-3.2, -3.5), Vector2(3.2, -3.5), Vector2(2.4, -11), Vector2(-2.4, -11)]), robe)
	draw_line(Vector2(-2.6, -7), Vector2(2.6, -7), robe.darkened(0.3), 1.0)
	draw_circle(Vector2(0, -13.2), 2.5, w["skin"])
	var hat: Color = w["hat"]
	if hat == Color("b8262b"):
		draw_rect(Rect2(-1.9, -17.2, 3.8, 2.8), hat)
	else:
		draw_circle(Vector2(0, -15.2), 2.6, hat)
	if w["load"]:
		draw_rect(Rect2(-5.8, -12.5, 3.2, 5.0), Color("a07a50"))
	draw_set_transform(Vector2.ZERO)

func _draw_boat(p: Vector2, bob: float, dir: float, sail: Color, wake: bool) -> void:
	var f := 1.0 if dir >= 0.0 else -1.0
	if wake:
		for i in range(1, 4):
			draw_circle(p + Vector2(-f * (18.0 + i * 9.0), 3.0), 4.5 - i, Color(1, 1, 1, 0.32 - i * 0.08))
	draw_set_transform(p + Vector2(0, bob), 0.0, Vector2(f, 1.0))
	draw_colored_polygon(PackedVector2Array([Vector2(-20, 0), Vector2(22, -2), Vector2(16, 6), Vector2(-15, 6)]), Color(0, 0, 0, 0.18))
	draw_colored_polygon(PackedVector2Array([Vector2(-20, -6), Vector2(24, -8), Vector2(16, 3), Vector2(-15, 3)]), Color("7a5332"))
	draw_line(Vector2(-19, -6), Vector2(23, -8), Color("a7794c"), 2.0)
	draw_line(Vector2(0, -7), Vector2(0, -40), Color("4a3626"), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(2, -38), Vector2(17, -14), Vector2(2, -12)]), sail)
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -36), Vector2(-2, -12), Vector2(-15, -13)]), sail.darkened(0.12))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -40), Vector2(9, -38), Vector2(0, -36)]), Color("b8262b"))
	draw_set_transform(Vector2.ZERO)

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
