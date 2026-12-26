extends Control
## The battle, watched: the film (battle_film.gd) with both armies above it and the
## buttons below. Read-only; the report owns the result, losses and rewards.
const UI := preload("res://scripts/ui/ui_theme.gd")
const Battle := preload("res://scripts/core/battle.gd")
const Film := preload("res://scripts/ui/battle_film.gd")
## Everything is laid out on a sheet this wide.
const WIDE := 600.0
const TOP := 118.0
const OURS := Color("4fcbba")
const THEIRS := Color("e4715a")
const GOLD := Color("ffda8a")
var report: Dictionary
var turn := 0
var defending := false
var live := false
var scene: Texture2D
var heading: String
var previous: Button
var forward: Button
var leave: Button
var auto: Button
var pace: Button
var playing := false
var film: Control
var controls := Control.new()
var _faces := {}
var _over := Control.new()
var _shown := [0.0, 0.0]     # the bars run after the count
var _ended := false
var _end_time := 0.0
var _speed := 1.0
var _follow := Callable()
var _asked := 0.0
var _next := 0.0             # when the next round of the siege is fought
var _low := 0.0              # height of the panel below the film

## foe: {"color", "emblem"} of the enemy's sancak. follow: asks for the newest state
## (town: see battle_film.gd) of a siege that is not over yet, {"fight", "running"}; new rounds play as they are fought.
func show_rounds(data: Dictionary, sea: bool, defense: bool, foe := {}, follow := Callable(), town := {}) -> void:
	name = "BattleReplay"
	report = data
	defending = defense
	_follow = follow
	live = follow.is_valid()
	var running := live
	heading = "Deniz savaşı" if sea else ("Kuşatma" if int(data.get("wall_start", 0)) > 0 else "Meydan savaşı")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	# A picture first loaded while drawing shows as a white box.
	for key in ["attacker", "defender"]:
		for id in data[key]["start"]:
			_faces[id] = load("res://scripts/ui/city_dialog.gd").unit_picture(id)
	film = Film.new()
	add_child(film)
	film.setup(data, sea, defense, foe, running, town)
	scene = film.scene()
	film.round_begun.connect(func(i: int):
		turn = i
		_label())
	film.finished.connect(_on_finished)
	_over.mouse_filter = MOUSE_FILTER_IGNORE
	_over.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_over.draw.connect(_draw_over)
	add_child(_over)
	add_child(controls)
	previous = _action("Previous", "‹ Tur", false)
	auto = _action("Auto", "Durdur", true)
	pace = _action("Pace", "Hız ×1", false)
	forward = _action("Next", "Tur ›", false)
	leave = _action("Exit", "Rapora dön" if not running else "Kapat", false)
	previous.pressed.connect(func(): _seek(turn - 1))
	forward.pressed.connect(func(): _seek((turn + 1) % report["rounds"].size()))
	leave.pressed.connect(queue_free)
	pace.pressed.connect(func():
		_speed = 1.0 if _speed > 1.5 else 2.0
		pace.text = "Hız ×%d" % int(_speed))
	auto.pressed.connect(func():
		if _ended:
			start()
		else:
			playing = not playing
		_label())
	resized.connect(_layout)
	_layout()
	start()

func start() -> void:
	_ended = false
	_end_time = 0.0
	turn = 0
	playing = true
	film.start()
	for side in 2:
		_shown[side] = 1.0
	_label()

func _on_finished() -> void:
	playing = live
	_ended = not live
	_label()

## The next round of a siege has been fought: play it.
func _go_on() -> void:
	var now: Dictionary = _follow.call()
	_next = float(now.get("next", 0.0))
	if now.is_empty() or now["fight"]["rounds"].size() == report["rounds"].size() and now["running"]:
		return
	var next := mini(report["rounds"].size(), now["fight"]["rounds"].size() - 1)
	report = now["fight"]
	live = now["running"]
	film.renew(report, live)
	leave.text = "Kapat"
	_seek(next)

func _label() -> void:
	if auto == null:
		return
	auto.text = "Baştan" if _ended else ("Durdur" if playing else "Oynat")
	previous.disabled = turn == 0
	forward.disabled = report["rounds"].size() < 2

func _process(delta: float) -> void:
	if film.phase in ["end", "over"] and not live:
		_end_time += delta
	if playing:
		film.advance(minf(delta, 0.05) * _speed)
	if live and film.phase == "over":
		_asked += delta
		if _asked > 0.5:
			_asked = 0.0
			_go_on()
	for side in 2:
		_shown[side] = lerpf(_shown[side], _share(side), minf(1.0, delta * 5.0))
	_over.queue_redraw()

func _layout() -> void:
	var k := size.x / WIDE
	controls.scale = Vector2(k, k)
	var h := size.y / k
	_low = 236.0
	film.position = Vector2.ZERO
	film.size = Vector2(size.x, size.y - (_low - 26.0) * k)
	_place(previous, Rect2(16, h - 156, 120, 64))
	_place(auto, Rect2(144, h - 156, 176, 64))
	_place(pace, Rect2(328, h - 156, 128, 64))
	_place(forward, Rect2(464, h - 156, 120, 64))
	_place(leave, Rect2(16, h - 82, 568, 64))
	_over.queue_redraw()

func _place(b: Button, r: Rect2) -> void:
	b.position = r.position
	b.size = r.size

func _action(id: String, caption: String, primary: bool) -> Button:
	var b := UI.button(caption, primary)
	b.name = id
	controls.add_child(b)
	b.add_theme_font_size_override("font_size", 21)
	return b

func _seek(index: int) -> void:
	turn = clampi(index, 0, report["rounds"].size() - 1)
	_ended = false
	_end_time = 0.0
	playing = true
	film.seek(turn)
	_label()

# --- The bars ---------------------------------------------------------------------------------

## Units of one side still standing. The losses of the running round come off as it is fought.
func _left(key: String) -> Dictionary:
	var out: Dictionary = report[key]["start"].duplicate()
	var part: float = 0.0 if film.phase == "intro" else (1.0 if film.phase != "round" else clampf(film.clock / film.ROUND, 0.0, 1.0))
	for i in turn + 1:
		var lost: Dictionary = report["rounds"][i].get(key + "_lost", {})
		for id in lost:
			out[id] = int(out.get(id, 0)) - roundi(int(lost[id]) * (part if i == turn else 1.0))
	return out

func _share(side: int) -> float:
	var key := "attacker" if side == 0 else "defender"
	return Battle.count(_left(key)) / maxf(Battle.count(report[key]["start"]), 1.0)

func _text(at: Vector2, value: String, fs: int, color: Color, right := false, font: Font = null) -> void:
	font = font if font else UI.bold_font()
	if right:
		at.x -= font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_over.draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(0.05, 0.03, 0.02, 0.85))
	_over.draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)

func _middle(y: float, value: String, fs: int, color: Color, font: Font = null) -> void:
	font = font if font else UI.bold_font()
	_text(Vector2((WIDE - font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) / 2.0, y), value, fs, color, false, font)

func _draw_over() -> void:
	var k := size.x / WIDE
	var h := size.y / k
	_over.draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	# Above: the two armies face to face.
	_over.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(WIDE, 0), Vector2(WIDE, TOP + 26), Vector2(0, TOP + 26)]),
		PackedColorArray([Color(0.03, 0.07, 0.12, 0.96), Color(0.03, 0.07, 0.12, 0.96), Color(0.03, 0.07, 0.12, 0.0), Color(0.03, 0.07, 0.12, 0.0)]))
	var rounds: Array = report["rounds"]
	var current: Dictionary = rounds[turn]
	for side in 2:
		var own: bool = side == film.own_side()
		var key := "attacker" if side == 0 else "defender"
		var x := 16.0 if side == 0 else 344.0
		var color := OURS if own else THEIRS
		_text(Vector2(x if side == 0 else x + 240, 34), "Ordun" if own and not film.sea else ("Donanman" if own else "Düşman"), 22, color, side == 1)
		_text(Vector2(x + 240 if side == 0 else x, 34), str(maxi(0, Battle.count(_left(key)))), 24, Color.WHITE, side == 0)
		_bar(Rect2(x, 44, 240, 18), _shown[side], color, side == 1)
		var before: Array = rounds[turn - 1].get("morale", [100, 100]) if turn > 0 else [100, 100]
		var part: float = 0.0 if film.phase == "intro" else (clampf(film.clock / film.ROUND, 0.0, 1.0) if film.phase == "round" else 1.0)
		var morale := lerpf(float(before[side]), float(current.get("morale", [100, 100])[side]), part)
		_bar(Rect2(x, 68, 240, 9), morale / 100.0, GOLD, side == 1)
		_text(Vector2(x if side == 0 else x + 240, 98), "Moral %d" % clampi(roundi(morale), 0, 100), 17, GOLD, side == 1)
	_middle(36, "Tur", 17, GOLD)
	_middle(62, "%d/%d" % [turn + 1, rounds.size()], 24, Color.WHITE)
	if int(report.get("wall_start", 0)) > 0:
		var wall := int(current.get("wall", 0)) if film.phase != "intro" and film.clock > film.ROUND * 0.6 or film.phase in ["end", "over"] else int(rounds[turn - 1].get("wall", 0) if turn > 0 else report["wall_start"])
		_middle(100, "Sur %%%d" % ceili(100.0 * wall / float(report["wall_start"])) if wall > 0 else "Sur yıkıldı", 18, Color.WHITE if wall > 0 else Color("ff9b7d"))
	if live and film.phase == "over":
		var y := h - _low - 62.0
		_over.draw_polygon(PackedVector2Array([Vector2(0, y - 60), Vector2(WIDE, y - 60), Vector2(WIDE, y + 66), Vector2(0, y + 66)]),
			PackedColorArray([Color(0.03, 0.05, 0.08, 0), Color(0.03, 0.05, 0.08, 0), Color(0.03, 0.05, 0.08, 0.85), Color(0.03, 0.05, 0.08, 0.85)]))
		_middle(y, "Kuşatma sürüyor", 34, GOLD, UI.title_font())
		if _next > 0.0:
			_middle(y + 32, "Sonraki tur %s sonra" % GameState.format_duration(maxi(0, ceili(_next - GameState.now()))), 20, Color.WHITE)
	# Below: what is left of both, unit by unit.
	var low := h - _low
	_over.draw_style_box(UI.box(Color("0f2233"), Color("c9a24e"), 2, 18), Rect2(-6, low, WIDE + 12, _low + 20))
	for side in 2:
		_units(side, Vector2(16 if side == 0 else 308, low + 10))
	if _end_time > 0.35 and not live:
		_draw_end(h - _low)

func _bar(r: Rect2, share: float, color: Color, right: bool) -> void:
	_over.draw_style_box(UI.box(Color(0.05, 0.08, 0.12, 0.9), Color(0, 0, 0, 0.6), 1, int(r.size.y / 2)), r)
	var w := (r.size.x - 4.0) * clampf(share, 0.0, 1.0)
	if w >= 3.0:
		var full := Rect2(r.position + Vector2(2.0 if not right else r.size.x - 2.0 - w, 2), Vector2(w, r.size.y - 4.0))
		_over.draw_rect(full, color)
		_over.draw_rect(Rect2(full.position, Vector2(w, full.size.y * 0.4)), Color(1, 1, 1, 0.28))

func _units(side: int, at: Vector2) -> void:
	var key := "attacker" if side == 0 else "defender"
	var left := _left(key)
	var ids: Array = report[key]["start"].keys()
	if ids.size() > 4:
		# Many kinds: two rows, the number beside the face.
		for i in mini(ids.size(), 8):
			var n := maxi(0, int(left.get(ids[i], 0)))
			var spot := at + Vector2((i % 4) * 70.0, (i / 4) * 34.0)
			if _faces.get(ids[i]):
				_over.draw_texture_rect(_faces[ids[i]], Rect2(spot, Vector2(34, 34)), false, Color(1, 1, 1, 1.0 if n > 0 else 0.3))
			_text(spot + Vector2(36, 24), str(n), 17 if n < 1000 else 13, Color.WHITE if n > 0 else Color(1, 1, 1, 0.45))
		return
	var each := minf(66.0, 276.0 / maxf(ids.size(), 1.0))
	for i in ids.size():
		var n := maxi(0, int(left.get(ids[i], 0)))
		var pic: Texture2D = _faces.get(ids[i])
		var spot := at + Vector2(i * each, 0)
		var wide := minf(each - 4.0, 44.0)
		if pic:
			_over.draw_texture_rect(pic, Rect2(spot + Vector2((each - wide) / 2, 0), Vector2(wide, wide)), false, Color(1, 1, 1, 1.0 if n > 0 else 0.3))
		var fs := 17 if each > 44.0 else 14
		var word := str(n)
		_text(spot + Vector2((each - UI.bold_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) / 2, 60), word, fs, Color.WHITE if n > 0 else Color(1, 1, 1, 0.45))

## The last word: the banner drops in and settles.
func _draw_end(low: float) -> void:
	var won: bool = report["won"] != defending
	var t := clampf((_end_time - 0.35) / 0.4, 0.0, 1.0)
	var grow := 1.0 + (1.0 - t) * (1.0 - t) * 0.7
	var y := low - 96.0
	_over.draw_polygon(PackedVector2Array([Vector2(0, y - 100), Vector2(WIDE, y - 100), Vector2(WIDE, low + 4), Vector2(0, low + 4)]),
		PackedColorArray([Color(0.03, 0.05, 0.08, 0), Color(0.03, 0.05, 0.08, 0), Color(0.03, 0.05, 0.08, 0.9 * t), Color(0.03, 0.05, 0.08, 0.9 * t)]))
	_middle(y + 12, "Zafer!" if won else "Yenilgi", int(64 * grow), Color(GOLD if won else Color("ff9b7d"), t), UI.title_font())
	var mine := Battle.count(report["defender" if defending else "attacker"]["lost"])
	var his := Battle.count(report["attacker" if defending else "defender"]["lost"])
	_middle(y + 56, "Kaybımız %d  ·  Düşman kaybı %d" % [mine, his], 23, Color(1, 1, 1, t))
