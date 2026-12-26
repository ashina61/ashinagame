extends Control
## The window that opens when a sancak is tapped: the sancak itself waves on top, below it a
## long list to roll through, one tab of armas and one of colours. Every tap shows at once on
## the cloth above. Used by the player's page, the alliance and the first choice of the game.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Plaque := preload("res://scripts/ui/plaque.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const Sancak := preload("res://scripts/sancak.gd")
const NAME := "SancakPicker"
const COLUMNS := 5
const COLOURS_ACROSS := 4

## A tap changed the sancak / the window closes with this one on the cloth.
signal chosen(flag: int, emblem: String)
signal done(flag: int, emblem: String)

var flag := 0
var emblem := "hilal"
var _tab := "arma"
var _title := ""
var _cloth: Control
var _plaque: Control
var _sign_name: Label
var _colour_name: Label
var _rolls := {}
var _tabs := {}
var _signs := {}
var _colours := {}
var _closing := false

## Opens over `on` and goes with it.
static func open(on: Control, now_flag: int, now_emblem: String, tab := "arma", title := "Sancağım") -> Control:
	var old := on.get_node_or_null(NAME)
	if old:
		old.name = "Old"
		old.queue_free()
	var p: Control = new()
	p.name = NAME
	p.flag = clampi(now_flag, 0, GameState.FLAG_COLORS.size() - 1)
	p.emblem = now_emblem
	p._tab = tab
	p._title = title
	on.add_child(p)
	p.visibility_changed.connect(p._gone)   # its own signal: nothing is left behind on the window
	return p

func _gone() -> void:
	if not is_visible_in_tree():
		queue_free()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Paper.theme()
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.09, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(dim)
	var card := PanelContainer.new()
	card.name = "Card"
	var face := UiTheme.box(Paper.PAPER, Paper.GOLD, 3, 24)
	face.set_content_margin_all(14)
	card.add_theme_stylebox_override("panel", face)
	add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)
	v.add_child(_head())
	v.add_child(_tab_row())
	for id in ["arma", "renk"]:
		var roll := ScrollContainer.new()
		roll.name = "Roll_" + id
		roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		roll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		roll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		roll.scroll_deadzone = 12
		v.add_child(roll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 8)
		roll.add_child(list)
		_rolls[id] = roll
	_fill_signs(_rolls["arma"].get_child(0))
	_fill_colours(_rolls["renk"].get_child(0))
	var ok := UiTheme.button("Tamam", true)
	ok.name = "Done"
	ok.focus_mode = Control.FOCUS_NONE
	ok.custom_minimum_size = Vector2(0, 66)
	for state in ["normal", "hover", "pressed"]:
		ok.add_theme_stylebox_override(state, Paper.key(Paper.GREEN, "pressed" if state == "pressed" else "normal"))
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		ok.add_theme_color_override(state, Color("fffaf0"))
	ok.add_theme_font_override("font", UiTheme.title_font())
	ok.add_theme_font_size_override("font_size", 27)
	ok.pressed.connect(close)
	v.add_child(ok)
	var place := func():
		var wide := minf(size.x - 20.0, 640.0)
		var inset: float = minf(size.y * 0.05, 56.0)
		card.position = Vector2((size.x - wide) * 0.5, inset)
		card.size = Vector2(wide, size.y - inset - 14.0)
	resized.connect(place)
	place.call()
	pick_tab(_tab)
	_show()
	# The list opens where the present arma stands.
	await get_tree().process_frame
	if _signs.has(emblem) and is_inside_tree():
		var roll: ScrollContainer = _rolls["arma"]
		roll.scroll_vertical = int(_signs[emblem].global_position.y - roll.get_child(0).global_position.y - roll.size.y * 0.4)
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2.ONE * 0.94
	card.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(card, "scale", Vector2.ONE, 0.2)

func _head() -> Control:
	_plaque = Plaque.make("Shown", GameState.FLAG_COLORS[flag])
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	_plaque.add_child(h)
	_cloth = Hanging.make({"color": Color(GameState.FLAG_COLORS[flag]), "emblem": emblem}, Vector2(150, 200))
	h.add_child(_cloth)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 4)
	h.add_child(words)
	words.add_child(UiTheme.label(_title, 20, Color("e8c877"), UiTheme.bold_font()))
	_sign_name = UiTheme.label("", 31, Color("fff6e2"), UiTheme.title_font())
	_sign_name.name = "SignName"
	_sign_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_sign_name)
	_colour_name = UiTheme.label("", 21, Color("fff6e2"), UiTheme.body_font())
	_colour_name.name = "ColourName"
	words.add_child(_colour_name)
	return _plaque

func _tab_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for t in [["arma", "Arma"], ["renk", "Renk"]]:
		var b := Button.new()
		b.name = "Pick_" + t[0]
		b.text = t[1]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 58)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", UiTheme.title_font())
		b.add_theme_font_size_override("font_size", 25)
		b.pressed.connect(func():
			Audio.play("tap")
			pick_tab(t[0]))
		row.add_child(b)
		_tabs[t[0]] = b
	return row

func pick_tab(id: String) -> void:
	_tab = id
	for t in _tabs:
		var on: bool = t == id
		_rolls[t].visible = on
		for state in ["normal", "hover", "pressed"]:
			_tabs[t].add_theme_stylebox_override(state, Paper.tab(on))
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			_tabs[t].add_theme_color_override(state, Color("fff6e2") if on else Paper.INK)

func _grid(to: Control, columns: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columns
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 8)
	to.add_child(g)
	return g

func _fill_signs(list: Control) -> void:
	for group in GameState.EMBLEM_GROUPS:
		list.add_child(_line(group))
		var g := _grid(list, COLUMNS)
		for id in GameState.EMBLEM_GROUPS[group]:
			var b := _cell("Emblem_" + id, 100)
			b.tooltip_text = GameState.EMBLEM_NAMES[id]
			var pic := Stamp.new()
			pic.tex = Sancak.arma(id)
			pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.add_child(pic)
			b.pressed.connect(func():
				Audio.play("tap")
				emblem = id
				_show()
				chosen.emit(flag, emblem))
			g.add_child(b)
			_signs[id] = b

func _fill_colours(list: Control) -> void:
	var g := _grid(list, COLOURS_ACROSS)
	for i in GameState.FLAG_COLORS.size():
		var b := _cell("Flag_%d" % i, 158)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 0)
		b.add_child(v)
		var cloth := Hanging.make({"color": Color(GameState.FLAG_COLORS[i]), "emblem": emblem}, Vector2(84, 114))
		cloth.still = true
		cloth.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(cloth)
		var l := UiTheme.label(GameState.FLAG_NAMES[i], 16, Paper.INK, UiTheme.bold_font())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.clip_text = true
		v.add_child(l)
		b.pressed.connect(func():
			Audio.play("tap")
			flag = i
			_show()
			chosen.emit(flag, emblem))
		g.add_child(b)
		_colours[i] = {"button": b, "cloth": cloth}

func _cell(node_name: String, high: float) -> Button:
	var b := Button.new()
	b.name = node_name
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS    # a finger that rolls the list may start on it
	b.custom_minimum_size = Vector2(0, high)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

func _line(text: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(UiTheme.label(text, 21, Paper.HEAD, UiTheme.title_font()))
	var rule := ColorRect.new()
	rule.color = Color(Paper.GOLD, 0.6)
	rule.custom_minimum_size = Vector2(0, 2)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(rule)
	return h

func _show() -> void:
	var colour := Color(GameState.FLAG_COLORS[flag])
	_cloth.color = colour
	_cloth.emblem = emblem
	_plaque.cloth = colour
	_plaque.queue_redraw()
	_sign_name.text = GameState.EMBLEM_NAMES.get(emblem, "Kendi sancağın")
	_colour_name.text = GameState.FLAG_NAMES[flag]
	for id in _signs:
		var pic: Control = _signs[id].get_child(0)
		pic.color = colour
		pic.chosen = id == emblem
		pic.queue_redraw()
	for i in _colours:
		_colours[i]["cloth"].emblem = emblem
		_colours[i]["cloth"].queue_redraw()
		var look := UiTheme.box(Color("ffe9a8") if i == flag else Paper.CARD, Paper.GOLD if i == flag else Paper.CARD_EDGE, 4 if i == flag else 1, 14)
		for state in ["normal", "hover", "pressed"]:
			_colours[i]["button"].add_theme_stylebox_override(state, look)
		_colours[i]["button"].flat = false

## One arma of the list on a square of the cloth.
class Stamp extends Control:
	var tex: Texture2D
	var color := Color.WHITE
	var chosen := false
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _draw() -> void:
		var d := minf(size.x, size.y) - (2.0 if chosen else 8.0)
		var box := Rect2((size - Vector2(d, d)) * 0.5, Vector2(d, d))
		draw_style_box(UiTheme.box(Color("ffd45e") if chosen else color.darkened(0.45), Color.TRANSPARENT, 0, 18), box)
		var inner := box.grow(-6.0 if chosen else -2.0)
		draw_style_box(UiTheme.box(color.darkened(0.12), Color.TRANSPARENT, 0, 14), inner)
		draw_style_box(UiTheme.box(color, Color.TRANSPARENT, 0, 14), Rect2(inner.position, inner.size * Vector2(1.0, 0.6)))
		var s := d * 0.78
		draw_texture_rect(tex, Rect2(box.get_center() - Vector2(s, s) * 0.5, Vector2(s, s)), false)

func close() -> void:
	if _closing:
		return
	_closing = true
	Audio.play("close")
	done.emit(flag, emblem)
	queue_free()
