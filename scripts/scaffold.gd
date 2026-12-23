extends Node2D
## A building site at work: the footings are dug, the walls go up, then the new
## house stands behind its scaffolding; a house that is being raised a level is
## wrapped in scaffolding at once. Masons hammer, porters bring planks and stone,
## one man shovels sand. The pictures come from tools/gorsel/sehir3d/santiye.py.

const Crew := preload("res://scripts/crew.gd")
const Job := Crew.Job
## From here on the walls stand; from here on the roof is on.
const WALLS := 0.35
const ROOFED := 0.75
## The site in the pictures: 512 wide, the middle of the plot at (256, 372).
const ART_FOOT := Vector2(256, 372)
const ART_PLOT := 360.0

var stage := ""
var _new := true
var _foot := Vector2(264, 153)
var _straight := false
var _time := 0.0
var _site: Sprite2D
var _crew: Node2D

func _ready() -> void:
	visible = false
	set_process(false)

## progress 0..1 while the work runs, below 0 when nobody builds here.
func work(progress: float, new_house: bool, footprint: Vector2, straight: bool) -> void:
	var on := progress >= 0.0
	if on != visible:
		visible = on
		set_process(on)
	if not on:
		stage = ""
		return
	_new = new_house
	_foot = footprint
	_straight = straight
	var now_at := "temel" if new_house and progress < WALLS else "duvar" if new_house and progress < ROOFED else "iskele"
	if now_at != stage:
		stage = now_at
		_raise()

func _raise() -> void:
	if _site == null:
		_site = Sprite2D.new()
		_site.centered = false
		_site.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_site.show_behind_parent = true
		add_child(_site)
	_site.texture = load("res://assets/map/santiye/%s%s.webp" % [stage, "_l" if _straight else ""])
	var k := _foot.x / ART_PLOT * (1.0 if stage == "iskele" else 1.3)
	_site.scale = Vector2.ONE * k
	_site.position = -ART_FOOT * k
	if _crew == null:
		_crew = Crew.new()
		add_child(_crew)
	_crew.clear()
	_crew.add(Job.PLANK, _edge(0.04), _edge(0.46), 0.0)
	_crew.add(Job.STONE, _edge(0.96), _edge(0.56), 0.6)
	_crew.add(Job.HAMMER, _edge(0.30, 0.76), _edge(0.30, 0.76), 0.2)
	if stage == "temel":
		_crew.add(Job.SHOVEL, _edge(0.68, 0.76), _edge(0.68, 0.76), 0.4)
		_crew.add(Job.HAMMER, Vector2(0, -_foot.y * 0.10), Vector2(0, -_foot.y * 0.10), 0.7)
		return
	var up := Vector2(0, _foot.x * (0.155 if stage == "iskele" else 0.105))   # the planks of the scaffolding
	_crew.add(Job.SHOVEL, _edge(0.02, 0.8), _edge(0.02, 0.8), 0.4)
	_crew.add(Job.HAMMER, _edge(0.74, 0.68) - up, _edge(0.74, 0.68) - up, 0.55)
	_crew.add(Job.PLANK, _edge(0.12, 0.68) - up, _edge(0.42, 0.68) - up, 0.35)

func _edge(t: float, k := 0.88) -> Vector2:
	return Crew.edge(_foot, _straight, t, k)

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	# Sand dust round the foot of the site.
	for k in 4:
		var t := fmod(_time * 0.22 + k / 4.0, 1.0)
		var p := _edge(0.12 + 0.25 * k, 0.9) + Vector2(sin(_time * 0.7 + k) * 5.0 + t * 12.0, -t * _foot.y * 0.22)
		draw_circle(p, 5.0 + 13.0 * t, Color(0.86, 0.80, 0.68, 0.20 * sin(t * PI)), true, -1.0, true)
