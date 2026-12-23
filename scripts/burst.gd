extends Node2D
## A building is finished: dust rolls out from its foot and gold sparks fly up.
## Frees itself when the last spark is gone.

const CityAir := preload("res://scripts/city_air.gd")
const TIME := 1.5

var _time := 0.0
var _foot := Vector2.ZERO
var _blot: Texture2D
var _sparks: Array = []

func setup(foot: Vector2) -> Node2D:
	_foot = foot
	_blot = CityAir.blot()
	for i in 26:
		var side := randf_range(-1.0, 1.0)
		_sparks.append({"from": Vector2(side * foot.x * 0.32, -foot.y * randf_range(0.1, 0.7)),
			"speed": Vector2(side * randf_range(30.0, 90.0), -randf_range(120.0, 260.0)),
			"born": randf_range(0.0, 0.25), "life": randf_range(0.7, 1.2), "size": randf_range(1.6, 3.4)})
	return self

func _process(delta: float) -> void:
	_time += delta
	if _time >= TIME:
		queue_free()
	queue_redraw()

func _draw() -> void:
	# Dust along the two edges that face the player.
	var t := clampf(_time / 1.1, 0.0, 1.0)
	var out := 1.0 + 0.35 * (1.0 - pow(1.0 - t, 3.0))
	for i in 11:
		var f := i / 10.0 * 2.0 - 1.0
		var at := Vector2(f * _foot.x * 0.5, (1.0 - absf(f)) * _foot.y * 0.5) * out
		var r := _foot.x * (0.09 + 0.09 * t) * (0.8 + 0.4 * absf(sin(i * 2.3)))
		draw_texture_rect(_blot, Rect2(at - Vector2(r, r * 0.8 + 10.0 * t), Vector2(r * 2.0, r * 1.6)), false, Color(0.86, 0.78, 0.63, 0.75 * (1.0 - t)))
	for s in _sparks:
		var age: float = (_time - s["born"]) / s["life"]
		if age <= 0.0 or age >= 1.0:
			continue
		var sec: float = _time - s["born"]
		var at: Vector2 = s["from"] + s["speed"] * sec + Vector2(0, 210.0 * sec * sec)
		var r: float = s["size"] * (1.0 - age * 0.6)
		var a := 1.0 - age * age
		draw_texture_rect(_blot, Rect2(at - Vector2.ONE * r * 4.0, Vector2.ONE * r * 8.0), false, Color(1.0, 0.72, 0.25, 0.5 * a))
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r * 1.7), at + Vector2(r, 0), at + Vector2(0, r * 1.7), at + Vector2(-r, 0)]), Color(1.0, 0.92, 0.62, a))
