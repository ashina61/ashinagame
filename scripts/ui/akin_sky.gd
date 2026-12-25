extends Control
## The hour and the weather over an akın (scripts/ui/akin_page.gd): the dark of the night with
## everything that breaks it (torches, windows, fires, guns), rain with thunder, morning fog.
## The dark is a small picture laid over the field that only takes light away; where a lamp
## burns it takes nothing, so the ground there keeps its own colours. By a clear day it does nothing.

const Akin := preload("res://scripts/core/akin.gd")
const NIGHT := Color(0.32, 0.38, 0.61)
const WET := Color(0.70, 0.76, 0.84)
const MIST := Color(0.86, 0.89, 0.92)
const WARM := Color(1.0, 0.70, 0.34)
## The picture of the dark is so many times smaller than the screen.
const COARSE := 5.0
const DROPS := 120

signal thunder

var sim: Akin
var world: Control            # where the field lies on the page
var show_: Object             # akin_show.gd: what burns
var small := 1.0
var _blot: Texture2D = preload("res://scripts/city_air.gd").blot()
var _view := SubViewport.new()
var _dark := ColorRect.new()
var _lamps := Node2D.new()
var _shade := TextureRect.new()
var _glow := Control.new()
var _veil := Control.new()
var _flashes: Array = []      # {"at", "r", "t", "life"}
var _t := 0.0
var _strike := -1.0           # since the lightning
var _next := 5.0
var _roll := -1.0             # until its thunder is heard
var lamps: Array = []         # those of the camps, the same way
var _lights: Array = []       # [at, radius, strength], in units of the field

func setup(battle: Akin, field: Control, live: Object, size_of_men: float) -> void:
	sim = battle
	world = field
	show_ = live
	small = size_of_men
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_view.add_child(_dark)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_lamps.material = add
	_lamps.draw.connect(_draw_lamps)
	_view.add_child(_lamps)
	var mul := CanvasItemMaterial.new()
	mul.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_shade.material = mul
	_shade.texture = _view.get_texture()
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	_veil.draw.connect(_draw_veil)
	for c: Control in [_shade, _glow, _veil]:
		c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		c.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(c)
	look()

## The hour was changed, or the page has opened.
func look() -> void:
	var on := sim.night or sim.air != ""
	_shade.visible = on
	_glow.visible = sim.night
	_veil.visible = sim.air != ""
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED

func light() -> Color:
	var tone := Color.WHITE
	if sim.night:
		tone *= NIGHT
	if sim.air == "yagmur":
		tone *= WET if not sim.night else Color(0.90, 0.92, 0.96)   # the dark is dark enough
	elif sim.air == "sis":
		tone *= MIST
	return tone

func flash(at: Vector2, r: float) -> void:
	if sim.night:
		_flashes.append({"at": at, "r": r, "t": 0.0, "life": 0.35})

func step(delta: float, part: float) -> void:
	_t += delta
	for f in _flashes:
		f["t"] += delta
	_flashes = _flashes.filter(func(f): return f["t"] < f["life"])
	if sim.air == "yagmur":
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(9.0, 19.0)
			_strike = 0.0
			_roll = randf_range(0.3, 1.1)
		if _strike >= 0.0:
			_strike += delta
			if _strike > 0.7:
				_strike = -1.0
		if _roll > 0.0:
			_roll -= delta
			if _roll <= 0.0:
				thunder.emit()
	if not _shade.visible:
		return
	_view.size = Vector2i(maxi(8, ceili(size.x / COARSE)), maxi(8, ceili(size.y / COARSE)))
	_dark.size = _view.size
	_dark.color = light().lerp(Color(0.92, 0.96, 1.0), bolt())
	if sim.night:
		_find_lights(part)
		_lamps.queue_redraw()
		_glow.queue_redraw()
	_veil.queue_redraw()

## 0..1: how bright the lightning is; it flickers twice.
func bolt() -> float:
	if _strike < 0.0:
		return 0.0
	return maxf(clampf(1.0 - _strike / 0.12, 0.0, 1.0), 0.8 * clampf(1.0 - absf(_strike - 0.24) / 0.14, 0.0, 1.0))

func torch(m: Object) -> bool:
	return m.n % 4 == 0 and m.out < 0.0 and m.seat == null

func _find_lights(part: float) -> void:
	_lights.clear()
	var seen := Rect2(-world.position / world.scale, size / world.scale).grow(140.0)
	var town: bool = not sim.town.is_empty()
	for m in sim.men:
		if torch(m) and seen.has_point(m.pos):
			var at: Vector2 = m.seen_from.lerp(m.seen, part) - Vector2(0, sim.rise(m))
			_lights.append([at, 74.0 if town else 89.0, 0.62 + 0.06 * sin(_t * 9.0 + m.n)])
	for w in sim._waves:
		if (int(w[3].x) + int(w[3].y)) % 4 == 0 and seen.has_point(w[3]):
			_lights.append([w[3], 74.0, 0.6 + 0.06 * sin(_t * 9.0 + w[3].x)])
	for h in sim.houses:
		if not h.up() or not seen.has_point(h.pos):
			continue
		if h.kind == "ates":
			_lights.append([h.pos, 190.0, 0.85 + 0.08 * sin(_t * 11.0)])
		elif h.rule.has("fence"):
			if h.rule.has("shot") or h.kind == "surkapi":
				_lights.append([h.pos + Vector2(0, -18), 66.0, 0.5 + 0.05 * sin(_t * 8.0 + h.n)])
		else:
			_lights.append([h.pos + Vector2(0, -12), float(h.rule["radius"]) * (2.7 if h.rule.has("chief") else 1.9), 0.8])
	for l in lamps:
		if seen.has_point(l[0]):
			_lights.append([l[0], l[1], float(l[2]) + 0.05 * sin(_t * 10.0 + l[0].x)])
	for f in show_._blazes:
		_lights.append([f[0], float(f[1]) * 7.0, float(f[2]) * (0.85 + 0.15 * sin(_t * 13.0 + f[3] * 40.0))])
	for s in sim.spells:
		_lights.append([s["at"], float(s["r"]) * 1.3, 0.4])
	if not sim.flag.is_empty() and sim.shown < float(sim.flag["until"]):
		_lights.append([sim.flag["at"], 120.0, 0.6])
	for f in _flashes:
		_lights.append([f["at"], f["r"], 1.0 - float(f["t"]) / float(f["life"])])

func _draw_lamps() -> void:
	_lamps.draw_set_transform(world.position / COARSE, 0.0, world.scale / COARSE)
	for l in _lights:
		var r := Vector2(l[1], float(l[1]) * 0.72)
		_lamps.draw_texture_rect(_blot, Rect2((l[0] as Vector2) - r, r * 2.0), false, Color(1.0, 0.80, 0.52, l[2]))

## The flames of the torches themselves, and a warm haze round the bigger lights.
func _draw_glow() -> void:
	_glow.draw_set_transform(world.position, 0.0, world.scale)
	for l in _lights:
		if float(l[1]) < 90.0:
			continue   # so many torches in a crowd would burn the picture white
		var r := Vector2(l[1], l[1]) * 0.42
		_glow.draw_texture_rect(_blot, Rect2((l[0] as Vector2) - r + Vector2(0, -r.y * 0.3), r * 2.0), false, Color(WARM, 0.13 * float(l[2])))
	for m in sim.men:
		if torch(m):
			_flame(m.pos + Vector2(m.face * -9.0, -46.0) * small - Vector2(0, sim.rise(m)), m.n)
	for w in sim._waves:
		if (int(w[3].x) + int(w[3].y)) % 4 == 0:
			_flame(w[3] + Vector2(-9.0, -46.0) * small, int(w[3].x))

func _flame(at: Vector2, n: int) -> void:
	var s := (7.0 + 1.6 * sin(_t * 17.0 + n)) * maxf(0.55, small)
	_glow.draw_texture_rect(_blot, Rect2(at - Vector2(s, s * 1.4) * 1.6, Vector2(s, s * 1.4) * 3.2), false, Color(1.0, 0.45, 0.12, 0.55))
	_glow.draw_texture_rect(_blot, Rect2(at - Vector2(s, s * 1.5) * 0.6, Vector2(s, s * 1.5) * 1.2), false, Color(1.0, 0.88, 0.55, 0.95))

func _draw_veil() -> void:
	var k := size.x / 600.0
	if sim.air == "sis":
		var light_ := Color(0.88, 0.91, 0.94, 0.20) if not sim.night else Color(0.42, 0.48, 0.60, 0.20)
		for i in 9:
			var wide := (560.0 + i % 3 * 170.0) * k
			var span := size.x + wide * 2.0
			var x := fposmod(_t * (9.0 + i * 2.3) * k + i * span * 0.37, span) - wide
			var y := size.y * (0.08 + 0.105 * i) + sin(_t * 0.2 + i) * 20.0 * k
			_veil.draw_texture_rect(_blot, Rect2(x - wide * 0.5, y - wide * 0.21, wide, wide * 0.42), false, light_)
		return
	var tone := Color(0.80, 0.88, 0.98, 0.34)
	for i in DROPS:
		# Every drop has its own place and pace; the near ones are longer.
		var near := 0.55 + 0.45 * fposmod(i * 0.618, 1.0)
		var fall := fposmod(_t * (2.1 + near) + i * 0.7548, 1.0)
		var x := fposmod(i * 0.5698 + floorf(_t * (2.1 + near) + i * 0.7548) * 0.317, 1.0) * (size.x + 90.0 * k)
		var at := Vector2(x - fall * 80.0 * k, fall * (size.y + 60.0 * k) - 30.0 * k)
		_veil.draw_line(at, at + Vector2(-5.0, 34.0) * near * k, Color(tone, tone.a * near), 1.5 * near * k)
