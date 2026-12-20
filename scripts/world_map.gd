extends Node2D

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
## The sea with every island on a grid, the player's cities and ships under
## way. Keep island art separate from the sea so grid positions and hit tests agree.
const ISLANDS := {
	"mermer": preload("res://assets/map/atlas/ada_1.webp"),
	"kahve": preload("res://assets/map/atlas/ada_2.webp"),
	"guherchile": preload("res://assets/map/atlas/ada_3.webp"),
	"cini": preload("res://assets/map/atlas/ada_0.webp"),
}

signal island_selected(info: Dictionary)

const TILE := Vector2(300, 200)
const CENTER := Vector2(4, 4)
const HIT_RADIUS := 110.0
const C_PLAYER := Color("b8402e")
const RES_COLORS := {
	"mermer": Color("e8e2d6"), "kahve": Color("7a4a30"), "cini": Color("3d6f9c"), "guherchile": Color("cfc7b4"),
}

var selected_id := ""
var _font: Font

func _ready() -> void:
	_font = preload("res://scripts/ui/ui_theme.gd").bold_font()
	var sea := ColorRect.new()
	sea.name = "Sea"
	sea.color = Color("0b3350")
	sea.position = Vector2(-3000, -2000)
	sea.size = Vector2(6000, 4000)
	sea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sea.show_behind_parent = true
	add_child(sea)
	var chart := Sprite2D.new()
	chart.name = "Chart"
	chart.texture = load(UiTheme.art_path("res://assets/map/world_sea.svg"))
	chart.show_behind_parent = true
	add_child(chart)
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
	for id in GameData.island_ids():
		var key: String = GameData.island_data(id).get("resource", "mermer")
		draw_texture_rect(ISLANDS.get(key, ISLANDS["mermer"]), Rect2(island_pos(id) - Vector2(119, 87), Vector2(238, 158)), false)
	for m in GameState.missions:
		_route(m)
	for id in GameData.island_ids():
		_island(id)

func _island(id: String) -> void:
	var p := island_pos(id)
	var isl := GameData.island_data(id)
	if id == selected_id:
		var ring := PackedVector2Array()
		for i in range(49):
			var a := TAU * i / 48.0
			ring.append(p + Vector2(cos(a) * 135.0, sin(a) * 84.0))
		draw_colored_polygon(ring, Color("ffe7a030"))
		draw_polyline(ring, Color("ffe7a0"), 3.0, true)
	var own := GameState.cities.filter(func(c): return c["island"] == id)
	var here: bool = id == GameState.city.get("island", "")
	if not own.is_empty():
		var top := p + Vector2(-8, -78)
		draw_line(top + Vector2(0, 46), top, Color("3b2f25"), 3.5, true)
		draw_colored_polygon(PackedVector2Array([top, top + Vector2(34, 9), top + Vector2(0, 19)]), GameState.flag_color())
	var res: String = isl.get("resource", "")
	var sub := GameData.resource_name(res)
	if not own.is_empty():
		sub += " · %d şehrin" % own.size()
	_plaque(p + Vector2(0, 92), isl.get("name", ""), sub, C_PLAYER if here else RES_COLORS.get(res, Color.GRAY))

func _plaque(at: Vector2, title: String, sub: String, accent: Color) -> void:
	var w := maxf(_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x, _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x) + 26
	var box := Rect2(at.x - w * 0.5, at.y - 22, w, 48)
	draw_rect(Rect2(box.position + Vector2(0, 3), box.size), Color(0, 0, 0, 0.3))
	draw_texture_rect(preload("res://assets/ui/iznik_hud/ada_etiketi.webp"), box, false)
	draw_circle(box.position + Vector2(8, 24), 4, accent)
	_text(at, title, 22, Color("f3e3c2"))
	_text(at + Vector2(0, 19), sub, 16, Color("cdb58a"))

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
	var dir := (b - a).normalized() * (1.0 if m["phase"] == "out" else -1.0)
	# Wake behind the ship.
	for i in range(1, 4):
		draw_circle(ship - dir * (12.0 + i * 11.0) + Vector2(0, 6), 6.0 - i, Color(1, 1, 1, 0.35 - i * 0.08), true, -1.0, true)
	var flip := -1.0 if dir.x < 0.0 else 1.0
	draw_colored_polygon(PackedVector2Array([ship + Vector2(-20 * flip, -2), ship + Vector2(22 * flip, -2), ship + Vector2(14 * flip, 9), ship + Vector2(-14 * flip, 9)]), Color("5e3b20"))
	draw_line(ship + Vector2(0, -2), ship + Vector2(0, -34), Color("3b2f25"), 2.5, true)
	var sail := Color("c0392b") if hostile else Color("f3e3c2")
	draw_colored_polygon(PackedVector2Array([ship + Vector2(2 * flip, -32), ship + Vector2(18 * flip, -8), ship + Vector2(2 * flip, -6)]), sail)
	draw_colored_polygon(PackedVector2Array([ship + Vector2(-2 * flip, -28), ship + Vector2(-14 * flip, -8), ship + Vector2(-2 * flip, -6)]), sail.darkened(0.15))

func _text(at: Vector2, text: String, size: int, color: Color) -> void:
	var w := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string_outline(_font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0.05, 0.08, 0.1, 0.8))
	draw_string(_font, at - Vector2(w * 0.5, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
