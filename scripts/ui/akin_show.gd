extends RefCounted
## What brings an akın to life on the screen (scripts/ui/akin_page.gd): houses that sink into
## their own dust, stones, planks and tiles that fly, flames, townsfolk who run, boats that
## row ashore, glints on the sea, arrows left in the ground, coins on their way to the ships
## and the fireworks of a victory. Only for the eye: it reads the battle and never changes it.

const Akin := preload("res://scripts/core/akin.gd")
const Life := preload("res://scripts/city_life.gd")
const Film := preload("res://scripts/ui/battle_film.gd")
const FOLK := preload("res://assets/map/halk/halk.webp")
## Ten people running for their lives, six moments each from the front and six from behind.
const FLIGHT := preload("res://assets/map/halk/halk_kac.webp")
const RUNNERS := 10
const YOUNG := [5, 7]
const FOLK_CELL := Life.FOLK_CELL
const FOLK_MAN := 0.225
const MOST_FOLK := 70
## As near as this and they run; as far as that and they slip into a house.
const NEAR := 230.0
const FAR := 430.0
const DONKEY := Life.DONKEY
const GRAVITY := 430.0
const MOST_BITS := 170
const MOST_FLAMES := 24
## How long the fires of a ruin last.
const BURNS := 26.0
const BITS := {
	"stone": [Color("b9ad97"), Color("8d8371"), Color("d2c7b0")],
	"tile": [Color("a5553a"), Color("8a4330"), Color("bd6a48")],
	"wood": [Color("6b4a2f"), Color("4d3522"), Color("8a6440")],
	"cloth": [Color("d8c9a6"), Color("b89f73"), Color("8f3b2c")],
}

class Soul:
	var pos: Vector2
	var who := 0
	var street := 0
	var d := 0.0
	var way := 1.0
	var speed := 8.0
	var phase := 0.0
	var side := 0.0
	var fade := 1.0
	var home := 0.0     # seconds until the door closes behind him
	var flip := false
	var back := false   # seen from behind
	var flees := false
	var step := 0.0     # how far the legs have carried him
	var from := Vector2.INF   # still on the way from his door to the street
	var look := 0.0
	var spot := Vector2.INF   # what he runs away from

var sim: Akin
var air: Object
var folk: Array[Soul] = []
var quarter: Object            # akin_town.gd: the houses round the named buildings
var bits: Array = []
var fireworks: Array = []
var coins: Array = []         # over the field, in the page's units: {"from", "t"}
var _t := 0.0
var _falls := {}              # {House: when it began to sink}
var _tosses := {}             # {Man: [when, where to, how high]}
var _arrows: Array = []
## The soldiers against the size these pictures were made for.
var small := 1.0
var _sparks: Array = []
var _rings: Array = []
var _streets: Array[PackedVector2Array] = []
var _lengths := PackedFloat32Array()
var _panic := -1.0
var _boats: Array = []
var _glints := PackedVector2Array()
var _to_fire := 0.0
var _blazes: Array = []
var _show := 0.0              # seconds of fireworks still to come
var _blot: Texture2D = preload("res://scripts/city_air.gd").blot()

func setup(battle: Akin, air_: Object) -> void:
	sim = battle
	air = air_
	if sim.town.is_empty():
		return
	for raw in GameData.city_life.get("streets", []):
		var line := PackedVector2Array()
		for p in raw:
			line.append(sim.from_town(Vector2(p[0], p[1])))
		if line.size() >= 2:
			_streets.append(line)
			_lengths.append(Life._length(line))
	for i in mini(52, 22 + sim.level * 2) if not _streets.is_empty() else 0:
		var s := Soul.new()
		s.who = randi() % Life.FOLK_COUNT
		s.street = randi() % _streets.size()
		s.d = randf() * _lengths[s.street]
		s.way = 1.0 if randf() < 0.5 else -1.0
		s.speed = randf_range(6.0, 10.0) * (1.4 if s.who in Life.CHILDREN else 1.0)
		s.phase = randf()
		s.side = randf_range(-3.0, 3.0)
		folk.append(s)
		_place(s)
		s.back = false
	for i in 46:
		var x := randf_range(20, sim.field.x - 20)
		_glints.append(Vector2(x, randf_range(Akin.coast(x) + 20.0, sim.field.y - 20.0)))

## Without anything that costs much: for weak batteries.
static func lean() -> bool:
	return preload("res://scripts/day_light.gd").saver

# --- What happens ----------------------------------------------------------------------------

## The first man is on the ground: the streets empty, the boats push off.
func alarm(at: Vector2) -> void:
	if _panic >= 0.0:
		return
	_panic = 0.0
	for s in folk:
		s.home = randf_range(3.0, 14.0)
		if s.who != DONKEY:
			s.who = randi() % RUNNERS
		s.spot = at
		s.flees = true
		s.speed = _haste(s)
		_turn_from(s)
	if sim.town.is_empty():
		return
	var ships: Array = GameData.akin["town"]["ships"]
	for i in ships.size():
		var from: Vector2 = sim.from_town(Vector2(ships[i][0], ships[i][1])) + Vector2(24, 4)
		var x := clampf(from.x + randf_range(-60, 60), sim.from_town(Vector2(-860, 0)).x, sim.from_town(Vector2(780, 0)).x)
		_boats.append({"from": from, "to": Vector2(x, Akin.coast(x) + 46.0), "t": -0.5 * i, "life": randf_range(6.5, 9.0)})

func ruin(h: Object) -> void:
	_falls[h] = _t
	var wide: float = h.rule["radius"]
	var fence: bool = h.rule.has("fence")
	var town := not sim.town.is_empty()
	var ditch := town and fence and int(sim.town["look"]) == 0
	if fence:
		scatter(h.pos + Vector2(0, -8), 4 if ditch else 9, 1.0, ["stone"] if town else ["wood"], 26.0, -h.inward * 40.0)
	else:
		scatter(h.pos + Vector2(0, -wide * 0.3), 22 if h.rule.has("chief") else 13, 1.0 + wide / 120.0, ["stone", "tile", "tile", "wood"] if town else ["wood", "cloth"], wide * 0.6)
		# A wall of dust rolls out over the streets.
		var n := 12 if not lean() else 6
		for i in n:
			var way := Vector2.from_angle(TAU * i / n + randf() * 0.4) * Vector2(1.0, 0.55)
			air.puff(h.pos + way * wide * 0.5, way * wide * randf_range(0.9, 1.5), wide * 0.3, wide * randf_range(0.7, 1.0), Color(0.72, 0.65, 0.54, 0.5), randf_range(1.3, 2.2), randf_range(0.0, 0.3))
	if h.rule.has("chief") or h.kind == "baruthane" or h.kind == "barut":
		ring(h.pos, wide * 0.6, wide * 3.4, Color(1.0, 0.88, 0.62, 0.75), 0.55)

## A house of the neighbourhood sinks into its dust.
func hut_down(h: Object) -> void:
	scatter(h.pos + Vector2(0, -h.high * 0.3), 7, 0.8, ["tile", "tile", "stone", "wood"], h.wide * 0.4)
	for i in 6 if not lean() else 3:
		var way := Vector2.from_angle(TAU * i / 6.0 + randf()) * Vector2(1.0, 0.55)
		air.puff(h.pos + way * h.wide * 0.3 + Vector2(0, -h.high * 0.2), way * h.wide * randf_range(0.7, 1.3) + Vector2(0, -8), h.wide * 0.35, h.wide * randf_range(0.7, 1.0), Color(0.72, 0.65, 0.54, 0.55), randf_range(1.1, 1.9), randf_range(0.0, 0.2))
	pour_out(h.pos, 2)

## People burst out of a house and make for the nearest street.
func pour_out(at: Vector2, many: int) -> void:
	if _streets.is_empty() or sim.over:
		return
	var best := 0
	var near := INF
	var d := 0.0
	for i in _streets.size():
		var line := _streets[i]
		var run := 0.0
		for k in line.size():
			if k > 0:
				run += line[k].distance_to(line[k - 1])
			var far := line[k].distance_squared_to(at)
			if far < near:
				near = far
				best = i
				d = run
	for i in many:
		if folk.size() >= (MOST_FOLK if not lean() else 36):
			return
		var s := Soul.new()
		s.who = randi() % RUNNERS
		s.street = best
		s.d = clampf(d + randf_range(-14.0, 14.0), 0.0, _lengths[best])
		s.side = randf_range(-5.0, 5.0)
		s.phase = randf()
		s.home = randf_range(7.0, 16.0)
		s.flees = true
		s.spot = at
		s.from = at + Vector2(randf_range(-8, 8), randf_range(2, 8))
		s.pos = s.from
		s.speed = _haste(s)
		_turn_from(s)
		folk.append(s)

func _haste(s: Soul) -> float:
	return randf_range(36.0, 52.0) * (0.7 if s.who == DONKEY else 1.0) * (0.86 if s.who in YOUNG else 1.0)

## Along his street, away from the danger.
func _turn_from(s: Soul) -> void:
	var line := _streets[s.street]
	var on := Life._at(line, minf(s.d + 16.0, _lengths[s.street])).distance_to(s.spot)
	var off := Life._at(line, maxf(s.d - 16.0, 0.0)).distance_to(s.spot)
	if absf(on - off) > 3.0:
		s.way = 1.0 if on > off else -1.0

func scatter(at: Vector2, many: int, power: float, kinds: Array, wide := 6.0, push := Vector2.ZERO) -> void:
	if lean():
		many /= 2
	for i in many:
		if bits.size() >= MOST_BITS:
			return
		var kind: String = kinds[randi() % kinds.size()]
		var way := Vector2.from_angle(randf() * TAU) * Vector2(1.0, 0.6)
		var long := randf_range(3.0, 6.5)
		bits.append({"at": at + way * randf() * wide, "v": way * randf_range(25.0, 85.0) * power + push * randf(), "z": randf_range(4.0, 26.0), "vz": randf_range(70.0, 190.0) * sqrt(power),
			"a": randf() * TAU, "spin": randf_range(-11.0, 11.0), "size": Vector2(long * (2.2 if kind == "wood" else 1.0), long * (0.5 if kind == "wood" else 0.75)), "color": BITS[kind][randi() % 3], "t": 0.0, "life": randf_range(2.6, 4.5)})

func ring(at: Vector2, from: float, to: float, color: Color, life: float) -> void:
	_rings.append({"at": at, "from": from, "to": to, "color": color, "t": 0.0, "life": life})

func blast(at: Vector2, big: float) -> void:
	scatter(at, int(4 * big), 0.8 + big * 0.3, ["stone", "wood"])
	ring(at, 8.0 * big, 52.0 * big, Color(1.0, 0.93, 0.78, 0.5), 0.3)

## Whoever falls to a shell is thrown by it.
func toss(m: Object, from: Vector2, power: float) -> void:
	var way: Vector2 = (m.pos - from).normalized() if m.pos != from else Vector2.from_angle(randf() * TAU)
	_tosses[m] = [_t, way * Vector2(1.0, 0.6) * randf_range(16.0, 34.0) * power * sqrt(small), randf_range(20.0, 42.0) * power * sqrt(small)]

func sparks(at: Vector2) -> void:
	if _sparks.size() < 40:
		_sparks.append({"at": at, "t": 0.0, "a": randf() * TAU})

func arrow(at: Vector2) -> void:
	_arrows.append({"at": at + Vector2(randf_range(-9, 9), randf_range(-4, 8)) * small, "lean": randf_range(-0.5, 0.5), "t": 0.0})
	if _arrows.size() > 70:
		_arrows.pop_front()

func plunder(from: Vector2, many := 12) -> void:
	for i in many:
		coins.append({"from": from + Vector2(randf_range(-16, 16), randf_range(-12, 12)), "t": -0.05 * i, "bow": randf_range(-70, 70)})

func rejoice(seconds: float) -> void:
	_show = seconds
	_to_fire = 0.3

# --- Time -------------------------------------------------------------------------------------

## sky: the part of the field on the screen, for the fireworks. True when a rocket bursts.
func step(delta: float, sky: Rect2) -> bool:
	_t += delta
	_blazes = _find_blazes()
	for b in bits:
		b["t"] += delta
		if b["z"] <= 0.0 and absf(b["vz"]) < 20.0:
			continue
		b["vz"] -= GRAVITY * delta
		b["z"] += b["vz"] * delta
		b["at"] += b["v"] * delta
		b["a"] += b["spin"] * delta
		if b["z"] <= 0.0:
			b["z"] = 0.0
			b["vz"] = -b["vz"] * 0.34
			b["v"] *= 0.45
			b["spin"] *= 0.4
			if b["vz"] < 20.0:
				b["vz"] = 0.0
	bits = _alive(bits, delta, false)
	_sparks = _alive(_sparks, delta)
	_rings = _alive(_rings, delta)
	fireworks = _alive(fireworks, delta)
	coins = _alive(coins, delta)
	for a in _arrows:
		a["t"] += delta
	for b in _boats:
		b["t"] += delta
	_run(delta)
	if _show > 0.0:
		_show -= delta
		_to_fire -= delta
		if _to_fire <= 0.0:
			_to_fire = randf_range(0.35, 0.8)
			var tone: Color = [Color("ffd87a"), Color("ff8a5c"), Color("fff1cf"), Color("ffb0a0")][randi() % 4]
			fireworks.append({"at": sky.position + Vector2(randf_range(0.12, 0.88), randf_range(0.18, 0.68)) * sky.size, "t": 0.0, "life": 1.9, "color": tone, "size": sky.size.x * randf_range(0.15, 0.24), "wide": sky.size.x / 430.0, "turn": randf() * TAU})
			return true
	return false

func _alive(list: Array, delta: float, older := true) -> Array:
	if older:
		for x in list:
			x["t"] += delta
	return list.filter(func(x): return x["t"] < x.get("life", 1.0))

func _place(s: Soul) -> void:
	var line := _streets[s.street]
	var at := Life._at(line, s.d) + Vector2(s.side, s.side * 0.5)
	_move(s, at)

func _move(s: Soul, at: Vector2) -> void:
	var way := at - s.pos
	if way.length_squared() > 0.0004:
		if absf(way.x) > 0.02:
			s.flip = way.x < 0.0
		s.back = way.y < -0.3 * absf(way.x)
	s.pos = at

func _run(delta: float) -> void:
	if _panic >= 0.0:
		_panic += delta
	for s in folk:
		s.step += s.speed * delta
		if _panic >= 0.0:
			s.look -= delta
			if s.look <= 0.0:
				s.look = randf_range(0.35, 0.6)
				_look_back(s)
			if sim.over or s.home < 0.0:
				s.fade -= delta * (2.0 if s.home < 0.0 else 0.7)
		if s.from != Vector2.INF:
			# Out of the door, straight to the street.
			var to := Life._at(_streets[s.street], s.d) + Vector2(s.side, s.side * 0.5)
			_move(s, s.pos.move_toward(to, s.speed * delta))
			if s.pos.distance_to(to) < 1.0:
				s.from = Vector2.INF
			continue
		s.d += s.speed * s.way * delta
		if s.d <= 0.0 or s.d >= _lengths[s.street]:
			s.d = clampf(s.d, 0.0, _lengths[s.street])
			if _panic < 0.0 or not _turn_corner(s):
				s.way = -s.way
				if _panic >= 0.0 and randf() < 0.5:
					s.home = -1.0   # a door at the end of the lane
		_place(s)
	if _panic >= 0.0:
		folk = folk.filter(func(s): return s.fade > 0.0)

## Who is behind him? Close: run on. Nobody near for a while: catch your breath, find a door.
func _look_back(s: Soul) -> void:
	var near := FAR
	for m in sim.men:
		if m.side == 0 and m.out < 0.0:
			var d := absf(m.pos.x - s.pos.x) + absf(m.pos.y - s.pos.y)
			if d < near:
				near = d
				s.spot = m.pos
	if near < NEAR:
		if not s.flees:
			s.flees = true
			s.speed = _haste(s)
		if s.from == Vector2.INF and near < NEAR * 0.6:
			_turn_from(s)
	elif near >= FAR:
		s.home -= 0.5
		if s.flees and _panic > 6.0 and randf() < 0.15:
			s.speed *= 0.8

## On into the next street that begins here, away from the danger if there is a choice.
func _turn_corner(s: Soul) -> bool:
	var best := -1
	var way := 1.0
	var far := -INF
	for i in _streets.size():
		if i == s.street:
			continue
		for end in 2:
			var line := _streets[i]
			if line[0 if end == 0 else -1].distance_to(s.pos) < 14.0:
				var d := line[-1 if end == 0 else 0].distance_to(s.spot) if s.spot != Vector2.INF else randf()
				if d > far:
					far = d
					best = i
					way = 1.0 if end == 0 else -1.0
	if best < 0:
		return false
	s.street = best
	s.d = 0.0 if way > 0.0 else _lengths[best]
	s.way = way
	return true

# --- Drawing ----------------------------------------------------------------------------------

func _sinks(h: Object) -> float:
	return 1.9 if h.rule.has("chief") else (0.55 if h.rule.has("fence") else 1.05)

## 0..1 while a house goes down, 1 once it lies there.
func gone(h: Object) -> float:
	return clampf((_t - float(_falls.get(h, -99.0))) / _sinks(h), 0.0, 1.0)

## The house itself, a little lower with every moment. r: its picture on the field.
func draw_sinking(on: CanvasItem, tex: Texture2D, r: Rect2, h: Object) -> void:
	var u := gone(h)
	var keep := 1.0 - 0.92 * u * u
	# It goes down into its own middle, not over its doorstep.
	var foot := lerpf(r.end.y, h.pos.y + r.size.y * 0.06, u)
	on.draw_set_transform(Vector2(r.get_center().x + sin(_t * 63.0) * 1.8 * (1.0 - u), foot), 0.13 * u * u * (1.0 if h.n % 2 else -1.0))
	# The ground swallows it along the lines of its own footing, and the edge is soft.
	var w := r.size.x * 0.5
	var top := -r.size.y * keep
	var side := maxf(top, -w * 0.56)
	var soft := minf(16.0, r.size.x * 0.08) * minf(1.0, u * 8.0)
	# Nothing is left to draw once the soft edge reaches the top.
	soft = minf(soft, side - top - 0.5)
	if -soft <= top + 1.0:
		on.draw_set_transform(Vector2.ZERO)
		return
	var tone := Color(0.66, 0.62, 0.58, clampf((1.0 - u) * 3.0, 0.0, 1.0))
	var none := Color(tone, 0.0)
	var uv := func(p: Vector2) -> Vector2: return Vector2(p.x / r.size.x + 0.5, clampf((p.y - top) / r.size.y, 0.0, 1.0))
	var body := PackedVector2Array([Vector2(-w, top), Vector2(w, top), Vector2(w, side - soft), Vector2(0, -soft), Vector2(-w, side - soft)])
	var parts := [[body, [tone, tone, tone, tone, tone]]]
	if soft > 0.5:
		for x: float in [-w, w]:
			parts.append([PackedVector2Array([Vector2(x, side - soft), Vector2(0, -soft), Vector2.ZERO, Vector2(x, side)]), [tone, tone, none, none]])
	for part in parts:
		var map := PackedVector2Array()
		for p in part[0]:
			map.append(uv.call(p))
		on.draw_polygon(part[0], PackedColorArray(part[1]), map, tex)
	on.draw_set_transform(Vector2.ZERO)

## Where a man thrown by a shell is now: [offset, turn].
func thrown(m: Object) -> Array:
	var a: Array = _tosses.get(m, [])
	if a.is_empty():
		return [Vector2.ZERO, 0.0]
	var u := clampf((_t - float(a[0])) / 0.6, 0.0, 1.0)
	return [(a[1] as Vector2) * u - Vector2(0, 4.0 * u * (1.0 - u) * float(a[2])), sin(u * PI) * 1.1 * signf(a[1].x)]

func draw_soul(on: CanvasItem, s: Soul) -> void:
	on.draw_texture_rect(_blot, Rect2(s.pos + Vector2(-6, -3), Vector2(13.5, 6)), false, Color(0.05, 0.04, 0.02, 0.5 * s.fade))
	on.draw_set_transform(s.pos, 0.0, Vector2(-FOLK_MAN if s.flip else FOLK_MAN, FOLK_MAN))
	var runs := s.flees and s.who != DONKEY
	var tall := FOLK_CELL.y * FOLK_MAN * 0.8
	var col := int((s.step / (tall * (1.15 if runs else 0.62)) + s.phase) * Life.STEPS) % Life.STEPS
	var cell := Vector2(col + (Life.STEPS if runs and s.back else 0), s.who)
	on.draw_texture_rect_region(FLIGHT if runs else FOLK, Rect2(Vector2(-FOLK_CELL.x * 0.5, 4.0 - FOLK_CELL.y), FOLK_CELL), Rect2(cell * FOLK_CELL, FOLK_CELL), Color(1, 1, 1, s.fade))
	on.draw_set_transform(Vector2.ZERO)

## On the ground, under everybody's feet.
func draw_ground(on: CanvasItem) -> void:
	for a in _arrows:
		var fade := clampf(12.0 - a["t"], 0.0, 1.0)
		if fade > 0.0:
			var tail: Vector2 = a["at"] + Vector2(a["lean"] * 9.0, -9.0) * sqrt(small)
			on.draw_line(a["at"], tail, Color(0.29, 0.20, 0.12, fade), 1.5, true)
			on.draw_line(tail, tail.lerp(a["at"], 0.35), Color(0.93, 0.90, 0.82, fade), 2.6, true)
	for r in _rings:
		var u: float = r["t"] / r["life"]
		var wide := lerpf(r["from"], r["to"], 1.0 - (1.0 - u) * (1.0 - u))
		var line := PackedVector2Array()
		for i in 33:
			line.append(r["at"] + Vector2(cos(i * TAU / 32.0), sin(i * TAU / 32.0) / Akin.DEEP) * wide)
		on.draw_polyline(line, Color(r["color"], r["color"].a * (1.0 - u)), 2.0 + 5.0 * (1.0 - u), true)

## Boats under oars and the light on the water.
func draw_sea(on: CanvasItem, fleet: Texture2D) -> void:
	for i in _glints.size():
		var a := sin(_t * (0.7 + 0.05 * (i % 9)) + i * 1.9)
		if a > 0.0:
			var at := _glints[i] + Vector2(sin(_t * 0.21 + i) * 14.0, 0)
			var long := 7.0 + i % 5 * 3.0
			on.draw_line(at - Vector2(long, 0), at + Vector2(long, 0), Color(0.82, 0.94, 0.96, 0.22 * a), 1.6, true)
	var cell: Vector2 = Film.CUT["gemi"][0]
	for b in _boats:
		if b["t"] < 0.0:
			continue
		var u := clampf(b["t"] / b["life"], 0.0, 1.0)
		var at: Vector2 = (b["from"] as Vector2).lerp(b["to"], u * (2.0 - u)) + Vector2(0, sin(_t * 2.6 + b["life"]) * 0.8)
		var speed := 1.0 - u
		for k in 4:
			on.draw_texture_rect(_blot, Rect2(at + Vector2(-9 - k * 2, -1 + k * 7.0 * speed), Vector2(18 + k * 5, 6)), false, Color(0.9, 0.97, 1.0, (0.42 - k * 0.09) * minf(1.0, speed * 3.0)))
		var col := int(_t * 3.2 + b["life"]) % 2 if u < 1.0 else 0
		on.draw_texture_rect_region(fleet, Rect2(at - Vector2(cell.x * 0.5, cell.y - float(Film.CUT["gemi"][1])) * 0.14, cell * 0.14), Rect2(Vector2(col, 0) * cell, cell))

## Everything that burns: [at, width, strength, seed, and true for a house of the ground], the fiercest first.
func _find_blazes() -> Array:
	var out := []
	if quarter:
		for h in quarter.burnt:
			var much := 0.0
			if h.burns():
				much = clampf(h.fire / 2.0, 0.15, 1.0)
			elif h.fell >= 0.0 and h.fire != -1.0:
				much = clampf((14.0 - h.fell) / 6.0, 0.0, 0.8)
			if much > 0.0:
				out.append([h.pos + Vector2(h.wide * (0.16 if h.n % 2 else -0.16), -h.high * (0.42 if h.up() else 0.08)), h.wide * 0.42, much, fposmod(h.n * 0.137, 1.0), true])
	for h in sim.houses:
		if h.rule.has("fence") or h.kind in ["ates", "barut"]:
			continue
		var wide: float = h.rule["radius"]
		if h.up():
			var left: float = h.hp / h.full
			if left < 0.55:
				out.append([h.pos + Vector2(wide * (0.24 if h.n % 2 else -0.24), -wide * 0.42), wide * 0.36, clampf((0.55 - left) * 2.6, 0.25, 1.0), h.n * 0.137])
				if left < 0.3:
					out.append([h.pos + Vector2(wide * (-0.3 if h.n % 2 else 0.3), -wide * 0.25), wide * 0.42, clampf((0.3 - left) * 4.0, 0.2, 1.0), h.n * 0.31])
		elif _falls.has(h):
			var age := _t - float(_falls[h])
			var much := clampf((age - 0.35) / 1.2, 0.0, 1.0) * clampf((BURNS - age) / 9.0, 0.0, 1.0)
			if much > 0.0:
				out.append([h.pos + Vector2(0, wide * 0.05), wide * 0.6, much, h.n * 0.21])
				if wide > 60.0 or age < 9.0:
					out.append([h.pos + Vector2(wide * 0.42, wide * 0.12), wide * 0.38, much * 0.85, h.n * 0.43])
	out.sort_custom(func(a, b): return a[2] * a[1] > b[2] * b[1])
	return out.slice(0, MOST_FLAMES if not lean() else 7)

## Drawn on a canvas with fire.gdshader; low: the houses of the ground, under everybody's feet.
func draw_flames(on: CanvasItem, low := false) -> void:
	for f in _blazes:
		if (f.size() > 4) != low or not _in_view(f[0]):
			continue
		for k in 3:
			# A tall tongue between two low ones, wide enough to lick along the beams.
			var size: Vector2 = Vector2([1.15, 0.9, 0.85][k], [1.5, 1.0, 0.85][k]) * float(f[1]) * (0.45 + 0.55 * float(f[2]))
			var at: Vector2 = f[0] + Vector2([0.0, -0.52, 0.5][k], [0.0, 0.05, 0.1][k]) * float(f[1])
			on.draw_rect(Rect2(at - Vector2(size.x * 0.5, size.y), size), Color(fposmod(f[3] + k * 0.37, 1.0), 0, 0, f[2]))

## The part of the field that is on the screen; nothing given: all of it.
var view := Rect2()

func _in_view(at: Vector2) -> bool:
	return not view.has_area() or view.has_point(at)

## Over everybody: the glow and smoke of the fires, what flies, the rockets.
func draw_sky(on: CanvasItem) -> void:
	for i in 3:
		# Slow clouds draw their shadows over the battle.
		var span := sim.field.x + 900.0
		var at := Vector2(fposmod(_t * 13.0 + i * span / 3.0, span) - 450.0, sim.field.y * (0.2 + 0.27 * i))
		on.draw_texture_rect(_blot, Rect2(at - Vector2(300, 130), Vector2(600, 260)), false, Color(0.02, 0.04, 0.06, 0.15))
	for f in _blazes:
		if not _in_view(f[0]) and not _in_view(f[0] - Vector2(0, 150)):
			continue
		var at: Vector2 = f[0]
		var w: float = f[1]
		var much: float = f[2]
		var glow := w * 1.7 * (0.9 + 0.1 * sin(_t * 12.0 + f[3] * 40.0))
		on.draw_texture_rect(_blot, Rect2(at + Vector2(-glow, -w * 0.5 - glow), Vector2(glow, glow) * 2.0), false, Color(1.0, 0.48, 0.13, 0.26 * much))
		for i in 6:
			var t := fposmod(_t * 0.17 + i / 6.0 + f[3], 1.0)
			var r := w * (0.3 + t * 1.0)
			var up := Vector2(t * t * 90.0 + sin(t * 6.0 + i) * 5.0, -w * 1.1 - t * 150.0)
			var tone := lerpf(0.20, 0.56, sqrt(t))
			air.cloud(on, at + up, r, Color(tone, tone * 0.97, tone * 0.94, 0.7 * sin(minf(t * 1.2 + 0.1, 1.0) * PI) * much), (i * 3 + int(f[3] * 50.0)) % 8)
		for i in 3:
			var t := fposmod(_t * 0.6 + i * 0.33 + f[3], 1.0)
			on.draw_circle(at + Vector2(sin(i * 12.9 + floorf(_t * 0.6 + i * 0.33 + f[3]) * 4.0) * w * 0.5 + t * 16.0, -w - t * 56.0), 1.5 * (1.0 - t) + 0.3, Color(1.0, 0.75 - 0.3 * t, 0.3, (1.0 - t) * much))
	for b in bits:
		if not _in_view(b["at"]):
			continue
		var c: Color = b["color"]
		c.a = clampf((b["life"] - b["t"]) * 2.0, 0.0, 1.0)
		var s: Vector2 = b["size"]
		on.draw_set_transform(b["at"] - Vector2(0, b["z"]), b["a"])
		on.draw_rect(Rect2(-s * 0.5, s), Color(c.darkened(0.35), c.a))
		on.draw_rect(Rect2(-s * 0.5, s * Vector2(1.0, 0.55)), c)
	on.draw_set_transform(Vector2.ZERO)
	for s in _sparks:
		var u: float = s["t"] / 0.2
		if u < 1.0:
			for i in 4:
				var way := Vector2.from_angle(s["a"] + i * 1.7)
				on.draw_line(s["at"] + way * (3.0 + 9.0 * u) * small, s["at"] + way * (6.0 + 13.0 * u) * small, Color(1.0, 0.9, 0.55, 1.0 - u), 1.6 * sqrt(small), true)
	for f in fireworks:
		var u: float = f["t"] / f["life"]
		var open := 1.0 - pow(1.0 - u, 3.0)
		var fade := clampf((1.0 - u) * 1.8, 0.0, 1.0)
		var r: float = f["size"]
		if u < 0.12:
			on.draw_texture_rect(_blot, Rect2(f["at"] - Vector2(r, r) * 0.8, Vector2(r, r) * 1.6), false, Color(f["color"], 1.0 - u * 8.0))
		for i in 26:
			var way := Vector2.from_angle(f["turn"] + i * TAU / 26.0) * (1.0 if i % 2 else 0.66)
			var head: Vector2 = f["at"] + way * r * open + Vector2(0, u * u * r * 0.5)
			var tail: Vector2 = f["at"] + way * r * maxf(0.0, open - 0.16) + Vector2(0, u * u * r * 0.4)
			on.draw_line(tail, head, Color(f["color"], 0.85 * fade), 2.0 * f["wide"], true)
			if u < 0.7 or (i + int(_t * 20.0)) % 3 > 0:
				on.draw_circle(head, 1.8 * f["wide"], Color(f["color"].lightened(0.4), fade))
