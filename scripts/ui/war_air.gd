extends RefCounted
## Fire, smoke and dust over a battle: soft spots that drift, grow and fade.
## Used by the film of a battle (battle_film.gd) and by the raid (akin_page.gd).

var most := 380
var _puffs: Array = []
var _blot: Texture2D = preload("res://scripts/city_air.gd").blot()

func clear() -> void:
	_puffs.clear()

func puff(at: Vector2, speed: Vector2, from: float, to: float, color: Color, life: float, late := 0.0) -> void:
	if _puffs.size() < most:
		_puffs.append({"at": at, "speed": speed, "from": from, "to": to, "color": color, "life": life, "t": -late})

func burst(at: Vector2, power: float, stone := false) -> void:
	puff(at, Vector2.ZERO, 46 * power, 20, Color(1.0, 0.86, 0.45, 0.95), 0.18)
	for i in 6:
		var way := Vector2.from_angle(randf() * TAU)
		if not stone:
			puff(at + way * 6.0, way * 30.0 * power + Vector2(0, -20), 20 * power, 8, Color(1.0, 0.55, 0.16, 0.9), 0.32)
		puff(at + way * 8.0, way * 24.0 * power + Vector2(0, -22), 18 * power, 56 * power, Color(0.76, 0.68, 0.56, 0.75) if stone else Color(0.34, 0.31, 0.29, 0.6), randf_range(0.7, 1.3))

## Fire from a muzzle, the smoke it blows out, and the bank of smoke that stays.
func flash(at: Vector2, power: float, out: Vector2, late := 0.0) -> void:
	puff(at + out * 6.0 * power, out * 60.0 * power, 32 * power, 14, Color(1.0, 0.88, 0.5, 1.0), 0.14, late)
	puff(at + out * 16.0 * power, out * 70.0 * power, 18 * power, 8, Color(1.0, 0.62, 0.2, 0.95), 0.18, late)
	for i in 4:
		puff(at + out * i * 8.0 * power + Vector2(randf_range(-7, 7), randf_range(-5, 5)) * power, out * (52 - i * 10) * power + Vector2(0, -7.0 * i) * power, 12 * power, 48 * power, Color(0.93, 0.92, 0.90, 0.75), 0.9 + 0.25 * i, late)
	puff(at + out * 30.0 * power, Vector2(9, -7) + out * 8.0, 26 * power, 74 * power, Color(0.88, 0.87, 0.85, 0.34), 3.4, late)

func burn(at: Vector2, delta: float, much: float) -> void:
	if randf() < delta * much:
		puff(at, Vector2(randf_range(-4, 8), -36), 11, 3, Color(1.0, randf_range(0.45, 0.8), 0.15, 0.9), 0.5)
		puff(at + Vector2(0, -14), Vector2(10, -32), 9, 38, Color(0.16, 0.14, 0.13, 0.42), 1.8)

func step(delta: float) -> void:
	for p in _puffs:
		p["t"] += delta
	_puffs = _puffs.filter(func(p): return p["t"] < p["life"])

func draw(on: CanvasItem) -> void:
	for p in _puffs:
		if p["t"] < 0.0:
			continue
		var t: float = p["t"] / p["life"]
		var r := lerpf(p["from"], p["to"], 1.0 - (1.0 - t) * (1.0 - t))
		var c: Color = p["color"]
		c.a *= (1.0 - t) * minf(1.0, 0.4 + t * 8.0)
		on.draw_texture_rect(_blot, Rect2(p["at"] + p["speed"] * p["t"] - Vector2(r, r), Vector2(r, r) * 2.0), false, c)
