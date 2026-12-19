extends Area2D

const FOOTPRINT := Vector2(130, 65)

@export var slot_id: String = "slot_01"
@export var building_name: String = "Boş Arsa"
@export var building_level: int = 0
@export var category: String = "Merkez"

@export var art_texture: Texture2D
@export var art_anchor: Vector2 = Vector2(128, 186)
@export var art_footprint_width: float = 180.0

@onready var art: Sprite2D = $Art
@onready var box: ColorRect = $Box
@onready var border: ReferenceRect = $Border
@onready var label: Label = $Label

var is_selected: bool = false

func _ready() -> void:
	if art_texture != null:
		art.texture = art_texture
		var ratio := FOOTPRINT.x / art_footprint_width
		art.scale = Vector2.ONE * ratio
		art.position = -art_anchor * ratio
	_update_visual()

func hit_base(viewport_point: Vector2) -> bool:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_point
	if art.texture != null:
		var point := local.abs() / (FOOTPRINT * 0.5)
		return point.x + point.y <= 1.0
	var base := $CollisionShape2D.shape as RectangleShape2D
	return Rect2(-base.size * 0.5, base.size).has_point(local)

func hit_art(viewport_point: Vector2) -> bool:
	if art.texture == null:
		return false
	var local := art.get_global_transform_with_canvas().affine_inverse() * viewport_point
	return art.is_pixel_opaque(local)

func _draw() -> void:
	if is_selected and art_texture != null:
		var x := FOOTPRINT.x * 0.5 + 3.0
		var y := FOOTPRINT.y * 0.5 + 1.5
		draw_polyline(PackedVector2Array([
			Vector2(-x, 0), Vector2(0, -y), Vector2(x, 0),
			Vector2(0, y), Vector2(-x, 0)
		]), Color("#e5b76d"), 2.5, true)

func set_selected(selected: bool) -> void:
	is_selected = selected
	_update_visual()

func upgrade_demo() -> void:
	building_level += 1
	_update_visual()

func _update_visual() -> void:
	var has_art := art.texture != null
	box.visible = not has_art
	border.visible = not has_art
	label.visible = not has_art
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
