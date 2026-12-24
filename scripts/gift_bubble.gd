extends Node2D
## A cream bubble with a resource picture that bobs over a building:
## a gift waiting to be tapped. The slot shows it; the city map finds taps on it.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const CHEST := preload("res://assets/ui/iznik_07/sandik.webp")
const RADIUS := 30.0

var res := ""
var _icon: Texture2D
var _time := 0.0

func _ready() -> void:
	visible = false
	z_as_relative = false
	z_index = 40
	set_process(false)

func show_gift(new_res: String) -> void:
	if new_res == res and visible == (new_res != ""):
		return
	var appearing := new_res != "" and not visible
	res = new_res
	visible = res != ""
	set_process(visible)
	if not visible:
		return
	_icon = CHEST if res == "sandik" else UiTheme.icon("ilim") if res == "ilim" else UiTheme.resource_icon(res)
	if appearing:
		scale = Vector2.ZERO
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "scale", Vector2.ONE, 0.4)
	queue_redraw()

## Pops the bubble away after a tap.
func pop() -> void:
	res = ""
	set_process(false)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE * 1.35, 0.08)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func():
		visible = false
		modulate.a = 1.0
		scale = Vector2.ONE)

func hit(viewport_point: Vector2) -> bool:
	if not visible or res == "":
		return false
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_point
	return local.distance_to(_center()) <= RADIUS * 1.5

func _center() -> Vector2:
	return Vector2(0, sin(_time * 2.6) * 5.0)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var c := _center()
	# A small tail pointing to the building, a soft shadow, the bubble and a shine.
	draw_colored_polygon(PackedVector2Array([c + Vector2(-9, RADIUS - 4), c + Vector2(9, RADIUS - 4), c + Vector2(0, RADIUS + 12)]), Color("e2b456"))
	draw_circle(c + Vector2(0, 4), RADIUS + 3, Color(0, 0, 0, 0.25))
	draw_circle(c, RADIUS + 3, Color("e2b456"))
	draw_circle(c, RADIUS, Color("fff6df"))
	var glow := 0.5 + 0.5 * sin(_time * 3.0)
	draw_arc(c, RADIUS + 7, 0, TAU, 40, Color(1, 0.9, 0.5, 0.25 + 0.3 * glow), 4.0, true)
	if _icon:
		var s := RADIUS * (2.0 if res == "sandik" else 1.35)
		draw_texture_rect(_icon, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false)
	draw_circle(c + Vector2(-RADIUS * 0.45, -RADIUS * 0.5), 5.0, Color(1, 1, 1, 0.8))
