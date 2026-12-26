extends "res://scripts/ui/scene_parts.gd"
## The page of the göç: where the alliance lives, what the move takes, what the town gives up,
## and the voyage while it lasts. Rules: core/goc.gd. Drawn with the parts of tall_pages.gd.

const WorldMap := preload("res://scripts/world_map.gd")

var _to := ""       # the island chosen
var _sure := false

func _init(pages: RefCounted) -> void:
	p = pages

func fresh(island := "") -> void:
	_to = island
	_sure = false

func rules() -> RefCounted:
	return p.gs.goc

func fill(body: Control) -> void:
	var d: Control = p.d
	var goc: RefCounted = rules()
	d.title_label.text = "Göç · %s" % p.gs.city["name"]
	if not goc.data["now"].is_empty():
		_voyage(body)
		return
	var goals: Array = goc.goals()
	if not goals.any(func(g): return g["island"] == _to):
		_to = goals[0]["island"] if goals.size() == 1 else ""
	if goc.in_alliance():
		_ribbon(body, "Şehrini taşı", "Otağ", func(): d.open_alliance())
	if _to != "":
		_choice(body, goals.filter(func(g): return g["island"] == _to)[0])
	else:
		var sea := _sea(body, 250)
		_two(sea, p.gs.city["island"], "")
		_rim(sea)
	_needs(body)
	if not goc.in_alliance():
		var no := _board(body, "NoAlliance", "")
		_say_on(no, "Göç, bir müttefikin yanına yapılır. Önce bir ittifaka katıl.", 20)
		no.add_child(p._btn("Alliance", "İttifaklara bak", true, func(): d.open_alliance()))
		return
	var v := _board(body, "Goals", "Nereye?" if _to == "" else "Öteki adalar")
	if goals.is_empty():
		_say_on(v, "İttifakından kimsenin adasında boş yer yok ya da zaten yanlarındasın.", 20, DIM)
	var grid := _grid(v, "Grid", 2)
	for g in goals:
		_goal(grid, g)

func _needs(body: Control) -> void:
	var goc: RefCounted = rules()
	var v := _board(body, "Needs", "")
	_say_on(v, "Binaların, askerin, malın seninle gelir.", 20, GILT, true)
	var tags := _row_of(v)
	_tag(tags, "Bu göç bedava" if goc.price() == 0 else "%s akçe" % p.gs.format_amount(goc.price()), GOOD if goc.price() == 0 else CREAM)
	_tag(tags, "12–24 saat sürer")
	_tag(tags, "Sonra %d gün ara" % int(goc.rule("days", 14)))
	for n in goc.needs():
		if n["ok"] and n["id"] != "gemi" and n["id"] != "huzur":
			continue
		var line: HBoxContainer = p._line(v, 10)
		line.name = "Need_" + n["id"]
		line.add_child(p._pic(UiTheme.icon("onay" if n["ok"] else "kapat"), 28))
		_say_on(line, n["name"], 20, CREAM if n["ok"] else BAD, not n["ok"], false)

func _goal(grid: Control, g: Dictionary) -> void:
	var id: String = g["island"]
	var many := int(g["mates"])
	var b := _tile(grid, "Goal_" + id, _figure(WorldMap.picture(id)), GameData.island_brief(id)["name"], ("İttifakın yurdu · " if g["yurt"] else "") + ("%d müttefik" % many if many > 0 else "Müttefikin yanı başı"), 196, id == _to, func():
		fresh(id)
		p.d.scroll.scroll_vertical = 0
		p.d._rebuild(), GOOD if many > 0 else DIM)
	var good := _figure(UiTheme.resource_icon(g["resource"]))
	good.position = Vector2(8, 6)
	good.size = Vector2(38, 38)
	b.add_child(good)
	var free := _tag(b, "%d yer" % g["spots"].size())
	free.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	free.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	free.offset_left = -7
	free.offset_right = -7
	free.offset_top = 7

## The island we leave and the one we sail to, our ship between them.
func _two(sea: Control, from: String, to: String) -> void:
	for x in [[from, 0.0], [to, 0.56]] if to != "" else [[from, 0.12]]:
		var isle := _figure(WorldMap.picture(x[0]))
		isle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		isle.anchor_left = x[1]
		isle.anchor_right = x[1] + 0.44
		isle.offset_left = 6
		isle.offset_right = -6
		isle.offset_top = 10
		isle.offset_bottom = -56
		sea.add_child(isle)
		var l := _plate(GameData.island_brief(x[0])["name"], 20)
		l.clip_text = true
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.anchor_left = x[1]
		l.anchor_right = x[1] + 0.44
		l.offset_left = 10
		l.offset_right = -10
		l.offset_top = -50
		l.offset_bottom = -12
		sea.add_child(l)
	var ship := _figure(preload("res://assets/map/dunya/gemi.webp"))
	ship.anchor_left = 0.5 if to != "" else 0.74
	ship.anchor_right = ship.anchor_left
	ship.offset_left = -58
	ship.offset_right = 58
	sea.add_child(ship)
	var sail := func(y: float):
		ship.offset_top = y
		ship.offset_bottom = y + 100.0
	sail.call(76.0)
	var t := ship.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	t.tween_method(sail, 76.0, 84.0, 1.6)
	t.tween_method(sail, 84.0, 76.0, 1.6)

## The island chosen: from here to there, what changes, and the button that starts it.
func _choice(body: Control, g: Dictionary) -> void:
	var goc: RefCounted = rules()
	var gs: Node = p.gs
	var id: String = g["island"]
	var sea := _sea(body, 250)
	_two(sea, gs.city["island"], id)
	_rim(sea)
	var v := _board(body, "Choice", "")
	_say_on(v, "Hazırlık ve yol: %s" % gs.format_span(g["seconds"]), 21, CREAM, true)
	var change: Array = goc.good_change(gs.current, id)
	if not change.is_empty():
		var line: HBoxContainer = p._line(v, 8)
		line.name = "GoodChange"
		line.add_child(p._pic(UiTheme.resource_icon(change[0]), 40))
		line.add_child(p._pic(UiTheme.icon("git"), 26))
		line.add_child(p._pic(UiTheme.resource_icon(change[1]), 40))
		_say_on(line, "Dikkat: bu şehir artık %s değil %s çıkarır." % [GameData.resource_name(change[0]).to_lower(), GameData.resource_name(change[1]).to_lower()], 20, Color("ffc98a"), true, false)
	_say_on(v, "Yoldayken şehre saldırılabilir, şehirden kimse çıkamaz. Varınca %d saat savaşa çıkılmaz." % int(goc.rule("calm_hours", 24)), 19, DIM)
	var why: String = goc.check(id, g["spots"][0])
	var row: HBoxContainer = p._line(v, 10)
	var look: Button = p._btn("Look", "Adaya bak", false, func():
		p.d.close()
		p.d.map_target.emit(id), 60)
	Paper.paint(look, Paper.NAVY)
	look.size_flags_stretch_ratio = 0.6
	row.add_child(look)
	var go: Button = p._btn("Go", ("Evet, yola çık" if _sure else "Göç et") + ("" if goc.price() == 0 else " · %s akçe" % gs.format_amount(goc.price())), true, func():
		if not _sure:
			_sure = true
			p.d._rebuild()
			return
		fresh(id)
		var err: String = await _leave(id, g["spots"])
		p.d.notice.emit(err if err != "" else "Göç başladı", err != "")
		p.d._rebuild(), 60)
	go.disabled = why != ""
	row.add_child(go)
	if why != "":
		_say_on(v, why, 20, BAD)

## Online the place is kept on the shared map first; someone may have been quicker.
func _leave(island: String, spots: Array) -> String:
	var online: Node = p.d.get_node_or_null("/root/Online")
	for spot in spots:
		if online == null or not online.is_online():
			return rules().start(island, spot)
		var why: String = rules().check(island, spot)
		if why != "":
			return why
		var r: Dictionary = await online.call_rpc("move_city", {"p_city_id": p.gs.city["id"], "p_island": island, "p_spot": spot, "p_seconds": rules().duration(p.gs.city["island"], island)})
		if r["code"] >= 300:
			return "Sunucu şu an izin vermiyor, biraz sonra yine dene."
		if r.get("data") == true:
			return rules().start(island, spot)
	return "Bu ada az önce doldu."

func _voyage(body: Control) -> void:
	var goc: RefCounted = rules()
	var gs: Node = p.gs
	var now_: Dictionary = goc.data["now"]
	var i: int = gs.city_index(now_["city"])
	var sea := _sea(body, 250)
	_two(sea, gs.cities[i]["island"], now_["island"])
	_rim(sea)
	var v := _board(body, "Voyage", "%s yolda" % gs.cities[i]["name"])
	_say_on(v, "Yeni yurdu %s" % GameData.island_brief(now_["island"])["name"], 21, CREAM, true)
	var bar := _gauge(v, 0, 1, "", Color("3f9a57"), 32)
	p._live(func():
		(bar.get_node("Words") as Label).text = "Kalan %s" % gs.format_span(goc.seconds_left())
		bar.value = clampf(inverse_lerp(float(now_["start"]), float(now_["end"]), gs.now()), 0.0, 1.0))
	_say_on(v, "Şehir varana kadar eski yerinde yaşar: üretim ve inşaat sürer. Askerin nöbette kalsın.", 19, DIM)
	v.add_child(p._btn("CallOff", "Emin misin? Dokun, vazgeç" if _sure else "Göçten vazgeç", false, func():
		if not _sure:
			_sure = true
		else:
			_sure = false
			var online: Node = p.d.get_node_or_null("/root/Online")
			if online != null and online.is_online():
				await online.call_rpc("stay_city", {"p_city_id": now_["city"]})
			goc.call_off()
			p.d.notice.emit("Göçten vazgeçildi, akçen geri geldi" if int(now_["price"]) > 0 else "Göçten vazgeçildi", false)
		p.d._rebuild()))
