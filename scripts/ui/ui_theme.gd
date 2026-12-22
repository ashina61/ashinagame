extends RefCounted
## One place for the look of every panel, button and text in Payitaht.
## Sizes are in logical pixels of the 1280x720 reference view; on a phone the
## view is scaled about 1.5x, so 20 here is ~30 physical pixels.

const C_BG := Color("13233ffa")
const C_ROW := Color("1d3157f5")
const C_BORDER := Color("c89a4a")
const C_TEXT := Color("f7e6c9")
const C_MUTED := Color("d3bf9c")
const C_ACCENT := Color("e5b76d")
const C_WARN := Color("ee9a78")
const C_PRIMARY := Color("c8442c")
const C_SECONDARY := Color("1f6a78")
## İznik: lacivert zemin, turkuaz ve mercan çini, altın.
const C_NAVY := Color("13233f")
const C_TURQ := Color("2a9d9f")
const C_CORAL := Color("c8442c")
const C_GOLD := Color("e2b456")
const C_CREAM := Color("f6ecd6")
const C_INK := Color("3b2412")

## Smallest text anywhere in the game; captions and hints use this.
const SIZE_SMALL := 20
const SIZE_BODY := 23
const SIZE_BUTTON := 24
const SIZE_TITLE := 30

const FONT_DIR := "res://assets/fonts/"

static var _theme: Theme
static var _icons: Dictionary = {}

const ICON_DIR := "res://assets/ui/icons/"
const FRAME_DIR := "res://assets/ui/frames/"
const FrameBox := preload("res://scripts/ui/frame_box.gd")
## Slices (logical px: left, top, right, bottom) and content padding of each frame.
const FRAMES := {
	"capsule": {"slice": [22, 12, 22, 12], "pad": [10, 4, 16, 4]},
	"panel": {"slice": [32, 32, 32, 32], "pad": [22, 16, 22, 16]},
	"row": {"slice": [10, 10, 10, 10], "pad": [12, 8, 12, 8]},
	"button": {"slice": [14, 12, 14, 16], "pad": [12, 8, 12, 12]},
	"button_pressed": {"slice": [14, 12, 14, 16], "pad": [12, 11, 12, 9]},
	"button_primary": {"slice": [14, 12, 14, 16], "pad": [12, 8, 12, 12]},
	"button_primary_pressed": {"slice": [14, 12, 14, 16], "pad": [12, 11, 12, 9]},
	"button_disabled": {"slice": [14, 12, 14, 16], "pad": [12, 8, 12, 12]},
	"ribbon": {"slice": [40, 4, 40, 4], "pad": [46, 6, 46, 10]},
	"scroll": {"slice": [20, 14, 20, 14], "pad": [22, 8, 22, 8]},
	"plaque": {"slice": [12, 12, 12, 12], "pad": [12, 4, 14, 10]},
	"sheet": {"slice": [10, 13, 10, 10], "pad": [14, 16, 14, 8]},
	"card": {"slice": [14, 14, 14, 14], "pad": [8, 8, 8, 10]},
	"card_locked": {"slice": [14, 14, 14, 14], "pad": [8, 8, 8, 10]},
}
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
	t.set_constant("outline_size", "Label", 3)
	t.set_color("font_outline_color", "Label", Color("140c07"))
	t.set_font("font", "Button", bold_font())
	t.set_font_size("font_size", "Button", SIZE_BUTTON)
	_style_button(t, "Button", C_SECONDARY, Color("956b48"))
	t.set_color("font_color", "Button", C_TEXT)
	t.set_color("font_hover_color", "Button", Color("fff4e4"))
	t.set_color("font_pressed_color", "Button", C_TEXT)
	t.set_color("font_disabled_color", "Button", Color("cdb999"))
	# Touch-sized slider: thick rail and a 40 px grabber.
	var rail := box(Color("0b1629"), Color("3d557d"), 1, 6)
	rail.content_margin_top = 6
	rail.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", rail)
	t.set_stylebox("grabber_area", "HSlider", box(Color("c98d47"), Color("c98d47"), 0, 6))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(Color("d9a054"), Color("d9a054"), 0, 6))
	t.set_icon("grabber", "HSlider", _knob(40, Color("f0d29b")))
	t.set_icon("grabber_highlight", "HSlider", _knob(40, Color("fff0cf")))
	t.set_stylebox("background", "ProgressBar", box(Color("0b1629"), Color("3d557d"), 1, 5))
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
	t.set_stylebox("scroll", "VScrollBar", box(Color("0b162980"), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("grabber", "VScrollBar", box(Color("3f6f9a"), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(Color("5689b4"), Color(0, 0, 0, 0), 0, 6))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(Color("2a9d9f"), Color(0, 0, 0, 0), 0, 6))
	t.set_constant("separation", "HSeparator", 12)
	t.set_stylebox("separator", "HSeparator", _line(Color("3d557d")))
	_theme = t
	return t

static func _style_button(t: Theme, type: String, _base: Color, _border: Color) -> void:
	t.set_stylebox("normal", type, frame("button"))
	t.set_stylebox("hover", type, frame("button"))
	t.set_stylebox("pressed", type, frame("button_pressed"))
	t.set_stylebox("disabled", type, frame("button_disabled"))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
	t.set_constant("outline_size", type, 4)
	t.set_color("font_outline_color", type, Color("1a0f08"))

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
static func card() -> StyleBox:
	return frame("panel")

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
	if color.get_luminance() > 0.37:
		outline(l, 3, Color("0c1726a8"))
	if font:
		l.add_theme_font_override("font", font)
	return l

static func title(text: String, size := SIZE_TITLE) -> Label:
	var heading := label(text, size, C_TEXT, title_font())
	outline(heading, 4)
	return heading

static func button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	if primary:
		b.set_meta("primary", true)
		b.add_theme_stylebox_override("normal", frame("button_primary"))
		b.add_theme_stylebox_override("hover", frame("button_primary"))
		b.add_theme_stylebox_override("pressed", frame("button_primary_pressed"))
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

## Upright phones get their own reference view (600 wide), so letters keep the
## size they have on a landscape phone. Every screen asks tall() for its layout.
const WIDE_VIEW := Vector2i(1280, 720)
const TALL_VIEW := Vector2i(600, 1067)

static func tall(view: Vector2) -> bool:
	return view.y > view.x

static func apply_phone_scale(win: Window) -> void:
	var upright := tall(Vector2(win.size))
	var base := TALL_VIEW if upright else WIDE_VIEW
	if win.content_scale_size != base:
		win.content_scale_size = base
	if upright:
		win.content_scale_factor = 1.0
		return
	var f := phone_scale(screen_height_dp(win))
	if not is_equal_approx(win.content_scale_factor, f):
		win.content_scale_factor = f

## A painted frame as a StyleBox (nine-slice of a 2x picture). A PNG with the
## same name in assets/ui/frames/ (also 2x) replaces the SVG placeholder.
static func painted(texture: Texture2D, edges: Array, padding: Array) -> StyleBox:
	var sb := FrameBox.new()
	sb.texture = texture
	sb.slice = edges
	sb.content_margin_left = padding[0]
	sb.content_margin_top = padding[1]
	sb.content_margin_right = padding[2]
	sb.content_margin_bottom = padding[3]
	return sb

static func frame(name: String, fit := false) -> StyleBox:
	if name.begins_with("medallion"):   # round buttons of old: the square face of the bars
		return load("res://scripts/ui/bars.gd").tile_box("teal" if name.ends_with("teal") else "", 14)
	if name == "ribbon":
		return painted(preload("res://assets/ui/iznik/baslik.webp"), [30, 8, 30, 8], [42, 6, 42, 10])
	if name == "row":
		return painted(preload("res://assets/ui/iznik/satir.webp"), [14, 10, 14, 10], [15, 8, 16, 8])
	if name == "capsule":
		return painted(preload("res://assets/ui/iznik_hud/kaynaklar.webp"), [15, 8, 15, 8], [10, 4, 16, 4])
	var path := art_path(FRAME_DIR + name + ".svg")
	if not ResourceLoader.exists(path):
		return box(C_BG, C_BORDER, 1, 8)
	var sb: StyleBox = FrameBox.new()
	sb.texture = load(path)
	sb.fit = fit
	var spec: Dictionary = FRAMES.get(name, {"slice": [0, 0, 0, 0], "pad": [0, 0, 0, 0]})
	sb.slice = spec["slice"]
	var pad: Array = spec["pad"]
	sb.content_margin_left = pad[0]
	sb.content_margin_top = pad[1]
	sb.content_margin_right = pad[2]
	sb.content_margin_bottom = pad[3]
	return sb

## Outlined, game-like text (white or gold with a dark rim).
static func outline(c: Control, size := 5, color := Color("1a0f08")) -> void:
	c.add_theme_constant_override("outline_size", size)
	c.add_theme_color_override("font_outline_color", color)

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

## Picture of a resource: kereste, mermer, akce, nufus and the three luxuries.
const RESOURCE_ICONS := {"kereste": "wood", "mermer": "marble", "akce": "gold", "nufus": "population"}

static func resource_icon(res: String) -> Texture2D:
	if res == "ilim":
		return icon("ilim")
	var path := art_path("res://assets/ui/%s.svg" % RESOURCE_ICONS.get(res, res))
	return load(path) if ResourceLoader.exists(path) else null

## A price as pictures and numbers ("[kereste] 1.2k  [mermer] 340  [kum saati] 18 dk").
## A resource the city cannot pay turns coral (not for a reward). seconds < 0 leaves the time out.
static func cost_row(cost: Dictionary, font_size := 20, seconds := -1, light := true, reward := false) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Cost"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	var ink := Color("fff3df") if light else C_INK
	for res in cost:
		var need := int(cost[res])
		if need <= 0:
			continue
		var short := not reward and GameState.amount(res) < need
		row.add_child(_pic_amount(resource_icon(res), GameState.format_amount(need),
			Color("ff8a6a") if short and light else (C_CORAL if short else ink), font_size, light, ("Gain_" if reward else "Need_") + res))
	if seconds >= 0:
		row.add_child(_pic_amount(icon("sure"), GameState.format_duration(seconds), ink, font_size, light, "Time"))
	return row

static func _pic_amount(tex: Texture2D, text: String, color: Color, font_size: int, light: bool, node_name: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.name = node_name
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 3)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.custom_minimum_size = Vector2.ONE * (font_size + 6)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(pic)
	var l := label(text, font_size, color, bold_font())
	l.name = "Amount"
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if light:
		outline(l, 5)
	h.add_child(l)
	return h
