extends Node2D
## What the player bought at a feast stands in the town for good: the winter fair on the sea front with
## its lanterns before the Divanhane, or the golden pavilion with its band; or, for the winners
## of a season, the square of victory (data/ornaments.json).
## Only looks. The winter ornament also keeps the snow (scripts/city_night.gd). Pictures:
## tools/gorsel/sehir3d/senlik.py and mehter.py. Which one is worn: GameState.ornament().

const Town := preload("res://scripts/town_view.gd")
const CityAir := preload("res://scripts/city_air.gd")
const DayLight := preload("res://scripts/day_light.gd")
const Camp := preload("res://scripts/ui/akin_camp.gd")
const DIR := "res://assets/map/senlik/"
## Places are written in units of the akın's field: a unit of the town is one and a half of them.
const UNIT := 1.0 / 1.5
## [picture, its foot]. The sea front between the trees and the sheds stays free at every level.
const SCENES := {
	"kis": [
		["kis_tezgah_0", Vector2(-318, 802)], ["kis_tezgah_1", Vector2(-190, 804)], ["kis_salep", Vector2(-92, 802)],
		["kis_mangal", Vector2(-22, 806)], ["kis_kardan", Vector2(34, 780)], ["kis_tezgah_2", Vector2(116, 804)],
		["kis_tezgah_0", Vector2(262, 803)], ["kis_tezgah_1", Vector2(388, 803)],
		["kis_direk", Vector2(-256, 778)], ["kis_direk", Vector2(-138, 778)], ["kis_direk", Vector2(-24, 770)], ["kis_direk", Vector2(76, 772)], ["kis_direk", Vector2(196, 778)], ["kis_direk", Vector2(326, 778)],
		["kis_direk", Vector2(-236, -122)], ["kis_direk", Vector2(-196, -54)], ["kis_direk", Vector2(-124, -84)], ["kis_direk", Vector2(-96, -14)], ["kis_direk", Vector2(-34, -30)],
	],
	"fetih": [
		["ordu_ota_altin", Vector2(0, 764)], ["ordu_cad_altin", Vector2(-178, 796)], ["ordu_cad_altin", Vector2(-246, 806)], ["ordu_cad_altin", Vector2(196, 798)], ["ordu_cad_altin", Vector2(262, 808)],
		["fetih_flama", Vector2(-132, 818)], ["fetih_flama", Vector2(132, 818)], ["fetih_flama", Vector2(-312, 800)], ["fetih_flama", Vector2(326, 800)],
		["fetih_flama", Vector2(-236, -122)], ["fetih_flama", Vector2(-196, -54)], ["fetih_flama", Vector2(-96, -14)],
	],
	"serdar": [
		["serdar_anit", Vector2(0, 778)], ["serdar_top", Vector2(-124, 800)], ["serdar_top", Vector2(132, 800)],
		["serdar_tug", Vector2(-62, 812)], ["serdar_tug", Vector2(62, 812)], ["serdar_tug", Vector2(-190, 806)], ["serdar_tug", Vector2(202, 806)],
		["fetih_flama", Vector2(-250, 806)], ["fetih_flama", Vector2(262, 806)], ["fetih_flama", Vector2(-318, 802)], ["fetih_flama", Vector2(326, 802)],
		["serdar_tug", Vector2(-236, -122)], ["serdar_tug", Vector2(-196, -54)], ["serdar_tug", Vector2(-124, -84)], ["serdar_tug", Vector2(-96, -14)],
	],
}
## The strings of lanterns, from post to post (numbers in the list above).
const STRINGS := [[8, 9], [9, 10], [10, 11], [11, 12], [12, 13], [14, 15], [15, 16], [14, 16], [16, 17], [17, 18], [16, 18]]
const TOP := 54.0        # where a string is tied to its post
const BULBS := [Color("ffd27a"), Color("ff9a5c"), Color("ffe2a0"), Color("8fd8c8"), Color("ff8a72")]
const BAND := preload("res://assets/map/savas/mehter_altin.webp")
const BAND_AT := Vector2(-388, 812)
const MAN := 0.40
const STEP := 21.0

## Who walks behind the pavilion is not seen (scripts/city_life.gd).
const BEHIND := {"fetih": [Vector2(0, 636), Vector2(88, 728), Vector2(88, 768), Vector2(-88, 768), Vector2(-88, 728)],
	"serdar": [Vector2(0, 726), Vector2(40, 752), Vector2(40, 780), Vector2(-40, 780), Vector2(-40, 752)]}

var kind := ""
## [x, y, size] of every light, for the lamps of the night (scripts/city_night.gd).
var lamps := PackedVector3Array()
var _parts: Array[Node] = []
var _band: Array[Sprite2D] = []
var _bulbs: Array = []      # [where, colour, number]
var _time := 0.0
var _wait := 0.0
var _over: Node2D

func _ready() -> void:
	y_sort_enabled = true
	_over = Node2D.new()
	_over.z_index = 2
	_over.draw.connect(_draw_strings)
	add_child(_over)
	GameState.ornament_changed.connect(refresh)
	GameState.city_changed.connect(refresh)
	GameState.siege_changed.connect(refresh)
	refresh()

func refresh() -> void:
	# An enemy who holds the town camps where the feast would stand.
	var held: bool = Town.holder(GameState.Siege.TOWN) != ""
	var now_: String = "" if held or Town.visiting() else GameState.ornament()
	if now_ == kind:
		return
	kind = now_
	for n in _parts:
		n.queue_free()
	_parts.clear()
	_band.clear()
	_bulbs.clear()
	lamps.clear()
	for p in SCENES.get(kind, []):
		_stand(p[0], p[1])
	if kind == "kis":
		_hang()
	elif kind == "fetih":
		_fall_in()
	var life := get_parent().get_node_or_null("CityLife")
	if life:
		life.behind = PackedVector2Array(BEHIND.get(kind, []))
	set_process(kind == "fetih")
	_over.queue_redraw()
	if kind != "":
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.8)
	var night := get_parent().get_node_or_null("CityNight")
	if night:
		night.dress()

func _stand(key: String, at: Vector2) -> void:
	var camp: bool = key.begins_with("ordu_")
	var p: Array = (GameData.akin if camp else GameData.ornaments)["sprites"][key]
	var s := Sprite2D.new()
	s.texture = load(("res://assets/map/akin/" if camp else DIR) + key + ".webp")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.centered = false
	s.scale = Vector2(p[0], p[1]) * UNIT / s.texture.get_size()
	s.offset = -Vector2(p[2], p[3]) * UNIT / s.scale
	s.position = at
	add_child(s)
	_parts.append(s)
	if key.begins_with("kis_tezgah") or key == "kis_salep":
		lamps.append(Vector3(at.x + 8.0, at.y - 16.0, 40.0))
	elif key == "kis_mangal":
		lamps.append(Vector3(at.x, at.y - 10.0, 46.0))
	elif key == "serdar_anit":
		lamps.append(Vector3(at.x, at.y - 14.0, 56.0))
	elif key.begins_with("ordu_"):
		lamps.append(Vector3(at.x, at.y - 10.0, 60.0 if key == "ordu_ota_altin" else 28.0))

## Strings that sag between the posts, a lantern at every few steps.
func _hang() -> void:
	for n in STRINGS.size():
		var ends := _ends(n)
		var many := maxi(4, int(ends[0].distance_to(ends[1]) / 13.0))
		for i in range(1, many):
			var at := _sag(ends, float(i) / many)
			_bulbs.append([at + Vector2(0, 3.0), BULBS[(i + n) % BULBS.size()], i + n * 7])
			if i % 2:
				lamps.append(Vector3(at.x, at.y + 3.0, 17.0))

func _ends(n: int) -> Array:
	var posts: Array = SCENES["kis"]
	return [(posts[STRINGS[n][0]][1] as Vector2) - Vector2(0, TOP), (posts[STRINGS[n][1]][1] as Vector2) - Vector2(0, TOP)]

static func _sag(ends: Array, u: float) -> Vector2:
	return (ends[0] as Vector2).lerp(ends[1], u) + Vector2(0, 4.0 * u * (1.0 - u) * (6.0 + 0.07 * (ends[0] as Vector2).distance_to(ends[1])))

func _draw_strings() -> void:
	if kind != "kis":
		return
	for n in STRINGS.size():
		var ends := _ends(n)
		var line := PackedVector2Array()
		for i in 13:
			line.append(_sag(ends, i / 12.0))
		_over.draw_polyline(line, Color(0.16, 0.12, 0.09, 0.85), 0.9, true)
	for b in _bulbs:
		var at: Vector2 = b[0]
		_over.draw_rect(Rect2(at + Vector2(-0.9, -3.4), Vector2(1.8, 1.2)), Color(0.2, 0.15, 0.1))
		_over.draw_circle(at, 2.5, b[1])
		_over.draw_circle(at + Vector2(-0.7, -0.8), 0.9, Color(1, 1, 1, 0.75))

## The band in its coats of gold cloth, playing to the town.
func _fall_in() -> void:
	for r in Camp.RANKS:
		var s := Sprite2D.new()
		s.texture = BAND
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.region_enabled = true
		s.region_rect = Rect2(Vector2(0, Camp.PLAYERS.find(r[0])) * Camp.CELL, Camp.CELL)
		s.centered = false
		s.offset = Vector2(-Camp.CELL.x / 2.0, Camp.FOOT - Camp.CELL.y)
		s.scale = Vector2(MAN, MAN)
		s.position = BAND_AT + Vector2(float(r[1]), float(r[2]) * 0.62) * STEP
		add_child(s)
		_parts.append(s)
		_band.append(s)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_wait -= delta
	if _wait > 0.0 or _band.is_empty():
		return
	_wait = 0.06
	var frame := int(_time / Camp.TWO_BEATS * 6.0) % 6
	for s in _band:
		s.region_rect.position.x = frame * Camp.CELL.x
