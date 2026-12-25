extends RefCounted
## What the members of the alliance do for each other: the board (a tab of the alliance page)
## and the page of one ally. The rules are in scripts/core/allies.gd; drawn with the parts of
## tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")

var p: RefCounted   # tall_pages.gd
var _owner := ""
var _give := "kereste"
var _want := ""
var _much := 0

func _init(pages: RefCounted) -> void:
	p = pages

func show_ally(owner: String) -> void:
	_owner = owner
	_want = ""
	_much = 0

# --- The board --------------------------------------------------------------------

func board(body: Control) -> void:
	var al := GameState.allies
	_call(body)
	_guests(body)
	var list := al.towns()
	if list.is_empty():
		p._card(body, "Nobody").add_child(p._text("İttifakında henüz haritada şehri olan başka üye yok. Üye geldikçe burada yardımlaşırsınız.", 20, Paper.MUTED))
		return
	p._section(body, "Müttefik şehirler")
	for t in list:
		var v: VBoxContainer = p._card(body, "Ally_" + String(t["spot"]) + "_" + String(t["island"]), false, 6)
		var h: HBoxContainer = p._line(v, 12)
		h.add_child(Hanging.make(GameState.banner_of(t["owner"]), Vector2(58, 80)))
		var c: VBoxContainer = p._column(h, 2)
		p._head(c, t["city"], 24)
		c.add_child(p._text("%s · Seviye %d · %s" % [t["owner"], t["level"], GameData.island_brief(t["island"]).get("name", "")], 19, Paper.MUTED))
		_bond(c, t["owner"])
		var men := al.men_at(t)
		if men > 0:
			c.add_child(p._text("%d askerin orada" % men, 19, Paper.GREEN, true))
		var go: Button = p._btn("Open", "Aç", true, func(): p.d.open_ally(t["owner"]), 56)
		go.custom_minimum_size.x = 104
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(go)
	p._add(body, p._text("Müttefikler birbirine saldıramaz. Mal, takas ve destek bağı güçlendirir; bağ güçlendikçe sana daha çok asker gelir. Askerin duran müttefik şehri, o adaya seferlerini de kısaltır.", 19, Paper.MUTED))

func _bond(to: Control, owner: String) -> void:
	var n := GameState.allies.bond(owner)
	var h: HBoxContainer = p._line(to, 8)
	h.add_child(p._pic(UiTheme.icon("anlasma"), 26))
	var bar: ProgressBar = p._bar(h, 16)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.value = n / 100.0
	h.add_child(UiTheme.label("Bağ %d" % n, 18, Paper.INK, UiTheme.bold_font()))

## An ally under attack: who comes, how many, and how long there is.
func _call(body: Control, only := "") -> void:
	var al := GameState.allies
	var c := al.call_()
	if c.is_empty() or only != "" and c["owner"] != only:
		return
	var t := al.town_of(c["owner"])
	var v: VBoxContainer = p._card(body, "Call", true)
	var h: HBoxContainer = p._line(v, 12)
	h.add_child(p._pic(UiTheme.icon("uyari"), 58))
	var w: VBoxContainer = p._column(h, 2)
	w.add_child(p._text("%s yardım istiyor!" % c["owner"], 24, Paper.RED, true))
	w.add_child(p._text("%s, %d askerle %s üstüne yürüyor. Garnizonda %d asker var." % [c["by"], GameState.Battle.count(c["foe"]), t["city"],
		GameState.Battle.count(GameState._ai_base(t["island"], t["level"])["units"]) + al.men_at(t)], 20, Paper.INK))
	var left: Label = p._text("", 20, Paper.INK, true)
	w.add_child(left)
	var way: int = GameState.travel_seconds(GameState.city["island"], t["island"])
	p._live(func():
		var s := maxi(0, int(float(c["at"]) - GameState.now()))
		left.text = "Çarpışmaya %s · yolun %s" % [GameState.format_duration(s), GameState.format_duration(way)]
		left.add_theme_color_override("font_color", Paper.GREEN if way < s else Paper.RED))
	v.add_child(p._btn("Help", "Destek gönder", true, func(): p.d.open_raid(t["island"], t["spot"], "support")))

## Allies' men on our walls.
func _guests(body: Control) -> void:
	var list := GameState.allies.guests()
	if list.is_empty():
		return
	var v: VBoxContainer = p._card(body, "Guests")
	p._head(v, "Seni koruyanlar", 24)
	for g in list:
		var h: HBoxContainer = p._line(v, 10)
		h.add_child(Hanging.make(GameState.banner_of(g["owner"]), Vector2(40, 54)))
		var l: Label = p._text("", 20, Paper.INK)
		h.add_child(l)
		p._live(func():
			var now := GameState.now()
			l.text = "%s · %d asker · %s" % [g["owner"], GameState.Battle.count(g["units"]),
				"%s sonra varacak" % GameState.format_duration(int(float(g["at"]) - now)) if now < float(g["at"]) else "%s daha kalacak" % GameState.format_duration(maxi(0, int(float(g["until"]) - now)))])

# --- One ally ---------------------------------------------------------------------

func fill(body: Control) -> void:
	var d: Control = p.d
	var al := GameState.allies
	var t := al.town_of(_owner)
	d.title_label.text = "Müttefik · %s" % t.get("city", _owner)
	if t.is_empty() or not al.is_ally(_owner):
		p._card(body, "Gone").add_child(p._text("Bu vali artık müttefikin değil.", 22, Paper.MUTED))
		return
	var v: VBoxContainer = p._card(body, "Town")
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(Hanging.make(GameState.banner_of(_owner), Vector2(92, 128)))
	var c: VBoxContainer = p._column(h, 3)
	p._head(c, _owner, 28)
	c.add_child(p._text("%s · Seviye %d · %s" % [t["city"], t["level"], GameData.island_brief(t["island"]).get("name", "")], 20, Paper.MUTED))
	_bond(c, _owner)
	var force: Dictionary = GameState.ai_city(t["island"], t["spot"])
	p._stats(body, "Force", [
		[UiTheme.icon("harp"), "Garnizonu", func(): return GameState.format_amount(GameState.Battle.count(force["units"]))],
		[UiTheme.icon("gemi"), "Donanması", func(): return GameState.format_amount(GameState.Battle.count(force["fleet"]))],
		[UiTheme.icon("sancak"), "Surları", func(): return str(int(force["wall"]))]])
	_call(body, _owner)
	for m in al.ours_at(t):
		var card: VBoxContainer = p._card(body, "Ours")
		var row: HBoxContainer = p._line(card, 12)
		row.add_child(p._pic(UiTheme.icon("destek"), 48))
		row.add_child(p._text("%d askerin bu şehri koruyor." % GameState.Battle.count(m["units"]), 21, Paper.GREEN, true))
		var id: String = m["id"]
		var back: Button = p._btn("CallBack", "Geri çağır", false, func():
			if GameState.recall_station(id):
				d.notice.emit("Askerlerin eve dönüyor", false)
				d._rebuild(), 54)
		back.custom_minimum_size.x = 150
		back.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(back)
	p._link(body, "Support", UiTheme.icon("destek"), "Destek askeri gönder", "Askerin onun surunda durur, istediğin an döner", func(): d.open_raid(t["island"], t["spot"], "support"))
	p._link(body, "Goods", UiTheme.icon("odul"), "Mal gönder", "Bağınızı güçlendirir", func(): d.open_gift(t["island"], t["spot"]))
	p._link(body, "See", UiTheme.icon("sehir"), "Şehri gör", "Sokaklarında gez", func(): d.visit_wanted.emit(t["island"], t["spot"]))
	_ask(body)
	_swap(body)

func _ask(body: Control) -> void:
	var al := GameState.allies
	var v: VBoxContainer = p._card(body, "Ask")
	p._head(v, "Asker iste", 24)
	var men := al.would_send(_owner)
	v.add_child(p._text("%s, %s şehrini %d saat koruması için %d asker yollar. Bağ %d azalır." % [_owner, GameState.city["name"],
		int(GameData.allies["guests"]["hours"]), GameState.Battle.count(men), int(GameData.allies["guests"]["cost"])], 20, Paper.INK))
	var why := al.check_ask(_owner)
	if why != "":
		v.add_child(p._text(why, 20, Paper.RED))
		return
	v.add_child(p._btn("AskMen", "Asker iste", true, func():
		var said := al.ask(_owner)
		p.d.notice.emit(said if said != "" else "%s askerlerini yola çıkardı" % _owner, said != "")
		p.d._rebuild()))

## One for one, up to what the bond allows in a day.
func _swap(body: Control) -> void:
	var al := GameState.allies
	var wares := al.wares(_owner)
	if not _want in wares:
		_want = wares[0]
	if _give == _want:
		_give = "kereste" if _want != "kereste" else "mermer"
	var v: VBoxContainer = p._card(body, "Swap")
	p._head(v, "Takas · bire bir", 24)
	v.add_child(p._text("Kendi malını onun malıyla değiştir. Bugün en çok %s birim." % GameState.format_amount(al.swap_left(_owner)), 20, Paper.MUTED))
	for side in [["Give", "Verdiğin", p.GOODS.filter(func(r): return r != _want), _give], ["Want", "Aldığın", wares, _want]]:
		var h: HBoxContainer = p._line(v, 8)
		var word: Label = UiTheme.label(side[1], 20, Paper.INK, UiTheme.bold_font())
		word.custom_minimum_size.x = 92
		h.add_child(word)
		for res in side[2]:
			var b: Button = p._btn("%s_%s" % [side[0], res], "", false, func():
				if side[0] == "Give":
					_give = res
				else:
					_want = res
				p.d._rebuild(), 62)
			b.icon = UiTheme.resource_icon(res)
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.tooltip_text = GameData.resource_name(res)
			b.custom_minimum_size.x = 70
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			var on: bool = res == side[3]
			for state in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(state, UiTheme.box(Color("fff3cf") if on else Color("fffdf6"), Paper.GOLD if on else Color("d8c49a"), 4 if on else 1, 14))
			h.add_child(b)
	var most := mini(al.swap_left(_owner), maxi(0, GameState.amount(_give)))
	_much = mini(_much if _much > 0 else most, most)
	var row: HBoxContainer = p._line(v, 10)
	var slider := HSlider.new()
	slider.name = "SwapAmount"
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(120, 48)
	slider.max_value = maxi(1, most)
	slider.step = 1
	slider.editable = most > 0
	slider.value = _much
	slider.value_changed.connect(func(x: float): _much = int(x))
	row.add_child(slider)
	var go: Button = p._btn("SwapGo", "", true, func():
		var said := al.swap(_owner, _give, _want, _much)
		p.d.notice.emit(said if said != "" else "Şayka takas için yola çıktı", said != "")
		_much = 0
		p.d._rebuild())
	v.add_child(go)
	var why: Label = p._text("", 19, Paper.RED)
	v.add_child(why)
	p._live(func():
		go.text = "%s %s ver, %s al" % [GameState.format_amount(_much), GameData.resource_name(_give).to_lower(), GameData.resource_name(_want).to_lower()]
		why.text = al.check_swap(_owner, _give, _want, _much)
		why.visible = why.text != ""
		go.disabled = why.visible)
