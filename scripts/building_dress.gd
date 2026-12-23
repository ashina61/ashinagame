extends Node2D
## The name plate with the level on the front edge of a building, so that every
## building says what it is at a glance; the level turns green when it can be
## raised. The Divan also flies the banners of the town from level 6 on.

const Sign := preload("res://scripts/ui/map_sign.gd")
const RED := Color("b8262b")
const GREEN := Color("2f6b3f")
const GOLD := Color("e2b456")
const POLE := Color("4a3a2a")

var tier := 0
var flags := false
var afloat := false
var level := 0
var title := "":
	set(v):
		title = v
		if _plate:
			_plate.queue_redraw()
## The next level can be started right now.
var ready_up := false:
	set(v):
		if ready_up != v:
			ready_up = v
			_plate.queue_redraw()
var _plate: Node2D
var half := Vector2(84.5, 42.25)
var mark := 1.0:
	set(v):
		mark = v
		queue_redraw()
		_place_plate()
var _time := 0.0

func _init() -> void:
	_plate = Node2D.new()
	_plate.name = "Plate"
	_plate.z_index = 1   # above the roofs of the row in front
	_plate.draw.connect(_draw_plate)
	add_child(_plate)

func _place_plate() -> void:
	# Harbour works run down into the sea: their name floats under them.
	_plate.position = Vector2(0, half.y * (2.1 if afloat else 0.98))
	_plate.scale = Vector2.ONE * mark
	_plate.queue_redraw()

func setup(new_tier: int, new_level: int, footprint: Vector2) -> void:
	tier = new_tier
	level = new_level
	half = footprint * 0.5
	set_process(tier > 0 and flags)
	queue_redraw()
	_place_plate()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	if level <= 0:
		return
	if tier >= 1 and flags:
		var lift := 4.0 + half.y * 0.1
		_pennant(Vector2(-half.x * 0.86, -lift), 0.0)
		_pennant(Vector2(half.x * 0.86, -lift), 1.7)

func _pennant(foot: Vector2, phase: float) -> void:
	var h := 58.0 + 14.0 * float(tier - 1)
	var top := foot + Vector2(0, -h)
	draw_line(foot + Vector2(2, 1), top + Vector2(2, 1), Color(0, 0, 0, 0.25), 3.0, true)
	draw_line(foot, top, POLE, 3.0, true)
	var wave := sin(_time * 3.2 + phase)
	var span := 30.0 + 6.0 * float(tier - 1)
	var cloth := RED if tier < 2 or phase == 0.0 else GREEN
	var pts := PackedVector2Array()
	pts.append(top + Vector2(1, 2))
	pts.append(top + Vector2(span * 0.5, 2 + wave * 2.0))
	pts.append(top + Vector2(span, 4 + wave * 4.0))
	if tier >= 2:
		pts.append(top + Vector2(span * 0.72, 10 + wave * 3.0))   # swallow tail
	pts.append(top + Vector2(span, 16 + wave * 4.0))
	pts.append(top + Vector2(span * 0.5, 18 + wave * 2.0))
	pts.append(top + Vector2(1, 18))
	draw_colored_polygon(pts, cloth)
	pts.append(pts[0])
	draw_polyline(pts, cloth.darkened(0.35), 1.2, true)
	# a small white crescent on the cloth
	var c := top + Vector2(span * 0.42, 10 + wave * 2.5)
	draw_circle(c, 4.0, Color("f3ead6"), true, -1.0, true)
	draw_circle(c + Vector2(1.6, -0.6), 3.4, cloth, true, -1.0, true)
	if tier >= 2:
		draw_circle(top + Vector2(0, -3), 3.6, GOLD, true, -1.0, true)
		draw_circle(top + Vector2(-1, -4), 1.3, Color("fff3cf"), true, -1.0, true)

func _draw_plate() -> void:
	if level > 0:
		Sign.plate(_plate, Vector2(0, -10), title, "", str(level), false, 0.86, Color("2f9150") if ready_up else GOLD)
