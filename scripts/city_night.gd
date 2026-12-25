extends Node2D
## Lamps of the town after sunset: windows of houses, doors of the great buildings,
## lanterns on the piers and the lights of the boats. Drawn as light over the dark
## town (scripts/day_light.gd); by day nothing is drawn at all. Also the rain.

const Town := preload("res://scripts/town_view.gd")
const DayLight := preload("res://scripts/day_light.gd")
const CityAir := preload("res://scripts/city_air.gd")
const Sancak := preload("res://scripts/sancak.gd")
## So many houses have a light on.
const AWAKE := 0.42
const WARM := Color(1.0, 0.72, 0.36)

var sky: CanvasModulate
var _blot: Texture2D
var _lamps := PackedVector3Array()   # x, y, size
var _time := 0.0
var _drops: Node2D
var _wait := 0.0
var _feast_air: Node2D
var _dressed := "-"
var _next_look := 0.0
var _next_show := 8.0
## [starts at, bursts at, number]
var _rockets: Array = []
const SHOW := 2.6

func _ready() -> void:
	z_index = 3
	_blot = CityAir.blot()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add
	_drops = Rain.new()
	_drops.lamp = self
	_drops.z_index = 1
	add_child(_drops)
	_feast_air = Feast.new()
	_feast_air.z_index = 2
	add_child(_feast_air)
	dress()
	GameState.plot_changed.connect(func(_p): refresh())
	GameState.city_changed.connect(refresh)
	GameState.job_finished.connect(_feast)
	refresh()

## The town wears what the feast of these days brings: snow, petals, leaves, lanterns.
## An ornament bought at the winter fair keeps the snow all year (scripts/city_ornament.gd).
func dress() -> void:
	var decor: String = GameState.season().get("decor", "")
	var ornament := get_parent().get_node_or_null("CityOrnament")
	var worn: String = ornament.kind if ornament else ""
	if decor + worn == _dressed:
		return
	_dressed = decor + worn
	if decor == "" and worn == "kis":
		decor = "kar"
	_feast_air.kind = decor
	_feast_air.queue_redraw()
	var snow := 1.0 if decor == "kar" or worn == "kis" else 0.0
	Sancak.dye().set_shader_parameter("snow", snow)
	var growth := get_parent().get_node_or_null("CityGrowth")
	if growth:
		growth.set_snow(snow)
		get_parent().wall.set_snow(snow)
	refresh()

func refresh() -> void:
	_lamps.clear()
	var divan := Town.building_level("divan")
	for i in GameData.growth.size():
		var g: Array = GameData.growth[i]
		if int(g[3]) > divan or g[0] == "bahce":
			continue
		if g[0] == "mescit":
			_lamps.append(Vector3(g[1], float(g[2]) - 40.0, 46.0))
		elif absf(sin(i * 12.9898) * 43758.5453) - floorf(absf(sin(i * 12.9898) * 43758.5453)) < AWAKE:
			_lamps.append(Vector3(float(g[1]) + 8.0, float(g[2]) - 10.0, 19.0))
	for p in GameData.plots:
		if Town.level_of(p["id"]) <= 0:
			continue
		var at := Vector2(p["pos"])
		var big: float = float(p.get("size", 1.0))
		if p["kind"] == "coast":
			for x in [-78.0, 0.0, 78.0]:
				_lamps.append(Vector3(at.x + x, at.y + 26.0, 24.0))
			continue
		# A lamp by the two doors that look at the player, one light in the court.
		_lamps.append(Vector3(at.x - 48.0 * big, at.y + 26.0 * big, 30.0))
		_lamps.append(Vector3(at.x + 48.0 * big, at.y + 26.0 * big, 30.0))
		_lamps.append(Vector3(at.x, at.y - 34.0 * big, 44.0 * big))
	var ornament := get_parent().get_node_or_null("CityOrnament")
	if ornament:
		_lamps.append_array(ornament.lamps)

## A new storey on the Divan is feasted with rockets over its roofs.
func _feast(job: Dictionary) -> void:
	if int(job.get("city_index", GameState.current)) != GameState.current or Town.building_of(job.get("plot", "")) != "divan":
		return
	feast(GameData.plot(job["plot"])["pos"])

func feast(over: Vector2) -> void:
	for i in 14:
		_rockets.append([_time + i * 0.55, over + Vector2(sin(i * 2.4) * 230.0, -330.0 - absf(cos(i * 1.7)) * 150.0), i])

## One rocket: a second up, then a ball of sparks that opens, droops and dies.
func _fireworks() -> void:
	for r in _rockets:
		var t: float = _time - r[0]
		if t < 0.0 or t > SHOW:
			continue
		var top: Vector2 = r[1]
		var tint := Color.from_hsv([0.12, 0.0, 0.52, 0.09, 0.95][r[2] % 5], 0.62, 1.0)
		if t < 1.0:
			var at := top + Vector2(0, 300.0 * pow(1.0 - t, 2.0))
			draw_line(at + Vector2(0, 34.0 * (1.0 - t) + 4.0), at, Color(1.0, 0.8, 0.5, 0.8), 2.4)
			continue
		var f := (t - 1.0) / (SHOW - 1.0)
		var fade := pow(1.0 - f, 1.4)
		if f < 0.16:
			draw_texture_rect(_blot, Rect2(top - Vector2(120, 120), Vector2(240, 240)), false, Color(tint, 0.8 * (1.0 - f / 0.16)))
		for k in 36:
			var a: float = k * TAU / 36.0 + r[2]
			var reach := (110.0 + 45.0 * (k % 3)) * (1.0 - pow(1.0 - f, 3.0))
			var at := top + Vector2(cos(a), sin(a)) * reach + Vector2(0, 62.0 * f * f)
			draw_circle(at, 4.2 * fade + 0.6, Color(tint.lightened(0.25), fade))
			draw_line(at, at - Vector2(cos(a), sin(a)) * 22.0 * fade, Color(tint, 0.6 * fade), 2.4)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_next_look -= delta
	if _next_look <= 0.0:
		_next_look = 5.0
		dress()
	# On feast nights a few rockets go up now and then.
	if _feast_air.kind == "senlik" and DayLight.dusk() > 0.5:
		_next_show -= delta
		if _next_show <= 0.0:
			_next_show = 40.0
			feast(GameData.plot(Town.plot_with("divan")).get("pos", Vector2.ZERO))
	if not _rockets.is_empty():
		if _time > _rockets.back()[0] + SHOW:
			_rockets.clear()
		queue_redraw()
		return
	# The flames only flicker: a dozen drawings a second are plenty.
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.08
	var lit := DayLight.dusk() > 0.0
	if lit or visible_lights:
		visible_lights = lit
		queue_redraw()

var visible_lights := false

func _draw() -> void:
	_fireworks()
	var dark := DayLight.dusk()
	if dark <= 0.0:
		return
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	view = view.grow(80.0)
	for i in _lamps.size():
		var l := _lamps[i]
		if not view.has_point(Vector2(l.x, l.y)):
			continue
		var flick := 0.88 + 0.08 * sin(_time * 3.1 + i * 1.7) + 0.04 * sin(_time * 11.0 + i)
		var c := Color(WARM.r, WARM.g, WARM.b, 0.5 * dark * flick)
		draw_texture_rect(_blot, Rect2(l.x - l.z, l.y - l.z * 0.8, l.z * 2.0, l.z * 1.6), false, c)
		draw_texture_rect(_blot, Rect2(l.x - 5.5, l.y - 5.5, 11.0, 11.0), false, Color(1.5, 1.15, 0.65, dark * flick))

## What drifts through the air on the days of a feast, over the part of the town on the screen.
class Feast extends Node2D:
	const MANY := {"kar": 120, "cicek": 60, "yaprak": 44, "senlik": 40, "fener": 26}
	const TINTS := {
		"cicek": [Color("e88aa6"), Color("f6d0da"), Color("d8486a"), Color("fff2f4")],
		"yaprak": [Color("c8782c"), Color("a8521f"), Color("d9a441"), Color("8c6a2a")],
		"senlik": [Color("d8483a"), Color("f0c060"), Color("3f9a94"), Color("fff2d8")],
		"fener": [Color("ffd27a")],
	}
	var kind := ""
	var _t := 0.0

	func _process(delta: float) -> void:
		if kind != "" and is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		if kind == "":
			return
		var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
		var k := view.size.x / 600.0
		for i in int(MANY[kind]):
			var near := 0.45 + 0.55 * fposmod(i * 0.381966, 1.0)
			# Lanterns rise, everything else falls.
			var fall := fposmod(i * 0.6180339 + _t * (0.035 + 0.05 * near) * (1.0 if kind == "kar" else 0.8), 1.0)
			if kind == "fener":
				fall = 1.0 - fposmod(i * 0.6180339 + _t * 0.018 * near, 1.0)
			var sway := sin(_t * (0.5 + near) + i * 2.1) * 0.03
			var at := view.position + Vector2(fposmod(i * 0.7548777 + fall * 0.10 + sway, 1.0) * view.size.x, (fall * 1.1 - 0.05) * view.size.y)
			var size := (1.2 + 2.4 * near) * k
			if kind == "kar":
				draw_circle(at, size, Color(1, 1, 1, 0.35 + 0.5 * near))
			elif kind == "fener":
				var lamp := DayLight.lamp
				draw_circle(at, size * 4.0, Color(lamp.r, 0.72 * lamp.g, 0.36 * lamp.b, 0.10))
				draw_circle(at, size * 2.4, Color(lamp.r, 0.72 * lamp.g, 0.36 * lamp.b, 0.20))
				draw_rect(Rect2(at - Vector2(size, size * 1.3), Vector2(size * 2.0, size * 2.6)), Color(lamp.r, 0.84 * lamp.g, 0.52 * lamp.b, 0.95))
			else:
				size *= 1.5
				var tint: Color = TINTS[kind][i % TINTS[kind].size()]
				var turn := _t * (0.8 + near) + i
				draw_set_transform(at, turn, Vector2(1.0, 0.35 + 0.65 * absf(cos(turn * 1.3))))
				if kind == "senlik":
					draw_rect(Rect2(-size, -size * 0.6, size * 2.0, size * 1.2), Color(tint, 0.85))
				else:
					draw_colored_polygon(PackedVector2Array([Vector2(-size * 1.7, 0), Vector2(-size * 0.4, -size), Vector2(size * 1.7, 0), Vector2(-size * 0.4, size)]), Color(tint, 0.85))
				draw_set_transform(Vector2.ZERO)

## Slanting drops over the part of the town on the screen, and rings on the ground.
class Rain extends Node2D:
	var lamp: Node2D
	var _t := 0.0
	var _was := false

	func _process(delta: float) -> void:
		var wet: float = lamp.sky.rain if lamp.sky else 0.0
		if wet > 0.0 and is_visible_in_tree():
			_t += delta
			_was = true
			queue_redraw()
		elif _was:
			_was = false
			queue_redraw()

	func _draw() -> void:
		var wet: float = lamp.sky.rain if lamp.sky else 0.0
		if wet <= 0.0:
			return
		var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
		var k := view.size.x / 600.0
		var lines := PackedVector2Array()
		for i in 190:
			var speed := 1.5 + (i % 5) * 0.16
			var f := fposmod(_t * speed + i * 0.6180339, 1.0)
			var x := fposmod(i * 0.7548777 + floorf(_t * speed + i * 0.6180339) * 0.37, 1.0) * 1.25 - 0.1
			var at := view.position + Vector2((x - f * 0.12) * view.size.x, (f * 1.15 - 0.1) * view.size.y)
			lines.append(at)
			lines.append(at + Vector2(-4.0, 30.0) * k)
		draw_multiline(lines, Color(0.72, 0.80, 0.90, 0.5 * wet), 1.5 * k)
		for i in 40:
			var f := fposmod(_t * 1.6 + i * 0.381, 1.0)
			var n := floorf(_t * 1.6 + i * 0.381)
			var at := view.position + Vector2(fposmod(sin((i + n * 7.0) * 12.9) * 437.5, 1.0), fposmod(sin((i + n * 3.0) * 78.2) * 437.5, 1.0)) * view.size
			draw_set_transform(at, 0.0, Vector2(1.0, 0.55))
			draw_arc(Vector2.ZERO, (2.0 + 7.0 * f) * k, 0.0, TAU, 12, Color(0.8, 0.87, 0.95, 0.55 * (1.0 - f) * wet), 1.3 * k)
		draw_set_transform(Vector2.ZERO)
