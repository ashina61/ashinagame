extends Control
## Modal card over the city: the build menu for an empty plot and the Divan
## (population, tax, workers). Built in code so it follows GameData.

signal closed
signal notice(text: String, warn: bool)

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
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
var _worker_rows: Dictionary = {}   # resource -> {"title", "slider"}
var _site := ""
var _target := -1
var _cargo: Dictionary = {}
var _colony: Dictionary = {}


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
	card.custom_minimum_size = Vector2(840, 0)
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
	title_label = UiTheme.title("")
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
	GameState.research_changed.connect(_refresh_live)
	GameState.missions_changed.connect(func():
		if _mode in ["missions", "iskele", "transport", "colony"]:
			_rebuild())
	GameState.city_changed.connect(func():
		if _mode in ["divan", "medrese", "iskele", "market", "transport"]:
			close())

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
	info.add_child(UiTheme.label(GameData.building_name(building_id), 23, C_TEXT, UiTheme.bold_font()))
	var summary := _label(GameData.building(building_id).get("summary", ""), 16, C_MUTED)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size = Vector2(440, 0)
	info.add_child(summary)
	var cost := GameData.build_cost(building_id, 1)
	var cost_label := _label("", 17, C_MUTED)
	info.add_child(cost_label)
	var btn := _button("Kur", true)
	btn.name = "Build"
	btn.custom_minimum_size = Vector2(150, 64)
	btn.pressed.connect(func():
		if GameState.start_upgrade(_plot_id, building_id) == GameState.Result.OK:
			notice.emit("%s inşaatı başladı" % GameData.building_name(building_id), false)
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
	title_label.text = "%s · Halk ve işçiler" % GameState.city.get("name", "")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	for key in ["nufus", "memnuniyet", "buyume", "vergi"]:
		var name_text: String = {
			"nufus": "Nüfus", "memnuniyet": "Memnuniyet", "buyume": "Nüfus artışı",
			"vergi": "Vergi geliri"}[key]
		grid.add_child(_label(name_text, 21, C_MUTED))
		var value := _label("", 21, C_TEXT)
		value.name = "Stat_" + key
		grid.add_child(value)
		_live_labels[key] = value
	for res in GameState.city_sites():
		body.add_child(HSeparator.new())
		_worker_row(res)
	body.add_child(_label("Ocakta çalışan işçi vergi ödemez ama kaynak üretir.", 16, C_MUTED))

# --- Medrese ----------------------------------------------------------------

func open_medrese() -> void:
	_mode = "medrese"
	_rebuild()
	show()

func _fill_medrese() -> void:
	title_label.text = "Medrese · Araştırma"
	var points := _label("", 22, C_TEXT)
	_live_labels["points"] = points
	body.add_child(points)
	_worker_row("ilim")
	for branch in GameData.branches:
		var header := UiTheme.label(branch["name"], 24, UiTheme.C_ACCENT, UiTheme.title_font())
		body.add_child(header)
		for r in GameData.research_in_branch(branch["id"]):
			body.add_child(_research_row(r))

func _research_row(r: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.name = "Research_" + r["id"]
	row.add_theme_stylebox_override("panel", _box(C_ROW, Color("5d4532"), 1, 8))
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 8)
	row.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	m.add_child(h)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	info.add_child(UiTheme.label("%s  ·  %s ilim" % [r["name"], GameState.format_amount(int(r["cost"]))], 21, C_TEXT, UiTheme.bold_font()))
	var text := _label(r.get("text", ""), 16, C_MUTED)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(480, 0)
	info.add_child(text)
	var btn := _button("Araştır", true)
	btn.name = "Research"
	btn.custom_minimum_size = Vector2(170, 56)
	btn.pressed.connect(func():
		if GameState.do_research(r["id"]) == GameState.Research.OK:
			notice.emit("Araştırma tamamlandı: %s" % r["name"], false))
	h.add_child(btn)
	_live_labels["r_" + r["id"]] = btn
	return row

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
	bar.add_theme_stylebox_override("background", _box(Color("1b1410"), Color("5d4532"), 1, 5))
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
	var title := _label("", 21, C_TEXT)
	body.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var minus := _button("−", false)
	minus.name = "Minus_" + res
	minus.custom_minimum_size = Vector2(72, 60)
	row.add_child(minus)
	var slider := HSlider.new()
	slider.name = "Workers_" + res
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 48)
	slider.step = 1
	slider.value_changed.connect(func(v: float):
		if int(v) != int(GameState.workers[res]):
			GameState.set_workers(res, int(v)))
	row.add_child(slider)
	var plus := _button("+", false)
	plus.name = "Plus_" + res
	plus.custom_minimum_size = Vector2(72, 60)
	row.add_child(plus)
	minus.pressed.connect(func(): GameState.set_workers(res, int(GameState.workers[res]) - 1))
	plus.pressed.connect(func(): GameState.set_workers(res, int(GameState.workers[res]) + 1))
	_worker_rows[res] = {"title": title, "slider": slider}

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
	_cargo.clear()
	_open("transport")

func open_colony(island_id: String, spot: String) -> void:
	_colony = {"island": island_id, "spot": spot}
	_open("colony")

func _open(mode: String) -> void:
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

func _fill_market() -> void:
	title_label.text = "Bedesten · Tüccar"
	var limit := _label("", 21, C_MUTED)
	_live_labels["limit"] = limit
	body.add_child(limit)
	for res in ["kereste", "mermer", "kahve", "cini", "guherchile"]:
		var row := HBoxContainer.new()
		row.name = "Trade_" + res
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		var name_label := UiTheme.label(GameData.resource_name(res), 22, C_TEXT, UiTheme.bold_font())
		name_label.custom_minimum_size = Vector2(150, 0)
		row.add_child(name_label)
		var price := _label("", UiTheme.SIZE_SMALL, C_MUTED)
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
	var target: Dictionary = GameState.cities[_target]
	title_label.text = "Kaynak gönder · %s" % target["name"]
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
		var result := GameState.send_transport(_target, cargo)
		if result == GameState.Mission.OK:
			notice.emit("Şayka yola çıktı", false)
			close()
		else:
			notice.emit(mission_text(result), true))
	body.add_child(send)
	_live_labels["send"] = send

func _fill_colony() -> void:
	var isl := GameData.island_data(_colony["island"])
	title_label.text = "Sancak kur · %s" % isl.get("name", "")
	var cost := GameState.colony_cost()
	body.add_child(_label("Bu boş yere yeni bir şehir kurulur. Yerleşimciler şayka ile yola çıkar.", 21, C_TEXT))
	var lines := _label("", 21, C_MUTED)
	lines.text = "Bedel: %s, %d nüfus, 1 şayka\nYolculuk: %s" % [
		cost_text(cost), int(GameData.econ("colony", {}).get("population", 40)),
		GameState.format_duration(GameState.travel_seconds(GameState.city["island"], _colony["island"]))]
	body.add_child(lines)
	var state := _label("", 21, C_WARN)
	_live_labels["colony_state"] = state
	body.add_child(state)
	var go := _button("Yola çıkar", true)
	go.name = "Found"
	go.custom_minimum_size = Vector2(240, 64)
	go.pressed.connect(func():
		var result := GameState.found_colony(_colony["island"], _colony["spot"])
		if result == GameState.Mission.OK:
			notice.emit("Yerleşimciler yola çıktı", false)
			close()
		else:
			notice.emit(mission_text(result), true))
	body.add_child(go)
	_live_labels["found"] = go

func _fill_missions() -> void:
	title_label.text = "Seferler"
	if GameState.missions.is_empty():
		body.add_child(_label("Denizde gemi yok. Boştaki şayka: %d" % GameState.ships_free(), 21, C_MUTED))
		return
	for m in GameState.missions:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var isl := GameData.island_data(m["island"])
		var what := "Kaynak taşıma" if m["kind"] == "transport" else "Sancak kurma"
		var l := UiTheme.label("%s · %s · %d şayka" % [what, isl.get("name", ""), m["ships"]], 21, C_TEXT, UiTheme.bold_font())
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var t := _label("", 21, UiTheme.C_ACCENT)
		row.add_child(t)
		_live_labels["mission_" + m["id"]] = t

func _fill_cities() -> void:
	title_label.text = "Şehirlerim (%d / %d)" % [GameState.cities.size(), GameState.max_cities()]
	for i in range(GameState.cities.size()):
		var c: Dictionary = GameState.cities[i]
		var row := HBoxContainer.new()
		row.name = "City_%d" % i
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		info.add_child(UiTheme.label(c["name"] + ("  (başkent)" if i == 0 else ""), 23, C_TEXT, UiTheme.bold_font()))
		info.add_child(_label("%s · %s nüfus" % [GameData.island_data(c["island"]).get("name", ""), GameState.format_amount(floori(c["population"]))], UiTheme.SIZE_SMALL, C_MUTED))
		var go := _button("Burada" if i == GameState.current else "Geç", i != GameState.current)
		go.name = "Go"
		go.disabled = i == GameState.current
		go.custom_minimum_size = Vector2(150, 60)
		var index := i
		go.pressed.connect(func():
			GameState.switch_city(index)
			close())
		row.add_child(go)
	if GameState.cities.size() < GameState.max_cities():
		body.add_child(_label("Yeni şehir için adada boş bir yere dokun ve \"Sancak kur\" de.", UiTheme.SIZE_SMALL, C_MUTED))
	else:
		body.add_child(_label("Daha çok şehir için Payitaht Sarayı'nı yükselt.", UiTheme.SIZE_SMALL, C_MUTED))

func _refresh_sea() -> void:
	match _mode:
		"iskele":
			if _live_labels.has("fleet"):
				_live_labels["fleet"].text = "Şayka: %d  ·  limanda %d  ·  denizde %d" % [GameState.ships, GameState.ships_free(), GameState.ships_away()]
				_live_labels["buy"].text = "Şayka al · %s akçe" % GameState.format_amount(GameState.ship_price())
				_live_labels["buy"].disabled = not GameState.can_buy_ship()
		"market":
			if _live_labels.has("limit"):
				_live_labels["limit"].text = "Tek alışverişte en çok %s birim · Akçe: %s" % [
					GameState.format_amount(GameState.market_limit()), GameState.format_amount(GameState.amount("akce"))]
				for res in ["kereste", "mermer", "kahve", "cini", "guherchile"]:
					_live_labels["price_" + res].text = "Alış %d · satış %s akçe · elde %s" % [
						GameState.buy_price(res), str(snappedf(GameState.sell_price(res), 0.1)), GameState.format_amount(GameState.amount(res))]
					_live_labels["Buy_" + res].disabled = GameState.market_limit() < 100 or GameState.amount("akce") < 100 * GameState.buy_price(res)
					_live_labels["Sell_" + res].disabled = GameState.market_limit() < 100 or GameState.amount(res) < 100
		"transport":
			if _live_labels.has("voyage"):
				var target: Dictionary = GameState.cities[_target]
				var need := GameState.ships_for(_cargo)
				_live_labels["voyage"].text = "Yolculuk %s  ·  gereken şayka %d / boşta %d" % [
					GameState.format_duration(GameState.travel_seconds(GameState.city["island"], target["island"])), need, GameState.ships_free()]
				for res in GameData.econ("resources", []):
					if _live_labels.has("cargo_" + res):
						_live_labels["cargo_" + res].text = "%s: %s" % [GameData.resource_name(res), GameState.format_amount(int(_cargo.get(res, 0)))]
				_live_labels["send"].disabled = need == 0 or need > GameState.ships_free()
		"colony":
			if _live_labels.has("found"):
				var result := GameState.check_colony(_colony["island"], _colony["spot"])
				_live_labels["colony_state"].text = "" if result == GameState.Mission.OK else mission_text(result)
				_live_labels["found"].disabled = result != GameState.Mission.OK
		"missions":
			for m in GameState.missions:
				var key: String = "mission_" + m["id"]
				if _live_labels.has(key):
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
		GameState.Mission.MAX_CITIES: "Daha çok şehir için Payitaht Sarayı'nı yükselt",
		GameState.Mission.NO_POPULATION: "Yeterli boşta nüfus yok (40 gerekir)",
	}.get(result, "Yapılamıyor")

# --- Shared ----------------------------------------------------------------

func _rebuild() -> void:
	if _mode == "":
		return
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	_live_labels.clear()
	_worker_rows.clear()
	if _mode == "build":
		_fill_build_menu()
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
	elif _mode == "colony":
		_fill_colony()
	elif _mode == "missions":
		_fill_missions()
	elif _mode == "cities":
		_fill_cities()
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
				cost_text(price), GameState.format_duration(GameState.build_time(building_id, 1))]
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
	if _mode == "medrese" and _live_labels.has("points"):
		_live_labels["points"].text = "İlim: %s  ·  %s / saat" % [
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
	_refresh_sea()
	for res in _worker_rows:
		var entry: Dictionary = _worker_rows[res]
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

static func _box(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	return UiTheme.box(bg, border, width, radius)

static func _label(text: String, size: int, color: Color) -> Label:
	return UiTheme.label(text, size, color)

static func _button(text: String, primary: bool) -> Button:
	return UiTheme.button(text, primary)
