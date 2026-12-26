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
