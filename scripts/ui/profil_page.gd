extends RefCounted
## The page of the player, four tabs: himself (portrait, level, the road of gifts), his sancak,
## his Tuğra with the Divan Defteri, and the switches of the game. `p` is tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Look := preload("res://scripts/ui/alliance_look.gd")
const Bars := preload("res://scripts/ui/bars.gd")
const Avatar := preload("res://scripts/ui/avatar.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const DayLight := preload("res://scripts/day_light.gd")
const Picker := preload("res://scripts/ui/sancak_picker.gd")
const Plaque := preload("res://scripts/ui/plaque.gd")
const Medal := preload("res://scripts/ui/medal_switch.gd")
const SEAL := preload("res://assets/ui/iznik_07/muhur.webp")
const CHEST := preload("res://assets/ui/iznik_07/sandik.webp")
const LIGHT := Color("fff6e2")
const GOODS := ["akce", "kereste", "mermer", "kahve", "cini", "guherchile"]

var p: RefCounted
## alliance_look.gd draws for a page that has a `d`.
var d: Control
var art: RefCounted
var _writing := ""    # "name" or "city" while it is being changed
var _inside := ""     # "soon" or "reset": what a door of the last tab opened
var _second := -1

func _init(pages: RefCounted) -> void:
	p = pages    # its dialog is not there yet: see fill()

func fresh() -> void:
	_writing = ""
	_inside = ""

func fill(body: Control) -> void:
	if art == null:
		d = p.d
		art = Look.new(self)
	d.title_label.text = {"crest": "Sancağım", "ledger": "Tuğra", "options": "Ayarlar"}.get(d._profile_tab, "Profilim")
	art.tabs(body, [["profile", "Profil", UiTheme.icon("artis"), str(mini(GameState.pending_tugra(), 99)) if GameState.pending_tugra() > 0 else ""],
		["crest", "Sancak", UiTheme.icon("sancak"), ""], ["ledger", "Tuğra", SEAL, ""], ["options", "Ayarlar", UiTheme.icon("ayarlar"), ""]],
		d._profile_tab, func(id): d.open_settings(id))
	match d._profile_tab:
		"crest": _crest(body)
		"ledger": _purse(body)
		"options":
			match _inside:
				"soon": _soon(body)
				"reset": _reset(body)
				_: _options(body)
		_: _self(body)
	Look.settle(body)
	for l in body.find_children("*", "Label", true, false):
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE

# --- Parts ------------------------------------------------------------------------------

## A plate with a ribbon in this colour.
func _plate(body: Control, node_name: String, cloth: Color) -> VBoxContainer:
	var plate := Plaque.make(node_name, cloth)
	p._add(body, plate)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	plate.add_child(v)
	return v

func _gold(text: String) -> Label:
	var l := UiTheme.label(text, 18, Paper.INK, UiTheme.bold_font())
	var look := UiTheme.box(Color("f0c869"), Color("8a5a1a"), 1, 12)
	look.content_margin_left = 10
	look.content_margin_right = 10
	look.content_margin_bottom = 2
	l.add_theme_stylebox_override("normal", look)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return l

func _grid(to: Control, node_name: String, columns: int, gap := 8) -> GridContainer:
	var g := GridContainer.new()
	g.name = node_name
	g.columns = columns
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", gap)
	g.add_theme_constant_override("v_separation", gap)
	p._add(to, g)
	return g

## A picture that opens another page, with a word and what stands there now.
func _door(grid: Control, node_name: String, tex: Texture2D, caption: String, now: String, does: Callable) -> void:
	var b: Button = p._tile(node_name, tex, caption, false, 128 if now != "" else 112)
	if now != "":
		var l := UiTheme.label(now, 16, Paper.GREEN, UiTheme.bold_font())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.clip_text = true
		b.get_node("Face").add_child(l)
	b.pressed.connect(does)
	grid.add_child(b)

# --- Profil -------------------------------------------------------------------------------

func _self(body: Control) -> void:
	var lv := GameState.player_level()
	var v := _plate(body, "ProfileCard", GameState.flag_color())
	var h: HBoxContainer = p._line(v, 16)
	var face := Avatar.new()
	face.name = "BigAvatar"
	face.custom_minimum_size = Vector2(128, 128)
	face.emblem = GameState.my_banner()["emblem"]
	face.color = GameState.flag_color()
	face.level = int(lv["level"])
	h.add_child(face)
	var c: VBoxContainer = p._column(h, 6)
	_name(c, "PlayerName", "name", String(GameState.profile["name"]), 30, func(t): return GameState.set_player_name(t))
	var title: String = GameState.realm.title()
	c.add_child(_gold(title if title != "" else "Seviye %d" % lv["level"]))
	var top := int(lv["level"]) >= 99
	art._gauge(c, 100 if top else int(float(lv["progress"]) * 100.0), 100,
		"En yüksek seviye" if top else "%s / %s puan" % [GameState.format_amount(int(lv["have"])), GameState.format_amount(int(lv["need"]))]).name = "LevelBar"
	var town: HBoxContainer = p._line(v, 10)
	town.add_child(p._pic(UiTheme.icon("sehir"), 40))
	_name(p._column(town), "CityName", "city", String(GameState.city["name"]), 23, func(t): return GameState.rename_city(GameState.current, t))
	var score := GameState.score()
	var grid := _grid(body, "Score", 4)
	for e in [["divan", "Bina", "buildings"], ["ilim", "İlim", "research"], ["harp", "Ordu", "army"], ["sehir", "Şehir", "cities"]]:
		var card: VBoxContainer = p._card(grid, "Point_" + e[2], false, 0)
		var pic: TextureRect = p._pic(UiTheme.icon(e[0]), 46)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.add_child(pic)
		card.add_child(art._middle(UiTheme.label(GameState.format_amount(int(score[e[2]])), 21, Paper.INK, UiTheme.bold_font())))
		card.add_child(art._middle(UiTheme.label(e[1], 17, Paper.MUTED)))
	_road(body, lv)
	var doors := _grid(body, "Doors", 4)
	_door(doors, "Titles", UiTheme.icon("sancak"), "Unvanlar", "", func(): d.state.open("titles"))
	_door(doors, "Ranks", UiTheme.icon("kupa"), "Sıralama", "", func(): d.state.open("state", "sira"))
	_door(doors, "Cities", UiTheme.icon("sehir"), "Şehirlerim", "", func(): d.open_cities())
	_door(doors, "Fame", UiTheme.icon("odul"), "Rütbem", "", func(): d.open_vip("rutbe"))

## A name with a pen beside it; the pen turns it into a field.
func _name(to: Control, node_name: String, what: String, value: String, size: int, apply: Callable) -> void:
	var row: HBoxContainer = p._line(to, 8)
	row.name = node_name
	if _writing != what:
		var l: Label = art._bright(value, size)
		l.add_theme_font_override("font", UiTheme.title_font())
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var pen := UiTheme.button("", false)
		pen.name = "Pen"
		pen.icon = UiTheme.icon("kalem")
		pen.expand_icon = true
		pen.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pen.add_theme_constant_override("icon_max_width", 28)
		pen.custom_minimum_size = Vector2(60, 50)
		pen.set_meta("plain", true)
		pen.pressed.connect(func():
			_writing = what
			d._rebuild())
		row.add_child(pen)
		return
	var edit := LineEdit.new()
	edit.name = "Edit"
	edit.text = value
	edit.max_length = GameState.NAME_MAX
	edit.custom_minimum_size.y = 52
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 22)
	edit.add_theme_color_override("font_color", Paper.INK)
	edit.add_theme_color_override("caret_color", Paper.HEAD)
	for state in ["normal", "focus"]:
		var look := UiTheme.box(Color("fffaf0"), Paper.GOLD, 2, 12)
		look.content_margin_left = 12
		edit.add_theme_stylebox_override(state, look)
	row.add_child(edit)
	var keep := func():
		if apply.call(edit.text):
			_writing = ""
			d.notice.emit("Kaydedildi", false)
			d._rebuild()
		else:
			d.notice.emit("Bu ad başka bir şehrinde var" if what == "city" and GameState.name_taken(edit.text, GameState.current) else GameState.NAME_RULE, true)
	edit.text_submitted.connect(func(_t): keep.call())
	var save: Button = art.press("Save", "Tamam", true, keep, 52)
	row.add_child(save)

## The gifts of the levels behind and ahead: one Tuğra purse at every stop.
func _road(body: Control, lv: Dictionary) -> void:
	var v: VBoxContainer = p._card(body, "Road", GameState.pending_tugra() > 0, 6)
	p._head(v, "Seviye yolu", 24)
	var level := int(lv["level"])
	var paid := int(GameState.profile["reward_level"])
	var first := clampi(level - 2, 1, 95)
	var line := Control.new()
	line.name = "Stops"
	line.custom_minimum_size.y = 104
	line.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.draw.connect(func():
		var font := UiTheme.bold_font()
		var step := line.size.x / 5.0
		var y := 40.0
		line.draw_line(Vector2(step * 0.5, y), Vector2(step * 4.5, y), Color("d3bd8f"), 10.0, true)
		var gone := clampf(level - first + float(lv["progress"]), 0.0, 4.0)
		line.draw_line(Vector2(step * 0.5, y), Vector2(step * (0.5 + gone), y), Paper.GREEN, 10.0, true)
		for i in 5:
			var n := first + i
			var at := Vector2(step * (i + 0.5), y)
			var here := n <= level
			line.draw_circle(at, 34.0, Paper.GOLD if here else Color("c3ab7b"), true, -1.0, true)
			line.draw_circle(at, 30.0, Color("fff6e2") if here else Color("e6d6b1"), true, -1.0, true)
			var gift := n > 1
			line.draw_texture_rect(SEAL if gift else UiTheme.icon("artis"), Rect2(at - Vector2(22, 24), Vector2(44, 44)), false, Color.WHITE if here else Color(1, 1, 1, 0.55))
			if gift and n <= paid:
				var seal := at + Vector2(23, 20)
				line.draw_circle(seal, 12.0, Paper.GREEN, true, -1.0, true)
				line.draw_polyline(PackedVector2Array([seal + Vector2(-5, 0), seal + Vector2(-1, 4), seal + Vector2(5, -4)]), Color.WHITE, 3.0, true)
			line.draw_string(font, Vector2(step * i, y + 58), "Seviye %d" % n, HORIZONTAL_ALIGNMENT_CENTER, step, 18, Paper.GREEN if n == level else (Paper.INK if here else Paper.MUTED)))
	v.add_child(line)
	var due := GameState.pending_tugra()
	if due > 0:
		var take: Button = p._btn("ClaimLevel", "Ödülü al · %d Tuğra" % due, true, func():
			var err: String = await Vip.claim_level()
			if err == "":
				Audio.play("reward")
				d.open_settings("ledger")
			else:
				d.notice.emit(err, true), 60)
		take.icon = CHEST
		take.expand_icon = true
		take.add_theme_constant_override("icon_max_width", 36)
		v.add_child(take)
	elif level < 99:
		v.add_child(art._middle(p._text("Sonraki seviyeye %s puan · ödülü %d Tuğra" % [GameState.format_amount(maxi(0, int(lv["need"]) - int(lv["have"]))), GameState.TUGRA_PER_LEVEL], 19, Paper.MUTED)))

# --- Sancak ---------------------------------------------------------------------------------

func _crest(body: Control) -> void:
	var now := GameState.my_banner()
	var v := _plate(body, "Crest", now["color"])
	# The sancak itself is the button: a tap on it opens the choice.
	var big := Button.new()
	big.name = "Sancak"
	big.flat = true
	big.focus_mode = Control.FOCUS_NONE
	big.custom_minimum_size = Vector2(250, 334)
	big.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var cloth := Hanging.make(now, Vector2.ZERO)
	cloth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	big.add_child(cloth)
	big.pressed.connect(func(): choose("arma"))
	d._squish(big)
	v.add_child(big)
	var name_: Label = art._middle(art._bright("Kendi resmin" if GameState.own_arma() else GameState.EMBLEM_NAMES.get(now["emblem"], now["emblem"]), 32))
	name_.add_theme_font_override("font", UiTheme.title_font())
	v.add_child(name_)
	var where: Label = art._middle(art._bright("Surlarında, gemilerinde ve ordunda dalgalanır.", 19, false))
	where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(where)
	var pair := _grid(body, "Change", 2, 12)
	var sign_ := Avatar.new()
	sign_.emblem = now["emblem"]
	sign_.color = now["color"]
	_choice(pair, "PickSign", sign_, "Armayı değiştir", "%d arma" % GameState.EMBLEMS.size(), "arma")
	var dye := Swatches.new()
	dye.now = now["color"]
	_choice(pair, "PickColour", dye, "Rengi değiştir", "%d renk" % GameState.FLAG_COLORS.size(), "renk")
	_own(p._card(body, "Own", false, 8))

## The dyes of the workshop, one laid over the other; the one on the sancak lies on top.
class Swatches extends Control:
	var now := Color.WHITE
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := size.y * 0.34
		var c := size * 0.5
		var others := GameState.FLAG_COLORS.map(func(x): return Color(x)).filter(func(x): return x != now)
		for i in 8:
			var at := c + Vector2.from_angle(i * TAU / 8.0 - PI / 2.0) * r
			draw_circle(at, r * 0.40, Paper.GOLD, true, -1.0, true)
			draw_circle(at, r * 0.40 - 2.5, others[[0, 13, 2, 14, 6, 10, 17, 12][i] % others.size()], true, -1.0, true)
		draw_circle(c, r * 0.66, Paper.GOLD, true, -1.0, true)
		draw_circle(c, r * 0.66 - 3.5, now, true, -1.0, true)

func _choice(to: Control, node_name: String, pic: Control, caption: String, count: String, tab: String) -> void:
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 206)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("skinned", true)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Paper.card(state == "pressed"))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	b.add_child(v)
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(pic)
	v.add_child(art._middle(p._text(caption, 23, Paper.HEAD, true)))
	v.add_child(art._middle(p._text(count, 17, Paper.MUTED)))
	b.pressed.connect(func(): choose(tab))
	d._squish(b)
	to.add_child(b)

## The window of armas and colours; every tap is on the sancak at once.
func choose(tab: String) -> void:
	Audio.play("tap")
	var win := Picker.open(d, int(GameState.profile["flag"]), GameState.my_banner()["emblem"], tab, "Sancağın")
	win.chosen.connect(func(flag: int, emblem: String):
		if flag != int(GameState.profile["flag"]):
			GameState.set_flag(flag)
		if emblem != GameState.my_banner()["emblem"]:
			GameState.set_emblem(emblem))
	win.done.connect(func(_f, _e): d._rebuild())

## The Hünkâr Beratı: his own picture on the sancak.
func _own(to: Control) -> void:
	p._head(to, "Kendi resmin", 23)
	var say := "Ortası kare kesilir. Uygunsuz resim kaldırılır." if GameState.berat_active() else "Hünkâr Beratı açıkken sancağına kendi resmini koyabilirsin."
	to.add_child(p._text(say, 18, Paper.MUTED))
	var row: HBoxContainer = p._line(to, 8)
	row.name = "OwnArma"
	if not GameState.berat_active():
		row.add_child(art.press("GetBerat", "Berat'a bak", false, func(): d.open_vip(), 54, true))
		return
	row.add_child(art.press("PickArma", "Resmi değiştir" if GameState.own_arma() else "Resim seç", true, d._pick_arma, 54, true))
	if GameState.own_arma():
		row.add_child(art.press("DropArma", "Kaldır", false, func():
			GameState.drop_own_arma()
			d._rebuild(), 54, true))

# --- Tuğra ------------------------------------------------------------------------------------

func _purse(body: Control) -> void:
	var v := _plate(body, "Purse", Color("7a2a1c"))
	var h: HBoxContainer = p._line(v, 16)
	h.add_child(p._pic(SEAL, 112))
	var c: VBoxContainer = p._column(h, 2)
	var sum: Label = art._bright(GameState.format_amount(int(GameState.profile["tugra"])), 46)
	sum.name = "Sum"
	sum.add_theme_font_override("font", UiTheme.title_font())
	c.add_child(sum)
	c.add_child(_gold("Rütben: %s" % GameState.vip_rank_name()))
	var more: Button = art.press("Earn", "Kazan", true, func(): d.open_vip("cuzdan"), 60)
	more.custom_minimum_size.x = 120
	h.add_child(more)
	var left := GameState.berat_left()
	var doors := _grid(body, "Doors", 3)
	_door(doors, "OpenVip", UiTheme.icon("odul"), "Hünkâr Beratı", "Açık" + (" · %s" % GameState.format_span(left) if left > 0 else "") if GameState.berat_active() else "Faydalarına bak", func(): d.open_vip("berat"))
	_door(doors, "Orders", UiTheme.icon("gorev"), "Fermanlar", "Kısa destekler", func(): d.open_vip("ferman"))
	_door(doors, "Rank", UiTheme.icon("kupa"), "Rütbe", "Ödülleri gör", func(): d.open_vip("rutbe"))
	_book(body)

## The Divan Defteri: what every town earns in an hour, side by side.
func _book(body: Control) -> void:
	var open := GameState.ledger_active()
	var top: HBoxContainer = p._line(p._card(body, "Book", not open, 8), 12)
	top.add_child(p._pic(d._art(9, "defter"), 60))
	var c: VBoxContainer = p._column(top, 0)
	p._head(c, "Divan Defteri", 25)
	if not open:
		c.add_child(p._text("Bütün şehirlerinin saatlik kazancı ve dolan depoları tek sayfada.", 19, Paper.MUTED))
		var short: bool = int(GameState.profile["tugra"]) < GameState.LEDGER_COST
		var buy: Button = p._btn("ActivateLedger", "%d Tuğra eksik" % (GameState.LEDGER_COST - int(GameState.profile["tugra"])) if short else "7 gün aç · %d Tuğra" % GameState.LEDGER_COST, true, func():
			var err: String = await Vip.buy("ledger_7")
			if err == "":
				d._rebuild()
			else:
				d.notice.emit(err, true), 58)
		buy.disabled = short
		top.get_parent().add_child(buy)
		top.get_parent().add_child(art._middle(p._text("Hünkâr Beratı'nda bedava", 17, Paper.GREEN, true)))
		return
	var time := UiTheme.label("", 18, Paper.GREEN, UiTheme.bold_font())
	c.add_child(time)
	d._live_labels["ledger_time"] = time
	var lines := []
	for i in GameState.cities.size():
		lines.append(_town(body, i))
	_second = -1
	p._live(func():
		var now := int(GameState.now())
		if now == _second:
			return
		_second = now
		if not GameState.ledger_active() or lines.size() != GameState.cities.size():
			d._rebuild.call_deferred()
			return
		var rest := GameState.ledger_left()
		time.text = "Rütbenle hep açık" if rest < 0 else "%s kaldı%s" % [GameState.format_span(rest), " · Berat ile" if GameState.berat_active() else ""]
		for f in lines:
			f.call())

## One town of the book; returns what refreshes its numbers.
func _town(body: Control, i: int) -> Callable:
	var v: VBoxContainer = p._card(body, "Town_%d" % i, false, 6)
	var h: HBoxContainer = p._line(v, 10)
	h.add_child(p._pic(UiTheme.icon("sehir"), 44))
	p._head(h, GameState.cities[i]["name"], 23)
	var full := UiTheme.label("", 17, LIGHT, UiTheme.bold_font())
	var red := UiTheme.box(Paper.RED, Color.TRANSPARENT, 0, 11)
	red.content_margin_left = 10
	red.content_margin_right = 10
	red.content_margin_bottom = 2
	full.add_theme_stylebox_override("normal", red)
	full.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(full)
	d._live_labels["ledger_%d" % i] = full
	var grid := _grid(v, "Rates", 3, 6)
	var cells := {}
	for res in GOODS:
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", Paper.chip())
		grid.add_child(cell)
		var line: HBoxContainer = p._line(cell, 6)
		line.add_child(p._pic(UiTheme.resource_icon(res), 32))
		var n := UiTheme.label("", 19, Paper.INK, UiTheme.bold_font())
		n.name = "Rate_" + res
		n.clip_text = true
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(n)
		cells[res] = n
	return func():
		GameState.with_city(i, func():
			var stuck: Array[String] = []
			for res in cells:
				var rate := roundi(GameState.rate_per_hour(res))
				cells[res].text = ("+" if rate > 0 else "−" if rate < 0 else "") + GameState.format_amount(absi(rate))
				cells[res].add_theme_color_override("font_color", Paper.GREEN if rate > 0 else Paper.RED if rate < 0 else Paper.MUTED)
				if res != "akce" and GameState.amount(res) >= GameState.storage_cap():
					stuck.append(GameData.resource_name(res))
			full.text = "Depo dolu" if stuck.size() > 1 else "%s dolu" % stuck[0] if stuck.size() == 1 else ""
			full.visible = not stuck.is_empty())

# --- Ayarlar -------------------------------------------------------------------------------------

func _options(body: Control) -> void:
	var play: VBoxContainer = p._card(body, "Play", false, 10)
	p._head(play, "Ses ve görüntü", 24)
	var g := _grid(play, "Switches", 3, 10)
	for e in [
		["Sfx", "ses", "Ses", func(): return Audio.sfx_on, func(): Audio.set_sfx(not Audio.sfx_on)],
		["Music", "muzik", "Müzik", func(): return Audio.music_on, func(): Audio.set_music(not Audio.music_on)],
		["Buzz", "titresim", "Titreşim", func(): return Audio.buzz_on, func(): Audio.set_buzz(not Audio.buzz_on)],
		["DayLight", "gece", "Gece ve hava", func(): return DayLight.on, func(): DayLight.set_on(not DayLight.on)],
		["ChatStrip", "meydan", "Sohbet sözleri", func(): return GameState.talk.data["strip"], func(): GameState.talk.show_strip(not GameState.talk.data["strip"])],
		["Saver", "pil", "Pil tasarrufu", func(): return DayLight.saver, func(): DayLight.set_saver(not DayLight.saver)]]:
		g.add_child(Medal.make(e[0], e[1], e[2], e[3], e[4]))
	var news: VBoxContainer = p._card(body, "News", false, 10)
	p._head(news, "Bana haber ver", 24)
	g = _grid(news, "Notify", 3, 10)
	for e in [["build", "usta", "İnşaat bitince"], ["attack", "kilic", "Saldırı gelince"], ["daily", "hediye", "Ödül hazırken"]]:
		var key: String = e[0]
		g.add_child(Medal.make("Notify_" + key, e[1], e[2], func(): return GameState.profile["notify"][key], func(): GameState.set_notify(key, not GameState.profile["notify"][key])))
	news.add_child(art._middle(p._text("Seçimin saklanır; telefona bildirim, Play Store sürümüyle başlayacak.", 17, Paper.MUTED)))
	var doors := _grid(body, "Doors", 4)
	for e in [["Help", "kitap", "Yardım", func(): d.open_help("guide")], ["Policy", "muhafiz", "Gizlilik", func(): d.open_help("gizlilik")],
		["Soon", "yakinda", "Yakında", func(): _go("soon")], ["Reset", "sifirla", "Hesabı sil" if _account() else "Sıfırla", func(): _go("reset")]]:
		doors.add_child(_gate(e[0], e[1], e[2], e[3], e[0] == "Reset"))
	var foot: Label = art._middle(p._text("Payitaht %s  ·  devletin kuruluşu: %s" % [ProjectSettings.get_setting("application/config/version", "0.1"),
		GameState.format_ago(int(GameState.now() - GameState.created_at))], 17, Paper.MUTED))
	foot.name = "Version"
	p._add(body, foot)

func _go(where: String) -> void:
	_inside = where
	d.scroll.scroll_vertical = 0
	d._rebuild()

func _account() -> bool:
	var net := d.get_node_or_null("/root/Online")
	return net != null and net.enabled()

## A lacivert square like the ones on the map.
func _gate(node_name: String, icon_id: String, caption: String, does: Callable, danger := false) -> Button:
	var b := Button.new()
	b.name = node_name
	b.set_meta("plain", true)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 104)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal", "hover", "pressed"]:
		var face := Color("8c2f22") if danger else Color("1d3e60")
		b.add_theme_stylebox_override(state, UiTheme.box(face.lightened(0.12) if state == "pressed" else face, Paper.GOLD, 2, 8))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var pic: TextureRect = p._pic(Bars.icon("bar:" + icon_id), 50)
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	v.add_child(art._middle(art._bright(caption, 18)))
	b.pressed.connect(does)
	d._squish(b)
	return b

func _back(body: Control) -> void:
	var b: Button = p._btn("Back", "Ayarlara dön", false, func(): _go(""), 54)
	b.icon = UiTheme.icon("geri")
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 28)
	p._add(body, b)

## What is built but still locked (data/features.json and the server's switch).
func _soon(body: Control) -> void:
	_back(body)
	p._section(body, "Sunucu açılınca gelecekler")
	var grid := _grid(body, "ComingSoon", 2)
	for f in Social.coming_soon():
		var v: VBoxContainer = p._card(grid, "Soon_" + String(f["id"]), false, 2)
		v.get_parent().size_flags_vertical = Control.SIZE_FILL
		var h: HBoxContainer = p._line(v, 8)
		h.add_child(p._pic(UiTheme.icon("kilit"), 32))
		p._head(h, f["name"], 20)
		v.add_child(p._text(f["about"], 17, Paper.MUTED))

## Everything goes: asked on a page of its own, so that no slip of the thumb does it.
func _reset(body: Control) -> void:
	_back(body)
	var has := _account()
	var v: VBoxContainer = p._card(body, "ResetCard", true, 12)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._pic(UiTheme.icon("uyari"), 72))
	var c: VBoxContainer = p._column(h, 4)
	p._head(c, "Hesabın silinsin mi?" if has else "Baştan mı başlayacaksın?", 26)
	var words: Label = p._text("Hesabın ve sunucudaki her şeyin silinir. Geri alınamaz." if has else "Şehirlerin, ordun ve bütün ilerlemen silinir. Geri alınamaz.", 21, Paper.INK)
	words.name = "Privacy"
	c.add_child(words)
	v.add_child(p._btn("Keep", "Vazgeç", true, func(): _go(""), 62))
	var sure: Button = UiTheme.button("Evet, her şeyi sil", false)
	sure.name = "ResetSure"
	sure.set_meta("plain", true)
	sure.custom_minimum_size.y = 62
	Paper.paint(sure, Paper.RED)
	sure.pressed.connect(func():
		sure.disabled = true
		var net := d.get_node_or_null("/root/Online")
		if net and not await net.delete_account():
			sure.disabled = false
			d.notice.emit("Sunucuya ulaşılamadı, hesabın duruyor. Biraz sonra yine dene.", true)
			return
		GameState.new_game()
		GameState.save_game()
		d.close()
		d.get_tree().change_scene_to_file("res://scenes/boot.tscn"))
	v.add_child(sure)
