extends RefCounted
## The one look of every bar, chip and square button on the map: a plain
## lacivert face, one hairline of gold, no pattern and no ornament. The menu bar under
## the thumb is modelled (tools/gorsel/sehir3d/altbar.py): a lacquered tray with a gilt
## cornice, a sunk panel for every tab and a turned medallion for the map in its middle.

const NIGHT := Color("0d1c30")
const FACE := Color("1a3352")
const LINE := Color("d9b26a")
const TEAL := Color("1d6f73")
const RED := Color("b23a2a")
const GREEN := Color("2f9150")
## Pictures of the bars that are painted elsewhere: no flat signs like those of a phone.
const PAINTED := {"ses": "icons/ses", "muzik": "iznik_07/ud", "gece": "emblems/hilal", "pil": "emblems/kandil", "titresim": "emblems/davul",
	"usta": "icons/insa", "kilic": "bar/sefer", "hediye": "bar/odul", "kitap": "icons/medrese", "muhafiz": "icons/kilit",
	"yakinda": "icons/sure", "sifirla": "icons/iptal", "kalkan": "iznik_10/siper", "kupa": "iznik_07/fener"}

static var _boxes := {}

## A picture of the bar set ("bar:gorev").
static func icon(id: String) -> Texture2D:
	var one := id.trim_prefix("bar:")
	return load("res://assets/ui/%s.webp" % PAINTED.get(one, "bar/" + one)) as Texture2D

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

## The menu bar's tray: cornice and lacquer, drawn on to the edge of the screen.
static func shelf(on: CanvasItem, size: Vector2) -> void:
	var tex := piece("zemin")
	var room := tex.get_size()
	var one := room.y / 116.0
	# A soft shadow on the map above it.
	on.draw_polygon(PackedVector2Array([Vector2(0, -16), Vector2(size.x, -16), Vector2(size.x, 2), Vector2(0, 2)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0.4)]))
	on.draw_texture_rect_region(tex, Rect2(0, 0, size.x, 22), Rect2(0, 3.5 * one, room.x, 22 * one))
	on.draw_texture_rect_region(tex, Rect2(0, 22, size.x, maxf(0.0, size.y - 22)), Rect2(0, 25.5 * one, room.x, 88 * one))

## A modelled piece of the bar: "zemin", "goz", "madalyon", "sikke", "kunye".
static func piece(id: String) -> Texture2D:
	return PIECES[id]

## Loaded beforehand: a texture loaded inside _draw comes out as a blank box on the first frame.
const PIECES := {"zemin": preload("res://assets/ui/bar/alt_zemin.webp"), "goz": preload("res://assets/ui/bar/alt_goz.webp"),
	"madalyon": preload("res://assets/ui/bar/alt_madalyon.webp"), "sikke": preload("res://assets/ui/bar/alt_sikke.webp"),
	"kunye": preload("res://assets/ui/bar/alt_kunye.webp")}

## The same stretched over `r`; its corners, `rim` wide, keep their shape.
static func stretch(on: CanvasItem, id: String, r: Rect2, rim: float, tint := Color.WHITE) -> void:
	var tex := piece(id)
	var ts := tex.get_size()
	var sx := [0.0, rim * 3.0, ts.x - rim * 3.0, ts.x]
	var sy := [0.0, rim * 3.0, ts.y - rim * 3.0, ts.y]
	var dx := [r.position.x, r.position.x + rim, r.end.x - rim, r.end.x]
	var dy := [r.position.y, r.position.y + rim, r.end.y - rim, r.end.y]
	for j in 3:
		for i in 3:
			on.draw_texture_rect_region(tex, Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j]),
				Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j]), tint)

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
