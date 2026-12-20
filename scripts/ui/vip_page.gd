extends RefCounted
## The VIP page inside the city dialog: Hünkâr Beratı, Fermanlar, Rütbe, Cüzdan, Defter.
## Prices and rules live in GameState (SHOP, BERAT_BONUS, FERMANS, VIP_RANKS);
## purchases go through the Vip autoload (server first when online).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const C_TEXT := Color("f7e6c9")
const C_MUTED := Color("cfb995")
const C_GOLD := Color("f0c060")
const C_INK := Color("3b2412")
const C_TURQ := Color("7fd6c6")

var d: Control
var tab := "berat"
## A purchase waiting for its second tap.
var _armed := ""

func _init(dialog: Control) -> void:
	d = dialog

func gs() -> Node:
	return d.get_node("/root/GameState")

func vip() -> Node:
	return d.get_node("/root/Vip")

func fill(body: VBoxContainer) -> void:
	var row: HBoxContainer = d._tab_row([["berat", "Berat"], ["ferman", "Fermanlar"], ["rutbe", "Rütbe"], ["cuzdan", "Cüzdan"], ["defter", "Defter"]], tab,
		func(id: String):
			tab = id
			_armed = ""
			d._rebuild())
	row.name = "VipTabs"
	for b in row.get_children():
		b.custom_minimum_size.x = 170
	body.add_child(row)
	if tab != "berat":
		body.add_child(_purse())
	match tab:
		"berat": _berat(body)
		"ferman": _fermans(body)
		"rutbe": _ranks(body)
		"cuzdan": _wallet(body)
		"defter": d._fill_ledger()

## Balance and rank on every tab.
func _purse() -> Control:
	var h := HBoxContainer.new()
	h.name = "Purse"
	h.add_theme_constant_override("separation", 12)
	h.add_child(_pic(preload("res://assets/ui/iznik_07/muhur.webp"), 54))
	var amount := UiTheme.label("%s Tuğra" % gs().format_amount(gs().tugra()), 28, C_GOLD, UiTheme.title_font())
	amount.name = "Balance"
	UiTheme.outline(amount, 5)
	h.add_child(amount)
	var rank := UiTheme.label("·  Rütbe: %s" % gs().vip_rank_name(), 22, C_TEXT, UiTheme.bold_font())
	h.add_child(rank)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(spacer)
	var where := UiTheme.label("Sunucu cüzdanı" if vip().remote() else "Deneme bakiyesi · gerçek ödeme kapalı", 17, C_MUTED)
	where.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(where)
	return h

# --- Hünkâr Beratı ---------------------------------------------------------------

func _berat(body: VBoxContainer) -> void:
	var on: bool = gs().berat_active()
	var head := PanelContainer.new()
	head.name = "BeratState"
	head.add_theme_stylebox_override("panel", UiTheme.frame("card"))
	body.add_child(head)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	head.add_child(h)
	h.add_child(_pic(preload("res://assets/ui/iznik_09/damga.webp"), 76))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(UiTheme.label("Hünkâr Beratı", 28, C_INK, UiTheme.title_font()))
	var state := "%s Tuğra   ·   %s" % [gs().format_amount(gs().tugra()), gs().format_span(gs().berat_left()) + " kaldı" if on else "Her şehirde ikinci usta"]
	var st := UiTheme.label(state, 21, Color("1f6b5c") if on else C_INK, UiTheme.bold_font())
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(st)
	# What it gives, two columns of pictures and words.
	var perks := GridContainer.new()
	perks.name = "Perks"
	perks.columns = 2
	perks.add_theme_constant_override("h_separation", 18)
	perks.add_theme_constant_override("v_separation", 6)
	# Shown at first: the tab is otherwise half empty. The toggle can fold it away.
	perks.visible = true
	var b: Dictionary = gs().BERAT_BONUS
	var lines := [
		[UiTheme.icon("insa"), "İkinci usta: her şehirde aynı anda 2 inşaat"],
		[UiTheme.icon("sure"), "İnşaatlar %%%d daha hızlı" % absi(int(b["build_time_pct"]))],
		[UiTheme.icon("kaynaklar"), "Ocaklarda %%%d fazla üretim" % int(b["site_pct"])],
		[UiTheme.resource_icon("akce"), "Vergide %%%d fazla akçe" % int(b["tax_pct"])],
		[UiTheme.icon("kilit"), "Depo koruması %%%d artar" % int(b["safe_pct"])],
		[preload("res://assets/ui/iznik_09/defter.webp"), "Divan Defteri dahil"],
		[UiTheme.icon("odul"), "Günün sandığından 2 kat Tuğra"],
		[UiTheme.icon("git"), "5 dakikadan kısa inşaatlar bedava biter"],
	]
	for line in lines:
		var p := HBoxContainer.new()
		p.add_theme_constant_override("separation", 10)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_child(_pic(line[0], 34))
		var l := UiTheme.label(line[1], 20, C_TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p.add_child(l)
		perks.add_child(p)
	var plans := HBoxContainer.new()
	plans.name = "Plans"
	plans.add_theme_constant_override("separation", 14)
	body.add_child(plans)
	for item in ["berat_7", "berat_30"]:
		var s: Dictionary = gs().SHOP[item]
		var card := PanelContainer.new()
		card.name = "Plan_" + item
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.frame("row"))
		plans.add_child(card)
		var c := HBoxContainer.new()
		c.add_theme_constant_override("separation", 12)
		card.add_child(c)
		var cv := VBoxContainer.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_child(cv)
		cv.add_child(UiTheme.label("%d gün" % int(s["days"]), 26, C_GOLD, UiTheme.title_font()))
		c.add_child(_buy_button(item, ("Uzat · %d" if on else "Al · %d") % int(s["cost"])))

	var more: Button = d._button("Ayrıcalıkları gizle  ▴", false)
	more.name = "PerksToggle"
	more.pressed.connect(func():
		perks.visible = not perks.visible
		more.text = "Ayrıcalıkları gizle  ▴" if perks.visible else "Beratın ayrıcalıkları  ▾")
	body.add_child(more)
	body.add_child(perks)

# --- Fermanlar ----------------------------------------------------------------------

func _fermans(body: VBoxContainer) -> void:
	body.add_child(_note("Bir fermanla yedi gün boyunca bütün şehirlerinde bir üretim %25 artar. Süre biterken yeniden alırsan üstüne eklenir."))
	for id in gs().FERMANS:
		var f: Dictionary = gs().FERMANS[id]
		var item: String = "ferman_" + id
		var left: int = gs().ferman_left(id)
		var row := PanelContainer.new()
		row.name = "Ferman_" + id
		row.add_theme_stylebox_override("panel", UiTheme.frame("row"))
		body.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		row.add_child(h)
		h.add_child(_pic(UiTheme.resource_icon(f["icon"]), 52))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(UiTheme.label(gs().SHOP[item]["name"], 22, C_TEXT, UiTheme.bold_font()))
		v.add_child(UiTheme.label("%s +%%%d" % [f["text"], int(f["pct"])], 18, C_MUTED))
		if left > 0:
			v.add_child(UiTheme.label("Etkin · %s kaldı" % gs().format_span(left), 18, C_TURQ, UiTheme.bold_font()))
		h.add_child(_buy_button(item, ("Uzat · %d" if left > 0 else "Al · %d") % int(gs().SHOP[item]["cost"])))

# --- Rütbe ------------------------------------------------------------------------

func _ranks(body: VBoxContainer) -> void:
	var r: int = gs().vip_rank()
	var next: int = gs().vip_next()
	var text := "Harcadığın her Tuğra bir sadakat puanıdır: %d puan." % gs().vip_points()
	if next > 0:
		text += " %s rütbesine %d puan kaldı." % [gs().VIP_RANKS[r + 1]["name"], next]
		var bar := ProgressBar.new()
		bar.name = "RankBar"
		bar.show_percentage = false
		var lo := int(gs().VIP_RANKS[r]["points"])
		bar.max_value = int(gs().VIP_RANKS[r + 1]["points"]) - lo
		bar.value = gs().vip_points() - lo
		bar.custom_minimum_size = Vector2(0, 18)
		bar.add_theme_stylebox_override("background", UiTheme.painted(preload("res://assets/ui/iznik_07/ilerleme_bos.webp"), [4, 3, 4, 3], [0, 0, 0, 0]))
		bar.add_theme_stylebox_override("fill", UiTheme.painted(preload("res://assets/ui/iznik_07/ilerleme_dolu.webp"), [4, 3, 4, 3], [0, 0, 0, 0]))
		body.add_child(_note(text))
		body.add_child(bar)
	else:
		body.add_child(_note(text + " En yüksek rütbedesin."))
	for i in range(gs().VIP_RANKS.size()):
		var k: Dictionary = gs().VIP_RANKS[i]
		var row := PanelContainer.new()
		row.name = "Rank_%d" % i
		row.add_theme_stylebox_override("panel", UiTheme.frame("row"))
		if i > r:
			row.modulate = Color(1, 1, 1, 0.62)
		body.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		row.add_child(h)
		h.add_child(_pic(UiTheme.icon("onay" if i <= r else "kilit"), 40))
		var title := UiTheme.label(k["name"], 23, C_GOLD if i == r else C_TEXT, UiTheme.title_font())
		title.custom_minimum_size = Vector2(150, 0)
		h.add_child(title)
		var perk := UiTheme.label(k["perk"], 19, C_TEXT)
		perk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		perk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(perk)
		h.add_child(UiTheme.label("%d puan" % int(k["points"]), 18, C_MUTED))

# --- Cüzdan ------------------------------------------------------------------------

func _wallet(body: VBoxContainer) -> void:
	body.add_child(UiTheme.label("Tuğra kazanmanın yolları", 22, C_GOLD, UiTheme.bold_font()))
	var pending: int = gs().pending_tugra()
	var ways := [
		["ClaimLevel", UiTheme.icon("kupa"), "Her yeni seviyede %d Tuğra" % gs().TUGRA_PER_LEVEL, "Al · %d" % pending if pending > 0 else ""],
		["Chest", preload("res://assets/ui/iznik_07/sandik.webp"), "Günün sandığında %d Tuğra (üç görevi bitir)" % gs().chest_tugra(), ""],
	]
	for w in ways:
		var row := PanelContainer.new()
		row.name = "Way_" + w[0]
		row.add_theme_stylebox_override("panel", UiTheme.frame("row"))
		body.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		row.add_child(h)
		h.add_child(_pic(w[1], 44))
		var l := UiTheme.label(w[2], 20, C_TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		if w[3] != "":
			var b: Button = d._button(w[3], true)
			b.name = w[0]
			b.custom_minimum_size = Vector2(150, 52)
			b.pressed.connect(func():
				var err: String = await vip().claim_level()
				if err != "":
					d.notice.emit(err, true)
				else:
					d.get_node("/root/Audio").play("reward")
					d.notice.emit("Seviye ödülü alındı", false)
				d._rebuild())
			h.add_child(b)
		elif w[0] == "Chest":
			var go: Button = d._button("Görevler", false)
			go.custom_minimum_size = Vector2(150, 52)
			go.pressed.connect(func(): d.open_tasks("gunluk"))
			h.add_child(go)
	body.add_child(UiTheme.label("Tuğra keseleri", 22, C_GOLD, UiTheme.bold_font()))
	var packs := HBoxContainer.new()
	packs.name = "Packs"
	packs.add_theme_constant_override("separation", 12)
	body.add_child(packs)
	for p in vip().PACKS:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.frame("row"))
		packs.add_child(card)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(v)
		var n := UiTheme.label("%d Tuğra" % int(p["tugra"]), 24, C_GOLD, UiTheme.title_font())
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		var sub := UiTheme.label(String(p["name"]) + ("  " + String(p["extra"]) if p.has("extra") else ""), 17, C_MUTED)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sub)
		var soon: Button = d._button("Yakında", false)
		soon.disabled = true
		soon.custom_minimum_size = Vector2(0, 48)
		v.add_child(soon)
	body.add_child(_note("Kese satışı Google Play ödemesi bağlanınca açılacak; ödeme sunucuda doğrulanmadan Tuğra yüklenmez."))
	body.add_child(UiTheme.label("Hesap dökümü", 22, C_GOLD, UiTheme.bold_font()))
	var history: Array = gs().profile.get("tugra_log", [])
	if history.is_empty():
		body.add_child(_note("Henüz hareket yok."))
	for line in history:
		var h := HBoxContainer.new()
		h.name = "LogLine"
		h.add_theme_constant_override("separation", 12)
		body.add_child(h)
		var when := UiTheme.label(Time.get_datetime_string_from_unix_time(int(line["at"]) + int(Time.get_time_zone_from_system()["bias"]) * 60, true).left(16), 18, C_MUTED)
		when.custom_minimum_size = Vector2(190, 0)
		h.add_child(when)
		var why := UiTheme.label(String(line["why"]), 19, C_TEXT)
		why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(why)
		var amt := int(line["amount"])
		h.add_child(UiTheme.label("%+d" % amt, 20, C_TURQ if amt > 0 else Color("e08a6a"), UiTheme.bold_font()))

# --- Pieces ------------------------------------------------------------------------

## Asks twice before spending Tuğra; short of Tuğra it says how many are missing.
func _buy_button(item: String, text: String) -> Button:
	var cost := int(gs().SHOP[item]["cost"])
	var b: Button = d._button(text + " Tuğra", true)
	b.name = "Buy_" + item
	b.custom_minimum_size = Vector2(220, 58)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var why: String = gs().shop_check(item)
	if why != "":
		b.disabled = true
		b.text = "%d Tuğra eksik" % (cost - gs().tugra()) if gs().tugra() < cost else why.trim_suffix(".")
	elif _armed == item:
		b.text = "Onayla · %d Tuğra" % cost
		b.add_theme_color_override("font_color", Color("fff3b0"))
	b.pressed.connect(func():
		if _armed != item:
			_armed = item
			d._rebuild()
			return
		_armed = ""
		var err: String = await vip().buy(item)
		if err != "":
			d.notice.emit(err, true)
		else:
			d.get_node("/root/Audio").play("reward")
			d.notice.emit("%s alındı. Hayırlı olsun!" % gs().SHOP[item]["name"], false)
		d._rebuild())
	return b

func _note(text: String) -> Label:
	var l := UiTheme.label(text, 19, C_MUTED)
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
