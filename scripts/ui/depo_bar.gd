extends Control
## What lies in the store, on one bar: how full it is, which part no raider can carry off
## (green, behind a shield) and which part lies open to him (amber).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const SAFE := Color("2f8f56")
const OPEN := Color("e0a03a")
const FULL := Color("b8442c")
const SHIELD := preload("res://assets/ui/iznik_10/siper.webp")

var _have := 0.0
var _cap := 1.0
var _safe := 0.0

func _init(high := 20.0) -> void:
	name = "Store"
	custom_minimum_size = Vector2(0, high)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_to(have: float, cap: float, safe: float) -> void:
	cap = maxf(cap, 1.0)
	if is_equal_approx(have, _have) and is_equal_approx(cap, _cap) and is_equal_approx(safe, _safe):
		return
	_have = have
	_cap = cap
	_safe = safe
	queue_redraw()

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var round_ := int(size.y * 0.5)
	draw_style_box(UiTheme.box(Color("d8c49a"), Color("b79a62"), 1, round_), r)
	var full := clampf(_have / _cap, 0.0, 1.0) * size.x
	var kept := clampf(_safe / _cap, 0.0, 1.0) * size.x
	if full > 1.0:
		var b := UiTheme.box(FULL if _have >= _cap else OPEN if _have > _safe else SAFE, Color.TRANSPARENT, 0, round_)
		draw_style_box(b, Rect2(1, 1, maxf(size.y - 2.0, full - 2.0), size.y - 2.0))
		if _have > _safe and kept > size.y:
			var g := UiTheme.box(SAFE, Color.TRANSPARENT, 0, round_)
			g.corner_radius_top_right = 0
			g.corner_radius_bottom_right = 0
			draw_style_box(g, Rect2(1, 1, kept - 1.0, size.y - 2.0))
	draw_rect(Rect2(kept - 1.0, 0, 2.0, size.y), Color("fff6e2"))
	var s := size.y + 8.0
	draw_texture_rect(SHIELD, Rect2(Vector2(clampf(kept - s * 0.5, 0.0, size.x - s), -4.0), Vector2(s, s)), false)
