extends Node2D
## What moves above the roofs: chimney smoke, pennants on the wall towers,
## gulls over the harbour and slow cloud shadows. Drawn over the whole town.

const SMOKY := {"tascibasi": Vector2(20, -120), "tophane": Vector2(26, -150), "baruthane": Vector2(-40, -120), "cinihane": Vector2(50, -78),
	"fisekhane": Vector2(30, -120), "hamam": Vector2(24, -92), "kahve_degirmeni": Vector2(10, -110), "kahvehane": Vector2(20, -96), "neccarhane": Vector2(20, -90)}
const RED := Color("b8262b")

## Where the wall towers stand: data/city_layout.json, life.towers.
var _towers: Array[Vector2] = []
var stage := 0
var _time := 0.0
var _smoke: Array[Vector2] = []
var _blot: GradientTexture2D

func _ready() -> void:
	for p in GameData.city_life.get("towers", []):
		_towers.append(Vector2(p[0], p[1]))
	z_index = 2
	_blot = GradientTexture2D.new()
	_blot.fill = GradientTexture2D.FILL_RADIAL
	_blot.fill_from = Vector2(0.5, 0.5)
	_blot.fill_to = Vector2(0.5, 0.0)
	_blot.width = 128
	_blot.height = 128
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	_blot.gradient = g

func refresh() -> void:
	_smoke.clear()
	for p in GameData.plots:
		var id := GameState.building_of(p["id"])
		if SMOKY.has(id) and GameState.level_of(p["id"]) > 0:
			_smoke.append(Vector2(p["pos"]) + SMOKY[id])

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()

func _puff(at: Vector2, r: float, tint: Color) -> void:
	draw_texture_rect(_blot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)

func _draw() -> void:
	# Cloud shadows cross the land in a minute or two.
	for i in 3:
		var at := Vector2(fposmod(_time * (11.0 + i * 3.0) + i * 740.0, 2800.0) - 1400.0, -760.0 + i * 560.0)
		for k in 3:
			var size := Vector2(420.0 - k * 60.0, 190.0 - k * 22.0)
			draw_texture_rect(_blot, Rect2(at + Vector2(k * 170.0 - 200.0, k % 2 * 46.0) - size * 0.5, size), false, Color(0.02, 0.08, 0.12, 0.13))
	for s in _smoke.size():
		for i in 5:
			var t := fposmod(_time * 0.22 + i * 0.2 + s * 0.37, 1.0)
			var drift := Vector2(sin(t * 5.0 + s) * 5.0 + t * 26.0, -t * 74.0)
			_puff(_smoke[s] + drift, 7.0 + t * 17.0, Color(0.93, 0.93, 0.95, 0.5 * sin(t * PI)))
	if stage >= 2:
		for i in _towers.size():
			_pennant(_towers[i], i * 1.3)
	for i in 4:
		_gull(i)

func _pennant(foot: Vector2, phase: float) -> void:
	var top := foot + Vector2(0, -46)
	draw_line(foot, top, Color("4a3a2a"), 3.0, true)
	var w := sin(_time * 3.0 + phase)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(17, 3 + w * 2.0), top + Vector2(34, 8 + w * 4.0), top + Vector2(17, 14 + w * 2.0), top + Vector2(0, 17)]), RED)
	draw_circle(top, 3.0, Color("e2b456"), true, -1.0, true)

## A gull: two curved wings and a small body on a wide loop over the bay.
func _gull(i: int) -> void:
	var a := _time * (0.10 + 0.02 * (i % 3)) + i * 1.7
	var at := Vector2(cos(a) * (430.0 + i * 70.0), 1060.0 + sin(a * 1.7 + i) * 90.0)
	var beat := sin(_time * 6.0 + i * 2.1) * (0.35 + 0.65 * maxf(0.0, sin(_time * 0.8 + i)))
	draw_set_transform(at, sin(a) * 0.25, Vector2.ONE * (0.8 + 0.1 * (i % 3)))
	for side in [-1.0, 1.0]:
		var front := PackedVector2Array()
		var back := PackedVector2Array()
		for k in 7:
			var t := k / 6.0
			var p := Vector2(side * t * 15.0, -sin(t * PI * 0.62) * (3.5 + 3.5 * beat) + t * t * 2.5)
			front.append(p)
			back.append(p + Vector2(0, 3.4 * (1.0 - t)))
		back.reverse()
		front.append_array(back)
		draw_colored_polygon(front, Color("fbf8ef"))
		draw_line(front[5], front[6], Color("6b7480"), 1.6, true)
	draw_set_transform(at, sin(a) * 0.25, Vector2(0.55, 1.0))
	draw_circle(Vector2(0, 1.6), 3.6, Color("ffffff"), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
