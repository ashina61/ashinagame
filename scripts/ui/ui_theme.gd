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
static var _icons: Dictionary = {}

const ICON_DIR := "res://assets/ui/icons/"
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
	t.set_stylebox("normal", type, raised(base, border))
	t.set_stylebox("hover", type, raised(base.lightened(0.08), border.lightened(0.2)))
	t.set_stylebox("pressed", type, raised(base.darkened(0.15), border, true))
	t.set_stylebox("disabled", type, box(Color("382d25"), Color("6b543d"), 1, 8))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())

## A button that stands up from the panel: a darker lip under it, a light top
## edge, and pressed it sinks (the lip moves to the top).
static func raised(base: Color, border: Color, pressed := false) -> StyleBoxFlat:
	var b := box(base, border, 1, 8)
	if pressed:
		b.border_width_top = 3
		b.border_color = base.darkened(0.45)
		b.content_margin_top = 8
		b.content_margin_bottom = 4
	else:
		b.border_width_bottom = 3
		b.border_color = border
		b.shadow_color = Color(0, 0, 0, 0.28)
		b.shadow_size = 3
		b.shadow_offset = Vector2(0, 2)
	return b

## The window style: dark wood-brown card with a bronze edge and a soft shadow.
static func card() -> StyleBoxFlat:
	var b := box(C_BG, C_BORDER, 2, 12)
	b.shadow_color = Color(0, 0, 0, 0.5)
	b.shadow_size = 18
	b.shadow_offset = Vector2(0, 6)
	return b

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
		b.add_theme_stylebox_override("normal", raised(C_PRIMARY, Color("6e3424")))
		b.add_theme_stylebox_override("hover", raised(C_PRIMARY.lightened(0.08), Color("7e3c2a")))
		b.add_theme_stylebox_override("pressed", raised(C_PRIMARY.darkened(0.15), Color("6e3424"), true))
	return b

## Phones: the 1280x720 design is shrunk to fit a ~390 dp tall screen, which makes
## text about 12 dp. A short screen gets a larger content scale instead, so body
## text stays near 15 dp and buttons near 40 dp; tablets and desktops keep 1.0.
const PHONE_TARGET_DP := 470.0
const PHONE_MAX_SCALE := 1.3

static func screen_height_dp(win: Window) -> float:
	var px := float(win.size.y)
	if OS.has_feature("mobile"):
		var dpi := float(DisplayServer.screen_get_dpi())
		if dpi > 0.0:
			return px * 160.0 / dpi
	return px

static func phone_scale(height_dp: float) -> float:
	if height_dp <= 0.0:
		return 1.0
	return clampf(PHONE_TARGET_DP / height_dp, 1.0, PHONE_MAX_SCALE)

static func apply_phone_scale(win: Window) -> void:
	var f := phone_scale(screen_height_dp(win))
	if not is_equal_approx(win.content_scale_factor, f):
		win.content_scale_factor = f

## A button icon by name. A painted PNG with the same name, once delivered,
## wins over the SVG placeholder: no code change is needed to swap art.
static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load(art_path(ICON_DIR + id + ".svg")) if ResourceLoader.exists(art_path(ICON_DIR + id + ".svg")) else null
	return _icons[id]

## For any SVG placeholder path: the PNG (or WebP) of the same name if it exists.
static func art_path(svg_path: String) -> String:
	if svg_path.ends_with(".svg"):
		var stem := svg_path.get_basename()
		for ext in [".png", ".webp"]:
			if ResourceLoader.exists(stem + ext):
				return stem + ext
	return svg_path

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
