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
	return load(ICONS % id.trim_prefix("bar:")) as Texture2D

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
	on.draw_colored_polygon(arch(centre, half + 5.0, top - 5.0, foot), Color(0, 0, 0, 0.25))
	on.draw_polygon(shape, tint)
	on.draw_polyline(shape, LINE, 2.5, true)
