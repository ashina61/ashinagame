extends RefCounted
## The page of the göç: where the alliance lives, what the move takes, what the town gives up,
## and the voyage while it lasts. Rules: core/goc.gd. Drawn with the parts of tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const WorldMap := preload("res://scripts/world_map.gd")

var p: RefCounted   # tall_pages.gd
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
	_needs(body)
	if not goc.in_alliance():
		p._add(body, p._btn("Alliance", "İttifaklara bak", true, func(): d.open_alliance()))
		return
	if _to != "":
		_choice(body, goals.filter(func(g): return g["island"] == _to)[0])
	p._section(body, "Nereye?" if _to == "" else "Öteki adalar")
	if goals.is_empty():
		p._card(body, "None").add_child(p._text("İttifakından kimsenin adasında boş yer yok ya da zaten yanlarındasın.", 21, Paper.MUTED))
	for g in goals:
		if g["island"] != _to:
			_goal(body, g)

func _needs(body: Control) -> void:
	var goc: RefCounted = rules()
	var v: VBoxContainer = p._card(body, "Needs")
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(preload("res://assets/map/dunya/gemi.webp"), Vector2(104, 92), 4))
	var c: VBoxContainer = p._column(h, 2)
	p._head(c, "Şehrini ittifakının yanına taşı", 25)
	c.add_child(p._text("Binaların, askerin, malın seninle gelir.", 20, Paper.MUTED))
	var tags: HFlowContainer = p._flow(v, 8)
	p._chip(tags, "Bu göç bedava" if goc.price() == 0 else "%s akçe" % p.gs.format_amount(goc.price()))
	p._chip(tags, "12–24 saat")
	p._chip(tags, "Sonra %d gün ara" % int(goc.rule("days", 14)))
	for n in goc.needs():
		if n["ok"] and n["id"] != "gemi" and n["id"] != "huzur":
			continue
		var line: HBoxContainer = p._line(v, 10)
		line.name = "Need_" + n["id"]
		line.add_child(p._pic(UiTheme.icon("onay" if n["ok"] else "kapat"), 28))
		line.add_child(p._text(n["name"], 20, Paper.INK if n["ok"] else Paper.RED, not n["ok"]))

func _face(to: Control, island: String, side := 124) -> void:
	to.add_child(p._framed(WorldMap.picture(island), Vector2(side, side * 0.8), 2))

func _good(to: Control, res: String, words: String) -> void:
	var line: HBoxContainer = p._line(to, 6)
	line.add_child(p._pic(UiTheme.resource_icon(res), 32))
	line.add_child(p._text(words, 20, Paper.INK))

func _goal(body: Control, g: Dictionary) -> void:
	var id: String = g["island"]
	var v: VBoxContainer = p._card(body, "Goal_" + id, int(g["mates"]) > 0)
	var h: HBoxContainer = p._line(v, 14)
	_face(h, id)
	var c: VBoxContainer = p._column(h, 2)
	p._head(c, GameData.island_brief(id)["name"], 25)
	if g["yurt"]:
		p._chip(p._flow(c, 6), "İttifakın yurdu")
	c.add_child(p._text("%d müttefikin burada" % g["mates"] if int(g["mates"]) > 0 else "Müttefiklerinin yanı başı", 20, Paper.GREEN if int(g["mates"]) > 0 else Paper.MUTED, true))
	_good(c, g["resource"], "%s · %d boş yer" % [GameData.resource_name(g["resource"]), g["spots"].size()])
	var row: HBoxContainer = p._line(v, 10)
	row.add_child(p._btn("Look", "Adaya bak", false, func():
		p.d.close()
		p.d.map_target.emit(id), 58))
	row.add_child(p._btn("Choose", "Burası olsun", true, func():
		fresh(id)
		p.d.scroll.scroll_vertical = 0
		p.d._rebuild(), 58))

## The island chosen: from here to there, what changes, and the button that starts it.
func _choice(body: Control, g: Dictionary) -> void:
	var goc: RefCounted = rules()
	var gs: Node = p.gs
	var id: String = g["island"]
	var v: VBoxContainer = p._card(body, "Choice", true, 10)
	var h: HBoxContainer = p._line(v, 10)
	for side in [gs.city["island"], id]:
		var c: VBoxContainer = p._column(h, 2)
		var pic: PanelContainer = p._framed(WorldMap.picture(side), Vector2(0, 124), 2)
		pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_child(pic)
		var l: Label = p._text(GameData.island_brief(side)["name"], 21, Paper.HEAD, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
		if side != id:
			h.add_child(p._pic(UiTheme.icon("git"), 48))
	var way: HBoxContainer = p._line(v, 8)
	way.add_child(p._pic(UiTheme.icon("sure"), 32))
	way.add_child(p._text("Hazırlık ve yol: %s" % gs.format_span(g["seconds"]), 21, Paper.INK, true))
	var change: Array = goc.good_change(gs.current, id)
	if not change.is_empty():
		var box := PanelContainer.new()
		box.name = "GoodChange"
		var look := UiTheme.box(Color("fbe7d3"), Color("c9713a"), 1, 12)
		look.set_content_margin_all(10)
		box.add_theme_stylebox_override("panel", look)
		v.add_child(box)
		var line: HBoxContainer = p._line(box, 8)
		line.add_child(p._pic(UiTheme.resource_icon(change[0]), 40))
		line.add_child(p._pic(UiTheme.icon("git"), 26))
		line.add_child(p._pic(UiTheme.resource_icon(change[1]), 40))
		line.add_child(p._text("Dikkat: bu şehir artık %s değil %s çıkarır." % [GameData.resource_name(change[0]).to_lower(), GameData.resource_name(change[1]).to_lower()], 20, Paper.INK, true))
	v.add_child(p._text("Yoldayken şehre saldırılabilir, şehirden kimse çıkamaz. Varınca %d saat savaşa çıkılmaz." % int(goc.rule("calm_hours", 24)), 20, Paper.MUTED))
	var why: String = goc.check(id, g["spots"][0])
	var go: Button = p._btn("Go", ("Evet, yola çık" if _sure else "Göç et") + ("" if goc.price() == 0 else " · %s akçe" % gs.format_amount(goc.price())), true, func():
		if not _sure:
			_sure = true
			p.d._rebuild()
			return
		fresh(id)
		var err: String = await _leave(id, g["spots"])
		p.d.notice.emit(err if err != "" else "Göç başladı", err != "")
		p.d._rebuild())
	go.disabled = why != ""
	v.add_child(go)
	if why != "":
		v.add_child(p._text(why, 20, Paper.RED))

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
	var v: VBoxContainer = p._card(body, "Voyage", true, 10)
	var h: HBoxContainer = p._line(v, 14)
	_face(h, now_["island"], 140)
	var c: VBoxContainer = p._column(h, 4)
	p._head(c, "%s yolda" % gs.cities[i]["name"], 26)
	c.add_child(p._text("Yeni yurdu %s" % GameData.island_brief(now_["island"])["name"], 21, Paper.INK, true))
	var left: Label = p._text("", 22, Paper.GREEN, true)
	c.add_child(left)
	var bar: ProgressBar = p._bar(v, 20)
	p._live(func():
		left.text = "Kalan %s" % gs.format_span(goc.seconds_left())
		bar.value = clampf(inverse_lerp(float(now_["start"]), float(now_["end"]), gs.now()), 0.0, 1.0))
	v.add_child(p._text("Şehir varana kadar eski yerinde yaşar: üretim ve inşaat sürer. Askerin nöbette kalsın.", 20, Paper.MUTED))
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
