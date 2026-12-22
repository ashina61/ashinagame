extends Control
## Read-only playback. The report owns the result, losses and rewards.
## On an upright phone the armies stand under each other with their pictures.
const UI := preload("res://scripts/ui/ui_theme.gd")
const Battle := preload("res://scripts/core/battle.gd")
const BASE := Vector2(873, 393)
const TALL_WIDTH := 600.0
const AUTO_SECONDS := 1.3
var report: Dictionary
var turn := 0
var defending := false
var scene: Texture2D
var emblem: Texture2D
var heading: String
var previous: Button
var forward: Button
var leave: Button
var auto: Button
var playing := false
var controls := Control.new()
var _wait := 0.0
var _hit := 0.0

func show_rounds(data: Dictionary, sea: bool, defense: bool) -> void:
	name = "BattleReplay"
	report = data
	defending = defense
	var siege := int(data.get("wall_start", 0)) > 0
	heading = "Deniz savaşı" if sea else ("Kuşatma" if siege else "Meydan savaşı")
	var id := "deniz" if sea else ("kusatma" if siege else "meydan")
	var symbol := "dumen" if sea else ("bombard" if siege else "siper")
	scene = load("res://assets/ui/iznik_10/%s.webp" % id)
	emblem = load("res://assets/ui/iznik_10/%s.webp" % symbol)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(controls)
	previous = _action("Previous", "Önceki tur", false)
	forward = _action("Next", "Sonraki tur", true)
	leave = _action("Exit", "Rapora dön", false)
	auto = _action("Auto", "Durdur", true)
	previous.pressed.connect(func(): _hold(); _seek(turn - 1))
	forward.pressed.connect(func(): _hold(); _seek((turn + 1) % report["rounds"].size()))
	leave.pressed.connect(queue_free)
	auto.pressed.connect(func():
		playing = not playing
		if playing and turn + 1 == report["rounds"].size():
			_seek(0)
		_name_auto())
	resized.connect(_layout)
	_layout()
	playing = _tall() and report["rounds"].size() > 1
	_name_auto()
	_seek(0)

func _tall() -> bool:
	return size.y > size.x

func _hold() -> void:
	playing = false
	_name_auto()

func _name_auto() -> void:
	auto.text = "Durdur" if playing else "Oynat"

func _process(delta: float) -> void:
	if _hit > 0.0:
		_hit = maxf(0.0, _hit - delta * 2.0)
		queue_redraw()
	if not playing:
		return
	_wait += delta
	if _wait >= AUTO_SECONDS:
		if turn + 1 < report["rounds"].size():
			_seek(turn + 1)
		else:
			_hold()

func _layout() -> void:
	auto.visible = _tall()
	if _tall():
		var k := size.x / TALL_WIDTH
		controls.scale = Vector2(k, k)
		var h := size.y / k
		_place(previous, Rect2(16, h - 172, 184, 66))
		_place(auto, Rect2(208, h - 172, 184, 66))
		_place(forward, Rect2(400, h - 172, 184, 66))
		_place(leave, Rect2(16, h - 96, 568, 66))
	else:
		controls.scale = size / BASE
		_place(previous, Rect2(18, 329, 241, 54))
		_place(forward, Rect2(316, 329, 241, 54))
		_place(leave, Rect2(614, 329, 241, 54))
	queue_redraw()

func _place(b: Button, r: Rect2) -> void:
	b.position = r.position
	b.size = r.size

func _action(id: String, caption: String, primary: bool) -> Button:
	var b := UI.button(caption, primary)
	b.name = id
	controls.add_child(b)
	b.add_theme_font_size_override("font_size", 20)
	return b

func _seek(index: int) -> void:
	turn = clampi(index, 0, report["rounds"].size() - 1)
	_wait = 0.0
	_hit = 1.0
	previous.disabled = turn == 0
	forward.text = "Başa dön" if turn + 1 == report["rounds"].size() else "Sonraki tur"
	queue_redraw()

func _line(x: float, y: float, value: String, gold := false, font_size := 19) -> void:
	draw_string(UI.bold_font(), Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("ffda8a") if gold else Color("fff6dd"))

## Units of one side still standing after this turn.
func _left(key: String) -> Dictionary:
	var out: Dictionary = report[key]["start"].duplicate()
	for i in range(turn + 1):
		var lost: Dictionary = report["rounds"][i].get(key + "_lost", {})
		for unit_id in lost:
			out[unit_id] = int(out.get(unit_id, 0)) - int(lost[unit_id])
	return out

func _draw() -> void:
	if not scene:
		return
	if _tall():
		_draw_tall()
		return
	draw_set_transform(Vector2.ZERO, 0, size / BASE)
	draw_rect(Rect2(Vector2.ZERO, BASE), Color("0c1b2a"))
	var tex := scene.get_size()
	var h := minf(tex.y, tex.x * 236 / BASE.x)
	draw_texture_rect_region(scene, Rect2(0, 0, 873, 236), Rect2(0, (tex.y-h)/2, tex.x, h))
	draw_rect(Rect2(0, 0, 873, 50), Color("071322dc"))
	draw_texture_rect(emblem, Rect2(10, 2, 46, 46), false)
	_line(64, 32, heading, true)
	var rounds: Array = report["rounds"]
	var current: Dictionary = rounds[turn]
	_line(358, 32, "Tur %d / %d" % [turn + 1, rounds.size()])
	if turn == rounds.size() - 1:
		_line(674, 32, "Zafer" if report["won"] != defending else "Mağlubiyet", true)
	elif report.get("wall_start", 0) > 0:
		_line(674, 32, "Sur  %d" % current.get("wall", 0))
	for side in range(2):
		var key := "attacker" if side == 0 else "defender"
		var x := 22 + 440 * side
		var morale := int(current.get("morale", [100, 100])[side])
		var own := (side == 1) == defending
		_line(x, 263, "%s   ·   %d birlik" % ["Sen" if own else "Düşman", Battle.count(_left(key))], true)
		_line(x, 291, "Tur kaybı  %d      Moral  %%%d" % [Battle.count(current.get(key + "_lost", {})), morale])
		draw_rect(Rect2(x, 302, 387, 7), Color("354657"))
		draw_rect(Rect2(x, 302, 387 * clampf(morale / 100.0, 0, 1), 7), Color("4fcbba") if own else Color("e4715a"))

## The scene on top with the turn on it; the enemy above, the player below.
func _draw_tall() -> void:
	var k := size.x / TALL_WIDTH
	draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	var h := size.y / k
	draw_rect(Rect2(0, 0, TALL_WIDTH, h), Color("0c1b2a"))
	var top := clampf(h * 0.32, 250.0, 430.0)
	var tex := scene.get_size()
	var w := minf(tex.x, tex.y * TALL_WIDTH / top)
	var th := w * top / TALL_WIDTH
	# The picture jolts a little with every blow.
	var jolt := Vector2(sin(_hit * 40.0) * 7.0 * _hit, 0)
	draw_texture_rect_region(scene, Rect2(jolt - Vector2(8, 0), Vector2(TALL_WIDTH + 16, top)), Rect2((tex.x - w) / 2, (tex.y - th) / 2, w, th))
	draw_rect(Rect2(0, 0, TALL_WIDTH, 74), Color("071322dc"))
	draw_texture_rect(emblem, Rect2(14, 10, 56, 56), false)
	_line(82, 47, heading, true, 27)
	var rounds: Array = report["rounds"]
	var current: Dictionary = rounds[turn]
	_line(444, 47, "Tur %d / %d" % [turn + 1, rounds.size()], false, 24)
	draw_rect(Rect2(0, top - 8, TALL_WIDTH, 8), Color("354657"))
	draw_rect(Rect2(0, top - 8, TALL_WIDTH * (turn + 1) / rounds.size(), 8), Color("ffda8a"))
	var last := turn == rounds.size() - 1
	if last or int(report.get("wall_start", 0)) > 0:
		var word := ("Zafer!" if report["won"] != defending else "Mağlubiyet") if last else ("Sur %d" % current.get("wall", 0) if int(current.get("wall", 0)) > 0 else "Sur yıkıldı")
		var fs := 46 if last else 28
		var tw := UI.title_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := Vector2((TALL_WIDTH - tw) / 2, top - 34)
		draw_string_outline(UI.title_font(), at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color("140c07"))
		draw_string(UI.title_font(), at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("ffda8a"))
	var room := (h - 190.0 - top - 24.0) / 2.0
	var own_side := 1 if defending else 0
	_side(1 - own_side, top + 12.0, room, current)
	_side(own_side, top + 24.0 + room, room, current)

func _side(side: int, y: float, room: float, current: Dictionary) -> void:
	var key := "attacker" if side == 0 else "defender"
	var own := (side == 1) == defending
	var color := Color("4fcbba") if own else Color("e4715a")
	var card := Rect2(12, y, TALL_WIDTH - 24, room)
	draw_style_box(UI.box(Color("12283d"), color, 2, 14), card)
	var left := _left(key)
	var lost: Dictionary = current.get(key + "_lost", {})
	var morale := int(current.get("morale", [100, 100])[side])
	_line(30, y + 36, "%s · %d birlik" % ["Sen" if own else "Düşman", Battle.count(left)], true, 24)
	var fell := Battle.count(lost)
	if fell > 0:
		_line(420, y + 36, "−%d bu tur" % fell, false, 21)
	_line(30, y + 66, "Moral %%%d" % mini(morale, 100), false, 19)
	draw_rect(Rect2(150, y + 53, 420, 12), Color("354657"))
	draw_rect(Rect2(150, y + 53, 420 * clampf(morale / 100.0, 0, 1), 12), color)
	# The army, picture by picture; fallen units fade.
	var ids: Array = report[key]["start"].keys()
	# As big as the room allows.
	var each := 170.0
	while each > 62.0 and ceilf(ids.size() / float(floori(540.0 / each))) * (each + 2.0) > room - 78.0:
		each -= 6.0
	var rows := maxi(1, floori((room - 78.0) / (each + 2.0)))
	var side_len := each - 28.0
	for i in range(ids.size()):
		var per := maxi(1, floori(540.0 / each))
		if i / per >= rows:
			break
		var at := Vector2(30 + (i % per) * each, y + 78 + (i / per) * (each + 2.0))
		var n := int(left.get(ids[i], 0))
		var pic: Texture2D = load("res://scripts/ui/city_dialog.gd").unit_picture(ids[i])
		var hurt := int(lost.get(ids[i], 0)) > 0
		if pic:
			draw_texture_rect(pic, Rect2(at, Vector2(side_len, side_len)), false, Color(1, 1, 1, 0.25) if n <= 0 else (Color(1, 1.0 - 0.5 * _hit, 1.0 - 0.5 * _hit) if hurt else Color.WHITE))
		_line(at.x + side_len * 0.5 - 6.0 * str(n).length(), at.y + side_len + 18, str(n), hurt, 21)
