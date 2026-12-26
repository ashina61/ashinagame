extends Control
## A ruler's sancak hung from a gilt rod: swallow-tailed cloth in his colour with
## his arma, moving a little in the draught of the room.

const Sancak := preload("res://scripts/sancak.gd")
const GILT := Color("e0b04a")

var color := Color("b3262b")
var emblem := "hilal"
## Hangs quietly: one of many in a list.
var still := false
var _time := randf() * 6.0

static func make(banner: Dictionary, box: Vector2) -> Control:
	var s: Control = new()
	s.color = banner["color"]
	s.emblem = banner["emblem"]
	s.custom_minimum_size = box
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return s

func _process(delta: float) -> void:
	if not still and is_visible_in_tree():
		_time += delta
		queue_redraw()

func _cloth(grow: float, from: float, to: float) -> PackedVector2Array:
	var w := size.x * 0.5 - 7.0 + grow
	var mid := size.x * 0.5
	var pts := PackedVector2Array()
	for i in 9:
		pts.append(Vector2(mid - w + _sway(i / 8.0), lerpf(from, to + grow, i / 8.0)))
	pts.append(Vector2(mid + _sway(0.88), to - size.x * 0.24 + grow))
	for i in range(8, -1, -1):
		pts.append(Vector2(mid + w + _sway(i / 8.0), lerpf(from, to + grow, i / 8.0)))
	return pts

func _sway(t: float) -> float:
	return sin(_time * 1.5 - t * 2.6) * t * t * size.x * 0.045

func _draw() -> void:
	var top := 9.0
	var foot := size.y - 6.0
	var shadow := _cloth(1.0, top, foot)
	for i in shadow.size():
		shadow[i] += Vector2(3, 5)
	draw_colored_polygon(shadow, Color(0.2, 0.12, 0.05, 0.22))
	draw_colored_polygon(_cloth(0.0, top, foot), GILT)
	draw_colored_polygon(_cloth(-4.0, top, foot), color)
	# Folds: soft light and dark lengths of cloth.
	for f in [[0.20, 0.10], [0.44, -0.10], [0.66, 0.09], [0.86, -0.12]]:
		var x: float = 11.0 + (size.x - 22.0) * f[0]
		var tint := Color(1, 1, 1, f[1]) if f[1] > 0.0 else Color(0, 0, 0, -f[1])
		draw_line(Vector2(x, top + 3.0), Vector2(x + _sway(0.72), foot - size.x * 0.30), tint, size.x * 0.10)
	var side := size.x * 0.74
	draw_texture_rect(Sancak.arma(emblem), Rect2(Vector2((size.x - side) * 0.5 + _sway(0.4), top + (foot - top - size.x * 0.2 - side) * 0.5), Vector2(side, side)), false, Color(1.15, 1.15, 1.15))
	draw_line(Vector2(2, top), Vector2(size.x - 2, top), Color("7a5420"), 8.0, true)
	draw_line(Vector2(2, top - 1.0), Vector2(size.x - 2, top - 1.0), GILT, 4.0, true)
	for x in [4.0, size.x - 4.0]:
		draw_circle(Vector2(x, top), 6.0, Color("7a5420"), true, -1.0, true)
		draw_circle(Vector2(x, top - 0.5), 4.6, GILT, true, -1.0, true)
