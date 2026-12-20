extends Control
## The player's medallion: a gilded ring around a disc in the banner colour
## with the chosen arma (emblem) on it, and the player level on a small
## red seal at the bottom. Used on the profile plaque and the profile page.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

var portrait := false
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
	if portrait:
		_draw_portrait(c, d)
	else:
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

## Cropped from our painted captain. The player's personal seal remains visible.
func _draw_portrait(c: Vector2, d: float) -> void:
	var pic := preload("res://assets/ui/characters/kaptan_boy.webp")
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	draw_circle(c + Vector2(1, 3), d * 0.48, Color("120d0abb"), true, -1, true)
	for layer in [[0.475,"42210f"],[0.458,"f7d687"],[0.441,"986335"],[0.415,"ffe5a4"],[0.397,"3a2116"],[0.38,"c6a56a"]]:
		draw_circle(c, d * layer[0], Color(layer[1]), true, -1, true)
	for i in 80:
		var dir := Vector2.from_angle(TAU * i / 80.0)
		vertices.append(c + dir * d * 0.38)
		uv.append(Vector2(0.51, 0.147) + dir * Vector2(0.283, 0.1415))
		if i % 2 == 0:
			draw_circle(c + dir * d * 0.429, d * 0.008, Color("ffdc87"))
	draw_colored_polygon(vertices, Color.WHITE, uv, pic)
	for dir in [Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		var at: Vector2 = c + dir * d * 0.44
		for gem in [[0.075,"472a17"],[0.062,"ffdb82"],[0.045,"0d6369"],[0.026,"62e6e2"]]:
			var size: float = d * gem[0]
			draw_colored_polygon(PackedVector2Array([at+Vector2.UP*size,at+Vector2.RIGHT*size,at+Vector2.DOWN*size,at+Vector2.LEFT*size]), Color(gem[1]))
	if _tex:
		var seal := c + Vector2(0.31,0.295) * d
		draw_circle(seal, d * 0.132, Color("edc877"), true, -1, true)
		draw_circle(seal, d * 0.113, color, true, -1, true)
		draw_texture_rect(_tex, Rect2(seal - Vector2.ONE*d*0.092, Vector2.ONE*d*0.184), false)
