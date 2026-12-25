extends Node2D
## The chain that closes the harbour, from the one sea tower to the other: links on rafts of logs
## that ride the swell. The town view and the akın both draw it (assets/map/zincir.webp,
## tools/gorsel/sehir3d/zincir.py).

const LINK := preload("res://assets/map/zincir.webp")
## Where the rafts begin off the two shores, how far they belly out to sea between them, and the
## rings in the sea towers where the chain is made fast (the right side is the mirror of the left).
const FROM := Vector2(-1028, 1050)
const TO := Vector2(1028, 1050)
const BELLY := 104.0
const RING := Vector2(-1070, 1000)
## So much of the picture's left end is bare chain.
const BARE := 20.0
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
	# From the first and the last raft it rises over the beach to the towers.
	var k := LINK.get_width() / size.x
	for side in [1.0, -1.0]:
		var ring := RING * Vector2(side, 1.0)
		var sea := _at(0.0 if side > 0.0 else 1.0)
		var n := ceili(ring.distance_to(sea) / BARE)
		for i in n:
			var a := ring.lerp(sea, float(i) / n) + Vector2(0, sin(PI * i / n) * 7.0)
			var b := ring.lerp(sea, (i + 1.0) / n) + Vector2(0, sin(PI * (i + 1.0) / n) * 7.0)
			draw_set_transform(a, (b - a).angle(), Vector2(a.distance_to(b) / BARE, 1.0))
			draw_texture_rect_region(LINK, Rect2(0, -7.0, BARE, 14.0), Rect2(0, 19.0 * k, BARE * k, 14.0 * k))
	draw_set_transform(Vector2.ZERO)
