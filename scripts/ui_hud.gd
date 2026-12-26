extends Control
## Everything drawn over the map. The middle of the screen belongs to the city.
## Upright: one header (portrait, town, money, goods), the builders and quick
## buttons under it, the Vezir and five tabs at the bottom. Landscape: the same
## parts in the corners. Their look comes from scripts/ui/bars.gd.
## A tapped building gets its name above it and round action buttons under it.

signal town_wanted   # the whole town should be seen: a tower looks for its site
signal selection_closed
signal view_requested(view: String)
signal focus_plot_requested(plot_id: String)
signal look_requested(at: Vector2)
signal island_requested(island_id: String)
signal town_requested(island_id: String, spot: String)
signal visit_requested(island_id: String, spot: String)

const Sight := preload("res://scripts/sight.gd")
const CityDialog := preload("res://scripts/ui/city_dialog.gd")
const BuildSheet := preload("res://scripts/ui/build_sheet.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const ShieldCard := preload("res://scripts/ui/shield_card.gd")
const IconButton := preload("res://scripts/ui/icon_button.gd")
const TouchButton := preload("res://scripts/ui/touch_button.gd")
const Advisors := preload("res://scripts/core/advisors.gd")
const Kesif := preload("res://scripts/core/kesif.gd")
const StatePage := preload("res://scripts/ui/state_page.gd")
const Avatar := preload("res://scripts/ui/avatar.gd")
const Bars := preload("res://scripts/ui/bars.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const ForeignCity := preload("res://scripts/ui/foreign_city.gd")
const PaperSkin := preload("res://scripts/ui/tall_skin.gd")
const SeaChart := preload("res://scripts/ui/sea_chart.gd")
const SNAPSHOT := {"wood": "kereste", "marble": "mermer", "gold": "akce"}
## The goods on the top bar, left to right: chip name and resource.
const CHIPS := [["Wood", "kereste"], ["Marble", "mermer"], ["Kahve", "kahve"], ["Cini", "cini"],
	["Guherchile", "guherchile"], ["Gold", "akce"]]
const C_COST := Color("f6ecd6")
const C_WARN := Color(0.88, 0.54, 0.42, 1)
const C_VALUE := Color("fff3df")
## Round buttons under a building: logical size (disc + caption).
const ACTION_TILE := Vector2(78, 98)
const C_INK_TEXT := Color("3b2412")

@onready var resource_row: HBoxContainer = $TopBar/Margin/HBox

var dialog: Control
var build_sheet: Control
## Someone else's city on the island: who rules it and every order for it.
var city_sheet: Control
## The actions of what is selected: round buttons and the price under them.
var bottom_panel: PanelContainer
var _art_box: PanelContainer
var _card_row: HBoxContainer
var _card_side: VBoxContainer
## Upright layout: the bar behind the menu and the offer of a second builder.
var nav_bar: Panel
var berat_btn: IconButton
var _upright := false
## Name and level above the selected building.
var ribbon: VBoxContainer
var _card_art: TextureRect
var _card_tween: Tween
var title_label: Label
var meta_label: Label
var cost_label: Label
var cost_row: HFlowContainer
var upgrade_btn: IconButton
var manage_btn: IconButton
var cancel_btn: IconButton
var info_btn: IconButton
var close_btn: IconButton
var view_btn: IconButton
var nav: GridContainer
var city_badge: Button
var tugra_chip: Button
var world_btn: IconButton
var square_btn: IconButton
## The island on the island map, set by main.gd.
var shown_island := ""
## Coordinates, the way home and the chart of the whole sea (world view).
var sea_chart: Control
var missions_btn: IconButton
var reports_btn: IconButton
var tasks_btn: IconButton
var alliance_btn: IconButton
var celebration: Control
## The player level last shown, so a new one can be cheered.
var _seen_level := 0
## The profile plaque (top-left): opens the profile and the settings.
var profile_btn: Button
## Three ribbons below the same player medallion.
var city_panel: PanelContainer
var people_btn: Button
## Six permanent counters with production in their detail pages.
var _chips: Dictionary = {}
var avatar: Avatar
## The four advisors; only those with news are shown: {id: {"button", "badge", "glow"}}.
var advisors: Dictionary = {}
var advisor_bar: VBoxContainer
var _advisor_pulse := 0.0
var online_btn: Button
var queue_chip: PanelContainer
var quest_chip: PanelContainer
var tip_chip: Button          # "Beklerken": one thing to do while the advice is on its way
var _tip := {}
var _tip_at := -INF
var _sure := preload("res://scripts/ui/sure.gd").new()   # Tuğra is asked twice
var _quest_title: Label
var _quest_state: Label
## The Vezir's pointing hand: shows where the current advice is done.
var hand: TextureRect
var toast: PanelContainer
var _queue_label: Label
var _queue_time: Label
var _queue_bar: ProgressBar
var _toast_label: Label
var _toast_tween: Tween
var _safe := Rect2()
var _active_slot: Node2D = null
var _island_info: Dictionary = {}
## Screen point the island or world selection was tapped at.
var _tap_point := Vector2.ZERO
var _cost_key := ""
## True while one selection replaces another (closing the cards must not drop it).
var _switching := false
var _view := "city"
var _time := 0.0
## Set by main: where the Vezir's hand looks for plots.
var city_map: Node2D

func _ready() -> void:
	theme = UiTheme.build()
	_build_chrome()
	_build_context()
	_build_picks()
	preload("res://scripts/ui/closed_door.gd").watch(self)
	dialog = CityDialog.new()
	dialog.name = "Dialog"
	add_child(dialog)
	dialog.akin_wanted.connect(open_akin)
	dialog.drill_wanted.connect(func(times: float): show_akin(GameState.drill_defense(times)))
	dialog.practice_wanted.connect(open_practice)
	dialog.bag_wanted.connect(_show_bag)
	dialog.tip_wanted.connect(_follow_tip)
	dialog.shield_risked.connect(ask_shield)
	dialog.sea_practice_wanted.connect(func(): show_akin(GameState.naval.practice(), "", [], true))
	dialog.sea_strike_wanted.connect(func(): show_akin(GameState.naval.open_strike(), "", [], false, func(d: RefCounted) -> Dictionary: return GameState.siege.strike("port", d.result())))
	dialog.conquest_wanted.connect(_go_conquer)
	dialog.patrol_wanted.connect(_go_patrol)
	dialog.pasha_joined.connect(func(id):
		celebration.banner(GameData.pashas["who"][id]["name"], GameState.pashas.face(id), "Divanına katıldı!"))
	dialog.ornament_tried.connect(_try_ornament)
	dialog.closed.connect(func(): _offer_practice.call_deferred())
	dialog.akin_film.connect(func(fight: Dictionary): show_akin(GameState.akin_again(fight), "", fight["akin"]["orders"].duplicate()))
	dialog.notice.connect(show_toast)
	dialog.map_target.connect(func(id: String): island_requested.emit(id))
	dialog.town_target.connect(func(id: String, spot: String): town_requested.emit(id, spot))
	dialog.plot_wanted.connect(func(id: String): focus_plot_requested.emit(id))
	dialog.move_wanted.connect(start_move)
	_make_place_bar()
	dialog.talk_wanted.connect(open_chat)
	dialog.tower_wanted.connect(start_tower)
	dialog.tower_shown.connect(func(i: int):
		close_panel()
		look_requested.emit(preload("res://scripts/core/kule.gd").site(i)))
	dialog.work_shown.connect(func(id: String):
		close_panel()
		var at: Array = GameState.works.def(id)["at"]
		look_requested.emit(Vector2(at[0], at[1])))
	dialog.view_wanted.connect(func(v: String): view_requested.emit(v))
	build_sheet = BuildSheet.new()
	build_sheet.name = "BuildSheet"
	add_child(build_sheet)
	build_sheet.notice.connect(show_toast)
	_make_chat()
	city_sheet = ForeignCity.new()
	city_sheet.name = "ForeignCity"
	add_child(city_sheet)
	city_sheet.notice.connect(show_toast)
	city_sheet.order.connect(_on_foreign_order)
	city_sheet.closed.connect(func():
		if not _switching:
			_on_close_pressed())
	# Closing the cards drops the plot; after a build its countdown and İptal show.
	build_sheet.closed.connect(func():
		if _switching or not is_instance_valid(_active_slot) or bottom_panel.visible:
			return
		if GameState.job_for(_active_slot.slot_id).is_empty():
			_on_close_pressed()
		else:
			_refresh_panel()
			_open_panel())
	move_child(toast, -1)
	celebration = load("res://scripts/ui/celebration.gd").new()
	celebration.name = "Celebration"
	add_child(celebration)
	_offer_daily.call_deferred()
	GameState.tasks_changed.connect(_refresh_nav)
	GameState.plot_changed.connect(_on_plot_changed)
	GameState.resources_changed.connect(_refresh_resources)
	GameState.job_finished.connect(_on_job_finished)
	GameState.mood_fell.connect(_on_mood_fell)
	GameState.research_changed.connect(func(): _refresh_nav())
	GameState.queue_changed.connect(_refresh_queue)
	GameState.city_changed.connect(_on_city_changed)
	GameState.profile_changed.connect(_refresh_nav)
	GameState.missions_changed.connect(_refresh_nav)
	GameState.mission_arrived.connect(_on_mission_arrived)
	GameState.reports_changed.connect(_refresh_nav)
	GameState.news_changed.connect(_refresh_advisors)
	GameState.tale_changed.connect(_on_tale)
	GameState.work_risen.connect(_on_work_risen)
	GameState.city_renamed.connect(func(_i): _refresh_nav())
	GameState.report_added.connect(_on_report_added)
	GameState.cruise_finished.connect(func(c: Dictionary):
		show_toast("%s döndü: +%d korsan puanı" % [c["name"], int(c["points"])]))
	GameState.attack_incoming.connect(func(m: Dictionary):
		show_toast({"occupy": "%s şehrini işgale geliyor!", "blockade": "%s limanını kapatmaya geliyor!"}.get(m.get("goal", ""), "%s öç almak için yola çıktı!") % m.get("owner", ""), true)
		_refresh_nav())
	get_viewport().size_changed.connect(_apply_safe_area)
	_refresh_resources()
	_refresh_queue()
	_refresh_nav()
	_refresh_advisors()
	_apply_safe_area()
	_refresh_online()

const TILE_EDGE := preload("res://assets/ui/iznik/lale.webp")
const INK := Color("071a30f9")
const BRASS := Color("e2b869")

func _edge(target: Control, x: float, y: float, w: float, h: float) -> void:
	target.draw_texture_rect_region(TILE_EDGE, Rect2(x,y,w,h), Rect2(0,320,1500,14), Color("ffffffd6"))

## Upright: goods, player, town and builder share one enamel header.
var header: Panel

func _draw_header() -> void:
	Bars.surface(header, header.size, true)

func _draw_goods() -> void:
	var bar: Control = $TopBar
	if _upright:   # one quiet strip, hairlines between the goods
		Bars.well(bar, Rect2(Vector2.ZERO, bar.size))
		for i in range(1, resource_row.get_child_count()):
			var x: float = $TopBar/Margin.position.x + resource_row.position.x + resource_row.get_child(i).position.x
			bar.draw_line(Vector2(x, 9), Vector2(x, bar.size.y - 9), Color(1, 1, 1, 0.12), 1.0)
		return
	var box := Rect2(Vector2.ZERO,bar.size)
	if box.size.x < 40 or box.size.y < 10:
		return
	var frame := StyleBoxFlat.new()
	frame.bg_color = INK
	frame.border_color = BRASS
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(9)
	frame.shadow_size = 2
	bar.draw_style_box(frame,box)
	for y in [1.0,bar.size.y-5.0]:
		_edge(bar,8,y,bar.size.x-16,4)
	for i in range(1,resource_row.get_child_count()):
		var chip: Control = resource_row.get_child(i)
		var p := Vector2($TopBar/Margin.position.x + resource_row.position.x + chip.position.x - 8,bar.size.y/2)
		var a := PackedVector2Array()
		for v in [Vector2(0,-6),Vector2(5,0),Vector2(0,6),Vector2(-5,0)]:
			a.append(p+v)
		bar.draw_colored_polygon(a, BRASS)

func _draw_shelf() -> void:
	Bars.shelf(nav_bar, nav_bar.size)

## Landscape: ribbons behind the plaque's words.
func _draw_ribbons() -> void:
	if _upright or not is_instance_valid(tugra_chip):
		return
	for b in [city_badge,people_btn,tugra_chip]:
		var start: Vector2 = b.get_parent().position + b.position
		var x := 55.0
		var end := city_panel.size.x - (0 if b==city_badge else (18 if b==people_btn else 39))
		var y: float = start.y
		var h: float = b.size.y
		if end < 140 or h<4:
			continue
		var points := PackedVector2Array([Vector2(x,y),Vector2(end-12,y),Vector2(end,y+h/2),Vector2(end-12,y+h),Vector2(x,y+h),Vector2(x,y)])
		city_panel.draw_colored_polygon(points,INK)
		city_panel.draw_polyline(points,BRASS,1.6,true)
		_edge(city_panel,x,y+1,end-x-13,2.5)
		_edge(city_panel,x,y+h-3.5,end-x-13,2.5)

## The corners: goods top-right, plaque and settings top-left, menu medallions
## bottom-right, the construction pill, the Vezir and the toast.
func _build_chrome() -> void:
	var top_bar: PanelContainer = $TopBar
	top_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	top_bar.draw.connect(_draw_goods)
	resource_row.sort_children.connect(top_bar.queue_redraw)
	top_bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin: MarginContainer = $TopBar/Margin
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 15 if side in ["left","right"] else 5)
	resource_row.add_theme_constant_override("separation", 16)
	resource_row.alignment = BoxContainer.ALIGNMENT_END
	resource_row.minimum_size_changed.connect(_apply_safe_area.call_deferred)
	for pair in CHIPS:
		_resource_chip(pair[0], pair[1])

	# The city panel (top-left): the arma medallion opens the profile, the
	# city name the list of cities, the people the Divan.
	header = Panel.new()
	header.name = "Header"
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	header.draw.connect(_draw_header)
	header.hide()
	add_child(header)
	move_child(header, 0)
	city_panel = PanelContainer.new()
	city_panel.name = "CityPanel"
	city_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	city_panel.draw.connect(_draw_ribbons)
	add_child(city_panel)
	var ph := HBoxContainer.new()
	ph.name = "Inside"
	ph.add_theme_constant_override("separation", 6)
	city_panel.add_child(ph)
	profile_btn = Button.new()
	profile_btn.name = "ProfileButton"
	profile_btn.focus_mode = Control.FOCUS_NONE
	profile_btn.tooltip_text = "Profil ve ayarlar"
	profile_btn.custom_minimum_size = Vector2(110, 110)
	profile_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_flat(profile_btn)
	profile_btn.pressed.connect(func(): dialog.open_settings())
	ph.add_child(profile_btn)
	avatar = Avatar.new()
	avatar.name = "Avatar"
	avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile_btn.add_child(avatar)
	var pv := VBoxContainer.new()
	pv.name = "Info"
	pv.sort_children.connect(city_panel.queue_redraw)
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 2)
	ph.add_child(pv)
	city_badge = TouchButton.new()
	city_badge.reach = Vector4(6, 26, 0, 0)
	city_badge.name = "CityBadge"
	city_badge.focus_mode = Control.FOCUS_NONE
	city_badge.alignment = HORIZONTAL_ALIGNMENT_LEFT
	city_badge.add_theme_font_override("font", UiTheme.title_font())
	city_badge.add_theme_font_size_override("font_size", 26)
	city_badge.tooltip_text = "Şehirlerin"
	UiTheme.outline(city_badge, 6)
	_flat(city_badge)
	city_badge.clip_text = true
	city_badge.add_theme_constant_override("h_separation", 0)
	city_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	city_badge.custom_minimum_size = Vector2(172, 38)
	pv.custom_minimum_size.x = 195
	city_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		city_badge.add_theme_color_override(state, Color("f3d58a"))
	city_badge.pressed.connect(func(): dialog.open_cities())
	pv.add_child(city_badge)
	people_btn = _stat_button("PeopleButton", UiTheme.resource_icon("nufus"), "Nüfus · Divan")
	people_btn.pressed.connect(func(): dialog.open_divan())
	people_btn.custom_minimum_size.y = 34
	people_btn.reach = Vector4(6, 1, 30, 26)
	people_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	people_btn.custom_minimum_size.x = 153
	people_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pv.add_child(people_btn)
	tugra_chip = TouchButton.new()
	tugra_chip.reach = Vector4(4, 14, 8, 12)
	tugra_chip.name = "TugraChip"
	tugra_chip.focus_mode = Control.FOCUS_NONE
	tugra_chip.add_theme_font_override("font", UiTheme.bold_font())
	tugra_chip.add_theme_font_size_override("font_size", 20)
	tugra_chip.icon = preload("res://assets/ui/iznik_07/muhur.webp")
	tugra_chip.add_theme_constant_override("icon_max_width", 28)
	tugra_chip.add_theme_constant_override("h_separation", 4)
	UiTheme.outline(tugra_chip, 5)
	_flat(tugra_chip)
	tugra_chip.custom_minimum_size = Vector2(136, 34)
	tugra_chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tugra_chip.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tugra_chip.add_theme_color_override("font_color", Color("ffdf90"))
	tugra_chip.pressed.connect(func(): dialog.open_vip())
	pv.add_child(tugra_chip)
	_refresh_profile()

	# Connection state next to the city name; tap to retry after an error.
	online_btn = Button.new()
	online_btn.name = "OnlineButton"
	online_btn.flat = true
	online_btn.focus_mode = Control.FOCUS_NONE
	online_btn.add_theme_font_override("font", UiTheme.bold_font())
	online_btn.add_theme_font_size_override("font_size", 16)
	online_btn.hide()
	online_btn.pressed.connect(func():
		var online := get_node_or_null("/root/Online")
		if online and online.status == online.Status.ERROR:
			online.connect_and_sync())
	add_child(online_btn)
	var online_node := get_node_or_null("/root/Online")
	if online_node:
		online_node.status_changed.connect(func(_s): _refresh_online())

	# Main menu: three medallions in the bottom-right corner; the World map
	# joins them once you are on the island or the sea.
	nav_bar = Panel.new()
	nav_bar.name = "NavBar"
	nav_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	nav_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	nav_bar.draw.connect(_draw_shelf)
	nav_bar.hide()
	add_child(nav_bar)
	nav = GridContainer.new()
	nav.name = "Nav"
	nav.columns = 6
	nav.add_theme_constant_override("h_separation", 4)
	nav.add_theme_constant_override("v_separation", 2)
	add_child(nav)
	tasks_btn = _nav_button("TasksButton", "Görevler", "bar:gorev")
	tasks_btn.pressed.connect(func(): dialog.open_tasks())
	alliance_btn = _nav_button("AllianceButton", "İttifak", "bar:ittifak")
	alliance_btn.pressed.connect(func(): dialog.open_alliance())
	missions_btn = _nav_button("MissionsButton", "Seferler", "bar:sefer")
	missions_btn.pressed.connect(func(): dialog.open_missions())
	reports_btn = _nav_button("ReportsButton", "Ulak", "bar:rapor")
	reports_btn.pressed.connect(func(): dialog.open_reports())
	world_btn = _nav_button("WorldButton", "Dünya", "bar:dunya")
	world_btn.pressed.connect(func(): view_requested.emit("world"))
	world_btn.hide()
	square_btn = _nav_button("SquareButton", "Meydan", "bar:meydan")
	square_btn.pressed.connect(func(): dialog.open_square(_shown_island()))
	square_btn.hide()
	sea_chart = SeaChart.new()
	sea_chart.name = "SeaChart"
	add_child(sea_chart)
	sea_chart.hide()
	view_btn = _nav_button("ViewButton", "Ada", "bar:ada")
	view_btn.tone = "teal"
	view_btn.pressed.connect(func(): view_requested.emit("island" if _view == "city" else "city"))

	queue_chip = PanelContainer.new()
	queue_chip.name = "QueueChip"
	queue_chip.add_theme_stylebox_override("panel", UiTheme.frame("capsule"))
	queue_chip.custom_minimum_size = Vector2(250, 0)
	queue_chip.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and not e.pressed and GameState.queue.is_empty():
			show_toast("Ustan boşta: bir binaya ya da boş arsaya dokun")
		elif e is InputEventMouseButton and not e.pressed and _upright:
			dialog.state.open("plan")
		elif e is InputEventMouseButton and not e.pressed:
			focus_plot_requested.emit(GameState.queue[0]["plot"]))
	add_child(queue_chip)
	_build_siege_strip()
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 3)
	qv.alignment = BoxContainer.ALIGNMENT_CENTER
	qv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_chip.add_child(qv)
	var qh := HBoxContainer.new()
	qh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qh.add_theme_constant_override("separation", 6)
	qv.add_child(qh)
	var hammer := TextureRect.new()
	hammer.texture = Bars.icon("usta")
	hammer.custom_minimum_size = Vector2(26, 26)
	hammer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hammer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hammer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qh.add_child(hammer)
	_queue_label = UiTheme.label("", UiTheme.SIZE_SMALL, UiTheme.C_TEXT, UiTheme.bold_font())
	_queue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.outline(_queue_label, 4)
	qh.add_child(_queue_label)
	_queue_time = UiTheme.label("", UiTheme.SIZE_SMALL, UiTheme.C_ACCENT, UiTheme.bold_font())
	UiTheme.outline(_queue_time, 4)
	qh.add_child(_queue_time)
	_queue_bar = ProgressBar.new()
	_queue_bar.show_percentage = false
	_queue_bar.custom_minimum_size = Vector2(0, 8)
	_queue_bar.max_value = 1.0
	_queue_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qv.add_child(_queue_bar)

	_build_quick()
	_build_vezir()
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

## The Vezir in the bottom-left corner: his portrait and his advice on a scroll.
## A pointing hand shows on the map where the advice is carried out.
func _build_vezir() -> void:
	quest_chip = PanelContainer.new()
	quest_chip.name = "QuestChip"
	quest_chip.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	quest_chip.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and not e.pressed:
			dialog.open_quest())
	add_child(quest_chip)
	tip_chip = Button.new()
	tip_chip.name = "TipChip"
	tip_chip.focus_mode = Control.FOCUS_NONE
	tip_chip.set_meta("plain", true)
	for state in ["normal", "hover", "pressed"]:
		var strip: StyleBoxFlat = Bars.tile_box("teal", 12).duplicate()
		strip.content_margin_left = 14
		strip.content_margin_right = 12
		strip.content_margin_top = 4
		strip.content_margin_bottom = 6
		tip_chip.add_theme_stylebox_override(state, strip)
	tip_chip.add_theme_font_override("font", UiTheme.bold_font())
	tip_chip.add_theme_font_size_override("font_size", 18)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		tip_chip.add_theme_color_override(state, C_VALUE)
	tip_chip.custom_minimum_size.y = 48
	tip_chip.visible = false
	tip_chip.pressed.connect(func(): _follow_tip(_tip))
	add_child(tip_chip)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", -10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_chip.add_child(h)
	var face := Panel.new()
	face.name = "Portrait"
	face.custom_minimum_size = Vector2(78, 78)
	face.size_flags_vertical = Control.SIZE_SHRINK_END
	face.add_theme_stylebox_override("panel", UiTheme.frame("medallion_dark", true))
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(face)
	var pic := TextureRect.new()
	pic.texture = load(UiTheme.art_path("res://assets/ui/vezir.svg"))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 9
	pic.offset_top = 7
	pic.offset_right = -9
	pic.offset_bottom = -9
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(pic)
	var bubble := PanelContainer.new()
	bubble.name = "Bubble"
	var look: StyleBoxFlat = Bars.tile_box("", 14).duplicate()
	look.content_margin_left = 20
	look.content_margin_right = 16
	look.content_margin_top = 5
	look.content_margin_bottom = 7
	bubble.add_theme_stylebox_override("panel", look)
	bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bubble)
	var qc := VBoxContainer.new()
	qc.add_theme_constant_override("separation", 0)
	qc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(qc)
	_quest_state = UiTheme.label("", 16, Bars.LINE, UiTheme.bold_font())
	UiTheme.outline(_quest_state, 0)
	_quest_state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qc.add_child(_quest_state)
	_quest_title = UiTheme.label("", 20, C_VALUE, UiTheme.bold_font())
	UiTheme.outline(_quest_title, 0)
	_quest_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_title.custom_minimum_size = Vector2(230, 0)
	qc.add_child(_quest_title)
	hand = TextureRect.new()
	hand.name = "Hand"
	hand.texture = UiTheme.icon("el")
	hand.custom_minimum_size = Vector2(58, 58)
	hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.hide()
	add_child(hand)

## Round portraits on the right edge; only an advisor with news shows up,
## with a gold ring (news) or a pulsing red ring (urgent).
func _build_advisors() -> void:
	advisor_bar = VBoxContainer.new()
	advisor_bar.name = "Advisors"
	advisor_bar.add_theme_constant_override("separation", 6)
	add_child(advisor_bar)
	for id in GameState.ADVISORS:
		var b := Button.new()
		b.name = "Advisor_" + id
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(62, 62)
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
		ring.set_corner_radius_all(14)
		ring.set_border_width_all(3)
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
		badge.add_theme_stylebox_override("normal", UiTheme.box(Color("c8442c"), Color("f3d9a0"), 1, 10))
		badge.position = Vector2(-8, -2)
		badge.custom_minimum_size = Vector2(26, 22)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.hide()
		b.add_child(badge)
		var a: String = id
		b.pressed.connect(func(): dialog.open_advisor(a))
		advisor_bar.add_child(b)
		advisors[id] = {"button": b, "badge": badge, "glow": glow, "level": 0}

## Upright: round buttons under the plaque for the things people look for first.
var quick_bar: VBoxContainer
var menu_btn: IconButton
var daily_btn: IconButton
var festival_btn: IconButton
var shield_btn: IconButton
var tale_btn: IconButton
var _was_shielded := false
var rest_cover: ColorRect
var _rest_text: Label

func _build_quick() -> void:
	quick_bar = VBoxContainer.new()
	quick_bar.name = "Quick"
	quick_bar.add_theme_constant_override("separation", 6)
	quick_bar.hide()
	add_child(quick_bar)
	menu_btn = IconButton.make("MenuButton", "bar:menu", "Menü", Vector2(64, 84))
	menu_btn.pressed.connect(func(): dialog.state.open("menu"))
	daily_btn = IconButton.make("DailyButton", "bar:odul", "Ödül", Vector2(64, 84))
	daily_btn.tone = "dark"
	daily_btn.pressed.connect(func(): dialog.open_daily())
	festival_btn = IconButton.make("FestivalButton", "bar:kupa", "Şenlik", Vector2(64, 84))
	festival_btn.tone = "dark"
	festival_btn.pressed.connect(func(): dialog.open_tasks("festival"))
	shield_btn = IconButton.make("ShieldButton", "bar:kalkan", "Himaye", Vector2(64, 84))
	shield_btn.tone = "dark"
	shield_btn.pressed.connect(func(): dialog.open_shield())
	tale_btn = IconButton.make("TaleButton", "bar:rapor", "Olay", Vector2(64, 84))
	tale_btn.tone = "dark"
	tale_btn.pressed.connect(func(): dialog.open_tale())
	_was_shielded = GameState.shielded()
	for b in [menu_btn, tale_btn, daily_btn, festival_btn, shield_btn]:
		quick_bar.add_child(b)

## Once a second: what waits for the player, and the cover while he rests.
func _refresh_quick() -> void:
	shield_btn.visible = GameState.shielded()
	if _was_shielded and not shield_btn.visible and is_inside_tree() and not GameState.shield_word_due():
		show_toast("Sultan'ın himayesi sona erdi. Şehrini artık kendin koru!", true)
	_was_shielded = shield_btn.visible
	_say_shield()
	_watch_alarms()
	var on: bool = _upright and nav.visible and not GameState.realm.resting()
	quick_bar.visible = on
	if on:
		daily_btn.visible = GameState.can_claim_daily()
		daily_btn.attention = daily_btn.visible
		daily_btn.badge = "!"
		festival_btn.caption = "%d gün" % maxi(1, ceili(GameState.week_left() / 86400.0))
		festival_btn.attention = not GameState.season().is_empty() and not GameState.season_state()["taken"]
		festival_btn.badge = "!" if festival_btn.attention else ""
		tale_btn.visible = not GameState.tales.waiting().is_empty()
		tale_btn.attention = tale_btn.visible
		tale_btn.badge = "!"
		quick_bar.reset_size()
		# A season of the strongholds is over: told once, when nothing else is open.
		if GameState.forts.unseen() and int(GameState.forts.past()[0]["place"]) > 0 and _calm() and get_tree().get_script() == null:
			dialog.open_forts("sezon")
	if GameState.realm.resting():
		if rest_cover == null:
			_build_rest_cover()
		var left: int = GameState.realm.rest_left()
		_rest_text.text = "Şehirlerin emniyette, halk seni bekliyor.\n\n" + ("En erken dönüş: %s sonra" % GameState.format_span(left) if left > 0 else "İstediğin an dönebilirsin.")
		rest_cover.get_node("Center/Box/EndRest").disabled = left > 0
	elif rest_cover:
		rest_cover.queue_free()
		rest_cover = null

func _build_rest_cover() -> void:
	rest_cover = ColorRect.new()
	rest_cover.name = "RestCover"
	rest_cover.color = Color(0.03, 0.07, 0.13, 0.9)
	rest_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(rest_cover)
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rest_cover.add_child(center)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.custom_minimum_size.x = 460
	box.add_theme_constant_override("separation", 22)
	center.add_child(box)
	var title := UiTheme.title("İnzivadasın", 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_rest_text = UiTheme.label("", 24, UiTheme.C_TEXT)
	_rest_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rest_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_rest_text)
	var back := UiTheme.button("Tahta dön", true)
	back.name = "EndRest"
	back.custom_minimum_size = Vector2(0, 72)
	back.pressed.connect(func():
		var why: String = GameState.realm.end_rest()
		show_toast(why if why != "" else "Hoş geldin paşam!", why != "")
		_refresh_quick())
	box.add_child(back)

func _refresh_advisors() -> void:
	var changed := false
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
		var show: bool = level > 0 or n > 0
		if entry["button"].visible != show:
			entry["button"].visible = show
			changed = true
	if changed:
		advisor_bar.reset_size()

func _tick_advisors(delta: float) -> void:
	# Each is read once a second, one after the other; urgent rings pulse every frame.
	var third := int(_advisor_pulse * 3.0)
	_advisor_pulse += delta
	if int(_advisor_pulse * 3.0) != third:
		[_refresh_advisors, _refresh_profile, _refresh_quick][int(_advisor_pulse * 3.0) % 3].call()
		if int(_advisor_pulse * 3.0) % 3 == 1:
			_refresh_chat()
	for id in advisors:
		var entry: Dictionary = advisors[id]
		entry["glow"].modulate.a = 0.55 + 0.45 * sin(_advisor_pulse * 5.0) if entry["level"] == 2 else 1.0

func _nav_button(node_name: String, text: String, icon_id: String) -> IconButton:
	var b: IconButton = IconButton.make(node_name, icon_id, text, Vector2(84, 102))
	nav.add_child(b)
	return b

## The selection: a ribbon with the name over the building and round action
## buttons with the price under it. Nothing covers the rest of the city.
## The selection card: slides in from the right and leaves the city in view.
## Name on a ribbon, the picture, level and what it gives, the price, one big
## button and the round extras (manage, cancel, encyclopedia).
func _build_context() -> void:
	bottom_panel = PanelContainer.new()
	bottom_panel.name = "BottomPanel"
	var paper := UiTheme.frame("card")
	paper.content_margin_left = 12
	paper.content_margin_right = 12
	paper.content_margin_top = 8
	paper.content_margin_bottom = 6
	bottom_panel.add_theme_stylebox_override("panel", paper)
	bottom_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	bottom_panel.hide()
	add_child(bottom_panel)
	# A price on two lines is known a frame later; the card moves up for it.
	bottom_panel.minimum_size_changed.connect(_place_context, CONNECT_DEFERRED)
	var v := VBoxContainer.new()
	v.name = "Body"
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_panel.add_child(v)
	ribbon = VBoxContainer.new()
	ribbon.name = "Ribbon"
	ribbon.add_theme_constant_override("separation", 0)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ribbon)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(head)
	title_label = UiTheme.title("", 25)
	title_label.name = "TitleLabel"
	title_label.add_theme_stylebox_override("normal", UiTheme.frame("ribbon"))
	title_label.add_theme_color_override("font_color", Color("fff3df"))
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.outline(title_label, 7, Color("3a1008"))
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title_label)
	close_btn = IconButton.make("CloseButton", "kapat", "Kapat", Vector2(56, 56))
	close_btn.tone = "dark"
	close_btn.show_caption = false
	close_btn.pressed.connect(_on_close_pressed)
	head.add_child(close_btn)
	# the picture of what is selected, on a light ground
	var art := PanelContainer.new()
	_art_box = art
	art.name = "Art"
	art.custom_minimum_size = Vector2(0, 136)
	art.add_theme_stylebox_override("panel", UiTheme.box(Color("f3e6c6"), Color("c89a4a"), 2, 10))
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(art)
	_card_art = TextureRect.new()
	_card_art.name = "Picture"
	_card_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_card_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(_card_art)
	meta_label = UiTheme.label("", 18, Color("f3d58a"), UiTheme.bold_font())
	meta_label.name = "MetaLabel"
	meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pill := UiTheme.box(Color("13233f"), Color("c89a4a"), 1, 10)
	pill.content_margin_left = 8
	pill.content_margin_right = 8
	pill.content_margin_top = 2
	pill.content_margin_bottom = 3
	meta_label.add_theme_stylebox_override("normal", pill)
	UiTheme.outline(meta_label, 4)
	meta_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(meta_label)
	var price := PanelContainer.new()
	price.name = "Price"
	price.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(price)
	var ph := HBoxContainer.new()
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	ph.add_theme_constant_override("separation", 10)
	ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price.add_child(ph)
	cost_row = HFlowContainer.new()   # five goods and the time need two lines on a phone
	cost_row.alignment = FlowContainer.ALIGNMENT_CENTER
	cost_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost_row.add_theme_constant_override("h_separation", 12)
	cost_row.add_theme_constant_override("v_separation", 4)
	cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(cost_row)
	cost_label = UiTheme.label("", 17, C_INK_TEXT, UiTheme.bold_font())
	cost_label.name = "CostLabel"
	cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ph.add_child(cost_label)
	upgrade_btn = IconButton.make("UpgradeButton", "yukselt", "Yükselt", Vector2(0, 60))
	upgrade_btn.wide = true
	upgrade_btn.pressed.connect(_on_upgrade_pressed)
	v.add_child(upgrade_btn)
	berat_btn = IconButton.make("BeratButton", "odul", "İkinci ustayı Berat ile al", Vector2(0, 56))
	berat_btn.wide = true
	berat_btn.hide()
	berat_btn.pressed.connect(func(): dialog.open_vip("berat"))
	v.add_child(berat_btn)
	var actions := HBoxContainer.new()
	actions.name = "Actions"
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 18)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(actions)
	manage_btn = _action("ManageButton", "yonet", "Yönet", actions)
	manage_btn.tone = "teal"
	manage_btn.pressed.connect(_on_manage_pressed)
	cancel_btn = _action("CancelButton", "iptal", "İptal", actions)
	cancel_btn.tone = "dark"
	cancel_btn.pressed.connect(_on_cancel_pressed)
	info_btn = _action("InfoButton", "bilgi", "Bilgi", actions)
	info_btn.tone = "dark"
	info_btn.pressed.connect(func():
		if is_instance_valid(_active_slot) and _active_slot.building_id != "":
			dialog.open_help("buildings", _active_slot.building_id))

## The picture on the card: a building's art cropped to the building itself.
func _set_card_art(tex: Texture2D, crop := true) -> void:
	var box: Control = _art_box
	box.visible = tex != null
	if tex == null:
		_card_art.texture = null
		return
	if crop:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = GameData.painted_part(tex)
		_card_art.texture = at
	else:
		_card_art.texture = tex

func _action(node_name: String, icon_id: String, caption: String, parent: Control) -> IconButton:
	var b: IconButton = IconButton.make(node_name, icon_id, caption, ACTION_TILE)
	parent.add_child(b)
	return b

## A single camera hole in the middle of the top edge, not a wide notch.
static func _small_camera(cutouts: Array, screen: Vector2) -> bool:
	if cutouts.size() != 1:
		return false
	var hole := Rect2(cutouts[0])
	return hole.size.x < screen.x * 0.14 and absf(hole.get_center().x - screen.x * 0.5) < screen.x * 0.06

## Keeps every corner piece out of notches and rounded screen corners.
func _apply_safe_area() -> void:
	var view := get_viewport_rect().size
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := Rect2(Vector2.ZERO, view)
	if OS.has_feature("mobile") and screen.x > 0:
		var s := DisplayServer.get_display_safe_area()
		var k := view / screen
		safe = Rect2(Vector2(s.position) * k, Vector2(s.size) * k)
	_upright = UiTheme.tall(view)
	if _upright and _small_camera(DisplayServer.get_display_cutouts(), screen):
		# Portrait and town name sit left of the hole, the money right of it.
		var lift := safe.position.y * 0.62
		safe.position.y -= lift
		safe.size.y += lift
	_safe = safe
	_arrange_card()
	if _upright:
		_lay_upright(view)
		return
	nav_bar.hide()
	header.hide()
	var left := maxf(safe.position.x, 0.0) + 12.0
	var right := maxf(view.x - safe.end.x, 0.0) + 12.0
	var bottom := maxf(view.y - safe.end.y, 0.0) + 4.0
	city_panel.reset_size()
	city_panel.position = Vector2(left, safe.position.y + 4)
	# The goods fill the rest of the top edge; on narrow phones they shrink to fit.
	var top_bar: PanelContainer = $TopBar
	var room := maxf(1.0, safe.end.x - 12.0 - city_panel.get_rect().end.x - 14.0)
	top_bar.reset_size()
	var factor := minf(1.0, room / maxf(1.0, top_bar.size.x))
	top_bar.scale = Vector2.ONE * factor
	top_bar.position = Vector2(view.x - right - top_bar.size.x * factor, safe.position.y + 6)
	queue_chip.custom_minimum_size.y = 0.0
	queue_chip.reset_size()
	queue_chip.position = Vector2(left, city_panel.get_rect().end.y + 6)
	advisor_bar.reset_size()
	advisor_bar.position = Vector2(view.x - right - advisor_bar.size.x, top_bar.position.y + top_bar.size.y * factor + 8)
	nav.reset_size()
	nav.position = Vector2(view.x - right - nav.size.x, view.y - bottom - nav.size.y)
	sea_chart.place(city_panel.get_rect().end.y, nav.position.y, _view == "world")
	_place_quest()
	_place_context()

## Upright phone: goods across the top, the plaque under them on the left, the
## builder on the right, and the menu as a full bar under the thumb.
func _lay_upright(view: Vector2) -> void:
	var top := maxf(_safe.position.y, 0.0) + 6.0
	var bottom := maxf(view.y - _safe.end.y, 0.0)
	var top_bar: PanelContainer = $TopBar
	_seat_plaque()
	# First line: portrait, town and people, akçe and tuğra. Second line: the five goods.
	city_panel.reset_size()
	city_panel.position = Vector2(8, top)
	var gold: Control = _chips["akce"]["chip"]
	tugra_chip.text = _short(GameState.tugra())
	tugra_chip.size = Vector2(108, 42)
	tugra_chip.position = Vector2(view.x - 116.0, top + 19.0)
	gold.size = Vector2(124, 42)
	gold.position = Vector2(tugra_chip.position.x - 132.0, top + 19.0)
	top_bar.scale = Vector2.ONE
	top_bar.position = Vector2(8, top + 88.0)
	top_bar.size = Vector2(view.x - 16.0, 44.0)
	top_bar.queue_redraw()
	header.show()
	header.position = Vector2.ZERO
	header.size = Vector2(view.x, top + 140.0)
	queue_chip.custom_minimum_size = Vector2(196, 42)
	queue_chip.reset_size()
	queue_chip.position = Vector2(8, header.size.y + 10.0)
	advisor_bar.reset_size()
	advisor_bar.position = Vector2(view.x - 10.0 - advisor_bar.size.x, header.size.y + 14.0)
	siege_strip.position = queue_chip.position + Vector2(queue_chip.size.x + 8.0, 0)
	siege_strip.size = Vector2(advisor_bar.position.x - siege_strip.position.x - 16.0, 52)
	nav.add_theme_constant_override("h_separation", 0)
	# The map button is the raised middle of the bar; the world waits above it.
	if world_btn.get_parent() == nav:
		world_btn.reparent(self)
		move_child(world_btn, nav.get_index())
		world_btn.tone = "dark"
		square_btn.reparent(self)
		move_child(square_btn, nav.get_index())
		square_btn.tone = "dark"
	if view_btn.get_index() != 2:
		nav.move_child(view_btn, 2)
	for b in nav.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.look = "hero" if b == view_btn else "tab"
		b.custom_minimum_size = Vector2(view.x / 5.0 - 1.0, 90)
	nav.columns = 5
	_refresh_queue()
	nav.reset_size()
	nav.size.x = view.x - 4.0
	nav.position = Vector2(2, view.y - bottom - nav.size.y - 4.0)
	nav_bar.position = Vector2(0, nav.position.y - 15.0)
	nav_bar.size = Vector2(view.x, view.y - nav_bar.position.y)
	nav_bar.visible = nav.visible
	nav_bar.queue_redraw()
	chat_strip.position = Vector2(8, nav_bar.position.y - chat_strip.size.y - 8.0)
	world_btn.size = world_btn.custom_minimum_size
	world_btn.position = Vector2(view.x - world_btn.size.x - 10.0, nav_bar.position.y - world_btn.size.y - 14.0)
	square_btn.size = square_btn.custom_minimum_size
	square_btn.position = Vector2(world_btn.position.x, world_btn.position.y - square_btn.size.y - 12.0)
	sea_chart.place(header.size.y, nav_bar.position.y, _view == "world")
	celebration_top = header.size.y + 8.0
	quick_bar.position = Vector2(10, queue_chip.get_rect().end.y + 12.0)
	_refresh_quick()
	if celebration:
		celebration.top_y = celebration_top
	_place_quest()
	_place_context()

## Once: the parts of the landscape plaque take their places in the header.
func _seat_plaque() -> void:
	if tugra_chip.get_parent() == self:
		return
	var info: VBoxContainer = city_panel.get_node("Inside/Info")
	info.custom_minimum_size.x = 0
	info.add_theme_constant_override("separation", 3)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	city_panel.get_node("Inside").add_theme_constant_override("separation", 10)
	profile_btn.custom_minimum_size = Vector2(82, 82)
	city_badge.custom_minimum_size = Vector2(232, 34)
	city_badge.add_theme_font_size_override("font_size", 27)
	# The people stand in a well of their own, like every other number up here.
	people_btn.custom_minimum_size = Vector2(0, 34)
	people_btn.add_theme_font_size_override("font_size", 19)
	people_btn.add_theme_constant_override("icon_max_width", 26)
	people_btn.add_theme_constant_override("h_separation", 6)
	for state in ["normal", "hover", "pressed"]:
		var well: StyleBoxFlat = Bars.well_box(17).duplicate()
		well.content_margin_left = 8
		well.content_margin_right = 14
		people_btn.add_theme_stylebox_override(state, well)
	for b in [city_badge, people_btn]:
		b.add_theme_constant_override("outline_size", 0)
	var gold: Control = _chips["akce"]["chip"]
	gold.name = "Gold"
	for chip in [gold, tugra_chip]:
		chip.reparent(self, false)
		move_child(chip, city_panel.get_index() + 1)
	gold.draw.connect(func(): Bars.well(gold, Rect2(Vector2.ZERO, gold.size), 20))
	tugra_chip.add_theme_constant_override("icon_max_width", 28)
	tugra_chip.custom_minimum_size = Vector2.ZERO
	for state in ["normal", "hover", "pressed"]:
		var pad: StyleBoxFlat = Bars.well_box(20).duplicate()
		pad.content_margin_left = 6
		tugra_chip.add_theme_stylebox_override(state, pad)
	tugra_chip.draw.connect(func(): Bars.plus(tugra_chip, Vector2(tugra_chip.size.x - 18.0, 21.0)))
	resource_row.add_theme_constant_override("separation", 0)
	for side in ["left", "right", "top", "bottom"]:
		$TopBar/Margin.add_theme_constant_override("margin_" + side, 0)
	for res in _chips:
		var chip: Control = _chips[res]["chip"]
		chip.custom_minimum_size = Vector2(0, 42)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.get_node("Margin").add_theme_constant_override("margin_left", 6)
		chip.get_node("Margin").add_theme_constant_override("margin_right", 2)
		chip.get_node("Margin/Row").add_theme_constant_override("separation", 5)
		chip.get_node("Margin/Row/Icon").custom_minimum_size = Vector2(36, 36)
		chip.get_node("Margin/Row/Col").custom_minimum_size.x = 48
		var value: Label = _chips[res]["value"]
		value.add_theme_font_size_override("font_size", 21)
		value.add_theme_constant_override("outline_size", 0)
	for l in [_queue_label, _queue_time]:
		l.add_theme_font_size_override("font_size", 17)
		l.add_theme_constant_override("outline_size", 0)
	var pill: StyleBoxFlat = Bars.tile_box("", 13).duplicate()
	pill.content_margin_left = 8
	pill.content_margin_right = 10
	pill.content_margin_top = 4
	pill.content_margin_bottom = 5
	queue_chip.add_theme_stylebox_override("panel", pill)
	_queue_bar.custom_minimum_size.y = 5

var celebration_top := 74.0
var _card_upright := false

## The sheet of an upright phone has the picture beside the facts; the
## landscape card stacks them.
var _card_words: Label

## Upright the card wears the look of the pages: navy head, parchment, white
## picture ground. The landscape card keeps its carved frame.
func _paint_card() -> void:
	var face: StyleBox = UiTheme.frame("card")
	var head: StyleBox = UiTheme.frame("ribbon")
	var pill: StyleBoxFlat = UiTheme.box(Color("13233f"), Color("c89a4a"), 1, 10)
	if _upright:
		face = PaperSkin.sheet(true)
		head = PaperSkin.bar()
		head.content_margin_left = 14
		head.content_margin_right = 14
		pill = PaperSkin.chip()
	else:
		pill.content_margin_top = 2
		pill.content_margin_bottom = 3
	face.content_margin_left = 14 if _upright else 12
	face.content_margin_right = 14 if _upright else 12
	face.content_margin_top = 12 if _upright else 8
	face.content_margin_bottom = 10 if _upright else 6
	pill.content_margin_left = 8
	pill.content_margin_right = 8
	bottom_panel.add_theme_stylebox_override("panel", face)
	title_label.add_theme_stylebox_override("normal", head)
	UiTheme.outline(title_label, 5 if _upright else 7, Color("0d1f38") if _upright else Color("3a1008"))
	meta_label.add_theme_stylebox_override("normal", pill)
	meta_label.add_theme_color_override("font_color", PaperSkin.HEAD if _upright else Color("f3d58a"))
	UiTheme.outline(meta_label, 0 if _upright else 4)
	_art_box.add_theme_stylebox_override("panel", PaperSkin.card() if _upright else UiTheme.box(Color("f3e6c6"), Color("c89a4a"), 2, 10))

func _arrange_card() -> void:
	if bottom_panel == null or _card_upright == _upright:
		return
	_card_upright = _upright
	var v: VBoxContainer = bottom_panel.get_node("Body")
	var price: Control = cost_row.get_parent().get_parent()
	if _card_row == null:
		_card_row = HBoxContainer.new()
		_card_row.name = "Row"
		_card_row.add_theme_constant_override("separation", 12)
		_card_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(_card_row)
		_card_side = VBoxContainer.new()
		_card_side.name = "Side"
		_card_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_card_side.alignment = BoxContainer.ALIGNMENT_CENTER
		_card_side.add_theme_constant_override("separation", 10)
		_card_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card_row.add_child(_card_side)
		_card_words = UiTheme.label("", 20, UiTheme.C_INK)
		_card_words.name = "Words"
		_card_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_card_side.add_child(_card_words)
	_card_row.visible = _upright
	_paint_card()
	UiTheme.outline(_card_words, 0)
	upgrade_btn.green = _upright
	upgrade_btn.custom_minimum_size.y = 72.0 if _upright else 60.0
	_art_box.custom_minimum_size = Vector2(210, 170) if _upright else Vector2(0, 136)
	if _upright:
		v.move_child(_card_row, 1)
		_art_box.reparent(_card_row)
		_card_row.move_child(_art_box, 0)
		meta_label.reparent(_card_side)
		price.reparent(_card_side)
		_card_side.move_child(_card_words, 1)
	else:
		var at := 1
		for part in [_art_box, meta_label, price]:
			part.reparent(v)
			v.move_child(part, at)
			at += 1

## Greets the player with the daily reward when the game opens or comes back,
## once the first advice of the Vezir is done (no popup over the very first steps).
func _offer_daily() -> void:
	if GameState.tutor_step() < 0 and GameState.quest_step >= 1 and GameState.can_claim_daily() and not dialog.visible:
		dialog.open_daily()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		# Pictures loaded before the first frame back would stay black (see GameState).
		await get_tree().process_frame
		_offer_daily()

## The people stand before the Divan: why, and what calms them.
func warn_unrest(why: String) -> void:
	if why == "yolsuzluk":
		show_toast("Halk Divan önünde: yolsuzluk %%%d. %s" % [roundi(GameState.corruption() * 100.0), GameState.corruption_advice()], true)
	else:
		show_toast("Halk Divan önünde: huzur kalmadı. %s" % GameState.mood_advice(), true)

func _on_mood_fell(index: int) -> void:
	if index == GameState.current:
		show_toast("Halkın keyfi kaçıyor. %s" % GameState.mood_advice(), true)

func show_toast(text: String, warn := false) -> void:
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", UiTheme.C_WARN if warn else UiTheme.C_TEXT)
	toast.reset_size()
	toast.position = Vector2((get_viewport_rect().size.x - toast.size.x) * 0.5, celebration_top if _upright else 64.0)
	toast.modulate.a = 1.0
	toast.show()
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(toast.hide)

## Red strip beside the queue while an enemy holds the city or its port; the way
## to the siege page.
var siege_strip: Button
var _siege_words: Label

func _build_siege_strip() -> void:
	siege_strip = Button.new()
	siege_strip.name = "SiegeStrip"
	siege_strip.focus_mode = Control.FOCUS_NONE
	siege_strip.hide()
	for state in ["normal", "hover", "pressed"]:
		var look := UiTheme.box(Color("8f1d1a") if state != "pressed" else Color("6d1412"), Color("f0c060"), 2, 13)
		siege_strip.add_theme_stylebox_override(state, look)
	siege_strip.pressed.connect(func():
		var near: Array = alarms().filter(func(a): return a["kind"] == "coming")
		near.sort_custom(func(a, b): return a["until"] < b["until"])
		if not GameState.akin_waiting().is_empty():
			open_akin()
		elif not near.is_empty():
			show_alarm(near[0])
		else:
			dialog.open_siege())
	add_child(siege_strip)
	_siege_words = UiTheme.label("", 17, Color("fff1d0"), UiTheme.bold_font())
	_siege_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_siege_words.offset_left = 8
	_siege_words.offset_right = -8
	_siege_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_siege_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_siege_words.clip_text = true
	_siege_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	siege_strip.add_child(_siege_words)

func _refresh_siege() -> void:
	var g := GameState.siege
	var town: String = g.holder("held")
	var port: String = g.holder("port")
	# An army before a bandits' camp waits only a while for its captain: that comes first.
	var waiting: Dictionary = GameState.akin_waiting()
	var near: Array = alarms().filter(func(a): return a["kind"] == "coming") if _upright and nav.visible else []
	near.sort_custom(func(a, b): return a["until"] < b["until"])
	siege_strip.visible = _upright and nav.visible and (town != "" or port != "" or not waiting.is_empty() or not near.is_empty())
	if not siege_strip.visible:
		return
	if not waiting.is_empty():
		_siege_words.text = "%s!\n%s · %s" % [GameState.akin_word(waiting), {"gate": "Savunmayı yönet", "sea": "Donanmayı yönet"}.get(waiting["phase"], "Akını yönet"), GameState.format_duration(maxi(0, ceili(float(waiting["next_round"]) - GameState.now())))]
		siege_strip.self_modulate = Color.WHITE.lerp(Color(1.45, 1.25, 1.1), 0.5 + 0.5 * sin(_time * 5.0))
		return
	if not near.is_empty():
		_siege_words.text = "%s\n%s · %s" % ["Abluka geliyor!" if near[0]["goal"] == "blockade" else "Saldırı geliyor!", GameState.cities[near[0]["city"]]["name"], GameState.format_duration(maxi(0, ceili(float(near[0]["until"]) - GameState.now())))]
		siege_strip.self_modulate = Color.WHITE.lerp(Color(1.45, 1.25, 1.1), 0.5 + 0.5 * sin(_time * 5.0))
		return
	_siege_words.text = "%s\n%s · %s" % ["Şehir işgalde, liman ablukada" if town != "" and port != "" else "Şehir işgal altında" if town != "" else "Liman ablukada",
		town if town != "" else port, GameState.format_duration(g.seconds_left("held" if town != "" else "port"))]
	siege_strip.self_modulate = Color.WHITE.lerp(Color(1.35, 1.1, 1.1), 0.5 + 0.5 * sin(_time * 3.4))

func _refresh_queue() -> void:
	queue_chip.visible = not GameState.queue.is_empty() or _upright
	_queue_bar.visible = not GameState.queue.is_empty()
	if queue_chip.visible and GameState.queue.is_empty():
		_queue_label.text = "Usta boşta"
		_queue_time.text = "%d / %d" % [GameState.queue_slots(), GameState.queue_slots()]
	elif queue_chip.visible:
		var job: Dictionary = GameState.queue[0]
		var waiting: int = GameState.realm.plan().size() if _upright else 0
		_queue_label.text = "%s · Sv. %d%s" % [GameData.building_name(job["building"]), job["target_level"], "  +%d" % waiting if waiting > 0 else ""]
		_queue_time.text = GameState.format_duration(GameState.seconds_left(job))
		_queue_bar.value = GameState.job_progress(job)

## Under "Seferler": when the next army or ship of the empire gets somewhere.
func _tell_army() -> void:
	var next := INF
	var word := "Seferler"
	for m in GameState.missions:
		if m["kind"] == "attack_in" or m["phase"] == "station":
			continue
		if m["phase"] == "sea":
			word = "Donanma bekliyor"
			next = 0.0
			break
		if m["phase"] == "siege":
			word = "Savaşta" if not m.get("akin", false) else "Akın bekliyor"
			next = 0.0
			break
		next = minf(next, float(m["arrive"] if m["phase"] == "out" else m["back"]) - GameState.now())
	if next > 0.0 and next < INF:
		word = "Sefer " + GameState.format_duration(ceili(next))
	if missions_btn.caption != word:
		missions_btn.caption = word

func _shown_island() -> String:
	return shown_island if shown_island != "" else str(GameState.city.get("island", ""))

## New words in the square of the island on the map.
func _refresh_square() -> void:
	if square_btn.visible:
		var fresh: int = GameState.meydan.unread(_shown_island())
		square_btn.badge = str(fresh) if fresh > 0 else ""

## Reports, letters and private words not read yet.
func _refresh_ulak() -> void:
	var unread: int = GameState.unread_reports() + GameState.talk.unread(GameState.talk.PRIVATE)
	var says := str(mini(unread, 99)) if unread > 0 else ""
	if reports_btn.badge != says:
		reports_btn.badge = says
		reports_btn.attention = unread > 0

func _refresh_nav() -> void:
	_refresh_square()
	# Hamle: missions this city has under way / how many it may have.
	missions_btn.badge = "%d/%d" % [GameState.actions_used(), GameState.action_points()]
	missions_btn.badge_gold = true
	_tell_army()
	missions_btn.attention = not GameState.incoming_attacks().is_empty()
	_refresh_ulak()
	var waiting := GameState.rewards_waiting()
	tasks_btn.badge = str(waiting) if waiting > 0 else ""
	tasks_btn.attention = waiting > 0
	# A long name is cut, never the count or the arrow behind it.
	var tail := "  (%d/%d) ▾" % [GameState.current + 1, GameState.cities.size()] if GameState.cities.size() > 1 else "  ▾"
	var town := String(GameState.city.get("name", ""))
	var badge := town + tail
	var font := UiTheme.title_font()
	var big := city_badge.get_theme_font_size("font_size")
	while town.length() > 3 and font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > city_badge.custom_minimum_size.x - 4.0:
		town = town.left(-1).strip_edges()
		badge = town + "…" + tail
	_refresh_profile()
	if online_btn:
		_refresh_online()
	if badge != city_badge.text:
		city_badge.text = badge
		_apply_safe_area.call_deferred()

## Name, arma, banner colour and level on the plaque.
func _refresh_profile() -> void:
	var lv := GameState.player_level()
	if tugra_chip:
		var chip := "Berat etkin" if GameState.berat_active() else "Berat"
		if _upright:   # like the gems of any phone game: how many, and a plus
			chip = _short(GameState.tugra())
		tugra_chip.tooltip_text = "Hünkâr Beratı · %d Tuğra" % GameState.tugra()
		if chip != tugra_chip.text:
			tugra_chip.text = chip
			if _upright:   # four figures must not run into the plus
				tugra_chip.add_theme_font_size_override("font_size", 20 if chip.length() < 5 else 16)
			_apply_safe_area.call_deferred()
	avatar.emblem = GameState.my_banner()["emblem"]
	avatar.color = GameState.flag_color()
	avatar.level = int(lv["level"])
	# A new level gets the big cheer (tests, run with -s, skip it).
	if _seen_level > 0 and int(lv["level"]) > _seen_level and get_tree().get_script() == null:
		celebration.level_up(int(lv["level"]))
	_seen_level = int(lv["level"])
	profile_btn.tooltip_text = "%s · Seviye %d" % [GameState.profile.name, lv.level]
	_refresh_city_panel()

func _refresh_online() -> void:
	var online := get_node_or_null("/root/Online")
	online_btn.visible = online != null and online.enabled()
	if not online_btn.visible:
		return
	var texts := {online.Status.ONLINE: "● Çevrimiçi", online.Status.CONNECTING: "● Bağlanıyor…",
		online.Status.ERROR: "● Bağlantı yok · dokun", online.Status.OFFLINE: "● Çevrimdışı"}
	online_btn.text = texts.get(online.status, "")
	var color: Color = {online.Status.ONLINE: Color("7fc28a"), online.Status.ERROR: UiTheme.C_WARN}.get(online.status, UiTheme.C_MUTED)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		online_btn.add_theme_color_override(state, color)
	online_btn.position = Vector2(city_panel.get_rect().end.x + 6, city_panel.position.y + 64)

func _on_city_changed() -> void:
	_sure.forget()
	_refresh_resources()
	_refresh_queue()
	_refresh_nav()
	show_toast("%s şehrindesin" % GameState.city.get("name", ""))

func _on_mission_arrived(m: Dictionary) -> void:
	if m.get("akin", false) and m["phase"] == "siege":
		show_toast(GameState.akin_word(m) + ": akını yönet!")
		return
	if m["phase"] == "sea":
		show_toast(GameState.akin_word(m) + ": donanmayı yönet!", m["kind"] == "attack_in")
		_refresh_nav()
		return
	if m["phase"] == "gate":
		var home := GameState.city_index(m["to"])
		show_toast("Düşman %s surlarının önünde! Savunmayı yönet!" % (GameState.cities[home]["name"] if home >= 0 else ""), true)
		_refresh_nav()
		return
	if m["kind"] == "colonize":
		var i := GameState.city_index(String(m.get("city_id", "")))
		if m.get("turned", false):
			show_toast("Yerleşim yeri doluydu, yerleşimciler dönüyor", true)
		elif i >= 0:
			# The feast waits until the player has closed the page they are reading.
			while dialog.visible:
				await dialog.visibility_changed
			i = GameState.city_index(m["city_id"])
			if i < 0:
				return
			celebration.founded(GameState.cities[i]["name"], GameData.island_data(m["island"]).get("name", ""), func():
				dialog.close()
				GameState.switch_city(GameState.city_index(m["city_id"]))
				view_requested.emit("city"))
	elif m["kind"] == "transport":
		show_toast("Yük teslim edildi")
	elif m["kind"] == "gift":
		show_toast("Hediyeler teslim edildi")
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
			show_toast(GameState._report_news(r), not r["won"])
		"letter":
			show_toast("Mektup: %s" % r["title"])
		"pirate_raid":
			show_toast(("Baskın kazanıldı: +%d korsan puanı" % r["stolen"]) if r["won"] else "Baskın püskürtüldü: %s" % r["target"], not r["won"])
		"pirate_defense":
			show_toast("Kale savunuldu: %s" % r["target"] if r["won"] else "Kale yağmalandı: -%d puan" % r["stolen"], not r["won"])
		_:
			if r.get("mode", "") in ["revolt", "harbour"]:
				show_toast(GameState._report_news(r), not r["won"])
			elif r.get("mode", "") == "blockade":
				show_toast(("Abluka kuruldu: %s" if r["won"] else "Abluka kırıldı: %s") % r["target"], not r["won"])
			elif r.get("occupied", false):
				show_toast("%s işgal edildi!" % r["target"])
			elif r["won"]:
				show_toast("Zafer! %s yağmalandı" % r["target"])
			else:
				show_toast("Sefer kaybedildi: %s" % r["target"], true)
	_refresh_nav()

func _on_tale() -> void:
	_refresh_quick()
	var now: Dictionary = GameState.tales.waiting()
	if not now.is_empty() and is_visible_in_tree():
		show_toast("%s: %s" % [GameState.cities[GameState.city_index(now["city"])]["name"], GameState.tales.def(now["id"])["name"]])

func _on_work_risen(id: String, stage: int) -> void:
	var w: RefCounted = GameState.works
	var done: bool = stage >= w.stages()
	celebration.banner("%s tamamlandı!" % w.def(id)["name"] if done else "%s yükseliyor" % w.def(id)["name"], load("res://assets/map/eser/%s_%d.webp" % [id, w.look(id)]),
		"Adın taşına kazındı paşam." if done else "%s bitti." % w.rules["stage_names"][stage - 1])

func _on_job_finished(job: Dictionary) -> void:
	var name := GameData.building_name(job["building"])
	var level := int(job["target_level"])
	var on_quay := GameData.straight_at(str(job.get("plot", "")))
	if int(job.get("city_index", GameState.current)) == GameState.current:
		var opened_menu := ""
		var sub := "Kethüda: inşaat bitti paşam." if level == 1 else "Kethüda: yükseltme bitti paşam."
		if job["building"] == "divan" and GameState.current == 0:
			var opened: Array = StatePage.opened_at(level)
			if not opened.is_empty():
				sub = "Yeni açıldı: " + ", ".join(opened)
				opened_menu = sub
		if level > 1 and level in GameData.tier_levels:
			celebration.new_look("%s · Seviye %d" % [name, level], GameData.building_texture(job["building"], level - 1, on_quay),
				GameData.building_texture(job["building"], level, on_quay), "Şehrin gelişiyor paşam!" if opened_menu == "" else opened_menu)
			_refresh_nav()
			return
		celebration.banner("%s tamamlandı!" % name if level == 1 else "%s · Seviye %d" % [name, level],
			GameData.building_texture(job["building"], level, on_quay), sub)
	else:
		show_toast("%s: %s seviye %d oldu" % [job.get("city", ""), name, level])
	_refresh_nav()

func _process(delta: float) -> void:
	_time += delta
	Sight.cover(get_viewport(), dialog.covers_all() or (is_instance_valid(raid_page) and raid_page.is_inside_tree()))
	_tick_advisors(delta)
	if picks.visible:
		_position_picks()
	if bottom_panel.visible:
		_refresh_actions()
		_place_context()
	_tell_army()
	if queue_chip.visible:
		_refresh_queue()
	_refresh_siege()
	_refresh_quest()
	_point_hand()

## What each action does, as a picture and one short word under it. The
## button text keeps the whole sentence ("Yükselt · 18 dk") for the tooltip.
const ACTION_ICONS := {
	"Yükselt": ["yukselt", "Yükselt"], "İnşa ediliyor": ["sure", ""], "İnşa": ["insa", "İnşa Et"],
	"Kurulacak": ["insa", "Kur"], "Yönet": ["yonet", "Yönet"], "Diplomasi": ["anlasma", "Diplomasi"],
	"Adaya git": ["git", "Adaya git"], "Hisara bak": ["harp", "Hisara bak"], "İttifaka bak": ["anlasma", "İttifaka bak"], "Şehre git": ["sehir", "Şehre git"], "Şehre geç": ["sehir", "Şehre geç"],
	"Kaynak gönder": ["git", "Gönder"], "Göç et": ["git", "Göç et"], "Sancak kur": ["sancak", "Sancak kur"], "Seferler": ["seferler", "Seferler"],
	"Saldır": ["saldir", "Saldır"], "Yağma et": ["saldir", "Yağma et"], "İptal": ["iptal", "İptal"],
	"İnşaat sırası dolu": ["sure", "Sıra dolu"], "En üst seviye": ["onay", "En üst"], "Yükseltilemez": ["kilit", "Kapalı"],
}
## What "Yönet" opens, by building: its own picture and word.
const MANAGE := {
	"medrese": ["medrese", "Araştır"], "iskele": ["gemi", "Liman"], "bedesten": ["iktisat", "Pazar"],
	"kisla": ["piyade", "Asker"], "tersane": ["gemi", "Donanma"], "hafiyehane": ["hafiye", "Hafiye"],
	"kervansaray": ["anlasma", "Anlaşma"], "korsan_kalesi": ["saldir", "Korsan"], "kahvehane": ["odul", "İkram"],
	"cami": ["destek", "Abide"], "tophane": ["topcu", "Tophane"], "divan": ["divan", "Divan"],
	"palace": ["divan", "Devlet"], "karaborsa": ["saldir", "Karaborsa"], "vakif_dairesi": ["memnuniyet", "Hayır"], "haritahane": ["gemi", "Seferler"],
}

func _dress_action(b: IconButton) -> void:
	if b == manage_btn and is_instance_valid(_active_slot):
		return   # its picture and word come from the building (MANAGE)
	var key := b.text
	if b.get_meta("dressed_for", "") == key + str(b.disabled):
		return
	b.set_meta("dressed_for", key + str(b.disabled))
	b.tooltip_text = b.text
	for prefix in ACTION_ICONS:
		if key.begins_with(prefix):
			var pair: Array = ACTION_ICONS[prefix]
			b.set_icon_name(pair[0])
			b.caption = pair[1] if pair[1] != "" else key.get_slice("·", 1).strip_edges()
			break
	if b == upgrade_btn:
		b.active = not b.disabled

## The Vezir's current advice in the bottom-left corner; glows when the reward is ready.
func _refresh_quest() -> void:
	var q := GameState.current_quest()
	quest_chip.visible = not picks.visible and not q.is_empty() and not dialog.visible and not build_sheet.visible and not city_sheet.visible and not (_upright and bottom_panel.visible)
	_refresh_tip()
	if q.is_empty():
		return
	var p := GameState.quest_progress(q)
	var ready := p[0] >= p[1]
	_quest_title.text = q["title"]
	_quest_state.text = "Vezir · Ödül hazır! Dokun" if ready else "Vezir · %d / %d" % [p[0], p[1]]
	var hint := GameState.quest_hint(q, true)
	if hint != "":
		_quest_state.text = "Vezir · " + hint
	if not ready and q["goal"].get("type", "") == "raids_won":
		var army: Dictionary = GameState.army_under_way()
		if not army.is_empty():
			_quest_state.text = GameState.army_word(army)
	# A ready reward makes the scroll glow gently.
	quest_chip.self_modulate = Color(1.0, 1.0, 1.0) if not ready else Color(1.0, 0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.006), 0.75)
	_place_quest()

## Over the Vezir, only while his advice is on its way.
func _refresh_tip() -> void:
	if _time - _tip_at > 1.0:
		_tip_at = _time
		_tip = Kesif.tip(GameState) if Kesif.waits(GameState) else {}
		if not _tip.is_empty():
			tip_chip.text = "Beklerken: %s ›" % _tip["name"]
	tip_chip.visible = _upright and quest_chip.visible and not _tip.is_empty() and _view == "city" and not chat.visible

## The Vezir sits in the bottom-left corner; while a building is selected he
## stays clear of its buttons.
func _place_quest() -> void:
	var view := get_viewport_rect().size
	var left := maxf(_safe.position.x, 0.0) + 8.0
	var floor_y := view.y - maxf(view.y - _safe.end.y, 0.0) - 4.0
	_quest_title.custom_minimum_size.x = minf(view.x - 210.0, UiTheme.bold_font().get_string_size(_quest_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 6.0) if _upright else 230.0
	if _upright:
		left = 6.0
		floor_y = (chat_strip.position.y if _may_talk() else nav_bar.position.y) - 6.0
		quest_chip.get_child(0).get_node("Portrait").custom_minimum_size = Vector2(60, 60)
	quest_chip.reset_size()
	quest_chip.position = Vector2(left, floor_y - quest_chip.size.y)
	if bottom_panel.visible and quest_chip.get_global_rect().intersects(bottom_panel.get_global_rect().grow(4)):
		quest_chip.position.y = minf(quest_chip.position.y, bottom_panel.position.y - quest_chip.size.y - 6.0)
	tip_chip.reset_size()
	tip_chip.position = quest_chip.position + Vector2(50.0, -tip_chip.size.y + 2.0)

## The plot or button that carries out the Vezir's advice: a building goal
## points at that building (or a free plot for it), workers at the Divan.
func _hand_target() -> Rect2:
	var q := GameState.current_quest()
	if q.is_empty() or _view != "city" or dialog.visible or build_sheet.visible or city_sheet.visible:
		return Rect2()
	var p := GameState.quest_progress(q)
	if p[0] >= p[1]:
		return Rect2()
	var goal: Dictionary = q.get("goal", {})
	var plot := ""
	var press: Control = null
	match goal.get("type", ""):
		"building":
			var want: String = goal.get("building", "")
			for plot_id in GameState.plots:
				if GameState.building_of(plot_id) == want:
					plot = plot_id
					press = upgrade_btn
					break
			if plot == "":
				for plot_id in GameState.plots:
					if want in GameState.buildable_on(plot_id):
						plot = plot_id
						break
		"workers", "research":
			var where := "divan" if goal["type"] == "workers" else "medrese"
			for plot_id in GameState.plots:
				if GameState.building_of(plot_id) == where:
					plot = plot_id
					press = manage_btn
					break
		"gifts":
			plot = Kesif.gift_plot(GameState)
			if plot != "":
				var bag: Node2D = city_map.slot_by_id(plot).gift if city_map and city_map.slot_by_id(plot) else null
				if bag and bag.is_visible_in_tree() and not bottom_panel.visible:
					return Rect2(bag.get_global_transform_with_canvas().origin - Vector2(30, 40), Vector2(60, 40))
			return Rect2()
	if plot == "":
		return Rect2()
	if not GameState.job_for(plot).is_empty():
		return Rect2()
	if bottom_panel.visible:
		if is_instance_valid(_active_slot) and _active_slot.slot_id == plot and press and press.visible and not press.disabled:
			return press.get_global_rect()
		return Rect2()
	var slot: Node2D = city_map.slot_by_id(plot) if city_map else null
	if slot == null or not slot.is_visible_in_tree():
		return Rect2()
	var at := slot.get_global_transform_with_canvas().origin
	return Rect2(at - Vector2(30, 40), Vector2(60, 40))

# What the first lesson (scripts/ui/tutor.gd) points at.
func top_bar_rect() -> Rect2:
	return ($TopBar as Control).get_global_rect()

func shield_rect() -> Rect2:
	return shield_btn.get_global_rect() if shield_btn.is_visible_in_tree() else Rect2()

func selected_plot() -> String:
	return _active_slot.slot_id if bottom_panel.visible and is_instance_valid(_active_slot) else ""

func _point_hand() -> void:
	var target := _hand_target()
	hand.visible = GameState.tutor_step() < 0 and target.size != Vector2.ZERO and get_viewport_rect().has_point(target.get_center())
	if hand.visible:
		var bob := 6.0 * sin(_time * 5.0)
		hand.size = Vector2(76, 76)
		hand.position = Vector2(target.get_center().x - hand.size.x * 0.5, target.position.y - hand.size.y + 6.0 + bob)

# Only display values supplied by the economy. A real zero must not look unknown.

## One good on the top bar: its picture, the amount and, under it, the change
## per hour. Kereste and mermer also show how full the Ambar is.
func _resource_chip(chip_name: String, res: String) -> void:
	var chip := PanelContainer.new()
	chip.name = chip_name
	chip.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	chip.custom_minimum_size = Vector2(0, 48)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.tooltip_text = GameData.resource_name(res)
	chip.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			dialog.open_resource(res))
	resource_row.add_child(chip)
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", 2)
	margin.add_theme_constant_override("margin_right", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(margin)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = UiTheme.resource_icon(res)
	icon.custom_minimum_size = Vector2(40, 40)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.name = "Col"
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", -3)
	col.custom_minimum_size.x = 58
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var value := UiTheme.label("—", 23, C_VALUE, UiTheme.bold_font())
	value.name = "Value"
	UiTheme.outline(value, 6)
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(value)
	var parts := {"chip": chip, "value": value}
	_chips[res] = parts

## A button with no frame: the panel around it is the frame.
static func _flat(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())

## A small icon-and-number button on the city panel.
func _stat_button(node_name: String, tex: Texture2D, tip: String) -> Button:
	var b := TouchButton.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.icon = tex
	b.add_theme_constant_override("icon_max_width", 26)
	b.add_theme_constant_override("h_separation", 4)
	b.add_theme_font_override("font", UiTheme.bold_font())
	b.add_theme_font_size_override("font_size", 21)
	UiTheme.outline(b, 4)
	_flat(b)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, C_VALUE)
	return b

func set_resource_amounts(snapshot: Dictionary) -> void:
	for key in SNAPSHOT:
		var amount: Variant = snapshot.get(key)
		var value: Label = _chips[SNAPSHOT[key]]["value"]
		value.text = "—" if amount == null else str(amount)

static func _short(value: float) -> String:
	return GameState.format_short(value)

## "+40/sa", "+1,2B/sa" or "-6/sa"; empty when nothing changes.
static func _rate_text(r: float) -> String:
	if absf(r) < 0.5:
		return ""
	return "%s%s/sa" % ["+" if r > 0.0 else "-", _short(absf(roundf(r)))]

func _refresh_resources() -> void:
	var cap := GameState.storage_cap()
	for res in _chips:
		var parts: Dictionary = _chips[res]
		var amount := float(GameState.amount(res))
		var r := GameState.rate_per_hour(res)
		if not _rolling.has(res):
			parts["value"].text = _short(amount)
		parts["chip"].tooltip_text = "%s · %s" % [GameData.resource_name(res), _rate_text(r)]
		# Goods at the Ambar limit (or running out) turn amber.
		var full: bool = res != "akce" and amount >= cap
		parts["value"].add_theme_color_override("font_color", C_WARN if full or (r < 0.0 and res != "akce") else C_VALUE)
	_refresh_city_panel()
	_watch_gains()

## City population and housing.
func _refresh_city_panel() -> void:
	if people_btn == null:
		return
	var people := "%s / %s" % [GameState.format_amount(GameState.population), GameState.format_amount(GameState.housing_cap())]
	if people_btn.text != people:
		people_btn.text = people
	people_btn.tooltip_text = "Nüfus · Memnuniyet %+d" % roundi(GameState.happiness())

var _last_amounts: Dictionary = {}
var _last_city := -1
var _rolling: Dictionary = {}

## A lump of goods (a reward, loot, a sale) flies as coins and logs to its counter.
func _watch_gains() -> void:
	if GameState.current != _last_city:
		_last_city = GameState.current
		_last_amounts.clear()
		for tw in _rolling.values():
			tw.kill()
		_rolling.clear()
	for res in _chips:
		var now := GameState.amount(res)
		if _last_amounts.has(res):
			var before: int = _last_amounts[res]
			if absi(now - before) >= maxi(20, before / 50):
				_roll(res, before, now)
			if now - before >= maxi(20, before / 50):
				var chip: Control = _chips[res]["chip"]
				if chip.is_visible_in_tree():
					fly_goods(res, chip)
		_last_amounts[res] = now

## The counter runs from the old amount to the new one instead of jumping.
func _roll(res: String, from: int, to: int) -> void:
	var value: Label = _chips[res]["value"]
	if not value.is_visible_in_tree():
		return
	if _rolling.has(res):
		_rolling[res].kill()
	var tw := value.create_tween()
	_rolling[res] = tw
	tw.tween_method(func(v: float): value.text = _short(v), float(from), float(to), 0.6)
	tw.tween_callback(func():
		_rolling.erase(res)
		value.text = _short(float(GameState.amount(res))))

## A gift opened at a screen point: "+N" rises and the goods fly to their chip.
func show_gift(g: Dictionary, at: Vector2) -> void:
	if g.is_empty():
		return
	var res := String(g["res"])
	if g.has("goods"):
		Audio.play("reward")
		celebration.banner("Hoş geldin sandığı", preload("res://assets/ui/iznik_07/hazine.webp"), dialog.cost_text(g["goods"]))
		for good in g["goods"]:
			var to: Control = _chips[good]["chip"] if _chips.has(good) else null
			if to and to.is_visible_in_tree():
				fly_goods(good, to, at)
		return
	Audio.play("coins")
	var tag := UiTheme.label("+%d" % int(g["amount"]), 34, Color("ffe08a"), UiTheme.title_font())
	UiTheme.outline(tag, 8, Color("2a1206"))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tag)
	tag.reset_size()
	tag.position = at - Vector2(tag.size.x * 0.5, 70)
	var tw := tag.create_tween()
	tw.tween_property(tag, "position:y", tag.position.y - 60.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(tag, "modulate:a", 0.0, 0.4).set_delay(0.6)
	tw.tween_callback(tag.queue_free)
	_last_amounts[res] = GameState.amount(res)
	var chip: Control = _chips[res]["chip"] if _chips.has(res) else null
	if chip and chip.visible and chip.is_visible_in_tree():
		fly_goods(res, chip, at)

func fly_goods(res: String, chip: Control, from := Vector2.INF) -> void:
	var view := get_viewport_rect().size
	if from == Vector2.INF:
		from = view * 0.5
		if is_instance_valid(_active_slot):
			from = _active_slot.get_global_transform_with_canvas().origin + Vector2(0, -40)
	var to := chip.get_global_rect().get_center()
	var tex := UiTheme.resource_icon(res)
	for k in 6:
		var coin := TextureRect.new()
		coin.texture = tex
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin.size = Vector2(44, 44)
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(coin)
		var start := from + Vector2(randf_range(-50, 50), randf_range(-30, 30))
		var bend := (start + to) * 0.5 + Vector2(randf_range(-60, 60), -160)
		coin.position = start - coin.size * 0.5
		coin.modulate.a = 0.0
		var tw := coin.create_tween()
		tw.tween_interval(k * 0.07)
		tw.tween_property(coin, "modulate:a", 1.0, 0.08)
		tw.tween_method(func(t: float):
			var a := start.lerp(bend, t)
			var b := bend.lerp(to, t)
			coin.position = a.lerp(b, t) - coin.size * 0.5
			coin.scale = Vector2.ONE * lerpf(1.1, 0.6, t), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(coin.queue_free)
		if k == 5:
			tw.tween_callback(func():
				chip.pivot_offset = chip.size * 0.5
				var pulse := chip.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				pulse.tween_property(chip, "scale", Vector2.ONE * 1.15, 0.08)
				pulse.tween_property(chip, "scale", Vector2.ONE, 0.3))

func set_view(view: String) -> void:
	_view = view
	view_btn.text = "Ada" if view == "city" else "Şehir"
	view_btn.set_icon_name("bar:ada" if view == "city" else "bar:sehir")
	world_btn.visible = view == "island"
	square_btn.visible = view == "island"
	_refresh_square()
	nav.columns = 7 if world_btn.visible and not _upright else 5
	view_btn.active = false
	_apply_safe_area.call_deferred()

## The phone's back button: closes what lies on top. False when only the map is left.
func go_back() -> bool:
	if is_instance_valid(raid_page):
		if raid_page.is_inside_tree():
			raid_page.go_back()
	elif has_node("AlarmCard"):
		get_node("AlarmCard").answer(false)
	elif has_node("ShieldCard"):
		get_node("ShieldCard").answer(false)
	elif has_node("PracticeCard"):
		get_node("PracticeCard").answer(false)
	elif chat.visible:
		chat.go_back()
	elif not _placing.is_empty():
		stop_tower()
	elif _moving != "":
		_moving = ""
		show_toast("Taşıma bırakıldı")
	elif celebration.town_card.visible:
		celebration.town_card.find_child("Later", true, false).pressed.emit()
	elif is_instance_valid(dialog._replay):
		dialog._clear_replay()
	elif dialog.has_node("SancakPicker"):
		dialog.get_node("SancakPicker").close()
	elif dialog.visible or build_sheet.visible or city_sheet.visible or picks.visible or bottom_panel.visible:
		close_panel()
	elif sea_chart.panel.visible:
		sea_chart.close()
	else:
		return false
	return true

## The raid the player leads: over everything until it is fought or he turns back.
var raid_page: Control

func open_akin(mission_id := "") -> void:
	if mission_id == "":
		mission_id = GameState.akin_waiting().get("id", "")
	var battle: RefCounted = GameState.open_akin(mission_id)
	if battle:
		show_akin(battle, mission_id)

## orders: an old raid of a report, only to be watched.
## The Serasker's own raid for a new player: lent men, a mock camp, a word at every step.
func open_practice() -> void:
	GameState.practice_asked()
	close_panel()
	show_akin(GameState.practice_raid(), "", [], true)

## The town lies open and nothing else is up.
func _calm() -> bool:
	return not (chat.visible or has_node("AlarmCard") or has_node("PracticeCard") or has_node("ShieldCard") or is_instance_valid(raid_page) or dialog.visible or build_sheet.visible \
			or city_sheet.visible or _view != "city" or not is_visible_in_tree())

# --- The alarm: enemies on their way, at the gate, or inside --------------------------------------

const AlarmCard := preload("res://scripts/ui/alarm_card.gd")
var _alarmed := {}      # what has been told since the game was opened

## Everything that threatens our towns now, the worst first (see alarm_card.gd).
func alarms() -> Array:
	var out := []
	var g := GameState
	for m in g.incoming_attacks():
		var i := g.city_index(m["to"])
		if i < 0:
			continue
		var here: bool = m["phase"] in ["gate", "sea"]
		if here and m.get("akin_begun", false) or not here and m["phase"] != "out":
			continue
		var word := {"kind": "here" if here else "coming", "city": i, "who": m.get("owner", ""), "goal": m.get("goal", "loot"), "mission": m["id"],
			"until": float(m["next_round"] if here else m["arrive"]), "from": m.get("town", ""), "key": "%s:%s" % ["here" if here else "in", m["id"]]}
		if here:
			out.push_front(word)
		else:
			out.append(word)
	for i in g.cities.size():
		for side in ["held", "port"]:
			var who: String = g.siege.holder(side, i)
			if who != "":
				out.append({"kind": "fallen", "city": i, "who": who, "goal": "occupy" if side == "held" else "blockade", "mission": "", "from": "",
					"until": g.now() + g.siege.seconds_left(side, i), "key": "%s:%s:%s" % [side, g.cities[i]["id"], who]})
	return out

func _watch_alarms() -> void:
	var all := alarms()
	var known := {}
	for a in all:
		known[a["key"]] = true
	for key in _alarmed.keys():
		if not known.has(key):
			_alarmed.erase(key)      # freed: if he comes again it is told again
	if all.is_empty() or has_node("AlarmCard") or has_node("ShieldCard") or has_node("PracticeCard") or has_node("Tutor") or chat.visible or dialog.visible \
			or build_sheet.visible or is_instance_valid(raid_page) or placing() or not is_visible_in_tree():
		return
	for a in all:
		if not _alarmed.has(a["key"]):
			_alarmed[a["key"]] = true
			show_alarm(a)
			return

func show_alarm(a: Dictionary) -> void:
	if has_node("AlarmCard"):
		return
	var card: Control = AlarmCard.new()
	card.word = a
	add_child(card)
	Audio.play("alert")
	card.chosen.connect(func(go: bool):
		if go:
			_answer_alarm(a))

func _answer_alarm(a: Dictionary) -> void:
	if a["kind"] == "here":
		open_akin(a["mission"])
		return
	if a["city"] != GameState.current:
		GameState.switch_city(a["city"])
	if a["kind"] == "fallen":
		dialog.open_siege()
		return
	for b in (["tersane", "surlar"] if a["goal"] == "blockade" else ["surlar", "kisla"]):
		if GameState.building_level(b) > 0:
			focus_plot_requested.emit(GameState.plot_with(b))
			return
	dialog.open_missions()

## This work would end the Sultan's protection: the Vezir asks before go() starts it.
func ask_shield(go: Callable) -> void:
	if has_node("ShieldCard"):
		return
	var card: Control = ShieldCard.new()
	add_child(card)
	card.chosen.connect(func(yes: bool):
		if yes:
			go.call())

## The protection has ended with the Divan (perhaps while the player was away): said once.
func _say_shield() -> void:
	if not GameState.shield_word_due() or not _calm():
		return
	GameState.shield_word_said()
	var card: Control = ShieldCard.new()
	card.over = true
	add_child(card)
	card.chosen.connect(func(yes: bool):
		if yes:
			for plot in GameState.plots:
				if GameData.fits_plot("surlar", plot):
					focus_plot_requested.emit(plot)
					return)

## Asked once, when nothing else is up.
func _offer_practice() -> void:
	if not GameState.practice_due() or not _calm():
		return
	GameState.practice_asked()
	_ask_practice()

func _ask_practice() -> void:
	var card: Control = preload("res://scripts/ui/practice_card.gd").new()
	add_child(card)
	card.chosen.connect(func(go: bool):
		if go:
			open_practice()
		else:
			show_toast("Talim akını Seferler › Talim'de bekliyor"))

## The bag of the people over this house; the player picks it up himself.
func _show_bag(plot: String) -> void:
	dialog.close()
	var slot: Node2D = city_map.slot_by_id(plot) if plot != "" else null
	if slot:
		view_requested.emit("city")
		look_requested.emit(slot.position)

## Opens what a suggestion speaks of; once it stands open the suggestion is not made again.
func _follow_tip(t: Dictionary) -> void:
	_tip_at = -INF
	if t["go"] == "practice":
		dialog.close()
		if not _calm():
			return
		_ask_practice()
	else:
		dialog._advisor_go(t)
		if not dialog.visible:
			return
	Kesif.put_by(GameState, t)

## A stronghold of the campaign; the map opens again when the battle is over.
func _go_conquer(stop: int, army: Dictionary, pasha: String) -> void:
	var battle: RefCounted = GameState.campaign.start(stop, army, pasha)
	if battle == null:
		return
	await show_akin(battle, "", [], false, func(sim: RefCounted) -> Dictionary: return GameState.campaign.finish(sim))
	if is_instance_valid(raid_page):
		raid_page.closed.connect(func():
			if is_inside_tree():
				dialog.open_conquest())

## Out against a harami fleet; the horizon opens again when the battle is over.
func _go_patrol(foe: int, army: Dictionary, pasha: String) -> void:
	var battle: RefCounted = GameState.patrol.start(foe, army, pasha)
	if battle == null:
		return
	await show_akin(battle, "", [], false, func(sim: RefCounted) -> Dictionary: return GameState.patrol.finish(sim))
	if is_instance_valid(raid_page):
		raid_page.closed.connect(func():
			if is_inside_tree():
				dialog.open_patrol())

func show_akin(battle: RefCounted, mission_id := "", orders := [], practice := false, settle_ := Callable()) -> void:
	if battle == null or is_instance_valid(raid_page):
		return
	var Page: GDScript = preload("res://scripts/ui/deniz_page.gd") if "ships" in battle else preload("res://scripts/ui/akin_page.gd")
	raid_page = Page.new()
	var hold := []   # what is loaded stays loaded until the page has taken it
	if DisplayServer.get_name() != "headless":
		hold = await _behind_curtain(Page.art(battle))
	add_child(raid_page)
	_under_page(true)
	raid_page.practice = practice
	raid_page.setup(battle, mission_id, orders)
	if settle_.is_valid():
		raid_page.settle = settle_
	hold.clear()
	raid_page.closed.connect(func():
		raid_page = null
		_under_page(false))
	raid_page.waited_out.connect(func(): show_toast("Bekleme süresi doldu: savaşı Serasker yönetti. Sonuç raporlarda.", true))
	if mission_id != "":
		close_panel()

## The bars lie under a battle: they need not be drawn there.
func _under_page(yes: bool) -> void:
	for c in get_children():
		if c is CanvasItem and c != raid_page and (not yes or (c.z_index == 0 and c.get_index() < raid_page.get_index())):
			c.visibility_layer = Sight.MAPS if yes else 1

## Loads these pictures while a dark curtain with a filling bar is down; returns them.
func _behind_curtain(paths: PackedStringArray) -> Array:
	var curtain := Control.new()
	curtain.name = "Curtain"
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(curtain)
	var share := [0.0]
	curtain.draw.connect(func():
		var s := curtain.size
		curtain.draw_rect(Rect2(Vector2.ZERO, s), Color("101c26"))
		preload("res://scripts/ui/akin_page.gd").hilal(curtain, s * Vector2(0.5, 0.43), 46.0, Color("e0b04a"))
		var font: Font = UiTheme.bold_font()
		var word := "Donanma demir alıyor…" if paths.has("res://assets/map/savas/gemi_al_yon.webp") else "Ordu yola çıkıyor…"
		var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		curtain.draw_string(font, Vector2((s.x - wide) / 2.0, s.y * 0.43 + 112.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("f4e3bd"))
		var bar := Rect2(s.x * 0.5 - 130.0, s.y * 0.43 + 136.0, 260.0, 8.0)
		curtain.draw_rect(bar, Color(1, 1, 1, 0.14))
		curtain.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(share[0]), bar.size.y)), Color("e0b04a")))
	await get_tree().process_frame
	var asked := []
	for p in paths:
		if ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			asked.append(p)
	var out := []
	while out.size() < asked.size():
		var p: String = asked[out.size()]
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			share[0] = float(out.size()) / asked.size()
			curtain.queue_redraw()
			await get_tree().process_frame
		else:
			out.append(ResourceLoader.load_threaded_get(p))
	curtain.queue_free()
	return out

## An ornament of a feast stands in the town for a look, before it is bought.
func _try_ornament(id: String) -> void:
	close_panel()
	view_requested.emit("city")
	GameState.try_ornament(id)
	var o := GameState.ornament_def(id)
	look_requested.emit(Vector2(o["look"][0], o["look"][1]))
	if has_node("TryBar"):
		get_node("TryBar").free()
	var bar: PanelContainer = preload("res://scripts/ui/try_bar.gd").new()
	bar.setup(o["name"])
	add_child(bar)
	bar.watch = func(): return _view == "city" and not dialog.visible and not build_sheet.visible and not city_sheet.visible and not is_instance_valid(raid_page)
	bar.left.connect(_stop_trying)
	bar.done.connect(func():
		_stop_trying()
		dialog.open_tasks("festival"))

func _stop_trying() -> void:
	if has_node("TryBar"):
		get_node("TryBar").queue_free()
		GameState.try_ornament("")

func close_panel() -> void:
	if placing():
		stop_tower()
	chat.close()
	_on_close_pressed()
	dialog.close()
	build_sheet.close()
	city_sheet.close()

## Name and buttons for something tapped on the island or the world map.
func show_island_info(info: Dictionary) -> void:
	_active_slot = null
	_tap_point = get_viewport().get_mouse_position()
	_switching = true
	build_sheet.close()
	_switching = false
	info_btn.visible = false
	_island_info = info
	if info.get("kind") in ["neighbor", "remote"]:
		_close_context()
		city_sheet.open(info, _island_picture(info))
		return
	_switching = true
	city_sheet.close()
	_switching = false
	if info.get("kind") == "kulliye" and info["yurt"]["ours"]:
		_close_context()
		dialog.open_yurt()
		return
	title_label.text = info.get("name", "")
	manage_btn.visible = false
	cancel_btn.visible = false
	upgrade_btn.visible = true
	upgrade_btn.disabled = false
	berat_btn.visible = false
	cost_label.text = ""
	cost_label.add_theme_color_override("font_color", PaperSkin.INK if _upright else C_COST)
	UiTheme.outline(cost_label, 0 if _upright else 4)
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
			var sailing: Dictionary = GameState.missions.filter(func(m): return m["kind"] == "colonize" and m["phase"] == "out" and m["island"] == info["island"] and m["spot"] == info["id"]).pop_back()
			meta_label.text = "Yerleşimciler yolda · varış %s" % GameState.format_duration(maxi(0, ceili(float(sailing["arrive"]) - GameState.now())))
			cost_label.text = "Çadırlar kuruluyor; gemi varınca şehir doğar."
			upgrade_btn.text = "Seferler"
		"island":
			meta_label.text = "%s adası  ·  %d:%d  ·  %d vali, %d boş yer" % [GameData.resource_name(info["resource"]), info["cell"].x, info["cell"].y, info["neighbors"], info["free"]]
			cost_label.text = "Yolculuk %s" % GameState.format_duration(info["distance"])
			if not info["own"].is_empty():
				cost_label.text += "  ·  Şehirlerin: " + ", ".join(info["own"])
			upgrade_btn.text = "Adaya git"
			var yurt: Dictionary = GameState.yurt.on(info["id"])
			if not yurt.is_empty():
				cost_label.text += "  ·  " + ("İttifakının yurdu" if yurt["ours"] else "[%s] %s yurdu" % [yurt["tag"], yurt["name"]])
			if GameState.goc.data["now"].is_empty() and GameState.goc.goals().any(func(g): return g["island"] == info["id"]):
				manage_btn.text = "Göç et"
				manage_btn.visible = true
		"kulliye":
			var y: Dictionary = info["yurt"]
			meta_label.text = "[%s] %s  ·  %s" % [y["tag"], y["name"], dialog._upright.yurt.STAGES[int(y["stage"]) - 1]]
			cost_label.text = "Bu ada onların yurdu; boş yerleri yalnız kendi üyelerine açık."
			upgrade_btn.text = "İttifaka bak"
		"fort":
			meta_label.text = "%s  ·  %d:%d  ·  %s" % [{"taht": "Denizlerin tahtı", "hisar": "Büyük Hisar", "karakol": "Karakol"}[info["fort"]], info["cell"].x, info["cell"].y, GameData.region_name(info["region"]).trim_suffix("nda") if info["region"] >= 0 else "dünyanın ortası"]
			cost_label.text = "%s  ·  Surlar %%%d  ·  %s" % [dialog._upright.forts._who(info["id"]), ceili(GameState.forts.strength(info["id"]) * 100.0), dialog._upright.forts.Pasa.words(GameState.forts.power(info["id"]))]
			cost_label.text += "  ·  " + GameState.forts.evening_words(info["fort"])
			upgrade_btn.text = "Hisara bak"
		_:
			meta_label.text = "Boş şehir yeri"
			cost_label.text = "Buraya yeni bir şehir (sancak) kurabilirsin."
			upgrade_btn.text = "Sancak kur"
			if GameState.yurt.reserved(info.get("island", "")):
				cost_label.text = "Bu ada [%s] ittifakının yurdu: boş yerler yalnız üyelerinin." % GameState.yurt.on(info["island"])["tag"]
				upgrade_btn.disabled = true
	_show_cost({}, -1, cost_label.text)
	_set_card_art(_island_picture(info), false)
	_open_panel()

## A picture for an island or world map card (town, camp, quarry, island).
func _island_picture(info: Dictionary) -> Texture2D:
	var path := ""
	match info.get("kind"):
		"player", "neighbor":
			path = "res://assets/map/town_3.webp"
		"camp":
			path = "res://assets/map/eskiya.webp"
		"site":
			return UiTheme.resource_icon(info["resource"])
		"island", "fort":
			return WorldMap.picture(info["id"])
		"empty":
			path = "res://assets/map/town_1.webp"
		"kulliye":
			path = "res://assets/map/kulliye/avlu_%d.webp" % int(info["yurt"]["stage"])
	path = UiTheme.art_path(path) if path != "" else ""
	return load(path) if path != "" and ResourceLoader.exists(path) else null

func _building_count() -> int:
	var count := 0
	for plot_id in GameState.plots:
		if GameState.building_of(plot_id) != "":
			count += 1
	return count

var picks: Control
var pick_name: Label
var pick_manage: IconButton

func _build_picks() -> void:
	picks = Control.new()
	picks.name = "BuildingActions"
	picks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picks)
	picks.hide()
	var info = IconButton.make("Learn","bilgi","Bilgi",Vector2(106,116))
	var up = IconButton.make("Review","yukselt","Yükselt",Vector2(118,128))
	pick_manage = IconButton.make("Operate","divan","Nüfus",Vector2(106,116))
	var dismiss = IconButton.make("Dismiss","kapat","",Vector2(58,58))
	dismiss.show_caption=false
	for b in [info,up,pick_manage,dismiss]:
		picks.add_child(b)
		b.size=b.custom_minimum_size
	info.tone="dark"
	up.tone="teal"
	pick_manage.tone="dark"
	info.pressed.connect(func():info_btn.pressed.emit())
	up.pressed.connect(func():
		if is_instance_valid(_active_slot):
			_refresh_panel()
			_open_panel())
	pick_manage.pressed.connect(_on_manage_pressed)
	dismiss.pressed.connect(_on_close_pressed)
	pick_name=UiTheme.label("",24,Color("fff0ce"),UiTheme.title_font())
	pick_name.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pick_name.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	pick_name.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	pick_name.add_theme_constant_override("outline_size",6)
	pick_name.add_theme_color_override("font_outline_color",Color("06172a"))
	picks.add_child(pick_name)

func _position_picks() -> void:
	if not is_instance_valid(_active_slot):
		_on_close_pressed()
		return
	var a=_anchor()
	var safe=_safe if _safe.has_area() else get_viewport_rect()
	var k=clampf(safe.size.y/635.0,0.73,1.25)
	var x=clampf(a[0].x,safe.position.x+203*k,safe.end.x-203*k)
	var y=clampf(a[2]+8,safe.position.y+141*k,safe.end.y-145*k)
	picks.scale=Vector2.ONE*k
	picks.position=Vector2(x,y)
	picks.get_node("Learn").position=Vector2(-167 if pick_manage.visible else -115,0)
	picks.get_node("Review").position=Vector2(-59 if pick_manage.visible else 2,9)
	pick_manage.position=Vector2(61,0)
	var title_y=minf(-64,(maxf(a[1]-51*k,safe.position.y+94*k)-y)/k)
	pick_name.position=Vector2(-162,title_y)
	pick_name.size=Vector2(324,50)
	picks.get_node("Dismiss").position=Vector2(141,title_y-3)

## A building waiting for its new plot (city_dialog "Taşı").
var _moving := ""

func start_move(plot_id: String) -> void:
	_moving = plot_id
	show_toast("%s için boş bir arsaya dokun" % GameData.building_name(GameState.building_of(plot_id)))

func _finish_move(slot: Node2D) -> void:
	var from := _moving
	_moving = ""
	var why: String = GameState.realm.move_building(from, slot.slot_id)
	show_toast(why if why != "" else "%s taşındı" % GameData.building_name(GameState.building_of(slot.slot_id)), why != "")
	selection_closed.emit()

## A tower that waits for its site: {"kind", "from": the site it leaves, -1 for a new one}.
var _placing := {}
var place_bar: PanelContainer

## The talk: a round button over the bottom bar, and the sheet it opens.
var chat: Control
var chat_strip: Button
var _had_talk := false

func _make_chat() -> void:
	chat_strip = preload("res://scripts/ui/chat_strip.gd").new()
	chat_strip.pressed.connect(open_chat)
	chat_strip.hide()
	add_child(chat_strip)
	# Under every page and sheet.
	move_child(chat_strip, dialog.get_index())
	chat = preload("res://scripts/ui/chat_panel.gd").new()
	chat.name = "Chat"
	add_child(chat)
	chat.notice.connect(show_toast)
	chat.closed.connect(_refresh_chat)
	chat.island_wanted.connect(func(id: String): island_requested.emit(id))
	chat.alliance_wanted.connect(func(): dialog.open_alliance())
	chat.letters_wanted.connect(func(): dialog.open_reports("letter"))

func open_chat(where := "") -> void:
	if where == GameState.talk.PRIVATE:
		dialog.open_reports("letter")
		return
	close_panel()
	chat.inset = dialog._top_inset()
	chat.move_to_front()
	chat.open(where, header.size.y + 8.0)

## Not in a town still learning.
func _may_talk() -> bool:
	return _upright and GameState.building_level("divan") >= 2 and not has_node("Tutor")

func _refresh_chat() -> void:
	var may := _may_talk()
	if may != _had_talk:
		_had_talk = may
		_apply_safe_area()
	_refresh_ulak()
	chat_strip.visible = may and nav.visible and not bottom_panel.visible
	if chat_strip.visible:
		# The map's own buttons stand at the right edge.
		chat_strip.refresh(get_viewport_rect().size.x - chat_strip.position.x - (110.0 if world_btn.visible else 10.0))

func _make_place_bar() -> void:
	place_bar = PanelContainer.new()
	place_bar.name = "PlaceBar"
	place_bar.add_theme_stylebox_override("panel", UiTheme.box(Color("0e2a3ff2"), Color("d8ab55"), 2, 18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	place_bar.add_child(row)
	var says := UiTheme.label("", 22, C_VALUE, UiTheme.bold_font())
	says.name = "Says"
	says.clip_text = true
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(says)
	var no := UiTheme.button("Vazgeç", false)
	no.name = "Stop"
	no.custom_minimum_size = Vector2(130, 58)
	no.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	no.pressed.connect(stop_tower)
	row.add_child(no)
	add_child(place_bar)
	place_bar.hide()

## The town shows its free sites; a tap on one builds or moves the tower there.
func start_tower(kind: String, from := -1) -> void:
	close_panel()
	_placing = {"kind": kind, "from": from}
	city_map.works.offer(kind)
	town_wanted.emit()
	place_bar.find_child("Says", true, false).text = "%s için yeşil bir yere dokun" % GameState.towers.rules()["kinds"][kind]["name"]
	place_bar.show()
	place_bar.size = Vector2(size.x - 24.0, 0)
	place_bar.position = Vector2(12, header.size.y + 10.0)
	place_bar.move_to_front()

func stop_tower() -> void:
	_placing = {}
	city_map.works.offer("")
	place_bar.hide()

func placing() -> bool:
	return not _placing.is_empty()

## i: the site tapped, -1 for a tap beside them.
func place_tower(i: int) -> void:
	if i < 0:
		show_toast("Yeşil halkalı bir yere dokun")
		return
	var what := _placing
	var t: RefCounted = GameState.towers
	var why: String = t.build(what["kind"], i) if int(what["from"]) < 0 else t.move(int(what["from"]), i)
	stop_tower()
	if why != "":
		show_toast(why, true)
		return
	Audio.play("build", -6.0)
	var called: String = t.rules()["kinds"][what["kind"]]["name"]
	show_toast("%s taşındı" % called if int(what["from"]) >= 0 else "%s yükseliyor · %s" % [called, GameState.format_span(t.seconds_left())])

func show_slot_info(slot: Node2D) -> void:
	if _moving != "":
		_finish_move(slot)
		return
	_island_info = {}
	_active_slot = slot
	_switching = true
	if slot.building_id == "" and GameState.plot_lock(slot.slot_id) != "":
		_close_context()
		_switching = false
		show_toast("Bu arsa %s ilmiyle açılır. Medrese'de öğrenebilirsin." % GameData.research_def(GameState.plot_lock(slot.slot_id)).get("name", ""))
		return
	# An empty plot goes straight to the picture cards of what can be built on it.
	if slot.building_id == "" and GameState.job_for(slot.slot_id).is_empty() and not GameState.buildable_on(slot.slot_id).is_empty():
		_close_context()
		build_sheet.open(slot.slot_id)
		_switching = false
		return
	build_sheet.close()
	_switching = false
	upgrade_btn.visible = true
	_refresh_panel()
	if not _upright and slot.building_id in MANAGE and slot.building_id != "palace" and GameState.job_for(slot.slot_id).is_empty() and slot.building_level>0:
		bottom_panel.hide()
		nav.hide()
		advisor_bar.hide()
		pick_name.text="%s · Sv. %d" % [slot.building_name,slot.building_level]
		var action: Array=MANAGE[slot.building_id]
		pick_manage.set_icon_name(action[0])
		pick_manage.caption="Nüfus" if slot.building_id=="divan" else action[1]
		picks.show()
		_position_picks()
		return
	_open_panel()

## The card fades in at its final touch position; the menu medallions and advisors step aside.
func _open_panel() -> void:
	picks.hide()
	var was_open := bottom_panel.visible
	bottom_panel.show()
	nav.hide()
	nav_bar.hide()
	advisor_bar.hide()
	for b in [upgrade_btn, manage_btn, cancel_btn, info_btn, close_btn]:
		_dress_action(b)
	if not was_open:
		bottom_panel.modulate.a = 0.65
		if _card_tween:
			_card_tween.kill()
		_card_tween = create_tween().set_ease(Tween.EASE_OUT)
		_card_tween.tween_property(bottom_panel, "modulate:a", 1.0, 0.16)
	_place_context()
	_place_quest.call_deferred()

## Where the selection is on screen: its ground point, top and bottom edge.
func _anchor() -> Array:
	if is_instance_valid(_active_slot):
		var xf: Transform2D = _active_slot.get_global_transform_with_canvas()
		var k := xf.get_scale().x
		var at := xf.origin
		var foot: Vector2 = _active_slot.footprint()
		var rise: float = 100.0 * float(_active_slot.size_scale) if _active_slot.art_texture else 50.0
		return [at, at.y - rise * k, at.y + foot.y * 0.5 * k + 4.0]
	return [_tap_point, _tap_point.y - 40.0, _tap_point.y + 34.0]

## Width of the card: about a third of the screen.
func card_width() -> float:
	return clampf(get_viewport_rect().size.x * 0.31, 330.0, 430.0)

## The card hangs on the right edge under the resources.
func _place_context() -> void:
	if not bottom_panel.visible:
		return
	var view := get_viewport_rect().size
	if _upright:
		# A sheet from the bottom edge; the city stays in view above it.
		bottom_panel.custom_minimum_size.x = view.x
		bottom_panel.size = Vector2(view.x, 0)
		bottom_panel.reset_size()
		var rest := maxf(view.y - _safe.end.y, 0.0)
		var slide := (1.0 - bottom_panel.modulate.a) * 220.0
		bottom_panel.position = Vector2(0, view.y - rest - bottom_panel.size.y + slide)
		return
	var right := view.x - maxf(view.x - _safe.end.x, 0.0) - 8.0
	var w := card_width()
	var top: float = $TopBar.position.y + $TopBar.size.y + 6.0
	bottom_panel.custom_minimum_size.x = w
	bottom_panel.size = Vector2(w, 0)
	bottom_panel.reset_size()
	var y := clampf(top, 4.0, maxf(4.0, view.y - bottom_panel.size.y - 6.0))
	bottom_panel.position = Vector2(right - w, y)

func _close_context() -> void:
	picks.hide()
	bottom_panel.hide()
	nav.show()
	nav_bar.visible = _upright
	if _upright:
		_apply_safe_area.call_deferred()
	advisor_bar.show()

func _refresh_panel() -> void:
	if not is_instance_valid(_active_slot):
		return
	var level: int = _active_slot.building_level
	info_btn.visible = _active_slot.building_id != ""
	title_label.text = _active_slot.building_name
	meta_label.text = "Boş arsa" if level == 0 else "Seviye %d" % level
	var effect := _effect_text(_active_slot.building_id, level)
	if effect != "":
		meta_label.text += "  ·  " + effect
	if _card_words:
		_card_words.text = str(GameData.buildings.get(_active_slot.building_id, {}).get("summary", "")).get_slice(". ", 0).trim_suffix(".") + "."
		_card_words.visible = _active_slot.building_id != ""
	_set_card_art(_active_slot.art_texture if _active_slot.building_id != "" else null)
	var manage: Array = MANAGE.get(_active_slot.building_id, ["yonet", "Yönet"])
	manage_btn.set_icon_name(manage[0])
	manage_btn.caption = manage[1]
	_refresh_actions()

## The price under the buttons as pictures; a plain sentence for anything else.
func _show_cost(cost: Dictionary, seconds: int, text: String) -> void:
	var key := "%s|%d|%s|%s" % [str(cost), seconds, text, str(GameState.can_afford(cost))]
	if key == _cost_key:
		return
	_cost_key = key
	for c in cost_row.get_children():
		cost_row.remove_child(c)
		c.queue_free()
	if not cost.is_empty():
		var row := UiTheme.cost_row(cost, 20, seconds, false)
		for c in row.get_children():
			row.remove_child(c)
			cost_row.add_child(c)
			for l in c.find_children("*", "Label", true, false):
				l.add_theme_constant_override("outline_size", 0)   # ink on paper needs no rim
		row.free()
	cost_row.visible = cost_row.get_child_count() > 0
	cost_label.text = text
	cost_label.visible = text != ""
	cost_row.get_parent().get_parent().visible = cost_row.visible or cost_label.visible

## Button text and state follow GameState: cost, duration, running job, queue, max level.
func _refresh_actions() -> void:
	if not is_instance_valid(_active_slot):
		return
	var plot_id: String = _active_slot.slot_id
	var building_id: String = _active_slot.building_id
	var job := GameState.job_for(plot_id)
	manage_btn.visible = building_id in MANAGE and _active_slot.building_level > 0
	manage_btn.text = "Yönet"
	cancel_btn.visible = not job.is_empty()
	berat_btn.visible = false
	cost_label.add_theme_color_override("font_color", PaperSkin.INK if _upright else C_COST)
	UiTheme.outline(cost_label, 0 if _upright else 4)
	if not job.is_empty():
		# A running job: the big button finishes it now, for Tuğra or free.
		var price := GameState.speedup_cost(job)
		upgrade_btn.text = "Emin misin? %d Tuğra" % price if price > 0 and _sure.finish_asked(GameState, job) else "%s · Bitir: %s" % [GameState.format_duration(GameState.seconds_left(job)), "bedava" if price == 0 else "%d Tuğra" % price]
		upgrade_btn.disabled = price > GameState.tugra()
		_show_cost({}, -1, "%s, seviye %d oluyor" % [GameData.building_name(job["building"]), job["target_level"]])
		_dress_action(upgrade_btn)
		return
	if building_id == "":
		var options := GameState.buildable_on(plot_id)
		upgrade_btn.text = "İnşa Et" if not options.is_empty() else "Kurulacak bina yok"
		upgrade_btn.disabled = options.is_empty()
		_show_cost({}, -1, "%d bina kurulabilir" % options.size() if not options.is_empty() else "Medrese'de yeni bina araştır")
		_dress_action(upgrade_btn)
		return
	var result := GameState.check_upgrade(plot_id)
	berat_btn.visible = _upright and result == GameState.Result.BUSY and not GameState.berat_active()
	var cost := GameState.next_level_cost(plot_id)
	var seconds := GameState.build_time(building_id, _active_slot.building_level + 1)
	match result:
		GameState.Result.OK, GameState.Result.NOT_ENOUGH:
			upgrade_btn.text = "Yükselt · %s" % GameState.format_duration(seconds)
		GameState.Result.BUSY:
			upgrade_btn.text = "Usta meşgul" if GameState.berat_active() or _upright else "Usta meşgul · Berat 2. usta verir"
		GameState.Result.MAX_LEVEL:
			upgrade_btn.text = "En üst seviye"
		_:
			upgrade_btn.text = "Yükseltilemez"
	upgrade_btn.disabled = result != GameState.Result.OK
	if _upright and result in [GameState.Result.BUSY, GameState.Result.NOT_ENOUGH]:
		# It can still take its turn in the plan and start by itself.
		upgrade_btn.text = "Sıraya ekle" if result == GameState.Result.BUSY else "Kaynak bekliyor · Sıraya ekle"
		upgrade_btn.disabled = false
	if result == GameState.Result.MAX_LEVEL:
		_show_cost({}, -1, "")
	else:
		_show_cost(cost, seconds, "")
	_dress_action(upgrade_btn)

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
		"fisekhane":
			return "Barutlu birlikler +%%%d · güherçile masrafı -%%%d" % [roundi(GameData.effect("fisekhane", "powder_pct", level)), int(GameData.effect("fisekhane", "discount_pct", level))]
		"neccarhane", "mimar_odasi", "nakkashane":
			return "%s masrafı -%%%d" % [GameData.resource_name(GameData.building(building_id)["discounts"]), int(GameData.effect(building_id, "discount_pct", level))]
		"cami":
			return "Memnuniyet +%d · nüfus artışı +%%%d" % [int(GameData.effect("cami", "happiness", level)), int(GameData.effect("cami", "growth_pct", level))]
		"tophane":
			return "En çok %d. aşama geliştirme" % mini(3, 1 + (level - 1) / 6)
		"antrepo":
			return "Depo %s" % GameState.format_amount(int(GameState.storage_cap()))
		"haritahane":
			return "Bütün yollar %%%d kısa" % int(GameData.effect("haritahane", "travel_cut", level))
		"karaborsa":
			return "Günde 3 paralı asker teklifi"
		"vakif_dairesi":
			return "Hayır işi %d saat sürer" % int(GameData.effect("vakif_dairesi", "charity_hours", level))
		"sancakbeyi_konagi":
			return "Yolsuzluk %%%d" % roundi(GameState.corruption() * 100.0)
	return ""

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
			"kulliye":
				dialog.visit_alliance(_island_info["yurt"]["id"])
			"fort":
				dialog.open_forts(_island_info["id"])
			"settling":
				dialog.open_missions()
			"empty":
				dialog.open_colony(_island_info["island"], _island_info["id"])
			"camp":
				dialog.open_raid(_island_info["island"], _island_info["id"])
		return
	if not is_instance_valid(_active_slot):
		return
	var plot_id: String = _active_slot.slot_id
	if not GameState.job_for(plot_id).is_empty():
		if not _sure.finish(GameState, GameState.job_for(plot_id)):
			_refresh_actions()
			return
		var err: String = await Vip.speed_up(plot_id)
		if err != "":
			show_toast(err, true)
		else:
			Audio.play("reward")
			show_toast("İnşaat bitti")
	elif _active_slot.building_id == "":
		build_sheet.open(plot_id)
	elif GameState.ends_shield(plot_id):
		ask_shield(_raise.bind(_active_slot))
	else:
		_raise(_active_slot)
	if is_instance_valid(_active_slot):
		_refresh_actions()

## The next level of this building: at once, or into the line when it has to wait.
func _raise(slot: Node2D) -> void:
	if not is_instance_valid(slot):
		return
	var plot_id: String = slot.slot_id
	if _upright and GameState.check_upgrade(plot_id) in [GameState.Result.BUSY, GameState.Result.NOT_ENOUGH]:
		var why: String = GameState.realm.add_plan(plot_id)
		show_toast(why if why != "" else "%s sıraya eklendi" % GameData.building_name(slot.building_id), why != "")
	else:
		_report(GameState.start_upgrade(plot_id), slot.building_id)
	if is_instance_valid(_active_slot):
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

func _on_foreign_order(kind: String, info: Dictionary) -> void:
	match kind:
		"raid", "occupy", "blockade":
			dialog.open_raid(info["island"], info["id"], kind)
		"gift":
			dialog.open_gift(info["island"], info["id"])
		"relations":
			dialog.open_diplomacy(info["island"], info["id"])
		"letter":
			dialog.open_letter(info)
		"visit":
			visit_requested.emit(info["island"], info["id"])
		"support":
			dialog.open_raid(info["island"], info["id"], "support")
		"ally":
			dialog.open_ally(info["owner"])
		"govern":
			dialog.open_governor(GameState.stationed_at(info["island"], info["id"])["id"])

func _on_manage_pressed() -> void:
	if not _island_info.is_empty():
		if _island_info.get("kind") == "player":
			dialog.open_transport(_island_info["city_index"])
		elif _island_info.get("kind") == "island":
			dialog.open_goc(_island_info["id"])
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
		"palace":
			dialog.state.open("state", "nizam")
		"karaborsa":
			dialog.state.open("blackmarket")
		"vakif_dairesi":
			dialog.state.open("charity")
		"haritahane":
			dialog.state.open("routes")
		_:
			dialog.open_divan("isciler")

func _on_cancel_pressed() -> void:
	if is_instance_valid(_active_slot):
		GameState.cancel_job(_active_slot.slot_id)
		_refresh_actions()

func _on_close_pressed() -> void:
	_sure.forget()
	if is_instance_valid(_active_slot) or not _island_info.is_empty():
		selection_closed.emit()
	_active_slot = null
	_island_info = {}
	_close_context()
	_place_quest.call_deferred()
