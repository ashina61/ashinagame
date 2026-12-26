extends Node2D
## What lives on a stronghold of the sea (the Taht, a hisar, a karakol): the sancaks of its lord on
## the towers, squads at drill before the gate, a patrol on the landing road, gunners at the
## batteries and galleys that sail round the island. The painted island has bare poles; where they
## and the rest stand is in data/adalar_can.json, written with the pictures (tools/gorsel/sehir3d).

const Bunting := preload("res://scripts/bunting.gd")
const Sancak := preload("res://scripts/sancak.gd")
const CityAir := preload("res://scripts/city_air.gd")
const SHEET := preload("res://assets/map/dunya/nobet.webp")
const MAN := Vector2(88, 84)
const SHIP := Vector2(224, 176)
const WALK := 6
const STAND := 6
const WAYS := [0.0, 30.0, 60.0, 90.0, -30.0, -60.0, -90.0]     # the courses of the ship pictures
## Per kind: ranks and files of a squad, its walk, men of the patrol, ships, length of a ship and height of a man (parts of the island's width).
const HOST := {
	"taht": {"files": 6, "ranks": 3, "way": 0.075, "patrol": 6, "ships": 4, "long": 0.125, "man": 0.030},
	"hisar": {"files": 4, "ranks": 3, "way": 0.07, "patrol": 4, "ships": 2, "long": 0.17, "man": 0.040},
	"karakol": {"files": 3, "ranks": 2, "way": 0.06, "patrol": 3, "ships": 1, "long": 0.21, "man": 0.052},
}

var kind := ""
var wide := 100.0
var marks: Array = []
var cloth := Color.TRANSPARENT     # nobody holds it: the poles are bare
var arma: Texture2D
var big := 1.0                     # the flag of the keep grows with the signs
var fighting := false

var _time := 0.0
var _part := 0.0
var _blot: Texture2D
var _sea: Node2D
var _flags: Node2D

static var _all := {}

static func places(picture: String) -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://data/adalar_can.json"))
	return _all.get(picture, [])

func setup(kind_: String, picture: String, width: float) -> void:
	kind = kind_
	wide = width
	marks = places(picture)
	_blot = CityAir.blot()
	_time = randf() * 60.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sea = Node2D.new()
	_sea.draw.connect(_draw_ships)
	add_child(_sea)
	_flags = Node2D.new()
	_flags.draw.connect(_draw_flags)
	add_child(_flags)
	draw.connect(_draw_men)

## Called by the map while the island is on the screen; near = close enough to tell men apart.
func live(delta: float, near: bool) -> void:
	_time += delta
	_part += delta
	if _part < 0.05:
		return
	_part = 0.0
	if near:
		queue_redraw()
	_sea.queue_redraw()
	_flags.queue_redraw()

func _at(m: Array) -> Vector2:
	return Vector2(m[1], m[2]) * wide

## How far below the middle the landing is, in parts of the island's width.
func pier() -> float:
	var m := _of("iskele")
	return 0.36 if m.is_empty() else float(m[0][2])

func _of(what: String) -> Array:
	return marks.filter(func(m): return m[0] == what)

# --- Flags --------------------------------------------------------------------------------------

func _draw_flags() -> void:
	if cloth.a <= 0.0:
		return
	var poles := _of("sancak")
	var top: Array = []
	for m in _of("burc") + poles:
		if top.is_empty() or m[2] < top[2]:
			top = m
	if top.is_empty():
		return
	var b := Bunting.new()
	for i in poles.size():
		if poles[i] != top:
			var high: float = float(poles[i][3]) * wide * 0.72
			b.fly(_at(poles[i]), high * 1.7, high, _time * 3.1 + i * 1.3, cloth)
	# The great sancak stands on the keep and is seen from afar.
	var h := maxf(wide * 0.052, 26.0 * big)
	var foot := _at(top)
	var head := b.pole(foot + Vector2(0, 2), h * 1.15, maxf(2.0, h * 0.08))
	b.fly(head, h * 1.75, h * 1.02, _time * 2.7, cloth, arma)
	b.hang(_flags)

# --- Men ----------------------------------------------------------------------------------------

func _man(at: Vector2, frame: int, back: bool, left: bool, gunner := false) -> void:
	var tall: float = float(HOST[kind]["man"]) * wide
	var size := MAN * (tall / 54.0)
	var from := Rect2(Vector2((frame + (7 if gunner else 0)) * MAN.x, MAN.y if back else 0.0), MAN)
	draw_set_transform(at, 0.0, Vector2(-1.0 if left else 1.0, 1.0))
	draw_texture_rect_region(SHEET, Rect2(-size.x * 0.5, -size.y + tall * 0.12, size.x, size.y), from)

func _draw_men() -> void:
	var host: Dictionary = HOST[kind]
	var tall: float = float(host["man"]) * wide
	var men := []      # [where, frame, back, left, gunner]: drawn from the far ones to the near ones
	var squads := _of("talim")
	for i in squads.size():
		# To and fro before the gate: a stretch at the march, a halt, about turn.
		var span := 14.0
		var t := fposmod(_time / span + i * 0.5, 2.0)
		var u := smoothstep(0.0, 1.0, clampf(fposmod(t, 1.0) * 1.3 - 0.15, 0.0, 1.0))
		var going := fposmod(t, 1.0) * 1.3 - 0.15
		var walks := going > 0.0 and going < 1.0
		var home := t < 1.0
		var x := (u if home else 1.0 - u) - 0.5
		for f in int(host["files"]):
			for r in int(host["ranks"]):
				var at := _at(squads[i]) + Vector2((f - (host["files"] - 1) * 0.5) * tall * 0.62 + x * host["way"] * wide, (r - (host["ranks"] - 1) * 0.5) * tall * 0.52)
				men.append([at, int(_time * 7.0) % WALK if walks else STAND, false, not home, false])
	var landing := _of("iskele")
	var road := _of("yol")
	if not landing.is_empty() and not road.is_empty():
		var a := _at(road[0])
		var b := _at(landing[0]) - Vector2(0, tall * 0.8)
		var n := int(host["patrol"])
		for i in n:
			var t := fposmod(_time / 26.0, 2.0)
			var down := t < 1.0
			var u := clampf((t if down else 2.0 - t) * 1.12 - 0.06, 0.0, 1.0)
			var moves := u > 0.0 and u < 1.0
			var along := (b - a).normalized()
			men.append([a.lerp(b, u) + along * (i / 2) * tall * 0.7 + Vector2((i % 2) * tall * 0.5, 0), (int(_time * 7.0) + i) % WALK if moves else STAND, not down, (b.x < a.x) == down, false])
	for m in _of("tabya"):
		var way := Vector2.from_angle(deg_to_rad(float(m[3]) + 45.0)) * Vector2(1.0, 0.6)
		var beat := _time * 0.12 + float(m[1]) * 9.0
		for i in 2:
			# One keeps watch, the other walks from gun to gun.
			var side := way.orthogonal() * tall * (0.7 * sin(beat) if i == 0 else 0.5)
			var goes := i == 0 and absf(cos(beat)) > 0.25
			men.append([_at(m) + side + way * tall * (0.15 if i == 0 else -0.5), int(_time * 6.0) % WALK if goes else STAND, way.y < 0.0, (side.x * cos(beat) < 0.0) if goes else way.x < 0.0, i == 1])
	men.sort_custom(func(p, q): return p[0].y < q[0].y)
	for m in men:
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect(_blot, Rect2(m[0] + Vector2(-tall * 0.28, -tall * 0.10), Vector2(tall * 0.75, tall * 0.26)), false, Color(0, 0, 0, 0.5))
	for m in men:
		_man(m[0], m[1], m[2], m[3], m[4])
	draw_set_transform(Vector2.ZERO)
	if fighting:
		_smoke()

## Under siege the batteries fire, one after the other.
func _smoke() -> void:
	var guns := _of("namlu")
	for i in guns.size():
		var t := fposmod(_time * 0.45 + i * 0.618, 5.0)
		if t < 1.4:
			var r: float = wide * (0.012 + 0.03 * t)
			draw_texture_rect(_blot, Rect2(_at(guns[i]) - Vector2(r, r + t * wide * 0.02), Vector2(r, r) * 2.0), false, Color(0.92, 0.9, 0.86, 0.8 * (1.0 - t / 1.4)))
			if t < 0.1:
				draw_circle(_at(guns[i]), wide * 0.008, Color("ffcf6a"))

# --- Ships --------------------------------------------------------------------------------------

func _draw_ships() -> void:
	var host: Dictionary = HOST[kind]
	var n := int(host["ships"])
	var high := pier() + 0.14      # they keep clear of the landing and of the name under it
	var flags := Bunting.new()
	var list := []
	for i in n:
		var a := _time * 0.045 + TAU * i / n
		list.append([Vector2(cos(a) * 0.62, sin(a) * high) * wide, Vector2(-sin(a) * 0.62, cos(a) * high), i])
	list.sort_custom(func(p, q): return p[0].y < q[0].y)
	for s in list:
		var at: Vector2 = s[0] + Vector2(0, sin(_time * 1.6 + s[2]) * wide * 0.0015)
		var deg := rad_to_deg((s[1] as Vector2).angle())
		var flip := absf(deg) > 90.0
		var want := deg if not flip else signf(deg) * 180.0 - deg
		var best := 0
		for i in WAYS.size():
			if absf(float(WAYS[i]) - want) < absf(float(WAYS[best]) - want):
				best = i
		var long: float = float(host["long"]) * wide
		var g := long / 170.0
		var bow: Vector2 = (s[1] as Vector2).normalized()
		_sea.draw_set_transform(Vector2.ZERO)
		for k in 4:
			var back: Vector2 = at - bow * long * (0.35 + 0.22 * k)
			var r := long * (0.16 + 0.05 * k)
			_sea.draw_texture_rect(_blot, Rect2(back - Vector2(r, r * 0.45), Vector2(r * 2.0, r * 0.9)), false, Color(0.92, 0.98, 1.0, 0.34 - 0.07 * k))
		_sea.draw_texture_rect(_blot, Rect2(at - Vector2(long * 0.55, long * 0.16), Vector2(long * 1.15, long * 0.40)), false, Color(0.0, 0.08, 0.13, 0.6))
		_sea.draw_set_transform(at, sin(_time * 1.1 + s[2] * 2.0) * 0.02, Vector2(-g if flip else g, g))
		_sea.draw_texture_rect_region(SHEET, Rect2(-SHIP.x * 0.5, -(SHIP.y - 60.0), SHIP.x, SHIP.y),
			Rect2(Vector2(best * SHIP.x, MAN.y * 2.0 + (SHIP.y if kind == "taht" else 0.0)), SHIP))
		if cloth.a > 0.0:
			var foot: Vector2 = at + Vector2(0, -long * 0.50)
			var head := flags.pole(foot, long * 0.16, maxf(1.0, long * 0.012))
			flags.fly(head, long * 0.24, long * 0.13, _time * 3.4 + s[2], cloth)
	_sea.draw_set_transform(Vector2.ZERO)
	flags.hang(_sea)
