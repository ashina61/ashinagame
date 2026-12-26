extends Control
## Deniz cengi: the sea battle the player leads (core/deniz.gd). A tap picks one of his ships, the
## next one sends her: on open water she sails there, on an enemy she fires at him. The four
## commands help the whole fleet. One finger on open water pushes the sea about, two bring it nearer;
## left alone the picture follows the battle by itself. Draws what the simulation tells and changes
## nothing of it. The water, the islets and the town behind: deniz_yer.gd.

signal closed
signal waited_out

const UI := preload("res://scripts/ui/ui_theme.gd")
const Deniz := preload("res://scripts/core/deniz.gd")
const Battle := preload("res://scripts/core/battle.gd")
const Film := preload("res://scripts/ui/battle_film.gd")
const Akin := preload("res://scripts/ui/akin_page.gd")
const CityAir := preload("res://scripts/city_air.gd")
const Place := preload("res://scripts/ui/deniz_yer.gd")
const Bunting := preload("res://scripts/bunting.gd")
const Sancak := preload("res://scripts/sancak.gd")
const DayLight := preload("res://scripts/day_light.gd")
const WIDE := 600.0
const LOW := 226.0
const GOLD := Color("ffda8a")
const PALE := Color("fff4dc")
const OURS := Color("7fd08a")
const THEIRS := Color("e8705a")
## The pictures: tools/gorsel/sehir3d/savas.py WAYS; ways to the left are the mirror pictures.
const WAYS := [-90.0, -75.0, -60.0, -45.0, -30.0, -15.0, 0.0, 15.0, 30.0, 45.0, 60.0, 75.0, 90.0]
const CELL := Vector2(256, 224)
const FOOT := 76.6
## The main mast of each: how far before the middle it stands and how high, whole and as a wreck
## (tools/gorsel/sehir3d/savas.py, ship).
const MASTS := {"cektiri": [4.0, 66.0, 4.0, 61.0], "kadirga": [26.0, 84.0, -30.0, 66.0], "bastarda": [10.0, 102.0, 10.0, 94.0],
	"kalyon": [4.0, 108.0, 4.0, 99.0], "mavna": [26.0, 84.0, -26.0, 66.0], "levazim": [24.0, 78.0, -24.0, 61.0]}
const BIG := 1.0
const ROWS := ["cektiri", "kadirga", "bastarda", "kalyon", "mavna", "ates_kayigi", "levazim"]
## Half the length of the hull and the guns along it, in the field's units.
const HULL := {"cektiri": [46.0, 1], "kadirga": [62.0, 2], "bastarda": [72.0, 3], "mavna": [60.0, 5], "kalyon": [70.0, 7], "ates_kayigi": [35.0, 0], "levazim": [55.0, 0]}
## How near the picture can be brought, and how far the town above and the open sea below may show.
const NEAREST := 1.5
const ABOVE := 430.0
const BELOW := 220.0
const OPENING := 5.6
## Before a harbour the sea towers at both ends of its chain can be seen too.
const ASIDE := 130.0
const SHAPE_NAMES := {"saf": "Düz saf", "kama": "Kama", "hilal": "Hilal"}
const SHAPE_WORDS := {"saf": "Düz saf: her gemi önündekiyle karşılaşır.",
	"kama": "Kama: ortadaki gemi önden girer, düşman hattını ikiye böler.",
	"hilal": "Hilal: kanatlar öne çıkar, düşmanı iki yandan sarar."}

var sim: Deniz
var mission := ""
var practice := false
var report: Dictionary = {}
var settle := Callable()       # what comes of a battle that is no mission: (sim) -> report
var picked: Array = []         # the ships that hear the next order; none: all of them

var _world := Control.new()
var _place: Place
var _stage := Control.new()
var _glow := Control.new()        # smoke, fire and signs: the dark of the evening does not dim them
var _colours: Array = [{}, {}]
var _night := 0.0
var _touch := Control.new()
var _top := Control.new()
var _panel := Control.new()
var _hint: Label
var _finish: Button
var _start: Button
var _shapes: HBoxContainer
var _cards: Dictionary = {}    # ship -> Button
var _all: Button
var _spells: Dictionary = {}
var _faces: Dictionary = {}
var _air := preload("res://scripts/ui/war_air.gd").new()
var _blot: Texture2D = CityAir.blot()
var _sheets: Array = []
var _drawn: Dictionary = {}    # ship -> the way she is painted (index, mirrored)
var _wakes: Dictionary = {}    # ship -> places she came by
var _balls: Array = []
var _planks: Array = []
var _rings: Array = []
var _words: Array = []
var _time := 0.0
var _lag := 0.0
var _shake := 0.0
var _zoom := 0.55                  # units of 600 to the field's
var _eye := Vector2.ZERO           # the field's corner on the page, in units of 600
var _follow := true
var _touched := 99.0
var _fingers := {}
var _slid := false
var _opening := 0.0                # the picture goes from the town to the fleets
var _word := ""
var _word_t := 9.0
var _heard := {}
var _press := Vector2.INF
var _held: Object
var _drag := Vector2.INF
var _patience := INF
var _asked := false
var _raked := -9.0
var _taught := 0

static func art(_battle: RefCounted) -> PackedStringArray:
	return PackedStringArray([Film.DIR + "gemi_al_yon.webp", Film.DIR + "gemi_mavi_yon.webp"]) + Place.art(_battle)

func setup(battle: Deniz, mission_id := "", _orders := []) -> void:
	name = "DenizPage"
	sim = battle
	mission = mission_id
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	_air.most = 420
	_colours[sim.mine] = GameState.my_banner()
	_colours[1 - sim.mine] = GameState.banner_of(sim.foe_name) if sim.foe_name != "" else {"color": Color("2c5d9b"), "emblem": "hilal"}
	_night = DayLight.dusk()
	_sheets = [null, null]
	_sheets[sim.mine] = load(Film.DIR + "gemi_al_yon.webp")
	_sheets[1 - sim.mine] = load(Film.DIR + "gemi_mavi_yon.webp")
	var back := ColorRect.new()
	back.color = Color("1b5a6c")
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	back.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(back)
	# With a size of their own: an empty layer that the shaking pushes off the edge is not drawn at all.
	_world.size = sim.field
	_stage.size = _world.size
	_glow.size = _world.size
	_world.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_world)
	_place = Place.new()
	_place.setup(sim)
	_world.add_child(_place)
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stage.draw.connect(_draw_stage)
	_world.add_child(_stage)
	# The hour of the day lies on sea, town and ships alike.
	var hour := ColorRect.new()
	hour.color = DayLight.light_at(DayLight.hour())
	hour.position = Vector2(-Place.SPARE, -ABOVE * 2.0)
	hour.size = sim.field + Vector2(Place.SPARE * 2.0, ABOVE * 3.0 + BELOW)
	hour.mouse_filter = MOUSE_FILTER_IGNORE
	var shade := CanvasItemMaterial.new()
	shade.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	hour.material = shade
	hour.visible = hour.color != Color.WHITE
	_world.add_child(hour)
	_glow.mouse_filter = MOUSE_FILTER_IGNORE
	_glow.draw.connect(_draw_glow)
	_world.add_child(_glow)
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
	_open_view()
	_say("Gemine dokun, sonra duracağı yere dokun. Hazırsan savaşı başlat.")
	Audio.play("muster", -4.0)
	Audio.battle(true)
	tree_exiting.connect(func(): Audio.battle(false))

# --- The panel ------------------------------------------------------------------------------------

func _build_panel() -> void:
	add_child(_panel)
	_panel.mouse_filter = MOUSE_FILTER_STOP
	_panel.draw.connect(func(): _panel.draw_style_box(UI.box(Color("0f2233"), Color("c9a24e"), 2, 18), Rect2(-6, 0, WIDE + 12, _panel.size.y + 20)))
	_hint = UI.label("", 20, PALE, UI.bold_font())
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_hint.custom_minimum_size.x = WIDE - 40
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.mouse_filter = MOUSE_FILTER_IGNORE
	UI.outline(_hint, 8, Color(0.02, 0.05, 0.08, 0.9))
	_panel.add_child(_hint)
	_finish = UI.button("Çık", false)
	_finish.name = "Finish"
	_finish.add_theme_font_size_override("font_size", 20)
	_finish.pressed.connect(_on_finish)
	_top.add_child(_finish)
	var x := 11.0
	for id in Deniz.rules()["commands"]:
		var b := UI.button("", false)
		b.name = "Command_" + id
		b.position = Vector2(x, 14)
		b.size = Vector2(140, 60)
		x += 146.0
		b.pressed.connect(_on_command.bind(id))
		_panel.add_child(b)
		_faces["!" + id] = UI.icon(Deniz.rules()["commands"][id]["icon"])
		var on := Control.new()
		on.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		on.mouse_filter = MOUSE_FILTER_IGNORE
		on.draw.connect(_draw_command.bind(on, id))
		b.add_child(on)
		b.hide()
		_spells[id] = [b, on]
	_shapes = HBoxContainer.new()
	_shapes.name = "Shapes"
	_shapes.position = Vector2(12, 12)
	_shapes.size = Vector2(300, 62)
	_shapes.add_theme_constant_override("separation", 6)
	_panel.add_child(_shapes)
	for id in SHAPE_NAMES:
		var b := UI.button(SHAPE_NAMES[id], false)
		b.name = "Shape_" + id
		b.add_theme_font_size_override("font_size", 17)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 62
		b.pressed.connect(func():
			sim.line_up(id)
			_wakes.clear()
			_say(SHAPE_WORDS[id]))
		_shapes.add_child(b)
	_start = UI.button("Cenge başla!", true)
	_start.name = "Start"
	_start.position = Vector2(322, 12)
	_start.size = Vector2(266, 62)
	_start.pressed.connect(_on_start)
	_panel.add_child(_start)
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
	_faces["all"] = UI.icon("sancak")
	_all = _card(row, "All", func(): pick([]), null)
	for s in sim.fleet(sim.mine):
		_faces[s.unit] = load("res://scripts/ui/city_dialog.gd").unit_picture(s.unit)
		_cards[s] = _card(row, "Ship_%d" % s.n, func(): pick([s]), s)

func _card(row: Control, id: String, on_press: Callable, s: Object) -> Button:
	var b := Button.new()
	b.name = id
	b.focus_mode = FOCUS_NONE
	b.mouse_filter = MOUSE_FILTER_PASS
	b.custom_minimum_size = Vector2(90 if sim.fleet(sim.mine).size() <= 5 else 82, 130)
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.draw.connect(_draw_card.bind(b, s))
	b.pressed.connect(on_press)
	row.add_child(b)
	return b

func _refresh_panel() -> void:
	var before := not sim.begun and not sim.over
	_start.visible = before
	_shapes.visible = before
	for id in _spells:
		_spells[id][0].visible = not before
		_spells[id][0].disabled = sim.over or int(sim.uses[id]) <= 0
		_spells[id][1].queue_redraw()
	_all.queue_redraw()
	for s in _cards:
		_cards[s].queue_redraw()

func pick(who: Array) -> void:
	who = who.filter(func(s): return s.out < 0.0 and not s.fled)
	picked = who
	if who.is_empty():
		_say("Emir bütün filoya: denize ya da bir düşman gemisine dokun.")
	else:
		_say("%s: %s" % [GameData.unit_name(who[0].unit), who[0].rule["job"]])
		_rings.append({"at": who[0].pos, "t": 0.0, "to": 70.0, "color": GOLD})
	_refresh_panel()

func _say(text: String) -> void:
	_hint.text = text

func _shout(text: String) -> void:
	_word = text
	_word_t = 0.0

func _sound(id: String, loud: float, apart := 0.12) -> void:
	if _time - float(_heard.get(id, -9.0)) >= apart:
		_heard[id] = _time
		Audio.play(id, loud)

func _on_start() -> void:
	if sim.begun or sim.over:
		return
	if mission != "":
		GameState.begin_akin(mission)
	elif settle.is_valid():
		GameState.campaign.begin()
		GameState.patrol.begin()
	sim.start()
	_shout("Cenk başladı!")
	Audio.play("nara", -3.0)
	Audio.battle_heat(0.6)
	_finish.text = "Çekil"
	_say("Gemine, sonra vuracağı düşmana dokun. Yan dönen gemi en sert atar; baştan ya da kıçtan vurulan en çok hasar alır.")
	_refresh_panel()

func _on_command(id: String) -> void:
	if not sim.command(id):
		return
	var c: Dictionary = Deniz.rules()["commands"][id]
	_shout(c["name"] + "!")
	_say(c["about"])
	Audio.play("nara", -4.0)
	_hear()
	_refresh_panel()

func _on_finish() -> void:
	if sim.over or not sim.begun:
		_leave()
	elif _asked:
		sim.give_up()
		_ended()
	else:
		_asked = true
		_finish.text = "Evet, çekil"
		_say("Çekilirsen savaş kaybedilir; yüzen gemilerin döner.")
		get_tree().create_timer(3.0).timeout.connect(func():
			_asked = false
			if is_instance_valid(_finish) and not sim.over:
				_finish.text = "Çekil")

func _leave() -> void:
	closed.emit()
	queue_free()

## The phone's back key never gives a battle up: it asks, and pressed again it takes the question back.
func go_back() -> void:
	if _asked and sim.begun and not sim.over:
		_asked = false
		_finish.text = "Çekil"
		_say("Savaş sürüyor.")
		return
	_on_finish()

# --- The finger -------------------------------------------------------------------------------------

func _on_field(at: Vector2) -> Vector2:
	return (at - _world.position) / _world.scale

func _on_touch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.index == 0:
				_fingers.clear()
			_fingers[event.index] = event.position
			if _fingers.size() > 1:
				_let_go()
		else:
			_fingers.erase(event.index)
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		var before: Array = _fingers.values()
		_fingers[event.index] = event.position
		if before.size() == 2:
			var after: Array = _fingers.values()
			var mid: Vector2 = (after[0] + after[1]) / 2.0
			_take_over()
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
					_press = event.position
					_slid = false
					_held = sim.at(_on_field(event.position), sim.mine, _near()) if not sim.over else null
				elif not event.pressed:
					if _press != Vector2.INF:
						_tap(event.position)
					_let_go()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and _press != Vector2.INF and _fingers.size() < 2:
		if not _slid and event.position.distance_to(_press) > 16.0 * size.x / WIDE:
			_slid = true
		if _held:
			_drag = _on_field(event.position)
		elif _slid:
			_take_over()
			_look(_eye + event.relative / (size.x / WIDE), _zoom)

## As far as this from a ship a finger still means her.
func _near() -> float:
	return clampf(44.0 / _zoom, 60.0, 110.0)

func _let_go() -> void:
	_press = Vector2.INF
	_drag = Vector2.INF
	_held = null

func _tap(where: Vector2) -> void:
	if sim.over:
		return
	var at := _on_field(where)
	if _held and _slid:
		# Pulled from the ship to where she shall go.
		picked = [_held]
		_order(at)
	elif _held:
		pick([_held])
	elif not _slid:
		_order(at)

## One tap on the water or on an enemy, in the field's own units.
func _order(at: Vector2) -> void:
	picked = picked.filter(func(s): return s.out < 0.0 and not s.fled)
	var who := picked if not picked.is_empty() else sim.fleet(sim.mine)
	if not sim.begun and picked.is_empty():
		_say("Önce yerini değiştireceğin gemiye dokun.")
		return
	match sim.order(who, at):
		"":
			if not sim.begun:
				_say("Gemini kendi tarafındaki suya diz.")
				_sound("error", -8.0, 0.5)
		"place":
			_wakes.erase(who[0])
			_rings.append({"at": who[0].pos, "t": 0.0, "to": 60.0, "color": GOLD})
		"sail":
			_rings.append({"at": at, "t": 0.0, "to": 54.0, "color": OURS})
			_sound("click", -8.0, 0.1)
		"attack":
			_rings.append({"at": who[0].target.pos, "t": 0.0, "to": 84.0, "color": THEIRS})
			_say("Hedef: %s." % GameData.unit_name(who[0].target.unit))
			_sound("muster", -12.0, 0.4)
	_refresh_panel()

# --- Time --------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	_time += delta
	_word_t += delta
	_shake = maxf(0.0, _shake - delta * 2.4)
	_guide(delta)
	_watch_wait()
	if sim.begun and not sim.over:
		_lag += delta
		var steps := 0
		while _lag >= Deniz.STEP and steps < 3 and not sim.over:
			_lag -= Deniz.STEP
			steps += 1
			sim.step()
			_hear()
		if steps == 3:
			_lag = minf(_lag, Deniz.STEP)
		if steps > 0:
			_refresh_cards()
			_teach()
		if sim.over:
			_ended()
	_air.step(delta)
	for b in _balls:
		b["t"] += delta
		if b["t"] >= b["life"]:
			_splash(b)
	_balls = _balls.filter(func(b): return b["t"] < b["life"])
	for list in [_planks, _rings, _words]:
		for p in list:
			p["t"] += delta
	_planks = _planks.filter(func(p): return p["t"] < 12.0).slice(-70)
	_rings = _rings.filter(func(p): return p["t"] < 0.7)
	_words = _words.filter(func(p): return p["t"] < 1.5)
	for s in sim.ships:
		_little_things(s, delta)
	_world.position = _home + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 9.0 * _shake * _shake
	_stage.queue_redraw()
	_glow.queue_redraw()
	_top.queue_redraw()

func _refresh_cards() -> void:
	for id in _spells:
		_spells[id][1].queue_redraw()
	if sim.ticks % 3 == 0:
		for s in _cards:
			_cards[s].queue_redraw()

## A few words at the right moment for who leads his first battle.
func _teach() -> void:
	var at := sim.ticks * Deniz.STEP
	if not practice:
		# Guns that wait too long lose the day: said once, while there is still time.
		if _taught == 0 and at > 11.0:
			_taught = 9
			if ["borda", "rampa"].all(func(id): return int(sim.uses.get(id, 0)) > 0):
				_say("Yaklaşıyorlar! Borda ya da Rampa emrini şimdi ver; beklersen ilk darbeyi onlar vurur.")
		return
	if _taught == 0 and at > 7.0:
		_taught = 1
		_say("Ateş kayığını düşman gemilerinin en sık olduğu yere sür: çarpınca hepsi tutuşur.")
	elif _taught == 1 and at > 15.0:
		_taught = 2
		_say("Şimdi Borda ateşi: bütün toplar bir anda patlar. Kalabalığa yanaşınca Rampa emri ver.")
	elif _taught == 2 and at > 26.0:
		_taught = 3
		_say("Yaralı düşmana birkaç gemi birden yüklen: önce o batar.")

func _watch_wait() -> void:
	if mission == "" or not report.is_empty() or sim.over:
		return
	_patience = GameState.akin_left(mission) if not sim.begun else INF
	if _patience < 3.0 and GameState.akin_waits(mission):
		_on_start()
		_say("Bekleme doldu, cenk başladı. Komut sende!")
		_patience = INF
		return
	if not GameState.akin_waits(mission):
		mission = ""
		waited_out.emit()
		_leave()

func _little_things(s: Object, delta: float) -> void:
	if s.out >= 0.0:
		return
	var share: float = s.hp / s.full
	if share < 0.55 or s.burning > 0.0:
		_air.burn(_seen(s) + Vector2(randf_range(-24, 24), randf_range(-26, -10)), delta, 9.0 if s.burning > 0.0 else (0.6 - share) * 14.0)
	if s.rule.has("splash") and sim.begun and randf() < delta * 14.0:
		_air.puff(_seen(s) + Vector2(randf_range(-16, 16), -10), Vector2(0, -34), 12, 4, Color(1.0, randf_range(0.45, 0.8), 0.15, 0.9), 0.5)
	if sim.on("duman", s.side) and randf() < delta * 9.0:
		_air.puff(_seen(s) + Vector2(randf_range(-50, 50), randf_range(-8, 8)), sim.wind * 14.0 + Vector2(0, -6), 24, 74, Color(0.9, 0.9, 0.88, 0.6), 2.4)
	if s.moving:
		var trail: Array = _wakes.get_or_add(s, [])
		var stern: Vector2 = _seen(s) - Vector2(cos(s.way), sin(s.way) / Deniz.DEEP) * s.hull.x * 0.72
		if trail.is_empty() or (trail[-1][0] as Vector2).distance_to(stern) > 12.0:
			trail.append([stern, _time])
			if trail.size() > 22:
				trail.pop_front()

## Where a ship is seen between two steps.
func _seen(s: Object) -> Vector2:
	var u := clampf(_lag / Deniz.STEP, 0.0, 1.0) if sim.begun and not sim.over else 1.0
	return (s.from as Vector2).lerp(s.pos, u)

## What happened in the last step, in smoke, sound and words.
func _hear() -> void:
	for e in sim.events:
		match e["k"]:
			"command":
				if e["side"] != sim.mine:
					_shout("Düşman borda ateşi açıyor!")
			"fire":
				_broadside(e["s"], e["to"], e["shot"])
			"fort":
				_fort_fires(e["at"], e["to"], e["shot"])
			"flag":
				_shout("Düşman amiral gemisi battı!" if e["side"] != sim.mine else "Amiral gemimiz battı!")
				_shake = 1.0
			"blow":
				var at: Vector2 = (e["s"].pos + e["to"].pos) / 2.0
				_sound("kilic", -13.0, 0.25)
				if randf() < 0.5:
					_sound("oklar", -16.0, 0.4)
				for i in 3:
					_balls.append({"kind": "arrow", "from": e["s"].pos + Vector2(randf_range(-26, 26), -24), "to": e["to"].pos + Vector2(randf_range(-26, 26), randf_range(-20, 0)), "t": -randf() * 0.3, "life": 0.42, "arc": 34.0})
				_air.puff(at + Vector2(randf_range(-12, 12), -20), Vector2.ZERO, 8, 3, Color(1.0, 0.95, 0.75, 0.9), 0.14)
			"ram":
				_shake = maxf(_shake, 0.5)
				_sound("yikim", -10.0, 0.3)
				_wood(e["at"], 5)
				for i in 6:
					_air.puff((e["at"] as Vector2) + Vector2(randf_range(-14, 14), 0), Vector2(randf_range(-30, 30), randf_range(-80, -30)), 8, 18, Color(0.92, 0.97, 1.0, 0.8), 0.7)
			"hit":
				if e["rake"] and e["s"] and e["s"].side == sim.mine and _time - _raked > 2.5:
					_raked = _time
					_say_there(e["to"].pos - Vector2(0, 60), "Boydan vurdu!", GOLD)
			"mend":
				for i in 3:
					_air.puff((e["at"] as Vector2) + Vector2(randf_range(-26, 26), -14), Vector2(0, -26), 5, 2, Color(0.6, 1.0, 0.65, 0.9), 0.8)
			"sink":
				_sink(e["s"])
			"blast":
				_air.burst((e["at"] as Vector2) - Vector2(0, 14), 2.4)
				_rings.append({"at": e["at"], "t": 0.0, "to": 130.0, "color": Color(1.0, 0.7, 0.3)})
				_wood(e["at"], 9)
				_shake = 1.0
				Audio.play("top", -2.0)
			"prize":
				_shout("%s ele geçirildi!" % GameData.unit_name(e["unit"]))
				_sound("nara", -5.0)
			"rout":
				_shout("Düşman kaçıyor!" if e["side"] != sim.mine else "Donanma bozuldu!")
				Audio.battle_heat(0.3)

func _sink(s: Object) -> void:
	if picked.has(s):
		picked.erase(s)
		_refresh_panel()
	if s.rule.has("splash"):
		return
	_air.burst(s.pos - Vector2(0, 24), 1.4)
	_air.puff(s.pos - Vector2(0, 40), Vector2(0, -24), 22, 92, Color(0.15, 0.13, 0.12, 0.8), 2.8)
	_wood(s.pos, 8)
	_shake = maxf(_shake, 0.55)
	_sound("yikim", -7.0, 0.2)
	_say_there(s.pos - Vector2(0, 46), "Battı!", GOLD if s.side != sim.mine else THEIRS)

func _wood(at: Vector2, n: int) -> void:
	for i in n:
		_planks.append({"at": at + Vector2(randf_range(-52, 52), randf_range(-10, 18)), "way": randf() * PI, "t": 0.0})

## Gun after gun along the side that looks at the enemy.
func _broadside(s: Object, to: Object, shot: Dictionary) -> void:
	var hull: Array = HULL.get(s.unit, [50.0, 3])
	var guns := maxi(1, int(hull[1]))
	var along := Vector2(cos(s.way), sin(s.way) / Deniz.DEEP) * float(hull[0]) * 0.7
	var out: Vector2 = (to.pos - s.pos).normalized()
	for i in guns:
		var u := (i + 0.5) / guns * 2.0 - 1.0
		var from: Vector2 = s.pos + (along * u if not s.rule.get("bow", false) else along * 1.3 + out.orthogonal() * u * 9.0) + Vector2(0, -16) + out * 14.0
		var late := i * 0.07
		_air.flash(from, 0.5, out, late)
		var off := Vector2(randf_range(-40, 40), randf_range(-14, 20)) * (2.0 if shot["miss"] else 1.0)
		_balls.append({"kind": "ball", "from": from, "to": to.pos + off, "t": -late, "life": maxf(0.2, float(shot["life"])), "arc": 22.0, "wet": shot["miss"] or absf(off.x) > 30.0})
	_shake = maxf(_shake, 0.06 * guns)
	_sound("top", -15.0 + guns, 0.09)

## A gun of the sea wall.
func _fort_fires(at: Vector2, to: Object, shot: Dictionary) -> void:
	var from := at - Vector2(0, 34)
	var out := (Vector2(to.pos) - from).normalized()
	for i in 2:
		_air.flash(from + Vector2(i * 16.0 - 8.0, 0), 0.8, out, i * 0.12)
		_balls.append({"kind": "ball", "from": from, "to": to.pos + Vector2(randf_range(-30, 30), randf_range(-14, 14)), "t": -i * 0.12, "life": maxf(0.3, float(shot["life"])), "arc": 46.0, "wet": shot["miss"] or i == 1})
	_shake = maxf(_shake, 0.2)
	_sound("top", -9.0, 0.12)

## A word over the water; one that would stand on another stands above it.
func _say_there(at: Vector2, text: String, color: Color) -> void:
	var line := 30.0 / _zoom
	for w in _words:
		var off: Vector2 = at - w["at"]
		if absf(off.x) < line * 5.0 and absf(off.y) < line:
			at.y = w["at"].y - line
	_words.append({"at": at, "text": text, "t": 0.0, "color": color})

func _splash(b: Dictionary) -> void:
	var at: Vector2 = b["to"]
	if b["kind"] == "arrow":
		return
	if not b["wet"]:
		_air.burst(at + Vector2(0, -18), 0.5)
		if randf() < 0.4:
			_wood(at, 1)
		return
	for i in 6:
		_air.puff(at + Vector2(randf_range(-5, 5), 0), Vector2(randf_range(-10, 10), randf_range(-110, -40)), 7, 14, Color(0.92, 0.97, 1.0, 0.85), randf_range(0.45, 0.75))
	_rings.append({"at": at, "t": 0.0, "to": 26.0, "color": Color(0.9, 0.97, 1.0, 0.7)})
	_sound("suya", -17.0, 0.2)

# --- The end -----------------------------------------------------------------------------------------

func _ended() -> void:
	if _panel.has_node("End") or not _finish.visible:
		return
	_finish.hide()
	_over_at = _time
	_follow = true
	_shout("Deniz bizim!" if sim.victory() else "Çekiliyoruz!")
	if mission != "":
		report = GameState.finish_akin(mission, sim)
		mission = ""
	elif settle.is_valid():
		report = settle.call(sim)
	Audio.battle(false)
	Audio.play("victory" if sim.victory() else "defeat", -3.0)
	_refresh_panel()
	get_tree().create_timer(1.5).timeout.connect(_show_end)

func _show_end() -> void:
	if not is_inside_tree():
		return
	var fight := sim.result()
	var ours: Dictionary = fight["attacker" if sim.mine == 0 else "defender"]
	var theirs: Dictionary = fight["defender" if sim.mine == 0 else "attacker"]
	_hint.hide()
	for c in _panel.get_children():
		c.hide()
	var v := VBoxContainer.new()
	v.name = "End"
	v.position = Vector2(24, 18)
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	var line := func(text: String, size_: int, color: Color, font: Font = null) -> void:
		var l := UI.label(text, size_, color, font if font else UI.bold_font())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = WIDE - 48
		v.add_child(l)
	line.call("Deniz zaferi!" if sim.victory() else "Donanma geri çekildi", 40, GOLD if sim.victory() else Color("ff9b7d"), UI.title_font())
	var lost := Battle.count(ours["lost"])
	var sent := Battle.count(sim._start[sim.mine])
	line.call("Çıkan %d gemi  ·  Batan %d  ·  Dönen %d" % [sent, lost, sent - lost], 21, PALE)
	var met := Battle.count(sim._start[1 - sim.mine])
	var sunk := Battle.count(theirs["lost"])
	var gone := met - sunk if sim.victory() else 0
	line.call("Düşman: %d gemiden %d battı" % [met, sunk] + (", %d kaçtı" % gone if gone > 0 else ""), 21, Color("d8c8a8"))
	var prize: Dictionary = fight.get("captured", {})
	if not prize.is_empty() and not practice:
		line.call("Ele geçirilen gemiler donanmana katıldı: " + ", ".join(prize.keys().map(func(id): return "%d %s" % [prize[id], GameData.unit_name(id)])), 20, GOLD)
	if fight.has("towed") and not practice:
		line.call("Yara alan %d gemi yedekte çekilip kurtarıldı." % fight["towed"], 20, OURS)
	line.call(_what_next(), 20, Color("d8c8a8"))
	var go := UI.button("Devam", true)
	go.name = "Home"
	go.custom_minimum_size.y = 68
	go.pressed.connect(_leave)
	v.add_child(go)
	v.minimum_size_changed.connect(_layout)
	_layout.call_deferred()
	v.modulate.a = 0.0
	v.create_tween().tween_property(v, "modulate:a", 1.0, 0.35)

func _what_next() -> String:
	if practice:
		return "Talimdi: gemiler ödünçtü, senin donanman yerinde. Seferler › Talim'de yine deneyebilirsin."
	if report.has("words"):
		return report["words"]
	if settle.is_valid():
		return "Liman yeniden açık." if sim.victory() else "Düşman hâlâ liman ağzında. Tersane'de yeni gemi yap ya da fidye öde."
	if sim.mine == 1:
		return "Abluka kırıldı, liman açık." if sim.victory() else "Düşman limanı kapattı. Kuşatma sayfasından yine çıkabilirsin."
	if report.get("blockade", false):
		return "Gemilerin limanın ağzında demirledi: abluka başladı."
	if sim.victory():
		return "Yol açık: ordun karaya çıktı, surların önünde seni bekliyor."
	return "Ordu karaya çıkamadan eve dönüyor."

# --- Layout --------------------------------------------------------------------------------------------

var _home := Vector2.ZERO

func _layout() -> void:
	if _finish == null:
		return
	var k := size.x / WIDE
	var low := LOW
	var end: Control = _panel.get_node_or_null("End")
	if end:
		low = end.get_combined_minimum_size().y + 42.0
	_panel.scale = Vector2(k, k)
	_panel.size = Vector2(WIDE, low)
	_panel.position = Vector2(0, size.y - low * k)
	_top.scale = Vector2(k, k)
	_top.size = Vector2(WIDE, size.y / k)
	_finish.position = Vector2(462, 14)
	_finish.size = Vector2(124, 52)
	_hint.position = Vector2(20, -92)
	_hint.size = Vector2(WIDE - 40, 84)
	_look(_eye, _zoom)

# --- The view ----------------------------------------------------------------------------------------

func _room() -> float:
	return size.y / (size.x / WIDE) - LOW

func _least_zoom() -> float:
	return maxf(WIDE / (sim.field.x + _aside() * 2.0), _room() / (sim.field.y + ABOVE + BELOW))

func _aside() -> float:
	return 0.0 if sim.town.is_empty() else ASIDE

func _look(eye: Vector2, zoom: float) -> void:
	var k := size.x / WIDE
	_zoom = clampf(zoom, _least_zoom(), NEAREST)
	_eye = Vector2(clampf(eye.x, WIDE - (sim.field.x + _aside()) * _zoom, _aside() * _zoom), clampf(eye.y, _room() - (sim.field.y + BELOW) * _zoom, ABOVE * _zoom))
	_world.scale = Vector2(_zoom, _zoom) * k
	_home = _eye * k
	_world.position = _home

func _zoom_at(at: Vector2, by: float) -> void:
	_take_over()
	var spot := at / (size.x / WIDE)
	var z := clampf(_zoom * by, _least_zoom(), NEAREST)
	_look(spot - (spot - _eye) * z / _zoom, z)

## The player moves the picture himself: it stays as he puts it for a while.
func _take_over() -> void:
	_follow = false
	_touched = 0.0
	_opening = 0.0

## Which corner and nearness show this piece of the field between the bar above and the panel.
func _frame(r: Rect2) -> Array:
	var room := _room()
	var zoom := clampf(minf(WIDE / r.size.x, (room - 130.0) / r.size.y), _least_zoom(), 0.92)
	return [Vector2(WIDE / 2.0, 130.0 + (room - 130.0) / 2.0) - r.get_center() * zoom, zoom]

## All that still fights, with some water round it.
func _battle() -> Rect2:
	var r := Rect2()
	for s in sim.ships:
		if s.out < 0.0 and not s.fled:
			r = r.expand(s.pos) if r.has_area() else Rect2(s.pos, Vector2.ONE)
	if not r.has_area():
		return Rect2(sim.field * 0.25, sim.field * 0.5)
	r = r.grow_individual(150, 170, 150, 110)
	# Never so near that the sea is lost sight of.
	var more := (Vector2(760, 640) - r.size).max(Vector2.ZERO) / 2.0
	return r.grow_individual(more.x, more.y, more.x, more.y)

## The town and its harbour first, then out to the ships.
func _open_view() -> void:
	if size.x < 1.0:
		return
	_opening = OPENING if not sim.town.is_empty() else 2.6
	if sim.town.is_empty():
		var all := _frame(Rect2(Vector2.ZERO, sim.field))
		_look(all[0], all[1])
	else:
		_along(0.0)

## Along the harbour, from the one sea tower to the other.
func _along(t: float) -> void:
	var wide := WIDE / 0.62
	var x := lerpf(-ASIDE, sim.field.x + ASIDE - wide, ease(t, -1.7))
	_look(Vector2(-x * 0.62, _room() * 0.52 - 190.0 * 0.62), 0.62)

func _guide(delta: float) -> void:
	_touched += delta
	if _touched > 7.0 and _held == null and sim.begun:
		_follow = true
	if not _follow:
		return
	# A picture that came late is no reason to jump.
	delta = minf(delta, 0.07)
	var quick := 1.1
	if _opening > 0.0:
		_opening -= delta
		if _opening > 2.0:
			if not sim.town.is_empty():
				_along(1.0 - (_opening - 2.0) / (OPENING - 2.0))
			return   # a look at the town
		quick = 2.4
	var to := _frame(_battle())
	var u := 1.0 - exp(-delta * quick)
	# The middle of the picture goes there, not its corner: nearing does not swing about.
	var mid := Vector2(WIDE / 2.0, _room() / 2.0)
	var on: Vector2 = ((mid - _eye) / _zoom).lerp((mid - to[0]) / to[1], u)
	var zoom := lerpf(_zoom, to[1], u)
	_look(mid - on * zoom, zoom)

# --- Drawing ---------------------------------------------------------------------------------------------

func _text(on: CanvasItem, at: Vector2, value: String, fs: int, color: Color, middle := false, font: Font = null) -> void:
	font = font if font else UI.bold_font()
	if middle:
		at.x -= font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2.0
	on.draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(0.03, 0.05, 0.08, 0.85 * color.a))
	on.draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

func _draw_top() -> void:
	var dark := Color(0.03, 0.06, 0.09, 0.92)
	var clear_ := Color(dark, 0.0)
	_top.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(WIDE, 0), Vector2(WIDE, 140), Vector2(0, 140)]), PackedColorArray([dark, dark, clear_, clear_]))
	for side in 2:
		var own: bool = side == sim.mine
		var bar := Rect2(16 if own else 306, 80, 278, 16)
		_top.draw_style_box(UI.box(Color(0.05, 0.08, 0.12, 0.9), Color("c9a24e"), 1, 8), bar)
		var w := (bar.size.x - 4.0) * clampf(sim.might(side) / sim._might[side], 0.0, 1.0)
		if w > 3.0:
			var x := bar.position.x + 2.0 if own else bar.end.x - 2.0 - w
			_top.draw_rect(Rect2(x, 82, w, 12), Color("4f9a5c") if own else Color("c8402c"))
			_top.draw_rect(Rect2(x, 82, w, 5), Color(1, 1, 1, 0.25))
		var word := "Donanman  %d" % sim.afloat(side) if own else "%d  Düşman" % sim.afloat(side)
		if own:
			_text(_top, Vector2(18, 120), word, 20, OURS)
		else:
			var wide := UI.bold_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			_text(_top, Vector2(582 - wide, 120), word, 20, Color("ffb09c"))
	var left := ceili(sim.seconds_left())
	_text(_top, Vector2(300, 56), "%d:%02d" % [left / 60, left % 60], 36, Color("ff8a70") if left <= 20 and sim.begun and not sim.over and fmod(_time, 0.8) < 0.4 else Color.WHITE, true)
	# The wind: an arrow in a ring.
	var c := Vector2(44, 40)
	_top.draw_circle(c, 27, Color(0.05, 0.12, 0.18, 0.85), true, -1.0, true)
	_top.draw_arc(c, 27, 0, TAU, 40, Color("c9a24e"), 2.0, true)
	var w := Vector2(sim.wind.x, sim.wind.y / Deniz.DEEP).normalized()
	var tip := c + w * (17.0 + 2.0 * sin(_time * 3.0))
	_top.draw_line(c - w * 16.0, tip, PALE, 4.0, true)
	_top.draw_colored_polygon(PackedVector2Array([tip + w * 8.0, tip + w.orthogonal() * 8.0 - w * 3.0, tip - w.orthogonal() * 8.0 - w * 3.0]), PALE)
	_text(_top, Vector2(80, 47), "Rüzgâr", 19, PALE)
	if _patience < 60.0 and not sim.begun and not sim.over:
		_text(_top, Vector2(WIDE / 2, 214), "%d saniye sonra cenk başlar" % ceili(_patience), 26, Color("ff8a70") if fmod(_time, 1.0) < 0.6 else Color.WHITE, true)
	if _word_t < 2.2 and _word != "":
		var grow := 1.0 + maxf(0.0, 1.0 - _word_t / 0.22) * 0.5
		_text(_top, Vector2(WIDE / 2, 176), _word, int(38 * grow), Color(GOLD, clampf((2.2 - _word_t) * 2.0, 0.0, 1.0)), true, UI.title_font())

func _draw_command(on: Control, id: String) -> void:
	var b: Button = _spells[id][0]
	var c: Dictionary = Deniz.rules()["commands"][id]
	var tone := Color(1, 1, 1, 0.45 if b.disabled else 1.0)
	if sim.on(id, sim.mine):
		var u := (float(sim.until[id][sim.mine]) - sim.ticks * Deniz.STEP) / float(c["seconds"])
		on.draw_style_box(UI.box(Color(1.0, 0.8, 0.3, 0.3), GOLD, 3, 12), Rect2(Vector2.ZERO, Vector2(maxf(26.0, on.size.x * u), on.size.y)))
		tone.a = 1.0
	on.draw_texture_rect(_faces["!" + id], Rect2(6, 13, 34, 34), false, tone)
	var words: Array = String(c["name"]).split(" ")
	for i in words.size():
		_text(on, Vector2(44, 36 if words.size() == 1 else 27 + i * 19), words[i], 17, Color(PALE, tone.a))

func _draw_card(b: Button, s: Object) -> void:
	var chosen := picked.is_empty() if s == null else picked.has(s)
	var r := Rect2(1, 1 if chosen else 9, b.size.x - 2.0, 119)
	b.draw_style_box(UI.box(Color("2b4a5e") if chosen else Color("1a3346"), GOLD if chosen else Color("6d6448"), 3 if chosen else 2, 12), r)
	if s == null:
		b.draw_texture_rect(_faces["all"], Rect2(r.position + Vector2(r.size.x / 2 - 30, 14), Vector2(60, 60)), false)
		_text(b, r.position + Vector2(r.size.x / 2, 94), "Bütün", 16, PALE, true)
		_text(b, r.position + Vector2(r.size.x / 2, 111), "filo", 16, PALE, true)
		return
	var alive: bool = s.out < 0.0
	var fade := 1.0 if alive else 0.3
	b.draw_texture_rect(_faces[s.unit], Rect2(r.position + Vector2(r.size.x / 2 - 32, 4), Vector2(64, 64)), false, Color(1, 1, 1, fade))
	if alive:
		var bar := Rect2(r.position + Vector2(8, 72), Vector2(r.size.x - 16, 8))
		b.draw_rect(bar, Color(0, 0, 0, 0.6))
		b.draw_rect(Rect2(bar.position, Vector2(bar.size.x * s.hp / s.full, 8)), _health(s.hp / s.full))
		_text(b, r.position + Vector2(r.size.x / 2, 99), "×%d" % s.left(), 18, Color.WHITE, true)
	else:
		_text(b, r.position + Vector2(r.size.x / 2, 92), "Battı" if not s.rule.has("splash") else "Patladı", 16, Color("ffb09c"), true)
	var font := UI.bold_font()
	var word := GameData.unit_name(s.unit)
	var fs := 14
	while fs > 10 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 5.0:
		fs -= 1
	_text(b, r.position + Vector2(r.size.x / 2, 113), word, fs, Color(PALE, fade), true)

static func _health(share: float) -> Color:
	return Color("6cc070") if share > 0.6 else Color("e8b64a") if share > 0.3 else Color("e2553d")

func _draw_stage() -> void:
	_draw_wakes()
	for p in _planks:
		var fade := clampf(12.0 - p["t"], 0.0, 1.0)
		var way: Vector2 = Vector2.from_angle(p["way"] + sin(_time + p["at"].x) * 0.1) * Vector2(9, 5)
		var on: Vector2 = p["at"] + Vector2(0, sin(_time * 1.6 + p["at"].x) * 1.5)
		_stage.draw_line(on - way, on + way, Color(0.36, 0.24, 0.14, fade), 3.4, true)
	for s in _shown():
		_draw_ship(s)

## The ships on the picture, the far ones first; one that sinks is seen until the sea has closed over her.
func _shown() -> Array:
	var seen := sim.ships.filter(func(s): return s.out < 0.0 or not s.fled and sim.ticks * Deniz.STEP + (_time - _over_at if sim.over else 0.0) - s.out < 4.4)
	seen.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	return seen

func _draw_glow() -> void:
	_draw_orders()
	var seen := _shown()
	if _night > 0.3:
		# Lanterns at stern and bow.
		for s in seen:
			if s.out < 0.0:
				var along: Vector2 = Vector2(cos(s.way), sin(s.way) / Deniz.DEEP) * s.hull.x * 0.8
				for u in [-1.0, 0.9]:
					var at: Vector2 = _seen(s) + along * u - Vector2(0, 24)
					_glow.draw_texture_rect(_blot, Rect2(at - Vector2(22, 22), Vector2(44, 44)), false, Color(1.0, 0.72, 0.32, 0.55 * _night))
					_glow.draw_texture_rect(_blot, Rect2(at - Vector2(4, 4), Vector2(8, 8)), false, Color(1.0, 0.95, 0.75, _night))
	for b in _balls:
		if b["t"] >= 0.0:
			_draw_ball(b)
	_air.draw(_glow)
	for r in _rings:
		var u: float = r["t"] / 0.7
		var c: Color = r["color"]
		_ring(r["at"], lerpf(8.0, r["to"], 1.0 - (1.0 - u) * (1.0 - u)), Color(c, (1.0 - u) * c.a), 3.5)
	for s in seen:
		if s.out < 0.0 and not s.fled:
			_draw_state(s)
	for w in _words:
		_text(_glow, (w["at"] as Vector2) - Vector2(0, 30.0 * ease(minf(w["t"], 1.0), 0.4)), w["text"], int(22.0 / _zoom), Color(w["color"], clampf((1.5 - w["t"]) * 2.5, 0.0, 1.0)), true)

var _over_at := 0.0

func _ring(at: Vector2, r: float, color: Color, wide := 2.5) -> void:
	var line := PackedVector2Array()
	for i in 41:
		line.append(at + Vector2.from_angle(i * TAU / 40.0) * Vector2(r, r / Deniz.DEEP))
	_glow.draw_polyline(line, color, wide / minf(1.0, _zoom * 1.3), true)

## Foam behind who sails: two lines that part, with the churned water between them.
func _draw_wakes() -> void:
	for s in _wakes:
		var trail: Array = _wakes[s]
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var tones := PackedColorArray()
		for i in trail.size():
			var age: float = _time - trail[i][1]
			if age >= 4.5:
				continue
			var at: Vector2 = trail[i][0]
			var before: Vector2 = trail[maxi(0, i - 1)][0]
			var after: Vector2 = trail[mini(trail.size() - 1, i + 1)][0]
			var out := (after - before).normalized().orthogonal() * (5.0 + age * 11.0)
			out.y /= Deniz.DEEP
			var fade := 1.0 - age / 4.5
			left.append(at + out)
			right.append(at - out)
			tones.append(Color(0.90, 0.97, 1.0, 0.20 * fade * minf(1.0, age * 3.0)))
			var r := 9.0 + age * 8.0
			_stage.draw_texture_rect(_blot, Rect2(at - Vector2(r, r * 0.5), Vector2(r, r * 0.5) * 2.0), false, Color(0.86, 0.95, 1.0, 0.34 * fade * fade))
		if left.size() > 1:
			_stage.draw_polyline_colors(left, tones, 5.0, true)
			_stage.draw_polyline_colors(right, tones, 5.0, true)

## The way each ship of ours is ordered, and the pull of the finger.
func _draw_orders() -> void:
	for s in sim.ships:
		if s.side != sim.mine or s.out >= 0.0 or s.fled:
			continue
		var at := _seen(s)
		if picked.has(s) or picked.is_empty() and not sim.begun:
			_ring(at, 62.0, Color(GOLD, 0.9 if picked.has(s) else 0.35), 3.0 if picked.has(s) else 1.6)
		if picked.has(s) and float(s.rule["range"]) > 100.0:
			_ring(at, float(s.rule["range"]), Color(1, 1, 1, 0.22), 1.5)
		if s.goal != Vector2.INF:
			_dashes(at, s.goal, Color(OURS, 0.75))
			_ring(s.goal, 15.0, Color(OURS, 0.9), 2.5)
		elif s.target and s.chosen:
			_dashes(at, _seen(s.target), Color(THEIRS, 0.8))
	if _held and _drag != Vector2.INF:
		_dashes(_held.pos, _drag, Color(GOLD, 0.9))

func _dashes(a: Vector2, b: Vector2, color: Color) -> void:
	var long := a.distance_to(b)
	var way := (b - a) / maxf(long, 1.0)
	var x := 34.0 + fmod(_time * 30.0, 22.0)
	while x < long - 16.0:
		_glow.draw_line(a + way * x, a + way * minf(x + 11.0, long - 12.0), color, 3.0 / minf(1.0, _zoom * 1.3), true)
		x += 22.0

## Which picture shows a heading: [column, mirrored]. She keeps the one she has until another fits
## clearly better, so that she does not flicker on the border of two.
func _face(s: Object) -> Array:
	var deg := rad_to_deg(wrapf(s.way, -PI, PI))
	var flip := absf(deg) > 90.0
	var a := deg if not flip else signf(deg) * 180.0 - deg
	var now: Array = _drawn.get(s, [])
	if not now.is_empty():
		var old: float = WAYS[now[0]] if not now[1] else 180.0 - float(WAYS[now[0]])
		if absf(angle_difference(deg_to_rad(old), s.way)) < deg_to_rad(10.0):
			return now
	var best := 0
	for i in WAYS.size():
		if absf(float(WAYS[i]) - a) < absf(float(WAYS[best]) - a):
			best = i
	_drawn[s] = [best, flip]
	return _drawn[s]

func _draw_ship(s: Object) -> void:
	var at := _seen(s)
	var face := _face(s)
	var share: float = s.hp / s.full
	var wreck := share < 0.42
	var row: int = maxi(0, ROWS.find(s.unit)) * 2 + int(wreck)
	var beat: float = s.n * 1.37
	var now := sim.ticks * Deniz.STEP + _lag
	var lean := sin(_time * 1.2 + beat) * 0.022
	var since: float = now - s.shot
	if since < 1.4 and HULL.get(s.unit, [0, 0])[1] > 1:
		lean += sin(since * 9.0) * 0.04 * (1.0 - since / 1.4)
	at.y += sin(_time * 1.7 + beat) * 1.8
	var fade := 1.0
	var from := 0.0
	if s.out >= 0.0:
		var t: float = now - s.out + (_time - _over_at if sim.over else 0.0)
		if s.rule.has("splash"):
			return
		var u := clampf((t - 0.3) / 3.8, 0.0, 1.0)
		lean -= u * 0.5
		from = u * 0.62
		fade = clampf((1.0 - u) * 3.0, 0.0, 1.0)
	var region := Rect2(Vector2(face[0], row) * CELL, CELL)
	# The sea takes the hull from below.
	var hide_ := from * (CELL.y - FOOT)
	if hide_ > 0.0:
		region.size.y -= hide_ + FOOT - 20.0
	var long: float = HULL.get(s.unit, [50.0, 0])[0]
	var side_on: float = absf(cos(s.way))
	var shade := Vector2(lerpf(26.0, long, side_on), lerpf(long * 0.62, 15.0, side_on)) * 1.35
	_stage.draw_texture_rect(_blot, Rect2(at - shade + Vector2(7, 5), shade * 2.0), false, Color(0.01, 0.08, 0.12, 0.62 * fade))
	if s.aside and s.rammed and s.out < 0.0 and not s.fled:
		# Made fast with grapnels.
		var mate := _seen(s.aside)
		var side := Vector2(cos(s.way), sin(s.way) / Deniz.DEEP) * long * 0.5
		for u in [-1.0, -0.3, 0.4, 1.0]:
			_stage.draw_line(at + side * u - Vector2(0, 14), mate + side * u - Vector2(0, 14), Color(0.42, 0.32, 0.2, 0.9), 1.6, true)
	if s.moving and s.out < 0.0:
		var bow := at + Vector2(cos(s.way), sin(s.way) / Deniz.DEEP) * long * 0.8
		_stage.draw_texture_rect(_blot, Rect2(bow - Vector2(18, 8), Vector2(36, 16)), false, Color(0.95, 0.99, 1.0, 0.55 + 0.2 * sin(_time * 6.0 + beat)))
	_stage_at = at
	_stage_lean = lean * (-1.0 if face[1] else 1.0)
	_stage.draw_set_transform(at, _stage_lean, Vector2(-BIG if face[1] else BIG, BIG))
	var flash := 1.0 + maxf(0.0, 0.5 - (now - s.hurt_at) * 4.0) if s.out < 0.0 else 1.0
	_stage.draw_texture_rect_region(_sheets[s.side], Rect2(Vector2(-CELL.x / 2.0, -(CELL.y - FOOT) + hide_), region.size), region, Color(flash, flash, flash, fade))
	if s.flag and s.out < 0.0:
		_draw_sancak(s, face, wreck)
	_stage.draw_set_transform(Vector2.ZERO)
	if from > 0.0:
		_stage.draw_texture_rect(_blot, Rect2(at + Vector2(-64, -14), Vector2(128, 32)), false, Color(0.92, 0.97, 1.0, fade * 0.6))

## The admiral carries the sancak of his lord on a staff at the head of his main mast; it leans
## with the ship and flies with the wind. Drawn on the ship's own transform, which may be mirrored.
func _draw_sancak(s: Object, face: Array, wreck: bool) -> void:
	var mast: Array = MASTS.get(s.unit, [0.0, 60.0, 0.0, 55.0])
	var along: float = mast[2 if wreck else 0]
	var a := deg_to_rad(float(WAYS[face[0]]))
	var head := Vector2(along * cos(a) * 1.12, along * sin(a) * 0.65 - (20.0 + float(mast[3 if wreck else 1])) * 0.913)
	var k := clampf(0.62 / _zoom, 0.85, 1.25)
	var tip := head - Vector2(0, 32.0 * k)
	_stage.draw_line(head + Vector2(0, 5), tip, Color("4a2c18"), 2.2, true)
	_stage.draw_circle(tip, 2.4, Color("e6b95a"), true, -1.0, true)
	var look: Dictionary = _colours[s.side]
	var blow := sim.wind.x if absf(sim.wind.x) > 0.25 else (0.25 if sim.wind.x >= 0.0 else -0.25)
	var long := 50.0 * k * signf(blow) * (0.62 + 0.38 * absf(blow))
	# On a mirrored ship left and right change places, but the arma must not.
	if face[1]:
		_stage.draw_set_transform(_stage_at + Vector2(-tip.x, tip.y).rotated(_stage_lean) - Vector2(-tip.x, tip.y), 0.0, Vector2.ONE)
		tip.x = -tip.x
	Bunting.sheet(_stage, tip + Vector2(0, 1.5), long, 30.0 * k, _time * 4.2 + s.n, look["color"], Sancak.arma(look["emblem"]))

var _stage_at := Vector2.ZERO
var _stage_lean := 0.0

## The hull left, and how many ships sail together under one flag.
func _draw_state(s: Object) -> void:
	var k := clampf(0.68 / _zoom, 0.8, 1.7)
	var at := _seen(s) + Vector2(0, 30)
	var own: bool = s.side == sim.mine
	var bar := Rect2(at - Vector2(27, 0) * k, Vector2(54, 6.5) * k)
	_glow.draw_rect(bar.grow(1.5 * k), Color(0.02, 0.05, 0.08, 0.8))
	_glow.draw_rect(Rect2(bar.position, Vector2(bar.size.x * s.hp / s.full, bar.size.y)), OURS if own else THEIRS)
	if s.many > 1:
		_text(_glow, at + Vector2(31, 10) * k, "×%d" % s.left(), int(17.0 * k), Color.WHITE)

func _draw_ball(b: Dictionary) -> void:
	var u: float = b["t"] / b["life"]
	var lift := func(v: float) -> Vector2: return (b["from"] as Vector2).lerp(b["to"], v) - Vector2(0, 4.0 * v * (1.0 - v) * b["arc"])
	var at: Vector2 = lift.call(u)
	var past: Vector2 = lift.call(maxf(0.0, u - 0.08))
	if b["kind"] == "arrow":
		var way := (at - past).normalized() * 12.0 if at != past else Vector2(12, 0)
		_glow.draw_line(at - way, at, Color("e8dcc0"), 1.8, true)
		return
	_glow.draw_line(past, at, Color(0.2, 0.18, 0.17, 0.35), 6.0, true)
	_glow.draw_circle(at, 4.2, Color("1f1d1c"), true, -1.0, true)
