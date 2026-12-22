extends Node2D
## The town grows with its Divan: at the first level there is only bare land
## inside the walls; every level brings a few houses, trees and street things
## (data/city_layout.json "growth": [kind, x, y, from level, look]). Mud huts
## become timber houses and then painted mansions as the Divan rises.

const HOUSES := preload("res://assets/map/halk/evler.webp")
const THINGS := preload("res://assets/map/halk/susler.webp")
const HOUSE_CELL := Vector2(176, 168)
const THING_CELL := Vector2(144, 150)
const HOUSE_WIDTH := 78.0
## Pictures of the things sheet, by the age of the town, with their width on the map.
const YARD := [[[0, 34.0], [2, 40.0]], [[0, 34.0], [1, 44.0], [2, 40.0]], [[1, 44.0], [4, 60.0], [5, 26.0], [3, 46.0]]]
const TREES := [[8, 56.0], [6, 44.0], [8, 62.0], [10, 40.0], [7, 50.0], [9, 50.0]]

var level := -1

func _ready() -> void:
	y_sort_enabled = true

## 0 huts, 1 timber houses, 2 mansions; neighbours do not all rebuild on the same day.
static func age(divan: int, look: int) -> int:
	return 0 if divan < 5 + look % 3 else (1 if divan < 12 + look % 5 else 2)

func set_level(divan: int) -> void:
	if divan == level:
		return
	var first := level < 0
	level = divan
	for i in GameData.growth.size():
		var g: Array = GameData.growth[i]
		var node: Sprite2D = get_node_or_null(str(i))
		if divan < int(g[3]):
			if node:
				node.queue_free()
			continue
		if node == null:
			node = Sprite2D.new()
			node.name = str(i)
			node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			node.region_enabled = true
			node.centered = false
			node.position = Vector2(g[1], g[2])
			add_child(node)
			if not first:
				node.scale = Vector2.ZERO
		_dress(node, String(g[0]), int(g[4]))
		var full: Vector2 = node.get_meta("full")
		if first:
			node.scale = full
		elif not node.scale.is_equal_approx(full):
			node.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(node, "scale", full, 0.6)

func _dress(node: Sprite2D, kind: String, look: int) -> void:
	var cell := THING_CELL
	var pick := 0
	var columns := 7
	var width := HOUSE_WIDTH
	node.texture = THINGS
	match kind:
		"ev":
			cell = HOUSE_CELL
			columns = 6
			node.texture = HOUSES
			pick = age(level, look) * 6 + look % 6
		"agac":
			var t: Array = TREES[look % TREES.size()]
			pick = t[0]
			width = t[1]
		_:
			var options: Array = YARD[age(level, look)]
			var t: Array = options[look % options.size()]
			pick = t[0]
			width = t[1]
	node.region_rect = Rect2(Vector2(pick % columns, pick / columns) * cell, cell)
	node.offset = Vector2(-cell.x * 0.5, -cell.y + 8.0)
	node.flip_h = kind == "agac" and look % 2 == 0
	node.set_meta("full", Vector2.ONE * width / cell.x)
