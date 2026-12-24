extends Node2D
## Fires in the town. After a lost battle at the walls houses and works burn for an hour,
## under an occupier something always smoulders, and now and then a chimney sets a roof
## alight: neighbours come running with buckets, and a tap calls the pump crew.
## Purely visual; the hour of the last sack comes from GameState.burnt_at.

const CityAir := preload("res://scripts/city_air.gd")
const FOLK := preload("res://assets/map/halk/halk.webp")
const CELL := Vector2(112, 128)
const MAN := 0.18
## Seconds of play between two small fires, and how long one burns when nobody taps it.
const CALM := Vector2(150, 320)
const BURNS := 80.0
const DYING := 5.0
## A town this young is spared.
const MIN_DIVAN := 4

signal put_out(at: Vector2)

## {"at", "size", "seed", "small": an accident, "t", "ends", "men"}
var fires: Array = []
var _time := 0.0
var _next := 100.0
var _key := ""
var _blot: Texture2D
var _flames := Node2D.new()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	z_index = 1
	_blot = CityAir.blot()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/fire.gdshader")
	_flames.material = m
	_flames.show_behind_parent = true
	_flames.draw.connect(_draw_flames)
	add_child(_flames)
	_rng.randomize()
	GameState.city_changed.connect(refresh)
	GameState.siege_changed.connect(refresh)
	GameState.army_changed.connect(refresh)
	refresh()

## Houses that stand and works that are built, the places a fire can take.
func _houses() -> Array:
	var divan := GameState.building_level("divan")
	return GameData.growth.filter(func(g): return g[0] == "ev" and int(g[3]) <= divan).map(func(g): return Vector2(g[1], float(g[2]) - 6.0))

func _works() -> Array:
	return GameData.plots.filter(func(p): return p["kind"] == "land" and GameState.level_of(p["id"]) > 0).map(func(p): return Vector2(p.get("art_pos", p["pos"])) + Vector2(0, -34))

## Lights and puts out the fires of war as the town's fate asks.
func refresh() -> void:
	var share := GameState.burning()
	var held: bool = GameState.siege.occupied()
	var key := "%s|%d|%s" % [GameState.city.get("id", ""), int(ceil(share * 4.0)), held]
	if key == _key:
		return
	var moved := not _key.begins_with(String(GameState.city.get("id", "")) + "|")
	_key = key
	if moved:
		for f in fires:
			_dismiss(f)
		fires.clear()
	else:
		for f in fires:
			if not f["small"]:
				_dismiss(f)
		fires = fires.filter(func(f): return f["small"])
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(String(GameState.city.get("id", "")) + str(int(GameState.city.get("burnt_at", 0.0))))
	var houses := _houses()
	var works := _works()
	var many := ceili(share * 4.0)
	for i in many * 2 + (2 if held else 0):
		var from: Array = works if i % 3 == 2 else houses
		if from.is_empty():
			continue
		var at: Vector2 = from[dice.randi() % from.size()]
		if fires.all(func(f): return f["at"].distance_to(at) > 60.0):
			_light(at + Vector2(dice.randf_range(-5, 5), 0), 58.0 if i % 3 == 2 else 34.0, dice.randf(), false)
	queue_redraw()

func _light(at: Vector2, size: float, seed_: float, small: bool) -> Dictionary:
	var f := {"at": at, "size": size, "seed": seed_, "small": small, "t": 0.0, "ends": BURNS if small else INF, "men": []}
	for i in (6 if small else 3):
		var s := Sprite2D.new()
		s.texture = FOLK
		s.region_enabled = true
		var who := (int(seed_ * 97.0) + i * 4) % 10
		if who == 6:
			who = 7
		s.region_rect = Rect2(Vector2(who % 8, who / 8) * CELL, CELL)
		s.centered = false
		s.offset = Vector2(-CELL.x * 0.5, -CELL.y + 4.0)
		s.scale = Vector2.ONE * MAN
		add_child(s)
		f["men"].append(s)
	fires.append(f)
	return f

func _dismiss(f: Dictionary) -> void:
	for s in f["men"]:
		s.queue_free()

## A small fire breaks out; also the admin panel and the tests call it.
func break_out(at := Vector2.INF) -> Dictionary:
	var houses := _houses()
	if at == Vector2.INF:
		if houses.is_empty():
			return {}
		# Where the player looks, if there is a house in sight.
		var seen := get_canvas_transform().affine_inverse() * get_viewport_rect()
		var near := houses.filter(func(h): return seen.grow(-seen.size.x * 0.18).has_point(h))
		at = (near if not near.is_empty() else houses)[_rng.randi() % (near if not near.is_empty() else houses).size()]
	return _light(at, 36.0, _rng.randf(), true)

## A tap on a small fire sends the pump crew. True when there was one.
func tap(viewport_point: Vector2) -> bool:
	var at := get_canvas_transform().affine_inverse() * viewport_point
	for f in fires:
		if f["small"] and f["ends"] - f["t"] > DYING and Rect2(f["at"] + Vector2(-46, -104), Vector2(92, 124)).has_point(at):
			f["ends"] = f["t"] + DYING
			put_out.emit(f["at"])
			return true
	return false

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if Engine.get_process_frames() % 90 == 0:
		refresh()
	_next -= delta
	if _next <= 0.0:
		_next = _rng.randf_range(CALM.x, CALM.y)
		if fires.is_empty() and GameState.building_level("divan") >= MIN_DIVAN:
			break_out()
	for f in fires:
		f["t"] += delta
		_run(f)
		if f["t"] >= f["ends"]:
			_dismiss(f)
	fires = fires.filter(func(f): return f["t"] < f["ends"])
	queue_redraw()
	_flames.queue_redraw()

func _strength(f: Dictionary) -> float:
	return clampf(f["t"] / 3.0, 0.0, 1.0) * clampf((f["ends"] - f["t"]) / DYING, 0.0, 1.0)

## To and fro between the well and the fire: full buckets there, empty ones back.
func _run(f: Dictionary) -> void:
	var men: Array = f["men"]
	for i in men.size():
		var s: Sprite2D = men[i]
		var way := -1.0 if i % 2 else 1.0
		var from: Vector2 = f["at"] + Vector2(way * (74.0 + i * 5.0), 34.0 + i * 3.0)
		var to: Vector2 = f["at"] + Vector2(way * (24.0 + i * 2.0), 13.0 + (i % 3) * 5.0)
		var lap := fposmod(_time * 0.16 + i * 0.31 + f["seed"], 1.0)
		var there := smoothstep(0.0, 0.40, lap) if lap < 0.55 else 1.0 - smoothstep(0.62, 1.0, lap)
		s.position = from.lerp(to, there)
		var going := lap < 0.40 or lap > 0.62
		s.flip_h = (way > 0.0) == (lap < 0.55)
		var step := _time * 11.0 + i * 2.0
		s.rotation = sin(step) * 0.09 if going else 0.0
		s.offset.y = -CELL.y + 4.0 - (absf(sin(step)) * 8.0 if going else 0.0)
		s.modulate.a = clampf(f["t"], 0.0, 1.0) * clampf(f["ends"] - f["t"], 0.0, 1.0)
		s.set_meta("throws", clampf((lap - 0.42) / 0.12, 0.0, 1.0) if lap > 0.42 and lap < 0.54 else -1.0)

func _puff(at: Vector2, r: float, tint: Color) -> void:
	draw_texture_rect(_blot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)

func _draw_flames() -> void:
	for f in fires:
		var much := _strength(f)
		var w: float = f["size"]
		for k in 3:
			var part := Vector2([0.0, -0.52, 0.5][k] * w, [0.0, 4.0, 6.0][k])
			var size := Vector2(w * [1.0, 0.72, 0.66][k], w * [1.75, 1.15, 1.0][k]) * (0.35 + 0.65 * much)
			_flames.draw_rect(Rect2(f["at"] + part - Vector2(size.x * 0.5, size.y), size), Color(fposmod(f["seed"] + k * 0.37, 1.0), 0, 0, much))

func _draw() -> void:
	for f in fires:
		var much := _strength(f)
		var at: Vector2 = f["at"]
		var w: float = f["size"]
		var flicker := 0.85 + 0.15 * sin(_time * 11.0 + f["seed"] * 30.0) * sin(_time * 7.3)
		_puff(at + Vector2(0, -w * 0.35), w * 1.9 * flicker, Color(1.0, 0.46, 0.12, 0.24 * much))
		# A leaning column of smoke, black at the root and grey above.
		for i in 11:
			var t := fposmod(_time * 0.11 + i / 11.0 + f["seed"], 1.0)
			var up := Vector2(t * t * 110.0 + sin(t * 6.0 + i + f["seed"] * 9.0) * 7.0, -w * 0.8 - t * 230.0)
			var tone := lerpf(0.12, 0.50, sqrt(t))
			_puff(at + up, w * (0.36 + t * 1.15), Color(tone, tone * 0.97, tone * 0.95, 0.66 * sin(minf(t * 1.25 + 0.12, 1.0) * PI) * much))
		for i in 6:
			var t := fposmod(_time * 0.5 + i * 0.167 + f["seed"], 1.0)
			draw_circle(at + Vector2(sin(i * 12.9 + floorf(_time * 0.5 + i * 0.167)) * w * 0.5 + t * 20.0, -w - t * 70.0), 1.5 * (1.0 - t) + 0.3, Color(1.0, 0.75 - 0.3 * t, 0.3, (1.0 - t) * much))
		for s in f["men"]:
			var th: float = s.get_meta("throws", -1.0)
			if th >= 0.0:
				var a: Vector2 = s.position + Vector2(0, -14)
				for k in 5:
					var u := clampf(th * 1.3 - k * 0.07, 0.0, 1.0)
					var p := a.lerp(at + Vector2(0, -12), u) - Vector2(0, 4.0 * u * (1.0 - u) * 16.0)
					draw_circle(p, 2.3 - k * 0.3, Color(0.72, 0.88, 1.0, 0.85), true, -1.0, true)
		if f["small"] and f["ends"] - f["t"] > DYING and f["t"] > 1.0:
			_call(at + Vector2(0, -w * 1.75 - 26.0 + sin(_time * 3.0) * 3.0))

## The sign over a small fire: a drop of water on blue enamel.
func _call(at: Vector2) -> void:
	var z := clampf(0.9 / get_global_transform_with_canvas().get_scale().x, 0.75, 2.0)
	draw_circle(at + Vector2(0, 2) * z, 20.0 * z, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_circle(at, 19.0 * z, Color("f3d98f"), true, -1.0, true)
	draw_circle(at, 16.0 * z, Color("1f5f92"), true, -1.0, true)
	var drop := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var r := 7.2 * z
		var p := Vector2(sin(a), -cos(a)) * r
		if p.y < 0.0:
			p = Vector2(p.x * (1.0 + p.y / r * 0.85), p.y * 1.5)
		drop.append(at + p + Vector2(0, 2.0) * z)
	draw_colored_polygon(drop, Color("dff3ff"))
