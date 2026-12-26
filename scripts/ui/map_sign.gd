extends RefCounted
## The signs of the three maps, one look everywhere: a dark plate with a name,
## a coloured seal at its left (level, or the picture of a good) and, up close,
## a second line. Also the stake that marks a free place.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const PLATE := Color("0d1c30e6")
const OWN := Color("8a2f22f2")
const GOLD := Color("e2b456")

const DayLight := preload("res://scripts/day_light.gd")

## Writing keeps its brightness when the town grows dark.
static func _lit(c: Color) -> Color:
	var l: Color = DayLight.lamp
	return Color(c.r * l.r, c.g * l.g, c.b * l.b, c.a)

## `open` 1 shows the whole plate, 0 only the seal (the name rolls in like a scroll).
## `seal` is a short text or a Texture2D; "" leaves it out. `g` scales it all.
static func plate(on: CanvasItem, at: Vector2, title: String, sub: String, seal: Variant, own := false, g := 1.0, seal_color := GOLD, open := 1.0) -> Rect2:
	var font := UiTheme.bold_font()
	var big := roundi(17 * g)
	var small := roundi(14 * g)
	var tall := (40.0 if sub != "" else 24.0) * g
	var words := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	if sub != "":
		words = maxf(words, font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x)
	var disc := 0.0
	if seal is Texture2D:
		disc = 28.0 * g
	elif String(seal) != "":
		disc = maxf(24.0 * g, font.get_string_size(seal, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 12.0 * g)
	var size := Vector2((words + 14.0 * g) * open + disc, tall)
	var box := Rect2(at - Vector2(size.x * 0.5, 0), size)
	var round := roundi(8 * g)
	on.draw_style_box(UiTheme.box(OWN if own else PLATE, _lit(GOLD), 1 if own else 0, round), box)
	if seal is Texture2D:
		on.draw_texture_rect(seal, Rect2(box.position + Vector2(3.0 * g, (tall - 25.0 * g) * 0.5), Vector2.ONE * 25.0 * g), false)
	elif disc > 0.0:
		on.draw_style_box(UiTheme.box(_lit(seal_color), Color.TRANSPARENT, 0, round), Rect2(box.position, Vector2(disc, tall)))
		on.draw_string(font, Vector2(box.position.x, box.position.y + tall * 0.5 + 6.0 * g), seal, HORIZONTAL_ALIGNMENT_CENTER, disc, big, Color("1b1206") if seal_color.get_luminance() > 0.3 else Color.WHITE)
	if open < 0.55:
		return box
	var left := box.position.x + disc + 6.0 * g
	on.draw_string(font, Vector2(left, box.position.y + 18.0 * g), title, HORIZONTAL_ALIGNMENT_LEFT, -1, big, _lit(Color("fff3df")))
	if sub != "":
		on.draw_string(font, Vector2(left, box.position.y + 34.0 * g), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, small, _lit(Color("ffd98a") if own else Color("cbb98f")))
	return box

## A builder's stake with a "+" disc: something can be founded here.
## locked: a padlock in place of the plus.
static func stake(on: CanvasItem, at: Vector2, g := 1.0, locked := false) -> void:
	on.draw_set_transform(at, 0.0, Vector2.ONE * g)
	on.draw_line(Vector2(0, 2), Vector2(0, -22), Color("#00000040"), 6.0, true)
	on.draw_line(Vector2(0, 0), Vector2(0, -22), Color("#7a5232"), 4.0, true)
	var c := Vector2(0, -30)
	on.draw_circle(c + Vector2(0, 2), 14, Color("#00000050"), true, -1.0, true)
	on.draw_circle(c, 13, _lit(GOLD), true, -1.0, true)
	on.draw_circle(c, 11, Color("#13233f"), true, -1.0, true)
	if locked:
		on.draw_arc(c + Vector2(0, -1.5), 3.8, PI, TAU, 12, _lit(Color("#d8dde6")), 2.2, true)
		on.draw_rect(Rect2(c + Vector2(-5.5, -1.5), Vector2(11, 8)), _lit(Color("#d8dde6")))
		on.draw_circle(c + Vector2(0, 2.2), 1.6, Color("#13233f"), true, -1.0, true)
		on.draw_set_transform(Vector2.ZERO)
		return
	on.draw_line(c + Vector2(-5.5, 0), c + Vector2(5.5, 0), _lit(Color("#f3d58a")), 3.0, true)
	on.draw_line(c + Vector2(0, -5.5), c + Vector2(0, 5.5), _lit(Color("#f3d58a")), 3.0, true)
	on.draw_set_transform(Vector2.ZERO)
