extends Node2D
## What the wall's garrison keeps in the streets of the town: guard posts with archers and batteries
## (data/akin.json "works": kind, place, from which level of the wall on). In an akın they shoot, and
## what stands near them takes less harm (core/akin.gd); here they only stand with their flag.

const Town := preload("res://scripts/town_view.gd")
const Akin := preload("res://scripts/core/akin.gd")
const Sancak := preload("res://scripts/sancak.gd")
const DIR := "res://assets/map/akin/"
const GUNS := "res://assets/map/savas/agir_al_yon.webp"
const GUN := Vector2(256, 216)
const GUN_FOOT := 60.0
## People walk round them.
const CLEAR := Vector2(46, 27)
## The palace square, where an occupier has his camp.
const SQUARE := Vector2(8, 12)

var _shown := ""
var _time := 0.0
var _art := {}     # the pictures of what stands here, held as long as it is drawn

func _ready() -> void:
	y_sort_enabled = true
	GameState.plot_changed.connect(func(_p: String): refresh())
	GameState.siege_changed.connect(refresh)
	refresh()

func refresh() -> void:
	var wall := Town.building_level("surlar")
	var works := Akin.works_of(wall).filter(func(w): return not Town.occupied() or Vector2(w[1], w[2]) != SQUARE)
	var now := "%d %d %s" % [works.size(), int(wall >= 8), Town.banner()["color"]]
	if now == _shown:
		return
	_shown = now
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var used := {}
	for w in works:
		for key in (["savun_tabya", "savun_tabya_on", "gun"] if w[0] == "tabya" else ["savun_karakol_%d" % (1 if wall < 8 else 2)]):
			used[key] = _art[key] if _art.has(key) else load(GUNS if key == "gun" else DIR + key + ".webp")
		var n := Node2D.new()
		n.position = Vector2(w[1], w[2])
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		n.draw.connect(_draw_work.bind(n, String(w[0]), 1 if wall < 8 else 2))
		add_child(n)
	_art = used

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if Engine.get_process_frames() % 4 == 0:
		for c in get_children():
			c.queue_redraw()

func _picture(on: Node2D, key: String) -> Rect2:
	var p: Array = GameData.akin["sprites"][key]
	var k := 1.0 / float(GameData.akin["town"]["scale"])
	var r := Rect2(-Vector2(p[2], p[3]) * k, Vector2(p[0], p[1]) * k)
	on.draw_texture_rect(_art[key], r, false)
	return r

func _draw_work(on: Node2D, kind: String, which: int) -> void:
	if kind == "tabya":
		_picture(on, "savun_tabya")
		# The gun looks down the longer street, out of the town.
		var away := on.position - Vector2(0, -160)
		var row := 0 if away.y > 0.0 else 2
		on.draw_set_transform(Vector2(0, 4), 0.0, Vector2(-0.48 if away.x < 0.0 else 0.48, 0.48))
		on.draw_texture_rect_region(_art["gun"], Rect2(Vector2(-GUN.x / 2.0, GUN_FOOT - GUN.y), GUN), Rect2(Vector2(0, row * GUN.y), GUN))
		on.draw_set_transform(Vector2.ZERO)
		_picture(on, "savun_tabya_on")
		return
	var r := _picture(on, "savun_karakol_%d" % which)
	var top: Vector2 = Sancak.pole(on, Vector2(-4, r.position.y + 4.0), 34.0, 2.6)
	Sancak.fly(on, top + Vector2(0, 2), 28.0, 17.0, _time * 5.0 + on.position.x, Town.banner()["color"])

## Pushes one who walks through a post or battery round it.
static func round_works(at: Vector2, places: PackedVector2Array) -> Vector2:
	for p in places:
		var off := (at - p) / CLEAR
		var d := off.length()
		if d < 1.0:
			return p + (off / d if d > 0.05 else Vector2(1, 0)) * CLEAR
	return at
