extends Node2D
## The player's own sancak on a building: a small flag on a pole at the corner of
## its court, and his arma on the cloth that hangs from its walls. While another
## player holds the city these are the occupier's (GameState.city_banner). The static parts serve every other flag of the game.

const Town := preload("res://scripts/town_view.gd")
const Bunting := preload("res://scripts/bunting.gd")
const Sight := preload("res://scripts/sight.gd")
const SHADER := preload("res://scripts/sancak.gdshader")
## These carry their flags on the roof (scripts/city_air.gd).
const NO_POLE := ["divan", "surlar"]

static var _dye: ShaderMaterial
static var _armies: Dictionary = {}
static var _hung: Dictionary = {}
static var _armas: Dictionary = {}

var _time := 0.0
var _foot := Vector2.INF
var _part := randf() * Sight.STEP
var _cloths: Array = []

## One material for all painted cloth, so that a new colour shows everywhere at once.
static func dye() -> ShaderMaterial:
	if _dye == null:
		_dye = ShaderMaterial.new()
		_dye.shader = SHADER
	_dye.set_shader_parameter("cloth", Town.banner()["color"])
	return _dye

## The colours of an army: its tents, coats and sails.
static func army(owner: String) -> ShaderMaterial:
	if not _armies.has(owner):
		_armies[owner] = ShaderMaterial.new()
		_armies[owner].shader = SHADER
		_armies[owner].set_shader_parameter("all_cloth", 1.0)
	_armies[owner].set_shader_parameter("cloth", GameState.banner_of(owner)["color"])
	return _armies[owner]

## All of them are kept from the start (main.gd): a picture first loaded while drawing
## shows as a white box.
static func arma(id := "") -> Texture2D:
	if _armas.is_empty():
		for e in GameState.EMBLEMS:
			_armas[e] = load("res://assets/ui/emblems/%s.webp" % e)
	if id == "":
		id = GameState.my_banner()["emblem"]
	if id == GameState.OwnArma.ID:
		return GameState.OwnArma.texture() if GameState.OwnArma.texture() else _armas["hilal"]
	if id.begins_with(GameState.OwnArma.PREFIX):
		return Online.arma_of(id.trim_prefix(GameState.OwnArma.PREFIX), _armas["hilal"])
	return _armas.get(id, _armas["hilal"])

## A flag in the wind, swallow-tailed; the ripple runs from the pole to the tip.
static func fly(on: CanvasItem, top: Vector2, length: float, height: float, phase: float, color: Color, emblem: Texture2D = null) -> void:
	if height >= 20.0:
		Bunting.sheet(on, top, length, height, phase, color, emblem)
		return
	var one := Bunting.new()
	one.fly(top, length, height, phase, color, emblem)
	one.hang(on)

## A pole with its gilt knob; foot is where it stands.
static func pole(on: CanvasItem, foot: Vector2, height: float, thick := 2.4) -> Vector2:
	var one := Bunting.new()
	var top := one.pole(foot, height, thick)
	one.hang(on)
	return top

## Cloths on the walls of a building: [top at the pole, top at the free end, foot].
static func cloths(building: String, level: int, straight: bool) -> Array:
	return _places().get(_place(building, level, straight), [])

## Where the 3D building smokes ("smoke") or carries its roof flags ("poles"),
## from the middle of its plot.
static func places(kind: String, building: String, level: int, straight: bool) -> Array:
	return _places().get(kind, {}).get(_place(building, level, straight), [])

static func _place(building: String, level: int, straight: bool) -> String:
	return "%s%s_%d" % [building, "_l" if straight else "", GameData.tier_levels[GameData.tier_for_level(level)]]

static func _places() -> Dictionary:
	if _hung.is_empty():
		_hung = JSON.parse_string(FileAccess.get_file_as_string("res://data/banners.json"))
	return _hung

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(visible)

func show_on(building: String, level: int, footprint: Vector2, straight: bool) -> void:
	visible = building != "" and level > 0
	set_process(visible)
	if not visible:
		return
	_cloths = [] if building == "surlar" else cloths(building, level, straight)
	_foot = Vector2.INF if building in NO_POLE else Vector2(-footprint.x * 0.5 * (0.70 if straight else 0.95), footprint.y * 0.5 * 0.55 if straight else 0.0)
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	_part += delta
	if _part >= Sight.STEP and is_visible_in_tree() and Sight.sees(self, global_position):
		_part = 0.0
		queue_redraw()

func _draw() -> void:
	var banner: Dictionary = Town.banner()
	var emblem := arma(banner["emblem"])
	for c in _cloths:
		# The arma follows the slant of the cloth.
		var from := Vector2(c[0], c[1])
		var along := Vector2(c[2], c[3]) - from
		var down := Vector2(c[4], c[5]) - from
		var side := absf(along.x) * 0.92
		draw_set_transform_matrix(Transform2D(along / along.x * 1.0, Vector2.DOWN, from + along * 0.5 + down * 0.42))
		draw_texture_rect(emblem, Rect2(-side * 0.5, -side * 0.5, side, side), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if _foot != Vector2.INF:
		var flag := Bunting.new()
		flag.fly(flag.pole(_foot, 58.0, 2.4), 34.0, 19.0, _time * 3.8 + global_position.x * 0.01, banner["color"], emblem)
		flag.hang(self)
