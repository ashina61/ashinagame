extends RefCounted
## How the İttifak page looks: tabs with pictures, the crest, the week's goals with
## the chest at the end of the road, the podium, members and posts. What a press does
## stands in alliance_page.gd (a), the rules in scripts/net/alliance.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const Bars := preload("res://scripts/ui/bars.gd")
const LIGHT := Color("fff6e2")
const MEDALS := [Color("d9a01f"), Color("8f9aa8"), Color("b0713a")]
const CHEST := preload("res://assets/ui/iznik_07/sandik.webp")
const PEOPLE := preload("res://assets/ui/population.webp")

var a: RefCounted   # the İttifak page
var d: Control
var _rules_open := false
var _post := ""     # the post whose duties are shown
var _member := ""   # the member whose other buttons are shown

func _init(page: RefCounted) -> void:
	a = page
	d = page.d

func p() -> RefCounted:
	return d._upright

# --- Parts --------------------------------------------------------------------------

## A button as wide as its words, or sharing the line when `share` is on.
func press(node_name: String, text: String, main: bool, does: Callable, high := 54, share := false) -> Button:
	var b: Button = p()._btn(node_name, text, main, does, high)
	if not share:
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.clip_text = false
		b.custom_minimum_size.x = 92.0
	return b

## White letters with a dark rim, for words on a coloured ground.
func _bright(text: String, size: int, bold := true) -> Label:
	var l := UiTheme.label(text, size, LIGHT, UiTheme.bold_font() if bold else null)
	UiTheme.outline(l, 5, Color(0.1, 0.07, 0.04, 0.75))
	l.set_meta("rim", true)
	return l

func _middle(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

## Ink on paper needs no rim; words on a coloured ground keep theirs.
static func settle(body: Node) -> void:
	for l in body.find_children("*", "Label", true, false):
		if not l.has_meta("rim"):
			l.add_theme_constant_override("outline_size", 0)

## A bar with its numbers written on it.
func _meter(to: Control, have: int, need: int, words: String, face: Color, high := 28) -> ProgressBar:
	var bar: ProgressBar = p()._bar(to, high)
	bar.name = "Progress"
	bar.max_value = maxi(1, need)
	bar.value = have
	bar.add_theme_stylebox_override("background", UiTheme.box(Color("b9a57c"), Color("a08a5e"), 1, 10))
	bar.add_theme_stylebox_override("fill", UiTheme.box(face, face.lightened(0.2), 0, 10))
	var l := _middle(_bright(words, 18))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return bar

## A line of the page that is switched on and off.
func toggle(node_name: String, text: String, on: bool, does: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("on", on)
	b.custom_minimum_size.y = 60
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Paper.card(state == "pressed"))
	b.draw.connect(func():
		var lit: bool = b.get_meta("on")
		var font := UiTheme.bold_font()
		b.draw_string(font, Vector2(16, b.size.y * 0.5 + 7), text, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 110, 21, Paper.INK)
		var box := Rect2(b.size.x - 82, b.size.y * 0.5 - 17, 66, 34)
		b.draw_style_box(UiTheme.box(Paper.GREEN if lit else Color("b7a684"), Color("7d6a48"), 1, 17), box)
		b.draw_circle(Vector2(box.end.x - 17 if lit else box.position.x + 17, box.get_center().y), 13, Color("fffaf0"), true, -1, true))
	b.pressed.connect(does)
	return b

# --- Tabs -----------------------------------------------------------------------------

## [[id, caption, picture, badge], ...] on one line.
func tabs(body: Control, list: Array, now: String, pick: Callable) -> void:
	var row := HBoxContainer.new()
	row.name = "AllianceTabs"
	row.add_theme_constant_override("separation", 5)
	p()._add(body, row)
	for t in list:
		var on: bool = t[0] == now
		var b := Button.new()
		b.name = "Tab_" + t[0]
		b.set_meta("plain", true)
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 88)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, Paper.tab(on or state == "pressed"))
		row.add_child(b)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_top = 7
		v.offset_bottom = -6
		v.add_theme_constant_override("separation", 0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var pic: TextureRect = p()._pic(t[2], 44)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(pic)
		var l := _middle(UiTheme.label(t[1], 17, LIGHT if on else Paper.INK, UiTheme.bold_font()))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(l)
		if t[3] != "":
			var dot := _middle(_bright(t[3], 16))
			var red := UiTheme.box(Paper.RED, Color("fff3df"), 2, 13)
			red.content_margin_left = 7
			red.content_margin_right = 7
			dot.add_theme_stylebox_override("normal", red)
			dot.custom_minimum_size = Vector2(26, 26)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(dot)
			dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
			dot.position += Vector2(-3, 3)
		var id: String = t[0]
		b.pressed.connect(func(): pick.call(id))
		d._squish(b)

# --- Genel ------------------------------------------------------------------------------

## The alliance's own colours: sancak, name, leader and how full it is.
func crest(body: Control, m: Dictionary) -> void:
	var look: Dictionary = a.al().banner_of(m)
	var cloth: Color = look["color"]
	var plate := PanelContainer.new()
	plate.name = "Crest"
	var face := UiTheme.box(cloth.lerp(Paper.NAVY, 0.55).darkened(0.12), Paper.GOLD, 3, 18)
	face.set_content_margin_all(14)
	plate.add_theme_stylebox_override("panel", face)
	p()._add(body, plate)
	var h: HBoxContainer = p()._line(plate, 16)
	h.add_child(a._shield(m, 116))
	var v: VBoxContainer = p()._column(h, 4)
	var title := _bright(String(m["name"]), 30)
	title.add_theme_font_override("font", UiTheme.title_font())
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	var lead := ""
	for x in m["members"]:
		if x["rank"] == "lider":
			lead = x["name"]
	if lead != "":
		v.add_child(_bright("Lider: %s" % lead, 20))
	var mine: String = a.al().title_of(m) if m["rank"] != "" else ("Kapı açık, hemen katıl" if m["open"] else "Başvuruyla üye alır")
	var chip := UiTheme.label(mine if m["rank"] == "" else "Sen: %s" % mine, 18, Paper.INK, UiTheme.bold_font())
	var gold := UiTheme.box(Color("f0c869"), Color("8a5a1a"), 1, 12)
	gold.content_margin_left = 10
	gold.content_margin_right = 10
	gold.content_margin_bottom = 2
	chip.add_theme_stylebox_override("normal", gold)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(chip)
	var count := int(m.get("count", m["members"].size()))
	var most := int(m.get("capacity", a.al().CAP))
	_meter(v, count, most, "%d / %d üye" % [count, most], Paper.GREEN, 26)
	var place := 1
	for x in a.al().listing():
		if int(x["score"]) > int(m["score"]):
			place += 1
	p()._stats(body, "Numbers", [
		[UiTheme.icon("kupa"), "Sıralama", func(): return "%d." % place],
		[UiTheme.icon("artis"), "Puan", func(): return GameState.format_amount(int(m["score"]))],
		[UiTheme.icon("kilit"), "Kapı", func(): return "Açık" if m["open"] else "Onaylı"]], 3)

func overview(body: Control, m: Dictionary, touring: bool) -> void:
	crest(body, m)
	var week: Dictionary = a.al().tasks(m if touring else {})
	if not week.is_empty():
		var done := 0
		var ready := 0
		for row in week["list"]:
			done += 1 if row["state"] in ["ready", "claimed"] else 0
			ready += 1 if row["state"] == "ready" else 0
		var h: HBoxContainer = p()._line(p()._card(body, "TaskTeaser", ready > 0), 14)
		h.add_child(p()._pic(CHEST, 72))
		var v: VBoxContainer = p()._column(h, 5)
		p()._head(v, "Haftanın görevleri", 24)
		_meter(v, done, week["list"].size(), "%d / %d tamam" % [done, week["list"].size()], Paper.GREEN, 26)
		h.add_child(press("GoTasks", "Ödül var" if ready > 0 else "Git", true, func(): a.show_tab("gorev"), 60))
	if not touring and m["rank"] != "":
		_home(body)
	# News of the leader.
	var news: HBoxContainer = p()._line(p()._card(body, "Announcement"), 14)
	news.add_child(p()._pic(preload("res://assets/ui/iznik_07/guvercin.webp"), 66))
	var says: VBoxContainer = p()._column(news, 2)
	p()._head(says, "Duyuru", 24)
	says.add_child(p()._text(m["announcement"] if m["announcement"] != "" else "Henüz duyuru yok.", 21, Paper.INK if m["announcement"] != "" else Paper.MUTED))
	if not touring and m["rank"] != "" and a.al().can("announce"):
		news.add_child(press("WriteNews", "Yaz", false, func(): a.show_tab("yonet"), 54))
	if m["about"] != "":
		var about: VBoxContainer = p()._card(body, "About")
		about.add_child(p()._text("“%s”" % m["about"], 21, Paper.MUTED))
	# Room for more people.
	if not touring:
		var remote: bool = a.al().remote()
		var free := int(m.get("available", 0)) if remote else maxi(0, a.al().diplomacy_points() - 1 - int(m.get("pledged", 0)))
		var full: bool = int(m.get("capacity", a.al().CAP)) >= a.al().CAP
		var h: HBoxContainer = p()._line(p()._card(body, "Room"), 14)
		h.add_child(p()._pic(UiTheme.icon("anlasma"), 58))
		var v: VBoxContainer = p()._column(h, 0)
		p()._head(v, "Üye yeri aç", 24)
		v.add_child(p()._text("Bütün yerler açık" if full else "1 diplomasi puanı = 1 yer  ·  %d puanın var" % free, 19, Paper.MUTED))
		var pledge: Button = a._action("Pledge", "Yer aç", func(): return await a.al().contribute(), "Diplomasi puanı aktarıldı.", true)
		pledge.disabled = free == 0 or full
		h.add_child(pledge)
	# The last lines of the talk.
	var recent: Array = m["chat"].filter(func(c): return c["kind"] != "notice")
	recent = recent.slice(maxi(0, recent.size() - 2))
	var talk: VBoxContainer = p()._card(body, "Talk")
	var top: HBoxContainer = p()._line(talk, 12)
	top.add_child(p()._pic(UiTheme.icon("mektup"), 44))
	p()._head(top, "Sohbet", 24)
	top.add_child(press("GoChat", "Yaz", false, func(): a.show_tab("sohbet"), 54))
	if recent.is_empty():
		talk.add_child(p()._text("Henüz kimse yazmadı. İlk selamı sen ver!", 20, Paper.MUTED))
	for c in recent:
		talk.add_child(a._chat_line(c))
	sample_note(body)

## The alliance's own island and its purse.
func _home(body: Control) -> void:
	var y: RefCounted = GameState.yurt
	var h: Dictionary = y.ours()
	var home: String = h["island"]
	var free: bool = home != "" and h["now"].is_empty() and y.keeper() and y.rules["works"].any(func(w): return y.check_begin(w["id"]) == "")
	var v: VBoxContainer = p()._card(body, "Yurt", free, 8)
	var line: HBoxContainer = p()._line(v, 14)
	line.add_child(p()._pic(p().yurt.layer("avlu", y.stage(h)), 104))
	var c: VBoxContainer = p()._column(line, 2)
	p()._head(c, "İttifak yurdu", 24)
	if home == "":
		c.add_child(p()._text("%d üye aynı adada yaşayınca orası yurdunuz olur" % int(y.rules["need"]), 19, Paper.MUTED))
	else:
		c.add_child(p()._text(GameData.island_brief(home)["name"], 20, Paper.INK, true))
		c.add_child(p()._text("%s yükseliyor" % y.work(h["now"]["id"])["name"] if not h["now"].is_empty() else "Yeni bir yapı kurulabilir" if free else p().yurt.STAGES[y.stage(h) - 1], 19, Paper.GREEN if free else Paper.MUTED, free))
	line.add_child(press("GoYurt", "Aç", home != "", func(): d.open_yurt(), 60))
	var purse: HBoxContainer = p()._line(v, 8)
	for res in ["akce", "kereste", "mermer"]:
		purse.add_child(p()._pic(UiTheme.resource_icon(res), 32))
		var n := UiTheme.label(GameState.format_amount(y.stock(res)), 19, Paper.INK, UiTheme.bold_font())
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		purse.add_child(n)
	purse.add_child(press("GoPurse", "Kasa", false, func(): d.open_yurt("kasa"), 48))
	_strongholds(body)

## The strongholds we hold, and the next evening of war.
func _strongholds(body: Control) -> void:
	var f: RefCounted = GameState.forts
	var ids: Array = f.held(f.mine())
	var soon: String = "karakol"
	for of in f.KINDS:
		if float(f.evening(of, GameState.now())["open"]) < float(f.evening(soon, GameState.now())["open"]):
			soon = of
	var on: bool = f.fighting(soon)
	var line: HBoxContainer = p()._line(p()._card(body, "Forts", on, 8), 14)
	line.add_child(p()._pic(WorldMap.picture(ids[0] if not ids.is_empty() else "hisar_1"), 104))
	var c: VBoxContainer = p()._column(line, 2)
	p()._head(c, "Hisarlar", 24)
	c.add_child(p()._text(", ".join(ids.map(func(id): return GameData.island_brief(id)["name"])) if not ids.is_empty() else "Henüz hisarınız yok", 20, Paper.INK if not ids.is_empty() else Paper.MUTED, not ids.is_empty()))
	c.add_child(p()._text("%s: %s" % [f.rules["kinds"][soon]["name"], f.evening_words(soon)], 19, Paper.RED if on else Paper.MUTED, on))
	line.add_child(press("GoForts", "Aç", true, func(): d.open_forts(), 60))

## Told once, on the pages where it matters: the other people are not real yet.
func sample_note(body: Control) -> void:
	if not a.al().remote():
		var l: Label = p()._text("Buradaki üyeler şimdilik bilgisayar. Gerçek oyuncular sunucu açılınca gelir.", 18, Paper.MUTED)
		p()._add(body, _middle(l))

# --- Görevler -----------------------------------------------------------------------------

func tasks(body: Control, m: Dictionary, touring: bool) -> void:
	var t: Dictionary = a.al().tasks(m if touring else {})
	if t.is_empty():
		return
	_road(body, t)
	for row in t["list"]:
		_task(body, row)
	_board(body, t["board"])

## Three goals on a road that ends at the week's chest.
func _road(body: Control, t: Dictionary) -> void:
	var bonus: Dictionary = t["bonus"]
	var v: VBoxContainer = p()._card(body, "Task_bonus", bonus["state"] == "ready", 8)
	var h: HBoxContainer = p()._line(v, 10)
	p()._head(h, "Haftanın görevleri", 26)
	var time := UiTheme.label(a._short_left(int(t["left"])), 19, Paper.INK, UiTheme.bold_font())
	h.add_child(p()._pic(UiTheme.icon("sure"), 32))
	h.add_child(time)
	h.add_child(press("Rules", "?", false, func():
		_rules_open = not _rules_open
		d._rebuild(), 48))
	h.get_child(-1).custom_minimum_size.x = 52
	if _rules_open:
		v.add_child(p()._text("Hedefi bütün üyeler birlikte doldurur; ödülü, kendi payını da dolduran herkes ayrı alır. Üç ödülü de alan haftanın sandığını açar. Sıralamada 1 puan, bir üyenin payının onda biridir. Görevler her pazartesi yenilenir.", 19, Paper.MUTED))
	var road := ReferenceRect.new()
	road.name = "Road"
	road.border_color = Color(0, 0, 0, 0)
	road.custom_minimum_size = Vector2(0, 104)
	road.mouse_filter = Control.MOUSE_FILTER_IGNORE
	road.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	v.add_child(road)
	var list: Array = t["list"]
	var pics := list.map(func(x): return a._task_icon(String(x["icon"])))
	var tick := UiTheme.icon("onay")
	road.draw.connect(func():
		var y := road.size.y * 0.5
		var from := 42.0
		var to := road.size.x - 58.0
		var step := (to - from) / float(list.size())
		var taken := 0
		for x in list:
			taken += 1 if x["state"] == "claimed" else 0
		road.draw_line(Vector2(from, y), Vector2(to, y), Color("a08a5e"), 14.0, true)
		road.draw_line(Vector2(from, y), Vector2(to, y), Color("d8c598"), 9.0, true)
		if taken > 0:
			road.draw_line(Vector2(from, y), Vector2(from + step * taken, y), Paper.GREEN, 9.0, true)
		# Taken goals come first, so that the road fills from its beginning.
		var order := range(list.size())
		order.sort_custom(func(i, j): return (0 if list[i]["state"] == "claimed" else 1) * 10 + i < (0 if list[j]["state"] == "claimed" else 1) * 10 + j)
		for n in order.size():
			var x: Dictionary = list[order[n]]
			var at := Vector2(from + step * n, y)
			var ring: Color = Paper.GREEN if x["state"] == "claimed" else (Paper.GOLD if x["state"] == "ready" else Color("a08a5e"))
			road.draw_circle(at + Vector2(0, 3), 39, Color(0.3, 0.2, 0.05, 0.22), true, -1, true)
			road.draw_circle(at, 39, ring, true, -1, true)
			road.draw_circle(at, 33, Color("fff6dd"), true, -1, true)
			road.draw_texture_rect(pics[order[n]], Rect2(at - Vector2(23, 23), Vector2(46, 46)), false)
			if x["state"] == "claimed":
				road.draw_texture_rect(tick, Rect2(at + Vector2(8, 8), Vector2(34, 34)), false)
		road.draw_texture_rect(CHEST, Rect2(Vector2(to - 50, y - 52), Vector2(104, 104)), false, Color(1, 1, 1, 0.55) if bonus["state"] == "claimed" else Color.WHITE))
	var gift: HBoxContainer = p()._line(v, 12)
	var words: HFlowContainer = p()._flow(gift, 12)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(UiTheme.label("Sandık", 21, Paper.HEAD, UiTheme.title_font()))
	words.add_child(UiTheme.cost_row(bonus["reward"], 21, -1, false, true))
	match String(bonus["state"]):
		"ready": gift.add_child(press("Claim", "Sandığı aç", true, func(): _take(func(): return await a.al().claim_bonus(), "Haftanın sandığı açıldı!"), 60))
		"claimed": gift.add_child(UiTheme.label("Açıldı", 21, Paper.GREEN, UiTheme.bold_font()))

func _take(call: Callable, good: String) -> void:
	var err: String = await call.call()
	if err == "":
		d.get_node("/root/Audio").play("reward")
	d.notice.emit(err if err != "" else good, err != "")
	d._rebuild()

func _task(body: Control, row: Dictionary) -> void:
	var key: String = row["key"]
	var state: String = row["state"]
	var over := state == "claimed"
	var v: VBoxContainer = p()._card(body, "Task_" + key, state == "ready", 8)
	var h: HBoxContainer = p()._line(v, 14)
	h.add_child(p()._framed(a._task_icon(String(row["icon"])), Vector2(76, 76), 8))
	var c: VBoxContainer = p()._column(h, 0)
	p()._head(c, row["title"], 25)
	c.add_child(p()._text(row["text"], 19, Paper.MUTED))
	if over:
		h.add_child(UiTheme.label("Ödülü aldın", 20, Paper.GREEN, UiTheme.bold_font()))
		h.add_child(p()._pic(UiTheme.icon("onay"), 44))
		return
	var gifts: VBoxContainer = VBoxContainer.new()
	gifts.name = "Gifts"
	gifts.add_theme_constant_override("separation", 0)
	gifts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(gifts)
	for res in row["reward"]:
		gifts.add_child(UiTheme.cost_row({res: row["reward"][res]}, 22, -1, false, true))
	var bars := GridContainer.new()
	bars.columns = 2
	bars.add_theme_constant_override("h_separation", 10)
	bars.add_theme_constant_override("v_separation", 6)
	v.add_child(bars)
	bars.add_child(UiTheme.label("İttifak", 19, Paper.INK, UiTheme.bold_font()))
	_meter(bars, int(row["total"]), int(row["goal"]), "%s / %s" % [GameState.format_amount(int(row["total"])), GameState.format_amount(int(row["goal"]))], Paper.GREEN)
	bars.add_child(UiTheme.label("Sen", 19, Paper.INK, UiTheme.bold_font()))
	var enough: bool = int(row["mine"]) >= int(row["need"])
	var share := _meter(bars, int(row["mine"]), int(row["need"]), "%s %s  ·  payın tamam" % [GameState.format_amount(int(row["mine"])), row["unit"]] if enough
		else "%s / %s %s" % [GameState.format_amount(int(row["mine"])), GameState.format_amount(int(row["need"])), row["unit"]], Paper.GREEN if enough else Color("c98a1c"))
	share.name = "Share"
	if state == "ready":
		v.add_child(press("Claim", "Ödülü al", true, func(): _take(func(): return await a.al().claim_task(key), "%s ödülü alındı." % row["title"]), 62, true))
		return
	if state == "short":
		v.add_child(p()._text("Hedef doldu! Payını tamamla, ödülü al.", 19, Paper.RED, true))
	if key == "hazine":
		var gives: HBoxContainer = p()._line(v, 10)
		gives.name = "Treasury"
		for amount in a.al().task_rules().get("hazine_steps", [500, 2000]):
			var n := int(amount)
			var b: Button = a._action("Give_%d" % n, "%s bağışla" % GameState.format_amount(n), func(): return await a.al().give_treasury(n),
				"Hazineye %s akçe bağışlandı." % GameState.format_amount(n))
			b.icon = UiTheme.resource_icon("akce")
			b.add_theme_constant_override("icon_max_width", 30)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = GameState.amount("akce") < n
			gives.add_child(b)
	else:
		var way := _way(key)
		if not way.is_empty():
			v.add_child(press("GoDo", way[0], false, way[1], 54, true))

## Where a goal is worked at: [words, what the press does], or [] when that place is not built yet.
func _way(key: String) -> Array:
	var has := func(id: String): return GameState.building_level(id) > 0
	match key:
		"builds": return ["Şehre dön", d.close]
		"trained": return ["Kışlaya git", func(): d.open_army("kisla")] if has.call("kisla") else []
		"researched": return ["Medreseye git", d.open_medrese] if has.call("medrese") else []
		"donated": return ["Ocağa git", func(): d.open_site("kereste")]
		"trades": return ["Bedestene git", d.open_market] if has.call("bedesten") else []
		"raids_won": return ["Sefere çık", d.open_missions]
	return []

## The three who did the most stand on a podium, the others in lines under it.
func _board(body: Control, board: Array) -> void:
	var v: VBoxContainer = p()._card(body, "Board", false, 10)
	var title: HBoxContainer = p()._line(v, 10)
	title.add_child(p()._pic(UiTheme.icon("kupa"), 40))
	p()._head(title, "Haftanın yiğitleri", 26)
	var row: HBoxContainer = p()._line(v, 8)
	row.name = "Podium"
	for place in [1, 0, 2]:
		if place < board.size():
			_step(row, board[place], place)
	var best := maxi(1, int(board[0]["amount"])) if not board.is_empty() else 1
	for i in range(3, mini(board.size(), 12)):
		var b: Dictionary = board[i]
		var strip := PanelContainer.new()
		strip.name = "Place_%d" % (i + 1)
		var look := UiTheme.box(Color("dcefd2") if b["me"] else Color("f4e8cb"), Color("8dbb8c") if b["me"] else Color("e2d0a6"), 1, 12)
		look.content_margin_left = 10
		look.content_margin_right = 14
		look.content_margin_top = 4
		look.content_margin_bottom = 4
		strip.add_theme_stylebox_override("panel", look)
		v.add_child(strip)
		var h: HBoxContainer = p()._line(strip, 10)
		var n := _middle(UiTheme.label(str(i + 1), 22, Paper.HEAD, UiTheme.title_font()))
		n.custom_minimum_size.x = 30
		h.add_child(n)
		h.add_child(Hanging.make(_flag(b), Vector2(32, 44)))
		var who := UiTheme.label("Sen" if b["me"] else String(b["name"]), 20, Paper.INK, UiTheme.bold_font())
		who.custom_minimum_size.x = 170
		who.clip_text = true
		h.add_child(who)
		var bar: ProgressBar = p()._bar(h, 14)
		bar.max_value = best
		bar.value = int(b["amount"])
		var points := UiTheme.label("%d puan" % int(b["amount"]), 20, Paper.INK, UiTheme.bold_font())
		points.custom_minimum_size.x = 80
		points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(points)

func _flag(b: Dictionary) -> Dictionary:
	return GameState.my_banner() if b["me"] else GameState.banner_of(b["name"])

func _step(row: Control, b: Dictionary, place: int) -> void:
	var v := VBoxContainer.new()
	v.name = "Step_%d" % (place + 1)
	v.alignment = BoxContainer.ALIGNMENT_END
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	row.add_child(v)
	var flag: Control = Hanging.make(_flag(b), Vector2(62, 84) if place == 0 else Vector2(50, 68))
	flag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(flag)
	var who := _middle(UiTheme.label("Sen" if b["me"] else String(b["name"]), 19, Paper.GREEN.darkened(0.2) if b["me"] else Paper.INK, UiTheme.bold_font()))
	who.clip_text = true
	v.add_child(who)
	var block := PanelContainer.new()
	block.custom_minimum_size.y = [104, 82, 66][place]
	var face := UiTheme.box(MEDALS[place], MEDALS[place].darkened(0.3), 2, 10)
	face.corner_radius_bottom_left = 0
	face.corner_radius_bottom_right = 0
	block.add_theme_stylebox_override("panel", face)
	v.add_child(block)
	var words: VBoxContainer = p()._column(block, -4)
	var n := _middle(_bright(str(place + 1), 34 if place == 0 else 28))
	n.add_theme_font_override("font", UiTheme.title_font())
	words.add_child(n)
	words.add_child(_middle(_bright("%d puan" % int(b["amount"]), 18)))

# --- Üyeler ---------------------------------------------------------------------------------

## Friends who live far away can live side by side.
func together(body: Control) -> void:
	var goc: RefCounted = GameState.goc
	var under_way: bool = not goc.data["now"].is_empty()
	if not under_way and goc.goals().is_empty():
		return
	var h: HBoxContainer = p()._line(p()._card(body, "Together", goc.price() == 0), 14)
	h.add_child(p()._pic(preload("res://assets/map/dunya/gemi.webp"), 72))
	var v: VBoxContainer = p()._column(h, 0)
	p()._head(v, "Göç yolda" if under_way else "Müttefiklerin yanına taşın", 24)
	v.add_child(p()._text("Kalan %s" % GameState.format_span(goc.seconds_left()) if under_way else "İlk göçün bedava" if goc.price() == 0 else "Şehrin ittifakınla yan yana dursun", 19, Paper.GREEN if goc.price() == 0 else Paper.MUTED))
	h.add_child(press("GoGoc", "Bak" if under_way else "Göç et", not under_way, func(): d.open_goc(), 58))

func members(body: Control, m: Dictionary, own: bool) -> void:
	for x in m["members"]:
		var uid: String = x["id"]
		var v: VBoxContainer = p()._card(body, "Member_" + uid.replace(":", "_").replace(" ", "_"), x["me"], 10)
		var h: HBoxContainer = p()._line(v, 12)
		h.add_child(Hanging.make(GameState.my_banner() if x["me"] else GameState.banner_of(x["name"]), Vector2(54, 74)))
		h.get_child(0).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var c: VBoxContainer = p()._column(h, 1)
		p()._head(c, String(x["name"]) + ("  (sen)" if x["me"] else ""), 24)
		var tags: HFlowContainer = p()._flow(c, 8)
		p()._chip(tags, a.al().title_of(x))
		tags.add_child(UiTheme.label("%s puan" % GameState.format_amount(int(x["score"])), 19, Paper.MUTED, UiTheme.bold_font()))
		var home: Label = p()._text(a._home_text(x), 18, Paper.INK)
		home.name = "Home"
		c.add_child(home)
		var isl: String = x.get("island", "")
		var spot: String = x.get("spot", "")
		if isl != "":
			h.add_child(press("GoTown", "Şehrine git", true, func(): d.town_target.emit(isl, spot), 58))
		if x["me"]:
			continue
		var acts := HFlowContainer.new()
		acts.name = "Acts"
		acts.add_theme_constant_override("h_separation", 8)
		acts.add_theme_constant_override("v_separation", 8)
		if isl != "":
			acts.add_child(press("Mail", "Mektup yaz", false, func(): d.open_letter({"name": x["city"], "owner": x["name"], "island": isl, "id": spot, "kind": "remote" if a.al().remote() else "neighbor"})))
			if own and not a.al().remote():
				acts.add_child(press("Aid", "Takas, destek", false, func(): d.open_ally(x["name"])))
		if own:
			a._orders(acts, m["rank"], x)
		if acts.get_child_count() == 0:
			acts.free()
			continue
		var more := press("More", "Kapat" if _member == uid else "Diğer", false, func():
			_member = "" if _member == uid else uid
			d._rebuild(), 58)
		h.add_child(more)
		if _member == uid:
			for b in acts.get_children():
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.add_child(acts)
		else:
			acts.free()

## The three posts side by side; a tap tells what the post is for.
func offices(body: Control, m: Dictionary) -> void:
	p()._section(body, "Makamlar")
	var grid := HBoxContainer.new()
	grid.name = "Offices"
	grid.add_theme_constant_override("separation", 8)
	p()._add(body, grid)
	for key in a.al().OFFICES:
		var o: Dictionary = a.al().OFFICES[key]
		var held: Array = m["members"].filter(func(x): return x.get("office", "") == key)
		var v: VBoxContainer = p()._card(grid, "Office_" + key, _post == key, 2)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var pic: TextureRect = p()._pic(UiTheme.icon(o["icon"]), 56)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(pic)
		var title := _middle(UiTheme.label(o["name"], 21, Paper.HEAD, UiTheme.title_font()))
		title.clip_text = true
		v.add_child(title)
		var who := _middle(UiTheme.label("Boş" if held.is_empty() else ("Sen" if held[0]["me"] else String(held[0]["name"])), 19, Paper.MUTED if held.is_empty() else Paper.GREEN, UiTheme.bold_font()))
		who.clip_text = true
		v.add_child(who)
		var plate: Control = v.get_parent()
		plate.mouse_filter = Control.MOUSE_FILTER_STOP
		for x in plate.find_children("*", "Control", true, false):
			x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p().tap(plate, func():
			_post = "" if _post == key else key
			d._rebuild.call_deferred())
	if a.al().OFFICES.has(_post):
		var o: Dictionary = a.al().OFFICES[_post]
		var v: VBoxContainer = p()._card(body, "Duty", false, 4)
		v.add_child(p()._text(o["about"], 20))
		if not a.al().remote():
			v.add_child(p()._text(o["perk"], 20, Paper.GREEN, true))
		v.add_child(p()._text("Makamı, üyenin “Diğer” düğmesinden verirsin." if m["rank"] == "lider" else "Haftanın üç görevini bitirene lider boş bir makam verir.", 18, Paper.MUTED))

## Officers call people in: by name, or from the governors nearby.
func invite(body: Control, m: Dictionary, all_near: bool) -> void:
	var inv: RefCounted = a.al().invites
	var remote: bool = a.al().remote()
	var v: VBoxContainer = p()._card(body, "Invites", false, 10)
	var most := int(m.get("capacity", a.al().CAP))
	var top: HBoxContainer = p()._line(v, 12)
	top.add_child(p()._pic(PEOPLE, 48))
	p()._head(top, "İttifaka davet et", 25)
	p()._chip(top, "%d / %d" % [m["members"].size(), most])
	if not remote and m["members"].size() >= most:
		var h: HBoxContainer = p()._line(v, 12)
		h.add_child(p()._text("Boş yer yok. Genel sayfasından yeni yer aç.", 20, Paper.RED))
		h.add_child(press("GoRoom", "Yer aç", true, func(): a.show_tab("genel")))
		return
	var h: HBoxContainer = p()._line(v, 10)
	h.name = "InviteRow"
	var edit := LineEdit.new()
	edit.name = "InviteEdit"
	edit.placeholder_text = "Oyuncunun adını yaz" if remote else "Valinin adını yaz"
	edit.max_length = 30
	edit.custom_minimum_size = Vector2(0, 56)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 21)
	h.add_child(edit)
	h.add_child(a._action("Invite", "Davet et", func(): return await inv.invite(edit.text), "Davetin yola çıktı.", false, true))
	for x in inv.sent():
		var who: String = x["name"]
		var line: HBoxContainer = p()._line(v, 10)
		line.name = "Sent_" + who.replace(" ", "_")
		line.add_child(Hanging.make(GameState.banner_of(who), Vector2(38, 52)))
		var c: VBoxContainer = p()._column(line, 0)
		c.add_child(p()._text(who, 21, Paper.INK, true))
		c.add_child(p()._text("Cevabı bekleniyor", 18, Paper.MUTED))
		line.add_child(a._action("TakeBack", "Geri al", func(): return await inv.take_back(who), "Davet geri alındı."))
	if remote:
		return
	for c in inv.candidates(12 if all_near else 3):
		var line: HBoxContainer = p()._line(v, 12)
		line.name = "Near_" + String(c["owner"]).replace(" ", "_")
		line.add_child(Hanging.make(GameState.banner_of(c["owner"]), Vector2(38, 52)))
		var w: VBoxContainer = p()._column(line, 0)
		w.add_child(p()._text(String(c["owner"]) + ("  [%s]" % c["tag"] if c["tag"] != "" else ""), 21, Paper.INK, true))
		w.add_child(p()._text("%s Sv. %d  ·  %s" % [c["city"], c["level"], inv.chance_word(c["chance"])], 18, Paper.MUTED))
		var owner: String = c["owner"]
		line.add_child(a._action("Invite", "Davet et", func(): return await inv.invite(owner), "%s davet edildi." % owner, false, true))
	v.add_child(press("MoreNear", "Daha az göster" if all_near else "Yakındaki bütün valiler", false, func():
		a._all_near = not a._all_near
		d._rebuild(), 52, true))

# --- İttifaklar ------------------------------------------------------------------------------

func alliance_row(body: Control, x: Dictionary, own: bool, place: int, doors: Array) -> void:
	var v: VBoxContainer = p()._card(body, "Alliance_" + String(x["id"]), own, 6)
	var h: HBoxContainer = p()._line(v, 14)
	h.add_child(a._shield(x, 82))
	var c: VBoxContainer = p()._column(h, 2)
	p()._head(c, ("%d. " % place if place > 0 else "") + String(x["name"]), 24)
	var facts: HFlowContainer = p()._flow(c, 14)
	for f in [[PEOPLE, "%d/%d" % [x["members"], x.get("capacity", a.al().CAP)]], [UiTheme.icon("artis"), GameState.format_amount(int(x["score"]))], [UiTheme.icon("kilit"), "Açık" if x["open"] else "Onaylı"]]:
		var one := HBoxContainer.new()
		one.add_theme_constant_override("separation", 4)
		one.add_child(p()._pic(f[0], 28))
		one.add_child(UiTheme.label(f[1], 19, Paper.INK, UiTheme.bold_font()))
		facts.add_child(one)
	if x["about"] != "":
		c.add_child(p()._text(x["about"], 18, Paper.MUTED))
	var acts := VBoxContainer.new()
	acts.name = "Acts"
	acts.alignment = BoxContainer.ALIGNMENT_CENTER
	acts.add_theme_constant_override("separation", 8)
	h.add_child(acts)
	if own:
		acts.add_child(UiTheme.label("Seninki", 20, Paper.GREEN, UiTheme.bold_font()))
	for b in doors:
		acts.add_child(b)
	var id: String = x["id"]
	acts.add_child(press("Look", "İncele", false, func(): a._go(id)))
	for b in acts.get_children():
		if b is Button:
			b.size_flags_horizontal = Control.SIZE_FILL
