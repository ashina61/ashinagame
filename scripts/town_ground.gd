extends RefCounted
## The painted ground of the town: assets/map/city_ground.webp shows the country round it and the
## bare hill, city_ground_<0..6>l and r the town itself at seven moments, sharper, as two halves
## that lie over it (data/city_layout.json "ground_halves"). Both the town view and the akın use it.

const DIR := "res://assets/map/"
const SIDES := ["l", "r"]
## The halves melt into the country round them and into each other over so many units.
const SOFT := 26.0
const SEAM := 24.0

static func half(moment: int, side: String) -> Texture2D:
	return load(DIR + "city_ground_%d%s.webp" % [moment, side])

static func reveal(moment: int, side: String) -> Texture2D:
	return load(DIR + "city_reveal_%d%s.png" % [moment, side])

## How high the town stands over each spot, for behind_houses.gdshader.
static func cover(moment: int) -> Texture2D:
	return load(DIR + "city_cover_%d.png" % moment)

## Tells a paint where on the whole ground its half lies, and about the water.
static func place(paint: ShaderMaterial, side: int) -> void:
	var all: Vector2 = GameData.town_size
	paint.set_shader_parameter("ripples", preload("res://assets/map/su_dalga.png"))
	paint.set_shader_parameter("sea_map", preload("res://assets/map/su_kiyi.png"))
	paint.set_shader_parameter("extent", all)
	if side < 0:
		# The bay goes on into the open sea.
		paint.set_shader_parameter("melt", Vector4(0, 0, 0, 90.0 / all.y))
		return
	var r := GameData.ground_halves[side]
	paint.set_shader_parameter("part", Vector4((r.position.x + all.x / 2.0) / all.x, (r.position.y + all.y / 2.0) / all.y, r.size.x / all.x, r.size.y / all.y))
	paint.set_shader_parameter("melt", Vector4((SOFT if side == 0 else SEAM) / r.size.x, SOFT / r.size.y, SOFT / r.size.x if side == 1 else 0.0, SOFT / r.size.y))

## Left, top, right and bottom, in shares of the whole ground, of what the two halves hide of the country.
static func covered() -> Vector4:
	var all: Vector2 = GameData.town_size
	var r := GameData.ground_halves[0].merge(GameData.ground_halves[1]).grow(-SOFT - 2.0)
	return Vector4(r.position.x / all.x + 0.5, r.position.y / all.y + 0.5, r.end.x / all.x + 0.5, r.end.y / all.y + 0.5)
