extends Node2D
## What moves on the island: waving flags over the towns, smoke from hearths and
## kilns, the bandits' camp fire, boats round the shore, gulls and slow cloud
## shadows.

const SHIP := preload("res://assets/map/dunya/gemi.webp")
const WARSHIP := preload("res://assets/map/dunya/gemi_savas.webp")
const CityAir := preload("res://scripts/city_air.gd")
const Sight := preload("res://scripts/sight.gd")
const Bunting := preload("res://scripts/bunting.gd")
const Sancak := preload("res://scripts/sancak.gd")
const INK := Color("4a3a26")

## [top of the pole, colour, arma], filled by the island map as it draws the towns.
const DayLight := preload("res://scripts/day_light.gd")
var flags: Array = []
## Towns whose port is shut: [place, sancak of the fleet].
var _shut: Array = []
## Towns with foreign soldiers in them: [place, sancak of the army, who].
var _taken: Array = []
var _men: Array[Sprite2D] = []
var _hearths: Array[Vector2] = []
var _fires: Array[Vector2] = []
var _time := 0.0
var _part := 0.0
## The burning lighthouse beside the wonder, if there is one.
var _tower := Vector2.INF
var _blot: Texture2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_blot = CityAir.blot()

func show_over(elements: Array, island: String) -> void:
	_tower = Vector2.INF
	_hearths.clear()
	_fires.clear()
	_shut.clear()
	_taken.clear()
	for e in elements:
		var p: Vector2 = e["pos"]
		if e.get("fleet", "") != "":
			_shut.append([p, GameState.my_banner() if e["fleet"] == GameState.ME else GameState.banner_of(e["fleet"])])
		if e.get("camp", "") != "":
			_taken.append([p, GameState.banner_of(e["camp"]), e["camp"]])
		match e["kind"]:
			"player", "neighbor", "remote":
				_hearths.append(p + Vector2(-38, -22))
				if int(e.get("level", 9)) > 3:
					_hearths.append(p + Vector2(40, -14))
			"site":
				if e["resource"] == "cini":
					_hearths.append(p + Vector2(46, -58))
				elif e["resource"] == "kereste":
					_hearths.append(p + Vector2(4, -42))
			"monument":
				if GameState.realm.light_left(island) > 0:
					_tower = p + Vector2(0, -96)
			"camp", "settling":
				_fires.append(p + Vector2(0, 12))
	_pitch()

func _process(delta: float) -> void:
	_part += delta
	if _part >= Sight.STEP and is_visible_in_tree() and not Sight.covered:
		_time += _part
		_part = 0.0
		queue_redraw()

func _puff(at: Vector2, r: float, tint: Color) -> void:
	draw_texture_rect(_blot, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)

func _draw() -> void:
	for i in 2:
		_boat(i)
	for i in 2:
		var at := Vector2(fposmod(_time * (14.0 + i * 4.0) + i * 1300.0, 3000.0) - 1500.0, -620.0 + i * 1150.0)
		for k in 3:
			var size := Vector2(460.0 - k * 60.0, 220.0 - k * 26.0)
			draw_texture_rect(_blot, Rect2(at + Vector2(k * 170.0 - 200.0, k % 2 * 46.0) - size * 0.5, size), false, Color(0.02, 0.08, 0.10, 0.15))
	for s in _hearths.size():
		for i in 4:
			var t := fposmod(_time * 0.17 + i * 0.25 + s * 0.37, 1.0)
			_puff(_hearths[s] + Vector2(sin(t * 5.0 + s) * 4.0 + t * 22.0, -t * 56.0), 4.0 + t * 12.0, Color(0.93, 0.93, 0.95, 0.42 * sin(t * PI)))
	for s in _fires.size():
		_puff(_fires[s], 24.0 + 4.0 * sin(_time * 7.0 + s) + 2.0 * sin(_time * 17.0), Color(1.0, 0.56, 0.18, 0.42))
		for i in 5:
			var t := fposmod(_time * 0.6 + i * 0.2, 1.0)
			_puff(_fires[s] + Vector2(sin(_time * 2.0 + i * 2.6) * 5.0, -36.0 * t), (1.8 * (1.0 - t) + 0.3) * 1.7, Color(1.0, 0.75 - 0.3 * t, 0.3, 1.0 - t))
	_smoke()
	_lamps()
	if _tower != Vector2.INF:
		_beam()
	_blockades()
	var all := Bunting.new()
	for i in flags.size():
		var top: Vector2 = flags[i][0]
		all.pole(top + Vector2(0, 44), 44.0, 3.6)
		all.fly(top, 44.0, 25.0, _time * 4.0 + i * 1.7, flags[i][1], flags[i][2])
	all.hang(self)
	for t in _taken:
		_badge(t[0] + Vector2(66, -118), SWORDS)
	for b in _shut:
		_badge(b[0] + Vector2(66 if not _taken.any(func(t): return t[0] == b[0]) else 118, -118), ANCHOR)

const TENT := preload("res://assets/map/kusatma/cadir.webp")
const OTAG := preload("res://assets/map/kusatma/otag.webp")
const MEN := preload("res://assets/map/kusatma/asker.webp")
const SWORDS := preload("res://assets/ui/icons/saldir.webp")
const ANCHOR := preload("res://assets/ui/emblems/capa.webp")

## The army's tents and a few of its men at the gate of a taken town, in its colours.
func _pitch() -> void:
	for s in _men:
		s.queue_free()
	_men.clear()
	for t in _taken:
		var p: Vector2 = t[0]
		for c in [[OTAG, Vector2(-98, 40), 84.0], [TENT, Vector2(-132, 12), 48.0], [TENT, Vector2(98, 44), 50.0], [TENT, Vector2(130, 14), 44.0]]:
			_stand(c[0], p + c[1], c[2], Vector2(0.5, 0.727), t[2])
		for i in 7:
			var s := _stand(MEN, p + Vector2(-54 + i * 17, 62 + (i % 2) * 7), MEN.get_width() * 0.19, Vector2.ZERO, t[2])
			s.region_enabled = true
			s.region_rect = Rect2(Vector2((7 if i == 3 else 2) * 128, 0), Vector2(128, 168))
			s.offset = Vector2(-64, -162)

func _stand(tex: Texture2D, at: Vector2, width: float, foot: Vector2, owner: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.centered = false
	s.offset = -foot * tex.get_size()
	s.scale = Vector2.ONE * width / tex.get_width()
	s.position = at
	s.show_behind_parent = true
	s.material = Sancak.army(owner)
	add_child(s)
	_men.append(s)
	return s

## A dark column of smoke leans over a taken town.
func _smoke() -> void:
	for t in _taken:
		for k in 2:
			var root: Vector2 = t[0] + Vector2(-16 + k * 44, -30 + k * 8)
			_puff(root, 17.0 + 3.0 * sin(_time * 8.0 + k), Color(1.0, 0.5, 0.15, 0.55))
			for i in 8:
				var u := fposmod(_time * 0.11 + i / 8.0 + k * 0.4, 1.0)
				var tone := lerpf(0.12, 0.45, u)
				_puff(root + Vector2(u * u * 62.0 + sin(u * 6.0 + i) * 5.0, -u * 132.0), 9.0 + u * 26.0, Color(tone, tone, tone, 0.5 * sin(minf(u * 1.2 + 0.1, 1.0) * PI)))

## A round sign over the roofs, the same size from near and far: swords or an anchor.
func _badge(at: Vector2, sign_of: Texture2D) -> void:
	var g := clampf(0.8 / maxf(get_global_transform_with_canvas().get_scale().x, 0.1), 0.8, 1.7)
	var beat := 1.0 + 0.05 * sin(_time * 3.4)
	at.y += sin(_time * 2.0 + at.x) * 2.5
	draw_circle(at + Vector2(0, 3) * g, 27.0 * g, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_circle(at, 27.0 * g * beat, Color("a62a1e"), true, -1.0, true)
	draw_circle(at, 22.5 * g * beat, Color("fbeecb"), true, -1.0, true)
	var side := Vector2.ONE * 36.0 * g
	draw_texture_rect(sign_of, Rect2(at - side * 0.5, side), false)

## The great lamp turns; its two beams sweep over the island, stronger in the dark.
func _beam() -> void:
	var glow := 0.24 + 0.40 * DayLight.dusk()
	for side in 2:
		var a := _time * 0.7 + side * PI
		var reach := Vector2(cos(a), sin(a) * 0.55) * 520.0
		var wide := Vector2(-sin(a), cos(a) * 0.55) * 62.0
		draw_polygon([_tower, _tower + reach + wide, _tower + reach - wide],
			[Color(1.0, 0.9, 0.6, glow), Color(1.0, 0.9, 0.6, 0.0), Color(1.0, 0.9, 0.6, 0.0)])
	_puff(_tower, 34.0 + 3.0 * sin(_time * 6.0), Color(1.0, 0.82, 0.42, 0.75))
	_puff(_tower, 10.0, Color(1.0, 0.97, 0.85, 1.0))

## Lit windows of the towns after sunset.
func _lamps() -> void:
	var dark := DayLight.dusk()
	if dark <= 0.0:
		return
	for i in _hearths.size():
		for k in 5:
			var at := _hearths[i] + Vector2(sin(k * 2.4 + i) * 26.0, 14.0 + cos(k * 3.1 + i * 1.7) * 13.0)
			var flick := 0.85 + 0.15 * sin(_time * 3.0 + k * 1.9 + i)
			_puff(at, 11.0, Color(1.0, 0.66, 0.28, 0.42 * dark * flick))
			_puff(at, 3.6, Color(1.7, 1.4, 0.9, dark * flick))

## Three galleys off the shore nearest to the town, tacking to and fro.
func _blockades() -> void:
	for b in _shut:
		var p: Vector2 = b[0]
		var out := Vector2(p.x / 780.0, p.y / 1290.0).normalized()
		var sea := Vector2(out.x * 800.0, out.y * 1330.0)
		var along := Vector2(-out.y * 800.0, out.x * 1330.0).normalized()
		for k in 3:
			var at := sea + along * ((k - 1) * 104.0 + sin(_time * 0.35 + k) * 9.0) + Vector2(0, sin(_time * 1.2 + k) * 2.0)
			var size := Vector2.ONE * 104.0
			size.y *= float(WARSHIP.get_height()) / WARSHIP.get_width()
			draw_set_transform(at, sin(_time * 0.9 + k) * 0.02, Vector2(-1.0 if at.x > 0.0 else 1.0, 1.0))
			draw_texture_rect(WARSHIP, Rect2(-size * Vector2(0.5, 0.8), size), false)
			draw_set_transform(Vector2.ZERO)
			Sancak.fly(self, at + Vector2(0, -74), 32.0, 18.0, _time * 4.0 + k, b[1]["color"], Sancak.arma(b[1]["emblem"]))

## Merchants sail round the island, clear of its shallows.
func _boat(i: int) -> void:
	var a := (_time * 0.016 + i * 0.5) * TAU * (1.0 if i == 0 else -0.8)
	var at := Vector2(cos(a) * 860.0, sin(a) * 1390.0)
	var ahead := Vector2(-sin(a) * 860.0, cos(a) * 1390.0).normalized() * (1.0 if i == 0 else -1.0)
	for k in range(1, 5):
		draw_circle(at - ahead * (24.0 + k * 12.0) + Vector2(0, 6), 8.0 - k * 1.5, Color(1, 1, 1, 0.34 - k * 0.07), true, -1.0, true)
	var size := Vector2.ONE * 118.0
	size.y *= float(SHIP.get_height()) / SHIP.get_width()
	draw_set_transform(at + Vector2(0, sin(_time * 1.3 + i) * 2.0), sin(_time * 0.9 + i) * 0.02, Vector2(1.0 if ahead.x >= 0.0 else -1.0, 1.0))
	draw_texture_rect(SHIP, Rect2(-size * Vector2(0.5, 0.72), size), false)
	draw_set_transform(Vector2.ZERO)
