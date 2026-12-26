extends Node2D
## A living town: townsfolk walk the streets between the buildings, crowds
## gather before the Divan when the city is badly ruled, şaykas bob at the
## piers and merchant ships sail past. Purely visual; paths come from
## data/city_layout.json. The people are children sorted by depth with the
## buildings; boats and shadows are drawn under them. Janissaries walk the
## finished stretches of the town wall. While the city is occupied most people
## stay at home and the enemy's men keep the wall (scripts/city_siege.gd).

const Town := preload("res://scripts/town_view.gd")
## A quiet town has just risen; `why` is "yolsuzluk" or "huzur".
signal gathered(why: String)

const SHIP := preload("res://assets/map/dunya/gemi.webp")
const FOLK := preload("res://assets/map/halk/halk.webp")
const CROWD := preload("res://assets/map/halk/eylem.webp")
const GUARDS := preload("res://assets/map/halk/asker.webp")
const ENEMIES := preload("res://assets/map/kusatma/asker.webp")
const ENEMY_CELL := Vector2(128, 168)
const Sancak := preload("res://scripts/sancak.gd")
const GUARD_CELL := Vector2(112, 144)
const FOLK_CELL := Vector2(112, 128)
const FOLK_COUNT := 15
## Every row of the sheet is one of them, six moments of a walk.
const STEPS := 6
const CROWD_CELL := Vector2(128, 150)
const CROWD_COUNT := 8
const DONKEY := 11
const CHILDREN := [6, 10]
const MIN_WALKERS := 12
const MAX_WALKERS := 80
const PEOPLE_PER_WALKER := 6.0
const WALKER_SCALE := 0.21   # an adult is some 21 units tall: as high as a door
const GUARD_SCALE := 0.19
const CityWall := preload("res://scripts/city_wall.gd")
const MAX_CROWD := 30
const SHOUTS := {
	"yolsuzluk": ["Adalet isteriz!", "Rüşvete hayır!", "Kadı nerede?", "Hakkımızı yediler!"],
	"huzur": ["Bu vergi çok!", "Ekmek isteriz!", "Kahve bile yok!", "Sesimizi duyun!"],
	"isyan": ["Askerini çek!", "Bu haraç yeter!", "Şehrimiz bizim!", "Valiyi istemeyiz!"],
}

var stage := 0
## The people standing before the Divan (0 = a quiet town) and why.
var crowd: Array[Sprite2D] = []
var cause := ""
const Works := preload("res://scripts/city_works.gd")
const Akin := preload("res://scripts/core/akin.gd")
const Sight := preload("res://scripts/sight.gd")
const Growth := preload("res://scripts/city_growth.gd")
## Where a big tent of a feast hides people (scripts/city_ornament.gd).
var behind := PackedVector2Array()
var _posts := PackedVector2Array()   # the guard posts in the streets: people walk round them
var _streets: Array = []     # Array of PackedVector2Array
var _lengths: Array = []     # total length per street
var _piers: Array = []
var _lane := PackedVector2Array()
var _walkers: Array = []
var _sailers: Array = []
## The part of the town on the screen.
var _seen := Rect2()
var _time := 0.0
var _harbour := Rect2()
## A soft round spot: every shadow is the same picture, so all of them are drawn at one stroke.
static var _spot := _dark()
var _guards: Array = []
var _enemy := false
var _watch := ""
var _next_shout := 2.0
var _shout: Label
var _shade: Node2D
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	y_sort_enabled = true
	_rng.seed = 1453
	_shade = Node2D.new()
	_shade.z_index = -1   # on the ground, under every building
	_shade.material = Growth.behind_flat
	_shade.draw.connect(_draw_shadows)
	add_child(_shade)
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
	for p in _piers + Array(_lane):
		_harbour = Rect2(p, Vector2.ZERO) if _harbour.size == Vector2.ZERO and _harbour.position == Vector2.ZERO else _harbour.expand(p)
	_harbour = _harbour.grow(90.0)
	_shade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if _lane.size() >= 2:
		for i in 2:
			_sailers.append({"t": _rng.randf(), "speed": _rng.randf_range(9.0, 14.0) / _length(_lane),
				"dir": 1.0 if i == 0 else -1.0, "offset": Vector2(0, -20.0 + i * 40.0), "sail": Color("efe6d2") if i == 0 else Color("d9c9a3")})
	_shout = Label.new()
	_shout.add_theme_font_override("font", preload("res://scripts/ui/ui_theme.gd").bold_font())
	_shout.add_theme_font_size_override("font_size", 34)
	_shout.add_theme_color_override("font_color", Color("3b2412"))
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("fffaf0")
	paper.border_color = Color("8a2f22")
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(16)
	paper.content_margin_left = 16
	paper.content_margin_right = 16
	paper.content_margin_top = 4
	paper.content_margin_bottom = 6
	_shout.add_theme_stylebox_override("normal", paper)
	_shout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shout.z_index = 3
	_shout.hide()
	add_child(_shout)
	GameState.city_changed.connect(refresh)
	GameState.plot_changed.connect(func(_plot: String): _sync_guards())
	GameState.siege_changed.connect(refresh)
	GameState.towers_changed.connect(refresh)
	refresh()

func refresh() -> void:
	_posts.clear()
	for w in Town.posts():
		_posts.append(Vector2(w[1], w[2]))
	_sync_walkers()
	_sync_guards()
	_sync_crowd()

# --- Townsfolk ---------------------------------------------------------------------------

## Busier streets in bigger towns.
func _sync_walkers() -> void:
	if _streets.is_empty():
		return
	var want := clampi(int(Town.population() / PEOPLE_PER_WALKER), MIN_WALKERS, MAX_WALKERS)
	if Town.occupied():
		want = maxi(4, want / 3)
	while _walkers.size() < want:
		_walkers.append(_new_walker())
	while _walkers.size() > want:
		_walkers.pop_back()["node"].queue_free()

func _person(sheet: Texture2D, cell: Vector2, index: int, columns: int, size: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = sheet
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.region_enabled = true
	s.region_rect = Rect2(Vector2(index % columns, index / columns) * cell, cell)
	s.centered = false
	s.offset = Vector2(-cell.x * 0.5, -cell.y + 4.0)
	s.scale = Vector2.ONE * size
	add_child(s)
	return s

func _new_walker() -> Dictionary:
	var s := _rng.randi_range(0, _streets.size() - 1)
	var who := _rng.randi_range(0, FOLK_COUNT - 1)
	var pace := _rng.randf_range(10.0, 17.0) * (1.6 if who in CHILDREN else 1.0)
	var node := _person(FOLK, FOLK_CELL, who * STEPS, STEPS, WALKER_SCALE)
	node.material = Growth.behind
	return {
		"node": node, "donkey": who == DONKEY,
		"street": s, "d": _rng.randf() * float(_lengths[s]), "dir": 1.0 if _rng.randf() < 0.5 else -1.0,
		"speed": pace, "side": _rng.randf_range(-5.0, 5.0), "phase": _rng.randf(), "pause": 0.0, "child": who in CHILDREN,
	}

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if Engine.get_process_frames() % 120 == 0:
		refresh()
	_seen = Sight.view(self).grow(120.0)
	var turn := Engine.get_process_frames() % 2
	for i in _walkers.size():
		_walk(_walkers[i], delta, i % 2 == turn)
	for g in _guards:
		if turn == 0:
			_patrol(g, delta * 2.0)
	for s in _sailers:
		s["t"] = fposmod(s["t"] + s["speed"] * s["dir"] * delta, 1.0)
	_stir_crowd(delta)
	if turn == 0:
		if _seen.intersects(_harbour):
			queue_redraw()
		_shade.queue_redraw()

## Half the people step in this frame, half in the next; whoever is out of sight takes one long
## step every tenth frame.
func _walk(w: Dictionary, delta: float, his_turn := true) -> void:
	if not his_turn:
		w["owed"] = w.get("owed", 0.0) + delta
		return
	delta += w.get("owed", 0.0)
	w["owed"] = 0.0
	var node: Sprite2D = w["node"]
	node.visible = behind.is_empty() or not Geometry2D.is_point_in_polygon(node.position, behind)
	if node.position != Vector2.ZERO and not _seen.has_point(node.position):
		w["owed"] = w.get("owed", 0.0) + delta
		if (Engine.get_process_frames() / 2 + node.get_index()) % 5 != 0:
			return
		delta = w["owed"]
	w["owed"] = 0.0
	if w["pause"] > 0.0:
		w["pause"] -= delta
		stride(node, 0.0)   # both feet on the ground
		node.position = _walker_pos(w)
		return
	var length: float = _lengths[w["street"]]
	w["d"] += w["speed"] * w["dir"] * delta
	if w["d"] < 0.0 or w["d"] > length:
		w["d"] = clampf(w["d"], 0.0, length)
		w["dir"] *= -1.0
		w["pause"] = _rng.randf_range(0.5, 3.0)
	elif _rng.randf() < delta * 0.02:
		w["pause"] = _rng.randf_range(1.0, 4.0)   # a word with a neighbour
	var before := node.position
	var at := _walker_pos(w)
	if absf(at.x - before.x) > 0.02 and before != Vector2.ZERO:
		node.flip_h = at.x < before.x
	stride(node, _time * w["speed"] / (20.0 if w["donkey"] else (9.0 if w["child"] else 13.0)) + w["phase"])
	node.position = at

## The picture for this moment of the walk; at: strides taken.
static func stride(node: Sprite2D, at: float) -> void:
	node.region_rect.position.x = int(fposmod(at, 1.0) * STEPS) * node.region_rect.size.x

func _walker_pos(w: Dictionary) -> Vector2:
	var line: PackedVector2Array = _streets[w["street"]]
	var p := _at(line, w["d"])
	var ahead := _at(line, minf(w["d"] + 2.0, _lengths[w["street"]])) - _at(line, maxf(w["d"] - 2.0, 0.0))
	var side: Vector2 = ahead.normalized().orthogonal() * float(w["side"]) if ahead.length() > 0.01 else Vector2.ZERO
	return Works.round_works(p + side * Vector2(1.0, 0.5), _posts)

# --- The watch on the wall ---------------------------------------------------------------

## One janissary for every stretch of a wall high enough to have a walk; the
## full height has them all, the battlements before it every second one.
func _sync_guards() -> void:
	var look: int = CityWall.look_of(Town.building_level("surlar"))
	var beats: Array = GameData.city_life.get("patrols", []) if look >= 2 else []
	if look == 2:
		beats = range(0, beats.size(), 2).map(func(i: int): return beats[i])
	var lower := Vector2(0, 0.0 if look == 3 else CityWall.LOWER_WALK)
	var enemy: bool = Town.occupied()
	var sign_of := "%d %s %s" % [look, Town.holder("held"), Town.key()]
	if sign_of == _watch:
		return
	_watch = sign_of
	_enemy = enemy
	for g in _guards:
		g["node"].queue_free()
	_guards.clear()
	for i in beats.size():
		var line := PackedVector2Array()
		for p in beats[i].slice(1):
			line.append(Vector2(p[0], p[1]) + lower)
		_guards.append({"node": _keeper(), "line": line, "length": _length(line),
			"d": _length(line) * fposmod(i * 0.37, 1.0), "dir": 1.0 if i % 2 == 0 else -1.0, "pause": 0.0})

## Our janissary, or the occupier's spearman in his colours.
func _keeper() -> Sprite2D:
	if not _enemy:
		return _person(GUARDS, GUARD_CELL, 0, 4, GUARD_SCALE)
	var s := _person(ENEMIES, ENEMY_CELL, 0, 8, GUARD_SCALE * 1.07)
	s.material = Sancak.army(Town.holder("held"))
	return s

## Up and down the walk; at each end he grounds his musket and looks out.
func _patrol(g: Dictionary, delta: float) -> void:
	var node: Sprite2D = g["node"]
	var frame := 2
	if g["pause"] > 0.0:
		g["pause"] -= delta
	else:
		g["d"] += 9.0 * g["dir"] * delta
		if g["d"] < 0.0 or g["d"] > g["length"]:
			g["d"] = clampf(g["d"], 0.0, g["length"])
			g["dir"] *= -1.0
			g["pause"] = _rng.randf_range(2.0, 6.0)
		frame = int(_time * 2.6 + g["length"]) % 2
	node.region_rect.position.x = frame * node.region_rect.size.x
	var at := _at(g["line"], g["d"])
	if frame < 2 and absf(at.x - node.position.x) > 0.001:
		node.flip_h = at.x < node.position.x
	node.position = at

# --- The angry crowd ------------------------------------------------------------------------

## 0..1: how badly the city is ruled. Bribery counts first, then an unhappy people.
static func unrest() -> float:
	return Town.anger()

func _sync_crowd() -> void:
	var bad := unrest()
	cause = "isyan" if Town.visiting() else "yolsuzluk" if GameState.corruption() > 0.0 else "huzur"
	var want := 0 if bad < 0.04 else clampi(6 + int(bad * 32.0), 8, MAX_CROWD)
	if crowd.size() == want:
		return
	var before := crowd.size()
	for s in crowd:
		s.queue_free()
	crowd.clear()
	var plot := GameData.plot(Town.plot_with("divan"))
	if want == 0 or plot.is_empty():
		_shout.hide()
		return
	var centre: Vector2 = plot["pos"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Rows on the square, along the front of the palace and facing its gate.
	for i in want:
		var row := i / 10
		var in_row := mini(10, want - row * 10)
		var t := ((i % 10) + 0.5) / in_row - 0.5
		var s := _person(CROWD, CROWD_CELL, (i * 3 + row) % CROWD_COUNT, CROWD_COUNT, WALKER_SCALE)
		var gate := centre + Vector2(-94, 14)
		s.position = gate + Vector2(0.916, 0.401) * t * (170.0 + row * 24.0) + Vector2(-0.86, 0.5) * (30.0 + row * 17.0 + absf(t) * 14.0) \
			+ Vector2(rng.randf_range(-4, 4), rng.randf_range(-3, 3))
		s.flip_h = s.position.x > gate.x
		s.set_meta("home", s.position)
		s.set_meta("beat", rng.randf_range(0.0, TAU))
		s.modulate.a = 0.0
		create_tween().tween_property(s, "modulate:a", 1.0, 0.8)
		crowd.append(s)
	if before == 0 and not Town.visiting():
		gathered.emit(cause)

func _stir_crowd(delta: float) -> void:
	if crowd.is_empty():
		return
	for s in crowd:
		var beat: float = _time * 5.2 + s.get_meta("beat") * 0.35
		s.offset.y = -CROWD_CELL.y + 4.0 - maxf(0.0, sin(beat)) * 16.0
		s.rotation = sin(beat * 0.5) * 0.06
	_next_shout -= delta
	if _next_shout <= 0.0:
		if _shout.visible:
			_shout.hide()
			_next_shout = _rng.randf_range(0.8, 2.0)
		else:
			var who: Sprite2D = crowd[_rng.randi_range(0, mini(9, crowd.size() - 1))]
			var words: Array = SHOUTS[cause]
			_shout.text = words[_rng.randi_range(0, words.size() - 1)]
			_shout.reset_size()
			var k := clampf(0.6 / maxf(get_global_transform_with_canvas().get_scale().x, 0.1), 0.45, 1.5)
			_shout.scale = Vector2.ONE * k
			_shout.position = who.get_meta("home") + Vector2(-_shout.size.x * 0.5 * k, -36.0 - _shout.size.y * k)
			_shout.show()
			_next_shout = 2.6

# --- Under everyone's feet ----------------------------------------------------------------------

func _draw() -> void:
	for p in _piers.size():
		if p < mini(Town.ships(), _piers.size()):
			_draw_boat(_piers[p] + Vector2(16, 10), sin(_time * 1.6 + p) * 2.0, 1.0, Color("e2d6bb"), false)
	for s in _sailers:
		if Town.port_shut():
			break   # no merchant comes near
		var pos: Vector2 = _at(_lane, s["t"] * _length(_lane)) + s["offset"]
		_draw_boat(pos, sin(_time * 1.2 + s["t"] * 20.0) * 2.5, s["dir"], s["sail"], true)

func _draw_shadows() -> void:
	for w in _walkers:
		_shadow(w["node"].position, 9.0 if w["donkey"] else 5.0)
	for g in _guards:
		_shadow(g["node"].position, 5.0)
	for s in crowd:
		_shadow(s.position, 5.5)

func _shadow(at: Vector2, r: float) -> void:
	if not _seen.has_point(at):
		return
	shade(_shade, at, r)

## The shadow of one who stands here.
static func shade(on: CanvasItem, at: Vector2, r: float, much := 1.0) -> void:
	var half := Vector2(r, r * 0.45) * 1.12
	on.draw_texture_rect(_spot, Rect2(at + Vector2(2, 0) - half, half * 2.0), false, Color(0.05, 0.08, 0.03, 0.27 * much))

static func _dark() -> GradientTexture2D:
	var out := GradientTexture2D.new()
	out.width = 32
	out.height = 32
	out.fill = GradientTexture2D.FILL_RADIAL
	out.fill_from = Vector2(0.5, 0.5)
	out.fill_to = Vector2(0.5, 0.0)
	out.gradient = Gradient.new()
	out.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	out.gradient.offsets = PackedFloat32Array([0.0, 0.72, 1.0])
	return out

func _draw_boat(p: Vector2, bob: float, dir: float, sail: Color, wake: bool) -> void:
	var f := 1.0 if dir >= 0.0 else -1.0
	if wake:
		for i in range(1, 4):
			draw_circle(p + Vector2(-f * (18.0 + i * 9.0), 3.0), 4.5 - i, Color(1, 1, 1, 0.32 - i * 0.08))
	var size := Vector2(86.0, 86.0 * SHIP.get_height() / SHIP.get_width()) * (1.0 if wake else 0.8)
	draw_set_transform(p + Vector2(0, bob), 0.0, Vector2(f, 1.0))
	draw_texture_rect(SHIP, Rect2(-size * Vector2(0.5, 0.86), size), false, sail.lerp(Color.WHITE, 0.6))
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
