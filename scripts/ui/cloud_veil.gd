extends Control
## Clouds that part when the player flies from one map to another. It lies over
## the maps and under the bars, and never takes a touch.

const CLOUD := preload("res://assets/map/dunya/bulut.webp")
const TIME := 0.75

var _left := 0.0
var _puffs: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	hide()

func part() -> void:
	_left = TIME
	_puffs.clear()
	for i in 14:
		var at := Vector2((i % 3 + randf_range(0.1, 0.9)) / 3.0, (i / 3 + randf_range(0.1, 0.9)) / 5.0)
		_puffs.append([at, randf_range(0.9, 1.35), i % 2 == 0])
	show()
	set_process(true)

func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		set_process(false)
		hide()
	queue_redraw()

func _draw() -> void:
	var t := 1.0 - clampf(_left / TIME, 0.0, 1.0)
	var go := t * t * (3.0 - 2.0 * t)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.95, 0.96, 0.9 * pow(1.0 - t, 2.0)))
	for p in _puffs:
		var from: Vector2 = p[0] - Vector2(0.5, 0.5)
		var way := from.normalized() if from.length() > 0.01 else Vector2.RIGHT
		var at := size * 0.5 + from * size + way * go * size.length() * 0.42
		var wide: float = size.x * p[1] * (1.0 + go * 0.5)
		var box := Vector2(wide, wide * CLOUD.get_height() / CLOUD.get_width())
		draw_texture_rect(CLOUD, Rect2(at - box * 0.5, box * Vector2(-1.0 if p[2] else 1.0, 1.0)), false, Color(1, 1, 1, 1.0 - go))
