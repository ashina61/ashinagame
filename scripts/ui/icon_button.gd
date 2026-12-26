extends Button
## A square button of the map: a plain face with the icon (scripts/ui/bars.gd),
## an outlined caption under it, a count badge, a springy press and a pulsing
## edge when it wants attention. Everything is drawn here; the
## Button's own text stays (for code and tests) but is invisible.
## Icon: assets/ui/icons/<name>.png if delivered, else the SVG (UiTheme.icon).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Bars := preload("res://scripts/ui/bars.gd")
const CAPTION_H := 22.0

var badge := "":
	set(v):
		if badge != v:
			badge = v
			queue_redraw()
var badge_gold := false
var attention := false:
	set(v):
		attention = v
		set_process(v)
		queue_redraw()
## Red: the button for the view you are in, or the main action.
var active := false:
	set(v):
		active = v
		queue_redraw()
## Face colour: "" or "dark" (lacivert), "teal"; red when active.
var tone := "":
	set(v):
		tone = v
		queue_redraw()
## Short word under the disc; empty means the Button text. The full text
## (e.g. "Yükselt · 18 dk") stays in text for code and the tooltip.
var caption := "":
	set(v):
		caption = v
		queue_redraw()
## Off for a lone round button (settings) that needs no word under it.
var show_caption := true:
	set(v):
		show_caption = v
		queue_redraw()
## A long gilded button (icon, then the full text) instead of a medallion:
## the one big action of a card, e.g. "Yükselt · 12 dk".
var wide := false:
	set(v):
		wide = v
		queue_redraw()
## A wide button in green enamel: the one thing to press on an upright sheet.
var green := false:
	set(v):
		if green != v:
			green = v
			queue_redraw()
## The menu bar of an upright phone: "tab" is a picture with a word in a sunk panel of
## the bar, "hero" the turned medallion in its middle that rises over the edge,
## "coin" a small round one that floats over the map, without a word.
var look := "":
	set(v):
		look = v
		show_caption = v != "coin"
		queue_redraw()
var icon_name := ""
var _icon: Texture2D
var _time := 0.0
var _tween: Tween
## Wide-button frames, made once: a texture loaded inside _draw is not on the GPU
## yet and the first frame drew a blank white box (the "white Yükselt" bug).
var _wide_frames := {}

static func make(node_name: String, icon_id: String, caption: String, tile := Vector2(84, 100)) -> Button:
	var b: Button = new()
	b.name = node_name
	b.text = caption
	b.set_icon_name(icon_id)
	b.custom_minimum_size = tile
	return b

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	focus_mode = Control.FOCUS_NONE
	flat = true
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, Color(0, 0, 0, 0))
	add_theme_constant_override("outline_size", 0)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	set_process(false)

func _ready() -> void:
	for f in ["button_primary", "button_primary_pressed", "button_disabled"]:
		_wide_frames[f] = UiTheme.frame(f)
	resized.connect(func(): pivot_offset = Vector2(size.x * 0.5, size.y * 0.5 if wide else _disc() * 0.5))
	pivot_offset = Vector2(size.x * 0.5, size.y * 0.5 if wide else _disc() * 0.5)
	button_down.connect(func(): _spring(0.86, 0.07))
	button_up.connect(func(): _spring(1.0, 0.3))
	mouse_entered.connect(func(): if not disabled: _spring(1.06, 0.12))
	mouse_exited.connect(func(): _spring(1.0, 0.15))

func set_icon_name(id: String) -> void:
	icon_name = id
	_icon = Bars.icon(id) if id.begins_with("bar:") else UiTheme.icon(id)
	queue_redraw()

func _spring(to: float, time: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE * to, time)

## The medallion rises over the edge of the bar and is pressed there too.
func _has_point(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(at) or (look == "hero" and at.distance_to(Vector2(size.x * 0.5, HERO_AT)) < 60.0)

const HERO_AT := 26.0

## Is this point of the screen on it? For the map under it.
func covers(at: Vector2) -> bool:
	return _has_point(get_global_transform().affine_inverse() * at)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw_wide() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var frame := "button_disabled" if disabled else ("button_primary_pressed" if button_pressed or is_pressed() else "button_primary")
	if green and not disabled:
		frame = "green"
		if not _wide_frames.has(frame):
			var skin := preload("res://scripts/ui/tall_skin.gd")
			_wide_frames[frame] = skin.key(skin.GREEN)
	if not _wide_frames.has(frame):
		_wide_frames[frame] = UiTheme.frame(frame)
	draw_style_box(_wide_frames[frame], r)
	var font := UiTheme.title_font()
	var fs := int(clampf(size.y * 0.4, 16.0, 26.0))
	var words := text
	var s := size.y * 0.56
	var tw := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while tw + s + 30.0 > size.x and fs > 13:
		fs -= 1
		tw = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x0 := (size.x - (s + 8.0 + tw)) * 0.5
	var mid := size.y * 0.5 - 2.0
	if _icon:
		draw_texture_rect(_icon, Rect2(Vector2(x0, mid - s * 0.5), Vector2(s, s)), false, Color(1, 1, 1, 0.5) if disabled else Color.WHITE)
	var col := Color("cdb999") if disabled else Color("fff3df")
	var base := Vector2(x0 + s + 8.0, mid + fs * 0.36)
	draw_string_outline(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color("140c07"))
	draw_string(font, base, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _disc() -> float:
	return minf(size.x, size.y - (CAPTION_H if show_caption else 0.0))

func _draw() -> void:
	if wide:
		_draw_wide()
		return
	var d := _disc()
	var face := Rect2(Vector2((size.x - d) * 0.5, 0), Vector2(d, d)).grow(-1.0)
	var c := face.get_center()
	if look == "":
		if attention:
			var a := 0.5 + 0.5 * sin(_time * 4.5)
			draw_style_box(UiTheme.box(Color(1.0, 0.72, 0.3, 0.25 + 0.4 * a), Color.TRANSPARENT, 0, int(d * 0.27)), face.grow(3.0 + 2.0 * a))
		Bars.tile(self, face, "off" if disabled else ("red" if active else ("teal" if tone == "teal" else "")), int(d * 0.24))
	elif look == "tab":
		var pan := Rect2(Vector2(2, 0), size - Vector2(4, 0))
		if attention:
			draw_style_box(UiTheme.box(Color(1.0, 0.76, 0.34, 0.16 + 0.22 * (0.5 + 0.5 * sin(_time * 4.5))), Color.TRANSPARENT, 0, 18), pan.grow(1.0))
		Bars.stretch(self, "goz", pan, 24.0, Color(1.35, 1.3, 1.2) if is_pressed() else Color.WHITE)
	else:
		var wide_ := 122.0 if look == "hero" else size.x
		c = Vector2(size.x * 0.5, HERO_AT if look == "hero" else size.y * 0.5)
		Bars.glow(self, c + Vector2(0, wide_ * 0.09), Vector2(wide_, wide_) * 0.53, Color(0, 0, 0, 0.5))
		draw_texture_rect(Bars.piece("madalyon" if look == "hero" else "sikke"), Rect2(c - Vector2(wide_, wide_) * 0.5, Vector2(wide_, wide_)), false,
			Color(1.2, 1.17, 1.1) if is_pressed() else Color.WHITE)
	if _icon:
		var s := d * 0.78
		if look == "tab":
			s = 60.0
			c.y = 33.0
		elif look == "hero":
			s = 84.0
		elif look == "coin":
			s = size.x * 0.62
		var tint := Color(1, 1, 1, 0.45) if disabled else Color.WHITE
		if look != "":   # it stands on the bar, so it throws a shadow
			Bars.glow(self, c + Vector2(0, s * 0.46), Vector2(s * 0.46, 9), Color(0, 0, 0, 0.55))
		draw_texture_rect(_icon, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, tint)
	var font := UiTheme.bold_font()
	if show_caption:
		var fs := 19 if look != "" else 17
		var y := size.y - 11.0 if look == "tab" else size.y - 8.0 if look == "hero" else d + CAPTION_H - 5.0
		if look == "hero":
			var plate := font.get_string_size(caption if caption != "" else text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 34.0
			Bars.stretch(self, "kunye", Rect2((size.x - plate) * 0.5, size.y - 31.0, plate, 32.0), 15.0)
		var col := Color("cdb999") if disabled else Color("fff3df")
		var words := caption if caption != "" else text
		draw_string_outline(font, Vector2(-20, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x + 40, fs, 6, Color("0a1526"))
		if look == "hero":
			col = Color("ffe39a")
		draw_string(font, Vector2(-20, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x + 40, fs, col)
	if badge != "":
		var bfs := 15
		var w := maxf(font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, bfs).x + 12.0, 22.0)
		var at := Vector2(size.x - w * 0.8, -4.0) if look == "coin" else Vector2(minf(c.x + 17.0, size.x - w - 6.0), 5.0) if look != "" else Vector2(face.end.x - w * 0.72, -6.0)
		var fill := Bars.LINE if badge_gold else Color("d23f2c")
		draw_style_box(UiTheme.box(fill, Bars.NIGHT, 2, 11), Rect2(at, Vector2(w, 22.0)))
		draw_string(font, at + Vector2(0, 16.5), badge, HORIZONTAL_ALIGNMENT_CENTER, w, bfs, Bars.NIGHT if badge_gold else Color.WHITE)
