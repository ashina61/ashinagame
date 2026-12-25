extends RefCounted
## A town in our hands: what it brings, how its people bear it, the governor (vali) who
## rules it for us and what he can be told to do. For a blockaded port the customs alone.
## The rules are in scripts/core/vali.gd; drawn with the parts of tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const Town := preload("res://scripts/town_view.gd")
const GOLD := Color("c9962e")

var p: RefCounted   # tall_pages.gd
var _mission := ""
var _sure := ""

func _init(pages: RefCounted) -> void:
	p = pages

func show_town(mission_id: String) -> void:
	_mission = mission_id
	_sure = ""

func _held() -> Dictionary:
	for m in GameState.missions:
		if m["id"] == _mission and m["phase"] == "station":
			return m
	return {}

func _say(why: String, good: String) -> void:
	p.d.notice.emit(good if why == "" else why, why != "")
	if why == "":
		p.d._rebuild()

func fill(body: Control) -> void:
	var d: Control = p.d
	var m := _held()
	if m.is_empty():
		d.title_label.text = "Elindeki şehirler"
		p._card(body, "Gone").add_child(p._text("Burası artık senin elinde değil.", 22, Paper.MUTED))
		list(body)
		return
	var n := GameState.neighbor_at(m["island"], m["spot"])
	var land: bool = m["kind"] == "occupy"
	d.title_label.text = ("Vali · %s" if land else "Abluka · %s") % n["city"]
	_top(body, m, n, land)
	_income(body, m, land)
	if land:
		if GameState.vali.has(m):
			_people(body, m)
			_choices(body, m, "Vergi", "taxes", "tax", GameState.vali.set_tax, "")
			_choices(body, m, "Yönetim biçimi", "orders_of_state", "order", GameState.vali.set_order, GameState.format_amount(GameState.vali.change_cost(m)))
			_deeds(body, m)
		_governors(body, m)
	_leave(body, m, land)

func _top(body: Control, m: Dictionary, n: Dictionary, land: bool) -> void:
	var v: VBoxContainer = p._card(body, "Town")
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(Hanging.make(GameState.my_banner(), Vector2(92, 128)))
	var c: VBoxContainer = p._column(h, 3)
	p._head(c, n["city"], 28)
	c.add_child(p._text("%s, %s · Seviye %d" % [GameData.island_data(m["island"]).get("name", ""), n["owner"], int(n["level"])], 20, Paper.MUTED))
	var force: Dictionary = m["units"] if land else m["fleet"]
	c.add_child(p._text("%s %s" % [GameState.format_amount(GameState.Battle.count(force)), "asker garnizonda" if land else "savaş gemisi limanın önünde"], 20, Paper.INK, true))
	if land:
		var see: Button = p._btn("Visit", "Şehri gör", true, func(): p.d.visit_wanted.emit(m["island"], m["spot"]))
		Paper.paint(see, Paper.NAVY)
		v.add_child(see)

func _income(body: Control, m: Dictionary, land: bool) -> void:
	var v: VBoxContainer = p._card(body, "Income")
	p._head(v, "Haraç" if land else "Gümrük ve ele geçen mal", 24)
	var row: HFlowContainer = p._flow(v, 16)
	var by := GameState.vali.rate(m)
	for res in by:
		var one: HBoxContainer = p._line(row, 6)
		one.add_child(p._pic(UiTheme.resource_icon(res), 36))
		var words: Label = UiTheme.label("", 21, Paper.INK, UiTheme.bold_font())
		one.add_child(words)
		p._live(func(): words.text = "%s  (+%s/sa)" % [GameState.format_amount(int(GameState.vali.gathered(m, GameState.now()).get(res, 0))), GameState.format_amount(roundi(GameState.vali.rate(m).get(res, 0.0)))])
	if GameState.vali.both(m):
		v.add_child(p._text("Şehir de liman da senin: haraç %%%d fazla." % int(GameData.vali["both_sides_pct"]), 19, Paper.GREEN, true))
	elif land:
		v.add_child(p._text("Limanı da ablukaya alırsan haraç %%%d artar." % int(GameData.vali["both_sides_pct"]), 19, Paper.MUTED))
	else:
		v.add_child(p._text("Limana gelen tüccarların gümrüğü ve yükünün bir kısmı sana kalır. Pay %d saatte bir yazılır." % int(GameData.vali["customs"]["seized_every_hours"]), 19, Paper.MUTED))
	var full: Label = p._text("", 18, Paper.MUTED)
	v.add_child(full)
	var take: Button = p._btn("Collect", "Eve gönder", true, func():
		var got := GameState.vali.collect(m)
		if got.is_empty():
			p.d.notice.emit("Henüz toplanmış bir şey yok", true)
		else:
			Audio.play("reward")
			p.d.notice.emit("Depona girdi: %s" % p.d.cost_text(got), false))
	v.add_child(take)
	p._live(func():
		var have := 0
		var got := GameState.vali.gathered(m, GameState.now())
		for res in got:
			have += int(got[res])
		for res in m.get("cargo", {}):
			have += int(m["cargo"][res])
		full.text = "Gemilerde yer: %s / %s" % [GameState.format_amount(have), GameState.format_amount(GameState.vali.room(m))]
		take.disabled = got.is_empty())

func _people(body: Control, m: Dictionary) -> void:
	var v: VBoxContainer = p._card(body, "People")
	var h: HBoxContainer = p._line(v, 10)
	h.add_child(p._pic(UiTheme.icon("memnuniyet"), 44))
	p._head(h, "Halkın öfkesi", 24)
	var number: Label = UiTheme.label("", 24, Paper.INK, UiTheme.bold_font())
	h.add_child(number)
	var bar: ProgressBar = p._bar(v, 20)
	bar.max_value = 100.0
	var words: Label = p._text("", 20, Paper.INK)
	v.add_child(words)
	p._live(func():
		if not GameState.vali.has(m):
			return
		var now := GameState.vali.unrest(m, GameState.now())
		var per := GameState.vali.unrest_rate(m)
		bar.value = now
		var face := Color("3f8f57") if now < 40.0 else Color("d99a2b") if now < 70.0 else Color("c23b2a")
		if bar.get_meta("face", Color.BLACK) != face:
			bar.set_meta("face", face)
			bar.add_theme_stylebox_override("fill", UiTheme.box(face, face, 0, 7))
		number.text = "%d / 100" % floori(now)
		var left := GameState.vali.rises_at(m) - GameState.now()
		words.text = ("Böyle giderse %s sonra ayaklanırlar: yaklaşık %d asi gelir." % [GameState.format_span(ceili(left)), GameState.vali.rebels(m)]) if left < 1.0e9 \
			else "Halk yatışıyor." if per < 0.0 and now > 0.0 else "Şehir sakin."
		words.add_theme_color_override("font_color", Paper.RED if left < 6 * 3600.0 else Paper.INK))

## One row of cards of which one is on.
func _choices(body: Control, m: Dictionary, title: String, list_id: String, key: String, does: Callable, price: String) -> void:
	p._section(body, title)
	var v: VBoxContainer = p._card(body, "Choice_" + key, false, 6)
	if price != "":
		var cost: HBoxContainer = p._line(v, 6)
		cost.add_child(p._pic(UiTheme.resource_icon("akce"), 30))
		cost.add_child(p._text("Her değişiklik %s akçe tutar ve halkı biraz huzursuz eder." % price, 18, Paper.MUTED))
	var to: Control = v
	if list_id == "taxes":
		to = p._line(v, 8)
	for x in GameData.vali[list_id]:
		var id: String = x["id"]
		var on: bool = m["vali"][key] == id
		var b: Button = p._btn("%s_%s" % [key, id], x["name"], true, func(): _say(does.call(m, id), "Vali'ye haber gitti: %s" % x["name"]), 58)
		Paper.paint(b, Paper.GREEN if on else Paper.NAVY)
		to.add_child(b)
		if x.has("text"):
			v.add_child(p._text(("Şimdi bu düzen var. " if on else "") + String(x["text"]), 18, Paper.GREEN if on else Paper.MUTED))

func _deeds(body: Control, m: Dictionary) -> void:
	p._section(body, "Vali'ye emir ver")
	for x in GameData.vali["deeds"]:
		var id: String = x["id"]
		var v: VBoxContainer = p._card(body, "Deed_" + id, false, 6)
		var h: HBoxContainer = p._line(v, 12)
		h.add_child(p._pic(UiTheme.icon({"ekmek": "memnuniyet", "ambar": "kaynaklar", "asker": "piyade"}.get(id, "divan")), 54))
		var c: VBoxContainer = p._column(h, 1)
		p._head(c, x["name"], 23)
		var about: String = x["text"]
		if id == "asker":
			about = "%d azap garnizona katılır. %s" % [GameState.vali.recruits(m), "Halkın öfkesi 20 artar."]
		elif id == "ambar":
			about += " Halkın öfkesi 30 artar."
		c.add_child(p._text(about, 19, Paper.INK))
		var b: Button = p._btn("Do_" + id, "", true, func(): _say(GameState.vali.deed(m, id), "Emir yerine getirildi: %s" % x["name"]), 56)
		v.add_child(b)
		p._live(func():
			var wait := GameState.vali.deed_wait(m, id)
			var cost := GameState.vali.deed_cost(m, id)
			b.disabled = wait > 0
			b.text = "%s sonra yine" % GameState.format_span(wait) if wait > 0 else ("Emret · %s akçe" % GameState.format_amount(cost) if cost > 0 else "Emret"))

func _governors(body: Control, m: Dictionary) -> void:
	var now: String = m.get("vali", {}).get("who", "")
	p._section(body, "Vali değiştir" if now != "" else "Vali ata")
	if now == "":
		p._add(body, p._text("Vali olmadan şehir yalnız haraç verir. Vali atarsan vergiyi, düzeni ve ambarı sen yönetirsin; ama halkı kollaman gerekir.", 20, Paper.MUTED))
	for x in GameData.vali["valis"]:
		var id: String = x["id"]
		var v: VBoxContainer = p._card(body, "Vali_" + id, id == now, 6)
		var h: HBoxContainer = p._line(v, 12)
		h.add_child(p._framed(load("res://assets/ui/emblems/%s.webp" % {"defterdar": "anahtar", "muhafiz": "migfer", "kadi": "kitap"}[id]), Vector2(84, 84)))
		var c: VBoxContainer = p._column(h, 2)
		p._head(c, x["name"], 24)
		c.add_child(p._text(x["text"], 19, Paper.INK))
		if id == now:
			v.add_child(p._text("Görevde", 21, Paper.GREEN, true))
			continue
		var b: Button = p._btn("Post_" + id, "Ata · %s akçe" % GameState.format_amount(GameState.vali.post_cost(m)), true, func(): _say(GameState.vali.post(m, id), "%s göreve başladı" % x["name"]), 56)
		v.add_child(b)

func _leave(body: Control, m: Dictionary, land: bool) -> void:
	var b: Button = p._btn("Recall", "Emin misin?" if _sure == m["id"] else "Orduyu geri çağır" if land else "Ablukayı kaldır", true, func():
		if _sure != m["id"]:
			_sure = m["id"]
			p.d._rebuild()
			return
		_sure = ""
		if GameState.recall_station(m["id"]):
			p.d.notice.emit("Birlikler toplananlarla eve dönüyor", false)
			p.d.close())
	Paper.paint(b, Paper.RED)
	p._add(body, b)

## All towns and ports in our hands as cards; also on the page of our own cities.
func list(body: Control) -> void:
	var all := GameState.vali.holdings()
	if all.is_empty():
		return
	p._section(body, "İşgal ve abluka altındaki şehirler")
	for m in all:
		var n := GameState.neighbor_at(m["island"], m["spot"])
		var land: bool = m["kind"] == "occupy"
		var v: VBoxContainer = p._card(body, "Held_" + m["id"], false, 6)
		var h: HBoxContainer = p._line(v, 12)
		h.add_child(p._framed(UiTheme.icon("sancak" if land else "gemi"), Vector2(76, 76)))
		var c: VBoxContainer = p._column(h, 1)
		p._head(c, n.get("city", "?"), 23)
		c.add_child(p._text("%s · %s" % [GameData.island_data(m["island"]).get("name", ""), "işgal" if land else "abluka"], 19, Paper.MUTED))
		var state: Label = p._text("", 19, Paper.INK)
		c.add_child(state)
		p._live(func():
			var line := "Toplanan %s akçe" % GameState.format_amount(GameState.tribute_of(m))
			if land:
				line += " · öfke %d" % floori(GameState.vali.unrest(m, GameState.now())) if GameState.vali.has(m) else " · vali yok"
			state.text = line)
		var row: HBoxContainer = p._line(v, 8)
		var id: String = m["id"]
		row.add_child(p._btn("Govern", "Yönet", true, func(): p.d.open_governor(id), 56))
		if land:
			var see: Button = p._btn("Visit", "Şehri gör", true, func(): p.d.visit_wanted.emit(m["island"], m["spot"]), 56)
			Paper.paint(see, Paper.NAVY)
			row.add_child(see)
