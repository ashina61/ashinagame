extends RefCounted
## Deniz devriyesi: the horizon with the fleets that sail on it, and the page of one of them: what
## she carries and who sails out against her. Rules: scripts/core/devriye.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Film := preload("res://scripts/ui/battle_film.gd")
const Place := preload("res://scripts/ui/deniz_yer.gd")
const HIGH := 760.0
## Where on the picture each fleet sails, and how large she looks: the strong one lies far out.
const SPOTS := [Vector2(0.34, 0.80), Vector2(0.70, 0.55), Vector2(0.33, 0.30)]
const NEAR := [0.62, 0.52, 0.46]
const SHEET_CELL := Vector2(448, 352)

var p: RefCounted   # tall_pages.gd
var _foe := -1

func _init(pages: RefCounted) -> void:
	p = pages

func show_sea() -> void:
	_foe = -1

func fill(body: Control) -> void:
	var c: RefCounted = GameState.patrol
	if _foe >= 0 and c.wait_left() == 0:
		_one(body, _foe)
	else:
		_foe = -1
		_sea(body)

# --- The horizon ---------------------------------------------------------------------------

func _sea(body: Control) -> void:
	var c: RefCounted = GameState.patrol
	p.d.title_label.text = "Deniz devriyesi"
	_rank(body)
	_picture(body)
	var foot: VBoxContainer = p._card(body, "Hint", false, 4)
	foot.add_child(p._text("Üç filodan birine çıkabilirsin; ötekiler savaşı duyunca kaçar. Gemiler bulunduğun şehirden gider, savaşı sen yönetirsin. Batan gemi gider, ele geçirdiğin senin olur.", 19, Paper.MUTED))
	if not c.open():
		foot.add_child(p._text(c.check(0), 20, Paper.RED, true))

func _rank(body: Control) -> void:
	var c: RefCounted = GameState.patrol
	var v: VBoxContainer = p._card(body, "Rank", false, 6)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._pic(UiTheme.icon("kupa"), 60))
	var col: VBoxContainer = p._column(h, 4)
	p._head(col, c.title(), 26)
	var next: Dictionary = c.ahead()
	var bar: ProgressBar = p._bar(col, 14)
	var from := int(c.rules["ranks"][c.rank()]["at"])
	bar.value = 1.0 if next.is_empty() else (int(c.data["points"]) - from) / float(int(next["at"]) - from)
	col.add_child(p._text("Denizin en büyüğü sensin." if next.is_empty() else "%s için %d puan daha · armağan %s" % [next["name"], int(next["at"]) - int(c.data["points"]), c.ships(next.get("gift", {}))], 19, Paper.INK, true))

func _picture(body: Control) -> void:
	var c: RefCounted = GameState.patrol
	var map := Control.new()
	map.name = "Horizon"
	map.custom_minimum_size = Vector2(0, HIGH)
	map.clip_contents = true
	map.mouse_filter = Control.MOUSE_FILTER_PASS
	map.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p._add(body, map)
	map.add_child(_water())
	var isle := TextureRect.new()
	isle.texture = Place.ISLET
	isle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	isle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	isle.size = Vector2(250, 160)
	map.add_child(isle)
	map.resized.connect(func(): isle.position = Vector2(map.size.x - 215.0, HIGH - 170.0))
	if c.open() and c.wait_left() == 0:
		for i in c.foes().size():
			_mark(map, i)
		return
	var word: Label = p._text("", 24, Color("fff1d0"), true)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.add_theme_color_override("font_outline_color", Color("06202b"))
	word.add_theme_constant_override("outline_size", 8)
	word.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	map.add_child(word)
	p._live(func():
		word.text = "Ufuk sakin.\nYeni yelkenler %s sonra görünür." % GameState.format_span(c.wait_left()) if c.open() else "Burada donanmanı bekleyen yelkenler var.\nÖnce Tersane kur."
		if c.open() and c.wait_left() == 0:
			p.d._rebuild.call_deferred())

func _water() -> ColorRect:
	var sea := ColorRect.new()
	sea.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/ui/deniz_su.gdshader")
	paint.set_shader_parameter("ripples", Place.RIPPLES)
	paint.set_shader_parameter("extent", Vector2(900, 1100))
	paint.set_shader_parameter("open_from", -900.0)
	sea.material = paint
	return sea

func _mark(map: Control, i: int) -> void:
	var c: RefCounted = GameState.patrol
	var foe: Dictionary = c.foes()[i]
	var fleet: Array = _fleet(c.force(i))
	var b := Button.new()
	b.name = "Foe_%d" % i
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.size = Vector2(300, 210)
	b.set_meta("skinned", true)
	b.set_meta("plain", true)
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(func():
		_foe = i
		p.d._rebuild())
	map.add_child(b)
	var place := func(): b.position = Vector2(clampf(map.size.x * SPOTS[i].x, 150.0, maxf(150.0, map.size.x - 150.0)), HIGH * SPOTS[i].y) - Vector2(150, 118)
	map.resized.connect(place)
	place.call()
	var sheet: Texture2D = load(Film.DIR + "gemi_mavi.webp")
	var name_: String = c.name_of(i)
	b.draw.connect(func():
		var t := Time.get_ticks_msec() * 0.001
		for n in range(fleet.size() - 1, -1, -1):
			var at: Vector2 = Vector2(150, 118) + [Vector2(0, 14), Vector2(-82, -14), Vector2(82, -22)][n] + Vector2(sin(t * 0.5 + i * 2.0 + n) * 5.0, sin(t * 1.5 + n * 1.7 + i) * 2.2)
			_ship(b, sheet, fleet[n], at, NEAR[i] * (1.0 if n == 0 else 0.86), sin(t * 1.1 + n + i) * 0.025)
		var font: Font = UiTheme.bold_font()
		var under := "%s · seviye %d" % [foe["kind"], c.level(i)]
		var wide := maxf(font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x, font.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x)
		b.draw_style_box(UiTheme.box(Color(0.05, 0.12, 0.2, 0.88), Color("c89a4a"), 2, 10), Rect2(150.0 - wide / 2.0 - 14.0, 146, wide + 28.0, 56))
		b.draw_string(font, Vector2(150.0 - wide / 2.0, 169), name_, HORIZONTAL_ALIGNMENT_CENTER, wide, 21, Color("ffd98a"))
		b.draw_string(font, Vector2(150.0 - wide / 2.0, 192), under, HORIZONTAL_ALIGNMENT_CENTER, wide, 17, Color("e9e2d0")))
	var tick := Timer.new()
	tick.wait_time = 0.04
	tick.autostart = true
	tick.timeout.connect(b.queue_redraw)
	b.add_child(tick)

static func _ship(on: Control, sheet: Texture2D, unit: String, at: Vector2, big: float, lean: float) -> void:
	var row: int = maxi(0, Film.FLEET.find(unit))
	on.draw_set_transform(at + Vector2(0, 20.0 * big), 0.0, Vector2(1.0, 0.24))
	on.draw_circle(Vector2.ZERO, 104.0 * big, Color(0.01, 0.08, 0.12, 0.35), true, -1.0, true)
	on.draw_set_transform(at, lean, Vector2(big, big))
	on.draw_texture_rect_region(sheet, Rect2(Vector2(-SHEET_CELL.x / 2.0, 56.0 - SHEET_CELL.y), SHEET_CELL), Rect2(Vector2(0, row) * SHEET_CELL, SHEET_CELL))
	on.draw_set_transform(Vector2.ZERO)

## The three kinds that say most about a fleet, the greatest ship first.
func _fleet(force: Dictionary) -> Array:
	var kinds: Array = force.keys()
	kinds.sort_custom(func(a, b): return float(GameData.unit(a).get("hp", 0)) > float(GameData.unit(b).get("hp", 0)))
	var out := []
	for n in 3:
		if Film.FLEET.has(kinds[mini(n, kinds.size() - 1)]) and (n == 0 or n < kinds.size() or int(force[kinds[-1]]) > n):
			out.append(kinds[mini(n, kinds.size() - 1)])
	return out

# --- One fleet --------------------------------------------------------------------------------

func _one(body: Control, i: int) -> void:
	var c: RefCounted = GameState.patrol
	var d: Control = p.d
	var foe: Dictionary = c.foes()[i]
	var force: Dictionary = c.force(i)
	d.title_label.text = c.name_of(i)
	var scene := Control.new()
	scene.name = "Fleet"
	scene.custom_minimum_size = Vector2(0, 250)
	scene.clip_contents = true
	scene.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p._add(body, scene)
	var sea := _water()
	(sea.material as ShaderMaterial).set_shader_parameter("extent", Vector2(900, 360))
	scene.add_child(sea)
	var ships := Control.new()
	ships.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ships.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.add_child(ships)
	var sheet: Texture2D = load(Film.DIR + "gemi_mavi.webp")
	var fleet := _fleet(force)
	ships.draw.connect(func():
		var t := Time.get_ticks_msec() * 0.001
		for n in range(fleet.size() - 1, -1, -1):
			_ship(ships, sheet, fleet[n], Vector2(ships.size.x * [0.5, 0.21, 0.79][n], [190.0, 168.0, 160.0][n] + sin(t * 1.5 + n * 1.7) * 2.5), 0.74 if n == 0 else 0.62, sin(t * 1.1 + n) * 0.025))
	var tick := Timer.new()
	tick.wait_time = 0.04
	tick.autostart = true
	tick.timeout.connect(ships.queue_redraw)
	ships.add_child(tick)
	var v: VBoxContainer = p._card(body, "Target", true, 6)
	p._head(v, "%s · seviye %d" % [foe["kind"], c.level(i)], 25)
	v.add_child(p._text(foe["text"], 20, Paper.INK))
	v.add_child(p._text("Gemileri: " + c.ships(force), 19, Paper.INK, true))
	var h: HBoxContainer = p._line(v, 8)
	var goods: Dictionary = c.prize(i)
	for res in goods:
		h.add_child(p._pic(UiTheme.resource_icon(res), 32))
		h.add_child(UiTheme.label(GameState.format_amount(int(goods[res])), 19, Paper.INK, UiTheme.bold_font()))
	v.add_child(p._text("Kazanırsan ambarı senin, +%d devriye puanı." % int(foe["points"]), 19, Paper.GREEN, true))
	p._add(body, p._btn("BackToSea", "Ufka dön", false, func():
		show_sea()
		d._rebuild(), 54))
	if not d._fill_unit_sliders(["sea"]):
		p.orderly._nobody(body, "tersane", "Limanda savaş gemisi yok")
		return
	p.pasha.pick(body)
	var word: Label = p._text("", 20, Paper.INK, true)
	p._add(body, word)
	p._live(func():
		var ours: float = GameState._force(d._raid_army("sea"))
		var share: float = ours / maxf(1.0, GameState._force(force))
		word.text = "" if ours <= 0.0 else "Serasker: Gücümüz onların %s." % ("çok altında, gitme paşam" if share < 0.6 else "altında, zor olur" if share < 0.95 else "dengi, iyi yönetirsen alırız" if share < 1.4 else "üstünde, alırız")
		word.add_theme_color_override("font_color", Paper.RED if share < 0.95 else Paper.GREEN))
	var why: Label = p._text("", 20, Paper.RED, true)
	var go: Button = p._btn("Attack", "Demir al", true, func():
		d.patrol_wanted.emit(i, d._raid_army("sea"), String(d._raid.get("pasha", ""))), 66)
	p._add(body, go)
	p._add(body, why)
	p._live(func():
		why.text = c.check(i, d._raid_army("sea"), String(d._raid.get("pasha", "")))
		why.visible = why.text != ""
		go.disabled = why.visible)
