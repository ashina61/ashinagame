extends Node2D
## The sea with every island on a grid, the player's cities and ships under
## way. Placeholder drawing until the world map art arrives (stage 4 list).

signal island_selected(info: Dictionary)

const TILE := Vector2(300, 200)
const CENTER := Vector2(4, 4)
const HIT_RADIUS := 110.0
const RES_COLORS := {
	"mermer": Color("e8e2d6"), "kahve": Color("7a4a30"), "cini": Color("3d6f9c"), "guherchile": Color("cfc7b4"),
}

var selected_id := ""
var _font: Font

func _ready() -> void:
	_font = preload("res://scripts/ui/ui_theme.gd").bold_font()
	var sea := ColorRect.new()
	sea.name = "Sea"
	sea.color = Color(0.09, 0.16, 0.2)
	sea.position = Vector2(-2000, -1400)
	sea.size = Vector2(4000, 2800)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sea.show_behind_parent = true
	add_child(sea)
	GameState.missions_changed.connect(queue_redraw)
	GameState.city_changed.connect(queue_redraw)

func _process(_delta: float) -> void:
	if visible and not GameState.missions.is_empty():
		queue_redraw()

func island_pos(island_id: String) -> Vector2:
	return (Vector2(GameData.island_data(island_id).get("grid", CENTER)) - CENTER) * TILE

func screen_point(island_id: String) -> Vector2:
	return get_global_transform_with_canvas() * island_pos(island_id)

func select_at(viewport_point: Vector2) -> void:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_point
	var best := ""
	var best_d := HIT_RADIUS
	for id in GameData.island_ids():
		var d := local.distance_to(island_pos(id))
		if d < best_d:
			best_d = d
			best = id
	if best == "":
		return
	selected_id = best
	queue_redraw()
	island_selected.emit(info(best))

func info(island_id: String) -> Dictionary:
	var isl := GameData.island_data(island_id)
	var own: Array = GameState.cities.filter(func(c): return c["island"] == island_id)
	return {
		"kind": "island", "id": island_id, "name": isl.get("name", ""), "resource": isl.get("resource", ""),
		"neighbors": isl.get("neighbors", []).size(), "own": own.map(func(c): return c["name"]),
		"distance": GameState.travel_seconds(GameState.city.get("island", ""), island_id),
	}

func clear_selection() -> void:
	selected_id = ""
	queue_redraw()

func _draw() -> void:
	# Faint sea chart grid.
	for x in range(-5, 6):
		draw_line(Vector2((x - 0.5) * TILE.x, -5 * TILE.y), Vector2((x - 0.5) * TILE.x, 5 * TILE.y), Color(1, 1, 1, 0.04), 2.0)
	for y in range(-5, 6):
		draw_line(Vector2(-5 * TILE.x, (y - 0.5) * TILE.y), Vector2(5 * TILE.x, (y - 0.5) * TILE.y), Color(1, 1, 1, 0.04), 2.0)
	for m in GameState.missions:
		_route(m)
	for id in GameData.island_ids():
		_island(id)

func _island(id: String) -> void:
	var p := island_pos(id)
	var isl := GameData.island_data(id)
	var seed_value := hash(id)
	var pts := PackedVector2Array()
	for i in range(18):
		var a := TAU * i / 18.0
		var wobble := 1.0 + 0.12 * sin(a * 3.0 + float(seed_value % 7)) + 0.06 * cos(a * 5.0 + float(seed_value % 5))
		pts.append(p + Vector2(cos(a) * 95.0, sin(a) * 58.0) * wobble)
	if id == selected_id:
		var glow := PackedVector2Array()
		for q in pts:
			glow.append(p + (q - p) * 1.18)
		draw_colored_polygon(glow, Color("e5b76d55"))
	draw_colored_polygon(pts, Color("d9c79a"))
	var inner := PackedVector2Array()
	for q in pts:
		inner.append(p + (q - p) * 0.78 + Vector2(0, -3))
	draw_colored_polygon(inner, Color("8f9a5c"))
	# Special resource badge.
	var res: String = isl.get("resource", "")
	draw_circle(p + Vector2(54, -8), 16, Color("2a1f17"), true, -1.0, true)
	draw_circle(p + Vector2(54, -8), 12, RES_COLORS.get(res, Color.GRAY), true, -1.0, true)
	var own := GameState.cities.filter(func(c): return c["island"] == id)
	if not own.is_empty():
		draw_line(p + Vector2(-20, -2), p + Vector2(-20, -52), Color("4a3a26"), 3.0, true)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-20, -52), p + Vector2(8, -44), p + Vector2(-20, -36)]), Color("a0523a"))
	_text(p + Vector2(0, 92), isl.get("name", ""), 22, Color("f3e3c2"))
	var sub := GameData.resource_name(res)
	if not own.is_empty():
		sub += " · %d şehrin" % own.size()
	_text(p + Vector2(0, 114), sub, 17, Color("cdb58a"))

func _route(m: Dictionary) -> void:
	var hostile: bool = m["kind"] == "attack_in"
	var a: Vector2
	if hostile:
		a = island_pos(m.get("origin", m["island"]))
	else:
		var from_index := GameState.city_index(m["from"])
		if from_index < 0:
			return
		a = island_pos(GameState.cities[from_index]["island"])
	var b := island_pos(m["island"])
	draw_dashed_line(a, b, Color("d0563ccc") if hostile else Color("e5b76d99"), 3.0, 14.0)
	var t: float
	var now := GameState.now()
	if m["phase"] == "out":
		t = inverse_lerp(float(m["depart"]), float(m["arrive"]), now)
	else:
		t = 1.0 - inverse_lerp(float(m["arrive"]), float(m["back"]), now)
	var ship := a.lerp(b, clampf(t, 0.0, 1.0))
	draw_colored_polygon(PackedVector2Array([ship + Vector2(-16, 0), ship + Vector2(16, 0), ship + Vector2(10, 8), ship + Vector2(-10, 8)]), Color("6b4a2c"))
	draw_colored_polygon(PackedVector2Array([ship + Vector2(0, -26), ship + Vector2(14, -2), ship + Vector2(0, -2)]), Color("c0392b") if hostile else Color("f3e3c2"))

func _text(at: Vector2, text: String, size: int, color: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string_outline(_font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.05, 0.08, 0.1, 0.8))
	draw_string(_font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
