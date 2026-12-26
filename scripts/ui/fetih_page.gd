extends RefCounted
## Fetih seferi: the map of a land with its eight strongholds along the road, and the page of one of
## them: who holds it, what it gives, and who goes there. Rules: scripts/core/fetih.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Eser := preload("res://scripts/ui/eser_page.gd")
const AkinPage := preload("res://scripts/ui/akin_page.gd")
const KINDS := {"oba": "Eşkıya obası", "kale": "Surlu şehir", "deniz": "Deniz cengi"}
## The picture of an island is 1600 units wide around its middle (scripts/island_map.gd).
const PICTURE := 1600.0
const HIGH := 1130.0         # of the map on the page
const VIEW := Vector2(1290, 2130)      # what of the island is seen
## The road from the southern shore to the lord's seat; places at sea lie further out.
const ROAD := [Vector2(-150, 842), Vector2(392, 598), Vector2(-372, 392), Vector2(424, 84), Vector2(-380, -130), Vector2(418, -418), Vector2(-348, -652), Vector2(178, -842)]
const TINT := {"karatac": Color(0.62, 0.52, 0.60), "sisli": Color(0.86, 0.94, 0.94)}

var p: RefCounted   # tall_pages.gd
var _land := -1
var _stop := -1

func _init(pages: RefCounted) -> void:
	p = pages

func show_land(i := -1) -> void:
	_stop = -1
	_land = i

func show_stop(i: int) -> void:
	_stop = i
	_land = i / GameState.campaign.STOPS

func fill(body: Control) -> void:
	var c: RefCounted = GameState.campaign
	if _land < 0:
		_land = mini(c.front(), c.total() - 1) / c.STOPS
	if _stop >= 0:
		_one(body, _stop)
	else:
		_map(body)

# --- The land ----------------------------------------------------------------------------

func _map(body: Control) -> void:
	var c: RefCounted = GameState.campaign
	var land: Dictionary = c.land(_land)
	p.d.title_label.text = "Fetih seferi"
	var row: HBoxContainer = p._line(body, 6)
	for i in c.rules["lands"].size():
		var b: Button = p._btn("Land_%d" % i, c.land(i)["name"], i == _land, func():
			show_land(i)
			p.d._rebuild(), 54)
		b.add_theme_font_size_override("font_size", 17)
		row.add_child(b)
	var v: VBoxContainer = p._card(body, "About", false, 4)
	p._head(v, "%s · %d / %d" % [land["name"], c.taken(_land), c.STOPS], 27)
	v.add_child(p._text(land["text"], 20, Paper.INK))
	v.add_child(p._text(("Diyar senin: " if c.taken(_land) >= c.STOPS else "Hepsini alırsan kalıcı: ") + Eser.words(land["done"]), 19, Paper.GREEN, true))
	if not c.open():
		v.add_child(p._text(c.check(0), 20, Paper.RED, true))
	if c.front() > 0:
		_purse(body)
	_picture(body)
	var foot: VBoxContainer = p._card(body, "Hint", false, 4)
	foot.add_child(p._text("Ordu bulunduğun şehirden çıkar, savaşı sen yönetirsin; ölen ölür, kalan hemen döner. Her hedefin üç hilâli var, her hilâlin ödülü bir kez alınır.", 19, Paper.MUTED))

func _purse(body: Control) -> void:
	var c: RefCounted = GameState.campaign
	var v: VBoxContainer = p._card(body, "Purse", false, 6)
	var h: HBoxContainer = p._line(v, 12)
	h.add_child(p._pic(UiTheme.resource_icon("akce"), 56))
	var col: VBoxContainer = p._column(h, 4)
	var l: Label = p._text("", 20, Paper.INK, true)
	col.add_child(l)
	var bar: ProgressBar = p._bar(col, 14)
	var go: Button = p._btn("Collect", "Topla", true, func():
		var n: int = c.collect()
		p.d.notice.emit("%s akçe haraç toplandı" % GameState.format_amount(n), false)
		Audio.play("coin", -6.0)
		p.d._rebuild(), 56)
	go.custom_minimum_size.x = 140
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(go)
	p._live(func():
		l.text = "Haraç kesesi: %s / %s · saatte %s" % [GameState.format_amount(c.purse()), GameState.format_amount(int(c.purse_cap())), GameState.format_amount(int(c.tribute_per_hour()))]
		bar.value = c.purse() / maxf(1.0, c.purse_cap())
		go.disabled = c.purse() < 1)
	if int(c.data["rebel"]) >= 0:
		var r: int = c.data["rebel"]
		v.add_child(p._text("%s ayaklandı! Bastırınca yine ganimet verir." % c.stop(r)["name"], 20, Paper.RED, true))
		v.add_child(p._btn("Rebel", "İsyana git", false, func():
			show_stop(r)
			p.d._rebuild(), 54))

func _picture(body: Control) -> void:
	var c: RefCounted = GameState.campaign
	var land: Dictionary = c.land(_land)
	var map := Control.new()
	map.name = "Map"
	map.custom_minimum_size = Vector2(0, HIGH)
	map.clip_contents = true
	map.mouse_filter = Control.MOUSE_FILTER_PASS
	map.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p._add(body, map)
	var tex: Texture2D = load("res://assets/map/ada/%s.webp" % land["art"])
	var from: int = _land * c.STOPS
	var front: int = c.front()
	map.draw.connect(func():
		var k := map.size.y / VIEW.y
		var dot := tex.get_width() / PICTURE
		var see := Vector2(map.size.x / k, VIEW.y)
		map.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, map.size), Rect2(tex.get_size() / 2.0 - see * dot / 2.0, see * dot), TINT.get(land["id"], Color.WHITE))
		for i in c.STOPS - 1:
			var a := _place(map, from + i)
			var b := _place(map, from + i + 1)
			var bend := (a + b) / 2.0 + Vector2(0, 26 if i % 2 == 0 else -26)
			var done: bool = from + i < front
			for n in 13:
				var t := (n + 0.5) / 13.0
				var at := a.lerp(bend, t).lerp(bend.lerp(b, t), t)
				if at.distance_to(a) > 44.0 and at.distance_to(b) > 44.0:
					map.draw_circle(at + Vector2(1, 2), 6.0, Color(0, 0, 0, 0.35))
					map.draw_circle(at, 5.4, Color("ffd76a") if done else Color(0.93, 0.89, 0.8, 0.75)))
	for i in c.STOPS:
		_mark(map, from + i)

func _place(map: Control, i: int) -> Vector2:
	var at: Vector2 = ROAD[i % ROAD.size()]
	if GameState.campaign.stop(i)["kind"] == "deniz":
		at = Vector2(-360, 985) if i % ROAD.size() == 0 else Vector2(signf(at.x) * 500.0, at.y)
	var on := map.size / 2.0 + at * map.size.y / VIEW.y
	return Vector2(clampf(on.x, 84.0, maxf(84.0, map.size.x - 84.0)), minf(on.y, map.size.y - 64.0))

func _mark(map: Control, i: int) -> void:
	var c: RefCounted = GameState.campaign
	var s: Dictionary = c.stop(i)
	var level := int(s["level"])
	var b := Button.new()
	b.name = "Stop_%d" % i
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.size = Vector2(150, 150)
	b.set_meta("skinned", true)
	b.set_meta("plain", true)
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(func():
		show_stop(i)
		p.d._rebuild())
	map.add_child(b)
	map.resized.connect(func(): b.position = _place(map, i) - Vector2(75, 88))
	b.position = _place(map, i) - Vector2(75, 88)
	var pic: Texture2D = load("res://assets/map/dunya/gemi_savas.webp" if s["kind"] == "deniz" else "res://assets/map/eskiya.webp" if s["kind"] == "oba" else "res://assets/map/town_%d.webp" % (1 if level < 8 else 2 if level < 18 else 3 if level < 28 else 4))
	var far: bool = i > c.front()
	var ours: Color = GameState.my_banner()["color"]
	var boss: bool = i % c.STOPS == c.STOPS - 1
	b.draw.connect(func():
		var side := 178.0 if boss else 118.0 if s["kind"] == "deniz" else 148.0
		var r := Rect2(Vector2(75.0 - side / 2.0, 78.0 - side * 0.62), Vector2(side, side * pic.get_height() / pic.get_width()))
		if i == c.front() or c.rises(i):
			var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
			b.draw_set_transform(Vector2(75, 82), 0.0, Vector2(1.0, 0.55))
			b.draw_arc(Vector2.ZERO, 54.0 + 6.0 * beat, 0.0, TAU, 40, Color(1.0, 0.32, 0.22, 0.9) if c.rises(i) else Color(1.0, 0.86, 0.4, 0.95), 6.0, true)
			b.draw_set_transform(Vector2.ZERO)
		b.draw_texture_rect(pic, r, false, Color(0.35, 0.36, 0.4, 0.85) if far else Color.WHITE)
		if i < c.front() and not c.rises(i):
			# Our sancak flies over it.
			var cloth := PackedVector2Array()
			for n in 7:
				cloth.append(Vector2(108 + n * 6, 6 + sin(n * 1.1) * 2.0))
			for n in range(6, -1, -1):
				cloth.append(Vector2(108 + n * 6, 30 + sin(n * 1.1) * 2.0))
			b.draw_line(Vector2(107, 2), Vector2(107, 62), Color("3b2413"), 3.0)
			b.draw_colored_polygon(cloth, ours)
			b.draw_polyline(cloth, Color(0, 0, 0, 0.45), 1.2, true)
			AkinPage.hilal(b, Vector2(125, 18), 7.0, Color("fff1d0"))
		if far:
			b.draw_texture_rect(UiTheme.icon("kilit"), Rect2(55, 34, 40, 40), false)
		for n in 3:
			if c.hilals(i) > 0 or i == c.front():
				AkinPage.hilal(b, Vector2(49 + n * 26, 103), 10.0, Color("ffd24a") if n < c.hilals(i) else Color(0.16, 0.14, 0.12, 0.75))
		var font: Font = UiTheme.bold_font()
		var wide := font.get_string_size(s["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var left := 75.0 - wide / 2.0
		b.draw_style_box(UiTheme.box(Color(0.07, 0.13, 0.23, 0.86), Color("c89a4a"), 1, 9), Rect2(left - 9.0, 116, wide + 18.0, 25))
		b.draw_string(font, Vector2(left, 134), s["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("fff1d0") if not far else Color("b9b2a0")))
	if i == c.front() or c.rises(i):
		var tick := Timer.new()
		tick.wait_time = 0.05
		tick.autostart = true
		tick.timeout.connect(b.queue_redraw)
		b.add_child(tick)

# --- One stronghold -----------------------------------------------------------------------

func _one(body: Control, i: int) -> void:
	var c: RefCounted = GameState.campaign
	var d: Control = p.d
	var s: Dictionary = c.stop(i)
	d.title_label.text = s["name"]
	var v: VBoxContainer = p._card(body, "Target", true, 6)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(load("res://assets/map/dunya/gemi_savas.webp" if s["kind"] == "deniz" else "res://assets/map/eskiya.webp" if s["kind"] == "oba" else "res://assets/map/town_%d.webp" % (1 if int(s["level"]) < 8 else 2 if int(s["level"]) < 18 else 3 if int(s["level"]) < 28 else 4)), Vector2(132, 120), 4))
	var col: VBoxContainer = p._column(h, 3)
	p._head(col, s["name"], 26)
	col.add_child(p._text("%s · seviye %d · %s" % [KINDS[s["kind"]], s["level"], c.land(i / c.STOPS)["lord"]], 19, Paper.MUTED))
	col.add_child(p._text(s["text"], 20, Paper.INK))
	var foe: Dictionary = c.force(i)
	v.add_child(p._text("%s: %s%s" % ["Gemileri" if s["kind"] == "deniz" else "Askeri", ", ".join(foe.keys().map(func(id): return "%d %s" % [foe[id], GameData.unit_name(id).to_lower()])), " · Sur %d" % c.wall(i) if c.wall(i) > 0 else ""], 19, Paper.INK, true))
	_prizes(body, i)
	p._add(body, p._btn("BackToMap", "Haritaya dön", false, func():
		show_land(_land)
		d._rebuild(), 54))
	if i > c.front():
		p._card(body, "Locked").add_child(p._text("Önce önündeki hedefler düşmeli.", 21, Paper.RED, true))
		return
	if i < c.front() and c.hilals(i) >= 3 and not c.rises(i):
		p._card(body, "Held").add_child(p._text("Üç hilâlle senin. Saatte %d akçe haraç öder." % int(int(s["level"]) * float(c.rules["tribute_per_level"])), 21, Paper.GREEN, true))
		return
	var kind: String = c.kind_of(i)
	if not d._fill_unit_sliders([kind]):
		p.orderly._nobody(body, "tersane" if kind == "sea" else "kisla", "Limanda savaş gemisi yok" if kind == "sea" else "Şehirde asker yok")
		return
	p.pasha.pick(body)
	var word: Label = p._text("", 20, Paper.INK, true)
	p._add(body, word)
	p._live(func():
		var ours: float = GameState._force(d._raid_army(kind))
		var share: float = ours / maxf(1.0, GameState._force(foe))
		word.text = "" if ours <= 0.0 else "Serasker: Gücümüz onların %s." % ("çok altında, gitme paşam" if share < 0.6 else "altında, zor olur" if share < 0.95 else "dengi, iyi yönetirsen alırız" if share < 1.4 else "üstünde, alırız")
		word.add_theme_color_override("font_color", Paper.RED if share < 0.95 else Paper.GREEN))
	var why: Label = p._text("", 20, Paper.RED, true)
	var go: Button = p._btn("Attack", "Donanmayı sür" if kind == "sea" else "Hücuma kalk", true, func():
		d.conquest_wanted.emit(i, d._raid_army(kind), String(d._raid.get("pasha", ""))), 66)
	p._add(body, go)
	p._add(body, why)
	p._live(func():
		why.text = c.check(i, d._raid_army(kind), String(d._raid.get("pasha", "")))
		why.visible = why.text != ""
		go.disabled = why.visible)

func _prizes(body: Control, i: int) -> void:
	var c: RefCounted = GameState.campaign
	var v: VBoxContainer = p._card(body, "Prizes", false, 6)
	p._head(v, "İsyanı bastırma ganimeti" if c.rises(i) and c.hilals(i) >= 3 else "Hilâl ödülleri", 23)
	if c.rises(i):
		_prize_line(v, 0, c.prize(i, c.hilals(i), c.hilals(i)), "İsyan")
	for n in 3:
		if n < c.hilals(i):
			if not c.rises(i):
				_prize_line(v, n + 1, {}, "Alındı")
		else:
			# What this one hilâl adds.
			var with: Dictionary = c.prize(i, c.hilals(i), n + 1)
			var less: Dictionary = c.prize(i, c.hilals(i), n) if n > c.hilals(i) or c.rises(i) else {}
			for res in less:
				with[res] = int(with[res]) - int(less[res])
			_prize_line(v, n + 1, with, "")

func _prize_line(to: Control, n: int, goods: Dictionary, word: String) -> void:
	var h: HBoxContainer = p._line(to, 8)
	var stars := Control.new()
	stars.custom_minimum_size = Vector2(84, 34)
	stars.draw.connect(func():
		for k in n:
			AkinPage.hilal(stars, Vector2(16 + k * 26, 17), 10.0, Color("d99a1f")))
	h.add_child(stars)
	if word != "":
		var l: Label = p._text(word, 19, Paper.GREEN if word == "Alındı" else Paper.RED, true)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL if goods.is_empty() else Control.SIZE_SHRINK_BEGIN
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(l)
	for res in goods:
		h.add_child(p._pic(UiTheme.resource_icon(res), 32))
		h.add_child(UiTheme.label(GameState.format_amount(int(goods[res])), 19, Paper.INK, UiTheme.bold_font()))
