extends RefCounted
## The camp of an army on the field of an akın (scripts/ui/akin_page.gd): the pavilion, the tents,
## the healers' tent, the fire, breastworks and batteries, and the mehter that plays among them.
## Where they stand is the battle's own matter (sim.camp, sim.works); here they are put up before
## the eye and drawn. Pictures: tools/gorsel/sehir3d/akin.py ("ordu_") and mehter.py.

const Akin := preload("res://scripts/core/akin.gd")
const Sancak := preload("res://scripts/sancak.gd")
## The drawings are made larger than the tents stand on the field.
const DRAWN := 0.62
const CELL := Vector2(176, 190)
const FOOT := 42.0
const PLAYERS := ["basi", "davul", "zurna", "boru", "nakkare", "zil", "cevgan", "kos", "tug"]
## Six pictures for two beats of the march (108 to the minute).
const TWO_BEATS := 120.0 / 108.0
## [who, how far to the front, how far aside], in steps between two men.
const RANKS := [
	["kos", -2.5, -1.3], ["kos", -2.5, 1.3], ["tug", -3.4, -2.6], ["tug", -3.4, 2.6],
	["davul", -0.9, -2.2], ["nakkare", -0.9, -0.75], ["nakkare", -0.9, 0.75], ["davul", -0.9, 2.2],
	["zurna", 0.45, -2.0], ["boru", 0.45, -0.7], ["boru", 0.45, 0.7], ["zurna", 0.45, 2.0],
	["zil", 1.7, -1.5], ["cevgan", 1.9, 0.0], ["zil", 1.7, 1.5], ["basi", 3.2, 0.0]]

## The band of a beaten army: rows of runners, then what they leave behind (mehter.py mehter_kac).
const LEFT := {"davul": 0, "kos": 1, "nakkare": 1, "boru": 2, "zil": 3, "zurna": 4, "tug": 5, "cevgan": 5, "basi": 5}
const RUN := 150.0
const GONE := 4.2

class Thing:
	var pos := Vector2.ZERO
	var key := ""        # a picture of the camp, or "" for a player of the band
	var row := 0
	var face := 1.0
	var tone := "al"
	var born := 0.0
	var flag := {}
	var runs := INF      # when he throws it all down and takes to his heels
	var way := Vector2.ZERO
	var man := -1        # which of the runners, once he runs
	var left := -1       # what lies where he stood
	var struck := INF    # when the sancak comes down

var things: Array = []
var lamps: Array = []         # [where, how wide, how bright]
var fires: Array[Vector2] = []
var _scale := 1.0
var _man := 1.0
var _pictures := {}
var _bands := {}
var _beaten := {}
var _t := 0.0
var _blot: Texture2D = preload("res://scripts/city_air.gd").blot()

## The colour of the player's own camp: gold cloth when the ornament of the Fetih is worn.
static func mine() -> String:
	return "altin" if GameState.ornament() == "fetih" else "al"

func setup(sim: Akin, pictures: Dictionary, man: float) -> void:
	_scale = sim.camp_scale() * DRAWN
	_man = man
	_pictures = pictures
	for tone in ["al", "mavi"] + (["altin"] if mine() == "altin" else []):
		_bands[tone] = load("res://assets/map/savas/mehter_%s.webp" % tone)
		_beaten[tone] = load("res://assets/map/savas/mehter_kac_%s.webp" % tone)

## The tents go up one after the other, the greatest first.
func pitch(camp: Dictionary, tone: String, banner: Dictionary, at_once := false) -> void:
	var i := 0
	for p in camp["parts"]:
		if p["k"] == "mehter":
			play(p["at"], signf((camp["way"] as Vector2).x), tone, INF if at_once else _t + 1.2)
			continue
		var t := Thing.new()
		t.pos = p["at"]
		t.key = {"ota": "ordu_ota_" + tone, "cad": "ordu_cad_" + tone, "revir": "ordu_revir"}.get(p["k"], p["k"])
		t.born = -9.0 if at_once else _t + i * 0.13
		if p["k"] == "ota":
			t.flag = banner
			lamps.append([t.pos + Vector2(0, -10), 120.0, 0.75])
		elif p["k"] == "ates":
			fires.append(t.pos)
			lamps.append([t.pos, 130.0, 0.85])
		things.append(t)
		i += 1

func dig(work: Dictionary) -> void:
	var t := Thing.new()
	t.pos = work["at"]
	t.key = "ordu_%s_%d" % [work["k"], work["way"]]
	t.born = _t
	things.append(t)

## The band falls in round this place, its face to this side.
func play(at: Vector2, face: float, tone: String, from := INF) -> void:
	var step := 52.0 * _man
	for r in RANKS:
		var t := Thing.new()
		t.pos = at + Vector2(float(r[1]) * (face if face != 0.0 else 1.0), float(r[2]) * 0.66) * step
		t.row = PLAYERS.find(r[0])
		t.face = face if face != 0.0 else 1.0
		t.tone = tone
		t.born = -9.0 if from == INF else from + absf(r[2]) * 0.1
		things.append(t)

## The army of these colours is beaten: its band falls silent, drops what it holds and runs away
## from this place, and its sancak comes down.
func rout(tone: String, from: Vector2) -> void:
	for t in things:
		if t.key == "" and t.tone == tone and t.runs == INF:
			t.runs = _t + randf_range(0.35, 1.3)
			var way: Vector2 = t.pos - from
			if absf(way.x) > absf(way.y) * 0.5:
				way.y *= 0.15
			t.way = way.normalized().rotated(randf_range(-0.16, 0.16))
		elif not t.flag.is_empty() and t.key.ends_with(tone):
			t.struck = _t + 0.5

func step(delta: float) -> void:
	_t += delta
	var fled := []
	for t in things:
		if t.man >= 0:
			t.pos += t.way * RUN * _man / 0.72 * delta
		elif t.key == "" and t.left < 0 and _t >= t.runs:
			var him := Thing.new()
			him.pos = t.pos + Vector2(0, 1)
			him.tone = t.tone
			him.way = t.way
			him.face = 1.0 if t.way.x >= 0.0 else -1.0
			him.runs = _t
			him.man = 2 if PLAYERS[t.row] in ["basi", "tug"] else (0 if PLAYERS[t.row] in ["zurna", "nakkare", "kos"] else 1)
			fled.append(him)
			t.left = LEFT[PLAYERS[t.row]]
	things.append_array(fled)
	things = things.filter(func(t): return t.man < 0 or _t - t.runs < GONE)

func _grown(t: Thing) -> float:
	var u := clampf((_t - t.born) / 0.42, 0.0, 1.0)
	return 1.0 + 2.7 * pow(u - 1.0, 3.0) + 1.7 * pow(u - 1.0, 2.0)

func draw(on: CanvasItem, t: Thing) -> void:
	var g := _grown(t)
	if g <= 0.02:
		return
	if t.man >= 0 or t.left >= 0:
		var gone := clampf((GONE - (_t - t.runs)) / 0.8, 0.0, 1.0) if t.man >= 0 else 1.0
		var cell := Vector2(t.left, 3) if t.man < 0 else Vector2(int(_t * 11.0 + t.runs * 7.0) % 6, t.man)
		if t.man >= 0:
			on.draw_texture_rect(_blot, Rect2(t.pos + Vector2(-17, -7) * _man * 1.6, Vector2(40, 14) * _man * 1.6), false, Color(0.05, 0.04, 0.02, 0.5 * gone))
		on.draw_set_transform(t.pos, 0.0, Vector2(_man * t.face, _man))
		on.draw_texture_rect_region(_beaten[t.tone], Rect2(Vector2(-CELL.x / 2.0, FOOT - CELL.y), CELL), Rect2(cell * CELL, CELL), Color(1, 1, 1, gone))
		on.draw_set_transform(Vector2.ZERO)
		return
	if t.key == "":
		var beat := Audio.battle_beat()
		var frame := int((beat if beat >= 0.0 else _t) / TWO_BEATS * 6.0) % 6 if t.runs == INF else 0
		on.draw_texture_rect(_blot, Rect2(t.pos + Vector2(-17, -7) * _man * 1.6, Vector2(40, 14) * _man * 1.6), false, Color(0.05, 0.04, 0.02, 0.6))
		on.draw_set_transform(t.pos, 0.0, Vector2(_man * t.face, _man) * Vector2(1.0, g))
		on.draw_texture_rect_region(_bands[t.tone], Rect2(Vector2(-CELL.x / 2.0, FOOT - CELL.y), CELL), Rect2(Vector2(frame, t.row) * CELL, CELL), Color(1, 1, 1, minf(1.0, g)))
		on.draw_set_transform(Vector2.ZERO)
		return
	var p: Array = GameData.akin["sprites"][t.key]
	on.draw_set_transform(t.pos, 0.0, Vector2(_scale * (0.7 + 0.3 * g), _scale * g))
	on.draw_texture_rect(_pictures[t.key], Rect2(-Vector2(p[2], p[3]), Vector2(p[0], p[1])), false)
	on.draw_set_transform(Vector2.ZERO)
	if not t.flag.is_empty() and g > 0.6:
		var top: Vector2 = Sancak.pole(on, t.pos + Vector2(84, 22) * _scale, 150.0 * _scale * g, 4.0 * _scale)
		var down := clampf((_t - t.struck) / 1.6, 0.0, 1.0)
		if down >= 1.0:
			return
		Sancak.fly(on, top + Vector2(0, 3 + 96.0 * _scale * down * down), 84.0 * _scale * (1.0 - 0.45 * down), 50.0 * _scale, _t * 5.0, t.flag["color"], Sancak.arma(t.flag.get("emblem", "hilal")))
