extends Area2D

const FOOTPRINT := Vector2(169, 84.5)
## Larger plots (the Divan in the town square) scale the footprint and the art.
var size_scale := 1.0

func footprint() -> Vector2:
	return FOOTPRINT * size_scale

@export var slot_id: String = "slot_01"
@export var building_name: String = "Boş Arsa"
@export var building_level: int = 0
@export var category: String = "Merkez"

@export var building_id: String = ""
@export var art_texture: Texture2D
@export var show_empty_footprint := true
## Derived from the texture size so that 1x (256) and 2x (512) art both fit.
var art_anchor: Vector2 = Vector2(128, 186)
var art_footprint_width: float = 180.0
## 0..1 while a construction job runs on this plot, otherwise -1.
var build_progress := -1.0

@onready var art: Sprite2D = $Art
@onready var box: ColorRect = $Box
@onready var border: ReferenceRect = $Border
@onready var label: Label = $Label

var is_selected: bool = false

func _ready() -> void:
	_apply_art()
	_update_visual()

## Shows a building (or an empty plot) at a level; called by the city map.
func apply_state(new_building_id: String, level: int, display_name: String, new_category: String, texture: Texture2D) -> void:
	building_id = new_building_id
	building_level = level
	building_name = display_name
	category = new_category
	if texture != art_texture:
		art_texture = texture
		if is_node_ready():
			_apply_art()
	if is_node_ready():
		_update_visual()

func set_build_progress(progress: float) -> void:
	if not is_equal_approx(progress, build_progress):
		build_progress = progress
		queue_redraw()

func _apply_art() -> void:
	art.texture = art_texture
	if art.texture == null:
		return
	var size := art.texture.get_size()
	art_anchor = Vector2(size.x * 0.5, size.y * 186.0 / 256.0)
	art_footprint_width = size.x * 180.0 / 256.0
	var ratio := footprint().x / art_footprint_width
	art.scale = Vector2.ONE * ratio
	art.position = -art_anchor * ratio

func hit_base(viewport_point: Vector2) -> bool:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_point
	if art.texture != null or _is_open_plot():
		var point := local.abs() / (footprint() * 0.5)
		return point.x + point.y <= 1.0
	var base := $CollisionShape2D.shape as RectangleShape2D
	return Rect2(-base.size * 0.5, base.size).has_point(local)

func hit_art(viewport_point: Vector2) -> bool:
	if art.texture == null:
		return false
	var local := art.get_global_transform_with_canvas().affine_inverse() * viewport_point
	return art.is_pixel_opaque(local)

func _is_open_plot() -> bool:
	return show_empty_footprint and building_level == 0 and art_texture == null

func _diamond(size: Vector2) -> PackedVector2Array:
	var edge := size * 0.5
	return PackedVector2Array([
		Vector2(-edge.x, 0), Vector2(0, -edge.y), Vector2(edge.x, 0), Vector2(0, edge.y)
	])

func _draw() -> void:
	if _is_open_plot():
		# The ground art already shows the paved plot; only a build badge sits on it.
		if is_selected:
			var rim := _diamond(footprint())
			draw_colored_polygon(rim, Color("#f3d28a30"))
			rim.append(rim[0])
			draw_polyline(rim, Color("#f3d28a"), 3.0, true)
		var ink := Color("#5a4126")
		draw_circle(Vector2(0, 2), 15, Color("#00000040"), true, -1.0, true)
		draw_circle(Vector2.ZERO, 14, Color("#f0dcae"), true, -1.0, true)
		draw_circle(Vector2.ZERO, 14, Color("#b0833f"), false, 2.0, true)
		draw_line(Vector2(-6.5, 0), Vector2(6.5, 0), ink, 3.0, true)
		draw_line(Vector2(0, -6.5), Vector2(0, 6.5), ink, 3.0, true)
	elif is_selected and art_texture != null:
		var rim := _diamond(footprint() + Vector2(6, 3))
		rim.append(rim[0])
		draw_polyline(rim, Color("#e5b76d"), 2.5, true)
	if build_progress >= 0.0:
		_draw_progress()

## Bronze progress bar under the footprint while construction runs.
func _draw_progress() -> void:
	var bar := Rect2(-48, footprint().y * 0.5 + 6, 96, 10)
	draw_rect(bar.grow(2), Color("#2b2116e6"))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * build_progress, bar.size.y)), Color("#d9a54f"))
	draw_rect(bar.grow(2), Color("#e8ca93"), false, 1.5)

func set_selected(selected: bool) -> void:
	is_selected = selected
	_update_visual()

func _update_visual() -> void:
	var has_art := art.texture != null
	box.visible = not has_art and not _is_open_plot()
	border.visible = box.visible
	label.visible = box.visible
	queue_redraw()
	if has_art:
		return
	if label:
		label.text = "%s\nSv. %d" % [building_name, building_level]
	if box:
		if is_selected:
			# Seçili slot: sıcak bronz/amber ton
			box.color = Color(0.55, 0.37, 0.21, 0.95)
		elif building_level > 0:
			# Dolu slot: koyu espresso/toprak
			box.color = Color(0.28, 0.20, 0.14, 0.92)
		else:
			# Boş arsa: koyu nötr gri-kahve
			box.color = Color(0.18, 0.15, 0.13, 0.85)
	if border:
		border.border_color = Color(0.88, 0.69, 0.38, 1.0) if is_selected else Color(0.45, 0.35, 0.25, 0.7)
		border.border_width = 3.0 if is_selected else 1.5
