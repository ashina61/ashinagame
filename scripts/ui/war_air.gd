extends RefCounted
## Fire, smoke and dust over a battle: soft spots that drift, grow and fade.
## Used by the film of a battle (battle_film.gd) and by the raid (akin_page.gd).

var most := 380
var _puffs: Array = []
## Only what lies in here is drawn; without an area everything is.
var view := Rect2()
## Four billows in a row, white: tools/gorsel/duman.py.
const CLOUDS := preload("res://assets/map/savas/duman.webp")
const CLOUD := 192.0
var _blot: Texture2D = preload("res://scripts/city_air.gd").blot()

func clear() -> void:
	_puffs.clear()

func puff(at: Vector2, speed: Vector2, from: float, to: float, color: Color, life: float, late := 0.0) -> void:
	if _puffs.size() < most:
		_puffs.append({"at": at, "speed": speed, "from": from, "to": to, "color": color, "life": life, "t": -late,
			"cloud": randi() % 8 if to > from * 1.2 else -1})

func burst(at: Vector2, power: float, stone := false) -> void:
	puff(at, Vector2.ZERO, 46 * power, 20, Color(1.0, 0.86, 0.45, 0.95), 0.18)
	for i in 6:
		var way := Vector2.from_angle(randf() * TAU)
		if not stone:
			puff(at + way * 6.0, way * 30.0 * power + Vector2(0, -20), 20 * power, 8, Color(1.0, 0.55, 0.16, 0.9), 0.32)
		puff(at + way * 8.0, way * 24.0 * power + Vector2(0, -22), 18 * power, 56 * power, Color(0.76, 0.68, 0.56, 0.75) if stone else Color(0.46, 0.43, 0.40, 0.56), randf_range(0.8, 1.5))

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

## A billow of smoke of radius r; n: which of the eight (four and their mirror pictures).
static func cloud(on: CanvasItem, at: Vector2, r: float, color: Color, n: int) -> void:
	var w := r * 1.25
	on.draw_texture_rect_region(CLOUDS, Rect2(at - Vector2(w, w), Vector2(-w if n > 3 else w, w) * 2.0), Rect2((n % 4) * CLOUD, 0, CLOUD, CLOUD), color)

func draw(on: CanvasItem) -> void:
	# Fire shines through its smoke: it is drawn last.
	var all := not view.has_area()
	for fire in 2:
		for p in _puffs:
			if p["t"] >= 0.0 and (all or view.has_point(p["at"])) and (p["cloud"] < 0) == (fire == 1):
				_one(on, p)

func _one(on: CanvasItem, p: Dictionary) -> void:
	var t: float = p["t"] / p["life"]
	var r := lerpf(p["from"], p["to"], 1.0 - (1.0 - t) * (1.0 - t))
	var c: Color = p["color"]
	c.a *= (1.0 - t) * minf(1.0, 0.4 + t * 8.0)
	if p["cloud"] >= 0:
		cloud(on, p["at"] + p["speed"] * p["t"], r, Color(c.r * 1.05, c.g * 1.05, c.b * 1.05, minf(1.0, c.a * 1.05)), p["cloud"])
	else:
		on.draw_texture_rect(_blot, Rect2(p["at"] + p["speed"] * p["t"] - Vector2(r, r), Vector2(r, r) * 2.0), false, c)
