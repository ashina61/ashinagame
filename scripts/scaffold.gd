extends Node2D
## A building site at work: the footings are dug, the house's own walls go up (knee-high, then to
## the eaves), then it stands finished behind its scaffolding. A house that is being raised is
## wrapped in scaffolding at once, and if the next level brings a new look, that look rises half
## built in the second half of the work. Masons hammer, porters bring planks and stone, one man
## shovels sand. Pictures: tools/gorsel/sehir3d/santiye.py (footings, scaffolding), insaat.py (houses).

const Crew := preload("res://scripts/crew.gd")
const Job := Crew.Job
## From here on the first courses stand, the walls reach the eaves, the roof is on.
const COURSES := 0.2
const WALLS := 0.5
const ROOFED := 0.85
## A house that is raised to a new look is taken down and built up again from here on.
const REBUILT := 0.45
## The site in the pictures: 512 wide, the middle of the plot at (256, 372).
const ART_FOOT := Vector2(256, 372)
const ART_PLOT := 360.0

## The painted part of the half-built pictures the pages have shown.
static var _cut := {}

var stage := ""
var _foot := Vector2(264, 153)
var _straight := false
var _time := 0.0
var _site: Sprite2D
var _crew: Node2D

func _ready() -> void:
	visible = false
	set_process(false)

## The picture of a half built house: stage "a" (first courses) or "b" (up to the eaves) of a look (0-based).
static func half_built(id: String, look: int, part: String, straight: bool) -> Texture2D:
	for dir in ["liman/", ""] if straight else [""]:
		var path := "res://assets/map/insaat/%s%s_%d%s.webp" % [dir, id, look + 1, part]
		if ResourceLoader.exists(path):
			return load(path)
	return null

## What stands on the plot while it is worked on: "temel", "a", "b" or "iskele". `new_look`: the
## level being built changes what the house looks like.
static func stage_at(progress: float, new_house: bool, new_look: bool) -> String:
	if new_house:
		return "temel" if progress < COURSES else "a" if progress < WALLS else "b" if progress < ROOFED else "iskele"
	return "b" if new_look and progress >= REBUILT else "iskele"

## The house as it stands right now under this job, for the pages that talk about it; null when
## there is no half-built picture of this moment.
static func picture_of(job: Dictionary, progress: float) -> Texture2D:
	if job.is_empty():
		return null
	var level := int(job["target_level"])
	var look := GameData.tier_for_level(level)
	var stage_now := stage_at(progress, level <= 1, look != GameData.tier_for_level(maxi(level - 1, 1)))
	var tex := half_built(job["building"], look, "a" if stage_now == "temel" else stage_now, GameData.straight_at(str(job.get("plot", ""))))
	if tex == null:
		return null
	if not _cut.has(tex.resource_path):
		_cut[tex.resource_path] = Rect2(tex.get_image().get_used_rect())
	var out := AtlasTexture.new()
	out.atlas = tex
	out.region = _cut[tex.resource_path]
	return out

## progress 0..1 while the work runs, below 0 when nobody builds here.
func work(progress: float, new_house: bool, footprint: Vector2, straight: bool, new_look := false) -> void:
	var on := progress >= 0.0
	if on != visible:
		visible = on
		set_process(on)
	if not on:
		stage = ""
		return
	_foot = footprint
	_straight = straight
	var now_at := stage_at(progress, new_house, new_look)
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
	# The half built house itself is the slot's own picture.
	_site.visible = stage in ["temel", "iskele"]
	if _site.visible:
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
	var up := Vector2(0, _foot.x * (0.155 if stage == "iskele" else 0.105 if stage == "b" else 0.06))   # the planks of the scaffolding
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
