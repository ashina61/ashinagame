extends RefCounted
## Paşalar: the court of commanders, the page of one of them (skills, town, retirement), and the
## row of faces on the expedition page. Rules: scripts/core/pasa.gd; parts: tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const State := preload("res://scripts/ui/state_page.gd")
const WORDS := {"attack_pct": "Kara saldırısı", "armor": "Zırh", "morale": "Maneviyat", "wall_damage_pct": "Sura hasar", "powder_pct": "Barut gücü",
	"naval_attack_pct": "Deniz saldırısı", "naval_armor": "Gemi zırhı", "unit_cost_pct": "Asker bedeli", "mercy_pct": "Kurtulan yaralı"}
const PLAIN := ["happiness", "morale", "armor", "naval_armor"]

var p: RefCounted   # tall_pages.gd
var _who := ""
var _sure := false

func _init(pages: RefCounted) -> void:
	p = pages

func show_one(id: String) -> void:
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
	if _who != "" and _court().of(_who).is_empty():
		_who = ""
	if _who != "":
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
	p._section(body, "Divanındaki paşalar · %d / %d" % [court.list.size(), court.slots()])
	if court.list.is_empty():
		p._card(body, "None").add_child(p._text("Paşa, ordunun başına geçer ya da bir şehirde oturup onu yönetir. Savaştıkça ve şehir yönettikçe seviye atlar, her seviyede ona bir hüner öğretirsin.", 20, Paper.INK))
	for x in court.list:
		_card_of(body, x)
	if court.next_slot() > 0:
		var l: Label = p._text("%s paşa yeri Divanhane %d. seviyede açılır." % ["İlk" if court.slots() == 0 else "Sıradaki", court.next_slot()], 19, Paper.MUTED)
		l.name = "NextSlot"
		p._add(body, l)
	p._section(body, "Hizmet arayanlar")
	var ends: Label = p._text("", 19, Paper.MUTED)
	p._add(body, ends)
	p._live(func(): ends.text = "Yeni adaylar %s sonra gelir. Hizmet bedeli %s akçe; her yeni paşada artar." % [GameState.format_span(int(court.week_ends() - GameState.now())), GameState.format_amount(court.hire_cost())])
	for id in court.candidates():
		_candidate(body, id)

func _card_of(body: Control, x: Dictionary) -> void:
	var court := _court()
	var id: String = x["id"]
	var v: VBoxContainer = p._card(body, "Pasha_" + id, int(x["points"]) > 0, 6)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(_face(id, 112))
	var c: VBoxContainer = p._column(h, 3)
	p._head(c, court.def(id)["name"], 24)
	c.add_child(p._text("Seviye %d · %s" % [x["level"], court.def(id)["trait"]], 20, Paper.INK, true))
	var where: Label = p._text("", 19, Paper.MUTED)
	c.add_child(where)
	_learning(c, x)
	p._live(func():
		where.text = court.whereabouts(x)
		where.add_theme_color_override("font_color", Paper.RED if court.hurt(x) and x["mission"] == "" else Paper.MUTED))
	var go: Button = p._btn("Open", "Hüner öğret · %d puan" % x["points"] if int(x["points"]) > 0 else "Yönet", int(x["points"]) > 0, func():
		show_one(id)
		p.d._open("pashas"), 58)
	v.add_child(go)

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

func _candidate(body: Control, id: String) -> void:
	var court := _court()
	var def: Dictionary = court.def(id)
	var v: VBoxContainer = p._card(body, "Candidate_" + id, false, 6)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(_face(id, 104))
	var c: VBoxContainer = p._column(h, 3)
	p._head(c, def["name"], 23)
	c.add_child(p._text(def["trait"] + ": " + words(def["effects"]), 19, Paper.GREEN, true))
	c.add_child(p._text(def["about"], 19, Paper.INK))
	var go: Button = p._btn("Hire", "Hizmete al · %s akçe" % GameState.format_amount(court.hire_cost()), true, func():
		_done(court.hire(id), "%s hizmetine girdi" % def["name"]), 58)
	v.add_child(go)
	var why: Label = p._text("", 18, Paper.RED)
	v.add_child(why)
	p._live(func():
		why.text = court.check_hire(id)
		why.visible = why.text != ""
		go.disabled = why.visible)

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
	var foot: VBoxContainer = p._card(body, "Foot", false, 8)
	foot.add_child(p._text("Aylığı saatte %d akçe; payitaht öder. Yenilirse birkaç saat yaralı yatar, ölmez." % int(float(court.rules["pay_hour"][0]) + float(court.rules["pay_hour"][1]) * int(x["level"])), 19, Paper.MUTED))
	var row: HBoxContainer = p._line(foot, 10)
	if not x["skills"].is_empty():
		row.add_child(p._btn("Forget", "Sıfırla · %s akçe" % GameState.format_amount(court.reset_cost(x)), false, func(): _done(court.forget(id), "Bütün puanlar geri geldi"), 56))
	row.add_child(p._btn("Dismiss", "Emin misin?" if _sure else "Emekli et", false, func():
		if not _sure:
			_sure = true
			p.d._rebuild()
			return
		_sure = false
		_done(court.dismiss(id), "%s emekli oldu" % def["name"]), 56))
	p._add(body, p._btn("Back", "Bütün paşalar", false, func():
		show_one("")
		p.d._open("pashas")))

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
	if note.is_empty() or _court().def(note.get("id", "")).is_empty():
		return
	var h: HBoxContainer = p._line(to, 12)
	h.name = "Pasha"
	h.add_child(_face(note["id"], 64))
	h.add_child(p._text("%s %s · +%s tecrübe%s" % [_court().def(note["id"])["name"], "garnizonun başındaydı" if r.get("kind") == "defense" else "ordunun başındaydı",
		GameState.format_amount(int(note.get("xp", 0))), " · yaralandı" if note.get("hurt", false) else ""], 20, Paper.RED if note.get("hurt", false) else Paper.INK, true))
