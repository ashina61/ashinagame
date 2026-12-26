extends Control
## Finding one's way on the wide sea: a chip with the coordinate in the middle
## of the screen, a button home, and a small chart of the whole sea to tap on
## or to type a coordinate into.

signal cell_wanted(cell: Vector2i)

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const GOOD_COLOURS := {"mermer": Color("e8e2d2"), "kahve": Color("b98552"), "cini": Color("6fb4e8"), "guherchile": Color("e5cf62")}

var chip: Button
var home_btn: Button
var panel: PanelContainer
var chart: Control
var field_x: LineEdit
var field_y: LineEdit
var _towns: HBoxContainer
var _note: Label
var _centre := Vector2i.ZERO
var _layer := 0
var _top := 0.0
var _bottom := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip = _dark_button("CoordinateChip", "", 22)
	chip.tooltip_text = "Koordinata git"
	chip.pressed.connect(toggle)
	add_child(chip)
	home_btn = _dark_button("HomeCoordinate", "Şehrime dön", 18)
	home_btn.pressed.connect(func(): _go(GameData.island_grid(GameState.city.get("island", ""))))
	add_child(home_btn)
	_build_panel()
	panel.hide()

func _dark_button(id: String, text: String, size_: int) -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UiTheme.bold_font())
	b.add_theme_font_size_override("font_size", size_)
	b.add_theme_color_override("font_color", Color("fff3df"))
	for state in ["normal", "hover", "pressed", "disabled"]:
		var look := UiTheme.box(Color("1c3a5e") if state == "pressed" else Color("12294af2"), Color("e2b456"), 2, 12)
		look.set_content_margin_all(8)
		look.content_margin_left = 14
		look.content_margin_right = 14
		b.add_theme_stylebox_override(state, look)
	return b

func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.name = "SeaChart"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var look := UiTheme.box(Color("0f2340f7"), Color("e2b456"), 2, 18)
	look.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", look)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := UiTheme.title("Deniz haritası", 26)
	title.add_theme_color_override("font_color", Color("f6dc9c"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var shut := _dark_button("CloseChart", "Kapat", 18)
	shut.pressed.connect(close)
	head.add_child(shut)
	chart = Control.new()
	chart.name = "Chart"
	chart.custom_minimum_size = Vector2(520, 520)
	chart.draw.connect(_draw_chart)
	chart.gui_input.connect(_on_chart_input)
	v.add_child(chart)
	_note = UiTheme.label("", 18, Color("cbd8e6"))
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	row.add_child(UiTheme.label("Koordinat", 20, Color("fff3df")))
	field_x = _field("X")
	field_y = _field("Y")
	row.add_child(field_x)
	row.add_child(UiTheme.label(":", 24, Color("f6dc9c")))
	row.add_child(field_y)
	var go := UiTheme.button("Git", true)
	go.name = "GoToCell"
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(_go_typed)
	row.add_child(go)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.custom_minimum_size.y = 48
	v.add_child(scroll)
	_towns = HBoxContainer.new()
	_towns.add_theme_constant_override("separation", 8)
	scroll.add_child(_towns)

func _field(id: String) -> LineEdit:
	var f := LineEdit.new()
	f.name = id
	f.max_length = 2
	f.alignment = HORIZONTAL_ALIGNMENT_CENTER
	f.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	f.custom_minimum_size = Vector2(76, 48)
	f.add_theme_font_size_override("font_size", 22)
	f.text_submitted.connect(func(_t): _go_typed())
	return f

## Called by the HUD whenever the bars around it are measured.
func place(top: float, bottom: float, on: bool) -> void:
	visible = on
	_top = top
	_bottom = bottom
	if not on:
		close()
		return
	chip.reset_size()
	chip.size = Vector2(maxf(chip.size.x, 128.0), 52)
	chip.position = Vector2(size.x - chip.size.x - 10.0, bottom - chip.size.y - 26.0)
	home_btn.reset_size()
	home_btn.position = Vector2(size.x - home_btn.size.x - 10.0, chip.position.y - home_btn.size.y - 8.0)
	var side := minf(minf(size.x - 48.0, 560.0), bottom - top - 260.0)
	chart.custom_minimum_size = Vector2.ONE * maxf(side, 160.0)
	panel.reset_size()
	panel.position = Vector2((size.x - panel.size.x) * 0.5, top + maxf(8.0, (bottom - top - panel.size.y) * 0.5)).round()

func show_centre(cell: Vector2i) -> void:
	_centre = cell.clamp(Vector2i.ONE, GameData.sea_size())
	chip.text = "%d : %d" % [_centre.x, _centre.y]
	if panel.visible:
		chart.queue_redraw()

func toggle() -> void:
	if panel.visible:
		close()
		return
	field_x.text = str(_centre.x)
	field_y.text = str(_centre.y)
	_note.text = "Büyük kırmızı: Taht. Sarı: Büyük Hisar. Yeşil: Karakol. Bir yere dokun ya da koordinatı yaz."
	for old in _towns.get_children():
		old.queue_free()
	for c in GameState.cities:
		var cell := GameData.island_grid(c["island"])
		var b := _dark_button("Town", "%s  %d:%d" % [c["name"], cell.x, cell.y], 18)
		b.pressed.connect(_go.bind(cell))
		_towns.add_child(b)
	# Over the buttons of the screen while it is open.
	_layer = get_index()
	move_to_front()
	panel.modulate.a = 0.0
	panel.show()
	chart.queue_redraw()
	for i in 2:
		await get_tree().process_frame   # wrapped lines learn their height
	panel.size.y = 0.0
	panel.position.y = floorf((_top + _bottom - panel.size.y) * 0.5)
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.15)

func close() -> void:
	field_x.release_focus()
	field_y.release_focus()
	if panel.visible:
		panel.hide()
		get_parent().move_child(self, _layer)

func _go_typed() -> void:
	var sea := GameData.sea_size()
	var cell := Vector2i(field_x.text.to_int(), field_y.text.to_int())
	if not field_x.text.is_valid_int() or not field_y.text.is_valid_int() or cell != cell.clamp(Vector2i.ONE, sea):
		_note.text = "Koordinatlar 1 ile %d arasında olmalı." % sea.x
		return
	_go(cell)

func _go(cell: Vector2i) -> void:
	close()
	cell_wanted.emit(cell)

func _on_chart_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var sea := Vector2(GameData.sea_size())
		var cell := Vector2i((event.position / chart.size * sea).floor()) + Vector2i.ONE
		_go(_nearest(cell.clamp(Vector2i.ONE, GameData.sea_size())))

## A finger is wider than a coordinate: the island under it, if there is one.
func _nearest(cell: Vector2i) -> Vector2i:
	var best := cell
	var best_d := INF
	for y in range(-2, 3):
		for x in range(-2, 3):
			var near := cell + Vector2i(x, y)
			if GameData.island_at(near) != "" and Vector2(x, y).length() < best_d:
				best_d = Vector2(x, y).length()
				best = near
	return best

func _draw_chart() -> void:
	var sea := Vector2(GameData.sea_size())
	var step := chart.size / sea
	chart.draw_style_box(UiTheme.box(Color("1d5a6b"), Color("0a1a2c"), 2, 8), Rect2(Vector2.ZERO, chart.size))
	for i in range(1, 8):
		var at := i * 10.0
		chart.draw_line(Vector2(at * step.x, 0), Vector2(at * step.x, chart.size.y), Color(1, 1, 1, 0.08), 1.0)
		chart.draw_line(Vector2(0, at * step.y), Vector2(chart.size.x, at * step.y), Color(1, 1, 1, 0.08), 1.0)
	var spot := func(cell: Vector2i) -> Vector2: return (Vector2(cell) - Vector2.ONE * 0.5) * step
	# The wheel of the sea: the waters of the Taht, of the great hisars and of the homes.
	var hub: Vector2 = (GameData.middle() - Vector2.ONE * 0.5) * step
	for pair in [["start_to", Color("7fc98a22")], ["start_from", Color("f0c24a33")], ["empty", Color("e0503a44")]]:
		chart.draw_circle(hub, GameData.ring(pair[0]) * step.x, pair[1], true, -1.0, true)
		chart.draw_arc(hub, GameData.ring(pair[0]) * step.x, 0.0, TAU, 96, Color(pair[1], 0.7), 1.5, true)
	for id in GameData.island_ids().filter(func(i): return GameData.island_kind(i) == ""):
		chart.draw_circle(spot.call(GameData.island_grid(id)), step.x * 0.48, GOOD_COLOURS.get(GameData.island_brief(id)["resource"], Color.WHITE) * Color(1, 1, 1, 0.8))
	for id in GameData.strongholds():
		var kind := GameData.island_kind(id)
		var at: Vector2 = spot.call(GameData.island_grid(id))
		var r: float = {"taht": 13.0, "hisar": 9.0, "karakol": 6.0}[kind]
		chart.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r - 2), at + Vector2(r + 2, 0), at + Vector2(0, r + 2), at + Vector2(-r - 2, 0)]), Color("10233c"))
		chart.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), {"taht": Color("ff6a4d"), "hisar": Color("ffc83d"), "karakol": Color("8ff0a0")}[kind])
	for c in GameState.cities:
		var p: Vector2 = spot.call(GameData.island_grid(c["island"]))
		chart.draw_circle(p, 8.0, Color("10233c"), true, -1.0, true)
		chart.draw_circle(p, 6.0, Color("d8432f"), true, -1.0, true)
	var here: Vector2 = spot.call(_centre)
	var view := Vector2(5.5, 11.0) * step
	chart.draw_rect(Rect2(here - view * 0.5, view), Color("ffe7a0"), false, 2.0)
