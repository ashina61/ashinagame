extends RefCounted
## Ulak, the messenger: everything that comes to the player in one place. Battle reports, what the
## spies saw, the letters, and the private talks with other lords (core/sohbet.gd), the newest first,
## day by day. A tap on a card opens it; a private talk opens over the page (chat_panel.gd).
## Drawn with the parts of tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Bars := preload("res://scripts/ui/bars.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const SEAL := preload("res://assets/ui/bar/muhur.webp")
const FIELDS := {"sea": preload("res://assets/map/savas/deniz_an.webp"), "wall": preload("res://assets/map/savas/kusatma.webp"), "field": preload("res://assets/map/savas/meydan.webp")}
const MOST := 40       # cards drawn at once
const WHAT := {"all": "%d kayıt silinsin mi?", "letter": "%d mektup silinsin mi?", "battle": "%d savaş raporu silinsin mi?", "spy": "%d hafiye raporu silinsin mi?"}

var p: RefCounted   # tall_pages.gd
var _armed := []       # the ids of what is to be thrown away at the second tap
var _more := false

func _init(pages: RefCounted) -> void:
	p = pages

func forget() -> void:
	_armed = []

# --- The list --------------------------------------------------------------------------------

## New things under one heading: "all", "letter", "battle", "spy".
static func fresh(what := "all") -> int:
	var n := GameState.reports.filter(func(r): return not r.get("read", false) and (what == "all" or GameState.report_group(r) == what)).size()
	return n + (GameState.talk.unread(GameState.talk.PRIVATE) if what in ["all", "letter"] else 0)

func list(body: Control) -> void:
	var d: Control = p.d
	d.title_label.text = "Ulak"
	var now: String = d._report_filter
	var tabs := []
	for t in [["all", "Hepsi", Bars.icon("bar:rapor")], ["letter", "Mektup", SEAL], ["battle", "Savaş", UiTheme.icon("harp")], ["spy", "Hafiye", UiTheme.icon("hafiye")]]:
		var n := fresh(t[0])
		tabs.append([t[0], t[1], t[2], str(mini(n, 99)) if n > 0 else ""])
	d._alliance.art.tabs(body, tabs, now, func(id: String):
		forget()
		_more = false
		d._report_filter = id
		d._rebuild())
	var all := _gather(now)
	_keys(body, now, all)
	if all.is_empty():
		_nothing(body, now)
	var day := ""
	for x in all.slice(0, 200 if _more else MOST):
		var this := _day(x["at"])
		if this != day:
			day = this
			_day_line(body, day)
		if x.has("talk"):
			_talk_card(body, x["talk"])
		else:
			_report_card(body, x["report"], x["i"])
	if all.size() > MOST and not _more:
		p._add(body, p._btn("More", "Daha eskileri göster (%d)" % (all.size() - MOST), false, func():
			_more = true
			d._rebuild(), 56))
	if now == "letter":
		_neighbours(body)
	# A word that comes while the page is open. Reports redraw it by themselves.
	var was := _talks_sign()
	p._live(func():
		if _talks_sign() != was:
			d._rebuild.call_deferred())

func _talks_sign() -> String:
	return str(GameState.talk.partners().map(func(x): return [x["name"], x["last"]["at"], x["unread"]]))

## Reports and private talks of a tab, the newest first: {"at", "report", "i"} or {"at", "talk"}.
func _gather(now: String) -> Array:
	var out := []
	for i in GameState.reports.size():
		var r: Dictionary = GameState.reports[i]
		if now == "all" or GameState.report_group(r) == now:
			out.append({"at": float(r["time"]), "report": r, "i": i})
	if now in ["all", "letter"]:
		for x in GameState.talk.partners():
			out.append({"at": float(x["last"]["at"]), "talk": x})
	out.sort_custom(func(a, b): return a["at"] > b["at"])
	return out

static func _day(t: float) -> String:
	var bias: float = Time.get_time_zone_from_system()["bias"] * 60.0
	var days := floori((GameState.now() + bias) / 86400.0) - floori((t + bias) / 86400.0)
	return "Bugün" if days <= 0 else "Dün" if days == 1 else "%d gün önce" % days if days < 7 else "Daha eski"

func _day_line(body: Control, text: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p._add(body, h)
	for i in 3:
		if i == 1:
			h.add_child(UiTheme.label(text, 20, Paper.HEAD, UiTheme.title_font()))
			continue
		var rule := ColorRect.new()
		rule.color = Color("cfb27a")
		rule.custom_minimum_size = Vector2(0, 2)
		rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(rule)

## How many are new, and the two small keys: all read, all away.
func _keys(body: Control, now: String, all: Array) -> void:
	if all.is_empty():
		return
	var d: Control = p.d
	var row := HBoxContainer.new()
	row.name = "Keys"
	row.add_theme_constant_override("separation", 8)
	p._add(body, row)
	var n := fresh(now)
	var says: Label = p._text(WHAT[now] % _armed.size() if not _armed.is_empty() else "%d yeni haber" % n if n > 0 else "Hepsi okundu", 21, Paper.RED if not _armed.is_empty() or n > 0 else Paper.MUTED, true)
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(says)
	var keys := []
	if not _armed.is_empty():
		keys = [["Keep", "Vazgeç", forget], ["ClearAll", "Evet, sil", func():
			var ids := _armed
			forget()
			d.notice.emit("%d kayıt silindi" % GameState.delete_reports(ids), false)]]
	else:
		if n > 0:
			keys.append(["AllRead", "Hepsini okudum", func():
				GameState.mark_reports_read(now)
				if now in ["all", "letter"]:
					for x in GameState.talk.partners():
						GameState.talk.seen(GameState.talk.with(x["name"]))])
		# The private talks are thrown away one by one, in the talk itself.
		if all.any(func(x): return x.has("report")):
			keys.append(["ClearAll", "Temizle", func(): _armed = all.filter(func(x): return x.has("report")).map(func(x): return x["report"]["id"])])
	for k in keys:
		var b: Button = p._btn(k[0], k[1], false, func():
			k[2].call()
			d._rebuild(), 50)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.custom_minimum_size.x = 196 if k[0] == "AllRead" else 124
		b.add_theme_font_size_override("font_size", 19)
		if not _armed.is_empty() and k[0] == "ClearAll":
			Paper.paint(b, Paper.RED)
		row.add_child(b)

func _nothing(body: Control, now: String) -> void:
	var v: VBoxContainer = p._card(body, "Nothing", false, 6)
	var pic: TextureRect = p._pic(preload("res://assets/ui/iznik_07/guvercin.webp"), 132)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	var words: Array = {"letter": ["Sana mektup yok", "Aşağıdan bir komşunu seç, ilk selamı sen yolla."], "battle": ["Kılıçlar kınında", "Seferlerinin ve savunmalarının haberi buraya düşer."],
		"spy": ["Hafiyeler suskun", "Bir şehre hafiye sokarsan gördükleri buraya düşer."]}.get(now, ["Posta güvercini boş döndü", "Savaşların, hafiyelerin ve sana yazanların haberi buraya düşer."])
	for w in [[words[0], 25, Paper.HEAD, true], [words[1], 20, Paper.MUTED, false]]:
		var l: Label = p._text(w[0], w[1], w[2], w[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)

## One card of the list: a picture, three lines, the time; lit while it has not been read.
func _entry(body: Control, node_name: String, face: Control, tone: Color, kind: String, title: String, words: String, at: float, unread: int, does: Callable) -> VBoxContainer:
	var card := PanelContainer.new()
	card.name = node_name
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var look := Paper.card()
	look.bg_color = Color("fffdf6") if unread > 0 else Color("f8eed6")
	look.border_color = tone if unread > 0 else Paper.CARD_EDGE
	look.border_width_left = 7
	look.border_blend = false
	look.content_margin_left = 12
	look.content_margin_top = 9
	look.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", look)
	p._add(body, card)
	var h: HBoxContainer = p._line(card, 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(face)
	var c: VBoxContainer = p._column(h, -4)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top: HBoxContainer = p._line(c, 8)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k := _one(kind, 17, tone, true)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(k)
	top.add_child(UiTheme.label(clock(at), 17, Paper.MUTED))
	if unread > 0:
		var dot := UiTheme.label(str(mini(unread, 99)) if unread > 1 else "", 15, Color.WHITE, UiTheme.bold_font())
		dot.name = "Fresh"
		dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var red := UiTheme.box(Paper.RED, Color.TRANSPARENT, 0, 9)
		red.content_margin_left = 5
		red.content_margin_right = 5
		red.content_margin_top = 0
		red.content_margin_bottom = 0
		dot.add_theme_stylebox_override("normal", red)
		dot.custom_minimum_size = Vector2(16, 16) if unread < 2 else Vector2(24, 20)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if unread < 2:
			dot.clip_text = true
			dot.add_theme_font_size_override("font_size", 6)
		top.add_child(dot)
	c.add_child(_one(title, 23, Paper.HEAD, true))
	if words != "":
		c.add_child(_one(words, 19, Paper.INK if unread > 0 else Paper.MUTED, false))
	p.tap(card, does)
	return c

func _one(text: String, size: int, color: Color, bold: bool) -> Label:
	var l := UiTheme.label(text, size, color, UiTheme.bold_font() if bold else null)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Room for the dots of Ö and İ, which stand over the line.
	var room := StyleBoxEmpty.new()
	room.content_margin_top = 4
	l.add_theme_stylebox_override("normal", room)
	return l

static func clock(t: float) -> String:
	var ago := int(GameState.now() - t)
	if ago < 3600:
		return GameState.format_ago(ago)
	var x := Time.get_datetime_dict_from_unix_time(int(t + Time.get_time_zone_from_system()["bias"] * 60))
	return "%02d:%02d" % [x["hour"], x["minute"]] if _day(t) in ["Bugün", "Dün"] else "%d.%02d" % [x["day"], x["month"]]

func _talk_card(body: Control, x: Dictionary) -> void:
	var last: Dictionary = x["last"]
	var town := String(x["to"].get("name", ""))
	_entry(body, "Talk", _cloth(x["name"], true), Color("23713c"), "Özel mesaj", x["name"] if town in ["", x["name"]] else "%s · %s" % [x["name"], town],
		("Sen: " if last["me"] else "") + String(last["text"]), float(last["at"]), x["unread"], func(): p.d.talk_wanted.emit(GameState.talk.with(x["name"])))

func _report_card(body: Control, r: Dictionary, i: int) -> void:
	var d: Control = p.d
	var group: String = GameState.report_group(r)
	var won: bool = r.get("won", false)
	var unread := 0 if r.get("read", false) else 1
	var open := func(): d.open_report(r["id"])
	var node_name := "Report_%d" % i
	match group:
		"letter":
			_entry(body, node_name, _cloth(r.get("from", ""), false), Paper.HEAD, "Mektup · %s" % r.get("from", ""), r.get("title", "Mektup"), r.get("text", ""), float(r["time"]), unread, open)
		"spy":
			var saw := _saw(r)
			_entry(body, node_name, p._framed(UiTheme.icon("hafiye"), Vector2(72, 72), 5), Color("2c5f86") if won else Paper.RED, "Hafiye · %s" % r.get("owner", ""),
				d.report_title(r).trim_prefix("Hafiye raporu · "), "Vali çok kızdı." if not won else "Şehirde senden haber bekliyor." if r.get("task", "") == "plant" else " · ".join(saw.map(func(s): return "%s: %s" % [s[1], s[2]])),
				float(r["time"]), unread, open)
		_:
			var c := _entry(body, node_name, _field(r), Paper.GREEN if won else Paper.RED, kind_name(r), d.report_title(r), "", float(r["time"]), unread, open)
			_spoils(c, r)

## What it was, in two words.
static func kind_name(r: Dictionary) -> String:
	if r.get("kind", "") in ["pirate_raid", "pirate_defense"]:
		return "Korsan Kalesi"
	if r.get("kind", "") == "defense":
		return {"rising": "Garnizon isyanı", "support": "Müttefike destek", "blockade": "Liman savunması"}.get(r.get("mode", ""), "Şehir savunması")
	return {"occupy": "İşgal seferi", "blockade": "Liman ablukası", "revolt": "Ayaklanma", "harbour": "Limanı kurtarma", "fetih": "Fetih seferi",
		"devriye": "Deniz devriyesi", "hisar": "Hisar akını"}.get(r.get("mode", "raid"), "Eşkıya baskını" if r.get("camp", false) else "Yağma seferi")

## Goods won or lost, with their pictures; or the men lost when there were none.
func _spoils(c: VBoxContainer, r: Dictionary) -> void:
	var defense: bool = r.get("kind", "") == "defense"
	var loot: Dictionary = r.get("loot", {})
	var h: HBoxContainer = p._line(c, 5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.clip_contents = true
	var some: Array = loot.keys().filter(func(k): return int(loot[k]) > 0)
	some.sort_custom(func(a, b): return int(loot[a]) > int(loot[b]))
	for res in some.slice(0, 3):
		h.add_child(p._pic(UiTheme.resource_icon(res), 26))
		h.add_child(UiTheme.label(("-" if defense else "+") + GameState.format_short(int(loot[res])), 19, Paper.RED if defense else Paper.GREEN, UiTheme.bold_font()))
	if some.is_empty():
		var lost := 0
		for fight in [r.get("sea", {}), r.get("land", {})]:
			lost += GameState.Battle.count(fight.get("defender" if defense else "attacker", {}).get("lost", {}))
		var words: String = "Kaybın: %d" % (int(r.get("crew_lost", 0)) if r.has("crew_lost") else lost)
		h.add_child(_one("Kayıpsız" if words == "Kaybın: 0" else words, 19, Paper.MUTED, false))
		h.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL

## The sancak of the one who wrote, with a seal for a letter.
func _cloth(who: String, talks: bool) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(72, 76)
	var cloth: Control = Hanging.make(GameState.banner_of(who), Vector2(54, 74))
	cloth.position = Vector2(4, 1)
	cloth.size = Vector2(54, 74)
	cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(cloth)
	var mark: TextureRect = p._pic(Bars.icon("bar:sohbet") if talks else SEAL, 34)
	mark.position = Vector2(38, 42)
	mark.size = Vector2(34, 34)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(mark)
	return box

## A piece of the battlefield, and over it the cup or the crossed swords.
func _field(r: Dictionary) -> Control:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(72, 76)
	box.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var round_ := UiTheme.box(Color("6b7f86"), Color.TRANSPARENT, 0, 12)
	round_.set_content_margin_all(0)
	box.add_theme_stylebox_override("panel", round_)
	var land: Dictionary = r.get("land", {})
	var sea: bool = land.is_empty()
	var ground := TextureRect.new()
	ground.texture = FIELDS["sea" if sea else "wall" if int(land.get("wall_start", 0)) > 0 or r.get("mode", "") == "hisar" else "field"]
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ground.modulate = Color(0.78, 0.78, 0.8)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ground)
	var mark: TextureRect = p._pic(UiTheme.icon("kupa" if r.get("won", false) else "harp"), 54)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(mark)
	return box

## Those of this island one has not written to yet: their sancaks side by side.
func _neighbours(body: Control) -> void:
	var isl: String = GameState.city.get("island", "")
	var talk: RefCounted = GameState.talk
	var known: Array = talk.partners().map(func(x): return x["name"])
	var near: Array = GameData.island_data(isl).get("neighbors", []).filter(func(n): return not n.get("camp", false) and String(n.get("owner", "")) != "" \
		and not talk.blocked(n["owner"]) and not n["owner"] in known)
	if near.is_empty():
		return
	var v: VBoxContainer = p._card(body, "Neighbours", false, 8)
	p._head(v, "Komşuna mektup yaz", 24)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	for n in near.slice(0, 8):
		var b := Button.new()
		b.name = "Write"
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.set_meta("plain", true)
		b.custom_minimum_size = Vector2(0, 132)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiTheme.box(Color("f3e6c6") if state != "pressed" else Color("e6cf98"), Paper.CARD_EDGE, 1, 12))
		grid.add_child(b)
		var c := VBoxContainer.new()
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		c.add_theme_constant_override("separation", 2)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(c)
		var cloth: Control = Hanging.make(GameState.banner_of(n["owner"]), Vector2(56, 78))
		cloth.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(cloth)
		for w in [[n["owner"], 17, Paper.HEAD, true], [n["city"], 16, Paper.MUTED, false]]:
			var l := _one(w[0], w[1], w[2], w[3])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			c.add_child(l)
		b.pressed.connect(func(): p.d.open_letter({"name": n["city"], "owner": n["owner"], "island": isl, "id": n["spot"], "kind": "neighbor"}))
		p.d._squish(b)

# --- One of them ----------------------------------------------------------------------------------

func one(body: Control) -> void:
	var d: Control = p.d
	var r: Dictionary = {}
	for x in GameState.reports:
		if x["id"] == d._report_id:
			r = x
	if r.is_empty():
		d._mode = "reports"
		list(body)
		return
	d.title_label.text = d.report_title(r)
	match r.get("kind", "raid"):
		"letter": _letter(body, r)
		"spy": _spy(body, r)
		"pirate_raid", "pirate_defense": _pirates(body, r)
		_: p.orderly.report(body, r)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p._add(body, row)
	row.add_child(p._btn("Back", "Ulak'a dön", false, func(): d.open_reports(d._report_filter)))
	var away: Button = p._btn("Delete", "Sil", false, func():
		GameState.delete_report(r["id"])
		d.notice.emit("Silindi", false)
		d.open_reports(d._report_filter))
	away.size_flags_horizontal = Control.SIZE_SHRINK_END
	away.custom_minimum_size.x = 130
	row.add_child(away)

## A letter: who sends it, the sheet itself, his seal at its foot, and the pen to answer.
func _letter(body: Control, r: Dictionary) -> void:
	var d: Control = p.d
	var who: String = r.get("from", "")
	d.title_label.text = "Mektup"
	var sheet: VBoxContainer = p._card(body, "Paper", false, 14)
	var look := Paper.card()
	look.bg_color = Color("fbf3dc")
	look.content_margin_left = 24
	look.content_margin_right = 24
	look.content_margin_top = 20
	look.content_margin_bottom = 18
	sheet.get_parent().add_theme_stylebox_override("panel", look)
	var h: HBoxContainer = p._line(sheet, 16)
	h.add_child(Hanging.make(GameState.banner_of(who), Vector2(78, 108)))
	var c: VBoxContainer = p._column(h, 0)
	c.add_child(p._text(who, 25, Paper.HEAD, true))
	c.add_child(p._text(GameState.format_ago(int(GameState.now() - float(r["time"]))), 18, Paper.MUTED))
	p._head(sheet, r.get("title", "Mektup"), 27).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var words: Label = p._text(r.get("text", ""), 23, Paper.INK)
	words.add_theme_constant_override("line_spacing", 6)
	sheet.add_child(words)
	if r.get("answers", "") != "":
		sheet.add_child(p._text("Senin mektubun: %s" % r["answers"], 19, Paper.MUTED))
	var foot: HBoxContainer = p._line(sheet, 12)
	foot.add_child(p._text("%s hürmetle selam eder." % who, 19, Paper.MUTED))
	foot.add_child(p._pic(SEAL, 92))
	var to := address(who)
	if not to.is_empty():
		p._add(body, p._btn("Answer", "Cevap yaz", true, func(): d.open_letter(to), 66))

## Where an answer goes: {} for those who hold no town.
static func address(who: String) -> Dictionary:
	var known: Dictionary = GameState.talk.address(who)
	if not known.is_empty():
		return known
	for isl in [String(GameState.city.get("island", ""))] + GameData.near_islands(String(GameState.city.get("island", "")), 9):
		for n in GameData.island_data(isl).get("neighbors", []):
			if n.get("owner", "") == who and not n.get("camp", false):
				return {"name": n["city"], "owner": who, "island": isl, "id": n["spot"], "kind": "neighbor"}
	return {}

## What the spy saw: [[icon, name, short, {unit: n} or {good: n} or ""], ...]
func _saw(r: Dictionary) -> Array:
	var town: Dictionary = r.get("town", {})
	var out := []
	for x in [["units", "harp", "Asker"], ["fleet", "gemi", "Donanma"]]:
		if town.has(x[0]):
			out.append([UiTheme.icon(x[1]), x[2], GameState.format_amount(GameState.Battle.count(town[x[0]])) if not town[x[0]].is_empty() else "yok", town[x[0]]])
	if town.has("wall"):
		out.append([UiTheme.icon("insa"), "Sur", "seviye %d" % int(town["wall"]), {}])
	if town.has("stock"):
		var sum := 0
		for res in town["stock"]:
			sum += int(town["stock"][res])
		out.append([UiTheme.icon("kaynaklar"), "Ambar", "%s mal" % GameState.format_short(sum), town["stock"]])
	if town.has("intent"):
		out.append([UiTheme.icon("bilgi"), "Vali", p.d.intent_text(town["intent"]), {}])
	return out

func _spy(body: Control, r: Dictionary) -> void:
	var d: Control = p.d
	var won: bool = r.get("won", false)
	var head: VBoxContainer = p._card(body, "Verdict", won)
	var h: HBoxContainer = p._line(head, 14)
	h.add_child(p._framed(UiTheme.icon("hafiye"), Vector2(92, 92)))
	var c: VBoxContainer = p._column(h, 2)
	c.add_child(p._text("Hafiyen yakalandı" if not won else "Hafiyen yerleşti" if r.get("task", "") == "plant" else "Hafiyen haber yolladı", 26, Paper.GREEN if won else Paper.RED, true))
	c.add_child(p._text("%s · %s · seviye %d" % [r["target"], r.get("owner", ""), int(r.get("level", 1))], 20, Paper.INK))
	if not won:
		head.add_child(p._text(("Şehre sızarken yakalandı." if r.get("task", "") == "" else "Görev başında yakalandı.") + " Vali bu işe çok kızdı.", 20, Paper.RED))
	elif r.get("task", "") == "plant":
		head.add_child(p._text("Orada kalıyor ve senden görev bekliyor.", 20, Paper.INK))
	for s in _saw(r) if won else []:
		var v: VBoxContainer = p._card(body, "Saw", false, 8)
		var top: HBoxContainer = p._line(v, 12)
		top.add_child(p._pic(s[0], 46))
		p._head(top, s[1], 24)
		if s[1] != "Vali":
			top.add_child(UiTheme.label(String(s[2]).left(1).to_upper() + String(s[2]).substr(1), 22, Paper.INK, UiTheme.bold_font()))
		else:
			v.add_child(p._text(s[2], 20, Paper.INK))
		if s[3].is_empty():
			continue
		var goods: Control = p._flow(v, 18)
		for id in s[3]:
			var item: HBoxContainer = p._line(goods, 6)
			item.add_child(p._pic(d.unit_picture(id) if s[1] in ["Asker", "Donanma"] else UiTheme.resource_icon(id), 44 if s[1] in ["Asker", "Donanma"] else 34))
			item.add_child(UiTheme.label(GameState.format_amount(int(s[3][id])), 21, Paper.INK, UiTheme.bold_font()))
		if s[1] == "Ambar":
			v.add_child(p._text("Her maldan %s kadarı saklı; ona el sürülemez." % GameState.format_amount(int(r["town"].get("protected", 0))), 19, Paper.MUTED))
	# From what he saw straight to the deed.
	var isl := String(r.get("island", ""))
	if isl != "" and String(r.get("spot", "")) != "" and not GameState.neighbor_at(isl, r["spot"]).is_empty():
		p._add(body, p._btn("Town", "Diplomasi ve görevler", true, func(): d.open_diplomacy(isl, r["spot"]), 64))

func _pirates(body: Control, r: Dictionary) -> void:
	var raid: bool = r["kind"] == "pirate_raid"
	var won: bool = r["won"]
	var head: VBoxContainer = p._card(body, "Verdict", won)
	var h: HBoxContainer = p._line(head, 14)
	h.add_child(p._framed(UiTheme.icon("kupa" if won else "harp"), Vector2(92, 92)))
	var c: VBoxContainer = p._column(h, 2)
	c.add_child(p._text("Zafer!" if won else "Yenilgi", 28, Paper.GREEN if won else Paper.RED, true))
	c.add_child(p._text("%s üstüne korsan baskını" % r["target"] if raid else "%s kaleni bastı" % r["target"], 20, Paper.INK))
	head.add_child(p._text(("%d korsan puanı aldın." % r["stolen"] if won else "Baskın püskürtüldü.") if raid else ("Saldırı püskürtüldü." if won else "%d korsan puanı kaptırdın." % r["stolen"]), 21, Paper.GREEN if won else Paper.RED))
	p._stats(body, "Crews", [
		[UiTheme.icon("piyade"), "Senin tayfan", func(): return str(r["crew_sent"] if raid else r["crew_home"])],
		[UiTheme.icon("harp"), "Onun tayfası", func(): return ("~%d" if raid else "%d") % r["enemy_crew"]],
		[UiTheme.icon("iptal"), "Kaybın", func(): return str(r["crew_lost"])]], 3)
