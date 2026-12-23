extends Control
## The player's portrait: a square in the banner colour with a gold edge and
## the chosen arma (emblem) on it, and the player level on a tag at the bottom. Used on the profile plaque and the profile page.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

var emblem := "hilal":
	set(v):
		emblem = v
		_tex = load(UiTheme.art_path("res://assets/ui/emblems/%s.svg" % v)) if ResourceLoader.exists(UiTheme.art_path("res://assets/ui/emblems/%s.svg" % v)) else null
		queue_redraw()
var color := Color("b3262b"):
	set(v):
		color = v
		queue_redraw()
## 0 hides the level seal.
var level := 0:
	set(v):
		level = v
		queue_redraw()
## A gold ring around a chosen medallion (profile page picker).
var chosen := false:
	set(v):
		chosen = v
		queue_redraw()
var _tex: Texture2D

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem = "hilal"

const Bars := preload("res://scripts/ui/bars.gd")

func _draw() -> void:
	var d := minf(size.x, size.y)
	var box := Rect2((size - Vector2(d, d)) * 0.5, Vector2(d, d)).grow(-d * 0.03)
	var c := box.get_center()
	var round := int(d * 0.2)
	if chosen:
		draw_style_box(UiTheme.box(Color("ffe28a"), Color.TRANSPARENT, 0, round + 3), box.grow(d * 0.03))
	draw_style_box(UiTheme.box(Bars.NIGHT, Bars.LINE, maxi(2, int(d * 0.028)), round), box)
	var inner := box.grow(-d * 0.055)
	draw_style_box(UiTheme.box(color.darkened(0.18), Color.TRANSPARENT, 0, int(round * 0.72)), inner)
	draw_style_box(UiTheme.box(color, Color.TRANSPARENT, 0, int(round * 0.72)), Rect2(inner.position, inner.size * Vector2(1.0, 0.58)))
	if _tex:
		var s := d * 0.62
		draw_texture_rect(_tex, Rect2(c - Vector2(s, s) * 0.5 - Vector2(0, d * 0.03 if level > 0 else 0.0), Vector2(s, s)), false)
	if level > 0:
		var font := UiTheme.bold_font()
		var fs := int(maxf(14.0, d * 0.19))
		var text := str(level)
		var w := maxf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16.0, d * 0.36)
		var tag := Rect2(Vector2(c.x - w * 0.5, box.end.y - fs - 1.0), Vector2(w, fs + 5.0))
		draw_style_box(UiTheme.box(Bars.LINE, Bars.NIGHT, 2, 7), tag)
		draw_string(font, Vector2(tag.position.x, tag.end.y - 5.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Bars.NIGHT)
