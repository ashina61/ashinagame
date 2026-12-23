extends StyleBox
## A shiny button face: a gilded rim, a body that darkens downwards and a soft
## light over its upper half. Pressed, it sits lower and loses its light.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const RIM := Color("d9a852")

## Exported so that a duplicate() keeps them.
@export var face := Color("2f9150")
@export var down := false
var _parts: Array = []

func setup(color: Color, pressed: bool) -> StyleBox:
	face = color
	down = pressed
	content_margin_left = 14
	content_margin_right = 14
	content_margin_top = 11 if down else 8
	content_margin_bottom = 9 if down else 12
	return self

func _build() -> void:
	var color := face
	var edge := StyleBoxFlat.new()
	edge.bg_color = color.darkened(0.5)
	edge.set_corner_radius_all(16)
	edge.shadow_color = Color(0, 0, 0, 0.22)
	edge.shadow_size = 3
	edge.shadow_offset = Vector2(0, 2)
	var rim := StyleBoxFlat.new()
	rim.bg_color = color.darkened(0.16)
	rim.border_color = RIM
	rim.set_border_width_all(2)
	rim.set_corner_radius_all(16)
	var body := StyleBoxFlat.new()
	body.bg_color = color.lightened(0.05) if not down else color.darkened(0.1)
	body.set_corner_radius_all(12)
	body.border_color = color.darkened(0.16)
	body.border_width_bottom = 12
	body.border_blend = true
	var light := StyleBoxFlat.new()
	light.bg_color = Color(1, 1, 1, 0.17)
	light.set_corner_radius_all(10)
	light.border_color = Color(1, 1, 1, 0.03)
	light.border_width_bottom = 8
	light.border_blend = true
	_parts = [edge, rim, body, light]

func _draw(to: RID, rect: Rect2) -> void:
	if _parts.is_empty():
		_build()
	var drop := 3.0 if down else 0.0
	var lip := 5.0 - drop
	_parts[0].draw(to, Rect2(rect.position + Vector2(0, drop), rect.size - Vector2(0, drop)))
	var top := Rect2(rect.position + Vector2(0, drop), rect.size - Vector2(0, drop + lip))
	_parts[1].draw(to, top)
	_parts[2].draw(to, top.grow(-3))
	if not down:
		_parts[3].draw(to, Rect2(top.position + Vector2(6, 5), Vector2(top.size.x - 12, top.size.y * 0.42)))
