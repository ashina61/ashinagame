extends Control
## Modal card over the city: the build menu for an empty plot and the Divan
## (population, tax, workers). Built in code so it follows GameData.

signal closed

const C_BG := Color("241a14fa")
const C_ROW := Color("33251cf5")
const C_BORDER := Color("b6885a")
const C_TEXT := Color("f7e6c9")
const C_MUTED := Color("cfb995")
const C_WARN := Color("e08a6a")
const C_PRIMARY := Color("a0523a")

var card: PanelContainer
var body: VBoxContainer
var scroll: ScrollContainer
var title_label: Label
var _plot_id := ""
var _mode := ""
var _live_labels: Dictionary = {}
var _slider: HSlider

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	card = PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 0)
	card.add_theme_stylebox_override("panel", _box(C_BG, C_BORDER, 2, 10))
	center.add_child(card)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	card.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	margin.add_child(outer)
	var header := HBoxContainer.new()
	outer.add_child(header)
	title_label = _label("", 28, C_TEXT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	var close_btn := _button("Kapat", false)
	close_btn.name = "CloseButton"
	close_btn.custom_minimum_size = Vector2(129, 64)
	close_btn.pressed.connect(close)
	header.add_child(close_btn)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	GameState.resources_changed.connect(_refresh_live)
	GameState.queue_changed.connect(_rebuild)

func _process(_delta: float) -> void:
	if visible:
		_refresh_live()

func close() -> void:
	if visible:
		hide()
		_mode = ""
		closed.emit()

# --- Build menu ------------------------------------------------------------

func open_build_menu(plot_id: String) -> void:
	_plot_id = plot_id
	_mode = "build"
	_rebuild()
	show()

func _fill_build_menu() -> void:
	var kind: String = GameData.plot(_plot_id).get("kind", "land")
	title_label.text = "İnşa Et · %s" % GameData.plot_kind_name(kind)
	var options := GameState.buildable_on(_plot_id)
	if options.is_empty():
		body.add_child(_label("Bu arsaya kurulabilecek yeni bina yok.", 20, C_MUTED))
		return
	for building_id in options:
		body.add_child(_build_row(building_id))

func _build_row(building_id: String) -> Control:
	var row := PanelContainer.new()
	row.name = "Row_" + building_id
	row.add_theme_stylebox_override("panel", _box(C_ROW, Color("5d4532"), 1, 8))
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 10)
	row.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	m.add_child(h)
	var thumb := TextureRect.new()
	thumb.custom_minimum_size = Vector2(84, 68)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var tex := GameData.building_texture(building_id, 1)
	if tex:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(tex.get_size() * Vector2(0.11, 0.33), tex.get_size() * Vector2(0.78, 0.62))
		thumb.texture = atlas
	h.add_child(thumb)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(info)
	info.add_child(_label(GameData.building_name(building_id), 22, C_TEXT))
	var summary := _label(GameData.building(building_id).get("summary", ""), 16, C_MUTED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size = Vector2(380, 0)
	info.add_child(summary)
	var cost := GameData.build_cost(building_id, 1)
	var cost_label := _label("", 17, C_MUTED)
	info.add_child(cost_label)
	var btn := _button("Kur", true)
	btn.name = "Build"
	btn.custom_minimum_size = Vector2(150, 64)
	btn.pressed.connect(func():
		if GameState.start_upgrade(_plot_id, building_id) == GameState.Result.OK:
			close())
	h.add_child(btn)
	_live_labels[building_id] = {"cost": cost_label, "button": btn, "price": cost}
	return row

# --- Divan -----------------------------------------------------------------

func open_divan() -> void:
	_mode = "divan"
	_rebuild()
	show()

func _fill_divan() -> void:
	title_label.text = "Divan-ı Hümayun · Halk ve işçiler"
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	for key in ["nufus", "memnuniyet", "buyume", "vergi", "kereste"]:
		var name_text: String = {
			"nufus": "Nüfus", "memnuniyet": "Memnuniyet", "buyume": "Nüfus artışı",
			"vergi": "Vergi geliri", "kereste": "Kereste üretimi"}[key]
		grid.add_child(_label(name_text, 19, C_MUTED))
		var value := _label("", 19, C_TEXT)
		value.name = "Stat_" + key
		grid.add_child(value)
		_live_labels[key] = value
	body.add_child(HSeparator.new())
	var workers_title := _label("", 20, C_TEXT)
	_live_labels["workers"] = workers_title
	body.add_child(workers_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var minus := _button("−", false)
	minus.name = "Minus"
	minus.custom_minimum_size = Vector2(72, 64)
	row.add_child(minus)
	_slider = HSlider.new()
	_slider.name = "Workers"
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.custom_minimum_size = Vector2(0, 48)
	_slider.step = 1
	_slider.value_changed.connect(func(v: float):
		if int(v) != GameState.wood_workers:
			GameState.set_wood_workers(int(v)))
	row.add_child(_slider)
	var plus := _button("+", false)
	plus.name = "Plus"
	plus.custom_minimum_size = Vector2(72, 64)
	row.add_child(plus)
	minus.pressed.connect(func(): GameState.set_wood_workers(GameState.wood_workers - 1))
	plus.pressed.connect(func(): GameState.set_wood_workers(GameState.wood_workers + 1))
	var hint := _label("Koruda çalışan her işçi vergi ödemez ama kereste üretir.", 16, C_MUTED)
	body.add_child(hint)

# --- Shared ----------------------------------------------------------------

func _rebuild() -> void:
	if _mode == "":
		return
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	_live_labels.clear()
	_slider = null
	if _mode == "build":
		_fill_build_menu()
	elif _mode == "divan":
		_fill_divan()
	_refresh_live()
	# Scroll only when the content is taller than the screen allows.
	scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, get_viewport_rect().size.y - 180.0)

func _refresh_live() -> void:
	if not visible and _mode == "":
		return
	if _mode == "build":
		for building_id in _live_labels:
			var entry: Dictionary = _live_labels[building_id]
			var price: Dictionary = entry["price"]
			entry["cost"].text = "%s  ·  %s" % [
				cost_text(price), GameState.format_duration(GameData.build_seconds(building_id, 1))]
			entry["cost"].add_theme_color_override("font_color", C_MUTED if GameState.can_afford(price) else C_WARN)
			var result := GameState.check_upgrade(_plot_id, building_id)
			entry["button"].disabled = result != GameState.Result.OK
			entry["button"].text = {GameState.Result.BUSY: "Sıra dolu", GameState.Result.NOT_ENOUGH: "Yetersiz"}.get(result, "Kur")
	elif _mode == "divan" and _live_labels.has("nufus"):
		var growth := GameState.growth_per_hour()
		_live_labels["nufus"].text = "%s / %s" % [
			GameState.format_amount(GameState.amount("nufus")), GameState.format_amount(int(GameState.housing_cap()))]
		_live_labels["memnuniyet"].text = "%+d" % roundi(GameState.happiness())
		_live_labels["buyume"].text = ("%+.1f / saat" % growth) if absf(growth) > 0.05 else "Durdu"
		_live_labels["vergi"].text = "%s akçe / saat" % GameState.format_amount(roundi(GameState.rate_per_hour("akce")))
		_live_labels["kereste"].text = "%s / saat" % GameState.format_amount(roundi(GameState.rate_per_hour("kereste")))
		_live_labels["workers"].text = "Koruda çalışan: %d  (en çok %d)" % [GameState.wood_workers, GameState.max_wood_workers()]
		if _slider:
			_slider.max_value = GameState.max_wood_workers()
			_slider.set_value_no_signal(GameState.wood_workers)

static func cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for res in cost:
		if int(cost[res]) > 0:
			parts.append("%s %s" % [GameState.format_amount(int(cost[res])), GameData.resource_name(res).to_lower()])
	return "Bedava" if parts.is_empty() else ", ".join(parts)

static func _box(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	return box

static func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

static func _button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	var base := C_PRIMARY if primary else Color("423027")
	b.add_theme_stylebox_override("normal", _box(base, Color("d7a371") if primary else Color("956b48"), 1, 7))
	b.add_theme_stylebox_override("hover", _box(base.lightened(0.08), Color("ecc49c"), 1, 7))
	b.add_theme_stylebox_override("pressed", _box(base.darkened(0.12), Color("d7a371"), 1, 7))
	b.add_theme_stylebox_override("disabled", _box(Color("382d25"), Color("6b543d"), 1, 7))
	b.add_theme_color_override("font_color", C_TEXT)
	b.add_theme_color_override("font_disabled_color", Color("ccb899"))
	return b
