extends RefCounted
## The İttifak pages inside the city dialog. A member stands in the camp and goes from there to the
## goals, the people, the help of allies, other alliances and the seal of the leader; who has no
## alliance sees the sancaks of all of them and may join, apply or found one.
## All rules live in scripts/net/alliance.gd; this calls it, and alliance_look.gd draws.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const Picker := preload("res://scripts/ui/sancak_picker.gd")
const TABS := ["genel", "gorev", "uyeler", "yardim", "liste", "yonet"]
const RIGHT_SIGNS := {"decide": ["mektup", "Üye alır"], "kick": ["iptal", "Üye çıkarır"], "announce": ["kalem", "Duyuru yazar"], "banner": ["sancak", "Sancağı seçer"]}

var d: Control  # the city dialog
var tab := ""
var search := ""
## An alliance being looked at from outside.
var visiting := ""
## The invitations are open on the page of the people.
var inviting := false
## The scroll that is being written: "announcement", "about" or "".
var writing := ""
var _words := ""
## What waits for a second tap before something that cannot be undone.
var _armed := ""
## The member whose post is being chosen, and whether all governors nearby are listed.
var _naming := ""
var _all_near := false
## The alliance that is being founded.
var _new := {}
var art: RefCounted

func _init(dialog: Control) -> void:
	d = dialog
	art = preload("res://scripts/ui/alliance_look.gd").new(self)

func al() -> Node:
	return d.get_node("/root/Alliance")

func title() -> String:
	var m: Dictionary = al().mine()
	return "İttifaklar" if m.is_empty() or visiting != "" else "İttifak otağı" if tab in ["", "genel"] else String(m["name"])

func open(at: String) -> void:
	tab = at
	visiting = ""
	inviting = false
	writing = ""
	_armed = ""

func fill(body: VBoxContainer) -> void:
	art.p = d._upright
	_draw(body)
	art.settle(body)

func _draw(body: VBoxContainer) -> void:
	var m: Dictionary = al().mine()
	if visiting != "":
		var seen: Dictionary = al().look_at(visiting)
		if not seen.is_empty():
			_visit(body, seen, m)
			return
		visiting = ""
	if m.is_empty():
		if tab == "kur":
			_found(body)
		else:
			tab = "liste"
			_gate(body)
		return
	if tab not in TABS:
		tab = "genel"
	match tab:
		"genel": art.camp(body, m)
		"gorev":
			art.ribbon(body, "Haftanın görevleri")
			art.tasks(body, m, false)
		"uyeler":
			art.ribbon(body, "Üyeler")
			art.offices(body, m)
			art.members(body, m, true)
			if inviting and al().can("decide"):
				art.invite(body, m, _all_near)
			art.together(body)
			art.sample_note(body)
		"yardim":
			art.ribbon(body, "Yardımlaşma")
			_aid(body)
		"liste":
			art.ribbon(body, "Öteki ittifaklar")
			_list(body, m)
		"yonet":
			art.ribbon(body, "Yönetim")
			_manage(body, m)

func show_tab(id: String) -> void:
	tab = id
	_armed = ""
	if id != "uyeler":
		inviting = false
	if id != "yonet":
		writing = ""
	d.scroll.scroll_vertical = 0
	d._rebuild()

# --- Another alliance, from outside ----------------------------------------------

func _go(id: String) -> void:
	visiting = id
	_armed = ""
	d.scroll.scroll_vertical = 0
	d._rebuild()

func _visit(body: VBoxContainer, seen: Dictionary, m: Dictionary) -> void:
	art._ribbon(body, "Misafirsin", "Geri", func(): _go(""))
	art.crest(body, seen)
	if m.is_empty():
		var need: String = al().requirement()
		if need != "":
			_need_card(body, need)
		var go: HBoxContainer = art.p._line(body, 12)
		for b in _doors(seen, need):
			b.custom_minimum_size.y = 62
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			go.add_child(b)
	if String(seen["about"]) != "":
		art._scroll(body, "About", "Tanıtım", seen["about"], "")
	if not seen["members"].is_empty():
		art.members(body, seen, false)
	if not al().remote():
		art.tasks(body, seen, true)

## The join / apply / withdraw button that fits this alliance now.
func _doors(a: Dictionary, need: String) -> Array:
	var id: String = a["id"]
	var count: int = int(a.get("count", 0))
	var closed: bool = need != "" or count >= int(a.get("capacity", al().CAP))
	if al().applied().has(id):
		return [_action("Withdraw", "Başvuruyu çek", func(): return await al().withdraw(id), "Başvuru geri çekildi.")]
	var b: Button
	if a["open"]:
		b = _action("Join", "Katıl", func():
			var err: String = await al().join(id)
			if err == "":
				visiting = ""
			return err, "%s ittifakına katıldın!" % a["name"], false, true)
	else:
		b = _action("Apply", "Başvur", func(): return await al().apply(id, "Paşam, ittifakınıza katılmak isterim."), "Başvurun gönderildi, cevap bekleniyor.", false, true)
	b.disabled = closed
	return [b]

## Alliances start at the Kervansaray: says so and leads there.
func _need_card(body: Control, need: String) -> void:
	var h: HBoxContainer = art.p._line(art._board(body, "NeedCard", ""), 12)
	var pic: TextureRect = art._figure(GameData.building_texture("kervansaray", 1))
	pic.custom_minimum_size = Vector2(120, 100)
	h.add_child(pic)
	var c: VBoxContainer = art.p._column(h, 8)
	art._say_on(c, need, 20, art.CREAM, true, false)
	var spot := ""
	for p in GameData.plots:
		if spot == "" and "kervansaray" in GameState.buildable_on(p["id"]):
			spot = p["id"]
	if spot != "":
		c.add_child(art.press("GoKervansaray", "Arsa seç", true, func():
			d.close()
			d.plot_wanted.emit(spot)))

# --- The people ------------------------------------------------------------------

func _task_icon(id: String) -> Texture2D:
	var tex: Texture2D = UiTheme.icon(id)
	if tex == null and ResourceLoader.exists("res://assets/ui/iznik_07/%s.webp" % id):
		tex = load("res://assets/ui/iznik_07/%s.webp" % id)
	return tex if tex != null else load("res://assets/ui/icons/gorev.webp")

static func _short_left(seconds: int) -> String:
	var days := seconds / 86400
	var hours := (seconds % 86400) / 3600
	return "%d gün %d saat" % [days, hours] if days > 0 else "%d saat %d dk" % [hours, (seconds % 3600) / 60]

func _home_text(p: Dictionary) -> String:
	if not p.has("island"):
		return "Haritada henüz şehri yok"
	var cell := GameData.island_grid(p["island"])
	var way := GameState.travel_seconds(GameState.city.get("island", ""), p["island"])
	return "%s, %s %d:%d  ·  %s" % [p["city"], GameData.island_brief(p["island"]).get("name", ""), cell.x, cell.y,
		"senin adanda" if p["island"] == GameState.city.get("island", "") else "yol %s" % GameState.format_span(way)]

## What the leader and his officers may do with a member.
func _orders(acts: Control, my_rank: String, p: Dictionary) -> void:
	var uid: String = p["id"]
	if my_rank == "lider":
		acts.add_child(art.press("Office", "Makam ver", false, func():
			_naming = "" if _naming == uid else uid
			d._rebuild()))
		if _naming == uid:
			for key in al().OFFICES:
				if p.get("office", "") != key:
					var title_: String = al().OFFICES[key]["name"]
					var b := _action("Give_" + key, title_, func():
						_naming = ""
						return await al().set_office(uid, key), "%s artık %s." % [p["name"], title_], false, true)
					acts.add_child(b)
			if p.get("office", "") != "":
				acts.add_child(_action("Give_none", "Makamını al", func():
					_naming = ""
					return await al().set_office(uid, ""), "%s makamından ayrıldı." % p["name"]))
			if p["rank"] == "uye":
				acts.add_child(_action("Promote", "Vekil yap", func(): return await al().set_rank(uid, "vekil"), "%s artık vekil." % p["name"]))
			else:
				acts.add_child(_action("Demote", "Üye yap", func(): return await al().set_rank(uid, "uye"), "%s artık üye." % p["name"]))
			acts.add_child(_action("Transfer", "Liderliği ver", func(): return await al().transfer(uid), "Liderlik %s paşaya geçti." % p["name"], true))
	if (my_rank == "lider" and p["rank"] != "lider") or (al().can("kick") and p["rank"] == "uye"):
		acts.add_child(_action("Kick", "Çıkar", func(): return await al().kick(uid), "%s ittifaktan çıkarıldı." % p["name"], true))

# --- Without an alliance ----------------------------------------------------------

func _gate(body: VBoxContainer) -> void:
	var hall: Control = art._hall(body, "ittifak", 250)
	hall.name = "Gate"
	var man: TextureRect = art._figure(load("res://assets/ui/characters/reisulkuttap_boy.webp"))
	man.position = Vector2(-6, 14)
	man.size = Vector2(190, 420)
	hall.add_child(man)
	art._breathe(man)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 190
	v.offset_right = -14
	v.offset_top = 14
	v.offset_bottom = -14
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	hall.add_child(v)
	var says: Label = art._plate("Tek başına ada olursun, birlikte devlet. Bir sancağın altına gir ya da kendininkini dik.", 21)
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(says)
	v.add_child(art.press("GoFound", "Kendi ittifakını kur", true, func(): show_tab("kur"), 60, true))
	art._rim(hall)
	_list(body, {})

## Alliances that called the player: each call is a letter with two answers.
func _calls(body: VBoxContainer) -> void:
	for c in al().invites.got():
		var id: String = c["alliance"]
		var v: VBoxContainer = art._scroll(body, "Invited_" + id, "[%s] %s" % [c["tag"], c["name"]], "%s seni ittifakına çağırıyor." % (c["by"] if c["by"] != "" else "Bir vekil"), "")
		var flag: Control = art._cloth(al().banner_of(c), Vector2(76, 104), false)
		v.add_child(flag)
		v.move_child(flag, 0)
		var acts: HBoxContainer = art.p._line(v, 8)
		var yes := _action("AcceptInvite", "Katıl", func(): return await al().invites.answer(id, true), "%s ittifakına katıldın!" % c["name"], false, true)
		yes.disabled = al().requirement() != ""
		for b in [yes, art.press("Look", "İncele", false, func(): _go(id)), _action("RejectInvite", "Geri çevir", func(): return await al().invites.answer(id, false), "Davet geri çevrildi.")]:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			acts.add_child(b)

func _list(body: VBoxContainer, m: Dictionary) -> void:
	var need: String = al().requirement()
	if m.is_empty():
		if need != "":
			_need_card(body, need)
		_calls(body)
	var h: HBoxContainer = art.p._line(body, 8)
	var edit := LineEdit.new()
	edit.name = "SearchEdit"
	edit.text = search
	edit.placeholder_text = "Ad ya da kısaltma"
	edit.custom_minimum_size = Vector2(0, 52)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 21)
	h.add_child(edit)
	var go := func(_t: String):
		search = edit.text
		if al().remote():
			await al().refresh(search)
		d._rebuild()
	edit.text_submitted.connect(go)
	h.add_child(art.press("Find", "Ara", false, func(): go.call(""), 52))
	art.wall(body, al().listing(search), m.get("id", ""), search == "")
	art.sample_note(body)

# --- Yardımlaşma -----------------------------------------------------------------

func _aid(body: VBoxContainer) -> void:
	if al().remote():
		art._scroll(body, "Later", "Yakında", "Gerçek oyuncularla asker ve mal yardımlaşması, oyuncular arası savaş açılınca başlayacak.", "")
	else:
		d._upright.ally.board(body)

# --- Founding one ----------------------------------------------------------------

func _found(body: VBoxContainer) -> void:
	if _new.is_empty():
		_new = {"tag": "", "name": "", "about": "", "open": true, "flag": int(GameState.profile.get("flag", 0)), "emblem": String(GameState.profile.get("emblem", "hilal"))}
	art._ribbon(body, "Yeni ittifak", "Geri", func(): show_tab("liste"))
	var need: String = al().requirement()
	if need != "":
		_need_card(body, need)
	var hall: Control = art._hall(body, "ittifak", 340)
	var banner := {"color": Color(GameState.FLAG_COLORS[_new["flag"]]), "emblem": _new["emblem"]}
	var flag := Hanging.make(banner, Vector2(190, 262))
	flag.position = Vector2(20, 14)
	flag.size = Vector2(190, 262)
	hall.add_child(flag)
	var tag_plate: Label = art._plate(_new["tag"] if _new["tag"] != "" else "...", 24)
	tag_plate.position = Vector2(40, 286)
	tag_plate.custom_minimum_size.x = 150
	hall.add_child(tag_plate)
	var side := VBoxContainer.new()
	side.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	side.offset_left = 230
	side.offset_right = -14
	side.offset_top = 14
	side.offset_bottom = -14
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 12)
	hall.add_child(side)
	var says: Label = art._plate("Sancağını seç", 24)
	side.add_child(says)
	var choose := func(at: String):
		var win := Picker.open(d, _new["flag"], _new["emblem"], at, "İttifak sancağı")
		win.done.connect(func(f: int, e: String):
			_new["flag"] = f
			_new["emblem"] = e
			d._rebuild())
	side.add_child(art.press("PickSign", "Arma", true, func(): choose.call("arma"), 58, true))
	side.add_child(art.press("PickColour", "Renk", false, func(): choose.call("renk"), 58, true))
	art._rim(hall)
	var v: VBoxContainer = art._board(body, "Names", "Adı ve mührü")
	var tag := _field(v, "TagEdit", "Kısaltma", "2–5 harf, ör. HLAL", al().TAG_MAX, "tag")
	tag.text_changed.connect(func(t: String): tag_plate.text = t.strip_edges().to_upper() if t.strip_edges() != "" else "...")
	_field(v, "NameEdit", "Ad", "ör. Hilal Yoldaşları", al().NAME_MAX, "name")
	_field(v, "AboutEdit", "Tanıtım", "Kimleri arıyorsun?", al().TEXT_MAX, "about")
	var doors: HBoxContainer = art.p._line(v, 6)
	art._turn(doors, "Door", art.Sancak.arma("anahtar"), "Kapı açık" if _new["open"] else "Kapı kapalı", _new["open"], true, func():
		_new["open"] = not _new["open"]
		d._rebuild())
	art._say_on(doors, "Kapı açıksa isteyen katılır. Kapalıysa gelenleri sen kabul edersin.", 19, art.DIM, false, false).size_flags_stretch_ratio = 2.4
	var make: Button = art.press("Found", "Sancağı dik", true, func():
		var err: String = await al().create(_new["tag"], _new["name"], _new["about"], _new["open"])
		if err != "":
			d.notice.emit(err, true)
			return
		await al().set_banner(_new["flag"], _new["emblem"])
		_new = {}
		d.get_node("/root/Audio").play("reward")
		d.notice.emit("İttifak kuruldu! Sancağın dalgalansın.", false)
		show_tab("genel"), 66, true)
	make.disabled = need != ""
	v.add_child(make)

func _field(to: Control, node_name: String, caption: String, hint: String, max_len: int, key: String) -> LineEdit:
	var row: HBoxContainer = art.p._line(to, 10)
	var l := UiTheme.label(caption, 21, art.GILT, UiTheme.title_font())
	l.custom_minimum_size.x = 108
	row.add_child(l)
	var edit := LineEdit.new()
	edit.name = node_name
	edit.text = _new[key]
	edit.placeholder_text = hint
	edit.max_length = max_len
	edit.custom_minimum_size = Vector2(0, 52)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 21)
	edit.text_changed.connect(func(t: String): _new[key] = t)
	row.add_child(edit)
	return edit

# --- The seal of the leader --------------------------------------------------------

func _manage(body: VBoxContainer, m: Dictionary) -> void:
	var boss: bool = m["rank"] in ["lider", "vekil"]
	if boss and al().can("announce"):   # the text being written lies open above all else
		for t in TEXTS:
			if writing == t[0]:
				_sheet(body, m, t[0], t[1], t[2])
	_powers(body, m)
	if boss and al().can("decide"):
		_knocks(body, m)
	if boss and al().can("announce"):
		_words_of(body, m)
	var alone: bool = m["members"].size() == 1
	var bottom: HBoxContainer = art.p._line(body, 12)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	if m["rank"] != "lider" or alone:
		bottom.add_child(_action("Leave", "İttifaktan ayrıl", func(): return await al().leave(), "İttifaktan ayrıldın.", true))
	if m["rank"] == "lider":
		bottom.add_child(_action("Disband", "İttifakı dağıt", func(): return await al().disband(), "İttifak dağıtıldı.", true))
		if not alone:
			body.add_child(art._middle(art.p._text("Ayrılmak için önce Üyeler sayfasında liderliği birine ver.", 18, Paper.MUTED)))
	for b in bottom.get_children():
		Paper.paint(b, Paper.RED)

const KNOCKS := 4      # so many at the door are shown at once
var _all_knocks := false

## Governors at the door, one line each on a single scroll.
func _knocks(body: Control, m: Dictionary) -> void:
	var list: Array = m["applications"]
	if list.is_empty():
		return
	var v: VBoxContainer = art._paper(body, "Knocks", "Kapıda bekleyenler · %d" % list.size())
	for x in list if _all_knocks else list.slice(0, KNOCKS):
		var uid: String = x["id"]
		var h := _paper_row(v, "Application_" + uid.replace(":", "_").replace(" ", "_"), x["name"], String(x.get("message", "")), true)
		h.add_child(_sign(_action("Accept", "", func(): return await al().decide(uid, true), "%s aramıza katıldı." % x["name"], false, true), "onay", "Kabul et"))
		h.add_child(_sign(_action("Reject", "", func(): return await al().decide(uid, false), "%s geri çevrildi." % x["name"]), "iptal", "Geri çevir"))
	if list.size() > KNOCKS:
		var more: Button = art.press("AllKnocks", "Daha az göster" if _all_knocks else "%d kişi daha" % (list.size() - KNOCKS), false, func():
			_all_knocks = not _all_knocks
			d._rebuild(), 46)
		more.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(more)

## A line on a scroll: who or what, a few words under it; the keys come after it.
func _paper_row(v: VBoxContainer, node_name: String, title_: String, text: String, short: bool) -> HBoxContainer:
	if v.get_child_count() > 1:
		var rule := ColorRect.new()
		rule.color = Color(0.55, 0.38, 0.16, 0.25)
		rule.custom_minimum_size.y = 1
		v.add_child(rule)
	var h: HBoxContainer = art.p._line(v, 8)
	h.name = node_name
	var c: VBoxContainer = art.p._column(h, 0)
	c.add_child(art.p._text(title_, 21, Color("3b2412"), true))
	if text != "":
		var l: Label = art.p._text(text, 18, Color("7a6240"))
		if short:
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		c.add_child(l)
	return h

## A small key with a picture in place of words.
func _sign(b: Button, icon: String, word: String) -> Button:
	b.tooltip_text = word
	b.icon = UiTheme.icon(icon)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 32)
	b.custom_minimum_size = Vector2(66, 54)
	return b

const TEXTS := [["announcement", "Duyuru", "Bütün üyeler otağda okur."], ["about", "Tanıtım", "İttifak arayanlar bunu okur."]]

## The two texts of the alliance on one scroll.
func _words_of(body: Control, m: Dictionary) -> void:
	var v: VBoxContainer = art._paper(body, "Texts", "Duyuru ve tanıtım")
	for t in TEXTS:
		var key: String = t[0]
		var h := _paper_row(v, "Sheet_" + key, t[1], m[key] if m[key] != "" else t[2], false)
		h.add_child(_sign(art.press("Write_" + key, "", false, func():
			writing = key
			_words = m[key]
			d.scroll.scroll_vertical = 0
			d._rebuild()), "kalem", "Kaleme al"))

## The pen has opened it for writing, the seal closes it.
func _sheet(body: Control, m: Dictionary, key: String, title_: String, hint: String) -> void:
	var v: VBoxContainer = art._board(body, "Writing_" + key, title_)
	var edit := TextEdit.new()
	edit.name = "AnnouncementEdit" if key == "announcement" else "AboutEdit"
	edit.text = _words
	edit.placeholder_text = hint
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.custom_minimum_size = Vector2(0, 150)
	edit.add_theme_font_size_override("font_size", 23)
	edit.text_changed.connect(func(): _words = edit.text)
	v.add_child(edit)
	var acts: HBoxContainer = art.p._line(v, 10)
	acts.add_child(art.press("Forget", "Vazgeç", false, func():
		writing = ""
		d._rebuild(), 56, true))
	var seal: Button = art.press("SaveAlliance", "Mühürle", true, func():
		var err := ""
		if edit.text.strip_edges() != String(m[key]):
			err = await al().update({key: edit.text})
		if err == "":
			writing = ""
		d.notice.emit(err if err != "" else "%s mühürlendi" % title_, err != "")
		d._rebuild(), 56, true)
	seal.icon = art.SEAL
	seal.add_theme_constant_override("icon_max_width", 36)
	acts.add_child(seal)

## The sancak, the gate and what the officers may do, as medallions that turn at a touch.
func _powers(body: Control, m: Dictionary) -> void:
	var v: VBoxContainer = art._board(body, "Powers", "Sancak ve yetkiler")
	var top: HBoxContainer = art.p._line(v, 12)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(Hanging.make(al().banner_of(m), Vector2(104, 142)))
	var side: VBoxContainer = art.p._column(top, 8)
	if al().can("banner") and m["rank"] in ["lider", "vekil"]:
		side.add_child(art.press("PickSign", "Armayı değiştir", true, func(): choose_banner(m, "arma"), 54, true))
		side.add_child(art.press("PickColour", "Rengi değiştir", false, func(): choose_banner(m, "renk"), 54, true))
	var may: bool = al().can("announce") and m["rank"] in ["lider", "vekil"]
	var gate: Button = art._turn(top, "Door", art.Sancak.arma("anahtar"), "Kapı açık" if m["open"] else "Kapı kapalı", m["open"], may, func(): _tell(await al().update({"open": not al().mine()["open"]})))
	gate.size_flags_horizontal = Control.SIZE_FILL
	gate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gate.custom_minimum_size.x = 130
	art._say_on(v, "Vekiller neler yapabilir?", 21, art.GILT, true)
	var row: HBoxContainer = art.p._line(v, 2)
	for key in al().RIGHTS:
		art._turn(row, "Right_" + key, UiTheme.icon(RIGHT_SIGNS[key][0]), RIGHT_SIGNS[key][1], key in m.get("rights", []), m["rank"] == "lider", func(): _tell(await al().set_right(key, not key in al().mine()["rights"])))
	if m["rank"] != "lider":
		art._say_on(v, "Yetkileri yalnız lider değiştirir.", 18, art.DIM)

func _tell(err: String) -> void:
	if err != "":
		d.notice.emit(err, true)
	d._rebuild()

## Colour and arma of the alliance, chosen in the same window as the player's own.
func choose_banner(m: Dictionary, at: String) -> void:
	var look: Dictionary = al().banner_of(m)
	var flag := 0
	for i in GameState.FLAG_COLORS.size():
		if Color(GameState.FLAG_COLORS[i]) == look["color"]:
			flag = i
	var win := Picker.open(d, flag, look["emblem"], at, "İttifak sancağı")
	win.done.connect(func(f: int, e: String):
		if f != flag or e != look["emblem"]:
			_tell(await al().set_banner(f, e)))

# --- Doing things -----------------------------------------------------------------

## A button that runs an alliance call and tells how it went. Risky ones ask twice.
func _action(node_name: String, text: String, call: Callable, ok: String, risky := false, primary := false) -> Button:
	var key := node_name + ":" + ok
	return art.press(node_name, "Emin misin?" if risky and armed(key) else text, primary, func(): run(key, call, ok, risky))

func armed(key: String) -> bool:
	return _armed == key

func run(key: String, call: Callable, ok: String, risky: bool) -> void:
	if risky and _armed != key:
		_armed = key
		d._rebuild()
		return
	_armed = ""
	var err: String = await call.call()
	if err == "":
		d.get_node("/root/Audio").play("tap")
	d.notice.emit(err if err != "" else ok, err != "")
	d._rebuild()
