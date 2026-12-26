extends "res://scripts/ui/scene_parts.gd"
## The page of the alliance's home: the külliye as it stands on the island with its four houses, the
## common purse with what can be done with it, and its book. Rules: core/yurt.gd.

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

var _tab := "kulliye"
var _share := 0.1
var _armed := ""
var _house := ""     # the house of the külliye that was tapped
var _prep := ""      # the preparation for war that was tapped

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
	var m: Dictionary = p.d.get_node("/root/Alliance").mine()
	p.d.title_label.text = "İttifak yurdu"
	if m.is_empty():
		var hall := _hall(body, "ittifak", 220)
		_rim(hall)
		var v := _board(body, "NoAlliance", "")
		_say_on(v, "Yurt, külliye ve ortak kasa ittifakların işidir. Önce bir ittifaka katıl.", 21)
		v.add_child(p._btn("Alliance", "İttifaklara bak", true, func(): p.d.open_alliance()))
		return
	match _tab:
		"kasa": _purse(body)
		"defter": _book(body)
		_:
			_ribbon(body, "[%s] yurdu" % m["tag"], "Otağ", func(): p.d.open_alliance())
			if y().home() == "":
				_choose(body)
			else:
				_kulliye(body, m)

func _to(tab: String) -> void:
	fresh(tab)
	p.d.scroll.scroll_vertical = 0
	p.d._rebuild()

# --- The külliye -----------------------------------------------------------------------------

## The picture of the külliye on the island, and the point of it that stands on its place.
const KULLIYE := Vector2(400, 353.5)
const FOOT := Vector2(0.5, 0.58)

## The island's ground with the külliye on it; `wide` is how much of the island is seen.
func _view(to: Control, island: String, works: Dictionary, stage: int, high := 330.0, wide := 560.0) -> Control:
	var c := Control.new()
	c.name = "View"
	c.custom_minimum_size.y = high
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p._add(to, c)
	var good: String = GameData.island_brief(island).get("resource", "mermer")
	var ground: Texture2D = load("res://assets/map/ada/%s.webp" % good)
	var court := layer("avlu", stage)      # kept here: a picture let go before it is shown is a white sheet
	var houses := {}
	for id in LAYERS:
		houses[id] = layer(id, stage)
	c.draw.connect(func():
		var dot := ground.get_width() / 1600.0
		var see := Vector2(wide, wide * c.size.y / maxf(1.0, c.size.x))
		var mid: Vector2 = Vector2(0, 304) - Vector2(0, 26)
		c.draw_texture_rect_region(ground, Rect2(Vector2.ZERO, c.size), Rect2(ground.get_size() / 2.0 + (mid - see / 2.0) * dot, see * dot))
		c.draw_texture_rect(court, _ground(c, wide), false)
		for id in LAYERS:
			if int(works.get(id, 0)) > 0:
				c.draw_texture_rect(houses[id], _ground(c, wide), false)
			else:
				c.draw_texture_rect(houses[id], _ground(c, wide), false, Color(0.55, 0.75, 1.0, 0.28)))   # where it will stand
	return c

static func _ground(c: Control, wide: float) -> Rect2:
	var k := c.size.x / wide
	var size: Vector2 = KULLIYE * k
	return Rect2(c.size / 2.0 + Vector2(0, 26) * k - size * FOOT, size)

func _house_pic(id: String, stage: int) -> Texture2D:
	var tex := AtlasTexture.new()
	tex.atlas = layer(id, stage)
	var s := tex.atlas.get_size()
	var r: Rect2 = CROPS[id]
	tex.region = Rect2(r.position * s, r.size * s)
	return tex

func _kulliye(body: Control, m: Dictionary) -> void:
	var h: Dictionary = y().ours()
	var home: String = h["island"]
	var stage: int = y().stage(h)
	var whole: bool = y().whole(y()._record())
	var ids: Array = y().rules["works"].map(func(w): return w["id"])
	if _house not in ids:
		_house = ids[0]
		for id in ids:
			if h["now"].is_empty() and y().check_begin(id) == "":
				_house = id
				break
		if not h["now"].is_empty():
			_house = h["now"]["id"]
	var c := _view(body, home, h["works"], stage, 396.0, 470.0)
	for id in LAYERS:
		_yard(c, h, id)
	var place := _plate(GameData.island_brief(home)["name"], 22)
	place.position = Vector2(12, 12)
	c.add_child(place)
	var about := _plate(STAGES[stage - 1] + ("  ·  Tam Yurt" if whole else ""), 19)
	about.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	about.offset_left = 12
	about.offset_top = -44
	about.offset_bottom = -12
	about.grow_vertical = Control.GROW_DIRECTION_BEGIN
	c.add_child(about)
	_rim(c)
	for w in y().rules["works"]:
		if w["id"] == _house:
			_work(body, h, w, stage)
	var places := _grid(_board(body, "Places", ""), "Grid", 3)
	_tile(places, "Part_kasa", _figure(preload("res://assets/ui/iznik_07/hazine.webp")), "Ortak kasa", "%s akçe" % GameState.format_amount(y().stock("akce")), 142, false, func(): _to("kasa"))
	_tile(places, "Part_defter", _figure(preload("res://assets/ui/icons/medrese.webp")), "Defter", "Kim ne verdi?", 142, false, func(): _to("defter"))
	var here: String = p.gs.city["island"]
	if here != home:
		_tile(places, "Goc", _figure(preload("res://assets/map/dunya/gemi.webp")), "Buraya göç et", "%d boş yer" % p.gs.settle.free_spots(home).size(), 142, false, func(): p.d.open_goc(home))
	else:
		_tile(places, "Look", _figure(WorldMap.picture(home)), "Adaya git", "%d üye burada" % y().living(y()._record(), home), 142, false, func():
			p.d.close()
			p.d.map_target.emit(home))
	_whole(body, home, whole)
	if m["rank"] == "lider":
		_moving(body)

## One house of the picture: tapped it tells about itself under the picture.
func _yard(c: Control, h: Dictionary, id: String) -> void:
	var b := _face(c, "House_" + id, Vector2.ZERO, func():
		_house = id
		p.d._rebuild())
	b.size_flags_horizontal = 0
	var r: Rect2 = CROPS[id]
	var on := id == _house
	var at: int = y().level(h, id)
	var rises: bool = h["now"].get("id", "") == id
	var put := func():
		var g := _ground(c, 470.0)
		b.position = g.position + r.position * g.size
		b.size = r.size * g.size
	c.resized.connect(put)
	put.call()
	b.draw.connect(func():
		var mid := b.size / 2.0
		if on:
			b.draw_set_transform(mid + Vector2(0, b.size.y * 0.16), 0.0, Vector2(1.0, 0.5))
			for i in 4:
				b.draw_arc(Vector2.ZERO, b.size.x * 0.47 + i * 2.0, 0, TAU, 56, Color(1.0, 0.85, 0.42, 0.75 - i * 0.18), 3.0, true)
			b.draw_set_transform(Vector2.ZERO)
		var spot := Vector2(mid.x, b.size.y * 0.90)
		b.draw_circle(spot, 17, GOLD if on else Color("8a7347"), true, -1, true)
		b.draw_circle(spot, 15, Color("b0713a") if rises else Color("2c6a52") if at > 0 else BOARD, true, -1, true)
		var word := "+" if at == 0 and not rises else str(at)
		var f := UiTheme.bold_font()
		var wide := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		b.draw_string(f, spot + Vector2(-wide / 2.0, 7.5), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, CREAM))

static func gift(w: Dictionary, level: int) -> String:
	return "+%d üye yeri" % (int(w["effects"]["members"]) * level) if w["effects"].has("members") else Pasa.words(w["effects"], level)

func _work(body: Control, h: Dictionary, w: Dictionary, stage: int) -> void:
	var id: String = w["id"]
	var at: int = y().level(h, id)
	var top := int(y().rules["top"])
	var v := _board(body, "Work_" + id, "")
	var line: HBoxContainer = p._line(v, 12)
	var pic := _figure(_house_pic(id, stage))
	pic.custom_minimum_size = Vector2(150, 118)
	line.add_child(pic)
	var c: VBoxContainer = p._column(line, 3)
	c.add_child(UiTheme.label(w["name"], 26, GILT, UiTheme.title_font()))
	c.add_child(_pips(at, top))
	_say_on(c, w["about"], 19, CREAM, false, false)
	_say_on(c, "Şimdi: " + gift(w, at) if at > 0 else "Henüz kurulmadı", 19, GOOD if at > 0 else DIM, true, false)
	var near: float = y().reach(h, p.gs.city["island"])
	if near < 1.0:
		_say_on(v, "%s yurttan uzak: faydanın yarısını alır." % p.gs.city["name"], 18, BAD)
	if h["now"].get("id", "") == id:
		_say_on(v, "%d. seviye yükseliyor" % (at + 1), 21, GILT, true)
		var bar := _gauge(v, 0, 1, "", Color("c98a1c"))
		p._live(func():
			(bar.get_node("Words") as Label).text = "Kalan %s" % GameState.format_span(y().left())
			bar.value = clampf(inverse_lerp(float(h["now"].get("start", 0.0)), float(h["now"].get("until", 1.0)), GameState.now()), 0.0, 1.0))
		return
	if at >= top:
		_say_on(v, "En yüksek seviyede", 20, GOOD, true)
		return
	_say_on(v, "%d. seviye: %s" % [at + 1, gift(w, at + 1)], 21, GILT, true)
	_goods(v, y().cost(id, at + 1), h["stock"] if not h["stock"].is_empty() else {"akce": 0})
	if not y().keeper():
		_say_on(v, "Yapıyı lider ya da Kethüda başlatır. Sen kasaya bağış yapabilirsin.", 18, DIM)
		return
	var why: String = y().check_begin(id)
	var go: Button = p._btn("Begin", "%s · %s" % ["Kur" if at == 0 else "Yükselt", GameState.format_span(int(y().seconds(at + 1)))], true, func(): _done(await y().begin(id), "%s yükselmeye başladı" % w["name"]), 60)
	go.disabled = why != ""
	v.add_child(go)
	if why != "":
		_say_on(v, why, 18, BAD)

## Filled and empty stones of a level.
func _pips(at: int, top: int) -> Control:
	var c := Control.new()
	c.name = "Pips"
	c.custom_minimum_size = Vector2(top * 28, 22)
	c.draw.connect(func():
		for i in top:
			var mid := Vector2(11 + i * 28, 11)
			c.draw_circle(mid, 10, GOLD if i < at else Color("8a7347"), true, -1, true)
			c.draw_circle(mid, 7.5, Color("f7d77a") if i < at else Color("0b1a2b"), true, -1, true))
	return c

func _whole(body: Control, home: String, whole: bool) -> void:
	var v := _board(body, "Whole", "Tam Yurt")
	_say_on(v, "Adada yalnız üyeler yaşarsa yollar taş döşenir, sancaklar dikilir.", 19)
	_say_on(v, "Adadaki şehirlere: " + Pasa.words(y().rules["whole"]), 19, GOOD, true)
	if whole:
		return
	var out: Array = y().strangers(y()._record(), home)
	if out.is_empty():
		_say_on(v, "Adada en az %d üye yaşamalı." % int(y().rules["need"]), 19, BAD, true)
		return
	_say_on(v, "Bu adadaki yabancılar", 19, GILT, true)
	var row := _grid(v, "Strangers", 4)
	for who in out.slice(0, 8):
		_tile(row, "Stranger_" + String(who).replace(" ", "_"), _cloth(GameState.banner_of(who), Vector2(46, 62)), who, "", 104, false, func(): p.d.open_alliance("uyeler"))
	v.add_child(p._btn("Invite", "Onları ittifaka çağır", false, func(): p.d.open_alliance("uyeler"), 56))
	Paper.paint(v.get_node("Invite"), Paper.NAVY)

func _moving(body: Control) -> void:
	var others: Array = y().candidates().filter(func(c): return c["members"] >= int(y().rules["need"]))
	if others.is_empty():
		return
	var v := _board(body, "Moving", "Yurdu taşı")
	_say_on(v, "Külliye bütün yapılarıyla taşınır. Bedeli kasadan: %s akçe." % GameState.format_amount(y().move_price()), 19, DIM)
	_islands(v, others, "Buraya taşı")

# --- No yurt yet ----------------------------------------------------------------------------------

func _choose(body: Control) -> void:
	var all: Dictionary = {}
	for w in y().rules["works"]:
		all[w["id"]] = 1
	var c := _view(body, p.gs.city["island"], all, 2, 330.0, 500.0)
	var says := _plate("İttifakına bir yurt seç", 25)
	says.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	says.offset_left = 60
	says.offset_right = -60
	says.offset_top = 12
	says.offset_bottom = 52
	c.add_child(says)
	_rim(c)
	var gifts := _grid(_board(body, "Why", ""), "Gifts", 3)
	for x in [["sancak", "Size ayrılır", "Boş yerler üyelere"], ["insa", "Ortak külliye", "Faydası herkese"], ["memnuniyet", "Bereket", "Ada hep sizinse"]]:
		_tile(gifts, "Gift_" + x[0], _figure(UiTheme.icon(x[0])), x[1], x[2], 128, false, func(): pass).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := _board(body, "Islands", "Üyelerin yaşadığı adalar")
	_say_on(v, "Yurt için adada en az %d üye yaşamalı." % int(y().rules["need"]), 19, DIM)
	_islands(v, y().candidates().slice(0, 8), "Yurt ilan et")

## Islands as pictures; where enough members live a press (twice) plants the sancak.
func _islands(to: Control, places: Array, word: String) -> void:
	var need := int(y().rules["need"])
	var grid := _grid(to, "Grid", 2)
	for c in places:
		var id: String = c["island"]
		var enough := int(c["members"]) >= need
		var why: String = y().check_declare(id) if enough else ""
		var b := _tile(grid, "Place_" + id, _figure(WorldMap.picture(id)), GameData.island_brief(id)["name"], "%d üye  ·  %d boş yer" % [c["members"], p.gs.settle.free_spots(id).size()], 214, _armed == id,
			func(): _declare(id), GOOD if enough else DIM, "", 40.0)
		b.disabled = not enough or why != ""
		_key(b, "%d üye daha gerek" % (need - int(c["members"])) if not enough else "Emin misin? Dokun" if _armed == id else word, Paper.NAVY if b.disabled else Color("2f8f4e"))
		if why != "":
			_say_on(to, why, 18, BAD)

func _declare(id: String) -> void:
	if _armed != id:
		_armed = id
		p.d._rebuild()
		return
	_done(await y().declare(id), "Sancak dikildi: %s artık yurdunuz" % GameData.island_brief(id)["name"])

# --- The purse ---------------------------------------------------------------------------------------

func _purse(body: Control) -> void:
	var h: Dictionary = y().ours()
	_ribbon(body, "Ortak kasa", "Yurt", func(): _to("kulliye"))
	var hall := _hall(body, "divan", 250)
	var man := _figure(preload("res://assets/ui/vali/defterdar.webp"))
	man.position = Vector2(-4, 10)
	man.size = Vector2(190, 400)
	hall.add_child(man)
	_breathe(man)
	var chest := _figure(preload("res://assets/ui/vali/altin_sandik.webp"))
	chest.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chest.offset_left = 220
	chest.offset_right = -30
	chest.offset_top = 14
	chest.offset_bottom = -64
	hall.add_child(chest)
	var sum := _plate("", 24)
	sum.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sum.offset_left = 200
	sum.offset_right = -14
	sum.offset_top = -56
	sum.offset_bottom = -14
	hall.add_child(sum)
	p._live(func(): sum.text = "%s akçe" % GameState.format_amount(y().stock("akce")))
	_rim(hall)
	var v := _board(body, "Stock", "Kasaya bağış yap")
	var shares: HBoxContainer = p._line(v, 8)
	shares.name = "Shares"
	for s in SHARES:
		var b: Button = p._btn("Share_%d" % roundi(s[0] * 100), s[1], is_equal_approx(_share, s[0]), func():
			_share = s[0]
			p.d._rebuild(), 48)
		Paper.paint(b, Paper.GREEN if is_equal_approx(_share, s[0]) else Paper.NAVY)
		shares.add_child(b)
	_say_on(v, "Deponun ne kadarı gitsin? Seç, sonra malın üstüne dokun.", 18, DIM)
	var grid := _grid(v, "Give", 3)
	for res in y().GOODS:
		var id: String = res
		var b := _tile(grid, "Give_" + id, _figure(UiTheme.resource_icon(id)), GameData.resource_name(id), "Kasada", 172, false, func():
			var n := _part(id)
			_done(await y().give(id, n), "Kasaya %s %s bağışladın" % [GameState.format_amount(n), GameData.resource_name(id).to_lower()]), GILT, "", 40.0)
		var key := _key(b, "")
		p._live(func():
			(b.get_node("Sub") as Label).text = "Kasada %s" % GameState.format_amount(y().stock(id))
			b.disabled = _part(id) <= 0
			key.text = "Ver %s" % GameState.format_amount(_part(id)) if not b.disabled else "Depon boş"
			key.modulate = Color(0.6, 0.6, 0.65) if b.disabled else Color.WHITE)
	_say_on(v, "Kasayı lider ve Kethüda harcar. Her hareket deftere yazılır.", 18, DIM)
	_war(body, h)
	var share := _scroll(body, "Week", "Kasadan üyelere", "Hafta sonunda gelen akçenin beşte biri görev payını yapanlara dağılır. Bu hafta gelen: %s akçe.\nŞehri yağmalanan üyeye haftada bir onarım malzemesi gider." % GameState.format_amount(floori(float(h["week"]))), "")
	var aid := _goods(share, y().rules["aid"]["goods"])
	for l in aid.find_children("*", "Label", true, false):
		l.add_theme_color_override("font_color", Color("3b2412"))

func _part(res: String) -> int:
	return floori(p.gs.amount(res) * _share)

static func _words(goods: Dictionary) -> String:
	return ", ".join(goods.keys().map(func(r): return "%s %s" % [GameState.format_amount(int(goods[r])), GameData.resource_name(r).to_lower()]))

## What the purse can prepare for a war: each a picture, the chosen one with its price under them.
func _war(body: Control, h: Dictionary) -> void:
	var all: Array = y().rules["prep"]
	if not all.any(func(x): return x["id"] == _prep):
		_prep = all[0]["id"]
	var v := _board(body, "War", "Savaş hazırlığı")
	var grid := _grid(v, "Preps", all.size())
	for pr in all:
		var id: String = pr["id"]
		var left: int = y().boost_left(id)
		_tile(grid, "Prep_" + id, _figure(load(PREP[id])), pr["name"], "Hazır" if left > 0 else "Kurulmadı", 150, id == _prep, func():
			_prep = id
			p.d._rebuild(), GOOD if left > 0 else DIM)
	for pr in all:
		if pr["id"] != _prep:
			continue
		_say_on(v, pr["about"], 20)
		if y().boost_left(_prep) > 0:
			var l := _say_on(v, "", 20, GOOD, true)
			p._live(func(): l.text = "Hazır · kalan %s" % GameState.format_span(y().boost_left(_prep)))
			return
		_goods(v, pr["cost"], h["stock"] if not h["stock"].is_empty() else {"akce": 0})
		if not y().keeper():
			_say_on(v, "Lider ya da Kethüda hazırlatır.", 18, DIM)
			return
		var go: Button = p._btn("Prepare", "Hazırla", true, func(): _done(await y().prepare(_prep), "%s kuruldu" % pr["name"]), 58)
		go.disabled = not y().has(h, pr["cost"])
		v.add_child(go)

# --- The book ----------------------------------------------------------------------------------------

## One sheet of the ledger: who, what, how much and when.
func _book(body: Control) -> void:
	_ribbon(body, "Kasa defteri", "Yurt", func(): _to("kulliye"))
	var lines: Array = y().ours()["log"]
	var v := _scroll(body, "Ledger", "Gelen giden", "", "Defter boş. İlk bağışı sen yap, adın başa yazılsın." if lines.is_empty() else "")
	if lines.is_empty():
		return
	v.get_node("Words").hide()
	for x in lines:
		var into: bool = int(x["way"]) > 0
		var rule := ColorRect.new()
		rule.color = Color(0.55, 0.38, 0.16, 0.35)
		rule.custom_minimum_size.y = 1
		v.add_child(rule)
		var h: HBoxContainer = p._line(v, 8)
		h.name = "Line"
		var res: String = x["goods"].keys()[0] if not x["goods"].is_empty() else "akce"
		h.add_child(p._pic(UiTheme.resource_icon(res), 36))
		var c: VBoxContainer = p._column(h, -2)
		_say_on(c, "%s %s" % [x["who"], x["what"]] if String(x["who"]) != "" else x["what"], 19, Color("3b2412"), true, false)
		var sum := _say_on(c, ("+ " if into else "− ") + _words(x["goods"]), 19, Color("2c6b34") if into else Color("9c2b1c"), true, false)
		sum.name = "Sum"
		var ago := UiTheme.label("az önce" if GameState.now() - float(x["at"]) < 3600.0 else GameState.format_span(int(GameState.now() - float(x["at"]))) + " önce", 17, Color("8b7350"))
		ago.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(ago)
