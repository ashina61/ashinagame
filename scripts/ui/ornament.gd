extends Control
## Gilded details drawn in code until the painted UI frames arrive:
##   "frame":   an inset gold line with diamond corners inside a window
##   "divider": a fading gold rule with a diamond in the middle, under a title

@export var kind := "frame"
const GOLD := Color("c99a5b")
const GOLD_LIGHT := Color("efd39c")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	if kind == "divider":
		_divider()
	else:
		_frame()

func _frame() -> void:
	var r := Rect2(Vector2(7, 7), size - Vector2(14, 14))
	if r.size.x <= 20 or r.size.y <= 20:
		return
	draw_rect(r, Color(GOLD, 0.45), false, 1.5)
	for c in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		_diamond(c, 6.0, GOLD, GOLD_LIGHT)

func _divider() -> void:
	var y := size.y * 0.5
	var mid := size.x * 0.5
	var steps := 24
	for i in steps:
		var t0 := float(i) / steps
		var t1 := float(i + 1) / steps
		var a := 1.0 - absf(t0 * 2.0 - 1.0)
		draw_line(Vector2(size.x * t0, y), Vector2(size.x * t1, y), Color(GOLD, 0.15 + 0.7 * a), 1.5)
	_diamond(Vector2(mid, y), 6.0, GOLD, GOLD_LIGHT)
	_diamond(Vector2(mid - 16, y), 3.0, GOLD, GOLD)
	_diamond(Vector2(mid + 16, y), 3.0, GOLD, GOLD)

func _diamond(c: Vector2, r: float, fill: Color, shine: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	draw_colored_polygon(pts, fill)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c]), shine)
