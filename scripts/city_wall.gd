extends Node2D
## What surrounds the town. Before the Surlar are built a dry moat lies there with
## its stakes; their first level already closes the whole ring with a low stone
## wall, later levels raise battlements and at last the full height with cannon
## towers. Pictures: assets/map/sur (tools/gorsel/sehir3d/surlar.py), in tiles.

const Town := preload("res://scripts/town_view.gd")
## [level of the Surlar, look]
const LOOKS := [[13, 3], [8, 2], [1, 1], [0, 0]]

## What the harbour gate hides: people who walk here are behind it.
const HARBOUR_GATE := Rect2(-95, 715, 190, 80)
const HARBOUR_GATE_FOOT := Vector2(0, 786)
## The walk of the battlements lies this much below that of the finished wall.
const LOWER_WALK := 16.3

var look := -1
var _plan: Dictionary = {}
var _tex: Texture2D
var _old: Texture2D
var _old_look := -1
var _fade := 1.0

static func look_of(level: int) -> int:
	for l in LOOKS:
		if level >= int(l[0]):
			return l[1]
	return 0

func _ready() -> void:
	material = preload("res://scripts/sancak.gd").dye()
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_plan = JSON.parse_string(FileAccess.get_file_as_string("res://data/city_wall.json"))
	GameState.plot_changed.connect(func(_plot: String): refresh())
	GameState.city_changed.connect(refresh)
	refresh()

func refresh() -> void:
	var now_at := look_of(Town.building_level("surlar"))
	if now_at == look:
		return
	var first := look < 0
	_old = _tex
	_old_look = look
	look = now_at
	_tex = load("res://assets/map/sur/sur_%d.webp" % look)
	queue_redraw()
	if first:
		_old = null
		return
	# The new wall rises out of the old one.
	_fade = 0.0
	var tween := create_tween()
	tween.tween_method(func(v: float):
		_fade = v
		queue_redraw(), 0.0, 1.0, 1.4)
	tween.tween_callback(func(): _old = null)

## Another town comes into view: its wall stands there, nothing is seen to rise.
func show_now() -> void:
	look = -1
	_old = null
	_fade = 1.0
	refresh()

func _draw() -> void:
	if _old and _fade < 1.0:
		tiles(self, _plan, _old, _old_look, 1.0)
	tiles(self, _plan, _tex, look, _fade)

## The whole wall of one look, on any canvas (the akın draws it too).
static func tiles(on: CanvasItem, all: Dictionary, tex: Texture2D, which: int, alpha := 1.0) -> void:
	var plan: Dictionary = all["looks"][str(which)]
	var cols := int(plan["cols"])
	var cell := float(all["cell"])
	var rim := float(all["rim"])
	var size := Vector2.ONE * float(all["size"])
	for i in plan["at"].size():
		var at: Array = plan["at"][i]
		var from := Vector2(i % cols, i / cols) * (cell + rim * 2.0) + Vector2(rim, rim)
		on.draw_texture_rect_region(tex, Rect2(Vector2(at[0], at[1]), size), Rect2(from, Vector2(cell, cell)), Color(1, 1, 1, alpha))
