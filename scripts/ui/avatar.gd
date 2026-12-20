extends Control
## The player's medallion: a gilded ring around a disc in the banner colour
## with the chosen arma (emblem) on it, and the player level on a small
## red seal at the bottom. Used on the profile plaque and the profile page.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

var emblem := "hilal":
	set(v):
		emblem = v
		_tex = load(UiTheme.art_path("res://assets/ui/emblems/%s.svg" % v)) if ResourceLoader.exists(UiTheme.art_path("res://assets/ui/emblems/%s.svg" % v)) else null
		queue_redraw()
var color := Color("a0523a"):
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
var _ring: Texture2D

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem = "hilal"

func _ready() -> void:
	var path := UiTheme.art_path(UiTheme.FRAME_DIR + "medallion_dark.svg")
	_ring = load(path) if ResourceLoader.exists(path) else null

func _draw() -> void:
	var d := minf(size.x, size.y)
	var box := Rect2((size - Vector2(d, d)) * 0.5, Vector2(d, d))
	var c := box.get_center() + Vector2(0, -d * 0.03)
	if chosen:
		draw_circle(c, d * 0.53, Color("ffe28a"), true, -1.0, true)
	if _ring:
		draw_texture_rect(_ring, box, false)
	draw_circle(c, d * 0.36, color, true, -1.0, true)
	draw_circle(c, d * 0.36, color.lightened(0.35), false, 2.0, true)
	if _tex:
		var s := d * 0.5
		draw_texture_rect(_tex, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)
	if level > 0:
		var font := UiTheme.bold_font()
		var fs := int(maxf(14.0, d * 0.22))
		var text := str(level)
		var w := maxf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12.0, d * 0.34)
		var seal := Rect2(Vector2(c.x - w * 0.5, box.end.y - fs - 6.0), Vector2(w, fs + 6.0))
		draw_style_box(UiTheme.box(Color("c8442c"), Color("f3d58a"), 2, int(seal.size.y * 0.5)), seal)
		draw_string_outline(font, Vector2(seal.position.x, seal.end.y - 5.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, 4, Color("3a1008"))
		draw_string(font, Vector2(seal.position.x, seal.end.y - 5.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color("fff3df"))
