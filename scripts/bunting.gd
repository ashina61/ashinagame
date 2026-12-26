extends RefCounted
## Flags, their poles and small birds gathered into one heap of triangles: however many there are,
## the phone draws them at one stroke. Fill it with pole(), fly() and streak(), then hang() it.

const POLE := Color("4a3a2a")
const GILT := Color("f0c060")
## Folds along a cloth.
const FOLDS := 7

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _ids := PackedInt32Array()
var _arms: Array = []      # [emblem, where]

func _corner(at: Vector2, color: Color) -> void:
	_points.append(at)
	_colors.append(color)

func _face(a: int, b: int, c: int) -> void:
	_ids.append(a)
	_ids.append(b)
	_ids.append(c)

## A pole with its gilt knob; foot is where it stands. Gives the top back.
func pole(foot: Vector2, height: float, thick: float) -> Vector2:
	var top := foot - Vector2(0, height)
	var n := _points.size()
	# Its edges fade out over a hair's breadth, or a thin pole flickers while the map moves.
	var clear := Color(POLE, 0.0)
	for x in [[-thick * 0.5 - 0.7, clear], [-thick * 0.5 + 0.3, POLE], [thick * 0.5 - 0.3, POLE], [thick * 0.5 + 0.7, clear]]:
		_corner(foot + Vector2(x[0], 0), x[1])
		_corner(top + Vector2(x[0], 0), x[1])
	for k in [0, 2, 4]:
		_face(n + k, n + k + 1, n + k + 2)
		_face(n + k + 1, n + k + 3, n + k + 2)
	knob(top - Vector2(0, 1.5), thick * 0.95, GILT)
	return top

func knob(at: Vector2, r: float, color: Color) -> void:
	var n := _points.size()
	_corner(at, color)
	for i in 8:
		_corner(at + Vector2.from_angle(TAU * i / 8.0) * r, color)
	for i in 8:
		_face(n, n + 1 + i, n + 1 + (i + 1) % 8)

## A flag in the wind, swallow-tailed; the ripple runs from the pole to the tip.
func fly(top: Vector2, length: float, height: float, phase: float, color: Color, emblem: Texture2D = null) -> void:
	var n := _points.size()
	for i in FOLDS:
		var t := float(i) / (FOLDS - 1)
		var sway := sin(phase - t * 5.2) * height * 0.17 * t
		var fold := cos(phase - t * 5.2) * 0.22 * minf(1.0, t * 3.0)
		var shade := color.lightened(fold) if fold > 0.0 else color.darkened(-fold * 1.4)
		_corner(top + Vector2(t * length, height * 0.06 * t + sway), shade)
		_corner(top + Vector2(t * length, height * (1.0 - 0.06 * t) + sway), shade)
	for i in FOLDS - 2:
		_face(n + i * 2, n + i * 2 + 1, n + i * 2 + 2)
		_face(n + i * 2 + 1, n + i * 2 + 3, n + i * 2 + 2)
	# The two tails and the notch between them.
	var last := n + (FOLDS - 2) * 2
	var notch := _points.size()
	_corner(top + Vector2(length * 0.84, height * 0.5 + sin(phase - 4.4) * height * 0.14), color)
	_face(last, last + 2, notch)
	_face(last, notch, last + 1)
	_face(last + 1, notch, last + 3)
	if emblem:
		var side := height * 0.98
		var at := top + Vector2(length * 0.40, height * 0.5 + sin(phase - 2.1) * height * 0.07)
		_arms.append([emblem, Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side))])

## One big flag, near enough to see its weave: it hangs a little at the free end, light and shade
## run over it with the wind, a gilt hem goes round it and the arma lies in its folds.
## A length below nought flies to the left.
static func sheet(on: CanvasItem, top: Vector2, length: float, height: float, phase: float, color: Color, emblem: Texture2D = null) -> void:
	const N := 16
	const ROWS := 4
	var at := func(t: float, v: float) -> Vector2:
		var free := minf(1.0, t * 1.6)
		var bow := sin(phase - t * 6.4 + v * 0.7) * 0.10 * free + sin(phase * 1.7 - t * 11.0) * 0.025 * free
		return top + Vector2(length * (t - 0.035 * t * t * (1.0 + sin(phase - 2.0))), height * (v * (1.0 - 0.07 * t) + bow + 0.13 * t * t))
	var light := func(t: float, v: float) -> float:
		return 1.0 + cos(phase - t * 6.4 + v * 0.7) * 0.30 * minf(1.0, t * 2.2) + 0.06 * (1.0 - v)
	# The fly is cut in a swallow's tail.
	var end := func(v: float) -> float: return 1.0 - 0.17 * (1.0 - absf(v * 2.0 - 1.0))
	var points := PackedVector2Array()
	var tones := PackedColorArray()
	var ids := PackedInt32Array()
	for i in N + 1:
		for j in ROWS + 1:
			var v := float(j) / ROWS
			var t: float = float(i) / N * float(end.call(v))
			var k: float = light.call(t, v)
			points.append(at.call(t, v))
			tones.append(Color(color.r * k, color.g * k, color.b * k, color.a))
			if i > 0 and j > 0:
				var n := points.size() - 1
				ids.append_array([n, n - 1, n - ROWS - 1, n - 1, n - ROWS - 2, n - ROWS - 1])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), ids, points, tones)
	var hem := PackedVector2Array()
	for i in N + 1:
		hem.append(at.call(float(i) / N, 0.0))
	hem.append(at.call(0.83, 0.5))
	for i in range(N, -1, -1):
		hem.append(at.call(float(i) / N, 1.0))
	hem.append(hem[0])
	on.draw_polyline(hem, Color(GILT.darkened(0.12), color.a), maxf(0.9, height * 0.045), true)
	if emblem == null:
		return
	# The arma in strips, each with its own fold; never mirrored.
	var side := height * 0.86
	var wide := side / absf(length)
	var from := 0.40 - wide * 0.5
	points = PackedVector2Array()
	tones = PackedColorArray()
	ids = PackedInt32Array()
	var on_it := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		var t := from + wide * u
		for v in [0.07, 0.93]:
			var k: float = light.call(t, v)
			points.append(at.call(t, v))
			tones.append(Color(k * 1.18, k * 1.18, k * 1.18, color.a))
			on_it.append(Vector2(u if length > 0.0 else 1.0 - u, 0.0 if v < 0.5 else 1.0))
		if i > 0:
			var n := points.size() - 1
			ids.append_array([n, n - 1, n - 2, n - 1, n - 3, n - 2])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), ids, points, tones, on_it, PackedInt32Array(), PackedFloat32Array(), emblem.get_rid())

## A short straight stroke: a wing.
func streak(a: Vector2, b: Vector2, thick: float, color: Color) -> void:
	var off := (b - a).orthogonal().normalized() * thick * 0.5
	var n := _points.size()
	for p in [a + off, a - off, b + off, b - off]:
		_corner(p, color)
	_face(n, n + 1, n + 2)
	_face(n + 1, n + 3, n + 2)

## Draws all of it on this item (inside its _draw).
func hang(on: CanvasItem) -> void:
	if not _ids.is_empty():
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _ids, _points, _colors)
	for a in _arms:
		on.draw_texture_rect(a[0], a[1], false, Color(1.25, 1.25, 1.25))
