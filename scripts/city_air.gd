extends Node2D
## What moves above the roofs: chimney smoke, the sparks of the foundry, waving
## pennants on the wall towers, pigeons round the domes, gulls over the harbour
## and slow cloud shadows. Drawn over the whole town.

const Town := preload("res://scripts/town_view.gd")
const CityWall := preload("res://scripts/city_wall.gd")
const Bunting := preload("res://scripts/bunting.gd")
const Sight := preload("res://scripts/sight.gd")
const Sancak := preload("res://scripts/sancak.gd")

## Fire burns before these.
const FORGES := ["tophane", "baruthane"]

## Where the wall towers stand: data/city_layout.json, life.towers.
var _towers: Array[Vector2] = []
var _wall := 0
var stage := 0
var _time := 0.0
var _part := 0.0
var _smoke: Array[Vector2] = []
## Hearths of the quarters: every so many houses one has its fire lit.
var _hearths: Array[Vector2] = []
const HEARTH_OF := 34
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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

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
	_hearths.clear()
	_sparks.clear()
	_domes.clear()
	_flags.clear()
	_wall = CityWall.look_of(Town.building_level("surlar"))
	var houses := 0
	for g in GameData.growth:
		if g[0] == "ev" and int(g[3]) <= Town.building_level("divan"):
			houses += 1
			if houses % HEARTH_OF == 9:
				_hearths.append(Vector2(g[1], float(g[2]) - 24.0))
		if g[0] == "mescit" and int(g[3]) <= Town.building_level("divan"):
			_domes.append(Vector2(g[1], g[2]))
	for p in GameData.plots:
		var id := Town.building_of(p["id"])
		if id in FORGES and Town.level_of(p["id"]) > 0:
			_sparks.append(Vector2(p["pos"]) + Vector2(0, -18))
		var level := Town.level_of(p["id"])
		var straight: bool = p["kind"] == "coast" or id == "surlar"
		if level > 0:
			for top in Sancak.places("poles", id, level, false):
				_flags.append([Vector2(p["pos"]) + Vector2(top[0], top[1]), Vector2(50, 26) if id == "divan" else Vector2(48, 28)])
			for top in Sancak.places("smoke", id, level, straight):
				_smoke.append(Vector2(p["pos"]) + Vector2(top[0], top[1]))
		if id == "cami" and Town.level_of(p["id"]) > 0:
			_domes.append(Vector2(p["pos"]))

func _process(delta: float) -> void:
	_part += delta
	if _part >= Sight.STEP and is_visible_in_tree() and not Sight.covered:
		_time += _part
		_part = 0.0
		queue_redraw()

func _puff(at: Vector2, r: float, tint: Color) -> void:
	draw_texture_rect(_blot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)

## Only what is on the screen; everything of one picture in a row, so that it is drawn at one stroke.
func _draw() -> void:
	var view := Sight.view(self).grow(110.0)
	# Cloud shadows cross the land in a minute or two.
	for i in 3:
		var at := Vector2(fposmod(_time * (11.0 + i * 3.0) + i * 740.0, 3800.0) - 1900.0, -900.0 + i * 620.0)
		for k in 3:
			var size := Vector2(420.0 - k * 60.0, 190.0 - k * 22.0)
			draw_texture_rect(_blot, Rect2(at + Vector2(k * 170.0 - 200.0, k % 2 * 46.0) - size * 0.5, size), false, Color(0.02, 0.08, 0.12, 0.13))
	for s in _smoke.size():
		if not view.has_point(_smoke[s]):
			continue
		for i in 5:
			var t := fposmod(_time * 0.22 + i * 0.2 + s * 0.37, 1.0)
			var drift := Vector2(sin(t * 5.0 + s) * 5.0 + t * 26.0, -t * 74.0)
			_puff(_smoke[s] + drift, 7.0 + t * 17.0, Color(0.93, 0.93, 0.95, 0.5 * sin(t * PI)))
	for s in _hearths.size():
		if not view.has_point(_hearths[s]):
			continue
		# A thin blue thread over the roofs that the wind lays down.
		for i in 4:
			var t := fposmod(_time * 0.13 + i * 0.25 + s * 0.29, 1.0)
			var drift := Vector2(sin(t * 4.0 + s * 1.7) * 3.0 + t * t * 34.0, -t * 46.0)
			_puff(_hearths[s] + drift, 2.6 + t * 9.0, Color(0.86, 0.89, 0.94, 0.42 * sin(t * PI)))
	for s in _sparks.size():
		if not view.has_point(_sparks[s]):
			continue
		# The furnace breathes: a warm glow and a few sparks that rise and die.
		_puff(_sparks[s] + Vector2(0, 12), 26.0 + 5.0 * sin(_time * 5.0 + s) + 3.0 * sin(_time * 13.0), Color(1.0, 0.55, 0.18, 0.30))
		for i in 7:
			var t := fposmod(_time * 0.55 + i * 0.143, 1.0)
			var turn := floorf(_time * 0.55 + i * 0.143) + i * 5.0
			_puff(_sparks[s] + Vector2(sin(turn * 12.9) * 20.0 * t + sin(t * 9.0 + i) * 3.0, -58.0 * t), (1.9 * (1.0 - t) + 0.4) * 1.7, Color(1.0, 0.78 - 0.3 * t, 0.3, 1.0 - t))
	var banner: Dictionary = Town.banner()
	var color: Color = banner["color"]
	var emblem := Sancak.arma(banner["emblem"])
	var all := Bunting.new()
	if _wall >= 2:
		for i in _towers.size():
			if view.has_point(_towers[i]):
				var top := all.pole(_towers[i] + Vector2(0, 0 if _wall == 3 else CityWall.LOWER_WALK), 50.0, 3.0)
				all.fly(top, 44.0, 23.0, _time * 4.2 + i * 1.3, color, emblem)
	for i in _flags.size():
		if view.has_point(_flags[i][0]):
			all.fly(_flags[i][0], _flags[i][1].x, _flags[i][1].y, _time * 3.6 + i * 1.7, color, emblem)
	for i in _domes.size():
		if view.has_point(_domes[i]):
			_pigeons(all, _domes[i], i)
	all.hang(self)
	if view.end.y > 1050.0:
		for i in 4:
			_gull(i)

## Pigeons that rise from the small square of a quarter ("mescit" in the plan), circle over it and settle.
func _pigeons(all: Bunting, centre: Vector2, which: int) -> void:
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
		all.streak(at + Vector2(-4.6, -beat), at, 2.0, tint)
		all.streak(at, at + Vector2(4.6, -beat), 2.0, tint)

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
