extends RefCounted
## The strongholds of the sea: the war calendar, what our alliance holds and what may be taken; and
## the page of one of them: who holds it, how much of its walls still stand, what it gives, who goes
## there, and the orders for its strait; the season with its table of glory and the book of the
## Serdars. Rules: core/hisar.gd. Drawn with the parts of tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Pasa := preload("res://scripts/ui/pasa_page.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const NAMES := {"karakol": "Karakollar", "hisar": "Büyük Hisarlar", "taht": "Taht Adası"}
const ABOUT := {
	"karakol": "Küçük kale. Üyelerin üretimini artırır.",
	"hisar": "Boğazı tutan kale. Her birinin ayrı kudreti var; geçen gemiden vergi alır.",
	"taht": "Denizlerin tahtı. Alan ittifakın lideri Cihan Serdarı olur."}

var p: RefCounted   # tall_pages.gd
var orders: RefCounted   # ferman_page.gd
var _tab := "hisar"
var _one := ""
var _job := ""        # "", "raid" or "guard": the army is being chosen
var _toll := -1       # what the slider of the strait says

func _init(pages: RefCounted) -> void:
	p = pages
	orders = preload("res://scripts/ui/ferman_page.gd").new(pages, self)

func fresh(id := "", job := "") -> void:
	_one = id
	_job = job
	_toll = -1

func f() -> RefCounted:
	return p.d.get_node("/root/GameState").forts      # the map asks before any page was open

func _go(id: String, job := "") -> void:
	p.d._raid = {}
	p.d._raid_counts.clear()
	fresh(id, job)
	p.d._rebuild()

func _done(why: String, good: String) -> void:
	p.d.notice.emit(good if why == "" else why, why != "")
	if why == "":
		Audio.play("build", -6.0)
	p.d._rebuild()

func fill(body: Control) -> void:
	if _one == "sezon":
		_season(body)
	elif _one.begins_with("ferman"):
		orders.fill(body, _one.trim_prefix("ferman").trim_prefix(":"))
	elif _one == "":
		_all(body)
	else:
		_fort(body, _one)

static func short_name(id: String) -> String:
	return GameData.island_brief(id)["name"]

## The holder's sancak, or an empty pole's place.
func _flag(id: String, box := Vector2(54, 74)) -> Control:
	var a: Dictionary = f().holder(id)
	if a.is_empty():
		var c := Control.new()
		c.custom_minimum_size = box
		return c
	var s: Control = Hanging.make(Alliance.banner_of(a), box)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return s

# --- All of them ------------------------------------------------------------------------------------

func _all(body: Control) -> void:
	p.d.title_label.text = "Hisarlar"
	var t: float = p.gs.now()
	var s: VBoxContainer = p._card(body, "SeasonCard", true, 8)
	var top: HBoxContainer = p._line(s, 10)
	var words: VBoxContainer = p._column(top, 0)
	p._head(words, "%d. Sezon · %d. hafta" % [f().number(), f().week(t)], 26)
	var left: Label = p._text("", 19, Paper.MUTED, true)
	words.add_child(left)
	p._live(func(): left.text = "Bitmesine %s" % p.gs.format_span(int(f().season_end(p.gs.now()) - p.gs.now())))
	top.add_child(p._btn("Season", "Sezon", true, func(): _go("sezon"), 58))
	_strip(s)
	orders.card(body)
	var v: VBoxContainer = p._card(body, "Calendar", false, 8)
	p._head(v, "Savaş akşamları", 24)
	for of in f().KINDS:
		var line: HBoxContainer = p._line(v, 12)
		line.add_child(p._pic(WorldMap.picture(GameData.strongholds(of)[0]), 70))
		var c: VBoxContainer = p._column(line, 0)
		p._head(c, NAMES[of], 22)
		var when: Label = p._text("", 19, Paper.INK, true)
		c.add_child(when)
		var kind: String = of
		p._live(func():
			when.text = f().evening_words(kind)
			when.add_theme_color_override("font_color", Paper.RED if f().fighting(kind) else Paper.INK))
	if f().mine() == "":
		var no: VBoxContainer = p._card(body, "NoAlliance")
		no.add_child(p._text("Hisarlar ittifakların işidir. Bir ittifaka katıl, sancağınızı birlikte dikin.", 21, Paper.INK))
		no.add_child(p._btn("Alliance", "İttifaklara bak", true, func(): p.d.open_alliance()))
	else:
		_ours(body)
	var row: HBoxContainer = p._line(body, 8)
	for of in ["karakol", "hisar", "taht"]:
		row.add_child(p._btn("Kind_" + of, {"karakol": "Karakol", "hisar": "Büyük Hisar", "taht": "Taht"}[of], of == _tab, func():
			_tab = of
			p.d._rebuild(), 56))
	p._add(body, p._text(ABOUT[_tab], 20, Paper.INK))
	var here: String = p.gs.city["island"]
	var ids: Array = GameData.strongholds(_tab).duplicate()
	ids.sort_custom(func(a, b): return GameData.island_distance(here, a) < GameData.island_distance(here, b))
	for id in ids:
		_row(body, id)

func _ours(body: Control) -> void:
	var ids: Array = f().held(f().mine())
	var v: VBoxContainer = p._card(body, "Ours", false, 8)
	p._head(v, "İttifakınızın hisarları", 24)
	if ids.is_empty():
		v.add_child(p._text("Henüz yok. Savaş akşamında ordunu gönder, akınını kendin yönet; en çok yıkan ittifak sancağını diker.", 20, Paper.INK))
	else:
		var flow: HFlowContainer = p._flow(v, 8)
		for id in ids:
			p._chip(flow, "%s · %%%d" % [short_name(id), ceili(f().strength(id) * 100.0)])
		var keep: int = f().keep_of(f().mine())
		var have: int = p.gs.yurt.stock("akce")
		v.add_child(p._text("Pazartesi bakım parası: %s akçe · kasada %s" % [p.gs.format_amount(keep), p.gs.format_amount(have)], 20, Paper.GREEN if have >= keep else Paper.RED, true))
	var goals := []
	for of in f().KINDS:
		if f().goal(of) != "":
			goals.append(short_name(f().goal(of)))
	if not goals.is_empty():
		v.add_child(p._text("Üyelerin hedefi: " + ", ".join(goals), 20, Paper.NAVY, true))

func _row(body: Control, id: String) -> void:
	var ours: bool = f().ours(id)
	var v: VBoxContainer = p._card(body, "Fort_" + id, ours, 6)
	var line: HBoxContainer = p._line(v, 12)
	line.add_child(p._framed(WorldMap.picture(id), Vector2(118, 96), 2))
	var c: VBoxContainer = p._column(line, 2)
	p._head(c, short_name(id), 23)
	c.add_child(p._text(_who(id), 19, Paper.GREEN if ours else Paper.INK, true))
	c.add_child(p._text(Pasa.words(f().power(id)), 18, Paper.MUTED))
	_walls(c, id, 12)
	if f().by(id) != "":
		line.add_child(_flag(id))
	var face: Control = v.get_parent()
	face.mouse_filter = Control.MOUSE_FILTER_PASS
	p.tap(face, func(): _go(id))

func _who(id: String) -> String:
	return "Sizin" if f().ours(id) else f().owner_name(id) if f().by(id) != "" else "Başıboş leventlerin elinde"

func _walls(to: Control, id: String, high: int) -> void:
	var bar: ProgressBar = p._bar(to, high)
	bar.value = clampf(f().strength(id), 0.0, 1.0)

# --- The season ------------------------------------------------------------------------------------------

## Twelve weeks as twelve boxes: what opens in which, and where we are.
func _strip(to: Control) -> void:
	var c := Control.new()
	c.name = "Weeks"
	c.custom_minimum_size.y = 74
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(c)
	var kinds: Dictionary = f().rules["kinds"]
	var many := int(f().rules["season_weeks"])
	var now_: int = f().week(p.gs.now())
	var font: Font = UiTheme.bold_font()
	var marks := {int(kinds["karakol"]["week"]): ["karakol", "Karakol"], int(kinds["hisar"]["week"]): ["hisar", "Hisar"]}
	for w in kinds["taht"]["weeks"]:
		marks[int(w)] = ["taht", "Taht"]
	c.draw.connect(func():
		var wide := c.size.x / many
		for i in many:
			var r := Rect2(Vector2(i * wide + 2, 0), Vector2(wide - 4, 40))
			var face: Color = Paper.GOLD if i + 1 == now_ else Color(Paper.GREEN, 0.75) if i + 1 < now_ else Color(Paper.CARD_EDGE, 0.55)
			c.draw_style_box(UiTheme.box(Color("f7d98a") if i + 1 == now_ else face, Paper.HEAD if marks.has(i + 1) else face, 3 if marks.has(i + 1) else 0, 8), r)
			var word := str(i + 1)
			var w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
			c.draw_string(font, r.get_center() + Vector2(-w / 2.0, 7), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Paper.INK if i + 1 >= now_ else Color.WHITE)
			if marks.has(i + 1):
				var name_: String = marks[i + 1][1]
				w = font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
				c.draw_string(font, Vector2(clampf(r.get_center().x - w / 2.0, 0.0, c.size.x - w), 62), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Paper.HEAD))

func _season(body: Control) -> void:
	var gs: Node = p.gs
	var t: float = gs.now()
	p.d.title_label.text = "Sezon"
	if f().unseen():
		_ended(body, f().past()[0])
		f().seen()
	var v: VBoxContainer = p._card(body, "Season", true, 8)
	p._head(v, "%d. Sezon · %d. hafta" % [f().number(), f().week(t)], 27)
	var left: Label = p._text("", 20, Paper.INK, true)
	v.add_child(left)
	p._live(func(): left.text = "Bitmesine %s" % gs.format_span(int(f().season_end(gs.now()) - gs.now())))
	_strip(v)
	v.add_child(p._text("Sezonu Taht'ı tutan ittifak kazanır. Taht boş kalırsa en çok şanı olan kazanır.", 20, Paper.INK))
	orders.card(body)
	_table(body)
	_prizes(body)
	_book(body)
	p._add(body, p._btn("Back", "Bütün hisarlar", false, func(): _go(""), 56))

## One line for an alliance: its place, sancak, name and glory.
func _place(to: Control, n: int, a: Dictionary, points: int, ours: bool, about := "") -> void:
	var line: HBoxContainer = p._line(to, 12)
	var num := UiTheme.label("%d" % n, 30, [Color("b8860b"), Color("7c8288"), Color("9c5a2c")][n - 1] if n <= 3 else Paper.MUTED, UiTheme.title_font())
	num.custom_minimum_size.x = 34
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_child(num)
	var flag: Control = Hanging.make(Alliance.banner_of(a), Vector2(38, 52))
	flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(flag)
	var c: VBoxContainer = p._column(line, 0)
	c.add_child(p._text("[%s] %s" % [a["tag"], a["name"]], 21, Paper.GREEN if ours else Paper.INK, true))
	if about != "":
		c.add_child(p._text(about, 18, Paper.MUTED))
	var score := UiTheme.label("%s şan" % p.gs.format_amount(points), 21, Paper.HEAD, UiTheme.bold_font())
	score.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(score)

func _table(body: Control) -> void:
	var v: VBoxContainer = p._card(body, "Fame", false, 8)
	p._head(v, "Şan tablosu", 25)
	var all: Array = f().table()
	if all.is_empty():
		v.add_child(p._text("Henüz kimsenin şanı yok. İlk karakol alınınca yarış başlar.", 20, Paper.INK))
	for i in mini(5, all.size()):
		_line_of(v, i + 1, all[i])
	var me: int = all.find(f().mine())
	if me >= 5:
		_line_of(v, me + 1, all[me])
	elif me < 0 and f().mine() != "" and not all.is_empty():
		v.add_child(p._text("İttifakınızın henüz şanı yok.", 20, Paper.RED, true))
	var r: Dictionary = f().rules["season"]
	v.add_child(p._text("Alınca: karakol %d · hisar %d · Taht %d şan\nTuttuğun her gece: %d · %d · %d şan" % [r["take"]["karakol"], r["take"]["hisar"], r["take"]["taht"], r["night"]["karakol"], r["night"]["hisar"], r["night"]["taht"]], 18, Paper.MUTED))

func _line_of(to: Control, n: int, id: String) -> void:
	var held := []
	for of in ["taht", "hisar", "karakol"]:
		var many: int = f().held(id, of).size()
		if many > 0:
			held.append("Taht" if of == "taht" else "%d %s" % [many, "hisar" if of == "hisar" else "karakol"])
	_place(to, n, f().alliance(id), f().fame(id), id == f().mine(), " · ".join(held) if not held.is_empty() else "Elinde hisar yok")

func _prizes(body: Control) -> void:
	var r: Dictionary = f().rules["season"]
	var v: VBoxContainer = p._card(body, "Prizes", false, 10)
	p._head(v, "Kazanana", 25)
	var line: HBoxContainer = p._line(v, 14)
	line.add_child(p._framed(load("res://assets/ui/etkinlik/%s.webp" % r["ornament"]), Vector2(190, 128), 3))
	var c: VBoxContainer = p._column(line, 4)
	c.add_child(p._text("Lider \"%s\" unvanını taşır" % r["title"], 20, Paper.INK, true))
	c.add_child(p._text("Her üyenin şehrine Zafer Meydanı kurulur. Satılmaz, hep kalır.", 19, Paper.INK))
	if p.gs.owns_ornament(r["ornament"]):
		var worn: bool = p.gs.ornament() == r["ornament"]
		c.add_child(p._btn("WearPrize", "Süsü kaldır" if worn else "Şehre kur", not worn, func():
			p.gs.wear_ornament("" if worn else r["ornament"])
			Audio.play("place")
			p.d._rebuild(), 54))
	var flow: HFlowContainer = p._flow(v, 8)
	for i in r["prizes"].size():
		p._chip(flow, "%d. kasaya %s akçe" % [i + 1, p.gs.format_amount(int(r["prizes"][i]))])
	v.add_child(p._text("Sezon bitince bütün hisarlar boşalır, muhafızlar eve döner. Şehrine kimse dokunmaz.", 18, Paper.MUTED))

## The season that has just ended, shown once.
func _ended(body: Control, one: Dictionary) -> void:
	var v: VBoxContainer = p._card(body, "Ended", true, 10)
	var won: bool = int(one["place"]) == 1
	p._head(v, "%d. Sezon bitti" % int(one["no"]), 30)
	_view(v, "taht", Alliance.banner_of(one["top"][0]))
	v.add_child(p._text("%s: %s" % [f().rules["season"]["title"], one["lord"]], 25, Paper.GREEN if won else Paper.HEAD, true))
	if won:
		v.add_child(p._text("Denizler sizin! Zafer Meydanı şehrine kuruldu, ödül kasaya kondu.", 21, Paper.INK, true))
	elif int(one["place"]) > 0:
		v.add_child(p._text("İttifakınız %d. oldu." % int(one["place"]), 21, Paper.INK, true))
	for i in one["top"].size():
		var a: Dictionary = one["top"][i]
		_place(v, i + 1, a, int(a["fame"]), a["id"] == f().mine())
	Audio.play("reward" if won else "bell", -4.0)

func _book(body: Control) -> void:
	var past: Array = f().past()
	if past.is_empty():
		return
	var v: VBoxContainer = p._card(body, "Book", false, 8)
	p._head(v, "Serdarlar defteri", 25)
	for one in past:
		var a: Dictionary = one["top"][0]
		var line: HBoxContainer = p._line(v, 12)
		var flag: Control = Hanging.make(Alliance.banner_of(a), Vector2(34, 46))
		flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(flag)
		var c: VBoxContainer = p._column(line, 0)
		c.add_child(p._text("%d. Sezon · %s" % [int(one["no"]), one["lord"]], 21, Paper.INK, true))
		c.add_child(p._text("[%s] %s · %s" % [a["tag"], a["name"], "Taht'ı aldı" if one["taht"] else "en şanlı ittifak"], 18, Paper.MUTED))

# --- One ------------------------------------------------------------------------------------------------

func _fort(body: Control, id: String) -> void:
	var gs: Node = p.gs
	var of := GameData.island_kind(id)
	var h: Dictionary = f().hold(id)
	var ours: bool = f().ours(id)
	p.d.title_label.text = short_name(id)
	_view(body, id)
	var v: VBoxContainer = p._card(body, "Walls", ours, 8)
	var line: HBoxContainer = p._line(v, 14)
	var c: VBoxContainer = p._column(line, 3)
	p._head(c, _who(id), 25)
	c.add_child(p._text("%s · %s" % [f().kind(id)["name"], GameData.region_name(GameData.island_brief(id)["region"])], 19, Paper.MUTED))
	c.add_child(p._text(Pasa.words(f().power(id)) + (" (bakımsız: yarısı)" if int(h["worn"]) > 0 else ""), 20, Paper.GREEN, true))
	if f().by(id) != "":
		line.add_child(_flag(id, Vector2(76, 100)))
	v.add_child(p._text("Surların gücü %%%d" % ceili(clampf(f().strength(id), 0.0, 1.0) * 100.0), 20, Paper.INK, true))
	_walls(v, id, 20)
	var when: Label = p._text("", 20, Paper.INK, true)
	v.add_child(when)
	p._live(func(): when.text = f().evening_words(of) if float(f().hold(id)["safe"]) <= gs.now() else "Yeni alındı: %s kimse saldıramaz" % gs.format_span(int(float(f().hold(id)["safe"]) - gs.now())))
	_hits(v, h)
	if _job != "":
		_army(body, id)
		return
	var waits: Array = gs.missions.filter(func(m): return m["kind"] == "fort" and m["island"] == id)
	for m in waits:
		_under_way(body, m)
	if ours:
		_garrison(body, id, h)
		if of == "hisar":
			_strait(body, id, h)
	else:
		var why: String = f().closed(id)
		var go: Button = p._btn("Attack", "Akına ordu gönder", true, func(): _go(id, "raid"), 66)
		go.disabled = why != ""
		p._add(body, go)
		if why != "":
			p._add(body, p._text(why, 20, Paper.RED, true))
	if of == "taht":
		_throne(body)
	if not ours and f().goal(of) == id:
		p._add(body, p._text("Bu haftanın hedefi burası: üyeler savaş akşamı buraya gelecek.", 20, Paper.NAVY, true))
	elif not ours and f().check_goal(id) == "":
		p._add(body, p._btn("Goal", "Üyelere hedef göster", false, func(): _done(await f().set_goal(id), "Hedef gösterildi: %s" % short_name(id)), 60))
	p._add(body, p._btn("Back", "Bütün hisarlar", false, func(): _go(""), 56))

## What the Taht is worth, who may come for it, and our men who wait in a hisar near it.
func _throne(body: Control) -> void:
	var gs: Node = p.gs
	for id in f().camps() if not f().ours("taht") else []:
		var from: String = id
		var v: VBoxContainer = p._card(body, "Camp_" + id, true, 8)
		var line: HBoxContainer = p._line(v, 12)
		line.add_child(p._framed(WorldMap.picture(id), Vector2(104, 84), 2))
		var c: VBoxContainer = p._column(line, 2)
		p._head(c, "%s: %d asker" % [short_name(id), f().men(id)], 23)
		c.add_child(p._text("Buradan Taht %s sürer. Şehrinden %s." % [gs.format_duration(f().march_seconds(id)), gs.format_duration(f().way_seconds("taht"))], 19, Paper.INK))
		var go: Button = p._btn("March_" + id, "Taht'a yürü", true, func(): _done(await f().march(from), "Askerlerin Taht yolunda"), 62)
		v.add_child(go)
		var no: Label = p._text("", 19, Paper.RED, true)
		v.add_child(no)
		p._live(func():
			no.text = f().check_march(from)
			no.visible = no.text != ""
			go.disabled = no.visible)
	var v: VBoxContainer = p._card(body, "Throne", false, 8)
	p._head(v, "Taht'ı alan ne kazanır?", 24)
	v.add_child(p._text("Lideri %s olur. Sezon sonunda Taht kimdeyse sezonu o kazanır." % f().rules["season"]["title"], 20, Paper.INK))
	v.add_child(p._text("Altı kişiye rütbe, üç rakibe ceza fermanı verir.", 20, Paper.INK, true))
	var two: HBoxContainer = p._line(v, 8)
	two.add_child(p._btn("Orders", "Fermanlar", false, func(): _go("ferman"), 56))
	two.add_child(p._btn("Season", "Sezon ve ödüller", false, func(): _go("sezon"), 56))
	var may: Array = GameData.strongholds("hisar").filter(func(id): return f().by(id) != "")
	v.add_child(p._text("Taht'a saldırabilenler (Büyük Hisar tutanlar)" if not may.is_empty() else "Şu an kimse saldıramaz: önce bir Büyük Hisar gerekir.", 19, Paper.MUTED, true))
	var flow: HFlowContainer = p._flow(v, 8)
	for id in may:
		p._chip(flow, "[%s] %s" % [f().holder(id).get("tag", "?"), short_name(id)])
	if f().camps().is_empty() and not f().ours("taht") and f().held(f().mine(), "hisar").size() > 0:
		v.add_child(p._text("İpucu: Askerini önceden hisarınıza muhafız olarak yolla. Taht oradan çok yakın.", 19, Paper.NAVY, true))

## The stronghold as it stands in the sea.
func _view(to: Control, id: String, flag := {}) -> void:
	var frame := PanelContainer.new()
	frame.name = "View"
	var look := UiTheme.box(Color("2f6f86"), Paper.GOLD, 2, 14)
	look.set_content_margin_all(3)
	frame.add_theme_stylebox_override("panel", look)
	p._add(to, frame)
	var c := Control.new()
	c.custom_minimum_size.y = 300
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.add_child(c)
	var sea: Texture2D = load("res://assets/map/dunya/deniz.webp")
	var tex: Texture2D = WorldMap.picture(id)
	var a: Dictionary = f().holder(id)
	var look_: Dictionary = flag if a.is_empty() or not flag.is_empty() else Alliance.banner_of(a)
	c.draw.connect(func():
		c.draw_texture_rect_region(sea, Rect2(Vector2.ZERO, c.size), Rect2(Vector2.ZERO, c.size * 0.8))
		var high := c.size.y * 1.12
		var size := Vector2(high * tex.get_width() / tex.get_height(), high)
		c.draw_texture_rect(tex, Rect2(c.size / 2.0 - size / 2.0, size), false)
		if not look_.is_empty():
			WorldMap.sancak(c, c.size / 2.0 + Vector2(0, -26), look_["color"], preload("res://scripts/sancak.gd").arma(look_["emblem"]), 1.35))

## Who broke how much of it, this evening or the last.
func _hits(to: Control, h: Dictionary) -> void:
	var hits: Dictionary = h["hits"] if not h["hits"].is_empty() else h["last"]
	if hits.is_empty():
		return
	var ids := hits.keys()
	ids.sort_custom(func(a, b): return int(hits[a]) > int(hits[b]))
	to.add_child(p._text("Bu akşam yıkanlar" if not h["hits"].is_empty() else "Son akşam yıkanlar", 19, Paper.MUTED, true))
	var flow: HFlowContainer = p._flow(to, 8)
	for id in ids.slice(0, 4):
		p._chip(flow, "[%s] %d" % [f().alliance(id).get("tag", "?"), int(hits[id])])

func _under_way(body: Control, m: Dictionary) -> void:
	var gs: Node = p.gs
	var v: VBoxContainer = p._card(body, "Army", true, 8)
	var line: HBoxContainer = p._line(v, 12)
	line.add_child(p._pic(UiTheme.icon("saldir" if m.get("job", "raid") == "raid" else "destek"), 56))
	var l: Label = p._text("", 21, Paper.INK, true)
	line.add_child(l)
	var lead: Button = p._btn("Lead", "Akını yönet", true, func(): p.d.akin_wanted.emit(m["id"]), 64)
	v.add_child(lead)
	p._live(func():
		lead.visible = gs.akin_waits(m["id"])
		var n: int = gs.Battle.count(m["units"])
		if m["phase"] == "siege":
			l.text = "%d askerin surların önünde. %s" % [n, "Savaş başladı, seni bekliyorlar!" if lead.visible else "Boru çalınca başlarsın."]
		else:
			l.text = "%d askerin %s · %s" % [n, "yolda" if m["phase"] == "out" else "dönüyor", gs.format_duration(maxi(0, ceili(float(m["arrive"] if m["phase"] == "out" else m["back"]) - gs.now())))])

func _garrison(body: Control, id: String, h: Dictionary) -> void:
	var gs: Node = p.gs
	var v: VBoxContainer = p._card(body, "Garrison", false, 8)
	var line: HBoxContainer = p._line(v, 12)
	line.add_child(p._pic(UiTheme.icon("piyade"), 56))
	var c: VBoxContainer = p._column(line, 2)
	p._head(c, "Muhafızlar", 24)
	c.add_child(p._text("Senden %d asker · üyelerden %d" % [f().men(id), int(h["mates"])], 20, Paper.INK, true))
	c.add_child(p._text("Surdaki her asker düşman akınının açtığı gediği küçültür.", 18, Paper.MUTED))
	var ways: HBoxContainer = p._line(v, 10)
	ways.add_child(p._btn("Guard", "Muhafız gönder", true, func(): _go(id, "guard"), 58))
	if f().men(id) > 0:
		ways.add_child(p._btn("Recall", "Geri çağır", false, func():
			await f().recall(id)
			_done("", "Muhafızların eve dönüyor"), 58))
	v.add_child(p._text("Haftalık bakım: %s akçe, ittifak kasasından" % gs.format_amount(f().keep(id, f().held(f().mine()).size())), 19, Paper.INK))

# --- The army for it ---------------------------------------------------------------------------------------

func _army(body: Control, id: String) -> void:
	var gs: Node = p.gs
	var d: Control = p.d
	var raid: bool = _job == "raid"
	p._section(body, "Akına gidecek ordu" if raid else "Gönderilecek muhafızlar")
	strait_card(body, gs.city["island"], id, true)
	if not d._fill_unit_sliders(["land"]):
		p.orderly._nobody(body, "kisla", "Şehirde asker yok")
		p._add(body, p._btn("Back", "Vazgeç", false, func(): _go(id), 56))
		return
	if raid:
		p.pasha.pick(body)
	p._stats(body, "Sums", [
		[UiTheme.icon("sure"), "Yolculuk", func(): return gs.format_duration(f().way_seconds(id, String(d._raid.get("pasha", "")) if raid else ""))],
		[UiTheme.icon("gemi"), "Şayka / boşta", func(): return "%d / %d" % [gs.ships_for_troops(d._raid_army("land")), gs.ships_free()]]], 2)
	p.orderly.ships_short(body)
	if raid:
		var word: Label = p._text("", 20, Paper.INK, true)
		p._add(body, word)
		p._live(func():
			var share: float = gs._force(d._raid_army("land")) / maxf(1.0, gs._force(f().force(id)))
			word.text = "" if share <= 0.0 else "Serasker: Gücümüz surdakilerin %s." % ("çok altında; birkaç gedik açar döneriz" if share < 0.5 else "altında, yine de iz bırakırız" if share < 0.95 else "dengi, iyi yönetirsen büyük gedik açarız" if share < 1.5 else "üstünde, surları biz yıkarız")
			word.add_theme_color_override("font_color", Paper.RED if share < 0.5 else Paper.INK if share < 0.95 else Paper.GREEN))
	var go: Button = p._btn("Send", "Yola çıkar", true, func():
		var why: String = f().send(id, d._raid_army("land"), _job, String(d._raid.get("pasha", "")) if raid else "")
		if why != "":
			d.notice.emit(why, true)
			return
		d.notice.emit("Ordu yola çıktı", false)
		_go(id), 66)
	p._add(body, go)
	var no: Label = p._text("", 20, Paper.RED, true)
	p._add(body, no)
	p._live(func():
		no.text = f().check(id, d._raid_army("land"), _job, String(d._raid.get("pasha", "")) if raid else "")
		no.visible = no.text != ""
		go.disabled = no.visible)
	if raid:
		p._add(body, p._text("Ordun savaş saatini surların önünde bekler. Boru çalınca akını sen yönetirsin; gelmezsen akşamın sonunda Serasker saldırır.", 19, Paper.MUTED))
	p._add(body, p._btn("Back", "Vazgeç", false, func(): _go(id), 56))

# --- The strait ------------------------------------------------------------------------------------------------

## Orders for our strait: the toll, who is free of it and who may not pass.
func _strait(body: Control, id: String, h: Dictionary) -> void:
	var gs: Node = p.gs
	var leads: bool = f().check_orders(id) == ""
	if _toll < 0:
		_toll = int(h["toll"])
	var v: VBoxContainer = p._card(body, "Strait", false, 8)
	var line: HBoxContainer = p._line(v, 12)
	line.add_child(p._pic(UiTheme.icon("gemi"), 56))
	var c: VBoxContainer = p._column(line, 2)
	p._head(c, "Boğaz vergisi", 24)
	var now: Label = p._text("", 21, Paper.INK, true)
	c.add_child(now)
	c.add_child(p._text("Fazla vergi gemileri başka yola kaçırır.", 18, Paper.MUTED))
	p._live(func(): now.text = "Geçen yükün %%%d'i" % _toll)
	if leads:
		var row: HBoxContainer = p._line(v, 10)
		var less: Button = p._btn("Less", "−", false, func(): _toll = maxi(0, _toll - 1), 54)
		var more: Button = p._btn("More", "+", false, func(): _toll = mini(int(f().rules["toll"]["most"]), _toll + 1), 54)
		var set_: Button = p._btn("SetToll", "Uygula", true, func(): _done(await f().order(id, _toll, h["friends"], h["shut"]), "Vergi %%%d oldu" % _toll), 54)
		row.add_child(less)
		row.add_child(more)
		row.add_child(set_)
		p._live(func(): set_.disabled = _toll == int(f().hold(id)["toll"]))
	var chest: HFlowContainer = p._flow(v, 14)
	chest.add_child(UiTheme.label("Sandıkta:", 20, Paper.INK, UiTheme.bold_font()))
	if h["chest"].is_empty():
		chest.add_child(UiTheme.label("boş", 20, Paper.MUTED))
	for res in h["chest"]:
		if int(h["chest"][res]) > 0:
			var one: HBoxContainer = p._line(chest, 4)
			one.add_child(p._pic(UiTheme.resource_icon(res), 32))
			one.add_child(UiTheme.label(gs.format_amount(int(h["chest"][res])), 20, Paper.INK, UiTheme.bold_font()))
	v.add_child(p._text("Her gece yarısı ittifak kasasına gider. Hisar düşerse sandık alana kalır.", 18, Paper.MUTED))
	p._section(body, "Kim nasıl geçer?")
	for a in _others():
		var who: String = a["id"]
		var one: VBoxContainer = p._card(body, "Pass_" + who, false, 6)
		var row: HBoxContainer = p._line(one, 10)
		row.add_child(Hanging.make(Alliance.banner_of(a), Vector2(40, 54)))
		row.add_child(p._text("[%s] %s" % [a["tag"], a["name"]], 20, Paper.INK, true))
		var state: int = 1 if who in h["friends"] else 2 if who in h["shut"] else 0
		var b: Button = p._btn("Turn", ["Vergili", "Vergisiz dost", "Kapalı"][state], state == 1, func():
			var friends: Array = h["friends"].filter(func(x): return x != who)
			var shut: Array = h["shut"].filter(func(x): return x != who)
			if state == 0:
				friends.append(who)
			elif state == 1:
				shut.append(who)
			_done(await f().order(id, int(h["toll"]), friends, shut), "Emir verildi"), 52)
		if state == 2:
			Paper.paint(b, Paper.RED)
		b.disabled = not leads
		b.custom_minimum_size.x = 170
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(b)

func _others() -> Array:
	var all: Array = Alliance._remote.get("list", []) if Alliance.remote() else p.gs.alliance.get("alliances", [])
	return all.filter(func(a): return String(a["id"]) != f().mine()).slice(0, 12)

## Shown on every page that sends ships past a held hisar: how shall they go?
func strait_card(body: Control, from: String, to: String, war: bool) -> void:
	var s: Dictionary = f().strait(from, to)
	if s.is_empty():
		return
	var v: VBoxContainer = p._card(body, "Strait", s["ours"], 8)
	var line: HBoxContainer = p._line(v, 12)
	line.add_child(p._pic(WorldMap.picture(s["id"]), 84))
	var c: VBoxContainer = p._column(line, 2)
	p._head(c, "Yolda %s var" % short_name(s["id"]), 24)
	if s["ours"]:
		c.add_child(p._text("Sizin hisarınız: gemilerin %15 hızlı geçer, vergi yok.", 20, Paper.GREEN, true))
		return
	c.add_child(p._text(f().owner_name(s["id"]) + (" boğazı size kapattı" if s["shut"] else ""), 20, Paper.RED if s["shut"] else Paper.INK, true))
	var way: Dictionary = f().way(s, war)
	var row: HBoxContainer = p._line(v, 8)
	for w in f().ways(s, war):
		var id: String = w["id"]
		row.add_child(p._btn("Way_" + id, w["name"], id == way["id"], func():
			f().choice = id
			p.d._rebuild(), 56))
	v.add_child(p._text(way["about"], 20, Paper.INK, true))
