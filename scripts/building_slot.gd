extends Area2D

const FOOTPRINT := Vector2(172, 86) * 1.176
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
## Flags, lanterns and the level medallion on top of the art (see building_dress.gd).
var dress: Node2D
var scaffold: Node2D
var gift: Node2D
var _bounce: Tween
var tier := 0

func _ready() -> void:
	set_process(false)
	dress = Node2D.new()
	dress.name = "Dress"
	dress.set_script(preload("res://scripts/building_dress.gd"))
	add_child(dress)
	move_child(dress, art.get_index() + 1)
	scaffold = Node2D.new()
	scaffold.name = "Scaffold"
	scaffold.set_script(preload("res://scripts/scaffold.gd"))
	add_child(scaffold)
	move_child(scaffold, dress.get_index() + 1)
	gift = Node2D.new()
	gift.name = "Gift"
	gift.set_script(preload("res://scripts/gift_bubble.gd"))
	add_child(gift)
	_apply_art()
	_update_visual()

## Shows a building (or an empty plot) at a level; called by the city map.
func apply_state(new_building_id: String, level: int, display_name: String, new_category: String, texture: Texture2D) -> void:
	var grew := is_node_ready() and level > building_level
	building_id = new_building_id
	building_level = level
	tier = GameData.tier_for_level(level) if level > 0 else 0
	building_name = display_name
	category = new_category
	if texture != art_texture:
		art_texture = texture
		if is_node_ready():
			_apply_art()
	if is_node_ready():
		_update_visual()
	if grew:
		_celebrate()

## A gift bag over the roof ("" hides it).
func set_gift(res: String) -> void:
	if gift == null:
		return
	var top := -footprint().y * 0.5
	if art.texture != null:
		# The art's top edge sits a little above the roof (transparent margin).
		top = art.position.y + art.texture.get_size().y * art.scale.y * 0.18
	gift.position = Vector2(0, top - 34.0)
	gift.show_gift(res)

func set_build_progress(progress: float) -> void:
	if not is_equal_approx(progress, build_progress):
		build_progress = progress
		if scaffold:
			scaffold.set_active(progress >= 0.0, footprint())
		queue_redraw()

## Flash on completion without moving the footprint or its touch target.
func _celebrate() -> void:
	if art.texture == null:
		return
	if _bounce:
		_bounce.kill()
	_bounce = create_tween()
	_bounce.tween_property(art, "self_modulate", Color(1.35, 1.22, 1.08), 0.12)
	_bounce.tween_property(art, "self_modulate", Color.WHITE, 0.35)

# The permanent Divan and courtyard are painted into the town square.
# Its slot still owns selection, progress, levels and gifts.
func _in_square() -> bool:
	return slot_id == "slot_01" and building_id == "divan" and show_empty_footprint

func _apply_art() -> void:
	art.visible = not _in_square()
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.texture = art_texture
	if art.texture == null:
		return
	var size := art.texture.get_size()
	art_anchor = Vector2(size.x * 0.5, size.y * 186.0 / 256.0)
	art_footprint_width = size.x * 180.0 / 256.0
	# Keep the same footprint at every tier.
	var ratio := footprint().x / art_footprint_width
	art.scale = Vector2.ONE * ratio
	art.position = -art_anchor * ratio

func hit_base(viewport_point: Vector2) -> bool:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_point
	if _is_open_plot() and local.distance_to(Vector2(0, -30)) <= 16:
		return true
	if art.texture != null or _is_open_plot():
		var point := local.abs() / (footprint() * 0.5)
		return point.length_squared() <= 1.0
	var base := $CollisionShape2D.shape as RectangleShape2D
	return Rect2(-base.size * 0.5, base.size).has_point(local)

func hit_art(viewport_point: Vector2) -> bool:
	if art.texture == null:
		return false
	if _in_square():
		var point := get_global_transform_with_canvas().affine_inverse() * viewport_point
		return Rect2(-197, -53, 394, 76).has_point(point) or Rect2(-99, -109, 198, 112).has_point(point) or Rect2(64, -170, 26, 116).has_point(point)
	var local := art.get_global_transform_with_canvas().affine_inverse() * viewport_point
	return art.is_pixel_opaque(local)

func _is_open_plot() -> bool:
	return show_empty_footprint and building_level == 0 and art_texture == null

func _oval(size: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 48:
		points.append(Vector2.from_angle(TAU * i / 48.0) * size * 0.5)
	return points

func _draw() -> void:
	if art_texture and show_empty_footprint and not _in_square() and slot_id != "slot_08":
		for k in 5:
			draw_colored_polygon(_oval(footprint() * (0.98 - k*0.105)), Color(0.25,0.13,0.05,0.11))
	if _is_open_plot():
		# Leave the ground untouched until selection.
		if is_selected:
			var rim := _oval(footprint())
			draw_colored_polygon(rim, Color("#f3d28a30"))
			rim.append(rim[0])
			draw_polyline(rim, Color("#f3d28a"), 3.0, true)
		# A builder's stake with a gilded "+" disc: a free plot, small and clear.
		var ink := Color("#3b2412")
		draw_line(Vector2(0, 2), Vector2(0, -22), Color("#00000040"), 6.0, true)
		draw_line(Vector2(0, 0), Vector2(0, -22), Color("#7a5232"), 4.0, true)
		var c := Vector2(0, -30)
		draw_circle(c + Vector2(0, 2), 14, Color("#00000050"), true, -1.0, true)
		draw_circle(c, 13, Color("#e2b456"), true, -1.0, true)
		draw_circle(c, 13, Color("#6b4519"), false, 2.0, true)
		draw_circle(c, 9.5, Color("#13233f"), true, -1.0, true)
		draw_line(c + Vector2(-5.5, 0), c + Vector2(5.5, 0), Color("#f3d58a"), 3.0, true)
		draw_line(c + Vector2(0, -5.5), c + Vector2(0, 5.5), Color("#f3d58a"), 3.0, true)
	elif is_selected and art_texture != null:
		# A golden halo on the ground around the chosen building.
		var t := Time.get_ticks_msec() * 0.004
		var glow := 0.55 + 0.25 * sin(t)
		for k in 3:
			var rim := _oval(footprint() * (1.0 - 0.045 * k))
			rim.append(rim[0])
			draw_polyline(rim, Color(1.0, 0.86, 0.45, glow / (k + 1.0)), 7.0 - 2.0 * k, true)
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
	set_process(selected)
	_update_visual()

## The halo of a selected building breathes.
func _process(_delta: float) -> void:
	queue_redraw()

func _update_visual() -> void:
	var has_art := art.texture != null
	box.visible = not has_art and not _is_open_plot()
	if dress:
		dress.visible = has_art
		dress.setup(tier, building_level, footprint())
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
