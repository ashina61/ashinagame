extends RefCounted
## The name signs of the island and world maps: navy with a gold edge, red for
## the player's own places. `icon` may be null; `g` scales the whole sign.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

static func paint(on: CanvasItem, font: Font, at: Vector2, title: String, sub: String, icon: Texture2D, own: bool, g := 1.0, edge := Color("c79a45")) -> void:
	var big := roundi(21 * g)
	var small := roundi(16 * g)
	var pic := 32.0 * g if icon else 0.0
	var gap := 7.0 * g if icon else 0.0
	var words := maxf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x, font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x)
	var size := Vector2(words + pic + gap + 20 * g, 48 * g)
	var box := Rect2(at - Vector2(size.x * 0.5, 23 * g), size)
	var look := UiTheme.box(Color("8a2f22f0") if own else Color("13294af0"), Color("f0c060") if own else edge, 2, roundi(11 * g))
	look.shadow_color = Color(0, 0, 0, 0.35)
	look.shadow_size = 5
	on.draw_style_box(look, box)
	if icon:
		on.draw_texture_rect(icon, Rect2(box.position + Vector2(9 * g, 8 * g), Vector2.ONE * pic), false)
	var left := box.position.x + 10 * g + pic + gap
	_line(on, font, Vector2(left, at.y - 3 * g), words, title, big, Color("fff3df"), icon == null)
	_line(on, font, Vector2(left, at.y + 16 * g), words, sub, small, Color("ffd98a") if own else Color("d9c79e"), icon == null)

static func _line(on: CanvasItem, font: Font, at: Vector2, width: float, text: String, size: int, color: Color, centred: bool) -> void:
	on.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT, width + 1.0, size, color)
