extends RefCounted
const CANVAS := Vector2(1672,941)
const BASE := Vector2(156,70)
const WORLD := Vector2(1966,1106)

static func map_point(pixel: Vector2, world_size := WORLD) -> Vector2:
	return (pixel / CANVAS - Vector2(0.5, 0.5)) * world_size

static func hit(pixel: Vector2, center: Vector2) -> bool:
	var d := (pixel - center).abs() / BASE
	return d.x + d.y <= 0.5

static func place(art: Sprite2D, center: Vector2, anchor: Vector2, source_base: Vector2, world_size := WORLD) -> void:
	# All anchors and source_base are specified in unscaled texture pixels.
	art.centered = false
	art.offset = -anchor
	art.position = map_point(center, world_size)
	art.scale = BASE * world_size / CANVAS / source_base
