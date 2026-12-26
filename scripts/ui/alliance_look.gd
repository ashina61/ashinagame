extends "res://scripts/ui/scene_parts.gd"
## The İttifak pages: the camp with the alliance's sancak and the places one goes to from it, the road of
## the week's goals, the people as a wall of sancaks, the posts as three men in the hall, other alliances.
## What a press does stands in alliance_page.gd (a), the rules in scripts/net/alliance.gd.

const WorldMap := preload("res://scripts/world_map.gd")
const Sancak := preload("res://scripts/sancak.gd")
const LIGHT := Color("fff6e2")
const MEDALS := [Color("d9a01f"), Color("8f9aa8"), Color("b0713a")]
const CHEST := preload("res://assets/ui/iznik_07/sandik.webp")
const PIGEON := preload("res://assets/ui/iznik_07/guvercin.webp")
const PURSE := preload("res://assets/ui/iznik_07/hazine.webp")
const SEAL := preload("res://assets/ui/bar/muhur.webp")      # wax; the golden stamp is the Tuğra, a currency
const LEDGER := preload("res://assets/ui/iznik_09/defter.webp")
const GLOBE := preload("res://assets/ui/iznik_09/kure.webp")
const SHIP := preload("res://assets/map/dunya/gemi.webp")
## Who stands in the hall for a post.
const MEN := {"lider": "vezir", "kethuda": "kethuda", "serasker": "serasker", "reis": "reisulkuttap"}

var a: RefCounted   # the İttifak page
var d: Control
var _rules_open := false
var _post := ""     # the post whose duties are shown
var _member := ""   # the member who was tapped
var _goal := ""     # the goal of the week that was tapped; "sandik" is the chest

func _init(page: RefCounted) -> void:
	a = page
	d = page.d

func _pick(what: StringName, value: String) -> void:
	set(what, "" if get(what) == value else value)
	d._rebuild()

# --- Parts --------------------------------------------------------------------------

## A button as wide as its words, or sharing the line when `share` is on.
func press(node_name: String, text: String, main: bool, does: Callable, high := 54, share := false) -> Button:
	var b: Button = p._btn(node_name, text, main, does, high)
	if not main:
		Paper.paint(b, Paper.NAVY)
	if not share:
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.clip_text = false
		b.custom_minimum_size.x = 92.0
	return b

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

func ribbon(body: Control, title: String) -> HBoxContainer:
	return _ribbon(body, title, "Otağ", func(): a.show_tab("genel"))

# --- Tabs -----------------------------------------------------------------------------

## [[id, caption, picture, badge], ...] on one line.
func tabs(body: Control, list: Array, now: String, pick: Callable) -> void:
	p = d._upright
	var row := HBoxContainer.new()
	row.name = "AllianceTabs"
	row.add_theme_constant_override("separation", 5)
	p._add(body, row)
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
		var pic: TextureRect = p._pic(t[2], 44)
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

# --- The camp ------------------------------------------------------------------------------

## The sancak of the alliance before its tents, with its name, its leader and how full it is.
func crest(body: Control, m: Dictionary, high := 312.0) -> void:
	var hall := _hall(body, "ittifak", high)
	hall.name = "Crest"
	var shade := Shade.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hall.add_child(shade)
	var flag := Hanging.make(a.al().banner_of(m), Vector2(168, 234))
	flag.position = Vector2(16, 12)
	flag.size = Vector2(168, 234)
	hall.add_child(flag)
	if m.get("rank", "") != "" and a.al().can("banner"):
		var change := _face(hall, "PickSign", Vector2(168, 234), func(): a.choose_banner(m, "arma"))
		change.position = flag.position
	var tag := _plate(String(m["tag"]), 24)
	tag.position = Vector2(28, high - 54)
	tag.custom_minimum_size.x = 144
	hall.add_child(tag)
	var right := VBoxContainer.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	right.offset_left = 200
	right.offset_right = -14
	right.offset_top = 14
	right.offset_bottom = -14
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 8)
	hall.add_child(right)
	var sheet := PanelContainer.new()
	var dark := UiTheme.box(Color(0.06, 0.12, 0.2, 0.9), GOLD, 2, 6)
	dark.set_content_margin_all(12)
	sheet.add_theme_stylebox_override("panel", dark)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(sheet)
	var v: VBoxContainer = p._column(sheet, 5)
	var name_ := _say_on(v, String(m["name"]), 29, GILT)
	name_.add_theme_font_override("font", UiTheme.title_font())
	var lead := ""
	for x in m["members"]:
		if x["rank"] == "lider":
			lead = "Sen" if x["me"] else String(x["name"])
	if lead != "":
		_say_on(v, "Lider: %s" % lead, 20, CREAM, true)
	if String(m["rank"]) not in ["", "lider"]:
		_say_on(v, "Sen: %s" % a.al().title_of(m), 20, GOOD, true)
	var place := 1
	for x in a.al().listing():
		if int(x["score"]) > int(m["score"]):
			place += 1
	_say_on(v, "%d. sırada  ·  %s puan" % [place, GameState.format_amount(int(m["score"]))], 20, CREAM, true)
	var count := int(m.get("count", m["members"].size()))
	var most := int(m.get("capacity", a.al().CAP))
	_gauge(v, count, most, "%d / %d üye" % [count, most])
	if String(m["rank"]) == "":
		_say_on(v, "Kapısı açık" if m["open"] else "Başvuruyla üye alır", 19, GOOD if m["open"] else DIM, true)
	_rim(hall)

## The evening behind the plates is a little darker, so that they stand out.
class Shade extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [Color(0.05, 0.08, 0.16, 0.10), Color(0.05, 0.08, 0.16, 0.10), Color(0.04, 0.06, 0.12, 0.55), Color(0.04, 0.06, 0.12, 0.55)])

## The camp of our alliance and everything one goes to from it.
func camp(body: Control, m: Dictionary) -> void:
	crest(body, m)
	var news := String(m["announcement"])
	if news != "":
		_news(body, m)
	var places := _grid(_board(body, "Places", ""), "Grid", 2)
	_place_tasks(places)
	_place_people(places, m)
	_place_home(places)
	_place_forts(places)
	var call_ := not GameState.allies.call_().is_empty()
	var towns: int = GameState.allies.towns().size()
	_tile(places, "GoAid", _figure(SHIP), "Yardımlaşma", "Bir müttefik saldırı altında" if call_ else "%d müttefik şehir" % towns if towns > 0 else "Mal ve asker desteği", 164, false,
		func(): a.show_tab("yardim"), BAD if call_ else DIM, "!" if call_ else "")
	var said := ""
	for c in m["chat"]:
		if c["kind"] != "notice":
			said = "%s: %s" % ["Sen" if c["me"] else c["name"], c["text"]]
	_tile(places, "GoChat", _figure(PIGEON), "Sohbet", said if said != "" else "İlk selamı sen ver", 164, false, func(): d.talk_wanted.emit("ittifak"))
	var small := _grid(places.get_parent(), "Small", 3)
	_tile(small, "GoPurse", _figure(PURSE), "Ortak kasa", "%s akçe" % GameState.format_amount(GameState.yurt.stock("akce")), 134, false, func(): d.open_yurt("kasa"))
	_tile(small, "GoSearch", _figure(GLOBE), "Öteki ittifaklar", "", 134, false, func(): a.show_tab("liste"))
	var knocks: int = m["applications"].size()
	_tile(small, "GoManage", _figure(LEDGER), "Yönetim", "", 134, false, func(): a.show_tab("yonet"), DIM, str(knocks) if knocks > 0 else "")
	if news == "" and a.al().can("announce"):
		_news(body, m)
	sample_note(body)

func _news(body: Control, m: Dictionary) -> void:
	var v := _scroll(body, "Announcement", "Duyuru", m["announcement"], "Üyelere bir haber yaz.")
	if a.al().can("announce"):
		var pen := press("WriteNews", "Kaleme al", false, func():
			a.writing = "announcement"
			a.show_tab("yonet"), 46)
		pen.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(pen)

func _place_tasks(to: Control) -> void:
	var week: Dictionary = a.al().tasks({})
	var done := 0
	var ready := 0
	for row in week.get("list", []) + ([week["bonus"]] if week.has("bonus") else []):
		ready += 1 if row["state"] == "ready" else 0
	for row in week.get("list", []):
		done += 1 if row["state"] in ["ready", "claimed"] else 0
	_tile(to, "GoTasks", _figure(CHEST), "Haftanın görevleri", "Ödülün hazır!" if ready > 0 else "%d / %d hedef tamam" % [done, week.get("list", []).size()], 164, ready > 0,
		func(): a.show_tab("gorev"), GOOD if ready > 0 else DIM, str(ready) if ready > 0 else "")

## The people of the alliance: three of their sancaks side by side.
func _place_people(to: Control, m: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	for x in m["members"].slice(0, 3):
		var s := Hanging.make(GameState.my_banner() if x["me"] else GameState.banner_of(x["name"]), Vector2(66, 90))
		s.still = true
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(s)
	_tile(to, "GoMembers", row, "Üyeler", "%d kişi  ·  %d boş yer" % [m["members"].size(), maxi(0, int(m.get("capacity", a.al().CAP)) - m["members"].size())], 164, false, func(): a.show_tab("uyeler"))

func _place_home(to: Control) -> void:
	var y: RefCounted = GameState.yurt
	var h: Dictionary = y.ours()
	var home: String = h["island"]
	var free: bool = home != "" and h["now"].is_empty() and y.keeper() and y.rules["works"].any(func(w): return y.check_begin(w["id"]) == "")
	var says: String = "Henüz kurulmadı" if home == "" else "%s yükseliyor" % y.work(h["now"]["id"])["name"] if not h["now"].is_empty() else "Yeni bir yapı kurulabilir" if free else GameData.island_brief(home)["name"]
	_tile(to, "GoYurt", _figure(p.yurt.layer("avlu", y.stage(h))), "İttifak yurdu", says, 164, free, func(): d.open_yurt(), GOOD if free else DIM)

func _place_forts(to: Control) -> void:
	var f: RefCounted = GameState.forts
	var ids: Array = f.held(f.mine())
	var soon: String = "karakol"
	for of in f.KINDS:
		if float(f.evening(of, GameState.now())["open"]) < float(f.evening(soon, GameState.now())["open"]):
			soon = of
	var on: bool = f.fighting(soon)
	_tile(to, "GoForts", _figure(WorldMap.picture(ids[0] if not ids.is_empty() else "hisar_1")), "Hisarlar", "%s savaşı sürüyor" % f.rules["kinds"][soon]["name"] if on else "%d hisar sizin" % ids.size() if not ids.is_empty() else String(f.when(float(f.evening(soon, GameState.now())["open"]))) if float(f.evening(soon, GameState.now())["open"]) < INF else "Sezon bitti", 164, on,
		func(): d.open_forts(), BAD if on else GOOD if not ids.is_empty() else DIM, "!" if on else "")

## Told once, on the pages where it matters: the other people are not real yet.
func sample_note(body: Control) -> void:
	if not a.al().remote():
		p._add(body, _middle(p._text("Buradaki üyeler şimdilik bilgisayar. Gerçek oyuncular sunucu açılınca gelir.", 18, Paper.MUTED)))

# --- The goals of the week --------------------------------------------------------------------

func tasks(body: Control, m: Dictionary, outside: bool) -> void:
	var t: Dictionary = a.al().tasks(m if outside else {})
	if t.is_empty():
		return
	var goals: Array = t["list"].map(func(x): return x["key"])
	if _goal != "sandik" and _goal not in goals:
		_goal = goals[0]
		for x in t["list"]:
			if x["state"] == "open" or x["state"] == "short":
				_goal = x["key"]
				break
		for x in t["list"]:
			if x["state"] == "ready":
				_goal = x["key"]
		if t["bonus"]["state"] == "ready":
			_goal = "sandik"
	_road(body, t, outside)
	if not outside:
		if _goal == "sandik":
			_chest(body, t["bonus"])
		else:
			for row in t["list"]:
				if row["key"] == _goal:
					_task(body, row)
	_podium(body, t["board"].filter(func(x): return not x["me"]) if outside else t["board"])

## Three goals on a road that ends at the week's chest; each of them can be tapped.
func _road(body: Control, t: Dictionary, outside: bool) -> void:
	var v := _board(body, "Task_bonus", "Haftanın yolu")
	var top: HBoxContainer = p._line(v, 8)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(p._pic(UiTheme.icon("sure"), 28))
	top.add_child(UiTheme.label("%s kaldı" % a._short_left(int(t["left"])), 20, CREAM, UiTheme.bold_font()))
	if not outside:
		top.add_child(press("Rules", "Nasıl olur?", false, func():
			_rules_open = not _rules_open
			d._rebuild(), 40))
	if _rules_open and not outside:
		_say_on(v, "Hedefi bütün üyeler birlikte doldurur; ödülü, kendi payını da dolduran herkes ayrı alır. Üç ödülü de alan haftanın sandığını açar. Görevler her pazartesi yenilenir.", 19, DIM)
	var road := Road.new()
	road.name = "Road"
	road.custom_minimum_size = Vector2(0, 168)
	v.add_child(road)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	road.add_child(row)
	var taken := 0
	for x in t["list"]:
		taken += 1 if x["state"] == "claimed" else 0
		var key: String = x["key"]
		var b := _face(row, "Goal_" + key, Vector2(0, 168), func():
			_goal = key
			d._rebuild())
		b.disabled = outside
		var g := Goal.new()
		g.sign_of = a._task_icon(String(x["icon"]))
		g.share = clampf(float(x["total"]) / maxf(1.0, float(x["goal"])), 0.0, 1.0)
		g.state = x["state"]
		g.picked = key == _goal and not outside
		g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(g)
		_words_on(b, "Name", x["title"], 19, Color("ffe6a8") if g.picked else CREAM, 116, 24, UiTheme.title_font())
		_words_on(b, "Sub", {"claimed": "Alındı", "ready": "Ödül hazır!"}.get(x["state"], "%%%d" % floori(g.share * 100.0)), 18, GOOD if x["state"] in ["claimed", "ready"] else DIM, 140, 22)
	road.taken = taken
	var end := _face(row, "Goal_sandik", Vector2(0, 168), func():
		_goal = "sandik"
		d._rebuild())
	end.disabled = outside
	var pic := _picture_on(end, CHEST, 6, 108, 4)
	if t["bonus"]["state"] == "claimed":
		pic.modulate = Color(0.55, 0.55, 0.6)
	elif t["bonus"]["state"] == "ready":
		_breathe(pic)
	_words_on(end, "Name", "Sandık", 19, Color("ffe6a8") if _goal == "sandik" and not outside else CREAM, 116, 24, UiTheme.title_font())
	_words_on(end, "Sub", {"claimed": "Açıldı", "ready": "Aç!"}.get(t["bonus"]["state"], "Üçü de bitince"), 18, GOOD if t["bonus"]["state"] in ["claimed", "ready"] else DIM, 140, 22)

## The paved road under the goals.
class Road extends Control:
	var taken := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := 58.0
		var step := size.x / 4.0
		draw_line(Vector2(step * 0.5, y), Vector2(step * 3.5, y), Color("8a7347"), 16.0, true)
		draw_line(Vector2(step * 0.5, y), Vector2(step * 3.5, y), Color("0b1a2b"), 12.0, true)
		if taken > 0:
			draw_line(Vector2(step * 0.5, y), Vector2(step * (taken + 0.5), y), Color("3f9a57"), 12.0, true)

## A goal: a brass medal, round it as much gold as the alliance has done of it.
class Goal extends Control:
	var sign_of: Texture2D
	var share := 0.0
	var state := "open"
	var picked := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var at := Vector2(size.x / 2.0, 58)
		var r := 52.0 if picked else 46.0
		if picked:
			for i in 5:
				draw_circle(at, r + 3.0 + i * 2.0, Color(1.0, 0.85, 0.45, 0.12), true, -1.0, true)
		draw_circle(at + Vector2(0, 4), r, Color(0, 0, 0, 0.45), true, -1.0, true)
		draw_circle(at, r, Color("6b4a1a"), true, -1.0, true)
		draw_arc(at, r - 4.5, -PI / 2.0, -PI / 2.0 + TAU, 48, Color("2a1c0c"), 7.0, true)
		if share > 0.0 or state in ["ready", "claimed"]:
			var full := 1.0 if state in ["ready", "claimed"] else share
			draw_arc(at, r - 4.5, -PI / 2.0, -PI / 2.0 + TAU * full, 48, Color("5fc27a") if full >= 1.0 else Color("f0b83f"), 7.0, true)
		draw_circle(at, r - 9.0, Color("2c6a52") if state in ["ready", "claimed"] else Color("223f5e"), true, -1.0, true)
		var s := r * 1.16
		draw_texture_rect(sign_of, Rect2(at - Vector2(s, s) / 2.0, Vector2(s, s)), false)
		if state == "claimed":
			var c := at + Vector2(r * 0.68, r * 0.62)
			draw_circle(c, 14.0, Color("ffe6a8"), true, -1.0, true)
			draw_circle(c, 12.0, Color("2f8f4e"), true, -1.0, true)
			draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-2, 5), c + Vector2(6, -5)]), Color.WHITE, 3.5, true)

func _chest(body: Control, bonus: Dictionary) -> void:
	var v := _board(body, "Chest", "Haftanın sandığı")
	_gift(v, bonus["reward"])
	match String(bonus["state"]):
		"ready": v.add_child(press("Claim", "Sandığı aç", true, func(): _take(func(): return await a.al().claim_bonus(), "Haftanın sandığı açıldı!"), 62, true))
		"claimed": _say_on(v, "Bu haftanın sandığını açtın. Pazartesi yenisi gelir.", 20, GOOD, true)
		_: _say_on(v, "Üç hedefin ödülünü de alan sandığı açar.", 20, DIM)

func _gift(to: Control, reward: Dictionary) -> void:
	var row: HFlowContainer = p._flow(to, 18)
	row.name = "Gifts"
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	for res in reward:
		var one := HBoxContainer.new()
		one.add_theme_constant_override("separation", 6)
		one.add_child(p._pic(UiTheme.resource_icon(res), 40))
		one.add_child(UiTheme.label(GameState.format_amount(int(reward[res])), 24, GILT, UiTheme.bold_font()))
		row.add_child(one)

func _take(call: Callable, good: String) -> void:
	var err: String = await call.call()
	if err == "":
		d.get_node("/root/Audio").play("reward")
	d.notice.emit(err if err != "" else good, err != "")
	d._rebuild()

## The goal that was tapped: how far the alliance and the player are, what it brings, what to do for it.
func _task(body: Control, row: Dictionary) -> void:
	var key: String = row["key"]
	var state: String = row["state"]
	var v := _board(body, "Task_" + key, row["title"])
	_say_on(v, row["text"], 20)
	_gift(v, row["reward"])
	if state == "claimed":
		_say_on(v, "Ödülünü aldın", 21, GOOD, true)
		return
	var bars := _grid(v, "Bars", 2, 10)
	bars.add_child(UiTheme.label("İttifak", 20, CREAM, UiTheme.bold_font()))
	_gauge(bars, int(row["total"]), int(row["goal"]), "%s / %s" % [GameState.format_amount(int(row["total"])), GameState.format_amount(int(row["goal"]))])
	bars.add_child(UiTheme.label("Sen", 20, CREAM, UiTheme.bold_font()))
	var enough: bool = int(row["mine"]) >= int(row["need"])
	_gauge(bars, int(row["mine"]), int(row["need"]), "%s %s  ·  payın tamam" % [GameState.format_amount(int(row["mine"])), row["unit"]] if enough
		else "%s / %s %s" % [GameState.format_amount(int(row["mine"])), GameState.format_amount(int(row["need"])), row["unit"]], Color("3f9a57") if enough else Color("c98a1c")).name = "Share"
	if state == "ready":
		v.add_child(press("Claim", "Ödülü al", true, func(): _take(func(): return await a.al().claim_task(key), "%s ödülü alındı." % row["title"]), 62, true))
		return
	if state == "short":
		_say_on(v, "Hedef doldu! Payını tamamla, ödülü al.", 20, BAD, true)
	if key == "hazine":
		var gives: HBoxContainer = p._line(v, 10)
		gives.name = "Treasury"
		for amount in a.al().task_rules().get("hazine_steps", [500, 2000]):
			var n := int(amount)
			var b: Button = a._action("Give_%d" % n, "%s bağışla" % GameState.format_amount(n), func(): return await a.al().give_treasury(n),
				"Hazineye %s akçe bağışlandı." % GameState.format_amount(n), false, true)
			b.icon = UiTheme.resource_icon("akce")
			b.add_theme_constant_override("icon_max_width", 30)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = GameState.amount("akce") < n
			gives.add_child(b)
	else:
		var way := _way(key)
		if not way.is_empty():
			v.add_child(press("GoDo", way[0], true, way[1], 58, true))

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

## The three who did the most stand on a podium, the others behind them.
func _podium(body: Control, board: Array) -> void:
	var v := _board(body, "Board", "Haftanın yiğitleri")
	var row: HBoxContainer = p._line(v, 8)
	row.name = "Podium"
	for place in [1, 0, 2]:
		if place < board.size():
			_step(row, board[place], place)
	if board.size() <= 3:
		return
	var rest := _grid(v, "Rest", 4)
	for i in range(3, mini(board.size(), 11)):
		var b: Dictionary = board[i]
		var t := _tile(rest, "Place_%d" % (i + 1), _cloth(_flag(b), Vector2(46, 62)), "Sen" if b["me"] else String(b["name"]).get_slice(" ", 0), "%d puan" % int(b["amount"]), 126, b["me"], func(): pass)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _flag(b: Dictionary) -> Dictionary:
	return GameState.my_banner() if b["me"] else GameState.banner_of(b["name"])

func _step(row: Control, b: Dictionary, place: int) -> void:
	var v := VBoxContainer.new()
	v.name = "Step_%d" % (place + 1)
	v.alignment = BoxContainer.ALIGNMENT_END
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 2)
	row.add_child(v)
	var flag: Control = Hanging.make(_flag(b), Vector2(70, 96) if place == 0 else Vector2(56, 76))
	flag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(flag)
	var who := _middle(UiTheme.label("Sen" if b["me"] else String(b["name"]), 20, GOOD if b["me"] else CREAM, UiTheme.bold_font()))
	who.clip_text = true
	v.add_child(who)
	var block := PanelContainer.new()
	block.custom_minimum_size.y = [100, 78, 62][place]
	var face := UiTheme.box(MEDALS[place], MEDALS[place].lightened(0.35), 2, 8)
	face.corner_radius_bottom_left = 0
	face.corner_radius_bottom_right = 0
	block.add_theme_stylebox_override("panel", face)
	v.add_child(block)
	var words: VBoxContainer = p._column(block, -4)
	var n := _middle(_bright(str(place + 1), 34 if place == 0 else 28))
	n.add_theme_font_override("font", UiTheme.title_font())
	words.add_child(n)
	words.add_child(_middle(_bright("%d puan" % int(b["amount"]), 18)))

# --- The people -------------------------------------------------------------------------------

## Friends who live far away can live side by side.
func together(body: Control) -> void:
	var goc: RefCounted = GameState.goc
	var under_way: bool = not goc.data["now"].is_empty()
	if not under_way and goc.goals().is_empty():
		return
	var h: HBoxContainer = p._line(_board(body, "Together", ""), 12)
	var pic := _figure(SHIP)
	pic.custom_minimum_size = Vector2(96, 76)
	h.add_child(pic)
	var v: VBoxContainer = p._column(h, 0)
	var head := UiTheme.label("Göç yolda" if under_way else "Müttefik adasına taşın", 23, GILT, UiTheme.title_font())
	head.clip_text = true
	v.add_child(head)
	_say_on(v, "Kalan %s" % GameState.format_span(goc.seconds_left()) if under_way else "İlk göçün bedava" if goc.price() == 0 else "Yan yana yaşayın", 19, GOOD if goc.price() == 0 else DIM, true, false)
	h.add_child(press("GoGoc", "Bak" if under_way else "Göç et", not under_way, func(): d.open_goc(), 56))

## The leader and the three posts as men in the hall; a tap tells what the post is for.
func offices(body: Control, m: Dictionary) -> void:
	var hall := _hall(body, "divan", 322)
	hall.name = "Offices"
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -6
	row.offset_top = 6
	row.offset_bottom = -8
	row.add_theme_constant_override("separation", 0)
	hall.add_child(row)
	for key in MEN:
		var held: Array = m["members"].filter(func(x): return x["rank"] == "lider" if key == "lider" else x.get("office", "") == key)
		var on: bool = _post == key
		var b := _face(row, "Office_" + key, Vector2(0, 308), func(): _pick("_post", key))
		if on:
			var glow := Glow.new()
			glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.add_child(glow)
		var man := _picture_on(b, load("res://assets/ui/characters/%s_boy.webp" % MEN[key]), 4 if on else 14, 246 if on else 230, -14)
		man.modulate = Color(0.45, 0.5, 0.6, 0.85) if held.is_empty() else Color.WHITE if on or _post == "" else Color(0.75, 0.78, 0.85)
		var plate := _plate("Lider" if key == "lider" else String(a.al().OFFICES[key]["name"]), 18)
		plate.clip_text = true
		plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		plate.offset_left = 3
		plate.offset_right = -3
		plate.offset_top = -64
		plate.offset_bottom = -32
		b.add_child(plate)
		var who := UiTheme.label("Boş" if held.is_empty() else "Sen" if held[0]["me"] else String(held[0]["name"]), 18, DIM if held.is_empty() else GOOD if held[0]["me"] else GILT, UiTheme.bold_font())
		_middle(who)
		who.clip_text = true
		who.add_theme_stylebox_override("normal", UiTheme.box(Color(0.04, 0.09, 0.16, 0.9), Color(GOLD, 0.5), 1, 6))
		who.mouse_filter = Control.MOUSE_FILTER_IGNORE
		who.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		who.offset_left = 3
		who.offset_right = -3
		who.offset_top = -30
		b.add_child(who)
	_rim(hall)
	if not MEN.has(_post):
		return
	var v := _board(body, "Duty", "Lider" if _post == "lider" else a.al().OFFICES[_post]["name"])
	if _post == "lider":
		_say_on(v, "İttifakın sahibidir: makam verir, duyuruyu ve sancağı belirler, savaşa çağırır.", 20)
		return
	var o: Dictionary = a.al().OFFICES[_post]
	_say_on(v, o["about"], 20)
	if not a.al().remote():
		_say_on(v, o["perk"], 20, GOOD, true)
	_say_on(v, "Makam vermek için aşağıda bir üyeye dokun." if m["rank"] == "lider" else "Haftanın üç görevini bitirene lider boş bir makam verir.", 18, DIM)

## Everyone's sancak on one wall. The one that is tapped tells who he is and what can be done with him.
func members(body: Control, m: Dictionary, own: bool) -> void:
	var v := _board(body, "Members", "Üyeler  ·  %d / %d" % [m["members"].size(), int(m.get("capacity", a.al().CAP))])
	var wall := _grid(v, "Wall", 4)
	var shown: Dictionary = {}
	for x in m["members"]:
		var uid: String = x["id"]
		if uid == _member:
			shown = x
		_tile(wall, "Member_" + uid.replace(":", "_").replace(" ", "_"), _cloth(GameState.my_banner() if x["me"] else GameState.banner_of(x["name"]), Vector2(62, 84)),
			"Sen" if x["me"] else String(x["name"]), a.al().title_of(x), 152, uid == _member, func(): _pick("_member", uid), GILT if x["rank"] != "uye" else DIM)
	if own and a.al().can("decide"):
		var plus := Plus.new()
		var free := maxi(0, int(m.get("capacity", a.al().CAP)) - m["members"].size())
		_tile(wall, "GoInvite", plus, "Davet et", "%d boş yer" % free if free > 0 else "Yer kalmadı", 152, a.inviting, func():
			a.inviting = not a.inviting
			_member = ""
			d._rebuild(), GOOD if free > 0 else BAD)
	if shown.is_empty():
		if not a.inviting:
			_say_on(v, "Kim olduğunu görmek için bir sancağa dokun.", 19, DIM)
		return
	_person(body, m, shown, own)

func _person(body: Control, m: Dictionary, x: Dictionary, own: bool) -> void:
	var v := _board(body, "Chosen", "")
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(Hanging.make(GameState.my_banner() if x["me"] else GameState.banner_of(x["name"]), Vector2(92, 126)))
	var c: VBoxContainer = p._column(h, 2)
	var head := UiTheme.label(String(x["name"]) + ("  (sen)" if x["me"] else ""), 27, GILT, UiTheme.title_font())
	head.clip_text = true
	c.add_child(head)
	_say_on(c, "%s  ·  %s puan" % [a.al().title_of(x), GameState.format_amount(int(x["score"]))], 20, CREAM, true, false)
	_say_on(c, a._home_text(x), 19, DIM, false, false).name = "Home"
	var isl: String = x.get("island", "")
	var spot: String = x.get("spot", "")
	var acts: HBoxContainer = p._line(v, 8)
	acts.name = "Acts"
	if isl != "":
		acts.add_child(press("GoTown", "Şehrine git", true, func(): d.town_target.emit(isl, spot), 58, true))
		if not x["me"]:
			acts.add_child(press("Mail", "Mektup", false, func(): d.open_letter({"name": x["city"], "owner": x["name"], "island": isl, "id": spot, "kind": "remote" if a.al().remote() else "neighbor"}), 58, true))
			if own and not a.al().remote():
				acts.add_child(press("Aid", "Yardımlaş", false, func(): d.open_ally(x["name"]), 58, true))
	if own and not x["me"]:
		var orders: HFlowContainer = p._flow(v, 8)
		orders.name = "Orders"
		orders.add_theme_constant_override("v_separation", 8)
		a._orders(orders, m["rank"], x)
		for b in orders.get_children():
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for box in v.get_children():
		if box != h and box.get_child_count() == 0:
			box.hide()

## An empty hook on the wall.
class Plus extends Control:
	func _draw() -> void:
		var at := size / 2.0
		draw_circle(at, 34.0, Color("8a7347"), true, -1.0, true)
		draw_circle(at, 32.0, Color("2f8f4e"), true, -1.0, true)
		draw_line(at - Vector2(17, 0), at + Vector2(17, 0), Color("fffbe8"), 7.0, true)
		draw_line(at - Vector2(0, 17), at + Vector2(0, 17), Color("fffbe8"), 7.0, true)

## Officers call people in: by name, or from the governors nearby. Here too: room for more of them.
func invite(body: Control, m: Dictionary, all_near: bool) -> void:
	var inv: RefCounted = a.al().invites
	var remote: bool = a.al().remote()
	var v := _board(body, "Invites", "İttifaka çağır")
	var most := int(m.get("capacity", a.al().CAP))
	if most < a.al().CAP:
		var points := int(m.get("available", 0)) if remote else maxi(0, a.al().diplomacy_points() - 1 - int(m.get("pledged", 0)))
		var room: HBoxContainer = p._line(v, 10)
		room.name = "Room"
		_say_on(room, "1 diplomasi puanı 1 yer açar.\n%d puanın var." % points, 19, CREAM, false, false)
		var pledge: Button = a._action("Pledge", "Yer aç", func(): return await a.al().contribute(), "Diplomasi puanı aktarıldı.", true, true)
		pledge.disabled = points == 0
		room.add_child(pledge)
	if not remote and m["members"].size() >= most:
		_say_on(v, "Boş yer yok. Önce yeni bir yer aç.", 20, BAD, true)
		return
	var h: HBoxContainer = p._line(v, 8)
	h.name = "InviteRow"
	var edit := LineEdit.new()
	edit.name = "InviteEdit"
	edit.placeholder_text = "Oyuncunun adını yaz" if remote else "Valinin adını yaz"
	edit.max_length = 30
	edit.custom_minimum_size = Vector2(0, 54)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 21)
	h.add_child(edit)
	h.add_child(a._action("Invite", "Çağır", func(): return await inv.invite(edit.text), "Davetin yola çıktı.", false, true))
	if remote and inv.sent().is_empty():
		return
	_say_on(v, "Yola çıkan davetler" if remote else "Yakındaki valiler", 20, GILT, true)
	var near := _grid(v, "Near", 3)
	for x in inv.sent():
		var who: String = x["name"]
		var back := "TakeBack:" + who
		_key(_tile(near, "Sent_" + who.replace(" ", "_"), _cloth(GameState.banner_of(who), Vector2(62, 84)), who, "Cevap bekleniyor", 190, true, func():
			a.run(back, func(): return await inv.take_back(who), "Davet geri alındı.", true), DIM, "", 38.0), "Emin misin?" if a.armed(back) else "Geri al", Paper.NAVY)
	if remote:
		return
	for c in inv.candidates(12 if all_near else 6):
		var owner: String = c["owner"]
		var word: String = inv.chance_word(c["chance"])
		_key(_tile(near, "Near_" + owner.replace(" ", "_"), _cloth(GameState.banner_of(owner), Vector2(62, 84)), owner, word, 190, false, func():
			a.run("Invite:" + owner, func(): return await inv.invite(owner), "%s davet edildi." % owner, false), GOOD if int(c["chance"]) >= 65 else BAD if int(c["chance"]) <= 0 else DIM, "", 38.0), "Davet et")
	v.add_child(press("MoreNear", "Daha az göster" if all_near else "Daha uzaktakiler", false, func():
		a._all_near = not a._all_near
		d._rebuild(), 50, true))

# --- Other alliances ----------------------------------------------------------------------------

## All of them as a wall of sancaks, the strongest first.
func wall(body: Control, rows: Array, mine: String, ranked: bool) -> void:
	var v := _board(body, "Alliances", "İttifakların sancakları")
	if rows.is_empty():
		_say_on(v, "Aranan ittifak bulunamadı.", 20, DIM)
		return
	var grid := _grid(v, "Wall", 3)
	var place := 0
	for x in rows:
		place += 1
		var id: String = x["id"]
		var full: bool = int(x["members"]) >= int(x.get("capacity", a.al().CAP))
		var t := _tile(grid, "Alliance_" + id, _cloth(a.al().banner_of(x), Vector2(84, 114)), x["name"], "%d/%d  ·  %s" % [x["members"], x.get("capacity", a.al().CAP), "dolu" if full else "kapı açık" if x["open"] else "başvuru"],
			188, id == mine, func(): a._go(id), GOOD if x["open"] and not full else DIM)
		if ranked:
			t.add_child(_rank_plate(place))

func _rank_plate(place: int) -> Label:
	var l := UiTheme.label(str(place), 20, Color("2b1a08") if place <= 3 else LIGHT, UiTheme.title_font())
	var face: Color = MEDALS[place - 1] if place <= 3 else Color("3a5470")
	l.add_theme_stylebox_override("normal", UiTheme.box(face, face.lightened(0.4), 1, 8))
	l.position = Vector2(6, 6)
	l.size = Vector2(30, 30)
	l.custom_minimum_size = Vector2(30, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
