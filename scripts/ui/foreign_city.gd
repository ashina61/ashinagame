extends Control
## The panel of someone else's city: who rules it, how strong it looks and
## every order that can be given against it or to it, as one grid of tiles. A
## sheet at the bottom edge, so the island stays in view above it.

signal order(kind: String, info: Dictionary)
signal notice(text: String, warn: bool)
signal closed

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const CityDialog := preload("res://scripts/ui/city_dialog.gd")
const WAR := Color("8e2c1c")
const SEA := Color("1f4f74")
const PEACE := Color("2b7a48")
## [order, name, icon, colour]
const ORDERS := [
	["raid", "Yağma et", "saldir", WAR],
	["occupy", "İşgal et", "sancak", WAR],
	["blockade", "Limanı ablukaya al", "gemi", SEA],
	["spy", "Hafiye gönder", "hafiye", SEA],
	["gift", "Hediye gönder", "odul", PEACE],
	["treaty", "Kültür anlaşması", "anlasma", PEACE],
]

var info := {}
var sheet: PanelContainer
var title_label: Label
var meta_label: Label
var guard_label: Label
var close_btn: Button
var tiles := {}   # order -> Button
var _art: TextureRect
var _chips: HFlowContainer
var _grid: GridContainer
var _more: Button
var _tween: Tween
var _measure := 0
var _rising := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	sheet = PanelContainer.new()
	sheet.name = "Sheet"
	var paper: StyleBox = Paper.sheet(true)
	paper.content_margin_left = 14
	paper.content_margin_right = 14
	paper.content_margin_top = 12
	paper.content_margin_bottom = 14
	sheet.add_theme_stylebox_override("panel", paper)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sheet)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	sheet.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	v.add_child(head)
	_art = TextureRect.new()
	_art.custom_minimum_size = Vector2(146, 118)
	_art.clip_contents = true
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	head.add_child(_art)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 1)
	head.add_child(words)
	title_label = _words(words, 28, Paper.HEAD, UiTheme.title_font())
	meta_label = _words(words, 19, Paper.INK, UiTheme.bold_font())
	guard_label = _words(words, 18, Paper.MUTED)
	close_btn = Button.new()
	close_btn.name = "CloseButton"
	close_btn.tooltip_text = "Kapat"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.icon = UiTheme.icon("kapat")
	close_btn.expand_icon = true
	close_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_btn.add_theme_constant_override("icon_max_width", 26)
	close_btn.custom_minimum_size = Vector2(50, 50)
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for state in ["normal", "hover", "pressed"]:
		close_btn.add_theme_stylebox_override(state, UiTheme.frame("medallion_dark", true))
	close_btn.pressed.connect(close)
	head.add_child(close_btn)
	_chips = HFlowContainer.new()
	_chips.add_theme_constant_override("h_separation", 6)
	_chips.add_theme_constant_override("v_separation", 6)
	v.add_child(_chips)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	v.add_child(_grid)
	for o in ORDERS:
		tiles[o[0]] = _tile(o)
		_grid.add_child(tiles[o[0]])
	_more = Button.new()
	_more.name = "More"
	_more.text = "İlişkiler ve hafiye görevleri"
	_more.focus_mode = Control.FOCUS_NONE
	_more.custom_minimum_size.y = 50
	_dress(_more, Paper.NAVY)
	_more.pressed.connect(func(): _give("relations"))
	v.add_child(_more)
	get_viewport().size_changed.connect(_place)
	GameState.missions_changed.connect(_refresh)
	GameState.treaties_changed.connect(_refresh)

func _words(to: Control, size_: int, color: Color, font: Font = null) -> Label:
	var l := UiTheme.label("", size_, color, font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if color.get_luminance() < 0.37:
		UiTheme.outline(l, 0)   # ink on paper
	to.add_child(l)
	return l

func _dress(b: Button, face: Color) -> void:
	b.add_theme_font_override("font", UiTheme.bold_font())
	b.add_theme_font_size_override("font_size", 19)
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, Paper.key(face, "pressed" if state == "pressed" else "normal"))
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color("fffaf0"))

func _tile(o: Array) -> Button:
	var b := Button.new()
	b.name = "Order_" + o[0]
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 128)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dress(b, o[3])
	var v := VBoxContainer.new()
	v.name = "Inside"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	var pic := TextureRect.new()
	pic.name = "Icon"
	pic.texture = UiTheme.icon(o[2])
	pic.custom_minimum_size = Vector2(0, 44)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	for part in [["Name", 18, Color("fffaf0"), UiTheme.bold_font()], ["State", 15, Color("ffe3a6"), null]]:
		var l := _words(v, part[1], part[2], part[3])
		l.name = part[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("line_spacing", -4)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(func(): _press(o[0]))
	return b

func open(about: Dictionary, picture: Texture2D) -> void:
	info = about
	_art.texture = picture
	if not visible:
		Audio.play("open")
	if _tween:
		_tween.kill()
	sheet.modulate.a = 0.0
	_rising = true
	show()
	_refresh()

func close() -> void:
	if visible:
		Audio.play("close")
		hide()
		closed.emit()

func _is_player() -> bool:
	return info.get("kind", "") == "remote"

func _refresh() -> void:
	if not visible:
		return
	var isl: String = info["island"]
	var spot: String = info["id"]
	var cell := GameData.island_grid(isl)
	title_label.text = info["name"]
	meta_label.text = "%s  ·  Seviye %d" % [info["owner"], info["level"]]
	for c in _chips.get_children():
		_chips.remove_child(c)
		c.queue_free()
	_chip("%s  %d:%d" % [GameData.island_brief(isl).get("name", ""), cell.x, cell.y], Paper.NAVY)
	_chip("Yol %s" % GameState.format_span(GameState.travel_seconds(GameState.city["island"], isl)), Paper.NAVY)
	if _is_player():
		_chip("Oyuncu", SEA)
		guard_label.text = "Başka bir oyuncunun şehri. Emirler, oyuncular arası savaş ve ticaret açılınca verilebilecek."
	else:
		var town := GameState.ai_city(isl, spot)
		var known := not GameState.intel(isl, spot).is_empty()
		guard_label.text = "Muhafız ~%d asker  ·  Sur %d\n%s" % [CityDialog.round_guess(GameState.Battle.count(town["units"])), town["wall"],
			"Limanında savaş gemileri var" if GameState.Battle.count(town["fleet"]) > 0 else "Limanı savunmasız"]
		if GameState.has_treaty(info["owner"]):
			_chip("Anlaşmalı", PEACE)
		if GameState.grudge_left(info["owner"]) > 0:
			_chip("Sana kinli · %s" % GameState.format_span(GameState.grudge_left(info["owner"])), WAR)
		if GameState.spies_at(isl, spot).size() > 0:
			_chip("Hafiyen içeride", SEA)
		elif known:
			_chip("Hafiye raporu var", SEA)
	var held := _held()
	if not held.is_empty():
		_chip("Senin işgalinde" if held["kind"] == "occupy" else "Senin ablukanda", WAR)
	_more.visible = not _is_player()
	for o in ORDERS:
		var why := _why_not(o[0])
		var inside: Control = tiles[o[0]].get_node("Inside")
		inside.get_node("Name").text = _name_of(o)
		inside.get_node("State").text = _state_of(o[0]) if why == "" else why
		tiles[o[0]].self_modulate = Color.WHITE if why == "" else Color(0.72, 0.7, 0.68)
		inside.modulate.a = 1.0 if why == "" else 0.8
	_place()

func _chip(text: String, face: Color) -> void:
	var p := PanelContainer.new()
	var look := UiTheme.box(face, Color.TRANSPARENT, 0, 12)
	look.content_margin_left = 12
	look.content_margin_right = 12
	look.content_margin_top = 4
	look.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", look)
	p.add_child(UiTheme.label(text, 17, Color("fffaf0"), UiTheme.bold_font()))
	_chips.add_child(p)

func _held() -> Dictionary:
	return GameState.stationed_at(info["island"], info["id"])

func _name_of(o: Array) -> String:
	if o[0] == _held().get("kind", ""):
		return "Orduyu geri çağır" if o[0] == "occupy" else "Ablukayı kaldır"
	if o[0] == "treaty" and GameState.has_treaty(info["owner"]):
		return "Anlaşmayı boz"
	return o[1]

## The short second line of a tile that can be used.
func _state_of(kind: String) -> String:
	match kind:
		"raid":
			return "Malını al, geri dön"
		"occupy":
			var held := _held()
			return "Haraç %s" % GameState.format_amount(GameState.tribute_of(held)) if held.get("kind", "") == "occupy" else "Şehirde kal, haraç topla"
		"blockade":
			return "Gemilerin dönsün" if _held().get("kind", "") == "blockade" else "Limanı kapat"
		"spy":
			return "Başarı %%%d" % roundi(GameState.spy_chance(info["island"], info["id"]) * 100.0)
		"gift":
			return "Kini yatıştır"
		"treaty":
			return "Dostluk biter" if GameState.has_treaty(info["owner"]) else "Memnuniyet artar"
	return ""

## Why an order cannot be given now, or "" when it can.
func _why_not(kind: String) -> String:
	if _is_player():
		return "Yakında"
	var held := _held()
	if held.get("kind", "") == kind:
		return ""
	match kind:
		"raid", "occupy":
			if kind == "occupy" and not held.is_empty():
				return "Ablukan sürüyor"
			return "Asker yok" if _units("land") == 0 else ""
		"blockade":
			if not held.is_empty():
				return "Şehir zaten elinde"
			return "Savaş gemisi yok" if _units("sea") == 0 else ""
		"spy":
			return "Hafiye yok" if GameState.unit_count("hafiye") < 1 else ""
		"gift":
			return "Kini yok" if GameState.grudge_left(info["owner"]) <= 0 else ""
		"treaty":
			var result := GameState.check_treaty(info["owner"])
			return "" if result in [GameState.Diplo.OK, GameState.Diplo.ALREADY] else {GameState.Diplo.NO_KERVANSARAY: "Kervansaray gerek",
				GameState.Diplo.FULL: "Anlaşma yeri dolu", GameState.Diplo.GRUDGE: "Sana kinli"}.get(result, "Olmaz")
	return ""

func _units(kind: String) -> int:
	var n := 0
	for unit_id in GameData.units:
		if GameData.unit(unit_id)["kind"] == kind:
			n += GameState.unit_count(unit_id)
	return n

func _press(kind: String) -> void:
	var why := _why_not(kind)
	if why != "":
		notice.emit({
			"Yakında": "Oyuncular arası savaş ve ticaret yakında açılacak",
			"Asker yok": "Önce Kışla'da asker yetiştir",
			"Savaş gemisi yok": "Abluka için Tersane'de savaş gemisi yap",
			"Hafiye yok": "Önce Hafiyehane'de hafiye yetiştir",
			"Kini yok": "Bu valiyle aranız iyi; hediyeye gerek yok",
			"Kervansaray gerek": "Anlaşma için önce Kervansaray kur",
			"Anlaşma yeri dolu": "Yeni anlaşma için Kervansaray'ı yükselt",
			"Sana kinli": "Vali sana kinli: hediye gönder ya da bekle",
		}.get(why, why), true)
		return
	var held := _held()
	if held.get("kind", "") == kind:
		if GameState.recall_station(held["id"]):
			notice.emit("Birlikler eve dönüyor", false)
		return
	match kind:
		"spy":
			var result := GameState.send_spy(info["island"], info["id"])
			notice.emit("Hafiye yola çıktı" if result == GameState.Mission.OK else CityDialog.mission_text(result), result != GameState.Mission.OK)
			_refresh()
		"treaty":
			if GameState.has_treaty(info["owner"]):
				GameState.cancel_treaty(info["owner"])
				notice.emit("Anlaşma bozuldu", true)
			else:
				var result := GameState.propose_treaty(info["owner"], info["name"])
				notice.emit("Anlaşma imzalandı" if result == GameState.Diplo.OK else CityDialog.diplo_text(result), result != GameState.Diplo.OK)
			_refresh()
		_:
			_give(kind)

func _give(kind: String) -> void:
	var about := info
	close()
	order.emit(kind, about)

## Full width along the bottom edge; a landscape phone keeps the six in a row.
## Wrapped lines know their height only once they have their width, so the sheet
## is measured on the next frames and laid along the edge then.
func _place() -> void:
	if not visible:
		return
	_measure += 1
	var mine := _measure
	var view := get_viewport_rect().size
	var tall := UiTheme.tall(view)
	_grid.columns = 3 if tall else 6
	var wide := view.x if tall else minf(view.x, 1100.0)
	sheet.position.x = floorf((view.x - wide) * 0.5)
	sheet.size.x = wide
	for i in 2:
		await get_tree().process_frame
		if mine != _measure or not visible:
			return
		sheet.size = Vector2(wide, sheet.get_combined_minimum_size().y)
	var to := floorf(view.y - sheet.size.y)
	if not _rising:
		sheet.position.y = to
		sheet.modulate.a = 1.0
		return
	_rising = false
	sheet.position.y = to + 80.0
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(sheet, "position:y", to, 0.22)
	_tween.tween_property(sheet, "modulate:a", 1.0, 0.15)
