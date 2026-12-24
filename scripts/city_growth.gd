extends Node
## The town grows with its Divan, a little at every level: a few houses, a
## paved lane, a stretch of the wall. The pictures city_ground_0..6 show the town
## at seven moments (tools/gorsel/sehir3d); a stage lies between two of them, and
## city_reveal_<n>.png tells at which level each spot passes from the one to the
## other. data/city_layout.json "growth" lists the houses: [kind, x, y, from level].

var level := -1
var _look := ShaderMaterial.new()
var _tween: Tween

func _init() -> void:
	_look.shader = preload("res://scripts/city_growth.gdshader")

## Winter: 0 bare, 1 white.
func set_snow(much: float) -> void:
	_look.set_shader_parameter("snow", much)

## How many houses, gardens, mosques and stores stand at this level.
static func count(divan: int) -> int:
	return GameData.growth.filter(func(g: Array): return int(g[3]) <= divan).size()

func set_level(divan: int, art: Sprite2D) -> void:
	if divan == level:
		return
	var first := level < 0
	level = divan
	var stage := GameData.ground_stage(divan) + 1
	var bare: Texture2D = load("res://assets/map/city_ground_%d.webp" % (stage - 1))
	if _look.get_shader_parameter("bare") != bare:
		_look.set_shader_parameter("bare", bare)
		_look.set_shader_parameter("reveal", load("res://assets/map/city_reveal_%d.png" % stage))
	art.material = _look
	_look.set_shader_parameter("extent", GameData.town_size)
	if _tween:
		_tween.kill()
	if first:
		_look.set_shader_parameter("level", float(divan))
		return
	_look.set_shader_parameter("level", divan - 1.0)
	_tween = create_tween()
	_tween.tween_property(_look, "shader_parameter/level", float(divan), 1.6)
