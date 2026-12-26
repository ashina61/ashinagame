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
## The paint of everyone who walks in the streets, and of their shadows (behind_houses.gdshader).
static var behind := _behind(false)
static var behind_flat := _behind(true)
static var behind_cloth := _behind_cloth()   # an occupier's men, in his colour
var _country := ShaderMaterial.new()
var _looks: Array[ShaderMaterial] = []
var _masks: Array[SubViewport] = []
const MASK := Vector2i(552, 984)
var _snow := 0.0
var _tween: Tween

## Lays the halves over the picture of the country.
func lay(art: Sprite2D) -> void:
	_country.shader = preload("res://scripts/city_growth.gdshader")
	_country.set_shader_parameter("grows", false)
	Ground.place(_country, -1)
	_country.set_shader_parameter("covered", Ground.covered())
	art.material = _country
	for i in 2:
		var look := ShaderMaterial.new()
		look.shader = _country.shader
		Ground.place(look, i)
		_looks.append(look)
		look.set_shader_parameter("mask", _mask(i))
		var s := Sprite2D.new()
		s.name = "Ground" + Ground.SIDES[i].to_upper()
		s.centered = false
		s.position = GameData.ground_halves[i].position / art.scale
		s.material = look
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		halves.append(s)
		art.add_child(s)   # the things of the town are sorted by depth: these stay with the ground
	_lay_north(art)
	set_snow(_snow)

## A strip of open country beyond the walls, so that what stands there (city_great.gd) can be drawn down
## from under the top bar. Cut from the outskirts of a raid (akin/cevre_ust.webp).
const NORTH := 300.0
const LAP := 40.0
func _lay_north(art: Sprite2D) -> void:
	var all: Vector2 = GameData.town_size
	var look := ShaderMaterial.new()
	look.shader = _country.shader
	look.set_shader_parameter("grows", false)
	Ground.place(look, -1)
	look.set_shader_parameter("part", Vector4(0.0, (LAP - NORTH) / all.y, 1.0, NORTH / all.y))
	look.set_shader_parameter("melt", Vector4(0, 0, 0, LAP * 0.9 / NORTH))
	_looks.append(look)
	var s := Sprite2D.new()
	s.name = "North"
	s.centered = false
	s.texture = preload("res://assets/map/city_north.webp")
	s.position = Vector2(-all.x * 0.5, -all.y * 0.5 + LAP - NORTH) / art.scale
	s.scale = Vector2(all.x, NORTH) / s.texture.get_size() / art.scale
	s.material = look
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.add_child(s)

## A little picture, painted again when the Divan rises: which spots of this half have changed.
func _mask(half: int) -> ViewportTexture:
	var room := SubViewport.new()
	room.name = "Mask%d" % half
	room.disable_3d = true
	room.size = MASK
	room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var sheet := ColorRect.new()
	sheet.size = MASK
	sheet.material = ShaderMaterial.new()
	sheet.material.shader = preload("res://scripts/city_mask.gdshader")
	room.add_child(sheet)
	add_child(room)
	_masks.append(room)
	return room.get_texture()

static func _behind(shadows: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/behind_houses.gdshader")
	m.set_shader_parameter("flat_things", shadows)
	return m

static func _behind_cloth() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/behind_houses_cloth.gdshader")
	m.set_shader_parameter("all_cloth", 1.0)
	return m

## Winter: 0 bare, 1 white.
func set_snow(much: float) -> void:
	_snow = much
	for look in _looks + [_country]:
		look.set_shader_parameter("snow", much)

## How many houses, gardens, mosques and stores stand at this level.
static func count(divan: int) -> int:
	return GameData.growth.filter(func(g: Array): return int(g[3]) <= divan).size()

## 0 the town of the level before, 1 of this one.
func _show(grown: float) -> void:
	for look in _looks:
		look.set_shader_parameter("grown", grown)

func set_level(divan: int) -> void:
	if divan == level:
		return
	var first := level < 0
	level = divan
	var stage := GameData.ground_stage(divan) + 1
	for paint in [behind, behind_flat, behind_cloth]:
		paint.set_shader_parameter("cover", Ground.cover(stage))
		paint.set_shader_parameter("level", float(divan))
	for i in 2:
		var side: String = Ground.SIDES[i]
		var now_ := Ground.half(stage, side)
		if halves[i].texture != now_:
			halves[i].texture = now_
			halves[i].scale = GameData.ground_halves[i].size / now_.get_size() / halves[i].get_parent().scale
			_looks[i].set_shader_parameter("bare", Ground.half(stage - 1, side))
			_masks[i].get_child(0).material.set_shader_parameter("reveal", Ground.reveal(stage, side))
		_masks[i].get_child(0).material.set_shader_parameter("level", float(divan))
		_masks[i].render_target_update_mode = SubViewport.UPDATE_ONCE
	if _tween:
		_tween.kill()
	if first:
		_show(1.0)
		return
	_show(0.0)
	_tween = create_tween()
	_tween.tween_method(_show, 0.0, 1.0, 1.6)
