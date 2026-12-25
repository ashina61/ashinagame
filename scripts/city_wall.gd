extends Node2D
## What surrounds the town. Before the Surlar are built a dry moat lies there with
## its stakes; their first level already closes the whole ring with a low stone
## wall, later levels raise battlements and at last the full height with cannon
## towers. The wall comes down to the sea on both sides, so that the harbour lies
## inside it; a chain closes it towards the water. From a certain level on a lined
## moat lies before the wall, dry at first, then full of water. Pictures: assets/map/sur (tools/gorsel/sehir3d/surlar.py), in tiles.

const Town := preload("res://scripts/town_view.gd")
## [level of the Surlar, look]
const LOOKS := [[13, 3], [8, 2], [1, 1], [0, 0]]

## The walk of the battlements lies this much below that of the finished wall.
const LOWER_WALK := 16.3

var look := -1
var _plan: Dictionary = {}
var _tex: Texture2D
var _old: Texture2D
var _old_look := -1
var _fade := 1.0
var moat := -1
var _moat: Node2D
var _chain: Node2D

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
	_moat = moat_layer(_plan)
	_moat.show_behind_parent = true
	add_child(_moat)
	_chain = preload("res://scripts/city_chain.gd").new()
	add_child(_chain)
	GameState.plot_changed.connect(func(_plot: String): refresh())
	GameState.city_changed.connect(refresh)
	refresh()

## What lies before a wall of this level: 0 nothing, 1 a dry moat, 2 one full of water.
static func moat_of(level: int) -> int:
	return preload("res://scripts/core/akin.gd").moat_of(level)

## The picture of the moat on any canvas; "deep" in its meta: 1 dry, 2 full.
static func moat_layer(plan: Dictionary) -> Node2D:
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/moat.gdshader")
	paint.set_shader_parameter("ripples", preload("res://assets/map/su_dalga.png"))
	n.material = paint
	n.draw.connect(func():
		var deep := int(n.get_meta("deep", 0))
		if deep > 0:
			var tex: Texture2D = load("res://assets/map/sur/sur_%d.webp" % (3 + deep))
			n.set_meta("tex", tex)   # held as long as it is drawn
			tiles(n, plan, tex, 3 + deep))
	return n

func refresh() -> void:
	var level: int = Town.building_level("surlar")
	var now_at := look_of(level)
	if moat_of(level) != moat:
		var dug := moat >= 0
		moat = moat_of(level)
		_moat.set_meta("deep", moat)
		_moat.visible = moat > 0
		_moat.queue_redraw()
		if dug and moat > 0:
			_moat.modulate.a = 0.0
			create_tween().tween_property(_moat, "modulate:a", 1.0, 1.4)
	_chain.visible = now_at >= _chain.LOOK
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

## Winter: 0 bare, 1 white (the wall itself wears the dye of the town, sancak.gd).
func set_snow(much: float) -> void:
	_moat.material.set_shader_parameter("snow", much)

## Another town comes into view: its wall stands there, nothing is seen to rise.
func show_now() -> void:
	look = -1
	moat = -1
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
