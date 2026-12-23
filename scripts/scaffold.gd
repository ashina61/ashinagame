extends Node2D
## A building site at work: the footings are dug, the walls go up, then the new
## house stands behind its scaffolding; a house that is being raised a level is
## wrapped in scaffolding at once. Masons hammer, porters bring planks and stone,
## one man shovels sand. The pictures come from tools/gorsel/sehir3d/santiye.py.

const WORKERS := preload("res://assets/map/halk/isci.webp")
const CELL := Vector2(128, 144)
const SCALE := 0.27
## From here on the walls stand; from here on the roof is on.
const WALLS := 0.35
const ROOFED := 0.75
## The site in the pictures: 512 wide, the middle of the plot at (256, 372).
const ART_WIDTH := 512.0
const ART_FOOT := Vector2(256, 372)
const ART_PLOT := 360.0

enum Job { HAMMER, PLANK, STONE, SHOVEL }

var stage := ""
var _new := true
var _foot := Vector2(264, 153)
var _straight := false
var _time := 0.0
var _site: Sprite2D
var _men: Array = []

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
	for man in _men:
		man["node"].queue_free()
	_men.clear()
	_man(Job.PLANK, _edge(0.04), _edge(0.46), 0.0)
	_man(Job.STONE, _edge(0.96), _edge(0.56), 0.6)
	_man(Job.HAMMER, _edge(0.30, 0.76), _edge(0.30, 0.76), 0.2)
	if stage == "temel":
		_man(Job.SHOVEL, _edge(0.68, 0.76), _edge(0.68, 0.76), 0.4)
		_man(Job.HAMMER, Vector2(0, -_foot.y * 0.10), Vector2(0, -_foot.y * 0.10), 0.7)
		return
	var up := Vector2(0, _foot.x * (0.155 if stage == "iskele" else 0.105))   # the planks of the scaffolding
	_man(Job.SHOVEL, _edge(0.02, 0.8), _edge(0.02, 0.8), 0.4)
	_man(Job.HAMMER, _edge(0.74, 0.68) - up, _edge(0.74, 0.68) - up, 0.55)
	_man(Job.PLANK, _edge(0.12, 0.68) - up, _edge(0.42, 0.68) - up, 0.35)

## Along the two sides that face the viewer, from the left corner (0) over the
## front (0.5) to the right one (1); by the sea along the one front.
func _edge(t: float, k := 0.88) -> Vector2:
	var h := _foot * 0.5 * k
	if _straight:
		h *= 0.7071
		return Vector2(lerpf(-h.x, h.x, t), h.y)
	return Vector2(-h.x, 0).lerp(Vector2(0, h.y), t * 2.0) if t < 0.5 else Vector2(0, h.y).lerp(Vector2(h.x, 0), t * 2.0 - 1.0)

func _man(job: Job, from: Vector2, to: Vector2, phase: float) -> void:
	var s := Sprite2D.new()
	s.texture = WORKERS
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.region_enabled = true
	s.region_rect = Rect2(Vector2(job * 2 * CELL.x, 0), CELL)
	s.centered = false
	s.offset = Vector2(-CELL.x * 0.5, -CELL.y + 6.0)
	s.scale = Vector2.ONE * SCALE
	s.position = from
	add_child(s)
	_men.append({"node": s, "job": job, "from": from, "to": to, "phase": phase})

func _process(delta: float) -> void:
	_time += delta
	for man in _men:
		var node: Sprite2D = man["node"]
		var job: int = man["job"]
		var way: Vector2 = man["to"] - man["from"]
		var frame := 0
		if job == Job.PLANK or job == Job.STONE:
			# There with a load, a short rest, and back.
			var round_trip := way.length() * 2.0 / 15.0 + 2.4
			var t := fposmod(_time + float(man["phase"]) * round_trip, round_trip)
			var walk := (round_trip - 2.4) * 0.5
			var at := clampf(t / walk, 0.0, 1.0) if t < walk + 1.2 else 1.0 - clampf((t - walk - 1.2) / walk, 0.0, 1.0)
			node.position = (man["from"] as Vector2) + way * at
			node.flip_h = (way.x < 0.0) != (t >= walk + 1.2)
			frame = int(_time * 3.4 + float(man["phase"]) * 2.0) % 2 if at > 0.0 and at < 1.0 else 0
		elif job == Job.HAMMER:
			# Two quick blows and a breath.
			var beat := fposmod(_time * 1.5 + float(man["phase"]), 1.6)
			frame = 1 if beat < 0.22 or (beat > 0.5 and beat < 0.72) else 0
		else:
			frame = int(fposmod(_time * 0.9 + float(man["phase"]), 2.0))
		node.region_rect.position.x = (job * 2 + frame) * CELL.x
	queue_redraw()

func _draw() -> void:
	# Stone dust where the hammers fall, sand dust round the foot of the site.
	for man in _men:
		if man["job"] == Job.HAMMER:
			var beat := fposmod(_time * 1.5 + float(man["phase"]), 1.6)
			var t := beat / 0.5 if beat < 0.5 else (beat - 0.5) / 0.6
			if t < 1.0:
				var hit: Vector2 = man["node"].position + Vector2(9, -14)
				for i in 4:
					draw_circle(hit + Vector2(cos(i * 1.7 + 0.4), -absf(sin(i * 2.1)) - 0.2) * t * 13.0, 1.7 * (1.0 - t), Color(0.96, 0.92, 0.82, 1.0 - t), true, -1.0, true)
	for k in 4:
		var t := fmod(_time * 0.22 + k / 4.0, 1.0)
		var p := _edge(0.12 + 0.25 * k, 0.9) + Vector2(sin(_time * 0.7 + k) * 5.0 + t * 12.0, -t * _foot.y * 0.22)
		draw_circle(p, 5.0 + 13.0 * t, Color(0.86, 0.80, 0.68, 0.20 * sin(t * PI)), true, -1.0, true)
