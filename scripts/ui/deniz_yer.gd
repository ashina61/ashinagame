extends Control
## Where a sea battle is fought: the open water, the islets in it, and at its upper edge the town
## whose harbour it is about, the player's own or another's, with its own walls and buildings.
## Laid out in the units of the field (core/deniz.gd); the town keeps its own inside `_town`.

const Deniz := preload("res://scripts/core/deniz.gd")
const Ground := preload("res://scripts/town_ground.gd")
const CityWall := preload("res://scripts/city_wall.gd")
const Chain := preload("res://scripts/city_chain.gd")
const ISLET := preload("res://assets/map/savas/adacik.webp")
const RIPPLES := preload("res://assets/map/su_dalga.png")
## The piece of the ground's picture that is ISLET, in the units of the town.
const PIECE := Rect2(401.8, 1145.8, 499.9, 319.8)
## So much of the sheets hangs over the edge of the field.
const SPARE := 500.0
## Buildings above this line of the town are never on the screen.
const SEEN_FROM := 60.0

var sim: Deniz
var _town := Node2D.new()
var _clouds: Array = []
var _shade := Control.new()
var _time := 0.0

static func art(battle: RefCounted) -> PackedStringArray:
	var out := PackedStringArray([ISLET.resource_path])
	if battle.town.is_empty():
		return out
	var stage := _stage(battle.town)
	out.append("res://assets/map/city_ground.webp")
	for side in Ground.SIDES:
		out.append("res://assets/map/city_ground_%d%s.webp" % [stage, side])
	out.append("res://assets/map/sur/sur_%d.webp" % int(battle.town.get("look", 0)))
	return out

static func _stage(town: Dictionary) -> int:
	var divan := 1
	for id in town.get("plots", {}):
		if town["plots"][id][0] == "divan":
			divan = int(town["plots"][id][1])
	return GameData.ground_stage(divan) + 1

func setup(battle: Deniz) -> void:
	sim = battle
	size = sim.field
	mouse_filter = MOUSE_FILTER_IGNORE
	var from := Vector2(-SPARE, -40.0 if sim.town.is_empty() else Deniz.on_field(Vector2(0, 1400)).y)
	if sim.town.is_empty():
		from.y = -SPARE
	var sea := ColorRect.new()
	sea.position = from
	sea.size = Vector2(sim.field.x + SPARE * 2.0, sim.field.y + SPARE - from.y)
	sea.mouse_filter = MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/ui/deniz_su.gdshader")
	paint.set_shader_parameter("ripples", RIPPLES)
	paint.set_shader_parameter("corner", _in_town(from))
	paint.set_shader_parameter("extent", sea.size / Deniz.TOWN)
	paint.set_shader_parameter("wind", sim.wind)
	paint.set_shader_parameter("open_from", 1520.0 if not sim.town.is_empty() else -900.0)
	sea.material = paint
	add_child(sea)
	if sim.town.is_empty():
		for r in sim.rocks:
			_islet(r)
	else:
		_town.position = Deniz.on_field(Vector2.ZERO)
		_town.scale = Vector2.ONE * Deniz.TOWN
		_town.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(_town)
		_build()
	for i in 4:
		_clouds.append([Vector2(randf() * size.x, randf_range(300, size.y)), randf_range(360, 620), randi() % 4])
	_shade.size = size
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	_shade.draw.connect(_draw_shade)
	add_child(_shade)

static func _in_town(p: Vector2) -> Vector2:
	return Vector2((p.x - Deniz.FIELD.x / 2.0) / Deniz.TOWN, p.y / Deniz.TOWN + Deniz.TOWN_TOP)

func _islet(r: Dictionary) -> void:
	var pic := TextureRect.new()
	pic.texture = ISLET
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.size = PIECE.size
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var k: float = r["size"] * Deniz.TOWN
	pic.scale = Vector2(-k if r["turned"] else k, k)
	pic.position = r["at"] - (Deniz.ISLET - PIECE.position) * pic.scale
	var paint := _ground_paint(-1)
	var all: Vector2 = GameData.town_size
	paint.set_shader_parameter("part", Vector4((PIECE.position.x + all.x / 2.0) / all.x, (PIECE.position.y + all.y / 2.0) / all.y, PIECE.size.x / all.x, PIECE.size.y / all.y))
	pic.material = paint
	add_child(pic)

func _ground_paint(side: int) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/city_growth.gdshader")
	paint.set_shader_parameter("grows", false)
	Ground.place(paint, side)
	return paint

func _sheet(tex: Texture2D, r: Rect2, side: int) -> void:
	var land := TextureRect.new()
	land.texture = tex
	land.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	land.position = r.position
	land.size = r.size
	land.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	land.mouse_filter = MOUSE_FILTER_IGNORE
	land.material = _ground_paint(side)
	_town.add_child(land)

func _build() -> void:
	var all: Vector2 = GameData.town_size
	_sheet(load("res://assets/map/city_ground.webp"), Rect2(-all / 2.0, all), -1)
	(_town.get_child(0).material as ShaderMaterial).set_shader_parameter("covered", Ground.covered())
	var stage := _stage(sim.town)
	for i in 2:
		_sheet(Ground.half(stage, Ground.SIDES[i]), GameData.ground_halves[i], i)
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/city_wall.json"))
	var look := int(sim.town.get("look", 0))
	var wall: Texture2D = load("res://assets/map/sur/sur_%d.webp" % look)
	var cloth: Color = GameState.banner_of(sim.town.get("owner", ""))["color"]
	_wall(plan, wall, look, cloth, false)
	var stand := Node2D.new()
	stand.draw.connect(_draw_buildings.bind(stand, _buildings()))
	_town.add_child(stand)
	_wall(plan, wall, look, cloth, true)
	if look >= Chain.LOOK:
		_town.add_child(Chain.new())

func _wall(plan: Dictionary, tex: Texture2D, look: int, cloth: Color, near: bool) -> void:
	var n := Node2D.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/ui/akin_wall.gdshader")
	paint.set_shader_parameter("near_half", near)
	paint.set_shader_parameter("cloth", cloth)
	n.material = paint
	n.draw.connect(func(): CityWall.tiles(n, plan, tex, look))
	_town.add_child(n)

## [picture, where] of the buildings that can be seen, the far ones first.
func _buildings() -> Array:
	var out := []
	for id in sim.town.get("plots", {}):
		var b: Array = sim.town["plots"][id]
		var plot := GameData.plot(id)
		if plot.is_empty() or b[0] == "" or b[0] == "surlar":
			continue
		var at := Vector2(plot["pos"][0], plot["pos"][1]) if plot.has("pos") else Vector2(plot["x"], plot["y"])
		var pic := GameData.building_texture(b[0], int(b[1]), plot["kind"] in ["coast", "wall"])
		if pic == null or at.y < SEEN_FROM:
			continue
		# As building_slot.gd sets the picture on its plot.
		var wide := 264.0 * float(plot.get("size", 1.0)) * 256.0 / 180.0
		var k := wide / pic.get_size().x
		out.append([pic, Rect2(at - Vector2(0.5, 186.0 / 256.0) * wide, pic.get_size() * k), at.y])
	out.sort_custom(func(a, b): return a[2] < b[2])
	return out

func _draw_buildings(on: Node2D, all: Array) -> void:
	for b in all:
		on.draw_texture_rect(b[0], b[1], false)

func _process(delta: float) -> void:
	_time += delta
	for c in _clouds:
		c[0] += Vector2(sim.wind.x, sim.wind.y / Deniz.DEEP) * delta * 16.0
		c[0] = Vector2(fposmod(c[0].x + 700.0, size.x + 1400.0) - 700.0, fposmod(c[0].y + 500.0, size.y + 1000.0) - 500.0)
	_shade.queue_redraw()

## The shadows of clouds that drift over the water.
func _draw_shade() -> void:
	const Air := preload("res://scripts/ui/war_air.gd")
	for c in _clouds:
		Air.cloud(_shade, c[0], c[1], Color(0.01, 0.07, 0.12, 0.20), c[2])
