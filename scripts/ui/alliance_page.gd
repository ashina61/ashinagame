extends RefCounted
## The İttifak page inside the city dialog.
## Member: Genel (announcement, numbers), Üyeler, Sohbet, İttifaklar, Yönet.
## Not a member: İttifaklar (join or apply) and Kur (found one).
## All rules live in scripts/net/alliance.gd; this only draws and calls it.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Sancak := preload("res://scripts/sancak.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const C_TEXT := Color("f7e6c9")
const C_MUTED := Color("cfb995")
const C_GOLD := Color("f0c060")
const C_INK := Color("3b2412")
const RANK_ICONS := {"lider": "kupa", "vekil": "yonet", "uye": "sancak"}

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

func _init(dialog: Control) -> void:
	d = dialog

func al() -> Node:
	return d.get_node("/root/Alliance")

func title() -> String:
	var m: Dictionary = al().mine()
	return "İttifaklar" if m.is_empty() else "[%s] %s" % [m["tag"], m["name"]]

func fill(body: VBoxContainer) -> void:
	var m: Dictionary = al().mine()
	if visiting != "":
		var seen: Dictionary = al().look_at(visiting)
		if not seen.is_empty():
			_visit(body, seen, m)
			return
		visiting = ""
	var tabs: Array
	if m.is_empty():
		var calls: int = al().invites.got().size()
		tabs = [["liste", "İttifaklar" + (" (%d davet)" % calls if calls > 0 else "")], ["kur", "İttifak kur"]]
	else:
		var waiting: int = m["applications"].size()
		var ready := 0
		for t in al().tasks().get("list", []):
			if t["state"] == "ready":
				ready += 1
		tabs = [["genel", "Genel"], ["gorev", "Görevler" + (" (%d)" % ready if ready > 0 else "")], ["uyeler", "Üyeler (%d)" % m["members"].size()], ["yardim", "Yardımlaşma" + (" (!)" if not GameState.allies.call_().is_empty() else "")], ["sohbet", "Sohbet"],
			["liste", "İttifaklar"], ["yonet", "Yönet" + (" (%d)" % waiting if waiting > 0 else "")]]
	var ids := tabs.map(func(p): return p[0])
	if not tab in ids:
		tab = ids[0]
	var row: HBoxContainer = d._tab_row(tabs, tab, func(id: String):
		tab = id
		_armed = ""
		d._rebuild())
	row.name = "AllianceTabs"
	for b in row.get_children():
		b.custom_minimum_size.x = 150 if tabs.size() > 5 else 170
	body.add_child(row)
	if not al().remote():
		body.add_child(_note("Çevrimdışı: ittifaklar ve üyeleri örnektir. Sunucu açılınca gerçek oyuncularla oynanır."))
	match tab:
		"genel": _overview(body, m)
		"gorev": _tasks(body, m)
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
		var row: HBoxContainer = d._tab_row([["genel", "Genel"], ["gorev", "Görevler"], ["uyeler", "Üyeler"], ["sohbet", "Sohbet"]], tab, func(id: String):
			tab = id
			d._rebuild())
		row.name = "AllianceTabs"
		body.add_child(row)
		body.add_child(_note("Gezinti: %s ittifakının içi böyle görünür. Düğmeler katılınca açılır." % seen["name"]))
		var inside := VBoxContainer.new()
		inside.add_theme_constant_override("separation", 10)
		body.add_child(inside)
		match tab:
			"genel": _overview(inside, seen)
			"gorev": _tasks(inside, seen)
			"uyeler": _members(inside, seen)
			"sohbet": _chat(inside, seen)
		for b in inside.find_children("*", "Button", true, false):
			b.disabled = true
		for e in inside.find_children("*", "LineEdit", true, false):
			e.editable = false
		return
	_crest_card(body, seen)
	_numbers(body, seen)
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

func _crest_card(body: VBoxContainer, m: Dictionary) -> void:
	var card := PanelContainer.new()
	card.name = "Crest"
	card.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	body.add_child(card)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	card.add_child(h)
	h.add_child(_shield(m, 92))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UiTheme.label(String(m["name"]), 28, C_GOLD, UiTheme.title_font()))
	var lead := ""
	for p in m["members"]:
		if p["rank"] == "lider":
			lead = p["name"]
	if lead != "":
		v.add_child(UiTheme.label("Lider: %s" % lead, 20, C_TEXT, UiTheme.bold_font()))
	var line := ("Senin makamın: %s" if m.get("office", "") != "" else "Senin rütben: %s") % al().title_of(m) if m["rank"] != "" else ("Kapı açık, hemen katılabilirsin" if m["open"] else "Başvuruyla üye alıyor")
	v.add_child(UiTheme.label(line, 19, C_MUTED))

## The sancak of an alliance: a pennon in its colour with its arma and its letters.
func _shield(a: Dictionary, size: int) -> Control:
	var c := ReferenceRect.new()   # a bare Control would be dropped as a spacer on narrow pages
	c.custom_minimum_size = Vector2(size, size * 1.12)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var look: Dictionary = al().banner_of(a)
	var cloth: Color = look["color"]
	var tag := String(a["tag"])
	c.draw.connect(func():
		var s := c.size
		var pts := PackedVector2Array([Vector2(0.06, 0.03) * s, Vector2(0.94, 0.03) * s, Vector2(0.94, 0.78) * s, Vector2(0.5, 0.99) * s, Vector2(0.06, 0.78) * s])
		c.draw_polygon(pts, [cloth.lightened(0.12), cloth, cloth.darkened(0.12), cloth.darkened(0.25), cloth])
		pts.append(pts[0])
		c.draw_polyline(pts, Color("d9a441"), 3.0, true)
		var side := s.x * 0.52
		c.draw_texture_rect(Sancak.arma(look["emblem"]), Rect2(Vector2((s.x - side) * 0.5, s.y * 0.08), Vector2(side, side)), false, Color(1.15, 1.15, 1.15))
		c.draw_string_outline(UiTheme.bold_font(), Vector2(0, s.y * 0.75), tag, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(s.x * 0.22), 4, cloth.darkened(0.5))
		c.draw_string(UiTheme.bold_font(), Vector2(0, s.y * 0.75), tag, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(s.x * 0.22), Color("fff3df")))
	return c

func _numbers(body: VBoxContainer, m: Dictionary) -> void:
	var place := 1
	for a in al().listing():
		if int(a["score"]) > int(m["score"]):
			place += 1
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	body.add_child(grid)
	for t in [["kupa", "Sıralama", "%d." % place], ["sehir", "Üye", "%d / %d" % [int(m.get("count", m["members"].size())), m.get("capacity", al().CAP)]],
			["artis", "Puan", str(m["score"])], ["kilit", "Kapı", "Açık" if m["open"] else "Onaylı"]]:
		var tile: PanelContainer = d._stat_tile(t[0], t[1], t[2])
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(tile)

func _section(text: String) -> Label:
	return UiTheme.label(text, 23, C_GOLD, UiTheme.title_font())

func _paper(text: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	var l := UiTheme.label(text, 21, C_TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return p

# --- Genel ---------------------------------------------------------------------

func _overview(body: VBoxContainer, m: Dictionary) -> void:
	_crest_card(body, m)
	_numbers(body, m)
	var plaque := PanelContainer.new()
	plaque.name = "Announcement"
	plaque.add_theme_stylebox_override("panel", UiTheme.frame("card"))
	body.add_child(plaque)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	plaque.add_child(h)
	h.add_child(_pic(preload("res://assets/ui/iznik_07/guvercin.webp"), 60))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UiTheme.label("Duyuru", 22, C_INK, UiTheme.title_font()))
	var text := UiTheme.label(m["announcement"] if m["announcement"] != "" else "Henüz duyuru yok. Lider ve vekiller Yönet sekmesinden yazar.", 21, C_INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(text)
	var free := int(m.get("available", 0)) if al().remote() else maxi(0, al().diplomacy_points() - 1 - int(m.get("pledged", 0)))
	var council := HBoxContainer.new()
	body.add_child(council)
	council.add_child(_pic(UiTheme.icon("anlasma"), 50))
	var points := _note("Diplomasi  ·  %d boş puan\nHer puan ittifaka bir kişilik yer açar." % free)
	points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	council.add_child(points)
	var pledge := _action("Pledge", "1 puan aktar", func(): return await al().contribute(), "Diplomasi puanı aktarıldı.", true)
	pledge.disabled = free == 0 or int(m.get("capacity", al().CAP)) >= al().CAP
	council.add_child(pledge)
	_task_teaser(body, m)
	if m["about"] != "":
		var about := UiTheme.label(m["about"], 20, C_MUTED)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(about)
	# The last few lines of the chat, so news is seen at a glance.
	var recent: Array = m["chat"].slice(maxi(0, m["chat"].size() - 3))
	if not recent.is_empty():
		body.add_child(UiTheme.label("Son konuşulanlar", 20, C_GOLD, UiTheme.bold_font()))
		for c in recent:
			body.add_child(_chat_line(c))
		var go: Button = d._button("Sohbete git", false)
		go.name = "GoChat"
		go.custom_minimum_size = Vector2(220, 54)
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.pressed.connect(func():
			tab = "sohbet"
			d._rebuild())
		body.add_child(go)

# --- Görevler ----------------------------------------------------------------------

func _task_teaser(body: VBoxContainer, m: Dictionary) -> void:
	var t: Dictionary = al().tasks(m if touring else {})
	if t.is_empty():
		return
	var done := 0
	for row in t["list"]:
		if row["state"] in ["ready", "claimed"]:
			done += 1
	var h := HBoxContainer.new()
	h.name = "TaskTeaser"
	h.add_theme_constant_override("separation", 12)
	body.add_child(h)
	h.add_child(_pic(_task_icon("gorev"), 50))
	var l := _note("Haftanın ittifak görevleri  ·  %d / %d tamam  ·  %s kaldı" % [done, t["list"].size(), _short_left(int(t["left"]))])
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var go: Button = d._button("Görevlere git", true)
	go.name = "GoTasks"
	go.custom_minimum_size = Vector2(220, 54)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func():
		tab = "gorev"
		d._rebuild())
	h.add_child(go)

func _tasks(body: VBoxContainer, m: Dictionary) -> void:
	var t: Dictionary = al().tasks(m if touring else {})
	if t.is_empty():
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	body.add_child(head)
	head.add_child(_pic(_task_icon("takvim"), 56))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(v)
	v.add_child(UiTheme.label("Bu haftanın ittifak görevleri", 23, C_GOLD, UiTheme.title_font()))
	var rules := _note("Hedefe bütün üyeler birlikte ulaşır. Ödülü, payının en az dörtte birini yapan her üye ayrı ayrı alır. Görevler Pazartesi yenilenir  ·  %s kaldı" % _short_left(int(t["left"])))
	v.add_child(rules)
	var steps: Array = al().task_rules().get("hazine_steps", [500, 2000])
	for row in t["list"]:
		var key: String = row["key"]
		var tex: Texture2D = _task_icon(String(row["icon"]))
		var text := "%s  ·  %s" % [row["title"], row["text"]]
		var claim := func():
			var err: String = await al().claim_task(key)
			if err != "":
				d.notice.emit(err, true)
			else:
				d.get_node("/root/Audio").play("reward")
				d.notice.emit("%s ödülü alındı." % row["title"], false)
			d._rebuild()
		var card: PanelContainer = d._goal_row("Task_" + key, tex, text, int(row["total"]), int(row["goal"]), row["reward"],
			"open" if row["state"] == "short" else String(row["state"]), claim)
		body.add_child(card)
		var lines: VBoxContainer = card.get_child(0).get_child(1)
		var share_ok: bool = int(row["mine"]) >= int(row["need"])
		var share := UiTheme.label("Senin katkın: %s %s  ·  ödül için en az %s" % [GameState.format_amount(int(row["mine"])), row["unit"],
			GameState.format_amount(int(row["need"]))], 18, C_GOLD if share_ok else Color("e08a6a"), UiTheme.bold_font())
		share.name = "Share"
		lines.add_child(share)
		if row["state"] == "short":
			lines.add_child(_note("Hedef doldu; ödülü almak için kendi payını tamamla.", true))
		if key == "hazine" and row["state"] != "claimed":
			var gifts := HBoxContainer.new()
			gifts.name = "Treasury"
			gifts.add_theme_constant_override("separation", 10)
			lines.add_child(gifts)
			for amount in steps:
				var n := int(amount)
				var b := _action("Give_%d" % n, "%s akçe bağışla" % GameState.format_amount(n), func(): return await al().give_treasury(n),
					"Hazineye %s akçe bağışlandı." % GameState.format_amount(n))
				b.custom_minimum_size = Vector2(210, 50)
				b.disabled = GameState.amount("akce") < n
				gifts.add_child(b)
	# The week's chest for finishing all three.
	var bonus: Dictionary = t["bonus"]
	var chest: PanelContainer = d._goal_row("Task_bonus", preload("res://assets/ui/iznik_07/sandik.webp"), "Haftanın sandığı  ·  üç görevin ödülünü de al",
		t["list"].filter(func(x): return x["state"] == "claimed").size(), t["list"].size(), bonus["reward"], String(bonus["state"]), func():
			var err: String = await al().claim_bonus()
			if err != "":
				d.notice.emit(err, true)
			else:
				d.get_node("/root/Audio").play("reward")
				d.notice.emit("Haftanın sandığı açıldı!", false)
			d._rebuild())
	body.add_child(chest)
	# Who did the most this week.
	var board: Array = t["board"]
	if not board.is_empty():
		body.add_child(UiTheme.label("Haftanın katkı sıralaması", 21, C_GOLD, UiTheme.bold_font()))
		var grid := GridContainer.new()
		grid.name = "Board"
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 24)
		body.add_child(grid)
		for i in range(mini(board.size(), 10)):
			var b: Dictionary = board[i]
			var c := C_GOLD if b["me"] else C_TEXT
			grid.add_child(UiTheme.label("%d." % (i + 1), 19, C_MUTED, UiTheme.bold_font()))
			var who := UiTheme.label(String(b["name"]) + ("  (sen)" if b["me"] else ""), 19, c, UiTheme.bold_font())
			who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(who)
			grid.add_child(UiTheme.label("%d puan" % int(b["amount"]), 19, c))
		body.add_child(_note("Puan: bir üyenin payının onda biri kadar iş 1 puan sayılır."))

func _task_icon(id: String) -> Texture2D:
	var tex: Texture2D = UiTheme.icon(id)
	if tex == null and ResourceLoader.exists("res://assets/ui/iznik_07/%s.webp" % id):
		tex = load("res://assets/ui/iznik_07/%s.webp" % id)
	return tex if tex != null else load("res://assets/ui/icons/gorev.webp")

static func _short_left(seconds: int) -> String:
	var days := seconds / 86400
	var hours := (seconds % 86400) / 3600
	return "%d gün %d saat" % [days, hours] if days > 0 else "%d saat %d dk" % [hours, (seconds % 3600) / 60]

# --- Üyeler ----------------------------------------------------------------------

func _members(body: VBoxContainer, m: Dictionary) -> void:
	var own: bool = m["rank"] != "" and not touring
	if own and al().can("decide"):
		_call_people(body, m)
	if own:
		_offices(body, m)
		body.add_child(_section("Üyeler"))
	for p in m["members"]:
		var row := PanelContainer.new()
		row.name = "Member_" + String(p["id"]).replace(":", "_").replace(" ", "_")
		row.add_theme_stylebox_override("panel", UiTheme.frame("row"))
		body.add_child(row)
		var all := VBoxContainer.new()
		all.add_theme_constant_override("separation", 8)
		row.add_child(all)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		all.add_child(h)
		h.add_child(Hanging.make(GameState.my_banner() if p["me"] else GameState.banner_of(p["name"]), Vector2(44, 60)))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var who := String(p["name"]) + ("  (sen)" if p["me"] else "")
		v.add_child(UiTheme.label(who, 22, C_GOLD if p["me"] else C_TEXT, UiTheme.bold_font()))
		v.add_child(UiTheme.label("%s · %d puan%s" % [al().title_of(p), p["score"], "  · örnek" if p["sample"] else ""], 18, C_MUTED))
		var home := UiTheme.label(_home_text(p), 19, C_TEXT)
		home.name = "Home"
		home.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(home)
		h.add_child(_pic(UiTheme.icon(al().OFFICES[p["office"]]["icon"] if al().OFFICES.has(p.get("office", "")) else RANK_ICONS.get(p["rank"], "sancak")), 44))
		var acts := HFlowContainer.new()
		acts.name = "Acts"
		acts.add_theme_constant_override("h_separation", 8)
		acts.add_theme_constant_override("v_separation", 8)
		all.add_child(acts)
		if p.has("island"):
			var go: Button = d._button("Şehrine git", true)
			go.name = "GoTown"
			go.custom_minimum_size = Vector2(150, 54)
			var isl: String = p["island"]
			var spot: String = p["spot"]
			go.pressed.connect(func(): d.town_target.emit(isl, spot))
			acts.add_child(go)
			if not p["me"]:
				var mail: Button = d._button("Mektup yaz", false)
				mail.name = "Mail"
				mail.custom_minimum_size = Vector2(150, 54)
				mail.pressed.connect(func(): d.open_letter({"name": p["city"], "owner": p["name"], "island": isl, "id": spot, "kind": "remote" if al().remote() else "neighbor"}))
				acts.add_child(mail)
			if own and not p["me"] and not al().remote():
				var aid: Button = d._button("Takas, destek", false)
				aid.name = "Aid"
				aid.custom_minimum_size = Vector2(150, 54)
				aid.pressed.connect(func(): d.open_ally(p["name"]))
				acts.add_child(aid)
		if own and not p["me"]:
			_orders(acts, m["rank"], p)
		if acts.get_child_count() == 0:
			all.remove_child(acts)
			acts.free()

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
		var office: Button = d._button("Makam ver", false)
		office.name = "Office"
		office.custom_minimum_size = Vector2(150, 54)
		office.pressed.connect(func():
			_naming = "" if _naming == uid else uid
			d._rebuild())
		acts.add_child(office)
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

## The three posts and who holds them.
func _offices(body: VBoxContainer, m: Dictionary) -> void:
	body.add_child(_section("Makamlar"))
	for key in al().OFFICES:
		var o: Dictionary = al().OFFICES[key]
		var held: Array = m["members"].filter(func(x): return x.get("office", "") == key)
		var card := PanelContainer.new()
		card.name = "Office_" + key
		card.add_theme_stylebox_override("panel", UiTheme.frame("row"))
		body.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)
		h.add_child(_pic(UiTheme.icon(o["icon"]), 48))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(UiTheme.label("%s  ·  %s" % [o["name"], "boş" if held.is_empty() else String(held[0]["name"]) + (" (sen)" if held[0]["me"] else "")], 21, C_MUTED if held.is_empty() else C_GOLD, UiTheme.bold_font()))
		var about := UiTheme.label(o["about"], 18, C_MUTED)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(about)
		if not al().remote():
			var perk := UiTheme.label(("" if not held.is_empty() else "Dolunca: ") + String(o["perk"]), 18, C_TEXT)
			perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(perk)
	if m["rank"] == "lider":
		body.add_child(_note("Makamı, aşağıda üyenin yanındaki “Makam ver” düğmesiyle verirsin."))
	elif not al().remote() and m.get("office", "") == "":
		body.add_child(_note("Haftanın üç ittifak görevini de bitirirsen lider sana boş bir makam verir."))

# --- Davet -------------------------------------------------------------------------

## Officers call people in: by name, or from the governors nearby.
func _call_people(body: VBoxContainer, m: Dictionary) -> void:
	var inv: RefCounted = al().invites
	body.add_child(_section("İttifaka davet et"))
	var h := HBoxContainer.new()
	h.name = "InviteRow"
	h.add_theme_constant_override("separation", 10)
	body.add_child(h)
	var edit := LineEdit.new()
	edit.name = "InviteEdit"
	edit.placeholder_text = "Oyuncunun adını yaz" if al().remote() else "Valinin adını yaz"
	edit.max_length = 30
	edit.custom_minimum_size = Vector2(0, 54)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 21)
	h.add_child(edit)
	h.add_child(_action("Invite", "Davet et", func(): return await inv.invite(edit.text), "Davetin yola çıktı.", false, true))
	for x in inv.sent():
		var who: String = x["name"]
		var line := HBoxContainer.new()
		line.name = "Sent_" + who.replace(" ", "_")
		line.add_theme_constant_override("separation", 10)
		body.add_child(line)
		line.add_child(_pic(UiTheme.icon("mektup"), 36))
		var l := _note("%s davet edildi, cevabı bekleniyor." % who)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(l)
		line.add_child(_action("TakeBack", "Geri al", func(): return await inv.take_back(who), "Davet geri alındı."))
	if al().remote():
		return
	var full: bool = int(m["members"].size()) >= int(m.get("capacity", al().CAP))
	if full:
		body.add_child(_note("İttifakta boş yer yok. Genel sekmesinden diplomasi puanı aktarıp yer aç.", true))
		return
	for c in inv.candidates(12 if _all_near else 3):
		var line := HBoxContainer.new()
		line.name = "Near_" + String(c["owner"]).replace(" ", "_")
		line.add_theme_constant_override("separation", 12)
		body.add_child(line)
		line.add_child(Hanging.make(GameState.banner_of(c["owner"]), Vector2(36, 50)))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(v)
		v.add_child(UiTheme.label(String(c["owner"]) + ("  [%s]" % c["tag"] if c["tag"] != "" else ""), 20, C_TEXT, UiTheme.bold_font()))
		var about := UiTheme.label("%s Sv. %d, %s  ·  %s" % [c["city"], c["level"], GameData.island_brief(c["island"]).get("name", ""), inv.chance_word(c["chance"])], 18, C_MUTED)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(about)
		var owner: String = c["owner"]
		line.add_child(_action("Invite", "Davet et", func(): return await inv.invite(owner), "%s davet edildi." % owner, false, true))
	var more: Button = d._button("Daha az göster" if _all_near else "Yakındaki bütün valiler", false)
	more.name = "MoreNear"
	more.custom_minimum_size = Vector2(0, 50)
	more.pressed.connect(func():
		_all_near = not _all_near
		d._rebuild())
	body.add_child(more)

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
	for a in rows:
		var row := PanelContainer.new()
		row.name = "Alliance_" + String(a["id"])
		row.add_theme_stylebox_override("panel", UiTheme.frame("row"))
		body.add_child(row)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		row.add_child(r)
		r.add_child(_shield(a, 72))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(v)
		v.add_child(UiTheme.label(String(a["name"]) + ("  · örnek" if a["sample"] else ""), 22, C_TEXT, UiTheme.bold_font()))
		var info := UiTheme.label("%d / %d üye · %d puan · %s" % [a["members"], a.get("capacity", al().CAP), a["score"], "kapı açık" if a["open"] else "başvuruyla"], 18, C_MUTED)
		v.add_child(info)
		if a["about"] != "":
			var about := UiTheme.label(a["about"], 17, C_MUTED)
			about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(about)
		var id: String = a["id"]
		var look: Button = d._button("İncele", false)
		look.name = "Look"
		look.custom_minimum_size = Vector2(110, 54)
		look.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		look.pressed.connect(func(): _go(id))
		r.add_child(look)
		if not m.is_empty():
			if m["id"] == id:
				r.add_child(_badge("Senin ittifakın"))
			continue
		for b in _doors(a, need):
			r.add_child(b)

# --- Kur ------------------------------------------------------------------------

func _found(body: VBoxContainer) -> void:
	var need: String = al().requirement()
	if need != "":
		body.add_child(_note(need, true))
	var tag := _field(body, "TagEdit", "Kısaltma", "2–5 harf, ör. HLAL", al().TAG_MAX)
	var name_edit := _field(body, "NameEdit", "Ad", "ör. Hilal Yoldaşları", al().NAME_MAX)
	var about := _area(body, "AboutEdit", "Tanıtım", "", "Ne iş yaparsınız, kimleri arıyorsunuz?")
	var open := [true]
	var door: Button = d._button("Kapı açık: herkes katılabilir", true)
	door.name = "Door"
	door.custom_minimum_size = Vector2(0, 56)
	door.pressed.connect(func():
		open[0] = not open[0]
		door.text = "Kapı açık: herkes katılabilir" if open[0] else "Başvuruyla: vekiller seçer")
	body.add_child(door)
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
		body.add_child(UiTheme.label("Başvurular", 22, C_GOLD, UiTheme.bold_font()))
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
		body.add_child(UiTheme.label("İttifak bilgileri", 22, C_GOLD, UiTheme.bold_font()))
		var ann := _area(body, "AnnouncementEdit", "Duyuru", m["announcement"], "Bütün üyelerin göreceği haber")
		var about := _area(body, "AboutEdit", "Tanıtım", m["about"], "Listede görünen tanıtım")
		var open := [bool(m["open"])]
		var door: Button = d._button("", open[0])
		door.name = "Door"
		door.custom_minimum_size = Vector2(0, 56)
		var label_door := func(): door.text = "Kapı açık: herkes katılabilir" if open[0] else "Başvuruyla: vekiller seçer"
		label_door.call()
		door.pressed.connect(func():
			open[0] = not open[0]
			label_door.call())
		body.add_child(door)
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
	body.add_child(UiTheme.label("İttifak sancağı", 22, C_GOLD, UiTheme.bold_font()))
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
	body.add_child(UiTheme.label("Rütbeler ve yetkiler", 22, C_GOLD, UiTheme.bold_font()))
	body.add_child(_note("Lider her şeyi yapar: rütbe verir, liderliği devreder, ittifakı dağıtır."))
	for key in al().RIGHTS:
		var on: bool = key in m["rights"]
		var text := "Vekil · %s" % al().RIGHTS[key]
		if m["rank"] == "lider":
			var b: Button = d._button(text, on)
			b.name = "Right_" + key
			b.icon = UiTheme.icon("onay" if on else "kilit")
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 26)
			b.custom_minimum_size = Vector2(0, 54)
			b.pressed.connect(func():
				var err: String = await al().set_right(key, not on)
				if err != "":
					d.notice.emit(err, true)
				d._rebuild())
			body.add_child(b)
		else:
			body.add_child(_note("%s: %s" % [text, "evet" if on else "hayır"]))
	body.add_child(_note("Her üye: sohbet, hazineye bağış, diplomasi puanı, takas, müttefike asker ve mal gönderme, müttefikten asker isteme."))

# --- Pieces ---------------------------------------------------------------------

## A button that runs an alliance call and tells how it went. Risky ones ask twice.
func _action(node_name: String, text: String, call: Callable, ok: String, risky := false, primary := false) -> Button:
	var b: Button = d._button(text, primary)
	b.name = node_name
	b.custom_minimum_size = Vector2(150, 54)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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

func _badge(text: String) -> Label:
	var l := UiTheme.label(text, 18, C_INK, UiTheme.bold_font())
	l.add_theme_stylebox_override("normal", UiTheme.box(Color("f0c060"), Color("7a4a1a"), 2, 10))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
