extends Area2D

const Sancak := preload("res://scripts/sancak.gd")
const Crew := preload("res://scripts/crew.gd")
const Burst := preload("res://scripts/burst.gd")
const Sign := preload("res://scripts/ui/map_sign.gd")

## A building site of the town: a square of 187 seen from the corner.
const FOOTPRINT := Vector2(264, 153)
## Larger plots (the Divan in the town square) scale the footprint and the art.
var size_scale := 1.0

## Harbour and gate plots lie along the quay and the wall, not along the lanes.
var straight := false

var mark_scale := 1.0

func set_mark_scale(v: float) -> void:
	mark_scale = v
	if dress:
		dress.mark = v
	queue_redraw()

## The name rolls in or out (building_dress.gd, names).
func redraw_name() -> void:
	if dress:
		dress.get_node("Plate").queue_redraw()

func footprint() -> Vector2:
	return FOOTPRINT * size_scale

@export var slot_id: String = "slot_01"
@export var building_name: String = "Boş Arsa"
@export var building_level: int = 0
@export var category: String = "Merkez"

@export var building_id: String = ""
@export var art_texture: Texture2D
var half_built: Texture2D   # stands there instead while its walls go up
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
## The name plate on top of the art (see building_dress.gd).
var dress: Node2D
var scaffold: Node2D
## The people who work in front of a workshop.
var crew: Node2D
## His flag and arma on the building.
var sancak: Node2D
var _staffed := ""
var gift: Node2D
var _bounce: Tween
var tier := 0

func _ready() -> void:
	add_to_group("signs")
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
	art.material = Sancak.dye()
	sancak = Sancak.new()
	sancak.name = "Sancak"
	add_child(sancak)
	move_child(sancak, dress.get_index())
	crew = Crew.new()
	crew.name = "Crew"
	add_child(crew)
	move_child(crew, dress.get_index())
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
		if grew and is_visible_in_tree():
			_part_with(art_texture)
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
		top = art.position.y + art.texture.get_size().y * art.scale.y * GameData.roof_top(art.texture)
	gift.position = Vector2(0, top - 34.0)
	gift.show_gift(res)

func set_ready_up(on: bool) -> void:
	if dress:
		dress.ready_up = on

func set_build_progress(progress: float) -> void:
	if not is_equal_approx(progress, build_progress):
		build_progress = progress
		_staff()
		if scaffold:
			var look := GameData.tier_for_level(building_level + 1)
			scaffold.work(progress, building_level == 0, footprint(), straight, building_level > 0 and look > tier)
			var half: Texture2D = scaffold.half_built(building_id, look, scaffold.stage, straight) if scaffold.stage in ["a", "b"] else null
			if half != half_built:
				half_built = half
				_apply_art()
				_update_visual()
			if building_level == 0 and scaffold.stage == "iskele" and art_texture == null:
				# The new house already stands behind its scaffolding.
				art_texture = GameData.building_texture(building_id, 1, straight)
				_apply_art()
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
	if is_visible_in_tree():
		add_child(Burst.new().setup(footprint()))

## The old look melts away over the new one.
func _part_with(old: Texture2D) -> void:
	if old == null or art.texture == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = old
	ghost.centered = art.centered
	ghost.position = art.position
	ghost.scale = art.scale
	ghost.texture_filter = art.texture_filter
	art.add_sibling(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(ghost.queue_free)

func _apply_art() -> void:
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.texture = half_built if half_built else art_texture
	if art.texture == null:
		return
	var size := art.texture.get_size()
	# Measured from the top by the width: harbour art is taller, its jetty hangs below.
	art_anchor = Vector2(size.x * 0.5, size.x * 186.0 / 256.0)
	art_footprint_width = size.x * 180.0 / 256.0
	# Keep the same footprint at every tier.
	var ratio := footprint().x / art_footprint_width
	art.scale = Vector2.ONE * ratio
	art.position = -art_anchor * ratio

func hit_base(viewport_point: Vector2) -> bool:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_point
	if _is_open_plot() and local.distance_to(Vector2(0, -30) * mark_scale) <= 16 * mark_scale:
		return true
	if art.texture != null or _is_open_plot():
		return Geometry2D.is_point_in_polygon(local, outline())
	var base := $CollisionShape2D.shape as RectangleShape2D
	return Rect2(-base.size * 0.5, base.size).has_point(local)

func hit_art(viewport_point: Vector2) -> bool:
	if art.texture == null:
		return false
	var local := art.get_global_transform_with_canvas().affine_inverse() * viewport_point
	return art.is_pixel_opaque(local)

func _is_open_plot() -> bool:
	return show_empty_footprint and building_level == 0 and art_texture == null and build_progress < 0.0

## The edge of the site: a diamond between the lanes, a rectangle by the sea.
func outline(k := 1.0) -> PackedVector2Array:
	var h := footprint() * 0.5 * k
	if straight:
		h *= 0.7071
		return PackedVector2Array([-h, Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)])
	return PackedVector2Array([Vector2(0, -h.y), Vector2(h.x, 0), Vector2(0, h.y), Vector2(-h.x, 0)])

func _draw() -> void:
	if _is_open_plot():
		# Leave the ground untouched until selection.
		if is_selected:
			var rim := outline()
			draw_colored_polygon(rim, Color("#f3d28a30"))
			rim.append(rim[0])
			draw_polyline(rim, Color("#f3d28a"), 3.0, true)
		Sign.stake(self, Vector2.ZERO, mark_scale, GameState.plot_lock(slot_id) != "")
	elif is_selected and art_texture != null:
		# A golden halo on the ground around the chosen building.
		var t := Time.get_ticks_msec() * 0.004
		var glow := 0.55 + 0.25 * sin(t)
		for k in 3:
			var rim := outline(1.0 - 0.03 * k)
			rim.append(rim[0])
			draw_polyline(rim, Color(1.0, 0.86, 0.45, glow / (k + 1.0)), 7.0 - 2.0 * k, true)
	if build_progress >= 0.0:
		_draw_progress()

## Bronze progress bar under the footprint while construction runs.
func _draw_progress() -> void:
	# Harbour works run down into the sea: there the bar goes with the name.
	var afloat := art.texture != null and art.texture.get_height() > art.texture.get_width()
	var bar := Rect2(-48, footprint().y * (1.1 if afloat else 0.5) + 6, 96, 10)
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

## Workshops have their people at work; while the masons are there they step aside.
func _staff() -> void:
	if crew == null:
		return
	var who := building_id if building_level > 0 and build_progress < 0.0 else ""
	var guests := GameData.guests_at(building_level) if who != "" else 0
	var key := "%s %d" % [who, guests]
	if key != _staffed:
		_staffed = key
		crew.staff(who, footprint(), straight, guests)

func _update_visual() -> void:
	_staff()
	if sancak:
		sancak.show_on(building_id if art.texture and half_built == null else "", building_level, footprint(), straight)
	var has_art := art.texture != null
	box.visible = not has_art and not _is_open_plot()
	if dress:
		dress.visible = has_art and half_built == null
		dress.title = GameData.short_name(building_id)
		dress.straight = straight
		dress.afloat = has_art and art.texture.get_height() > art.texture.get_width()
		dress.setup(building_level, footprint())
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
