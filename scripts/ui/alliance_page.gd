extends RefCounted
## The İttifak page inside the city dialog.
## Member: Genel, Görev, Üyeler, Yardım, Sohbet, Keşfet (all alliances), Yönet.
## Not a member: İttifaklar (join or apply) and Kur (found one).
## All rules live in scripts/net/alliance.gd; this calls it,
## and scripts/ui/alliance_look.gd draws the pages a member sees most.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Sancak := preload("res://scripts/sancak.gd")
const C_TEXT := Color("f7e6c9")
const C_MUTED := Color("cfb995")
const C_GOLD := Color("f0c060")
const C_INK := Color("3b2412")

var d: Control  # the city dialog
var tab := ""
var search := ""
var draft := ""
## An alliance being looked at from outside, and whether its inner pages are shown.
var visiting := ""
var touring := false
## Button waiting for a second tap before something that cannot be undone.
var _armed := ""
## The member whose post is being chosen, and whether all governors nearby are listed.
var _naming := ""
var _all_near := false
var art: RefCounted

func _init(dialog: Control) -> void:
	d = dialog
	art = preload("res://scripts/ui/alliance_look.gd").new(self)

func al() -> Node:
	return d.get_node("/root/Alliance")

func title() -> String:
	var m: Dictionary = al().mine()
	return "İttifaklar" if m.is_empty() else "[%s] %s" % [m["tag"], m["name"]]

func fill(body: VBoxContainer) -> void:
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
	var tabs: Array
	var count := func(n: int): return str(n) if n > 0 else ""
	if m.is_empty():
		tabs = [["liste", "İttifaklar", UiTheme.icon("dunya"), count.call(al().invites.got().size())], ["kur", "İttifak kur", UiTheme.icon("sancak"), ""]]
	else:
		var ready := 0
		for t in al().tasks().get("list", []) + [al().tasks().get("bonus", {"state": ""})]:
			if t["state"] == "ready":
				ready += 1
		tabs = [["genel", "Genel", art.Bars.icon("bar:ittifak"), ""], ["gorev", "Görev", UiTheme.icon("gorev"), count.call(ready)],
			["uyeler", "Üyeler", art.PEOPLE, ""], ["yardim", "Yardım", UiTheme.icon("destek"), "" if GameState.allies.call_().is_empty() else "!"],
			["sohbet", "Sohbet", UiTheme.icon("mektup"), ""], ["liste", "Keşfet", UiTheme.icon("dunya"), ""],
			["yonet", "Yönet", UiTheme.icon("ayarlar"), count.call(m["applications"].size())]]
	if not tabs.any(func(x): return x[0] == tab):
		tab = tabs[0][0]
	art.tabs(body, tabs, tab, show_tab)
	match tab:
		"genel": art.overview(body, m, false)
		"gorev": art.tasks(body, m, false)
		"uyeler": _members(body, m)
		"yardim": _aid(body)
		"sohbet": _chat(body, m)
		"liste": _list(body, m)
		"kur": _found(body)
		"yonet": _manage(body, m)

# --- Another alliance, from outside ----------------------------------------------

func _go(id: String, inside := false) -> void:
	visiting = id
	touring = inside
	tab = "genel" if inside else ""
	_armed = ""
	d.scroll.scroll_vertical = 0
	d._rebuild()

func _visit(body: VBoxContainer, seen: Dictionary, m: Dictionary) -> void:
	var back: Button = d._button("‹  Bütün ittifaklar" if not touring else "‹  Tanıtım sayfası", false)
	back.name = "Back"
	back.custom_minimum_size = Vector2(230, 48)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func(): _go(visiting if touring else "", false))
	body.add_child(back)
	if touring:
		art.tabs(body, [["genel", "Genel", art.Bars.icon("bar:ittifak"), ""], ["gorev", "Görev", UiTheme.icon("gorev"), ""], ["uyeler", "Üyeler", art.PEOPLE, ""], ["sohbet", "Sohbet", UiTheme.icon("mektup"), ""]], tab, show_tab)
		body.add_child(_note("Gezinti: %s ittifakının içi böyle görünür. Düğmeler katılınca açılır." % seen["name"]))
		var inside := VBoxContainer.new()
		inside.add_theme_constant_override("separation", 10)
		body.add_child(inside)
		match tab:
			"genel": art.overview(inside, seen, true)
			"gorev": art.tasks(inside, seen, true)
			"uyeler": _members(inside, seen)
			"sohbet": _chat(inside, seen)
		for b in inside.find_children("*", "Button", true, false):
			b.disabled = true
		for e in inside.find_children("*", "LineEdit", true, false):
			e.editable = false
		return
	art.crest(body, seen)
	if String(seen["about"]) != "":
		body.add_child(_section("Tanıtım"))
		body.add_child(_paper(String(seen["about"])))
	if m.is_empty():
		var need: String = al().requirement()
		var go := HBoxContainer.new()
		go.add_theme_constant_override("separation", 12)
		body.add_child(go)
		for b in _doors(seen, need):
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			go.add_child(b)
		if not al().remote():
			var tour: Button = d._button("İçini gez", false)
			tour.name = "Tour"
			tour.custom_minimum_size = Vector2(150, 54)
			tour.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var id: String = seen["id"]
			tour.pressed.connect(func(): _go(id, true))
			go.add_child(tour)
		if need != "":
			body.add_child(_need_card(need))
	if not seen["members"].is_empty():
		body.add_child(_section("Üyeler"))
		_members(body, seen)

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
func _need_card(need: String) -> Control:
	var card := PanelContainer.new()
	card.name = "NeedCard"
	card.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	card.add_child(h)
	h.add_child(_pic(GameData.building_texture("kervansaray", 1), 84))
	var l := _note(need, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	var spot := ""
	for p in GameData.plots:
		if spot == "" and "kervansaray" in GameState.buildable_on(p["id"]):
			spot = p["id"]
	if spot != "":
		var go: Button = d._button("Arsa seç", true)
		go.name = "GoKervansaray"
		go.custom_minimum_size = Vector2(130, 54)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		go.pressed.connect(func():
			d.close()
			d.plot_wanted.emit(spot))
		h.add_child(go)
	return card

## The sancak of an alliance: a pennon in its colour with its arma and its letters.
func _shield(a: Dictionary, size: int) -> Control:
	var c := ReferenceRect.new()   # a bare Control would be dropped as a spacer on narrow pages
	c.custom_minimum_size = Vector2(size, size * 1.12)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var flag: Dictionary = al().banner_of(a)
	var cloth: Color = flag["color"]
	var tag := String(a["tag"])
	c.draw.connect(func():
		var s := c.size
		var pts := PackedVector2Array([Vector2(0.06, 0.03) * s, Vector2(0.94, 0.03) * s, Vector2(0.94, 0.78) * s, Vector2(0.5, 0.99) * s, Vector2(0.06, 0.78) * s])
		c.draw_polygon(pts, [cloth.lightened(0.12), cloth, cloth.darkened(0.12), cloth.darkened(0.25), cloth])
		pts.append(pts[0])
		c.draw_polyline(pts, Color("d9a441"), 3.0, true)
		var side := s.x * 0.52
		c.draw_texture_rect(Sancak.arma(flag["emblem"]), Rect2(Vector2((s.x - side) * 0.5, s.y * 0.08), Vector2(side, side)), false, Color(1.15, 1.15, 1.15))
		c.draw_string_outline(UiTheme.bold_font(), Vector2(0, s.y * 0.75), tag, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(s.x * 0.22), 4, cloth.darkened(0.5))
		c.draw_string(UiTheme.bold_font(), Vector2(0, s.y * 0.75), tag, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(s.x * 0.22), Color("fff3df")))
	return c

func _section(text: String) -> Label:
	return UiTheme.label(text, 23, C_GOLD, UiTheme.title_font())

func _paper(text: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	var l := UiTheme.label(text, 21, C_TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return p

# --- Pages of a member (drawn by alliance_look.gd) ----------------------------------

func show_tab(id: String) -> void:
	tab = id
	_armed = ""
	d.scroll.scroll_vertical = 0
	d._rebuild()

func _members(body: VBoxContainer, m: Dictionary) -> void:
	var own: bool = m["rank"] != "" and not touring
	if own:
		art.together(body)
	if own and al().can("decide"):
		art.invite(body, m, _all_near)
	if own:
		art.offices(body, m)
		art.p()._section(body, "Üyeler")
	art.members(body, m, own)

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

## Alliances that called the player.
func _calls(body: VBoxContainer) -> void:
	for c in al().invites.got():
		var card := PanelContainer.new()
		card.name = "Invited_" + String(c["alliance"])
		card.add_theme_stylebox_override("panel", UiTheme.frame("row"))
		body.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		card.add_child(v)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		v.add_child(h)
		h.add_child(_shield(c, 56))
		var l := UiTheme.label("%s seni [%s] %s ittifakına davet ediyor." % [c["by"] if c["by"] != "" else "Bir vekil", c["tag"], c["name"]], 21, C_GOLD, UiTheme.bold_font())
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var acts := HBoxContainer.new()
		acts.add_theme_constant_override("separation", 10)
		v.add_child(acts)
		var id: String = c["alliance"]
		var yes := _action("AcceptInvite", "Katıl", func(): return await al().invites.answer(id, true), "%s ittifakına katıldın!" % c["name"], false, true)
		yes.disabled = al().requirement() != ""
		var look: Button = d._button("İncele", false)
		look.name = "Look"
		look.custom_minimum_size = Vector2(130, 54)
		look.pressed.connect(func(): _go(id))
		for b in [yes, look, _action("RejectInvite", "Geri çevir", func(): return await al().invites.answer(id, false), "Davet geri çevrildi.")]:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			acts.add_child(b)

# --- Yardımlaşma -----------------------------------------------------------------

func _aid(body: VBoxContainer) -> void:
	if al().remote():
		body.add_child(_note("Gerçek oyuncularla asker ve mal yardımlaşması, oyuncular arası savaş açılınca başlayacak."))
	else:
		d._upright.ally.board(body)

# --- Sohbet ----------------------------------------------------------------------

func _chat(body: VBoxContainer, m: Dictionary) -> void:
	var chat_box := PanelContainer.new()
	chat_box.name = "ChatLog"
	chat_box.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	body.add_child(chat_box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	chat_box.add_child(v)
	var lines: Array = m["chat"].slice(maxi(0, m["chat"].size() - 40))
	if lines.is_empty():
		v.add_child(UiTheme.label("Henüz kimse yazmadı. İlk selamı sen ver!", 20, C_MUTED))
	for c in lines:
		v.add_child(_chat_line(c))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	body.add_child(h)
	var edit := LineEdit.new()
	edit.name = "ChatEdit"
	edit.text = draft
	edit.placeholder_text = "İttifaka yaz…"
	edit.max_length = al().CHAT_MAX
	edit.custom_minimum_size = Vector2(0, 58)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 21)
	edit.text_changed.connect(func(t: String): draft = t)
	h.add_child(edit)
	var send: Button = d._button("Gönder", true)
	send.name = "ChatSend"
	send.icon = UiTheme.icon("mektup")
	send.expand_icon = true
	send.add_theme_constant_override("icon_max_width", 28)
	send.custom_minimum_size = Vector2(190, 58)
	var go := func(_t: String):
		var text := edit.text
		if text.strip_edges() == "":
			return
		var err: String = await al().post(text)
		if err != "":
			d.notice.emit(err, true)
			return
		draft = ""
		d.get_node("/root/Audio").play("tap")
		d._rebuild()
	send.pressed.connect(func(): go.call(""))
	edit.text_submitted.connect(go)
	h.add_child(send)
	# Newest line in view.
	var scroll: ScrollContainer = d.scroll
	(func(): scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)).call_deferred()

func _chat_line(c: Dictionary) -> Control:
	if c["kind"] == "notice":
		var n := UiTheme.label("— %s —" % c["text"], 18, C_MUTED)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return n
	# A speech bubble: mine on the right, the others on the left.
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_meta("skinned", true)
	row.set_meta("fitted", true)
	row.alignment = BoxContainer.ALIGNMENT_END if c["me"] else BoxContainer.ALIGNMENT_BEGIN
	var bubble := PanelContainer.new()
	var look := UiTheme.box(Color("d5ecd2") if c["me"] else Color("fffdf6"), Color("8dbb8c") if c["me"] else Color("dcc59b"), 1, 14)
	look.content_margin_left = 12
	look.content_margin_right = 12
	look.content_margin_top = 5
	look.content_margin_bottom = 7
	bubble.add_theme_stylebox_override("panel", look)
	row.add_child(bubble)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	bubble.add_child(v)
	var who := UiTheme.label("%s  ·  %s" % ["Sen" if c["me"] else String(c["name"]), _clock(float(c["at"]))], 17, Color("23713c") if c["me"] else Color("70400f"), UiTheme.bold_font())
	who.add_theme_constant_override("outline_size", 0)
	v.add_child(who)
	var words := UiTheme.label(String(c["text"]), 21, C_INK)
	words.add_theme_constant_override("outline_size", 0)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var wide := UiTheme.bold_font().get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 8.0
	words.custom_minimum_size.x = clampf(wide, 60.0, 400.0)
	v.add_child(words)
	return row

# --- İttifaklar ----------------------------------------------------------------

func _list(body: VBoxContainer, m: Dictionary) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	body.add_child(h)
	var edit := LineEdit.new()
	edit.name = "SearchEdit"
	edit.text = search
	edit.placeholder_text = "Ad ya da kısaltma ara"
	edit.custom_minimum_size = Vector2(0, 54)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 21)
	h.add_child(edit)
	var find: Button = d._button("Ara", false)
	find.custom_minimum_size = Vector2(140, 54)
	var go := func(_t: String):
		search = edit.text
		if al().remote():
			await al().refresh(search)
		d._rebuild()
	find.pressed.connect(func(): go.call(""))
	edit.text_submitted.connect(go)
	h.add_child(find)
	var need: String = al().requirement()
	if m.is_empty() and need != "":
		body.add_child(_need_card(need))
	if m.is_empty():
		_calls(body)
	var rows: Array = al().listing(search)
	if rows.is_empty():
		body.add_child(_note("Aranan ittifak bulunamadı."))
	var place := 0
	for a in rows:
		place += 1
		art.alliance_row(body, a, m.get("id", "") == a["id"], place if search == "" else 0, _doors(a, need) if m.is_empty() else [])
	art.sample_note(body)

# --- Kur ------------------------------------------------------------------------

func _found(body: VBoxContainer) -> void:
	var need: String = al().requirement()
	if need != "":
		body.add_child(_note(need, true))
	var tag := _field(body, "TagEdit", "Kısaltma", "2–5 harf, ör. HLAL", al().TAG_MAX)
	var name_edit := _field(body, "NameEdit", "Ad", "ör. Hilal Yoldaşları", al().NAME_MAX)
	var about := _area(body, "AboutEdit", "Tanıtım", "", "Ne iş yaparsınız, kimleri arıyorsunuz?")
	var open := [true]
	var door := {}
	door["b"] = art.toggle("Door", "Kapı açık: herkes katılabilir", true, func():
		open[0] = not open[0]
		door["b"].set_meta("on", open[0])
		door["b"].queue_redraw())
	art.p()._add(body, door["b"])
	var make: Button = d._button("İttifakı kur", true)
	make.name = "Found"
	make.icon = UiTheme.icon("sancak")
	make.expand_icon = true
	make.add_theme_constant_override("icon_max_width", 30)
	make.custom_minimum_size = Vector2(300, 64)
	make.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	make.disabled = need != ""
	make.pressed.connect(func():
		var err: String = await al().create(tag.text, name_edit.text, about.text, open[0])
		if err != "":
			d.notice.emit(err, true)
			return
		d.get_node("/root/Audio").play("reward")
		d.notice.emit("İttifak kuruldu! Sancağın dalgalansın.", false)
		tab = "genel"
		d._rebuild())
	body.add_child(make)

# --- Yönet ---------------------------------------------------------------------

func _manage(body: VBoxContainer, m: Dictionary) -> void:
	var boss: bool = m["rank"] in ["lider", "vekil"]
	if boss and al().can("decide"):
		body.add_child(_section("Başvurular"))
		if m["applications"].is_empty():
			body.add_child(_note("Bekleyen başvuru yok."))
		for a in m["applications"]:
			var row := PanelContainer.new()
			row.name = "Application_" + String(a["id"]).replace(":", "_").replace(" ", "_")
			row.add_theme_stylebox_override("panel", UiTheme.frame("row"))
			body.add_child(row)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 12)
			row.add_child(h)
			h.add_child(_pic(preload("res://assets/ui/iznik_07/guvercin.webp"), 48))
			var v := VBoxContainer.new()
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(v)
			v.add_child(UiTheme.label(a["name"], 22, C_TEXT, UiTheme.bold_font()))
			if String(a.get("message", "")) != "":
				var msg := UiTheme.label("“%s”" % a["message"], 18, C_MUTED)
				msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				v.add_child(msg)
			var uid: String = a["id"]
			h.add_child(_action("Accept", "Kabul", func(): return await al().decide(uid, true), "%s aramıza katıldı." % a["name"], false, true))
			h.add_child(_action("Reject", "Ret", func(): return await al().decide(uid, false), "Başvuru geri çevrildi."))
	if boss and al().can("banner"):
		_banner(body, m)
	if boss and al().can("announce"):
		body.add_child(_section("İttifak bilgileri"))
		var ann := _area(body, "AnnouncementEdit", "Duyuru", m["announcement"], "Bütün üyelerin göreceği haber")
		var about := _area(body, "AboutEdit", "Tanıtım", m["about"], "Listede görünen tanıtım")
		var open := [bool(m["open"])]
		var door := {}
		door["b"] = art.toggle("Door", "Kapı açık: herkes katılabilir", open[0], func():
			open[0] = not open[0]
			door["b"].set_meta("on", open[0])
			door["b"].queue_redraw())
		art.p()._add(body, door["b"])
		var save: Button = d._button("Kaydet", true)
		save.name = "SaveAlliance"
		save.custom_minimum_size = Vector2(240, 58)
		save.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		save.pressed.connect(func():
			var fields := {"about": about.text, "open": open[0]}
			if ann.text.strip_edges() != String(m["announcement"]):
				fields["announcement"] = ann.text
			var err: String = await al().update(fields)
			d.notice.emit(err if err != "" else "Kaydedildi", err != "")
			d._rebuild())
		body.add_child(save)
	_rights(body, m)
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 16)
	body.add_child(bottom)
	var alone: bool = m["members"].size() == 1
	if m["rank"] != "lider" or alone:
		bottom.add_child(_action("Leave", "İttifaktan ayrıl", func(): return await al().leave(), "İttifaktan ayrıldın.", true))
	if m["rank"] == "lider":
		bottom.add_child(_action("Disband", "İttifakı dağıt", func(): return await al().disband(), "İttifak dağıtıldı.", true))
		if not alone:
			body.add_child(_note("Ayrılmak için önce Üyeler sekmesinden liderliği birine ver."))

## Colour and arma of the alliance; a tap changes them for everybody.
func _banner(body: VBoxContainer, m: Dictionary) -> void:
	body.add_child(_section("İttifak sancağı"))
	var look: Dictionary = al().banner_of(m)
	var flag := 0
	for i in GameState.FLAG_COLORS.size():
		if Color(GameState.FLAG_COLORS[i]) == look["color"]:
			flag = i
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	body.add_child(h)
	h.add_child(_shield(m, 120))
	var colors := HFlowContainer.new()
	colors.name = "BannerColors"
	colors.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colors.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	colors.add_theme_constant_override("h_separation", 8)
	colors.add_theme_constant_override("v_separation", 8)
	h.add_child(colors)
	var paint := func(f: int, e: String):
		var err: String = await al().set_banner(f, e)
		if err != "":
			d.notice.emit(err, true)
		d._rebuild()
	for i in GameState.FLAG_COLORS.size():
		colors.add_child(_swatch("Color_%d" % i, Color(GameState.FLAG_COLORS[i]), i == flag, null, func(): paint.call(i, look["emblem"])))
	var armas := HFlowContainer.new()
	armas.name = "BannerArmas"
	armas.add_theme_constant_override("h_separation", 8)
	armas.add_theme_constant_override("v_separation", 8)
	body.add_child(armas)
	for e in GameState.EMBLEMS:
		armas.add_child(_swatch("Arma_" + e, look["color"], e == look["emblem"], Sancak.arma(e), func(): paint.call(flag, e)))

func _swatch(node_name: String, face: Color, on: bool, tex: Texture2D, does: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("skinned", true)
	b.custom_minimum_size = Vector2(62, 62) if tex else Vector2(54, 54)
	for state in ["normal", "hover", "pressed"]:
		var look: StyleBox = UiTheme.box(face, Color("ffc53d") if on else Color("7a5b30"), 5 if on else 1, 14)
		look.set_content_margin_all(7)
		b.add_theme_stylebox_override(state, look)
	if tex:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	b.pressed.connect(does)
	return b

## What each rank may do. The leader taps to give his officers a right or take it back.
func _rights(body: VBoxContainer, m: Dictionary) -> void:
	body.add_child(_section("Vekiller neler yapabilir?"))
	for key in al().RIGHTS:
		var on: bool = key in m["rights"]
		var b: Button = art.toggle("Right_" + key, al().RIGHTS[key], on, func():
			var err: String = await al().set_right(key, not on)
			if err != "":
				d.notice.emit(err, true)
			d._rebuild())
		b.disabled = m["rank"] != "lider"
		b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
		art.p()._add(body, b)

# --- Pieces ---------------------------------------------------------------------

## A button that runs an alliance call and tells how it went. Risky ones ask twice.
func _action(node_name: String, text: String, call: Callable, ok: String, risky := false, primary := false) -> Button:
	var b: Button = art.press(node_name, text, primary, func(): pass)
	var key := node_name + ":" + ok
	if risky and _armed == key:
		b.text = "Emin misin?"
		b.add_theme_color_override("font_color", Color("ffd0b0"))
	b.pressed.connect(func():
		if risky and _armed != key:
			_armed = key
			d._rebuild()
			return
		_armed = ""
		var err: String = await call.call()
		if err != "":
			d.notice.emit(err, true)
		else:
			d.get_node("/root/Audio").play("tap")
			d.notice.emit(ok, false)
		d._rebuild())
	return b

func _field(body: VBoxContainer, node_name: String, caption: String, hint: String, max_len: int) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var l := UiTheme.label(caption, 21, C_MUTED)
	l.custom_minimum_size = Vector2(170, 0)
	row.add_child(l)
	var edit := LineEdit.new()
	edit.name = node_name
	edit.placeholder_text = hint
	edit.max_length = max_len
	edit.custom_minimum_size = Vector2(0, 54)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 21)
	row.add_child(edit)
	return edit

func _area(body: VBoxContainer, node_name: String, caption: String, value: String, hint: String) -> TextEdit:
	body.add_child(UiTheme.label(caption, 21, C_MUTED))
	var edit := TextEdit.new()
	edit.name = node_name
	edit.text = value
	edit.placeholder_text = hint
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.custom_minimum_size = Vector2(0, 110)
	edit.add_theme_font_size_override("font_size", 25)
	body.add_child(edit)
	return edit

func _note(text: String, warn := false) -> Label:
	var l := UiTheme.label(text, 19, Color("e08a6a") if warn else C_MUTED)
	l.name = "Note"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _pic(tex: Texture2D, size: int) -> TextureRect:
	var p := TextureRect.new()
	p.texture = tex
	p.custom_minimum_size = Vector2(size, size)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p

static func _clock(t: float) -> String:
	var dt := Time.get_datetime_dict_from_unix_time(int(t + Time.get_time_zone_from_system()["bias"] * 60))
	return "%02d:%02d" % [dt["hour"], dt["minute"]]
