extends "res://scripts/ui/scene_parts.gd"
## What the members of the alliance do for each other: the board (a tab of the alliance page)
## and the page of one ally. The rules are in scripts/core/allies.gd.


const WorldMap := preload("res://scripts/world_map.gd")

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
	var v := _board(body, "Allies", "Müttefik şehirler")
	if list.is_empty():
		_say_on(v, "İttifakında henüz haritada şehri olan başka üye yok. Üye geldikçe burada yardımlaşırsınız.", 20, DIM)
		return
	var grid := _grid(v, "Grid", 2)
	for t in list:
		var owner: String = t["owner"]
		var men := al.men_at(t)
		var pic := HBoxContainer.new()
		pic.alignment = BoxContainer.ALIGNMENT_CENTER
		pic.add_theme_constant_override("separation", 6)
		var isle := _figure(WorldMap.picture(t["island"]))
		isle.custom_minimum_size = Vector2(118, 96)
		var flag := Hanging.make(GameState.banner_of(owner), Vector2(62, 84))
		flag.still = true
		flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pic.add_child(flag)
		pic.add_child(isle)
		var b := _tile(grid, "Ally_" + String(t["spot"]) + "_" + String(t["island"]), pic, owner, "%s · %s" % [t["city"], "%d askerin orada" % men if men > 0 else "seviye %d" % t["level"]], 204, men > 0,
			func(): p.d.open_ally(owner), GOOD if men > 0 else DIM, "", 30.0)
		_bond_on(b, owner)
	_say_on(v, "Mal, takas ve destek bağı güçlendirir; bağ güçlendikçe sana daha çok asker gelir. Askerin duran müttefik şehri o adaya seferlerini kısaltır.", 18, DIM)

## The bond with an ally as a bar along the foot of the tile.
func _bond_on(face: Control, owner: String) -> void:
	var n := GameState.allies.bond(owner)
	var bar := _gauge(face, n, 100, "Bağ %d" % n, Color("b98f35"), 22)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(bar.get_node("Words") as Label).add_theme_font_size_override("font_size", 16)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 10
	bar.offset_right = -10
	bar.offset_top = -30
	bar.offset_bottom = -8

func _bond(to: Control, owner: String) -> void:
	var n := GameState.allies.bond(owner)
	_gauge(to, n, 100, "Bağ %d" % n, Color("b98f35"), 26)

## An ally under attack: who comes, how many, and how long there is.
func _call(body: Control, only := "") -> void:
	var al := GameState.allies
	var c := al.call_()
	if c.is_empty() or only != "" and c["owner"] != only:
		return
	var t := al.town_of(c["owner"])
	var v := _board(body, "Call", "")
	var h: HBoxContainer = p._line(v, 12)
	h.add_child(Hanging.make(GameState.banner_of(c["owner"]), Vector2(74, 102)))
	var w: VBoxContainer = p._column(h, 2)
	w.add_child(UiTheme.label("%s yardım istiyor!" % c["owner"], 24, BAD, UiTheme.title_font()))
	_say_on(w, "%s, %d askerle %s üstüne yürüyor. Garnizonda %d asker var." % [c["by"], GameState.Battle.count(c["foe"]), t["city"],
		GameState.Battle.count(GameState._ai_base(t["island"], t["level"])["units"]) + al.men_at(t)], 20, CREAM, false, false)
	var left := _say_on(w, "", 20, CREAM, true, false)
	var way: int = GameState.travel_seconds(GameState.city["island"], t["island"])
	p._live(func():
		var s := maxi(0, int(float(c["at"]) - GameState.now()))
		left.text = "Çarpışmaya %s · yolun %s" % [GameState.format_duration(s), GameState.format_duration(way)]
		left.add_theme_color_override("font_color", GOOD if way < s else BAD))
	v.add_child(p._btn("Help", "Destek gönder", true, func(): p.d.open_raid(t["island"], t["spot"], "support")))

## Allies' men on our walls.
func _guests(body: Control) -> void:
	var list := GameState.allies.guests()
	if list.is_empty():
		return
	var v := _board(body, "Guests", "Seni koruyanlar")
	for g in list:
		var h: HBoxContainer = p._line(v, 10)
		h.add_child(Hanging.make(GameState.banner_of(g["owner"]), Vector2(40, 54)))
		var l := _say_on(h, "", 20, CREAM, false, false)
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
	_ribbon(body, t["city"], "Geri", func(): d.open_alliance("yardim"))
	var hall := _hall(body, "ittifak", 292)
	var flag := Hanging.make(GameState.banner_of(_owner), Vector2(150, 208))
	flag.position = Vector2(16, 12)
	flag.size = Vector2(150, 208)
	hall.add_child(flag)
	var isle := _figure(WorldMap.picture(t["island"]))
	isle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	isle.offset_left = 210
	isle.offset_right = -20
	isle.offset_top = 6
	isle.offset_bottom = -104
	hall.add_child(isle)
	var name_ := _plate(_owner, 25)
	name_.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	name_.offset_left = 190
	name_.offset_right = -14
	name_.offset_top = -100
	name_.offset_bottom = -58
	hall.add_child(name_)
	var where := _plate("%s · Seviye %d" % [GameData.island_brief(t["island"]).get("name", ""), t["level"]], 19)
	where.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	where.offset_left = 190
	where.offset_right = -14
	where.offset_top = -52
	where.offset_bottom = -14
	hall.add_child(where)
	_rim(hall)
	var v := _board(body, "Town", "")
	_bond(v, _owner)
	var force: Dictionary = GameState.ai_city(t["island"], t["spot"])
	var have := _grid(v, "Force", 3)
	for x in [["asker", "Garnizonu", GameState.format_amount(GameState.Battle.count(force["units"])), preload("res://assets/ui/vali/asker.webp")],
			["gemi", "Donanması", GameState.format_amount(GameState.Battle.count(force["fleet"])), preload("res://assets/map/dunya/gemi.webp")],
			["sur", "Surları", "%d. seviye" % int(force["wall"]), WorldMap.picture("hisar_1")]]:
		_tile(have, "Force_" + x[0], _figure(x[3]), x[1], x[2], 124, false, func(): pass, GILT).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call(body, _owner)
	for m in al.ours_at(t):
		var row: HBoxContainer = p._line(_board(body, "Ours", ""), 12)
		row.add_child(p._pic(preload("res://assets/ui/vali/asker.webp"), 60))
		_say_on(row, "%d askerin bu şehri koruyor." % GameState.Battle.count(m["units"]), 21, GOOD, true, false)
		var id: String = m["id"]
		var back: Button = p._btn("CallBack", "Geri çağır", false, func():
			if GameState.recall_station(id):
				d.notice.emit("Askerlerin eve dönüyor", false)
				d._rebuild(), 54)
		Paper.paint(back, Paper.NAVY)
		back.custom_minimum_size.x = 150
		back.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(back)
	var acts := _grid(_board(body, "Acts", ""), "Grid", 3)
	_tile(acts, "Support", _figure(preload("res://assets/ui/vali/muhafiz.webp")), "Asker gönder", "İstediğin an döner", 168, false, func(): d.open_raid(t["island"], t["spot"], "support"))
	_tile(acts, "Goods", _figure(preload("res://assets/ui/vali/ambar.webp")), "Mal gönder", "Bağı güçlendirir", 168, false, func(): d.open_gift(t["island"], t["spot"]))
	_tile(acts, "See", _figure(GameData.building_texture("divan", 12)), "Şehrini gez", "Sokaklarına bak", 168, false, func(): d.visit_wanted.emit(t["island"], t["spot"]))
	_ask(body)
	_swap(body)

func _ask(body: Control) -> void:
	var al := GameState.allies
	var v := _board(body, "Ask", "Asker iste")
	var men := al.would_send(_owner)
	_say_on(v, "%s, %s şehrini %d saat koruması için %d asker yollar. Bağ %d azalır." % [_owner, GameState.city["name"],
		int(GameData.allies["guests"]["hours"]), GameState.Battle.count(men), int(GameData.allies["guests"]["cost"])], 20)
	var why := al.check_ask(_owner)
	if why != "":
		_say_on(v, why, 20, BAD)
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
	var v := _board(body, "Swap", "Takas  ·  bire bir")
	_say_on(v, "Kendi malını onun malıyla değiştir. Bugün en çok %s birim." % GameState.format_amount(al.swap_left(_owner)), 19, DIM)
	for side in [["Give", "Verdiğin", p.GOODS.filter(func(r): return r != _want), _give], ["Want", "Aldığın", wares, _want]]:
		var h: HBoxContainer = p._line(v, 8)
		var word: Label = UiTheme.label(side[1], 20, GILT, UiTheme.title_font())
		word.custom_minimum_size.x = 92
		h.add_child(word)
		for res in side[2]:
			var b := _face(h, "%s_%s" % [side[0], res], Vector2(70, 66), func():
				if side[0] == "Give":
					_give = res
				else:
					_want = res
				p.d._rebuild())
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			b.tooltip_text = GameData.resource_name(res)
			var n := Niche.new()
			n.on = res == side[3]
			n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.add_child(n)
			_picture_on(b, UiTheme.resource_icon(res), 8, 50)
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
	var why := _say_on(v, "", 19, BAD)
	p._live(func():
		go.text = "%s %s ver, %s al" % [GameState.format_amount(_much), GameData.resource_name(_give).to_lower(), GameData.resource_name(_want).to_lower()]
		why.text = al.check_swap(_owner, _give, _want, _much)
		why.visible = why.text != ""
		go.disabled = why.visible)
