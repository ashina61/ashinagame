extends Node2D
## Wooden scaffolding and rising dust over a plot while its construction runs.
## Drawn on top of the building art; the slot turns it on and off.

var foot := Vector2(169, 84)
var _time := 0.0

func _ready() -> void:
	visible = false
	set_process(false)

func set_active(on: bool, footprint: Vector2) -> void:
	foot = footprint
	if on == visible:
		return
	visible = on
	set_process(on)
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var hw := foot.x * 0.42
	var hh := foot.y * 0.42
	var height := foot.x * 0.5
	var wood := Color("8a5a3a")
	var dark := Color("5e3b22")
	# the four poles stand on the corners of a slightly smaller diamond
	var corners := [Vector2(-hw, 0), Vector2(0, hh), Vector2(hw, 0), Vector2(0, -hh)]
	for c in [corners[3], corners[0], corners[2]]:
		draw_line(c, c + Vector2(0, -height), dark, 4.0, true)
	# planks across the two front faces, at two heights
	for z in [height * 0.4, height * 0.82]:
		var up := Vector2(0, -z)
		draw_line(corners[0] + up, corners[1] + up, wood, 5.0, true)
		draw_line(corners[1] + up, corners[2] + up, wood, 5.0, true)
		draw_line(corners[3] + up, corners[0] + up, Color(wood, 0.6), 3.0, true)
	# a cross brace on the front left face
	draw_line(corners[0], corners[1] + Vector2(0, -height * 0.82), Color(wood, 0.85), 3.0, true)
	draw_line(corners[1] + Vector2(0, -height * 0.4), corners[2] + Vector2(0, -height * 0.82), Color(wood, 0.85), 3.0, true)
	draw_line(corners[1], corners[1] + Vector2(0, -height), dark, 4.5, true)
	# dust puffs rise from the foot and fade
	for k in 5:
		var t := fmod(_time * 0.45 + k / 5.0, 1.0)
		var x := (float(k) - 2.0) / 2.0 * hw * 0.8 + sin(_time + k) * 6.0
		var p := Vector2(x, hh * 0.3 - t * height * 0.5)
		draw_circle(p, 8.0 + 14.0 * t, Color(0.91, 0.86, 0.77, 0.55 * (1.0 - t)), true, -1.0, true)
