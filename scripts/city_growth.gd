extends Node
## The town grows with its Divan, a little at every level: a few houses, a
## paved lane, a stretch of the wall. The pictures city_ground_<0..6>l and r
## show the town at seven moments, each in two halves (town_ground.gd,
## tools/gorsel/sehir3d); a stage lies between two of them, and city_reveal_<n>l
## and r tell at which level each spot passes from the one to the other. data/city_layout.json "growth" lists the houses: [kind, x, y, from level].

const Ground := preload("res://scripts/town_ground.gd")

var level := -1
## The two halves of the town over the country round it.
var halves: Array[Sprite2D] = []
var _country := ShaderMaterial.new()
var _looks: Array[ShaderMaterial] = []
var _snow := 0.0
var _tween: Tween

## Lays the halves over the picture of the country.
func lay(art: Sprite2D) -> void:
	_country.shader = preload("res://scripts/city_growth.gdshader")
	_country.set_shader_parameter("grows", false)
	Ground.place(_country, -1)
	art.material = _country
	for i in 2:
		var look := ShaderMaterial.new()
		look.shader = _country.shader
		Ground.place(look, i)
		_looks.append(look)
		var s := Sprite2D.new()
		s.name = "Ground" + Ground.SIDES[i].to_upper()
		s.centered = false
		s.position = GameData.ground_halves[i].position / art.scale
		s.material = look
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		halves.append(s)
		art.add_child(s)   # the things of the town are sorted by depth: these stay with the ground
	set_snow(_snow)

## Winter: 0 bare, 1 white.
func set_snow(much: float) -> void:
	_snow = much
	for look in _looks + [_country]:
		look.set_shader_parameter("snow", much)

## How many houses, gardens, mosques and stores stand at this level.
static func count(divan: int) -> int:
	return GameData.growth.filter(func(g: Array): return int(g[3]) <= divan).size()

func _show(at: float) -> void:
	for look in _looks:
		look.set_shader_parameter("level", at)

func set_level(divan: int) -> void:
	if divan == level:
		return
	var first := level < 0
	level = divan
	var stage := GameData.ground_stage(divan) + 1
	for i in 2:
		var side: String = Ground.SIDES[i]
		var now_ := Ground.half(stage, side)
		if halves[i].texture != now_:
			halves[i].texture = now_
			halves[i].scale = GameData.ground_halves[i].size / now_.get_size() / halves[i].get_parent().scale
			_looks[i].set_shader_parameter("bare", Ground.half(stage - 1, side))
			_looks[i].set_shader_parameter("reveal", Ground.reveal(stage, side))
	if _tween:
		_tween.kill()
	if first:
		_show(float(divan))
		return
	_show(divan - 1.0)
	_tween = create_tween()
	_tween.tween_method(_show, divan - 1.0, float(divan), 1.6)
