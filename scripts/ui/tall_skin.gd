extends RefCounted
## The look of upright pages: a parchment sheet, white cards, dark ink, one green
## button for the main thing to do. Pages written for the dark landscape windows
## are repainted by dress(); new upright pages use the parts here directly.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const PAPER := Color("f1e4c8")
const CARD := Color("fffaf0")
const CARD_EDGE := Color("dcc59b")
const INK := Color("3b2412")
const MUTED := Color("745b38")
const HEAD := Color("70400f")
const GREEN := Color("2f8f4e")
const RED := Color("b23a26")
const NAVY := Color("1b3355")
const GOLD := Color("d9a441")
const TAB_NAMES := ["Tab_", "Branch_", "Help_", "Advisor_"]
const DANGER := ["Emin misin", "Oyunu sıfırla", "Bir seviye yık", "İptal", "Durdur", "Bitir"]

static var _theme: Theme
static var _boxes := {}

# --- Boxes ---------------------------------------------------------------------------

static func sheet(page: bool) -> StyleBoxFlat:
	var b := UiTheme.box(PAPER, GOLD, 3, 0 if page else 24)
	b.corner_radius_top_left = 26
	b.corner_radius_top_right = 26
	b.border_width_bottom = 0 if page else 3
	b.content_margin_left = 3
	b.content_margin_right = 3
	b.content_margin_top = 3
	b.content_margin_bottom = 0 if page else 8
	b.shadow_color = Color(0, 0, 0, 0.35)
	b.shadow_size = 14
	return b

static func bar() -> StyleBoxFlat:
	var b := UiTheme.box(NAVY, GOLD, 0, 0)
	b.corner_radius_top_left = 23
	b.corner_radius_top_right = 23
	b.border_width_bottom = 3
	b.content_margin_left = 74
	b.content_margin_right = 8
	b.content_margin_top = 5
	b.content_margin_bottom = 7
	return b

static func card(lit := false) -> StyleBoxFlat:
	var b := UiTheme.box(Color("fff1c9") if lit else CARD, GOLD if lit else CARD_EDGE, 3 if lit else 1, 16)
	b.border_width_bottom = 4 if lit else 3
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 11
	b.content_margin_bottom = 12
	return b

static func chip() -> StyleBoxFlat:
	var b := UiTheme.box(Color("efdfb9"), CARD_EDGE, 0, 14)
	b.content_margin_top = 3
	b.content_margin_bottom = 4
	return b

## A key of the keyboard: a flat face standing on a darker lip.
static func key(face: Color, state := "normal") -> StyleBoxFlat:
	var id := "%s|%s" % [face.to_html(), state]
	if _boxes.has(id):
		return _boxes[id]
	var down := state == "pressed"
	var b := UiTheme.box(face.darkened(0.12) if down else face, face.darkened(0.38), 0, 14)
	b.border_width_bottom = 1 if down else 5
	b.border_width_top = 0
	b.content_margin_top = 11 if down else 8
	b.content_margin_bottom = 9 if down else 12
	_boxes[id] = b
	return b

static func tab(on: bool) -> StyleBoxFlat:
	var b := UiTheme.box(NAVY if on else Color("e2d0a6"), GOLD if on else Color("cdb67f"), 2 if on else 1, 12)
	b.content_margin_left = 6
	b.content_margin_right = 6
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	return b

# --- Theme -----------------------------------------------------------------------------

static func theme() -> Theme:
	if _theme:
		return _theme
	var t: Theme = UiTheme.build().duplicate()
	t.set_color("font_color", "Label", INK)
	t.set_constant("outline_size", "Label", 0)
	var blue := Color("2b6f8f")
	t.set_stylebox("normal", "Button", key(blue))
	t.set_stylebox("hover", "Button", key(blue))
	t.set_stylebox("pressed", "Button", key(blue, "pressed"))
	t.set_stylebox("disabled", "Button", key(Color("cfc0a0")))
	t.set_color("font_color", "Button", Color("fffaf0"))
	t.set_color("font_hover_color", "Button", Color("fffaf0"))
	t.set_color("font_pressed_color", "Button", Color("fffaf0"))
	t.set_color("font_disabled_color", "Button", Color("6f6047"))
	t.set_constant("outline_size", "Button", 0)
	var rail := UiTheme.box(Color("e0cd9f"), Color("c9b27c"), 1, 8)
	rail.content_margin_top = 8
	rail.content_margin_bottom = 8
	t.set_stylebox("slider", "HSlider", rail)
	t.set_stylebox("grabber_area", "HSlider", UiTheme.box(GREEN, GREEN, 0, 8))
	t.set_stylebox("grabber_area_highlight", "HSlider", UiTheme.box(GREEN, GREEN, 0, 8))
	t.set_stylebox("background", "ProgressBar", UiTheme.box(Color("e0cd9f"), Color("c9b27c"), 1, 7))
	t.set_stylebox("fill", "ProgressBar", UiTheme.box(GREEN, GREEN, 0, 7))
	var field := UiTheme.box(Color("fffdf6"), Color("c9ab6c"), 2, 12)
	var focus := UiTheme.box(Color("fffdf6"), GREEN, 3, 12)
	for type in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", type, field)
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, INK)
		t.set_color("font_placeholder_color", type, Color("9a8460"))
		t.set_color("caret_color", type, INK)
	var line := StyleBoxLine.new()
	line.color = Color("d8c394")
	line.thickness = 2
	t.set_stylebox("separator", "HSeparator", line)
	_theme = t
	return t

# --- Repainting -------------------------------------------------------------------------

## A colour meant for a dark window, as ink on paper.
static func ink(c: Color) -> Color:
	if c.get_luminance() < 0.36:
		return c
	if c.s < 0.24:
		return INK
	if c.h > 0.22 and c.h < 0.5:
		return Color("23713c")
	if c.h >= 0.5 and c.h < 0.8:
		return Color("1f5a78")
	if c.h < 0.075 or c.h >= 0.8:
		return RED
	return HEAD if c.s > 0.38 else MUTED

static func dress(node: Node, top := true) -> void:
	if top:
		_seat_rows(node)
	for c in node.get_children():
		if c.has_meta("skinned"):
			continue
		if c is Label:
			_words(c, top)
		elif c is PanelContainer:
			_panel(c)
		elif c is Button:
			if _press(c):
				continue
		elif c is ProgressBar:
			c.remove_theme_stylebox_override("fill")
			c.remove_theme_stylebox_override("background")
			c.custom_minimum_size.y = maxf(c.custom_minimum_size.y, 16.0)
		dress(c, false)

## A loose line with a picture, or with words beside a button, stands on a card.
static func _seat_rows(body: Node) -> void:
	for row in body.get_children():
		if not row is HBoxContainer or not row.visible or row.has_meta("skinned") or row.name == "Empty":
			continue
		var kids: Array = row.get_children()
		var words := kids.any(func(k): return k is Label or k is VBoxContainer)
		if not kids.any(func(k): return k is TextureRect) and not (words and kids.any(func(k): return k is Button or k is HSlider)):
			continue
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", card())
		p.set_meta("skinned_card", true)
		var at: int = row.get_index()
		body.remove_child(row)
		p.add_child(row)
		body.add_child(p)
		body.move_child(p, at)

static func _words(l: Label, top: bool) -> void:
	if l.has_theme_color_override("font_color"):
		l.add_theme_color_override("font_color", ink(l.get_theme_color("font_color")))
	l.add_theme_constant_override("outline_size", 0)
	if top:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if l.has_theme_stylebox_override("normal"):
		var look := l.get_theme_stylebox("normal")
		if look is StyleBoxFlat and look.bg_color.a < 0.5:
			return   # a striped table cell
		if not look is StyleBoxFlat or look.bg_color.get_luminance() < 0.4:
			l.add_theme_stylebox_override("normal", chip())

static func _panel(p: PanelContainer) -> void:
	if not p.has_theme_stylebox_override("panel"):
		return
	var look := p.get_theme_stylebox("panel")
	if look is StyleBoxFlat:
		if look.bg_color.get_luminance() < 0.4 and look.bg_color.a > 0.2:
			p.add_theme_stylebox_override("panel", card(look.border_color.is_equal_approx(Color("f0c060"))))
	elif "slice" in look and look.texture and not look.texture.resource_path.contains("card"):
		p.add_theme_stylebox_override("panel", card())

## True: a plain text button, nothing inside to repaint.
static func _press(b: Button) -> bool:
	if b.get_script() != null:
		return true
	var n := String(b.name)
	var main: bool = b.has_meta("primary")
	if TAB_NAMES.any(func(x): return n.begins_with(x)):
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, tab(main))
		_letters(b, Color("fff3df") if main else INK)
		return true
	if b.has_theme_stylebox_override("normal") and not main:
		var look := b.get_theme_stylebox("normal")
		if look is StyleBoxFlat and look.bg_color.get_luminance() < 0.42 and b.get_child_count() > 0:
			var lit: bool = look.border_width_left > 2
			for state in ["normal", "hover", "pressed", "disabled"]:
				b.add_theme_stylebox_override(state, card(lit or state == "pressed"))
		return b.get_child_count() == 0
	if b.text == "" and b.get_child_count() == 0:
		if n in ["Increase", "Decrease"] or n.begins_with("Plus_") or n.begins_with("Minus_"):
			return true
	if DANGER.any(func(x): return b.text.begins_with(x)):
		paint(b, RED)
	elif n in ["Music", "Sfx"] or n.begins_with("Notify_"):
		paint(b, GREEN if b.text == "Açık" else Color("8f8268"))
	elif main:
		paint(b, GREEN)
	return b.get_child_count() == 0

static func paint(b: Button, face: Color) -> void:
	b.add_theme_stylebox_override("normal", key(face))
	b.add_theme_stylebox_override("hover", key(face))
	b.add_theme_stylebox_override("pressed", key(face, "pressed"))

static func _letters(b: Button, color: Color) -> void:
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, color)
