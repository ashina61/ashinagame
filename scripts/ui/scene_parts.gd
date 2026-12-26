extends RefCounted
## What the pages of the game that are scenes are built of (vali_page.gd, alliance_look.gd, yurt_page.gd,
## hisar_page.gd, ally_page.gd): a painted hall with people and sancaks in it, dark boards with a gold
## edge under it, and on them pictures to press instead of lines of text with a button each.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const TallPage := preload("res://scripts/ui/tall_page.gd")
const GOLD := Color("d9a441")
const CREAM := Color("fff3d6")
const DIM := Color(1.0, 0.953, 0.84, 0.72)
const GILT := Color("f0cf86")
const BOARD := Color("162c45")
const GOOD := Color("8fe0a5")
const BAD := Color("ffa18a")

var p: RefCounted   # tall_pages.gd

# --- Parts of the scene ------------------------------------------------------------------------

## The hall of the town (or the sea before its port) with people standing in it.
func _hall(body: Control, scene: String, high: float) -> Control:
	var hall := Control.new()
	hall.name = "Hall"
	hall.custom_minimum_size = Vector2(0, high)
	hall.clip_contents = true
	p._add(body, hall)
	var back := TextureRect.new()
	back.texture = TallPage.scene_texture(scene)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hall.add_child(back)
	hall.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return hall

## The open sea seen from above, for the pictures of islands.
func _sea(body: Control, high: float) -> Control:
	var c := Control.new()
	c.name = "Sea"
	c.custom_minimum_size.y = high
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p._add(body, c)
	var sea: Texture2D = preload("res://assets/map/dunya/deniz.webp")
	c.draw.connect(func(): c.draw_texture_rect_region(sea, Rect2(Vector2.ZERO, c.size), Rect2(Vector2.ZERO, c.size * 0.8)))
	return c

## The gold rim over everything that stands in the hall, darker towards the floor.
func _rim(hall: Control) -> void:
	var rim := Panel.new()
	var box := UiTheme.box(Color.TRANSPARENT, GOLD, 3, 4)
	box.draw_center = false
	rim.add_theme_stylebox_override("panel", box)
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hall.add_child(rim)

func _figure(tex: Texture2D) -> TextureRect:
	var f := TextureRect.new()
	f.texture = tex
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return f

## Light words on a dark plate with a gold edge.
static func _plate(text: String, size: int) -> Label:
	var l := UiTheme.label(text, size, CREAM, UiTheme.title_font())
	var box := UiTheme.box(Color(0.06, 0.12, 0.2, 0.92), GOLD, 2, 6)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 3
	box.content_margin_bottom = 5
	l.add_theme_stylebox_override("normal", box)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## A dark board with its name on the upper edge: the things to do stand on it.
func _board(body: Control, node_name: String, title: String) -> VBoxContainer:
	var board := PanelContainer.new()
	board.name = node_name
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UiTheme.box(BOARD, GOLD, 2, 6)
	box.set_content_margin_all(10)
	box.content_margin_top = 6
	board.add_theme_stylebox_override("panel", box)
	p._add(body, board)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	board.add_child(v)
	if title != "":
		var l := UiTheme.label(title, 23, Color("f0cf86"), UiTheme.title_font())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	return v

## Something that can be pressed and is drawn by itself: a face of its own on no box.
func _face(to: Control, node_name: String, box: Vector2, does: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.custom_minimum_size = box
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("plain", true)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(does)
	to.add_child(b)
	p.d._squish(b)
	return b

func _words_on(face: Control, node_name: String, text: String, size: int, color: Color, top: float, high: float, font: Font = null) -> Label:
	var l := UiTheme.label(text, size, color, font if font else UiTheme.bold_font())
	l.name = node_name
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = top
	l.offset_bottom = top + high
	l.offset_left = 3
	l.offset_right = -3
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(l)
	return l

func _picture_on(face: Control, tex: Texture2D, top: float, high: float, side := 8.0) -> TextureRect:
	var t := _figure(tex)
	t.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	t.offset_top = top
	t.offset_bottom = top + high
	t.offset_left = side
	t.offset_right = -side
	face.add_child(t)
	return t

## He does not stand like a picture on a wall.
func _breathe(man: Control) -> void:
	man.pivot_offset = Vector2(man.size.x / 2.0, man.size.y)
	var t := man.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	t.tween_property(man, "scale", Vector2(1.006, 1.012), 1.9)
	t.tween_property(man, "scale", Vector2.ONE, 1.9)


# --- Things to press ----------------------------------------------------------------------------

## The place of one picture on a board: lit when it is the chosen one.
class Niche extends Control:
	var on := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(UiTheme.box(Color("2c5a49") if on else Color("1f3a57"), Color("ffd873") if on else Color("8a7347"), 3 if on else 1, 8), Rect2(Vector2.ZERO, size))

## The light in which the chosen one stands.
class Glow extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 9:
			var k := 1.0 - i / 9.0
			draw_set_transform(Vector2(size.x / 2.0, size.y * 0.46), 0.0, Vector2(1.0, 2.1))
			draw_circle(Vector2.ZERO, 100.0 * k, Color(1.0, 0.86, 0.5, 0.045), true, -1.0, true)
		draw_set_transform(Vector2(size.x / 2.0, size.y - 40.0), 0.0, Vector2(1.0, 0.2))
		draw_circle(Vector2.ZERO, 82.0, Color(0, 0, 0, 0.35), true, -1.0, true)
		draw_set_transform(Vector2.ZERO)


## Words of a board, wrapped and in the middle unless told otherwise.
func _say_on(to: Control, text: String, size := 20, color := CREAM, bold := false, middle := true) -> Label:
	var l := UiTheme.label(text, size, color, UiTheme.bold_font() if bold else null)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if middle:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	to.add_child(l)
	return l

## A picture in its niche with a name and a second line under it, all of it one thing to press.
func _tile(to: Control, node_name: String, pic: Control, title: String, sub: String, high: float, on: bool, does: Callable, sub_color := DIM, badge := "", raised := 0.0) -> Button:
	var b := _face(to, node_name, Vector2(0, high), does)
	var n := Niche.new()
	n.on = on
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(n)
	var foot := 28.0 + (22.0 if sub != "" else 0.0) + raised   # raised: room for a key under the words
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.offset_top = 6
	pic.offset_left = 8
	pic.offset_right = -8
	pic.offset_bottom = -foot - 6
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	_words_on(b, "Name", title, 20, Color("ffe6a8") if on else CREAM, high - foot - 4, 26, UiTheme.title_font())
	if sub != "":
		_words_on(b, "Sub", sub, 17, sub_color, high - 30 - raised, 22)
	if badge != "":
		b.add_child(_badge(badge))
	return b

## A sancak for a tile: it hangs in the middle, as large as its place allows.
func _cloth(banner: Dictionary, box: Vector2, still := true) -> Control:
	var c := CenterContainer.new()
	var s := Hanging.make(banner, box)
	s.still = still
	c.add_child(s)
	return c

func _badge(text: String) -> Label:
	var l := UiTheme.label(text, 17, Color("fff6e2"), UiTheme.bold_font())
	var red := UiTheme.box(Paper.RED, Color("fff3df"), 2, 14)
	red.content_margin_left = 8
	red.content_margin_right = 8
	l.name = "Badge"
	l.add_theme_stylebox_override("normal", red)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(28, 28)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.offset_left = -5
	l.offset_right = -5
	l.offset_top = 5
	return l

## A painted key along the foot of something to press: what the press does.
func _key(face: Control, text: String, paint := Color("2f8f4e"), high := 34.0) -> Label:
	var l := UiTheme.label(text, 19, Color("fffbe8"), UiTheme.bold_font())
	l.name = "Key"
	l.add_theme_stylebox_override("normal", UiTheme.box(paint, paint.lightened(0.45), 1, 6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_left = 6
	l.offset_right = -6
	l.offset_top = -high - 5
	l.offset_bottom = -5
	face.add_child(l)
	return l

## A switch of a board: a brass medal, sealed when it is on.
func _turn(to: Control, node_name: String, tex: Texture2D, word: String, on: bool, may: bool, does: Callable) -> Button:
	var b := _medal(to, node_name, tex, word, on, false, does)
	b.disabled = not may
	b.text = "Açık" if on else "Kapalı"   # for screen readers and the tests; the seal says it to the eye
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(c, Color.TRANSPARENT)
	b.add_theme_constant_override("outline_size", 0)
	if not on:
		(b.get_child(0) as Control).modulate = Color(0.62, 0.62, 0.68)
	return b

## Light words on small dark plates, side by side.
func _tag(to: Control, text: String, color := CREAM) -> Label:
	var l := _plate(text, 19)
	l.add_theme_color_override("font_color", color)
	l.add_theme_stylebox_override("normal", _tag_box())
	to.add_child(l)
	return l

static func _tag_box() -> StyleBox:
	var box := UiTheme.box(Color("223f5e"), Color("8a7347"), 1, 6)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 2
	box.content_margin_bottom = 3
	return box

func _row_of(to: Control, node_name := "Tags", gap := 8) -> HFlowContainer:
	var f: HFlowContainer = p._flow(to, gap)
	f.name = node_name
	f.alignment = FlowContainer.ALIGNMENT_CENTER
	return f

## Goods with their numbers, side by side. `have` makes short ones red.
func _goods(to: Control, goods: Dictionary, have := {}, size := 21) -> HFlowContainer:
	var f := _row_of(to, "Bill", 16)
	for res in goods:
		var one: HBoxContainer = p._line(f, 5)
		one.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		one.add_child(p._pic(UiTheme.resource_icon(res), 34))
		var text := GameState.format_amount(int(goods[res]))
		var color := GILT
		if not have.is_empty():
			var there := floori(float(have.get(res, 0.0)))
			text = "%s / %s" % [GameState.format_amount(mini(there, int(goods[res]))), text]
			color = GOOD if there >= int(goods[res]) else BAD
		one.add_child(UiTheme.label(text, size, color, UiTheme.bold_font()))
	return f

func _grid(to: Control, node_name: String, columns: int, gap := 8) -> GridContainer:
	var g := GridContainer.new()
	g.name = node_name
	g.columns = columns
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(g)
	return g

## Round brass medals in a row, one of them picked.
func _medal(to: Control, node_name: String, tex: Texture2D, title: String, on: bool, picked: bool, does: Callable) -> Button:
	var b := _face(to, node_name, Vector2(0, 122), does)
	var medal := Medal.new()
	medal.on = on
	medal.picked = picked
	medal.sign_of = tex
	medal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(medal)
	_words_on(b, "Name", title, 19, Color("ffe6a8") if picked else Color(CREAM, 0.85), 95, 24, UiTheme.title_font())
	return b

## A bar on a dark board with its numbers on it.
func _gauge(to: Control, have: float, need: float, words: String, face := Color("3f9a57"), high := 28) -> ProgressBar:
	var bar: ProgressBar = p._bar(to, high)
	bar.name = "Progress"
	bar.max_value = maxf(1.0, need)
	bar.value = have
	bar.add_theme_stylebox_override("background", UiTheme.box(Color("0b1a2b"), Color("8a7347"), 1, 8))
	bar.add_theme_stylebox_override("fill", UiTheme.box(face, face.lightened(0.2), 0, 8))
	var l := UiTheme.label(words, 18, CREAM, UiTheme.bold_font())
	l.name = "Words"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return bar

## The upper edge of a page behind the first one: the way back, its name, and something at the end.
func _ribbon(body: Control, title: String, back: String, does: Callable, node_name := "Ribbon") -> HBoxContainer:
	var strip := PanelContainer.new()
	strip.name = node_name
	var box := UiTheme.box(BOARD, GOLD, 2, 6)
	box.content_margin_left = 6
	box.content_margin_right = 10
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	strip.add_theme_stylebox_override("panel", box)
	p._add(body, strip)
	var h: HBoxContainer = p._line(strip, 10)
	var b := _face(h, "Back", Vector2(118, 48), does)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var plate := Back.new()
	plate.word = back
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(plate)
	var l := UiTheme.label(title, 25, GILT, UiTheme.title_font())
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	h.add_child(l)
	var end := HBoxContainer.new()
	end.name = "End"
	end.custom_minimum_size.x = 118
	end.alignment = BoxContainer.ALIGNMENT_END
	end.add_theme_constant_override("separation", 6)
	h.add_child(end)
	return end

## An old scroll with a title; what stands on it is up to the caller.
func _paper(body: Control, node_name: String, title: String) -> VBoxContainer:
	var sheet := Sheet.new()
	sheet.name = node_name
	p._add(body, sheet)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	sheet.add_child(v)
	var head := UiTheme.label(title, 22, Color("7a2e17"), UiTheme.title_font())
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	return v

## A piece of paper with words of somebody on it, pinned to the page with a seal.
func _scroll(body: Control, node_name: String, title: String, text: String, empty: String) -> VBoxContainer:
	var v := _paper(body, node_name, title)
	v.add_theme_constant_override("separation", 2)
	var l := _say_on(v, text if text != "" else empty, 21, Color("3b2412") if text != "" else Color("8b7350"))
	l.name = "Words"
	return v

## An arrow to the left and a word, stamped into a small plate.
class Back extends Control:
	var word := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(UiTheme.box(Color("24486b"), Color("8a7347"), 1, 8), Rect2(Vector2.ZERO, size))
		var y := size.y / 2.0
		draw_polygon([Vector2(10, y), Vector2(24, y - 10), Vector2(24, y - 4), Vector2(34, y - 4), Vector2(34, y + 4), Vector2(24, y + 4), Vector2(24, y + 10)], [GILT])
		var big := 20
		while big > 14 and UiTheme.title_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > size.x - 48.0:
			big -= 1
		draw_string(UiTheme.title_font(), Vector2(41, y + 7), word, HORIZONTAL_ALIGNMENT_LEFT, -1, big, CREAM)

## Old paper: rolled above and below, a red wax seal at its foot.
class Sheet extends PanelContainer:
	func _init() -> void:
		var box := StyleBoxEmpty.new()
		box.content_margin_left = 26
		box.content_margin_right = 26
		box.content_margin_top = 24
		box.content_margin_bottom = 26
		add_theme_stylebox_override("panel", box)

	func _draw() -> void:
		var r := Rect2(12, 9, size.x - 24, size.y - 18)
		draw_rect(Rect2(r.position + Vector2(0, 4), r.size), Color(0.2, 0.12, 0.04, 0.25))
		draw_rect(r, Color("f3e3bd"))
		draw_rect(Rect2(r.position, Vector2(16, r.size.y)), Color(0.55, 0.38, 0.16, 0.10))
		draw_rect(Rect2(r.end.x - 16, r.position.y, 16, r.size.y), Color(0.55, 0.38, 0.16, 0.10))
		for y in [9.0, size.y - 9.0]:
			var roll := Rect2(3, y - 8, size.x - 6, 16)
			draw_style_box(UiTheme.box(Color("dcc08a"), Color("9b7a42"), 1, 8), roll)
			draw_line(Vector2(12, y - 3), Vector2(size.x - 12, y - 3), Color(1, 0.97, 0.86, 0.7), 2.0)
			for x in [3.0, size.x - 3.0]:
				draw_circle(Vector2(x, y), 7.0, Color("8a5a1c"), true, -1.0, true)
				draw_circle(Vector2(x - 1, y - 2), 3.0, Color("e8bd5e"), true, -1.0, true)
## A brass medal with the sign of an order of the town.
class Medal extends Control:
	var on := false
	var picked := false
	var sign_of: Texture2D

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var at := Vector2(size.x / 2.0, 48)
		var r := 44.0 if picked else 39.0
		if picked:
			for i in 5:
				draw_circle(at, r + 3.0 + i * 2.0, Color(1.0, 0.85, 0.45, 0.12), true, -1.0, true)
		draw_circle(at + Vector2(0, 3), r, Color(0, 0, 0, 0.45), true, -1.0, true)
		draw_circle(at, r, Color("8a5a1c"), true, -1.0, true)
		draw_circle(at - Vector2(0, 1), r - 1.5, Color("e8bd5e") if picked else Color("b98f45"), true, -1.0, true)
		draw_circle(at, r - 5.0, Color("5b3a12"), true, -1.0, true)
		draw_circle(at, r - 6.5, Color("2c6a52") if on else Color("223f5e"), true, -1.0, true)
		draw_circle(at - Vector2(0, r * 0.22), r * 0.55, Color(1, 1, 1, 0.05), true, -1.0, true)
		var s := r * 1.28
		draw_texture_rect(sign_of, Rect2(at - Vector2(s, s) / 2.0, Vector2(s, s)), false)
		if on:
			var c := at + Vector2(r * 0.72, r * 0.62)
			draw_circle(c, 12.0, Color("ffe6a8"), true, -1.0, true)
			draw_circle(c, 10.0, Color("2f8f4e"), true, -1.0, true)
			draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1.5, 4), c + Vector2(5, -4)]), Color.WHITE, 3.0, true)
