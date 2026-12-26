extends "res://scripts/ui/scene_parts.gd"
## The strongholds of the sea: the war calendar, what our alliance holds and what may be taken; and
## the page of one of them: who holds it, how much of its walls still stand, what it gives, who goes
## there, and the orders for its strait; the season with its table of glory and the book of the
## Serdars. Rules: core/hisar.gd.

const Pasa := preload("res://scripts/ui/pasa_page.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const NAMES := {"karakol": "Karakollar", "hisar": "Büyük Hisarlar", "taht": "Taht Adası"}
const ABOUT := {
	"karakol": "Küçük kale. Üyelerin üretimini artırır.",
	"hisar": "Boğazı tutan kale. Her birinin ayrı kudreti var; geçen gemiden vergi alır.",
	"taht": "Denizlerin tahtı. Alan ittifakın lideri Cihan Serdarı olur."}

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
	if f().mine() != "":
		_ribbon(body, "%d. Sezon · %d. hafta" % [f().number(), f().week(p.gs.now())], "Otağ", func(): p.d.open_alliance())
	_season_board(body, true)
	orders.card(body)
	var v := _board(body, "Calendar", "Savaş akşamları")
	var kinds := _grid(v, "Kinds", 3)
	for of in ["karakol", "hisar", "taht"]:
		var kind: String = of
		var b := _tile(kinds, "Kind_" + of, _figure(WorldMap.picture(GameData.strongholds(of)[0])), {"karakol": "Karakol", "hisar": "Büyük Hisar", "taht": "Taht"}[of], "...", 150, of == _tab, func():
			_tab = kind
			p.d._rebuild())
		var sub: Label = b.get_node("Sub")
		p._live(func():
			sub.text = _evening(kind)
			sub.add_theme_color_override("font_color", BAD if f().fighting(kind) else DIM))
	_say_on(v, ABOUT[_tab], 20)
	var here: String = p.gs.city["island"]
	var ids: Array = GameData.strongholds(_tab).duplicate()
	ids.sort_custom(func(x, y): return GameData.island_distance(here, x) < GameData.island_distance(here, y))
	var grid := _grid(v, "Forts", {"karakol": 3, "hisar": 2, "taht": 1}[_tab])
	for id in ids:
		_fort_tile(grid, id)
	if f().mine() == "":
		var no := _board(body, "NoAlliance", "")
		_say_on(no, "Hisarlar ittifakların işidir. Bir ittifaka katıl, sancağınızı birlikte dikin.", 21)
		no.add_child(p._btn("Alliance", "İttifaklara bak", true, func(): p.d.open_alliance()))
	else:
		_ours(body)

## When its next war begins, short enough for a tile.
func _evening(of: String) -> String:
	var e: Dictionary = f().evening(of, p.gs.now())
	if float(e["open"]) == INF:
		return "Sezon bitti"
	if float(e["open"]) <= p.gs.now():
		return "Savaş var!"
	var days := floori((float(e["open"]) - p.gs.now()) / 86400.0)
	return "%d hafta sonra" % floori(days / 7.0) if days >= 7 else f().when(float(e["open"]))

func _season_board(body: Control, leads: bool) -> VBoxContainer:
	var v := _board(body, "SeasonCard" if leads else "SeasonBoard", "%d. Sezon" % f().number())
	_strip(v)
	var line: HBoxContainer = p._line(v, 10)
	var left := _say_on(line, "", 20, CREAM, true, not leads)
	p._live(func(): left.text = "Bitmesine %s" % p.gs.format_span(int(f().season_end(p.gs.now()) - p.gs.now())))
	if leads:
		var b: Button = p._btn("Season", "Şan ve ödüller", true, func(): _go("sezon"), 50)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size.x = 190
		line.add_child(b)
	return v

## A stronghold: its picture, over it the sancak of its holder and how much of its walls stand.
func _fort_tile(to: Control, id: String) -> void:
	var of := GameData.island_kind(id)
	var ours: bool = f().ours(id)
	var high: float = {"karakol": 156.0, "hisar": 226.0, "taht": 330.0}[of]
	var b := _tile(to, "Fort_" + id, _figure(WorldMap.picture(id)), short_name(id), _who(id), high, ours, func(): _go(id), GOOD if ours else BAD if f().by(id) != "" else DIM, "", 0.0 if of == "karakol" else 34.0)
	if of != "karakol":
		var gift := _words_on(b, "Gift", Pasa.words(f().power(id)), 17, GILT, high - 40, 22)
		gift.add_theme_font_size_override("font_size", 16 if of == "hisar" else 19)
	var share: float = clampf(f().strength(id), 0.0, 1.0)
	b.draw.connect(func():   # the walls: a thin line along the foot
		var r := Rect2(10, b.size.y - 10, b.size.x - 20, 5)
		b.draw_rect(r, Color("0b1a2b"))
		b.draw_rect(Rect2(r.position, Vector2(r.size.x * share, 5)), Color("5fc27a") if share > 0.6 else Color("f0b83f") if share > 0.3 else Color("d8543a")))
	b.get_child(0).show_behind_parent = true
	if f().by(id) != "":
		var flag := _flag(id, Vector2(34, 46) if of == "karakol" else Vector2(48, 66))
		flag.still = true
		flag.position = Vector2(6, 5)
		flag.size = flag.custom_minimum_size
		b.add_child(flag)

func _ours(body: Control) -> void:
	var ids: Array = f().held(f().mine())
	var v := _board(body, "Ours", "İttifakınızın hisarları")
	if ids.is_empty():
		_say_on(v, "Henüz yok. Savaş akşamında ordunu gönder, akınını kendin yönet; en çok yıkan ittifak sancağını diker.", 20)
	else:
		var row := _grid(v, "Held", mini(3, maxi(2, ids.size())))
		for id in ids:
			var one: String = id
			_tile(row, "Held_" + id, _figure(WorldMap.picture(id)), short_name(id), "Sur %%%d" % ceili(f().strength(id) * 100.0), 140, true, func(): _go(one), GOOD)
		var keep: int = f().keep_of(f().mine())
		var have: int = p.gs.yurt.stock("akce")
		_say_on(v, "Pazartesi bakım parası %s akçe  ·  kasada %s" % [p.gs.format_amount(keep), p.gs.format_amount(have)], 19, GOOD if have >= keep else BAD, true)
	var goals := []
	for of in f().KINDS:
		if f().goal(of) != "":
			goals.append(short_name(f().goal(of)))
	if not goals.is_empty():
		_say_on(v, "Üyelerin hedefi: " + ", ".join(goals), 20, GILT, true)

func _who(id: String) -> String:
	return "Sizin" if f().ours(id) else f().owner_name(id) if f().by(id) != "" else "Leventlerin elinde"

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
			var face := Color("ffd873") if i + 1 == now_ else Color("2c6a52") if i + 1 < now_ else Color("223f5e")
			c.draw_style_box(UiTheme.box(face, GOLD if marks.has(i + 1) else Color("8a7347"), 2 if marks.has(i + 1) else 1, 6), r)
			var word := str(i + 1)
			var w: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
			c.draw_string(font, r.get_center() + Vector2(-w / 2.0, 7), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("2a1c0c") if i + 1 == now_ else CREAM)
			if marks.has(i + 1):
				var name_: String = marks[i + 1][1]
				w = font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
				c.draw_string(font, Vector2(clampf(r.get_center().x - w / 2.0, 0.0, c.size.x - w), 62), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GILT))

func _season(body: Control) -> void:
	p.d.title_label.text = "Sezon"
	_ribbon(body, "%d. hafta" % f().week(p.gs.now()), "Hisarlar", func(): _go(""))
	if f().unseen():
		_ended(body, f().past()[0])
		f().seen()
	_say_on(_season_board(body, false), "Sezonu Taht'ı tutan ittifak kazanır. Taht boş kalırsa en çok şanı olan kazanır.", 19)
	orders.card(body)
	_table(body)
	_prizes(body)
	_book(body)

## One line for an alliance: its place, sancak, name and glory.
func _place(to: Control, n: int, a: Dictionary, points: int, ours: bool, about := "") -> void:
	var plate := PanelContainer.new()
	var box := UiTheme.box(Color("2c5a49") if ours else Color("1f3a57"), Color("ffd873") if ours else Color("8a7347"), 2 if ours else 1, 6)
	box.set_content_margin_all(6)
	plate.add_theme_stylebox_override("panel", box)
	to.add_child(plate)
	var line: HBoxContainer = p._line(plate, 12)
	var num := UiTheme.label("%d" % n, 30, [Color("ffd873"), Color("d5dbe2"), Color("e0a070")][n - 1] if n <= 3 else DIM, UiTheme.title_font())
	num.custom_minimum_size.x = 34
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_child(num)
	var flag: Control = Hanging.make(Alliance.banner_of(a), Vector2(38, 52))
	flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(flag)
	var c: VBoxContainer = p._column(line, 0)
	_say_on(c, "[%s] %s" % [a["tag"], a["name"]], 21, GOOD if ours else CREAM, true, false)
	if about != "":
		_say_on(c, about, 18, DIM, false, false)
	var score := UiTheme.label("%s şan" % p.gs.format_amount(points), 21, GILT, UiTheme.bold_font())
	score.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(score)

func _table(body: Control) -> void:
	var v := _board(body, "Fame", "Şan tablosu")
	var all: Array = f().table()
	if all.is_empty():
		_say_on(v, "Henüz kimsenin şanı yok. İlk karakol alınınca yarış başlar.", 20)
	for i in mini(5, all.size()):
		_line_of(v, i + 1, all[i])
	var me: int = all.find(f().mine())
	if me >= 5:
		_line_of(v, me + 1, all[me])
	elif me < 0 and f().mine() != "" and not all.is_empty():
		_say_on(v, "İttifakınızın henüz şanı yok.", 20, BAD, true)
	var r: Dictionary = f().rules["season"]
	_say_on(v, "Nasıl kazanılır?", 20, GILT, true)
	var how := _grid(v, "How", 3)
	for of in ["karakol", "hisar", "taht"]:
		_tile(how, "How_" + of, _figure(WorldMap.picture(GameData.strongholds(of)[0])), "Alınca %d" % r["take"][of], "Her gece %d" % r["night"][of], 122, false, func(): pass).mouse_filter = Control.MOUSE_FILTER_IGNORE

func _line_of(to: Control, n: int, id: String) -> void:
	var held := []
	for of in ["taht", "hisar", "karakol"]:
		var many: int = f().held(id, of).size()
		if many > 0:
			held.append("Taht" if of == "taht" else "%d %s" % [many, "hisar" if of == "hisar" else "karakol"])
	_place(to, n, f().alliance(id), f().fame(id), id == f().mine(), " · ".join(held) if not held.is_empty() else "Elinde hisar yok")

func _prizes(body: Control) -> void:
	var r: Dictionary = f().rules["season"]
	var v := _board(body, "Prizes", "Kazananın ödülü")
	var pic := Control.new()
	pic.custom_minimum_size.y = 210
	pic.clip_contents = true
	v.add_child(pic)
	var show := _figure(load("res://assets/ui/etkinlik/%s.webp" % r["ornament"]))
	show.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	show.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.add_child(show)
	var title := _plate("Zafer Meydanı", 22)
	title.position = Vector2(10, 10)
	pic.add_child(title)
	_rim(pic)
	_say_on(v, "Her üyenin şehrine kurulur, hep kalır. Satılmaz.\nLider \"%s\" unvanını taşır." % r["title"], 20)
	if p.gs.owns_ornament(r["ornament"]):
		var worn: bool = p.gs.ornament() == r["ornament"]
		v.add_child(p._btn("WearPrize", "Süsü kaldır" if worn else "Şehre kur", not worn, func():
			p.gs.wear_ornament("" if worn else r["ornament"])
			Audio.play("place")
			p.d._rebuild(), 54))
	var grid := _grid(v, "Money", r["prizes"].size())
	for i in r["prizes"].size():
		_tile(grid, "Prize_%d" % (i + 1), _figure(UiTheme.resource_icon("akce")), "%d. ittifak" % (i + 1), GameState.format_amount(int(r["prizes"][i])), 124, false, func(): pass, GILT).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_say_on(v, "Sezon bitince bütün hisarlar boşalır, muhafızlar eve döner. Şehrine kimse dokunmaz.", 18, DIM)

## The season that has just ended, shown once.
func _ended(body: Control, one: Dictionary) -> void:
	var won: bool = int(one["place"]) == 1
	var c := _view(body, "taht", Alliance.banner_of(one["top"][0]))
	var says := _plate("%s: %s" % [f().rules["season"]["title"], one["lord"]], 24)
	says.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	says.offset_left = 14
	says.offset_right = -14
	says.offset_top = -56
	says.offset_bottom = -14
	c.add_child(says)
	_rim(c)
	var v := _board(body, "Ended", "%d. Sezon bitti" % int(one["no"]))
	if won:
		_say_on(v, "Denizler sizin! Zafer Meydanı şehrine kuruldu, ödül kasaya kondu.", 21, GOOD, true)
	elif int(one["place"]) > 0:
		_say_on(v, "İttifakınız %d. oldu." % int(one["place"]), 21, CREAM, true)
	for i in one["top"].size():
		var a: Dictionary = one["top"][i]
		_place(v, i + 1, a, int(a["fame"]), a["id"] == f().mine())
	Audio.play("reward" if won else "bell", -4.0)

func _book(body: Control) -> void:
	var past: Array = f().past()
	if past.is_empty():
		return
	var v := _board(body, "Book", "Serdarlar defteri")
	var grid := _grid(v, "Lords", 3)
	for one in past:
		var a: Dictionary = one["top"][0]
		_tile(grid, "Lord_%d" % int(one["no"]), _cloth(Alliance.banner_of(a), Vector2(60, 82)), one["lord"], "%d. Sezon · %s" % [int(one["no"]), a["tag"]], 154, false, func(): pass, GILT if one["taht"] else DIM).mouse_filter = Control.MOUSE_FILTER_IGNORE

# --- One ------------------------------------------------------------------------------------------------

func _fort(body: Control, id: String) -> void:
	var gs: Node = p.gs
	var of := GameData.island_kind(id)
	var h: Dictionary = f().hold(id)
	var ours: bool = f().ours(id)
	p.d.title_label.text = short_name(id)
	_ribbon(body, f().kind(id)["name"], "Hisarlar", func(): _go(""))
	var c := _view(body, id)
	if f().by(id) != "":
		var flag := _flag(id, Vector2(84, 116))
		flag.position = Vector2(14, 10)
		flag.size = Vector2(84, 116)
		c.add_child(flag)
	var who := _plate(_who(id), 23)
	who.add_theme_color_override("font_color", GOOD if ours else BAD if f().by(id) != "" else CREAM)
	who.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	who.offset_left = 14
	who.offset_right = -14
	who.offset_top = -52
	who.offset_bottom = -12
	c.add_child(who)
	_rim(c)
	var v := _board(body, "Walls", "")
	var wall := _gauge(v, clampf(f().strength(id), 0.0, 1.0), 1.0, "Surların gücü %%%d" % ceili(clampf(f().strength(id), 0.0, 1.0) * 100.0), Color("3f9a57"), 32)
	wall.name = "Strength"
	_say_on(v, Pasa.words(f().power(id)) + (" (bakımsız: yarısı)" if int(h["worn"]) > 0 else ""), 21, GILT, true)
	var when := _say_on(v, "", 20, CREAM, true)
	p._live(func(): when.text = f().evening_words(of) if float(f().hold(id)["safe"]) <= gs.now() else "Yeni alındı: %s kimse saldıramaz" % gs.format_span(int(float(f().hold(id)["safe"]) - gs.now())))
	_hits(v, h)
	if _job != "":
		_army(body, id)
		return
	for m in gs.missions.filter(func(x): return x["kind"] == "fort" and x["island"] == id):
		_under_way(body, m)
	if not ours:
		var act := _board(body, "Acts", "")
		var why: String = f().closed(id)
		var go: Button = p._btn("Attack", "Akına ordu gönder", true, func(): _go(id, "raid"), 66)
		go.disabled = why != ""
		act.add_child(go)
		if why != "":
			_say_on(act, why, 20, BAD, true)
		if f().goal(of) == id:
			_say_on(act, "Bu haftanın hedefi burası: üyeler savaş akşamı buraya gelecek.", 20, GILT, true)
		elif f().check_goal(id) == "":
			var goal: Button = p._btn("Goal", "Üyelere hedef göster", false, func(): _done(await f().set_goal(id), "Hedef gösterildi: %s" % short_name(id)), 58)
			Paper.paint(goal, Paper.NAVY)
			act.add_child(goal)
	else:
		_garrison(body, id, h)
		if of == "hisar":
			_strait(body, id, h)
	if of == "taht":
		_throne(body)

## What the Taht is worth, who may come for it, and our men who wait in a hisar near it.
func _throne(body: Control) -> void:
	var gs: Node = p.gs
	for id in f().camps() if not f().ours("taht") else []:
		var from: String = id
		var v := _board(body, "Camp_" + id, "%s: %d asker bekliyor" % [short_name(id), f().men(id)])
		var line: HBoxContainer = p._line(v, 12)
		var pic := _figure(WorldMap.picture(id))
		pic.custom_minimum_size = Vector2(120, 92)
		line.add_child(pic)
		_say_on(line, "Buradan Taht %s sürer.\nŞehrinden %s." % [gs.format_duration(f().march_seconds(id)), gs.format_duration(f().way_seconds("taht"))], 20, CREAM, false, false)
		var go: Button = p._btn("March_" + id, "Taht'a yürü", true, func(): _done(await f().march(from), "Askerlerin Taht yolunda"), 62)
		v.add_child(go)
		var no := _say_on(v, "", 19, BAD, true)
		p._live(func():
			no.text = f().check_march(from)
			no.visible = no.text != ""
			go.disabled = no.visible)
	var v := _board(body, "Throne", "Taht'ı alan ne kazanır?")
	var two := _grid(v, "Gains", 2)
	_tile(two, "Orders", _figure(preload("res://assets/ui/iznik_07/muhur.webp")), "Fermanlar", "6 rütbe, 3 ceza", 150, false, func(): _go("ferman"))
	_tile(two, "Season", _figure(UiTheme.icon("kupa")), "Sezon", "Taht kimdeyse onun", 150, false, func(): _go("sezon"))
	_say_on(v, "Lideri %s olur." % f().rules["season"]["title"], 20, GILT, true)
	var may: Array = GameData.strongholds("hisar").filter(func(id): return f().by(id) != "")
	_say_on(v, "Taht'a saldırabilenler" if not may.is_empty() else "Şu an kimse saldıramaz: önce bir Büyük Hisar gerekir.", 19, CREAM, true)
	if not may.is_empty():
		var grid := _grid(v, "May", 4)
		for id in may:
			_tile(grid, "May_" + id, _cloth(Alliance.banner_of(f().holder(id)), Vector2(46, 62)), f().holder(id).get("tag", "?"), short_name(id), 126, f().ours(id), func(): pass).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if f().camps().is_empty() and not f().ours("taht") and f().held(f().mine(), "hisar").size() > 0:
		_say_on(v, "Askerini önceden hisarınıza muhafız olarak yolla: Taht oradan çok yakın.", 19, GILT, true)

## The stronghold as it stands in the sea.
func _view(to: Control, id: String, flag := {}) -> Control:
	var c := _sea(to, 330)
	c.name = "View"
	var tex: Texture2D = WorldMap.picture(id)
	var a: Dictionary = f().holder(id)
	var look: Dictionary = flag if a.is_empty() or not flag.is_empty() else Alliance.banner_of(a)
	c.draw.connect(func():
		var high := c.size.y * 1.12
		var size := Vector2(high * tex.get_width() / tex.get_height(), high)
		c.draw_texture_rect(tex, Rect2(c.size / 2.0 - size / 2.0, size), false)
		if not look.is_empty():
			WorldMap.sancak(c, c.size / 2.0 + Vector2(0, -26), look["color"], preload("res://scripts/sancak.gd").arma(look["emblem"]), 1.35))
	return c

## Who broke how much of it, this evening or the last.
func _hits(to: Control, h: Dictionary) -> void:
	var hits: Dictionary = h["hits"] if not h["hits"].is_empty() else h["last"]
	if hits.is_empty():
		return
	var ids := hits.keys()
	ids.sort_custom(func(a, b): return int(hits[a]) > int(hits[b]))
	_say_on(to, "Bu akşam yıkanlar" if not h["hits"].is_empty() else "Son akşam yıkanlar", 19, DIM, true)
	var row := _row_of(to, "Hits")
	for id in ids.slice(0, 4):
		_tag(row, "%s  %d" % [f().alliance(id).get("tag", "?"), int(hits[id])], GOOD if id == f().mine() else CREAM)

func _under_way(body: Control, m: Dictionary) -> void:
	var gs: Node = p.gs
	var v := _board(body, "Army", "")
	var line: HBoxContainer = p._line(v, 12)
	line.add_child(p._pic(preload("res://assets/ui/vali/asker.webp"), 72))
	var l := _say_on(line, "", 21, CREAM, true, false)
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
	var v := _board(body, "Garrison", "Muhafızlar")
	var line: HBoxContainer = p._line(v, 12)
	line.add_child(p._pic(preload("res://assets/ui/vali/asker.webp"), 96))
	var c: VBoxContainer = p._column(line, 2)
	_say_on(c, "Senden %d asker  ·  üyelerden %d" % [f().men(id), int(h["mates"])], 21, CREAM, true, false)
	_say_on(c, "Surdaki her asker düşman akınının açtığı gediği küçültür.", 18, DIM, false, false)
	_say_on(c, "Haftalık bakım %s akçe, kasadan" % gs.format_amount(f().keep(id, f().held(f().mine()).size())), 18, GILT, false, false)
	var ways: HBoxContainer = p._line(v, 10)
	ways.add_child(p._btn("Guard", "Muhafız gönder", true, func(): _go(id, "guard"), 58))
	if f().men(id) > 0:
		var back: Button = p._btn("Recall", "Geri çağır", false, func():
			await f().recall(id)
			_done("", "Muhafızların eve dönüyor"), 58)
		Paper.paint(back, Paper.NAVY)
		ways.add_child(back)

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

## Orders for our strait: the toll as a dial, and every other alliance with how it may pass.
func _strait(body: Control, id: String, h: Dictionary) -> void:
	var gs: Node = p.gs
	var leads: bool = f().check_orders(id) == ""
	var most := int(f().rules["toll"]["most"])
	if _toll < 0:
		_toll = int(h["toll"])
	var v := _board(body, "Strait", "Boğaz vergisi")
	var line: HBoxContainer = p._line(v, 10)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var less := _round(line, "Less", "−", func(): _toll = maxi(0, _toll - 1))
	var dial := Control.new()
	dial.name = "Dial"
	dial.custom_minimum_size = Vector2(190, 112)
	line.add_child(dial)
	var more := _round(line, "More", "+", func(): _toll = mini(most, _toll + 1))
	less.disabled = not leads
	more.disabled = not leads
	dial.draw.connect(func():
		var at := Vector2(dial.size.x / 2.0, 94)
		dial.draw_arc(at, 78, PI, TAU, 40, Color("0b1a2b"), 20.0, true)
		if _toll > 0:
			dial.draw_arc(at, 78, PI, PI + PI * _toll / float(most), 40, Color("f0b83f") if _toll <= most / 2.0 else Color("d8743a"), 14.0, true)
		var font := UiTheme.title_font()
		var word := "%%%d" % _toll
		dial.draw_string(font, at + Vector2(-60, -8), word, HORIZONTAL_ALIGNMENT_CENTER, 120, 42, CREAM)
		dial.draw_string(UiTheme.bold_font(), at + Vector2(-80, 14), "geçen yükün", HORIZONTAL_ALIGNMENT_CENTER, 160, 18, DIM))
	if leads:
		var set_: Button = p._btn("SetToll", "Emri ver", true, func(): _done(await f().order(id, _toll, h["friends"], h["shut"]), "Vergi %%%d oldu" % _toll), 56)
		v.add_child(set_)
		p._live(func():
			set_.disabled = _toll == int(f().hold(id)["toll"])
			dial.queue_redraw())
	_say_on(v, "Fazla vergi gemileri başka yola kaçırır.", 18, DIM)
	var there: Dictionary = {}
	for res in h["chest"]:
		if int(h["chest"][res]) > 0:
			there[res] = h["chest"][res]
	_say_on(v, "Boğazın sandığı" if not there.is_empty() else "Boğazın sandığı boş", 20, GILT, true)
	if not there.is_empty():
		_goods(v, there)
	_say_on(v, "Her gece yarısı ittifak kasasına gider. Hisar düşerse sandık alana kalır.", 18, DIM)
	var pass_ := _board(body, "Passes", "Kim nasıl geçer?")
	if leads:
		_say_on(pass_, "Değiştirmek için sancağa dokun.", 18, DIM)
	var grid := _grid(pass_, "Grid", 3)
	for a in _others():
		var who: String = a["id"]
		var state: int = 1 if who in h["friends"] else 2 if who in h["shut"] else 0
		var b := _tile(grid, "Pass_" + who, _cloth(Alliance.banner_of(a), Vector2(60, 82)), a["name"], "", 178, state == 1, func():
			var friends: Array = h["friends"].filter(func(x): return x != who)
			var shut: Array = h["shut"].filter(func(x): return x != who)
			if state == 0:
				friends.append(who)
			elif state == 1:
				shut.append(who)
			_done(await f().order(id, int(h["toll"]), friends, shut), "Emir verildi"), DIM, "", 40.0)
		b.disabled = not leads
		_key(b, ["Vergili", "Vergisiz dost", "Geçemez"][state], [Paper.NAVY, Color("2f8f4e"), Paper.RED][state])

## A round brass button with a sign on it.
func _round(to: Control, node_name: String, word: String, does: Callable) -> Button:
	var b := _face(to, node_name, Vector2(66, 66), does)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.draw.connect(func():
		var at := b.size / 2.0
		b.draw_circle(at + Vector2(0, 3), 31, Color(0, 0, 0, 0.4), true, -1, true)
		b.draw_circle(at, 31, Color("8a5a1c"), true, -1, true)
		b.draw_circle(at, 29, Color("e8bd5e"), true, -1, true)
		b.draw_circle(at, 25, Color("24486b") if not b.disabled else Color("4a5563"), true, -1, true)
		b.draw_line(at - Vector2(11, 0), at + Vector2(11, 0), CREAM, 5, true)
		if word == "+":
			b.draw_line(at - Vector2(0, 11), at + Vector2(0, 11), CREAM, 5, true))
	return b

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
