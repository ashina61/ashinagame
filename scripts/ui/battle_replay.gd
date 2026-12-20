extends Control
## Read-only playback. The report owns the result, losses and rewards.
const UI := preload("res://scripts/ui/ui_theme.gd")
const Battle := preload("res://scripts/core/battle.gd")
const BASE := Vector2(873, 393)
var report: Dictionary
var turn := 0
var defending := false
var scene: Texture2D
var emblem: Texture2D
var heading: String
var previous: Button
var forward: Button
var controls := Control.new()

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
	previous = _action("Previous", "Önceki tur", 18, false)
	forward = _action("Next", "Sonraki tur", 316, true)
	var close := _action("Exit", "Rapora dön", 614, false)
	previous.pressed.connect(func(): _seek(turn - 1))
	forward.pressed.connect(func(): _seek((turn + 1) % report["rounds"].size()))
	close.pressed.connect(queue_free)
	resized.connect(_layout)
	_layout()
	_seek(0)

func _layout() -> void:
	controls.scale = size / BASE
	queue_redraw()

func _action(id: String, caption: String, x: int, primary: bool) -> Button:
	var b := UI.button(caption, primary)
	b.name = id
	controls.add_child(b)
	b.position = Vector2(x, 329)
	b.size = Vector2(241, 54)
	b.add_theme_font_size_override("font_size", 20)
	return b

func _seek(index: int) -> void:
	turn = clampi(index, 0, report["rounds"].size() - 1)
	previous.disabled = turn == 0
	forward.text = "Başa dön" if turn + 1 == report["rounds"].size() else "Sonraki tur"
	queue_redraw()

func _line(x: int, y: int, value: String, gold := false) -> void:
	draw_string(UI.bold_font(), Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("ffda8a") if gold else Color("fff6dd"))

func _draw() -> void:
	if not scene:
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
		var left := Battle.count(report[key]["start"])
		for i in range(turn + 1):
			left -= Battle.count(rounds[i].get(key + "_lost", {}))
		var x := 22 + 440 * side
		var morale := int(current.get("morale", [100, 100])[side])
		var own := (side == 1) == defending
		_line(x, 263, "%s   ·   %d birlik" % ["Sen" if own else "Düşman", left], true)
		_line(x, 291, "Tur kaybı  %d      Moral  %%%d" % [Battle.count(current.get(key + "_lost", {})), morale])
		draw_rect(Rect2(x, 302, 387, 7), Color("354657"))
		draw_rect(Rect2(x, 302, 387 * clampf(morale / 100.0, 0, 1), 7), Color("4fcbba") if own else Color("e4715a"))
