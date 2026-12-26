extends "res://scripts/ui/scene_parts.gd"
## A town in our hands: what it brings, how its people bear it, the governor (vali) who
## rules it for us and what he can be told to do. For a blockaded port the customs alone.
## The rules are in scripts/core/vali.gd. The page is one scene: the governor stands in his hall beside
## the dial of the people's anger, the chest, the orders and the choices lie on dark boards below him.
## Pictures: assets/ui/vali (tools/gorsel/sehir3d/arma.py and vali_son.py).

const Town := preload("res://scripts/town_view.gd")
const DIR := "res://assets/ui/vali/"
const ORDER_SIGNS := {"eski": "anahtar", "timar": "basak", "iltizam": "terazi", "vakif": "ibrik", "ordu": "teber"}
const ORDER_NAMES := {"eski": "Eski", "timar": "Tımar", "iltizam": "İltizam", "vakif": "Vakıf", "ordu": "Ordu"}

var _mission := ""
var _sure := ""
var _choosing := false   # another governor is being looked for
var _look := ""          # the man or the order of the town that is being looked at

func _init(pages: RefCounted) -> void:
	p = pages

func show_town(mission_id: String) -> void:
	_mission = mission_id
	_sure = ""
	_choosing = false
	_look = ""

func _held() -> Dictionary:
	for m in GameState.missions:
		if m["id"] == _mission and m["phase"] == "station":
			return m
	return {}

func _say(why: String, good: String) -> void:
	p.d.notice.emit(good if why == "" else why, why != "")
	if why == "":
		p.d._rebuild()

func fill(body: Control) -> void:
	var d: Control = p.d
	var m := _held()
	if m.is_empty():
		d.title_label.text = "Elindeki şehirler"
		p._card(body, "Gone").add_child(p._text("Burası artık senin elinde değil.", 22, Paper.MUTED))
		list(body)
		return
	var n := GameState.neighbor_at(m["island"], m["spot"])
	var land: bool = m["kind"] == "occupy"
	var ruled: bool = land and GameState.vali.has(m)
	d.title_label.text = n["city"]
	if land and (_choosing or not ruled):
		_candidates(body, m, ruled)
		if ruled:
			return
		_income(body, m, land)
		_leave(body, m, land)
		return
	_scene(body, m, n, land)
	_income(body, m, land)
	if ruled:
		_deeds(body, m)
		_taxes(body, m)
		_orders(body, m)
	_leave(body, m, land)

## What a choice does to the haraç and to the people, in two short coloured words.
static func _effects(x: Dictionary) -> Array:
	var out := []
	var pct := int(x.get("tribute_pct", 0))
	if pct != 0:
		out.append(["Haraç %s%%%d" % ["+" if pct > 0 else "−", absi(pct)], pct > 0])
	var anger := float(x.get("unrest", 0.0))
	if anger != 0.0:
		out.append(["Öfke %s" % ("artar" if anger > 0.0 else "azalır"), anger < 0.0])
	var rebels := int(x.get("rising_pct", 0))
	if rebels != 0:
		out.append(["Asiler −%%%d" % absi(rebels), true])
	for res in x.get("goods", {}):
		out.append([String(GameData.resource_name(res)) + " gelir", true])
	return out

## Those words side by side, for the board under a row of choices.
func _chips(to: Control, x: Dictionary) -> void:
	var row: HFlowContainer = p._flow(to, 10)
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	for e in _effects(x):
		var l := UiTheme.label(e[0], 20, GOOD if e[1] else BAD, UiTheme.bold_font())
		var box := UiTheme.box(Color(0, 0, 0, 0.28), Color(1, 1, 1, 0.1), 1, 12)
		box.content_margin_left = 12
		box.content_margin_right = 12
		box.content_margin_bottom = 3
		l.add_theme_stylebox_override("normal", box)
		row.add_child(l)

# --- The governor in office ----------------------------------------------------------------------

func _scene(body: Control, m: Dictionary, n: Dictionary, land: bool) -> void:
	var hall := _hall(body, "divan" if land else "deniz", 410)
	var who: Dictionary = GameState.vali.who(m) if land else {}
	var man := _figure(load(DIR + who["id"] + ".webp") if land else load("res://assets/ui/characters/kaptan_boy.webp"))
	man.position = Vector2(6, 14)
	man.size = Vector2(250, 640)
	man.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if not land else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hall.add_child(man)
	_breathe(man)
	var name_plate := _plate(who["name"] if land else "Kaptan", 23)
	name_plate.position = Vector2(14, 356)
	name_plate.custom_minimum_size.x = 226
	hall.add_child(name_plate)
	var right := VBoxContainer.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	right.offset_left = 262
	right.offset_right = -14
	right.offset_top = 14
	right.offset_bottom = -14
	right.add_theme_constant_override("separation", 6)
	hall.add_child(right)
	var strip := PanelContainer.new()
	var dark := UiTheme.box(Color(0.06, 0.12, 0.2, 0.88), GOLD, 1, 6)
	dark.set_content_margin_all(5)
	dark.content_margin_left = 10
	strip.add_theme_stylebox_override("panel", dark)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(strip)
	var top: HBoxContainer = p._line(strip, 12)
	top.add_child(Hanging.make(GameState.my_banner(), Vector2(52, 74)))
	var c: VBoxContainer = p._column(top, 0)
	for x in [["Seviye %d" % int(n["level"]), 22], [GameData.island_data(m["island"]).get("name", ""), 19], ["%s %s" % [GameState.format_amount(GameState.Battle.count(m["units"] if land else m["fleet"])), "asker garnizonda" if land else "gemi limanda"], 19]]:
		var l := UiTheme.label(x[0], x[1], CREAM, UiTheme.bold_font())
		l.clip_text = true
		c.add_child(l)
	if land:
		var dial := Dial.new()
		dial.name = "People"
		dial.custom_minimum_size = Vector2(0, 154)
		right.add_child(dial)
		var says := UiTheme.label("", 19, CREAM, UiTheme.bold_font())
		says.add_theme_stylebox_override("normal", UiTheme.box(Color(0.06, 0.12, 0.2, 0.8), Color(GOLD, 0.6), 1, 6))
		says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		says.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right.add_child(says)
		p._live(func():
			if not GameState.vali.has(m):
				return
			var now := GameState.vali.unrest(m, GameState.now())
			dial.show_anger(now, GameState.vali.unrest_rate(m))
			var left := GameState.vali.rises_at(m) - GameState.now()
			says.text = "%s sonra isyan: %d asi" % [GameState.format_span(ceili(left)), GameState.vali.rebels(m)] if left < 1.0e9 \
				else "Halk yatışıyor" if GameState.vali.unrest_rate(m) < 0.0 and now > 0.0 else "Şehir sakin"
			says.add_theme_color_override("font_color", BAD if left < 6 * 3600.0 else CREAM))
		var change: Button = p._btn("ChangeVali", "Vali değiştir", true, func():
			_choosing = true
			_look = ""
			p.d._rebuild(), 50)
		Paper.paint(change, Paper.NAVY)
		right.add_child(change)
	else:
		var says := UiTheme.label("Limana gelen tüccarların gümrüğü ve yükünün bir kısmı sana kalır. Pay %d saatte bir yazılır." % int(GameData.vali["customs"]["seized_every_hours"]), 20, CREAM, UiTheme.bold_font())
		var sheet := UiTheme.box(Color(0.06, 0.12, 0.2, 0.85), GOLD, 1, 6)
		sheet.set_content_margin_all(12)
		says.add_theme_stylebox_override("normal", sheet)
		says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		says.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		right.add_child(says)
	_rim(hall)

## The anger of the people as a dial: green, gold, red and a needle that trembles as it rises.
class Dial extends Control:
	var _now := 0.0
	var _shown := -1.0
	var _rate := 0.0
	var _time := 0.0

	func show_anger(now: float, rate: float) -> void:
		_now = now
		_rate = rate
		if _shown < 0.0:
			_shown = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_time += delta
		_shown = lerpf(_shown, _now, minf(1.0, delta * 4.0))
		queue_redraw()

	func _draw() -> void:
		var r := minf(size.x * 0.44, size.y - 26.0)
		var at := Vector2(size.x / 2.0, r + 8.0)
		var back := PackedVector2Array()
		for i in 33:
			back.append(at + Vector2.from_angle(PI + PI * i / 32.0) * (r + 7.0))
		back.append(at + Vector2(r + 7.0, 18))
		back.append(at + Vector2(-r - 7.0, 18))
		draw_colored_polygon(back, Color(0.06, 0.12, 0.2, 0.94))
		back.append(back[0])
		draw_polyline(back, GOLD, 2.5, true)
		var part := [[0.0, 0.4, Color("3f9a5c")], [0.4, 0.7, Color("dda531")], [0.7, 1.0, Color("c8402c")]]
		for x in part:
			draw_arc(at, r - 9.0, PI + PI * x[0] + 0.02, PI + PI * x[1] - 0.02, 24, x[2], 15.0, true)
		for i in 11:
			var way := Vector2.from_angle(PI + PI * i / 10.0)
			draw_line(at + way * (r - 22.0), at + way * (r - 27.0), Color(1, 0.95, 0.8, 0.5), 2.0, true)
		var shake := sin(_time * 23.0) * 0.012 * clampf((_shown - 40.0) / 40.0, 0.0, 1.0)
		var needle := Vector2.from_angle(PI + PI * clampf(_shown / 100.0, 0.0, 1.0) + shake)
		var side := needle.orthogonal() * 5.0
		draw_colored_polygon(PackedVector2Array([at + side, at + needle * (r - 18.0), at - side]), Color("ffe9b8"))
		draw_circle(at, 10.0, GOLD, true, -1.0, true)
		draw_circle(at, 5.0, Color("7a3a12"), true, -1.0, true)
		var font := UiTheme.bold_font()
		var words := "%d" % floori(_shown)
		var face := Color("8fe0a5") if _shown < 40.0 else Color("ffd873") if _shown < 70.0 else Color("ff9a84")
		draw_string(font, at + Vector2(-r, -r * 0.34), words, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 38, face)
		var name_font := UiTheme.title_font()
		draw_string(name_font, Vector2(at.x - r, at.y + 14), "Öfke %s" % ("▲" if _rate > 0.0 else "▼") if absf(_rate) > 0.01 else "Öfke", HORIZONTAL_ALIGNMENT_RIGHT, r * 2.0 - 8.0, 18, CREAM)

# --- Haraç ------------------------------------------------------------------------------------------

func _income(body: Control, m: Dictionary, land: bool) -> void:
	var v := _board(body, "Income", "")
	var h: HBoxContainer = p._line(v, 12)
	var chest: TextureRect = p._pic(preload("res://assets/ui/vali/altin_sandik.webp"), 112)
	h.add_child(chest)
	var c: VBoxContainer = p._column(h, 3)
	c.add_child(UiTheme.label("Haraç sandığı" if land else "Gümrük ve ele geçen mal", 22, Color("f0cf86"), UiTheme.title_font()))
	var by := GameState.vali.rate(m)
	for res in by:
		var one: HBoxContainer = p._line(c, 6)
		one.add_child(p._pic(UiTheme.resource_icon(res), 30))
		var words := UiTheme.label("", 23, CREAM, UiTheme.bold_font())
		one.add_child(words)
		var more := UiTheme.label("", 18, GOOD, UiTheme.bold_font())
		one.add_child(more)
		p._live(func():
			words.text = GameState.format_amount(int(GameState.vali.gathered(m, GameState.now()).get(res, 0)))
			more.text = "+%s/sa" % GameState.format_amount(roundi(GameState.vali.rate(m).get(res, 0.0))))
	var room: ProgressBar = p._bar(c, 12)
	room.max_value = 1.0
	room.add_theme_stylebox_override("fill", UiTheme.box(GOLD, GOLD, 0, 6))
	room.add_theme_stylebox_override("background", UiTheme.box(Color(0, 0, 0, 0.4), Color(1, 1, 1, 0.12), 1, 6))
	var full := UiTheme.label("", 18, Color(CREAM, 0.75))
	full.clip_text = true
	c.add_child(full)
	var take: Button = p._btn("Collect", "Eve gönder", true, func():
		var got := GameState.vali.collect(m)
		if got.is_empty():
			p.d.notice.emit("Henüz toplanmış bir şey yok", true)
		else:
			Audio.play("reward")
			p.d.notice.emit("Depona girdi: %s" % p.d.cost_text(got), false), 60)
	take.size_flags_horizontal = Control.SIZE_SHRINK_END
	take.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	take.custom_minimum_size.x = 158
	h.add_child(take)
	var both := UiTheme.label("Şehir de liman da senin: haraç %%%d fazla" % int(GameData.vali["both_sides_pct"]) if GameState.vali.both(m) else "Limanı da ablukaya alırsan haraç %%%d artar" % int(GameData.vali["both_sides_pct"]), 18, GOOD if GameState.vali.both(m) else Color(CREAM, 0.7))
	both.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	both.visible = land
	v.add_child(both)
	p._live(func():
		var have := 0
		var got := GameState.vali.gathered(m, GameState.now())
		for res in got:
			have += int(got[res])
		for res in m.get("cargo", {}):
			have += int(m["cargo"][res])
		var most := maxi(1, GameState.vali.room(m))
		room.value = float(have) / most
		full.text = "Gemilerde yer: %s / %s" % [GameState.format_amount(have), GameState.format_amount(GameState.vali.room(m))]
		chest.modulate = Color(1, 1, 1) if not got.is_empty() else Color(0.72, 0.72, 0.72)
		take.disabled = got.is_empty())

# --- Orders to him -------------------------------------------------------------------------------------

func _deeds(body: Control, m: Dictionary) -> void:
	var row: HBoxContainer = p._line(_board(body, "Deeds", "Vali'ye emir ver"), 8)
	for x in GameData.vali["deeds"]:
		var id: String = x["id"]
		var b := _face(row, "Do_" + id, Vector2(0, 206), func(): _say(GameState.vali.deed(m, id), "Emir yerine getirildi: %s" % x["name"]))
		var look := Card.new()
		look.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(look)
		var pic := _picture_on(b, load(DIR + id + ".webp"), 8, 84)
		_words_on(b, "Name", x["name"], 21, CREAM, 94, 26, UiTheme.title_font())
		_words_on(b, "What", {"ekmek": "Halk sevinir", "ambar": "Malın yarısı", "asker": "+%d azap" % GameState.vali.recruits(m)}.get(id, ""), 18, Color(CREAM, 0.85), 120, 22)
		var anger := int(x["unrest"])
		_words_on(b, "Anger", "Öfke %s%d" % ["+" if anger > 0 else "−", absi(anger)], 18, BAD if anger > 0 else GOOD, 141, 22)
		var price := _words_on(b, "Price", "", 20, CREAM, 168, 32)
		var coin: TextureRect = p._pic(UiTheme.resource_icon("akce"), 26)
		coin.position = Vector2(12, 171)
		coin.size = Vector2(26, 26)
		b.add_child(coin)
		p._live(func():
			var wait := GameState.vali.deed_wait(m, id)
			var cost := GameState.vali.deed_cost(m, id)
			b.disabled = wait > 0
			look.ready_now = wait <= 0
			pic.modulate = Color(1, 1, 1) if wait <= 0 else Color(0.5, 0.52, 0.56)
			coin.visible = wait <= 0 and cost > 0
			price.text = GameState.format_span(wait) if wait > 0 else GameState.format_amount(cost) if cost > 0 else "Emret")

## The face of an order: a lit niche for the picture, a green or grey foot with its price.
class Card extends Control:
	var ready_now := true:
		set(v):
			if ready_now != v:
				ready_now = v
				queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(UiTheme.box(Color("223f5e") if ready_now else Color("1c2c3f"), GOLD if ready_now else Color("6d6350"), 2, 8), Rect2(Vector2.ZERO, size))
		var middle := Vector2(size.x / 2.0, 52)
		for i in 7:
			draw_circle(middle, 62.0 - i * 8.0, Color(1.0, 0.86, 0.55, 0.035 if ready_now else 0.012), true, -1.0, true)
		draw_style_box(UiTheme.box(Color("2f8f4e") if ready_now else Color("3a4350"), Color("8fd6a3") if ready_now else Color("6d6350"), 1, 6), Rect2(6, 168, size.x - 12, 32))

# --- Tax and order of the town ------------------------------------------------------------------------------

func _taxes(body: Control, m: Dictionary) -> void:
	var row: HBoxContainer = p._line(_board(body, "Choice_tax", "Vergi"), 8)
	for x in GameData.vali["taxes"]:
		var id: String = x["id"]
		var on: bool = m["vali"]["tax"] == id
		var b := _face(row, "tax_" + id, Vector2(0, 124), func(): _say(GameState.vali.set_tax(m, id), "Vali'ye haber gitti: %s" % x["name"]))
		var look := Niche.new()
		look.on = on
		look.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(look)
		_picture_on(b, load(DIR + id + ".webp"), 8, 46, 22)
		_words_on(b, "Name", x["name"], 21, Color("ffe6a8") if on else CREAM, 54, 26, UiTheme.title_font())
		var pct := int(x["tribute_pct"])
		_words_on(b, "Pct", "Haraç %s%%%d" % ["+" if pct > 0 else "−", absi(pct)] if pct != 0 else "Olağan", 18, GOOD if pct > 0 else BAD if pct < 0 else Color(CREAM, 0.8), 79, 20)
		_words_on(b, "Mood", "Öfke azalır" if float(x["unrest"]) < 0.0 else "Öfke çok artar" if float(x["unrest"]) > 3.0 else "Öfke artar", 17, GOOD if float(x["unrest"]) < 0.0 else BAD, 98, 20)

func _orders(body: Control, m: Dictionary) -> void:
	var v := _board(body, "Choice_order", "Yönetim biçimi")
	var row: HBoxContainer = p._line(v, 2)
	var now: String = m["vali"]["order"]
	var look := _look if _look != "" else now
	var shown: Dictionary = {}
	for x in GameData.vali["orders_of_state"]:
		var id: String = x["id"]
		if id == look:
			shown = x
		var b := _face(row, "order_" + id, Vector2(0, 122), func():
			_look = id
			p.d._rebuild())
		var medal := Medal.new()
		medal.on = id == now
		medal.picked = id == look
		medal.sign_of = load("res://assets/ui/emblems/%s.webp" % ORDER_SIGNS.get(id, "kitap"))
		medal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(medal)
		_words_on(b, "Name", ORDER_NAMES.get(id, x["name"]), 19, Color("ffe6a8") if id == look else Color(CREAM, 0.85), 95, 24, UiTheme.title_font())
	var says := UiTheme.label(shown.get("text", ""), 20, CREAM)
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(says)
	_chips(v, shown)
	if look == now:
		var l := UiTheme.label("Şimdi bu düzen var", 20, GOOD, UiTheme.bold_font())
		l.name = "OrderNow"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.y = 56
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		v.add_child(l)
	else:
		v.add_child(p._btn("SetOrder", "Bu düzeni kur · %s akçe" % GameState.format_amount(GameState.vali.change_cost(m)), true, func():
			_look = ""
			_say(GameState.vali.set_order(m, look), "Vali'ye haber gitti: %s" % shown["name"]), 56))

# --- Who shall rule it ------------------------------------------------------------------------------------------

## The three men stand side by side in the hall; a tap makes one step forward.
func _candidates(body: Control, m: Dictionary, ruled: bool) -> void:
	var now: String = m.get("vali", {}).get("who", "")
	var men: Array = GameData.vali["valis"]
	if _look == "" or not men.any(func(x): return x["id"] == _look):
		_look = now if now != "" else String(men[0]["id"])
	var hall := _hall(body, "divan", 470)
	var top := _plate("Vali değiştir" if ruled else "Bu şehre bir vali ata", 24)
	hall.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.offset_top = 12
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_top = 58
	row.offset_bottom = -10
	row.offset_left = 8
	row.offset_right = -8
	row.add_theme_constant_override("separation", 2)
	hall.add_child(row)
	var shown: Dictionary = {}
	for x in men:
		var id: String = x["id"]
		var on := id == _look
		if on:
			shown = x
		var b := _face(row, "Vali_" + id, Vector2(0, 400), func():
			_look = id
			p.d._rebuild())
		if on:
			var glow := Glow.new()
			glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.add_child(glow)
		var man := _picture_on(b, load(DIR + id + ".webp"), 0 if on else 34, 372 if on else 332, -10)
		man.modulate = Color.WHITE if on else Color(0.62, 0.66, 0.74)
		if on:
			_breathe(man)
		var plate := _plate(String(x["name"]).trim_suffix(" Vali"), 21)
		plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		plate.offset_left = 6
		plate.offset_right = -6
		plate.offset_top = -40
		plate.modulate = Color.WHITE if on else Color(0.8, 0.8, 0.8)
		b.add_child(plate)
	_rim(hall)
	var v := _board(body, "Choose", shown["name"])
	var says := UiTheme.label(shown["text"], 21, CREAM)
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(says)
	_chips(v, shown)
	if not ruled:
		var why := UiTheme.label("Vali olmadan şehir yalnız haraç verir. Valiyle vergiyi, düzeni ve ambarı sen yönetirsin; ama halkı kollaman gerekir.", 18, Color(CREAM, 0.72))
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(why)
	var keys: HBoxContainer = p._line(v, 8)
	if ruled:
		var back: Button = p._btn("Back", "Vazgeç", true, func():
			_choosing = false
			_look = ""
			p.d._rebuild())
		Paper.paint(back, Paper.NAVY)
		keys.add_child(back)
	var id: String = shown["id"]
	var post: Button = p._btn("Post_" + id, "Görevde" if id == now else "Ata · %s akçe" % GameState.format_amount(GameState.vali.post_cost(m)), true, func():
		var why := GameState.vali.post(m, id)
		if why == "":
			_choosing = false
			_look = ""
		_say(why, "%s göreve başladı" % shown["name"]))
	post.disabled = id == now
	keys.add_child(post)

# --- Away ---------------------------------------------------------------------------------------------------------

func _leave(body: Control, m: Dictionary, land: bool) -> void:
	var row := HBoxContainer.new()
	row.name = "Leave"
	row.add_theme_constant_override("separation", 10)
	p._add(body, row)
	if land:
		var see: Button = p._btn("Visit", "Şehri gör", true, func(): p.d.visit_wanted.emit(m["island"], m["spot"]))
		Paper.paint(see, Paper.NAVY)
		row.add_child(see)
	var b: Button = p._btn("Recall", "Emin misin?" if _sure == m["id"] else "Orduyu geri çağır" if land else "Ablukayı kaldır", true, func():
		if _sure != m["id"]:
			_sure = m["id"]
			p.d._rebuild()
			return
		_sure = ""
		if GameState.recall_station(m["id"]):
			p.d.notice.emit("Birlikler toplananlarla eve dönüyor", false)
			p.d.close())
	Paper.paint(b, Paper.RED)
	row.add_child(b)

## All towns and ports in our hands as cards; also on the page of our own cities.
func list(body: Control) -> void:
	var all := GameState.vali.holdings()
	if all.is_empty():
		return
	p._section(body, "İşgal ve abluka altındaki şehirler")
	for m in all:
		var n := GameState.neighbor_at(m["island"], m["spot"])
		var land: bool = m["kind"] == "occupy"
		var v: VBoxContainer = p._card(body, "Held_" + m["id"], false, 6)
		var h: HBoxContainer = p._line(v, 12)
		h.add_child(p._framed(UiTheme.icon("sancak" if land else "gemi"), Vector2(76, 76)))
		var c: VBoxContainer = p._column(h, 1)
		p._head(c, n.get("city", "?"), 23)
		c.add_child(p._text("%s · %s" % [GameData.island_data(m["island"]).get("name", ""), "işgal" if land else "abluka"], 19, Paper.MUTED))
		var state: Label = p._text("", 19, Paper.INK)
		c.add_child(state)
		p._live(func():
			var line := "Toplanan %s akçe" % GameState.format_amount(GameState.tribute_of(m))
			if land:
				line += " · öfke %d" % floori(GameState.vali.unrest(m, GameState.now())) if GameState.vali.has(m) else " · vali yok"
			state.text = line)
		var row: HBoxContainer = p._line(v, 8)
		var id: String = m["id"]
		row.add_child(p._btn("Govern", "Yönet", true, func(): p.d.open_governor(id), 56))
		if land:
			var see: Button = p._btn("Visit", "Şehri gör", true, func(): p.d.visit_wanted.emit(m["island"], m["spot"]), 56)
			Paper.paint(see, Paper.NAVY)
			row.add_child(see)
