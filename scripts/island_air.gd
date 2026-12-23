extends Node2D
## What moves on the island: waving flags over the towns, smoke from hearths and
## kilns, the bandits' camp fire, boats round the shore, gulls and slow cloud
## shadows.

const SHIP := preload("res://assets/map/dunya/gemi.webp")
const WARSHIP := preload("res://assets/map/dunya/gemi_savas.webp")
const CityAir := preload("res://scripts/city_air.gd")
const Sancak := preload("res://scripts/sancak.gd")
const INK := Color("4a3a26")

## [top of the pole, colour, arma], filled by the island map as it draws the towns.
var flags: Array = []
## Towns whose port is shut: [place, sancak of the fleet].
var _shut: Array = []
var _hearths: Array[Vector2] = []
var _fires: Array[Vector2] = []
var _time := 0.0
var _blot: Texture2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_blot = CityAir.blot()

func show_over(elements: Array, _island: String) -> void:
	_hearths.clear()
	_fires.clear()
	_shut.clear()
	for e in elements:
		var p: Vector2 = e["pos"]
		if e.get("fleet", "") != "":
			_shut.append([p, GameState.my_banner() if e["fleet"] == GameState.ME else GameState.banner_of(e["fleet"])])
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
			"camp", "settling":
				_fires.append(p + Vector2(0, 12))

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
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
			draw_circle(_fires[s] + Vector2(sin(_time * 2.0 + i * 2.6) * 5.0, -36.0 * t), 1.8 * (1.0 - t) + 0.3, Color(1.0, 0.75 - 0.3 * t, 0.3, 1.0 - t), true, -1.0, true)
	_blockades()
	for i in flags.size():
		var top: Vector2 = flags[i][0]
		draw_line(top + Vector2(0, 44), top, INK, 3.6, true)
		Sancak.fly(self, top, 44.0, 25.0, _time * 4.0 + i * 1.7, flags[i][1], flags[i][2])
		draw_circle(top, 3.6, Color("f0c060"), true, -1.0, true)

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
