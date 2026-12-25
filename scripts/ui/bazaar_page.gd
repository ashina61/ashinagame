extends RefCounted
## The rulers' market inside the Bedesten: the stalls of the others, and our own offers with the
## desk where a new one is written. Rules: scripts/core/pazar.gd; drawn with tall_pages.gd's parts.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")

var p: RefCounted   # tall_pages.gd
var _only := ""
var _give := "kereste"
var _want := "akce"
var _much := 0
var _price := 0.8   # what is asked against what is given

func _init(pages: RefCounted) -> void:
	p = pages

func _bz() -> RefCounted:
	return GameState.bazaar

func _sack(res: String, n: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.add_child(p._pic(UiTheme.resource_icon(res), 44))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	h.add_child(v)
	v.add_child(UiTheme.label(GameState.format_amount(n), 24, Paper.HEAD, UiTheme.bold_font()))
	v.add_child(UiTheme.label(GameData.resource_name(res), 17, Paper.MUTED))
	return h

## Small square buttons with the picture of a good; one of them lit.
func _goods(to: Control, name_: String, list: Array, now: String, pick: Callable) -> void:
	for res in list:
		var b: Button = p._btn("%s_%s" % [name_, res if res != "" else "all"], "Hepsi" if res == "" else "", false, func(): pick.call(res), 62)
		if res != "":
			b.icon = UiTheme.resource_icon(res)
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.tooltip_text = GameData.resource_name(res)
		else:
			b.add_theme_color_override("font_color", Paper.INK)
		b.custom_minimum_size.x = 74
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var on: bool = res == now
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiTheme.box(Color("fff3cf") if on else Color("fffdf6"), Paper.GOLD if on else Color("d8c49a"), 4 if on else 1, 14))
		to.add_child(b)

# --- The stalls --------------------------------------------------------------------

func stalls(body: Control) -> void:
	var bz := _bz()
	if not bz.remote():
		p._add(body, p._text("Tezgâhlarda şimdilik adaların valileri var. Sunucu açılınca burada gerçek oyuncular mal satacak.", 19, Paper.MUTED))
	var row: HBoxContainer = p._line(body, 8)
	row.name = "Filter"
	_goods(row, "Only", [""] + bz.GOODS + ["akce"], _only, func(res: String):
		_only = res
		p.d._rebuild())
	var rows: Array = await bz.offers(_only)
	if not is_instance_valid(body) or not body.is_inside_tree() and bz.remote():
		return
	if rows.is_empty():
		p._card(body, "NoOffers").add_child(p._text("Bu maldan teklif yok. Başka bir mala bak ya da “Tekliflerim” sekmesinden sen iste.", 20, Paper.MUTED))
	for o in rows:
		var v: VBoxContainer = p._card(body, "Offer_" + str(o["id"]).replace(":", "_"), false, 6)
		var h: HBoxContainer = p._line(v, 10)
		h.add_child(_sack(o["give_res"], o["give_amount"]))
		var arrow: Label = UiTheme.label("⇄", 28, Paper.MUTED, UiTheme.bold_font())
		h.add_child(arrow)
		var pay := _sack(o["want_res"], o["want_amount"])
		pay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(pay)
		var go: Button = p._btn("Take", "Al", true, func():
			var err: String = await bz.take(o)
			p.d.notice.emit(err if err != "" else "Alındı, yük ambarda" if bz.remote() else "Şayka malı almaya çıktı", err != "")
			p.d._rebuild(), 60)
		go.custom_minimum_size.x = 112
		go.size_flags_horizontal = Control.SIZE_SHRINK_END
		h.add_child(go)
		var isl := GameData.island_brief(o["island"])
		var line: Label = p._text("%s, %s · yol %s · %s" % [o["owner"], isl.get("name", ""), GameState.format_span(GameState.travel_seconds(GameState.city.get("island", ""), o["island"])), _deal(o)], 18, Paper.MUTED)
		v.add_child(line)
		var why: Label = p._text("", 18, Paper.RED)
		v.add_child(why)
		p._live(func():
			why.text = bz.check_take(o)
			why.visible = why.text != ""
			go.disabled = why.visible)

## How the offer stands against the merchant next door.
func _deal(o: Dictionary) -> String:
	var bz := _bz()
	if o["want_res"] == "akce":
		var off := roundi(100.0 - bz.ratio(o["give_res"], o["give_amount"], o["want_res"], o["want_amount"]) * 100.0)
		return "tüccardan %%%d ucuz" % off if off > 0 else "tüccarla aynı" if off == 0 else "tüccardan %%%d pahalı" % -off
	if o["give_res"] == "akce":
		var more := roundi(o["give_amount"] / maxf(1.0, GameState.sell_price(o["want_res"]) * o["want_amount"]) * 100.0 - 100.0)
		return "tüccardan %%%d fazla verir" % more if more > 0 else "tüccarla aynı"
	var r := roundi(100.0 - bz.ratio(o["give_res"], o["give_amount"], o["want_res"], o["want_amount"]) * 100.0)
	return "%%%d kârlı" % r if r > 0 else "başa baş" if r == 0 else "%%%d pahalı" % -r

# --- Our own ------------------------------------------------------------------------

func mine(body: Control) -> void:
	var bz := _bz()
	var rows: Array = await bz.mine()
	if not is_instance_valid(body):
		return
	_desk(body, rows.size())
	p._section(body, "Tekliflerim · %d / %d" % [rows.size(), int(bz.rules["mine_max"])])
	if rows.is_empty():
		p._add(body, p._text("Pazarda malın yok. Verdiğin teklif satılınca karşılığı doğrudan ambara girer.", 20, Paper.MUTED))
	for o in rows:
		var v: VBoxContainer = p._card(body, "Mine_%d" % int(o["id"]), false, 6)
		var h: HBoxContainer = p._line(v, 10)
		h.add_child(_sack(o["give_res"], o["give_amount"]))
		h.add_child(UiTheme.label("⇄", 28, Paper.MUTED, UiTheme.bold_font()))
		var pay := _sack(o["want_res"], o["want_amount"])
		pay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(pay)
		var id: int = o["id"]
		var back: Button = p._btn("Cancel", "Geri al", false, func():
			var err: String = await bz.cancel(id)
			p.d.notice.emit(err if err != "" else "Mal ambara döndü", err != "")
			p.d._rebuild(), 60)
		back.custom_minimum_size.x = 124
		back.size_flags_horizontal = Control.SIZE_SHRINK_END
		h.add_child(back)
		if float(o.get("until", 0.0)) > 0.0:
			var left: Label = p._text("", 18, Paper.MUTED)
			v.add_child(left)
			p._live(func(): left.text = "Pazarda %s daha durur" % GameState.format_span(maxi(0, int(float(o["until"]) - GameState.now()))))

func _desk(body: Control, open: int) -> void:
	var bz := _bz()
	var v: VBoxContainer = p._card(body, "Desk", true, 8)
	p._head(v, "Yeni teklif", 24)
	if _give == _want:
		_want = "akce" if _give != "akce" else "kereste"
	for side in [["Give", "Ver"], ["Want", "İste"]]:
		var h: HBoxContainer = p._line(v, 6)
		var word: Label = UiTheme.label(side[1], 20, Paper.INK, UiTheme.bold_font())
		word.custom_minimum_size.x = 52
		h.add_child(word)
		_goods(h, side[0], bz.GOODS + ["akce"], _give if side[0] == "Give" else _want, func(res: String):
			if side[0] == "Give":
				if res == _want:
					_want = _give
				_give = res
			else:
				if res == _give:
					_give = _want
				_want = res
			_much = 0
			p.d._rebuild())
	var most: int = maxi(0, mini(bz.most(_give), GameState.amount(_give)))
	_much = clampi(_much if _much > 0 else most / 2, 0, most)
	var amount := _slider(v, "Amount", 0, maxi(1, most), maxi(1, most / 100), _much)
	var price := _slider(v, "Price", 30, 200, 5, roundi(_price * 100.0))
	var say: Label = p._text("", 22, Paper.HEAD, true)
	var hint: Label = p._text("", 19, Paper.MUTED)
	v.add_child(say)
	v.add_child(hint)
	var go: Button = p._btn("Post", "Pazara koy", true, func():
		var err: String = await bz.post(_give, _much, _want, _asked())
		p.d.notice.emit(err if err != "" else "Malın pazara çıktı", err != "")
		if err == "":
			_much = 0
		p.d._rebuild())
	v.add_child(go)
	amount[0].value_changed.connect(func(x: float): _much = int(x))
	price[0].value_changed.connect(func(x: float): _price = x / 100.0)
	p._live(func():
		amount[1].text = "Miktar\n%s" % GameState.format_amount(_much)
		price[1].text = "Fiyat\n%%%d" % roundi(_price * 100.0)
		var n := _asked()
		say.text = "%s %s karşılığında %s %s" % [GameState.format_amount(_much), GameData.resource_name(_give).to_lower(), GameState.format_amount(n), GameData.resource_name(_want).to_lower()]
		var why: String = bz.check_post(_give, _much, _want, n, open)
		go.disabled = why != ""
		var hours: float = bz.hours_to_sell(_give, _much, _want, n) if _much > 0 else 0.0
		hint.text = why if why != "" else "%%100 tüccarın satış fiyatıdır. Ucuz teklif daha çabuk alıcı bulur." if bz.remote() else \
			"Bu fiyata alıcı zor çıkar; 3 günde satılmazsa mal geri döner." if hours <= 0.0 else "Alıcı aşağı yukarı %s içinde çıkar." % ("1 saat" if hours < 1.5 else "%d saat" % roundi(hours))
		hint.add_theme_color_override("font_color", Paper.RED if why != "" or hours <= 0.0 and not bz.remote() else Paper.MUTED))

func _asked() -> int:
	var bz := _bz()
	return maxi(1, roundi(bz.value(_give, _much) * _price / bz.value(_want, 1)))

func _slider(to: Control, name_: String, low: int, high: int, step: int, now: int) -> Array:
	var h: HBoxContainer = p._line(to, 10)
	var l: Label = UiTheme.label("", 19, Paper.INK, UiTheme.bold_font())
	l.custom_minimum_size.x = 96
	h.add_child(l)
	var s := HSlider.new()
	s.name = name_
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(120, 48)
	s.min_value = low
	s.max_value = high
	s.step = step
	s.value = now
	h.add_child(s)
	return [s, l]
