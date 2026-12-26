extends Node2D
## The enemy in the city: when a governor occupies it his army camps on the palace
## square and the quay, squads march through the streets and guns stand at the
## gates; when he shuts the port his galleys lie across the harbour mouth on a
## boom of barrels and send the merchants away. Purely visual; the state comes
## from GameState.siege. Painted red cloth takes his colour (sancak.gd).

const Town := preload("res://scripts/town_view.gd")
const Siege := preload("res://scripts/core/siege.gd")
const Sancak := preload("res://scripts/sancak.gd")
const CityAir := preload("res://scripts/city_air.gd")
const Growth := preload("res://scripts/city_growth.gd")
const Life := preload("res://scripts/city_life.gd")
const MEN := preload("res://assets/map/kusatma/asker.webp")
const WARSHIP := preload("res://assets/map/dunya/gemi_savas.webp")
const MERCHANT := preload("res://assets/map/dunya/gemi.webp")
const CELL := Vector2(128, 168)
const MAN := 0.215
const MARCH := 0      # two steps
const GUARD := 2
const CHEER := 3
const DRUM := 4       # two beats
const CAPTAIN := 6
const BEARER := 7
## [picture, place, width]; the foot of each stands at (0.5, 0.727) of its picture.
const CAMP := [
	["otag", Vector2(-204, -84), 158.0], ["cadir", Vector2(-286, -148), 84.0],
	["kazan", Vector2(-196, -38), 44.0], ["sandik", Vector2(-148, -122), 62.0], ["top", Vector2(-32, 2), 62.0],
	["cadir", Vector2(-232, 896), 84.0], ["cadir", Vector2(196, 900), 84.0], ["kazan", Vector2(-172, 916), 44.0], ["sandik", Vector2(246, 914), 62.0],
	["top", Vector2(-128, 962), 66.0], ["top", Vector2(118, 962), 66.0],
]
## Men on guard: palace gate, harbour gate, tents.
const POSTS := [Vector2(-118, -112), Vector2(-66, -88), Vector2(-46, 806), Vector2(46, 806), Vector2(-168, -58), Vector2(-238, -52), Vector2(-206, 922), Vector2(222, 926)]
const FLEET := [Vector2(-10, 1238), Vector2(-250, 1190), Vector2(238, 1194), Vector2(-478, 1244), Vector2(452, 1226), Vector2(-706, 1236), Vector2(-920, 1200)]
const SHIP_WIDTH := 176.0

var _time := 0.0
var _town := ""
var _port := ""
var _size := 0
var _squads: Array = []
var _rows: Array[Sprite2D] = []
var _drummers: Array[Sprite2D] = []
var _bearers: Array[Sprite2D] = []
var _ships: Array[Sprite2D] = []
var _fires: Array[Vector2] = []
var _tents: Array[Vector2] = []
var _parts: Array[Node] = []
var _streets: Array = []
var _over: Node2D
var _blot: Texture2D

func _ready() -> void:
	y_sort_enabled = true
	_blot = CityAir.blot()
	_over = Node2D.new()
	_over.z_index = 2
	_over.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_over.draw.connect(_draw_over)
	add_child(_over)
	for raw in GameData.city_life.get("streets", []):
		var line := PackedVector2Array()
		for p in raw:
			line.append(Vector2(p[0], p[1]))
		if line.size() >= 2 and Life._length(line) > 260.0:
			_streets.append(line)
	GameState.siege_changed.connect(refresh)
	GameState.city_changed.connect(refresh)
	refresh()

## Builds the scene anew when the holder or his strength has changed.
func refresh() -> void:
	var town: String = Town.holder(Siege.TOWN)
	var port: String = Town.holder(Siege.PORT)
	var size: int = GameState.Battle.count(Town.force(Siege.TOWN)) + 1000 * GameState.Battle.count(Town.force(Siege.PORT))
	if town == _town and port == _port and size == _size:
		return
	var fresh: bool = not Town.visiting() and (town != "" and _town == "") or (port != "" and _port == "")
	_town = town
	_port = port
	_size = size
	for n in _parts:
		n.queue_free()
	for list in [_parts, _squads, _rows, _drummers, _bearers, _ships, _fires, _tents]:
		list.clear()
	if town != "":
		_camp(GameState.Battle.count(Town.force(Siege.TOWN)))
	if port != "":
		_blockade(GameState.Battle.count(Town.force(Siege.PORT)))
	set_process(town != "" or port != "")
	if fresh:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 1.0)
	queue_redraw()
	_over.queue_redraw()

func _picture(tex: Texture2D, at: Vector2, width: float, foot: Vector2, owner := _town) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.centered = false
	s.offset = -foot * tex.get_size()
	s.scale = Vector2.ONE * width / tex.get_width()
	s.position = at
	s.material = Sancak.army(owner)
	add_child(s)
	_parts.append(s)
	return s

func _man(frame: int, at: Vector2, left := false) -> Sprite2D:
	var s := _picture(MEN, at, MEN.get_width() * MAN, Vector2.ZERO)
	s.region_enabled = true
	s.region_rect = Rect2(Vector2(frame * CELL.x, 0), CELL)
	s.offset = Vector2(-CELL.x * 0.5, -CELL.y + 6.0)
	s.flip_h = left
	return s

static func _pose(s: Sprite2D, frame: int) -> void:
	s.region_rect.position.x = frame * CELL.x

func _camp(men: int) -> void:
	for c in CAMP:
		var s := _picture(load("res://assets/map/kusatma/%s.webp" % c[0]), c[1], c[2], Vector2(0.5, 0.727))
		if not c[0] in ["otag", "cadir"]:
			s.material = null
		if c[0] == "kazan":
			_fires.append(c[1])
		elif c[0] in ["otag", "cadir"]:
			_tents.append(c[1] - Vector2(0, 80.0 if c[0] == "otag" else 43.0))
	for i in POSTS.size():
		_man(GUARD, POSTS[i], i % 2 == 1)
	# The company drawn up before the palace, its captain and drums in front.
	var along := Vector2(0.88, 0.47)
	var back := Vector2(-0.88, 0.47)
	var first := Vector2(-126, -74)
	var ranks := clampi(1 + men / 30, 2, 3)
	for r in ranks:
		for i in 6:
			_rows.append(_man(GUARD if (i + r) % 3 else CHEER, first + along * (i * 19.0) + back * (10.0 + r * 16.0)))
			_rows[-1].set_meta("beat", i * 0.7 + r * 1.9)
	_man(CAPTAIN, first + along * 42.0 - back * 10.0)
	for i in 2:
		_drummers.append(_man(DRUM, first + along * (-20.0 - i * 15.0) + back * 10.0))
	_bearers.append(_man(BEARER, first + along * 20.0 - back * 6.0))
	_bearers.append(_man(BEARER, first + along * 66.0 - back * 6.0))
	# Squads in the streets, a sancak at the head of each.
	Growth.behind_cloth.set_shader_parameter("cloth", GameState.banner_of(_town)["color"])
	var count := mini(_streets.size(), clampi(4 + men / 25, 4, 9))
	for k in count:
		var line: PackedVector2Array = _streets[k * _streets.size() / count]
		var squad := {"line": line, "length": Life._length(line), "d": 60.0 + k * 53.0, "dir": 1.0 if k % 2 else -1.0, "men": []}
		for i in 7:
			squad["men"].append(_man(BEARER if i == 0 else MARCH, line[0]))
			squad["men"][-1].material = Growth.behind_cloth
		_squads.append(squad)

func _blockade(ships: int) -> void:
	for i in clampi(3 + ships / 2, 3, FLEET.size()):
		var s := _picture(WARSHIP, FLEET[i], SHIP_WIDTH, Vector2(0.5, 0.86), _port)
		s.flip_h = i % 2 == 1
		_ships.append(s)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if Engine.get_process_frames() % 60 == 0:
		refresh()   # his time may be up
	for q in _squads:
		_march(q, delta)
	for i in _drummers.size():
		_pose(_drummers[i], DRUM + int(_time * 3.2 + i * 0.5) % 2)
	for s in _rows:
		# Now and then a rank shakes its spears.
		var roar := sin(_time * 0.55 + s.get_meta("beat") * 0.12) > 0.55
		s.offset.y = -CELL.y + 6.0 - (absf(sin(_time * 5.0 + s.get_meta("beat"))) * 12.0 if roar else 0.0)
	for i in _ships.size():
		_ships[i].position = FLEET[i] + Vector2(sin(_time * 0.21 + i * 2.0) * 7.0, sin(_time * 1.1 + i * 1.7) * 2.6)
		_ships[i].rotation = sin(_time * 0.9 + i * 1.3) * 0.022
	queue_redraw()
	_over.queue_redraw()

func _march(q: Dictionary, delta: float) -> void:
	q["d"] += 15.0 * q["dir"] * delta
	if q["d"] < 50.0 or q["d"] > q["length"] - 50.0:
		q["d"] = clampf(q["d"], 50.0, q["length"] - 50.0)
		q["dir"] *= -1.0
	for i in q["men"].size():
		var s: Sprite2D = q["men"][i]
		# One man with the flag, then pairs.
		var file: int = 0 if i == 0 else (i + 1) / 2
		var at: Vector2 = Life._at(q["line"], q["d"] - q["dir"] * file * 13.0) + (Vector2.ZERO if i == 0 else Vector2(4.5 if i % 2 else -4.5, 2.6 if i % 2 else -2.6))
		if absf(at.x - s.position.x) > 0.01 and s.position.distance_to(at) < 30.0:
			s.flip_h = at.x < s.position.x
		s.position = at
		if i > 0:
			_pose(s, MARCH + (int(_time * 3.4) + file) % 2)
		s.offset.y = -CELL.y + 6.0 - absf(sin(_time * 5.3 + file)) * 5.0

# --- On the ground and the water ------------------------------------------------------

func _draw() -> void:
	for q in _squads:
		for s in q["men"]:
			_shadow(s.position)
	for list in [_rows, _drummers, _bearers]:
		for s in list:
			_shadow(s.position)
	if _ships.is_empty():
		return
	# The boom: a chain of barrels from ship to ship.
	var order := range(_ships.size()).map(func(i: int): return _ships[i].position)
	order.sort_custom(func(a, b): return a.x < b.x)
	for i in range(1, order.size()):
		var from: Vector2 = order[i - 1] + Vector2(46, 2)
		var to: Vector2 = order[i] + Vector2(-46, 2)
		var line := PackedVector2Array()
		for k in 9:
			var t := k / 8.0
			line.append(from.lerp(to, t) + Vector2(0, sin(t * PI) * 13.0 + sin(_time * 1.4 + k + i) * 1.5))
		draw_polyline(line, Color("2b2018b0"), 1.8, true)
		for k in range(1, 8):
			draw_circle(line[k] + Vector2(0, 2.0), 5.2, Color(1, 1, 1, 0.16), true, -1.0, true)
			draw_circle(line[k], 3.6, Color("6d4526"), true, -1.0, true)
			draw_circle(line[k] - Vector2(0.8, 1.2), 1.6, Color("a4713f"), true, -1.0, true)
	for s in _ships:
		for k in 3:
			var r := 58.0 + k * 11.0 + sin(_time * 1.3 + k * 1.1 + s.position.x) * 3.0
			draw_set_transform(s.position - Vector2(0, 2), 0.0, Vector2(1.0, 0.20))
			draw_arc(Vector2.ZERO, r, 0.15, PI - 0.15, 24, Color(1, 1, 1, 0.20 - k * 0.055), 5.0, true)
			draw_set_transform(Vector2.ZERO)
	_turned_merchant()

func _shadow(at: Vector2) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2(2, 0), 5.5, Color(0.05, 0.08, 0.03, 0.26))
	draw_set_transform(Vector2.ZERO)

## A merchant comes up to the boom, waits, and sails back the way he came.
func _turned_merchant() -> void:
	var t := fposmod(_time / 46.0, 1.0)
	var way := smoothstep(0.0, 0.42, t) - smoothstep(0.56, 1.0, t)
	var at := Vector2(-900, 1500).lerp(Vector2(-150, 1352), way) + Vector2(0, sin(_time * 1.2) * 2.2)
	var home := t > 0.49
	var moving := t < 0.40 or t > 0.58
	if moving:
		for k in range(1, 4):
			draw_circle(at + Vector2((1.0 if home else -1.0) * (24.0 + k * 10.0), 3.0), 5.0 - k, Color(1, 1, 1, 0.30 - k * 0.07), true, -1.0, true)
	var size := Vector2(96.0, 96.0 * MERCHANT.get_height() / MERCHANT.get_width())
	draw_set_transform(at, 0.0, Vector2(-1.0 if home else 1.0, 1.0))
	draw_texture_rect(MERCHANT, Rect2(-size * Vector2(0.5, 0.86), size), false)
	draw_set_transform(Vector2.ZERO)

# --- Over the roofs: sancaks, camp smoke, warning shots ---------------------------------

func _puff(at: Vector2, r: float, tint: Color) -> void:
	_over.draw_texture_rect(_blot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)

func _draw_over() -> void:
	if _town != "":
		var b := GameState.banner_of(_town)
		var arma := Sancak.arma(b["emblem"])
		for i in _tents.size():
			Sancak.fly(_over, _tents[i], 30.0 if i == 0 else 18.0, 16.0 if i == 0 else 10.0, _time * 4.0 + i, b["color"], arma if i == 0 else null)
		var heads: Array = _bearers.duplicate()
		for q in _squads:
			heads.append(q["men"][0])
		for i in heads.size():
			var s: Sprite2D = heads[i]
			var side := -1.0 if s.flip_h else 1.0
			Sancak.fly(_over, s.position + Vector2(4.4 * side, -31.0 + (s.offset.y + CELL.y - 6.0) * MAN), 21.0, 12.0, _time * 5.0 + i * 1.4, b["color"], arma)
		for i in _fires.size():
			_puff(_fires[i] - Vector2(0, 5), 17.0 + 3.0 * sin(_time * 7.0 + i), Color(1.0, 0.56, 0.18, 0.40))
			for k in 4:
				var t := fposmod(_time * 0.2 + k * 0.25 + i * 0.37, 1.0)
				_puff(_fires[i] + Vector2(sin(t * 5.0 + i) * 4.0 + t * 20.0, -22.0 - t * 58.0), 5.0 + t * 13.0, Color(0.75, 0.75, 0.78, 0.42 * sin(t * PI)))
	if _port != "":
		var b := GameState.banner_of(_port)
		var arma := Sancak.arma(b["emblem"])
		for i in _ships.size():
			var s := _ships[i]
			var side := -1.0 if s.flip_h else 1.0
			Sancak.fly(_over, s.position + Vector2(-1.0 * side, -112.0).rotated(s.rotation), 38.0, 21.0, _time * 4.0 + i * 1.5, b["color"], arma)
		_shot()

## Every few seconds one of the galleys fires a warning across the water.
func _shot() -> void:
	var beat := _time / 6.0
	var t := fposmod(beat, 1.0) * 6.0
	if t > 2.4:
		return
	var s := _ships[int(beat) * 2 % _ships.size()]
	var side := -1.0 if s.flip_h else 1.0
	var muzzle := s.position + Vector2(66.0 * side, -20.0)
	if t < 0.14:
		_puff(muzzle, 20.0, Color(1.0, 0.82, 0.42, 0.9))
	for k in 5:
		_puff(muzzle + Vector2(side * (6.0 + k * 7.0) * minf(1.0, t * 2.0), -t * (5.0 + k * 2.0)), 6.0 + t * 7.0, Color(0.92, 0.92, 0.94, 0.5 * maxf(0.0, 1.0 - t / 2.4)))
	var fall := muzzle + Vector2(side * 96.0, 74.0)
	if t < 0.7:
		var u := t / 0.7
		_over.draw_circle(muzzle.lerp(fall, u) - Vector2(0, sin(u * PI) * 34.0), 2.4, Color("1c1a18"), true, -1.0, true)
	elif t < 1.7:
		var u := (t - 0.7) / 1.0
		for k in 5:
			_over.draw_line(fall + Vector2((k - 2) * 4.0, 0), fall + Vector2((k - 2) * 6.5, -sin(u * PI) * (26.0 - absf(k - 2) * 6.0)), Color(1, 1, 1, 0.75 * (1.0 - u)), 2.4, true)
