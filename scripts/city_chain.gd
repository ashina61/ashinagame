extends Node2D
## The chain that closes the harbour, from the one sea tower to the other: links on rafts of logs
## that ride the swell. The town view and the akın both draw it (assets/map/zincir.webp,
## tools/gorsel/sehir3d/zincir.py).

const LINK := preload("res://assets/map/zincir.webp")
## The two towers where it is made fast, and how far it bellies out to sea between them.
const FROM := Vector2(-1066, 1066)
const TO := Vector2(1066, 1066)
const BELLY := 96.0
const LONG := 72.0
## From this look of the wall on.
const LOOK := 2

var _time := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()

func _at(t: float) -> Vector2:
	var p := FROM.lerp(TO, t)
	p.y += BELLY * (1.0 - pow(2.0 * t - 1.0, 2.0))
	return p + Vector2(0, sin(_time * 1.1 + t * 34.0) * 1.5 + sin(_time * 0.7 - t * 19.0) * 1.2)

func _draw() -> void:
	var many := roundi(FROM.distance_to(TO) / LONG)
	var size := Vector2(74.0, 46.0)
	for i in many:
		var a := _at(float(i) / many)
		var b := _at((i + 1.0) / many)
		draw_set_transform((a + b) / 2.0, (b - a).angle(), Vector2(a.distance_to(b) / LONG, 1.0))
		# The swell breaks white against the logs.
		var wash := 0.5 + 0.5 * sin(_time * 1.6 + i * 1.7)
		draw_line(Vector2(-13, 13), Vector2(13, 13), Color(0.92, 0.98, 0.98, 0.10 + 0.22 * wash), 1.6 + wash, true)
		draw_texture_rect(LINK, Rect2(Vector2(-size.x / 2.0, -26.0), size), false)
	draw_set_transform(Vector2.ZERO)
