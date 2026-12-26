extends Button
## A switch of the settings: an enamel medallion with a picture. Turquoise with a green seal when it
## is on, grey and crossed out when it is off. The word stands under it.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Bars := preload("res://scripts/ui/bars.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const DISC := 82.0

var caption := ""
## Whether it is on now.
var state: Callable
var _pic: Texture2D

static func make(node_name: String, icon_id: String, word: String, is_on: Callable, flip: Callable) -> Button:
	var b: Button = new()
	b.name = node_name
	b.caption = word
	b.state = is_on
	b._pic = Bars.icon("bar:" + icon_id)
	b.custom_minimum_size = Vector2(0, DISC + 34.0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func():
		flip.call()
		b.show_state())
	b.show_state()
	return b

func _init() -> void:
	flat = true
	set_meta("plain", true)
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		add_theme_color_override(s, Color.TRANSPARENT)
	add_theme_constant_override("outline_size", 0)
	for s in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())

## The word on the button is read by the tests and by screen readers; the picture says it to the eye.
func show_state() -> void:
	text = "Açık" if state.call() else "Kapalı"
	queue_redraw()

func _draw() -> void:
	var on := text == "Açık"
	var disc := Rect2(Vector2((size.x - DISC) * 0.5, 2), Vector2(DISC, DISC))
	draw_style_box(UiTheme.box(Color(0.2, 0.12, 0.05, 0.25), Color.TRANSPARENT, 0, 24), Rect2(disc.position + Vector2(0, 4), disc.size))
	draw_style_box(UiTheme.box(Color("8a5a1a") if on else Color("8b8069"), Color.TRANSPARENT, 0, 24), disc)
	draw_style_box(UiTheme.box(Color("f0cb74") if on else Color("b7ab90"), Color.TRANSPARENT, 0, 22), disc.grow(-1.5))
	var face := disc.grow(-5.0)
	draw_style_box(UiTheme.box(Color("125a60") if on else Color("6f6857"), Color.TRANSPARENT, 0, 19), face)
	draw_style_box(UiTheme.box(Color("1f8288") if on else Color("80786a"), Color.TRANSPARENT, 0, 19), Rect2(face.position, face.size * Vector2(1, 0.56)))
	if _pic:
		draw_texture_rect(_pic, disc.grow(-18.0), false, Color.WHITE if on else Color(0.86, 0.84, 0.8, 0.6))
	var seal := disc.end - Vector2(9, 11)
	draw_circle(seal, 15.0, Color("fff3df"), true, -1.0, true)
	draw_circle(seal, 12.5, Paper.GREEN if on else Paper.RED, true, -1.0, true)
	if on:
		draw_polyline(PackedVector2Array([seal + Vector2(-6, 0), seal + Vector2(-1.5, 4.5), seal + Vector2(6, -4.5)]), Color.WHITE, 3.4, true)
	else:
		draw_line(seal + Vector2(-4.5, -4.5), seal + Vector2(4.5, 4.5), Color.WHITE, 3.4, true)
		draw_line(seal + Vector2(-4.5, 4.5), seal + Vector2(4.5, -4.5), Color.WHITE, 3.4, true)
	var font := UiTheme.bold_font()
	var fs := 20
	while fs > 14 and font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 4.0:
		fs -= 1
	draw_string(font, Vector2(0, DISC + 27.0), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Paper.INK if on else Paper.MUTED)
