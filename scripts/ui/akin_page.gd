extends Control
## The raid the player leads himself: the camp seen from above, his army on cards below.
## A tap on the open ground sets men down (a held finger keeps them coming), three
## commands help them. The battle itself is core/akin.gd; this page shows it and passes
## the orders on. Pictures: tools/gorsel/sehir3d/akin.py, places in data/akin.json "sprites".
## With orders of an old raid it only plays them again.
## A town (sim.town) is shown as it stands on its own map: ground, wall and buildings of the
## city scene; the finger pushes the picture about, two fingers bring it nearer.
## With sim.defend it is the player's own town: he sets his garrison inside the walls, sees the
## enemy before them, and opens the battle himself.

signal closed
## The time to prepare ran out before a camp stood: the Serasker has fought alone.
signal waited_out

const UI := preload("res://scripts/ui/ui_theme.gd")
const Akin := preload("res://scripts/core/akin.gd")
const Battle := preload("res://scripts/core/battle.gd")
const Film := preload("res://scripts/ui/battle_film.gd")
const Camp := preload("res://scripts/ui/akin_camp.gd")
const Sancak := preload("res://scripts/sancak.gd")
const DIR := "res://assets/map/akin/"
const WIDE := 600.0
const LOW := 226.0
const GOLD := Color("ffda8a")
const PALE := Color("fff4dc")
## Bandits wear no tall caps: their best men are drawn as plain spearmen, their riders as wild ones.
const BANDS := {"yeniceri": "azap", "sipahi": "deli"}
const MAN := 0.48
## At a town a soldier is no taller than a house door and its fanlight allow: he walks in its streets.
const TOWN_MAN := 0.27
## The offsets in this file were measured on figures of this size.
const DRAWN := 0.62
## How near the picture of a town is at rest, when the battle opens, at a great fall, and at most.
const REST := 0.8
const OPENING := 1.5
const CLOSE := 1.15
const NEAREST := 2.0
## The middle of the walls, in units of the town map.
const HEART := Vector2(0, -60)
## The open water and the hills go on where the picture of the ground ends.
const SEA := Color("266d80")
const HILLS := Color("4d471e")
const Chain := preload("res://scripts/city_chain.gd")
const Ground := preload("res://scripts/town_ground.gd")
const CityWall := preload("res://scripts/city_wall.gd")
## Down in the town burning roofs would lie under the soldiers' feet: never more houses than this.
const MOST_HOUSES := 12
const CROWD := 60              # so many figures are a crowd
const WORKS := ["karakol", "tabya"]
const POUR := 0.13            # seconds between two men of a held finger
const Pasa := preload("res://scripts/core/pasa.gd")
const FACES := {"yagmur": "topcu", "boru": "saldir", "sancak": "sancak", "halk": "memnuniyet"}

var sim: Akin
var mission := ""
var report := {}
var picked := ""
var armed := ""               # a command waiting for its place
var _replay: Array = []
var _replaying := false
var _gift := {}               # for the first practice won
var settle := Callable()       # what comes of a battle that is no mission: (sim) -> report
var practice := false          # the first raid, with lent men: the Serasker stands by (akin_coach.gd)
var _speed := 1.0
var _part := 0.0              # how far into the next step
var _time := 0.0
var _world := Control.new()
var _ground := TextureRect.new()
var _stage := Control.new()
var _touch := Control.new()
var _top := Control.new()
var _panel := Control.new()
var _cards := {}
var _spells := {}
var _finish: Button
var _hint: Label
var _pictures := {}
var _sheets := {}
var _faces := {}
var _air := preload("res://scripts/ui/war_air.gd").new()
var _blot: Texture2D = preload("res://scripts/city_air.gd").blot()
var _marks: Array = []
var _word := ""
var _word_t := 9.0
var _shake := 0.0
var _held := false
var _finger := Vector2.ZERO
var _pour := 0.0
var _wrong := 0.0
var _heard := {}
var _shown := 0.0             # the bar runs after the count
var _moons := [9.0, 9.0, 9.0]
var _had := 0
var _over_t := -1.0
var _asked := 0.0
var _town := false
var _man := MAN
var _part_of := 1.0            # _man against DRAWN
var _stride := 1.0             # short legs take more steps, though not quite as many as they should
## Behind the far wall and before the near one: men outside a town.
var _far := Control.new()
var _near := Control.new()
var _walls: Array[ShaderMaterial] = []
var _fallen := 0
var _arts := {}               # {plot: [picture, rect]}
var _zoom := 0.6
var _eye := Vector2.ZERO      # the field's corner on the page, in units of 600
var _fingers := {}
var _press := -1.0            # how long the finger has lain there without a move
var _press_at := Vector2.ZERO
var _sliding := false
var _colour := {}
var _fleet: Texture2D
var _show := preload("res://scripts/ui/akin_show.gd").new()
var _flames := Control.new()
var _embers := Control.new()
var _quarter: Object          # the houses round the named buildings of a town
var _backs := {}              # {Man: true}: he turns his back to us
var _coin: Texture2D = UI.resource_icon("akce")
## The world holds its breath for so long (seconds of the player's own time).
var _slow := 0.0
## A flight of the camera over the town: {"eye", "zoom", "to", "zoom_to", "t", "life"}.
var _flight := {}
var _touched := 0.0           # since the finger last moved the picture
var _flash := 0.0
var _count_t := -1.0          # the last word: crescents fall into place, goods are counted
var _volley := 9.0           # since the fleet was told to fire
var _sky := preload("res://scripts/ui/akin_sky.gd").new()
var _start: Button
var _line: Button             # "Orduyu diz", or "Otağı sen kur" before there is a camp
var _tools := {}              # the cards of the camp: {"!ordugah" / "!metris" / "!tabya": Button}
var _camp := Camp.new()
var _marches := {}            # {Man: [from, when, how long]}: he comes out of the camp to his place
var _hour: Button
var _shapes: Control          # the orders of battle, over the panel while the army is made ready
static var shape := "saf"     # the one chosen last
var _told := {}
## What is to be seen, sorted from the back to the front once for every picture, for each side of the
## wall (_side_of; without a town all lies in the first list).
var _seen: Array = []
var _order: Array = []         # [PackedInt64Array]: place in the picture and number in _seen
var _under: Array = []         # [[what lies under them all: [draw, what]]]
var _sides := {}               # {house or tent: its side}: they do not walk
var _far_line := 0.0
var _mid_line := 0.0

func setup(battle: Akin, mission_id := "", replay_orders: Array = []) -> void:
	name = "AkinPage"
	sim = battle
	mission = mission_id
	_replay = replay_orders
	_replaying = not replay_orders.is_empty()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	_air.most = 380 if not _show.lean() else 200
	_town = not sim.town.is_empty()
	if _town:
		_far_line = sim.from_town(Vector2(0, -900)).y
		_mid_line = sim.from_town(Vector2(0, -200)).y
	_man = TOWN_MAN if _town else MAN
	_part_of = _man / DRAWN
	_stride = pow(_part_of, 0.6)
	_show.small = _part_of
	_show.setup(sim, _air)
	# Everything is loaded now: a picture first loaded while drawing shows as a white box.
	for key in GameData.akin["sprites"]:
		_pictures[key] = load(DIR + key + ".webp")
	_camp.setup(sim, _pictures, _man)
	if not sim.foe_camp.is_empty():
		_camp.pitch(sim.foe_camp, "mavi", GameState.banner_of(sim.town.get("foe", "")), true)
	if sim.defend:
		_band_at_home()
	var foe := "mavi" if _town else "eskiya"
	for tone in ["al", foe]:
		for kind in ["er", "agir"]:
			_sheets[[kind, sim.mine if tone == "al" else 1 - sim.mine]] = load(Film.DIR + "%s_%s.webp" % [kind, tone])
		if tone != "eskiya":
			_sheets[["yon", sim.mine if tone == "al" else 1 - sim.mine]] = load(Film.DIR + "agir_%s_yon.webp" % tone)
	_had = sim.hilals() if sim.defend else 0
	_sheets["back"] = load(Film.DIR + "er_al_arka.webp")
	var back := ColorRect.new()
	back.color = Color("1c2414") if not _town else SEA
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(back)
	_world.size = sim.field
	_world.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_world)
	_ground.texture = load(DIR + "zemin.webp") if not _town else load("res://assets/map/city_ground.webp")
	_ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ground.size = sim.field if not _town else GameData.town_size * float(GameData.akin["town"]["scale"])
	if _town:
		_ground.position = Akin.corner()
		_country()
	_ground.mouse_filter = MOUSE_FILTER_IGNORE
	_world.add_child(_ground)
	if _town:
		_build_town()
	_stage.size = sim.field
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stage.draw.connect(_draw_stage)
	var fire := ShaderMaterial.new()
	fire.shader = preload("res://scripts/fire.gdshader")
	_embers.material = fire
	_layer(_embers, func(): _show.draw_flames(_embers, true))
	_world.add_child(_stage)
	_flames.material = fire
	_layer(_flames, func(): _show.draw_flames(_flames))
	if _town:
		_world.add_child(_wall(true))
	_layer(_near, func(): _draw_layer(_near, 2 if _town else 3))
	_sky.setup(sim, _world, _show, _part_of)
	_sky.lamps = _camp.lamps
	_sky.thunder.connect(func(): Audio.play("gok", -5.0))
	add_child(_sky)
	_touch.name = "Field"
	_touch.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_touch.gui_input.connect(_on_touch)
	add_child(_touch)
	_top.mouse_filter = MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)
	_build_panel()
	resized.connect(_layout)
	_layout()
	if practice:
		if _hour:
			_hour.queue_free()
			_hour = null
		var coach: Control = preload("res://scripts/ui/akin_coach.gd").new(self)
		add_child(coach)
		coach.visibility_changed.connect(func(): _hint.visible = not coach.visible and not _panel.has_node("End"))
		_hint.hide()
	if _town:
		_open_view()
	Audio.play("muster", -4.0)
	Audio.battle(true)
	tree_exiting.connect(func(): Audio.battle(false))

## The bigger pictures this battle needs: loaded behind a curtain (ui_hud.gd), so that the phone does
## not stand still while they are read.
static func art(battle: RefCounted) -> PackedStringArray:
	var out := PackedStringArray()
	var in_town: bool = not battle.town.is_empty()
	for key: String in GameData.akin["sprites"]:
		if not key.ends_with("_altin") or Camp.mine() == "altin":
			out.append(DIR + key + ".webp")
	if Camp.mine() == "altin":
		out.append(Film.DIR + "mehter_altin.webp")
		out.append(Film.DIR + "mehter_kac_altin.webp")
	for tone in ["al", "mavi" if in_town else "eskiya"]:
		for kind in ["er", "agir"]:
			out.append(Film.DIR + "%s_%s.webp" % [kind, tone])
		if tone != "eskiya":
			out.append(Film.DIR + "agir_%s_yon.webp" % tone)
			out.append(Film.DIR + "mehter_%s.webp" % tone)
			out.append(Film.DIR + "mehter_kac_%s.webp" % tone)
	out.append(Film.DIR + "er_al_arka.webp")
	if not in_town:
		out.append(DIR + "zemin.webp")
		return out
	for part in ["cevre_sol", "cevre_sag", "cevre_ust", "sehir_yikik"]:
		out.append(DIR + part + ".webp")
	out.append(Film.DIR + ("gemi_mavi.webp" if battle.defend else "gemi_al.webp"))
	out.append("res://assets/map/sur/sur_%d.webp" % int(battle.town["look"]))
	if battle.moat > 0:
		out.append("res://assets/map/sur/sur_%d.webp" % (3 + battle.moat))
	for id in battle.town["plots"]:
		var b: Array = battle.town["plots"][id]
		var plot := GameData.plot(id)
		if not plot.is_empty() and b[0] != "":
			var path: String = GameData.building_art_path(b[0], int(b[1]), plot["kind"] in ["coast", "wall"])
			if path != "" and not path in out:
				out.append(path)
	return out

# --- The panel below ----------------------------------------------------------------------

func _build_panel() -> void:
	add_child(_panel)
	_panel.mouse_filter = MOUSE_FILTER_STOP
	_panel.draw.connect(func(): _panel.draw_style_box(UI.box(Color("0f2233"), Color("c9a24e"), 2, 18), Rect2(-6, 0, WIDE + 12, _panel.size.y + 20)))
	_hint = UI.label("", 20, PALE, UI.bold_font())
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	# The width first: a wrapped label without one grows as tall as its words are many.
	_hint.custom_minimum_size.x = WIDE - 40
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	UI.outline(_hint, 8, Color(0.05, 0.03, 0.02, 0.9))
	_panel.add_child(_hint)
	_finish = UI.button("Bitir", false)
	_finish.name = "Finish"
	_finish.add_theme_font_size_override("font_size", 20)
	_finish.pressed.connect(_on_finish)
	_top.add_child(_finish)
	if _replaying:
		var pace := UI.button("Hız ×1", true)
		pace.name = "Pace"
		pace.position = Vector2(16, 60)
		pace.size = Vector2(568, 72)
		pace.pressed.connect(func():
			_speed = {1.0: 2.0, 2.0: 4.0, 4.0: 1.0}[_speed]
			pace.text = "Hız ×%d" % int(_speed))
		_panel.add_child(pace)
		_finish.text = "Kapat"
		return
	var x := 11.0
	var wide: float = 584.0 / sim.commands().size()
	for id in sim.commands():
		var b := UI.button("", false)
		b.name = "Command_" + id
		b.position = Vector2(x, 14)
		b.size = Vector2(wide - 6.0, 60)
		x += wide
		b.pressed.connect(_on_command.bind(id))
		_panel.add_child(b)
		_faces["!" + id] = Pasa.face(sim.pasha()) if id == "pasa" else UI.icon(FACES[id]) if FACES.has(id) else load("res://scripts/ui/city_dialog.gd").unit_picture(id)
		var on := Control.new()
		on.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		on.mouse_filter = MOUSE_FILTER_IGNORE
		on.draw.connect(_draw_command.bind(on, id))
		b.add_child(on)
		_spells[id] = [b, on]
	var roll := ScrollContainer.new()
	roll.name = "Cards"
	roll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	roll.position = Vector2(10, 82)
	roll.size = Vector2(580, 134)
	_panel.add_child(roll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	roll.add_child(row)
	if not sim.defend:
		for key in ["!ordugah", "!metris", "!tabya"]:
			_tools[key] = _card(row, key, pick.bind(key), _draw_tool)
	for id in GameData.akin["units"]:
		if not sim.hand.has(id):
			continue
		_faces[id] = load("res://scripts/ui/city_dialog.gd").unit_picture(id)
		_cards[id] = _card(row, id, pick.bind(id), _draw_card)
	# While everything is being made ready the captain has no orders to give: the way to the battle
	# itself lies in their place.
	_start = UI.button("Savaşı başlat!" if sim.defend else "Hücum!", true)
	_start.name = "Start"
	_start.position = Vector2(306, 12)
	_start.size = Vector2(282, 62)
	_start.pressed.connect(_on_start)
	_panel.add_child(_start)
	_line = UI.button("", false)
	_line.name = "Line"
	_line.position = Vector2(12, 12)
	_line.size = Vector2(282, 62)
	_line.pressed.connect(_on_line)
	_panel.add_child(_line)
	if not sim.defend:
		_shape_row()
	_finish.text = "Çık"
	if sim.defend:
		if not _cards.is_empty():
			pick(_cards.keys()[0])
		_ready_row()
		_say("Düşman surların önünde. Askerini seç, tutacağı yere dokun ya da Garnizonu diz; hazır olunca başlat.")
		return
	_hour = UI.button("", false)
	_hour.name = "Hour"
	_hour.position = Vector2(16, 108)
	_hour.size = Vector2(210, 50)
	_hour.add_theme_font_size_override("font_size", 19)
	_hour.pressed.connect(func():
		sim.set_night(not sim.night)
		_sky.look()
		_tell_hour()
		_say("Gece baskını: burçlar da okçuların da daha az görür. Yakın dövüşen kazanır." if sim.night else "Gün ışığı: herkes uzağı görür."))
	_top.add_child(_hour)
	_tell_hour()
	pick("!ordugah")
	_say("Önce otağını kur: %s uzakta, açık bir yere dokun.%s" % (["surlardan", " Şehri parmağınla kaydırabilirsin."] if _town else ["çitten", ""]))

func _card(row: Control, id: String, on_press: Callable, draw_: Callable) -> Button:
	var b := Button.new()
	b.name = "Card_" + id.trim_prefix("!")
	b.focus_mode = FOCUS_NONE
	b.mouse_filter = MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(90 if sim.hand.size() <= 6 else 85, 130)   # a seventh card peeps out, so the row asks to be pushed
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.draw.connect(draw_.bind(b, id))
	b.pressed.connect(on_press)
	row.add_child(b)
	return b

## What lies in the upper row and which cards are out: it changes with the camp and with the first blow.
func _ready_row() -> void:
	if _start == null or _panel.has_node("End"):
		return
	var before := not sim.begun and not sim.over
	for id in _spells:
		_spells[id][0].visible = not before
	_start.visible = before and (sim.defend or not sim.camp.is_empty())
	if _line:
		_line.visible = before
		var pitched := sim.defend or not sim.camp.is_empty()
		_line.text = "Garnizonu diz" if sim.defend else "Orduyu diz" if pitched else "Otağı benim yerime kur"
		_line.size.x = 282 if pitched else 576
		_line.disabled = pitched and _left_to_set() == 0
		if _hour:
			_hour.visible = before
		if _shapes:
			_shapes.visible = before and pitched
			_hint.position.y = _hint_y()
			for b in _shapes.get_children():
				b.queue_redraw()
	for key in _tools:
		_tools[key].visible = before and (sim.camp.is_empty() == (key == "!ordugah")) and _tools_left(key) > 0

func _tools_left(key: String) -> int:
	return int(sim.camp.is_empty()) if key == "!ordugah" else int(sim.tools.get(key.substr(1), 0))

## Those who still wait in the camp; riders stay there until there is a way in for them.
func _left_to_set() -> int:
	var n := 0
	for id in sim.hand:
		n += int(sim.hand[id]) if sim.defend or not id in ["sipahi", "deli"] else 0
	return n

const SHAPE_NAMES := {"saf": "Düz saf", "kama": "Kama", "hilal": "Hilal", "kollar": "Üç kol"}
const SHAPE_WORDS := {"saf": "Düz saf: kalkanlılar önde, okçular arkada, toplar en geride. Her yerde iş görür.",
	"kama": "Kama: sivri uç surun tek noktasına yüklenir, toplar iki yanda. Gediği çabuk açar, okların hepsini üstüne çeker.",
	"hilal": "Hilal: iki kanat önden sarar, toplar ortadaki boşlukta korunur.",
	"kollar": "Üç kol: sura üç ayrı yerden vurulur, burçların ateşi bölünür. Kalabalık ordunun düzenidir."}

func _shape_row() -> void:
	_shapes = Control.new()
	_shapes.name = "Shapes"
	_shapes.position = Vector2(12, -92)
	_shapes.size = Vector2(576, 84)
	_shapes.mouse_filter = MOUSE_FILTER_IGNORE
	_panel.add_child(_shapes)
	for i in Akin.SHAPES.size():
		var id: String = Akin.SHAPES[i]
		var b := Button.new()
		b.name = "Shape_" + id
		b.focus_mode = FOCUS_NONE
		b.position = Vector2(i * 146, 0)
		b.size = Vector2(138, 84)
		for state in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.draw.connect(_draw_shape.bind(b, id))
		b.pressed.connect(_on_shape.bind(id))
		_shapes.add_child(b)

## The words stand over the panel, or over the orders of battle while they can be chosen.
func _hint_y() -> float:
	return -174.0 if _shapes and _shapes.visible else -84.0

## The order from above, the enemy at the upper edge: men as dots, guns as short strokes.
func _draw_shape(b: Button, id: String) -> void:
	var on := id == shape
	b.draw_style_box(UI.box(Color(0.05, 0.16, 0.22, 0.92), GOLD if on else Color(0.55, 0.49, 0.36, 0.8), 3 if on else 2, 10), Rect2(Vector2.ZERO, b.size))
	var tone := GOLD if on else Color(PALE, 0.75)
	var many := 24
	var k := 3.7
	var spots := []
	for gun in [false, true]:
		for i in (3 if gun else many):
			var at: Vector2 = Akin.place(id, i, gun)
			if gun and id == "saf":
				at.y += 4.6
			spots.append([at, gun])
	var least := INF
	var most := -INF
	for x in spots:
		least = minf(least, x[0].y)
		most = maxf(most, x[0].y)
	k = minf(k, 40.0 / (most - least))
	for x in spots:
		var at := Vector2(b.size.x * 0.5 + x[0].x * k, 12.0 + (x[0].y - least) * k)
		if x[1]:
			b.draw_line(at + Vector2(0, 4), at + Vector2(0, -4), tone, 4.0)
		else:
			b.draw_circle(at, 1.9, tone, true, -1.0, true)
	_text(b, Vector2(b.size.x * 0.5, 75), SHAPE_NAMES[id], 17, tone, true)

## Everyone who stands already is called back, and the army falls in anew.
func _on_shape(id: String) -> void:
	if sim.begun or sim.over or sim.camp.is_empty():
		return
	shape = id
	sim.take_back()
	_marches.clear()
	_lays.clear()
	_on_line()
	_say(SHAPE_WORDS[id])

func _on_line() -> void:
	if sim.defend:
		if sim.line_up() > 0:
			_sound("muster", -5.0)
			_next_card()
		_refresh_panel()
		return
	if sim.camp.is_empty():
		var at := sim.best_pitch()
		if at == Vector2.INF or not _pitch(at):
			_say("Burada otağ kuracak yer yok. Askerini seç, araziye dokun: savaş hemen başlar.")
		return
	if sim.line_up(shape) > 0:
		_sound("muster", -5.0)
		_next_card()
		_say("Ordu saf tuttu. Atlılar gedik açılınca girmek için ordugâhta bekler. Hazırsan Hücum!" if sim.hand.keys().any(func(id): return int(sim.hand[id]) > 0) else "Ordu saf tuttu. Hazırsan Hücum!")
	_refresh_panel()

func _pitch(at: Vector2) -> bool:
	if not sim.pitch(at):
		return false
	_held = false
	_sound("muster", -4.0)
	_shout("Otağ kuruldu!")
	pick(_cards.keys()[0])
	_say("Asker, metris ya da tabya seçip yerine koy; istersen Orduyu diz. Hücum! deyince savaş başlar.")
	if _town and _touched > 1.0:
		_fly_to(_eye_on(at, maxf(_zoom, 0.9)), maxf(_zoom, 0.9), 0.8)
	return true

## In a town that waits for the storm the band plays before the palace.
func _band_at_home() -> void:
	var heart := sim.from_town(HEART)
	for h in sim.houses:
		if h.rule.has("chief"):
			heart = h.pos
	for i in 220:
		var at := heart + Vector2.from_angle(PI / 2.0 + i * 2.4) * (56.0 + i * 0.9) * Vector2(1, 0.7)
		var free := true
		for off in [Vector2.ZERO, Vector2(-34, 0), Vector2(34, 0), Vector2(0, -15), Vector2(0, 15), Vector2(-24, -12), Vector2(24, 12), Vector2(-24, 12), Vector2(24, -12)]:
			free = free and sim.yol.open(at + off) and sim.inside(at + off)
		if free:
			_camp.play(at, 1.0, Camp.mine())
			return

func _tell_hour() -> void:
	_hour.text = "Gündüze çevir" if sim.night else "Gece baskını yap"

## The garrison stands and the gates are shut, or the army stands before its camp: it begins.
func _on_start() -> void:
	if sim.begun or sim.over or not sim.defend and sim.camp.is_empty():
		return
	if not sim.defend and sim.men.all(func(m): return m.side != sim.mine):
		_say("Otağın önünde daha kimse yok: Orduyu diz ya da askerini kendin yerleştir.")
		_sound("error", -8.0, 0.5)
		return
	if mission != "":
		GameState.begin_akin(mission)
	elif settle.is_valid():
		GameState.campaign.begin()
	sim.start()
	_say("")
	_shout("Hücum ediyorlar!" if sim.defend else "Hücum!")
	Audio.play("nara", -3.0)
	if not sim.defend:
		Audio.battle_heat(0.6)
		for m in sim.men:
			if m.side == sim.mine and m.n % 3 == 0:
				_show.ring(m.pos, 6.0, 46.0, Color(1.0, 0.84, 0.45, 0.6), 0.5)
		if picked.begins_with("!"):
			_next_card()
	_finish.text = "Hız ×1" if sim.defend else "Bitir"
	_refresh_panel()

func pick(id: String) -> void:
	if picked != id and (_cards.has(id) or _tools.has(id)):
		var b: Button = _cards.get(id, _tools.get(id))
		b.pivot_offset = b.size * Vector2(0.5, 1.0)
		b.scale = Vector2(1.0, 1.0)
		var t := b.create_tween()
		t.tween_property(b, "scale", Vector2(1.08, 1.12), 0.07)
		t.tween_property(b, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	picked = id
	armed = ""
	if id.begins_with("!"):
		_say({"!ordugah": "Otağın yeri: açık araziye dokun. Mehter orada çalar, yaralılar orada toparlanır.",
			"!metris": "Metris: siperin ardındaki askere kurşun ve ok az işler. Yerini göster.",
			"!tabya": "Tabya: içindeki top daha uzağa, daha sık atar. Yerini göster."}[id])
		_refresh_panel()
		return
	_say("%s: %s" % [GameData.unit_name(id), GameData.akin["units"][id]["job" if not _town or not GameData.akin["units"][id].has("job_town") else "job_town"]])
	_refresh_panel()

func _say(text: String) -> void:
	_hint.text = text

func _refresh_panel() -> void:
	_ready_row()
	for id in _cards:
		_cards[id].queue_redraw()
	for id in _tools:
		_tools[id].queue_redraw()
	for id in _spells:
		_spells[id][0].disabled = sim.over or not sim.begun or int(sim.uses[id]) <= 0
		_spells[id][1].queue_redraw()

func _on_command(id: String) -> void:
	if id in ["boru", "pasa"]:
		if sim.command(id):
			Audio.play("nara", -2.0)
			_shout("Hücum!" if id == "boru" else "Dayanın yiğitlerim!")
			if id == "pasa":
				_say("%s öne çıktı: askerin kısa süre yarı yara alır." % GameData.pashas["who"][sim.pasha()]["name"])
			for m in sim.men:
				if m.side == sim.mine and m.out < 0.0 and m.n % 3 == 0:
					_show.ring(m.pos, 6.0, 46.0, Color(1.0, 0.84, 0.45, 0.6), 0.5)
	else:
		armed = "" if armed == id else id
		var c: Dictionary = GameData.akin["commands"][id]
		_say(String(c["about_in"] if sim.defend and c.has("about_in") else c["about"]) + " Yerini göster." if armed != "" else "")
	_refresh_panel()

func _on_finish() -> void:
	if sim.over or _replaying:
		_leave()
	elif not sim.begun:
		_leave()   # only looked: the army goes on waiting
	elif sim.defend:
		# Nobody walks away from his own walls; he may only wish it were over sooner.
		_speed = {1.0: 2.0, 2.0: 4.0, 4.0: 1.0}[_speed]
		_finish.text = "Hız ×%d" % int(_speed)
	elif _finish.text == "Emin misin?":
		sim.finish()
	else:
		_finish.text = "Emin misin?"
		get_tree().create_timer(3.0).timeout.connect(func():
			if is_instance_valid(_finish) and not sim.over:
				_finish.text = "Bitir")

func _leave() -> void:
	sim.let_go()
	closed.emit()
	queue_free()

## The phone's back key: the same as the button above.
func go_back() -> void:
	if sim.defend and sim.begun and not sim.over and not _replaying:
		_say("Şehrini bırakıp gidemezsin; savaş bitince dönersin.")
		return
	_on_finish()

# --- The finger --------------------------------------------------------------------------------

func _on_touch(event: InputEvent) -> void:
	if _town:
		_on_town_touch(event)
		return
	if _replaying or sim.over:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_finger = _on_field(event.position)
		_held = event.pressed
		_pour = 0.35
		if event.pressed:
			touch_field(_finger)
	elif event is InputEventMouseMotion and _held:
		_finger = _on_field(event.position)

func _on_field(at: Vector2) -> Vector2:
	return (at - _world.position) / _world.scale

## One tap on the ground, in the field's own units.
func touch_field(at: Vector2) -> void:
	if armed != "":
		if sim.command(armed, at):
			armed = ""
			_held = false
			_say("")
		elif sim.defend:
			_say("Surların içinde bir yer göster.")
		_refresh_panel()
		return
	if picked.begins_with("!"):
		_place(at)
		return
	if picked == "" or int(sim.hand.get(picked, 0)) <= 0:
		_next_card()
		return
	if not sim.can_drop(at, picked):
		_wrong = 1.0
		if sim.defend:
			_say("Asker surların içine, sokağa ya da meydana dizilir." + (" Yayalar surun üstünde de durur." if sim.wall_at(sim.from_town(HEART)) < 0.0 and int(sim.town["look"]) >= 2 else ""))
			_sound("error", -8.0, 0.5)
			return
		_say("Oraya bırakılmaz: %s biraz uzağa, açık araziye dokun." % ("surlardan" if _town else "çitten"))
		_sound("error", -8.0, 0.5)
		return
	if not sim.begun and not sim.defend and sim.camp.is_empty():
		# A raid without a camp: the first man down opens it.
		_say("")
		_finish.text = "Bitir"
		if mission != "":
			GameState.begin_akin(mission)
		elif settle.is_valid():
			GameState.campaign.begin()
		Audio.play("nara", -5.0)
	sim.drop(picked, at)
	_sound("train", -14.0, 0.2)
	if int(sim.hand.get(picked, 0)) <= 0:
		_next_card()
	_refresh_panel()

## The pavilion, a breastwork or a battery.
func _place(at: Vector2) -> void:
	var done := _pitch(at) if picked == "!ordugah" else sim.dig(picked.substr(1), at)
	if not done:
		_wrong = 1.0
		_say("Otağa yer yok: %s biraz daha uzağa, açık araziye dokun." % ("surlardan" if _town else "çitten") if picked == "!ordugah" else "Oraya siper kazılmaz: açık araziye, ötekilerden biraz uzağa dokun.")
		_sound("error", -8.0, 0.5)
		return
	if picked.begins_with("!") and _tools_left(picked) <= 0:
		_next_card()
	_refresh_panel()

## The chosen kind is all set down: the next card comes up by itself, but the finger must lift.
func _next_card() -> void:
	_held = false
	for id in _cards:
		if int(sim.hand.get(id, 0)) > 0:
			pick(id)
			return
	picked = ""
	if sim.defend and not sim.begun:
		_say("Bütün garnizon yerinde. Başlat'a bas.")
		_refresh_panel()
		return
	if not sim.begun and not sim.camp.is_empty():
		_say("Bütün ordu yerinde. Hazırsan Hücum!")
		_refresh_panel()
		return
	_say("Bütün ordu sahada. Emirlerini doğru anda kullan." if not sim.uses.values().all(func(n): return n <= 0) else "")
	_refresh_panel()

# --- Time -------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_watch_pace(delta)
	delta = minf(delta, 0.1)
	_flash = maxf(0.0, _flash - delta * 2.2)
	_touched += delta
	if _count_t >= 0.0:
		_count_t += delta
	_fly(delta)
	if _slow > 0.0:
		_slow -= delta
		delta *= 0.32
	_time += delta
	_word_t += delta
	_wrong = maxf(0.0, _wrong - delta * 1.2)
	_shake = maxf(0.0, _shake - delta * 2.6)
	if _volley < 3.5:
		_volley += delta
		if _volley > 0.5 and randf() < delta * 5.0:
			var ship: Array = GameData.akin["town"]["ships"].pick_random()
			_air.flash(sim.from_town(Vector2(ship[0], ship[1])) + Vector2(randf_range(-30, 30), -16), 0.7, Vector2(randf_range(-0.2, 0.2), -1).normalized())
			_sound("top", -11.0, 0.15)
	for i in 3:
		_moons[i] += delta
	if _press >= 0.0:
		_press += delta
		if _press > 0.28 and not _sliding and not _held:
			# The finger lies still: men keep coming under it.
			_held = true
			_pour = 0.0
			_finger = _on_field(_press_at)
			touch_field(_finger)
	if _held and not sim.over and picked != "" and armed == "" and not picked.begins_with("!"):
		_pour -= delta
		if _pour <= 0.0:
			_pour = POUR
			var at := _finger + Vector2(randf_range(-26, 26), randf_range(-16, 16))
			if sim.can_drop(at, picked):
				touch_field(at)
	if not sim.over:
		_part += delta * _speed / Akin.STEP
		while _part >= 1.0 and not sim.over:
			_part -= 1.0
			_orders_due()
			sim.settle(true)
			sim.show_now()
			_hear()
		if not sim.over:
			# The next step in good time, a little of it in every picture.
			_orders_due()
			sim.work(ceili(sim.men.size() * delta * _speed / Akin.STEP * 1.3))
	else:
		_part = 1.0
		_over_t += delta
	if _replaying and not sim.begun and _replay.size() > 0:
		# Nobody needs to watch the captain think.
		while not sim.begun and not sim.over:
			_orders_due()
			sim.step()
	_camp.step(delta)
	_shown = lerpf(_shown, sim.broken, minf(1.0, delta * 5.0))
	_live_fires(delta)
	if _quarter:
		_quarter.step(delta)
	_air.step(delta)
	_sky.step(delta, clampf(_part, 0.0, 1.0))
	# The people and the flames move as often as they are drawn.
	_show_due += delta
	if (_frame + 1) % (_ease + 1) == 0:
		if _show.step(_show_due, _rockets()):
			_sound("top", -17.0, 0.2)
		_show_due = 0.0
	for m in _marches.keys():
		if _time > float(_marches[m][1]) + float(_marches[m][2]):
			_marches.erase(m)
	for m in _marks:
		m["t"] += delta
	_marks = _marks.filter(func(m): return m["t"] < 14.0).slice(-80)
	_world.position = _home + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 7.0 * _world.scale.x
	_paint()
	if _town:
		_open_breaches()
	_asked += delta
	if _asked > 0.25:
		_asked = 0.0
		_refresh_panel()
		_watch_wait()

## How much the phone is spared: 0 everything anew in every picture, 1 by turns in every second one,
## 2 in every third and with little smoke. The camera moves in every picture all the same.
var _ease := 0
var _pace := 0.0       # how long a picture takes, evened out
var _pace_t := 0.0     # how long it has been too long, or (below zero) short enough
var _frame := 0
var _show_due := 0.0
const SMOKE := [380, 220, 110]

func _watch_pace(delta: float) -> void:
	var due := 1.0 / (Engine.max_fps if Engine.max_fps > 0 else 60)
	_pace = lerpf(_pace, minf(delta, 0.25), 0.06) if _pace > 0.0 else due
	if _pace > due * 1.5:
		_pace_t = maxf(_pace_t, 0.0) + delta
	elif _pace < due * 1.15:
		_pace_t = minf(_pace_t, 0.0) - delta
	else:
		_pace_t = move_toward(_pace_t, 0.0, delta)
	if _pace_t > 0.7 and _ease < 2:
		_set_ease(_ease + 1)
	elif _pace_t < -8.0 and _ease > (1 if sim.men.size() > CROWD else 0):
		_set_ease(_ease - 1)
	elif _ease == 0 and sim.men.size() > CROWD:
		_set_ease(1)

func _set_ease(to: int) -> void:
	_ease = to
	_pace_t = 0.0
	_air.most = mini(SMOKE[to], 200 if _show.lean() else 380)

## The layers take turns when there is much to draw.
func _paint() -> void:
	_frame += 1
	var turn := _frame % (_ease + 1)
	if turn == 0:
		_gather()
		_stage.queue_redraw()
	if turn == mini(1, _ease):
		_near.queue_redraw()
		if _town:
			_far.queue_redraw()
	if turn == _ease:
		_flames.queue_redraw()
		_embers.queue_redraw()
		_top.queue_redraw()

## The army does not wait for ever. The last minute is counted down; when it runs out with a camp
## standing, or at the player's own walls, the battle begins with him, not behind his back.
const LAST_CALL := 60.0
var _patience := INF

func _watch_wait() -> void:
	if mission == "" or not report.is_empty():
		return
	_patience = GameState.akin_left(mission) if not sim.begun else INF
	if _patience < 3.0 and not sim.over and GameState.akin_waits(mission) and (sim.defend or not sim.camp.is_empty()):
		if sim.hand.values().any(func(n): return int(n) > 0) and (sim.defend or sim.men.all(func(m): return m.side != sim.mine)):
			sim.line_up(shape)
		_on_start()
		if sim.begun:
			_patience = INF
			_say("Bekleme doldu, savaş başladı. Komut sende!")
			return
	if not GameState.akin_waits(mission):
		# The army waited too long: the Serasker has led it himself.
		mission = ""
		waited_out.emit()
		_leave()

func _orders_due() -> void:
	if not _replaying or not sim.idle():
		return
	while not _replay.is_empty() and int(_replay[0][0]) <= sim.ticks:
		sim.obey(_replay.pop_front())

func _sound(id: String, loud: float, apart := 0.12) -> void:
	if _time - float(_heard.get(id, -9.0)) >= apart:
		_heard[id] = _time
		Audio.play(id, loud)

func _shout(text: String) -> void:
	_word = text
	_word_t = 0.0

## What happened in the last step, in smoke, sound and words.
func _hear() -> void:
	var booms := sim.events.filter(func(e): return e["k"] == "boom")
	for e in sim.events:
		var at: Vector2 = e.get("at", Vector2.ZERO)
		match e["k"]:
			"drop":
				if not sim.defend or e.has("foe"):
					_show.alarm(at)
				if not sim.begun and not sim.camp.is_empty() and not _replaying:
					# Out of the camp and into the line.
					var far_: float = at.distance_to(sim.camp["at"])
					_marches[e["m"]] = [(sim.camp["at"] as Vector2) + Vector2(e["m"].n * 37 % 60 - 30, e["m"].n * 23 % 24 - 12), _time + (e["m"].n % 9) * 0.05, clampf(far_ / 120.0, 0.35, 3.4)]
					continue
				for i in 4:
					_air.puff(at + Vector2(randf_range(-12, 12), 0), Vector2(randf_range(-20, 20), -8), 6, 22, Color(0.72, 0.62, 0.48, 0.5), 0.7)
			"blow":
				_sound("kilic", -15.0, 0.22)
				if randf() < 0.45:
					_show.sparks(at + Vector2(e["m"].face * 13.0, -22.0) * _part_of - Vector2(0, sim.rise(e["m"])))
			"fire":
				var way := ((e["to"] as Vector2) - at).normalized()
				match e["kind"]:
					"ok":
						_sound("oklar", -15.0, 0.3)
					"kursun":
						_air.flash(at + (Vector2(0, -30) + way * 20.0) * _part_of, 0.45 * _part_of, way)
						_sound("tufek", -13.0, 0.1)
					"gulle":
						var mouth := _mouth(e)
						_air.flash(mouth if mouth != Vector2.INF else at + way * 30.0, maxf(0.55, _part_of), way)
						_shake = maxf(_shake, 0.35)
						_sky.flash(at, 130.0)
						_sound("top", -8.0, 0.15)
			"ladder":
				if not _told.has("ladder"):
					_told["ladder"] = true
					_shout("Merdivenler dayandı!")
					_sound("nara", -8.0)
			"ordugah":
				_camp.pitch(sim.camp, Camp.mine(), GameState.my_banner(), _replaying)
				for p in sim.camp["parts"]:
					for i in 5:
						_air.puff((p["at"] as Vector2) + Vector2(randf_range(-0.7, 0.7) * float(p["r"]), 4), Vector2(randf_range(-26, 26), -10), 9, 34, Color(0.72, 0.62, 0.48, 0.5), 1.0)
			"metris", "tabya":
				_camp.dig(sim.works.filter(func(w): return w["at"] == at)[0])
				_sound("yikim", -20.0, 0.1)
				for i in 7:
					_air.puff(at + Vector2(randf_range(-22, 22), 0), Vector2(randf_range(-24, 24), -12), 7, 26, Color(0.62, 0.50, 0.36, 0.6), 0.8)
			"burc":
				_shout("Burç alındı!" if not sim.defend else "Burç elden gitti!")
				_sound("nara", -5.0)
				_show.ring(at - Vector2(0, 30), 8.0, 60.0, Color(1.0, 0.84, 0.45, 0.8), 0.7)
			"burc_geri":
				_shout("Burcu geri aldılar!" if not sim.defend else "Burç yeniden bizim!")
				_sound("nara", -8.0)
			"kapi":
				Audio.battle_heat(1.0)
				_shout("Kapı içeriden açıldı!")
				_sound("yikim", -8.0)
				_shake = maxf(_shake, 0.4)
			"sancak":
				_shout("Sancağın altına!")
				_sound("muster", -6.0)
				_show.ring(sim.flag["at"], 8.0, 90.0, Color(1.0, 0.84, 0.45, 0.8), 0.8)
			"halk":
				_shout("Halk ayaklandı!")
				_sound("nara", -5.0)
			"boom":
				var big: float = {"barut": 2.0, "fici": 1.3, "yagmur": 1.15, "gulle": 0.7}.get(e["kind"], 0.8)
				_air.burst(at, big)
				_marks.append({"at": at, "size": 13.0 * big, "t": 0.0})
				_show.blast(at, big)
				_sky.flash(at, 170.0 * big)
				if _quarter:
					_quarter.blast(at, 26.0 * big)
				if big >= 1.8:
					_flash = maxf(_flash, 0.5)
				_shake = maxf(_shake, 0.35 * big)
				_sound("top", -12.0 + 4.0 * big, 0.1)
			"stick":
				if e["kind"] == "ok":
					_show.arrow(at)
			"fall":
				_sound("kilic", -17.0, 0.3)
				for b in booms:
					if Akin.far(at, b["at"]) < float(b["r"]) + 12.0:
						_show.toss(e["m"], b["at"], 1.5 if b["kind"] == "barut" else 1.0)
						break
			"ruin":
				_ruined(e["h"])
			"chief":
				_shout("Divanhane düştü!" if _town else "Reisin otağı düştü!")
				_flash = 0.7
				if not _replaying or _speed <= 1.0:
					_slow = 1.7
				if _town and _touched > 1.5 and not _held:
					_look_there(at)
			"yagmur":
				_shout("Toplar konuşuyor!")
				_sound("nara", -8.0)
				_volley = 0.0 if _town and not sim.defend else 9.0
				if sim.defend:
					for s in sim.shots:
						if s["kind"] == "yagmur":
							_air.flash(s["from"], 0.7, Vector2(0, -1))
			"cerrah":
				_sound("reward", -10.0)
			"heal":
				_air.puff(at + Vector2(randf_range(-8, 8), -34) * _part_of, Vector2(0, -26), 7, 2, Color(0.5, 1.0, 0.55, 0.9), 0.7)
			"over":
				_ended()
	sim.events.clear()
	var now := sim.hilals()
	while sim.defend and _had > now:
		_had -= 1
		_moons[_had] = 0.0
		_sound("alert", -6.0)
	while _had < now:
		_moons[_had] = 0.0
		_had += 1
		_sound("victory" if _had == 3 else "reward", -6.0)

func _ruined(h: Object) -> void:
	_show.ruin(h)
	if not sim.defend and (h.rule.has("loot") or h.kind == "ambar"):
		_show.plunder((_world.position + h.pos * _world.scale) / (size.x / WIDE))
	var size_: float = h.rule["radius"]
	for i in int(size_ / (9.0 if size_ < 60.0 else 15.0)):
		_air.burst(h.pos + Vector2(randf_range(-0.7, 0.7) * size_, randf_range(-1.2, 0.2) * size_), 0.9, h.kind != "baruthane")
	if _quarter and not h.rule.has("fence"):
		_quarter.quake(h.pos, size_ * (2.0 if h.kind == "baruthane" else 1.1), 0.7)
	_shake = maxf(_shake, size_ / 60.0)
	_sound("yikim", -8.0, 0.2)
	if h.rule.has("fence"):
		if sim.fence.filter(func(f): return not f.up()).size() == 1:
			Audio.battle_heat(1.0)
			_shout("Sur delindi, içeri giriyorlar!" if sim.defend else "Gedik açıldı!" if not _town or int(sim.town["look"]) > 0 else "Hendek geçildi!")
	elif h.kind in ["ambar", "depo"]:
		_shout(("Ambar" if h.look in ["", "ambar"] else GameData.building_name(h.look)) + (" yağmalandı!" if sim.defend else " ele geçti!"))
		_sound("coins", -5.0)
	elif h.kind in WORKS:
		_shout({"karakol": "Karakol", "tabya": "Top tabyası"}[h.kind] + (" elden gitti!" if sim.defend else " susturuldu!"))
	elif h.kind == "baruthane":
		_shout("Baruthane havaya uçtu!")

## Hearths, burning ruins, the healers' ground, the shells' whistle.
func _live_fires(delta: float) -> void:
	for h in sim.houses:
		if h.kind == "ates":
			_air.burn(h.pos + Vector2(-2, -14), delta, 5.0)
		elif not h.up() and not h.rule.has("fence"):
			pass   # akin_show.gd has its flames
		elif h.rule.has("fence") and not h.kind in ["cit", "hendek", "duvar"] and h.hp < h.full * 0.5:
			_air.burn(h.pos + Vector2(randf_range(-12, 12), -30), delta, 3.5)
	for at in _camp.fires:
		_air.burn(at + Vector2(-1, -9) * _part_of, delta, 3.5)
	for s in sim.spells:
		if randf() < delta * 14.0:
			var a := randf() * TAU
			var r: float = sqrt(randf()) * s["r"]
			_air.puff(s["at"] + Vector2(cos(a) * r, sin(a) * r / Akin.DEEP), Vector2(0, -30), 9, 3, Color(0.5, 1.0, 0.55, 0.8), 0.9)

func _ended() -> void:
	_over_t = 0.0
	_held = false
	if sim.routed:
		_shout("Düşman bozuldu, kaçıyor!")
	_refresh_panel()
	if mission != "":
		report = GameState.finish_akin(mission, sim)
		mission = ""
	elif settle.is_valid():
		report = settle.call(sim)
	elif practice:
		_gift = GameState.finish_practice(sim)
	_camp.rout("mavi" if sim.hilals() > 0 else Camp.mine(), sim.from_town(HEART) if _town else sim.field * 0.5)
	Audio.battle(false)
	Audio.play("victory" if sim.hilals() > 0 else "defeat", -3.0)
	if sim.hilals() >= 2:
		_show.rejoice(9.0 if sim.hilals() == 3 else 4.0)
	if _town and _touched > 1.5:
		var runners := sim.men.filter(func(m): return m.side == 0 and m.out < 0.0) if sim.routed else []
		if runners.is_empty():
			_fly_to(_eye_on(sim.from_town(HEART), REST), REST, 1.4)
		else:
			_fly_to(_eye_on(runners[0].pos, 0.95), 0.95, 0.7)
	if not _replaying:
		get_tree().create_timer(1.3).timeout.connect(_show_end)

# --- The last word ---------------------------------------------------------------------------

func _show_end() -> void:
	if not is_inside_tree():
		return
	var fight := sim.result()
	var won: bool = fight["won"] != sim.defend
	_finish.hide()
	_hint.hide()
	for c in _panel.get_children():
		c.hide()
	var v := VBoxContainer.new()
	v.name = "End"
	v.position = Vector2(24, 18)
	v.size = Vector2(WIDE - 48, 0)
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	var line := func(text: String, size_: int, color: Color, font: Font = null) -> Label:
		var l := UI.label(text, size_, color, font if font else UI.bold_font())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = WIDE - 48
		v.add_child(l)
		return l
	if sim.defend:
		line.call({0: "Şehir düştü", 1: "Şehri kurtardın", 2: "Düşman püskürtüldü!", 3: "Surlar geçilmedi!"}[sim.hilals()], 40, GOLD if won else Color("ff9b7d"), UI.title_font())
		line.call("Şehrin %%%d kadarı yıkıldı  ·  Kaybımız %d  ·  Düşman kaybı %d" % [fight["akin"]["pct"], Battle.count(fight["defender"]["lost"]), Battle.count(fight["attacker"]["lost"])], 20, PALE)
		_last_word(v, line, won)
		return
	line.call({0: "Oba dayandı" if not _town else "Şehir dayandı", 1: "Akın başarılı", 2: "Büyük zafer!", 3: "Oba yerle bir!" if not _town else "%s düştü!" % sim.town["name"]}[int(fight["akin"]["hilal"])], 40, GOLD if won else Color("ff9b7d"), UI.title_font())
	line.call("%s %%%d kadarı yıkıldı  ·  Kaybımız %d  ·  %s kaybı %d" % ["Şehrin" if _town else "Obanın", fight["akin"]["pct"], Battle.count(fight["attacker"]["lost"]), "Düşman" if _town else "Eşkıya", Battle.count(fight["defender"]["lost"])], 20, PALE)
	var loot: Dictionary = report.get("loot", {})
	if report.has("words"):
		line.call(report["words"], 21, Color("e8dcc0"))
	if not loot.is_empty():
		_goods(v, loot)
	elif report.has("words"):
		pass
	elif not _gift.is_empty():
		line.call("İlk zaferinin hediyesi:", 20, Color("d8c8a8"))
		_goods(v, _gift)
	elif practice and not won:
		line.call("Talimdi, kimse ölmedi. Savaş provasından istediğin kadar deneyebilirsin.", 20, Color("d8c8a8"))
	else:
		line.call("Ganimet almak için %s en az %%%d kadarını yık." % ["şehrin" if _town else "obanın", int(GameData.akin["hilal"][0])] if not won else "Taşınacak mal kalmamıştı." if not report.is_empty() else "Deneme akınıydı: ordun da ambarın da olduğu gibi duruyor.", 20, Color("d8c8a8"))
	_go_home(v, "Ganimetle dön" if not loot.is_empty() else "Şehre dön" if practice or won and settle.is_valid() else "Orduyu geri çek")

## The end of a defence: what they carried off, or what they left before the walls.
func _last_word(v: VBoxContainer, line: Callable, won: bool) -> void:
	var loot: Dictionary = report.get("loot", {}) if not won else {}
	if not won and report.get("mode", "") == "occupy":
		line.call("Düşman askeri şehre yerleşti. Kuşatma sayfasından ayaklan ya da fidye öde.", 20, Color("d8c8a8"))
	elif not loot.is_empty():
		line.call("Götürdükleri mal:", 20, Color("d8c8a8"))
		_goods(v, loot)
	elif int(report.get("spoils", 0)) > 0:
		line.call("Meydanda kalan silah ve zırh satıldı:", 20, Color("d8c8a8"))
		_goods(v, {"akce": int(report["spoils"])})
	else:
		line.call("Tatbikattı: garnizonun da ambarın da olduğu gibi duruyor." if report.is_empty() else "Götürecek mal bulamadılar." if not won else "Garnizonun nöbete döndü.", 20, Color("d8c8a8"))
	_go_home(v, "Şehre dön")

## A row of goods, counted up before the eye.
func _goods(v: VBoxContainer, loot: Dictionary) -> void:
	var goods := HBoxContainer.new()
	goods.name = "Loot"
	goods.alignment = BoxContainer.ALIGNMENT_CENTER
	goods.add_theme_constant_override("separation", 8)
	v.add_child(goods)
	for res in loot:
		var pic := TextureRect.new()
		pic.texture = UI.resource_icon(res)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(40, 40)
		goods.add_child(pic)
		var much := UI.label(GameState.format_amount(int(loot[res])), 24, Color.WHITE, UI.bold_font())
		much.custom_minimum_size.x = much.get_minimum_size().x
		goods.add_child(much)
		# The goods are counted aboard.
		var all := int(loot[res])
		much.create_tween().tween_method(func(u: float): much.text = GameState.format_amount(int(all * u)), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _go_home(v: VBoxContainer, word: String) -> void:
	var go := UI.button(word, true)
	go.name = "Home"
	go.custom_minimum_size.y = 68
	go.pressed.connect(_leave)
	v.add_child(go)
	_count_t = 0.0
	v.minimum_size_changed.connect(_layout)
	_layout.call_deferred()
	var moons := Control.new()
	moons.name = "Moons"
	moons.position = Vector2(WIDE / 2.0, -58)
	moons.mouse_filter = MOUSE_FILTER_IGNORE
	moons.draw.connect(_draw_moons.bind(moons))
	_panel.add_child(moons)
	_top.draw.connect(moons.queue_redraw)
	go.pivot_offset = Vector2((WIDE - 48) / 2.0, 34)
	var beat := go.create_tween().set_loops()
	beat.tween_interval(1.6)
	beat.tween_property(go, "scale", Vector2(1.03, 1.05), 0.16)
	beat.tween_property(go, "scale", Vector2.ONE, 0.3)
	v.modulate.a = 0.0
	v.create_tween().tween_property(v, "modulate:a", 1.0, 0.35)

## The three crescents over the last word drop into place one after the other.
func _draw_moons(on: Control) -> void:
	for i in 3:
		var u := clampf((_count_t - 0.25 - i * 0.32) / 0.34, 0.0, 1.0)
		var won: bool = i < sim.hilals()
		var at := Vector2((i - 1) * 92.0, -10.0 if i == 1 else 4.0)
		var r := 36.0 if i == 1 else 30.0
		on.draw_circle(at, r * 1.25, Color(0.05, 0.12, 0.18, 0.82), true, -1.0, true)
		on.draw_arc(at, r * 1.25, 0, TAU, 48, GOLD if won else Color("6d6448"), 2.5, true)
		hilal(on, at, r * 0.8, Color(1, 1, 1, 0.13))
		if not won or u <= 0.0:
			continue
		if u >= 1.0:
			# Slow rays behind the ones that were won.
			for k in 12:
				var way := Vector2.from_angle(_time * 0.4 + k * TAU / 12.0)
				on.draw_line(at + way * r * 1.34, at + way * r * (1.5 + 0.1 * sin(_time * 3.0 + k * 2.0)), Color(GOLD, 0.55), 2.5, true)
		hilal(on, at, r * 0.8 * (1.0 + 2.2 * (1.0 - u) * (1.0 - u)), Color(GOLD, u))

# --- Layout -----------------------------------------------------------------------------------

var _home := Vector2.ZERO

func _layout() -> void:
	var k := size.x / WIDE
	var h := size.y / k
	var room := h - LOW + 26.0
	var left := sim.field.x
	for p in sim.ring:
		left = minf(left, p.x)
	# As near as the camp allows, with room on both sides to set men down.
	var s := maxf(maxf(WIDE / sim.field.x, room / sim.field.y), WIDE / (sim.field.x - 2.0 * left + 250.0))
	_top.scale = Vector2(k, k)
	_top.size = Vector2(WIDE, 200)
	_panel.scale = Vector2(k, k)
	# The last word may need a line more than the soldiers did.
	var end: Control = _panel.get_node_or_null("End")
	var low := maxf(LOW, end.get_combined_minimum_size().y + 36.0) if end else LOW
	_panel.position = Vector2(0, (h - low) * k)
	_panel.size = Vector2(WIDE, low)
	_hint.position = Vector2(20, _hint_y())
	_hint.size = Vector2(WIDE - 40, 76)
	_finish.position = Vector2(452, 18)
	_finish.size = Vector2(132, 54)
	if _town:
		if _eye == Vector2.ZERO:
			_zoom = REST
			_eye = _eye_on(sim.from_town(HEART), REST)
		_look(_eye, _zoom)
		return
	_world.scale = Vector2(s, s) * k
	# On a short screen the camp stays in the middle and the wood is cut off.
	_home = Vector2((WIDE - sim.field.x * s) / 2.0, clampf(room * 0.5 - 6.0 - float(GameData.akin["centre"][1]) * s, room - sim.field.y * s, 0.0)) * k
	_world.position = _home

# --- A town ----------------------------------------------------------------------------------

## The picture glides to another spot; a finger on it takes over at once.
func _fly_to(eye: Vector2, zoom: float, life: float) -> void:
	_flight = {"eye": _eye, "zoom": _zoom, "to": eye, "zoom_to": zoom, "t": 0.0, "life": life}

func _fly(delta: float) -> void:
	if _flight.is_empty():
		return
	_flight["t"] += delta
	if _flight["t"] < 0.0:
		return
	var u := clampf(_flight["t"] / _flight["life"], 0.0, 1.0)
	var soft := u * u * (3.0 - 2.0 * u)
	var next: Dictionary = _flight.get("next", {})
	_look((_flight["eye"] as Vector2).lerp(_flight["to"], soft), lerpf(_flight["zoom"], _flight["zoom_to"], soft))
	if u >= 1.0:
		_flight = next

## Where the field has to lie for this spot to be in the middle of the free screen.
func _eye_on(at: Vector2, zoom: float) -> Vector2:
	return Vector2(WIDE / 2.0, (size.y / (size.x / WIDE) - LOW) * 0.5) - at * zoom

## The battle opens over the Divanhane and draws back over the town.
func _open_view() -> void:
	var eye := _eye
	var zoom := _zoom
	_look(_eye_on(sim.from_town(Vector2(0, -60)), OPENING), OPENING)
	if sim.defend:
		# The whole ring of the wall, so that he sees where they stand.
		zoom = 0.5
		eye = _eye_on(sim.from_town(HEART + Vector2(0, -90)), zoom)
	_fly_to(eye, zoom, 1.7)
	_flight["t"] = -0.7

func _look_there(at: Vector2) -> void:
	var back := {"to": _eye, "zoom_to": _zoom, "t": -0.5, "life": 0.9}
	var near := maxf(_zoom, CLOSE)
	_fly_to(_eye_on(at, near), near, 0.55)
	# What the player saw before comes back by itself.
	back["eye"] = _eye_on(at, near)
	back["zoom"] = near
	_flight["next"] = back

## The part of the field on the free screen.
func _in_sight() -> Rect2:
	var k := size.x / WIDE
	return Rect2(_on_field(Vector2.ZERO), Vector2(size.x, maxf(100.0, size.y - LOW * k)) / _world.scale)

## Rockets rise over the water when it is in sight: there they stand out best.
func _rockets() -> Rect2:
	var seen := _in_sight()
	if _town:
		var shore: float = sim.from_town(Vector2(0, 1120)).y
		if seen.end.y - shore > 200.0:
			return Rect2(seen.position.x, shore, seen.size.x, seen.end.y - shore)
	return seen

func _divan() -> int:
	for id in sim.town["plots"]:
		if sim.town["plots"][id][0] == "divan":
			return int(sim.town["plots"][id][1])
	return 1

func _layer(on: Control, draw_: Callable) -> void:
	on.size = sim.field
	on.mouse_filter = MOUSE_FILTER_IGNORE
	on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	on.draw.connect(draw_)
	_world.add_child(on)

## The open country round the picture of the town, a little of it under the edge of that picture.
func _country() -> void:
	var under := 40.0 * float(GameData.akin["town"]["scale"])
	var a := Akin.corner()
	var b := a + _ground.size
	for part in [["sol", Rect2(0, 0, a.x + under, sim.field.y)], ["sag", Rect2(b.x - under, 0, sim.field.x - b.x + under, sim.field.y)], ["ust", Rect2(a.x, 0, b.x - a.x, a.y + under)]]:
		var land := TextureRect.new()
		land.texture = load(DIR + "cevre_%s.webp" % part[0])
		land.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		land.position = part[1].position
		land.size = part[1].size
		land.mouse_filter = MOUSE_FILTER_IGNORE
		_world.add_child(land)

func _build_town() -> void:
	var hills := ColorRect.new()
	hills.color = HILLS
	hills.position = Vector2(-20, -400)
	hills.size = Vector2(sim.field.x + 40, 402)
	hills.mouse_filter = MOUSE_FILTER_IGNORE
	_world.add_child(hills)
	var fade := TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.colors = PackedColorArray([Color(SEA, 0.0), SEA])
	ramp.fill_to = Vector2(0, 1)
	fade.texture = ramp
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.position = Vector2(-20, sim.field.y - 220)
	fade.size = Vector2(sim.field.x + 40, 222)
	fade.mouse_filter = MOUSE_FILTER_IGNORE
	_world.add_child(fade)
	_colour = GameState.banner_of(sim.town["owner"])
	var k := float(GameData.akin["town"]["scale"])
	for id in sim.town["plots"]:
		var b: Array = sim.town["plots"][id]
		var plot := GameData.plot(id)
		if plot.is_empty() or b[0] == "":
			continue
		var pic := GameData.building_texture(b[0], int(b[1]), plot["kind"] in ["coast", "wall"])
		if pic == null:
			continue
		# As building_slot.gd sets the picture on its plot.
		var size_ := pic.get_size()
		var ratio := 264.0 * float(plot.get("size", 1.0)) / (size_.x * 180.0 / 256.0) * k
		_arts[id] = [pic, Rect2(-Vector2(size_.x * 0.5, size_.x * 186.0 / 256.0) * ratio, size_ * ratio)]
	_fleet = load(Film.DIR + ("gemi_mavi.webp" if sim.defend else "gemi_al.webp"))
	_layer(_far, func():
		_draw_fleet()
		_draw_layer(_far, 0))
	if sim.moat > 0:
		var ditch := CityWall.moat_layer(JSON.parse_string(FileAccess.get_file_as_string("res://data/city_wall.json")))
		ditch.set_meta("deep", sim.moat)
		ditch.position = sim.from_town(Vector2.ZERO)
		ditch.scale = Vector2.ONE * k
		_world.add_child(ditch)
		_world.move_child(ditch, _far.get_index())
	if int(sim.town["look"]) >= Chain.LOOK:
		var chain := Chain.new()
		chain.position = sim.from_town(Vector2.ZERO)
		chain.scale = Vector2.ONE * k
		_world.add_child(chain)
		_world.move_child(chain, _far.get_index())
	_world.add_child(_wall(false))
	_quarter = preload("res://scripts/ui/akin_town.gd").new()
	_quarter.setup(sim, GameData.ground_stage(mini(MOST_HOUSES, _divan())) + 1)
	_ground.material = _quarter.paints[2]
	for i in [1, 0]:
		var land := TextureRect.new()
		var r: Rect2 = GameData.ground_halves[i]
		land.texture = Ground.half(GameData.ground_stage(mini(MOST_HOUSES, _divan())) + 1, Ground.SIDES[i])
		land.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		land.position = sim.from_town(r.position)
		land.size = r.size * k
		land.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		land.mouse_filter = MOUSE_FILTER_IGNORE
		land.material = _quarter.paints[i]
		_ground.add_sibling(land)
	_show.quarter = _quarter
	_quarter.lit.connect(func(h): _show.pour_out(h.pos, 2 + randi() % 3))
	_quarter.down.connect(func(h):
		_show.hut_down(h)
		_shake = maxf(_shake, 0.25)
		_sound("yikim", -15.0, 0.35))

## One half of the wall: the far one lies under the town's men, the near one over them.
func _wall(near: bool) -> Node2D:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/city_wall.json"))
	var look := int(sim.town["look"])
	var tex: Texture2D = load("res://assets/map/sur/sur_%d.webp" % look)
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.position = sim.from_town(Vector2.ZERO)
	n.scale = Vector2.ONE * float(GameData.akin["town"]["scale"])
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/ui/akin_wall.gdshader")
	paint.set_shader_parameter("near_half", near)
	paint.set_shader_parameter("wide", [24.0, 24.0, 37.0, 44.0][look])
	paint.set_shader_parameter("cloth", _colour["color"])
	paint.set_shader_parameter("high", float(GameData.akin["town"]["high"][look]) / float(GameData.akin["town"]["scale"]))
	n.material = paint
	n.draw.connect(func(): CityWall.tiles(n, plan, tex, look))
	_walls.append(paint)
	return n

func _open_breaches() -> void:
	var holes := PackedVector4Array()
	# The broad walls stand a little outside the line they are built on.
	var off := 6.0 if int(sim.town["look"]) >= 2 else 0.0
	for i in sim.fence.size():
		if not sim.fence[i].up():
			var a: Vector2 = sim.to_town(sim.ring[i] + sim._outs[i] * off)
			var j: int = (i + 1) % sim.ring.size()
			var b: Vector2 = sim.to_town(sim.ring[j] + sim._outs[j] * off)
			holes.append(Vector4(a.x, a.y, b.x, b.y))
	if holes.size() == _fallen:
		return
	_fallen = holes.size()
	holes.resize(56)
	for w in _walls:
		w.set_shader_parameter("holes", holes)
		w.set_shader_parameter("count", mini(_fallen, 56))

## The whole width of the wall and the country before it fit the screen.
func _least_zoom() -> float:
	return WIDE / 1420.0

func _look(eye: Vector2, zoom: float) -> void:
	var k := size.x / WIDE
	_zoom = clampf(zoom, _least_zoom(), NEAREST)
	var room := size.y / k - LOW
	var all := sim.field * _zoom
	_eye = Vector2(clampf(eye.x, WIDE - all.x, 0.0), clampf(eye.y, minf(0.0, room - all.y), 100.0))
	_world.scale = Vector2(_zoom, _zoom) * k
	_home = _eye * k
	_world.position = _home

func _zoom_at(at: Vector2, by: float) -> void:
	_flight = {}
	_touched = 0.0
	var spot := at / (size.x / WIDE)
	var z := clampf(_zoom * by, _least_zoom(), NEAREST)
	_look(spot - (spot - _eye) * z / _zoom, z)

## A short tap sets men down, a finger that lies still pours them out, one that moves pushes
## the town about, two fingers bring it nearer.
func _on_town_touch(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed or event is InputEventScreenTouch and event.pressed:
		_flight = {}
	_touched = 0.0
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.index == 0:
				_fingers.clear()
			_fingers[event.index] = event.position
			if _fingers.size() > 1:
				_lift()
		else:
			_fingers.erase(event.index)
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		var before: Array = _fingers.values()
		_fingers[event.index] = event.position
		if before.size() == 2:
			var after: Array = _fingers.values()
			var mid: Vector2 = (after[0] + after[1]) / 2.0
			_look(_eye + (mid - (before[0] + before[1]) / 2.0) / (size.x / WIDE), _zoom)
			_zoom_at(mid, (after[0] as Vector2).distance_to(after[1]) / maxf(20.0, (before[0] as Vector2).distance_to(before[1])))
	elif event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_zoom_at(event.position, 1.1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_zoom_at(event.position, 1.0 / 1.1)
			MOUSE_BUTTON_LEFT:
				if event.pressed and _fingers.size() < 2:
					_press = 0.0 if not (_replaying or sim.over) else -1.0
					_press_at = event.position
					_sliding = false
				elif not event.pressed:
					var tap := _press >= 0.0 and not _sliding and not _held
					_lift()
					if tap:
						touch_field(_on_field(event.position))
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and _fingers.size() < 2:
		if _held:
			_finger = _on_field(event.position)
		elif _sliding:
			_look(_eye + event.relative / (size.x / WIDE), _zoom)
		elif event.position.distance_to(_press_at) > 14.0 * size.x / WIDE:
			_sliding = true
			_press = -1.0

func _lift() -> void:
	_press = -1.0
	_held = false

## 0: outside, beyond the far wall; 1: within the wall; 2: outside, on this side of it.
func _side_of(at: Vector2) -> int:
	if sim.inside(at):
		return 1
	return 0 if at.y < _far_line else 2

func _draw_layer(on: Control, which: int) -> void:
	var stage := _stage
	_stage = on   # every drawing below goes there
	if which < 3:
		_draw_things(which)
	if which >= 2:
		_draw_sky()
	_stage = stage

## The ships that brought the army lie off the harbour; the guns the captain calls are theirs.
func _draw_fleet() -> void:
	var cell: Vector2 = Film.CUT["gemi"][0]
	var ships: Array = GameData.akin["town"]["ships"]
	_show.draw_sea(_far, _fleet)
	for i in ships.size():
		var at: Vector2 = sim.from_town(Vector2(ships[i][0], ships[i][1])) + Vector2(sin(_time * 0.5 + i * 2.1) * 3.0, sin(_time * 1.1 + i * 1.7) * 1.6)
		# The broadside pushes the hull back.
		at.x -= maxf(0.0, sin((_volley * 2.6 + i * 0.7) * PI)) * 3.0 if _volley < 3.5 else 0.0
		var row := int(ships[i][2])
		_far.draw_texture_rect(_blot, Rect2(at - Vector2(52, 9), Vector2(112, 26)), false, Color(0.02, 0.10, 0.14, 0.5))
		var k := 0.27
		_far.draw_texture_rect_region(_fleet, Rect2(at - Vector2(cell.x * 0.5, cell.y - float(Film.CUT["gemi"][1])) * k, cell * k), Rect2(Vector2(int(_time * 0.8 + i * 0.3) % 2, row) * cell, cell))

## The owner's colours on his towers and over his palace, as long as they stand.
func _draw_pennants(near: bool) -> void:
	var look := int(sim.town["look"])
	var high := float(GameData.akin["town"]["high"][look])
	if look >= 2:
		for h in sim.fence:
			if h.opened and h.up() and (h.pos.y > _mid_line) == near:
				var mark: Vector2 = Sancak.pole(_stage, h.pos - Vector2(0, high), 24.0, 1.8)
				Sancak.fly(_stage, mark + Vector2(0, 2), 20.0, 12.0, _time * 5.0, _stormers()["color"])
	if look < 2:
		return
	for h in sim.fence:
		if h.rule.has("shot") and h.up() and (h.pos.y > _mid_line) == near and _view.has_point(h.pos):
			var top: Vector2 = Sancak.pole(_stage, h.pos - Vector2(0, high + 6.0), 26.0, 1.8)
			Sancak.fly(_stage, top + Vector2(0, 2), 19.0, 11.0, _time * 5.0 + h.pos.x, _stormers()["color"] if h.taken else _colour["color"])

## The colours of those who storm the place.
func _stormers() -> Dictionary:
	return GameState.my_banner() if not sim.defend else GameState.banner_of(sim.town.get("foe", ""))

# --- Drawing: bars and cards ----------------------------------------------------------------

func _text(on: CanvasItem, at: Vector2, value: String, fs: int, color: Color, middle := false, font: Font = null) -> void:
	font = font if font else UI.bold_font()
	if middle:
		at.x -= font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0
	on.draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(0.05, 0.03, 0.02, 0.85 * color.a))
	on.draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

## A crescent, tips to the upper right.
static func hilal(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	var line := PackedVector2Array()
	for i in 21:
		line.append(at + Vector2.from_angle(lerpf(deg_to_rad(20), deg_to_rad(290), i / 20.0)) * r)
	var c := at + Vector2.from_angle(deg_to_rad(-25)) * r * 0.42
	var a := (line[20] - c).angle()
	var b := (line[0] - c).angle()
	var inner := (line[0] - c).length()
	for i in range(1, 20):
		line.append(c + Vector2.from_angle(lerpf(a, b - TAU if b > a else b, i / 20.0)) * inner)
	on.draw_colored_polygon(line, color)
	line.append(line[0])
	on.draw_polyline(line, Color(0.2, 0.1, 0.02, 0.75 * color.a), 1.6, true)

func _draw_top() -> void:
	if _flash > 0.0:
		_top.draw_rect(Rect2(0, 0, WIDE, size.y / (size.x / WIDE)), Color(1.0, 0.93, 0.78, 0.6 * _flash))
	var dark := Color(0.03, 0.06, 0.09, 0.92)
	var clear_ := Color(dark, 0.0)
	_top.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(WIDE, 0), Vector2(WIDE, 132), Vector2(0, 132)]), PackedColorArray([dark, dark, clear_, clear_]))
	# How much of the camp is down, with the three marks for the crescents.
	var bar := Rect2(16, 82, 568, 16)
	_top.draw_style_box(UI.box(Color(0.05, 0.08, 0.12, 0.9), Color("c9a24e"), 1, 8), bar)
	var w := (bar.size.x - 4.0) * clampf(_shown, 0.0, 1.0)
	if w > 3.0:
		_top.draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2(w, 12)), Color("c8402c") if sim.defend else Color("e08a2e"))
		_top.draw_rect(Rect2(bar.position + Vector2(2, 2), Vector2(w, 5)), Color(1, 1, 1, 0.28))
	if w > 3.0 and sim.broken - _shown > 0.004:
		_top.draw_texture_rect(_blot, Rect2(bar.position + Vector2(w - 26, -18), Vector2(52, 52)), false, Color(1.0, 0.85, 0.45, 0.9))
	# What the stores held is on its way to the ships.
	for c in _show.coins:
		var u: float = c["t"] / 1.0
		if u >= 0.0:
			var to := Vector2(210, 44)
			var from: Vector2 = c["from"]
			var at := from.lerp(to, u * u) + (to - from).normalized().orthogonal() * float(c["bow"]) * sin(u * PI)
			var r := 15.0 - 4.0 * u
			_top.draw_texture_rect(_coin, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, clampf((1.0 - u) * 6.0, 0.0, 1.0)))
	for p in GameData.akin["hilal_in" if sim.defend else "hilal"]:
		var x := bar.position.x + bar.size.x * float(p) / 100.0
		if p < 100:
			_top.draw_line(Vector2(x, 80), Vector2(x, 100), GOLD, 2.0)
	for i in 3:
		var on := _had > i
		var pop := maxf(0.0, 1.0 - _moons[i] / 0.5)
		hilal(_top, Vector2(40 + i * 46, 42), 18.0 * (1.0 + pop * pop * 1.2), GOLD if on else Color(1, 1, 1, 0.18))
	_text(_top, Vector2(158, 53), "%%%d" % floori(sim.broken * 100.0 + 0.001), 30, Color.WHITE)
	var left := ceili(sim.seconds_left())
	_text(_top, Vector2(340, 54), "%d:%02d" % [left / 60, left % 60], 36, Color("ff8a70") if left <= 20 and sim.begun and not sim.over and fmod(_time, 0.8) < 0.4 else Color.WHITE, true)
	if sim.defend and not sim.begun:
		# Over the dark of the night, and never half off the screen.
		for c in sim.camps():
			var at: Vector2 = (_world.position + (c[0] as Vector2) * _world.scale) / (size.x / WIDE) - Vector2(0, 58.0 + 4.0 * sin(_time * 4.0))
			if at.y > 90.0 and at.y < size.y / (size.x / WIDE) - LOW:
				_top.draw_colored_polygon(PackedVector2Array([at + Vector2(-13, 8), at + Vector2(13, 8), at + Vector2(0, 26)]), Color("d8432f"))
				_text(_top, Vector2(clampf(at.x, 76.0, WIDE - 76.0), at.y), "%d düşman" % c[1], 23, Color("ffc2b0"), true)
	if _patience < LAST_CALL and not sim.begun and not sim.over:
		var call_ := "%d saniye sonra %s" % [ceili(_patience), "savaş başlar" if sim.defend or not sim.camp.is_empty() else "Serasker sensiz başlar"]
		_text(_top, Vector2(WIDE / 2, 214), call_, 26, Color("ff8a70") if fmod(_time, 1.0) < 0.6 else Color.WHITE, true)
	if sim.defend:
		_text(_top, Vector2(24, 128), "Yıkılan", 18, PALE)
		_text(_top, Vector2(444, 128), "Düşman %d" % _foes(), 20, Color("9cc4ee"))
	if _word_t < 2.2 and _word != "":
		var grow := 1.0 + maxf(0.0, 1.0 - _word_t / 0.22) * 0.5
		_text(_top, Vector2(WIDE / 2, 182 if sim.defend or not sim.begun else 156), _word, int(38 * grow), Color(GOLD, clampf((2.2 - _word_t) * 2.0, 0.0, 1.0)), true, UI.title_font())

## How many of those who came still stand.
func _foes() -> int:
	var n := 0
	for w in sim._waves:
		n += int(w[2])
	for m in sim.men:
		if m.side != sim.mine and m.out < 0.0:
			n += m.men
	return n

func _draw_command(on: Control, id: String) -> void:
	var ready_: bool = not _spells.is_empty() and not _spells[id][0].disabled
	var tone := Color(1, 1, 1, 1.0 if ready_ else 0.45)
	if armed == id:
		on.draw_style_box(UI.box(Color(1.0, 0.8, 0.3, 0.25), GOLD, 3, 12), Rect2(Vector2.ZERO, on.size))
	on.draw_texture_rect(_faces["!" + id], Rect2(6, 13, 34, 34), false, tone)
	var words: Array = String(GameData.akin["commands"][id]["name"]).split(" ")
	for i in words.size():
		_text(on, Vector2(44, 36 if words.size() == 1 else 27 + i * 19), words[i], 16, Color(PALE, tone.a))
	_text(on, Vector2(on.size.x - 14.0, 19), "×%d" % int(sim.uses[id]), 16, Color(GOLD, tone.a), true)

## A card of the camp: the pavilion, a breastwork, a battery.
func _draw_tool(b: Button, key: String) -> void:
	var chosen := picked == key and armed == ""
	var r := Rect2(1, 1 if chosen else 9, b.size.x - 2.0, 119)
	b.draw_style_box(UI.box(Color("5e3a2b") if chosen else Color("42291f"), GOLD if chosen else Color("8a6a40"), 3 if chosen else 2, 12), r)
	var pic: String = {"!ordugah": "ordu_ota_" + Camp.mine(), "!metris": "ordu_metris_1", "!tabya": "ordu_tabya_1"}[key]
	var p: Array = GameData.akin["sprites"][pic]
	var k := minf((r.size.x - 6.0) / float(p[0]), 66.0 / float(p[1]))
	b.draw_texture_rect(_pictures[pic], Rect2(r.position + Vector2(r.size.x / 2.0, 40) - Vector2(p[0], p[1]) * k / 2.0, Vector2(p[0], p[1]) * k), false)
	if key != "!ordugah":
		_text(b, r.position + Vector2(r.size.x / 2, 90), "×%d" % _tools_left(key), 22, Color.WHITE, true)
	_text(b, r.position + Vector2(r.size.x / 2, 110 if key != "!ordugah" else 100), {"!ordugah": "Otağ", "!metris": "Metris", "!tabya": "Tabya"}[key], 15 if key != "!ordugah" else 19, PALE, true)

func _draw_card(b: Button, id: String) -> void:
	var left := int(sim.hand[id])
	var chosen := picked == id and armed == ""
	var r := Rect2(1, 1 if chosen else 9, b.size.x - 2.0, 119)
	b.draw_style_box(UI.box(Color("2b4a5e") if chosen else Color("1a3346"), GOLD if chosen else Color("6d6448"), 3 if chosen else 2, 12), r)
	var fade := 1.0 if left > 0 else 0.3
	b.draw_texture_rect(_faces[id], Rect2(r.position + Vector2(r.size.x / 2 - 34, 6), Vector2(68, 68)), false, Color(1, 1, 1, fade))
	var all := int(sim.own()[id])
	var men := all
	for m in sim.men:
		if m.side == sim.mine and m.unit == id and not m.folk:
			men -= m.men
	_text(b, r.position + Vector2(r.size.x / 2, 90), str(men), 22, Color(1, 1, 1, fade), true)
	var font := UI.bold_font()
	var word := GameData.unit_name(id)
	var fs := 15
	while fs > 10 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 5.0:
		fs -= 1
	_text(b, r.position + Vector2(r.size.x / 2, 110), word, fs, Color(PALE, fade), true)

# --- Drawing: the field -------------------------------------------------------------------------

func _draw_stage() -> void:
	_draw_ground()
	_draw_things(1 if _town else -1)

## On which side of the wall a man is drawn: those up on it stand before its far half and over its near one.
func _side_of_man(m: Object) -> int:
	if m.top or m.seat != null or m.stair >= 0 and m.climb >= 0.0:
		return 1 if m.pos.y < _mid_line else 2
	return _side_of(m.pos)

## The part of the field the finger has brought into the picture, with a border as wide as a building.
var _view := Rect2()

## What stands in the picture and in which order. Whatever lies outside the screen is left out.
func _gather() -> void:
	_view = _in_sight().grow(150.0)
	_view.size.y += 60.0
	_show.view = _view
	_air.view = _view
	_seen.clear()
	_order = [PackedInt64Array(), PackedInt64Array(), PackedInt64Array()]
	_under = [[], [], []]
	for h in sim.houses:
		if not _view.has_point(h.pos):
			continue
		var side := _side_of_house(h)
		if h.up() or _show.gone(h) < 1.0:
			if not h.up():
				_under[side].append([_draw_ruin.bind(_show.gone(h)), h])
			_stand(side, h.pos.y, h)
		else:
			_under[side].append([_draw_ruin.bind(1.0), h])
	for h in sim.fence:
		if h.ladder > 0.0 and h.up() and _view.has_point(h.pos):
			_under[_side_of(h.pos - h.inward * 24.0) if _town else 0].append([_draw_ladder, h])
	for w in sim._waves:
		if _view.has_point(w[3]):
			_stand(_side_of(w[3]) if _town else 0, w[3].y, w)
	if not sim.flag.is_empty() and sim.shown < float(sim.flag["until"]):
		_stand(_side_of(sim.flag["at"]) if _town else 0, sim.flag["at"].y, sim.flag)
	for s in _show.folk:
		if _view.has_point(s.pos):
			_stand(1 if _town else 0, s.pos.y, s)
	for t in _camp.things:
		if _view.has_point(t.pos):
			if not _sides.has(t):
				_sides[t] = _side_of(t.pos) if _town else 0
			_stand(_sides[t], t.pos.y, t)
	for m in sim.men:
		if not _view.has_point(m.pos) and not _marches.has(m) and not sim.routed:
			continue
		var side := _side_of_man(m) if _town else 0
		if m.out >= 0.0:
			if sim.shown - m.out + maxf(0.0, _over_t) < 9.0:
				_under[side].append([_draw_man, m])
		elif not m.seat:
			_stand(side, m.pos.y, m)
			if m.climb < 0.0:
				_under[side].append([_draw_shade, m])
		elif _town and int(sim.town["look"]) >= 2:
			# Those who keep the towers are seen on them.
			_stand(side, m.pos.y, m)
	for o in _order:
		o.sort()

func _stand(side: int, y: float, what: Variant) -> void:
	_order[side].append(int(y * 10.0) * 10000 + _seen.size())
	_seen.append(what)

func _side_of_house(h: Object) -> int:
	if not _town or h.rule.has("fence"):
		return 1 if _town else 0
	if not _sides.has(h):
		_sides[h] = _side_of(h.pos)
	return _sides[h]

func _draw_shade(m: Object) -> void:
	var r := Vector2(15, 6) if not m.unit in Film.GUNS else Vector2(40, 12)
	_stage.draw_texture_rect(_blot, Rect2(_at(m) - Vector2(0, sim.rise(m)) + (Vector2(5, -1) - r) * _part_of, r * 2.0 * _part_of), false, Color(0.05, 0.04, 0.02, 0.6))

## Everything that stands, from the back to the front; at a town only one side of its wall (which).
func _draw_things(which: int) -> void:
	if _order.is_empty():
		_gather()
	var side := maxi(0, which)
	if _town and which > 0:
		_draw_pennants(which == 2)
	for u in _under[side]:
		u[0].call(u[1])
	for key in _order[side]:
		var o: Variant = _seen[posmod(key, 10000)]
		if o is Array:
			_draw_waiting(o)
		elif o is Dictionary:
			_draw_flag()
		elif o is Akin.Man:
			_draw_man(o)
		elif o is Akin.House:
			_draw_house(o)
		elif o is Camp.Thing:
			_camp.draw(_stage, o)
		else:
			_show.draw_soul(_stage, o)
	if sim.chief_down and which != 0 and which != 2:
		_draw_colours()

## What is seen over everything: how much is left of whom, shots, smoke.
func _draw_sky() -> void:
	_show.draw_sky(_stage)
	for h in sim.houses:
		if h.hp < h.full and h.up() and h.kind != "ates" and _view.has_point(h.pos) and (h.worth_a_bar() or sim.shown - h.hurt < 2.0):
			var high: float = {"kule": 156.0, "otag": 116.0, "ambar": 80.0, "cadir": 56.0, "divan": 150.0, "karakol": 68.0 if int(sim.town.get("look", 0)) >= 2 else 60.0, "tabya": 48.0}.get(h.kind, 44.0 if not _town or h.rule.has("fence") else 74.0)
			_bar(h.pos + Vector2(0, -high), 52.0 if not h.rule.has("fence") else 34.0, h.hp / h.full, Color("e4715a") if not _town or not sim.kept(h) else Color("a9b6c8"))
			if _town and sim.kept(h):
				_shield(h.pos + Vector2(-33, -high + 2.0))
	for m in sim.men:
		if m.out < 0.0 and m.hp < m.full * 0.6 and not m.seat and _view.has_point(m.pos):
			_bar(_at(m) + Vector2(0, -54.0 * _part_of - 3.0 - sim.rise(m)), 18.0 * sqrt(_part_of), m.hp / m.full, Color("58d68a") if m.side == sim.mine else Color("e4715a"))
	for s in sim.shots:
		if float(s["t"]) + _part * Akin.STEP >= 0.0:
			_draw_shot(s)
	_air.draw(_stage)

## A building that a guard post or a battery still covers takes only half the harm.
func _shield(at: Vector2) -> void:
	var line := PackedVector2Array([Vector2(-6, -7), Vector2(0, -9), Vector2(6, -7), Vector2(5.4, 1), Vector2(0, 8), Vector2(-5.4, 1)])
	for i in line.size():
		line[i] += at
	_stage.draw_colored_polygon(line, Color("5d7596"))
	line.append(line[0])
	_stage.draw_polyline(line, Color("f2e2b4"), 1.6, true)

func _draw_ground() -> void:
	# Where nobody can be set down: shown before the first man and after a wrong tap.
	var red := maxf(_wrong, 0.45 if not sim.begun and not _replaying else 0.0)
	if red > 0.0:
		var gap: float = Akin.rule("drop_gap") if not _town else float(GameData.akin["town"]["drop_gap"])
		if picked == "!ordugah":
			gap = float(GameData.akin["camp"]["gap"][1 if _town else 0])
		var grown := Geometry2D.offset_polygon(sim.ring, gap * 0.8 if not sim.defend else 0.0, Geometry2D.JOIN_ROUND)
		if not grown.is_empty():
			var line: PackedVector2Array = grown[0]
			if not sim.defend:
				_stage.draw_colored_polygon(line, Color(0.85, 0.15, 0.08, 0.16 * red))
			line.append(line[0])
			_stage.draw_polyline(line, Color(1.0, 0.45, 0.3, 0.8 * red) if not sim.defend else Color(0.55, 0.9, 1.0, 0.7 * red), 3.0, true)
	for m in _marks:
		var r := Vector2(m["size"], m["size"] * 0.55)
		_stage.draw_texture_rect(_blot, Rect2((m["at"] as Vector2) - r * 1.5, r * 3.0), false, Color(0.13, 0.09, 0.06, 0.75 * clampf(14.0 - m["t"], 0.0, 1.0)))
	_show.draw_ground(_stage)
	for s in sim.spells:
		var r := Vector2(s["r"], float(s["r"]) / Akin.DEEP)
		_ring(s["at"], r, Color(0.45, 1.0, 0.55, 0.75 * clampf(float(s["life"]) - float(s["t"]), 0.0, 1.0)))
	if armed != "":
		var c: Dictionary = GameData.akin["commands"][armed]
		var beat := 0.5 + 0.5 * sin(_time * 6.0)
		_ring(Vector2(GameData.akin["centre"][0], GameData.akin["centre"][1]) if not _town else _on_field(Vector2(size.x / 2.0, size.y * 0.42)), Vector2(1.0, 1.0 / Akin.DEEP) * float(c.get("radius", 46)), Color(1, 0.85, 0.4, 0.35 + 0.35 * beat))

func _ring(at: Vector2, r: Vector2, color: Color) -> void:
	var line := PackedVector2Array()
	for i in 41:
		line.append(at + Vector2(cos(i * TAU / 40.0), sin(i * TAU / 40.0)) * r)
	_stage.draw_colored_polygon(line.slice(0, 40), Color(color, color.a * 0.22))
	_stage.draw_polyline(line, color, 3.0, true)

func _at(m: Object) -> Vector2:
	if sim.routed and m.side == 0 and m.out < 0.0:
		return m.pos + _runs(m) * maxf(0.0, _over_t - m.n % 5 * 0.12) * m.speed * 2.2
	if _marches.has(m) and m.out < 0.0:
		var way: Array = _marches[m]
		return (way[0] as Vector2).lerp(m.pos, clampf((_time - float(way[1])) / float(way[2]), 0.0, 1.0))
	return m.seen_from.lerp(m.seen, clampf(_part, 0.0, 1.0)) if m.out < 0.0 else m.seen

func _bar(at: Vector2, wide: float, share: float, color: Color) -> void:
	_stage.draw_rect(Rect2(at - Vector2(wide / 2 + 1, 1), Vector2(wide + 2, 7)), Color(0.05, 0.03, 0.02, 0.8))
	_stage.draw_rect(Rect2(at - Vector2(wide / 2, 0), Vector2(wide * clampf(share, 0.0, 1.0), 5)), color)

func _draw_house(h: Object) -> void:
	if h.kind in WORKS:
		_draw_work(h)
		return
	if _town:
		_draw_building(h)
		return
	var key: String = h.kind
	if key == "cit":
		key += "_%d" % h.way
	if not _pictures.has(key):
		return
	var p: Array = GameData.akin["sprites"][key]
	var at: Vector2 = h.pos
	if not h.up():
		_show.draw_sinking(_stage, _pictures[key], Rect2(at - Vector2(p[2], p[3]), Vector2(p[0], p[1])), h)
		return
	var since: float = sim.shown - h.hurt
	if h.up() and since < 0.25 and not sim.over:
		at.x += sin(_time * 70.0) * 2.2 * (1.0 - since / 0.25)
	_stage.draw_texture_rect(_pictures[key], Rect2(at - Vector2(p[2], p[3]), Vector2(p[0], p[1])), false, Color(1.25, 1.1, 1.0) if h.up() and since < 0.12 and not sim.over else Color.WHITE)

## What is left of a house; much: how far the house itself has gone down over it.
func _draw_ruin(h: Object, much: float) -> void:
	if not _town:
		var fallen: String = h.kind + ("_%d" % h.way if h.kind == "cit" else "") + "_y"
		if _pictures.has(fallen):
			var p: Array = GameData.akin["sprites"][fallen]
			_stage.draw_texture_rect(_pictures[fallen], Rect2(h.pos - Vector2(p[2], p[3]), Vector2(p[0], p[1])), false, Color(1, 1, 1, much))
		return
	if h.rule.has("fence"):
		if int(sim.town["look"]) > 0:
			var key := "moloz_%d" % (h.n % 3)
			var p: Array = GameData.akin["sprites"][key]
			for x in ([-34.0, 34.0] if h.kind == "surkapi" else [0.0]):
				_stage.draw_texture_rect(_pictures[key], Rect2(h.pos + Vector2(x, 4) - Vector2(p[2], p[3]), Vector2(p[0], p[1])), false, Color(1, 1, 1, much))
		else:
			_stage.draw_texture_rect(_blot, Rect2(h.pos - Vector2(44, 26), Vector2(88, 52)), false, Color(0.55, 0.44, 0.30, 0.95 * much))
		return
	var key: String = {"divan": "yikik_divan", "liman": "yikik_liman", "karakol": "savun_karakol_y", "tabya": "savun_tabya_y"}.get(h.kind, "yikik_%d" % (h.n % 2))
	var p: Array = GameData.akin["sprites"][key]
	_stage.draw_texture_rect(_pictures[key], Rect2(h.pos - Vector2(p[2], p[3]), Vector2(p[0], p[1])), false, Color(1, 1, 1, much))

func _draw_building(h: Object) -> void:
	var gate: bool = h.kind == "surkapi" and h.pos.y < _far_line
	var plot: String = h.plot
	if gate:
		plot = "slot_08"
	if not _arts.has(plot):
		return
	var at: Vector2 = h.pos if not gate else sim.from_town(GameData.plot(plot)["pos"])
	var since: float = sim.shown - h.hurt
	var hit: bool = since < 0.25 and not sim.over
	if hit:
		at.x += sin(_time * 70.0) * 2.2 * (1.0 - since / 0.25)
	var r: Rect2 = _arts[plot][1]
	if not h.up():
		_show.draw_sinking(_stage, _arts[plot][0], Rect2(at + r.position, r.size), h)
		return
	# Black with smoke before it falls.
	var worn := 1.0 - 0.35 * clampf(1.0 - h.hp / h.full * 1.6, 0.0, 1.0)
	_stage.draw_texture_rect(_arts[plot][0], Rect2(at + r.position, r.size), false, Color(1.2, 1.1, 1.0) if hit and since < 0.12 else Color(worn, worn, worn))

## Leant against the wall from outside; it comes up as the men push it.
func _draw_ladder(h: Object) -> void:
	var walk: Array = GameData.akin["town"]["walk"][int(sim.town["look"])]
	var broad := float(walk[1]) > 0.0
	# Where the wall is broad its outer face stands farther out than the line it is built on.
	var face: Vector2 = sim._outs[h.n] * (float(walk[2]) + float(walk[1]) + 6.0) if broad else Vector2.ZERO
	var high := (float(walk[0]) if broad else float(GameData.akin["town"]["high"][int(sim.town["look"])])) + 9.0
	var along: Vector2 = (h.ends[1] - h.ends[0]).normalized()
	var foot: Vector2 = h.pos + along * h.side - h.inward * (17.0 if not broad else 9.0) + face
	var top: Vector2 = h.pos + along * h.side + face + Vector2(0, -high)
	var up := smoothstep(0.0, 1.0, h.ladder)
	top = foot + (top - foot).rotated((1.0 - up) * 1.25 * (1.0 if foot.x > top.x else -1.0)) * (0.7 + 0.3 * up)
	var side: Vector2 = along * 3.4
	for i in 7:
		var at := foot.lerp(top, (i + 0.6) / 7.4)
		_stage.draw_line(at - side, at + side, Color("8a6440"), 1.5, true)
	for s: float in [-1.0, 1.0]:
		_stage.draw_line(foot + side * s, top + side * s, Color("4d3522"), 2.2, true)

## One of the enemy's men who waits before the walls for the horn.
func _draw_waiting(w: Array) -> void:
	var heavy: bool = w[1] in Film.GUNS
	var cut: Array = Film.CUT["agir" if heavy else "er"]
	var cell: Vector2 = cut[0]
	var row: int = Film.GUNS.find(w[1]) if heavy else Film.ROWS.find(w[1])
	if row < 0:
		return
	var at: Vector2 = w[3]
	var r := Vector2(15, 6) if not heavy else Vector2(40, 12)
	_stage.draw_texture_rect(_blot, Rect2(at + (Vector2(5, -1) - r) * _part_of, r * 2.0 * _part_of), false, Color(0.05, 0.04, 0.02, 0.6))
	var k := _man * float(cut[2]) / 0.66
	var shout := not heavy and fmod(_time * 0.35 + at.x * 0.013, 1.0) < 0.16
	if heavy and _sheets.has(["yon", 0]):
		var to: Vector2 = sim.from_town(HEART) - at
		_piece(at, w[1], 0, Vector2(to.x, to.y / FLAT).angle(), 9.0, k)
		return
	_stage.draw_set_transform(at, 0.0, Vector2(k * (1.0 if at.x < sim.field.x / 2.0 else -1.0), k))
	_stage.draw_texture_rect_region(_sheets[["agir" if heavy else "er", 0]], Rect2(Vector2(-cell.x / 2, float(cut[1]) - cell.y), cell), Rect2(Vector2(0 if heavy else (Film.CHEER if shout else Film.STAND), row) * cell, cell))
	_stage.draw_set_transform(Vector2.ZERO)

## The player's sancak where he has planted it.
func _draw_flag() -> void:
	var k := 0.72 if _town else 1.15
	var mine: Dictionary = GameState.my_banner()
	var at: Vector2 = sim.flag["at"]
	var left := clampf((float(sim.flag["until"]) - sim.shown) / float(GameData.akin["commands"]["sancak"]["seconds"]), 0.0, 1.0)
	_stage.draw_texture_rect(_blot, Rect2(at - Vector2(16, 6) * k, Vector2(38, 13) * k), false, Color(0.05, 0.04, 0.02, 0.6))
	var line := PackedVector2Array()
	for i in 33:
		var a := -PI / 2.0 + TAU * left * i / 32.0
		line.append(at + Vector2(cos(a), sin(a) / Akin.DEEP) * 34.0 * k)
	if left > 0.02:
		_stage.draw_polyline(line, Color(GOLD, 0.8), 3.0 * k, true)
	var top: Vector2 = Sancak.pole(_stage, at, 92.0 * k, 3.4 * k)
	Sancak.fly(_stage, top + Vector2(0, 4), 54.0 * k, 33.0 * k, _time * 5.0, mine["color"], Sancak.arma(mine.get("emblem", "hilal")))

## The way out of the picture for him who has had enough.
func _runs(m: Object) -> Vector2:
	var way: Vector2 = m.pos - sim.from_town(HEART)
	return (Vector2(way.x * 0.35, absf(way.y)) if way.y > absf(way.x) * 1.2 else way).normalized()

func _draw_man(m: Object) -> void:
	if m.unit in Film.GUNS and m.out < 0.0 and _sheets.has(["yon", m.side]) and not (sim.routed and m.side == 0):
		_draw_gun(m)
		return
	var heavy: bool = m.unit in Film.GUNS
	var kind := "agir" if heavy else "er"
	var cut: Array = Film.CUT[kind]
	var cell: Vector2 = cut[0]
	var since: float = sim.shown + _part * Akin.STEP - m.struck
	if since < 0.0:
		since = 9.0   # that blow is still to come
	var at := _at(m) - Vector2(0, sim.rise(m))
	if m.seat:
		at = m.post
	var beat: float = (m.n * 0.37)
	var fade := 1.0
	var column := 0
	var turn := 0.0
	if m.out >= 0.0:
		var fly: Array = _show.thrown(m)
		at += fly[0]
		turn = fly[1]
		var age: float = sim.shown - m.out + maxf(0.0, _over_t)
		fade = clampf(9.0 - age, 0.0, 1.0)
		if fade <= 0.0:
			return
		column = 2 if heavy else (Film.STRUCK if age < 0.2 else Film.DOWN)
	elif sim.routed and m.side == 0:
		fade = clampf(3.6 - _over_t, 0.0, 1.0)
		if fade <= 0.0:
			return
		m.face = 1.0 if _runs(m).x > 0.0 else -1.0
		column = 0 if heavy else Film.WALK + int(_time * 11.0 + beat * 9.0) % Film.STEPS
	elif heavy:
		column = 1 if since < 0.3 else (3 if since < 2.4 else 0)
		if since < 1.0 and m.unit != "mancinik":
			at.x -= m.face * 11.0 * _part_of * (1.0 - since) * minf(1.0, since * 14.0)
	elif sim.over and (sim.hilals() > 0) == (m.side == sim.mine):
		column = Film.CHEER if fmod(_time * 1.4 + beat, 1.0) < 0.62 else Film.STAND
		at.y -= absf(sin(_time * 7.0 + beat * 6.0)) * 6.0 * _part_of
	elif m.moving or _marches.has(m):
		# As fast as the ground goes by under him: a horse takes longer strides.
		column = Film.WALK + int(_time * m.speed / ((76.0 if m.unit in ["sipahi", "deli"] else 50.0) * _stride) * Film.STEPS + beat * 9.0) % Film.STEPS
	elif since < float(m.rule["tempo"]) + 0.4:
		column = _striking(m, since)
	else:
		column = Film.STAND
	var row: int = Film.GUNS.find(m.unit) if heavy else Film.ROWS.find(m.unit if m.side == 0 or _town else BANDS.get(m.unit, m.unit))
	if row < 0:
		return
	var tone := Color.WHITE
	if m.side == sim.mine and sim.shown < sim.horn and m.out < 0.0:
		tone = Color(1.25, 1.12, 0.9)
	if sim.shown - m.hurt < 0.1 and not sim.over:
		tone = Color(1.4, 1.0, 0.9)
	tone.a = fade
	var k := _man * float(cut[2]) / 0.66
	var sheet: Texture2D = _sheets[[kind, m.side]]
	if m.side == sim.mine and not heavy and _turns_back(m) and Film.BACK.has(column):
		sheet = _sheets["back"]
		column = Film.BACK[column]
	var seen := cell.y
	if m.out < 0.0 and m.climb < 0.0 and not m.top and m.seat == null and sim.wades(m.pos):
		# In the moat: he is seen from the knees up, or from the belt when it is full.
		var deep := 6.0 if sim.moat == 2 else 4.0
		at.y += deep * 0.7
		seen = cell.y - float(cut[1]) - deep / k
		if sim.moat == 2:
			var beat_ := fmod(_time * 1.3 + beat, 1.0)
			_stage.draw_set_transform(at - Vector2(0, deep), 0.0, Vector2(1.0, 0.45))
			_stage.draw_arc(Vector2.ZERO, 4.0 + beat_ * 7.0, 0.0, TAU, 14, Color(0.86, 0.95, 0.92, 0.6 * (1.0 - beat_)), 1.6)
	_stage.draw_set_transform(at, turn, Vector2(k * m.face, k))
	_stage.draw_texture_rect_region(sheet, Rect2(Vector2(-cell.x / 2, float(cut[1]) - cell.y), Vector2(cell.x, seen)), Rect2(Vector2(column, row) * cell, Vector2(cell.x, seen)), tone)
	_stage.draw_set_transform(Vector2.ZERO)

# A gun is seen from the way it is laid: the ways of the sheet in degrees on the ground, 0 to the right, 90
# towards us; those to the left are the mirror pictures. 17 is the way of the sheet it stands in the film with.
const WAYS := [55.0, 90.0, -40.0, -88.0]
const FLAT := 0.63             # how much shorter the depth of the ground is seen
const YON := Vector2(256, 216)
const YON_FOOT := 60.0
var _lays := {}                # gun or battery -> [its way, when it was last seen]

## Which way it points: at what it aims at, else where it goes; it takes a moment to be turned.
func _laid(o: Object) -> float:
	var way := Vector2.ZERO
	var at: Vector2 = o.pos
	if o is Akin.House:
		if o.struck > -50.0:
			way = o.aim - at
	elif _marches.has(o):
		way = at - (_marches[o][0] as Vector2)
	elif o.target != null:
		way = o.target.pos - at
	elif o.moving:
		way = o.seen - o.seen_from
	var new := not _lays.has(o)
	if new:
		# Not a word yet: ours look at the town, theirs out of it.
		var heart: Vector2 = sim.from_town(HEART) if _town else sim.field * 0.4
		_lays[o] = [((heart - at) * (1.0 if o is Akin.Man and o.side == 0 else -1.0)).angle(), _time]
	var lay: Array = _lays[o]
	if way.length_squared() > 0.5:
		var to := Vector2(way.x, way.y / FLAT).angle()
		lay[0] = to if new else rotate_toward(lay[0], to, (_time - float(lay[1])) * 2.6)
	lay[1] = _time
	return lay[0]

## Where the mouth of the barrel is, seen from the foot of the piece; k: the size it is drawn in.
static func muzzle(turn: float, unit: String, k: float) -> Vector2:
	return Vector2(62.0 * cos(turn), 39.0 * sin(turn) - 45.0) * k * (1.32 if unit == "sahi" else 1.0)

func _gun_size() -> float:
	return _man * float(Film.CUT["agir"][2]) / 0.66

func _draw_gun(m: Object) -> void:
	var since: float = sim.shown + _part * Akin.STEP - m.struck
	if since < 0.0:
		since = 9.0
	var tone := Color.WHITE
	if m.side == sim.mine and sim.shown < sim.horn:
		tone = Color(1.25, 1.12, 0.9)
	if sim.shown - m.hurt < 0.1 and not sim.over:
		tone = Color(1.4, 1.0, 0.9)
	_piece(_at(m) - Vector2(0, sim.rise(m)), m.unit, m.side, _laid(m), since, _gun_size(), tone)

## A gun with its crew; since: how long ago it fired.
func _piece(at: Vector2, unit: String, side: int, turn: float, since: float, k: float, tone := Color.WHITE) -> void:
	var column := 1 if since < 0.3 else (2 if since < 2.4 else 0)
	if since < 1.0 and unit != "mancinik":
		at -= Vector2(cos(turn), sin(turn) * FLAT) * 24.0 * k * (1.0 - since) * minf(1.0, since * 14.0)
	var row := Film.GUNS.find(unit)
	var left := cos(turn) < 0.0
	var slope := rad_to_deg(atan2(sin(turn), absf(cos(turn))))
	var best := -1
	var least := absf(slope - 17.0)
	for i in WAYS.size():
		if absf(slope - WAYS[i]) < least:
			least = absf(slope - WAYS[i])
			best = i
	_stage.draw_set_transform(at, 0.0, Vector2(-k if left else k, k))
	if best < 0:
		var cell: Vector2 = Film.CUT["agir"][0]
		_stage.draw_texture_rect_region(_sheets[["agir", side]], Rect2(Vector2(-cell.x / 2.0, float(Film.CUT["agir"][1]) - cell.y), cell), Rect2(Vector2([0, 1, 3][column], row) * cell, cell), tone)
	else:
		_stage.draw_texture_rect_region(_sheets[["yon", side]], Rect2(Vector2(-YON.x / 2.0, YON_FOOT - YON.y), YON), Rect2(Vector2(column, row * WAYS.size() + best) * YON, YON), tone)
	_stage.draw_set_transform(Vector2.ZERO)

## Where a shot leaves: the mouth of the gun that fired it, or the man's hands.
func _mouth(e: Dictionary) -> Vector2:
	if e.get("h") and e["h"].kind == "tabya":
		return e["h"].pos + muzzle(_laid(e["h"]), "topcu", _gun_size() * BATTERY)
	var m: Object = e.get("m")
	if m == null:
		return Vector2.INF
	if m.unit in ["topcu", "sahi"] and _sheets.has(["yon", m.side]):
		return m.pos - Vector2(0, sim.rise(m)) + muzzle(_laid(m), m.unit, _gun_size())
	return Vector2.INF

const BATTERY := 0.86          # the size of a gun in a street battery

## A guard post or a battery in the streets.
func _draw_work(h: Object) -> void:
	var gun: bool = h.kind == "tabya"
	var key: String = "savun_tabya" if gun else ("savun_karakol_1" if int(sim.town["look"]) < 2 else "savun_karakol_2")
	var p: Array = GameData.akin["sprites"][key]
	var at: Vector2 = h.pos
	var since: float = sim.shown - h.hurt
	var hit: bool = since < 0.25 and not sim.over
	if hit:
		at.x += sin(_time * 70.0) * 1.6 * (1.0 - since / 0.25)
	if not h.up():
		_show.draw_sinking(_stage, _pictures[key], Rect2(at - Vector2(p[2], p[3]), Vector2(p[0], p[1])), h)
		return
	var worn := 1.0 - 0.35 * clampf(1.0 - h.hp / h.full * 1.6, 0.0, 1.0)
	var tone := Color(1.2, 1.1, 1.0) if hit and since < 0.12 else Color(worn, worn, worn)
	_stage.draw_texture_rect(_pictures[key], Rect2(at - Vector2(p[2], p[3]), Vector2(p[0], p[1])), false, tone)
	if gun:
		var fired: float = sim.shown + _part * Akin.STEP - h.struck
		_piece(at + Vector2(0, 2), "topcu", 1, _laid(h), fired if fired >= 0.0 else 9.0, _gun_size() * BATTERY, tone)
		p = GameData.akin["sprites"]["savun_tabya_on"]
		_stage.draw_texture_rect(_pictures["savun_tabya_on"], Rect2(at - Vector2(p[2], p[3]), Vector2(p[0], p[1])), false, tone)
	else:
		# The owner's colours over the roof.
		var top: Vector2 = Sancak.pole(_stage, at + Vector2(-2, -float(p[3]) + 2.0), 17.0, 1.4)
		Sancak.fly(_stage, top + Vector2(0, 1), 14.0, 8.5, _time * 5.0 + h.n, _colour["color"])

## Who climbs the picture, or strikes at something above him, is seen from behind.
func _turns_back(m: Object) -> bool:
	if m.out >= 0.0:
		return false
	var way := Vector2.ZERO
	if m.moving:
		way = m.seen - m.seen_from
	elif _marches.has(m):
		way = m.pos - (_marches[m][0] as Vector2)
	elif m.target != null:
		way = m.target.pos - m.pos
	if way.length_squared() > 0.01:
		var up := way.y / way.length()
		if up < -0.42:
			_backs[m] = true
		elif up > -0.18:
			_backs.erase(m)
	return _backs.has(m)

## Aim, loose, load again; or cut and parry.
func _striking(m: Object, since: float) -> int:
	if m.reach < 60.0:
		return Film.FENCE[int(_time * 4.2 + m.n) % Film.FENCE.size()]
	if since < 0.3:
		return Film.STRIKE + 1
	var left: float = float(m.rule["tempo"]) - since
	if left < 0.5:
		return Film.STRIKE
	if m.unit in ["kemankes", "tufekci"]:
		return Film.LOAD if since < float(m.rule["tempo"]) * 0.55 else Film.LOAD_2
	return Film.STRIKE + 2

## The player's own sancak goes up where the chief's tent stood.
func _draw_colours() -> void:
	for h in sim.houses:
		if h.rule.has("chief"):
			var up := clampf(sim.shown - h.out + maxf(0.0, _over_t) - 1.4, 0.0, 1.0)
			if up <= 0.0:
				return   # first the dust has to settle
			var flag: Dictionary = GameState.my_banner() if not sim.defend else GameState.banner_of(sim.town.get("foe", ""))
			var top: Vector2 = Sancak.pole(_stage, h.pos + Vector2(0, 6), 120.0, 3.0)
			Sancak.fly(_stage, top + Vector2(0, 4 + 70.0 * (1.0 - up)), 60.0, 36.0, _time * 5.0, flag["color"], Sancak.arma(flag.get("emblem", "hilal")))

func _draw_shot(s: Dictionary) -> void:
	var t := clampf((float(s["t"]) + _part * Akin.STEP) / float(s["life"]), 0.0, 1.0)
	var from: Vector2 = s["from"]
	var to: Vector2 = s["to"]
	if s["kind"] == "fici":
		var p := Vector2(0, 6)
		_stage.draw_set_transform(to, 0.0, Vector2.ONE * maxf(0.55, _part_of))
		_stage.draw_texture_rect(_blot, Rect2(p + Vector2(-11, -5), Vector2(24, 12)), false, Color(0, 0, 0, 0.6))
		_stage.draw_rect(Rect2(p + Vector2(-7, -17), Vector2(14, 17)), Color("7a4524"))
		for y in [-14.0, -5.0]:
			_stage.draw_rect(Rect2(p + Vector2(-8, y), Vector2(16, 2.5)), Color("2e2a28"))
		_stage.draw_circle(p + Vector2(3, -21), 3.0 + 1.6 * sin(_time * 45.0), Color("ffd25a"), true, -1.0, true)
		_stage.draw_set_transform(Vector2.ZERO)
		return
	if s["kind"] != "yagmur":
		if not s.has("mouth"):
			s["mouth"] = _mouth(s)
		if s["mouth"] != Vector2.INF:
			from = s["mouth"]
		else:
			from.y -= 30.0 * _part_of if s.get("m") and not s["m"].seat else 0.0
		# Into the wall or the house itself, not before its feet.
		var goal: Variant = s.get("goal")
		to.y -= 14.0 * _part_of if not goal is Akin.House else minf(26.0, float(goal.rule["radius"]) * 0.8) if not goal.rule.has("fence") else 12.0
	var arc: float = {"ok": from.distance_to(to) * 0.2, "humbara": 90.0, "tas": 150.0, "gulle": 14.0, "yagmur": 150.0 if _town else 0.0}.get(s["kind"], 0.0)
	var spot := func(u: float) -> Vector2: return from.lerp(to, u) - Vector2(0, 4.0 * u * (1.0 - u) * arc)
	var at: Vector2 = spot.call(t)
	var thin := maxf(0.6, _part_of)
	var past: Vector2 = spot.call(maxf(0.0, t - 0.06))
	match s["kind"]:
		"ok":
			var way := ((at - past).normalized() if at != past else Vector2.RIGHT) * 16.0 * thin
			_stage.draw_line(at - way, at, Color("4a3220"), 1.8 * thin, true)
			_stage.draw_line(at - way, at - way * 0.72, Color("efe6d2"), 3.0 * thin, true)
		"kursun":
			_stage.draw_line(from.lerp(to, maxf(0.0, t - 0.3)), at, Color(1.0, 0.95, 0.75, 0.6), 1.6 * thin, true)
		"tas":
			_stage.draw_circle(at, 6.0 * thin, Color("b3a48c"), true, -1.0, true)
		_:
			_stage.draw_line(past, at, Color(0.2, 0.18, 0.17, 0.4), 8.0 if s["kind"] == "yagmur" else 6.0 * thin, true)
			_stage.draw_circle(at, 5.5 if s["kind"] == "yagmur" else 4.4 * thin, Color("23211f"), true, -1.0, true)
			if s["kind"] == "humbara":
				_stage.draw_circle(at + Vector2(2, -4), 2.0 + sin(_time * 40.0), Color("ffc25a"), true, -1.0, true)
