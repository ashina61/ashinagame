extends Node2D
## Wooden scaffolding and rising dust over a plot while its construction runs.
## Drawn on top of the building art; the slot turns it on and off.

var foot := Vector2(264, 153)
## The edge of the site, going round it.
var edge := PackedVector2Array()
var _time := 0.0

func _ready() -> void:
	visible = false
	set_process(false)

func set_active(on: bool, footprint: Vector2, outline: PackedVector2Array) -> void:
	foot = footprint
	edge = outline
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
	# poles on every corner, planks along the sides that face the viewer
	for c in edge:
		draw_line(c, c + Vector2(0, -height), dark, 4.0, true)
	for i in edge.size():
		var a := edge[i]
		var b := edge[(i + 1) % edge.size()]
		if a.x <= b.x or is_equal_approx(a.x, b.x):
			continue   # a far side
		for z in [height * 0.4, height * 0.82]:
			draw_line(a + Vector2(0, -z), b + Vector2(0, -z), wood, 5.0, true)
		draw_line(a, b + Vector2(0, -height * 0.82), Color(wood, 0.85), 3.0, true)
	# dust puffs rise from the foot and fade
	for k in 5:
		var t := fmod(_time * 0.45 + k / 5.0, 1.0)
		var x := (float(k) - 2.0) / 2.0 * hw * 0.8 + sin(_time + k) * 6.0
		var p := Vector2(x, hh * 0.3 - t * height * 0.5)
		draw_circle(p, 8.0 + 14.0 * t, Color(0.91, 0.86, 0.77, 0.55 * (1.0 - t)), true, -1.0, true)
