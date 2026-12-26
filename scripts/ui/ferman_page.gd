extends RefCounted
## The orders of Cihan Serdarı: a board of six honours and three blows, and the page of one of them,
## where the Serdar chooses who gets it. Rules: core/ferman.gd. Opened from hisar_page.gd as "ferman"
## and "ferman:<order>".

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Pasa := preload("res://scripts/ui/pasa_page.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const MANY := 25

var p: RefCounted      # tall_pages.gd
var home: RefCounted   # hisar_page.gd
var _side := "ours"
var _search := ""
var _asked := false

func _init(pages: RefCounted, forts: RefCounted) -> void:
	p = pages
	home = forts

func f() -> RefCounted:
	return p.gs.fermans

func fill(body: Control, id: String) -> void:
	if id == "":
		_board(body)
	else:
		_order(body, id)

## The card on the pages of the strongholds: who is Serdar, and what lies on the player.
func card(body: Control) -> void:
	var who: Dictionary = f().serdar()
	if who.is_empty():
		return
	var mine: Array = f().on(f().me())
	var v: VBoxContainer = home._board(body, "Serdar", "")
	var line: HBoxContainer = p._line(v, 12)
	var flag: Control = Hanging.make(Alliance.banner_of(who["alliance"]), Vector2(50, 68))
	flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(flag)
	var c: VBoxContainer = p._column(line, 0)
	home._say_on(c, home.f().rules["season"]["title"], 19, home.GILT, true, false)
	home._say_on(c, who["name"], 25, home.CREAM, true, false)
	var go: Button = p._btn("Orders", "Fermanlar", true, func(): home._go("ferman"), 58)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.custom_minimum_size.x = 160
	line.add_child(go)
	for id in mine:
		_mine(v, id)

func _good(id: String) -> bool:
	return f().def(id)["kind"] == "honour"

func _mine(to: Control, id: String) -> void:
	var line: HBoxContainer = p._line(to, 10)
	line.add_child(medal(id, 54, true))
	var words: Label = home._say_on(line, "", 20, home.GOOD if _good(id) else home.BAD, true, false)
	p._live(func():
		var g: Dictionary = f().given(id)
		words.text = "" if g.is_empty() else "%s: %s · %s kaldı" % [f().def(id)["name"], Pasa.words(f().def(id)["effects"]), p.gs.format_span(int(float(g["until"]) - p.gs.now()))])

## A round seal: gold for an honour, dark red for a blow; pale while nobody carries it.
func medal(id: String, side: int, full: bool) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(side, side)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var tex: Texture2D = UiTheme.icon(f().def(id)["icon"])
	var rim := Color("c8932f") if _good(id) else Color("8e2a1c")
	var face := Color("1f4a3a") if _good(id) else Color("4a1712")
	c.draw.connect(func():
		var m := c.size / 2.0
		var r := minf(m.x, m.y)
		c.draw_circle(m + Vector2(0, r * 0.05), r, Color(0.2, 0.12, 0.05, 0.28), true, -1.0, true)
		c.draw_circle(m, r * 0.97, rim.darkened(0.35), true, -1.0, true)
		c.draw_circle(m, r * 0.92, rim if full else rim.lerp(Paper.CARD_EDGE, 0.55), true, -1.0, true)
		c.draw_circle(m, r * 0.77, rim.darkened(0.3), true, -1.0, true)
		c.draw_circle(m, r * 0.73, face if full else face.lerp(Color("8d8168"), 0.6), true, -1.0, true)
		for i in 16:
			c.draw_circle(m + Vector2.from_angle(TAU * i / 16.0) * r * 0.845, r * 0.035, rim.lightened(0.45), true, -1.0, true)
		var s := Vector2.ONE * r * 1.02
		c.draw_texture_rect(tex, Rect2(m - s / 2.0, s), false, Color(1, 1, 1, 1.0 if full else 0.8)))
	return c

func _board(body: Control) -> void:
	p.d.title_label.text = "Fermanlar"
	var who: Dictionary = f().serdar()
	var v: VBoxContainer = p._card(body, "Serdar", f().can(), 6)
	if who.is_empty():
		p._head(v, "Taht boş", 27)
		v.add_child(p._text("Taht Adası'nı alan ittifakın lideri Cihan Serdarı olur. Altı kişiye güç verir, üç rakibi zayıflatır.", 21, Paper.INK))
	else:
		var line: HBoxContainer = p._line(v, 14)
		line.add_child(Hanging.make(Alliance.banner_of(who["alliance"]), Vector2(62, 84)))
		var c: VBoxContainer = p._column(line, 2)
		c.add_child(p._text("%s · [%s]" % [home.f().rules["season"]["title"], who["alliance"]["tag"]], 20, Paper.MUTED, true))
		p._head(c, who["name"], 28)
		c.add_child(p._text("Söz senin: altı rütbe, üç ceza. Bir ferman seç." if f().can() else "Altı kişiye güç verir, üç rakibi zayıflatır. Taht el değiştirirse bütün fermanları düşer.", 20, Paper.INK))
	for kind in ["honour", "blow"]:
		p._section(body, "Rütbeler" if kind == "honour" else "Cezalar")
		var grid := GridContainer.new()
		grid.name = "Grid_" + kind
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		p._add(body, grid)
		for id in f().ids(kind):
			grid.add_child(_tile(id))
	p._add(body, p._text("Rütbe %d gün, ceza %d gün sürer. Cezalı kişiye sonraki %d gün dokunulmaz. Himayedeki yeni oyuncuya ceza verilmez." % [f().rules["honour_days"], f().rules["blow_days"], f().rules["spared_days"]], 18, Paper.MUTED))
	p._add(body, p._btn("Back", "Hisarlara dön", false, func(): home._go(""), 56))

func _tile(id: String) -> Button:
	var g: Dictionary = f().given(id)
	var b := Button.new()
	b.name = "Order_" + id
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 204)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Paper.card(state == "pressed" or g.get("to", "") == f().me()))
	b.pressed.connect(func(): home._go("ferman:" + id))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 10
	v.offset_bottom = -10
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(medal(id, 104, not g.is_empty()))
	_fit(v, f().def(id)["name"], 21, Paper.HEAD)
	_fit(v, Pasa.words(f().def(id)["effects"]), 18, Paper.GREEN if _good(id) else Paper.RED)
	_fit(v, g["name"] if not g.is_empty() else "Boş", 19, Paper.INK if not g.is_empty() else Paper.MUTED)
	p.d._squish(b)
	return b

func _fit(to: Control, text: String, size: int, color: Color) -> void:
	var font := UiTheme.bold_font()
	while size > 14 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > 172.0:
		size -= 1
	var l := UiTheme.label(text, size, color, font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	to.add_child(l)

func _order(body: Control, id: String) -> void:
	var def: Dictionary = f().def(id)
	var g: Dictionary = f().given(id)
	p.d.title_label.text = def["name"]
	var v: VBoxContainer = p._card(body, "Order", true, 8)
	var line: HBoxContainer = p._line(v, 16)
	line.add_child(medal(id, 120, not g.is_empty()))
	var c: VBoxContainer = p._column(line, 3)
	p._head(c, def["name"], 28)
	c.add_child(p._text(Pasa.words(def["effects"]), 22, Paper.GREEN if _good(id) else Paper.RED, true))
	var now_: Label = p._text("", 20, Paper.INK, true)
	c.add_child(now_)
	p._live(func():
		var x: Dictionary = f().given(id)
		now_.text = "Kimsede değil" if x.is_empty() else "%s%s · %s kaldı" % ["[%s] " % x["tag"] if x["tag"] != "" else "", x["name"], p.gs.format_span(int(float(x["until"]) - p.gs.now()))])
	if f().can():
		if not Alliance.remote():
			c.add_child(p._text("Başka ittifaktan birine verirsen ittifakı hisarlarınıza dokunmaz." if _good(id) else "Ceza yiyen ittifak zayıflar ama kin tutar, hisarlarınızı hedef alır.", 18, Paper.MUTED))
		if not g.is_empty():
			v.add_child(p._btn("Take", "Rütbeyi geri al" if _good(id) else "Affet", false, func(): _done(await f().take(id), "Ferman geri alındı.", ""), 56))
		if f().rest(id) > 0:
			var wait: Label = p._text("", 20, Paper.RED, true)
			v.add_child(wait)
			p._live(func(): wait.text = "" if f().rest(id) == 0 else "Bu fermanı %s sonra yeniden verebilirsin." % p.gs.format_duration(f().rest(id)))
		else:
			_choose(body, id)
	p._add(body, p._btn("Back", "Bütün fermanlar", false, func(): home._go("ferman"), 56))

func _choose(body: Control, id: String) -> void:
	var good := _good(id)
	if Alliance.remote() and not _asked:
		_asked = true
		_look.call_deferred()
	if good:
		p._tabs(body, [["ours", "İttifakım"], ["others", "Başkaları"]], _side, func(tab: String):
			_side = tab
			p.d._rebuild())
	else:
		p._section(body, "Kime ceza kesilsin?")
	var row: HBoxContainer = p._line(body, 8)
	var edit := LineEdit.new()
	edit.name = "Search"
	edit.text = _search
	edit.placeholder_text = "Ada göre ara"
	edit.max_length = 24
	edit.custom_minimum_size = Vector2(0, 54)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 21)
	row.add_child(edit)
	var find: Button = p._btn("Find", "Ara", false, func():
		_search = edit.text.strip_edges()
		_look(), 54)
	find.size_flags_horizontal = Control.SIZE_SHRINK_END
	find.custom_minimum_size.x = 120
	row.add_child(find)
	edit.text_submitted.connect(func(_t): find.pressed.emit())
	var q := _search.to_lower()
	var ours := good and _side == "ours"
	var some: Array = f().people().filter(func(x): return x["ours"] == ours and (q == "" or String(x["name"]).to_lower().contains(q)))
	if some.is_empty():
		p._add(body, p._text("Kimse bulunamadı.", 20, Paper.MUTED, true))
	for i in mini(MANY, some.size()):
		_person(body, id, some[i], good)
	if some.size() > MANY:
		p._add(body, p._text("%d kişi daha var, adını yazıp ara." % (some.size() - MANY), 19, Paper.MUTED))

func _person(body: Control, id: String, who: Dictionary, good: bool) -> void:
	var v: VBoxContainer = p._card(body, "Person_%s" % String(who["id"]).validate_node_name(), false, 0)
	var line: HBoxContainer = p._line(v, 12)
	var c: VBoxContainer = p._column(line, 0)
	c.add_child(p._text("%s%s" % ["[%s] " % who["tag"] if who["tag"] != "" else "", who["name"]], 22, Paper.INK, true))
	var why: String = f().check(id, who)
	var has: Array = f().on(who["id"])
	var about: String = why if why != "" else ", ".join(has.map(func(x): return f().def(x)["name"])) if not has.is_empty() else "Divanhane %d" % who["level"] if int(who["level"]) > 0 else ""
	if about != "":
		c.add_child(p._text(about, 18, Paper.RED if why != "" else Paper.MUTED))
	var go: Button = p._btn("Give", "Ver" if good else "Ceza kes", good, func():
		_done(await f().give(id, who), ("%s artık %s" if good else "%s için ferman çıktı: %s") % [who["name"], f().def(id)["name"]], "ferman"), 54)
	if not good:
		Paper.paint(go, Paper.RED)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.custom_minimum_size.x = 138
	go.disabled = why != ""
	line.add_child(go)

func _look() -> void:
	await f().look_for(_search)
	p.d._rebuild()

func _done(why: String, good: String, then: String) -> void:
	if why == "" and then != "":
		home.fresh(then)
	home._done(why, good)
