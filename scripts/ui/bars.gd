extends RefCounted
## The one look of every bar, chip and square button on the map: a plain
## lacivert face, one hairline of gold, no pattern and no ornament. The only
## shape with a flourish is the pointed arch in the middle of the menu.

const NIGHT := Color("0d1c30")
const FACE := Color("1a3352")
const LINE := Color("d9b26a")
const TEAL := Color("1d6f73")
const RED := Color("b23a2a")
const GREEN := Color("2f9150")
const ICONS := "res://assets/ui/bar/%s.svg"

static var _boxes := {}

## A picture of the hand-drawn bar set ("bar:gorev"), or null.
static func icon(id: String) -> Texture2D:
	var painted := "res://assets/ui/bar/%s.webp" % id.trim_prefix("bar:")
	return load(painted if ResourceLoader.exists(painted) else ICONS % id.trim_prefix("bar:")) as Texture2D

static func _box(id: String, make: Callable) -> StyleBoxFlat:
	if not _boxes.has(id):
		_boxes[id] = make.call()
	return _boxes[id]

## A long bar: lighter at the outer edge of the screen, gold towards the map.
static func surface(on: CanvasItem, size: Vector2, at_top: bool) -> void:
	var a := FACE if at_top else NIGHT.lightened(0.04)
	var b := NIGHT.lightened(0.04) if at_top else FACE
	if not at_top:
		a = FACE
		b = NIGHT
	on.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([a, a, b, b]))
	var y := size.y if at_top else 0.0
	var fade := Color(0, 0, 0, 0.32)
	var off := Color(0, 0, 0, 0)
	var reach := 9.0 if at_top else -9.0
	on.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y), Vector2(size.x, y + reach), Vector2(0, y + reach)]), PackedColorArray([fade, fade, off, off]))
	on.draw_rect(Rect2(0, y - (2.0 if at_top else 0.0), size.x, 2), LINE)

## The menu bar under the thumb: carved lacivert with a gilt moulding along the top,
## a niche of light behind every picture and a gilt drop between two of them.
static func shelf(on: CanvasItem, size: Vector2, tabs: int) -> void:
	surface(on, size, false)
	var deep := Color(0, 0, 0, 0.0)
	on.draw_polygon(PackedVector2Array([Vector2(0, 5), Vector2(size.x, 5), Vector2(size.x, 26), Vector2(0, 26)]),
		PackedColorArray([Color(1, 1, 1, 0.09), Color(1, 1, 1, 0.09), deep, deep]))
	on.draw_rect(Rect2(0, 0, size.x, 5), Color("7a5420"))
	on.draw_rect(Rect2(0, 0.5, size.x, 3), Color("f0cb74"))
	on.draw_rect(Rect2(0, 7, size.x, 1), Color(0, 0, 0, 0.35))
	var w := size.x / tabs
	for i in tabs:
		if i != tabs / 2:
			glow(on, Vector2(w * (i + 0.5), 32), Vector2(58, 46), Color(0.42, 0.72, 0.95, 0.30))
	for i in range(1, tabs):
		var x := w * i
		if i in [tabs / 2, tabs / 2 + 1]:
			continue
		on.draw_line(Vector2(x, 16), Vector2(x, size.y - 12), Color(0, 0, 0, 0.35), 2.0)
		on.draw_line(Vector2(x + 1.5, 16), Vector2(x + 1.5, size.y - 12), Color(1, 1, 1, 0.08), 1.0)
		var c := Vector2(x, 44)
		on.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(5, 0), c + Vector2(0, 8), c + Vector2(-5, 0)]), Color("7a5420"))
		on.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(3.5, 0), c + Vector2(0, 6), c + Vector2(-3.5, 0)]), Color("f0cb74"))

## Soft light: an ellipse that fades to nothing at its edge.
static func glow(on: CanvasItem, c: Vector2, half: Vector2, tint: Color) -> void:
	var pts := PackedVector2Array([c])
	var cols := PackedColorArray([tint])
	var idx := PackedInt32Array()
	for i in 25:
		pts.append(c + Vector2(cos(i * TAU / 24.0) * half.x, sin(i * TAU / 24.0) * half.y))
		cols.append(Color(tint, 0.0))
		if i > 0:
			idx.append_array([0, i, i + 1])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), idx, pts, cols)

## A dark hollow for numbers.
static func well(on: CanvasItem, rect: Rect2, radius := 12) -> void:
	on.draw_style_box(well_box(radius), rect)

static func well_box(radius: int) -> StyleBoxFlat:
	return _box("well%d" % radius, func():
		var b := StyleBoxFlat.new()
		b.bg_color = Color("081424")
		b.border_color = Color(1, 1, 1, 0.09)
		b.set_border_width_all(1)
		b.set_corner_radius_all(radius)
		return b)

## The square button face. `tone`: "", "teal", "red", "off".
static func tile_box(tone := "", radius := 16) -> StyleBoxFlat:
	return _box("tile%s%d" % [tone, radius], func():
		var b := StyleBoxFlat.new()
		b.bg_color = {"teal": TEAL, "red": RED, "off": Color("39465a")}.get(tone, FACE)
		b.border_color = LINE if tone != "off" else Color("7b8494")
		b.set_border_width_all(2)
		b.set_corner_radius_all(radius)
		b.shadow_color = Color(0, 0, 0, 0.32)
		b.shadow_size = 4
		b.shadow_offset = Vector2(0, 2)
		b.anti_aliasing_size = 0.7
		return b)

static func tile(on: CanvasItem, rect: Rect2, tone := "", radius := 16) -> void:
	on.draw_style_box(tile_box(tone, radius), rect)
	on.draw_style_box(_box("shine%d" % radius, func():
		var b := StyleBoxFlat.new()
		b.bg_color = Color(1, 1, 1, 0.10)
		b.set_corner_radius_all(maxi(2, radius - 4))
		return b), Rect2(rect.position + Vector2(4, 4), Vector2(rect.size.x - 8, rect.size.y * 0.4)))

## Green plus: a tap here gets more.
static func plus(on: CanvasItem, c: Vector2) -> void:
	on.draw_style_box(_box("plus", func():
		var b := StyleBoxFlat.new()
		b.bg_color = GREEN
		b.set_corner_radius_all(6)
		return b), Rect2(c - Vector2(10, 10), Vector2(20, 20)))
	on.draw_rect(Rect2(c - Vector2(5.5, 1.5), Vector2(11, 3)), Color.WHITE)
	on.draw_rect(Rect2(c - Vector2(1.5, 5.5), Vector2(3, 11)), Color.WHITE)

## The pointed (ogee) arch that lifts the map button out of the menu bar.
static func arch(centre: float, half: float, top: float, foot: float) -> PackedVector2Array:
	var side := PackedVector2Array()
	var shoulder := top + 34.0
	side.append(Vector2(half, foot))
	for i in 15:
		var t := i / 14.0
		var a := Vector2(half, shoulder)
		var b := Vector2(half, top + 11.0)
		var c := Vector2(half * 0.34, top + 13.0)
		var d := Vector2(0, top)
		side.append(a.bezier_interpolate(b, c, d, t))
	var out := PackedVector2Array()
	for p in side:
		out.append(Vector2(centre + p.x, p.y))
	for i in range(side.size() - 2, -1, -1):
		out.append(Vector2(centre - side[i].x, side[i].y))
	return out

static func draw_arch(on: CanvasItem, centre: float, half: float, top: float, foot: float) -> void:
	var shape := arch(centre, half, top, foot)
	var tint := PackedColorArray()
	for p in shape:
		tint.append(Color("2a8b8c").lerp(Color("123f4c"), clampf((p.y - top) / (foot - top), 0.0, 1.0)))
	on.draw_colored_polygon(arch(centre, half + 8.0, top - 9.0, foot), Color(0, 0, 0, 0.28))
	on.draw_colored_polygon(arch(centre, half + 5.0, top - 6.0, foot), Color("7a5420"))
	on.draw_colored_polygon(arch(centre, half + 3.5, top - 4.5, foot), Color("f0cb74"))
	on.draw_polygon(shape, tint)
	glow(on, Vector2(centre, top + 62.0), Vector2(half - 4.0, 54.0), Color(0.72, 1.0, 0.92, 0.42))
	on.draw_polyline(arch(centre, half - 5.0, top + 6.0, foot), Color(1.0, 0.9, 0.62, 0.45), 1.5, true)
