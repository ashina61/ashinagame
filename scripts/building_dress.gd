extends Node2D
## What grows on a building as it levels up, drawn over the art so that every
## building (painted or placeholder) shows it the same way:
##   tier 1 (level 6+):  two red pennants on the side corners
##   tier 2 (level 13+): swallow-tailed banners with gold finials and lanterns
## plus a small level medallion on the front edge.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const RED := Color("b8262b")
const GREEN := Color("2f6b3f")
const GOLD := Color("e2b456")
const POLE := Color("4a3a2a")

var tier := 0
var level := 0
var half := Vector2(84.5, 42.25)
var mark := 1.0:
	set(v):
		mark = v
		queue_redraw()
var _time := 0.0

func setup(new_tier: int, new_level: int, footprint: Vector2) -> void:
	tier = new_tier
	level = new_level
	half = footprint * 0.5
	set_process(tier > 0)
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	if level <= 0:
		return
	if tier >= 1:
		var lift := 4.0 + half.y * 0.1
		_pennant(Vector2(-half.x * 0.86, -lift), 0.0)
		_pennant(Vector2(half.x * 0.86, -lift), 1.7)
	if tier >= 2:
		_lantern(Vector2(-half.x * 0.42, half.y * 0.62))
		_lantern(Vector2(half.x * 0.42, half.y * 0.62))
	draw_set_transform(Vector2(half.x * 0.62, half.y * 0.5), 0.0, Vector2.ONE * mark)
	_badge(Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)

func _pennant(foot: Vector2, phase: float) -> void:
	var h := 58.0 + 14.0 * float(tier - 1)
	var top := foot + Vector2(0, -h)
	draw_line(foot + Vector2(2, 1), top + Vector2(2, 1), Color(0, 0, 0, 0.25), 3.0, true)
	draw_line(foot, top, POLE, 3.0, true)
	var wave := sin(_time * 3.2 + phase)
	var span := 30.0 + 6.0 * float(tier - 1)
	var cloth := RED if tier < 2 or phase == 0.0 else GREEN
	var pts := PackedVector2Array()
	pts.append(top + Vector2(1, 2))
	pts.append(top + Vector2(span * 0.5, 2 + wave * 2.0))
	pts.append(top + Vector2(span, 4 + wave * 4.0))
	if tier >= 2:
		pts.append(top + Vector2(span * 0.72, 10 + wave * 3.0))   # swallow tail
	pts.append(top + Vector2(span, 16 + wave * 4.0))
	pts.append(top + Vector2(span * 0.5, 18 + wave * 2.0))
	pts.append(top + Vector2(1, 18))
	draw_colored_polygon(pts, cloth)
	pts.append(pts[0])
	draw_polyline(pts, cloth.darkened(0.35), 1.2, true)
	# a small white crescent on the cloth
	var c := top + Vector2(span * 0.42, 10 + wave * 2.5)
	draw_circle(c, 4.0, Color("f3ead6"), true, -1.0, true)
	draw_circle(c + Vector2(1.6, -0.6), 3.4, cloth, true, -1.0, true)
	if tier >= 2:
		draw_circle(top + Vector2(0, -3), 3.6, GOLD, true, -1.0, true)
		draw_circle(top + Vector2(-1, -4), 1.3, Color("fff3cf"), true, -1.0, true)

func _lantern(foot: Vector2) -> void:
	var top := foot + Vector2(0, -26)
	draw_line(foot, top, POLE, 2.5, true)
	var glow := 0.55 + 0.15 * sin(_time * 2.0 + foot.x)
	draw_circle(top + Vector2(0, 2), 9.0, Color(1.0, 0.8, 0.4, 0.18 * glow), true, -1.0, true)
	draw_rect(Rect2(top + Vector2(-4, -3), Vector2(8, 9)), Color(1.0, 0.82, 0.45, glow + 0.3))
	draw_rect(Rect2(top + Vector2(-4, -3), Vector2(8, 9)), POLE, false, 1.5)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-6, -3), top + Vector2(0, -9), top + Vector2(6, -3)]), POLE)

func _badge(at: Vector2) -> void:
	var font := UiTheme.bold_font()
	var text := str(level)
	var size := 17
	var r := 13.0 if level < 10 else 15.0
	var rim := GOLD if tier >= 2 else Color("b0833f")
	draw_circle(at + Vector2(0, 2), r + 1.0, Color(0, 0, 0, 0.3), true, -1.0, true)
	draw_circle(at, r, Color("2b2116"), true, -1.0, true)
	draw_circle(at, r, rim, false, 2.0, true)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, at + Vector2(-w * 0.5, size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("f7e6c9"))
