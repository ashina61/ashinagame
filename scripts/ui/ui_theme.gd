extends RefCounted
## One place for the look of every panel, button and text in Payitaht.
## Sizes are in logical pixels of the 1280x720 reference view; on a phone the
## view is scaled about 1.5x, so 20 here is ~30 physical pixels.

const C_BG := Color("241a14fa")
const C_ROW := Color("33251cf5")
const C_BORDER := Color("b6885a")
const C_TEXT := Color("f7e6c9")
const C_MUTED := Color("d3bf9c")
const C_ACCENT := Color("e5b76d")
const C_WARN := Color("ee9a78")
const C_PRIMARY := Color("a0523a")
const C_SECONDARY := Color("423027")

## Smallest text anywhere in the game; captions and hints use this.
const SIZE_SMALL := 20
const SIZE_BODY := 23
const SIZE_BUTTON := 24
const SIZE_TITLE := 30

const FONT_DIR := "res://assets/fonts/"

static var _theme: Theme
static var _fonts: Dictionary = {}

static func body_font() -> Font:
	return _font("sans500", ["alegreya-sans-latin-500-normal.woff2", "alegreya-sans-latin-ext-500-normal.woff2"])

static func bold_font() -> Font:
	return _font("sans700", ["alegreya-sans-latin-700-normal.woff2", "alegreya-sans-latin-ext-700-normal.woff2"])

static func title_font() -> Font:
	return _font("serif700", ["alegreya-latin-700-normal.woff2", "alegreya-latin-ext-700-normal.woff2"])

## Latin and Latin-Extended (ç ğ ı İ ş) ship as two files; the second is a fallback.
static func _font(key: String, files: Array) -> Font:
	if not _fonts.has(key):
		var main := load(FONT_DIR + files[0]) as FontFile
		var ext := load(FONT_DIR + files[1]) as FontFile
		if main == null:
			_fonts[key] = ThemeDB.fallback_font
		else:
			main.fallbacks = [ext] if ext else []
			# Lining, equal-width digits: prices and timers line up and do not jump.
			var v := FontVariation.new()
			v.base_font = main
			v.opentype_features = {
				TextServerManager.get_primary_interface().name_to_tag("lnum"): 1,
				TextServerManager.get_primary_interface().name_to_tag("tnum"): 1,
			}
			_fonts[key] = v
	return _fonts[key]

static func build() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = SIZE_BODY
	t.set_color("font_color", "Label", C_TEXT)
	t.set_font("font", "Button", bold_font())
	t.set_font_size("font_size", "Button", SIZE_BUTTON)
	_style_button(t, "Button", C_SECONDARY, Color("956b48"))
	t.set_color("font_color", "Button", C_TEXT)
	t.set_color("font_hover_color", "Button", Color("fff4e4"))
	t.set_color("font_pressed_color", "Button", C_TEXT)
	t.set_color("font_disabled_color", "Button", Color("cdb999"))
	# Touch-sized slider: thick rail and a 40 px grabber.
	var rail := box(Color("1b1410"), Color("5d4532"), 1, 6)
	rail.content_margin_top = 6
	rail.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", rail)
	t.set_stylebox("grabber_area", "HSlider", box(Color("c98d47"), Color("c98d47"), 0, 6))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(Color("d9a054"), Color("d9a054"), 0, 6))
	t.set_icon("grabber", "HSlider", _knob(40, Color("f0d29b")))
	t.set_icon("grabber_highlight", "HSlider", _knob(40, Color("fff0cf")))
	t.set_stylebox("background", "ProgressBar", box(Color("1b1410"), Color("5d4532"), 1, 5))
	t.set_stylebox("fill", "ProgressBar", box(Color("d9a54f"), Color("d9a54f"), 0, 5))
	# Text fields: dark inset with a gold edge when focused.
	var field := box(Color("1b1410"), Color("5d4532"), 1, 6)
	field.content_margin_left = 12
	field.content_margin_right = 12
	t.set_stylebox("normal", "LineEdit", field)
	var field_focus := field.duplicate()
	field_focus.border_color = Color("d9a54f")
	field_focus.set_border_width_all(2)
	t.set_stylebox("focus", "LineEdit", field_focus)
	t.set_color("font_color", "LineEdit", C_TEXT)
	t.set_color("font_placeholder_color", "LineEdit", Color("8f7b5f"))
	t.set_color("caret_color", "LineEdit", Color("f0d29b"))
	# Wider scroll bar that a thumb can catch.
	t.set_stylebox("scroll", "VScrollBar", box(Color("1b141080"), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("grabber", "VScrollBar", box(Color("8a6845"), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(Color("a98257"), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(Color("c49a6a"), Color(0, 0, 0, 0), 0, 6))
	t.set_constant("separation", "HSeparator", 12)
	t.set_stylebox("separator", "HSeparator", _line(Color("5d4532")))
	_theme = t
	return t

static func _style_button(t: Theme, type: String, base: Color, border: Color) -> void:
	t.set_stylebox("normal", type, box(base, border, 1, 8))
	t.set_stylebox("hover", type, box(base.lightened(0.08), border.lightened(0.2), 1, 8))
	t.set_stylebox("pressed", type, box(base.darkened(0.15), border, 1, 8))
	t.set_stylebox("disabled", type, box(Color("382d25"), Color("6b543d"), 1, 8))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())

static func box(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(radius)
	b.content_margin_left = 12
	b.content_margin_right = 12
	b.content_margin_top = 6
	b.content_margin_bottom = 6
	b.anti_aliasing = true
	return b

static func label(text: String, size: int, color: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", maxi(size, SIZE_SMALL))
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l

static func title(text: String, size := SIZE_TITLE) -> Label:
	return label(text, size, C_TEXT, title_font())

static func button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if primary:
		b.add_theme_stylebox_override("normal", box(C_PRIMARY, Color("d7a371"), 1, 8))
		b.add_theme_stylebox_override("hover", box(C_PRIMARY.lightened(0.08), Color("ecc49c"), 1, 8))
		b.add_theme_stylebox_override("pressed", box(C_PRIMARY.darkened(0.15), Color("d7a371"), 1, 8))
	return b

static func _knob(size: int, color: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var a := clampf(size * 0.5 - 1.0 - d, 0.0, 1.0)
			var rim := d > size * 0.5 - 4.0
			var col := Color("6b4a2c") if rim else color
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)

static func _line(color: Color) -> StyleBoxLine:
	var l := StyleBoxLine.new()
	l.color = color
	l.thickness = 2
	return l
