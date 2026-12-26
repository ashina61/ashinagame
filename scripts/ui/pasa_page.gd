extends RefCounted
## Paşalar: the hall with a niche for each at court, prisoners, the one whose heart is sought and
## the others who are not here yet; the page of one of them (loyalty, skills, town, retirement) or of
## a stranger (what he asks); and the row of faces on the expedition page. Rules: scripts/core/pasa.gd; parts: tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const State := preload("res://scripts/ui/state_page.gd")
const WORDS := {"attack_pct": "Kara saldırısı", "armor": "Zırh", "morale": "Maneviyat", "wall_damage_pct": "Sura hasar", "powder_pct": "Barut gücü",
	"naval_attack_pct": "Deniz saldırısı", "naval_armor": "Gemi zırhı", "unit_cost_pct": "Asker bedeli", "mercy_pct": "Kurtulan yaralı"}
const PLAIN := ["happiness", "morale", "armor", "naval_armor"]

var p: RefCounted   # tall_pages.gd
var _who := ""
var _sure := false
const HALL_HIGH := 238.0
const BAD := Color("e0563c")
const FAIR := Color("e8b23c")
const GOOD := Color("4fbf6a")

func _init(pages: RefCounted) -> void:
	p = pages

func show_one(id: String) -> void:
	if id != _who:
		p.d.scroll.scroll_vertical = 0
	_who = id
	_sure = false

func _court() -> RefCounted:
	return GameState.pashas

static func words(effects: Dictionary, times := 1) -> String:
	var out := []
	for key in effects:
		var v := int(effects[key]) * times
		out.append("%s %s%s%d" % [WORDS.get(key, State.EFFECTS.get(key, key)), "+" if v > 0 else "−", "" if key in PLAIN else "%", absi(v)])
	return ", ".join(out)

func _done(why: String, good: String) -> void:
	p.d.notice.emit(good if why == "" else why, why != "")
	if why == "":
		Audio.play("build", -6.0)
	p.d._rebuild()

func fill(body: Control) -> void:
	if _who != "" and _court().def(_who).is_empty():
		_who = ""
	if _who != "" and _court().of(_who).is_empty():
		_stranger(body, _who)
	elif _who != "":
		_one(body, _court().of(_who))
	else:
		_all(body)

func _face(id: String, side: int) -> TextureRect:
	var t: TextureRect = p._pic(_court().face(id), side)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return t

# --- The court ------------------------------------------------------------------------

func _all(body: Control) -> void:
	var court := _court()
	p.d.title_label.text = "Paşalar"
	_hall(body)
	if not court.captive.is_empty():
		_prisoner(body)
	for x in court.list:
		if not x["held"].is_empty():
			_ours_held(p._card(body, "Held_" + x["id"], true, 8), x, true)
	if court.seeking != "":
		p._section(body, "Gönlünü kazanıyorsun")
		_sought(body, court.seeking)
	p._section(body, "Namı duyulanlar")
	if court.list.is_empty() and court.seeking == "":
		p._add(body, p._text("Paşa yalnız parayla gelmez. Birini seç, istediğini yap, gönlünü kazan, sonra karşılama bedelini öde; ordunun başına geçsin ya da şehrini yönetsin.", 20, Paper.INK, true))
	var grid := GridContainer.new()
	grid.name = "Strangers"
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	p._add(body, grid)
	var others: Array = court.rules["who"].keys().filter(func(id): return court.of(id).is_empty() and id != court.seeking)
	others.sort_custom(func(a, b): return int(court.def(a)["from"]) < int(court.def(b)["from"]))
	for id in others:
		_far(grid, id)

func _show(id: String) -> void:
	show_one(id)
	p.d._open("pashas")

## The hall of the Divan: five niches under arches, a paşa or a lock in each.
func _hall(body: Control) -> void:
	var court := _court()
	var hall := Control.new()
	hall.name = "Hall"
	hall.custom_minimum_size = Vector2(0, HALL_HIGH)
	hall.mouse_filter = Control.MOUSE_FILTER_PASS
	p._add(body, hall)
	hall.draw.connect(_draw_hall.bind(hall))
	var places: int = court.rules["slots"].size()
	for i in places:
		var seat := Control.new()
		seat.mouse_filter = Control.MOUSE_FILTER_PASS
		hall.add_child(seat)
		hall.resized.connect(func():
			var w := (hall.size.x - 20.0) / places
			seat.position = Vector2(10.0 + i * w, 0)
			seat.size = Vector2(w, HALL_HIGH))
		if i < court.list.size():
			_sitting(seat, court.list[i])
		elif i < court.slots():
			_hollow(seat, "sancak", "Boş yer", 1.0)
		else:
			_hollow(seat, "kilit", "Divanhane\n%d. seviye" % int(court.rules["slots"][i]), 0.75)

func _draw_hall(hall: Control) -> void:
	var places: int = _court().rules["slots"].size()
	var all := Rect2(Vector2.ZERO, hall.size)
	hall.draw_style_box(UiTheme.box(Color("6d2a22"), Color("d9a441"), 3, 18), all)
	var w := (hall.size.x - 20.0) / places
	for i in places:
		var mid := 10.0 + (i + 0.5) * w
		var half := w * 0.5 - 6.0
		# A pointed arch: the wall lies deeper and darker behind it.
		var line := PackedVector2Array([Vector2(mid - half, hall.size.y - 14.0)])
		for k in 13:
			var u := k / 12.0
			line.append(Vector2(mid - half + half * u, 74.0 - 56.0 * sin(u * PI * 0.5) - 6.0 * pow(u, 6.0)))
		for k in range(11, -1, -1):
			var u := k / 12.0
			line.append(Vector2(mid + half - half * u, 74.0 - 56.0 * sin(u * PI * 0.5) - 6.0 * pow(u, 6.0)))
		line.append(Vector2(mid + half, hall.size.y - 14.0))
		var shade := PackedColorArray()
		for v in line:
			shade.append(Color("0d2a33").lerp(Color("1d5560"), clampf(v.y / hall.size.y, 0.0, 1.0)))
		hall.draw_polygon(line, shade)
		var round_ := line.duplicate()
		round_.append(line[0])
		hall.draw_polyline(round_, Color("3a1510"), 6.0, true)
		hall.draw_polyline(round_, Color("e2b75c"), 2.5, true)

func _sitting(seat: Control, x: Dictionary) -> void:
	var court := _court()
	var id: String = x["id"]
	var b := Button.new()
	b.name = "Pasha_" + id
	b.focus_mode = Control.FOCUS_NONE
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.set_meta("plain", true)
	b.pressed.connect(_show.bind(id))
	seat.add_child(b)
	var v := _stack(seat, 34.0)
	var face := _face(id, 96)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	face.modulate = Color(0.55, 0.55, 0.6) if not x["held"].is_empty() else Color.WHITE
	v.add_child(face)
	_words(v, court.def(id)["name"].trim_suffix(" Paşa"), 17, Color("ffe6ae"))
	_words(v, "Seviye %d" % x["level"], 16, Color.WHITE)
	var hold := MarginContainer.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		hold.add_theme_constant_override("margin_" + side, 14)
	v.add_child(hold)
	_heart(hold, x, 10)
	if int(x["points"]) > 0:
		var dot := UiTheme.label(str(int(x["points"])), 17, Color.WHITE, UiTheme.bold_font())
		dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dot.custom_minimum_size = Vector2(30, 28)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.add_theme_stylebox_override("normal", UiTheme.box(Color("2f8f4e"), Color("f3d9a0"), 2, 14))
		dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		dot.offset_left = 18
		dot.offset_right = 48
		dot.offset_top = 32
		dot.offset_bottom = 60
		seat.add_child(dot)

func _hollow(seat: Control, icon: String, text: String, strong: float) -> void:
	var v := _stack(seat, 74.0)
	var pic: TextureRect = p._pic(UiTheme.icon(icon), 48)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.modulate = Color(1, 1, 1, strong)
	v.add_child(pic)
	_words(v, text, 16, Color("e9d6ae"))

func _stack(seat: Control, top: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 8
	v.offset_right = -8
	v.offset_top = top
	v.offset_bottom = -18
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seat.add_child(v)
	return v

func _words(to: Control, text: String, size: int, color: Color) -> Label:
	var l := UiTheme.label(text, size, color, UiTheme.bold_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_meta("skinned", true)
	l.add_theme_constant_override("line_spacing", -4)
	to.add_child(l)
	return l

## His loyalty as a bar that turns from red to gold to green.
func _heart(to: Control, x: Dictionary, high: int) -> ProgressBar:
	var bar: ProgressBar = p._bar(to, high)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.name = "Heart"
	p._live(func():
		bar.value = float(x["loyal"]) / 100.0
		var tone := BAD if _court().sulking(x) else FAIR if float(x["loyal"]) < 50.0 else GOOD
		bar.add_theme_stylebox_override("fill", UiTheme.box(tone, tone.darkened(0.25), 1, high / 2)))
	return bar

## One of theirs in our hands: three ways.
func _prisoner(body: Control) -> void:
	var court := _court()
	var c: Dictionary = court.captive
	var def: Dictionary = court.def(c["id"])
	var v: VBoxContainer = p._card(body, "Captive", true, 8)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(_face(c["id"], 104))
	var col: VBoxContainer = p._column(h, 3)
	p._head(col, "Esirin: " + def["name"], 23)
	col.add_child(p._text("%s şehrinde yakalandı. %s" % [c["town"], words(def["effects"])], 19, Paper.INK))
	var ends: Label = p._text("", 18, Paper.MUTED)
	col.add_child(ends)
	p._live(func(): ends.text = "%s içinde karar vermezsen adamları yarı fidyeyle alır." % GameState.format_span(int(float(c["until"]) - GameState.now())))
	v.add_child(p._btn("Sell", "Fidyeye ver · +%s akçe" % GameState.format_amount(c["ransom"]), true, func(): _done(court.sell_captive(), "Fidye hazineye girdi"), 58))
	var row: HBoxContainer = p._line(v, 10)
	row.add_child(p._btn("Free", "Azat et", false, func(): _done(court.free_captive(), "%s iyiliğini unutmayacak" % def["name"]), 58))
	var take: Button = p._btn("Enlist", "Hizmetine al", false, func(): _done(court.enlist_captive(), "%s gönülsüz de olsa hizmetinde" % def["name"]), 58)
	row.add_child(take)
	var why: Label = p._text("", 18, Paper.MUTED)
	v.add_child(why)
	p._live(func():
		var no: String = court.check_enlist()
		take.disabled = no != ""
		why.text = "Azat edersen gönlünü kazanman çok kolaylaşır." + (" Hizmete almak için: " + no if no != "" else " Hizmete alırsan %s akçe ister, gönülsüz başlar." % GameState.format_amount(court.hire_cost())))

## One of ours in their dungeon.
func _ours_held(v: Control, x: Dictionary, face: bool) -> void:
	var court := _court()
	var h: HBoxContainer = p._line(v, 14)
	if face:
		h.add_child(_face(x["id"], 92))
	var col: VBoxContainer = p._column(h, 3)
	p._head(col, "%s esir" % court.def(x["id"])["name"], 23)
	var l: Label = p._text("", 19, Paper.RED, true)
	col.add_child(l)
	p._live(func():
		if not x["held"].is_empty():
			l.text = "%s zindanında. O şehri alırsan kurtulur; yoksa %s sonra kaçıp kırgın döner." % [x["held"]["town"], GameState.format_span(int(float(x["held"]["until"]) - GameState.now()))])
	var row: HBoxContainer = p._line(v, 10)
	row.add_child(p._btn("Ransom", "Fidye · %s akçe" % GameState.format_amount(court.ransom_cost(x)), true, func(): _done(court.ransom(x["id"]), "%s döndü" % court.def(x["id"])["name"]), 58))
	row.add_child(p._btn("Map", "Şehre git", false, func(): p.d.town_target.emit(x["held"]["island"], x["held"]["spot"]), 58))

## The one whose heart is sought: what he said, his deeds, and the door when all is done.
func _sought(body: Control, id: String) -> void:
	var court := _court()
	var def: Dictionary = court.def(id)
	var v: VBoxContainer = p._card(body, "Sought", court.ready(id), 10)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(_face(id, 118))
	var c: VBoxContainer = p._column(h, 3)
	p._head(c, def["name"], 24)
	c.add_child(p._text("“%s”" % def["say"], 20, Paper.INK, true))
	c.add_child(p._text(def["trait"] + ": " + words(def["effects"]), 19, Paper.GREEN, true))
	_deeds(v, id)
	if court.ready(id):
		var go: Button = p._btn("Hire", "Divanına al · %s akçe" % GameState.format_amount(court.hire_cost()), true, func(): _welcome(id), 62)
		v.add_child(go)
		_why(v, go, func(): return court.check_hire(id))

func _why(v: Control, go: Button, asks: Callable) -> void:
	var why: Label = p._text("", 18, Paper.RED, true)
	v.add_child(why)
	p._live(func():
		why.text = asks.call()
		why.visible = why.text != ""
		go.disabled = why.visible)

func _welcome(id: String) -> void:
	var why: String = _court().hire(id)
	_done(why, "%s divanına katıldı!" % _court().def(id)["name"])
	if why == "":
		p.d.pasha_joined.emit(id)

func _deeds(v: Control, id: String) -> void:
	var court := _court()
	for i in court.deeds(id).size():
		var deed: Dictionary = court.deeds(id)[i]
		var need := int(deed["need"])
		var h: HBoxContainer = p._line(v, 10)
		h.name = "Deed_%d" % i
		var sign_: TextureRect = p._pic(UiTheme.icon("onay"), 40)
		h.add_child(sign_)
		var c: VBoxContainer = p._column(h, 2)
		c.add_child(p._text(String(deed["text"]).format({"n": GameState.format_amount(need)}), 20, Paper.INK, true))
		var line: HBoxContainer = p._line(c, 10)
		var bar: ProgressBar = p._bar(line, 16)
		var l: Label = UiTheme.label("", 18, Paper.MUTED, UiTheme.bold_font())
		line.add_child(l)
		p._live(func():
			var have := int(court.done(id)[i])
			bar.value = float(have) / need
			l.text = "%s / %s" % [GameState.format_amount(have), GameState.format_amount(need)]
			sign_.modulate = Color.WHITE if have >= need else Color(0.45, 0.4, 0.35, 0.35))

## One who is not here yet: his face, what he is known for, how far we are with him.
func _far(grid: Control, id: String) -> void:
	var court := _court()
	var def: Dictionary = court.def(id)
	var open: bool = court.check_seek(id) == ""
	var b: Button = p._tile("Stranger_" + id, court.face(id), def["name"].trim_suffix(" Paşa"), false, 208)
	b.pressed.connect(_show.bind(id))
	var v: VBoxContainer = b.get_node("Face")
	var pic: TextureRect = v.get_child(0)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.modulate = Color.WHITE if open else Color(0.42, 0.4, 0.42)
	var l := UiTheme.label(def["trait"] if open else "Divanhane %d" % int(def["from"]), 17, Paper.GREEN if open else Paper.MUTED, UiTheme.bold_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	if court.progress(id) > 0.0:
		p._bar(v, 10).value = court.progress(id)
	if not open:
		var lock: TextureRect = p._pic(UiTheme.icon("kilit"), 46)
		lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		lock.offset_left = -23
		lock.offset_right = 23
		lock.offset_top = 50
		lock.offset_bottom = 96
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock)
	grid.add_child(b)

func _stranger(body: Control, id: String) -> void:
	var court := _court()
	var def: Dictionary = court.def(id)
	p.d.title_label.text = def["name"]
	var v: VBoxContainer = p._card(body, "Hero", true, 8)
	var h: HBoxContainer = p._line(v, 16)
	h.add_child(_face(id, 150))
	var c: VBoxContainer = p._column(h, 4)
	p._head(c, def["trait"], 28)
	c.add_child(p._text(words(def["effects"]), 20, Paper.GREEN, true))
	c.add_child(p._text(def["about"], 19, Paper.INK))
	var say: Label = p._text("“%s”" % def["say"], 23, Paper.HEAD, true)
	say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(say)
	if court.gone.has(id):
		v.add_child(p._text("Bir zamanlar yanındaydı; dönerse %d. seviyeden devam eder." % court.gone[id], 19, Paper.MUTED, true))
	if id in court.friends:
		v.add_child(p._text("Onu azat ettin, iyiliğini unutmadı.", 19, Paper.GREEN, true))
	p._section(body, "Gönlü nasıl kazanılır")
	var w: VBoxContainer = p._card(body, "Asks", false, 12)
	_deeds(w, id)
	if court.seeking == id:
		if court.ready(id):
			var go: Button = p._btn("Hire", "Divanına al · %s akçe" % GameState.format_amount(court.hire_cost()), true, func(): _welcome(id), 62)
			w.add_child(go)
			_why(w, go, func(): return court.check_hire(id))
		else:
			w.add_child(p._text("Haberin ona ulaştı; yaptıkların kulağına gidiyor.", 19, Paper.MUTED, true))
	else:
		var go: Button = p._btn("Seek", "Haber sal", true, func(): _done(court.seek(id), "%s artık seni izliyor" % def["name"]), 62)
		w.add_child(go)
		_why(w, go, func(): return court.check_seek(id))
		w.add_child(p._text("Aynı anda bir paşa seni izler. " + ("%s için yaptıkların silinmez, sonra kaldığın yerden sürer." % court.def(court.seeking)["name"] if court.seeking != "" else "Haber saldıktan sonra yaptıkların sayılır."), 18, Paper.MUTED))
	p._add(body, p._btn("Back", "Bütün paşalar", false, _show.bind("")))

func _learning(to: Control, x: Dictionary) -> void:
	var court := _court()
	var h: HBoxContainer = p._line(to, 10)
	var bar: ProgressBar = p._bar(h, 16)
	var l: Label = UiTheme.label("", 17, Paper.MUTED)
	h.add_child(l)
	p._live(func():
		var top: bool = int(x["level"]) >= int(court.rules["max_level"])
		bar.value = 1.0 if top else float(x["xp"]) / court.need(x["level"])
		l.text = "en üst seviye" if top else "%s / %s tecrübe" % [GameState.format_amount(int(x["xp"])), GameState.format_amount(int(court.need(x["level"])))])

# --- One of them -------------------------------------------------------------------------

func _one(body: Control, x: Dictionary) -> void:
	var court := _court()
	var id: String = x["id"]
	var def: Dictionary = court.def(id)
	p.d.title_label.text = def["name"]
	var v: VBoxContainer = p._card(body, "Hero", true, 8)
	var h: HBoxContainer = p._line(v, 16)
	h.add_child(_face(id, 150))
	var c: VBoxContainer = p._column(h, 4)
	p._head(c, "Seviye %d" % x["level"], 28)
	c.add_child(p._text(def["trait"] + ": " + words(def["effects"]), 20, Paper.GREEN, true))
	c.add_child(p._text(def["about"], 19, Paper.INK))
	_learning(c, x)
	var where: Label = p._text("", 20, Paper.INK, true)
	v.add_child(where)
	p._live(func(): where.text = court.whereabouts(x))
	if not x["held"].is_empty():
		_ours_held(p._card(body, "Held", true, 8), x, false)
	else:
		_love(body, x)
	_seat(body, x)
	p._section(body, "Hünerler · %d puan" % x["points"])
	for branch in court.rules["branches"]:
		var b: VBoxContainer = p._card(body, "Branch_" + branch[0], false, 10)
		var title: HBoxContainer = p._line(b, 10)
		title.add_child(p._pic(UiTheme.icon(branch[2]), 40))
		p._head(title, branch[1], 23)
		for skill in court.rules["skills"]:
			if court.rules["skills"][skill]["branch"] == branch[0]:
				_skill(b, x, skill)
	var pay := int(float(court.rules["pay_hour"][0]) + float(court.rules["pay_hour"][1]) * int(x["level"]))
	var foot: VBoxContainer = p._card(body, "Foot", false, 8)
	foot.add_child(p._text("Ücreti saatte %d, günde %s akçe; payitaht öder. Yenilirse birkaç saat yaralı yatar; bozguna uğrarsa esir düşebilir, ama ölmez." % [pay, GameState.format_amount(pay * 24)], 19, Paper.MUTED))
	var row: HBoxContainer = p._line(foot, 10)
	if not x["skills"].is_empty():
		row.add_child(p._btn("Forget", "Sıfırla · %s akçe" % GameState.format_amount(court.reset_cost(x)), false, func(): _done(court.forget(id), "Bütün puanlar geri geldi"), 56))
	row.add_child(p._btn("Dismiss", "Emin misin?" if _sure else "Yolcu et", false, func():
		if not _sure:
			_sure = true
			p.d._rebuild()
			return
		_sure = false
		_done(court.dismiss(id), "%s yola çıktı; gönlünü alırsan döner" % def["name"]), 56))
	p._add(body, p._btn("Back", "Bütün paşalar", false, func():
		show_one("")
		p.d._open("pashas")))

## How he feels about his ruler, and the robe of honour that warms him.
func _love(body: Control, x: Dictionary) -> void:
	var court := _court()
	var v: VBoxContainer = p._card(body, "Loyalty", court.sulking(x), 8)
	var h: HBoxContainer = p._line(v, 12)
	h.add_child(p._pic(UiTheme.icon("uyari" if court.sulking(x) else "memnuniyet"), 48))
	var c: VBoxContainer = p._column(h, 4)
	var top: HBoxContainer = p._line(c, 10)
	p._head(top, "Sadakat", 23)
	var word: Label = UiTheme.label("", 20, Paper.INK, UiTheme.bold_font())
	top.add_child(word)
	_heart(c, x, 18)
	var note: Label = p._text("", 19, Paper.MUTED)
	v.add_child(note)
	var go: Button = p._btn("Kaftan", "Kaftan giydir · %s akçe" % GameState.format_amount(court.kaftan_cost(x)), court.sulking(x), func(): _done(court.kaftan(x["id"]), "%s kaftanı kuşandı, gönlü ısındı" % court.def(x["id"])["name"]), 58)
	v.add_child(go)
	_why(v, go, func(): return court.check_kaftan(x))
	p._live(func():
		word.text = "%s · %d" % [court.mood(x), roundi(float(x["loyal"]))]
		var worth := roundi(court.zeal(x) * 100.0)
		note.text = "%s sonra seni bırakıp gidecek; sefere de çıkmaz." % GameState.format_span(int(court.leaves_at(x) - GameState.now())) if court.sulking(x) and court.leaves_at(x) < INF \
			else ("Hünerlerinin %%%d kadarını gösteriyor. " % worth if worth != 100 else "") + "Zafer, şehir ve armağan ısıtır; yenilgi ve boş hazine soğutur."
		note.add_theme_color_override("font_color", Paper.RED if court.sulking(x) else Paper.MUTED))

func _seat(body: Control, x: Dictionary) -> void:
	var court := _court()
	var v: VBoxContainer = p._card(body, "Seat", false, 8)
	p._head(v, "Oturduğu şehir", 23)
	v.add_child(p._text("Şehirde oturan paşa oraya vergi, üretim ve huzur katar; saldırı gelirse garnizonun başına geçer. Sefere çıkınca yeri boş kalır, dönünce yerine oturur.", 19, Paper.MUTED))
	var flow: Control = p._flow(v)
	var towns := [["", "Boşta kalsın"]]
	for c in GameState.cities:
		towns.append([c["id"], c["name"]])
	for t in towns:
		var on: bool = x["post"] == t[0]
		var b: Button = p._btn("Seat_" + (t[0] if t[0] != "" else "none"), t[1], on, func(): _done(court.post(x["id"], t[0]), "Emir verildi"), 54)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size.x = 190
		b.disabled = false
		flow.add_child(b)

func _skill(to: Control, x: Dictionary, id: String) -> void:
	var court := _court()
	var s: Dictionary = court.rules["skills"][id]
	var rank := int(x["skills"].get(id, 0))
	var most := int(court.rules["max_rank"])
	var gives: Dictionary = s.get("effects", s.get("guard", {}))
	var h: HBoxContainer = p._line(to, 12)
	h.name = "Skill_" + id
	h.add_child(p._pic(UiTheme.icon(s["icon"]), 52))
	var c: VBoxContainer = p._column(h, 2)
	var top: HBoxContainer = p._line(c, 8)
	var name_: Label = UiTheme.label(s["name"], 21, Paper.HEAD, UiTheme.bold_font())
	top.add_child(name_)
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(most * 20, 24)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.draw.connect(func():
		for i in most:
			var at := Vector2(10 + i * 20, 13)
			pips.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -8), at + Vector2(8, 0), at + Vector2(0, 8), at + Vector2(-8, 0)]), Color("a8742c") if i < rank else Color("e4d3ac"))
			if i < rank:
				pips.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)]), Color("f3c860")))
	top.add_child(pips)
	c.add_child(p._text(s["about"], 18, Paper.INK))
	c.add_child(p._text(("Şimdi: " + words(gives, rank)) if rank > 0 else "Her basamakta: " + words(gives), 18, Paper.GREEN if rank > 0 else Paper.MUTED, rank > 0))
	if rank < most:
		var b: Button = p._btn("Teach", "+", int(x["points"]) > 0, func(): _done(court.teach(x["id"], id), "%s: %d. basamak" % [s["name"], rank + 1]), 60)
		b.custom_minimum_size.x = 64
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = int(x["points"]) <= 0
		h.add_child(b)

# --- At the head of an army ------------------------------------------------------------------

## A row of faces on the expedition page; what is picked goes into the dialog's _raid["pasha"].
func pick(body: Control) -> void:
	var court := _court()
	if court.list.is_empty():
		return
	var raid: Dictionary = p.d._raid
	if court.check_lead(raid.get("pasha", "")) != "":
		raid["pasha"] = ""
	var v: VBoxContainer = p._card(body, "PashaPick", false, 6)
	p._head(v, "Ordunun başına paşa", 23)
	var row: HBoxContainer = p._line(v, 10)
	for x in court.list:
		var id: String = x["id"]
		var free: bool = court.check_lead(id) == ""
		var on: bool = raid.get("pasha", "") == id
		var b := Button.new()
		b.name = "Pasha_" + id
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(104, 104)
		var face := _face(id, 92)
		face.position = Vector2(6, 6)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(face)
		for state in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(state, UiTheme.box(Color("fff3cf") if on else Color("fffdf6"), Paper.GOLD if on else Color("d8c49a"), 5 if on else 1, 18))
		b.disabled = not free
		b.modulate = Color.WHITE if free else Color(1, 1, 1, 0.45)
		b.set_meta("plain", true)
		b.set_meta("skinned", true)
		b.pressed.connect(func():
			raid["pasha"] = "" if on else id
			p.d._rebuild())
		row.add_child(b)
	var who: String = raid.get("pasha", "")
	if who == "":
		v.add_child(p._text("Seçersen hünerleri savaşa işler; savaşı kendin yönetirken bir kez nara attırabilirsin.", 19, Paper.MUTED))
		return
	var x: Dictionary = court.of(who)
	v.add_child(p._text("%s · seviye %d" % [court.def(who)["name"], x["level"]], 21, Paper.HEAD, true))
	var sums := {}
	for key in court.rules["war_keys"] + court.rules["way_keys"]:
		var e: float = court.effect(x, key)
		if e != 0.0:
			sums[key] = e
	v.add_child(p._text(words(sums) if not sums.is_empty() else "Savaşa yarar hüneri henüz yok; ama savaştıkça öğrenir.", 19, Paper.GREEN if not sums.is_empty() else Paper.MUTED, true))

## His line in a battle report.
func mention(to: Control, r: Dictionary) -> void:
	var note: Dictionary = r.get("pasha", {})
	if not note.is_empty() and not _court().def(note.get("id", "")).is_empty():
		_led(to, r, note)
	if r.has("caught") and not _court().def(r["caught"]).is_empty():
		var g: HBoxContainer = p._line(to, 12)
		g.name = "Caught"
		g.add_child(_face(r["caught"], 64))
		g.add_child(p._text("%s esir alındı! Kararını Paşalar sayfasında ver." % _court().def(r["caught"])["name"], 20, Paper.GREEN, true))

func _led(to: Control, r: Dictionary, note: Dictionary) -> void:
	var h: HBoxContainer = p._line(to, 12)
	h.name = "Pasha"
	h.add_child(_face(note["id"], 64))
	h.add_child(p._text("%s %s · +%s tecrübe%s" % [_court().def(note["id"])["name"], "garnizonun başındaydı" if r.get("kind") == "defense" else "ordunun başındaydı",
		GameState.format_amount(int(note.get("xp", 0))), " · esir düştü" if note.get("held", false) else " · yaralandı" if note.get("hurt", false) else ""], 20, Paper.RED if note.get("hurt", false) or note.get("held", false) else Paper.INK, true))
