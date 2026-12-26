extends RefCounted
## The page of the alliance's home: the külliye as it stands on the island with its four houses, the
## common purse with what can be done with it, and its book. Rules: core/yurt.gd. Drawn with the
## parts of tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Pasa := preload("res://scripts/ui/pasa_page.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const DIR := "res://assets/map/kulliye/"
## The houses in the order they are laid over the court, back to front.
const LAYERS := ["medrese", "kosk", "kisla", "kervansaray"]
## Where each house stands in the picture (parts of it), for its own small picture.
const CROPS := {"medrese": Rect2(0.33, 0.24, 0.34, 0.34), "kosk": Rect2(0.56, 0.32, 0.34, 0.38), "kisla": Rect2(0.13, 0.38, 0.34, 0.34), "kervansaray": Rect2(0.34, 0.5, 0.36, 0.36)}
const STAGES := ["Çadırlı ordugâh", "Taş külliye", "Büyük külliye"]
const PREP := {"hekim": "res://assets/map/akin/ordu_revir.webp", "lagim": "res://assets/units/lagimci.webp"}
const SHARES := [[0.1, "Onda biri"], [0.25, "Çeyreği"], [0.5, "Yarısı"]]

var p: RefCounted   # tall_pages.gd
var _tab := "kulliye"
var _share := 0.1
var _armed := ""

func _init(pages: RefCounted) -> void:
	p = pages

func fresh(tab := "kulliye") -> void:
	_tab = tab
	_armed = ""

func y() -> RefCounted:
	return p.gs.yurt

static func layer(name: String, stage: int) -> Texture2D:
	return load("%s%s_%d.webp" % [DIR, name, stage])

## The court with the houses that stand in it. `works`: {id: level}.
static func layers(works: Dictionary, stage: int) -> Array[Texture2D]:
	var out: Array[Texture2D] = [layer("avlu", stage)]
	for id in LAYERS:
		if int(works.get(id, 0)) > 0:
			out.append(layer(id, stage))
	return out

func _done(why: String, good: String) -> void:
	_armed = ""
	p.d.notice.emit(good if why == "" else why, why != "")
	if why == "":
		Audio.play("build", -6.0)
	p.d._rebuild()

func fill(body: Control) -> void:
	var al: Node = p.d.get_node("/root/Alliance")
	var m: Dictionary = al.mine()
	p.d.title_label.text = "İttifak yurdu"
	if m.is_empty():
		var v: VBoxContainer = p._card(body, "NoAlliance")
		v.add_child(p._text("Yurt, külliye ve ortak kasa ittifakların işidir. Önce bir ittifaka katıl.", 21, Paper.INK))
		v.add_child(p._btn("Alliance", "İttifaklara bak", true, func(): p.d.open_alliance()))
		return
	var row: HBoxContainer = p._line(body, 8)
	for t in [["kulliye", "Külliye"], ["kasa", "Ortak kasa"], ["defter", "Defter"]]:
		var b: Button = p._btn("Part_" + t[0], t[1], t[0] == _tab, func():
			fresh(t[0])
			p.d._rebuild(), 56)
		row.add_child(b)
	match _tab:
		"kasa": _purse(body)
		"defter": _book(body)
		_:
			if y().home() == "":
				_choose(body)
			else:
				_kulliye(body, m)

# --- The külliye -----------------------------------------------------------------------------

## The island's ground with the külliye on it.
func _view(to: Control, island: String, works: Dictionary, stage: int, high := 330.0) -> void:
	var frame := PanelContainer.new()
	frame.name = "View"
	var look := UiTheme.box(Color("8a9a5a"), Paper.GOLD, 2, 14)
	look.set_content_margin_all(3)
	frame.add_theme_stylebox_override("panel", look)
	p._add(to, frame)
	var c := Control.new()
	c.custom_minimum_size.y = high
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.add_child(c)
	var good: String = GameData.island_brief(island).get("resource", "mermer")
	var ground: Texture2D = load("res://assets/map/ada/%s.webp" % good)
	var parts := layers(works, stage)
	c.draw.connect(func():
		var wide := 560.0                                   # of the island, in its own measure
		var dot := ground.get_width() / 1600.0
		var see := Vector2(wide, wide * c.size.y / maxf(1.0, c.size.x))
		var mid: Vector2 = Vector2(0, 304) - Vector2(0, 26)
		c.draw_texture_rect_region(ground, Rect2(Vector2.ZERO, c.size), Rect2(ground.get_size() / 2.0 + (mid - see / 2.0) * dot, see * dot))
		var k := c.size.x / wide
		var size: Vector2 = KULLIYE * k
		for tex in parts:
			c.draw_texture_rect(tex, Rect2(c.size / 2.0 + Vector2(0, 26) * k - size * FOOT, size), false))

## The picture of the külliye on the island, and the point of it that stands on its place.
const KULLIYE := Vector2(400, 353.5)
const FOOT := Vector2(0.5, 0.58)

func _house(id: String, stage: int, side := 132) -> Control:
	var tex := AtlasTexture.new()
	tex.atlas = layer(id, stage)
	var s := tex.atlas.get_size()
	var r: Rect2 = CROPS[id]
	tex.region = Rect2(r.position * s, r.size * s)
	return p._framed(tex, Vector2(side, side * 0.86), 2)

func _kulliye(body: Control, m: Dictionary) -> void:
	var h: Dictionary = y().ours()
	var home: String = h["island"]
	var stage: int = y().stage(h)
	var whole: bool = y().whole(y()._record())
	var top: VBoxContainer = p._card(body, "Home", true, 8)
	p._head(top, "%s · [%s] yurdu" % [GameData.island_brief(home)["name"], m["tag"]], 26)
	_view(top, home, h["works"], stage)
	var tags: HFlowContainer = p._flow(top, 8)
	p._chip(tags, STAGES[stage - 1])
	p._chip(tags, "%d üye burada" % y().living(y()._record(), home))
	if whole:
		p._chip(tags, "Tam Yurt")
	if stage < STAGES.size():
		top.add_child(p._text("Toplam %d seviyede %s olur (şimdi %d)" % [int(y().rules["stages"][stage]), STAGES[stage].to_lower(), y().levels(h)], 19, Paper.MUTED))
	var ways: HBoxContainer = p._line(top, 10)
	ways.add_child(p._btn("Look", "Adaya git", false, func():
		p.d.close()
		p.d.map_target.emit(home), 56))
	var here: String = p.gs.city["island"]
	if here != home:
		ways.add_child(p._btn("Goc", "Buraya göç et", true, func(): p.d.open_goc(home), 56))
	if not h["now"].is_empty():
		_rising(body, h, stage)
	var near: float = y().reach(h, here)
	p._section(body, "Külliyenin yapıları")
	p._add(body, p._text("%s yurda yakın: faydanın tamamını alır." % p.gs.city["name"] if near >= 1.0 else "%s yurttan uzak: faydanın yarısını alır." % p.gs.city["name"], 19, Paper.GREEN if near >= 1.0 else Paper.RED, true))
	for w in y().rules["works"]:
		_work(body, h, w, stage)
	_whole(body, home, whole)
	if m["rank"] == "lider":
		_moving(body)

func _rising(body: Control, h: Dictionary, stage: int) -> void:
	var id: String = h["now"]["id"]
	var v: VBoxContainer = p._card(body, "Rising", true, 8)
	var line: HBoxContainer = p._line(v, 14)
	line.add_child(p._pic(UiTheme.icon("insa"), 60))
	var c: VBoxContainer = p._column(line, 4)
	p._head(c, "%s %d. seviye yükseliyor" % [y().work(id)["name"], y().level(h, id) + 1], 23)
	var left: Label = p._text("", 20, Paper.INK, true)
	c.add_child(left)
	var bar: ProgressBar = p._bar(v, 18)
	p._live(func():
		left.text = "Kalan %s" % GameState.format_span(y().left())
		bar.value = clampf(inverse_lerp(float(h["now"].get("start", 0.0)), float(h["now"].get("until", 1.0)), GameState.now()), 0.0, 1.0))

static func gift(w: Dictionary, level: int) -> String:
	return "+%d üye yeri" % (int(w["effects"]["members"]) * level) if w["effects"].has("members") else Pasa.words(w["effects"], level)

func _work(body: Control, h: Dictionary, w: Dictionary, stage: int) -> void:
	var id: String = w["id"]
	var at: int = y().level(h, id)
	var top := int(y().rules["top"])
	var v: VBoxContainer = p._card(body, "Work_" + id, false, 8)
	var line: HBoxContainer = p._line(v, 14)
	line.add_child(_house(id, stage))
	var c: VBoxContainer = p._column(line, 3)
	p._head(c, w["name"], 25)
	c.add_child(_pips(at, top))
	c.add_child(p._text(w["about"], 18, Paper.MUTED))
	c.add_child(p._text("Şimdi: " + gift(w, at) if at > 0 else "Henüz yok", 19, Paper.GREEN if at > 0 else Paper.MUTED, true))
	if at >= top:
		return
	if h["now"].get("id", "") == id:
		return
	v.add_child(p._text("%d. seviye: %s · %s sürer" % [at + 1, gift(w, at + 1), GameState.format_span(int(y().seconds(at + 1)))], 19, Paper.INK, true))
	_bill(v, h, y().cost(id, at + 1))
	if not y().keeper():
		return
	var why: String = y().check_begin(id)
	var go: Button = p._btn("Begin", "Kur" if at == 0 else "Yükselt", true, func(): _done(await y().begin(id), "%s yükselmeye başladı" % w["name"]), 58)
	go.disabled = why != ""
	v.add_child(go)
	if why != "":
		v.add_child(p._text(why, 18, Paper.RED))

## Filled and empty stars of a level.
func _pips(at: int, top: int) -> Control:
	var c := Control.new()
	c.name = "Pips"
	c.custom_minimum_size = Vector2(top * 30, 22)
	c.draw.connect(func():
		for i in top:
			var mid := Vector2(12 + i * 30, 11)
			c.draw_circle(mid, 10, Paper.GOLD if i < at else Color("cdb98c"), true, -1, true)
			c.draw_circle(mid, 7, Color("f7d77a") if i < at else Color("efe2bf"), true, -1, true))
	return c

## What a thing costs beside what lies in the purse: short goods stand in red.
func _bill(to: Control, h: Dictionary, bill: Dictionary) -> void:
	var f: HFlowContainer = p._flow(to, 14)
	f.name = "Bill"
	for res in bill:
		var have := floori(float(h["stock"].get(res, 0.0)))
		var line: HBoxContainer = p._line(f, 5)
		line.add_child(p._pic(UiTheme.resource_icon(res), 34))
		var l := UiTheme.label("%s / %s" % [GameState.format_amount(mini(have, int(bill[res]))), GameState.format_amount(int(bill[res]))], 20, Paper.GREEN if have >= int(bill[res]) else Paper.RED, UiTheme.bold_font())
		line.add_child(l)

func _whole(body: Control, home: String, whole: bool) -> void:
	var v: VBoxContainer = p._card(body, "Whole", whole, 6)
	var line: HBoxContainer = p._line(v, 14)
	line.add_child(p._pic(UiTheme.icon("sancak"), 60))
	var c: VBoxContainer = p._column(line, 2)
	p._head(c, "Tam Yurt", 25)
	c.add_child(p._text("Adada yalnız üyeler yaşarsa yollar taş döşenir, sancaklar dikilir.", 19, Paper.MUTED))
	c.add_child(p._text("Adadaki şehirlere: " + Pasa.words(y().rules["whole"]), 19, Paper.GREEN, true))
	if whole:
		return
	var out: Array = y().strangers(y()._record(), home)
	if out.is_empty():
		v.add_child(p._text("Adada en az %d üye yaşamalı." % int(y().rules["need"]), 19, Paper.RED, true))
		return
	v.add_child(p._text("Üye olmayanlar: " + ", ".join(out), 20, Paper.INK, true))
	v.add_child(p._btn("Invite", "Davet et", false, func(): p.d.open_alliance("uyeler"), 56))

func _moving(body: Control) -> void:
	var others: Array = y().candidates().filter(func(c): return c["members"] >= int(y().rules["need"]))
	if others.is_empty():
		return
	p._section(body, "Yurdu taşı")
	p._add(body, p._text("Külliye bütün yapılarıyla taşınır. Bedeli kasadan: %s akçe." % GameState.format_amount(y().move_price()), 19, Paper.MUTED))
	for c in others:
		_place(body, c, "Buraya taşı")

# --- No yurt yet ----------------------------------------------------------------------------------

func _choose(body: Control) -> void:
	var v: VBoxContainer = p._card(body, "Why", true, 8)
	p._head(v, "İttifakına bir yurt seç", 27)
	var all: Dictionary = {}
	for w in y().rules["works"]:
		all[w["id"]] = 1
	_view(v, p.gs.city["island"], all, 2, 300.0)
	for line in [["sancak", "Boş şehir yerleri yalnız sizin üyelerinize kalır"], ["insa", "Ortasına ortak külliye kurulur, faydası herkese"], ["memnuniyet", "Ada tamamen sizin olursa fazladan bereket"]]:
		var h: HBoxContainer = p._line(v, 10)
		h.add_child(p._pic(UiTheme.icon(line[0]), 34))
		h.add_child(p._text(line[1], 20, Paper.INK))
	var need := int(y().rules["need"])
	var places: Array = y().candidates()
	p._section(body, "Üyelerin yaşadığı adalar")
	p._add(body, p._text("Yurt için adada en az %d üye yaşamalı." % need, 19, Paper.MUTED))
	for c in places.slice(0, 8):
		_place(body, c, "Yurt ilan et")

func _place(body: Control, c: Dictionary, word: String) -> void:
	var id: String = c["island"]
	var need := int(y().rules["need"])
	var v: VBoxContainer = p._card(body, "Place_" + id, int(c["members"]) >= need, 8)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(WorldMap.picture(id), Vector2(124, 100), 2))
	var col: VBoxContainer = p._column(h, 3)
	p._head(col, GameData.island_brief(id)["name"], 24)
	col.add_child(p._text("%d üye burada" % c["members"], 20, Paper.GREEN if int(c["members"]) >= need else Paper.MUTED, true))
	col.add_child(p._text("%d boş yer · %s" % [p.gs.settle.free_spots(id).size(), GameData.resource_name(GameData.island_brief(id)["resource"])], 19, Paper.INK))
	if int(c["members"]) < need:
		return
	var why: String = y().check_declare(id)
	var go: Button = p._btn("Declare", "Emin misin? Dokun" if _armed == id else word, true, func():
		if _armed != id:
			_armed = id
			p.d._rebuild()
			return
		_done(await y().declare(id), "Sancak dikildi: %s artık yurdunuz" % GameData.island_brief(id)["name"]), 58)
	go.disabled = why != ""
	v.add_child(go)
	if why != "":
		v.add_child(p._text(why, 18, Paper.RED))

# --- The purse ---------------------------------------------------------------------------------------

func _purse(body: Control) -> void:
	var h: Dictionary = y().ours()
	var items := []
	for res in y().GOODS:
		var id: String = res
		items.append([UiTheme.resource_icon(id), GameData.resource_name(id), func(): return GameState.format_amount(y().stock(id))])
	p._section(body, "Kasada")
	p._stats(body, "Stock", items, 3)
	p._add(body, p._text("Kasayı lider ve Kethüda harcar; kimse kendi şehrine mal çekemez. Her hareket deftere yazılır.", 19, Paper.MUTED))
	p._section(body, "Bağış yap")
	var row: HBoxContainer = p._line(body, 8)
	for s in SHARES:
		row.add_child(p._btn("Share_%d" % roundi(s[0] * 100), s[1], is_equal_approx(_share, s[0]), func():
			_share = s[0]
			p.d._rebuild(), 52))
	p._add(body, p._text("%s deposundan ne kadarı gitsin?" % p.gs.city["name"], 19, Paper.MUTED))
	var grid := GridContainer.new()
	grid.name = "Give"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	p._add(body, grid)
	for res in y().GOODS:
		var id: String = res
		var b: Button = p._btn("Give_" + id, "", false, func():
			var n := _part(id)
			_done(await y().give(id, n), "Kasaya %s %s bağışladın" % [GameState.format_amount(n), GameData.resource_name(id).to_lower()]), 62)
		b.icon = UiTheme.resource_icon(id)
		b.add_theme_constant_override("icon_max_width", 38)
		grid.add_child(b)
		p._live(func():
			b.text = GameState.format_amount(_part(id))
			b.disabled = _part(id) <= 0)
	_shares(body, h)
	p._section(body, "Savaş hazırlığı")
	for pr in y().rules["prep"]:
		_prep(body, h, pr)

func _part(res: String) -> int:
	return floori(p.gs.amount(res) * _share)

func _shares(body: Control, h: Dictionary) -> void:
	var v: VBoxContainer = p._card(body, "Shares", false, 6)
	for line in [["hazine", "Hafta sonunda gelen akçenin beşte biri görev payını yapanlara dağılır. Bu hafta gelen: %s akçe." % GameState.format_amount(floori(float(h["week"])))],
			["insa", "Şehri yağmalanan üyeye haftada bir onarım malzemesi gider: %s." % _words(y().rules["aid"]["goods"])]]:
		var row: HBoxContainer = p._line(v, 12)
		row.add_child(p._pic(UiTheme.resource_icon("akce") if line[0] == "hazine" else UiTheme.icon(line[0]), 40))
		row.add_child(p._text(line[1], 19, Paper.INK))

static func _words(goods: Dictionary) -> String:
	return ", ".join(goods.keys().map(func(r): return "%s %s" % [GameState.format_amount(int(goods[r])), GameData.resource_name(r).to_lower()]))

func _prep(body: Control, h: Dictionary, pr: Dictionary) -> void:
	var id: String = pr["id"]
	var left: int = y().boost_left(id)
	var v: VBoxContainer = p._card(body, "Prep_" + id, left > 0, 8)
	var line: HBoxContainer = p._line(v, 14)
	line.add_child(p._framed(load(PREP[id]), Vector2(104, 92), 6))
	var c: VBoxContainer = p._column(line, 2)
	p._head(c, pr["name"], 24)
	c.add_child(p._text(pr["about"], 19, Paper.INK))
	if left > 0:
		var l: Label = p._text("", 20, Paper.GREEN, true)
		c.add_child(l)
		p._live(func(): l.text = "Hazır · kalan %s" % GameState.format_span(y().boost_left(id)))
		return
	_bill(v, h, pr["cost"])
	if not y().keeper():
		return
	var go: Button = p._btn("Prepare", "Hazırla", true, func(): _done(await y().prepare(id), "%s kuruldu" % pr["name"]), 56)
	go.disabled = not y().has(h, pr["cost"])
	v.add_child(go)

# --- The book ----------------------------------------------------------------------------------------

func _book(body: Control) -> void:
	var lines: Array = y().ours()["log"]
	p._section(body, "Kasa defteri")
	if lines.is_empty():
		p._card(body, "Empty").add_child(p._text("Defter boş. İlk bağışı sen yap, adın başa yazılsın.", 21, Paper.MUTED))
	for x in lines:
		var into: bool = int(x["way"]) > 0
		var v: VBoxContainer = p._card(body, "Line", false, 2)
		var h: HBoxContainer = p._line(v, 12)
		var res: String = x["goods"].keys()[0] if not x["goods"].is_empty() else "akce"
		h.add_child(p._pic(UiTheme.resource_icon(res), 44))
		var c: VBoxContainer = p._column(h, 0)
		c.add_child(p._text("%s %s" % [x["who"], x["what"]] if String(x["who"]) != "" else x["what"], 20, Paper.INK, true))
		c.add_child(p._text(("+ " if into else "− ") + _words(x["goods"]), 19, Paper.GREEN if into else Paper.RED, true))
		var ago := UiTheme.label(GameState.format_span(maxi(60, int(GameState.now() - float(x["at"])))) + " önce", 17, Paper.MUTED)
		ago.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ago)
