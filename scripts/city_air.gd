extends Node2D
## What moves above the roofs: chimney smoke, the sparks of the foundry, waving
## pennants on the wall towers, pigeons round the domes, gulls over the harbour
## and slow cloud shadows. Drawn over the whole town.

const CityWall := preload("res://scripts/city_wall.gd")

## Chimney tops on the 3D models: along the two lanes and up.
const SMOKY := {"tophane": Vector3(-17, -48, 112), "cinihane": Vector3(52, -48, 84), "hamam": Vector3(74, -45, 97), "vakif_dairesi": Vector3(-3, -53, 90), "kahve_degirmeni": Vector3(-59, -52, 124)}
## Flag poles of the 3D models, ground place and height, and how they rise with the tier.
const POLES := {"divan": [Vector3(-114, -161, 238)], "surlar": [Vector3(-71, 25, 126), Vector3(63, 25, 126)]}
const POLE_RISE := {"divan": [1.0, 1.08, 1.16], "surlar": [1.0, 1.23, 1.51]}
## Fire burns before these.
const FORGES := ["tophane", "baruthane"]
## A building rises with its tier (levels 1, 6, 13).
const RISE := [1.0, 1.09, 1.21]
const RED := Color("b8262b")

## Where the wall towers stand: data/city_layout.json, life.towers.
var _towers: Array[Vector2] = []
var _wall := 0
var stage := 0
var _time := 0.0
var _smoke: Array[Vector2] = []
var _sparks: Array[Vector2] = []
var _domes: Array[Vector2] = []
## Flag poles on the roofs: the top of the pole and the length of the cloth.
var _flags: Array = []
var _blot: GradientTexture2D

func _ready() -> void:
	for p in GameData.city_life.get("towers", []):
		_towers.append(Vector2(p[0], p[1]))
	z_index = 2
	_blot = blot()

## A soft round spot: smoke, glow and cloud shadows are made of it.
static func blot() -> GradientTexture2D:
	var spot := GradientTexture2D.new()
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(0.5, 0.0)
	spot.width = 128
	spot.height = 128
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	spot.gradient = g
	return spot

func refresh() -> void:
	_smoke.clear()
	_sparks.clear()
	_domes.clear()
	_flags.clear()
	_wall = CityWall.look_of(GameState.building_level("surlar"))
	for g in GameData.growth:
		if g[0] == "mescit" and int(g[3]) <= GameState.building_level("divan"):
			_domes.append(Vector2(g[1], g[2]))
	for p in GameData.plots:
		var id := GameState.building_of(p["id"])
		if id in FORGES and GameState.level_of(p["id"]) > 0:
			_sparks.append(Vector2(p["pos"]) + Vector2(0, -18))
		var level := GameState.level_of(p["id"])
		if level > 0 and POLES.has(id):
			var tier := GameData.tier_for_level(level)
			for pole in POLES[id]:
				var foot := Vector2(pole.x, pole.y) if id == "surlar" else Vector2(pole.x - pole.y, pole.x + pole.y) * 0.7071
				_flags.append([Vector2(p["pos"]) + foot * Vector2(1.0, 0.58) - Vector2(0, pole.z * POLE_RISE[id][tier] * 0.815), 40.0 if id == "divan" else 30.0])
		if id == "cami" and GameState.level_of(p["id"]) > 0:
			_domes.append(Vector2(p["pos"]))
		if SMOKY.has(id) and GameState.level_of(p["id"]) > 0:
			_smoke.append(Vector2(p["pos"]) + _chimney(SMOKY[id], p["kind"] == "coast", GameData.tier_for_level(GameState.level_of(p["id"]))))

## From the model to the screen; by the sea the building stands straight.
static func _chimney(at: Vector3, straight: bool, tier: int) -> Vector2:
	var foot := Vector2(at.x, at.y) if straight else Vector2(at.x - at.y, at.x + at.y) * 0.7071
	return foot * Vector2(1.0, 0.58) - Vector2(0, at.z * 0.815 * RISE[tier])

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()

func _puff(at: Vector2, r: float, tint: Color) -> void:
	draw_texture_rect(_blot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)

func _draw() -> void:
	# Cloud shadows cross the land in a minute or two.
	for i in 3:
		var at := Vector2(fposmod(_time * (11.0 + i * 3.0) + i * 740.0, 3800.0) - 1900.0, -900.0 + i * 620.0)
		for k in 3:
			var size := Vector2(420.0 - k * 60.0, 190.0 - k * 22.0)
			draw_texture_rect(_blot, Rect2(at + Vector2(k * 170.0 - 200.0, k % 2 * 46.0) - size * 0.5, size), false, Color(0.02, 0.08, 0.12, 0.13))
	for s in _smoke.size():
		for i in 5:
			var t := fposmod(_time * 0.22 + i * 0.2 + s * 0.37, 1.0)
			var drift := Vector2(sin(t * 5.0 + s) * 5.0 + t * 26.0, -t * 74.0)
			_puff(_smoke[s] + drift, 7.0 + t * 17.0, Color(0.93, 0.93, 0.95, 0.5 * sin(t * PI)))
	for s in _sparks.size():
		# The furnace breathes: a warm glow and a few sparks that rise and die.
		_puff(_sparks[s] + Vector2(0, 12), 26.0 + 5.0 * sin(_time * 5.0 + s) + 3.0 * sin(_time * 13.0), Color(1.0, 0.55, 0.18, 0.30))
		for i in 7:
			var t := fposmod(_time * 0.55 + i * 0.143, 1.0)
			var turn := floorf(_time * 0.55 + i * 0.143) + i * 5.0
			draw_circle(_sparks[s] + Vector2(sin(turn * 12.9) * 20.0 * t + sin(t * 9.0 + i) * 3.0, -58.0 * t), 1.9 * (1.0 - t) + 0.4, Color(1.0, 0.78 - 0.3 * t, 0.3, 1.0 - t), true, -1.0, true)
	if _wall >= 2:
		for i in _towers.size():
			_pennant(_towers[i] + Vector2(0, 0 if _wall == 3 else CityWall.LOWER_WALK), i * 1.3)
	for i in _flags.size():
		draw_colored_polygon(cloth(_flags[i][0], _flags[i][1], _flags[i][1] * 0.5, _time * 3.6 + i * 1.7), RED)
	for i in _domes.size():
		_pigeons(_domes[i], i)
	for i in 4:
		_gull(i)

func _pennant(foot: Vector2, phase: float) -> void:
	var top := foot + Vector2(0, -46)
	draw_line(foot, top, Color("4a3a2a"), 3.0, true)
	draw_colored_polygon(cloth(top, 34.0, 17.0, _time * 4.2 + phase), RED)
	draw_circle(top, 3.0, Color("e2b456"), true, -1.0, true)

## A pointed flag in the wind: the ripple runs from the pole to the tip.
static func cloth(top: Vector2, length: float, height: float, phase: float) -> PackedVector2Array:
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		var sway := sin(phase - t * 5.2) * height * 0.24 * t
		upper.append(top + Vector2(t * length, height * 0.5 * t + sway))
		lower.append(top + Vector2(t * length, height * (1.0 - 0.49 * t) + sway))
	lower.reverse()
	upper.append_array(lower)
	return upper

## Pigeons that rise from the square of a mosque, circle over its dome and settle.
func _pigeons(centre: Vector2, which: int) -> void:
	var round_ := fposmod(_time / 26.0 + which * 0.41, 1.0)
	if round_ > 0.62:
		return   # they sit in the courtyard
	var up := sin(clampf(round_ / 0.62, 0.0, 1.0) * PI)
	for i in 9:
		var a := _time * 1.05 + i * 0.16 + sin(i * 2.3) * 0.5
		var r := Vector2(74.0 + (i % 3) * 9.0, 30.0 + (i % 4) * 4.0) * (0.35 + 0.65 * up)
		var at := centre + Vector2(cos(a) * r.x, sin(a) * r.y - 34.0 - 74.0 * up - (i % 5) * 5.0)
		var beat := sin(_time * 17.0 + i * 1.9) * 3.4
		var tint := Color(0.93, 0.94, 0.96, minf(1.0, up * 4.0)) if i % 3 else Color(0.60, 0.64, 0.71, minf(1.0, up * 4.0))
		draw_polyline(PackedVector2Array([at + Vector2(-4.6, -beat), at, at + Vector2(4.6, -beat)]), tint, 2.0, true)

## A gull: two curved wings and a small body on a wide loop over the bay.
func _gull(i: int) -> void:
	var a := _time * (0.10 + 0.02 * (i % 3)) + i * 1.7
	var at := Vector2(cos(a) * (480.0 + i * 90.0), 1190.0 + sin(a * 1.7 + i) * 90.0)
	var beat := sin(_time * 6.0 + i * 2.1) * (0.35 + 0.65 * maxf(0.0, sin(_time * 0.8 + i)))
	gull(self, at, sin(a) * 0.25, 0.8 + 0.1 * (i % 3), beat)

static func gull(on: CanvasItem, at: Vector2, tilt: float, size: float, beat: float) -> void:
	on.draw_set_transform(at, tilt, Vector2.ONE * size)
	for side in [-1.0, 1.0]:
		var front := PackedVector2Array()
		var back := PackedVector2Array()
		for k in 7:
			var t := k / 6.0
			var p := Vector2(side * t * 15.0, -sin(t * PI * 0.62) * (3.5 + 3.5 * beat) + t * t * 2.5)
			front.append(p)
			back.append(p + Vector2(0, 3.4 * (1.0 - t)))
		back.reverse()
		front.append_array(back)
		on.draw_colored_polygon(front, Color("fbf8ef"))
		on.draw_line(front[5], front[6], Color("6b7480"), 1.6, true)
	on.draw_set_transform(at, tilt, Vector2(0.55, 1.0) * size)
	on.draw_circle(Vector2(0, 1.6), 3.6, Color("ffffff"), true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO)
