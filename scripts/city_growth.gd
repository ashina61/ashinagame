extends Node
## The town grows with its Divan: at the first level there is only bare land
## inside the walls; every level brings a few houses, trees and wells
## (data/city_layout.json "growth": [kind, x, y, from level, look]). They are
## painted into the ground of each stage, by the same hand as the streets, and
## the shader uncovers them when their level comes. tools/gorsel/dolu.py and
## birlestir.py make the three pictures of a stage: ground, bare and reveal.

var level := -1
var _look := ShaderMaterial.new()
var _tween: Tween

func _init() -> void:
	_look.shader = preload("res://scripts/city_growth.gdshader")

## How many houses, trees and wells stand at this level.
static func count(divan: int) -> int:
	return GameData.growth.filter(func(g: Array): return int(g[3]) <= divan).size()

func set_level(divan: int, art: Sprite2D) -> void:
	if divan == level:
		return
	var first := level < 0
	level = divan
	var stage := GameData.ground_stage(divan) + 1
	var bare: Texture2D = load("res://assets/map/city_bare_%d.webp" % stage)
	if _look.get_shader_parameter("bare") != bare:
		_look.set_shader_parameter("bare", bare)
		_look.set_shader_parameter("reveal", load("res://assets/map/city_reveal_%d.png" % stage))
	art.material = _look
	if _tween:
		_tween.kill()
	if first:
		_look.set_shader_parameter("level", float(divan))
		return
	_look.set_shader_parameter("level", divan - 1.0)
	_tween = create_tween()
	_tween.tween_property(_look, "shader_parameter/level", float(divan), 1.6)
