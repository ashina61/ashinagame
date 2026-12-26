extends RefCounted
## Upright pages where every line has its card: the island monument, a cargo to
## load, the report of a battle and the guide. Drawn with the parts of tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const CARGO_STEP := 50
## Picture of every chapter of the guide (city_dialog.gd GUIDE, in its order).
const CHAPTERS := ["kaynaklar", "sancak", "memnuniyet", "ada", "ilim", "gemi", "sancak", "seferler", "harp", "topcu", "saldir", "divan", "destek", "anlasma", "anlasma", "denizcilik", "divan"]

var p: RefCounted   # tall_pages.gd
## The last tap: what costs Tuğra asks twice.
var _sure := ""
## The open chapter of the guide.
var _chapter := 0

func _init(pages: RefCounted) -> void:
	p = pages

# --- Abide ------------------------------------------------------------------------------

func abide(body: Control) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var island: String = gs.city.get("island", "")
	var def := GameData.island_abide(island)
	var v: VBoxContainer = p._card(body, "Monument")
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(load("res://assets/map/abide_%s.webp" % def.get("id", "sebil")), Vector2(136, 136)))
	var c: VBoxContainer = p._column(h, 5)
	p._head(c, def.get("name", "Abide"), 28)
	c.add_child(p._text(def.get("text", ""), 20, Paper.MUTED))
	var power: Label = p._text("", 20, Paper.INK, true)
	power.name = "AbidePower"
	d._live_labels["a_power"] = power
	v.add_child(power)

	var call_: VBoxContainer = p._card(body, "Blessing", false, 10)
	p._head(call_, "Bereket")
	var state: Label = p._text("", 21, Paper.INK, true)
	state.name = "AbideState"
	d._live_labels["a_state"] = state
	call_.add_child(state)
	var go: Button = p._btn("Activate", "Bereketi çağır", true, func():
		var r: int = gs.activate_abide()
		d.notice.emit("%s bereketi başladı" % def.get("name", "") if r == gs.Abide.OK else d.abide_text(r), r != gs.Abide.OK))
	call_.add_child(go)
	d._live_labels["a_go"] = go

	var gift: VBoxContainer = p._card(body, "Donate", false, 10)
	p._head(gift, "Kereste bağışla")
	var need: Label = p._text("", 20, Paper.INK)
	d._live_labels["a_need"] = need
	gift.add_child(need)
	var bar: ProgressBar = p._bar(gift)
	bar.name = "AbideProgress"
	d._live_labels["a_bar"] = bar
	var row: HBoxContainer = p._line(gift, 8)
	for n in [500, 2000, 5000]:
		var b: Button = p._btn("AbideDonate%d" % n, "+%s" % gs.format_amount(n), false, func():
			var given: int = gs.donate_abide(n)
			if given > 0:
				d.notice.emit("Abideye %s kereste bağışlandı" % gs.format_amount(given), false))
		b.icon = UiTheme.resource_icon("kereste")
		b.add_theme_constant_override("icon_max_width", 30)
		row.add_child(b)
		d._live_labels["a_donate%d" % n] = b
	gift.add_child(p._text("Adadaki komşular da bağış yapar. Abide büyüdükçe bereket güçlenir ve uzar.", 20, Paper.MUTED))

	_lighthouse(body, island)
	if gs.building_level("cami") > 0:
		d._worker_row("imam")
		p._add(body, p._text("Her imam bereketin dinlenme süresini %%%d kısaltır (en çok %%%d). İmamlar vergi ödemez." % [
			int(GameData.abides.get("imam", {}).get("cooldown_cut_pct", 1)), int(GameData.abides.get("imam", {}).get("max_cut_pct", 50))], 20, Paper.MUTED))
		p._level_card(body, "cami", gs.plot_with("cami"))

## The lighthouse lifts the sites of the whole island while it burns.
func _lighthouse(body: Control, island: String) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var pct := int(GameData.realm["lighthouse"]["site_pct"])
	var item: Dictionary = gs.SHOP["fener"]
	var v: VBoxContainer = p._card(body, "Lighthouse", false, 10)
	var h: HBoxContainer = p._line(v, 12)
	h.add_child(p._pic(load("res://assets/ui/iznik_07/fener.webp"), 64))
	var c: VBoxContainer = p._column(h, 2)
	p._head(c, "Deniz feneri", 25)
	c.add_child(p._text("Yandığı sürece bu adadaki bütün ocakların +%%%d verir. Süreler üst üste eklenir." % pct, 20, Paper.MUTED))
	var left: Label = p._text("", 20, Paper.GREEN, true)
	v.add_child(left)
	var go: Button = p._btn("LightUp", "", true, func():
		if _sure != "fener":
			_sure = "fener"
			return
		_sure = ""
		var err: String = await d.get_node("/root/Vip").buy("fener")
		d.notice.emit(err if err != "" else "Fener yandı, ada aydınlandı", err != "")
		d._rebuild())
	v.add_child(go)
	p._live(func():
		var n: int = gs.realm.light_left(island)
		left.visible = n > 0
		left.text = "Yanıyor · %s kaldı" % gs.format_span(n)
		go.disabled = gs.tugra() < int(item["cost"])
		go.text = "Emin misin? %d Tuğra" % item["cost"] if _sure == "fener" else "%d gün yak · %d Tuğra" % [item["days"], item["cost"]])

# --- A cargo to load ----------------------------------------------------------------------

func cargo(body: Control) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var gift: bool = not d._gift.is_empty()
	var town: String = gs.neighbor_at(d._gift["island"], d._gift["spot"]).get("city", "") if gift else gs.cities[d._target]["name"]
	var friend: String = gs.neighbor_at(d._gift["island"], d._gift["spot"]).get("owner", "") if gift else ""
	var ally: bool = gs.allies.is_ally(friend)
	d.title_label.text = ("Mal gönder · %s" if ally else "Hediye gönder · %s" if gift else "Kaynak gönder · %s") % town
	if gift:
		p._card(body, "Why").add_child(p._text("Müttefikine karşılıksız mal gönderirsin. Bağınız güçlenir; dara düştüğünde sana daha çok asker yollar." if ally else "Vali sana kinli. Gönderdiğin mallar kinini kısaltır; kin bitince seninle yine anlaşma yapar.", 20, Paper.INK))
	var trip: Array = [
		[UiTheme.icon("kaynaklar"), "Yükleme", func(): return gs.format_duration(gs.loading_seconds(d._cargo))],
		[UiTheme.icon("sure"), "Yolculuk", func(): return gs.format_duration(gs.travel_seconds(gs.city["island"], gs.cities[d._target]["island"] if not gift else d._gift["island"]))],
		[UiTheme.icon("gemi"), "Şayka / boşta", func(): return "%d / %d" % [gs.ships_for(d._cargo), gs.ships_free()]],
	]
	if ally:
		trip[0] = [UiTheme.icon("anlasma"), "Bağ artar", func(): return "+%d" % gs.allies.worth(friend, d._cargo)]
	elif gift:
		var owner: String = gs.neighbor_at(d._gift["island"], d._gift["spot"]).get("owner", "")
		trip[0] = [UiTheme.icon("memnuniyet"), "Yük siler", func(): return gs.format_span(gs.gift_worth(d._gift["island"], d._gift["spot"], d._cargo))]
		trip[1] = [UiTheme.icon("harp"), "Kin sürer", func(): return gs.format_span(gs.grudge_left(owner))]
	var goal: String = d._gift["island"] if gift else gs.cities[d._target]["island"]
	if not gift:
		trip[1][2] = func(): return gs.format_duration(roundi(gs.travel_seconds(gs.city["island"], goal) * gs.forts.factor(gs.city["island"], goal, false)))
	p._stats(body, "Voyage", trip)
	p.forts.strait_card(body, gs.city["island"], goal, false)
	var load_: VBoxContainer = p._card(body, "Load", false, 4)
	for res in GameData.econ("resources", []):
		if res != "akce":
			_good(load_, res)
	var send: Button = p._btn("Send", "Gönder", true, func():
		var what: Dictionary = d._cargo.duplicate()
		for k in what.keys():
			if int(what[k]) <= 0:
				what.erase(k)
		var result: int = gs.send_gift(d._gift["island"], d._gift["spot"], what) if gift else gs.send_transport(d._target, what)
		if result == gs.Mission.OK:
			d.notice.emit("Şayka yola çıktı", false)
			d.close()
		else:
			d.notice.emit(d.mission_text(result), true))
	p._add(body, send)
	p._live(func():
		var need: int = gs.ships_for(d._cargo)
		send.disabled = need == 0 or need > gs.ships_free()
		send.text = "Yük seç" if need == 0 else "Şayka yetmiyor" if need > gs.ships_free() else "Gönder")

## most: what may be taken of it; everything there is when not given.
func _good(to: Control, res: String, most := -1) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var have: int = maxi(gs.amount(res), 0) if most < 0 else most
	d._cargo[res] = mini(int(d._cargo.get(res, 0)), have)
	var row: HBoxContainer = p._line(to, 10)
	row.modulate.a = 1.0 if have > 0 else 0.5
	row.add_child(p._pic(UiTheme.resource_icon(res), 46))
	var c: VBoxContainer = p._column(row, -2)
	var top: HBoxContainer = p._line(c, 6)
	top.add_child(p._text(GameData.resource_name(res), 21, Paper.INK, true))
	var chosen := UiTheme.label("", 20, Paper.MUTED, UiTheme.bold_font())
	top.add_child(chosen)
	var slider := HSlider.new()
	slider.name = "Cargo_" + res
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0, 40)
	slider.max_value = have
	slider.step = 1
	slider.editable = have > 0
	slider.value = int(d._cargo.get(res, 0))
	slider.value_changed.connect(func(v: float):
		# Round loads, but the very last sack can be taken too.
		d._cargo[res] = have if int(v) > have - CARGO_STEP else int(snappedf(v, CARGO_STEP)))
	c.add_child(slider)
	var all: Button = p._btn("All_" + res, "Hepsi" if most < 0 else "En çok", false, func(): slider.value = 0 if int(d._cargo.get(res, 0)) >= have else have, 52)
	all.custom_minimum_size.x = 92
	all.size_flags_horizontal = Control.SIZE_SHRINK_END
	all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	all.disabled = have <= 0
	row.add_child(all)
	p._live(func(): chosen.text = "%s / %s" % [gs.format_amount(int(d._cargo.get(res, 0))), gs.format_amount(have)])

# --- Choosing who goes ---------------------------------------------------------------------

const KINDS := {"land": ["Kara birlikleri", "harp"], "sea": ["Savaş gemileri", "gemi"]}
## Which list lies open: one at a time, so that the page stays short.
var _open_kind := "land"
var _men: Array = []

## The units at home in two lists that fold, soldiers and warships. Each unit has a
## slider, a number that can be typed, and "Hepsi". Returns whether anybody is home.
func pick_army(body: Control, kinds: Array) -> bool:
	var d: Control = p.d
	var gs: Node = p.gs
	var lists := {}
	for kind in kinds:
		var ids: Array = GameData.units.keys().filter(func(id): return GameData.unit(id)["kind"] == kind and gs.unit_count(id) > 0)
		if not ids.is_empty():
			lists[kind] = ids
	if lists.is_empty():
		return false
	if not lists.has(_open_kind):
		_open_kind = lists.keys()[0]
	var folds := {}
	_men = []
	for kind in lists:
		var card: VBoxContainer = p._card(body, "Army_" + kind, false, 8)
		var head := Button.new()
		head.name = "Fold_" + kind
		head.focus_mode = Control.FOCUS_NONE
		head.custom_minimum_size = Vector2(0, 58)
		head.add_theme_stylebox_override("normal", Paper.key(Paper.NAVY, "normal"))
		head.add_theme_stylebox_override("hover", Paper.key(Paper.NAVY, "normal"))
		head.add_theme_stylebox_override("pressed", Paper.key(Paper.NAVY, "pressed"))
		card.add_child(head)
		var line := HBoxContainer.new()
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 10)
		head.add_child(line)
		line.add_child(p._pic(UiTheme.icon(KINDS[kind][1]), 38))
		var title: Label = p._text(KINDS[kind][0], 23, Color("fff6e2"), true)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.size_flags_vertical = Control.SIZE_EXPAND_FILL
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.add_child(title)
		var sum := UiTheme.label("", 21, Color("ffdf90"), UiTheme.bold_font())
		sum.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sum.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sum.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(sum)
		var list := VBoxContainer.new()
		list.name = "List"
		list.add_theme_constant_override("separation", 10)
		card.add_child(list)
		folds[kind] = list
		var ids: Array = lists[kind]
		var sliders: Array = []
		var quick: HBoxContainer = p._line(list, 8)
		for q in [["Hepsi", 1.0], ["Yarısı", 0.5], ["Hiçbiri", 0.0]]:
			var share: float = q[1]
			quick.add_child(p._btn("%s_%s" % [{1.0: "All", 0.5: "Half", 0.0: "None"}[share], kind], q[0], false, func():
				for sl in sliders:
					sl.value = floorf(sl.max_value * share), 52))
		for id in ids:
			sliders.append(_sender(list, id, kind == "land"))
		if kind == "land":
			_men = sliders
		p._live(func():
			var chosen := 0
			var all := 0
			for id in ids:
				chosen += int(d._raid_counts.get(id, 0))
				all += gs.unit_count(id)
			sum.text = "%s / %s  %s" % [gs.format_amount(chosen), gs.format_amount(all), "▲" if list.visible else "▼"])
		var this: String = kind
		head.pressed.connect(func():
			Audio.play("tap")
			var opens: bool = not folds[this].visible
			for k in folds:
				folds[k].visible = opens and k == this
			_open_kind = this
			d._refresh_live()
			d._fit_scroll.call_deferred())
	for kind in folds:
		folds[kind].visible = kind == _open_kind
	return true

## Shown only while the chosen men do not fit into the free şaykas: how many are missing,
## a button that buys one on the spot and one that leaves behind who has no place.
func ships_short(body: Control) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var men := _men
	var card: VBoxContainer = p._card(body, "ShipsShort", true, 8)
	var row: HBoxContainer = p._line(card, 12)
	row.add_child(p._framed(UiTheme.icon("gemi"), Vector2(84, 76)))
	var c: VBoxContainer = p._column(row, 0)
	var head: Label = p._text("", 23, Paper.RED, true)
	c.add_child(head)
	var why: Label = p._text("", 20, Paper.INK)
	c.add_child(why)
	var keys: HBoxContainer = p._line(card, 8)
	var fit: Button = p._btn("FitArmy", "Sığanı götür", false, func():
		var share: float = float(gs.ships_free() * gs.ship_places()) / maxf(1.0, gs.army_places(d._raid_army("land")))
		for sl in men:
			sl.value = floorf(sl.value * minf(share, 1.0))
		d._refresh_live(), 60)
	keys.add_child(fit)
	var buy: Button = p._btn("BuyShip", "", true, func():
		if gs.buy_ship():
			d.notice.emit("Yeni şayka limanda", false)
		d._refresh_live(), 60)
	keys.add_child(buy)
	p._live(func():
		var lack: int = gs.ships_for_troops(d._raid_army("land")) - gs.ships_free()
		card.get_parent().visible = lack > 0
		if lack <= 0:
			return
		head.text = "%d şayka eksik" % lack
		why.text = "Bir şaykaya %s asker sığar. İskele büyüdükçe daha çoğu sığar." % gs.format_amount(gs.ship_places())
		fit.disabled = gs.ships_free() <= 0
		buy.text = "Şayka al · %s" % gs.format_amount(gs.ship_price()) if gs.building_level("iskele") > 0 else "Önce İskele kur"
		buy.disabled = not gs.can_buy_ship())

## Empty şaykas for the plunder: as many as the player sends, besides those of the men.
func _loot_ships(body: Control) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var card: VBoxContainer = p._card(body, "LootShips", false, 4)
	var top: HBoxContainer = p._line(card, 10)
	top.add_child(p._pic(UiTheme.icon("kaynaklar"), 44))
	top.add_child(p._text("Ganimet için boş şayka", 21, Paper.INK, true))
	var n := UiTheme.label("", 22, Paper.INK, UiTheme.bold_font())
	top.add_child(n)
	var slider := HSlider.new()
	slider.name = "Extra"
	slider.custom_minimum_size = Vector2(0, 46)
	slider.step = 1
	card.add_child(slider)
	slider.value_changed.connect(func(v: float):
		d._raid["extra"] = int(v)
		d._refresh_live())
	p._live(func():
		var army: Dictionary = d._raid_army("land")
		var need: int = gs.ships_for_troops(army)
		var most: int = gs.ships_free() - need
		card.get_parent().visible = most > 0 and need > 0
		if not card.get_parent().visible:
			return
		slider.max_value = most
		var now: int = gs.ships_for_raid(army, int(d._raid.get("extra", -1))) - need
		slider.set_value_no_signal(now)
		n.text = "%d / %d" % [now, most])

## One unit: picture, name, a number to type; under them the slider between − and +.
func _sender(to: Control, id: String, full: bool) -> HSlider:
	var d: Control = p.d
	var gs: Node = p.gs
	var have: int = gs.unit_count(id)
	var row: HBoxContainer = p._line(to, 10)
	row.name = "Send_" + id
	row.add_child(p._framed(d.unit_picture(id), Vector2(76, 92), 4))
	var c: VBoxContainer = p._column(row, 2)
	var top: HBoxContainer = p._line(c, 8)
	top.add_child(p._text(GameData.unit_name(id), 22, Paper.INK, true))
	var field := LineEdit.new()
	field.name = "Number"
	field.custom_minimum_size = Vector2(86, 44)
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.max_length = 6
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	field.select_all_on_focus = true
	field.context_menu_enabled = false
	field.add_theme_font_override("font", UiTheme.bold_font())
	field.add_theme_font_size_override("font_size", 23)
	field.add_theme_color_override("font_color", Paper.INK)
	for state in ["normal", "focus"]:
		field.add_theme_stylebox_override(state, UiTheme.box(Color("fffdf6"), Paper.GOLD if state == "focus" else Color("c9ad7c"), 2, 10))
	field.set_meta("skinned", true)
	top.add_child(field)
	top.add_child(UiTheme.label("/ %s" % gs.format_amount(have), 20, Paper.MUTED, UiTheme.bold_font()))
	var line: HBoxContainer = p._line(c, 6)
	var slider := HSlider.new()
	slider.name = "Count"
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(120, 48)
	slider.step = 1
	slider.max_value = have
	slider.value = clampi(int(d._raid_counts.get(id, have if full else 0)), 0, have)
	d._raid_counts[id] = int(slider.value)
	field.text = str(int(slider.value))
	slider.value_changed.connect(func(v: float):
		d._raid_counts[id] = int(v)
		if not field.has_focus():
			field.text = str(int(v)))
	field.text_changed.connect(func(t: String): slider.value = clampi(t.to_int(), 0, have))
	field.text_submitted.connect(func(_t: String): field.release_focus())
	field.focus_exited.connect(func(): field.text = str(int(slider.value)))
	# Steps that suit the size of the troop: a hundred men are not counted one by one.
	var step := 1 if have <= 20 else 10 if have <= 400 else 100
	for way in [-1, 1]:
		var b: Button = p._btn("Minus" if way < 0 else "Plus", ("−" if way < 0 else "+") + str(step), false, func(): slider.value += step * way, 50)
		b.custom_minimum_size.x = 72
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if way > 0:
			line.add_child(slider)
		line.add_child(b)
	return slider

# --- Setting out: raid, occupation, blockade, march to an own city -------------------------

const RAID_WORDS := {
	"raid": ["Yağma seferi · %s", "Yağmaya çık", "Raid", "Kazanırsan ordun, şaykaların taşıdığı kadar malı alıp eve döner."],
	"occupy": ["İşgal seferi · %s", "İşgale çık", "Occupy", "Kazanırsan askerlerin şehirde kalır, saatlik haraç toplar. Şehre kendi valini atayıp vergisine ve düzenine karışabilirsin."],
	"blockade": ["Liman ablukası · %s", "Ablukaya çık", "Blockade", "Savaş gemilerin limanı kapatır: gümrük ve yakalanan malların bir kısmı sana kalır, öç ordusu çıkamaz, karaya çıkarken deniz savaşı olmaz."],
	"support": ["Destek · %s", "Yola çıkar", "Support", "Askerlerin müttefikinin surunda nöbet tutar; saldırıya uğrarsa yan yana dövüşürsünüz. İstediğin an geri çağırırsın."],
}

func raid(body: Control) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var isl: String = d._raid["island"]
	var spot: String = d._raid["spot"]
	var kind: String = d._raid["kind"]
	var words: Array = RAID_WORDS[kind]
	var n: Dictionary = gs.neighbor_at(isl, spot)
	var town: Dictionary = gs.ai_city(isl, spot)
	var camp: bool = n.get("camp", false)
	var intel: Dictionary = gs.intel(isl, spot)
	var held: Dictionary = gs.stationed_at(isl, spot)
	d.title_label.text = ("Eşkıya baskını · %s" if camp else words[0]) % n.get("city", "")
	# Whom.
	var v: VBoxContainer = p._card(body, "Target", false, 6)
	var h: HBoxContainer = p._line(v, 14)
	if camp:
		h.add_child(p._framed(load("res://assets/map/eskiya.webp"), Vector2(110, 110)))
	else:
		h.add_child(preload("res://scripts/ui/hanging_sancak.gd").make(gs.banner_of(n.get("owner", "")), Vector2(84, 116)))
	var c: VBoxContainer = p._column(h, 3)
	p._head(c, "Eşkıyalar" if camp else str(n.get("owner", "")), 26)
	c.add_child(p._text("Seviye %d · %s" % [town["level"], GameData.island_data(isl).get("name", "")], 20, Paper.INK))
	c.add_child(p._text("Köylerden çaldıklarını saklarlar; her yenilgiden sonra daha kalabalık ve zengin dönerler." if camp else words[3], 20, Paper.MUTED))
	if not held.is_empty():
		v.add_child(p._text("Limanı ablukanda: ordun denizde savaşmadan karaya çıkar." if held["kind"] == "blockade" and kind != "blockade" else "Bu şehir senin %s altında." % ("işgalin" if held["kind"] == "occupy" else "ablukan"), 20, Paper.GREEN, true))
	if kind == "support":
		_support(body, isl, spot, words)
		return
	# What is known.
	var know: VBoxContainer = p._card(body, "Intel", false, 6)
	var line: HBoxContainer = p._line(know, 12)
	line.add_child(p._pic(UiTheme.icon("hafiye"), 46))
	if not intel.is_empty():
		line.add_child(p._text("Hafiye raporu: " + d._intel_text(intel) + ("" if intel.has("units") else " · asker sayısı bilinmiyor"), 20, Paper.INK))
	elif camp:
		var fleet: int = gs.Battle.count(town["fleet"])
		line.add_child(p._text("Tahmin: yaklaşık %d eşkıya, çit seviyesi %d, %s." % [d.round_guess(gs.Battle.count(town["units"])), town["wall"],
			("%d savaş gemisi" % fleet) if fleet > 0 else "savaş gemisi yok"], 20, Paper.INK))
	else:
		line.add_child(p._text("Askeri, suru ve donanması bilinmiyor.", 20, Paper.RED, true))
		var send: Button = p._btn("AskSpy", "Hafiye", false, func(): d.open_diplomacy(isl, spot), 54)
		send.custom_minimum_size.x = 130
		send.size_flags_horizontal = Control.SIZE_SHRINK_END
		line.add_child(send)
	if gs.akin_waiting().get("spot", "") == spot and gs.akin_waiting().get("island", "") == isl:
		p._link(body, "Lead", UiTheme.icon("saldir"), "Ordun burada, seni bekliyor", "Akını yönet", func(): d.akin_wanted.emit(gs.akin_waiting()["id"]))
	if not camp and gs.shielded():
		var warn: Label = p._text("Bir şehre saldırırsan Sultan'ın himayesi kalkar ve sana da saldırılabilir. Geri dönüşü yok.", 20, Paper.RED, true)
		warn.name = "ShieldWarning"
		p._card(body, "Warn", true).add_child(warn)
	if not d._fill_unit_sliders(["sea"] if kind == "blockade" else ["land", "sea"]):
		_nobody(body, "tersane" if kind == "blockade" else "kisla", "Limanda savaş gemisi yok" if kind == "blockade" else "Şehirde asker yok")
		return
	p.forts.strait_card(body, gs.city["island"], isl, true)
	p.pasha.pick(body)
	var led: String = d._raid.get("pasha", "")
	var sums := [[UiTheme.icon("sure"), "Yolculuk", func():
		var way: int = roundi(gs.march_seconds(isl, spot) * gs.forts.factor(gs.city["island"], isl, true))
		return gs.format_duration(int(gs.pashas.way(way, led)) if led != "" else way)]]
	if kind != "blockade":
		sums.append([UiTheme.icon("gemi"), "Şayka / boşta", func(): return "%d / %d" % [gs.ships_for_raid(d._raid_army("land"), int(d._raid.get("extra", -1))), gs.ships_free()]])
		sums.append([UiTheme.icon("kaynaklar"), "Ganimet yeri", func(): return gs.format_amount(gs.ships_for_raid(d._raid_army("land"), int(d._raid.get("extra", -1))) * gs.ship_capacity())])
	p._stats(body, "Sums", sums, sums.size())
	if kind != "blockade":
		ships_short(body)
		_loot_ships(body)
		_forecast(body, isl, spot)
	var lead: bool = kind in ["raid", "blockade"]
	if kind == "blockade":
		_go(body, "Akin", "Donanmayı kendin yönet", func(): d._send_raid(kind, true), func():
			return gs.check_blockade(isl, spot, d._raid_army("sea")))
		p._add(body, p._text("Şehrin savaş gemisi varsa cengi sen yönetirsin: gemilerini rüzgâra göre sürer, borda ateşi açar, düşman gemisini ele geçirebilirsin.", 20, Paper.INK))
	elif lead:
		_go(body, "Akin", "Akına çık: kendin yönet", func(): d._send_raid(kind, true), func():
			return gs.check_raid(isl, spot, d._raid_army("land"), d._raid_army("sea"), kind))
		p._add(body, p._text("Ordun %s varınca savaşı sen yönetirsin: askerini istediğin yere bırakır, top yağdırır, hücum borusu çalarsın. Yakıp yıktığın kadar ganimet alırsın." % ("obaya" if camp else "şehre"), 20, Paper.INK))
	_go(body, words[2], words[1] if not lead else "Serasker yönetsin", func(): d._send_raid(kind), func():
		return gs.check_blockade(isl, spot, d._raid_army("sea")) if kind == "blockade" else gs.check_raid(isl, spot, d._raid_army("land"), d._raid_army("sea"), kind), not lead)
	if kind == "blockade":
		return
	var tip := "Kuşatma turlarla sürer: %s bir tur. Seferler ekranından istediğin an geri çekilebilirsin." % gs.format_duration(gs.round_seconds(spot))
	if held.is_empty() and (gs.Battle.count(intel["fleet"]) > 0 if intel.has("fleet") else not camp):
		tip = "%s önce deniz savaşı olur; kaybedersen asker karaya çıkamaz. Yanında savaş gemisi varsa onu da sen yönetirsin. " % ("Şehrin donanması var:" if intel.has("fleet") else "Şehrin donanması varsa") + tip
	p._add(body, p._text(tip, 20, Paper.MUTED))

## Soldiers for an ally's walls: nothing to spy out, nobody to fight on the way.
func _support(body: Control, isl: String, spot: String, words: Array) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	if not d._fill_unit_sliders(["land"]):
		_nobody(body, "kisla", "Şehirde asker yok")
		return
	p._stats(body, "Sums", [[UiTheme.icon("sure"), "Yolculuk", func(): return gs.format_duration(gs.travel_seconds(gs.city["island"], isl))],
		[UiTheme.icon("gemi"), "Şayka / boşta", func(): return "%d / %d" % [gs.ships_for_troops(d._raid_army("land")), gs.ships_free()]]], 2)
	ships_short(body)
	_go(body, words[2], words[1], func(): d._send_raid("support"), func(): return gs.allies.check_support(isl, spot, d._raid_army("land")))

## The Serasker's word on the army chosen so far; silent until somebody has counted the enemy.
func _forecast(body: Control, isl: String, spot: String) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var l: Label = p._text("", 21, Paper.INK, true)
	l.name = "Forecast"
	p._add(body, l)
	var seen := {"army": null}
	p._live(func():
		var army: Dictionary = d._raid_army("land")
		if seen["army"] == army:
			return
		seen["army"] = army
		var f: Dictionary = gs.forecast(isl, spot, army, d._raid.get("pasha", ""))
		l.visible = not f.is_empty()
		if f.is_empty():
			return
		var easy: bool = f["won"] and f["lost_pct"] <= 25
		l.text = ("Serasker: Ordumuz üstün. Tahminî kayıp %%%d." if easy else "Serasker: Kazanırız ama çetin geçer. Tahminî kayıp %%%d." if f["won"] else "Serasker: Bu ordu yetmez, daha çok asker gerekir. Tahminî kayıp %%%d.") % f["lost_pct"]
		l.add_theme_color_override("font_color", Paper.GREEN if easy else Paper.INK if f["won"] else Paper.RED))

func march(body: Control) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var index: int = d._raid["to"]
	var to: Dictionary = gs.cities[index]
	d.title_label.text = "Konuşlandır · %s" % to["name"]
	p._card(body, "Why").add_child(p._text("%s → %s. Askerler oranın garnizonuna katılır, savaş gemileri limanına demirler." % [gs.city["name"], to["name"]], 20, Paper.INK))
	if not d._fill_unit_sliders():
		_nobody(body, "kisla", "Bu şehirde gönderilecek asker yok")
		return
	p._stats(body, "Sums", [
		[UiTheme.icon("sure"), "Yolculuk", func(): return gs.format_duration(gs.travel_seconds(gs.city["island"], to["island"]))],
		[UiTheme.icon("gemi"), "Şayka / boşta", func(): return "%d / %d" % [gs.ships_for_troops(d._raid_army("land")), gs.ships_free()]]], 2)
	ships_short(body)
	_go(body, "DeployGo", "Yola çıkar", func():
		var r: int = gs.send_deploy(index, d._raid_army("land"), d._raid_army("sea"))
		if r == gs.Mission.OK:
			d.notice.emit("Birlikler yola çıktı", false)
			d.close()
		else:
			d.notice.emit(d.mission_text(r), true),
		func(): return gs.check_deploy(index, d._raid_army("land"), d._raid_army("sea")))

func _nobody(body: Control, home: String, text: String) -> void:
	p._link(body, "Recruit", UiTheme.icon("harp" if home == "kisla" else "gemi"), text, "Kışla'da asker yetiştir" if home == "kisla" else "Tersane'de gemi yap",
		func(): p.d.open_army(home))

## The one big button; while it cannot be pressed it says why.
func _go(body: Control, node_name: String, text: String, does: Callable, check: Callable, main := true) -> void:
	var b: Button = p._btn(node_name, text, main, does)
	p._add(body, b)
	var why: Label = p._text("", 20, Paper.RED, true)
	p._add(body, why)
	p._live(func():
		var r: int = check.call()
		b.disabled = r != p.gs.Mission.OK
		why.visible = b.disabled
		why.text = "" if not b.disabled else "Gönderilecek birlik seç" if r == p.gs.Mission.NO_TROOPS else p.d.mission_text(r))

# --- The report of a battle ----------------------------------------------------------------

## Own attacks and defences. The rest (letters, spies, corsairs) keep their own pages.
func report(body: Control, r: Dictionary) -> void:
	var d: Control = p.d
	var gs: Node = p.gs
	var defense: bool = r.get("kind") == "defense"
	var head: VBoxContainer = p._card(body, "Verdict", r["won"])
	var h: HBoxContainer = p._line(head, 14)
	h.add_child(p._framed(UiTheme.icon("kupa" if r["won"] else "harp"), Vector2(92, 92)))
	var c: VBoxContainer = p._column(h, 2)
	c.add_child(p._text("Zafer!" if r["won"] else "Yenilgi", 28, Paper.GREEN if r["won"] else Paper.RED, true))
	if defense:
		c.add_child(p._text("%s, müttefikin %s şehrine saldırdı." % [r.get("owner", ""), r["target"]] if r.get("mode", "") == "support" else "%s, garnizonuna karşı ayaklandı." % r.get("owner", "") if r.get("mode", "") == "rising" else "%s (%s) %s şehrine saldırdı." % [r.get("owner", ""), r.get("from", ""), r["target"]], 20, Paper.INK))
	else:
		c.add_child(p._text("%s: %s → %s" % [p.ulak.kind_name(r), r.get("from", ""), r["target"]], 20, Paper.INK))
		c.add_child(p._text("%s · seviye %d" % ["Eşkıyalar" if r.get("camp", false) else r.get("owner", ""), int(r.get("level", 1))], 20, Paper.MUTED))
	for line in _verdicts(r, defense):
		head.add_child(p._text(line[0], 20, line[1]))
	p.pasha.mention(head, r)
	if not r["loot"].is_empty():
		var loot: VBoxContainer = p._card(body, "Loot")
		p._head(loot, "Kaybedilen mal" if defense else "Ganimet", 24)
		var goods: Control = p._flow(loot)
		for res in r["loot"]:
			var one: HBoxContainer = p._line(goods, 6)
			one.add_child(p._pic(UiTheme.resource_icon(res), 38))
			one.add_child(UiTheme.label(gs.format_amount(int(r["loot"][res])), 22, Paper.RED if defense else Paper.INK, UiTheme.bold_font()))
	var foe: String = "" if r.get("camp", false) else r.get("owner", "")
	if not r.get("sea", {}).is_empty():
		_fight(body, r["sea"], true, defense, foe, d.harbour_of(r))
	if not r.get("land", {}).is_empty():
		_fight(body, r["land"], false, defense, foe)

func _verdicts(r: Dictionary, defense: bool) -> Array:
	var gs: Node = p.gs
	var out := []
	var mode: String = r.get("mode", "")
	if defense:
		if mode == "rising":
			out.append(["Garnizon isyanı bastırdı. Vergiyi hafiflet ya da ekmek dağıt, yoksa yine ayaklanırlar.", Paper.GREEN] if r["won"] else ["Şehir elinden çıktı; toplanan haraç da orada kaldı.", Paper.RED])
		elif mode == "support":
			out.append(["Askerlerin müttefikinin surunu omuz omuza korudu.", Paper.GREEN] if r["won"] else ["Şehir yağmalandı ama askerin müttefikini yalnız bırakmadı.", Paper.RED])
		elif mode == "blockade":
			if r.get("sea", {}).is_empty():
				out.append(["Limanda savaş gemisi yoktu; düşman denizden rahatça yanaştı.", Paper.MUTED])
			out.append(["Gemilerin limanı korudu.", Paper.GREEN] if r["won"] else ["Liman kapandı: gemi girip çıkamıyor. Donanmanla ablukayı yar ya da fidye öde.", Paper.RED])
		elif r["won"]:
			out.append(["Askerlerin şehri korudu.", Paper.GREEN])
			if int(r.get("spoils", 0)) > 0:
				out.append(["Meydanda kalan silah ve zırhtan %s akçe geldi." % gs.format_amount(int(r["spoils"])), Paper.GREEN])
		elif mode == "occupy":
			out.append(["Düşman askeri şehre yerleşti. Ayaklan, fidye öde ya da çekilmelerini bekle.", Paper.RED])
		elif not r["loot"].is_empty():
			out.append(["Ambar büyüdükçe yağmadan korunan mal da artar.", Paper.MUTED])
		if not r["won"] and mode == "" and gs.siege.sacks() >= 3:
			out.append(["Şehrin durmadan yağmalanıyor: Kuşatma sayfasından uzak bir adaya göç edebilirsin.", Paper.RED])
		return out
	if r.get("blockade", false):
		out.append(["Donanman limanı kapattı. Şehir yavaş toparlanacak, vali öç ordusu çıkaramayacak.", Paper.GREEN])
	elif mode == "blockade" and not r["won"]:
		out.append(["Abluka kırıldı; gemilerin geri dönüyor.", Paper.RED])
	if not r.get("landed", true) and mode != "blockade":
		out.append(["Düşman donanması geçit vermedi; askerler karaya çıkamadan döndü.", Paper.RED])
	if r["loot"].is_empty() and r["won"] and not mode in ["blockade", "revolt", "harbour", "fetih", "devriye", "hisar"]:
		out.append(["Şehrin ambarında alınacak mal kalmamıştı.", Paper.MUTED])
	if mode == "hisar":
		out.append([r.get("words", ""), Paper.GREEN if r.get("taken", false) or r["won"] else Paper.INK])
	if r.get("occupied", false):
		out.append(["Askerlerin şehirde kaldı: haraç topluyorlar. Seferler ekranından geri çağırabilirsin.", Paper.GREEN])
	if float(r.get("revenge_at", 0.0)) > gs.now():
		out.append(["%s öç almak için asker topluyor; %s sonra şehrinde. Kışla ve Surlar'ı hazırla." % [
			r.get("owner", ""), gs.format_duration(int(float(r["revenge_at"]) - gs.now()))], Paper.RED])
	return out

## One battle: what it was, the film of it, and both armies with what they lost.
func _fight(body: Control, fight: Dictionary, sea: bool, defense: bool, foe: String, town := {}) -> void:
	var d: Control = p.d
	var v: VBoxContainer = p._card(body, "Sea" if sea else "Land", false, 10)
	if fight.has("akin"):
		_akin(v, fight)
	else:
		p._head(v, "%s · %d tur" % ["Deniz savaşı" if sea else "Sur önünde savunma" if defense else "Meydan muharebesi", fight["rounds"].size()], 24)
	var facts: Array[String] = []
	if int(fight.get("wall_start", 0)) > 0:
		facts.append("Sur %d → %d" % [fight["wall_start"], fight["wall_end"]])
	if not fight["rounds"].is_empty() and fight["rounds"][-1].has("morale"):
		var morale: Array = fight["rounds"][-1]["morale"]
		var mine := 1 if defense else 0
		facts.append("Son moral: senin %d, düşman %d" % [int(morale[mine]), int(morale[1 - mine])])
	match fight.get("fled", ""):
		"defender":
			facts.append("Ordun teslim oldu" if defense else "Düşman teslim oldu")
		"attacker":
			facts.append("Düşman geri çekildi" if defense else "Ordun geri çekildi")
	if not facts.is_empty():
		v.add_child(p._text(" · ".join(facts), 20, Paper.MUTED))
	if not fight.get("rounds", []).is_empty():
		v.add_child(_ticket(fight, sea, func(): d.watch(fight, sea, defense, foe, Callable(), town)))
		v.add_child(p._btn("SeaReplay" if sea else "LandReplay", "Savaşı izle", true, func(): d.watch(fight, sea, defense, foe, Callable(), town)))
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 12)
	v.add_child(sides)
	_army(sides, "Senin", fight["defender" if defense else "attacker"], Paper.NAVY)
	_army(sides, "Düşman", fight["attacker" if defense else "defender"], Paper.RED)
	var healed: Dictionary = fight["defender" if defense else "attacker"].get("healed", {})
	if not healed.is_empty():
		v.add_child(p._text("Cerrahlar kurtardı: " + d._army_text(healed), 20, Paper.GREEN))

## A raid the player led himself: how far he got, and the raid to watch again.
func _akin(v: VBoxContainer, fight: Dictionary) -> void:
	var a: Dictionary = fight["akin"]
	var h: HBoxContainer = p._line(v, 10)
	var moons := Control.new()
	moons.name = "Moons"
	moons.custom_minimum_size = Vector2(132, 44)
	moons.draw.connect(func():
		for i in 3:
			preload("res://scripts/ui/akin_page.gd").hilal(moons, Vector2(22 + i * 44, 22), 17.0, Color("e0a030") if i < int(a["hilal"]) else Color(0.4, 0.3, 0.2, 0.25)))
	h.add_child(moons)
	var c: VBoxContainer = p._column(h, 0)
	p._head(c, "Akını sen yönettin" if not a.get("defend", false) else "Savunmayı sen yönettin", 24)
	c.add_child(p._text("%s %%%d kadarı yıkıldı · %d:%02d sürdü" % ["Şehrin" if a.has("town") else "Obanın", int(a["pct"]), int(a["seconds"]) / 60, int(a["seconds"]) % 60] + (" · gece" if a.get("night", false) else ""), 20, Paper.MUTED))
	if GameState.Akin.can_replay(a):
		v.add_child(p._btn("AkinReplay", "Akını yeniden izle" if not a.get("defend", false) else "Savunmayı yeniden izle", true, func(): p.d.akin_film.emit(fight)))

## The field of the battle with a play mark on it.
func _ticket(fight: Dictionary, sea: bool, on_tap: Callable) -> Control:
	var pic := TextureRect.new()
	pic.name = "Ticket"
	pic.texture = load("res://assets/map/savas/%s.webp" % ("deniz_an" if sea else ("kusatma" if int(fight.get("wall_start", 0)) > 0 else "meydan")))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.clip_contents = true
	pic.custom_minimum_size.y = 170
	var men: Array = [["kadirga", 1], ["kalyon", 3]] if sea else [["azap", 0], ["yeniceri", 1], ["sipahi", 8]]
	# Loaded here: a picture first loaded while drawing shows as a white box.
	var sheets: Array = ["al", "mavi"].map(func(tone): return load("res://assets/map/savas/%s_%s.webp" % ["gemi" if sea else "er", tone]))
	pic.draw.connect(func():
		var cell := Vector2(448, 352) if sea else Vector2(176, 168)
		for side in 2:
			for i in men.size():
				var row: int = men[i][1]
				var tall := 120.0 if sea else 104.0
				var wide := tall * cell.x / cell.y
				var x := pic.size.x / 2.0 + (-1.0 if side == 0 else 1.0) * (92.0 + i * (84.0 if not sea else 116.0))
				var at := Rect2(Vector2(x - wide / 2.0, pic.size.y - tall - 6.0), Vector2(wide, tall))
				if side == 1:
					at = Rect2(at.position, Vector2(-wide, tall))
				pic.draw_texture_rect_region(sheets[side], at, Rect2(Vector2(0 if sea else 7, row) * cell, cell))
		var c := pic.size / 2.0
		pic.draw_circle(c, 38, Color(0.05, 0.08, 0.12, 0.82), true, -1.0, true)
		pic.draw_arc(c, 38, 0, TAU, 48, Color("ffda8a"), 3.0, true)
		pic.draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -18), c + Vector2(20, 0), c + Vector2(-11, 18)]), Color("ffda8a")))
	p.tap(pic, on_tap)
	return pic

func _army(to: Control, title: String, side: Dictionary, color: Color) -> void:
	var d: Control = p.d
	var v: VBoxContainer = p._column(to, 6)
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.size_flags_stretch_ratio = 1.0
	var name_ := UiTheme.label(title, 22, Color.WHITE, UiTheme.bold_font())
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_.add_theme_stylebox_override("normal", UiTheme.box(color, color.darkened(0.2), 1, 10))
	v.add_child(name_)
	if side["start"].is_empty():
		v.add_child(p._text("Asker yok", 20, Paper.MUTED))
	for unit_id in side["start"]:
		var had := int(side["start"][unit_id])
		var lost := int(side["lost"].get(unit_id, 0))
		var row: HBoxContainer = p._line(v, 8)
		row.add_child(p._pic(d.unit_picture(unit_id), 46))
		var c: VBoxContainer = p._column(row, 1)
		var kind := UiTheme.label(GameData.unit_name(unit_id), 20, Paper.INK, UiTheme.bold_font())
		kind.clip_text = true
		c.add_child(kind)
		var line: HBoxContainer = p._line(c, 8)
		line.add_child(UiTheme.label(str(had), 20, Paper.MUTED))
		line.add_child(UiTheme.label("−%d" % lost if lost > 0 else "kayıp yok", 20, Paper.RED if lost > 0 else Paper.GREEN, UiTheme.bold_font()))
		var bar: ProgressBar = p._bar(c, 8)
		bar.value = float(had - lost) / maxf(had, 1.0)

# --- The guide --------------------------------------------------------------------------------

## Chapters with their pictures; the tapped one opens.
func guide(body: Control, chapters: Array) -> void:
	for i in chapters.size():
		var open := i == _chapter
		var v: VBoxContainer = p._card(body, "Chapter_%d" % i, open)
		var h: HBoxContainer = p._line(v, 12)
		h.add_child(p._pic(UiTheme.icon(CHAPTERS[i] if i < CHAPTERS.size() else "bilgi"), 48))
		var title: Label = p._head(h, chapters[i][0], 24)
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(UiTheme.label("▴" if open else "▾", 26, Paper.HEAD))
		if open:
			v.add_child(p._text(chapters[i][1], 21, Paper.INK))
		var face: Control = v.get_parent()
		face.mouse_filter = Control.MOUSE_FILTER_PASS
		p.tap(face, func():
			_chapter = -1 if open else i
			p.d._rebuild())
