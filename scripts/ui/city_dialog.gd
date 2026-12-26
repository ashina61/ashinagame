extends Control
## Modal card over the city: the build menu for an empty plot and the Divan
## (population, tax, workers). Built in code so it follows GameData.

## The player leads an army that waits before a camp / watches a raid of his again.
signal akin_wanted(mission_id: String)
## Lead the ships in an exercise / against the fleet that shuts the harbour.
signal sea_practice_wanted
signal sea_strike_wanted
## A stronghold of the campaign, the army that goes there and its paşa.
signal conquest_wanted(stop: int, army: Dictionary, pasha: String)
## An exercise on the walls against an enemy so many times as strong as the garrison.
signal drill_wanted(times: float)
signal practice_wanted
## The work ordered would end the Sultan's protection: go() starts it once the player agrees.
signal shield_risked(go: Callable)
signal ornament_tried(id: String)
signal akin_film(fight: Dictionary)
signal closed
signal notice(text: String, warn: bool)
## Asks the HUD to show the city, island or world.
signal view_wanted(view: String)
signal map_target(island_id: String)
## Look at an occupied town as if it were ours.
signal visit_wanted(island_id: String, spot: String)
signal town_target(island_id: String, spot: String)
## Show this plot on the map; pick a new plot for the building on this one.
signal plot_wanted(plot_id: String)
signal move_wanted(plot_id: String)
signal tower_wanted(kind: String, from: int)   # a site for a new tower, or a new one for the tower at from
signal tower_shown(site: int)
signal talk_wanted

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Advisors := preload("res://scripts/core/advisors.gd")
const Ornament := preload("res://scripts/ui/ornament.gd")
const Avatar := preload("res://scripts/ui/avatar.gd")
const C_BG := Color("13233ffa")
const C_ROW := Color("1d3157f5")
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
var _worker_rows: Dictionary = {}   # resource -> {"title", "slider"}
var _site := ""
var _target := -1
var _cargo: Dictionary = {}
var _colony: Dictionary = {}
var _army_building := ""
var _train_counts: Dictionary = {}
## The governor's town a gift is loaded for; empty for our own cities.
var _gift := {}
var _raid: Dictionary = {}
var _raid_counts: Dictionary = {}
var _report_id := ""
var _report_filter := "all"
## Medrese tab: which research branch is shown.
var _branch := ""
var _advisor := ""
var _resource := ""
var _empire_tab := "resources"
var _help_tab := "guide"
var _help_item := ""
var _dim: ColorRect
var _center: CenterContainer
var _crest: TextureRect
var _hero: Control
var _hero_pic: TextureRect
var _hero_line: Label
var _speaker: HBoxContainer
var _watermark: TextureRect
var _speaker_pic: TextureRect
var _speaker_line: Label
var _divan_tab := "halk"
var _banner: Control
## Height of an upright page; it only grows while the page is open, so tabs do not jump.
var _sheet_h := 0.0
const TallPage := preload("res://scripts/ui/tall_page.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
var _margin: MarginContainer
var _outer: VBoxContainer
var _bar: PanelContainer
var _rule: Control
var _pad: MarginContainer
var _upright: RefCounted = preload("res://scripts/ui/tall_pages.gd").new(self)
var _wide_card: StyleBox

## An upright phone: pages scroll, with a picture on top, instead of the painted wide scenes.
func _tall() -> bool:
	return UiTheme.tall(get_viewport_rect().size)
## Small, quick things stay a card over the city; the rest is a full page.
const SMALL_MODES := ["building", "daily", "quest", "report"]
## Who speaks on the left of a page: art in assets/ui/characters/<id>_boy.png,
## until then the round portrait SVG.
const HEROES := {
	"vezir": "res://assets/ui/vezir.svg", "muderris": "res://assets/ui/advisor_muderris.svg",
	"serasker": "res://assets/ui/advisor_serasker.svg", "kaptan": "res://assets/ui/advisor_serasker.svg",
	"tuccar": "res://assets/ui/advisor_reisulkuttap.svg", "kethuda": "res://assets/ui/advisor_kethuda.svg",
	"reisulkuttap": "res://assets/ui/advisor_reisulkuttap.svg",
}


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
	_dim = dim
	_build_hero()
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_center = center
	card = PanelContainer.new()
	card.custom_minimum_size = Vector2(840, 0)
	card.add_theme_stylebox_override("panel", UiTheme.painted(preload("res://assets/ui/iznik/zemin.webp"), [19, 61, 19, 5], [22, 16, 22, 16]))
	center.add_child(card)
	_wide_card = card.get_theme_stylebox("panel")
	# A pointed arch rises over the title, like the crest of a tiled gate.
	var crest := TextureRect.new()
	crest.name = "Crest"
	crest.texture = load(UiTheme.art_path(UiTheme.FRAME_DIR + "crest.svg"))
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.size = Vector2(180, 60)
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crest)
	move_child(crest, center.get_index())
	_crest = crest
	var lift := func(): crest.position = card.global_position + Vector2((card.size.x - crest.size.x) * 0.5, -34)
	card.resized.connect(lift)
	card.item_rect_changed.connect(lift)
	# A faint large picture of the page's subject fills the quiet part of a page.
	var mark_box := MarginContainer.new()
	mark_box.name = "Watermark"
	mark_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark_box.add_theme_constant_override("margin_top", 150)
	mark_box.add_theme_constant_override("margin_bottom", 30)
	card.add_child(mark_box)
	_watermark = TextureRect.new()
	_watermark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_watermark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_watermark.modulate = Color(1, 1, 1, 0.07)
	_watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark_box.add_child(_watermark)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	card.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	margin.add_child(outer)
	_banner = TallPage.Banner.new()
	_banner.hide()
	outer.add_child(_banner)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	_bar = PanelContainer.new()
	_bar.name = "Bar"
	_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	outer.add_child(_bar)
	_bar.add_child(header)
	_margin = margin
	_outer = outer
	_build_speaker(header)
	title_label = UiTheme.title("")
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_stylebox_override("normal", UiTheme.frame("ribbon"))
	title_label.add_theme_color_override("font_color", Color("fff3df"))
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.clip_text = true
	UiTheme.outline(title_label, 7, Color("3a1008"))
	header.add_child(title_label)
	var close_btn := _button("", false)
	close_btn.name = "CloseButton"
	close_btn.tooltip_text = "Kapat"
	close_btn.icon = UiTheme.icon("kapat")
	close_btn.expand_icon = true
	close_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_btn.add_theme_constant_override("icon_max_width", 32)
	close_btn.custom_minimum_size = Vector2(66, 66)
	for state in ["normal", "hover", "pressed"]:
		close_btn.add_theme_stylebox_override(state, UiTheme.frame("medallion_dark", true))
	close_btn.pressed.connect(close)
	header.add_child(close_btn)
	var rule := Control.new()
	rule.name = "TitleRule"
	rule.set_script(Ornament)
	rule.set("kind", "divider")
	rule.custom_minimum_size = Vector2(0, 12)
	outer.add_child(rule)
	_rule = rule
	_pad = MarginContainer.new()
	_pad.name = "Pad"
	outer.add_child(_pad)
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 5
	_pad.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	# Wrapped text learns its height only after layout: refit small windows then.
	body.minimum_size_changed.connect(func():
		if visible and (not is_page() or _tall()):
			_fit_scroll())
	visibility_changed.connect(func():
		if visible:
			_animate_open.call_deferred())
	GameState.resources_changed.connect(_refresh_live)
	GameState.queue_changed.connect(_rebuild)
	GameState.research_changed.connect(_refresh_live)
	GameState.missions_changed.connect(func():
		if _mode in ["missions", "iskele", "transport", "colony", "governor", "ally"]:
			_rebuild())
	GameState.army_changed.connect(func():
		if _mode in ["army", "raid", "diplomacy", "deploy"]:
			_rebuild())
	GameState.reports_changed.connect(func():
		if _mode == "reports":
			_rebuild())
	GameState.treaties_changed.connect(func():
		if _mode in ["treaties", "diplomacy"]:
			_rebuild())
	Vip.changed.connect(func():
		if _mode in ["vip", "settings"]:
			_rebuild())
	Alliance.changed.connect(func():
		if _mode == "alliance":
			_rebuild())
	GameState.pirate_changed.connect(_refresh_pirate)
	GameState.spies_changed.connect(func():
		if _mode == "diplomacy":
			_rebuild())
	GameState.city_changed.connect(func():
		if _mode in ["divan", "medrese", "iskele", "market", "transport", "army", "raid", "deploy", "diplomacy", "pirate", "abide", "tophane"]:
			close())

## Colours that change while a page is open; ink on an upright page.
func _tint(l: Label, color: Color) -> void:
	var c := Paper.ink(color) if _tall() else color
	if l.get_theme_color("font_color") != c:
		l.add_theme_color_override("font_color", c)

func _process(_delta: float) -> void:
	if visible:
		_refresh_live()

## Opening: the card springs up from a little smaller, the speaker slides in.
func _animate_open() -> void:
	if _tall() and is_page():
		_settle_sheet()
		return
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2.ONE * 0.88
	card.modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, 0.28)
	tw.tween_property(card, "modulate:a", 1.0, 0.14)
	if _hero.visible:
		_hero.position.x = -_hero.size.x
		tw.tween_property(_hero, "position:x", 0.0, 0.34).set_trans(Tween.TRANS_CUBIC)

func close() -> void:
	_clear_replay()
	if visible:
		Audio.play("close")
		hide()
		_mode = ""
		_sheet_h = 0.0
		closed.emit()

# --- A building, side by side: its picture left, what the next level brings right ---

func open_building(plot_id: String) -> void:
	if GameState.building_of(plot_id) == "":
		return
	_plot_id = plot_id
	_open("building")

func _fill_building() -> void:
	var id := GameState.building_of(_plot_id)
	var level := int(GameState.plots.get(_plot_id, {}).get("level", 0))
	var def := GameData.building(id)
	title_label.text = GameData.building_name(id)
	var top := int(def.get("max_level", 20))
	var h := HBoxContainer.new()
	h.name = "Sides"
	h.add_theme_constant_override("separation", 18)
	body.add_child(h)
	# Left: the building, large, on a cream tile with "Sv. 6 > 7".
	var art := PanelContainer.new()
	art.name = "Art"
	var tile := UiTheme.box(Color("f6ecd6"), Color("c89a4a"), 3, 14)
	art.add_theme_stylebox_override("panel", tile)
	art.custom_minimum_size = Vector2(250, 170)
	h.add_child(art)
	var av := VBoxContainer.new()
	av.alignment = BoxContainer.ALIGNMENT_END
	art.add_child(av)
	var pic := TextureRect.new()
	var tex := GameData.building_texture(id, mini(level + 1, top))
	if tex:
		var crop := AtlasTexture.new()
		crop.atlas = tex
		crop.region = Rect2(tex.get_size() * Vector2(0.04, 0.2), tex.get_size() * Vector2(0.92, 0.72))
		pic.texture = crop
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	av.add_child(pic)
	var step := UiTheme.label("Sv. %d  ➜  %d" % [level, level + 1] if level < top else "Sv. %d · en üst" % level, 26, UiTheme.C_INK, UiTheme.title_font())
	step.name = "Step"
	step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av.add_child(step)
	# Right: what it gives now and next, the price, one big button.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	h.add_child(right)
	var about := _label(def.get("summary", ""), 18, C_MUTED)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(400, 0)
	right.add_child(about)
	var gains := HFlowContainer.new()
	gains.add_theme_constant_override("h_separation", 8)
	gains.add_theme_constant_override("v_separation", 6)
	right.add_child(gains)
	var effects: Dictionary = def.get("effects", {})
	for key in effects:
		var now := roundi(GameData.effect(id, key, level))
		var after := roundi(GameData.effect(id, key, mini(level + 1, top)))
		var chip := UiTheme.label("%s %s%s" % [EFFECT_NAMES.get(key, key), GameState.format_amount(now),
			"  ➜  %s" % GameState.format_amount(after) if level < top and after != now else ""], 20, C_TEXT, UiTheme.bold_font())
		chip.add_theme_stylebox_override("normal", UiTheme.box(Color("0b1629"), Color("2a9d9f"), 2, 16))
		gains.add_child(chip)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	if level < top:
		var cost := GameState.next_level_cost(_plot_id)
		var price := UiTheme.cost_row(cost, 22, GameState.build_time(id, level + 1))
		price.add_theme_constant_override("separation", 16)
		var heading := UiTheme.label("Bedel", 22, UiTheme.C_ACCENT, UiTheme.title_font())
		price.add_child(heading)
		price.move_child(heading, 0)
		right.add_child(price)
		var up := _button("Yükselt", true)
		up.name = "Upgrade"
		up.custom_minimum_size = Vector2(230, 66)
		up.pressed.connect(risk.bind(_plot_id, func():
			var result := GameState.start_upgrade(_plot_id)
			if result == GameState.Result.OK:
				notice.emit("%s inşaatı başladı" % GameData.building_name(id), false)
				close()
			else:
				notice.emit({GameState.Result.NOT_ENOUGH: "Kaynak yetmiyor", GameState.Result.BUSY: "Önce süren inşaat bitmeli"}.get(result, "Şimdi yükseltilemez"), true)))
		actions.add_child(up)
		_live_labels["upgrade"] = up
	right.add_child(actions)
	var more := _button("Ansiklopedi", false)
	more.name = "Encyclopedia"
	more.pressed.connect(func(): open_help("buildings", id))
	actions.add_child(more)
	_fill_works(id)

## Does it, or lets the Vezir ask first when it would end the Sultan's protection.
func risk(plot_id: String, go: Callable) -> void:
	if GameState.ends_shield(plot_id):
		shield_risked.emit(go)
	else:
		go.call()

var _works_armed := ""

## Line up the next level, move the building or take a level down.
func _fill_works(id: String) -> void:
	var realm: RefCounted = GameState.realm
	var row: Container = GridContainer.new() if _tall() else HBoxContainer.new()
	row.name = "Works"
	row.add_theme_constant_override("separation", 10)
	if _tall():
		row.columns = 2
		row.set_meta("fitted", true)
	body.add_child(row)
	# Upright, the level card itself offers the queue when it has to wait.
	var offered: bool = _tall() and GameState.check_upgrade(_plot_id) in [GameState.Result.BUSY, GameState.Result.NOT_ENOUGH]
	var line_up := _button("Sıraya ekle", false)
	line_up.name = "Plan"
	line_up.pressed.connect(risk.bind(_plot_id, func():
		var why: String = realm.add_plan(_plot_id)
		notice.emit(why if why != "" else "Yükseltme sıraya eklendi", why != "")))
	line_up.visible = not offered
	row.add_child(line_up)
	var move := _button("Taşı", false)
	move.name = "Move"
	move.pressed.connect(func():
		var why: String = realm.check_move(_plot_id)
		if why != "":
			notice.emit(why, true)
			return
		var from := _plot_id
		close()
		move_wanted.emit(from))
	move.visible = id != "surlar"   # the wall stands where it stands
	row.add_child(move)
	if id == "surlar":
		var towers := _button("Kuleler %d/%d" % [GameState.towers.count(), GameState.towers.room()], GameState.towers.check("karakol") == "")
		towers.name = "Towers"
		towers.pressed.connect(open_towers)
		row.add_child(towers)
	if id == "palace":
		var fresh := _button("Yeni sancak kur", false)
		fresh.name = "NewCity"
		fresh.pressed.connect(open_places)
		row.add_child(fresh)
	if id != "divan":
		var armed := _works_armed == _plot_id
		var down := _button("Emin misin?" if armed else "Bir seviye yık", armed)
		down.name = "Demolish"
		down.pressed.connect(func():
			if _works_armed != _plot_id:
				_works_armed = _plot_id
				_rebuild()
				return
			_works_armed = ""
			var why: String = realm.demolish(_plot_id)
			notice.emit(why if why != "" else "Bir seviye yıkıldı, bedelin yarısı döndü", why != "")
			if GameState.building_of(_plot_id) == "":
				close()
			else:
				_rebuild())
		row.add_child(down)
	if _tall():
		var more := _button("Ansiklopedi", false)
		more.name = "Encyclopedia"
		more.pressed.connect(func(): open_help("buildings", id))
		row.add_child(more)
		if row.get_children().filter(func(b): return b.visible).size() == 3:
			row.columns = 3
	for b in row.get_children():
		b.custom_minimum_size = Vector2(170, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if _tall() else Control.SIZE_FILL

# --- Divan -----------------------------------------------------------------

func open_divan(tab := "halk") -> void:
	_divan_tab = tab
	_mode = "divan"
	_rebuild()
	show()

func _fill_divan() -> void:
	title_label.text = "%s · Halk ve işçiler" % GameState.city.get("name", "")
	body.add_child(_tab_row([["halk", "Halk"], ["isciler", "İşçiler"]], _divan_tab, func(id: String):
		_divan_tab = id
		_rebuild()))
	if _divan_tab == "isciler":
		for res in GameState.city_sites():
			_worker_row(res)
		body.add_child(_label("Ocakta çalışan işçi vergi ödemez ama kaynak üretir.", 17, C_MUTED))
		return
	# The city at a glance: big picture tiles, one number each.
	var grid := GridContainer.new()
	grid.name = "Tiles"
	grid.columns = 2 if is_page() else 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)
	var tiles := [
		["nufus", "Nüfus", UiTheme.resource_icon("nufus")], ["memnuniyet", "Memnuniyet", UiTheme.icon("memnuniyet")],
		["buyume", "Nüfus artışı", UiTheme.icon("artis")], ["vergi", "Vergi geliri", UiTheme.resource_icon("akce")],
		["kahve", "Kahve ikramı", UiTheme.resource_icon("kahve")], ["yolsuzluk", "Yolsuzluk", UiTheme.icon("yolsuzluk")],
		["hamle", "Hamle · Divan 4 sv.de +1", UiTheme.icon("seferler")],
	]
	for entry in tiles:
		var tile := _info_tile(entry[0], entry[1], entry[2], is_page())
		grid.add_child(tile)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL

## Picture tabs (Tab_<id>): the open one is red, a tap rebuilds the page.
func _tab_row(pairs: Array, current: String, pick: Callable) -> HBoxContainer:
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 10)
	for pair in pairs:
		var b := _button(pair[1], pair[0] == current)
		b.name = "Tab_" + pair[0]
		b.custom_minimum_size = Vector2(190, 58)
		var id: String = pair[0]
		b.pressed.connect(func(): pick.call(id))
		tabs.add_child(b)
	return tabs

## A tile with a picture, a small caption and a live value (Stat_<key>).
func _info_tile(key: String, caption: String, tex: Texture2D, big := false) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.name = "Tile_" + key
	tile.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	tile.add_child(h)
	var pic := TextureRect.new()
	pic.texture = tex
	var tall := _tall()
	pic.custom_minimum_size = Vector2(46, 46) if tall else (Vector2(64, 64) if big else Vector2(42, 42))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var word := _label(caption, 18 if big else 16, C_MUTED)
	if tall:
		word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(word)
	var value := UiTheme.label("", 24 if tall else (30 if big else 22), Color("fff3df"), UiTheme.title_font() if big else UiTheme.bold_font())
	value.name = "Stat_" + key
	UiTheme.outline(value, 4)
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.custom_minimum_size = Vector2(110 if tall else 130, 0)
	v.add_child(value)
	_live_labels[key] = value
	return tile

# --- Medrese ----------------------------------------------------------------

var _study := ""
var _study_page := 0
const PAGE_COUNT := 4
var _scholars := false
var _recruit := ""

func open_medrese() -> void:
	_study = ""
	_study_page = 0
	_scholars = false
	scroll.scroll_vertical = 0
	Audio.play("study", -5)
	_mode = "medrese"
	_rebuild()
	show()

func _fill_medrese() -> void:
	title_label.text = "Medrese · Araştırma"
	# One line on top: the ilim, what an experiment gives and its button; then the scholars.
	var exp_row := HBoxContainer.new()
	exp_row.add_theme_constant_override("separation", 14)
	body.add_child(exp_row)
	exp_row.add_child(_thumb(_art(9, "kure"), 48))
	var points := UiTheme.label("", 26, Color("f3d58a"), UiTheme.title_font())
	UiTheme.outline(points, 5)
	_live_labels["points"] = points
	exp_row.add_child(points)
	var tutors := _button("Âlimler" if not _scholars else "Araştırma", _scholars)
	tutors.name = "Scholars"
	tutors.custom_minimum_size.y = 54
	tutors.pressed.connect(func():
		_scholars = not _scholars
		scroll.scroll_vertical = 0
		_rebuild())
	var exp_info := _label("", 15, C_MUTED)
	exp_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	exp_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	exp_info.visible = _scholars
	points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_row.add_child(tutors)
	_live_labels["experiment_info"] = exp_info
	var exp_btn := _button("Tecrübe yap", false)
	exp_btn.name = "Experiment"
	exp_btn.custom_minimum_size = Vector2(200, 54)
	exp_btn.pressed.connect(func():
		var gain := GameState.experiment_gain()
		if GameState.run_experiment():
			notice.emit("Tecrübe başarılı: +%d ilim" % gain, false)
		else:
			notice.emit("Yeterli çini yok", true))
	if _scholars:
		_worker_row("ilim")
		var experiment := _band("ExperimentBand")
		experiment.add_child(_thumb(UiTheme.resource_icon("cini"), 52))
		experiment.add_child(exp_info)
		experiment.add_child(exp_btn)
	else:
		exp_info.hide()
		exp_btn.hide()
		exp_row.add_child(exp_info)
		exp_row.add_child(exp_btn)
	_live_labels["experiment"] = exp_btn
	if _scholars:
		return
	# A new Medrese has no scholars: say so first, or the page looks broken at "0 ilim".
	if int(GameState.workers.get("ilim", 0)) == 0:
		var hint := _band("NoScholars")
		hint.add_child(_thumb(_art(9, "defter"), 48))
		var hl := _label("Medresede âlim yok, ilim birikmiyor. Halktan âlim ata: her âlim saatte ilim üretir.", 19, C_TEXT)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hint.add_child(hl)
		var assign := _button("Âlim ata", true)
		assign.name = "AssignScholars"
		assign.custom_minimum_size = Vector2(180, 52)
		assign.pressed.connect(func():
			_scholars = true
			scroll.scroll_vertical = 0
			_rebuild())
		hint.add_child(assign)
	if _branch == "":
		_branch = GameData.branches[0]["id"]
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	body.add_child(tabs)
	for branch in GameData.branches:
		var list: Array = GameData.research_in_branch(branch["id"])
		var done := list.filter(func(r): return GameState.has_research(r["id"])).size()
		var tab := _button("%s %d/%d" % [branch["name"], done, list.size()], branch["id"] == _branch)
		tab.name = "Branch_" + branch["id"]
		tab.custom_minimum_size = Vector2(190, 54)
		var id: String = branch["id"]
		tab.pressed.connect(func():
			_branch = id
			_study_page = 0
			_study = ""
			scroll.scroll_vertical = 0
			_rebuild())
		tabs.add_child(tab)
	# The branch as a road of big cards: done, open now, then what waits.
	var rows: Array = GameData.research_in_branch(_branch)
	rows.sort_custom(func(a, b):
		var ka := _research_rank(a)
		var kb := _research_rank(b)
		return ka < kb if ka != kb else int(a["cost"]) < int(b["cost"]))
	if rows.is_empty():
		return
	if _tall():
		_research_list(rows)
		return
	if _study == "":
		_study = rows[0].id
	for i in rows.size():
		if rows[i].id == _study:
			_study_page = floori(float(i) / PAGE_COUNT)
			break
	var road := VBoxContainer.new()
	road.name = "Road"
	body.add_child(road)
	var pages := ceili(float(rows.size()) / PAGE_COUNT)
	_study_page = clampi(_study_page, 0, pages - 1)
	var navigation := HBoxContainer.new()
	navigation.alignment = BoxContainer.ALIGNMENT_CENTER
	navigation.add_theme_constant_override("separation", 14)
	body.add_child(navigation)
	for step in [-1, 1]:
		var direction: int = step
		var button := _button("Önceki" if direction < 0 else "Sonraki", false)
		button.name = "StudyBack" if direction < 0 else "StudyNext"
		button.custom_minimum_size = Vector2(170, 54)
		button.disabled = _study_page + direction < 0 or _study_page + direction >= pages
		button.pressed.connect(func():
			_study_page += direction
			_study = rows[_study_page * PAGE_COUNT].id
			scroll.scroll_vertical = 0
			_rebuild())
		if direction == 1:
			navigation.add_child(_label("%d / %d" % [_study_page + 1, pages], 19, UiTheme.C_ACCENT))
		navigation.add_child(button)
	var choices := GridContainer.new()
	choices.columns = 2
	choices.name = "Catalogue"
	choices.add_theme_constant_override("h_separation", 8)
	choices.add_theme_constant_override("v_separation", 8)
	body.add_child(choices)
	for r in rows.slice(_study_page * PAGE_COUNT, (_study_page + 1) * PAGE_COUNT):
		var id: String = r.id
		var entry := _research_card(r)
		entry.visible = id == _study
		road.add_child(entry)
		var pick := _button(r.name, id == _study)
		pick.name = "Study_" + id
		pick.clip_text = true
		pick.custom_minimum_size = Vector2(275, 52)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.add_theme_font_size_override("font_size", 20)
		pick.tooltip_text = r.name
		pick.pressed.connect(func():
			_study = id
			scroll.scroll_vertical = 0
			_rebuild())
		choices.add_child(pick)

func _band(id: String) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.name = id
	panel.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	body.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	return row

func _research_rank(r: Dictionary) -> int:
	match GameState.check_research(r["id"]):
		GameState.Research.OK, GameState.Research.NOT_ENOUGH:
			return 0
		GameState.Research.DONE:
			return 2
	return 1

func _research_picture(r: Dictionary) -> Texture2D:
	match r.id:
		"kutuphane", "sahaflar", "matbaa", "hat_sanati":
			return preload("res://assets/ui/divan/kitap.webp")
		"rasathane", "muvakkithane", "pusula":
			return preload("res://assets/ui/divan/usturlap.webp")
		"makara", "mekanik":
			return preload("res://assets/ui/divan/makara.webp")
		"olcu_tarti", "kantar_usulu":
			return _art(8, "terazi")
		"kahve_ticareti", "kahve_kulturu":
			return UiTheme.resource_icon("kahve")
		"sahi_topu", "barut", "tophane_i_amire":
			return _art(10, "bombard")
	return UiTheme.icon(r.branch)

var _known_open := false

## Upright: one list to scroll with the thumb; what can be studied now on top,
## each with its own button, then what waits, then what is done.
func _research_list(rows: Array) -> void:
	var heads := ["Şimdi araştırılabilir", "Sırada bekleyen", "Tamamlanan"]
	var at := -1
	if GameState.realm.branch_done(_branch):
		body.add_child(UiTheme.label("Sonu olmayan ilim", 24, UiTheme.C_ACCENT, UiTheme.title_font()))
		state.mastery_row(body, _branch)
	for r in rows:
		var rank := _research_rank(r)
		if rank == 2 and at != 2:
			# What is known stands behind one line.
			at = rank
			var known := rows.filter(func(x): return _research_rank(x) == 2).size()
			var show := _button("Tamamlanan %d ilim  %s" % [known, "▲" if _known_open else "▼"], false)
			show.name = "Known"
			show.pressed.connect(func():
				_known_open = not _known_open
				_rebuild())
			body.add_child(show)
			if not _known_open:
				return
		elif rank != at:
			at = rank
			body.add_child(UiTheme.label(heads[rank], 24, UiTheme.C_ACCENT, UiTheme.title_font()))
		var id: String = r.id
		var text := str(r.get("text", "")).replace(";", ".")
		var btn: Button = null
		var price: Control = null
		if rank == 0:
			btn = _button("Araştır", true)
			btn.pressed.connect(func():
				if GameState.do_research(id) == GameState.Research.OK:
					notice.emit("%s tamamlandı" % r.name, false)
					_rebuild())
			_live_labels["r_" + id] = btn
			price = UiTheme.cost_row({"ilim": int(r.cost)}, 20)
		elif rank == 1:
			var missing: Array = r.get("requires", []).filter(func(q): return not GameState.has_research(q))
			text += "\nÖnce: " + ", ".join(missing.map(func(q): return GameData.research_def(q).get("name", q)))
		var card: PanelContainer = state._row(body, "Research_" + id, _research_picture(r) if rank == 0 else UiTheme.icon("kilit" if rank == 1 else "onay"), r.name, text, btn, price, rank == 0)
		if btn:
			btn.name = "Research"
		if rank == 2:
			card.modulate.a = 0.7

func _research_card(r: Dictionary) -> Control:
	var box := PanelContainer.new()
	box.name = "Research_" + r.id
	box.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	box.add_child(line)
	line.add_child(_thumb(_research_picture(r), 108))
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.alignment = BoxContainer.ALIGNMENT_CENTER
	detail.add_theme_constant_override("separation", 5)
	line.add_child(detail)
	detail.add_child(UiTheme.label(r.name, 25, UiTheme.C_ACCENT, UiTheme.title_font()))
	var desc := _label(str(r.get("text", "")).replace(";", "."), 18, C_TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(desc)
	var missing: Array = r.get("requires", []).filter(func(q): return not GameState.has_research(q))
	if not missing.is_empty():
		var prereq := _label("Gereken  ·  " + ", ".join(missing.map(func(q): return GameData.research_def(q).get("name", q))), 17, C_WARN)
		prereq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(prereq)
	var actions := VBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.custom_minimum_size.x = 216
	line.add_child(actions)
	if not GameState.has_research(r.id):
		var price := UiTheme.cost_row({"ilim":int(r.cost)}, 19)
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		actions.add_child(price)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1
		bar.custom_minimum_size.y = 10
		bar.add_theme_stylebox_override("fill", UiTheme.painted(preload("res://assets/ui/iznik_07/ilerleme_dolu.webp"), [5,3,5,3], [0,0,0,0]))
		actions.add_child(bar)
		_live_labels["rb_" + r.id] = bar
	var btn := _button("Araştır", true)
	btn.name = "Research"
	btn.custom_minimum_size.y = 56
	btn.pressed.connect(func():
		if GameState.do_research(r.id) == GameState.Research.OK:
			notice.emit("%s tamamlandı" % r.name, false)
			actions.get_node("Cost").hide()
			_live_labels["rb_" + r.id].hide()
			for b in _decorated:
				if String(b.name).begins_with("Study_"):
					b.remove_meta("icon_for")
			var tab: Button = body.find_child("Branch_" + _branch, true, false)
			var branch := GameData.research_in_branch(_branch)
			var done := branch.filter(func(item): return GameState.has_research(item.id)).size()
			tab.text = "%s %d/%d" % [tab.text.get_slice(" ", 0), done, branch.size()]
			_refresh_live())
	actions.add_child(btn)
	_live_labels["r_" + r.id] = btn
	return box

# --- Island site -----------------------------------------------------------

func open_site(res: String) -> void:
	_mode = "site"
	_site = res
	_rebuild()
	show()

func _fill_site() -> void:
	title_label.text = "%s · Seviye %d" % [GameData.site_name(_site), GameState.site_level(_site)]
	_worker_row(_site)
	body.add_child(HSeparator.new())
	var need_label := _label("", 20, C_TEXT)
	_live_labels["need"] = need_label
	body.add_child(need_label)
	var bar := ProgressBar.new()
	bar.name = "SiteProgress"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 22)
	bar.add_theme_stylebox_override("background", _box(Color("0b1629"), Color("3d557d"), 1, 5))
	bar.add_theme_stylebox_override("fill", _box(Color("d9a54f"), Color("d9a54f"), 0, 5))
	_live_labels["bar"] = bar
	body.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	for amount_value in [100, 500, 2000]:
		var b := _button("+%s kereste" % GameState.format_amount(amount_value), true)
		b.name = "Donate%d" % amount_value
		b.custom_minimum_size = Vector2(0, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			var given := GameState.donate(_site, amount_value)
			if given > 0:
				notice.emit("%s kereste bağışlandı" % GameState.format_amount(given), false))
		row.add_child(b)
		_live_labels["donate%d" % amount_value] = b
	body.add_child(_label("Adadaki herkes bağış yapar; ocak büyüdükçe daha çok işçi çalışır.", 16, C_MUTED))

func _worker_row(res: String) -> void:
	var box := PanelContainer.new()
	box.name = "WorkerRow_" + res
	box.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	body.add_child(box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	box.add_child(h)
	var pic := TextureRect.new()
	pic.texture = UiTheme.icon("ilim") if res == "ilim" else (UiTheme.icon("destek") if res == "imam" else UiTheme.resource_icon(res))
	pic.custom_minimum_size = Vector2(58, 58)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	var title := _label("", 20, C_TEXT)
	v.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var minus := _round_step("Minus_" + res, "−")
	row.add_child(minus)
	var slider := HSlider.new()
	slider.name = "Workers_" + res
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 48)
	slider.step = 1
	slider.value_changed.connect(func(val: float):
		if int(val) != int(GameState.workers[res]):
			GameState.set_workers(res, int(val)))
	row.add_child(slider)
	var plus := _round_step("Plus_" + res, "+")
	row.add_child(plus)
	minus.pressed.connect(func(): GameState.set_workers(res, int(GameState.workers[res]) - 1))
	plus.pressed.connect(func(): GameState.set_workers(res, int(GameState.workers[res]) + 1))
	_worker_rows[res] = {"title": title, "slider": slider}

## A round enamel step button (+ / −) for the worker sliders.
func _round_step(node_name: String, sign: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = sign
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(60, 60)
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, UiTheme.frame("medallion_teal", true))
	b.add_theme_font_override("font", UiTheme.bold_font())
	b.add_theme_font_size_override("font_size", 34)
	UiTheme.outline(b, 6)
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func(): b.scale = Vector2.ONE * 0.9)
	b.button_up.connect(func(): b.scale = Vector2.ONE)
	return b

# --- Sea: İskele, transport, colony, missions, cities ---------------------

func open_iskele() -> void:
	_open("iskele")

func open_market() -> void:
	_open("market")

func open_missions() -> void:
	_open("missions")

func open_cities() -> void:
	_open("cities")

func open_transport(to_index: int) -> void:
	_target = to_index
	_gift = {}
	_cargo.clear()
	_open("transport")

## The loading page of open_transport, for a gift to a governor.
func open_gift(island_id: String, spot: String) -> void:
	_target = -1
	_gift = {"island": island_id, "spot": spot}
	_cargo.clear()
	_open("transport")

func open_colony(island_id: String, spot: String) -> void:
	_colony = {"island": island_id, "spot": spot, "name": GameState.settle.default_name(island_id)}
	_cargo.clear()
	_upright.settle.fresh()
	_open("colony")

## Islands with room for a new sancak.
func open_places() -> void:
	_open("places")

func _open(mode: String) -> void:
	if not visible:
		Audio.play("open")
	_mode = mode
	_rebuild()
	show()

func _fill_iskele() -> void:
	title_label.text = "İskele · Şaykalar"
	var info := _label("", 22, C_TEXT)
	_live_labels["fleet"] = info
	body.add_child(info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var buy := _button("", true)
	buy.name = "BuyShip"
	buy.custom_minimum_size = Vector2(320, 64)
	buy.pressed.connect(func():
		if GameState.buy_ship():
			notice.emit("Yeni şayka limanda", false))
	row.add_child(buy)
	_live_labels["buy"] = buy
	var go := _button("Seferler", false)
	go.custom_minimum_size = Vector2(180, 64)
	go.pressed.connect(open_missions)
	row.add_child(go)
	body.add_child(_label("Her şayka %d birim yük taşır. Yeni şehir kurmak ve kaynak göndermek için gemi gerekir." % GameState.ship_capacity(), UiTheme.SIZE_SMALL, C_MUTED))

static func _art(pack: int, id: String) -> Texture2D:
	return load("res://assets/ui/iznik_%02d/%s.webp" % [pack, id])

func _fill_market() -> void:
	title_label.text = "Bedesten · Tüccar"
	var limit := _label("", 21, C_MUTED)
	_live_labels["limit"] = limit
	var header := HBoxContainer.new()
	header.add_child(_thumb(_art(8, "terazi"), 50))
	header.add_child(limit)
	body.add_child(header)
	if GameState.building_level("bedesten") < 1:
		_empty_state(_art(8, "terazi").resource_path, "Şehrinde Bedesten yok",
			"Tüccarla alım satım Bedesten'le açılır; her seviyesi tek alışverişte %s birim daha alıp satmanı sağlar. Boş bir arsaya Bedesten kur." % GameState.format_amount(int(GameData.econ("market", {}).get("units_per_level", 250))),
			[["Şehre dön", func(): close()]])
	for res in ["kereste", "mermer", "kahve", "cini", "guherchile"]:
		var row := HBoxContainer.new()
		row.name = "Trade_" + res
		row.add_child(_thumb(UiTheme.resource_icon(res), 44))
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		var name_label := UiTheme.label(GameData.resource_name(res), 22, C_TEXT, UiTheme.bold_font())
		name_label.custom_minimum_size = Vector2(150, 0)
		row.add_child(name_label)
		var price := _label("", UiTheme.SIZE_SMALL, C_MUTED)
		price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(price)
		_live_labels["price_" + res] = price
		for spec in [["Al 100", 100], ["Sat 100", -100]]:
			var b := _button(spec[0], spec[1] > 0)
			b.name = ("Buy" if spec[1] > 0 else "Sell")
			b.custom_minimum_size = Vector2(130, 56)
			var units: int = spec[1]
			b.pressed.connect(func():
				if GameState.trade(res, units):
					notice.emit("%s %d %s" % ["Alındı:" if units > 0 else "Satıldı:", absi(units), GameData.resource_name(res).to_lower()], false)
				else:
					notice.emit("Bu alışveriş yapılamıyor", true))
			row.add_child(b)
			_live_labels["%s_%s" % [b.name, res]] = b

func _fill_transport() -> void:
	var town: String = GameState.neighbor_at(_gift["island"], _gift["spot"]).get("city", "") if not _gift.is_empty() else GameState.cities[_target]["name"]
	title_label.text = ("Kaynak gönder · %s" if _gift.is_empty() else "Hediye gönder · %s") % town
	if not _gift.is_empty():
		body.add_child(_label("Vali sana kinli. Gönderdiğin mallar kinini kısaltır; kin bitince seninle yine anlaşma yapar.", 18, C_MUTED))
	var info := _label("", 21, C_MUTED)
	_live_labels["voyage"] = info
	body.add_child(info)
	for res in GameData.econ("resources", []):
		if res == "akce":
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		var l := UiTheme.label("", 21, C_TEXT)
		l.custom_minimum_size = Vector2(230, 0)
		if _tall():
			row.add_child(_thumb(UiTheme.resource_icon(res), 48))
			l.custom_minimum_size.x = 170
		row.add_child(l)
		var slider := HSlider.new()
		slider.name = "Cargo_" + res
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.custom_minimum_size = Vector2(0, 48)
		slider.step = 50
		slider.max_value = maxi(GameState.amount(res), 0)
		slider.value_changed.connect(func(v: float):
			_cargo[res] = int(v))
		row.add_child(slider)
		_live_labels["cargo_" + res] = l
	var send := _button("Gönder", true)
	send.name = "Send"
	send.custom_minimum_size = Vector2(220, 64)
	send.pressed.connect(func():
		var cargo := _cargo.duplicate()
		for k in cargo.keys():
			if int(cargo[k]) <= 0:
				cargo.erase(k)
		var result := GameState.send_transport(_target, cargo) if _gift.is_empty() else GameState.send_gift(_gift["island"], _gift["spot"], cargo)
		if result == GameState.Mission.OK:
			notice.emit("Şayka yola çıktı", false)
			close()
		else:
			notice.emit(mission_text(result), true))
	body.add_child(send)
	_live_labels["send"] = send

var _claiming := false

func _found_colony() -> void:
	var city_id := ""
	var online := get_node_or_null("/root/Online")
	if online and online.is_online() and GameState.check_colony(_colony["island"], _colony["spot"], _upright.settle._load()) == GameState.Mission.OK:
		# Online the spot must be ours on the server before settlers sail.
		if _claiming:
			return
		_claiming = true
		city_id = GameState.reserve_city_id()
		var claimed: bool = await online.claim_spot(_colony["island"], _colony["spot"], city_id, _colony["name"])
		_claiming = false
		if not claimed:
			notice.emit("Bu yeri başka bir oyuncu aldı", true)
			online.fetch_island(_colony["island"], true)
			close()
			return
	var result := GameState.found_colony(_colony["island"], _colony["spot"], city_id, _upright.settle._load(), _colony["name"])
	if city_id != "":
		online.claim_done()
	if result == GameState.Mission.OK:
		notice.emit("Yerleşimciler yola çıktı", false)
		close()
	else:
		notice.emit(mission_text(result), true)

func _fill_missions() -> void:
	title_label.text = "Seferler · Hamle %d / %d" % [GameState.actions_free(), GameState.action_points()]
	var unread := GameState.unread_reports()
	var to_reports := _button("Savaş raporları" + (" (%d yeni)" % unread if unread > 0 else ""), false)
	to_reports.name = "Reports"
	to_reports.custom_minimum_size = Vector2(300, 52)
	to_reports.pressed.connect(open_reports)
	body.add_child(to_reports)
	var standing := _button("Düzenli seferler", false)
	standing.name = "Routes"
	standing.custom_minimum_size = Vector2(300, 52)
	standing.pressed.connect(func(): state.open("routes"))
	body.add_child(standing)
	if GameState.campaign.open():
		var war := _button("Fetih seferi", true)
		war.name = "Conquest"
		war.custom_minimum_size = Vector2(300, 60)
		war.pressed.connect(open_conquest)
		body.add_child(war)
	if GameState.missions.is_empty():
		_empty_state("res://assets/ui/iznik_08/rota.webp", "Denizde gemin yok",
			"Boştaki şayka: %d · Hamle: %d / %d. Adada bir komşuya dokun: yağma, hafiye, diplomasi ya da sancak kurmak için sefer buradan izlenir." % [
				GameState.ships_free(), GameState.actions_free(), GameState.action_points()],
			[["Adaya git", func(): view_wanted.emit("island"); close()], ["İskele", func(): open_iskele()]])
		return
	for m in GameState.missions:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var isl := GameData.island_data(m["island"])
		var what: String = {"transport": "Kaynak taşıma", "colonize": "Sancak kurma", "raid": "Yağma", "occupy": "İşgal", "blockade": "Abluka", "spy": "Hafiye", "recall": "Hafiye dönüşü", "deploy": "Konuşlandırma", "gift": "Hediye", "support": "Destek", "fort": "Hisar seferi", "swap": "Takas"}.get(m["kind"], "Sefer")
		var text := "%s · %s · %d şayka" % [what, isl.get("name", ""), m["ships"]]
		var color := C_TEXT
		var target_name: String = GameState.neighbor_at(m["island"], m["spot"]).get("city", isl.get("name", ""))
		row.add_child(_thumb(UiTheme.icon({"transport": "git", "colonize": "sancak", "raid": "saldir", "occupy": "saldir", "blockade": "gemi",
			"spy": "hafiye", "recall": "hafiye", "deploy": "piyade", "gift": "odul", "support": "destek", "swap": "anlasma", "attack_in": "saldir", "fort": "saldir"}.get(m["kind"], "seferler")), 44))
		var action: Button = null
		if m["phase"] == "siege":
			var b: Dictionary = m["battle"]
			var morale: Array = b["morale"]
			text = "Kuşatma · %s · tur %d / %d · moral %d–%d" % [target_name, b["rounds"].size(), int(GameData.battle_rule("max_rounds", 12)), roundi(morale[0]), roundi(morale[1])]
			if m.get("akin", false):
				text = "Akın · %s · %s" % [target_name, "ordun seni bekliyor" if GameState.akin_waits(m["id"]) else "savaş saatini bekliyor"]
			color = UiTheme.C_ACCENT
			action = _button("Geri çekil", false)
			action.name = "Retreat"
			var id: String = m["id"]
			action.pressed.connect(func():
				if GameState.retreat_battle(id):
					notice.emit("Ordu geri çekiliyor", false))
		elif m["phase"] == "sea" and m["kind"] != "attack_in":
			text = "Deniz cengi · %s · donanman seni bekliyor" % target_name
			color = UiTheme.C_ACCENT
		elif m["phase"] == "station":
			text = "%s · %s · %s" % [what, target_name, GameState.Battle.count(m["units"] if m["kind"] != "blockade" else m["fleet"])]
			text += " asker" if m["kind"] != "blockade" else " gemi"
			var rule := _button("Yönet" if m["kind"] != "support" else "Müttefik", true)
			rule.name = "Govern"
			var mission: String = m["id"]
			var friend: String = GameState.neighbor_at(m["island"], m["spot"]).get("owner", "") if m["kind"] == "support" else ""
			rule.pressed.connect(func(): open_governor(mission) if friend == "" else open_ally(friend))
			row.set_meta("govern", rule)
			color = UiTheme.C_ACCENT
			action = _button("Geri çağır", false)
			action.name = "Recall"
			var id: String = m["id"]
			action.pressed.connect(func():
				if not action.has_meta("sure"):
					action.set_meta("sure", true)
					action.text = "Emin misin?"
				elif GameState.recall_station(id):
					notice.emit("Birlikler eve dönüyor", false))
		elif m["kind"] in ["spy", "recall"]:
			text = "%s · %s" % [what, isl.get("name", "")]
		elif m["kind"] == "attack_in":
			var c := GameState.city_index(m["to"])
			var sea: bool = m.get("goal", "") == "blockade"
			text = "%s · %s → %s · %d %s" % [{"occupy": "İşgale geliyorlar", "blockade": "Ablukaya geliyorlar"}.get(m.get("goal", ""), "Düşman saldırısı"), m.get("owner", ""),
				GameState.cities[c]["name"] if c >= 0 else "", GameState.Battle.count(m["fleet"] if sea else m["units"]), "gemi" if sea else "asker"]
			if m["phase"] == "sea":
				text = "Düşman donanması liman ağzında · %s → %s · %d gemi" % [m.get("owner", ""), GameState.cities[c]["name"] if c >= 0 else "", GameState.Battle.count(m["fleet"])]
			if m["phase"] == "gate":
				text = "Düşman kapıda · %s → %s · %d asker" % [m.get("owner", ""), GameState.cities[c]["name"] if c >= 0 else "", GameState.Battle.count(m["units"])]
			color = C_WARN
		var l := UiTheme.label(text, 21, color, UiTheme.bold_font())
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var t := _label("", 21, UiTheme.C_ACCENT)
		row.add_child(t)
		_live_labels["mission_" + m["id"]] = t
		if action:
			action.custom_minimum_size = Vector2(170, 56)
			if row.has_meta("govern"):
				var two := VBoxContainer.new()
				two.add_theme_constant_override("separation", 6)
				two.add_child(row.get_meta("govern"))
				two.add_child(action)
				row.add_child(two)
			else:
				row.add_child(action)
		if GameState.akin_waits(m["id"]):
			var lead := _button({"gate": "Savunmayı yönet", "sea": "Donanmayı yönet"}.get(m["phase"], "Akını yönet"), true)
			lead.name = "Lead"
			lead.custom_minimum_size.y = 62
			lead.pressed.connect(func(): akin_wanted.emit(m["id"]))
			body.add_child(lead)
		if m["phase"] == "siege" and not m["battle"]["rounds"].is_empty():
			var see := _button("Savaşı izle", true)
			see.name = "Watch"
			see.custom_minimum_size.y = 62
			see.pressed.connect(watch_siege.bind(m["id"]))
			body.add_child(see)

func _fill_cities() -> void:
	title_label.text = "Şehirlerim (%d / %d)" % [GameState.cities.size(), GameState.max_cities()]
	for i in range(GameState.cities.size()):
		var c: Dictionary = GameState.cities[i]
		var row := HBoxContainer.new()
		row.name = "City_%d" % i
		row.add_child(_thumb(_art(8, "rota"), 44))
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(UiTheme.label(c["name"] + ("  (başkent)" if i == 0 else ""), 23, C_TEXT, UiTheme.bold_font()))
		info.add_child(_label("%s · %s nüfus" % [GameData.island_data(c["island"]).get("name", ""), GameState.format_amount(floori(c["population"]))], UiTheme.SIZE_SMALL, C_MUTED))
		if i != GameState.current:
			var send := _button("Asker gönder", false)
			send.name = "Deploy"
			send.custom_minimum_size = Vector2(190, 60)
			var to := i
			send.pressed.connect(func(): open_deploy(to))
			row.add_child(send)
		var go := _button("Burada" if i == GameState.current else "Geç", i != GameState.current)
		go.name = "Go"
		go.disabled = i == GameState.current
		go.custom_minimum_size = Vector2(150, 60)
		var index := i
		go.pressed.connect(func():
			GameState.switch_city(index)
			close())
		row.add_child(go)
	_upright.vali.list(body)
	var fresh := _button("Yeni sancak kur", true)
	fresh.name = "NewCity"
	fresh.custom_minimum_size = Vector2(420, 64)
	fresh.pressed.connect(open_places)
	body.add_child(fresh)
	var overview := _button("Genel bakış: kaynaklar, binalar, ordu", false)
	overview.name = "Overview"
	overview.custom_minimum_size = Vector2(420, 56)
	overview.pressed.connect(func(): open_empire("resources"))
	body.add_child(overview)
	var rename_row := HBoxContainer.new()
	rename_row.add_theme_constant_override("separation", 12)
	body.add_child(rename_row)
	var field := LineEdit.new()
	field.name = "NameField"
	field.text = GameState.city.get("name", "")
	field.max_length = GameState.NAME_MAX
	field.placeholder_text = "Şehrin adı"
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size = Vector2(0, 56)
	field.add_theme_font_size_override("font_size", 22)
	rename_row.add_child(field)
	var save := _button("Adını değiştir", false)
	save.name = "Rename"
	save.custom_minimum_size = Vector2(220, 56)
	save.pressed.connect(func():
		if GameState.rename_city(GameState.current, field.text):
			notice.emit("Şehrin yeni adı: %s" % GameState.city["name"], false)
			_rebuild()
		else:
			notice.emit("Ad %d ile %d harf arasında olmalı ve başka şehrinle aynı olmamalı" % [GameState.NAME_MIN, GameState.NAME_MAX], true))
	rename_row.add_child(save)
	if not GameState.is_capital():
		_upright.settle.seat_button(body)
		var at := GameState.current
		var town: String = GameState.city["name"]
		var leave: Button = state._sure("Abandon", "%s şehrini terk et" % town, func():
			var why: String = GameState.realm.abandon(at)
			notice.emit(why if why != "" else "%s terk edildi" % town, why != "")
			if why == "":
				close())
		leave.custom_minimum_size = Vector2(300, 56)
		body.add_child(leave)
		if state._armed == "Abandon":
			body.add_child(_label("Binaları, malları ve askerleriyle birlikte gider; geri alınamaz.", UiTheme.SIZE_SMALL, C_WARN))

func _fill_deploy() -> void:
	var to: Dictionary = GameState.cities[_raid["to"]]
	title_label.text = "Konuşlandır · %s" % to["name"]
	body.add_child(_label("%s → %s. Askerler oranın garnizonuna katılır, savaş gemileri limanına demirler." % [
		GameState.city["name"], to["name"]], 19, C_MUTED))
	if not _fill_unit_sliders():
		body.add_child(_label("Bu şehirde gönderilecek asker ya da savaş gemisi yok.", 21, C_WARN))
		return
	var summary := _label("", 21, C_MUTED)
	_live_labels["raid_summary"] = summary
	body.add_child(summary)
	var go := _button("Yola çıkar", true)
	go.name = "DeployGo"
	go.custom_minimum_size = Vector2(240, 64)
	go.pressed.connect(func():
		var result := GameState.send_deploy(_raid["to"], _raid_army("land"), _raid_army("sea"))
		if result == GameState.Mission.OK:
			notice.emit("Birlikler yola çıktı", false)
			close()
		else:
			notice.emit("Gönderilecek birlik seç" if result == GameState.Mission.NO_TROOPS else mission_text(result), true))
	body.add_child(go)
	_live_labels["raid"] = go

func _refresh_sea() -> void:
	match _mode:
		"iskele":
			if _live_labels.has("fleet"):
				_live_labels["fleet"].text = "Şayka: %d  ·  limanda %d  ·  denizde %d" % [GameState.ships, GameState.ships_free(), GameState.ships_away()]
				_live_labels["buy"].text = "Şayka al · %s akçe" % GameState.format_amount(GameState.ship_price())
				_live_labels["buy"].disabled = not GameState.can_buy_ship()
		"market":
			if _live_labels.has("limit"):
				_live_labels["limit"].text = ("Tek alışverişte en çok %s birim · Akçe: %s" % [
					GameState.format_amount(GameState.market_limit()), GameState.format_amount(GameState.amount("akce"))]) \
					if GameState.market_limit() > 0 else "Bedesten kurulunca alım satım açılır · Akçe: %s" % GameState.format_amount(GameState.amount("akce"))
				for res in ["kereste", "mermer", "kahve", "cini", "guherchile"]:
					_live_labels["price_" + res].text = "100 adet · Al %d / Sat %d akçe · Stok %s" % [
						GameState.trade_price(res, 100), GameState.trade_price(res, -100), GameState.format_amount(GameState.amount(res))]
					_live_labels["Buy_" + res].disabled = GameState.market_limit() < 100 or GameState.amount("akce") < GameState.trade_price(res, 100)
					_live_labels["Sell_" + res].disabled = GameState.market_limit() < 100 or GameState.amount(res) < 100
		"transport":
			if _live_labels.has("voyage"):
				var to_island: String = GameState.cities[_target]["island"] if _gift.is_empty() else _gift["island"]
				var need := GameState.ships_for(_cargo)
				_live_labels["voyage"].text = "Yükleme %s  ·  yolculuk %s  ·  gereken şayka %d / boşta %d" % [
					GameState.format_duration(GameState.loading_seconds(_cargo)), GameState.format_duration(GameState.travel_seconds(GameState.city["island"], to_island)), need, GameState.ships_free()]
				if not _gift.is_empty():
					var owner: String = GameState.neighbor_at(_gift["island"], _gift["spot"]).get("owner", "")
					_live_labels["voyage"].text += "\nKin %s sürecek  ·  bu yük %s siler" % [GameState.format_span(GameState.grudge_left(owner)),
						GameState.format_span(GameState.gift_worth(_gift["island"], _gift["spot"], _cargo))]
				for res in GameData.econ("resources", []):
					if _live_labels.has("cargo_" + res):
						_live_labels["cargo_" + res].text = "%s: %s" % [GameData.resource_name(res), GameState.format_amount(int(_cargo.get(res, 0)))]
				_live_labels["send"].disabled = need == 0 or need > GameState.ships_free()
		"missions":
			for m in GameState.missions:
				var key: String = "mission_" + m["id"]
				if _live_labels.has(key):
					match m["phase"]:
						"siege":
							_live_labels[key].text = ("Bekliyor " if m.get("akin", false) else "Sonraki tur ") + GameState.format_duration(maxi(0, ceili(float(m["next_round"]) - GameState.now())))
						"sea":
							_live_labels[key].text = "Bekliyor " + GameState.format_duration(maxi(0, ceili(float(m["next_round"]) - GameState.now())))
						"gate":
							_live_labels[key].text = "Hücuma " + GameState.format_duration(maxi(0, ceili(float(m["next_round"]) - GameState.now())))
						"station":
							_live_labels[key].text = "Nöbette" if m["kind"] == "support" else ("Haraç %s" if m["kind"] == "occupy" else "Gümrük %s") % GameState.format_amount(GameState.tribute_of(m))
						_:
							var out: bool = m["phase"] == "out"
							var left := maxi(0, ceili(float(m["arrive"] if out else m["back"]) - GameState.now()))
							_live_labels[key].text = ("Varış " if out else "Dönüş ") + GameState.format_duration(left)

static func mission_text(result: int) -> String:
	return {
		GameState.Mission.NO_SHIPS: "Boşta şayka yok. İskele'den şayka al.",
		GameState.Mission.NOT_ENOUGH: "Kaynak yetmiyor",
		GameState.Mission.NO_CARGO: "Gönderilecek yük seç",
		GameState.Mission.BAD_TARGET: "Bu hedefe gidilemez",
		GameState.Mission.SPOT_TAKEN: "Bu yer dolu",
		GameState.Mission.NO_PALACE: "Önce başkentte Payitaht Sarayı kur",
		GameState.Mission.MAX_CITIES: "Başkent dışında en çok %d sancak kurulur" % GameState.settle.most_colonies() if GameState.settle.next_palace() == 0 else "Bu sancak için Payitaht Sarayı %d. seviye olmalı" % GameState.settle.next_palace(),
		GameState.Mission.NO_POPULATION: "Yeterli işsiz halk yok (%d kişi gerekir)" % GameState.settle.people(),
		GameState.Mission.TOO_MUCH: "Yeni şehrin ambarı bu kadar mal almaz",
		GameState.Mission.NO_TROOPS: "Savaşacak asker seç",
		GameState.Mission.NO_ACTIONS: "Hamle kalmadı: bir seferin dönmesini bekle ya da Divan'ı yükselt",
		GameState.Mission.OCCUPIED: "Şehir işgal altında: asker kapılardan çıkamaz",
		GameState.Mission.PORT_SHUT: "Liman ablukada: gemi girip çıkamaz",
		GameState.Mission.MOVING: "Şehir göçe hazırlanıyor: kimse yola çıkamaz",
		GameState.Mission.SETTLING: "Şehir yeni göç etti: %s savaşa çıkamaz" % GameState.format_span(GameState.goc.calm_left()),
		GameState.Mission.RESERVED: "Bu ada başka bir ittifakın yurdu, boş yerler üyelerinin",
	}.get(result, "Yapılamıyor")

# --- Army: Kışla, Tersane, raids, reports ----------------------------------

func open_army(building_id: String) -> void:
	_army_building = building_id
	_recruit = ""
	scroll.scroll_vertical = 0
	Audio.play("muster", -5)
	_train_counts.clear()
	_open("army")

func open_deploy(to_index: int) -> void:
	_raid = {"to": to_index}
	_raid_counts.clear()
	_open("deploy")

## kind: "raid", "occupy" or "blockade"; the page shows what that order needs.
func open_raid(island_id: String, spot: String, kind := "raid") -> void:
	_raid = {"island": island_id, "spot": spot, "kind": kind}
	_raid_counts.clear()
	_open("raid")

func open_reports() -> void:
	_clear_armed = false
	_report_filter = "all"
	_open("reports")

func open_report(report_id: String) -> void:
	_report_id = report_id
	GameState.mark_report_read(report_id)
	_open("report")

func _fill_army() -> void:
	var b := _army_building
	title_label.text = "%s · Seviye %d" % [GameData.building_name(b), GameState.building_level(b)]
	var summary := _band("Summary")
	for pair in [["army_info", "memnuniyet"], ["army_upkeep", "kaynaklar"], ["army_size", "gemi" if b == "tersane" else "harp"]]:
		summary.add_child(_thumb(UiTheme.icon(pair[1]), 36))
		var stat := _label("", 19, C_TEXT)
		stat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		summary.add_child(stat)
		_live_labels[pair[0]] = stat
	var batch := GameState.training_in(b)
	if not batch.is_empty():
		var row := HBoxContainer.new()
		row.name = "Batch"
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		var l := UiTheme.label("", 21, C_TEXT, UiTheme.bold_font())
		v.add_child(l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 16)
		bar.max_value = 1.0
		bar.add_theme_stylebox_override("background", _box(Color("0b1629"), Color("3d557d"), 1, 5))
		bar.add_theme_stylebox_override("fill", _box(Color("d9a54f"), Color("d9a54f"), 0, 5))
		v.add_child(bar)
		var cancel := _button("İptal", false)
		cancel.name = "CancelTraining"
		cancel.custom_minimum_size = Vector2(120, 56)
		cancel.pressed.connect(func():
			if GameState.cancel_training(b):
				notice.emit("Talim iptal edildi, bedel geri verildi", false))
		row.add_child(cancel)
		_live_labels["batch"] = {"label": l, "bar": bar, "data": batch}
	var ids := GameData.units_of(b)
	if ids.is_empty():
		return
	if not _recruit in ids:
		_recruit = ids[0]
	var choices := HFlowContainer.new()
	choices.name = "Roster"
	choices.add_theme_constant_override("h_separation", 6)
	choices.add_theme_constant_override("v_separation", 6)
	for unit_id in ids:
		var selected: bool = _recruit == unit_id
		var entry := _unit_row(unit_id)
		entry.visible = selected
		body.add_child(entry)
		var pick := Button.new()
		pick.name = "Pick_" + unit_id
		pick.tooltip_text = GameData.unit_name(unit_id)
		pick.custom_minimum_size = Vector2(88, 94)
		pick.focus_mode = Control.FOCUS_NONE
		pick.add_theme_stylebox_override("normal", UiTheme.box(Color("154954") if selected else Color("102238"), Color("ffda83") if selected else Color("846440"), 3 if selected else 1, 12))
		var face := _thumb(unit_picture(unit_id), 70)
		face.position = Vector2(9, 4)
		pick.add_child(face)
		var count := UiTheme.label(str(GameState.unit_count(unit_id)), 16, C_TEXT, UiTheme.bold_font())
		count.add_theme_font_size_override("font_size", 16)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.position = Vector2(0, 67)
		count.size.x = 88
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pick.add_child(count)
		if GameState.unit_available(unit_id) != GameState.Army.OK:
			face.modulate = Color("999999")
			var lock := _thumb(UiTheme.icon("kilit"), 25)
			lock.position = Vector2(60, 3)
			pick.add_child(lock)
		var id: String = unit_id
		pick.pressed.connect(func():
			_recruit = id
			scroll.scroll_vertical = 0
			_rebuild())
		choices.add_child(pick)
	body.add_child(choices)
	if GameState.unit_count(_recruit) > 0:
		body.add_child(UiTheme.label("Terhis", 24, UiTheme.C_ACCENT, UiTheme.title_font()))
		state.discharge(body, false, _recruit)

func _unit_row(unit_id: String) -> Control:
	var u := GameData.unit(unit_id)
	var row := PanelContainer.new()
	row.name = "Unit_" + unit_id
	row.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 10)
	row.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	top.add_child(_thumb(unit_picture(unit_id), 112))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	var heading := UiTheme.label("%s  ·  %s" % [u.name, GameData.role_name(u.role)], 23, UiTheme.C_ACCENT, UiTheme.title_font())
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(heading)
	var stats := HFlowContainer.new()
	stats.add_theme_constant_override("h_separation", 16)
	info.add_child(stats)
	var fields := [["saldir",u.attack,"Saldırı"], ["harp",u.get("armor",0),"Zırh"], ["destek",u.hp,"Can"], ["kaynaklar",u.get("upkeep",0),"Saatlik bakım"]]
	if u.has("wall_damage"):
		fields.append(["topcu",u.wall_damage,"Sur hasarı"])
	if u.kind == "land":
		fields.append(["gemi",u.get("size",1),"Gemide kapladığı yer"])
	for f in fields:
		var chip := HBoxContainer.new()
		chip.tooltip_text = f[2]
		chip.add_child(_thumb(UiTheme.icon(f[0]), 26))
		chip.add_child(_label(str(f[1]), 17, C_TEXT))
		stats.add_child(chip)
	var cost := _label("", 16, C_MUTED)
	cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(cost)
	var btn := _button("Yetiştir", true)
	btn.name = "Train"
	btn.custom_minimum_size = Vector2(160, 60)
	btn.pressed.connect(func():
		var n := int(_train_counts.get(unit_id, 0))
		var result := GameState.train(unit_id, n)
		if result == GameState.Army.OK:
			notice.emit("%d %s talime başladı" % [n, u["name"]], false)
		else:
			notice.emit(army_text(result, unit_id), true))
	top.add_child(btn)
	var available := GameState.unit_available(unit_id)
	var entry := {"cost": cost, "button": btn}
	if available == GameState.Army.OK:
		var controls := HBoxContainer.new()
		controls.add_theme_constant_override("separation", 10)
		v.add_child(controls)
		var minus := _step_button(false)
		minus.custom_minimum_size = Vector2(64, 52)
		controls.add_child(minus)
		var slider := HSlider.new()
		slider.name = "Count"
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.custom_minimum_size = Vector2(0, 44)
		slider.step = 1
		slider.value_changed.connect(func(value: float): _train_counts[unit_id] = int(value))
		slider.hide()
		controls.add_child(slider)
		for amount in [-10, 10, 50]:
			var step := _button("%+d" % amount, false)
			step.custom_minimum_size = Vector2(82, 52)
			var change: int = amount
			step.pressed.connect(func(): slider.value += change)
			controls.add_child(step)
		var total := UiTheme.label("", 22, UiTheme.C_ACCENT, UiTheme.bold_font())
		total.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		controls.add_child(total)
		entry["total"] = total
		var supplies := HFlowContainer.new()
		supplies.add_theme_constant_override("h_separation", 12)
		info.add_child(supplies)
		entry["supplies"] = supplies
		var max_btn := _button("Azami", false)
		max_btn.pressed.connect(func(): slider.value = slider.max_value)
		controls.add_child(max_btn)
		var plus := _step_button(true)
		plus.custom_minimum_size = Vector2(64, 52)
		controls.add_child(plus)
		minus.pressed.connect(func(): slider.value = slider.value - 1)
		plus.pressed.connect(func(): slider.value = slider.value + 1)
		entry["slider"] = slider
	_live_labels["unit_" + unit_id] = entry
	return row

func _fill_raid() -> void:
	var n := GameState.neighbor_at(_raid["island"], _raid["spot"])
	var town := GameState.ai_city(_raid["island"], _raid["spot"])
	var camp: bool = n.get("camp", false)
	var kind: String = _raid["kind"]
	title_label.text = ("Eşkıya baskını · %s" if camp else {"raid": "Yağma seferi · %s", "occupy": "İşgal seferi · %s", "blockade": "Liman ablukası · %s"}[kind]) % n.get("city", "")
	var guard := GameState.Battle.count(town["units"])
	var fleet := GameState.Battle.count(town["fleet"])
	var held := GameState.stationed_at(_raid["island"], _raid["spot"])
	body.add_child(_label("%s · Seviye %d · %s" % ["Eşkıyalar" if camp else n.get("owner", ""), town["level"], GameData.island_data(_raid["island"]).get("name", "")], 21, C_TEXT))
	if camp:
		body.add_child(_label("Eşkıyalar köylerden çaldıklarını burada saklar. Her yenilgiden sonra daha kalabalık ve zengin dönerler; vali olmadığı için öç alan da olmaz.", 16, C_MUTED))
	if not held.is_empty():
		body.add_child(_label("Bu şehir senin %s altında." % ("işgalin" if held["kind"] == "occupy" else "ablukan"), 18, UiTheme.C_ACCENT))
	var intel := GameState.intel(_raid["island"], _raid["spot"])
	if intel.is_empty() and not camp:
		body.add_child(_label("Askeri, suru ve donanması bilinmiyor. Körlemesine gitme; önce hafiye gönder.", 19, C_WARN))
	elif intel.is_empty():
		body.add_child(_label("Tahmin: yaklaşık %d eşkıya, çit seviyesi %d, %s." % [
			round_guess(guard), town["wall"], ("%d savaş gemisi" % fleet) if fleet > 0 else "savaş gemisi yok"], UiTheme.SIZE_SMALL, C_MUTED))
	else:
		var exact := _label("Hafiye raporu: " + _intel_text(intel) + ("" if intel.has("units") else " · asker sayısı bilinmiyor"), UiTheme.SIZE_SMALL, C_TEXT)
		exact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		exact.custom_minimum_size = Vector2(780, 0)
		body.add_child(exact)
	if not camp:
		body.add_child(_label({"raid": "Yağma: kazanırsan ordun şaykaların taşıdığı kadar mal alıp eve döner.",
			"occupy": "İşgal: kazanırsan askerler şehirde kalır, vali öç alamaz ve saatlik haraç toplanır.",
			"blockade": "Abluka: savaş gemilerin limanı kapatır; şehir yavaş toparlanır, öç ordusu çıkamaz, yağmada deniz savaşı olmaz."}[kind], 17, C_TEXT))
	if not camp and GameState.shielded():
		var warn := _label("Dikkat: bir şehre saldırırsan Sultan'ın himayesi kalkar ve sana da saldırılabilir. Geri dönüşü yok.", 19, C_WARN)
		warn.name = "ShieldWarning"
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(warn)
	var have := _fill_unit_sliders(["sea"] if kind == "blockade" else ["land", "sea"])
	if not have:
		body.add_child(_label("Limanda savaş gemisi yok. Tersane'de gemi yap." if kind == "blockade" else "Şehirde asker yok. Kışla'da asker yetiştir.", 21, C_WARN))
		return
	if (GameState.Battle.count(intel["fleet"]) > 0 if intel.has("fleet") else not camp) and held.is_empty() and kind != "blockade":
		body.add_child(_label("%s: önce deniz savaşı olur, kaybedersen asker karaya çıkamaz." % ("Bu şehrin donanması var" if intel.has("fleet") else "Şehrin donanması varsa"), 16, C_MUTED))
	if kind != "blockade":
		body.add_child(_label("Kuşatma turlarla sürer: her %s bir tur. Seferler ekranından istediğin an geri çekilebilirsin." % GameState.format_duration(GameState.round_seconds(_raid["spot"])), 16, C_MUTED))
	var summary := _label("", 21, C_MUTED)
	_live_labels["raid_summary"] = summary
	body.add_child(summary)
	var go := _button({"raid": "Yağmaya çık", "occupy": "İşgale çık", "blockade": "Ablukaya çık"}[kind], true)
	go.name = {"raid": "Raid", "occupy": "Occupy", "blockade": "Blockade"}[kind]
	go.custom_minimum_size = Vector2(280, 64)
	go.pressed.connect(func(): _send_raid(kind))
	body.add_child(go)
	_live_labels["raid"] = go

func _send_raid(kind: String, lead := false) -> void:
	var result: int
	if kind == "support":
		result = GameState.allies.send_support(_raid["island"], _raid["spot"], _raid_army("land"))
	elif kind == "blockade":
		result = GameState.send_blockade(_raid["island"], _raid["spot"], _raid_army("sea"), lead, _raid.get("pasha", ""))
	else:
		result = GameState.send_raid(_raid["island"], _raid["spot"], _raid_army("land"), _raid_army("sea"), kind, lead, _raid.get("pasha", ""))
	if result == GameState.Mission.OK:
		notice.emit({"raid": "Ordu yola çıktı", "occupy": "İşgal ordusu yola çıktı", "blockade": "Donanma abluka için yola çıktı", "support": "Destek askerin yola çıktı"}[kind], false)
		close()
	else:
		notice.emit(mission_text(result), true)

## One slider per unit at home; land units start full, warships empty.
static func _step_button(increase: bool) -> Button:
	var b := _button("", false)
	b.name = "Increase" if increase else "Decrease"
	b.tooltip_text = "Artır" if increase else "Azalt"
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(64, 52)
	return b

func _fill_unit_sliders(kinds := ["land", "sea"]) -> bool:
	if _tall():
		return _upright.orderly.pick_army(body, kinds)
	var have := false
	for kind in kinds:
		for unit_id in GameData.units:
			if GameData.unit(unit_id)["kind"] != kind or GameState.unit_count(unit_id) <= 0:
				continue
			have = true
			var row := HBoxContainer.new()
			row.name = "Send_" + unit_id
			row.add_child(_thumb(unit_picture(unit_id), 48))
			row.add_theme_constant_override("separation", 10)
			body.add_child(row)
			var l := UiTheme.label("", 21, C_TEXT)
			l.custom_minimum_size = Vector2(260, 0)
			row.add_child(l)
			var slider := HSlider.new()
			slider.name = "Count"
			slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slider.custom_minimum_size = Vector2(0, 48)
			slider.step = 1
			slider.max_value = GameState.unit_count(unit_id)
			slider.value = GameState.unit_count(unit_id) if kind == "land" else 0
			_raid_counts[unit_id] = int(slider.value)
			slider.value_changed.connect(func(value: float): _raid_counts[unit_id] = int(value))
			var minus := _step_button(false)
			var plus := _step_button(true)
			minus.pressed.connect(func(): slider.value -= 1)
			plus.pressed.connect(func(): slider.value += 1)
			row.add_child(minus)
			row.add_child(slider)
			row.add_child(plus)
			_live_labels["send_" + unit_id] = l
	return have

func _raid_army(kind: String) -> Dictionary:
	var out := {}
	for unit_id in _raid_counts:
		if GameData.unit(unit_id)["kind"] == kind and int(_raid_counts[unit_id]) > 0:
			out[unit_id] = int(_raid_counts[unit_id])
	return out

## Spies are never exact: rounds to a friendly figure.
static func round_guess(n: int) -> int:
	return n if n < 10 else roundi(n / 5.0) * 5

var _clear_armed := false

func _fill_reports() -> void:
	title_label.text = "Raporlar ve mektuplar"
	if GameState.reports.is_empty():
		_empty_state("res://assets/ui/iznik_07/guvercin.webp", "Posta güvercini boş döndü",
			"Henüz rapor ya da mektup yok. Seferlerin, hafiyelerin ve komşu valilerin haberleri buraya gelir.",
			[["Adaya git", func(): view_wanted.emit("island"); close()]])
		return
	body.add_child(_tab_row([["all", "Tümü"], ["letter", "Mektuplar"], ["spy", "Hafiye"], ["battle", "Savaş"]], _report_filter, func(key: String):
		_report_filter = key
		_clear_armed = false
		_rebuild()))
	var some := GameState.reports.filter(func(r): return _report_filter == "all" or GameState.report_group(r) == _report_filter).size()
	if some > 0:
		var all := _button("Emin misin? %d kayıt silinecek" % some if _clear_armed else {"letter": "Bütün mektupları sil", "spy": "Bütün hafiye raporlarını sil", "battle": "Bütün savaş raporlarını sil"}.get(_report_filter, "Hepsini sil"), _clear_armed)
		all.name = "ClearAll"
		all.custom_minimum_size = Vector2(0, 58)
		all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		all.pressed.connect(func():
			_clear_armed = not _clear_armed
			if not _clear_armed:
				notice.emit("%d kayıt silindi" % GameState.clear_reports(_report_filter), false)
			_rebuild())
		body.add_child(all)
	var count := 0
	for i in range(GameState.reports.size()):
		var r: Dictionary = GameState.reports[i]
		var category: String = GameState.report_group(r)
		if _report_filter != "all" and _report_filter != category:
			continue
		count += 1
		var row := HBoxContainer.new()
		row.name = "Report_%d" % i
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var kind := String(r.get("kind", ""))
		var image := UiTheme.icon("onay" if r.get("won", false) else "saldir")
		if kind == "letter":
			image = preload("res://assets/ui/iznik_07/muhur.webp")
		elif kind == "spy":
			image = UiTheme.icon("hafiye")
		row.add_child(_thumb(image, 44))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		var head := "%s%s" % ["● " if not r.get("read", false) else "", report_title(r)]
		v.add_child(UiTheme.label(head, 22, UiTheme.C_ACCENT if r["won"] else C_WARN, UiTheme.bold_font()))
		v.add_child(_label("%s · %s" % [r.get("from", "") if r.get("kind") != "spy" else "Hafiye", GameState.format_ago(int(GameState.now() - float(r["time"])))], 16, C_MUTED))
		var open := _button("Oku", false)
		open.name = "Open"
		open.custom_minimum_size = Vector2(120, 56)
		var id: String = r["id"]
		open.pressed.connect(func(): open_report(id))
		row.add_child(open)
	if count == 0:
		body.add_child(_label("Bu bölümde henüz kayıt yok.", 20, C_MUTED))

func _fill_report() -> void:
	var r: Dictionary = {}
	for x in GameState.reports:
		if x["id"] == _report_id:
			r = x
	if r.is_empty():
		_mode = "reports"
		_fill_reports()
		return
	title_label.text = report_title(r)
	if r.get("kind") == "letter":
		_fill_letter(r)
		return
	if r.get("kind") == "spy":
		_fill_spy_report(r)
		return
	if r.get("kind") == "defense":
		_fill_defense_report(r)
		return
	if r.get("kind") in ["pirate_raid", "pirate_defense"]:
		_fill_pirate_report(r)
		return
	var mode: String = {"occupy": "İşgal seferi", "blockade": "Liman ablukası", "revolt": "Ayaklanma", "harbour": "Limanı kurtarma"}.get(r.get("mode", "raid"), "Eşkıya baskını" if r.get("camp", false) else "Yağma seferi")
	_back_row("%s · Çıkış: %s · Hedef: %s (%s, seviye %d)" % [mode, r.get("from", ""), r["target"], "eşkıyalar" if r.get("camp", false) else r.get("owner", ""), int(r.get("level", 1))])
	if r.get("blockade", false):
		body.add_child(_label("Donanman limanı kapattı. Şehir yavaş toparlanacak, vali öç ordusu çıkaramayacak.", 20, UiTheme.C_ACCENT))
	elif r.get("mode", "") == "blockade" and not r["won"]:
		body.add_child(_label("Abluka kırıldı; gemilerin geri dönüyor.", 20, C_WARN))
	if not r["sea"].is_empty():
		body.add_child(UiTheme.label("Deniz savaşı · %d tur" % r["sea"]["rounds"].size(), 23, UiTheme.C_ACCENT, UiTheme.title_font()))
		_add_replay(r["sea"], true, false, r.get("owner", ""))
		body.add_child(_battle_table(r["sea"]))
		if not r["landed"]:
			body.add_child(_label("Düşman donanması geçit vermedi; askerler karaya çıkamadan döndü.", 20, C_WARN))
	if not r["land"].is_empty():
		var land: Dictionary = r["land"]
		body.add_child(UiTheme.label("Meydan muharebesi · %d tur" % land["rounds"].size(), 23, UiTheme.C_ACCENT, UiTheme.title_font()))
		if int(land["wall_start"]) > 0:
			body.add_child(_label("Sur dayanıklılığı: %d → %d" % [land["wall_start"], land["wall_end"]], 18, C_MUTED))
		var last: Dictionary = land["rounds"][-1] if not land["rounds"].is_empty() else {}
		var morale: Array = last.get("morale", [100, 100])
		var how := ""
		match land.get("fled", ""):
			"defender":
				how = " · Düşman teslim oldu"
			"attacker":
				how = " · Ordun geri çekildi"
		body.add_child(_label("Savaş alanı %d saf genişliğinde · Son moral: senin %d, düşman %d%s" % [int(land.get("width", 3)), int(morale[0]), int(morale[1]), how], 18, C_MUTED))
		_add_replay(land, false, false, "" if r.get("camp", false) else r.get("owner", ""))
		body.add_child(_battle_table(land))
		var healed: Dictionary = land["attacker"].get("healed", {})
		if not healed.is_empty():
			body.add_child(_label("Cerrahlar kurtardı: " + _army_text(healed), 18, C_MUTED))
	if not r["loot"].is_empty():
		var loot := HBoxContainer.new()
		loot.add_child(_thumb(_art(10, "kese"), 48))
		loot.add_child(_label("Ganimet  ", 20, UiTheme.C_ACCENT))
		loot.add_child(UiTheme.cost_row(r["loot"], 19, -1, true, true))
		body.add_child(loot)
	elif r["won"] and not r.get("mode", "") in ["blockade", "revolt", "harbour"]:
		body.add_child(_label("Şehrin ambarında alınacak mal kalmamıştı.", 20, C_MUTED))
	if r.get("occupied", false):
		body.add_child(_label("Askerlerin şehirde kaldı: haraç topluyorlar. Seferler ekranından geri çağırabilirsin.", 20, UiTheme.C_ACCENT))
	if float(r.get("revenge_at", 0.0)) > 0.0:
		body.add_child(_label("%s öç almak için asker topluyor. Saldırı %s içinde şehrine varacak; Kışla ve Surlar'ı hazırla." % [
			r.get("owner", ""), GameState.format_duration(maxi(0, int(float(r["revenge_at"]) - GameState.now())))], 18, C_WARN))

static func report_title(r: Dictionary) -> String:
	match r.get("kind", "raid"):
		"letter":
			return r.get("title", "Mektup")
		"spy":
			if not r["won"]:
				return "Hafiye yakalandı · %s" % r["target"]
			return ("Hafiye yerleşti · %s" if r.get("task", "") == "plant" else "Hafiye raporu · %s") % r["target"]
		"defense":
			if r.get("mode", "") == "rising":
				return ("İsyan bastırıldı · %s" if r["won"] else "İsyan: şehir elden çıktı · %s") % r["target"]
			if r.get("mode", "") == "blockade":
				return ("Abluka püskürtüldü · %s" if r["won"] else "Liman ablukada · %s") % r["target"]
			return ("Savunma zaferi · %s" if r["won"] else "Şehir işgal edildi · %s" if r.get("mode", "") == "occupy" else "Şehir yağmalandı · %s") % r["target"]
		"pirate_raid":
			return ("Korsan baskını kazanıldı · %s" if r["won"] else "Korsan baskını kaybedildi · %s") % r["target"]
		"pirate_defense":
			return ("Kale savunuldu · %s" if r["won"] else "Kale yağmalandı · %s") % r["target"]
	if r.get("mode", "") == "revolt":
		return ("Şehir kurtuldu · %s" if r["won"] else "Ayaklanma bastırıldı · %s") % r["target"]
	if r.get("mode", "") == "harbour":
		return ("Liman kurtarıldı · %s" if r["won"] else "Abluka yarılamadı · %s") % r["target"]
	if r.get("mode", "") == "hisar":
		return ("Alındı · %s" if r.get("taken", false) else "Surlar dövüldü · %s" if r["won"] else "Akın püskürtüldü · %s") % r["target"]
	if r.get("mode", "") == "fetih":
		return ("Fetih · %s" if r["won"] else "Fetih: %s dayandı") % r["target"]
	if r.get("mode", "") == "blockade":
		return ("Abluka kuruldu · %s" if r["won"] else "Abluka kırıldı · %s") % r["target"]
	if r.get("occupied", false):
		return "İşgal · %s" % r["target"]
	return "%s · %s" % ["Zafer" if r["won"] else "Yenilgi", r["target"]]

func _back_row(text: String) -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	body.add_child(top)
	var line := _label(text, 20, C_TEXT)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(line)
	var back := _button("Tüm raporlar", false)
	back.name = "Back"
	back.custom_minimum_size = Vector2(200, 52)
	back.pressed.connect(open_reports)
	top.add_child(back)

func _fill_letter(r: Dictionary) -> void:
	body.add_child(_thumb(preload("res://assets/ui/iznik_07/muhur.webp"), 62))
	_back_row("Gönderen: %s" % r.get("from", ""))
	var text := _label("“%s”" % r.get("text", ""), 21, C_TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(780, 0)
	body.add_child(text)
	if r.get("answers", "") != "":
		var mine := _label("Senin mektubun: %s" % r["answers"], 18, C_MUTED)
		mine.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mine.custom_minimum_size = Vector2(780, 0)
		body.add_child(mine)

func _fill_spy_report(r: Dictionary) -> void:
	body.add_child(_thumb(preload("res://assets/ui/iznik_07/guvercin.webp"), 56))
	_back_row("%s · %s, seviye %d" % [r["target"], r.get("owner", ""), int(r.get("level", 1))])
	var task: String = r.get("task", "")
	if not r["won"]:
		body.add_child(_label("Hafiyen şehre sızarken yakalandı. Vali bu işe çok kızdı." if task == "" else
			"Hafiyen görev başında yakalandı. Vali bu işe çok kızdı.", 21, C_WARN))
		return
	if task == "plant":
		body.add_child(_label("Hafiyen şehre sızdı ve orada kalıyor. Diplomasi ekranından ona görev ver.", 20, UiTheme.C_ACCENT))
	var town: Dictionary = r.get("town", {})
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	var rows := []
	if town.has("units"):
		rows.append(["Muhafızlar", _army_text(town["units"]) if not town["units"].is_empty() else "yok"])
	if town.has("fleet"):
		rows.append(["Donanma", _army_text(town["fleet"]) if not town["fleet"].is_empty() else "yok"])
	if town.has("wall"):
		rows.append(["Sur", "Seviye %d" % int(town["wall"])])
	if town.has("stock"):
		rows.append(["Ambar", cost_text(town["stock"])])
		rows.append(["Korunan", "Her maldan %s" % GameState.format_amount(int(town.get("protected", 0)))])
	if town.has("intent"):
		rows.append(["Vali", intent_text(town["intent"])])
	for pair in rows:
		grid.add_child(_label(pair[0], 19, C_MUTED))
		var v := _label(pair[1], 19, C_TEXT)
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.custom_minimum_size = Vector2(600, 0)
		grid.add_child(v)

func _fill_defense_report(r: Dictionary) -> void:
	_back_row("%s, garnizonuna karşı ayaklandı." % r.get("owner", "") if r.get("mode", "") == "rising" else "%s (%s) %s şehrine saldırdı." % [r.get("owner", ""), r.get("from", ""), r["target"]])
	if r.get("mode", "") == "blockade":
		if r["sea"].is_empty():
			body.add_child(_label("Limanda savaş gemisi yoktu; düşman denizden rahatça yanaştı.", 20, C_MUTED))
		else:
			body.add_child(UiTheme.label("Liman ağzında deniz savaşı · %d tur" % r["sea"]["rounds"].size(), 23, UiTheme.C_ACCENT, UiTheme.title_font()))
			_add_replay(r["sea"], true, true, r.get("owner", ""))
			body.add_child(_battle_table(r["sea"], ["Düşman", "Senin"]))
		body.add_child(_label("Gemilerin limanı korudu." if r["won"] else "Liman kapandı: gemi girip çıkamıyor. Donanmanla ablukayı yar ya da fidye öde.", 20, UiTheme.C_ACCENT if r["won"] else C_WARN))
		return
	var land: Dictionary = r["land"]
	body.add_child(UiTheme.label("Sur önünde savunma · %d tur" % land["rounds"].size(), 23, UiTheme.C_ACCENT, UiTheme.title_font()))
	if int(land["wall_start"]) > 0:
		body.add_child(_label("Sur dayanıklılığı: %d → %d" % [land["wall_start"], land["wall_end"]], 18, C_MUTED))
	_add_replay(land, false, true, r.get("owner", ""))
	body.add_child(_battle_table(land, ["Düşman", "Senin"]))
	if not r["loot"].is_empty():
		body.add_child(_label("Kaybedilen mal: " + cost_text(r["loot"]), 21, C_WARN))
		body.add_child(_label("Ambar seviyesi arttıkça yağmadan korunan mal da artar.", 16, C_MUTED))
	elif r["won"]:
		body.add_child(_label("Askerlerin şehri korudu.", 20, UiTheme.C_ACCENT))
	elif r.get("mode", "") == "occupy":
		body.add_child(_label("Düşman askeri şehre yerleşti. Asker toplayıp ayaklan, fidye öde ya da çekilmelerini bekle.", 20, C_WARN))

var _replay: Control

func _clear_replay() -> void:
	if is_instance_valid(_replay):
		_replay.hide()
		_replay.queue_free()
	_replay = null

func _add_replay(fight: Dictionary, sea := false, defense := false, owner := "") -> void:
	if fight.get("rounds", []).is_empty():
		return
	var button := _button("Deniz savaşını izle" if sea else "Kara savaşını izle", true)
	button.name = "SeaReplay" if sea else "LandReplay"
	button.pressed.connect(func(): watch(fight, sea, defense, owner))
	body.add_child(button)

## Shows the film of a battle over everything. owner: the enemy, for his sancak
## ("" is a bandit chief). follow: gives the newest state of a siege that still goes on.
func watch(fight: Dictionary, sea := false, defense := false, owner := "", follow := Callable()) -> void:
	_clear_replay()
	var foe: Dictionary = GameState.banner_of(owner) if owner != "" else {"color": Color("3b3430"), "emblem": "pala"}
	_replay = preload("res://scripts/ui/battle_replay.gd").new()
	add_child(_replay)
	_replay.show_rounds(fight, sea, defense, foe, follow)

## A siege under way, or its end once the army has fought it out.
func siege_now(mission_id: String) -> Dictionary:
	for m in GameState.missions:
		if m["id"] != mission_id:
			continue
		if m.has("battle"):
			return {"fight": GameState.Battle.result(m["battle"].duplicate(true)), "running": true, "next": float(m["next_round"])}
		for one in GameState.reports:
			if one["id"] == m.get("report", ""):
				return {"fight": one["land"], "running": false}
	return {}

func watch_siege(mission_id: String) -> void:
	var now := siege_now(mission_id)
	if now.is_empty() or now["fight"]["rounds"].is_empty():
		return
	for m in GameState.missions:
		if m["id"] == mission_id:
			var n := GameState.neighbor_at(m["island"], m["spot"])
			watch(now["fight"], false, false, "" if n.get("camp", false) else String(n.get("owner", "")), siege_now.bind(mission_id))

func _battle_table(fight: Dictionary, names := ["Senin", "Düşman"]) -> Control:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 4)
	for head in ["", "Birlik", "Vardı", "Kayıp"]:
		grid.add_child(_label(head, 16, C_MUTED))
	for side in [["attacker", names[0]], ["defender", names[1]]]:
		var data: Dictionary = fight[side[0]]
		var first := true
		for unit_id in data["start"]:
			grid.add_child(_label(side[1] if first else "", 18, C_MUTED))
			grid.add_child(_label(GameData.unit_name(unit_id), 18, C_TEXT))
			grid.add_child(_label(str(data["start"][unit_id]), 18, C_TEXT))
			var lost := int(data["lost"].get(unit_id, 0))
			grid.add_child(_label(str(lost) if lost > 0 else "–", 18, C_WARN if lost > 0 else C_MUTED))
			first = false
	return grid

static func _army_text(army: Dictionary) -> String:
	var parts: Array[String] = []
	for unit_id in army:
		parts.append("%d %s" % [army[unit_id], GameData.unit_name(unit_id)])
	return ", ".join(parts)

func _refresh_army() -> void:
	match _mode:
		"army":
			if not _live_labels.has("army_info"):
				return
			_live_labels["army_info"].text = "%d boşta" % GameState.citizens()
			_live_labels["army_upkeep"].text = "%s akçe/sa" % GameState.format_amount(roundi(GameState.upkeep()))
			var stationed := 0
			for count in _home_of(_army_building).values():
				stationed += int(count)
			_live_labels["army_size"].text = "%d mevcut" % stationed
			if _live_labels.has("batch"):
				var entry: Dictionary = _live_labels["batch"]
				var batch: Dictionary = entry["data"]
				entry["label"].text = "Talimde: %d %s · %s" % [batch["count"], GameData.unit_name(batch["unit"]), GameState.format_duration(GameState.seconds_left(batch))]
				entry["bar"].value = GameState.job_progress(batch)
			for unit_id in GameData.units_of(_army_building):
				var entry: Dictionary = _live_labels.get("unit_" + unit_id, {})
				if entry.is_empty():
					continue
				if unit_id != _recruit and entry.has("slider"):
					continue
				var available := GameState.unit_available(unit_id)
				var btn: Button = entry["button"]
				if available != GameState.Army.OK:
					entry["cost"].text = army_text(available, unit_id)
					_tint(entry["cost"], C_WARN)
					btn.disabled = true
					btn.text = "Kapalı"
					continue
				var most := GameState.max_trainable(unit_id)
				var slider: HSlider = entry["slider"]
				slider.max_value = maxi(most, 1)
				slider.value = clampi(int(_train_counts.get(unit_id, 10)), 0, most)
				var n := int(slider.value)
				_train_counts[unit_id] = n
				entry["total"].text = "%d / %d" % [n, most]
				var price := GameState.unit_cost(unit_id, maxi(n, 1))
				var supplies: HFlowContainer = entry["supplies"]
				if entry.get("amount", -1) != n:
					entry["amount"] = n
					for item in supplies.get_children():
						supplies.remove_child(item)
						item.queue_free()
					if n > 0:
						var amounts := price.duplicate()
						amounts["nufus"] = n * int(GameData.unit(unit_id).get("people", 1))
						var icons := UiTheme.cost_row(amounts, 18, GameState.train_seconds(unit_id, n), true, true)
						for item in icons.get_children():
							icons.remove_child(item)
							supplies.add_child(item)
						icons.free()
				entry["cost"].visible = n == 0
				if n == 0:
					entry["cost"].text = "Adet seç" if most > 0 else "Kaynak veya nüfus yetersiz"
				var result := GameState.check_train(unit_id, n)
				btn.disabled = result != GameState.Army.OK
				btn.text = "Yetiştir %d" % n if result == GameState.Army.OK else {GameState.Army.BUSY: "Talim sürüyor"}.get(result, "Yetiştir")
		"raid":
			for unit_id in _raid_counts:
				if _live_labels.has("send_" + unit_id):
					_live_labels["send_" + unit_id].text = "%s: %d / %d" % [GameData.unit_name(unit_id), int(_raid_counts[unit_id]), GameState.unit_count(unit_id)]
			if not _live_labels.has("raid"):
				return
			var land := _raid_army("land")
			var need := GameState.ships_for_troops(land)
			_live_labels["raid_summary"].text = "Yolculuk %s" % GameState.format_duration(GameState.march_seconds(_raid["island"], _raid["spot"])) if _raid["kind"] == "blockade" \
				else "Gereken şayka %d / boşta %d · Yolculuk %s · Ganimet yeri %s" % [
				need, GameState.ships_free(), GameState.format_duration(GameState.march_seconds(_raid["island"], _raid["spot"])),
				GameState.format_amount(need * GameState.ship_capacity())]
			var ready_to_sail := GameState.check_blockade(_raid["island"], _raid["spot"], _raid_army("sea")) if _raid["kind"] == "blockade" \
				else GameState.check_raid(_raid["island"], _raid["spot"], land, _raid_army("sea"), _raid["kind"])
			_live_labels["raid"].disabled = ready_to_sail != GameState.Mission.OK
		"deploy":
			for unit_id in _raid_counts:
				if _live_labels.has("send_" + unit_id):
					_live_labels["send_" + unit_id].text = "%s: %d / %d" % [GameData.unit_name(unit_id), int(_raid_counts[unit_id]), GameState.unit_count(unit_id)]
			if not _live_labels.has("raid"):
				return
			var land := _raid_army("land")
			_live_labels["raid_summary"].text = "Gereken şayka %d / boşta %d · Yolculuk %s" % [
				GameState.ships_for_troops(land), GameState.ships_free(),
				GameState.format_duration(GameState.travel_seconds(GameState.city["island"], GameState.cities[_raid["to"]]["island"]))]
			_live_labels["raid"].disabled = GameState.check_deploy(_raid["to"], land, _raid_army("sea")) != GameState.Mission.OK

## Units of one building's kind (land or sea) at home.
func _home_of(building_id: String) -> Dictionary:
	var out := {}
	var home := GameState.units_home()
	for unit_id in home:
		if GameData.unit(unit_id).get("building", "") == building_id and int(home[unit_id]) > 0:
			out[unit_id] = home[unit_id]
	return out

static func army_text(result: int, unit_id := "") -> String:
	var u := GameData.unit(unit_id)
	match result:
		GameState.Army.NO_BUILDING:
			return "Önce %s kur" % GameData.building_name(u.get("building", ""))
		GameState.Army.LEVEL_LOW:
			return "%s %d. seviye gerekir" % [GameData.building_name(u.get("building", "")), int(u.get("min_level", 1))]
		GameState.Army.NEEDS_RESEARCH:
			return "%s araştırması gerekir" % GameData.research_def(u.get("research", "")).get("name", "")
		GameState.Army.BUSY:
			return "Sıra dolu; önce süren talim bitmeli" if GameState.berat_active() else "Önce süren talim bitmeli. Hünkâr Beratı ile sıraya eklersin"
		GameState.Army.NOT_ENOUGH:
			return "Kaynak yetmiyor"
		GameState.Army.NO_PEOPLE:
			return "Yeterli boşta halk yok"
		GameState.Army.BAD_COUNT:
			return "Kaç asker yetiştirileceğini seç"
	return "Yapılamıyor"

# --- Vezir, diplomacy, spies --------------------------------------------------

func open_quest() -> void:
	_open("quest")

# --- Help and encyclopedia ------------------------------------------------------

const EFFECT_NAMES := {
	"storage": "Depo", "safe": "Korunan mal", "housing": "Nüfus sınırı", "happiness": "Memnuniyet",
	"travel_cut": "Yol kısalması %", "mercenaries": "Paralı asker", "charity_hours": "Hayır süresi (saat)",
	"scholars": "Âlim yeri", "prod_pct": "Üretim +%", "discount_pct": "İndirim %", "powder_pct": "Barutlu vuruş +%", "coffee_save_pct": "Kahve tasarrufu %",
	"growth_pct": "Nüfus artışı +%", "wall": "Sur gücü", "treaties": "Anlaşma yeri", "spies": "Hafiye yeri",
	"crew_cap": "Tayfa yeri", "imams": "İmam yeri", "governance": "Yönetim", "loading": "Yükleme (dakikada mal)",
}

const DayLight := preload("res://scripts/day_light.gd")
const GUIDE := [
	["Şehir ve kaynaklar", "Kereste koruda, mermer, kahve, çini ve güherçile adanın özel ocağında işçilerle üretilir. Akçe, işte olmayan halkın vergisidir; asker ve âlimlerin maaşı bundan ödenir. Maaş ödenemezse askerler firar eder. Ambar depo sınırını belirler; sınırdaki üretim boşa gider. Bir binayı 7. seviyeye ve üstüne çıkarırken ustalar yevmiye olarak akçe de ister."],
	["Sultan'ın himayesi", "Yeni kurulan devlet Sultan'ın himayesindedir: kimse sana saldıramaz. Himaye, Divanhane 8. seviyeye çıkınca, ikinci şehrini kurunca ya da sen bir şehre saldırınca kalkar. Eşkıya Yatağı'na baskın himayeyi bozmaz."],
	["Halk ve memnuniyet", "Divan nüfus sınırını yükseltir. Halk memnunsa nüfus artar; Kahvehane, Hamam, Cami ve kahve ikramı memnuniyet verir. Mutsuz şehir küçülür."],
	["Ada", "Her adada 16 şehir yeri, ortak bir koru, özel bir ocak, bir abide ve bir Eşkıya Yatağı vardır. Ocakları ve abideyi adadaki herkes birlikte büyütür. Ada haritasındaki Meydan düğmesinden komşularla konuşur, konu açar, cevap yazarsın."],
	["İlim", "Medrese'de âlimler ilim üretir. İlimle dört dalda araştırma yapılır: İktisat, İlim, Denizcilik ve Harp. Çiniyle tecrübe yapıp hemen ilim kazanabilirsin."],
	["Deniz ve ticaret", "İskele'den alınan şaykalar mal taşır (İskele büyüdükçe yükleme hızlanır), yerleşimci ve asker götürür. Bedesten'de mal alıp satarsın: aynı maldan art arda çok alırsan fiyatı yükselir, birkaç saatte eski hâline döner."],
	["Sancak kurma", "Medrese'de Sancak Nizamı'nı araştır, başkentte Payitaht Sarayı kur: Başkent dışında en çok 5 sancak kurulur; Saray 1, 8, 14, 19 ve 23. seviyede birer sancak daha tutar. Her yeni sancak öncekinden kat kat pahalıdır; beşincisi aylarca birikim ister. Şehirlerim sayfasından ya da adada boş bir yere dokunarak yerleşimci gönder; yanlarına mal da verebilirsin. Şehir sayın arttıkça Sancakbeyi Konakları yükselmeli, yoksa yolsuzluk çıkar. Konağı yeterince büyük bir sancak başkent yapılabilir; başkent dışındaki şehir terk edilebilir."],
	["Hamle", "Bir şehir aynı anda sınırlı sayıda sefer gönderebilir. Divan'ın her 4 seviyesi ve bazı araştırmalar yeni hamle açar. Kalan hamle sol menüde Seferler düğmesinde yazar."],
	["Savaş", "Ordu karaya çıkınca kuşatma başlar ve her 10 dakikada bir tur oynanır. Eşkıyalarla çarpışma birkaç dakikada biter. Savaş alanı şehrin büyüklüğü kadar geniştir; sığmayanlar yedekte bekler. Okçu, tüfekçi ve topların cephanesi biter. Moral sıfıra inen taraf kaçar ya da teslim olur."],
	["Akın", "Yağmaya iki türlü gidilir: Serasker yönetir ya da sen. Sen yönetirsen ordun obanın ya da şehrin önünde 10 dakika seni bekler. Önce otağını uzakça bir yere kur: çadırlar dikilir, mehter çalmaya başlar. Sonra askerini diz (“Orduyu diz” hepsini saf tutturur), siper için metris, toplar için tabya yerleştir. Düzenini de seç: düz saf her işe yarar, kama surun tek noktasına yüklenir, hilal iki yandan sarar, üç kol burçların ateşini böler. “Hücum!” deyince süren başlar: obada 2,5, şehirde 3 dakika. Otağ kurmadan asker bırakırsan savaş hemen başlar. Ordugâhın varken askerin mehterle biraz daha hızlı ve güçlüdür, yaralılar yavaş yavaş toparlanır. Sağlam surların önünde hendek vardır: içinden geçen yavaşlar, merdiven geç dayanır, su doluysa lağımcının barutu da zayıflar; kapıların önündeki köprüler düz yoldur. Limanı deniz burçları ve zincir kapatır, oradan girilmez. Lağımcı çiti ve suru patlatır, yeniçeri ile azap sura merdiven dayar, surun üstünde vuruşup burçları ele geçirir ve kapıyı içeriden açar, taş merdivenlerden şehre iner, topçu kuleleri yıkar, kemankeş adam vurur, sipahi ambara, deli reisin otağına ya da Divanhane'ye koşar. Şehirde parmağınla kaydır, iki parmakla yaklaştır; burçlardan ok ve gülle yağar. Top yağmuru, hücum borusu ve cerrahlar emrindedir; “Sancak dik” dersen herkes o noktada toplanır. Gece baskınında okçular ve burçlar yakını görür, yağmurda tüfek ve top yavaşlar. Hedefin %40, %70 ve tamamı yıkılınca birer hilal kazanırsın; ne kadar yıkarsan o kadar ganimet alırsın. Sahaya sürmediğin asker zarar görmez; işler kötüyse Bitir de, kalanlar eve dönsün. İşgal ordusunu hep Serasker yönetir."],
	["Savunma", "Üstüne gelen düşman surlarının önünde 10 dakika bekler. “Savunmayı yönet” dersen garnizonunu şehrin içine kendin dizersin (ya da “Garnizonu diz” dersin, düşmanın karşısına kendileri geçer), hazır olunca başlatırsın. Okçular burçlara kendiliğinden çıkar; sur ikinci hâline gelince yayaları surun üstüne de dizebilirsin: merdivenden çıkanı orada karşılarlar. Savunma kulelerini Surlar sayfasındaki “Kuleler”den sen kurarsın: sur 2. seviyeden başlayarak karakol, 7. seviyeden sonra top tabyası. Yerini boş yerlerden sen seçersin; her yeni kule öncekinden çok daha pahalıdır. Kuleler içeri gireni vurur, ayakta kaldıkça çevrelerindeki binalar yarı zarar görür. Sur 10. seviyede önüne kazıklı kuru hendek kazılır, 16. seviyede hendeğe su verilir: düşman orada ağırlaşır, okçularına hedef olur. “Halkı çağır” eli sopalı ahaliyi toplar; onlar kayıp sayılmaz. Şehrin ne kadar az yıkılırsa o kadar çok hilal kazanırsın, düşmanın bıraktığı silahlardan akçe toplanır. Gelmezsen savunmayı Serasker yönetir. Abluka denizde karşılanır, beklemez. Kuşatma sayfasındaki tatbikatla kayıpsız deneyebilirsin."],
	["Yağma, işgal ve abluka", "Yağmada ganimetle dönersin. İşgalde askerlerin şehirde kalır ve haraç toplar. Ablukada savaş gemilerin limanı kapatır ve gümrük toplar. Aynı şehrin hem limanını hem kendisini tutabilirsin. Yağmalanan vali öç almaya gelir; surlarını ve garnizonunu hazır tut. Senin şehrin işgal edilirse askerin çıkamaz, verginin beşte biri haraç gider, asker yetiştirmek iki kat tutar. Limanın ablukadaysa gemi, ticaret ve sefer durur. Üretim ve inşaat ikisinde de sürer. Kurtulmak için ayaklan, donanmayla yar, fidye öde ya da bekle: Kuşatma sayfası üstteki kırmızı şeritten açılır."],
	["Vali atama", "İşgal ettiğin şehre vali gönderebilirsin: Defterdar haracı artırır, Muhafız asileri zayıflatır, Kadı halkı yatıştırır. Vali sayfasından vergiyi ve yönetim biçimini değiştirir, şehri sokak sokak gezersin. Halkın huzursuzluğu yüze varırsa isyan çıkar; ağır vergi bunu hızlandırır."],
	["Ağır yağma", "İki gün içinde üç kez yağmalanan şehir halkıyla birlikte uzak, sakin bir adaya göç edebilir. Göç zorunlu değildir; Kuşatma sayfasında sana sorulur."],
	["İttifak ve yardımlaşma", "Müttefikler birbirine saldıramaz. Müttefikine mal ve asker gönderir, günlük sınır içinde bire bir mal takas edersin; her yardım aranızdaki bağı güçlendirir. Bağın yeterliyse şehrini koruması için asker istersin. Müttefikin saldırıya uğrarsa çağrısı İttifak sayfasının Yardımlaşma bölümünde görünür. Sancağı ve vekillerin yetkilerini lider belirler."],
	["Diplomasi ve hafiyeler", "Kervansaray anlaşma yerleri açar. Hafiyeler komşu şehre sızar; ambarı, garnizonu, donanmayı ve valinin niyetini öğrenir. Yakalanan hafiye valiyi kızdırır."],
	["Korsanlık ve abideler", "Korsan Kalesi'nden korsan seferleri ve reislere baskın yapılır; haftalık sezonda puanlar sıralanır. Abideye kereste bağışlanır; Cami'den bereket çağrılınca ada bir süre güçlenir."],
	["Danışmanlar", "Sağ üstteki dört danışman olan biteni söyler: Kethüda şehirleri, Serasker orduyu, Müderris ilmi, Reisülküttap diplomasiyi. Kırmızı yanıp sönen danışmanı hemen dinle."],
]

func open_help(tab := "", item := "") -> void:
	if tab != "":
		_help_tab = tab
	_help_item = item
	_open("help")

func _fill_help() -> void:
	title_label.text = "Yardım ve ansiklopedi"
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	body.add_child(tabs)
	for pair in [["guide", "Rehber"], ["buildings", "Binalar"], ["units", "Birlikler"]] if _help_tab != "gizlilik" else [["gizlilik", "Gizlilik politikası"]]:
		var b := _button(pair[1], pair[0] == _help_tab)
		b.name = "Help_" + pair[0]
		b.custom_minimum_size = Vector2(180, 54)
		var id: String = pair[0]
		b.pressed.connect(func(): open_help(id))
		tabs.add_child(b)
	if _help_item != "":
		var back := _button("← Liste", false)
		back.name = "Back"
		back.custom_minimum_size = Vector2(140, 54)
		back.pressed.connect(func(): open_help(_help_tab))
		tabs.add_child(back)
	match _help_tab:
		"gizlilik":
			title_label.text = "Gizlilik"
			var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/privacy.json"))
			for section in policy["sections"]:
				body.add_child(UiTheme.label(section[0], 23, UiTheme.C_ACCENT, UiTheme.title_font()))
				var words := _label(section[1], 19, C_TEXT)
				words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				body.add_child(words)
		"guide":
			if _tall():
				_upright.orderly.guide(body, GUIDE)
				return
			for entry in GUIDE:
				body.add_child(UiTheme.label(entry[0], 22, UiTheme.C_ACCENT, UiTheme.title_font()))
				var t := _label(entry[1], 18, C_TEXT)
				t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				t.custom_minimum_size = Vector2(780, 0)
				body.add_child(t)
		"buildings":
			if _help_item == "":
				_help_list(GameData.buildings.keys(), func(id): return GameData.building_name(id), func(id): return GameData.building(id).get("category", ""))
			else:
				_help_building(_help_item)
		"units":
			if _help_item == "":
				_help_list(GameData.units.keys(), func(id): return GameData.unit_name(id), func(id): return GameData.role_name(GameData.unit(id).get("role", "")))
			else:
				_help_unit(_help_item)

func _help_list(ids: Array, name_of: Callable, tag_of: Callable) -> void:
	var grid := GridContainer.new()
	grid.name = "List"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	if _tall():
		grid.set_meta("skinned", true)
		grid.set_meta("fitted", true)
		for id in ids:
			var b: Button = _upright._tile("Item_" + id, _upright._building_pic(id, 1) if _help_tab == "buildings" else unit_picture(id), name_of.call(id), false, 164)
			b.pressed.connect(func(): open_help(_help_tab, id))
			grid.add_child(b)
		return
	for id in ids:
		var b := _button("%s · %s" % [name_of.call(id), tag_of.call(id)], false)
		b.name = "Item_" + id
		b.custom_minimum_size = Vector2(250, 52)
		var item: String = id
		b.pressed.connect(func(): open_help(_help_tab, item))
		grid.add_child(b)

func _help_building(id: String) -> void:
	var def := GameData.building(id)
	if _tall():
		_upright.portrait(body, _upright._building_pic(id, 20))
	body.add_child(UiTheme.label("%s · %s" % [def.get("name", id), def.get("category", "")], 24, UiTheme.C_ACCENT, UiTheme.title_font()))
	var t := _label(def.get("summary", ""), 18, C_TEXT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(780, 0)
	body.add_child(t)
	var needs := []
	if def.has("requires"):
		needs.append("Araştırma: " + GameData.research_def(def["requires"]).get("name", def["requires"]))
	if def.get("city", "") == "capital":
		needs.append("Yalnız başkentte")
	elif def.get("city", "") == "colony":
		needs.append("Yalnız sancaklarda")
	if def.get("plot", "") == "sea":
		needs.append("Liman yerine kurulur")
	if not needs.is_empty():
		body.add_child(_label(" · ".join(needs), 17, C_MUTED))
	var effects: Dictionary = def.get("effects", {})
	var grid := GridContainer.new()
	grid.name = "Levels"
	grid.columns = 3 + effects.size()
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	body.add_child(grid)
	for head in ["Sv.", "Maliyet", "Süre"]:
		_cell(grid, head, C_MUTED, 16)
	for key in effects:
		_cell(grid, EFFECT_NAMES.get(key, key), C_MUTED, 16)
	var top := int(def.get("max_level", 20))
	var have := GameState.building_level(id)
	for level in range(1, top + 1):
		var color := UiTheme.C_ACCENT if level == have else C_TEXT
		_cell(grid, str(level), color, 16)
		_cell(grid, cost_text(GameData.build_cost(id, level)), color, 16)
		_cell(grid, GameState.format_duration(GameData.build_seconds(id, level)), color, 16)
		for key in effects:
			_cell(grid, GameState.format_amount(roundi(GameData.effect(id, key, level))), color, 16)

func _help_unit(id: String) -> void:
	var u := GameData.unit(id)
	if _tall():
		_upright.portrait(body, unit_picture(id))
	body.add_child(UiTheme.label("%s · %s" % [u.get("name", id), GameData.role_name(u.get("role", ""))], 24, UiTheme.C_ACCENT, UiTheme.title_font()))
	var t := _label(u.get("text", ""), 18, C_TEXT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(780, 0)
	body.add_child(t)
	var rows := [
		["Yetiştiği yer", "%s seviye %d" % [GameData.building_name(u.get("building", "")), int(u.get("min_level", 1))]],
		["Araştırma", GameData.research_def(u["research"]).get("name", "") if u.has("research") else "Gerekmez"],
		["Maliyet", cost_text(u.get("cost", {}))],
		["Bakım", "%d akçe / saat" % int(u.get("upkeep", 0))],
		["Talim süresi", GameState.format_duration(int(u.get("seconds", 60)))],
		["Saldırı / Zırh / Can", "%d / %d / %d" % [int(u.get("attack", 0)), int(u.get("armor", 0)), int(u.get("hp", 0))]],
	]
	if u.has("ammo"):
		rows.append(["Cephane", "%d tur, sonra yakın dövüşte %d" % [int(u["ammo"]), int(u.get("melee", 0))]])
	if u.has("wall_damage"):
		rows.append(["Sura zarar", str(int(u["wall_damage"]))])
	if u.get("heal", false):
		rows.append(["Özellik", "Savaştan sonra yaralıları kurtarır"])
	if u.has("morale"):
		rows.append(["Özellik", "Ordunun moral kaybını %%%d azaltır" % int(u["morale"])])
	if u.get("kind", "") == "land":
		rows.append(["Şaykada yer", str(int(u.get("size", 1)))])
	var grid := GridContainer.new()
	grid.name = "Stats"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	body.add_child(grid)
	for pair in rows:
		_cell(grid, pair[0], C_MUTED, 19)
		_cell(grid, pair[1], C_TEXT, 19)

# --- Empire overview ------------------------------------------------------------

func open_empire(tab := "") -> void:
	if tab != "":
		_empire_tab = tab
	_open("empire")

func _fill_empire() -> void:
	title_label.text = "Genel bakış · %d şehir" % GameState.cities.size()
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	body.add_child(tabs)
	for pair in [["resources", "Kaynaklar"], ["buildings", "Binalar"], ["army", "Ordu"], ["inventory", "Envanter"]]:
		var b := _button(pair[1], pair[0] == _empire_tab)
		b.name = "Tab_" + pair[0]
		b.custom_minimum_size = Vector2(180, 54)
		var id: String = pair[0]
		b.pressed.connect(func():
			_empire_tab = id
			_rebuild())
		tabs.add_child(b)
	var grid := GridContainer.new()
	grid.name = "Table"
	# Cells touch so every other row reads as one striped band (see _cell).
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 0)
	body.add_child(grid)
	match _empire_tab:
		"inventory":
			title_label.text = "Envanter · " + str(GameState.city["name"])
			grid.columns = 3
			for res in GameData.econ("resources", []):
				var tile := HBoxContainer.new()
				tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				grid.add_child(tile)
				tile.add_child(_thumb(UiTheme.resource_icon(res), 56))
				var amount := _label("", 20, C_TEXT)
				tile.add_child(amount)
				_live_labels["stock_" + res] = amount
		"resources":
			_empire_resources(grid)
		"buildings":
			_empire_buildings(grid)
		"army":
			_empire_army(grid)

## A table cell: full width, a little larger than body text, every other row
## on a darker stripe and the header row on its own band.
func _cell(grid: GridContainer, text: String, color := C_TEXT, size := 18) -> Label:
	var l := _label(text, size + 2, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var row := grid.get_child_count() / maxi(1, grid.columns)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0b1629", 0.95) if row == 0 else (Color(1, 1, 1, 0.06) if row % 2 == 0 else Color(0, 0, 0, 0))
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	l.add_theme_stylebox_override("normal", sb)
	grid.add_child(l)
	return l

func _empire_resources(grid: GridContainer) -> void:
	var list: Array = GameData.econ("resources", [])
	grid.columns = 2 + list.size()
	_cell(grid, "Şehir", C_MUTED, 16)
	_cell(grid, "Nüfus", C_MUTED, 16)
	for res in list:
		_cell(grid, GameData.resource_name(res), C_MUTED, 16)
	var totals := {}
	for i in range(GameState.cities.size()):
		var c: Dictionary = GameState.cities[i]
		var row: Dictionary = GameState.with_city(i, func():
			var r := {"pop": "%s/%s" % [GameState.format_amount(GameState.amount("nufus")), GameState.format_amount(int(GameState.housing_cap()))], "cap": GameState.storage_cap()}
			for res in list:
				r[res] = [GameState.amount(res), GameState.rate_per_hour(res)]
			return r)
		_cell(grid, c["name"] + (" ◂" if i == GameState.current else ""), UiTheme.C_ACCENT if i == GameState.current else C_TEXT)
		_cell(grid, row["pop"])
		for res in list:
			var pair: Array = row[res]
			var full: bool = res != "akce" and float(pair[0]) >= float(row["cap"])
			_cell(grid, "%s\n%s/sa" % [GameState.format_amount(pair[0]), GameState.format_change(pair[1])], C_WARN if full or pair[1] < 0.0 else C_TEXT, 17)
			totals[res] = float(totals.get(res, 0.0)) + float(pair[1])
	_cell(grid, "Toplam / saat", C_MUTED, 16)
	_cell(grid, "")
	for res in list:
		_cell(grid, "%+d" % roundi(totals.get(res, 0.0)), UiTheme.C_ACCENT, 17)

func _empire_buildings(grid: GridContainer) -> void:
	grid.columns = 1 + GameState.cities.size()
	_cell(grid, "Bina", C_MUTED, 16)
	for c in GameState.cities:
		_cell(grid, c["name"], C_MUTED, 16)
	var ids: Array = []
	for building_id in GameData.buildings:
		for c in GameState.cities:
			for plot_id in c["plots"]:
				if c["plots"][plot_id]["building"] == building_id and not ids.has(building_id):
					ids.append(building_id)
	for building_id in ids:
		_cell(grid, GameData.building_name(building_id))
		for i in range(GameState.cities.size()):
			var c: Dictionary = GameState.cities[i]
			var level := GameState.building_level(building_id, i)
			var rising: bool = c.get("queue", []).any(func(j): return j["building"] == building_id)
			_cell(grid, ("%d%s" % [level, " ▲" if rising else ""]) if level > 0 or rising else "—", UiTheme.C_ACCENT if rising else (C_TEXT if level > 0 else C_MUTED))

func _empire_army(grid: GridContainer) -> void:
	grid.columns = 2 + GameState.cities.size()
	_cell(grid, "Birlik", C_MUTED, 16)
	for c in GameState.cities:
		_cell(grid, c["name"], C_MUTED, 16)
	_cell(grid, "Seferde", C_MUTED, 16)
	var away := {}
	for m in GameState.missions:
		if m["kind"] == "attack_in":
			continue
		for key in ["units", "fleet"]:
			for unit_id in m.get(key, {}):
				away[unit_id] = int(away.get(unit_id, 0)) + int(m[key][unit_id])
	var any := false
	for unit_id in GameData.units:
		var counts := []
		var total := int(away.get(unit_id, 0))
		for c in GameState.cities:
			var n := int(c.get("units", {}).get(unit_id, 0))
			counts.append(n)
			total += n
		if total <= 0:
			continue
		any = true
		_cell(grid, GameData.unit_name(unit_id))
		for n in counts:
			_cell(grid, str(n) if n > 0 else "—", C_TEXT if n > 0 else C_MUTED)
		_cell(grid, str(away.get(unit_id, 0)) if away.has(unit_id) else "—", UiTheme.C_ACCENT if away.has(unit_id) else C_MUTED)
	if not any:
		body.add_child(_label("Henüz asker yok. Kışla'da yetiştir.", 19, C_MUTED))
	var bakim := 0.0
	for i in range(GameState.cities.size()):
		bakim += float(GameState.with_city(i, func(): return GameState.upkeep()))
	body.add_child(_label("Bütün ordunun bakımı: %s akçe / saat" % GameState.format_amount(roundi(bakim)), 18, C_MUTED))

# --- Resource details (top bar) ----------------------------------------------

## res: a resource id, or "lux" for the three luxury goods together.
func open_resource(res: String) -> void:
	_resource = res
	_open("resource")

func _fill_resource() -> void:
	var list: Array = ["kahve", "cini", "guherchile"] if _resource == "lux" else [_resource]
	title_label.text = "%s · %s" % ["Lüks kaynaklar" if _resource == "lux" else GameData.resource_name(_resource), GameState.city["name"]]
	for res in list:
		_resource_block(res, list.size() > 1)
	# Every city at a glance.
	if GameState.cities.size() > 1:
		body.add_child(UiTheme.label("Bütün şehirler", 22, UiTheme.C_ACCENT, UiTheme.title_font()))
		var grid := GridContainer.new()
		grid.name = "Cities"
		grid.columns = 1 + list.size()
		grid.add_theme_constant_override("h_separation", 30)
		grid.add_theme_constant_override("v_separation", 4)
		body.add_child(grid)
		grid.add_child(_label("Şehir", 17, C_MUTED))
		for res in list:
			grid.add_child(_label(GameData.resource_name(res), 17, C_MUTED))
		for i in range(GameState.cities.size()):
			grid.add_child(_label(GameState.cities[i]["name"], 19, C_TEXT))
			for res in list:
				var pair: Array = GameState.with_city(i, func(): return [GameState.amount(res), GameState.rate_per_hour(res)])
				grid.add_child(_label("%s  (%s/sa)" % [GameState.format_amount(pair[0]), GameState.format_change(pair[1])], 19, C_TEXT if pair[1] >= 0.0 else C_WARN))

func _resource_block(res: String, heading: bool) -> void:
	if heading:
		body.add_child(UiTheme.label(GameData.resource_name(res), 22, UiTheme.C_ACCENT, UiTheme.title_font()))
	var b := GameState.production_breakdown(res)
	var have := GameState.amount(res)
	var cap := GameState.storage_cap()
	var rows := []
	if res == "akce":
		rows.append(["Hazine", GameState.format_amount(have)])
		rows.append(["Vergi", "%s vatandaş · +%s/sa%s" % [GameState.format_amount(int(b["workers"])), GameState.format_amount(roundi(b["tax"])),
			("  (araştırma %s)" % GameState.format_percent(b["pct"])) if b["pct"] != 0.0 else ""]])
		rows.append(["Asker bakımı", "-%s/sa" % GameState.format_amount(roundi(b["upkeep"]))])
		if b["scholars"] > 0.0:
			rows.append(["Âlim maaşı", "-%s/sa" % GameState.format_amount(roundi(b["scholars"]))])
	else:
		rows.append(["Depoda", "%s / %s" % [GameState.format_amount(have), GameState.format_amount(int(cap))]])
		if res in GameState.city_sites():
			rows.append(["Üretim", "%d işçi · %s/sa temel%s" % [int(b["workers"]), GameState.format_amount(roundi(b["base"])),
				("  ·  %s (araştırma, atölye)" % GameState.format_percent(b["pct"])) if b["pct"] != 0.0 else ""]])
		else:
			rows.append(["Üretim", "Bu adada %s ocağı yok; ticaretle ya da başka şehirden gelir." % GameData.resource_name(res).to_lower()])
		if b["use"] > 0.0:
			rows.append(["Kahve ikramı", "-%s/sa" % GameState.format_amount(roundi(b["use"]))])
		rows.append(["Yağmadan korunan", GameState.format_amount(GameState.safe_amount())])
	if b["corruption"] > 0.0:
		rows.append(["Yolsuzluk", "-%%%d" % roundi(b["corruption"] * 100.0)])
	var net: float = b["net"]
	rows.append(["Saatlik", GameState.format_change(net)])
	if res != "akce" and net > 0.0:
		rows.append(["Dolmasına", "Dolu: üretim boşa gidiyor" if have >= cap else GameState.format_duration(int((cap - have) / net * 3600.0))])
	elif net < 0.0 and have > 0:
		rows.append(["Bitmesine", GameState.format_duration(int(have / -net * 3600.0))])
	var grid := GridContainer.new()
	grid.name = "Detail_" + res
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 4)
	body.add_child(grid)
	for pair in rows:
		grid.add_child(_label(pair[0], 19, C_MUTED))
		var v := _label(pair[1], 19, C_WARN if pair[1].begins_with("Dolu") or (pair[0] == "Saatlik" and net < 0.0) else C_TEXT)
		v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.custom_minimum_size = Vector2(560, 0)
		grid.add_child(v)
	if res != "akce":
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		bar.max_value = cap
		bar.value = have
		body.add_child(bar)
	_resource_tips(res, have >= cap)

## What the player can do about a resource, each with a button that goes there.
func _resource_tips(res: String, full: bool) -> void:
	var tips: Array = []
	if res == "akce":
		tips.append(["Vergiyi boştaki vatandaş öder: işçi sayısını Divan'da ayarla.", "Divan", func(): open_divan("isciler")])
		tips.append(["Araştırmalar (Ölçü ve Tartı, Sarraflık) vergiyi artırır.", "Medrese", func(): open_medrese()])
	else:
		if res in GameState.city_sites():
			tips.append(["Ocağa daha çok işçi ata ya da ocağı bağışla büyüt.", "Ocak", func(): open_site(res)])
		else:
			tips.append(["Bu adada ocağı yok: Bedesten'den al ya da başka şehrinden taşı.", "Bedesten", func(): open_market()])
		if full:
			tips.append(["Depo dolu: Ambar'ı yükselt, fazlasını sat ya da taşı.", "Ambar", func(): _go_building("ambar")])
	_section("Ne yapabilirsin?")
	for t in tips:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var l := _label(t[0], 19, C_TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(l)
		var b := _button(t[1], false)
		b.custom_minimum_size = Vector2(170, 48)
		b.pressed.connect(t[2])
		row.add_child(b)

## Opens the building's page if the city has one, otherwise the free plot list.
func _go_building(building_id: String) -> void:
	var plot := GameState.plot_with(building_id)
	if plot != "":
		open_building(plot)
	else:
		notice.emit("%s henüz yok: boş bir arsaya kur." % GameData.building_name(building_id), false)
		close()

## A friendly empty page: a picture, a title, one sentence and what to do next.
func _empty_state(picture: String, heading: String, text: String, actions: Array) -> void:
	var card: BoxContainer = VBoxContainer.new() if _tall() else HBoxContainer.new()
	card.name = "Empty"
	card.add_theme_constant_override("separation", 24)
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(card)
	var pic := TextureRect.new()
	pic.texture = load(picture)
	pic.custom_minimum_size = Vector2(170, 170)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card.add_child(pic)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(col)
	var head := UiTheme.label(heading, 26, UiTheme.C_ACCENT, UiTheme.title_font())
	col.add_child(head)
	var l := _label(text, 20, C_TEXT)
	if _tall():
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pic.custom_minimum_size = Vector2(200, 200)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	for a in actions:
		var b := _button(a[0], row.get_child_count() == 0)
		b.name = "Empty_" + String(a[0]).replace(" ", "_")
		b.custom_minimum_size = Vector2(190, 52)
		b.pressed.connect(a[1])
		row.add_child(b)
		if _tall():
			b.custom_minimum_size.y = 64
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

# --- Advisors ----------------------------------------------------------------

func open_advisor(advisor: String) -> void:
	_advisor = advisor
	_open("advisor")
	# What he had to tell is now told.
	GameState.mark_news_read(advisor)

func _fill_advisor() -> void:
	title_label.text = "%s · %s" % [Advisors.NAMES[_advisor], Advisors.ROLES[_advisor]]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	body.add_child(top)
	# The advisor himself stands large on the left of the page; no second portrait here.
	if not is_page():
		var portrait := TextureRect.new()
		portrait.texture = load(UiTheme.art_path("res://assets/ui/advisor_%s.svg" % _advisor))
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(96, 96)
		top.add_child(portrait)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	top.add_child(right)
	var tabs := HFlowContainer.new()
	tabs.add_theme_constant_override("h_separation", 8)
	right.add_child(tabs)
	for id in GameState.ADVISORS:
		var tab := _button(Advisors.NAMES[id], id == _advisor)
		tab.name = "Advisor_" + id
		tab.custom_minimum_size = Vector2(170, 52)
		var a: String = id
		tab.pressed.connect(func(): open_advisor(a))
		tabs.add_child(tab)
	if _advisor in ["kethuda", "serasker"]:
		var overview := _button("Genel bakış", false)
		overview.name = "Overview"
		overview.custom_minimum_size = Vector2(200, 50)
		var tab := "buildings" if _advisor == "kethuda" else "army"
		overview.pressed.connect(func(): open_empire(tab))
		right.add_child(overview)
	var w := Advisors.warnings(_advisor)
	var seal: String = {"kethuda":"defter", "serasker":"migfer", "muderris":"kure", "reisulkuttap":"damga"}[_advisor]
	var status := HBoxContainer.new()
	right.add_child(status)
	status.add_child(_thumb(_art(9, seal), 52))
	if w.is_empty():
		status.add_child(_thumb(_art(9, "hazir"), 72))
	status.add_child(UiTheme.label("Şimdi dikkat" if not w.is_empty() else "Her şey yolunda, efendim.", 22, UiTheme.C_ACCENT, UiTheme.title_font()))
	for i in range(w.size()):
		var item: Dictionary = w[i]
		var row := HBoxContainer.new()
		row.name = "Warning_%d" % i
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		row.add_child(_thumb(_art(9, "acil" if item["urgent"] else "bilgi_etiketi"), 72))
		var l := _label(("Acil · " if item["urgent"] else "") + item["text"], 19, C_WARN if item["urgent"] else C_TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var go := _button("Göster", false)
		go.name = "Go"
		go.custom_minimum_size = Vector2(140, 52)
		go.pressed.connect(func(): _advisor_go(item))
		row.add_child(go)
	var items := GameState.news_of(_advisor)
	body.add_child(UiTheme.label("Son haberler", 22, UiTheme.C_ACCENT, UiTheme.title_font()))
	if items.is_empty():
		body.add_child(_label("Henüz haber yok.", 18, C_MUTED))
	for i in range(mini(items.size(), 15)):
		var n: Dictionary = items[i]
		var line := _label("%s%s  ·  %s" % ["● " if not n.get("read", false) else "", n["text"],
			GameState.format_ago(int(GameState.now() - float(n["time"])))], 18, C_TEXT if not n.get("read", false) else C_MUTED)
		line.name = "News_%d" % i
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(760, 0)
		body.add_child(line)

## Takes the player to what a warning is about.
func _advisor_go(item: Dictionary) -> void:
	var i := int(item.get("city", -1))
	if i >= 0 and i != GameState.current and i < GameState.cities.size():
		GameState.switch_city(i)
	match item.get("go", ""):
		"divan":
			open_divan()
		"medrese":
			open_medrese()
		"kahvehane":
			open_kahvehane()
		"missions":
			open_missions()
		"reports":
			open_reports()
		"treaties":
			open_treaties()
		"siege":
			open_siege()
		"towers":
			open_towers()
		"guilds":
			state.open("guilds")
		"island":
			close()
			view_wanted.emit("island")
		_:
			close()
			view_wanted.emit("city")

func open_diplomacy(island_id: String, spot: String) -> void:
	_raid = {"island": island_id, "spot": spot}
	_open("diplomacy")

## To a governor or a player: {"name", "owner", "island", "id", "kind"}.
var _letter_to := {}

func open_letter(to: Dictionary) -> void:
	_letter_to = to
	_open("letter")

## The Sultan's protection: what it does and when it ends.
func open_shield() -> void:
	_open("shield")

## The city or its port is in enemy hands.
func open_siege() -> void:
	_upright.siege.forget()
	_open("siege")

## The town or port of another in our hands, and the governor who rules it for us.
func open_governor(mission_id: String) -> void:
	_upright.vali.show_town(mission_id)
	_open("governor")

## The commanders in our service; one of them, or all.
func open_pashas(id := "") -> void:
	_upright.pasha.show_one(id)
	_open("pashas")

## The great works outside the walls.
func open_works() -> void:
	_open("works")

## The towers inside the wall.
func open_towers() -> void:
	_upright.towers.fresh()
	_open("towers")

## Moving the town on the screen to where its alliance lives.
func open_goc(island := "") -> void:
	_upright.goc.fresh(island)
	_open("goc")

## The home of our alliance: its külliye and the common purse.
func open_yurt(tab := "kulliye") -> void:
	_upright.yurt.fresh(tab)
	_open("yurt")

## The strongholds of the sea, or one of them.
func open_forts(id := "", job := "") -> void:
	_raid = {}
	_raid_counts.clear()
	_upright.forts.fresh(id, job)
	_open("forts")

## Another alliance as a visitor sees it.
func visit_alliance(id: String) -> void:
	open_alliance()
	_alliance.visiting = id
	_rebuild()

## The campaign of conquest: the land under way.
func open_conquest() -> void:
	_raid = {}
	_raid_counts.clear()
	_upright.conquest.show_land()
	_open("conquest")

## What happened in one of the towns and waits for a word.
func open_tale() -> void:
	_open("tale")

## The square of an island and its topics.
func open_square(island_id: String) -> void:
	_upright.meydan.show_island(island_id)
	_open("square")

## The page of one member of the alliance.
func open_ally(owner: String) -> void:
	_upright.ally.show_ally(owner)
	_open("ally")

func open_treaties() -> void:
	_open("treaties")

func open_kahvehane() -> void:
	_open("kahvehane")

## Coffee serving in one line, for the Divan.
## The coffee in a few words, for the Divan tile.
static func coffee_short() -> String:
	if GameState.coffee_max() <= 0:
		return "Kahvehane yok"
	if GameState.coffee_step() <= 0:
		return "İkram yok"
	if not GameState.coffee_serving():
		return "Kahve bitti!"
	return "+%d memnuniyet" % roundi(GameState.coffee_happiness())

static func coffee_text() -> String:
	var step := GameState.coffee_step()
	if GameState.coffee_max() <= 0:
		return "Kahvehane yok"
	if step <= 0:
		return "Yok · Kahvehane'den ikram aç"
	if not GameState.coffee_serving():
		return "Kahve bitti! Ambar boş"
	return "+%d memnuniyet · %s kahve/sa" % [roundi(GameState.coffee_happiness()), _num(GameState.coffee_use_per_hour())]

func _fill_kahvehane() -> void:
	var top := GameState.coffee_max()
	title_label.text = "Kahvehane · Seviye %d" % top
	body.add_child(_label("Halka kahve ikram et: her basamak memnuniyeti +%d artırır, ama saatte daha çok kahve harcar. Kahve biterse ikram durur." % int(GameData.econ("coffee", {}).get("happiness_per_step", 20)), 17, C_MUTED))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	for step in range(top + 1):
		var b := _button(str(step) if step > 0 else "Kapalı", step == GameState.coffee_step())
		b.name = "Coffee_%d" % step
		b.custom_minimum_size = Vector2(118, 64)
		b.tooltip_text = "%s kahve/sa" % _num(GameState.coffee_use(step))
		var s := step
		b.pressed.connect(func():
			GameState.set_coffee(s)
			_rebuild())
		grid.add_child(b)
	var state := _label("", 20, C_TEXT)
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	state.custom_minimum_size = Vector2(760, 0)
	_live_labels["coffee_state"] = state
	body.add_child(state)
	var next := _label("", 17, C_MUTED)
	next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next.custom_minimum_size = Vector2(760, 0)
	_live_labels["coffee_next"] = next
	body.add_child(next)

func _refresh_kahvehane() -> void:
	var step := GameState.coffee_step()
	var use := GameState.coffee_use_per_hour()
	var made := GameState._site_rate("kahve")
	var stock := GameState.amount("kahve")
	var text := "İkram: %s · Memnuniyet +%d · Harcama %s kahve/sa" % [
		"kapalı" if step == 0 else "%d. basamak" % step, roundi(GameState.coffee_happiness()), _num(use)]
	if made > 0.0:
		text += " · Üretim %s/sa" % _num(made)
	var net := made - use
	if step > 0 and not GameState.coffee_serving():
		text += "\nKahve bitti, ikram durdu! Pazardan kahve al ya da kahve adasından taşı."
		_tint(_live_labels["coffee_state"], C_WARN)
	elif step > 0 and net < 0.0:
		text += "\nAmbardaki %s kahve %s yeter." % [GameState.format_amount(stock), GameState.format_duration(int(stock / -net * 3600.0))]
		_tint(_live_labels["coffee_state"], C_TEXT)
	else:
		_tint(_live_labels["coffee_state"], C_TEXT)
	_live_labels["coffee_state"].text = text
	var save := GameState.coffee_save_pct()
	_live_labels["coffee_next"].text = ("Kilerhane harcamayı %%%d azaltıyor." % roundi(save)) if save > 0.0 else "Kilerhane kurarsan kahve harcaması azalır."

var _profile_tab := "profile"

func open_settings(tab := "profile") -> void:
	_profile_tab = tab
	scroll.scroll_vertical = 0
	_open("settings")

# --- Menu, state affairs, plans, routes, black market, rehearsal: scripts/ui/state_page.gd
var state: RefCounted = preload("res://scripts/ui/state_page.gd").new(self)

# --- VIP: scripts/ui/vip_page.gd -------------------------------------------

var _vip: RefCounted = preload("res://scripts/ui/vip_page.gd").new(self)

func open_vip(tab := "") -> void:
	Audio.play("court", -5)
	_vip.tab = tab if tab!="" else "berat"
	_vip._armed = ""
	scroll.scroll_vertical = 0
	_open("vip")

# --- İttifak: scripts/ui/alliance_page.gd ----------------------------------

var _alliance: RefCounted = preload("res://scripts/ui/alliance_page.gd").new(self)

func open_alliance(tab := "") -> void:
	_alliance.tab = tab
	_alliance.visiting = ""
	_alliance.touring = false
	scroll.scroll_vertical = 0
	_open("alliance")
	if Alliance.remote():
		await Alliance.refresh()

# --- Görevler: günün üç işi ve başarılar ------------------------------------

var _feast_shop := preload("res://scripts/ui/feast_shop.gd").new(self)
var _tasks_tab := "gunluk"

func open_tasks(tab := "") -> void:
	_feast_shop.armed = ""
	if tab != "":
		_tasks_tab = tab
	elif GameState.can_claim_tasks() or GameState.rewards_waiting() == 0 or not GameState.tasks_done():
		_tasks_tab = "gunluk"
	else:
		_tasks_tab = "basari"
	_open("tasks")

static func _medal(id: String) -> Texture2D:
	if id.begins_with("victory"):
		return _art(10, "zafer")
	if id == "colony" or id.begins_with("cities"):
		return _art(8, "nisan_deniz")
	if id.begins_with("trained"):
		return _art(9, "migfer")
	if id.begins_with("research"):
		return _art(8, "nisan_ilim")
	if id.begins_with("divan") or id.begins_with("builds"):
		return _art(8, "nisan_insaat")
	return UiTheme.icon("odul")

func _fill_tasks() -> void:
	title_label.text = "Görevler"
	var waiting := 0
	for a in GameState.achievement_list():
		if a["done"] and not a["claimed"]:
			waiting += 1
	body.add_child(_tab_row([["gunluk", "Günlük"], ["festival", "Şenlik"], ["basari", "Başarılar" + (" (%d)" % waiting if waiting > 0 else "")]],
		_tasks_tab, func(id: String):
			_tasks_tab = id
			_rebuild()))
	if _tasks_tab == "festival":
		_season_card()
		var event := GameState.festival()
		var header := _band("Festival")
		header.add_child(_thumb(UiTheme.icon(event.icon), 68))
		var description := _label("%s  ·  %d puan\n%s  ·  %s" % [event.title, event.points, event.goal, "25 kereste = 1 puan" if event.key == "donated" else "%d puan" % event.weight], 21, UiTheme.C_ACCENT)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(description)
		var left := _label("", 18, C_MUTED)
		header.add_child(left)
		_live_labels["festival"] = left
		_live_labels["event_week"] = event.week
		_live_labels["event_points"] = event.points
		for i in GameState.FESTIVAL_STEPS.size():
			var need: int = GameState.FESTIVAL_STEPS[i]
			var tier := i
			var claimed: bool = (event.claimed & (1 << tier)) != 0
			body.add_child(_goal_row("Milestone%d" % tier, load("res://assets/ui/divan/%s.webp" % ["bronz", "gumus", "altin"][tier]), ["Bronz", "Gümüş", "Altın"][tier], mini(event.points, need), need, {"akce":need * 40}, "claimed" if claimed else ("ready" if event.points >= need else "open"), func():
				if GameState.claim_festival(event.week, tier):
					Audio.play("reward")
				_rebuild()))
		_feast_shop.fill_rest(body)
		return
	if _tasks_tab == "basari":
		var ready := GameState.achievement_list().filter(func(a): return a["done"] and not a["claimed"])
		if ready.size() > 1:
			var all := _button("Hepsini al · %d ödül" % ready.size(), true)
			all.name = "ClaimAll"
			all.custom_minimum_size.y = 64
			all.pressed.connect(func():
				var sum := {}
				for a in ready:
					var got := GameState.claim_achievement(a["id"])
					for res in got:
						sum[res] = int(sum.get(res, 0)) + int(got[res])
				Audio.play("reward")
				notice.emit("Başarı ödülleri: " + cost_text(sum), false)
				_rebuild())
			body.add_child(all)
		for a in GameState.achievement_list():
			body.add_child(_goal_row("Ach_" + a["id"], _medal(a["id"]), a["text"], a["have"], a["need"], a["reward"],
				"claimed" if a["claimed"] else ("ready" if a["done"] else "open"), func():
					var got := GameState.claim_achievement(a["id"])
					if not got.is_empty():
						Audio.play("reward")
						notice.emit("Başarı ödülü: " + cost_text(got), false)
						_rebuild()))
		return
	if GameState.chest_left() >= 0.0:
		var coming := _band("WelcomeChest")
		coming.add_child(_thumb(preload("res://assets/ui/iznik_07/sandik.webp"), 60))
		var about := _label("", 21, UiTheme.C_ACCENT)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		coming.add_child(about)
		_live_labels["welcome_chest"] = about
	for t in GameState.day_tasks():
		var tex: Texture2D = UiTheme.resource_icon(t["icon"]) if t["icon"] in ["akce", "kereste", "mermer"] else UiTheme.icon(t["icon"])
		body.add_child(_goal_row("Task_" + t["id"], tex, t["text"], t["have"], t["need"], {}, "done" if t["done"] else "open", Callable()))
	# The day's chest: opens when all three are done.
	var chest := PanelContainer.new()
	chest.name = "Chest"
	chest.add_theme_stylebox_override("panel", UiTheme.frame("card"))
	body.add_child(chest)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	chest.add_child(h)
	var pic := TextureRect.new()
	pic.texture = preload("res://assets/ui/iznik_07/hazine.webp") if GameState.tasks.get("claimed", false) else preload("res://assets/ui/iznik_07/sandik.webp")
	pic.custom_minimum_size = Vector2(84, 84)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(pic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var claimed := bool(GameState.tasks.get("claimed", false))
	var head := UiTheme.label("Günün sandığı" if not claimed else "Sandık açıldı · yarın yeni görevler", 24, Color("3b2412"), UiTheme.title_font())
	v.add_child(head)
	v.add_child(UiTheme.cost_row(GameState.task_reward(), 22, -1, false, true))
	var open := _button("Sandığı aç" if not claimed else "Yarın", true)
	open.name = "ClaimTasks"
	open.disabled = not GameState.can_claim_tasks()
	open.custom_minimum_size = Vector2(200, 64)
	open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	open.pressed.connect(func():
		var got := GameState.claim_tasks()
		if not got.is_empty():
			Vip.chest_opened()
			Audio.play("reward")
			notice.emit("Sandıktan çıkan: %s, %d Tuğra, %d himmet" % [cost_text(got), GameState.chest_tugra(), int(GameData.realm["guilds"]["earn"]["chest"])], false)
			_rebuild())
	h.add_child(open)
	if not claimed and not GameState.can_claim_tasks():
		var pulse := pic.create_tween().set_loops()
		pic.pivot_offset = Vector2(42, 42)
		pulse.tween_property(pic, "rotation", 0.08, 0.5)
		pulse.tween_property(pic, "rotation", -0.08, 0.5)

## The feast of the year: what it brings, today's present and the prize for coming often.
func _season_card() -> void:
	var s := GameState.season()
	if s.is_empty():
		var next: Array = GameState.Season.next(GameState.now())
		if not next.is_empty():
			var soon := _band("NextSeason")
			soon.add_child(_thumb(UiTheme.icon("takvim"), 52))
			soon.add_child(_label("Sıradaki dönem: %s · %d gün sonra" % [next[0]["name"], ceili((next[1] - GameState.now()) / 86400.0)], 20, C_MUTED))
		return
	var state := GameState.season_state()
	var head := _band("Season")
	head.add_child(_thumb(UiTheme.icon("takvim"), 68))
	var effects := []
	for key in s["effects"]:
		effects.append("%s %s%d" % [state_names().get(key, key), "%" if String(key).ends_with("_pct") else "", absi(int(s["effects"][key]))] + (" az" if int(s["effects"][key]) < 0 else " çok"))
	var about := _label("%s  ·  %s kaldı\n%s\n%s" % [s["name"], GameState.format_span(ceili(s["ends"] - GameState.now())), s["text"], ", ".join(effects)], 21, UiTheme.C_ACCENT)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(about)
	body.add_child(_goal_row("SeasonGift", preload("res://assets/ui/iznik_07/sandik.webp"), "%s: her gün bir tane" % s["gift"], 1 if state["taken"] else 0, 1,
		GameState.season_gift(), "claimed" if state["taken"] else "ready", func(): _take_season(GameState.claim_season(), s["gift"])))
	body.add_child(_goal_row("SeasonPrize", preload("res://assets/ui/iznik_07/hazine.webp"), "%d gün uğra  ·  +%d Tuğra" % [int(s["days"]), int(s["tugra"])], mini(state["days"], int(s["days"])), int(s["days"]),
		GameState.season_prize(), "claimed" if state["prize"] else ("ready" if GameState.can_claim_season_prize() else "open"), func(): _take_prize(s)))
	_feast_shop.fill(body)

func _take_prize(s: Dictionary) -> void:
	var got := GameState.claim_season_prize()
	if not got.is_empty():
		Vip.feast_prize(s["id"])
	_take_season(got, s["name"])

func _take_season(got: Dictionary, what: String) -> void:
	if not got.is_empty():
		Audio.play("reward")
		notice.emit("%s: %s" % [what, cost_text(got)], false)
	_rebuild()

static func state_names() -> Dictionary:
	return load("res://scripts/ui/state_page.gd").EFFECTS

## One goal: picture, what to do, a bar with have/need, its reward and its state
## (open, done, ready to claim with a button, or claimed).
func _goal_row(node_name: String, tex: Texture2D, text: String, have: int, need: int, reward: Dictionary, state: String, claim: Callable) -> PanelContainer:
	var row := PanelContainer.new()
	row.name = node_name
	row.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	if state == "claimed":
		row.modulate = Color(1, 1, 1, 0.6)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	row.add_child(h)
	var pic := TextureRect.new()
	pic.texture = tex
	pic.custom_minimum_size = Vector2(52, 52)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(pic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UiTheme.label(text, 22, C_TEXT, UiTheme.bold_font()))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	v.add_child(line)
	var bar := ProgressBar.new()
	bar.name = "Progress"
	bar.show_percentage = false
	bar.max_value = need
	bar.value = have
	bar.custom_minimum_size = Vector2(180, 16)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", UiTheme.painted(preload("res://assets/ui/iznik_07/ilerleme_bos.webp"), [4, 3, 4, 3], [0, 0, 0, 0]))
	bar.add_theme_stylebox_override("fill", UiTheme.painted(preload("res://assets/ui/iznik_07/ilerleme_dolu.webp"), [4, 3, 4, 3], [0, 0, 0, 0]))
	line.add_child(bar)
	line.add_child(UiTheme.label("%s / %s" % [GameState.format_amount(have), GameState.format_amount(need)], 18, C_MUTED, UiTheme.bold_font()))
	if not reward.is_empty():
		v.add_child(UiTheme.cost_row(reward, 18, -1, true, true))
	match state:
		"ready":
			var b := _button("Ödülü al", true)
			b.name = "Claim"
			b.custom_minimum_size = Vector2(160, 58)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(claim)
			h.add_child(b)
		"done", "claimed":
			var ok := TextureRect.new()
			ok.texture = UiTheme.icon("onay")
			ok.custom_minimum_size = Vector2(48, 48)
			ok.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ok.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ok.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(ok)
	return row

func open_daily() -> void:
	_open("daily")

func _fill_daily() -> void:
	var today := GameState.daily_day()
	var open := GameState.can_claim_daily()
	title_label.text = "Günlük Ödül"
	body.add_child(_label("Her gün gel, ödülün büyüsün. Bir gün kaçırırsan seri baştan başlar." if open
		else "Bugünkü ödülünü aldın. Yarın yine bekleriz.", 18, C_MUTED))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 6)
	body.add_child(grid)
	for i in range(GameState.daily_rewards().size()):
		var day := i + 1
		var current := day == today and open
		var taken := day < today or (day == today and not open)
		var art := "alindi" if taken else ("bugun" if current else "bekliyor")
		var tile := PanelContainer.new()
		tile.name = "Day_%d" % day
		tile.custom_minimum_size = Vector2(104, 164)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", UiTheme.painted(load("res://assets/ui/iznik_07/%s.webp" % art), [8, 37, 8, 9], [5, 3, 5, 6]))
		grid.add_child(tile)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		tile.add_child(v)
		var heading := UiTheme.label("%d. gün" % day, 20, UiTheme.C_ACCENT if current else C_TEXT, UiTheme.bold_font())
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.custom_minimum_size.y = 36
		v.add_child(heading)
		var amounts := VBoxContainer.new()
		amounts.size_flags_vertical = Control.SIZE_EXPAND_FILL
		amounts.alignment = BoxContainer.ALIGNMENT_CENTER
		amounts.add_theme_constant_override("separation", 0)
		v.add_child(amounts)
		var rewards := GameState.daily_reward(day)
		for key in rewards:
			var single := {}
			single[key] = rewards[key]
			var amount := UiTheme.cost_row(single, 20, -1, true, true)
			amount.alignment = BoxContainer.ALIGNMENT_CENTER
			amount.tooltip_text = GameData.resource_name(key)
			amounts.add_child(amount)
		var status := _label("Alındı" if taken else ("Bugün" if current else "Sırada"), 20, UiTheme.C_ACCENT if current else C_MUTED)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(status)
	var claim := _button("Ödülü al" if open else "Yarın gel", true)
	claim.name = "ClaimDaily"
	claim.disabled = not open
	claim.custom_minimum_size = Vector2(260, 64)
	claim.pressed.connect(func():
		var reward := GameState.claim_daily()
		if not reward.is_empty():
			notice.emit("Ödül alındı: " + cost_text(reward), false)
		close())
	body.add_child(claim)

func _fill_settings() -> void:
	title_label.text = "Profil ve ayarlar"
	body.add_child(_tab_row([["profile", "Profil"], ["crest", "Arma"], ["ledger", "Tuğra"], ["options", "Ayarlar"]], _profile_tab, open_settings))
	var start := body.get_child_count()
	# Profile: the medallion large, the level and where the points come from.
	var lv := GameState.player_level()
	var top := HBoxContainer.new()
	top.name = "ProfileCard"
	top.add_theme_constant_override("separation", 18)
	body.add_child(top)
	var big := Avatar.new()
	big.name = "BigAvatar"
	big.custom_minimum_size = Vector2(130, 130)
	big.emblem = GameState.my_banner()["emblem"]
	big.color = GameState.flag_color()
	big.level = int(lv["level"])
	top.add_child(big)
	var who := VBoxContainer.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_theme_constant_override("separation", 6)
	top.add_child(who)
	var name_label := UiTheme.title(GameState.full_name(), 30)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_color_override("font_color", Color("f3d58a"))
	who.add_child(name_label)
	who.add_child(_label("Seviye 99 · En yüksek rütbe" if int(lv["level"]) >= 99 else "Seviye %d  ·  sonraki seviyeye %s puan" % [lv["level"], GameState.format_amount(maxi(0, int(lv["need"]) - int(lv["have"])))], 19, C_TEXT))
	var bar := ProgressBar.new()
	bar.name = "LevelBar"
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.value = float(lv["progress"])
	bar.custom_minimum_size = Vector2(0, 14)
	bar.add_theme_stylebox_override("fill", UiTheme.box(UiTheme.C_TURQ, UiTheme.C_TURQ, 0, 6))
	who.add_child(bar)
	var score := GameState.score()
	var tiles := HBoxContainer.new()
	tiles.name = "Score"
	tiles.add_theme_constant_override("separation", 8)
	who.add_child(tiles)
	for entry in [["divan", "Binalar", score["buildings"]], ["ilim", "İlim", score["research"]], ["harp", "Ordu", score["army"]], ["sancak", "Şehirler", score["cities"]]]:
		tiles.add_child(_stat_tile(entry[0], entry[1], GameState.format_amount(int(entry[2]))))
	var progress := _label("Her yeni seviyede %d Tuğra kazanırsın. 5. ve 10. seviyelerde Başarılar bölümünde ayrıca kaynak ödülü açılır." % GameState.TUGRA_PER_LEVEL, 19, C_TEXT)
	progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(progress)
	var reward := _button("Ödülü al · %d Tuğra" % GameState.pending_tugra() if GameState.pending_tugra() > 0 else "Seviye ödülleri alındı", true)
	reward.name = "ClaimLevel"
	reward.disabled = GameState.pending_tugra() == 0
	reward.pressed.connect(func():
		var err: String = await Vip.claim_level()
		if err == "":
			Audio.play("reward")
			open_settings("ledger")
		else:
			notice.emit(err, true))
	body.add_child(reward)
	var score_help := _label("Puanın bina seviyeleri, araştırmalar, şehirler ve şehirdeki birliklerden hesaplanır. Ordu sefere çıktığında puanın düşebilir. Her seviyenin ödülü bir kez alınır.", 17, C_MUTED)
	score_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(score_help)
	_name_row("PlayerName", "Adın", GameState.profile["name"], func(t: String): return GameState.set_player_name(t))
	_name_row("CityName", "Şehrin adı", GameState.city["name"], func(t: String): return GameState.rename_city(GameState.current, t))
	_profile_section(start, "profile")
	start = body.get_child_count()
	# Arma: the symbol on the medallion and on your banners.
	var preview := HBoxContainer.new()
	preview.add_theme_constant_override("separation", 18)
	var badge := Avatar.new()
	badge.custom_minimum_size = Vector2(92, 92)
	badge.emblem = big.emblem
	badge.color = big.color
	badge.level = big.level
	preview.add_child(badge)
	preview.add_child(_label("%s  ·  %s" % [GameState.profile["name"], GameState.EMBLEM_NAMES.get(big.emblem, big.emblem)], 23, UiTheme.C_ACCENT))
	body.add_child(preview)
	body.add_child(_label("Arma ve sancak rengi seçtiğinde otomatik kaydedilir.", 18, C_MUTED))
	_own_arma_card()
	var emblems := HFlowContainer.new()
	emblems.name = "Emblems"
	emblems.add_theme_constant_override("h_separation", 8)
	emblems.add_theme_constant_override("v_separation", 8)
	body.add_child(emblems)
	for id in GameState.EMBLEMS:
		var b := Button.new()
		b.name = "Emblem_" + id
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(72, 72)
		b.tooltip_text = GameState.EMBLEM_NAMES.get(id, id)
		var pic := Avatar.new()
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.emblem = id
		pic.color = GameState.flag_color()
		pic.chosen = id == big.emblem
		b.add_child(pic)
		var chosen_id: String = id
		b.pressed.connect(func():
			GameState.set_emblem(chosen_id)
			_rebuild())
		emblems.add_child(b)
	body.add_child(_label("Sancak rengi", 20, C_MUTED))
	var flags := HFlowContainer.new()
	flags.name = "Flags"
	flags.add_theme_constant_override("h_separation", 10)
	flags.add_theme_constant_override("v_separation", 10)
	body.add_child(flags)
	for i in range(GameState.FLAG_COLORS.size()):
		var b := Button.new()
		b.name = "Flag_%d" % i
		b.custom_minimum_size = Vector2(52, 52)
		b.focus_mode = Control.FOCUS_NONE
		var chosen: bool = i == int(GameState.profile["flag"])
		b.add_theme_stylebox_override("normal", UiTheme.box(Color(GameState.FLAG_COLORS[i]), Color("ffe28a") if chosen else Color("0b1629"), 5 if chosen else 2, 26))
		b.add_theme_stylebox_override("hover", UiTheme.box(Color(GameState.FLAG_COLORS[i]), Color("ffe28a"), 3, 26))
		b.add_theme_stylebox_override("pressed", UiTheme.box(Color(GameState.FLAG_COLORS[i]), Color("ffe28a"), 5, 26))
		var index := i
		b.pressed.connect(func():
			GameState.set_flag(index)
			_rebuild())
		flags.add_child(b)
	_profile_section(start, "crest")
	start = body.get_child_count()
	var help := _button("Yardım ve ansiklopedi", true)
	help.name = "Help"
	help.custom_minimum_size = Vector2(320, 56)
	help.pressed.connect(func(): open_help("guide"))
	body.add_child(help)
	# Sound.
	body.add_child(UiTheme.label("Ses", 23, UiTheme.C_ACCENT, UiTheme.title_font()))
	for entry in [["Sfx", "Ses efektleri", Audio.sfx_on], ["Music", "Müzik ve liman sesi", Audio.music_on]]:
		var key: String = entry[0]
		_toggle_row(entry[0], entry[1], entry[2], func():
			if key == "Sfx":
				Audio.set_sfx(not Audio.sfx_on)
			else:
				Audio.set_music(not Audio.music_on))
	_toggle_row("Buzz", "Titreşim", Audio.buzz_on, func(): Audio.set_buzz(not Audio.buzz_on))
	_toggle_row("Saver", "Pil tasarrufu (daha az kare)", DayLight.saver, func(): DayLight.set_saver(not DayLight.saver))
	_toggle_row("ChatStrip", "Ekranda sohbet şeridi", GameState.talk.data["strip"], func(): GameState.talk.show_strip(not GameState.talk.data["strip"]))
	_toggle_row("DayLight", "Gece, gündüz ve yağmur", DayLight.on, func(): DayLight.set_on(not DayLight.on))
	# Notifications.
	body.add_child(UiTheme.label("Bildirimler", 23, UiTheme.C_ACCENT, UiTheme.title_font()))
	for entry in [["build", "İnşaat ve talim bitince"], ["attack", "Şehrine saldırı gelirken"], ["daily", "Günlük ödül hazır olunca"]]:
		var key: String = entry[0]
		_toggle_row("Notify_" + key, entry[1], GameState.profile["notify"][key], func():
			GameState.set_notify(key, not GameState.profile["notify"][key]))
	body.add_child(_label("Telefon bildirimleri Play Store sürümüyle çalışacak; seçimlerin şimdiden saklanıyor.", 16, C_MUTED))
	# About, privacy, reset.
	body.add_child(UiTheme.label("Hakkında", 23, UiTheme.C_ACCENT, UiTheme.title_font()))
	var played := int(GameState.now() - GameState.created_at)
	body.add_child(_label("Payitaht · sürüm %s · %s kuruldun" % [ProjectSettings.get_setting("application/config/version", "0.1"), GameState.format_ago(played)], 18, C_TEXT))
	var policy := _button("Gizlilik politikası", false)
	policy.name = "Policy"
	policy.custom_minimum_size = Vector2(260, 58)
	policy.pressed.connect(func(): open_help("gizlilik"))
	body.add_child(policy)
	var net := get_node_or_null("/root/Online")
	var has_account: bool = net != null and net.enabled()
	var privacy := _label("Oyunu sıfırlarsan hesabın ve sunucudaki her şeyin de silinir. Geri alınamaz." if has_account else "Oyunun kaydı bu telefonda durur. Uygulamayı ya da verilerini silersen ilerlemen de gider.", 17, C_MUTED)
	privacy.name = "Privacy"
	privacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	privacy.custom_minimum_size = Vector2(760, 0)
	body.add_child(privacy)
	var ask := "Hesabımı ve oyunumu sil" if has_account else "Oyunu sıfırla"
	var reset := _button(ask, false)
	reset.name = "Reset"
	reset.custom_minimum_size = Vector2(260, 58)
	reset.pressed.connect(func():
		if reset.text == ask:
			reset.text = "Emin misin? Her şey silinir"
			reset.add_theme_color_override("font_color", C_WARN)
		else:
			reset.disabled = true
			if net and not await net.delete_account():
				reset.disabled = false
				notice.emit("Sunucuya ulaşılamadı, hesabın duruyor. Biraz sonra yine dene.", true)
				return
			GameState.new_game()
			GameState.save_game()
			close()
			get_tree().change_scene_to_file("res://scenes/boot.tscn"))
	body.add_child(reset)
	_coming_soon()
	_profile_section(start, "options")
	if _profile_tab == "ledger":
		_fill_ledger()

## What is built but still locked (data/features.json and the server's switch).
func _coming_soon() -> void:
	var soon: Array = Social.coming_soon()
	if soon.is_empty():
		return
	_section("Yakında")
	var list := VBoxContainer.new()
	list.name = "ComingSoon"
	list.add_theme_constant_override("separation", 4)
	body.add_child(list)
	for f in soon:
		var row := HBoxContainer.new()
		row.name = "Soon_" + String(f["id"])
		row.add_theme_constant_override("separation", 10)
		var lock := TextureRect.new()
		lock.texture = UiTheme.icon("kilit")
		lock.custom_minimum_size = Vector2(28, 28)
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(lock)
		var name_label := _label(String(f["name"]), 19, UiTheme.C_ACCENT)
		name_label.custom_minimum_size = Vector2(230, 0)
		row.add_child(name_label)
		var about := _label(String(f["about"]), 17, C_MUTED)
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(about)
		list.add_child(row)

## The Hünkâr Beratı: his own picture on the sancak.
func _own_arma_card() -> void:
	var row := HBoxContainer.new()
	row.name = "OwnArma"
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var on := GameState.own_arma()
	var pic := _thumb(GameState.OwnArma.texture() if on else UiTheme.icon("odul"), 76)
	row.add_child(pic)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	v.add_child(UiTheme.label("Kendi sancağın", 23, UiTheme.C_ACCENT, UiTheme.title_font()))
	var why := _label("Hünkâr Beratı sahipleri telefondan kendi resmini sancağına koyar." if not GameState.berat_active() else "Resmin ortası kare kesilir. Uygunsuz resimler kaldırılır.", 18, C_MUTED)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(why)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	v.add_child(buttons)
	if not GameState.berat_active():
		var get_one := _button("Berat'a bak", true)
		get_one.name = "GetBerat"
		get_one.custom_minimum_size = Vector2(190, 54)
		get_one.pressed.connect(func(): open_vip())
		buttons.add_child(get_one)
		return
	var pick := _button("Resmi değiştir" if on else "Resim seç", true)
	pick.name = "PickArma"
	pick.custom_minimum_size = Vector2(190, 54)
	pick.pressed.connect(_pick_arma)
	buttons.add_child(pick)
	if on:
		var drop := _button("Kaldır", false)
		drop.name = "DropArma"
		drop.custom_minimum_size = Vector2(120, 54)
		drop.pressed.connect(func():
			GameState.drop_own_arma()
			_rebuild())
		buttons.add_child(drop)

func _pick_arma() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		notice.emit("Bu telefonda resim seçilemiyor", true)
		return
	# On Android the phone's own picker hands over just this one file: no permission is asked.
	DisplayServer.file_dialog_show("Sancağın için bir resim seç", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
		PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp;Resimler;image/png,image/jpeg,image/webp"]),
		func(ok: bool, paths: PackedStringArray, _filter: int):
			if ok and not paths.is_empty():
				take_arma.call_deferred(paths[0])
			else:
				notice.emit.call_deferred("Resim seçilmedi", true))

func take_arma(path: String) -> void:
	var why := GameState.set_own_arma(FileAccess.get_file_as_bytes(path))
	notice.emit(why if why != "" else "Sancağın artık senin resminle dalgalanıyor!", why != "")
	if why == "" and visible and _mode == "settings":
		_rebuild()

## Where the page is closed: the first lesson points there.
func close_rect() -> Rect2:
	var b: Control = card.find_child("CloseButton", true, false)
	return b.get_global_rect() if b and b.is_visible_in_tree() else Rect2()

func _profile_section(first: int, tab: String) -> void:
	for i in range(first, body.get_child_count()):
		body.get_child(i).visible = _profile_tab == tab

func _fill_ledger() -> void:
	if _mode == "settings":
		var go := _button("Hünkâr Beratı, fermanlar ve rütbe", true)
		go.name = "OpenVip"
		go.icon = UiTheme.icon("odul")
		go.expand_icon = true
		go.add_theme_constant_override("icon_max_width", 30)
		go.custom_minimum_size = Vector2(0, 60)
		go.pressed.connect(func(): open_vip("berat"))
		body.add_child(go)
	if _mode == "settings":
		var purse := HBoxContainer.new()
		purse.add_child(_thumb(preload("res://assets/ui/iznik_07/muhur.webp"), 74))
		purse.add_child(_label("  %d Tuğra" % GameState.profile["tugra"], 24, UiTheme.C_ACCENT))
		body.add_child(purse)
		body.add_child(_label("Başlangıçta 20 Tuğra; her yeni seviyede 5, günün sandığında 2 Tuğra.", 18, C_MUTED))
	body.add_child(UiTheme.title("Divan Defteri", 26))
	var details := _label("Şehirlerinin saatlik net akçe, kereste ve mermer üretimini tek ekranda karşılaştır. Dolan depoları gör.", 20, C_TEXT)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(details)
	if not GameState.ledger_active():
		var activate := _button("7 gün aç · %d Tuğra  (Hünkâr Beratı'na dahil)" % GameState.LEDGER_COST, true)
		activate.name = "ActivateLedger"
		activate.disabled = int(GameState.profile["tugra"]) < GameState.LEDGER_COST
		if activate.disabled:
			activate.text = "Yetersiz Tuğra · Profildeki ödülleri kontrol et"
		activate.pressed.connect(func():
			var err: String = await Vip.buy("ledger_7")
			if err == "":
				_rebuild()
			else:
				notice.emit(err, true))
		body.add_child(activate)
		return
	var timer := _label("", 19, UiTheme.C_TURQ)
	_live_labels["ledger_time"] = timer
	body.add_child(timer)
	for i in range(GameState.cities.size()):
		var line := _label("", 19, C_TEXT)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(line)
		_live_labels["ledger_%d" % i] = line
	_ledger_tick = -1

var _ledger_tick := -1

func _refresh_ledger() -> void:
	var tick := int(GameState.now())
	if tick == _ledger_tick:
		return
	_ledger_tick = tick
	if not GameState.ledger_active():
		_rebuild()
		return
	var left := GameState.ledger_left()
	_live_labels["ledger_time"].text = "Etkin · Sadrazam rütbesiyle kalıcı" if left < 0 else "Etkin · Kalan süre " + GameState.format_span(left) + ("  (Berat ile)" if GameState.berat_active() else "")
	for i in range(GameState.cities.size()):
		var key := "ledger_%d" % i
		if not _live_labels.has(key):
			_rebuild()
			return
		_live_labels[key].text = GameState.with_city(i, func():
			var full: Array[String] = []
			for res in ["kereste", "mermer", "kahve", "cini", "guherchile"]:
				if GameState.amount(res) >= GameState.storage_cap():
					full.append(GameData.resource_name(res))
			return "%s   ·   Akçe %+.0f   ·   Kereste %+.0f   ·   Mermer %+.0f%s" % [GameState.city["name"], GameState.rate_per_hour("akce"), GameState.rate_per_hour("kereste"), GameState.rate_per_hour("mermer"), "   ·   Depo dolu (" + ", ".join(full) + ")" if not full.is_empty() else ""])

## A small tile: picture on top, a number, and a word under it.
func _stat_tile(icon_id: String, caption: String, value: String, tex: Texture2D = null) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.name = "Tile_" + icon_id
	tile.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	tile.add_child(v)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	var pic := TextureRect.new()
	pic.texture = tex if tex else UiTheme.icon(icon_id)
	pic.custom_minimum_size = Vector2(34, 34)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(pic)
	var number := UiTheme.label(value, 24, Color("fff3df"), UiTheme.bold_font())
	number.name = "Value"
	UiTheme.outline(number, 5)
	h.add_child(number)
	var word := UiTheme.label(caption, 16, C_MUTED)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(word)
	return tile

func _toggle_row(node_name: String, text: String, on: bool, flip: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	body.add_child(row)
	var symbol: Texture2D = preload("res://assets/ui/iznik_07/fener.webp")
	if node_name == "Sfx":
		symbol = UiTheme.icon("ses")
	elif node_name == "Music":
		symbol = preload("res://assets/ui/iznik_07/ud.webp")
	row.add_child(_thumb(symbol, 36))
	var l := UiTheme.label(text, 21, C_TEXT, UiTheme.bold_font())
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := _button("Açık" if on else "Kapalı", on)
	b.name = node_name
	b.custom_minimum_size = Vector2(160, 56)
	b.pressed.connect(func():
		flip.call()
		_rebuild())
	row.add_child(b)

func _name_row(node_name: String, text: String, value: String, apply: Callable) -> void:
	var row := HBoxContainer.new()
	row.name = node_name
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var l := _label(text, 20, C_MUTED)
	l.custom_minimum_size = Vector2(200, 0)
	row.add_child(l)
	var edit := LineEdit.new()
	edit.name = "Edit"
	edit.text = value
	edit.max_length = GameState.NAME_MAX
	edit.custom_minimum_size = Vector2(360, 52)
	edit.add_theme_font_size_override("font_size", 21)
	row.add_child(edit)
	var save := _button("Kaydet", false)
	save.name = "Save"
	save.custom_minimum_size = Vector2(150, 52)
	save.pressed.connect(func():
		if apply.call(edit.text):
			notice.emit("Kaydedildi", false)
			_rebuild()
		else:
			notice.emit("%d–%d harf olmalı ve başka bir şehrin adı olmamalı" % [GameState.NAME_MIN, GameState.NAME_MAX], true))
	row.add_child(save)

func _fill_quest() -> void:
	var q := GameState.current_quest()
	title_label.text = "Vezir'in tavsiyesi"
	if q.is_empty():
		body.add_child(_label("Bütün tavsiyeleri yerine getirdin. Devlet artık senin ellerinde!", 21, C_TEXT))
		return
	body.add_child(UiTheme.label(q["title"], 26, UiTheme.C_ACCENT, UiTheme.title_font()))
	var text := _label("“%s”\n— %s" % [q["text"], GameData.advisor], 20, C_TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(780, 0)
	body.add_child(text)
	var progress := _label("", 21, C_MUTED)
	_live_labels["quest_progress"] = progress
	body.add_child(progress)
	body.add_child(_label("Ödül: " + cost_text(q.get("reward", {})), 21, UiTheme.C_ACCENT))
	var claim := _button("Ödülü al", true)
	claim.name = "Claim"
	claim.custom_minimum_size = Vector2(240, 64)
	claim.pressed.connect(func():
		var reward := cost_text(GameState.current_quest().get("reward", {}))
		if GameState.claim_quest():
			notice.emit("Ödül alındı: " + reward, false)
			_rebuild())
	body.add_child(claim)
	_live_labels["claim"] = claim
	body.add_child(_label("%d. tavsiye / %d" % [GameState.quest_step + 1, GameData.quests.size()], 16, C_MUTED))

func _fill_diplomacy() -> void:
	var n := GameState.neighbor_at(_raid["island"], _raid["spot"])
	var owner: String = n.get("owner", "")
	title_label.text = "Diplomasi · %s" % n.get("city", "")
	body.add_child(_label("Vali: %s · Seviye %d · %s" % [owner, int(n.get("level", 1)), GameData.island_data(_raid["island"]).get("name", "")], 21, C_TEXT))
	var relation := _label("", 21, C_MUTED)
	_live_labels["relation"] = relation
	body.add_child(relation)
	body.add_child(UiTheme.label("Kültür anlaşması", 23, UiTheme.C_ACCENT, UiTheme.title_font()))
	body.add_child(_label("Her anlaşma bütün şehirlerinde memnuniyeti +%d artırır. Yer sayısını Kervansaray belirler." % int(GameData.econ("diplomacy", {}).get("treaty_happiness", 12)), 16, C_MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var treaty := _button("", true)
	treaty.name = "Treaty"
	treaty.custom_minimum_size = Vector2(300, 60)
	treaty.pressed.connect(func():
		if GameState.has_treaty(owner):
			GameState.cancel_treaty(owner)
			notice.emit("Anlaşma bozuldu", true)
		else:
			var result := GameState.propose_treaty(owner, n.get("city", ""))
			notice.emit("Anlaşma imzalandı" if result == GameState.Diplo.OK else diplo_text(result), result != GameState.Diplo.OK)
		_rebuild())
	row.add_child(treaty)
	_live_labels["treaty"] = treaty
	var treaty_state := _label("", UiTheme.SIZE_SMALL, C_MUTED)
	treaty_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(treaty_state)
	_live_labels["treaty_state"] = treaty_state
	body.add_child(UiTheme.label("Hafiye", 23, UiTheme.C_ACCENT, UiTheme.title_font()))
	var spy_row := HBoxContainer.new()
	spy_row.add_theme_constant_override("separation", 12)
	body.add_child(spy_row)
	var spy := _button("Hafiye gönder", false)
	spy.name = "Spy"
	spy.custom_minimum_size = Vector2(300, 60)
	spy.pressed.connect(func():
		var result := GameState.send_spy(_raid["island"], _raid["spot"])
		if result == GameState.Mission.OK:
			notice.emit("Hafiye yola çıktı", false)
			close()
		else:
			notice.emit("Önce Hafiyehane'de hafiye yetiştir" if result == GameState.Mission.NO_TROOPS else mission_text(result), true))
	spy_row.add_child(spy)
	_live_labels["spy"] = spy
	var spy_state := _label("", UiTheme.SIZE_SMALL, C_MUTED)
	spy_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spy_row.add_child(spy_state)
	_live_labels["spy_state"] = spy_state
	_fill_spy_tasks()
	var intel := GameState.intel(_raid["island"], _raid["spot"])
	if not intel.is_empty():
		var known := _label("Bilinenler: " + _intel_text(intel), 18, C_TEXT)
		known.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		known.custom_minimum_size = Vector2(780, 0)
		body.add_child(known)
	var raid := _button("Yağma seferi", false)
	raid.name = "RaidOpen"
	raid.custom_minimum_size = Vector2(300, 60)
	raid.pressed.connect(func(): open_raid(_raid["island"], _raid["spot"]))
	body.add_child(raid)

## Missions for spies already inside the town.
func _fill_spy_tasks() -> void:
	var here := GameState.spies_at(_raid["island"], _raid["spot"])
	if here.is_empty():
		return
	var state := _label("", 18, UiTheme.C_ACCENT)
	_live_labels["spy_task_state"] = state
	body.add_child(state)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	var tasks := GameState.spy_tasks()
	for task in tasks:
		var rule: Dictionary = tasks[task]
		var b := _button(rule.get("name", task), false)
		b.name = "Task_" + task
		b.custom_minimum_size = Vector2(300, 56)
		b.pressed.connect(func():
			var result := GameState.start_spy_task(_raid["island"], _raid["spot"], task)
			notice.emit("Hafiye işe koyuldu" if result == GameState.SpyTask.OK else spy_task_text(result), result != GameState.SpyTask.OK))
		grid.add_child(b)
		_live_labels["task_" + task] = b
		var info := _label("%s\n%s · %s · şans %%%d" % [rule.get("text", ""), cost_text(rule.get("cost", {})),
			GameState.format_duration(int(rule.get("seconds", 300))),
			roundi(GameState.spy_task_chance(_raid["island"], _raid["spot"], task) * 100)], 16, C_MUTED)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(info)
	var recall := _button("Hafiyeyi geri çağır", false)
	recall.name = "Recall"
	recall.custom_minimum_size = Vector2(300, 56)
	recall.pressed.connect(func():
		if GameState.recall_spy(_raid["island"], _raid["spot"]):
			notice.emit("Hafiye eve dönüyor", false)
		else:
			notice.emit("Görevdeki hafiye geri çağrılamaz", true))
	body.add_child(recall)
	_live_labels["recall"] = recall

static func spy_task_text(result: int) -> String:
	return {
		GameState.SpyTask.NO_SPY: "Bu şehirde hafiyen yok",
		GameState.SpyTask.BUSY: "Hafiye başka bir görevde",
		GameState.SpyTask.NOT_ENOUGH: "Akçe yetmiyor",
	}.get(result, "Yapılamıyor")

## A governor's mood and plans, as a spy heard them.
static func intent_text(intent: Dictionary) -> String:
	var parts: Array[String] = []
	var grudge := float(intent.get("grudge_until", 0.0)) - GameState.now()
	if intent.get("treaty", false):
		parts.append("seninle dost, anlaşmaya bağlı")
	elif grudge > 0.0:
		parts.append("sana kin tutuyor (%s daha)" % GameState.format_duration(int(grudge)))
	else:
		parts.append("sana karşı tarafsız")
	var attack: Dictionary = intent.get("attack", {})
	if attack.is_empty() or float(attack.get("arrive", 0.0)) < GameState.now():
		parts.append("sefer hazırlığı yok")
	else:
		parts.append("%s üzerine %s ile sefere çıktı, %s içinde varacak" % [attack.get("city", ""), _army_text(attack.get("units", {})),
			GameState.format_duration(int(float(attack["arrive"]) - GameState.now()))])
	return " · ".join(parts)

func _fill_treaties() -> void:
	title_label.text = "Kervansaray · Kültür anlaşmaları"
	body.add_child(_label("Anlaşma yeri: %d / %d · Her anlaşma memnuniyet +%d" % [
		GameState.treaties.size(), GameState.max_treaties(), int(GameData.econ("diplomacy", {}).get("treaty_happiness", 12))], 21, C_TEXT))
	if GameState.treaties.is_empty():
		_empty_state("res://assets/ui/iznik_08/terazi.webp", "Henüz anlaşman yok",
			"Her kültür anlaşması bütün şehirlerinde memnuniyeti artırır. Adada bir komşu şehre dokun ve Diplomasi'yi aç." if GameState.max_treaties() > 0
			else "Anlaşma yeri Kervansaray'la açılır: her seviyesi bir anlaşma yeri verir.",
			[["Adaya git", func(): view_wanted.emit("island"); close()]])
	for owner in GameState.treaties:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var l := UiTheme.label(owner, 22, C_TEXT, UiTheme.bold_font())
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var end := _button("Boz", false)
		end.custom_minimum_size = Vector2(120, 56)
		var who: String = owner
		end.pressed.connect(func():
			GameState.cancel_treaty(who)
			_rebuild())
		row.add_child(end)

static func _intel_text(town: Dictionary) -> String:
	var parts: Array[String] = []
	if town.has("units"):
		parts.append(_army_text(town["units"]) if not town["units"].is_empty() else "asker yok")
	if town.has("fleet"):
		parts.append(("donanma: " + _army_text(town["fleet"])) if not town["fleet"].is_empty() else "donanma yok")
	if town.has("wall"):
		parts.append("sur %d" % int(town["wall"]))
	if town.has("stock"):
		var loot := {}
		for res in town["stock"]:
			var free := int(town["stock"][res]) - int(town.get("protected", 0))
			if free > 0:
				loot[res] = free
		parts.append("alınabilir mal: " + (cost_text(loot) if not loot.is_empty() else "yok"))
	if town.has("intent"):
		parts.append("vali " + intent_text(town["intent"]))
	return " · ".join(parts)

func _refresh_diplomacy() -> void:
	match _mode:
		"quest":
			if _live_labels.has("claim"):
				var q := GameState.current_quest()
				var p := GameState.quest_progress(q)
				_live_labels["quest_progress"].text = "İlerleme: %d / %d" % [p[0], p[1]]
				_live_labels["claim"].disabled = p[0] < p[1]
		"diplomacy":
			if not _live_labels.has("treaty"):
				return
			var owner: String = GameState.neighbor_at(_raid["island"], _raid["spot"]).get("owner", "")
			var grudge := GameState.grudge_left(owner)
			_live_labels["relation"].text = "İlişki: " + ("Anlaşmalı" if GameState.has_treaty(owner) else ("Küs (%s)" % GameState.format_duration(grudge)) if grudge > 0 else "Tarafsız")
			var t: Button = _live_labels["treaty"]
			if GameState.has_treaty(owner):
				t.text = "Anlaşmayı boz"
				t.disabled = false
				_live_labels["treaty_state"].text = "Anlaşma yürürlükte"
			else:
				var result := GameState.check_treaty(owner)
				t.text = "Anlaşma öner"
				t.disabled = result != GameState.Diplo.OK and result != GameState.Diplo.GRUDGE
				_live_labels["treaty_state"].text = "Yer: %d / %d" % [GameState.treaties.size(), GameState.max_treaties()] if result == GameState.Diplo.OK else diplo_text(result)
			_live_labels["spy"].disabled = GameState.unit_count("hafiye") < 1
			if _live_labels.has("spy_task_state"):
				var busy := GameState.spy_on_task(_raid["island"], _raid["spot"])
				var here := GameState.spies_at(_raid["island"], _raid["spot"]).size()
				_live_labels["spy_task_state"].text = ("Şehirde %d hafiyen var · görevde: %s, %s kaldı" % [here,
					GameState.spy_tasks().get(busy["task"], {}).get("name", ""), GameState.format_duration(GameState.spy_task_left(_raid["island"], _raid["spot"]))]) \
					if not busy.is_empty() else "Şehirde %d hafiyen var · görev bekliyor" % here
				for task in GameState.spy_tasks():
					_live_labels["task_" + task].disabled = GameState.check_spy_task(_raid["island"], _raid["spot"], task) != GameState.SpyTask.OK
				_live_labels["recall"].disabled = busy.size() > 0 and here <= 1
			_live_labels["spy_state"].text = ("Elde %d hafiye · başarı şansı %%%d · yolculuk %s" % [
				GameState.unit_count("hafiye"), roundi(GameState.spy_chance(_raid["island"], _raid["spot"]) * 100),
				GameState.format_duration(GameState.travel_seconds(GameState.city["island"], _raid["island"]))]) \
				if GameState.building_level("hafiyehane") > 0 else "Hafiyehane gerekir (Hafiye Teşkilatı araştırması)"

static func diplo_text(result: int) -> String:
	return {
		GameState.Diplo.ALREADY: "Zaten anlaşma var",
		GameState.Diplo.NO_KERVANSARAY: "Önce Kervansaray kur",
		GameState.Diplo.FULL: "Anlaşma yeri dolu; Kervansaray'ı yükselt",
		GameState.Diplo.GRUDGE: "Vali sana küs; teklif reddedilir",
	}.get(result, "Yapılamıyor")

# --- Tophane ------------------------------------------------------------------

func open_tophane() -> void:
	_open("tophane")

func _fill_tophane() -> void:
	title_label.text = "Tophane · Seviye %d" % GameState.building_level("tophane")
	var info := _label("", 20, C_TEXT)
	_live_labels["f_info"] = info
	body.add_child(info)
	var job := _label("", 21, UiTheme.C_ACCENT)
	_live_labels["f_job"] = job
	body.add_child(job)
	var stop := _button("Durdur", false)
	stop.name = "ForgeStop"
	stop.custom_minimum_size = Vector2(160, 52)
	stop.pressed.connect(func(): GameState.cancel_forge())
	body.add_child(stop)
	_live_labels["f_stop"] = stop
	var kind_name := {"attack": "Saldırı", "armor": "Zırh"}
	for unit_id in GameState.forgeable_units():
		body.add_child(HSeparator.new())
		var row := HBoxContainer.new()
		row.name = "Forge_" + unit_id
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		if _tall():
			row.add_child(_thumb(unit_picture(unit_id), 72))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(UiTheme.label(GameData.unit(unit_id).get("name", unit_id), 22, C_TEXT, UiTheme.bold_font()))
		var stats := _label("", 16, C_MUTED)
		v.add_child(stats)
		_live_labels["f_stats_" + unit_id] = stats
		for kind in ["attack", "armor"]:
			var b := _button("", false)
			b.name = "%s_%s" % [kind, unit_id]
			b.custom_minimum_size = Vector2(200, 62)
			var u: String = unit_id
			var k: String = kind
			b.pressed.connect(func():
				var r := GameState.start_forge(u, k)
				notice.emit("%s %s geliştiriliyor" % [GameData.unit(u).get("name", u), kind_name[k].to_lower()] if r == GameState.Forge.OK else forge_text(r), r != GameState.Forge.OK))
			row.add_child(b)
			_live_labels["f_%s_%s" % [kind, unit_id]] = b

func _refresh_tophane() -> void:
	if _mode != "tophane" or not _live_labels.has("f_info"):
		return
	var cap := GameState.forge_cap()
	_live_labels["f_info"].text = "Bu Tophane %d. aşamaya kadar dökebilir. Saldırı her aşamada %%%d, zırh +%d. Geliştirme bütün şehirlerinin askerine işler." % [
		cap, int(GameData.battle_rule("upgrade_attack_pct", 10)), int(GameData.battle_rule("upgrade_armor", 1))]
	var job: Dictionary = GameState.forge_job
	_live_labels["f_stop"].visible = not job.is_empty()
	_live_labels["f_job"].text = "Ocak boş; bir geliştirme seç." if job.is_empty() else "%s %s %d. aşama dökülüyor · %s" % [
		GameData.unit(job["unit"]).get("name", ""), {"attack": "saldırı", "armor": "zırh"}[job["kind"]], int(job["level"]), GameState.format_duration(GameState.forge_seconds_left())]
	var up: Dictionary = GameState.upgrades
	for unit_id in GameState.forgeable_units():
		_live_labels["f_stats_" + unit_id].text = "Saldırı %s (%d/3) · Zırh %s (%d/3)" % [
			_num(GameState.Battle.attack_of(unit_id, up)), GameState.upgrade_level(unit_id, "attack"),
			_num(GameState.Battle.armor_of(unit_id, up)), GameState.upgrade_level(unit_id, "armor")]
		for kind in ["attack", "armor"]:
			var b: Button = _live_labels["f_%s_%s" % [kind, unit_id]]
			var r := GameState.check_forge(unit_id, kind)
			b.disabled = r != GameState.Forge.OK
			var label := "Saldırı" if kind == "attack" else "Zırh"
			if r == GameState.Forge.MAX:
				b.text = "%s tamam" % label
			elif r == GameState.Forge.LEVEL_LOW:
				b.text = "%s · Tophane %d" % [label, GameState.upgrade_level(unit_id, kind) * int(GameData.army.get("tophane", {}).get("tophane_level_per_step", 6)) + 1]
			else:
				var cost := GameState.forge_cost(unit_id, kind)
				b.text = "%s +\n%s akçe · %s güh." % [label, GameState.format_amount(int(cost.get("akce", 0))), GameState.format_amount(int(cost.get("guherchile", 0)))]

static func _num(v: float) -> String:
	return str(roundi(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v

static func forge_text(result: int) -> String:
	return {
		GameState.Forge.NO_TOPHANE: "Bu şehirde Tophane yok",
		GameState.Forge.LEVEL_LOW: "Tophane seviyesi yetmiyor",
		GameState.Forge.MAX: "Bu geliştirme tamam",
		GameState.Forge.BUSY: "Tophane meşgul",
		GameState.Forge.NOT_ENOUGH: "Akçe ya da güherçile yetmiyor",
	}.get(result, "Yapılamıyor")

# --- Ada abidesi ve Cami ---------------------------------------------------------

func open_abide() -> void:
	_open("abide")

func _fill_abide() -> void:
	var island: String = GameState.city.get("island", "")
	var def := GameData.island_abide(island)
	title_label.text = "%s · Seviye %d" % [def.get("name", "Abide"), GameState.abide_level(island)]
	var text := _label(def.get("text", ""), 20, C_TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(780, 0)
	body.add_child(text)
	var power := _label("", 18, C_MUTED)
	power.name = "AbidePower"
	_live_labels["a_power"] = power
	body.add_child(power)

	_section("Bereket")
	var state := _label("", 21, UiTheme.C_ACCENT)
	state.name = "AbideState"
	_live_labels["a_state"] = state
	body.add_child(state)
	var go := _button("Bereketi çağır", true)
	go.name = "Activate"
	go.custom_minimum_size = Vector2(320, 64)
	go.pressed.connect(func():
		var r := GameState.activate_abide()
		notice.emit("%s bereketi başladı" % def.get("name", "") if r == GameState.Abide.OK else abide_text(r), r != GameState.Abide.OK))
	body.add_child(go)
	_live_labels["a_go"] = go
	if GameState.building_level("cami") > 0:
		_worker_row("imam")
		body.add_child(_label("Her imam bereketin dinlenme süresini %%%d kısaltır (en çok %%%d). İmamlar vergi ödemez." % [
			int(GameData.abides.get("imam", {}).get("cooldown_cut_pct", 1)), int(GameData.abides.get("imam", {}).get("max_cut_pct", 50))], 16, C_MUTED))

	_section("Bağış")
	var need := _label("", 20, C_TEXT)
	_live_labels["a_need"] = need
	body.add_child(need)
	var bar := ProgressBar.new()
	bar.name = "AbideProgress"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 22)
	bar.add_theme_stylebox_override("background", _box(Color("0b1629"), Color("3d557d"), 1, 5))
	bar.add_theme_stylebox_override("fill", _box(Color("d9a54f"), Color("d9a54f"), 0, 5))
	_live_labels["a_bar"] = bar
	body.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	for amount_value in [500, 2000, 5000]:
		var b := _button("+%s kereste" % GameState.format_amount(amount_value), false)
		b.name = "AbideDonate%d" % amount_value
		b.custom_minimum_size = Vector2(0, 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			var given := GameState.donate_abide(amount_value)
			if given > 0:
				notice.emit("Abideye %s kereste bağışlandı" % GameState.format_amount(given), false))
		row.add_child(b)
		_live_labels["a_donate%d" % amount_value] = b
	body.add_child(_label("Adadaki komşular da bağış yapar. Abide büyüdükçe bereket güçlenir ve uzar.", 16, C_MUTED))

func _refresh_abide() -> void:
	if _mode != "abide" or not _live_labels.has("a_state"):
		return
	var island: String = GameState.city.get("island", "")
	var def := GameData.island_abide(island)
	var level := GameState.abide_level(island)
	title_label.text = "%s · Seviye %d" % [def.get("name", "Abide"), level]
	_live_labels["a_power"].text = "Bu seviyede: %s · %d saat sürer · sonra %s dinlenir" % [
		abide_effect_text(def, GameState.abide_value(island)), int(GameState.abide_hours(island)),
		GameState.format_span(GameState.abide_cooldown_seconds())]
	var r := GameState.check_abide()
	var go: Button = _live_labels["a_go"]
	go.disabled = r != GameState.Abide.OK
	match r:
		GameState.Abide.ACTIVE:
			_live_labels["a_state"].text = "Bereket sürüyor · %s kaldı" % GameState.format_duration(GameState.abide_active_left(island))
		GameState.Abide.RESTING:
			_live_labels["a_state"].text = "Abide dinleniyor · %s sonra yeniden çağrılabilir" % GameState.format_duration(GameState.abide_ready_left(island))
		GameState.Abide.NO_CAMI:
			_live_labels["a_state"].text = "Bereketi çağırmak için bu şehirde Cami gerekir."
		_:
			_live_labels["a_state"].text = "Abide hazır. Bereket adadaki bütün şehirlerine işler."
	var need := GameState.abide_next_need(island)
	_live_labels["a_bar"].visible = need > 0
	if need > 0:
		_live_labels["a_need"].text = "Seviye %d için bağış: %s / %s kereste" % [level + 1,
			GameState.format_amount(floori(GameState.abide_progress(island))), GameState.format_amount(need)]
		_live_labels["a_bar"].max_value = need
		_live_labels["a_bar"].value = GameState.abide_progress(island)
	else:
		_live_labels["a_need"].text = "Abide en üst seviyede."
	for amount_value in [500, 2000, 5000]:
		_live_labels["a_donate%d" % amount_value].disabled = need == 0 or GameState.amount("kereste") < 1

static func abide_effect_text(def: Dictionary, value: float) -> String:
	match def.get("key", ""):
		"travel_pct":
			return "sefer süresi %s" % GameState.format_percent(value)
		"science_pct":
			return "ilim %s" % GameState.format_percent(value)
		"build_time_pct":
			return "inşaat süresi %s" % GameState.format_percent(value)
		"growth_pct":
			return "nüfus artışı %s" % GameState.format_percent(value)
		"tax_pct":
			return "vergi %s" % GameState.format_percent(value)
		"site_pct":
			return "ocak üretimi %s" % GameState.format_percent(value)
		"happiness":
			return "memnuniyet +%d" % roundi(value)
		"upkeep_pct":
			return "asker masrafı %s" % GameState.format_percent(value)
	return ""

static func abide_text(result: int) -> String:
	return {
		GameState.Abide.NO_CAMI: "Önce bu şehirde Cami kur",
		GameState.Abide.ACTIVE: "Bereket zaten sürüyor",
		GameState.Abide.RESTING: "Abide henüz dinleniyor",
	}.get(result, "Yapılamıyor")

# --- Korsan Kalesi -------------------------------------------------------------

func open_pirate() -> void:
	_open("pirate")

func _section(text: String) -> void:
	body.add_child(HSeparator.new())
	body.add_child(UiTheme.label(text, 24, UiTheme.C_ACCENT, UiTheme.title_font()))

func _fill_pirate() -> void:
	title_label.text = "Korsan Kalesi · Seviye %d" % GameState.building_level("korsan_kalesi")
	var stats := _label("", 21, C_TEXT)
	stats.name = "PirateStats"
	_live_labels["p_stats"] = stats
	body.add_child(stats)

	_section("Korsan seferleri")
	var running := _label("", 20, UiTheme.C_ACCENT)
	_live_labels["p_cruise"] = running
	body.add_child(running)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	_live_labels["p_cruise_bar"] = bar
	body.add_child(bar)
	for c in GameData.piracy.get("cruises", []):
		var row := HBoxContainer.new()
		row.name = "Cruise_" + c["id"]
		row.add_child(_thumb(_art(10, "pala_tabanca"), 44))
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(UiTheme.label("%s  ·  +%d puan" % [c["name"], int(c["points"])], 22, C_TEXT, UiTheme.bold_font()))
		v.add_child(_label("%s  ·  bedel %s  ·  ganimet %s" % [GameState.format_duration(int(c["seconds"])), cost_text(c.get("cost", {})), cost_text(c.get("loot", {}))], 17, C_MUTED))
		var go := _button("Yola çık", true)
		go.name = "Go"
		go.custom_minimum_size = Vector2(190, 58)
		var id: String = c["id"]
		go.pressed.connect(func():
			var r := GameState.start_cruise(id)
			notice.emit("Korsanlar yola çıktı" if r == GameState.Pirate.OK else pirate_text(r), r != GameState.Pirate.OK))
		row.add_child(go)
		_live_labels["p_go_" + id] = go

	_section("Mürettebat")
	body.add_child(_label("Bir tayfa %d korsan puanına yetişir. Tayfa, baskınlarda ve kaleyi savunurken savaşır." % int(GameData.piracy.get("crew", {}).get("point_cost", 6)), 18, C_MUTED))
	var crew_state := _label("", 20, C_TEXT)
	_live_labels["p_crew"] = crew_state
	body.add_child(crew_state)
	var crew_row := HBoxContainer.new()
	crew_row.add_theme_constant_override("separation", 12)
	body.add_child(crew_row)
	for n in [5, 20, -1]:
		var b := _button("En çok" if n < 0 else "+%d tayfa" % n, false)
		b.name = "Crew_%s" % ("max" if n < 0 else str(n))
		b.custom_minimum_size = Vector2(170, 58)
		var count: int = n
		b.pressed.connect(func():
			var want: int = GameState.max_convert() if count < 0 else count
			var r := GameState.start_convert(want)
			notice.emit("%d tayfa yetişiyor" % want if r == GameState.Pirate.OK else pirate_text(r), r != GameState.Pirate.OK))
		crew_row.add_child(b)
		_live_labels["p_crew_%d" % n] = b
	var stop := _button("Durdur", false)
	stop.name = "CrewStop"
	stop.custom_minimum_size = Vector2(150, 58)
	stop.pressed.connect(func(): GameState.cancel_convert())
	crew_row.add_child(stop)
	_live_labels["p_crew_stop"] = stop

	_section("Reisler · sezon sıralaması")
	var raid_state := _label("", 20, C_TEXT)
	_live_labels["p_raid"] = raid_state
	body.add_child(raid_state)
	for i in range(GameData.piracy.get("captains", []).size() + 1):
		var row := HBoxContainer.new()
		row.name = "Rank_%d" % i
		if i < 3:
			var medals := ["altin", "gumus", "bronz"]
			row.add_child(_thumb(load("res://assets/ui/divan/%s.webp" % medals[i]), 44))
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var l := _label("", 21, C_TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var hit := _button("Baskın", false)
		hit.name = "Raid"
		hit.custom_minimum_size = Vector2(170, 54)
		hit.pressed.connect(func():
			var cid: String = hit.get_meta("captain", "")
			var r := GameState.send_pirate_raid(cid)
			notice.emit("Tayfa baskına çıktı" if r == GameState.Pirate.OK else pirate_text(r), r != GameState.Pirate.OK))
		row.add_child(hit)
		_live_labels["p_rank_%d" % i] = {"label": l, "button": hit}

func _refresh_pirate() -> void:
	if _mode != "pirate" or not _live_labels.has("p_stats"):
		return
	var conv: Dictionary = GameState.pirate.get("convert", {})
	_live_labels["p_stats"].text = "Korsan puanı %s  ·  Tayfa %d / %d  ·  Sezon %d, bitimine %s  ·  Sıran %d." % [
		GameState.format_amount(GameState.pirate_points()), GameState.crew_total(), GameState.crew_cap(),
		int(GameState.pirate.get("season", 1)), GameState.format_duration(maxi(0, int(GameState.season_end() - GameState.now()))), GameState.pirate_rank()]
	var cr: Dictionary = GameState.pirate.get("cruise", {})
	var bar: ProgressBar = _live_labels["p_cruise_bar"]
	bar.visible = not cr.is_empty()
	if cr.is_empty():
		_live_labels["p_cruise"].text = "Liman boş; bir sefer seç."
	else:
		_live_labels["p_cruise"].text = "%s sürüyor · %s kaldı" % [GameData.cruise(cr["id"]).get("name", ""), GameState.format_duration(GameState.cruise_seconds_left())]
		bar.max_value = float(cr["finish"]) - float(cr["start"])
		bar.value = GameState.now() - float(cr["start"])
	for c in GameData.piracy.get("cruises", []):
		var go: Button = _live_labels["p_go_" + c["id"]]
		var r := GameState.check_cruise(c["id"])
		go.disabled = r != GameState.Pirate.OK
		go.text = {GameState.Pirate.LEVEL_LOW: "Seviye %d" % int(c["level"]), GameState.Pirate.BUSY: "Sefer var",
			GameState.Pirate.NOT_ENOUGH: "Akçe yok"}.get(r, "Yola çık")
	_live_labels["p_crew"].text = ("Yetişen tayfa: %d kaldı, sıradaki %s içinde" % [
		int(conv["count"]) - (GameState.pirate_crew() - int(GameState.pirate.get("crew", 0))),
		GameState.format_duration(maxi(1, ceili(float(conv["per"]) - fmod(GameState.now() - float(conv["start"]), float(conv["per"])))))]) \
		if not conv.is_empty() else "Kalede %d tayfa hazır · tayfa başı %s" % [GameState.pirate_crew(), GameState.format_duration(roundi(GameState.crew_seconds()))]
	for n in [5, 20, -1]:
		var want: int = GameState.max_convert() if n < 0 else n
		_live_labels["p_crew_%d" % n].disabled = GameState.check_convert(want) != GameState.Pirate.OK
	_live_labels["p_crew_stop"].visible = not conv.is_empty()
	var raid: Dictionary = GameState.pirate.get("raid", {})
	if not raid.is_empty():
		_live_labels["p_raid"].text = "%d tayfa %s üstüne gidiyor · %s" % [int(raid["crew"]), GameData.captain(raid["captain"]).get("name", ""), GameState.format_duration(GameState.pirate_raid_seconds_left())]
	elif GameState.pirate_level() < int(GameData.piracy.get("raid", {}).get("min_level", 3)):
		_live_labels["p_raid"].text = "Reislere baskın Korsan Kalesi seviye %d ile açılır." % int(GameData.piracy.get("raid", {}).get("min_level", 3))
	else:
		_live_labels["p_raid"].text = "Baskında kaledeki bütün tayfa gider; kazanırsan reisin puanından pay alırsın."
	var rows := GameState.pirate_ranking()
	for i in range(rows.size()):
		var entry: Dictionary = _live_labels.get("p_rank_%d" % i, {})
		if entry.is_empty():
			continue
		var row: Dictionary = rows[i]
		var l: Label = entry["label"]
		var hit: Button = entry["button"]
		if row["player"]:
			l.text = "%d. %s · %s puan" % [i + 1, row["name"], GameState.format_amount(row["points"])]
			_tint(l, UiTheme.C_ACCENT)
			hit.visible = false
			continue
		var s := GameState.captain_state(row["id"])
		l.text = "%d. %s · %s puan · ~%d tayfa" % [i + 1, row["name"], GameState.format_amount(row["points"]), roundi(float(s["crew"]) / 5.0) * 5]
		_tint(l, C_TEXT)
		hit.visible = true
		hit.set_meta("captain", row["id"])
		var r := GameState.check_pirate_raid(row["id"])
		hit.disabled = r != GameState.Pirate.OK
		hit.text = GameState.format_duration(GameState.raid_cooldown_left(row["id"])) if r == GameState.Pirate.COOLDOWN else "Baskın"

static func pirate_text(result: int) -> String:
	return {
		GameState.Pirate.NO_FORTRESS: "Bu şehirde Korsan Kalesi yok",
		GameState.Pirate.LEVEL_LOW: "Korsan Kalesi seviyesi yetmiyor",
		GameState.Pirate.BUSY: "Önce süren işi bitir",
		GameState.Pirate.NOT_ENOUGH: "Yetersiz",
		GameState.Pirate.BAD_COUNT: "Geçersiz sayı",
		GameState.Pirate.FULL: "Tayfa yeri dolu; kaleyi yükselt",
		GameState.Pirate.COOLDOWN: "Bu reis tetikte; biraz bekle",
		GameState.Pirate.NO_CREW: "Kalede tayfa yok",
		GameState.Pirate.PORT_SHUT: "Liman ablukada: korsanlar denize açılamaz",
	}.get(result, "Yapılamıyor")

func _fill_pirate_report(r: Dictionary) -> void:
	var raid: bool = r["kind"] == "pirate_raid"
	_back_row("Korsan Kalesi · %s" % r["target"])
	var lines: Array[String] = []
	if raid:
		lines.append("%d tayfa %s üstüne yürüdü; karşılarında ~%d tayfa vardı." % [r["crew_sent"], r["target"], r["enemy_crew"]])
		lines.append(("Baskın başarılı: %d korsan puanı alındı." % r["stolen"]) if r["won"] else "Baskın püskürtüldü.")
	else:
		lines.append("%s %d tayfayla kaleye saldırdı; kalede %d tayfan vardı." % [r["target"], r["enemy_crew"], r["crew_home"]])
		lines.append("Saldırı püskürtüldü." if r["won"] else "Kale düştü: %d korsan puanı kaptırdın." % r["stolen"])
	lines.append("Kaybedilen tayfa: %d" % r["crew_lost"])
	for line in lines:
		body.add_child(_label(line, 21, C_TEXT if r["won"] else C_WARN))

# --- Shared ----------------------------------------------------------------

func _rebuild() -> void:
	_clear_replay()
	if _mode == "":
		return
	if _aim_lost():
		close()
		return
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	_live_labels.clear()
	_worker_rows.clear()
	_layout_page()
	if _tall() and _upright.fill(body, _mode):
		pass
	elif _mode == "building":
		_fill_building()
	elif _mode == "divan":
		_fill_divan()
	elif _mode == "site":
		_fill_site()
	elif _mode == "medrese":
		_fill_medrese()
	elif _mode == "iskele":
		_fill_iskele()
	elif _mode == "market":
		_fill_market()
	elif _mode == "transport":
		_fill_transport()
	elif _mode == "missions":
		_fill_missions()
	elif _mode == "cities":
		_fill_cities()
	elif _mode == "army":
		_fill_army()
	elif _mode == "raid":
		_fill_raid()
	elif _mode == "deploy":
		_fill_deploy()
	elif _mode == "reports":
		_fill_reports()
	elif _mode == "report":
		_fill_report()
	elif _mode == "quest":
		_fill_quest()
	elif _mode == "advisor":
		_fill_advisor()
	elif _mode == "resource":
		_fill_resource()
	elif _mode == "empire":
		_fill_empire()
	elif _mode == "help":
		_fill_help()
	elif _mode == "diplomacy":
		_fill_diplomacy()
	elif _mode == "treaties":
		_fill_treaties()
	elif _mode in ["letter", "siege", "shield", "colony", "places", "governor", "ally", "square", "pashas", "works", "tale", "conquest", "goc", "yurt", "forts", "towers"]:
		_upright.fill(body, _mode)
	elif _mode == "pirate":
		_fill_pirate()
	elif _mode == "abide":
		_fill_abide()
	elif _mode == "tophane":
		_fill_tophane()
	elif _mode == "settings":
		_fill_settings()
	elif _mode == "kahvehane":
		_fill_kahvehane()
	elif _mode == "daily":
		_fill_daily()
	elif _mode == "tasks":
		_fill_tasks()
	elif _mode == "vip":
		title_label.text = "Berat ve Tuğra"
		_vip.fill(body)
	elif _mode == "alliance":
		title_label.text = _alliance.title()
		_alliance.fill(body)
	elif state.has(_mode):
		state.fill(body, _mode)
	_refresh_live()
	_decorate()
	title_label.add_theme_font_size_override("font_size", 22 if _tall() and title_label.text.length() > 22 else UiTheme.SIZE_TITLE)
	if _tall():
		Paper.dress(body)
		TallPage.fit(body, _room())
	elif _phone():
		_enlarge(body)
	_fit_scroll()
	# Wrapped text knows its height only after one layout pass.
	_fit_scroll.call_deferred()

## Width for the content inside the frame of an upright page or window.
func _room() -> float:
	return card.custom_minimum_size.x - card.get_theme_stylebox("panel").get_minimum_size().x - 32.0

## Scroll only when the content is taller than the screen allows.
func _fit_scroll() -> void:
	if is_page():
		scroll.custom_minimum_size.y = 0
		if _tall():
			_fit_sheet()
			return
		# Content wider than the room beside the speaker: the page takes the whole width.
		var view := get_viewport_rect().size
		if _hero.visible and card.get_combined_minimum_size().x > view.x - _hero_width() - 11.0:
			_hero.hide()
			_center.offset_left = 0.0
			card.custom_minimum_size.x = view.x - 12.0
		return
	var most := get_viewport_rect().size.y - (170.0 if _phone() else 222.0)
	var art := body.find_child("BigPicture", true, false) as Control
	if art:
		# Rather a smaller picture than a row of buttons cut in half at the lower edge.
		art.custom_minimum_size.y = 300.0
		var over := body.get_combined_minimum_size().y - most
		if over > 0.0:
			art.custom_minimum_size.y = maxf(190.0, 300.0 - over)
	scroll.custom_minimum_size.y = minf(body.get_combined_minimum_size().y, most)

## The page is about a city that is gone (abandoned, or the game was started anew).
func _aim_lost() -> bool:
	var to := _target if _mode == "transport" and _gift.is_empty() else int(_raid.get("to", 0)) if _mode == "deploy" else 0
	return to >= GameState.cities.size()

func _refresh_live() -> void:
	if _aim_lost():
		close()
		return
	if _mode == "tasks" and _live_labels.has("festival"):
		var event := GameState.festival()
		if event.week != _live_labels.event_week or event.points != _live_labels.event_points:
			_rebuild()
			return
		_live_labels.festival.text = GameState.format_span(event.left) + " kaldı"
	if _live_labels.has("welcome_chest"):
		var left := GameState.chest_left()
		_live_labels.welcome_chest.text = "Hoş geldin sandığı geldi! Divanhane'nin üstünde bekliyor." if left <= 0.0 \
			else "Yeni hoş geldin sandığı %s sonra Divanhane'nin üstünde." % GameState.format_span(ceili(left))
	if _mode in ["settings", "vip"] and _live_labels.has("ledger_time"):
		_refresh_ledger()
	if _mode == "empire" and _empire_tab == "inventory":
		for res in GameData.econ("resources", []):
			if _live_labels.has("stock_" + res):
				_live_labels["stock_" + res].text = "%s\n%s" % [GameData.resource_name(res), GameState.format_amount(GameState.amount(res))]
	if not visible and _mode == "":
		return
	_redecorate()
	if _tall():
		_upright.tick()
	if _hero.visible or _speaker.visible or _banner.visible:
		var line := _hero_text()
		if _hero_line.text != line:
			_hero_line.text = line
		if _banner.visible and _banner.line.text != line:
			_banner.line.text = line
			_banner.place.call_deferred()
		if _speaker_line.text != line:
			_speaker_line.text = line
	if _mode == "building" and _live_labels.has("upgrade"):
		var up: Button = _live_labels["upgrade"]
		var result := GameState.check_upgrade(_plot_id)
		up.disabled = result != GameState.Result.OK
		up.text = {GameState.Result.BUSY: "Sıra dolu", GameState.Result.NOT_ENOUGH: "Kaynak yetmiyor"}.get(result, "Yükselt")
	elif _mode == "divan" and _live_labels.has("nufus"):
		var growth := GameState.growth_per_hour()
		_live_labels["nufus"].text = "%s / %s" % [
			GameState.format_amount(GameState.amount("nufus")), GameState.format_amount(int(GameState.housing_cap()))]
		_live_labels["memnuniyet"].text = "%+d" % roundi(GameState.happiness())
		_live_labels["buyume"].text = ("%+.1f / saat" % growth) if absf(growth) > 0.05 else "Durdu"
		_live_labels["vergi"].text = "%s akçe / saat" % GameState.format_amount(roundi(GameState.rate_per_hour("akce")))
		var c := GameState.corruption()
		_live_labels["yolsuzluk"].text = "Yok" if c <= 0.0 else "%%%d · %s" % [roundi(c * 100.0), GameState.corruption_advice()]
		_tint(_live_labels["yolsuzluk"], C_TEXT if c <= 0.0 else C_WARN)
		_live_labels["kahve"].text = coffee_short()
		_live_labels["kahve"].tooltip_text = coffee_text()
		_live_labels["hamle"].text = "%d / %d boşta" % [GameState.actions_free(), GameState.action_points()]
		_tint(_live_labels["kahve"], C_WARN if GameState.coffee_step() > 0 and not GameState.coffee_serving() else C_TEXT)
	if _mode == "site" and _live_labels.has("need"):
		var need := GameState.site_next_need(_site)
		title_label.text = "%s · Seviye %d" % [GameData.site_name(_site), GameState.site_level(_site)]
		_live_labels["bar"].visible = need > 0
		if need > 0:
			_live_labels["need"].text = "Seviye %d için bağış: %s / %s kereste" % [
				GameState.site_level(_site) + 1, GameState.format_amount(floori(GameState.site_progress(_site))), GameState.format_amount(need)]
			_live_labels["bar"].max_value = need
			_live_labels["bar"].value = GameState.site_progress(_site)
		else:
			_live_labels["need"].text = "Ocak en üst seviyede."
		for amount_value in [100, 500, 2000]:
			_live_labels["donate%d" % amount_value].disabled = need == 0 or GameState.amount("kereste") < 1
	if _mode == "medrese" and _live_labels.has("experiment"):
		_live_labels["experiment_info"].text = "%s  →  +%d ilim" % [cost_text(GameState.experiment_cost()), GameState.experiment_gain()]
		_live_labels["experiment"].disabled = not GameState.can_experiment()
	if _mode == "kahvehane" and _live_labels.has("coffee_state"):
		_refresh_kahvehane()
	if _mode == "medrese" and _live_labels.has("points"):
		_live_labels["points"].text = "%s ilim   ·   +%s/sa" % [
			GameState.format_amount(GameState.amount("ilim")), GameState.format_amount(roundi(GameState.rate_per_hour("ilim")))]
		for r in GameData.research:
			var btn: Button = _live_labels.get("r_" + r["id"])
			if btn == null:
				continue
			var state: int = GameState.check_research(r["id"])
			btn.disabled = state != GameState.Research.OK
			btn.text = {
				GameState.Research.DONE: "Tamamlandı", GameState.Research.NEEDS_PREVIOUS: "Öncekini bitir",
				GameState.Research.LOCKED: "İleride", GameState.Research.NOT_ENOUGH: "İlim yetmiyor",
			}.get(state, "Araştır")
			var bar: ProgressBar = _live_labels.get("rb_" + r["id"])
			if bar:
				bar.value = clampf(float(GameState.amount("ilim")) / maxf(float(r["cost"]), 1.0), 0.0, 1.0)
	_refresh_sea()
	_refresh_army()
	_refresh_diplomacy()
	_refresh_pirate()
	_refresh_abide()
	_refresh_tophane()
	for res in _worker_rows:
		var entry: Dictionary = _worker_rows[res]
		if res == "imam":
			entry["title"].text = "Cami imamları: %d  (en çok %d)  ·  dinlenme -%%%d" % [int(GameState.workers.get("imam", 0)), GameState.max_workers("imam"), roundi(GameState.imam_cut_pct())]
			entry["slider"].max_value = GameState.max_workers(res)
			entry["slider"].set_value_no_signal(int(GameState.workers[res]))
			continue
		entry["title"].text = "%s %s: %d  (en çok %d)  ·  %s %s / saat" % [
			("Medrese" if res == "ilim" else GameData.site_name(res)), "âlimleri" if res == "ilim" else "işçileri", int(GameState.workers[res]), GameState.max_workers(res),
			GameState.format_amount(roundi(GameState.rate_per_hour(res))), "ilim" if res == "ilim" else GameData.resource_name(res).to_lower()]
		entry["slider"].max_value = GameState.max_workers(res)
		entry["slider"].set_value_no_signal(int(GameState.workers[res]))

static func cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for res in cost:
		if int(cost[res]) > 0:
			parts.append("%s %s" % [GameState.format_amount(int(cost[res])), GameData.resource_name(res).to_lower()])
	return "Bedava" if parts.is_empty() else ", ".join(parts)

# --- Pictures on tabs, buttons and list rows -------------------------------

## Tabs by node name: research branches, the empire window, help, advisors.
const TAB_ICONS := {
	"Tab_halk": "memnuniyet", "Tab_isciler": "kaynaklar",
	"Tab_resources": "kaynaklar", "Tab_buildings": "divan", "Tab_army": "harp",
	"Help_guide": "medrese", "Help_buildings": "divan", "Help_units": "harp",
}
## Buttons by what they say (first match wins; the text may go on, e.g. "Kur · 3 dk").
const BUTTON_ICONS := [
	["Araştır", "ilim"], ["Tamamlandı", "onay"], ["İlim yetmiyor", "kilit"], ["Öncekini bitir", "kilit"],
	["Kilitli", "kilit"], ["Yetersiz", "kilit"], ["Sıra dolu", "kilit"], ["Kurulacak", "kilit"],
	["Yükselt", "yukselt"], ["İnşa", "insa"], ["Kur", "insa"], ["Yetiştir", "harp"],
	["Hafiye gönder", "hafiye"], ["Hafiyeyi geri", "geri"], ["Geri", "geri"], ["←", "geri"],
	["Kaynak gönder", "git"], ["Asker gönder", "piyade"], ["Konuşlandır", "piyade"], ["Yola", "git"], ["Gönder", "git"], ["Git", "git"], ["Göster", "el"],
	["Sancak kur", "sancak"], ["Liman ablukası", "gemi"], ["Şayka al", "gemi"],
	["Yağma", "saldir"], ["Saldır", "saldir"], ["Baskın", "saldir"], ["İşgal", "saldir"],
	["Anlaşma", "anlasma"], ["Boz", "anlasma"], ["Diplomasi", "anlasma"],
	["Ödülü al", "odul"], ["Bereketi", "odul"], ["Tecrübe", "medrese"],
	["Kaydet", "onay"], ["Düzenle", "kalem"], ["Açık", "onay"], ["Kapalı", "iptal"],
	["Oyunu sıfırla", "iptal"], ["Hesabımı ve", "iptal"], ["Gizlilik", "bilgi"], ["Emin misin", "iptal"], ["Durdur", "iptal"], ["İptal", "iptal"],
	["Yardım", "bilgi"], ["Genel bakış", "kaynaklar"], ["Oku", "raporlar"], ["Tüm raporlar", "raporlar"],
	["Savaş raporları", "raporlar"], ["+", "kaynaklar"],
]

var _decorated: Array[Button] = []

## Gives every tab and button in the window its picture.
func _decorate() -> void:
	_decorated.clear()
	_collect_buttons(body)
	_redecorate()

func _collect_buttons(node: Node) -> void:
	for child in node.get_children():
		if not _tall() and child is Label and node == body and not child.has_theme_stylebox_override("normal"):
			child.add_theme_stylebox_override("normal", UiTheme.frame("row"))
			child.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			child.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			UiTheme.outline(child, 3)
		if child is Button:
			_decorated.append(child)
			_squish(child)
		_collect_buttons(child)

## A pressed button gives under the finger and springs back.
static func _squish(b: Button) -> void:
	if b.has_meta("squish") or b.get_script() != null:
		return
	b.set_meta("squish", true)
	# No page button is lower than a fingertip (about 40 dp).
	if b.custom_minimum_size.y >= 48.0 and b.text != "":
		b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 60.0)
	var spring := func(to: float, time: float):
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE * to, time)
	b.button_down.connect(func(): spring.call(0.92, 0.06))
	b.button_up.connect(func(): spring.call(1.0, 0.25))

## Cheap: a button is looked at again only when its text changed.
func _redecorate() -> void:
	for b in _decorated:
		if not is_instance_valid(b) or (b.has_meta("icon_for") and b.get_meta("icon_for") == b.text):
			continue
		b.set_meta("icon_for", b.text)
		var tex := _icon_for(b)
		b.icon = tex
		if tex:
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 38)
			b.add_theme_constant_override("h_separation", 8)

func _icon_for(b: Button) -> Texture2D:
	if b.has_meta("plain"):
		return b.icon
	var n := String(b.name)
	if n.begins_with("Study_"):
		var study := GameData.research_def(n.trim_prefix("Study_"))
		var rank := _research_rank(study)
		return _research_picture(study) if rank == 0 else UiTheme.icon("kilit" if rank == 1 else "onay")
	if n == "Scholars":
		return UiTheme.icon("medrese")
	if n in ["Increase", "Decrease"]:
		return _art(9, "arttir" if n == "Increase" else "azalt")
	if n == "Tab_ledger":
		return preload("res://assets/ui/iznik_07/muhur.webp")
	if n in ["Tab_options", "Tab_profile", "Tab_crest"]:
		return UiTheme.icon({"Tab_options":"ayarlar", "Tab_profile":"memnuniyet", "Tab_crest":"sancak"}[n])
	if n == "Tab_inventory":
		return _art(8, "yuk")
	if n == "ClaimDaily":
		return preload("res://assets/ui/iznik_07/hazine.webp")
	if n in ["Music", "Sfx"] or n.begins_with("Notify_"):
		return preload("res://assets/ui/iznik_07/acik.webp") if b.text == "Açık" else preload("res://assets/ui/iznik_07/kapali.webp")
	if n.begins_with("Flag_") or n.begins_with("Step") or b.text.length() <= 1:
		return null
	if TAB_ICONS.has(n):
		return UiTheme.icon(TAB_ICONS[n])
	# A unit that cannot be trained yet says "Kapalı": that is a lock, not "off".
	if n == "Train" and not b.text.begins_with("Yetiştir"):
		return UiTheme.icon("kilit")
	if n.begins_with("Branch_"):
		return UiTheme.icon(n.trim_prefix("Branch_"))
	if n.begins_with("Advisor_"):
		var path := UiTheme.art_path("res://assets/ui/advisor_%s.svg" % n.trim_prefix("Advisor_"))
		return load(path) if ResourceLoader.exists(path) else null
	for pair in BUTTON_ICONS:
		if b.text.begins_with(pair[0]):
			return UiTheme.icon(pair[1])
	return null

## A unit's picture: a delivered portrait (assets/units/<id>.png) or its kind's icon.
static func unit_picture(unit_id: String) -> Texture2D:
	for ext in [".png", ".webp"]:
		var path := "res://assets/units/%s%s" % [unit_id, ext]
		if ResourceLoader.exists(path):
			return load(path)
	var u := GameData.unit(unit_id)
	if u.get("kind") == "spy":
		return UiTheme.icon("hafiye")
	return UiTheme.icon({"front": "piyade", "ranged": "okcu", "artillery": "topcu", "flank": "suvari",
		"fleet": "gemi", "support": "destek"}.get(String(u.get("role", "")), "harp"))

## A square picture at the start of a list row.
static func _thumb(tex: Texture2D, side: int) -> TextureRect:
	var t := TextureRect.new()
	t.name = "Thumb"
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(side, side)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func _box(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	return UiTheme.box(bg, border, width, radius)

static func _label(text: String, size: int, color: Color) -> Label:
	return UiTheme.label(text, size, color)

static func _button(text: String, primary: bool) -> Button:
	return UiTheme.button(text, primary)

# --- Page frame: a character on the left, the content on the right ---------

func _build_hero() -> void:
	_hero = Control.new()
	_hero.name = "Hero"
	_hero.mouse_filter = Control.MOUSE_FILTER_STOP
	_hero.hide()
	add_child(_hero)
	var arch := TextureRect.new()
	arch.name = "Arch"
	arch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arch.texture = preload("res://assets/ui/iznik/kemer.webp")
	arch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arch.stretch_mode = TextureRect.STRETCH_SCALE
	_hero.add_child(arch)
	_hero_pic = TextureRect.new()
	_hero_pic.name = "Character"
	_hero_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero.add_child(_hero_pic)
	var bubble := PanelContainer.new()
	bubble.name = "Speech"
	var sb := UiTheme.box(Color("f6ecd6"), Color("1a0f08"), 2, 14)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	bubble.add_theme_stylebox_override("panel", sb)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero.add_child(bubble)
	_hero_line = UiTheme.label("", 23, Color("3b2412"), UiTheme.bold_font())
	_hero_line.name = "Line"
	_hero_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.add_child(_hero_line)
	get_viewport().size_changed.connect(func():
		if visible:
			_layout_page())

## Until a speaker has a full-length picture, the page keeps its whole width and
## the speaker sits small beside the title: a round portrait and a speech bubble.
func _build_speaker(header: HBoxContainer) -> void:
	_speaker = HBoxContainer.new()
	_speaker.name = "Speaker"
	_speaker.add_theme_constant_override("separation", 6)
	_speaker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.hide()
	header.add_child(_speaker)
	_speaker_pic = TextureRect.new()
	_speaker_pic.custom_minimum_size = Vector2(70, 70)
	_speaker_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_speaker_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_speaker_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_child(_speaker_pic)
	var bubble := PanelContainer.new()
	var sb := UiTheme.box(Color("f6ecd6"), Color("b6885a"), 2, 14)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 6
	bubble.add_theme_stylebox_override("panel", sb)
	bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.add_child(bubble)
	_speaker_line = UiTheme.label("", 25, Color("3b2412"), UiTheme.bold_font())
	_speaker_line.name = "SpeakerLine"
	_speaker_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speaker_line.custom_minimum_size = Vector2(300, 0)
	bubble.add_child(_speaker_line)

## The faint picture behind each page.
const PAGE_MARKS := {
	"divan": "divan", "medrese": "medrese", "army": "harp", "market": "iktisat", "iskele": "gemi",
	"missions": "seferler", "reports": "raporlar", "settings": "ayarlar", "help": "bilgi", "empire": "kaynaklar",
	"resource": "kaynaklar", "site": "kaynaklar", "cities": "sehir", "tasks": "odul", "transport": "gemi",
	"colony": "sancak", "places": "sancak", "governor": "divan", "pashas": "harp", "works": "insa", "conquest": "harp", "towers": "harp", "goc": "gemi", "yurt": "anlasma", "forts": "harp", "tale": "mektup", "ally": "anlasma", "square": "mektup", "advisor": "divan", "diplomacy": "anlasma", "letter": "mektup", "siege": "saldir", "shield": "destek", "treaties": "anlasma", "kahvehane": "memnuniyet",
	"pirate": "gemi", "tophane": "topcu", "alliance": "sancak", "vip": "odul", "abide": "destek", "raid": "saldir", "deploy": "seferler",
}

## A real full-length picture of the speaker has been delivered.
func _has_hero_art() -> bool:
	if _mode == "pirate":
		return true
	for ext in ["png", "webp"]:
		if ResourceLoader.exists("res://assets/ui/characters/%s_boy.%s" % [_hero_id(), ext]):
			return true
	return false

## Phones (a short logical screen): text in windows is drawn larger.
const PHONE_TEXT := 1.2

func _phone() -> bool:
	return get_viewport_rect().size.y < 680.0

## Grows every text (and the little pictures beside prices) once, on phones.
func _enlarge(node: Node) -> void:
	for c in node.get_children():
		if c.has_meta("big"):
			continue
		if c is Label or c is LineEdit or (c is Button and c.get_script() == null):
			c.set_meta("big", true)
			var size: int = c.get_theme_font_size("font_size")
			if size < 34:
				c.add_theme_font_size_override("font_size", roundi(size * PHONE_TEXT))
		elif c is RichTextLabel:
			c.set_meta("big", true)
			c.add_theme_font_size_override("normal_font_size", roundi(c.get_theme_font_size("normal_font_size") * PHONE_TEXT))
		elif c is TextureRect and c.custom_minimum_size.x > 0.0 and c.custom_minimum_size.x <= 40.0:
			c.set_meta("big", true)
			c.custom_minimum_size *= PHONE_TEXT
		_enlarge(c)

func is_page() -> bool:
	return _mode != "" and not _mode in SMALL_MODES

func _hero_width() -> float:
	var view := get_viewport_rect().size
	# Keep the content wide enough for touch targets and translated labels.
	return 0.0 if view.x < 1250.0 or not _has_hero_art() else minf(view.x - 960.0, clampf(view.x * 0.26, 280.0, 380.0))

## Card or page: sizes the frame for the current mode and the screen.
func _layout_page() -> void:
	var view := get_viewport_rect().size
	var page := is_page()
	var hw := _hero_width() if page else 0.0
	_dim.color = Color(0.043, 0.086, 0.16, 0.97) if page else Color(0.05, 0.03, 0.02, 0.55)
	_crest.visible = not page
	_hero.visible = page and hw > 0.0
	_center.offset_left = hw
	_speaker.visible = page and not _hero.visible
	var tall := UiTheme.tall(view)
	_banner.visible = tall and page
	_center.offset_top = 0.0
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER if tall else ScrollContainer.SCROLL_MODE_DISABLED
	_frame(tall, page)
	if tall:
		_layout_tall(view, page)
		return
	_watermark.get_parent().visible = page
	if page:
		_watermark.texture = UiTheme.icon(PAGE_MARKS.get(_mode, "sancak"))
	if _speaker.visible:
		_speaker_pic.texture = _hero_texture()
		_speaker_line.text = _hero_text()
		_speaker_line.custom_minimum_size.x = clampf(view.x * 0.24, 220.0, 380.0)
	if page:
		card.custom_minimum_size = Vector2(view.x - hw - 12.0, view.y - 12.0)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		# Phones: a wider card, so the window is not a narrow box in the middle.
		card.custom_minimum_size = Vector2(minf(view.x - 80.0, 1040.0) if _phone() else 840.0, 0)
		scroll.size_flags_vertical = Control.SIZE_FILL
	if not _hero.visible:
		return
	_hero.position = Vector2.ZERO
	_hero.size = Vector2(hw, view.y)
	var arch: TextureRect = _hero.get_node("Arch")
	arch.size = _hero.size
	var tex := _hero_texture()
	_hero_pic.texture = tex
	var ratio := 1.0 if tex == null else tex.get_size().y / maxf(tex.get_size().x, 1.0)
	var pw := hw - 16.0
	var ph := minf(view.y - 110.0, pw * ratio)
	pw = ph / ratio
	_hero_pic.position = Vector2((hw - pw) * 0.5, view.y - ph)
	_hero_pic.size = Vector2(pw, ph)
	var bubble: Control = _hero.get_node("Speech")
	bubble.position = Vector2(10, 8)
	bubble.size = Vector2(hw - 20.0, 0)
	_hero_line.custom_minimum_size.x = hw - 44.0

## Upright: a parchment sheet under a navy title bar; wide: the tiled window.
func _frame(tall: bool, page: bool) -> void:
	_crest.visible = not page and not tall
	_rule.visible = not tall
	_watermark.get_parent().visible = page and not tall
	card.add_theme_stylebox_override("panel", Paper.sheet(page) if tall else _wide_card)
	_center.theme = Paper.theme() if tall else null
	_bar.add_theme_stylebox_override("panel", Paper.bar() if tall else StyleBoxEmpty.new())
	_outer.move_child(_bar, 0 if tall else 1)
	_outer.add_theme_constant_override("separation", 0 if tall else 14)
	title_label.add_theme_stylebox_override("normal", StyleBoxEmpty.new() if tall else UiTheme.frame("ribbon"))
	for side in ["left", "right", "top", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, 0 if tall else 8)
		_pad.add_theme_constant_override("margin_" + side, {"left": 16, "right": 16, "top": 14, "bottom": 12}[side] if tall else 0)
	_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL if page else Control.SIZE_FILL
	body.add_theme_constant_override("separation", 12 if tall else 10)

## A short page is a sheet from the bottom edge with the city above it; a long
## one fills the screen.
const SHEET_LOW := 0.42

func _fit_sheet() -> void:
	var view := get_viewport_rect().size
	var room := view.y - _top_inset()
	var frame := card.get_combined_minimum_size().y
	if card.custom_minimum_size.y >= frame:
		card.custom_minimum_size.y = 0
		frame = card.get_combined_minimum_size().y
	var want := frame - scroll.get_combined_minimum_size().y + body.get_combined_minimum_size().y + 24.0
	var h := clampf(maxf(want, _sheet_h), room * SHEET_LOW, room)
	card.custom_minimum_size.y = h
	_center.offset_top = view.y - h

## Wrapped words need a few frames to learn their height; only then does the
## sheet remember it, and a new one becomes visible.
func _settle_sheet() -> void:
	card.modulate.a = 0.0
	for i in 3:
		await get_tree().process_frame
	if not visible or not is_page() or not _tall():
		card.modulate.a = 1.0
		return
	_fit_sheet()
	_sheet_h = card.custom_minimum_size.y
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate:a", 1.0, 0.12)
	tw.tween_method(func(v: float): card.position.y = v, 90.0, 0.0, 0.2)

## The page hides everything under it.
func covers_all() -> bool:
	return visible and is_page() and _tall() and card.modulate.a >= 1.0 and _sheet_h > 0.0 \
		and card.custom_minimum_size.y + _top_inset() >= get_viewport_rect().size.y - 2.0

func _top_inset() -> float:
	var screen := Vector2(DisplayServer.screen_get_size())
	if OS.has_feature("mobile") and screen.y > 0:
		return DisplayServer.get_display_safe_area().position.y * get_viewport_rect().size.y / screen.y
	return 0.0

## Upright: the page fills the screen under the camera hole, a window keeps a rim.
func _layout_tall(view: Vector2, page: bool) -> void:
	_hero.hide()
	_speaker.hide()
	_dim.color = Color(0.03, 0.06, 0.12, 0.6)
	card.custom_minimum_size = Vector2(view.x, maxf(_sheet_h, view.y * SHEET_LOW)) if page else Vector2(view.x - 28.0, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL if page else Control.SIZE_FILL
	if page:
		_banner.custom_minimum_size.y = clampf(view.y * 0.135, 130.0, 190.0)
		var where := _army_building if _mode == "army" else ""
		_banner.show_scene(TallPage.scene_of(_mode, where), _hero_texture(), _hero_text())

func _hero_id() -> String:
	match _mode:
		"settings", "cities", "resource", "site":
			return "kethuda"
		"daily":
			return "tuccar"
		"medrese":
			return "muderris"
		"army":
			return "kaptan" if _army_building == "tersane" else "serasker"
		"reports":
			match _report_filter:
				"letter":
					return "reisulkuttap"
				"spy":
					return "hafiye"
			return "serasker"
		"raid", "deploy", "tophane", "drill", "pashas", "conquest", "forts", "towers":
			return "serasker"
		"pirate":
			return "kaptan"
		"market", "iskele", "transport", "routes":
			return "tuccar"
		"blackmarket":
			return "hafiye"
		"plan", "works", "tale", "goc", "yurt":
			return "kethuda"
		"diplomacy", "treaties", "alliance", "letter", "ally", "square":
			return "reisulkuttap"
		"advisor":
			return _advisor if HEROES.has(_advisor) else "vezir"
	return "vezir"

func _hero_texture() -> Texture2D:
	if _mode == "pirate":
		return _art(10, "reis_boy")
	var id := _hero_id()
	for path in ["res://assets/ui/characters/%s_boy.png" % id, "res://assets/ui/characters/%s_boy.webp" % id, HEROES.get(id, HEROES["vezir"])]:
		if ResourceLoader.exists(path):
			return load(path)
	return null

const HERO_LINES := {
	"site": "Ocaklara işçi gönderirsek bereket artar.",
	"market": "İyi pazarlık hazineyi doldurur efendim.",
	"iskele": "Şaykalar yük bekliyor efendim.",
	"transport": "Yük hazır, gemiler bekliyor.",
	"colony": "Yeni bir sancak, yeni bir bereket!",
	"places": "Hangi adaya sancak dikelim paşam?",
	"missions": "Gemiler ve askerler yolda paşam.",
	"cities": "Sancaklarımız günden güne büyüyor.",
	"army": "Ordu hazır olmalı paşam.",
	"raid": "Hücum emrini bekliyoruz!",
	"deploy": "Askerler yola çıkmaya hazır.",
	"reports": "Cepheden haberler geldi paşam.",
	"tophane": "Toplar dökülsün, top arabaları hazırlansın!",
	"pirate": "Denizler bizim, reis!",
	"letter": "Kâğıt hazır, kalem sizde paşam.",
	"siege": "Emret paşam, düşmanı söküp atalım!",
	"governor": "Vali emrini bekler paşam.",
	"pashas": "Paşasız ordu, dümensiz gemidir.",
	"conquest": "Beş diyar, tek sancak paşam!",
	"forts": "Boğazı tutan, denizi tutar.",
	"works": "Taş üstüne taş, ad üstüne ad paşam.",
	"towers": "Suru aşan, kuleden kurtulamaz paşam!",
	"goc": "Yurt, dostun yanıdır paşam.",
	"yurt": "Birlikten kuvvet, kuvvetten külliye doğar.",
	"tale": "Kapıda haber var paşam, söz senin.",
	"shield": "Sultanımızın gölgesi üstümüzde.",
	"diplomacy": "Dostluk kılıçtan ucuzdur paşam.",
	"treaties": "Anlaşmalar ticaretin yoludur.",
	"kahvehane": "Bir fincan kahvenin kırk yıl hatırı vardır.",
	"abide": "Abide, adanın ortak emeğiyle yükselir.",
	"empire": "Bütün şehirlerin bir bakışta.",
	"resource": "Hazinemizin durumu bu paşam.",
	"help": "Ne merak edersen sor, anlatayım.",
	"settings": "Arman ve sancağın, şanındır paşam.",
	"advisor": "Buyurun paşam, arz edeyim.",
	"tasks": "Günün işlerini bitir, sandık senin paşam!",
	"alliance": "Birlikten kuvvet doğar paşam.",
	"ally": "Dost dar günde belli olur paşam.",
	"square": "Meydanda konuşulan yerde kalmaz paşam.",
	"vip": "Padişahın beratı, devletin bereketidir paşam.",
	"menu": "Devletin bütün işleri burada paşam.",
	"state": "Düzen kurulursa devlet ayakta kalır.",
	"plan": "Ustalar iş bekler, sırayı siz verin.",
	"routes": "Siz uyurken gemiler çalışsın efendim.",
	"blackmarket": "Burada soru sorulmaz efendim...",
	"guilds": "Esnafı memnun olan şehir hiç dağılmaz.",
	"swap": "Terazim doğrudur, malına mal veririm.",
	"titles": "Adın diyar diyar anılsın paşam.",
	"charity": "Hayır yapan el, dert görmez paşam.",
	"drill": "Önce harita üstünde savaşalım paşam.",
}

func _hero_text() -> String:
	match _mode:
		"divan":
			if GameState.coffee_step() > 0 and not GameState.coffee_serving():
				return "Kahve bitti paşam, halk huysuzlanıyor!"
			if GameState.happiness() < 0.0:
				return "Halk huzursuz paşam, memnuniyeti artıralım."
			if GameState.mood_low():
				return "Halkın keyfi kaçıyor paşam, bir hayır işi lazım."
			if GameState.amount("nufus") >= int(GameState.housing_cap()):
				return "Şehir doldu paşam, Divan'ı büyütelim."
			return "Halk memnun paşam, işler yolunda."
		"medrese":
			if int(GameState.workers.get("ilim", 0)) == 0:
				return "Medrese boş paşam, âlim atarsak ilim birikir."
			return "Âlimlerimiz çalışıyor efendim: %s ilim birikti." % GameState.format_amount(int(GameState.amount("ilim")))
		"army":
			if _army_building == "tersane":
				return "Rüzgâr bizden yana kaptan!"
			if _army_building == "hafiyehane":
				return "Duvarların da kulağı var paşam."
	return HERO_LINES.get(_mode, "Emret paşam.")
