extends Control

signal selection_closed
signal view_requested(view: String)
signal focus_plot_requested(plot_id: String)
signal island_requested(island_id: String)

const PLOT_PREVIEW: Texture2D = preload("res://assets/ui/plot.svg")
const CityDialog := preload("res://scripts/ui/city_dialog.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const IconButton := preload("res://scripts/ui/icon_button.gd")
const Advisors := preload("res://scripts/core/advisors.gd")
const ART_THUMBNAIL := Rect2(28, 84, 200, 160)
const RESOURCE_NODES := {
	"wood": "Wood", "marble": "Marble", "gold": "Gold", "population": "Population"
}
const C_COST := Color(0.78, 0.66, 0.51, 1)
const C_WARN := Color(0.88, 0.54, 0.42, 1)

@onready var bottom_panel: PanelContainer = $BottomPanel
@onready var resource_row: HBoxContainer = $TopBar/Margin/HBox
@onready var title_label: Label = $BottomPanel/Margin/HBox/InfoVBox/TitleLabel
@onready var meta_label: Label = $BottomPanel/Margin/HBox/InfoVBox/MetaLabel
@onready var cost_label: Label = $BottomPanel/Margin/HBox/InfoVBox/CostLabel
@onready var preview: TextureRect = $BottomPanel/Margin/HBox/Portrait/Inset/Preview
@onready var upgrade_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/UpgradeButton
@onready var manage_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/ManageButton
@onready var cancel_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/CancelButton
@onready var close_btn: Button = $BottomPanel/Margin/HBox/ActionsHBox/CloseButton

var dialog: Control
var view_btn: IconButton
var divan_btn: IconButton
var medrese_btn: IconButton
var nav: GridContainer
var city_badge: Button
var world_btn: IconButton
var missions_btn: IconButton
var reports_btn: IconButton
var settings_btn: IconButton
var info_btn: Button
## The four advisors in the top right corner: {id: {"button", "badge", "glow"}}.
var advisors: Dictionary = {}
var advisor_bar: VBoxContainer
var _advisor_pulse := 0.0
var queue_chip: PanelContainer
var quest_chip: PanelContainer
var _quest_title: Label
var _quest_state: Label
var _quest_style := -1
var toast: PanelContainer
var _queue_label: Label
var _queue_time: Label
var _queue_bar: ProgressBar
var _toast_label: Label
var _toast_tween: Tween
var _rate_labels: Dictionary = {}
var _fills: Dictionary = {}
var _safe := Rect2()
var _active_slot: Node2D = null
var _island_info: Dictionary = {}
var _view := "city"

func _ready() -> void:
	bottom_panel.hide()
	theme = UiTheme.build()
	_build_chrome()
	dialog = CityDialog.new()
	dialog.name = "Dialog"
	add_child(dialog)
	dialog.notice.connect(show_toast)
	dialog.view_wanted.connect(func(v: String): view_requested.emit(v))
	move_child(toast, -1)
	_offer_daily.call_deferred()
	upgrade_btn.pressed.connect(_on_upgrade_pressed)
	manage_btn.pressed.connect(_on_manage_pressed)
	cancel_btn.pressed.connect(_on_cancel_pressed)
	close_btn.pressed.connect(_on_close_pressed)
	GameState.plot_changed.connect(_on_plot_changed)
	GameState.resources_changed.connect(_refresh_resources)
	GameState.job_finished.connect(_on_job_finished)
	GameState.research_changed.connect(func(): _refresh_nav())
	GameState.queue_changed.connect(_refresh_queue)
	GameState.city_changed.connect(_on_city_changed)
	GameState.missions_changed.connect(_refresh_nav)
	GameState.mission_arrived.connect(_on_mission_arrived)
	GameState.reports_changed.connect(_refresh_nav)
	GameState.news_changed.connect(_refresh_advisors)
	GameState.report_added.connect(_on_report_added)
	GameState.cruise_finished.connect(func(c: Dictionary):
		show_toast("%s döndü: +%d korsan puanı" % [c["name"], int(c["points"])]))
	GameState.attack_incoming.connect(func(m: Dictionary):
		show_toast("%s öç almak için yola çıktı!" % m.get("owner", ""), true)
		_refresh_nav())
	get_viewport().size_changed.connect(_apply_safe_area)
	_build_luxury_chip()
	_refresh_resources()
	_refresh_queue()
	_refresh_nav()
	_apply_safe_area()

## Everything around the map that is not in the scene file: city name, left
## navigation, construction chip and toasts.
func _build_chrome() -> void:
	var panel_style: StyleBox = UiTheme.frame("panel")
	panel_style.content_margin_top = 10
	panel_style.content_margin_bottom = 8
	panel_style.content_margin_left = 10
	panel_style.content_margin_right = 10
	bottom_panel.add_theme_stylebox_override("panel", panel_style)
	$BottomPanel/Margin/HBox/Portrait.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	title_label.add_theme_color_override("font_color", Color("f3d58a"))
	UiTheme.outline(title_label, 6)
	UiTheme.outline(meta_label, 4)
	UiTheme.outline(cost_label, 4)
	upgrade_btn.add_theme_stylebox_override("normal", UiTheme.frame("button_primary"))
	upgrade_btn.add_theme_stylebox_override("hover", UiTheme.frame("button_primary"))
	upgrade_btn.add_theme_stylebox_override("pressed", UiTheme.frame("button_primary_pressed"))
	upgrade_btn.add_theme_stylebox_override("disabled", UiTheme.frame("button_disabled"))
	for b in [manage_btn, cancel_btn]:
		b.add_theme_stylebox_override("normal", UiTheme.frame("button"))
		b.add_theme_stylebox_override("hover", UiTheme.frame("button"))
		b.add_theme_stylebox_override("pressed", UiTheme.frame("button_pressed"))
		b.add_theme_stylebox_override("disabled", UiTheme.frame("button_disabled"))
	for b in [upgrade_btn, manage_btn, cancel_btn, close_btn]:
		UiTheme.outline(b, 5)
	title_label.add_theme_font_override("font", UiTheme.title_font())
	title_label.add_theme_font_size_override("font_size", 30)
	meta_label.add_theme_font_size_override("font_size", 22)
	cost_label.add_theme_font_size_override("font_size", UiTheme.SIZE_SMALL)
	for b in [upgrade_btn, manage_btn, cancel_btn, close_btn]:
		b.add_theme_font_override("font", UiTheme.bold_font())
		b.add_theme_font_size_override("font_size", UiTheme.SIZE_BUTTON)
	var top_bar: PanelContainer = $TopBar
	top_bar.add_theme_stylebox_override("panel", UiTheme.frame("topbar"))
	top_bar.offset_bottom = 70.0
	resource_row.add_theme_constant_override("separation", 8)
	for chip in resource_row.get_children():
		var row: HBoxContainer = chip.get_node("Margin/Row")
		row.get_node("Name").hide()
		chip.add_theme_stylebox_override("panel", UiTheme.frame("capsule"))
		chip.custom_minimum_size.y = 46
		row.add_theme_constant_override("separation", 6)
		var big_icon := row.get_node_or_null("Icon") as Control
		if big_icon:
			big_icon.custom_minimum_size = Vector2(36, 36)
		# A delivered painted icon (same name, .png) replaces the SVG.
		var chip_icon := row.get_node_or_null("Icon") as TextureRect
		if chip_icon and chip_icon.texture:
			var painted := UiTheme.art_path(chip_icon.texture.resource_path)
			if painted != chip_icon.texture.resource_path:
				chip_icon.texture = load(painted)
		var value: Label = row.get_node("Value")
		value.size_flags_horizontal = 0
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		value.add_theme_font_override("font", UiTheme.bold_font())
		value.add_theme_font_size_override("font_size", 25)
		value.add_theme_color_override("font_color", Color("fff3df"))
		UiTheme.outline(value, 6)
		var rate := UiTheme.label("", 17, Color("9fd17a"))
		UiTheme.outline(rate, 4)
		rate.name = "Rate"
		rate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(rate)
		_rate_labels[chip.name] = rate
	# Every chip opens its details; a thin bar shows how full the Ambar is.
	for chip in resource_row.get_children():
		var target: String = {"Wood": "kereste", "Marble": "mermer", "Gold": "akce", "Population": "nufus"}.get(String(chip.name), "")
		if target == "":
			continue
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				if target == "nufus":
					dialog.open_divan()
				else:
					dialog.open_resource(target))
		if target in ["kereste", "mermer"]:
			var fill := ProgressBar.new()
			fill.name = "Fill"
			fill.show_percentage = false
			fill.custom_minimum_size = Vector2(0, 5)
			fill.size_flags_vertical = Control.SIZE_SHRINK_END
			fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			fill.max_value = 1.0
			chip.add_child(fill)
			_fills[target] = fill
	# "?" next to the bottom panel's buttons: the encyclopedia page of what is selected.
	info_btn = UiTheme.button("?", false)
	info_btn.name = "InfoButton"
	info_btn.custom_minimum_size = Vector2(62, 0)
	info_btn.add_theme_font_override("font", UiTheme.bold_font())
	info_btn.add_theme_font_size_override("font_size", UiTheme.SIZE_BUTTON)
	info_btn.pressed.connect(func():
		if is_instance_valid(_active_slot) and _active_slot.building_id != "":
			dialog.open_help("buildings", _active_slot.building_id))
	_make_round(info_btn, "bilgi")
	_make_round(close_btn, "kapat")
	for b in [upgrade_btn, manage_btn, cancel_btn]:
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 34)
		b.add_theme_constant_override("h_separation", 8)
	close_btn.get_parent().add_child(info_btn)
	close_btn.get_parent().move_child(info_btn, close_btn.get_index())
	city_badge = Button.new()
	city_badge.name = "CityBadge"
	city_badge.flat = true
	city_badge.focus_mode = Control.FOCUS_NONE
	city_badge.add_theme_font_override("font", UiTheme.title_font())
	city_badge.add_theme_font_size_override("font_size", 28)
	city_badge.icon = UiTheme.icon("sancak")
	city_badge.expand_icon = false
	city_badge.add_theme_constant_override("icon_max_width", 34)
	UiTheme.outline(city_badge, 6)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		city_badge.add_theme_color_override(state, UiTheme.C_ACCENT)
	city_badge.position = Vector2(10, 2)
	city_badge.pressed.connect(func(): dialog.open_cities())
	add_child(city_badge)

	# Main menu: a dock of round medallions in the bottom-right corner.
	nav = GridContainer.new()
	nav.name = "Nav"
	nav.columns = 7
	nav.add_theme_constant_override("h_separation", 2)
	nav.add_theme_constant_override("v_separation", 2)
	add_child(nav)
	view_btn = _nav_button("ViewButton", "Ada", "ada", true)
	view_btn.pressed.connect(func(): view_requested.emit("island" if _view == "city" else "city"))
	world_btn = _nav_button("WorldButton", "Dünya", "dunya", false)
	world_btn.pressed.connect(func(): view_requested.emit("world"))
	divan_btn = _nav_button("DivanButton", "Divan", "divan", false)
	divan_btn.pressed.connect(func(): dialog.open_divan())
	medrese_btn = _nav_button("MedreseButton", "Medrese", "medrese", false)
	medrese_btn.pressed.connect(_on_medrese_nav)
	missions_btn = _nav_button("MissionsButton", "Seferler", "seferler", false)
	missions_btn.pressed.connect(func(): dialog.open_missions())
	reports_btn = _nav_button("ReportsButton", "Raporlar", "raporlar", false)
	reports_btn.pressed.connect(func(): dialog.open_reports())
	settings_btn = _nav_button("SettingsButton", "Ayarlar", "ayarlar", false)
	settings_btn.pressed.connect(func(): dialog.open_settings())

	queue_chip = PanelContainer.new()
	queue_chip.name = "QueueChip"
	queue_chip.add_theme_stylebox_override("panel", UiTheme.frame("capsule"))
	queue_chip.custom_minimum_size = Vector2(270, 0)
	queue_chip.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and not e.pressed and not GameState.queue.is_empty():
			focus_plot_requested.emit(GameState.queue[0]["plot"]))
	add_child(queue_chip)
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 4)
	qv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_chip.add_child(qv)
	var qh := HBoxContainer.new()
	qh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qh.add_theme_constant_override("separation", 6)
	qv.add_child(qh)
	var hammer := TextureRect.new()
	hammer.texture = UiTheme.icon("insa")
	hammer.custom_minimum_size = Vector2(26, 26)
	hammer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hammer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hammer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qh.add_child(hammer)
	_queue_label = UiTheme.label("", UiTheme.SIZE_SMALL, UiTheme.C_TEXT, UiTheme.bold_font())
	_queue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qh.add_child(_queue_label)
	_queue_time = UiTheme.label("", UiTheme.SIZE_SMALL, UiTheme.C_ACCENT, UiTheme.bold_font())
	qh.add_child(_queue_time)
	_queue_bar = ProgressBar.new()
	_queue_bar.show_percentage = false
	_queue_bar.custom_minimum_size = Vector2(0, 12)
	_queue_bar.max_value = 1.0
	_queue_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qv.add_child(_queue_bar)

	quest_chip = PanelContainer.new()
	quest_chip.name = "QuestChip"
	quest_chip.custom_minimum_size = Vector2(270, 0)
	quest_chip.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and not e.pressed:
			dialog.open_quest())
	add_child(quest_chip)
	var qm := MarginContainer.new()
	qm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		qm.add_theme_constant_override("margin_" + side, 8)
	for side in ["top", "bottom"]:
		qm.add_theme_constant_override("margin_" + side, 4)
	quest_chip.add_child(qm)
	var qc := VBoxContainer.new()
	qc.add_theme_constant_override("separation", 2)
	qc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qm.add_child(qc)
	quest_chip.add_theme_stylebox_override("panel", UiTheme.frame("scroll"))
	_quest_state = UiTheme.label("", 17, Color("8a2a1b"), UiTheme.bold_font())
	UiTheme.outline(_quest_state, 0)
	_quest_state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qc.add_child(_quest_state)
	_quest_title = UiTheme.label("", 21, Color("3b2412"), UiTheme.bold_font())
	UiTheme.outline(_quest_title, 0)
	_quest_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_title.custom_minimum_size = Vector2(250, 0)
	qc.add_child(_quest_title)

	_build_advisors()

	toast = PanelContainer.new()
	toast.name = "Toast"
	toast.add_theme_stylebox_override("panel", UiTheme.frame("ribbon"))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.hide()
	add_child(toast)
	_toast_label = UiTheme.label("", 22, UiTheme.C_TEXT, UiTheme.bold_font())
	UiTheme.outline(_toast_label, 5)
	toast.add_child(_toast_label)

## Four round portraits; a gold ring when there is news, a red pulsing ring when something is urgent.
func _build_advisors() -> void:
	advisor_bar = VBoxContainer.new()
	advisor_bar.name = "Advisors"
	advisor_bar.add_theme_constant_override("separation", 8)
	add_child(advisor_bar)
	for id in GameState.ADVISORS:
		var b := Button.new()
		b.name = "Advisor_" + id
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(66, 66)
		var disc := Panel.new()
		disc.add_theme_stylebox_override("panel", UiTheme.frame("medallion_dark", true))
		disc.set_anchors_preset(Control.PRESET_FULL_RECT)
		disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(disc)
		b.tooltip_text = Advisors.NAMES[id]
		var glow := Panel.new()
		glow.name = "Glow"
		var ring := StyleBoxFlat.new()
		ring.bg_color = Color(0, 0, 0, 0)
		ring.set_corner_radius_all(33)
		ring.set_border_width_all(4)
		ring.border_color = UiTheme.C_ACCENT
		glow.add_theme_stylebox_override("panel", ring)
		glow.set_anchors_preset(Control.PRESET_FULL_RECT)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.hide()
		b.add_child(glow)
		var icon := TextureRect.new()
		icon.texture = load(UiTheme.art_path("res://assets/ui/advisor_%s.svg" % id))
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 10
		icon.offset_top = 9
		icon.offset_right = -10
		icon.offset_bottom = -11
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		var badge := UiTheme.label("", 15, Color.WHITE, UiTheme.bold_font())
		badge.name = "Badge"
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_stylebox_override("normal", UiTheme.box(Color("b3261e"), Color("f3d9a0"), 1, 10))
		badge.position = Vector2(-8, -2)
		badge.custom_minimum_size = Vector2(26, 22)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.hide()
		b.add_child(badge)
		var a: String = id
		b.pressed.connect(func(): dialog.open_advisor(a))
		advisor_bar.add_child(b)
		advisors[id] = {"button": b, "badge": badge, "glow": glow, "level": 0}

func _refresh_advisors() -> void:
	for id in advisors:
		var entry: Dictionary = advisors[id]
		var level := Advisors.alert(id)
		var n := Advisors.count(id)
		entry["level"] = level
		entry["badge"].text = str(mini(n, 99))
		entry["badge"].visible = n > 0
		entry["glow"].visible = level > 0
		var ring: StyleBoxFlat = entry["glow"].get_theme_stylebox("panel")
		ring.border_color = C_WARN if level == 2 else UiTheme.C_ACCENT

func _tick_advisors(delta: float) -> void:
	# The advisors are read once a second; urgent rings pulse every frame.
	_advisor_pulse += delta
	if fmod(_advisor_pulse, 1.0) < delta:
		_refresh_advisors()
	for id in advisors:
		var entry: Dictionary = advisors[id]
		entry["glow"].modulate.a = 0.55 + 0.45 * sin(_advisor_pulse * 5.0) if entry["level"] == 2 else 1.0

## An icon-only square button (close, help) that springs when pressed.
func _make_round(b: Button, icon_id: String) -> void:
	b.text = ""
	b.icon = UiTheme.icon(icon_id)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 34)
	b.custom_minimum_size = Vector2(70, 70)
	b.tooltip_text = "Kapat" if icon_id == "kapat" else "Bilgi"
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, UiTheme.frame("medallion_dark", true))
	b.add_theme_constant_override("icon_max_width", 30)
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func(): create_tween().tween_property(b, "scale", Vector2.ONE * 0.88, 0.07))
	b.button_up.connect(func(): create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE, 0.28))

func _nav_button(node_name: String, text: String, icon_id: String, primary: bool) -> IconButton:
	var b: IconButton = IconButton.make(node_name, icon_id, text, Vector2(84, 102))
	b.active = primary
	nav.add_child(b)
	return b

## Keeps controls out of notches and rounded corners on phones.
func _apply_safe_area() -> void:
	var view := get_viewport_rect().size
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := Rect2(Vector2.ZERO, view)
	if OS.has_feature("mobile") and screen.x > 0:
		var s := DisplayServer.get_display_safe_area()
		var k := view / screen
		safe = Rect2(Vector2(s.position) * k, Vector2(s.size) * k)
	_safe = safe
	var left := maxf(safe.position.x, 0.0) + 14.0
	var right := maxf(view.x - safe.end.x, 0.0) + 14.0
	var margin: MarginContainer = $TopBar/Margin
	margin.add_theme_constant_override("margin_left", int(left + city_badge.get_combined_minimum_size().x + 4.0))
	margin.add_theme_constant_override("margin_right", int(right))
	var bottom_margin: MarginContainer = $BottomPanel/Margin
	bottom_margin.add_theme_constant_override("margin_left", int(left + 4))
	bottom_margin.add_theme_constant_override("margin_right", int(right + 4))
	city_badge.position = Vector2(left - 4, 6)
	# Narrow phones: drop the "+40/sa" rates (they are one tap away) before chips overlap the city name.
	for rate in _rate_labels.values():
		rate.show()
	var room := view.x - left - right - 10.0 - city_badge.get_combined_minimum_size().x
	if resource_row.get_combined_minimum_size().x > room:
		for rate in _rate_labels.values():
			rate.hide()
	var bottom := maxf(view.y - safe.end.y, 0.0) + 4.0
	nav.reset_size()
	nav.position = Vector2(view.x - right - nav.size.x, view.y - bottom - nav.size.y)
	queue_chip.position = Vector2(left, 78)
	advisor_bar.reset_size()
	advisor_bar.position = Vector2(view.x - right - advisor_bar.size.x, 78)
	_place_quest()

## Greets the player with the daily reward when the game opens or comes back,
## once the first advice of the Vezir is done (no popup over the very first steps).
func _offer_daily() -> void:
	if GameState.quest_step >= 1 and GameState.can_claim_daily() and not dialog.visible:
		dialog.open_daily()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_offer_daily()

func show_toast(text: String, warn := false) -> void:
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", UiTheme.C_WARN if warn else UiTheme.C_TEXT)
	toast.reset_size()
	toast.position = Vector2((get_viewport_rect().size.x - toast.size.x) * 0.5, 80)
	toast.modulate.a = 1.0
	toast.show()
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(toast.hide)

func _refresh_queue() -> void:
	queue_chip.visible = not GameState.queue.is_empty()
	if queue_chip.visible:
		var job: Dictionary = GameState.queue[0]
		_queue_label.text = "%s · Sv. %d" % [GameData.building_name(job["building"]), job["target_level"]]
		_queue_time.text = GameState.format_duration(GameState.seconds_left(job))
		_queue_bar.value = GameState.job_progress(job)
		queue_chip.position.x = get_viewport_rect().size.x - maxf(get_viewport_rect().size.x - _safe.end.x, 0.0) - 14.0 - queue_chip.size.x

func _refresh_nav() -> void:
	medrese_btn.disabled = GameState.building_level("medrese") < 1
	# Hamle: missions this city has under way / how many it may have.
	missions_btn.badge = "%d/%d" % [GameState.actions_used(), GameState.action_points()]
	missions_btn.badge_gold = true
	missions_btn.attention = not GameState.incoming_attacks().is_empty()
	var unread := GameState.unread_reports()
	reports_btn.badge = str(unread) if unread > 0 else ""
	reports_btn.attention = unread > 0
	var badge: String = "%s  ▾" % GameState.city.get("name", "") if GameState.cities.size() > 1 else GameState.city.get("name", "")
	if badge != city_badge.text:
		city_badge.text = badge
		_apply_safe_area.call_deferred()

func _on_city_changed() -> void:
	_refresh_resources()
	_refresh_queue()
	_refresh_nav()
	show_toast("%s şehrindesin" % GameState.city.get("name", ""))

func _on_mission_arrived(m: Dictionary) -> void:
	if m["kind"] == "colonize":
		show_toast("Yeni şehir kuruldu: %s" % GameState.cities[-1]["name"])
	elif m["kind"] == "transport":
		show_toast("Yük teslim edildi")
	elif m["kind"] == "deploy":
		var i := GameState.city_index(m["to"])
		show_toast("Birlikler konuşlandı: %s" % (GameState.cities[i]["name"] if i >= 0 else ""))
	_refresh_nav()

func _on_report_added(r: Dictionary) -> void:
	match r.get("kind", "raid"):
		"spy":
			if not r["won"]:
				show_toast("Hafiye yakalandı: %s" % r["target"], true)
			else:
				show_toast(("Hafiye yerleşti: %s" if r.get("task", "") == "plant" else "Hafiye raporu geldi: %s") % r["target"])
		"defense":
			show_toast("%s savunuldu!" % r["target"] if r["won"] else "%s yağmalandı!" % r["target"], not r["won"])
		"letter":
			show_toast("Mektup: %s" % r["title"])
		"pirate_raid":
			show_toast(("Baskın kazanıldı: +%d korsan puanı" % r["stolen"]) if r["won"] else "Baskın püskürtüldü: %s" % r["target"], not r["won"])
		"pirate_defense":
			show_toast("Kale savunuldu: %s" % r["target"] if r["won"] else "Kale yağmalandı: -%d puan" % r["stolen"], not r["won"])
		_:
			if r.get("mode", "") == "blockade":
				show_toast(("Abluka kuruldu: %s" if r["won"] else "Abluka kırıldı: %s") % r["target"], not r["won"])
			elif r.get("occupied", false):
				show_toast("%s işgal edildi!" % r["target"])
			elif r["won"]:
				show_toast("Zafer! %s yağmalandı" % r["target"])
			else:
				show_toast("Sefer kaybedildi: %s" % r["target"], true)
	_refresh_nav()

func _on_medrese_nav() -> void:
	dialog.open_medrese()

func _on_job_finished(job: Dictionary) -> void:
	var name := GameData.building_name(job["building"])
	show_toast("%s tamamlandı" % name if int(job["target_level"]) == 1 else "%s seviye %d oldu" % [name, job["target_level"]])
	_refresh_nav()

func _process(delta: float) -> void:
	_tick_advisors(delta)
	if bottom_panel.visible:
		_refresh_actions()
		_refresh_action_icons()
	if queue_chip.visible:
		_refresh_queue()
	_refresh_quest()

## Every action button carries a picture that matches what it does.
const ACTION_ICONS := {
	"Yükselt": "yukselt", "İnşa": "insa", "Kurulacak": "insa", "Yönet": "yonet", "Diplomasi": "raporlar",
	"Adaya git": "git", "Şehre git": "sehir", "Şehre geç": "sehir", "Kaynak gönder": "git", "Sancak kur": "git",
	"Saldır": "saldir", "Yağma et": "saldir", "İptal": "iptal",
}

func _refresh_action_icons() -> void:
	for b in [upgrade_btn, manage_btn, cancel_btn]:
		if b.get_meta("icon_for", "") == b.text:
			continue
		b.set_meta("icon_for", b.text)
		var id := ""
		for key in ACTION_ICONS:
			if b.text.begins_with(key):
				id = ACTION_ICONS[key]
				break
		b.icon = UiTheme.icon(id) if id != "" else null

## The Vezir's current advice under the construction chip; glows when the reward is ready.
func _refresh_quest() -> void:
	var q := GameState.current_quest()
	quest_chip.visible = not q.is_empty() and not dialog.visible
	if q.is_empty():
		return
	var p := GameState.quest_progress(q)
	var ready := p[0] >= p[1]
	_quest_title.text = q["title"]
	_quest_state.text = "Vezir · Ödül hazır! Dokun" if ready else "Vezir'in tavsiyesi · %d / %d" % [p[0], p[1]]
	# A ready reward makes the scroll glow gently.
	quest_chip.self_modulate = Color(1.0, 1.0, 1.0) if not ready else Color(1.0, 0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.006), 0.75)
	_place_quest()

## The Vezir's scroll sits in the bottom-left corner, above the building panel when one is open.
func _place_quest() -> void:
	var view := get_viewport_rect().size
	var left := maxf(_safe.position.x, 0.0) + 14.0
	var floor_y := view.y - maxf(view.y - _safe.end.y, 0.0) - 6.0
	if bottom_panel.visible:
		floor_y = bottom_panel.get_global_rect().position.y - 8.0
	quest_chip.reset_size()
	quest_chip.position = Vector2(left, floor_y - quest_chip.size.y)

# Only display values supplied by the economy. A real zero must not look unknown.
## Kahve, çini and güherçile share one chip in the top bar, like the other goods.
var _lux_values: Dictionary = {}
const LUXURIES := ["kahve", "cini", "guherchile"]

func _build_luxury_chip() -> void:
	var template: PanelContainer = resource_row.get_node("Marble")
	var chip := PanelContainer.new()
	chip.name = "Luxury"
	chip.custom_minimum_size = Vector2(0, 40)
	chip.add_theme_stylebox_override("panel", template.get_theme_stylebox("panel"))
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			dialog.open_resource("lux"))
	resource_row.add_child(chip)
	resource_row.move_child(chip, template.get_index() + 1)
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 10)
	chip.add_child(margin)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 4)
	margin.add_child(row)
	for res in LUXURIES:
		var icon := TextureRect.new()
		icon.texture = load(UiTheme.art_path("res://assets/ui/%s.svg" % res))
		icon.custom_minimum_size = Vector2(27, 27)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var value := UiTheme.label("", 21, Color(0.9529, 0.8941, 0.8, 1), UiTheme.bold_font())
		value.name = "Lux_" + res
		value.custom_minimum_size = Vector2(46, 0)
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(value)
		_lux_values[res] = value

func _luxury_summary() -> String:
	var parts: Array[String] = []
	for res in LUXURIES:
		var r := GameState.rate_per_hour(res)
		parts.append("%s %s%s" % [GameData.resource_name(res), GameState.format_amount(GameState.amount(res)),
			(" (%+.0f/sa)" % r) if absf(r) >= 0.5 else ""])
	return " · ".join(parts)

func set_resource_amounts(snapshot: Dictionary) -> void:
	for key in RESOURCE_NODES:
		var amount: Variant = snapshot.get(key)
		var value: Label = resource_row.get_node(RESOURCE_NODES[key] + "/Margin/Row/Value")
		value.text = "—" if amount == null else str(amount)

func _refresh_resources() -> void:
	var cap := int(GameState.storage_cap())
	var fmt := func(res: String) -> String:
		return GameState.format_amount(GameState.amount(res))
	set_resource_amounts({
		"wood": fmt.call("kereste"), "marble": fmt.call("mermer"), "gold": fmt.call("akce"),
		"population": "%s/%s" % [fmt.call("nufus"), GameState.format_amount(int(GameState.housing_cap()))],
	})
	var rates := {"Wood": "kereste", "Marble": "mermer", "Gold": "akce"}
	for chip in rates:
		var r := roundi(GameState.rate_per_hour(rates[chip]))
		_rate_labels[chip].text = "+%s/sa" % GameState.format_amount(r) if r > 0 else ""
	var cap_lux := GameState.storage_cap()
	for res in _lux_values:
		var v: Label = _lux_values[res]
		v.text = GameState.format_amount(GameState.amount(res))
		var falling := GameState.rate_per_hour(res) < 0.0
		v.add_theme_color_override("font_color", C_WARN if falling or GameState.amount(res) >= cap_lux else Color(0.9529, 0.8941, 0.8, 1))
	var growth := GameState.growth_per_hour()
	_rate_labels["Population"].text = ("%+d/sa" % roundi(growth)) if absf(growth) >= 0.5 else ""
	# Goods at the Ambar limit turn amber so the player knows production is wasted.
	for pair in [["Wood", "kereste"], ["Marble", "mermer"]]:
		var value: Label = resource_row.get_node(pair[0] + "/Margin/Row/Value")
		var full: bool = GameState.amount(pair[1]) >= cap
		value.add_theme_color_override("font_color", C_WARN if full else Color(0.9529, 0.8941, 0.8, 1))
		if _fills.has(pair[1]):
			var share := clampf(GameState.amount(pair[1]) / maxf(1.0, float(cap)), 0.0, 1.0)
			_fills[pair[1]].value = share
			_fills[pair[1]].modulate = C_WARN if share >= 0.9 else Color.WHITE

func set_view(view: String) -> void:
	_view = view
	view_btn.text = "Ada" if view == "city" else "Şehir"
	view_btn.set_icon_name("ada" if view == "city" else "sehir")
	world_btn.disabled = view == "world"

func close_panel() -> void:
	_on_close_pressed()
	dialog.close()

## Bottom panel for something tapped on the island.
func show_island_info(info: Dictionary) -> void:
	_active_slot = null
	info_btn.visible = false
	_island_info = info
	title_label.text = info.get("name", "")
	manage_btn.visible = false
	cancel_btn.visible = false
	upgrade_btn.visible = true
	upgrade_btn.disabled = false
	cost_label.text = ""
	cost_label.add_theme_color_override("font_color", C_COST)
	preview.texture = PLOT_PREVIEW
	var here: bool = info.get("island", "") == GameState.city.get("island", "")
	match info.get("kind"):
		"player":
			if info["city_index"] == GameState.current:
				meta_label.text = "Bu şehir  ·  %d bina" % _building_count()
				upgrade_btn.text = "Şehre git"
			else:
				var other: Dictionary = GameState.cities[info["city_index"]]
				meta_label.text = "Senin şehrin  ·  %s nüfus" % GameState.format_amount(floori(other["population"]))
				upgrade_btn.text = "Şehre geç"
				manage_btn.text = "Kaynak gönder"
				manage_btn.visible = true
		"neighbor":
			meta_label.text = "%s  ·  Seviye %d" % [info["owner"], info["level"]]
			var town := GameState.ai_city(info["island"], info["id"])
			cost_label.text = "Muhafız ~%d asker · Sur %d%s" % [
				CityDialog.round_guess(GameState.Battle.count(town["units"])), town["wall"],
				" · Donanması var" if GameState.Battle.count(town["fleet"]) > 0 else ""]
			upgrade_btn.text = "Yağma et"
			manage_btn.text = "Diplomasi"
			manage_btn.visible = true
			if GameState.has_treaty(info["owner"]):
				cost_label.text += " · Anlaşmalı"
			var held: Dictionary = GameState.stationed_at(info["island"], info["id"])
			if not held.is_empty():
				cost_label.text += " · " + ("Senin işgalinde" if held["kind"] == "occupy" else "Senin ablukanda")
		"camp":
			var band := GameState.ai_city(info["island"], info["id"])
			meta_label.text = "Eşkıyalar  ·  Seviye %d" % band["level"]
			cost_label.text = "~%d eşkıya · Çit %d · Ganimet ~%s akçe" % [
				CityDialog.round_guess(GameState.Battle.count(band["units"])), band["wall"], GameState.format_amount(int(band["stock"].get("akce", 0)))]
			upgrade_btn.text = "Saldır"
		"site":
			var res: String = info["resource"]
			meta_label.text = "Ada ocağı  ·  Seviye %d" % GameState.site_level(res, info["island"])
			if here:
				meta_label.text += "  ·  %d işçi" % int(GameState.workers.get(res, 0))
				cost_label.text = "%s %s / saat" % [GameState.format_amount(roundi(GameState.rate_per_hour(res))), GameData.resource_name(res).to_lower()]
				upgrade_btn.text = "Yönet"
			else:
				cost_label.text = "Bu adada şehrin yok; işçi gönderemezsin."
				upgrade_btn.visible = false
		"monument":
			var isl: String = info["island"]
			var def := GameData.island_abide(isl)
			meta_label.text = "Ada abidesi  ·  Seviye %d" % GameState.abide_level(isl)
			cost_label.text = "%s: %s" % [def.get("name", ""), CityDialog.abide_effect_text(def, GameState.abide_value(isl))]
			if GameState.abide_active_left(isl) > 0:
				cost_label.text += "  ·  Bereket sürüyor: %s" % GameState.format_duration(GameState.abide_active_left(isl))
			if here:
				upgrade_btn.text = "Yönet"
			else:
				cost_label.text += "  ·  Bu adada şehrin yok"
				upgrade_btn.visible = false
		"settling":
			meta_label.text = "Yerleşimciler yolda"
			upgrade_btn.visible = false
		"island":
			meta_label.text = "%s adası  ·  %d komşu şehir" % [GameData.resource_name(info["resource"]), info["neighbors"]]
			cost_label.text = "Yolculuk %s" % GameState.format_duration(info["distance"])
			if not info["own"].is_empty():
				cost_label.text += "  ·  Şehirlerin: " + ", ".join(info["own"])
			upgrade_btn.text = "Adaya git"
		_:
			meta_label.text = "Boş şehir yeri"
			cost_label.text = "Buraya yeni bir şehir (sancak) kurabilirsin."
			upgrade_btn.text = "Sancak kur"
	_open_panel()

func _building_count() -> int:
	var count := 0
	for plot_id in GameState.plots:
		if GameState.building_of(plot_id) != "":
			count += 1
	return count

func show_slot_info(slot: Node2D) -> void:
	_island_info = {}
	upgrade_btn.visible = true
	_active_slot = slot
	_refresh_panel()
	_open_panel()

## The building panel slides up from the bottom; the menu dock steps aside.
func _open_panel() -> void:
	var was_open := bottom_panel.visible
	bottom_panel.show()
	nav.hide()
	_place_quest.call_deferred()
	if was_open:
		return
	var margin: MarginContainer = $BottomPanel/Margin
	margin.position.y = 60.0
	bottom_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(margin, "position:y", 0.0, 0.22)
	tw.tween_property(bottom_panel, "modulate:a", 1.0, 0.15)

func _refresh_panel() -> void:
	if not is_instance_valid(_active_slot):
		return
	var level: int = _active_slot.building_level
	info_btn.visible = _active_slot.building_id != ""
	title_label.text = _active_slot.building_name
	meta_label.text = "%s  ·  %s" % [_active_slot.category, "Boş yuva" if level == 0 else "Seviye %d" % level]
	var effect := _effect_text(_active_slot.building_id, level)
	if effect != "":
		meta_label.text += "  ·  " + effect
	_refresh_actions()
	preview.texture = PLOT_PREVIEW
	if _active_slot.art_texture:
		var thumb := AtlasTexture.new()
		var tex: Texture2D = _active_slot.art_texture
		thumb.atlas = tex
		thumb.region = Rect2(ART_THUMBNAIL.position * tex.get_size() / 256.0, ART_THUMBNAIL.size * tex.get_size() / 256.0)
		thumb.filter_clip = true
		preview.texture = thumb

func _effect_text(building_id: String, level: int) -> String:
	match building_id:
		"divan":
			return "Nüfus sınırı %s" % GameState.format_amount(int(GameData.effect("divan", "housing", level)))
		"ambar":
			return "Depo %s" % GameState.format_amount(int(GameState.storage_cap()))
		"kilerhane":
			return "Kahve harcaması -%%%d" % int(GameData.effect("kilerhane", "coffee_save_pct", level))
		"kahvehane":
			return "Memnuniyet +%d · %d ikram basamağı" % [int(GameData.effect("kahvehane", "happiness", level)), level]
		"palace", "hamam":
			return "Memnuniyet +%d" % int(GameData.effect(building_id, "happiness", level))
		"medrese":
			return "%d âlim yeri" % int(GameData.effect("medrese", "scholars", level))
		"korsan_kalesi":
			return "%d tayfa yeri" % int(GameData.effect("korsan_kalesi", "crew_cap", level))
		"baltaci_ocagi", "tascibasi", "kahve_degirmeni", "cinihane", "baruthane":
			return "%s üretimi +%%%d" % [GameData.resource_name(GameData.building(building_id)["boosts"]), int(GameData.effect(building_id, "prod_pct", level))]
		"neccarhane", "mimar_odasi":
			return "%s masrafı -%%%d" % [GameData.resource_name(GameData.building(building_id)["discounts"]), int(GameData.effect(building_id, "discount_pct", level))]
		"cami":
			return "Memnuniyet +%d · nüfus artışı +%%%d" % [int(GameData.effect("cami", "happiness", level)), int(GameData.effect("cami", "growth_pct", level))]
		"tophane":
			return "En çok %d. aşama geliştirme" % mini(3, 1 + (level - 1) / 6)
		"antrepo":
			return "Depo %s" % GameState.format_amount(int(GameState.storage_cap()))
		"sancakbeyi_konagi":
			return "Yolsuzluk %%%d" % roundi(GameState.corruption() * 100.0)
	return ""

## Button text and state follow GameState: cost, duration, running job, queue, max level.
func _refresh_actions() -> void:
	if not is_instance_valid(_active_slot):
		return
	var plot_id: String = _active_slot.slot_id
	var building_id: String = _active_slot.building_id
	var job := GameState.job_for(plot_id)
	manage_btn.visible = building_id in ["divan", "medrese", "iskele", "bedesten", "kisla", "tersane", "hafiyehane", "kervansaray", "korsan_kalesi", "cami", "tophane", "kahvehane"] and _active_slot.building_level > 0
	manage_btn.text = "Yönet"
	cancel_btn.visible = not job.is_empty()
	cost_label.text = ""
	cost_label.add_theme_color_override("font_color", C_COST)
	if not job.is_empty():
		upgrade_btn.text = "İnşa ediliyor · %s" % GameState.format_duration(GameState.seconds_left(job))
		upgrade_btn.disabled = true
		cost_label.text = "%s, seviye %d oluyor" % [GameData.building_name(job["building"]), job["target_level"]]
		return
	if building_id == "":
		var options := GameState.buildable_on(plot_id)
		upgrade_btn.text = "İnşa Et" if not options.is_empty() else "Kurulacak bina yok"
		upgrade_btn.disabled = options.is_empty()
		if not options.is_empty():
			cost_label.text = "%d bina kurulabilir" % options.size()
		return
	var result := GameState.check_upgrade(plot_id)
	var cost := GameState.next_level_cost(plot_id)
	if result != GameState.Result.MAX_LEVEL:
		cost_label.text = "Gerekli: " + CityDialog.cost_text(cost)
		if not GameState.can_afford(cost):
			cost_label.add_theme_color_override("font_color", C_WARN)
	match result:
		GameState.Result.OK, GameState.Result.NOT_ENOUGH:
			var seconds := GameState.build_time(building_id, _active_slot.building_level + 1)
			upgrade_btn.text = "Yükselt · %s" % GameState.format_duration(seconds)
		GameState.Result.BUSY:
			upgrade_btn.text = "İnşaat sırası dolu"
		GameState.Result.MAX_LEVEL:
			upgrade_btn.text = "En üst seviye"
		_:
			upgrade_btn.text = "Yükseltilemez"
	upgrade_btn.disabled = result != GameState.Result.OK

func _on_plot_changed(plot_id: String) -> void:
	if is_instance_valid(_active_slot) and _active_slot.slot_id == plot_id:
		_refresh_panel()

func _on_upgrade_pressed() -> void:
	if not _island_info.is_empty():
		match _island_info.get("kind"):
			"player":
				if _island_info["city_index"] == GameState.current:
					view_requested.emit("city")
				else:
					GameState.switch_city(_island_info["city_index"])
					view_requested.emit("city")
			"site":
				dialog.open_site(_island_info["resource"])
			"monument":
				dialog.open_abide()
			"island":
				island_requested.emit(_island_info["id"])
			"empty":
				dialog.open_colony(_island_info["island"], _island_info["id"])
			"neighbor", "camp":
				dialog.open_raid(_island_info["island"], _island_info["id"])
		return
	if not is_instance_valid(_active_slot):
		return
	if _active_slot.building_id == "":
		dialog.open_build_menu(_active_slot.slot_id)
	else:
		_report(GameState.start_upgrade(_active_slot.slot_id), _active_slot.building_id)
	_refresh_actions()

## Short feedback after a construction request.
func _report(result: int, building_id: String) -> void:
	match result:
		GameState.Result.OK:
			show_toast("%s inşaatı başladı" % GameData.building_name(building_id))
		GameState.Result.NOT_ENOUGH:
			show_toast("Kaynak yetmiyor", true)
		GameState.Result.BUSY:
			show_toast("Önce süren inşaat bitmeli", true)

func _on_manage_pressed() -> void:
	if not _island_info.is_empty():
		if _island_info.get("kind") == "player":
			dialog.open_transport(_island_info["city_index"])
		elif _island_info.get("kind") == "neighbor":
			dialog.open_diplomacy(_island_info["island"], _island_info["id"])
		return
	if not is_instance_valid(_active_slot):
		return
	match _active_slot.building_id:
		"medrese":
			dialog.open_medrese()
		"iskele":
			dialog.open_iskele()
		"bedesten":
			dialog.open_market()
		"kisla", "tersane", "hafiyehane":
			dialog.open_army(_active_slot.building_id)
		"kervansaray":
			dialog.open_treaties()
		"korsan_kalesi":
			dialog.open_pirate()
		"kahvehane":
			dialog.open_kahvehane()
		"cami":
			dialog.open_abide()
		"tophane":
			dialog.open_tophane()
		_:
			dialog.open_divan()

func _on_cancel_pressed() -> void:
	if is_instance_valid(_active_slot):
		GameState.cancel_job(_active_slot.slot_id)
		_refresh_actions()

func _on_close_pressed() -> void:
	if is_instance_valid(_active_slot) or not _island_info.is_empty():
		selection_closed.emit()
	_active_slot = null
	_island_info = {}
	preview.texture = null
	bottom_panel.hide()
	nav.show()
	_place_quest.call_deferred()
