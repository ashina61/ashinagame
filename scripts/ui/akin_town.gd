extends RefCounted
## The neighbourhood round the named buildings of a town under attack: its houses and the shops on
## the quay catch fire, burn and come down. They are part of the picture of the ground; which point
## belongs to which house stands in assets/map/akin/sehir_ev_*.png, the places in data/akin_evler.json
## (tools/gorsel/sehir3d/yikik_oyuna.py), the drawing in akin_ground.gdshader. Only for the eye: no
## worth, no loot, and the battle does not know of it.

const Akin := preload("res://scripts/core/akin.gd")
const DIR := "res://assets/map/akin/"
const STATES := 1024
## No town burns down to the last house.
const MOST_DOWN := 0.6
const MOST_FIRES := 14
const SINKS := 0.9
## A soldier with a torch looks round every so often.
const LOOKS := 0.5

class Hut:
	var n: int
	var pos: Vector2
	var wide: float
	var high: float
	var hp := 1.0
	var fire := -1.0     # since it burns
	var last := 7.0      # and how long it can stand that
	var fell := -1.0     # since it came down
	func up() -> bool: return fell < 0.0
	func burns() -> bool: return fire >= 0.0 and fell < 0.0

## A house caught fire or came down: the people run out of it.
signal lit(h: Hut)
signal down(h: Hut)

var sim: Akin
var huts: Array[Hut] = []
var fallen := 0
## The left and the right half of the town, and the country round it (scripts/town_ground.gd).
var paints: Array[ShaderMaterial] = []
var _state: ImageTexture
var _bytes := PackedByteArray()
var _look := 0.0
var _live: Array[Hut] = []     # whose picture still changes
var burnt: Array[Hut] = []     # all that ever caught fire
var _due: Array = []           # [seconds left, hut, how hard]

func setup(battle: Akin, stage: int) -> void:
	sim = battle
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/akin_evler.json"))
	var small := float(Akin.rules()["town"]["scale"])
	stage = clampi(stage, 1, 3)
	var tall: float = GameData.town_size.y
	_bytes.resize(STATES * 3)
	var all: Array = plan["houses"]
	for i in all.size():
		var p: Array = all[i]
		if int(p[4]) > stage:
			continue
		var h := Hut.new()
		h.n = i
		h.wide = float(p[2]) * small
		h.high = float(p[3]) * small
		h.pos = sim.from_town(Vector2(p[0], float(p[1]) - float(p[2]) * 0.27))
		_bytes[i * 3 + 2] = clampi(roundi(float(p[3]) / tall * 255.0), 1, 255)
		huts.append(h)
	_state = ImageTexture.create_from_image(_image())
	for i in 3:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://scripts/ui/akin_ground.gdshader")
		paint.set_shader_parameter("ruins", load(DIR + "sehir_yikik.webp"))
		paint.set_shader_parameter("who", load(DIR + "sehir_ev_%d.png" % stage))
		paint.set_shader_parameter("state", _state)
		paint.set_shader_parameter("span", Vector2(float(plan["top"]) / tall + 0.5, float(plan["bottom"]) / tall + 0.5))
		preload("res://scripts/town_ground.gd").place(paint, i if i < 2 else -1)
		paints.append(paint)

func _image() -> Image:
	return Image.create_from_data(STATES, 1, false, Image.FORMAT_RGB8, _bytes)

func _room() -> bool:
	return fallen + _live.filter(func(h): return h.burns()).size() < huts.size() * MOST_DOWN

# --- What does them harm ------------------------------------------------------------------------

func light(h: Hut) -> void:
	if h.up() and h.fire < 0.0 and _room() and _live.filter(func(o): return o.burns()).size() < MOST_FIRES:
		h.fire = 0.0
		h.last = randf_range(5.0, 10.0)
		_live.append(h)
		if not h in burnt:
			burnt.append(h)
		lit.emit(h)

func hit(h: Hut, hard: float) -> void:
	if not h.up():
		return
	h.hp -= hard
	if h.hp <= 0.0 and _room():
		_fall(h)
	else:
		light(h)

func _fall(h: Hut) -> void:
	h.fell = 0.0
	fallen += 1
	if not h in _live:
		_live.append(h)
		if not h in burnt:
			burnt.append(h)
	down.emit(h)

## A shell or a keg of powder; r: as far as it reaches on the field.
func blast(at: Vector2, r: float) -> void:
	for h in huts:
		var d := Akin.far(h.pos, at)
		if h.up() and d < r + h.wide * 0.4:
			hit(h, randf_range(0.45, 1.1) * (1.0 if d < r * 0.6 else 0.6))

## A great building came down beside them.
func quake(at: Vector2, r: float, much: float) -> void:
	for h in huts:
		var d := Akin.far(h.pos, at)
		if h.up() and d < r * 1.5 and randf() < much:
			_due.append([randf_range(0.15, 0.9) + d / 260.0, h, randf_range(0.5, 1.3) if d < r else 0.3])

## Soldiers in the lanes carry torches; what burns sets its neighbours alight.
func _look_round() -> void:
	for m in sim.men:
		if m.side == 0 and m.out < 0.0 and randf() < 0.11 and sim.inside(m.pos):
			var best: Hut = null
			var far := 44.0
			for h in huts:
				var d := absf(h.pos.x - m.pos.x) + absf(h.pos.y - m.pos.y) * 1.5
				if d < far and h.up() and h.fire < 0.0:
					far = d
					best = h
			if best:
				light(best)
	for b in _live.duplicate():
		if b.burns() and b.fire > 3.0 and randf() < 0.05:
			for h in huts:
				if h.up() and h.fire < 0.0 and h.pos.distance_squared_to(b.pos) < 48.0 * 48.0:
					light(h)
					break

func step(delta: float) -> void:
	if not sim.over:
		_look += delta
		if _look > LOOKS:
			_look = 0.0
			_look_round()
	for d in _due:
		d[0] -= delta
		if d[0] <= 0.0:
			hit(d[1], d[2])
	_due = _due.filter(func(d): return d[0] > 0.0)
	if _live.is_empty():
		return
	for h in _live:
		if h.up():
			h.fire += delta
			if h.fire > h.last:
				_fall(h)
		else:
			h.fell += delta
		var u := clampf(h.fell / SINKS, 0.0, 1.0)
		_bytes[h.n * 3] = 0 if h.up() else clampi(roundi(u * u * 255.0), 1, 255)
		_bytes[h.n * 3 + 1] = clampi(roundi(clampf(h.fire / h.last, 0.0, 1.0) * 255.0), 0, 255) if h.fire >= 0.0 else 0
	_live = _live.filter(func(h): return h.up() or h.fell < SINKS + 0.2)
	_state.update(_image())
