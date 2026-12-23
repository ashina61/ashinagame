extends Node2D
## People at work: they hammer, shovel, and walk to and fro with planks and
## stone. Used by the building sites (scripts/scaffold.gd) and, two or three at
## a time, by the workshops of the town (scripts/building_slot.gd).

enum Job { HAMMER, PLANK, STONE, SHOVEL }

const SHEET := preload("res://assets/map/halk/isci.webp")
const CELL := Vector2(128, 144)
const SCALE := 0.27

## Who works in front of which building: job, from and to along the front edge.
const WORKSHOPS := {
	"tersane": [[Job.HAMMER, 0.12, 0.12], [Job.PLANK, 0.62, 0.95], [Job.HAMMER, 0.32, 0.32]],
	"neccarhane": [[Job.HAMMER, 0.16, 0.16], [Job.PLANK, 0.60, 0.94]],
	"baltaci_ocagi": [[Job.PLANK, 0.06, 0.38], [Job.HAMMER, 0.80, 0.80]],
	"tascibasi": [[Job.HAMMER, 0.18, 0.18], [Job.STONE, 0.60, 0.94]],
	"tophane": [[Job.SHOVEL, 0.80, 0.80], [Job.STONE, 0.05, 0.36]],
	"baruthane": [[Job.SHOVEL, 0.18, 0.18], [Job.STONE, 0.62, 0.94]],
	"fisekhane": [[Job.HAMMER, 0.82, 0.82]],
	"cinihane": [[Job.SHOVEL, 0.18, 0.18], [Job.STONE, 0.62, 0.92]],
	"ambar": [[Job.STONE, 0.06, 0.38], [Job.PLANK, 0.62, 0.94]],
	"antrepo": [[Job.PLANK, 0.06, 0.38], [Job.STONE, 0.62, 0.94]],
	"iskele": [[Job.STONE, 0.05, 0.36], [Job.PLANK, 0.62, 0.95]],
	"bedesten": [[Job.STONE, 0.62, 0.92]],
	"mimar_odasi": [[Job.STONE, 0.08, 0.36]],
}

var _time := 0.0
var _men: Array = []

func _ready() -> void:
	set_process(not _men.is_empty())

func clear() -> void:
	for man in _men:
		man["node"].queue_free()
	_men.clear()
	set_process(false)
	queue_redraw()

func add(job: Job, from: Vector2, to: Vector2, phase: float) -> void:
	var s := Sprite2D.new()
	s.texture = SHEET
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.region_enabled = true
	s.region_rect = Rect2(Vector2(job * 2 * CELL.x, 0), CELL)
	s.centered = false
	s.offset = Vector2(-CELL.x * 0.5, -CELL.y + 6.0)
	s.scale = Vector2.ONE * SCALE
	s.position = from
	add_child(s)
	_men.append({"node": s, "job": job, "from": from, "to": to, "phase": phase})
	set_process(true)

## The people of a workshop; nobody stands before any other building.
func staff(building: String, footprint: Vector2, straight: bool) -> void:
	clear()
	var i := 0
	for w in WORKSHOPS.get(building, []):
		add(w[0], edge(footprint, straight, w[1], 0.96), edge(footprint, straight, w[2], 0.96), 0.2 + 0.37 * i)
		i += 1

## Along the two sides that face the viewer, from the left corner (0) over the
## front (0.5) to the right one (1); by the sea along the one front.
static func edge(footprint: Vector2, straight: bool, t: float, k := 0.88) -> Vector2:
	var h := footprint * 0.5 * k
	if straight:
		h *= 0.7071
		return Vector2(lerpf(-h.x, h.x, t), h.y)
	return Vector2(-h.x, 0).lerp(Vector2(0, h.y), t * 2.0) if t < 0.5 else Vector2(0, h.y).lerp(Vector2(h.x, 0), t * 2.0 - 1.0)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	for man in _men:
		var node: Sprite2D = man["node"]
		var job: int = man["job"]
		var phase: float = man["phase"]
		var way: Vector2 = man["to"] - man["from"]
		var frame := 0
		if job == Job.PLANK or job == Job.STONE:
			# There with a load, a short rest, and back.
			var round_trip := way.length() * 2.0 / 15.0 + 2.4
			var t := fposmod(_time + phase * round_trip, round_trip)
			var walk := (round_trip - 2.4) * 0.5
			var at := clampf(t / walk, 0.0, 1.0) if t < walk + 1.2 else 1.0 - clampf((t - walk - 1.2) / walk, 0.0, 1.0)
			node.position = (man["from"] as Vector2) + way * at
			node.flip_h = (way.x < 0.0) != (t >= walk + 1.2)
			frame = int(_time * 3.4 + phase * 2.0) % 2 if at > 0.0 and at < 1.0 else 0
		elif job == Job.HAMMER:
			# Two quick blows and a breath.
			var beat := fposmod(_time * 1.5 + phase, 1.6)
			frame = 1 if beat < 0.22 or (beat > 0.5 and beat < 0.72) else 0
		else:
			frame = int(fposmod(_time * 0.9 + phase, 2.0))
		node.region_rect.position.x = (job * 2 + frame) * CELL.x
	queue_redraw()

func _draw() -> void:
	# Stone dust where the hammers fall.
	for man in _men:
		if man["job"] != Job.HAMMER:
			continue
		var beat := fposmod(_time * 1.5 + float(man["phase"]), 1.6)
		var t := beat / 0.5 if beat < 0.5 else (beat - 0.5) / 0.6
		if t < 1.0:
			var hit: Vector2 = man["node"].position + Vector2(9, -14)
			for i in 4:
				draw_circle(hit + Vector2(cos(i * 1.7 + 0.4), -absf(sin(i * 2.1)) - 0.2) * t * 13.0, 1.7 * (1.0 - t), Color(0.96, 0.92, 0.82, 1.0 - t), true, -1.0, true)
