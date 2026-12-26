extends RefCounted
## Upright pages laid out from scratch: every building page opens with the building
## itself (picture, level, what the next level brings, one green button), then its
## work as cards. fill() says whether it drew the page; city_dialog.gd draws the rest.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const NextLevel := preload("res://scripts/ui/next_level.gd")
const Kesif := preload("res://scripts/core/kesif.gd")
const Advisors := preload("res://scripts/core/advisors.gd")
const HOME := {"divan": "divan", "medrese": "medrese", "market": "bedesten", "iskele": "iskele", "kahvehane": "kahvehane",
	"tophane": "tophane", "pirate": "korsan_kalesi", "abide": "cami", "blackmarket": "karaborsa", "charity": "vakif_dairesi",
	"treaties": "kervansaray", "routes": "haritahane"}
const GOODS := ["kereste", "mermer", "kahve", "cini", "guherchile"]

var _sure := preload("res://scripts/ui/sure.gd").new()   # Tuğra is asked twice
var d: Control
var gs: Node
var envoy: RefCounted = preload("res://scripts/ui/envoy_page.gd").new(self)
var ulak: RefCounted = preload("res://scripts/ui/ulak_page.gd").new(self)
var siege: RefCounted = preload("res://scripts/ui/siege_page.gd").new(self)
var orderly: RefCounted = preload("res://scripts/ui/orderly_pages.gd").new(self)
var vali: RefCounted = preload("res://scripts/ui/vali_page.gd").new(self)
var settle: RefCounted = preload("res://scripts/ui/settle_page.gd").new(self)
var meydan: RefCounted = preload("res://scripts/ui/meydan_page.gd").new(self)
var bazaar: RefCounted = preload("res://scripts/ui/bazaar_page.gd").new(self)
var ally: RefCounted = preload("res://scripts/ui/ally_page.gd").new(self)
var pasha: RefCounted = preload("res://scripts/ui/pasa_page.gd").new(self)
const Scaffold := preload("res://scripts/scaffold.gd")
const DepoBar := preload("res://scripts/ui/depo_bar.gd")
var great: RefCounted = preload("res://scripts/ui/eser_page.gd").new(self)
var conquest: RefCounted = preload("res://scripts/ui/fetih_page.gd").new(self)
var road: RefCounted = preload("res://scripts/ui/kesif_page.gd").new(self)
var patrol: RefCounted = preload("res://scripts/ui/devriye_page.gd").new(self)
var towers: RefCounted = preload("res://scripts/ui/kule_page.gd").new(self)
var goc: RefCounted = preload("res://scripts/ui/goc_page.gd").new(self)
var yurt: RefCounted = preload("res://scripts/ui/yurt_page.gd").new(self)
var forts: RefCounted = preload("res://scripts/ui/hisar_page.gd").new(self)
var muhtesip: RefCounted = preload("res://scripts/ui/muhtesip_page.gd").new(self)
var me: RefCounted = preload("res://scripts/ui/profil_page.gd").new(self)
var _ticks: Array[Callable] = []
var market_tab := "tuccar"
var _amount := 0          # which step of the market amounts
var _cost_shown := {}

func _init(dialog: Control) -> void:
	d = dialog

## No "Emin misin?" outlives the page it was asked on.
func disarm() -> void:
	_sure.forget()
	ulak.forget()
	siege.forget()
	orderly._sure = ""
	vali._sure = ""
	pasha._sure = false
	meydan._sure = false
	goc._sure = false
	towers.fresh()
	yurt._armed = ""

func fill(body: VBoxContainer, mode: String) -> bool:
	var drawn := _draw_page(body, mode)
	if drawn:
		for l in body.find_children("*", "Label", true, false):
			if not l.has_meta("rim"):
				l.add_theme_constant_override("outline_size", 0)   # ink on paper needs no rim
	return drawn

func _draw_page(body: VBoxContainer, mode: String) -> bool:
	gs = d.get_node("/root/GameState")
	var home: String = d._army_building if mode == "army" else HOME.get(mode, "")
	if home != "" and mode != "abide" and gs.building_level(home) > 0:
		_level_card(body, home, gs.plot_with(home))
	match mode:
		"building": _building(body)
		"divan":
			if d._divan_tab == "isciler":
				return false
			_people(body)
		"army": _army(body)
		"market": _market(body)
		"iskele": _harbour(body)
		"kahvehane": _coffee(body)
		"tophane": _forge(body)
		"pirate": _pirate(body)
		"daily": _daily(body)
		"quest": _quest(body)
		"resource": _resource(body)
		"site": _site(body)
		"empire":
			if d._empire_tab == "inventory":
				return false
			_empire(body)
		"advisor": _advisor(body)
		"diplomacy": envoy.relations(body)
		"letter": envoy.desk(body, d._letter_to)
		"siege": siege.fill(body)
		"abide": orderly.abide(body)
		"transport": orderly.cargo(body)
		"raid": orderly.raid(body)
		"deploy": orderly.march(body)
		"colony": settle.colony(body)
		"places": settle.places(body)
		"governor": vali.fill(body)
		"ally": ally.fill(body)
		"square": meydan.fill(body)
		"pashas": pasha.fill(body)
		"works": great.works(body)
		"tale": great.tale(body)
		"conquest": conquest.fill(body)
		"patrol": patrol.fill(body)
		"road": road.road(body)
		"goc": goc.fill(body)
		"towers": towers.fill(body)
		"yurt": yurt.fill(body)
		"forts": forts.fill(body)
		"muhtesip": muhtesip.fill(body)
		"settings":
			me.fill(body)
			return true
		"reports": ulak.list(body)
		"report": ulak.one(body)
		"shield": siege.shield(body)
		_: return false
	return true

## Called with every live refresh of the dialog.
## The old page is gone, and with it what kept its numbers fresh.
func hush() -> void:
	_ticks.clear()
	_cost_shown.clear()

func tick() -> void:
	for t in _ticks:
		t.call()

func _live(what: Callable) -> void:
	_ticks.append(what)
	what.call()

# --- Parts -----------------------------------------------------------------------------

func _add(to: Control, c: Control) -> Control:
	c.set_meta("skinned", true)
	c.set_meta("fitted", true)
	to.add_child(c)
	return c

func _card(to: Control, node_name: String, lit := false, gap := 8) -> VBoxContainer:
	var p := PanelContainer.new()
	p.name = node_name
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", Paper.card(lit))
	_add(to, p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	p.add_child(v)
	return v

func _line(to: Control, gap := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	to.add_child(h)
	return h

func _column(to: Control, gap := 2) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", gap)
	to.add_child(v)
	return v

func _text(text: String, size := 20, color := Paper.INK, bold := false) -> Label:
	var l := UiTheme.label(text, size, color, UiTheme.bold_font() if bold else null)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _head(to: Control, text: String, size := 25) -> Label:
	var l := UiTheme.label(text, size, Paper.HEAD, UiTheme.title_font())
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(l)
	return l

func _section(to: Control, text: String) -> void:
	_add(to, UiTheme.label(text, 27, Paper.HEAD, UiTheme.title_font()))

func _pic(tex: Texture2D, side: int) -> TextureRect:
	return d._thumb(tex, side)

## A picture on a soft tile.
func _framed(tex: Texture2D, box: Vector2, inset := 6) -> PanelContainer:
	var p := PanelContainer.new()
	var look := UiTheme.box(Color("f0dfb6"), Paper.CARD_EDGE, 1, 14)
	look.set_content_margin_all(inset)
	p.add_theme_stylebox_override("panel", look)
	p.custom_minimum_size = box
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_pic(tex, int(minf(box.x, box.y)) - inset * 2))
	p.get_child(0).size_flags_vertical = Control.SIZE_EXPAND_FILL
	return p

## A wide picture on top of an encyclopedia entry.
func portrait(to: Control, tex: Texture2D) -> void:
	_add(to, _framed(tex, Vector2(0, 210), 4))

## `plot`: where it stands; a house whose walls are going up is shown as it is now.
func _building_pic(id: String, level: int, plot := "") -> Texture2D:
	var job: Dictionary = gs.job_for(plot) if plot != "" else {}
	if not job.is_empty():
		var half := Scaffold.picture_of(job, gs.job_progress(job))
		if half:
			return half
	var tex := GameData.building_texture(id, maxi(level, 1), GameData.straight_at(plot))
	if tex == null:
		return UiTheme.icon("divan")
	var crop := AtlasTexture.new()
	crop.atlas = tex
	crop.region = GameData.painted_part(tex)
	return crop

## A tap on a card that is not a drag of the page.
func tap(face: Control, does: Callable) -> void:
	var from := [Vector2.INF]
	face.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				from[0] = e.global_position
			elif from[0].distance_to(e.global_position) < 14.0:
				does.call())

func _btn(node_name: String, text: String, main: bool, does: Callable, high := 62) -> Button:
	var b := UiTheme.button(text, main)
	b.name = node_name
	if main:
		Paper.paint(b, Paper.GREEN)
	b.custom_minimum_size.y = high
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(does)
	b.set_meta("plain", true)
	d._squish(b)
	return b

func _bar(to: Control, high := 18) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.custom_minimum_size = Vector2(0, high)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(b)
	return b

## Small numbers side by side: [[icon, caption, value() -> String], ...]
func _stats(to: Control, node_name: String, items: Array, columns := 3) -> void:
	var grid := GridContainer.new()
	grid.name = node_name
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_add(to, grid)
	for item in items:
		var v := _card(grid, "Stat", false, 0)
		var h := _line(v, 8)
		h.add_child(_pic(item[0], 44))
		var c := _column(h, -3)
		var value := UiTheme.label("", 23, Paper.INK, UiTheme.bold_font())
		value.clip_text = true
		c.add_child(value)
		var caption := UiTheme.label(item[1], 20, Paper.MUTED)
		caption.add_theme_font_size_override("font_size", 18)
		caption.clip_text = true
		c.add_child(caption)
		var says: Callable = item[2]
		_live(func():
			var t: String = says.call()
			if value.text != t:
				value.text = t)

func _price(to: Control, key: String, cost: Dictionary, seconds := -1) -> void:
	var sign_of := "%s|%d|%s" % [str(cost), seconds, str(gs.can_afford(cost))]
	if _cost_shown.get(key, "") == sign_of:
		return
	_cost_shown[key] = sign_of
	for c in to.get_children():
		to.remove_child(c)
		c.queue_free()
	var row := UiTheme.cost_row(cost, 21, seconds, false)
	for c in row.get_children():
		row.remove_child(c)
		to.add_child(c)
	row.free()

func _flow(to: Control, gap := 14) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", 4)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(f)
	return f

func _chip(to: Control, text: String) -> void:
	var l := UiTheme.label(text, 20, Paper.INK, UiTheme.bold_font())
	l.add_theme_stylebox_override("normal", Paper.chip())
	to.add_child(l)

static func _spaced(name: String) -> String:
	return name if name.ends_with("%") else name + " "

## What the level gives, with what the next one gives.
func _gains(to: Control, id: String, level: int, most := 9) -> void:
	var def := GameData.building(id)
	var top := int(def.get("max_level", 20))
	var shown := 0
	for key in def.get("effects", {}):
		var now := roundi(GameData.effect(id, key, level))
		var after := roundi(GameData.effect(id, key, mini(level + 1, top)))
		_chip(to, "%s%s%s" % [_spaced(d.EFFECT_NAMES.get(key, key)), gs.format_amount(now), " ➜ %s" % gs.format_amount(after) if after != now else ""])
		shown += 1
		if shown >= most:
			return

# --- The building on its own page ------------------------------------------------------

## Picture, level, gains; under them either the running work or the price and "Yükselt".
func _level_card(body: Control, id: String, plot: String) -> void:
	var level: int = gs.level_of(plot)
	var v := _card(body, "LevelCard")
	if d._mode == "abide":
		_head(v, GameData.building_name(id), 24)
	var h := _line(v, 14)
	h.add_child(_framed(_building_pic(id, level, plot), Vector2(136, 112)))
	var c := _column(h, 5)
	_head(c, "Seviye %d" % level if level > 0 else "Kuruluyor", 28)
	if level >= GameData.max_level(id):
		_gains(_flow(c, 6), id, level, 2)
	if c.get_child_count() < 2 or c.get_child(1).get_child_count() == 0:
		c.add_child(_text(str(GameData.building(id).get("summary", "")).get_slice(". ", 0).trim_suffix(".") + ".", 20, Paper.MUTED))
	_next(v, id, level)
	_work(v, id, plot, level)

## What the coming level brings, line by line; new things stand out.
func _next(v: VBoxContainer, id: String, level: int) -> void:
	var lines: Array = NextLevel.lines(gs, id, level)
	if lines.is_empty():
		return
	var box := PanelContainer.new()
	box.name = "Next"
	var look := UiTheme.box(Color("eef3e0"), Color("8fae6b"), 1, 12)
	look.set_content_margin_all(10)
	box.add_theme_stylebox_override("panel", look)
	v.add_child(box)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	box.add_child(list)
	list.add_child(_text("Seviye %d olunca" % (level + 1), 21, Paper.GREEN, true))
	for l in lines:
		var h := _line(list, 8)
		h.add_child(_pic(d.unit_picture(l["unit"]) if l.has("unit") else UiTheme.icon(l.get("icon", "yukselt")), 40 if l.has("unit") else 28))
		h.add_child(_text(l["text"], 20, Paper.GREEN if l.get("fresh", false) else Paper.INK, l.get("fresh", false)))
	if id == "divan" and gs.current == 0:
		road.after(v, level + 1)

func _work(v: VBoxContainer, id: String, plot: String, level: int) -> void:
	var job: Dictionary = gs.job_for(plot)
	if not job.is_empty():
		var h := _line(v)
		var c := _column(h, 4)
		var left := _text("", 21, Paper.INK, true)
		c.add_child(left)
		var bar := _bar(c)
		var done := _btn("Finish", "", true, func():
			if not _sure.finish(gs, gs.job_for(plot)):
				return
			var err: String = await d.get_node("/root/Vip").speed_up(plot)
			d.notice.emit(err if err != "" else "İnşaat bitti", err != ""))
		done.custom_minimum_size.x = 210
		done.size_flags_horizontal = Control.SIZE_SHRINK_END
		h.add_child(done)
		_live(func():
			left.text = "Seviye %d yapılıyor · %s" % [job["target_level"], gs.format_duration(gs.seconds_left(job))]
			bar.value = gs.job_progress(job)
			var price: int = gs.speedup_cost(job)
			done.text = "Bitir · bedava" if price == 0 else "Emin misin? %d Tuğra" % price if _sure.finish_asked(gs, job) else "Bitir · %d Tuğra" % price
			done.disabled = price > gs.tugra())
		return
	if level >= int(GameData.building(id).get("max_level", 20)):
		v.add_child(_text("Bu bina en üst seviyede.", 20, Paper.MUTED))
		return
	var row := _line(v)
	var price := _flow(row)
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var up := _btn("LevelUp", "Yükselt", true, func(): d.risk(plot, _raise.bind(id, plot)))
	up.custom_minimum_size.x = 210
	up.size_flags_horizontal = Control.SIZE_SHRINK_END
	up.icon = UiTheme.icon("yukselt")
	up.add_theme_constant_override("icon_max_width", 34)
	row.add_child(up)
	_live(func():
		_price(price, "up", gs.next_level_cost(plot), gs.build_time(id, level + 1))
		var r: int = gs.check_upgrade(plot)
		var waits: bool = r in [gs.Result.BUSY, gs.Result.NOT_ENOUGH]
		up.text = "Sıraya ekle" if waits else "Yükselt"
		up.disabled = r != gs.Result.OK and not waits)

func _raise(id: String, plot: String) -> void:
	var r: int = gs.start_upgrade(plot)
	if r == gs.Result.OK:
		d.notice.emit("%s inşaatı başladı" % GameData.building_name(id), false)
	elif r in [gs.Result.BUSY, gs.Result.NOT_ENOUGH]:
		var why: String = gs.realm.add_plan(plot)
		d.notice.emit(why if why != "" else "%s sıraya eklendi" % GameData.building_name(id), why != "")
	else:
		d.notice.emit("Şimdi yükseltilemez", true)

## The window of a building that has no work page of its own.
func _building(body: Control) -> void:
	var plot: String = d._plot_id
	var id: String = gs.building_of(plot)
	var level: int = gs.level_of(plot)
	d.title_label.text = GameData.building_name(id)
	var v := _card(body, "Sides")
	var pic := _framed(_building_pic(id, level, plot), Vector2(0, 300), 4)
	pic.name = "BigPicture"
	v.add_child(pic)
	_head(v, "Seviye %d" % level if level > 0 else "Kuruluyor", 28).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var about := _text(GameData.building(id).get("summary", ""), 21, Paper.MUTED)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(about)
	var gains := _flow(v, 8)
	gains.alignment = FlowContainer.ALIGNMENT_CENTER
	# The box of the next level says it all; the chips are for a finished building.
	if level >= GameData.max_level(id):
		_gains(gains, id, level)
	else:
		gains.hide()
	_next(v, id, level)
	_work(v, id, plot, level)
	if id in ["ambar", "antrepo"]:
		_depot(body)
	_looks(body, id, level)
	d._fill_works(id)

## The store of the town, good by good: how much there is, how much of it no raider can take.
func _depot(body: Control) -> void:
	var v := _card(body, "Depot", false, 9)
	var h := _line(v, 8)
	_head(h, "Depoda", 25)
	var room := UiTheme.label("", 20, Paper.MUTED, UiTheme.bold_font())
	h.add_child(room)
	_live(func(): room.text = "Her maldan %s" % gs.format_amount(int(gs.storage_cap())))
	for res in ["kereste", "mermer", "kahve", "cini", "guherchile"]:
		var l := _line(v, 10)
		l.add_child(_pic(UiTheme.resource_icon(res), 38))
		var bar := DepoBar.new()
		l.add_child(bar)
		var n := UiTheme.label("", 20, Paper.INK, UiTheme.bold_font())
		n.custom_minimum_size.x = 104
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.add_child(n)
		_live(func():
			bar.set_to(gs.amount(res), gs.storage_cap(), gs.safe_amount())
			n.text = gs.format_amount(gs.amount(res)))
	var key := _line(v, 8)
	key.add_child(_pic(preload("res://assets/ui/iznik_10/siper.webp"), 30))
	var says := _text("", 20, Paper.INK)
	says.name = "Kept"
	key.add_child(says)
	_live(func(): says.text = "Her maldan %s birimi yağmacı bulamaz. Fazlası (sarı) açıkta kalır; Ambar yükseldikçe korunan artar." % gs.format_amount(gs.safe_amount()))

var _looks_open := false

## When the next look of a building comes; a tap shows all of them, five to a row, the coming ones in shadow.
func _looks(body: Control, id: String, level: int) -> void:
	var steps: Array = GameData.tier_levels
	if steps.size() < 2:
		return
	var v := _card(body, "Looks")
	var next := GameData.next_look(level, int(GameData.building(id).get("max_level", 20)))
	var news := _text("Bina en görkemli hâlinde." if next == 0 else "Bu yükseltmede bina yeni bir görünüm kazanır." if next == level + 1 else "Sıradaki yeni görünüm: Seviye %d" % next, 22, Paper.GREEN if next == level + 1 else Paper.INK)
	news.name = "NextLook"
	news.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(news)
	var row: HBoxContainer
	var now := GameData.tier_for_level(level)
	news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _looks_open:
		news.reparent(_line(v, 10))
		var small := _pic(GameData.look_picture(id, mini(now + 1, steps.size() - 1)), 64)
		if now + 1 < steps.size():
			small.modulate = Color(0.16, 0.11, 0.07, 0.6)
		news.get_parent().add_child(small)
		news.get_parent().move_child(small, 0)
		news.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var more := _btn("AllLooks", "Hepsi", false, func():
			_looks_open = true
			d._rebuild(), 52)
		more.size_flags_horizontal = Control.SIZE_SHRINK_END
		more.custom_minimum_size.x = 120
		news.get_parent().add_child(more)
		return
	for i in steps.size():
		if i % 5 == 0:
			row = _line(v, 6)
		var c := _column(row, 0)
		var pic := _pic(GameData.look_picture(id, i), 84)
		pic.custom_minimum_size = Vector2(0, 84)
		pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i > now:
			pic.modulate = Color(0.16, 0.11, 0.07, 0.5)
		c.add_child(pic)
		var l := UiTheme.label("Şimdi" if i == now else "Sv. %d" % steps[i], 20, Paper.GREEN if i == now else Paper.INK if i < now else Paper.MUTED, UiTheme.bold_font())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)

# --- Divan ------------------------------------------------------------------------------

func _tabs(body: Control, pairs: Array, now: String, pick: Callable) -> void:
	body.add_child(d._tab_row(pairs, now, pick))

func _people(body: Control) -> void:
	d.title_label.text = "%s · Halk" % gs.city.get("name", "")
	_tabs(body, [["halk", "Halk"], ["isciler", "İşçiler"]], "halk", func(id: String):
		d._divan_tab = id
		d._rebuild())
	var v := _card(body, "People")
	var h := _line(v, 14)
	var face := _pic(null, 84)
	h.add_child(face)
	var c := _column(h, 4)
	var mood := _head(c, "")
	var count := _text("", 21)
	c.add_child(count)
	var bar := _bar(c)
	_live(func():
		var joy: float = gs.happiness()
		face.texture = UiTheme.icon("yuz_mutlu" if joy > 50 else ("yuz_hos" if joy >= 0 else "yuz_uzgun"))
		mood.text = "Halk memnun" if joy > 50 else ("Halk sakin" if joy >= 0 else "Halk huzursuz")
		count.text = "%s / %s kişi" % [gs.format_amount(gs.amount("nufus")), gs.format_amount(int(gs.housing_cap()))]
		bar.max_value = maxf(1.0, gs.housing_cap())
		bar.value = gs.amount("nufus"))
	_stats(body, "Tiles", [
		[UiTheme.icon("memnuniyet"), "Memnuniyet", func(): return "%+d" % roundi(gs.happiness())],
		[UiTheme.icon("artis"), "Nüfus artışı", func(): return "%+.1f / saat" % gs.growth_per_hour() if absf(gs.growth_per_hour()) > 0.05 else "Durdu"],
		[UiTheme.resource_icon("akce"), "Vergi", func(): return "%s / saat" % gs.format_amount(roundi(gs.rate_per_hour("akce")))],
		[UiTheme.resource_icon("kahve"), "Kahve ikramı", func(): return d.coffee_short()],
		[UiTheme.icon("yolsuzluk"), "Yolsuzluk", func(): return "Yok" if gs.corruption() <= 0.0 else "%%%d" % roundi(gs.corruption() * 100.0)],
		[UiTheme.icon("seferler"), "Boşta hamle", func(): return "%d / %d" % [gs.actions_free(), gs.action_points()]],
	], 2)
	if gs.mood_low():
		_add(body, _text("Halkın keyfi azaldı. %s." % gs.mood_advice(), 20, Paper.RED))
	if gs.corruption() > 0.0:
		_add(body, _text("Yolsuzluk vergiyi ve üretimi düşürür. %s." % gs.corruption_advice(), 20, Paper.RED))
	if gs.graft() > 0.0:
		var bribes := _card(body, "Graft")
		_add(bribes, _text("Rüşvet %%%d  ·  saatte %%%d azalır" % [ceili(gs.graft() * 100.0), roundi(float(GameData.econ("graft", {}).get("fades_per_hour", 0.01)) * 100.0)], 22, Paper.HEAD, true))
		_add(bribes, _text("Tuğrayla biten inşaat, toplu asker yazma ve bir seferde çok akçe harcama rüşveti artırır.", 18, Paper.MUTED))
		_add(bribes, _btn("Audit", "Müfettiş gönder · %d akçe" % gs.audit_cost(), gs.audit_check() == "", func():
			var why: String = gs.send_audit()
			d.notice.emit(why if why != "" else "Müfettiş defterleri inceledi, rüşvet azaldı", why != "")
			d._rebuild()))

# --- Kışla, Tersane, Hafiyehane ------------------------------------------------------------

func _army(body: Control) -> void:
	var b: String = d._army_building
	d.title_label.text = GameData.building_name(b)
	var batch: Dictionary = gs.training_in(b)
	if not batch.is_empty():
		var h := _line(_card(body, "Batch", true), 14)
		h.add_child(_framed(d.unit_picture(batch["unit"]), Vector2(84, 84)))
		var c := _column(h, 5)
		var l := _text("", 21, Paper.INK, true)
		c.add_child(l)
		var bar := _bar(c)
		var stop := _btn("CancelTraining", "İptal", false, func():
			if gs.cancel_training(b):
				d.notice.emit("Yetiştirme iptal edildi, bedel geri verildi", false), 56)
		Paper.paint(stop, Paper.RED)
		stop.custom_minimum_size.x = 112
		stop.size_flags_horizontal = Control.SIZE_SHRINK_END
		h.add_child(stop)
		_live(func():
			l.text = "%d %s talimde · %s" % [batch["count"], GameData.unit_name(batch["unit"]), gs.format_duration(gs.seconds_left(batch))]
			bar.value = gs.job_progress(batch))
		_line_up(body, b)
	var ids := GameData.units_of(b)
	if ids.is_empty():
		return
	if not d._recruit in ids:
		d._recruit = ids[0]
	if ids.size() > 1:
		_roster(body, ids)
	_unit(body, d._recruit)
	_stats(body, "Summary", [
		[UiTheme.resource_icon("nufus"), "Boşta halk", func(): return str(gs.citizens())],
		[UiTheme.icon("gemi" if b == "tersane" else "harp"), "Mevcut", func():
			var n := 0
			for x in d._home_of(b).values():
				n += int(x)
			return str(n)],
		[UiTheme.resource_icon("akce"), "Bakım / saat", func(): return gs.format_amount(roundi(gs.upkeep()))],
	])
	if gs.unit_count(d._recruit) > 0:
		body.add_child(UiTheme.label("Terhis", 27, Paper.HEAD, UiTheme.title_font()))
		d.state.discharge(body, false, d._recruit)

var _roster_at := 0

## Every unit of the house on one strip that slides sideways, right above the training card:
## choosing and training need no trip down the page.
func _roster(body: Control, ids: Array) -> void:
	var slide := ScrollContainer.new()
	slide.name = "Roster"
	slide.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	slide.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	slide.custom_minimum_size.y = 136
	_add(body, slide)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	slide.add_child(row)
	for id in ids:
		_pick(row, id)
	for b in row.get_children():
		# Four and a half fit: the cut one says that the strip goes on.
		b.custom_minimum_size = Vector2(108, 132)
		var name_of: Label = b.get_node("Face").get_child(1)
		var called := name_of.text.replace("\n", " ")
		var wide := func(at: int, text: String) -> float: return UiTheme.bold_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, at).x
		var lines: Array = [called] if wide.call(18, called) <= 96.0 else Array(called.split(" "))   # a long name stands in two lines
		var size := 20 if lines.size() == 1 else 18
		while size > 14 and lines.any(func(x): return wide.call(size, x) > 96.0):
			size -= 1
		name_of.text = "\n".join(lines)
		name_of.add_theme_constant_override("line_spacing", -3)
		name_of.add_theme_font_size_override("font_size", size)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
	slide.get_h_scroll_bar().value_changed.connect(func(x: float): _roster_at = int(x))
	var chosen: Control = row.get_node("Pick_" + d._recruit)
	var kept := _roster_at
	(func():
		if is_instance_valid(slide):
			# Where the finger left it, unless the chosen one would be out of sight.
			var x := chosen.position.x
			slide.scroll_horizontal = int(clampf(kept, x + chosen.size.x - slide.size.x, x))).call_deferred()

## Who drills next: the batches that wait, each with its own way out.
func _line_up(body: Control, b: String) -> void:
	var line: Array = gs.training_line(b)
	if line.size() < 2:
		return
	var v := _card(body, "Line", false, 6)
	v.add_child(_text("Sırada %d / %d" % [line.size() - 1, maxi(gs.training_slots(), line.size()) - 1], 21, Paper.HEAD, true))
	for i in range(1, line.size()):
		var batch: Dictionary = line[i]
		var h := _line(v, 10)
		h.add_child(_pic(d.unit_picture(batch["unit"]), 52))
		h.add_child(_text("%d %s · %s" % [batch["count"], GameData.unit_name(batch["unit"]), gs.format_duration(int(float(batch["finish"]) - float(batch["start"])))], 20))
		var at := i
		var out := _btn("Drop_%d" % i, "Çıkar", false, func():
			if gs.cancel_training(b, at):
				d.notice.emit("Sıradan çıkarıldı, bedel geri verildi", false), 52)
		out.custom_minimum_size.x = 100
		out.size_flags_horizontal = Control.SIZE_SHRINK_END
		h.add_child(out)

func _tile(node_name: String, tex: Texture2D, caption: String, lit := false, high := 148) -> Button:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, high)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, Paper.card(lit or state == "pressed"))
	var v := VBoxContainer.new()
	v.name = "Face"
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 6
	v.offset_bottom = -8
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var p := _pic(tex, 60)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(p)
	var l := UiTheme.label(caption, 20, Paper.INK, UiTheme.bold_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := UiTheme.bold_font()
	var size := 20
	var room := 520.0 / 4.0 - 16.0 if high < 160 else 160.0
	while size > 18 and font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	l.add_theme_font_size_override("font_size", size)
	if " " in caption and font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		l.text = caption.replace(" ", "\n")
		l.add_theme_font_size_override("font_size", 17)
		l.add_theme_constant_override("line_spacing", -5)
	l.clip_text = true
	v.add_child(l)
	d._squish(b)
	return b

func _pick(grid: Control, id: String) -> void:
	var open: bool = gs.unit_available(id) == gs.Army.OK
	var b := _tile("Pick_" + id, d.unit_picture(id), GameData.unit_name(id), id == d._recruit)
	b.pressed.connect(func():
		d._recruit = id
		d._rebuild())
	grid.add_child(b)
	if not open:
		b.get_node("Face").get_child(0).modulate = Color(1, 1, 1, 0.4)
		var lock := _pic(UiTheme.icon("kilit"), 34)
		lock.position = Vector2(8, 8)
		b.add_child(lock)
	var n: int = gs.unit_count(id)
	if n > 0:
		var badge := UiTheme.label(str(n), 20, Color("fff3df"), UiTheme.bold_font())
		UiTheme.outline(badge, 0)
		var look := UiTheme.box(Paper.NAVY, Paper.GOLD, 1, 12)
		look.set_content_margin_all(2)
		look.content_margin_left = 8
		look.content_margin_right = 8
		badge.add_theme_stylebox_override("normal", look)
		badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.offset_top = 6
		badge.offset_right = -6
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(badge)

## The chosen unit: large picture, its numbers, a slider and one button.
func _unit(body: Control, id: String) -> void:
	var u := GameData.unit(id)
	var v := _card(body, "Unit_" + id, false, 10)
	var h := _line(v, 14)
	h.add_child(_framed(d.unit_picture(id), Vector2(150, 164)))
	var c := _column(h, 2)
	_head(c, u["name"], 28)
	c.add_child(_text(GameData.role_name(u["role"]), 20, Paper.MUTED))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	c.add_child(grid)
	var fields := [["saldir", u["attack"], "Saldırı"], ["harp", u.get("armor", 0), "Zırh"], ["memnuniyet", u["hp"], "Can"], ["kaynaklar", u.get("upkeep", 0), "Bakım"]]
	if u.has("wall_damage"):
		fields.append(["topcu", u["wall_damage"], "Sur"])
	if u["kind"] == "land":
		fields.append(["gemi", u.get("size", 1), "Yer"])
	for f in fields:
		var cell := _line(grid, 5)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(_pic(UiTheme.icon(f[0]), 32))
		var cc := _column(cell, -4)
		cc.add_child(UiTheme.label(d._num(float(f[1])), 25, Paper.INK, UiTheme.bold_font()))
		var cap := UiTheme.label(f[2], 20, Paper.MUTED)
		cap.add_theme_font_size_override("font_size", 19)
		cc.add_child(cap)
	var state: int = gs.unit_available(id)
	if state != gs.Army.OK:
		var why := _line(v)
		why.add_child(_pic(UiTheme.icon("kilit"), 40))
		why.add_child(_text(d.army_text(state, id), 22, Paper.RED, true))
		return
	var row := _line(v, 10)
	var slider := HSlider.new()
	slider.name = "Count"
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 50)
	var minus: Button = d._round_step("Minus", "−")
	var plus: Button = d._round_step("Plus", "+")
	minus.pressed.connect(func(): slider.value -= 1)
	plus.pressed.connect(func(): slider.value += 1)
	row.add_child(minus)
	row.add_child(slider)
	row.add_child(plus)
	var total := UiTheme.label("", 26, Paper.HEAD, UiTheme.title_font())
	total.custom_minimum_size.x = 104
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(total)
	var price := _flow(v, 16)
	var train := _btn("Train", "Yetiştir", true, func():
		var n := int(d._train_counts.get(id, 0))
		var r: int = gs.train(id, n)
		d.notice.emit(("%d %s sıraya girdi" if gs.training_line(u["building"]).size() > 1 else "%d %s talime başladı") % [n, u["name"]] if r == gs.Army.OK else d.army_text(r, id), r != gs.Army.OK), 68)
	v.add_child(train)
	slider.max_value = maxi(1, gs.max_trainable(id))
	slider.value = clampi(int(d._train_counts.get(id, 10)), 0, gs.max_trainable(id))
	slider.value_changed.connect(func(x: float): d._train_counts[id] = int(x))
	d._train_counts[id] = int(slider.value)
	_live(func():
		var most: int = gs.max_trainable(id)
		slider.max_value = maxi(most, 1)
		if slider.value > most:
			slider.value = most
		var n := int(slider.value)
		total.text = "%d / %d" % [n, most]
		var cost: Dictionary = gs.unit_cost(id, maxi(n, 1)).duplicate()
		cost["nufus"] = maxi(n, 1) * int(u.get("people", 1))
		_price(price, "unit", cost, gs.train_seconds(id, maxi(n, 1)))
		var r: int = gs.check_train(id, n)
		train.disabled = r != gs.Army.OK
		var behind: bool = not gs.training_in(u["building"]).is_empty()
		train.text = ("%d %s sıraya ekle" if behind else "%d %s yetiştir") % [n, u["name"]] if r == gs.Army.OK else (("Sıra dolu" if gs.berat_active() else "Yetişen asker var · Beratla sıraya eklenir") if r == gs.Army.BUSY else ("Kaynak ya da halk yetmiyor" if most == 0 else "Adet seç")))

# --- Bedesten ----------------------------------------------------------------------------

func _market(body: Control) -> void:
	d.title_label.text = "Bedesten"
	var limit: int = gs.market_limit()
	if limit < 1:
		d._empty_state(d._art(8, "terazi").resource_path, "Şehrinde Bedesten yok", "Tüccarla alım satım Bedesten'le açılır. Boş bir arsaya Bedesten kur.", [["Şehre dön", func(): d.close()]])
		return
	_tabs(body, [["tuccar", "Tüccar"], ["pazar", "Oyuncu pazarı"], ["benim", "Tekliflerim" + (" (%d)" % gs.pazar["mine"].size() if not gs.pazar["mine"].is_empty() else "")]], market_tab, func(id: String):
		market_tab = id
		d._rebuild())
	if market_tab == "pazar":
		bazaar.stalls(body)
		return
	if market_tab == "benim":
		bazaar.mine(body)
		return
	var sizes := [100, maxi(100, limit / 2), limit]
	_amount = clampi(_amount, 0, 2)
	var n: int = mini(sizes[_amount], limit)
	_tabs(body, [["m0", "100 birim"], ["m1", "%s birim" % gs.format_amount(sizes[1])], ["m2", "En çok %s" % gs.format_amount(limit)]], "m%d" % _amount, func(id: String):
		_amount = int(id.right(1))
		d._rebuild())
	for res in GOODS:
		var good: String = res
		var v := _card(body, "Trade_" + good)
		var h := _line(v, 12)
		h.add_child(_framed(UiTheme.resource_icon(good), Vector2(72, 72)))
		var c := _column(h, 0)
		c.custom_minimum_size.x = 128
		_head(c, GameData.resource_name(good), 24)
		var stock := UiTheme.label("", 20, Paper.MUTED)
		c.add_child(stock)
		var buy := _btn("Buy", "", true, func(): _trade(good, n), 72)
		var sell := _btn("Sell", "", false, func(): _trade(good, -n), 72)
		for b in [buy, sell]:
			b.custom_minimum_size.x = 142
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.add_theme_font_size_override("font_size", 22)
			h.add_child(b)
		_live(func():
			var dear: float = gs.market_mood(good)
			var cheap: float = gs.market_mood(good, false)
			var moved := dear > 1.02 or cheap < 0.98
			stock.text = "Depoda %s" % gs.format_amount(gs.amount(good)) if not moved else \
				("Alış %%%d pahalı" % roundi(dear * 100.0 - 100.0) if dear > 1.02 else "Satış %%%d ucuz" % roundi(100.0 - cheap * 100.0)) \
				+ "\n%s sonra düzelir" % gs.format_duration(gs.market_calm_seconds(good))
			stock.add_theme_color_override("font_color", Paper.RED if moved else Paper.MUTED)
			var pay: int = gs.trade_price(good, n)
			buy.text = "Al\n%s akçe" % gs.format_amount(pay)
			sell.text = "Sat\n%s akçe" % gs.format_amount(gs.trade_price(good, -n))
			buy.disabled = gs.amount("akce") < pay
			sell.disabled = gs.amount(good) < n)
	_add(body, _text("Aynı maldan art arda çok alırsan tüccar fiyatı yükseltir, çok satarsan düşürür; birkaç saatte eski fiyatına döner. Bedesten büyüdükçe daha çok mal döner.", 20, Paper.MUTED))

func _trade(res: String, units: int) -> void:
	if gs.trade(res, units):
		d.notice.emit("%s %d %s" % ["Alındı:" if units > 0 else "Satıldı:", absi(units), GameData.resource_name(res).to_lower()], false)
	else:
		d.notice.emit(d.mission_text(gs.Mission.PORT_SHUT) if gs.siege.port_shut() else "Bu alışveriş yapılamıyor", true)

# --- İskele -----------------------------------------------------------------------------

## A line that leads to another page.
func _link(to: Control, node_name: String, tex: Texture2D, title: String, text: String, does: Callable) -> void:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 92
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Paper.card(state == "pressed"))
	b.pressed.connect(does)
	_add(to, b)
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 14
	h.offset_right = -14
	h.offset_bottom = -3
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.add_child(_pic(tex, 58))
	var c := _column(h, -2)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head(c, title, 24)
	var l := UiTheme.label(text, 20, Paper.MUTED)
	l.clip_text = true
	c.add_child(l)
	h.add_child(UiTheme.label("›", 40, Color("b08a4a"), UiTheme.bold_font()))

func _harbour(body: Control) -> void:
	d.title_label.text = "İskele"
	_stats(body, "Fleet", [
		[UiTheme.icon("gemi"), "Şayka", func(): return str(gs.ships)],
		[d._art(9, "capa"), "Limanda", func(): return str(gs.ships_free())],
		[UiTheme.icon("seferler"), "Denizde", func(): return str(gs.ships_away())],
	])
	var v := _card(body, "Ship", true, 10)
	var h := _line(v, 14)
	h.add_child(_framed(UiTheme.icon("gemi"), Vector2(112, 100)))
	var c := _column(h, 2)
	_head(c, "Yeni şayka")
	c.add_child(_text("%s mal ya da %s asker taşır. İskele büyüdükçe ikisi de artar." % [gs.format_amount(gs.ship_capacity()), gs.format_amount(gs.ship_places())], 20, Paper.MUTED))
	var buy := _btn("BuyShip", "", true, func():
		if gs.buy_ship():
			d.notice.emit("Yeni şayka limanda", false), 66)
	v.add_child(buy)
	_live(func():
		buy.text = "Satın al · %s akçe" % gs.format_amount(gs.ship_price())
		buy.disabled = not gs.can_buy_ship())
	_link(body, "Missions", UiTheme.icon("seferler"), "Seferler", "Yoldaki gemiler ve askerler", d.open_missions)
	_link(body, "Routes", UiTheme.icon("ada"), "Düzenli seferler", "Mal şehirler arasında kendiliğinden gitsin", func(): d.state.open("routes"))
	_link(body, "Cities", UiTheme.icon("sehir"), "Şehirlerim", "Şehrine geç, asker gönder", d.open_cities)

# --- Kahvehane ----------------------------------------------------------------------------

func _coffee(body: Control) -> void:
	var top: int = gs.coffee_max()
	d.title_label.text = "Kahvehane"
	_stats(body, "CoffeeStats", [
		[UiTheme.icon("memnuniyet"), "Memnuniyet", func(): return "+%d" % roundi(gs.coffee_happiness())],
		[UiTheme.resource_icon("kahve"), "Saatte gider", func(): return d._num(gs.coffee_use_per_hour())],
		[UiTheme.icon("kaynaklar"), "Depoda", func(): return gs.format_amount(gs.amount("kahve"))],
	])
	var v := _card(body, "Serve", false, 10)
	_head(v, "Halka kahve ikram et")
	v.add_child(_text("Her basamak memnuniyeti +%d artırır, saatte daha çok kahve harcar." % int(GameData.econ("coffee", {}).get("happiness_per_step", 20)), 20, Paper.MUTED))
	var row := _line(v, 10)
	var slider := HSlider.new()
	slider.name = "CoffeeStep"
	slider.max_value = top
	slider.value = gs.coffee_step()
	slider.tick_count = top + 1 if top < 12 else 0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 50)
	var minus: Button = d._round_step("Minus", "−")
	var plus: Button = d._round_step("Plus", "+")
	minus.pressed.connect(func(): slider.value -= 1)
	plus.pressed.connect(func(): slider.value += 1)
	for x in [minus, slider, plus]:
		row.add_child(x)
	slider.value_changed.connect(func(x: float): gs.set_coffee(int(x)))
	var state := _text("", 21, Paper.INK, true)
	v.add_child(state)
	_live(func():
		var step: int = gs.coffee_step()
		if step == 0:
			state.text = "İkram kapalı."
		elif not gs.coffee_serving():
			state.text = "Kahve bitti, ikram durdu! Bedesten'den kahve al ya da kahve adasından taşı."
		else:
			var net: float = gs._site_rate("kahve") - gs.coffee_use_per_hour()
			state.text = "%d. basamak ikram ediliyor." % step + (" Depodaki kahve %s yeter." % gs.format_span(int(gs.amount("kahve") / -net * 3600.0)) if net < 0.0 else "")
		state.add_theme_color_override("font_color", Paper.RED if step > 0 and not gs.coffee_serving() else Paper.INK))
	var save: float = gs.coffee_save_pct()
	_add(body, _text("Kilerhane harcamayı %%%d azaltıyor." % roundi(save) if save > 0.0 else "Kilerhane kurarsan kahve harcaması azalır.", 20, Paper.MUTED))

# --- Tophane -----------------------------------------------------------------------------

func _forge(body: Control) -> void:
	d.title_label.text = "Tophane"
	var job: Dictionary = gs.forge_job
	if not job.is_empty():
		var h := _line(_card(body, "ForgeJob", true), 14)
		h.add_child(_framed(d.unit_picture(job["unit"]), Vector2(84, 84)))
		var l := _text("", 21, Paper.INK, true)
		h.add_child(l)
		var stop := _btn("ForgeStop", "Durdur", false, func(): gs.cancel_forge(), 56)
		Paper.paint(stop, Paper.RED)
		stop.custom_minimum_size.x = 120
		stop.size_flags_horizontal = Control.SIZE_SHRINK_END
		h.add_child(stop)
		_live(func():
			if not gs.forge_job.is_empty():
				l.text = "%s · %s %d. aşama\n%s kaldı" % [GameData.unit_name(job["unit"]), {"attack": "saldırı", "armor": "zırh"}[job["kind"]], int(job["level"]), gs.format_duration(gs.forge_seconds_left())])
	_add(body, _text("Geliştirme bütün şehirlerinin askerine işler: saldırı her aşamada %%%d, zırh +%d. Bu Tophane %d. aşamaya kadar dökebilir." % [
		int(GameData.battle_rule("upgrade_attack_pct", 10)), int(GameData.battle_rule("upgrade_armor", 1)), gs.forge_cap()], 20, Paper.MUTED))
	# The units he has come first; the rest waits behind one line.
	var all: Array = gs.forgeable_units()
	var mine := all.filter(func(id): return gs.cities.any(func(c): return int(c["units"].get(id, 0)) > 0))
	if mine.is_empty():
		mine = all
	for id in mine:
		_forge_row(body, id)
	if mine.size() < all.size():
		_add(body, _btn("OtherUnits", "Elinde olmayan %d birlik  %s" % [all.size() - mine.size(), "▲" if _forge_all else "▼"], false, func():
			_forge_all = not _forge_all
			d._rebuild(), 60))
		if _forge_all:
			for id in all.filter(func(x): return not x in mine):
				_forge_row(body, id)

var _forge_all := false

func _forge_row(body: Control, id: String) -> void:
	var h := _line(_card(body, "Forge_" + id), 12)
	h.add_child(_framed(d.unit_picture(id), Vector2(92, 104)))
	var c := _column(h, 6)
	_head(c, GameData.unit_name(id), 24)
	var two := _line(c, 8)
	for kind in ["attack", "armor"]:
		_forge_button(two, id, kind)

func _forge_button(to: Control, id: String, kind: String) -> void:
	var b := _tile("%s_%s" % [kind, id], null, "", false, 104)
	var v: VBoxContainer = b.get_node("Face")
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	to.add_child(b)
	var h := _line(v, 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_pic(UiTheme.icon("saldir" if kind == "attack" else "harp"), 34))
	var name_l := _text("", 21, Paper.INK, true)
	name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_l.clip_text = true
	h.add_child(name_l)
	var stars := UiTheme.label("", 22, Paper.GOLD, UiTheme.bold_font())
	UiTheme.outline(stars, 0)
	stars.add_theme_color_override("font_color", Color("b87f14"))
	h.add_child(stars)
	var price := _flow(v, 8)
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var note := UiTheme.label("", 20, Paper.MUTED)
	note.clip_text = true
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(note)
	b.pressed.connect(func():
		var r: int = gs.start_forge(id, kind)
		d.notice.emit("%s dökülüyor" % GameData.unit_name(id) if r == gs.Forge.OK else d.forge_text(r), r != gs.Forge.OK))
	_live(func():
		var step: int = gs.upgrade_level(id, kind)
		var worth: float = gs.Battle.attack_of(id, gs.upgrades) if kind == "attack" else gs.Battle.armor_of(id, gs.upgrades)
		name_l.text = "%s %s" % ["Saldırı" if kind == "attack" else "Zırh", d._num(worth)]
		stars.text = "●".repeat(step) + "○".repeat(3 - step)
		var r: int = gs.check_forge(id, kind)
		var says := ""
		if r == gs.Forge.MAX:
			says = "Tamam"
		elif r == gs.Forge.LEVEL_LOW:
			says = "Tophane %d ister" % (step * int(GameData.army.get("tophane", {}).get("tophane_level_per_step", 6)) + 1)
		note.text = says
		note.visible = says != ""
		price.visible = says == ""
		if says == "":
			var cost: Dictionary = gs.forge_cost(id, kind)
			_price(price, kind + id, cost)
		b.modulate.a = 1.0 if r == gs.Forge.OK or r == gs.Forge.NOT_ENOUGH else 0.6
		if b.get_meta("ready", false) != (r == gs.Forge.OK):
			b.set_meta("ready", r == gs.Forge.OK)
			var face := Paper.card()
			if r == gs.Forge.OK:
				face.bg_color = Color("e3f1d8")
				face.border_color = Color("6fae78")
				face.border_width_bottom = 5
			b.add_theme_stylebox_override("normal", face)
			b.add_theme_stylebox_override("hover", face))

# --- Korsan Kalesi ---------------------------------------------------------------------------

func _pirate(body: Control) -> void:
	d.title_label.text = "Korsan Kalesi"
	_stats(body, "PirateStats", [
		[UiTheme.icon("saldir"), "Korsan puanı", func(): return gs.format_amount(gs.pirate_points())],
		[UiTheme.resource_icon("nufus"), "Tayfa", func(): return "%d / %d" % [gs.crew_total(), gs.crew_cap()]],
		[UiTheme.icon("kupa"), "Sıran", func(): return "%d." % gs.pirate_rank()],
		[UiTheme.icon("sure"), "Sezon %d" % int(gs.pirate.get("season", 1)), func(): return gs.format_span(maxi(0, int(gs.season_end() - gs.now())))],
	], 2)
	var run: Dictionary = gs.pirate.get("cruise", {})
	if not run.is_empty():
		var v := _card(body, "Cruise", true)
		var l := _text("", 22, Paper.INK, true)
		v.add_child(l)
		var bar := _bar(v)
		bar.max_value = float(run["finish"]) - float(run["start"])
		_live(func():
			l.text = "%s sürüyor · %s" % [GameData.cruise(run["id"]).get("name", ""), gs.format_duration(gs.cruise_seconds_left())]
			bar.value = gs.now() - float(run["start"]))
	_section(body, "Korsan seferleri")
	for x in GameData.piracy.get("cruises", []):
		var id: String = x["id"]
		var h := _line(_card(body, "Cruise_" + id), 12)
		h.add_child(_framed(d._art(10, "pala_tabanca"), Vector2(76, 76)))
		var c := _column(h, 3)
		_head(c, x["name"], 23)
		var gain := _flow(c, 12)
		var loot := UiTheme.cost_row(x.get("loot", {}), 20, -1, false, true)
		for p in loot.get_children():
			loot.remove_child(p)
			gain.add_child(p)
		loot.free()
		_chip(gain, "+%d puan" % int(x["points"]))
		var fee := _flow(c, 12)
		_price(fee, "cruise" + id, x.get("cost", {}), int(x["seconds"]))
		var go := _btn("Go", "Yola çık", true, func():
			var r: int = gs.start_cruise(id)
			d.notice.emit("Korsanlar yola çıktı" if r == gs.Pirate.OK else d.pirate_text(r), r != gs.Pirate.OK))
		go.custom_minimum_size.x = 142
		go.add_theme_font_size_override("font_size", 21)
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(go)
		_live(func():
			var r: int = gs.check_cruise(id)
			go.disabled = r != gs.Pirate.OK
			go.text = {gs.Pirate.NO_FORTRESS: "Kale yok", gs.Pirate.LEVEL_LOW: "Seviye %d" % int(x["level"]), gs.Pirate.BUSY: "Sefer var", gs.Pirate.NOT_ENOUGH: "Akçe yok"}.get(r, "Yola çık"))
	_section(body, "Mürettebat")
	var crew := _card(body, "Crew", false, 10)
	crew.add_child(_text("Bir tayfa %d korsan puanına yetişir. Baskında ve kaleyi savunurken savaşır." % int(GameData.piracy.get("crew", {}).get("point_cost", 6)), 20, Paper.MUTED))
	var crew_state := _text("", 21, Paper.INK, true)
	crew.add_child(crew_state)
	var row := _line(crew, 8)
	for n in [5, 20, -1]:
		var count: int = n
		var b := _btn("Crew_%s" % ("max" if n < 0 else str(n)), "En çok" if n < 0 else "+%d" % n, false, func():
			var want: int = gs.max_convert() if count < 0 else count
			var r: int = gs.start_convert(want)
			d.notice.emit("%d tayfa yetişiyor" % want if r == gs.Pirate.OK else d.pirate_text(r), r != gs.Pirate.OK), 58)
		row.add_child(b)
		_live(func(): b.disabled = gs.check_convert(gs.max_convert() if count < 0 else count) != gs.Pirate.OK)
	var stop := _btn("CrewStop", "Durdur", false, func(): gs.cancel_convert(), 58)
	Paper.paint(stop, Paper.RED)
	row.add_child(stop)
	_live(func():
		var conv: Dictionary = gs.pirate.get("convert", {})
		stop.visible = not conv.is_empty()
		crew_state.text = "Kalede %d tayfa hazır" % gs.pirate_crew() + ("" if conv.is_empty() else " · %d yetişiyor" % (int(conv["count"]) - (gs.pirate_crew() - int(gs.pirate.get("crew", 0))))))
	_section(body, "Reisler")
	var need := int(GameData.piracy.get("raid", {}).get("min_level", 3))
	var raid: Dictionary = gs.pirate.get("raid", {})
	_add(body, _text("%d tayfa %s üstüne gidiyor." % [int(raid["crew"]), GameData.captain(raid["captain"]).get("name", "")] if not raid.is_empty() else (
		"Reislere baskın Korsan Kalesi %d. seviyede açılır." % need if gs.pirate_level() < need else "Baskında kaledeki bütün tayfa gider; kazanırsan reisin puanından pay alırsın."), 20, Paper.MUTED))
	var rows: Array = gs.pirate_ranking()
	for i in range(rows.size()):
		var x: Dictionary = rows[i]
		var h := _line(_card(body, "Rank_%d" % i, x["player"]), 12)
		if i < 3:
			h.add_child(_pic(load("res://assets/ui/divan/%s.webp" % ["altin", "gumus", "bronz"][i]), 50))
		else:
			var n := UiTheme.label("%d." % (i + 1), 25, Paper.MUTED, UiTheme.title_font())
			n.custom_minimum_size.x = 50
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			h.add_child(n)
		var c := _column(h, -2)
		_head(c, x["name"], 23)
		c.add_child(UiTheme.label("%s puan%s" % [gs.format_amount(x["points"]), "" if x["player"] else " · ~%d tayfa" % (roundi(float(gs.captain_state(x["id"])["crew"]) / 5.0) * 5)], 20, Paper.MUTED))
		if x["player"]:
			continue
		var cid: String = x["id"]
		var hit := _btn("Raid", "Baskın", false, func():
			var r: int = gs.send_pirate_raid(cid)
			d.notice.emit("Tayfa baskına çıktı" if r == gs.Pirate.OK else d.pirate_text(r), r != gs.Pirate.OK), 56)
		hit.custom_minimum_size.x = 130
		hit.size_flags_horizontal = Control.SIZE_SHRINK_END
		h.add_child(hit)
		_live(func():
			var r: int = gs.check_pirate_raid(cid)
			hit.disabled = r != gs.Pirate.OK
			hit.text = gs.format_duration(gs.raid_cooldown_left(cid)) if r == gs.Pirate.COOLDOWN else "Baskın")

# --- Günlük ödül, tavsiye ----------------------------------------------------------------------

func _daily(body: Control) -> void:
	var today: int = gs.daily_day()
	var open: bool = gs.can_claim_daily()
	d.title_label.text = "Günlük Ödül"
	_add(body, _text("Her gün gel, ödülün büyüsün. Bir gün kaçırırsan seri baştan başlar." if open else "Bugünkü ödülünü aldın. Yarın yine bekleriz.", 21, Paper.MUTED))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_add(body, grid)
	var days: int = gs.daily_rewards().size()
	for day in range(1, days + 1):
		var current: bool = day == today and open
		var taken: bool = day < today or (day == today and not open)
		var last: bool = day == days
		var v := _card(body if last else grid, "Day_%d" % day, current, 4)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var head := UiTheme.label("%d. gün" % day if not current else "Bugün", 22, Paper.HEAD, UiTheme.title_font())
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(head)
		var gifts: BoxContainer = HBoxContainer.new() if last else VBoxContainer.new()
		gifts.alignment = BoxContainer.ALIGNMENT_CENTER
		gifts.custom_minimum_size.y = 62 if last else 78
		gifts.add_theme_constant_override("separation", 22 if last else 2)
		v.add_child(gifts)
		var rewards: Dictionary = gs.daily_reward(day)
		for key in rewards:
			var one := UiTheme.cost_row({key: rewards[key]}, 22 if rewards.size() > 1 and not last else 26, -1, false, true)
			one.alignment = BoxContainer.ALIGNMENT_CENTER
			gifts.add_child(one)
		if taken:
			v.get_parent().modulate = Color(1, 1, 1, 0.55)
			head.text = "Alındı"
	var claim := _btn("ClaimDaily", "Ödülü al" if open else "Yarın gel", true, func():
		var reward: Dictionary = gs.claim_daily()
		if not reward.is_empty():
			d.notice.emit("Ödül alındı: " + d.cost_text(reward), false)
		d.close(), 70)
	claim.disabled = not open
	_add(body, claim)

func _quest(body: Control) -> void:
	var q: Dictionary = gs.current_quest()
	d.title_label.text = "Vezir'in tavsiyesi"
	if q.is_empty():
		_add(body, _text("Bütün tavsiyeleri yerine getirdin. Devlet artık senin ellerinde!", 23))
		road.idle(body)
		return
	var h := _line(_card(body, "Advice"), 14)
	h.add_child(_framed(load(UiTheme.art_path("res://assets/ui/vezir.svg")), Vector2(128, 140)))
	var c := _column(h, 4)
	var head := _head(c, q["title"], 27)
	head.clip_text = false
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(_text("“%s”" % q["text"], 21))
	var v := _card(body, "Goal", false, 8)
	var row := _line(v, 12)
	var bar := _bar(row, 22)
	var count := UiTheme.label("", 23, Paper.INK, UiTheme.bold_font())
	row.add_child(count)
	var hint := _text("", 21, Paper.GREEN, true)
	hint.name = "Hint"
	v.add_child(hint)
	var show_bag := _btn("ShowBag", "Keseyi göster", true, func(): d.bag_wanted.emit(Kesif.gift_plot(gs)), 60)
	show_bag.visible = false
	v.add_child(show_bag)
	if q["goal"].get("type", "") == "building" and q["goal"]["building"] == "divan" and gs.building_level("divan", 0) < int(q["goal"]["level"]):
		for o in Kesif.at_level(gs, int(q["goal"]["level"])).slice(0, 1):
			var opens := _line(v, 8)
			opens.name = "Opens"
			opens.add_child(_pic(UiTheme.icon(o["icon"]), 34))
			opens.add_child(_text("%s açılır. %s" % [o["name"], o["text"]], 20))
	var gift := _line(v, 14)
	gift.add_child(UiTheme.label("Ödül", 23, Paper.HEAD, UiTheme.title_font()))
	gift.add_child(UiTheme.cost_row(q.get("reward", {}), 25, -1, false, true))
	var claim := _btn("Claim", "", true, func():
		var reward: String = d.cost_text(gs.current_quest().get("reward", {}))
		if gs.claim_quest():
			d.notice.emit("Ödül alındı: " + reward, false)
			d._rebuild(), 70)
	_add(body, claim)
	if Kesif.waits(gs):
		road.idle(body)
	_live(func():
		var p: Array = gs.quest_progress(q)
		bar.max_value = maxi(1, p[1])
		bar.value = p[0]
		count.text = "%d / %d" % [mini(p[0], p[1]), p[1]]
		hint.text = gs.quest_hint(q)
		hint.visible = hint.text != ""
		show_bag.visible = p[0] < p[1] and q["goal"].get("type", "") == "gifts" and Kesif.gift_plot(gs) != ""
		show_bag.text = "Keseyi göster" if gs._bags(gs.gifts()) > 0 else "Sandığı göster"
		claim.disabled = p[0] < p[1]
		claim.text = "Ödülü al" if p[0] >= p[1] else "Henüz bitmedi")
	var step := _text("%d. tavsiye / %d" % [gs.quest_step + 1, GameData.quests.size()], 20, Paper.MUTED)
	step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add(body, step)

# --- Kaynak -------------------------------------------------------------------------------

func _resource(body: Control) -> void:
	var list: Array = ["kahve", "cini", "guherchile"] if d._resource == "lux" else [d._resource]
	d.title_label.text = "Lüks kaynaklar" if d._resource == "lux" else GameData.resource_name(d._resource)
	for res in list:
		_goods(body, res)
	var ask: String = list[0]
	for res in list:
		if not res in gs.city_sites():
			ask = res
	d._resource_tips(ask, list.any(func(x): return x != "akce" and gs.amount(x) >= gs.storage_cap()))
	if gs.cities.size() < 2:
		return
	_section(body, "Bütün şehirler")
	for i in range(gs.cities.size()):
		var h := _line(_card(body, "City_%d" % i, i == gs.current), 12)
		_head(h, gs.cities[i]["name"], 23)
		for res in list:
			var pair: Array = gs.with_city(i, func(): return [gs.amount(res), gs.rate_per_hour(res)])
			h.add_child(_pic(UiTheme.resource_icon(res), 30))
			h.add_child(UiTheme.label("%s (%s)" % [gs.format_amount(pair[0]), gs.format_change(pair[1])], 20, Paper.INK if pair[1] >= 0.0 else Paper.RED, UiTheme.bold_font()))

func _goods(body: Control, res: String) -> void:
	var b: Dictionary = gs.production_breakdown(res)
	var money := res == "akce"
	var v := _card(body, "Detail_" + res, false, 10)
	var h := _line(v, 14)
	h.add_child(_framed(UiTheme.resource_icon(res), Vector2(96, 96)))
	var c := _column(h, 3)
	c.add_child(UiTheme.label("Hazinede" if money else "%s · depoda" % GameData.resource_name(res), 21, Paper.MUTED))
	var have := UiTheme.label("", 32, Paper.INK, UiTheme.title_font())
	c.add_child(have)
	var bar: Control = null
	if not money:
		bar = DepoBar.new()
		c.add_child(bar)
	_live(func():
		have.text = gs.format_amount(gs.amount(res)) + ("" if money else " / %s" % gs.format_amount(int(gs.storage_cap())))
		if bar:
			bar.set_to(gs.amount(res), gs.storage_cap(), gs.safe_amount()))
	var rows := []
	if money:
		rows.append(["Vergi (%s kişi)" % gs.format_amount(int(b["workers"])), "+%s" % gs.format_amount(roundi(b["tax"]))])
		rows.append(["Asker bakımı", "−%s" % gs.format_amount(roundi(b["upkeep"]))])
		if b["scholars"] > 0.0:
			rows.append(["Âlim maaşı", "−%s" % gs.format_amount(roundi(b["scholars"]))])
	else:
		if res in gs.city_sites():
			rows.append(["Ocak (%d işçi)" % int(b["workers"]), "+%s" % gs.format_amount(roundi(b["base"]))])
		if b["use"] > 0.0:
			rows.append(["Kahve ikramı", "−%s" % gs.format_amount(roundi(b["use"]))])
	if b["pct"] != 0.0:
		rows.append(["İlim ve atölye", gs.format_percent(b["pct"])])
	if b["corruption"] > 0.0:
		rows.append(["Yolsuzluk", "−%%%d" % roundi(b["corruption"] * 100.0)])
	var net: float = b["net"]
	rows.append(["Saatte", gs.format_change(net)])
	if not money:
		if net > 0.0:
			rows.append(["Depo dolmasına", "Dolu!" if gs.amount(res) >= gs.storage_cap() else gs.format_span(int((gs.storage_cap() - gs.amount(res)) / net * 3600.0))])
		rows.append(["Yağmadan korunan", gs.format_amount(gs.safe_amount())])
		var bare: int = maxi(0, gs.amount(res) - gs.safe_amount())
		rows.append(["Yağmaya açık", gs.format_amount(bare) if bare > 0 else "Yok"])
	for pair in rows:
		var l := _line(v)
		l.add_child(_text(pair[0], 21, Paper.MUTED))
		l.add_child(UiTheme.label(pair[1], 23, Paper.RED if pair[1] == "Dolu!" or (pair[0] == "Saatte" and net < 0.0) else Paper.INK, UiTheme.bold_font()))
	if not money and not res in gs.city_sites():
		v.add_child(_text("Bu adada %s ocağı yok; ticaretle ya da başka şehirden gelir." % GameData.resource_name(res).to_lower(), 20, Paper.MUTED))

# --- Danışmanlar ------------------------------------------------------------------------------

func _advisor(body: Control) -> void:
	var who: String = d._advisor
	d.title_label.text = Advisors.ROLES[who]
	var grid := GridContainer.new()
	grid.name = "Advisors"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	_add(body, grid)
	for id in gs.ADVISORS:
		var b := _tile("Advisor_" + id, load(UiTheme.art_path("res://assets/ui/advisor_%s.svg" % id)), Advisors.NAMES[id], id == who, 132)
		b.pressed.connect(func(): d.open_advisor(id))
		grid.add_child(b)
	var w := Advisors.warnings(who)
	_section(body, "Şimdi dikkat" if not w.is_empty() else "Her şey yolunda")
	for i in range(w.size()):
		var item: Dictionary = w[i]
		var h := _line(_card(body, "Warning_%d" % i, item["urgent"]), 12)
		h.add_child(_pic(UiTheme.icon("uyari" if item["urgent"] else "bilgi"), 48))
		h.add_child(_text(item["text"], 21, Paper.RED if item["urgent"] else Paper.INK, item["urgent"]))
		var go := _btn("Go", "Göster", true, func(): d._advisor_go(item), 58)
		go.custom_minimum_size.x = 124
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		h.add_child(go)
	road.idle(body, who)
	if who in ["kethuda", "serasker"]:
		_link(body, "Overview", UiTheme.icon("divan" if who == "kethuda" else "harp"), "Genel bakış", "Bütün şehirlerin %s" % ("binaları" if who == "kethuda" else "ordusu"), func(): d.open_empire("buildings" if who == "kethuda" else "army"))
	var news: Array = gs.news_of(who)
	_section(body, "Son haberler")
	if news.is_empty():
		_add(body, _text("Henüz haber yok.", 21, Paper.MUTED))
	for i in range(mini(news.size(), 15)):
		var n: Dictionary = news[i]
		var v := _card(body, "News_%d" % i, not n.get("read", false), 0)
		v.add_child(_text(n["text"], 21))
		var foot := _line(v, 10)
		foot.add_child(_text(gs.format_ago(int(gs.now() - float(n["time"]))), 20, Paper.MUTED))
		if n.get("go", "") != "":
			var see := _btn("See", "Göster", true, func(): d._advisor_go({"go": n["go"]}), 54)
			see.custom_minimum_size.x = 124
			see.size_flags_horizontal = Control.SIZE_SHRINK_END
			foot.add_child(see)

# --- Ocak, Genel bakış ----------------------------------------------------------------------------

func _site(body: Control) -> void:
	var res: String = d._site
	d.title_label.text = GameData.site_name(res)
	var v := _card(body, "SiteCard")
	var h := _line(v, 14)
	h.add_child(_framed(UiTheme.resource_icon(res), Vector2(112, 104)))
	var c := _column(h, 3)
	_head(c, "Seviye %d" % gs.site_level(res), 28)
	c.add_child(_text("Adadaki herkesin ortak ocağı. Büyüdükçe daha çok işçi çalışır, 9. seviyeden sonra her işçi daha çok çıkarır.", 20, Paper.MUTED))
	var more := roundi((gs.site_yield(res) - 1.0) * 100.0)
	if more > 0:
		c.add_child(_text("Her işçi %%%d fazla çıkarıyor" % more, 21, Paper.INK, true))
	d._worker_row(res)
	var g := _card(body, "Donate", false, 10)
	_head(g, "Ocağı büyüt", 25)
	var need := _text("", 21, Paper.INK, true)
	g.add_child(need)
	d._live_labels["need"] = need
	var bar := _bar(g)
	bar.name = "SiteProgress"
	d._live_labels["bar"] = bar
	var row := _line(g, 8)
	for amount in d.site_gifts(res):
		var n: int = amount
		var b := _btn("Donate%d" % n, "+%s" % gs.format_amount(n), true, func():
			var given: int = gs.donate(res, n)
			if given > 0:
				d.notice.emit("%s kereste bağışlandı" % gs.format_amount(given), false))
		b.icon = UiTheme.resource_icon("kereste")
		b.add_theme_constant_override("icon_max_width", 34)
		row.add_child(b)
		d._live_labels["donate%d" % n] = b
	_add(body, _text("Adadaki komşular da bağış yapar.", 20, Paper.MUTED))

func _empire(body: Control) -> void:
	d.title_label.text = "Genel bakış · %d şehir" % gs.cities.size()
	_tabs(body, [["resources", "Kaynaklar"], ["buildings", "Binalar"], ["army", "Ordu"], ["inventory", "Envanter"]], d._empire_tab, func(id: String):
		d._empire_tab = id
		d._rebuild())
	var total := {}
	for i in range(gs.cities.size()):
		var c: Dictionary = gs.cities[i]
		var v := _card(body, "Table_%d" % i, i == gs.current, 8)
		var top := _line(v, 8)
		_head(top, c["name"], 25)
		if d._empire_tab == "resources":
			var folk: String = gs.with_city(i, func(): return "%s / %s" % [gs.format_amount(gs.amount("nufus")), gs.format_amount(int(gs.housing_cap()))])
			top.add_child(_pic(UiTheme.resource_icon("nufus"), 32))
			top.add_child(UiTheme.label(folk, 21, Paper.INK, UiTheme.bold_font()))
		var grid := GridContainer.new()
		grid.columns = 3 if d._empire_tab == "resources" else 5
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 8)
		v.add_child(grid)
		match d._empire_tab:
			"resources":
				for res in GameData.econ("resources", []):
					var pair: Array = gs.with_city(i, func(): return [gs.amount(res), gs.rate_per_hour(res), gs.storage_cap()])
					total[res] = float(total.get(res, 0.0)) + float(pair[1])
					_store(grid, res, gs.format_amount(pair[0]), roundi(pair[1]), res != "akce" and pair[0] >= pair[2])
			"buildings":
				var plots: Dictionary = c["plots"]
				for plot in plots:
					var id: String = plots[plot]["building"]
					if id == "":
						continue
					var level := int(plots[plot]["level"])
					var rising: bool = c.get("queue", []).any(func(j): return j["building"] == id)
					_mini(grid, _building_pic(id, level), ("%d ▲" if rising else "%d") % level, rising)
			"army":
				var units: Dictionary = c.get("units", {})
				for id in units:
					if int(units[id]) > 0:
						_mini(grid, d.unit_picture(id), str(int(units[id])), false)
				if grid.get_child_count() == 0:
					v.add_child(_text("Bu şehirde asker yok.", 20, Paper.MUTED))
	if d._empire_tab == "resources" and gs.cities.size() > 1:
		var v := _card(body, "Total", false, 8)
		_head(v, "Toplam, saatte", 25)
		var flow := _flow(v, 18)
		for res in total:
			var h := _line(flow, 5)
			h.add_child(_pic(UiTheme.resource_icon(res), 32))
			h.add_child(UiTheme.label(gs.format_change(total[res]), 22, Paper.INK if total[res] >= 0.0 else Paper.RED, UiTheme.bold_font()))
	elif d._empire_tab == "army":
		var away := {}
		var keep := 0.0
		for i in range(gs.cities.size()):
			keep += float(gs.with_city(i, func(): return gs.upkeep()))
		for m in gs.missions:
			if m["kind"] == "attack_in":
				continue
			for key in ["units", "fleet"]:
				for id in m.get(key, {}):
					away[id] = int(away.get(id, 0)) + int(m[key][id])
		if not away.is_empty():
			var v := _card(body, "Away", false, 8)
			_head(v, "Seferde", 25)
			var grid := GridContainer.new()
			grid.columns = 5
			grid.add_theme_constant_override("h_separation", 6)
			v.add_child(grid)
			for id in away:
				_mini(grid, d.unit_picture(id), str(away[id]), false)
		_add(body, _text("Bütün ordunun bakımı saatte %s akçe." % gs.format_amount(roundi(keep)), 20, Paper.MUTED))

func _store(grid: Control, res: String, have: String, rate: int, full: bool) -> void:
	var h := _line(grid, 6)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(_pic(UiTheme.resource_icon(res), 42))
	var c := _column(h, -3)
	c.add_child(UiTheme.label(have, 22, Paper.RED if full else Paper.INK, UiTheme.bold_font()))
	c.add_child(UiTheme.label("depo dolu" if full else gs.format_change(rate) + " / sa", 20, Paper.RED if full or rate < 0 else Paper.MUTED))

func _mini(grid: Control, tex: Texture2D, text: String, lit: bool) -> void:
	var v := _column(grid, 0)
	var p := _framed(tex, Vector2(0, 78), 4)
	v.add_child(p)
	var l := UiTheme.label(text, 21, Paper.GREEN if lit else Paper.INK, UiTheme.bold_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
