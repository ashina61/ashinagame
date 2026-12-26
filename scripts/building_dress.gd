extends Node2D
## The name plate with the level on the front edge of a building, so that every
## building says what it is at a glance; the level turns green when it can be
## raised.

const Sign := preload("res://scripts/ui/map_sign.gd")
const GOLD := Color("e2b456")

var afloat := false
## On the quay or in the wall: the front edge is a straight line.
var straight := false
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
		_plate.scale = Vector2.ONE * mark

## How far the names of the buildings are rolled out, 0..1: city_map.gd rolls them in
## when nobody has touched the town for a while, so that the view stays clear.
static var names := 1.0

func _init() -> void:
	_plate = Node2D.new()
	_plate.name = "Plate"
	_plate.z_index = 1   # above the roofs of the row in front
	_plate.draw.connect(_draw_plate)
	_plate.add_to_group("signs")
	add_child(_plate)

func _place_plate() -> void:
	# Harbour works run down into the sea: their name floats under them.
	_plate.position = Vector2(0, half.y * (2.1 if afloat else 0.8 if straight else 0.98))
	_plate.scale = Vector2.ONE * mark
	_plate.queue_redraw()

func setup(new_level: int, footprint: Vector2) -> void:
	level = new_level
	half = footprint * 0.5
	_place_plate()

func _draw_plate() -> void:
	if level > 0:
		Sign.plate(_plate, Vector2(0, -10), title, "", str(level), false, 0.86, Color("2f9150") if ready_up else GOLD, names)
