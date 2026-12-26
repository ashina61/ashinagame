extends Node2D
## The towers in the streets of the town: guard posts with archers and gun batteries, raised by the
## ruler on free sites (core/kule.gd) or, in the town of another, as its wall brings them. In an akın
## they shoot, and what stands near them takes less harm (core/akin.gd); here they stand with their
## flag, rise course by course while the masons are at them, and the free sites light up when the
## player is to pick one (offer).

const Town := preload("res://scripts/town_view.gd")
const Kule := preload("res://scripts/core/kule.gd")
const Sancak := preload("res://scripts/sancak.gd")
const Sight := preload("res://scripts/sight.gd")
const DIR := "res://assets/map/akin/"
const GUNS := "res://assets/map/savas/agir_al_yon.webp"
const GUN := Vector2(256, 216)
const GUN_FOOT := 60.0
## People walk round them.
const CLEAR := Vector2(46, 27)
const GOOD := Color("7be07f")

var _shown := ""
var _time := 0.0
var _part := 0.0
var _art := {}      # the pictures of what stands here, held as long as it is drawn
var _offered := ""  # the kind that waits for a site
var _rings: Node2D

func _ready() -> void:
	y_sort_enabled = true
	_rings = Node2D.new()
	_rings.z_index = 3
	_rings.draw.connect(_draw_rings)
	add_child(_rings)
	GameState.plot_changed.connect(func(_p: String): refresh())
	GameState.siege_changed.connect(refresh)
	GameState.towers_changed.connect(refresh)
	refresh()

func refresh() -> void:
	var look := 1 if Town.building_level("surlar") < 8 else 2
	var job: Dictionary = {} if Town.visiting() else GameState.towers.job()
	var works := Town.posts()
	var now := "%s %s %d %s" % [works, job.get("site", ""), look, Town.banner()["color"]]
	if now == _shown:
		return
	_shown = now
	for c in get_children():
		if c != _rings:
			remove_child(c)
			c.queue_free()
	var used := {}
	if not job.is_empty():
		var at := Kule.site(int(job["site"]))
		works = works + [[job["kind"], at.x, at.y, -1]]
	for w in works:
		_take(w[0], look, used)
		var n := Node2D.new()
		n.position = Vector2(w[1], w[2])
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		n.draw.connect(_draw_rising.bind(n, String(w[0]), look) if int(w[3]) == -1 else _draw_work.bind(n, String(w[0]), look))
		add_child(n)
	_art = used

func _take(kind: String, look: int, into: Dictionary) -> void:
	for key in (["savun_tabya", "savun_tabya_on", "gun"] if kind == "tabya" else ["savun_karakol_%d" % look]):
		into[key] = _art[key] if _art.has(key) else load(GUNS if key == "gun" else DIR + key + ".webp")

func _process(delta: float) -> void:
	_part += delta
	if _part < Sight.STEP * 2.0 or Sight.covered or not is_visible_in_tree():
		return
	_time += _part
	_part = 0.0
	for c in get_children():
		if c != _rings and Sight.sees(self, c.position):
			c.queue_redraw()
	if _offered != "":
		_rings.queue_redraw()

# --- Picking a site --------------------------------------------------------------------------

## Lights up the free sites for a tower of this kind; "" puts them out.
func offer(kind: String) -> void:
	_offered = kind
	_rings.queue_redraw()

func _local(viewport_point: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * viewport_point

## The offered site under a tap, or -1. A finger is as wide as 90 units at the usual height.
func site_at(viewport_point: Vector2) -> int:
	var at := _local(viewport_point)
	var best := -1
	var least := maxf(90.0, 46.0 / get_global_transform_with_canvas().get_scale().x)
	for i in GameState.towers.free_sites():
		var d := at.distance_to(Kule.site(i) - Vector2(0, 30))
		if d < least:
			least = d
			best = i
	return best

## Does the tap meet a tower of ours?
func hit(viewport_point: Vector2) -> bool:
	if Town.visiting():
		return false
	var at := _local(viewport_point)
	var here := Town.posts().map(func(w): return Vector2(w[1], w[2]))
	if not GameState.towers.job().is_empty():
		here.append(Kule.site(int(GameState.towers.job()["site"])))
	return here.any(func(p): return Rect2(p.x - 50.0, p.y - 105.0, 100.0, 128.0).has_point(at))

func _draw_rings() -> void:
	if _offered == "":
		return
	var pulse := 0.5 + 0.5 * sin(_time * 4.0)
	for i in GameState.towers.free_sites():
		var at := Kule.site(i)
		if not Sight.sees(self, at):
			continue
		_rings.draw_set_transform(at, 0.0, Vector2(1.0, 0.58))
		_rings.draw_circle(Vector2.ZERO, 58.0, Color(GOOD, 0.26 + 0.16 * pulse))
		_rings.draw_arc(Vector2.ZERO, 58.0 + 5.0 * pulse, 0.0, TAU, 40, Color(GOOD, 0.95), 6.0, true)
		_rings.draw_line(Vector2(-22, 0), Vector2(22, 0), Color.WHITE, 8.0)
		_rings.draw_line(Vector2(0, -26), Vector2(0, 26), Color.WHITE, 6.0)
	_rings.draw_set_transform(Vector2.ZERO)

# --- Drawing ---------------------------------------------------------------------------------

func _place(key: String) -> Rect2:
	var p: Array = GameData.akin["sprites"][key]
	var k := 1.0 / float(GameData.akin["town"]["scale"])
	return Rect2(-Vector2(p[2], p[3]) * k, Vector2(p[0], p[1]) * k)

func _picture(on: Node2D, key: String) -> Rect2:
	var r := _place(key)
	on.draw_texture_rect(_art[key], r, false)
	return r

func _draw_work(on: Node2D, kind: String, look: int) -> void:
	if kind == "tabya":
		_picture(on, "savun_tabya")
		# The gun looks down the longer street, out of the town.
		var away := on.position - Vector2(0, -160)
		var row := 0 if away.y > 0.0 else 2
		on.draw_set_transform(Vector2(0, 4), 0.0, Vector2(-0.48 if away.x < 0.0 else 0.48, 0.48))
		on.draw_texture_rect_region(_art["gun"], Rect2(Vector2(-GUN.x / 2.0, GUN_FOOT - GUN.y), GUN), Rect2(Vector2(0, row * GUN.y), GUN))
		on.draw_set_transform(Vector2.ZERO)
		_picture(on, "savun_tabya_on")
		return
	var r := _picture(on, "savun_karakol_%d" % look)
	var top: Vector2 = Sancak.pole(on, Vector2(-4, r.position.y + 4.0), 34.0, 2.6)
	Sancak.fly(on, top + Vector2(0, 2), 28.0, 17.0, _time * 5.0 + on.position.x, Town.banner()["color"])

## The lower courses stand already, poles and planks are round the rest.
func _draw_rising(on: Node2D, kind: String, look: int) -> void:
	var key := "savun_tabya" if kind == "tabya" else "savun_karakol_%d" % look
	var share: float = GameState.towers.share()
	var r := _place(key)
	var tex: Texture2D = _art[key]
	var part := 0.3 + 0.7 * share
	var size := tex.get_size()
	on.draw_texture_rect_region(tex, Rect2(r.position + Vector2(0, r.size.y * (1.0 - part)), Vector2(r.size.x, r.size.y * part)),
		Rect2(0, size.y * (1.0 - part), size.x, size.y * part))
	var wood := Color("7a5631")
	var high := r.size.y * 0.72
	var half := 38.0
	for x in [-half, 0.0, half]:
		var foot := Vector2(x, 14.0 - absf(x) * 0.24)
		on.draw_line(foot, foot - Vector2(0, high), wood.darkened(0.25), 4.0)
	for step in 3:
		var y := 14.0 - high * (0.34 + step * 0.3)
		on.draw_line(Vector2(-half - 5.0, y - 9.0), Vector2(0, y), wood, 5.0)
		on.draw_line(Vector2(0, y), Vector2(half + 5.0, y - 9.0), wood.lightened(0.12), 5.0)
	var bar := Rect2(-44, r.position.y - 18.0, 88, 12)
	on.draw_rect(bar.grow(3.0), Color("0e2a3f"))
	on.draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), Color("e2b869"))

## Pushes one who walks through a post or battery round it.
static func round_works(at: Vector2, places: PackedVector2Array) -> Vector2:
	for p in places:
		var off := (at - p) / CLEAR
		var d := off.length()
		if d < 1.0:
			return p + (off / d if d > 0.05 else Vector2(1, 0)) * CLEAR
	return at
