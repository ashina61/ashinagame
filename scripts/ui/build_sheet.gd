extends Control
## The build menu of an empty plot: a strip that slides up from the bottom
## with picture cards that scroll sideways. The city stays in view above it,
## so you see which plot you are building on. Locked buildings stay in the
## row, greyed, with the reason on the card.

signal notice(text: String, warn: bool)
signal closed

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
## Wide, low cards: the strip stays under a third of a landscape phone.
const CARD := Vector2(250, 96)
## Upright phones have the height for tall cards: big picture, name, price.
const TALL_CARD := Vector2(188, 246)

var plot_id := ""
var sheet: PanelContainer
var cards: HBoxContainer
var scroll: ScrollContainer
var title_label: Label
var close_btn: Button
var _entries: Dictionary = {}   # building_id -> {"card", "cost", "result"}
var _tween: Tween
var _upright := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	sheet = PanelContainer.new()
	sheet.name = "Sheet"
	sheet.add_theme_stylebox_override("panel", UiTheme.frame("sheet"))
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sheet)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	sheet.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	title_label = UiTheme.title("", 22)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_color_override("font_color", UiTheme.C_CREAM)
	UiTheme.outline(title_label, 6)
	head.add_child(title_label)
	close_btn = Button.new()
	close_btn.name = "CloseButton"
	close_btn.tooltip_text = "Kapat"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.icon = UiTheme.icon("kapat")
	close_btn.expand_icon = true
	close_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_btn.add_theme_constant_override("icon_max_width", 26)
	close_btn.custom_minimum_size = Vector2(46, 46)
	for state in ["normal", "hover", "pressed"]:
		close_btn.add_theme_stylebox_override(state, UiTheme.frame("medallion_dark", true))
	close_btn.pressed.connect(close)
	head.add_child(close_btn)
	scroll = ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 9
	scroll.custom_minimum_size = Vector2(0, CARD.y + 8)
	v.add_child(scroll)
	cards = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	scroll.add_child(cards)
	get_viewport().size_changed.connect(_place)
	GameState.resources_changed.connect(_refresh)
	GameState.queue_changed.connect(_refresh)

func open(plot: String) -> void:
	plot_id = plot
	_upright = UiTheme.tall(get_viewport_rect().size)
	var paper: StyleBox = UiTheme.frame("sheet")
	if _upright:
		paper = Paper.sheet(true)
		paper.content_margin_left = 12
		paper.content_margin_right = 12
		paper.content_margin_top = 8
		paper.content_margin_bottom = 12
	sheet.add_theme_stylebox_override("panel", paper)
	title_label.add_theme_color_override("font_color", Paper.HEAD if _upright else UiTheme.C_CREAM)
	UiTheme.outline(title_label, 0 if _upright else 6)
	title_label.add_theme_font_size_override("font_size", 27 if _upright else 22)
	scroll.custom_minimum_size.y = (TALL_CARD.y if _upright else CARD.y) + 8
	var kind: String = GameData.plot(plot).get("kind", "land")
	title_label.text = ("Liman arsası · deniz binaları ve diğerleri" if kind == "coast" else "%s · ne kuralım?" % GameData.plot_kind_name(kind))
	for c in cards.get_children():
		cards.remove_child(c)
		c.queue_free()
	_entries.clear()
	var options := GameState.buildable_on(plot)
	if options.is_empty():
		cards.add_child(UiTheme.label("Bu arsaya kurulabilecek yeni bina yok.", 22, UiTheme.C_MUTED))
	for building_id in options:
		cards.add_child(_card(building_id))
	# Open buildings first, then the ones still locked.
	var order := cards.get_children()
	order.sort_custom(func(a, b): return int(a.get_meta("locked", false)) < int(b.get_meta("locked", false)))
	for i in order.size():
		cards.move_child(order[i], i)
	# One or two choices fill the strip instead of leaving it half empty.
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _upright and order.size() < 3 else Control.SIZE_FILL
	for c in order:
		if _upright and c is Button:
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL if order.size() < 3 else Control.SIZE_FILL
	_refresh()
	scroll.scroll_horizontal = 0
	if not visible:
		Audio.play("open")
	show()
	_place()
	var to := sheet.position.y
	sheet.position.y = to + 80.0
	sheet.modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(sheet, "position:y", to, 0.22)
	_tween.tween_property(sheet, "modulate:a", 1.0, 0.15)

func close() -> void:
	if visible:
		Audio.play("close")
		hide()
		plot_id = ""
		closed.emit()

## Full width along the bottom edge; the height follows the cards.
func _place() -> void:
	if not visible:
		return
	var view := get_viewport_rect().size
	sheet.reset_size()
	sheet.size = Vector2(view.x, sheet.get_combined_minimum_size().y)
	sheet.position = Vector2(0, floorf(view.y - sheet.size.y))

func _card(building_id: String) -> Control:
	var card := Button.new()
	card.name = "Row_" + building_id
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = TALL_CARD if _upright else CARD
	card.clip_contents = true
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var locked := GameState.check_upgrade(plot_id, building_id) == GameState.Result.LOCKED
	card.set_meta("locked", locked)
	var face: StyleBox = UiTheme.frame("card_locked" if locked else "card")
	if _upright:
		face = Paper.card()
		if locked:
			face.bg_color = Color("e6d9ba")
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		card.add_theme_stylebox_override(state, face)
	var h := BoxContainer.new()
	h.vertical = _upright
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 4
	h.offset_right = -6
	h.offset_top = 4
	h.offset_bottom = -6
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(h)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(0, 118) if _upright else Vector2(92, 0)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := GameData.building_texture(building_id, 1)
	if tex:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(tex.get_size() * Vector2(0.06, 0.26), tex.get_size() * Vector2(0.88, 0.66))
		pic.texture = atlas
	if locked:
		pic.modulate = Color(0.75, 0.72, 0.68) if _upright else Color(0.55, 0.57, 0.62)
		var lock := TextureRect.new()
		lock.texture = UiTheme.icon("kilit")
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		lock.custom_minimum_size = Vector2(38, 38)
		lock.position = Vector2(-19, -19)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.add_child(lock)
	h.add_child(pic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var name_label := UiTheme.label(GameData.building_name(building_id), 21, UiTheme.C_INK, UiTheme.title_font())
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.clip_text = true
	if _upright:
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_label)
	var price := VBoxContainer.new()
	price.name = "Price"
	price.add_theme_constant_override("separation", 0)
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(price)
	var b := building_id
	card.pressed.connect(func(): _build(b))
	_entries[building_id] = {"card": card, "price": price}
	return card

func _build(building_id: String) -> void:
	var result := GameState.start_upgrade(plot_id, building_id)
	match result:
		GameState.Result.OK:
			notice.emit("%s inşaatı başladı" % GameData.building_name(building_id), false)
			close()
		GameState.Result.NOT_ENOUGH:
			notice.emit("Kaynak yetmiyor", true)
		GameState.Result.BUSY:
			# The master is busy: the building waits its turn in the plan.
			var why: String = GameState.realm.add_plan(plot_id, building_id)
			notice.emit(why if why != "" else "%s sıraya eklendi" % GameData.building_name(building_id), why != "")
			if why == "":
				close()
		GameState.Result.LOCKED:
			notice.emit(GameState.lock_reason(building_id), true)

## Price lines follow the treasury: a cost you cannot pay turns coral.
func _refresh() -> void:
	if not visible and plot_id == "":
		return
	for building_id in _entries:
		var e: Dictionary = _entries[building_id]
		var result := GameState.check_upgrade(plot_id, building_id)
		if e.get("result", -99) == result and result != GameState.Result.OK and result != GameState.Result.NOT_ENOUGH:
			continue
		e["result"] = result
		var price: VBoxContainer = e["price"]
		for c in price.get_children():
			price.remove_child(c)
			c.queue_free()
		if result == GameState.Result.LOCKED:
			var why := UiTheme.label(GameState.lock_reason(building_id), 17, Paper.RED if _upright else Color("3a3f4c"))
			why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			why.custom_minimum_size = Vector2((TALL_CARD.x - 24) if _upright else (CARD.x - 110), 0)
			if _upright:
				why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			price.add_child(why)
			continue
		var cost := GameState.next_level_cost(plot_id, building_id)
		var row := UiTheme.cost_row(cost, 18, -1, false)
		row.add_theme_constant_override("separation", 6)
		price.add_child(row)
		var time := UiTheme.cost_row({}, 18, GameState.build_time(building_id, 1), false)
		price.add_child(time)
		if _upright:
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			time.alignment = BoxContainer.ALIGNMENT_CENTER
		if result == GameState.Result.BUSY:
			var busy := UiTheme.label("Sıraya eklenir", 17, UiTheme.C_CORAL, UiTheme.bold_font())
			if _upright:
				busy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			price.add_child(busy)
