extends PanelContainer
## The plate at the head of a page: night blue in a gold frame with a faint star lattice, and
## along its foot a ribbon in the colour of the sancak. Blue under every colour of cloth, so
## that a red one never turns it purple.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const GOLD := Color("d9a441")
const TOP := Color("24527c")
const FOOT := Color("0f2440")
const STAR := 62.0

var cloth := Color("b3262b")

static func make(node_name: String, color: Color) -> PanelContainer:
	var p: PanelContainer = new()
	p.name = node_name
	p.cloth = color
	var face := UiTheme.box(FOOT, GOLD, 3, 18)
	face.set_content_margin_all(14)
	face.content_margin_bottom = 26
	face.shadow_color = Color(0.2, 0.12, 0.04, 0.30)
	face.shadow_size = 5
	face.shadow_offset = Vector2(0, 3)
	p.add_theme_stylebox_override("panel", face)
	return p

func _draw() -> void:
	var r := Rect2(Vector2(5, 5), size - Vector2(10, 10))
	var foot := r.end.y - 13.0
	draw_polygon(PackedVector2Array([r.position + Vector2(10, 0), Vector2(r.end.x - 10, r.position.y), Vector2(r.end.x, r.position.y + 10), Vector2(r.end.x, foot), Vector2(r.position.x, foot), r.position + Vector2(0, 10)]),
		PackedColorArray([TOP, TOP, TOP.lerp(FOOT, 0.08), FOOT, FOOT, TOP.lerp(FOOT, 0.08)]))
	# The lattice: eight-pointed stars, each of two squares.
	var ink := Color(1.0, 0.88, 0.58, 0.085)
	var y := r.position.y + STAR * 0.5
	while y < foot + STAR * 0.5:
		var x := r.position.x + STAR * 0.5
		while x < r.end.x + STAR * 0.5:
			for turn in [0.0, PI / 4.0]:
				var pts := PackedVector2Array()
				for i in 5:
					var p := Vector2(x, y) + Vector2.from_angle(turn + PI / 4.0 + i * PI / 2.0) * STAR * 0.5
					pts.append(p.clamp(r.position, Vector2(r.end.x, foot)))
				draw_polyline(pts, ink, 1.5, true)
			x += STAR
		y += STAR
	# The ribbon.
	draw_style_box(_ribbon(cloth.darkened(0.12), 11), Rect2(r.position.x, foot, r.size.x, 13))
	draw_rect(Rect2(r.position.x + 1, foot + 1, r.size.x - 2, 4), cloth.lightened(0.14))
	draw_rect(Rect2(r.position.x, foot - 2.0, r.size.x, 2.0), GOLD)
	var step := r.size.x / roundf(r.size.x / 46.0)
	var at := r.position.x + step * 0.5
	while at < r.end.x - 4.0:
		var c := Vector2(at, foot + 6.5)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4.5, 0), c + Vector2(0, 4), c + Vector2(-4.5, 0)]), Color("f0cb74"))
		at += step

static func _ribbon(color: Color, round_: int) -> StyleBoxFlat:
	var b := UiTheme.box(color, Color.TRANSPARENT, 0, 0)
	b.corner_radius_bottom_left = round_
	b.corner_radius_bottom_right = round_
	return b
