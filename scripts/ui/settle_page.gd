extends RefCounted
## Where to found a sancak and what it takes: the list of islands with room, the
## page that sends the settlers off, and moving the capital. Rules: core/settle.gd.
## Drawn with the parts of tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const NEED_ICONS := {"study": "ilim", "palace": "divan", "ships": "gemi", "actions": "seferler"}

var p: RefCounted   # tall_pages.gd
## The goods to take along are on show.
var _packing := false

func _init(pages: RefCounted) -> void:
	p = pages

func fresh() -> void:
	_packing = false

# --- Where ------------------------------------------------------------------------------------

func places(body: Control) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var settle: RefCounted = gs.settle
	d.title_label.text = "Nereye sancak kuralım?"
	var v: VBoxContainer = p._card(body, "Right")
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(UiTheme.icon("sancak"), Vector2(84, 84)))
	var c: VBoxContainer = p._column(h, 2)
	var used: int = gs.cities.size() + settle.on_the_way()
	p._head(c, "%d şehrin var, en çok %d" % [gs.cities.size(), gs.max_cities()], 25)
	if not gs.has_research(settle.STUDY):
		c.add_child(p._text("Önce Medrese'de %s araştırılmalı." % GameData.research_def(settle.STUDY).get("name", ""), 20, Paper.RED))
	elif gs.building_level("palace", 0) < 1:
		c.add_child(p._text("Önce başkentte Payitaht Sarayı kurulmalı.", 20, Paper.RED))
	elif used >= gs.max_cities():
		c.add_child(p._text("Bütün sancaklarını kurdun: en çok %d sancak olur." % settle.most_colonies() if settle.next_palace() == 0
			else "Yeni sancak için Payitaht Sarayı %d. seviye olmalı." % settle.next_palace(), 20, Paper.RED))
	else:
		c.add_child(p._text("%d sancak daha kurabilirsin." % (gs.max_cities() - used), 20, Paper.GREEN, true))
	_ladder(v)
	v.add_child(p._text("Sende olmayan malın adasını seç: her şehir kendi adasının malını çıkarır. Yollar %s şehrinden sayılır." % gs.city["name"], 20, Paper.MUTED))
	for place in settle.places():
		_place(body, place)
	p._add(body, p._btn("World", "Dünya haritasında kendim bakayım", false, func():
		d.view_wanted.emit("world")
		d.close()))
	_ask_server(settle.places())

## The five sancaks as steps: founded, next, or what they will ask for.
func _ladder(v: Control) -> void:
	var settle: RefCounted = p.gs.settle
	var have: int = settle.colonies()
	for i in settle.most_colonies():
		var line: HBoxContainer = p._line(v, 10)
		line.name = "Step_%d" % (i + 1)
		line.modulate.a = 1.0 if i <= have else 0.62
		line.add_child(p._pic(UiTheme.icon("onay" if i < have else "sancak"), 30))
		var title: Label = p._text("%d. sancak" % (i + 1), 20, Paper.GREEN if i < have else Paper.INK, i <= have)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.custom_minimum_size.x = 112
		title.size_flags_horizontal = Control.SIZE_FILL
		line.add_child(title)
		if i < have:
			line.add_child(p._text("Kuruldu", 20, Paper.GREEN))
			continue
		var level: Label = p._text("Saray %d" % int(settle.palace_levels()[i]), 20,
			Paper.INK if p.gs.building_level("palace", 0) >= int(settle.palace_levels()[i]) else Paper.RED)
		line.add_child(level)
		var price: HBoxContainer = UiTheme.cost_row({"akce": settle.cost(i)["akce"]}, 20, -1, false)
		line.add_child(price)

func _place(body: Control, place: Dictionary) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var id: String = place["island"]
	var v: VBoxContainer = p._card(body, "Place_" + id, place["new"])
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(WorldMap.picture(id), Vector2(124, 100), 2))
	var c: VBoxContainer = p._column(h, 2)
	p._head(c, GameData.island_brief(id).get("name", ""), 25)
	var good: HBoxContainer = p._line(c, 6)
	good.add_child(p._pic(UiTheme.resource_icon(place["resource"]), 34))
	good.add_child(p._text(GameData.resource_name(place["resource"]) + (" · sende yok" if place["new"] else " · zaten çıkıyor"), 20,
		Paper.GREEN if place["new"] else Paper.MUTED, true))
	c.add_child(p._text("%d boş yer · yol %s" % [place["spots"].size(), gs.format_duration(place["seconds"])], 20, Paper.INK))
	var row: HBoxContainer = p._line(v, 10)
	row.add_child(p._btn("Look", "Adaya bak", false, func():
		d.close()
		d.map_target.emit(id), 58))
	row.add_child(p._btn("Choose", "Buraya kur", true, func(): d.open_colony(id, place["spots"][0]), 58))

var _asked := {}

## Online the islands on the list may hold towns of other players: asked once, then drawn anew.
func _ask_server(list: Array) -> void:
	var d: Control = p.d
	var online: Node = d.get_node_or_null("/root/Online")
	if online == null or not online.is_online():
		return
	var news := false
	for place in list:
		if not _asked.has(place["island"]):
			_asked[place["island"]] = true
			news = true
			await online.fetch_island(place["island"])
	if news and is_instance_valid(d) and d.visible and d._mode == "places":
		d._rebuild()

# --- Setting out -------------------------------------------------------------------------------

func _load() -> Dictionary:
	var out := {}
	for res in p.d._cargo:
		if int(p.d._cargo[res]) > 0:
			out[res] = int(p.d._cargo[res])
	return out

func colony(body: Control) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var settle: RefCounted = gs.settle
	var id: String = d._colony["island"]
	var isl: Dictionary = GameData.island_data(id)
	d.title_label.text = "Sancak kur · %s" % isl.get("name", "")
	_land(body, id, isl)
	# Its name.
	var named: VBoxContainer = p._card(body, "Naming")
	var line: HBoxContainer = p._line(named, 12)
	line.add_child(p._pic(UiTheme.icon("kalem"), 44))
	var field := LineEdit.new()
	field.name = "NameField"
	field.text = d._colony["name"]
	field.max_length = gs.NAME_MAX
	field.placeholder_text = "Sancağın adı"
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = 56
	field.add_theme_font_size_override("font_size", 23)
	field.text_changed.connect(func(t: String): d._colony["name"] = t)
	line.add_child(field)
	# What it takes.
	var list: VBoxContainer = p._card(body, "Needs", false, 6)
	p._head(list, "Gerekenler", 25)
	list.add_child(p._text("Yerleşimciler ve mallar %s şehrinden çıkar." % gs.city["name"], 20, Paper.MUTED))
	for need in settle.needs(_load()):
		_need(list, need["id"], need["name"])
	_goods(body)
	p._stats(body, "Voyage", [
		[UiTheme.icon("kaynaklar"), "Yükleme", func(): return gs.format_duration(gs.loading_seconds(_load()))],
		[UiTheme.icon("sure"), "Yolculuk", func(): return gs.format_duration(gs.travel_seconds(gs.city["island"], id))],
		[UiTheme.icon("gemi"), "Şayka", func(): return str(settle.ships_needed(_load()))]])
	if gs.shielded():
		var warn: Label = p._text("İkinci şehrin kurulunca Sultan'ın himayesi kalkar; şehirlerine saldırılabilir. Geri dönüşü yok.", 20, Paper.RED, true)
		warn.name = "ShieldWarning"
		p._add(body, warn)
	p.orderly._go(body, "Found", "Yola çıkar", d._found_colony, func(): return gs.check_colony(id, d._colony["spot"], _load()))
	# What comes after.
	var after: VBoxContainer = p._card(body, "After", false, 6)
	p._head(after, "Varınca ne olur?", 24)
	var stock: Array = []
	for res in settle.rule("stock", {}):
		stock.append("%s %s" % [gs.format_amount(int(settle.rule("stock", {})[res])), GameData.resource_name(res).to_lower()])
	after.add_child(p._text("Şehir bir Divanhane, %d kişi ve %s ile başlar." % [settle.people(), ", ".join(stock)], 20, Paper.INK))
	after.add_child(p._text("%d şehirle yolsuzluk çıkmasın diye her sancakta Sancakbeyi Konağı %d. seviye olmalı." % [
		gs.cities.size() + settle.on_the_way() + 1, gs.cities.size() + settle.on_the_way()], 20, Paper.INK))
	if settle.colonies() + 1 < settle.most_colonies():
		after.add_child(p._text("Bundan sonraki sancak %s akçe ve Saray %d. seviye ister." % [
			gs.format_amount(settle.cost(settle.colonies() + 1)["akce"]), int(settle.palace_levels()[settle.colonies() + 1])], 20, Paper.MUTED))

func _land(body: Control, id: String, isl: Dictionary) -> void:
	var gs: Node = p.gs
	var good: String = isl.get("resource", "")
	var v: VBoxContainer = p._card(body, "Land")
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(WorldMap.picture(id), Vector2(150, 122), 2))
	var c: VBoxContainer = p._column(h, 3)
	p._head(c, isl.get("name", ""), 26)
	var mine: bool = good in gs.settle.own_goods()
	var row: HBoxContainer = p._line(c, 6)
	row.add_child(p._pic(UiTheme.resource_icon(good), 36))
	row.add_child(p._text("%s çıkar; %s." % [GameData.resource_name(good), "zaten bir şehrin çıkarıyor" if mine else "sende olmayan mal"], 20, Paper.INK if mine else Paper.GREEN, true))
	c.add_child(p._text("Koru %d · ocak %d. seviye" % [gs.site_level("kereste", id), gs.site_level(good, id)], 20, Paper.MUTED))
	var monument: Dictionary = GameData.island_abide(id)
	if not monument.is_empty():
		c.add_child(p._text("Abidesi: %s" % monument.get("name", ""), 20, Paper.MUTED))

## One thing that is needed: a tick, what there is, and where to get what is missing.
func _need(to: Control, id: String, name: String) -> void:
	var gs: Node = p.gs
	var row: HBoxContainer = p._line(to, 10)
	row.name = "Need_" + id
	row.custom_minimum_size.y = 46
	row.add_child(p._pic(UiTheme.icon(NEED_ICONS[id]) if NEED_ICONS.has(id) else UiTheme.resource_icon("nufus" if id == "people" else id), 38))
	row.add_child(p._text(name, 21, Paper.INK, true))
	var count := UiTheme.label("", 21, Paper.INK, UiTheme.bold_font())
	row.add_child(count)
	var fetch: Button = p._btn("Get", "Bul", false, _source(id), 46)
	fetch.custom_minimum_size.x = 84
	fetch.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(fetch)
	var tick: TextureRect = p._pic(UiTheme.icon("onay"), 34)
	row.add_child(tick)
	p._live(func():
		for need in gs.settle.needs(_load()):
			if need["id"] == id:
				tick.visible = need["ok"]
				fetch.visible = not need["ok"]
				count.text = "" if id == "study" else "%s / %s" % [gs.format_amount(need["have"]), gs.format_amount(need["need"])]
				count.add_theme_color_override("font_color", Paper.GREEN if need["ok"] else Paper.RED))

func _source(id: String) -> Callable:
	var d: Control = p.d
	var gs: Node = p.gs
	return func():
		match id:
			"study":
				d.open_medrese()
			"palace":
				if not gs.is_capital():
					gs.switch_city(0)
				var plot: String = gs.plot_with("palace")
				if plot != "":
					d.open_building(plot)
				else:
					d.close()
					d.view_wanted.emit("city")
					d.notice.emit("Boş bir arsaya Payitaht Sarayı kur" if gs.has_research(gs.settle.STUDY) else "Önce Sancak Nizamı'nı araştır", false)
			"ships":
				d.open_iskele()
			"people":
				d.open_divan("isciler")
			"actions":
				d.open_missions()
			_:
				d.open_resource(id)

func _goods(body: Control) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var v: VBoxContainer = p._card(body, "Load", false, 4)
	var h: HBoxContainer = p._line(v, 12)
	h.add_child(p._pic(UiTheme.icon("kaynaklar"), 50))
	var c: VBoxContainer = p._column(h, -2)
	p._head(c, "Yanlarına mal ver", 24)
	c.add_child(p._text("Şehir çabuk kurulur. Her %s mal için bir şayka daha gerekir; yeni ambar her maldan en çok %s alır." % [
		gs.format_amount(gs.ship_capacity()), gs.format_amount(gs.settle.store_room())], 20, Paper.MUTED))
	if not _packing:
		v.add_child(p._btn("Pack", "Mal seç", false, func():
			_packing = true
			d._rebuild(), 56))
		return
	for res in GameData.econ("resources", []):
		if res != "akce":
			p.orderly._good(v, res, gs.settle.most_cargo(res))

# --- A new capital --------------------------------------------------------------------------------

## On the page of the Sancakbeyi Konağı and on the list of cities: this sancak becomes the capital.
func seat_button(to: Control) -> void:
	var d: Control = p.d if p.d else null
	var gs: Node = d.get_node("/root/GameState")
	if gs.is_capital():
		return
	var name: String = gs.city["name"]
	var price: String = gs.format_amount(int(gs.settle.seat_cost().get("akce", 0)))
	var b: Button = d.state._sure("Seat", "Başkent yap · %s akçe" % price, func():
		var why: String = gs.settle.take_seat()
		d.notice.emit(why if why != "" else "Payitaht artık %s" % name, why != "")
		if why == "":
			d.close()
		else:
			d._rebuild())
	b.custom_minimum_size.y = 58
	to.add_child(b)
	if d.state._armed == "Seat":
		var why: String = gs.settle.check_seat()
		to.add_child(d._label(why if why != "" else "Bu şehrin Konağı Saray olur; %s şehrindeki Saray yıkılır ve orası sancak kalır." % gs.cities[0]["name"], UiTheme.SIZE_SMALL, d.C_WARN))
