extends Control
## The film of a battle: the armies march in, shoot, clash and fall, a wall comes
## down, ships burn and sink. It only shows what the report says: the men of a side
## stand for its units, and as many of them fall in a round as the report counts.
## Pictures: tools/gorsel/sehir3d/savas.py (men, guns, ships) and alan.py (fields).

signal round_begun(index: int)
signal finished

const Sancak := preload("res://scripts/sancak.gd")
const CityAir := preload("res://scripts/city_air.gd")
const DIR := "res://assets/map/savas/"
## The field in its own units; the armies meet along a line that falls to the right.
const FIELD := Vector2(600, 1002)
const ALONG := Vector2(0.865, 0.502)
const AHEAD := Vector2(0.865, -0.502)
const INTRO := 2.4
const ROUND := 3.0
const OUTRO := 3.4
const MEN := 26
const SHIPS := 8
const WALK := 0
const STRIKE := 4
const STRUCK := 7
const DOWN := 8
const CHEER := 9
const ROWS := ["azap", "yeniceri", "kemankes", "tufekci", "humbaraci", "lagimci", "asci", "cerrah", "sipahi", "deli"]
const GUNS := ["topcu", "sahi", "mancinik"]
const FLEET := ["cektiri", "kadirga", "bastarda", "kalyon", "mavna", "ates_kayigi", "levazim"]
## [cell, foot above the cell's lower edge, scale]
const CUT := {"er": [Vector2(176, 168), 20.0, 0.66], "agir": [Vector2(288, 176), 20.0, 0.69], "gemi": [Vector2(448, 352), 56.0, 0.41]}
## The wall: where its foot crosses the middle of the field, one step along it, its height.
const WALL_FOOT := Vector2(300, 432)
const WALL_STEP := Vector2(1.0607, 0.6152)
const WALK_UP := Vector2(9, -108)
const TOWER_UP := Vector2(0, -152)
const TOWERS := [-150.0, 46.0, 166.0]
const WALL_SLOTS := [92.0, -72.0, 118.0, -98.0, 220.0, -124.0, 78.0, -200.0, 134.0, -50.0, 196.0, -224.0, 236.0, -178.0]
const LADDERS := [-96.0, -196.0, 226.0]
const BREACH := 108.0

class Actor:
	var id := ""
	var side := 0
	var role := ""
	var sheet := ""
	var row := 0
	var dies := 99       # the round in which it falls
	var dies_at := 0.5   # and when in that round
	var pos := Vector2.ZERO
	var goal := Vector2.ZERO
	var home := Vector2.ZERO
	var beat := 0.0      # its own rhythm
	var fight := false   # in the front line
	var up := false      # on the wall
	var ladder := -1
	var hidden := false
	var gone := false
	var falling := -1.0
	var moving := false
	var flee := false
	var shots: Array = []
	var shot := -9.0
	var struck := false

var sea := false
var siege := false
var defending := false
var live := false
var quiet := false       # no losses in numbers (the prologue)
var phase := "intro"
var turn := 0
var clock := 0.0

var _report: Dictionary
var _men: Array = []
var _shots: Array = []
var _puffs: Array = []
var _words: Array = []
var _sheets: Dictionary = {}
var _flags: Array = [{}, {}]
var _poles: Array = [Vector2.INF, Vector2.INF]
var _time := 0.0
var _shake := 0.0
var _world := Control.new()
var _ground := TextureRect.new()
var _breach: Sprite2D
var _stage := Control.new()
var _blot: Texture2D
var _rng := RandomNumberGenerator.new()
var _wall_falls := 99     # the round that brings the wall down
var _down := false

## fight: a report of Battle.fight or Battle.result; foe: {"color", "emblem"} of the enemy.
func setup(fight: Dictionary, at_sea: bool, defense: bool, foe: Dictionary, running := false) -> void:
	_report = fight
	sea = at_sea
	defending = defense
	live = running
	siege = int(fight.get("wall_start", 0)) > 0 and not sea
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	_blot = CityAir.blot()
	_world.mouse_filter = MOUSE_FILTER_IGNORE
	_world.size = FIELD
	add_child(_world)
	_ground.texture = scene()
	_ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ground.size = FIELD
	_ground.mouse_filter = MOUSE_FILTER_IGNORE
	if sea:
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/ui/battle_sea.gdshader")
		_ground.material = m
	_world.add_child(_ground)
	if siege:
		_breach = Sprite2D.new()
		_breach.centered = false
		_breach.texture = load(DIR + "gedik.webp")
		_breach.position = GEDIK.position
		_breach.scale = GEDIK.size / _breach.texture.get_size()
		_world.add_child(_breach)
	_stage.size = FIELD
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stage.draw.connect(_draw_stage)
	_world.add_child(_stage)
	for side in 2:
		var own := side == own_side()
		var tone := "al" if own else "mavi"
		for kind in (["gemi"] if sea else ["er", "agir"]):
			_sheets[[kind, side]] = load(DIR + "%s_%s.webp" % [kind, tone])
		_flags[side] = GameState.my_banner() if own else foe
	_find_breach()
	_enlist()
	resized.connect(_fit)
	_fit()

## The part of the siege picture that changes when the wall comes down.
const GEDIK := Rect2(325, 320, 235, 262)

func scene() -> Texture2D:
	return load(DIR + ("deniz.webp" if sea else ("kusatma.webp" if siege else "meydan.webp")))

## The same battle some rounds later.
func renew(fight: Dictionary, running: bool) -> void:
	_report = fight
	live = running
	_men.clear()
	_find_breach()
	_enlist()

func own_side() -> int:
	return 1 if defending else 0

func _fit() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var k := size.x / FIELD.x
	var h := size.y / k
	# The fight stays in the middle of what the bars above leave free.
	var mid := 470.0 if not sea else 500.0
	var y := clampf((h + 90.0) / 2.0 - mid, minf(0.0, h - FIELD.y), 0.0)
	if h > FIELD.y:
		k = size.y / FIELD.y
		y = 0.0
	_world.set_meta("home", Vector2((size.x / k - FIELD.x) / 2.0, y))
	_world.set_meta("k", k)
	_aim()

func _aim() -> void:
	var k: float = _world.get_meta("k", 1.0)
	var home: Vector2 = _world.get_meta("home", Vector2.ZERO)
	# A slow step towards the fight, and a jolt with every gun.
	var near := 1.0
	if phase == "round":
		near = 1.03 + 0.03 * sin(_time * 0.5)
	elif phase == "intro":
		near = 1.0 + 0.03 * clampf(clock / INTRO, 0.0, 1.0)
	# A small fight is watched from close by.
	near *= lerpf(1.42, 1.0, clampf((_men.size() - (3.0 if sea else 8.0)) / (8.0 if sea else 26.0), 0.0, 1.0)) if not siege else 1.0
	var eye := Vector2(300, 480)
	var jolt := Vector2(sin(_time * 71.0), cos(_time * 57.0)) * 5.0 * _shake
	_world.scale = Vector2(k, k) * near
	_world.position = (home + eye - eye * near + jolt) * k

## The round that brings the wall down.
func _find_breach() -> void:
	var before := int(_report.get("wall_start", 0))
	var rounds: Array = _report["rounds"]
	for i in rounds.size():
		var after := int(rounds[i].get("wall", 0))
		if before > 0 and after <= 0:
			_wall_falls = i
		before = after

# --- Who stands for whom ---------------------------------------------------------------------

func _enlist() -> void:
	for side in 2:
		var key := "attacker" if side == 0 else "defender"
		var start: Dictionary = _report[key]["start"]
		var total := 0
		for id in start:
			total += int(start[id])
		var room := SHIPS if sea else MEN
		for id in start:
			var n := int(start[id])
			var data: Dictionary = GameData.unit(id)
			var role: String = data.get("role", "front")
			var sheet := "gemi" if id in FLEET else ("agir" if id in GUNS else "er")
			if n <= 0 or (sheet == "er" and not id in ROWS) or (sheet == "gemi") != sea:
				continue
			var most := 4 if role == "artillery" else (2 if role == "support" else room)
			var figures := clampi(roundi(n * minf(1.0, room / float(total))), 1, most)
			var fallen := []
			var left := n
			var rounds: Array = _report["rounds"]
			for i in rounds.size():
				left -= int(rounds[i].get(key + "_lost", {}).get(id, 0))
				while figures - fallen.size() > ceili(figures * left / float(n)):
					fallen.append(i)
			for j in figures:
				var a := Actor.new()
				a.id = id
				a.side = side
				a.role = role
				a.sheet = sheet
				a.row = (FLEET if sheet == "gemi" else (GUNS if sheet == "agir" else ROWS)).find(id)
				_rng.seed = hash([side, id, j])
				a.beat = _rng.randf()
				a.dies_at = _rng.randf_range(0.22, 0.86)
				# The first in a row are not always the first to fall.
				var turn_of := (j * 5 + 3) % figures if figures % 5 != 0 else j
				if turn_of < fallen.size():
					a.dies = fallen[turn_of]
				_men.append(a)

func on_field(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, FIELD).grow(20.0).has_point(at)

func standing(side: int) -> int:
	return _men.filter(func(a): return a.side == side and not a.gone and a.falling < 0.0).size()

# --- Where everybody stands ------------------------------------------------------------------

## Sends each man to his place in the line. The first rank that is left holds the front.
func _form(snap: bool) -> void:
	for side in 2:
		var ranks := {"front": [], "flank": [], "ranged": [], "artillery": [], "support": [], "fleet": []}
		for a in _men:
			if a.side == side and not a.gone and a.falling < 0.0:
				a.fight = false
				a.up = false
				a.ladder = -1
				a.hidden = false
				ranks[a.role].append(a)
		if sea:
			_form_fleet(side, ranks["fleet"] + ranks["support"])
		elif siege and side == 1:
			_man_the_wall(ranks)
		else:
			_form_army(side, ranks)
	for a in _men:
		if snap or a.goal == Vector2.INF:
			a.pos = a.home
		a.goal = a.home

func _push() -> float:
	var share := [0.0, 0.0]
	for side in 2:
		var all := _men.filter(func(a): return a.side == side).size()
		share[side] = standing(side) / maxf(all, 1.0)
	return clampf((share[0] - share[1]) * 60.0, -46.0, 46.0)

func _form_army(side: int, ranks: Dictionary) -> void:
	var way := 1.0 if side == 0 else -1.0
	var centre := Vector2(300, 492) + AHEAD * _push()
	var back := Vector2(-0.30, 1.0) * way
	var gap := 25.0
	var width := 430.0
	if siege:
		centre = WALL_FOOT + Vector2(-10, 62)
		gap = 0.0
		if _down:
			centre = WALL_FOOT + WALL_STEP * BREACH + Vector2(-34, 70)
			width = 300.0
	var depth := 0.0
	var first := true
	var lines := []
	var front: Array = ranks["front"]
	while front.size() > 9:
		lines.append(front.slice(0, 9))
		front = front.slice(9)
	lines.append(front)
	lines.append(ranks["ranged"])
	lines.append(ranks["artillery"])
	lines.append(ranks["support"])
	var reach := 60.0
	for i in lines.size():
		var line: Array = lines[i]
		if line.is_empty():
			continue
		var guns: bool = line[0].role == "artillery"
		if not first:
			depth += 74.0 if guns else 50.0
		var step := minf(108.0 if guns else 54.0, width / maxf(line.size(), 1.0))
		for j in line.size():
			var a: Actor = line[j]
			var f := (j - (line.size() - 1) / 2.0) * step
			if first:
				reach = maxf(reach, absf(f))
			a.fight = first and not guns
			a.home = centre - AHEAD * gap * way + ALONG * f + back * depth + Vector2(a.beat * 10.0 - 5.0, fmod(a.beat * 7.0, 1.0) * 10.0 - 5.0)
			if siege and side == 0 and not _down and first and a.role == "front" and j < LADDERS.size():
				a.ladder = j
				a.home = _foot(LADDERS[j]) + Vector2(-16, 26)
		first = false
	var wing: Array = ranks["flank"]
	for j in wing.size():
		var a: Actor = wing[j]
		var out := 1.0 if j % 2 == 0 else -1.0
		var f := clampf(out * (reach + 66.0 + (j / 2) * 62.0), -262.0, 262.0)
		a.fight = true
		a.home = centre - AHEAD * (gap + 14.0) * way + ALONG * f + back * (14.0 + 34.0 * int((j / 2) * 62.0 > 200.0 - reach))
	for line in lines + [wing]:
		for a in line:
			var edge := 58.0 if a.role == "flank" else 34.0
			a.home.x = clampf(a.home.x, edge, 600.0 - edge)

func _foot(u: float) -> Vector2:
	return WALL_FOOT + WALL_STEP * u

## The defenders: shooters and guns on the towers and the walk, the rest where there is
## room; behind the breach they come down and close it with their bodies.
func _man_the_wall(ranks: Dictionary) -> void:
	var towers := TOWERS.duplicate()
	for a in ranks["artillery"]:
		if towers.is_empty():
			a.hidden = true
			a.home = _foot(BREACH) + Vector2(10, -60)
		else:
			a.up = true
			a.home = _foot(towers.pop_front()) + TOWER_UP
	var slots := WALL_SLOTS.filter(func(u): return not _down or u < 60.0 or u > 156.0)
	var guard: Array = ranks["ranged"].duplicate()
	var foot: Array = ranks["front"] + ranks["flank"]
	if not _down:
		guard += foot + ranks["support"]
	for a in guard:
		if slots.is_empty():
			a.hidden = true
			a.home = _foot(BREACH) + Vector2(10, -40)
		else:
			a.up = true
			a.home = _foot(slots.pop_front()) + WALK_UP
	if _down:
		if foot.is_empty():
			foot = guard.slice(0, 5)
			for a in foot:
				a.up = false
				a.hidden = false
		for j in foot.size():
			var a: Actor = foot[j]
			var row := j / 5
			a.fight = row == 0
			a.home = _foot(BREACH) + Vector2(8, 16) + ALONG * ((j % 5 - (mini(foot.size(), 5) - 1) / 2.0) * 38.0) + Vector2(8, -26) * row
			a.hidden = row > 2
		for a in ranks["support"]:
			a.hidden = true
			a.home = _foot(BREACH) + Vector2(10, -40)

func _form_fleet(side: int, ships: Array) -> void:
	var way := 1.0 if side == 0 else -1.0
	var centre := Vector2(296, 520) + AHEAD * _push() * 0.6
	for j in ships.size():
		var a: Actor = ships[j]
		var row := j / 4
		var in_row := mini(4, ships.size() - row * 4)
		var f := (j % 4 - (in_row - 1) / 2.0) * 104.0 + row * 40.0 * way
		a.fight = row == 0
		a.home = centre - AHEAD * 74.0 * way + ALONG * f + Vector2(-0.34, 1.0) * way * (row * 118.0 + 12.0)
		a.home.x = clampf(a.home.x, 76.0, 524.0)

# --- The course of the film -------------------------------------------------------------------

func start() -> void:
	_reset(0)
	phase = "intro"
	clock = 0.0
	for a in _men:
		var way := -1.0 if a.side == 0 else 1.0
		if a.up:
			continue
		a.pos = a.home + AHEAD * way * (250.0 if not sea else 300.0) + Vector2(0, 60) * -way * 0.0
	Audio.play("muster" if not sea else "ship", -4.0)

## The beginning of a round, everybody in his place.
func seek(index: int) -> void:
	_reset(index)
	_begin(index)

func _reset(index: int) -> void:
	_shots.clear()
	_puffs.clear()
	_words.clear()
	_poles = [Vector2.INF, Vector2.INF]
	turn = index
	_down = siege and _wall_falls < index
	for a in _men:
		a.gone = a.dies < index
		a.falling = -1.0
		a.struck = false
		a.flee = false
	_form(true)
	if _breach:
		_breach.modulate.a = 1.0 if _down else 0.0
	_stage.queue_redraw()

func _begin(index: int) -> void:
	phase = "round"
	turn = index
	clock = 0.0
	_form(false)
	for a in _men:
		a.shots = []
		if a.gone or a.hidden or a.falling >= 0.0:
			continue
		var ammo := int(GameData.unit(a.id).get("ammo", 0))
		if sea and a.role == "fleet" and a.id != "ates_kayigi":
			a.shots = [0.15 + a.beat * 0.9, 1.45 + fmod(a.beat * 3.7, 1.0) * 1.0]
		elif a.role == "ranged" and index < ammo:
			a.shots = [0.45 + a.beat * 0.4, 1.75 + a.beat * 0.4]
		elif a.role == "artillery" and index < ammo:
			a.shots = [0.35 + a.beat * 1.2]
		if a.dies == index:
			a.shots = a.shots.filter(func(t): return t < a.dies_at * ROUND)
	if not sea and index % 3 == 0:
		Audio.play("nara", -7.0)
	round_begun.emit(index)

## One step of the film; the replay calls it while it plays.
func advance(delta: float) -> void:
	_time += delta
	clock += delta
	_shake = maxf(0.0, _shake - delta * 2.6)
	if _breach and _down:
		_breach.modulate.a = move_toward(_breach.modulate.a, 1.0, delta * 6.0)
	match phase:
		"intro":
			if clock >= INTRO:
				_begin(0)
		"round":
			_play_round(delta)
			if clock >= ROUND:
				var next := turn + 1
				if next < _report["rounds"].size():
					_begin(next)
				else:
					_close()
		"end":
			if clock >= OUTRO:
				phase = "over"
				finished.emit()
	for a in _men:
		_move(a, delta)
	_fly(delta)
	_aim()
	_stage.queue_redraw()

func _play_round(delta: float) -> void:
	var u := clock / ROUND
	for a in _men:
		if a.gone or a.falling >= 0.0:
			continue
		if a.dies == turn and u >= a.dies_at:
			_fell(a)
			continue
		while not a.shots.is_empty() and clock >= a.shots[0]:
			a.shots.pop_front()
			a.shot = _time
			_shoot(a)
	if siege and _wall_falls == turn and not _down and u > 0.6:
		_topple()
	if not sea and int(_time * 5.0) != int((_time - delta) * 5.0) and _men.any(func(a): return a.fight and not a.moving and a.side == 0) and randf() < 0.55:
		Audio.play("kilic", randf_range(-16.0, -10.0))
	if u > 0.88 and _words.is_empty() and not quiet:
		for side in 2:
			var lost := GameState.Battle.count(_report["rounds"][turn].get(("attacker" if side == 0 else "defender") + "_lost", {}))
			if lost > 0:
				_words.append({"text": "−%d" % lost, "own": side == own_side(), "t": 0.0,
					"at": _crowd(side) + Vector2(0, -74)})

## The middle of what is left of a side.
func _crowd(side: int) -> Vector2:
	var sum := Vector2.ZERO
	var n := 0
	for a in _men:
		if a.side == side and not a.gone and not a.hidden:
			sum += a.pos
			n += 1
	return sum / n if n > 0 else (Vector2(190, 620) if side == 0 else Vector2(410, 380))

func _close() -> void:
	clock = 0.0
	if live:
		phase = "over"
		finished.emit()
		return
	phase = "end"
	var won := 0 if _report["won"] else 1
	for a in _men:
		if a.gone or a.falling >= 0.0:
			continue
		a.shots = []
		a.fight = false
		if a.side != won and not a.up:
			a.flee = true
			a.goal = a.pos + AHEAD * (-520.0 if a.side == 0 else 520.0) * (0.7 + a.beat * 0.5)
	Audio.play("victory" if (won == own_side()) else "defeat", -3.0)
	if won == own_side() and not sea:
		Audio.play("nara", -5.0)

func _fell(a: Actor) -> void:
	a.falling = 0.0
	if a.up:
		a.goal = _foot((a.pos.x - WALL_FOOT.x) / WALL_STEP.x) + Vector2(-8, 26)
	elif a.ladder >= 0:
		a.up = true
		a.goal = _foot(LADDERS[a.ladder]) + Vector2(-20, 26)
	if a.sheet == "agir":
		_burst(a.pos + Vector2(0, -14), 0.9)
	elif a.sheet == "gemi":
		if a.id == "ates_kayigi":
			a.goal = _crowd(1 - a.side)
		else:
			_burst(a.pos + Vector2(0, -26), 1.3)
			_puff(a.pos + Vector2(0, -40), Vector2(0, -26), 20, 80, Color(0.15, 0.13, 0.12, 0.8), 2.2)

func _topple() -> void:
	_down = true
	_shake = 1.0
	Audio.play("yikim")
	for i in 26:
		var at := _foot(BREACH + randf_range(-46, 46)) + Vector2(0, randf_range(-100, 14))
		_puff(at, Vector2(randf_range(-26, 14), randf_range(-26, 6)), 26, randf_range(80, 130), Color(0.80, 0.72, 0.60, 0.85), randf_range(1.1, 2.1), randf() * 0.25)
	for i in 14:
		_shots.append({"kind": "rubble", "from": _foot(BREACH + randf_range(-40, 40)) + Vector2(0, randf_range(-100, -40)), "to": _foot(BREACH + randf_range(-60, 60)) + Vector2(randf_range(-70, -10), randf_range(20, 70)), "t": 0.0, "life": randf_range(0.45, 0.8), "arc": 34.0, "size": randf_range(2.5, 6.0)})
	for a in _men:
		if a.ladder >= 0:
			a.ladder = -1
	_form(false)

# --- Shot and smoke --------------------------------------------------------------------------

func _target(side: int) -> Vector2:
	var foes := _men.filter(func(a): return a.side != side and not a.gone and not a.hidden and a.falling < 0.6)
	if foes.is_empty():
		return Vector2(470, 380) if side == 0 else Vector2(150, 640)
	var a: Actor = foes[randi() % foes.size()]
	return a.pos + Vector2(randf_range(-22, 22), randf_range(-10, 10))

func _shoot(a: Actor) -> void:
	var way := 1.0 if a.side == 0 else -1.0
	var to := _target(a.side)
	match a.id:
		"kemankes":
			_shots.append({"kind": "arrow", "from": a.pos + Vector2(14 * way, -38), "to": to + Vector2(0, -22), "t": 0.0, "life": 0.62, "arc": 90.0, "size": 1.0})
			Audio.play("oklar", -11.0)
		"tufekci":
			_flash(a.pos + Vector2(26 * way, -40), 0.45, way)
			_shots.append({"kind": "bullet", "from": a.pos + Vector2(28 * way, -40), "to": to + Vector2(0, -24), "t": 0.0, "life": 0.16, "arc": 0.0, "size": 1.0})
			Audio.play("tufek", -10.0)
		"humbaraci":
			_shots.append({"kind": "bomb", "from": a.pos + Vector2(12 * way, -50), "to": to, "t": 0.0, "life": 0.8, "arc": 110.0, "size": 4.0})
		"mancinik":
			_shots.append({"kind": "stone", "from": a.pos + Vector2(10 * way, -56), "to": _aim_wall(a, to), "t": 0.0, "life": 1.0, "arc": 170.0, "size": 6.0})
		"topcu", "sahi":
			_flash(a.pos + Vector2(44 * way, -30), 1.0 if a.id == "topcu" else 1.4, way)
			_shots.append({"kind": "ball", "from": a.pos + Vector2(44 * way, -30), "to": _aim_wall(a, to), "t": 0.0, "life": 0.34, "arc": 14.0, "size": 4.0 if a.id == "topcu" else 5.5})
			_shake = maxf(_shake, 0.45)
			Audio.play("top", -6.0)
		_:
			var small: bool = a.id == "cektiri"
			for i in (1 if small else 3):
				var muzzle: Vector2 = a.pos + Vector2((16.0 - 22.0 * i) * way, -14.0 + 4.0 * i)
				_flash(muzzle, 0.5 if small else 0.75, way, i * 0.09)
				_shots.append({"kind": "ball", "from": muzzle, "to": to + Vector2(randf_range(-34, 34), randf_range(-16, 22)), "t": -i * 0.09, "life": 0.5, "arc": 34.0, "size": 3.4})
			Audio.play("top", -9.0 if not small else -14.0)

## Guns batter the wall while it stands.
func _aim_wall(a: Actor, to: Vector2) -> Vector2:
	if siege and a.side == 0 and not _down:
		return _foot(BREACH + randf_range(-38, 38)) + Vector2(0, randf_range(-84, -18))
	return to

func _fly(delta: float) -> void:
	for s in _shots:
		s["t"] += delta
		if s["t"] >= s["life"]:
			_land(s)
	_shots = _shots.filter(func(s): return s["t"] < s["life"])
	for p in _puffs:
		p["t"] += delta
	_puffs = _puffs.filter(func(p): return p["t"] < p["life"])
	for w in _words:
		w["t"] += delta
	_words = _words.filter(func(w): return w["t"] < 1.5)
	if sea:
		for a in _men:
			if a.id == "ates_kayigi" and not a.gone and randf() < delta * 16.0:
				_puff(a.pos + Vector2(randf_range(-20, 20), -14), Vector2(0, -40), 15, 5, Color(1.0, randf_range(0.45, 0.8), 0.15, 0.9), 0.5)
				_puff(a.pos + Vector2(randf_range(-14, 14), -30), Vector2(8, -34), 10, 34, Color(0.2, 0.18, 0.17, 0.4), 1.2)

func _land(s: Dictionary) -> void:
	var at: Vector2 = s["to"]
	match s["kind"]:
		"arrow", "bullet", "rubble":
			_puff(at + Vector2(0, 14), Vector2(0, -8), 5, 16, Color(0.72, 0.62, 0.48, 0.5), 0.5)
		"bomb":
			_burst(at, 0.8)
			_shake = maxf(_shake, 0.25)
			Audio.play("top", -13.0)
		_:
			if sea:
				if randf() < 0.55:
					_burst(at + Vector2(0, -20), 0.6)
				else:
					for i in 5:
						_puff(at + Vector2(randf_range(-6, 6), 0), Vector2(randf_range(-16, 16), randf_range(-86, -40)), 9, 16, Color(0.92, 0.97, 1.0, 0.85), 0.55)
					Audio.play("suya", -13.0)
			else:
				_burst(at, 0.75, siege and not _down)
				_shake = maxf(_shake, 0.35)

func _burst(at: Vector2, power: float, stone := false) -> void:
	_puff(at, Vector2.ZERO, 46 * power, 20, Color(1.0, 0.86, 0.45, 0.95), 0.18)
	for i in 6:
		var way := Vector2.from_angle(randf() * TAU)
		if not stone:
			_puff(at + way * 6.0, way * 30.0 * power + Vector2(0, -20), 20 * power, 8, Color(1.0, 0.55, 0.16, 0.9), 0.32)
		_puff(at + way * 8.0, way * 24.0 * power + Vector2(0, -22), 18 * power, 56 * power, Color(0.76, 0.68, 0.56, 0.75) if stone else Color(0.34, 0.31, 0.29, 0.6), randf_range(0.7, 1.3))

func _flash(at: Vector2, power: float, way: float, late := 0.0) -> void:
	_puff(at, Vector2(40 * way, 0), 30 * power, 12, Color(1.0, 0.88, 0.5, 1.0), 0.13, late)
	for i in 4:
		_puff(at + Vector2(i * 7.0 * way * power, 0), Vector2((44 - i * 9) * way, -12 - 6 * i) * power, 12 * power, 50 * power, Color(0.93, 0.92, 0.90, 0.75), 0.9 + 0.25 * i, late)

func _puff(at: Vector2, speed: Vector2, from: float, to: float, color: Color, life: float, late := 0.0) -> void:
	if _puffs.size() < 220:
		_puffs.append({"at": at, "speed": speed, "from": from, "to": to, "color": color, "life": life, "t": -late})

# --- Steps and blows -------------------------------------------------------------------------

func _move(a: Actor, delta: float) -> void:
	if a.gone:
		return
	if a.falling >= 0.0:
		a.falling += delta
		if a.up:
			a.pos = a.pos.move_toward(a.goal, delta * 460.0 * minf(1.0, a.falling * 2.6))
		elif a.id == "ates_kayigi" and not a.struck:
			a.pos = a.pos.move_toward(a.goal, delta * 230.0)
			if a.pos.distance_to(a.goal) < 30.0:
				a.struck = true
				a.falling = 1.0
				_burst(a.pos, 2.0)
				_shake = 0.8
				Audio.play("top", -3.0)
		return
	var pace := (150.0 if a.role == "flank" else 96.0) if not sea else 110.0
	if phase == "intro":
		pace = maxf(pace, (270.0 if not sea else 320.0) / (INTRO - 0.35))
	if a.flee:
		pace *= 1.25
	var to := a.goal
	if a.ladder >= 0 and phase == "round":
		# Up the ladder, thrown back, and up again.
		var climb := minf(1.0, fmod(_time * 0.34 + a.beat, 1.0) * 1.35)
		to = a.home.lerp(_foot(LADDERS[a.ladder]) + Vector2(-2, -66), clampf(climb, 0.0, 1.0))
		a.pos = a.pos.move_toward(to, delta * (90.0 if climb < 0.98 else 240.0))
		a.moving = true
		return
	if a.role == "flank" and phase == "round" and a.fight:
		var way := 1.0 if a.side == 0 else -1.0
		to += AHEAD * way * (sin(_time * 2.3 + a.beat * TAU) * 24.0 - 4.0)
	var before := a.pos
	a.pos = a.pos.move_toward(to, pace * delta)
	a.moving = before.distance_to(a.pos) > pace * delta * 0.35

func _frame(a: Actor) -> int:
	var tick := _time + a.beat * 3.0
	if a.falling >= 0.0:
		return STRUCK if a.falling < 0.22 or a.up and a.pos.distance_to(a.goal) > 3.0 else DOWN
	if phase in ["end", "over"] and not a.flee and not live:
		return CHEER if fmod(tick * 1.4, 1.0) < 0.62 else WALK + 1
	if a.moving and not (a.role == "flank" and a.fight and phase == "round" and sin(_time * 2.3 + a.beat * TAU) > 0.45):
		return WALK + int(tick * 9.0) % 4
	if phase != "round":
		return WALK + 1
	if a.role == "ranged" and not a.fight or a.up and a.role == "ranged":
		if _time - a.shot < 0.28:
			return STRIKE + 1
		if not a.shots.is_empty() and a.shots[0] - clock < 0.55:
			return STRIKE
		return STRIKE + 2
	if a.fight or a.up:
		var beat := fmod(tick * 1.5, 1.0)
		return STRIKE if beat < 0.38 else (STRIKE + 1 if beat < 0.62 else STRIKE + 2)
	return CHEER if fmod(tick * 0.5, 1.0) < 0.16 else WALK + 1

# --- The picture -----------------------------------------------------------------------------

func _draw_stage() -> void:
	var seen := _men.filter(func(a): return not a.gone and not a.hidden)
	seen.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	if siege:
		_draw_towers()
		if not _down:
			_draw_scars()
		if not _down and _men.any(func(a): return a.ladder >= 0 and not a.gone):
			for u in LADDERS:
				_draw_ladder(_foot(u) + Vector2(-16, 24), _foot(u) + Vector2(4, -100))
	for a in seen:
		if a.falling >= 0.22 and a.sheet == "er":
			_draw_man(a)
		elif not a.up:
			_draw_shade(a)
	# The colours stand among the men, nearer ones before them.
	var poles := [_bearer(0), _bearer(1) if not siege else Vector2.INF]
	for a in seen:
		for side in 2:
			if poles[side] != Vector2.INF and poles[side].y < a.pos.y:
				_draw_colours(side, poles[side])
				poles[side] = Vector2.INF
		if a.falling < 0.22 or a.sheet != "er":
			_draw_man(a)
	for side in 2:
		if poles[side] != Vector2.INF:
			_draw_colours(side, poles[side])
	for s in _shots:
		if s["t"] >= 0.0:
			_draw_shot(s)
	for p in _puffs:
		if p["t"] < 0.0:
			continue
		var t: float = p["t"] / p["life"]
		var r := lerpf(p["from"], p["to"], 1.0 - (1.0 - t) * (1.0 - t))
		var c: Color = p["color"]
		c.a *= (1.0 - t) * minf(1.0, 0.4 + t * 8.0)
		_stage.draw_texture_rect(_blot, Rect2(p["at"] + p["speed"] * p["t"] - Vector2(r, r), Vector2(r, r) * 2.0), false, c)
	for w in _words:
		var font := preload("res://scripts/ui/ui_theme.gd").bold_font()
		var t: float = w["t"]
		var at: Vector2 = w["at"] + Vector2(0, -34.0 * ease(minf(t, 1.0), 0.4))
		var fs := 34
		var wide := font.get_string_size(w["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var fade := clampf((1.5 - t) * 2.5, 0.0, 1.0)
		_stage.draw_string_outline(font, at - Vector2(wide / 2, 0), w["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color(0.08, 0.05, 0.03, fade))
		_stage.draw_string(font, at - Vector2(wide / 2, 0), w["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.55, 0.42, fade) if w["own"] else Color(1.0, 0.88, 0.55, fade))

func _draw_shade(a: Actor) -> void:
	if sea:
		# The wake.
		var long := 58.0
		var way := 1.0 if a.side == 0 else -1.0
		var white := 0.34 if a.moving else 0.16
		_stage.draw_texture_rect(_blot, Rect2(a.pos + Vector2(-long - 14 * way, -5), Vector2(long * 2, 22)), false, Color(0.02, 0.10, 0.14, 0.5))
		_stage.draw_texture_rect(_blot, Rect2(a.pos + Vector2(-long - 34 * way, 4 + 1.5 * sin(_time * 2 + a.beat * 6)), Vector2(long * 2, 13)), false, Color(0.9, 0.97, 1.0, white))
		return
	var r := Vector2(16, 6) if a.role != "flank" else Vector2(32, 9)
	if a.sheet == "agir":
		r = Vector2(46, 13)
	_stage.draw_texture_rect(_blot, Rect2(a.pos - r + Vector2(5, -1), r * 2.0), false, Color(0.05, 0.04, 0.02, 0.6))

func _draw_man(a: Actor) -> void:
	var cut: Array = CUT[a.sheet]
	var cell: Vector2 = cut[0]
	var k: float = cut[2]
	var column := 0
	var at := a.pos
	var turn_ := 0.0
	var fade := 1.0
	var from := 0.0
	match a.sheet:
		"er":
			column = _frame(a)
			if a.falling >= 0.0:
				fade = clampf(4.6 - a.falling, 0.0, 1.0)
			elif column == STRIKE + 1 and a.fight:
				at += AHEAD * (5.0 if a.side == 0 else -5.0)
			elif column == CHEER:
				at.y -= absf(sin(_time * 7.0 + a.beat * 6.0)) * 5.0
		"agir":
			column = 2 if a.falling >= 0.0 else (1 if _time - a.shot < 0.35 else 0)
			fade = clampf(5.0 - a.falling, 0.0, 1.0)
		"gemi":
			column = int(_time * 1.8 + a.beat * 2.0) % 2 if a.moving or phase == "intro" else 0
			at.y += sin(_time * 1.7 + a.beat * TAU) * 1.6
			turn_ = sin(_time * 1.2 + a.beat * 5.0) * 0.022
			if a.falling > 0.0 and (a.id != "ates_kayigi" or a.struck):
				# Down by the stern: the sea takes the hull from below.
				var s := clampf((a.falling - 0.3) / 2.6, 0.0, 1.0)
				turn_ -= s * 0.5
				from = s * 0.62
				fade = clampf((1.0 - s) * 3.0, 0.0, 1.0)
	if fade <= 0.0:
		a.gone = true
		return
	if a.flee:
		fade = clampf(1.0 - (clock - 1.2) / 1.6, 0.0, 1.0)
	var foot: float = cut[1]
	var region := Rect2(Vector2(column, a.row) * cell, cell)
	# Men on the walk stand behind the battlements, so their legs are hidden.
	var hide_ := 34.0 if a.up and a.sheet == "er" and a.falling < 0.0 else (48.0 if a.up and a.sheet == "agir" else from * (cell.y - foot))
	region.size.y -= hide_ + (foot if hide_ > 0.0 else 0.0)
	var mirror := (a.side == 1) != a.flee
	_stage.draw_set_transform(at, turn_ * (-1.0 if a.side == 1 else 1.0), Vector2(-k if mirror else k, k))
	var top := -(cell.y - foot) + (hide_ if a.sheet == "gemi" else 0.0)
	_stage.draw_texture_rect_region(_sheets[[a.sheet, a.side]], Rect2(Vector2(-cell.x / 2, top), region.size), region, Color(1, 1, 1, fade))
	_stage.draw_set_transform(Vector2.ZERO)
	if from > 0.0:
		_stage.draw_texture_rect(_blot, Rect2(at + Vector2(-60, -12), Vector2(120, 26)), false, Color(0.92, 0.97, 1.0, fade * 0.6))

func _draw_shot(s: Dictionary) -> void:
	var at := _on_arc(s, s["t"] / s["life"])
	var past := _on_arc(s, maxf(0.0, s["t"] / s["life"] - 0.06))
	match s["kind"]:
		"arrow":
			var way := (at - past).normalized() * 17.0 if at != past else Vector2(17, 0)
			_stage.draw_line(at - way, at, Color("4a3220"), 1.8, true)
			_stage.draw_line(at - way, at - way * 0.72, Color("efe6d2"), 3.0, true)
		"bullet":
			_stage.draw_line(past.lerp(at, -1.0), at, Color(1.0, 0.95, 0.75, 0.6), 1.5, true)
		"stone", "rubble":
			_stage.draw_circle(at, s["size"], Color("b3a48c"), true, -1.0, true)
			_stage.draw_circle(at + Vector2(-0.3, -0.3) * s["size"], s["size"] * 0.55, Color("d3c6ae"), true, -1.0, true)
		_:
			_stage.draw_line(past, at, Color(0.2, 0.18, 0.17, 0.35), s["size"] * 1.6, true)
			_stage.draw_circle(at, s["size"], Color("23211f"), true, -1.0, true)
			if s["kind"] == "bomb":
				_stage.draw_circle(at + Vector2(2, -4), 2.0 + sin(_time * 40.0), Color("ffc25a"), true, -1.0, true)

func _on_arc(s: Dictionary, t: float) -> Vector2:
	return (s["from"] as Vector2).lerp(s["to"], t) - Vector2(0, 4.0 * t * (1.0 - t) * s["arc"])

func _draw_ladder(foot: Vector2, top: Vector2) -> void:
	var wide := ALONG * 7.0
	for s in [-1.0, 1.0]:
		_stage.draw_line(foot + wide * s, top + wide * s, Color("5b3d22"), 3.4, true)
		_stage.draw_line(foot + wide * s + Vector2(-0.8, 0), top + wide * s + Vector2(-0.8, 0), Color("96693c"), 1.4, true)
	for i in 10:
		var at := foot.lerp(top, (i + 0.6) / 10.5)
		_stage.draw_line(at - wide, at + wide, Color("7d5530"), 2.2, true)

## Where the colours of a side are planted: beside the man nearest to its middle.
func _bearer(side: int) -> Vector2:
	if sea or _flags[side].is_empty():
		return Vector2.INF
	var alive := _men.filter(func(a): return a.side == side and not a.gone and not a.hidden and not a.flee and a.falling < 0.0 and a.role != "flank")
	if alive.is_empty():
		return Vector2.INF
	var middle := Vector2.ZERO
	for a in alive:
		middle += a.pos / alive.size()
	_poles[side] = middle if _poles[side] == Vector2.INF else _poles[side].lerp(middle, 0.06)
	return _poles[side] + Vector2(0, 16.0 if side == 0 else -16.0)

func _draw_colours(side: int, foot: Vector2) -> void:
	var top: Vector2 = Sancak.pole(_stage, foot, 122.0, 3.0)
	Sancak.fly(_stage, top + Vector2(0, 4), 60.0, 36.0, _time * 5.0, _flags[side]["color"], Sancak.arma(_flags[side].get("emblem", "hilal")))

## What the guns have done to the wall so far.
func _draw_scars() -> void:
	var whole := maxf(float(_report["wall_start"]), 1.0)
	var rounds: Array = _report["rounds"]
	var before := float(rounds[turn - 1].get("wall", 0)) if turn > 0 else whole
	var after := float(rounds[turn].get("wall", 0))
	var hurt := 1.0 - lerpf(before, after, clampf(clock / ROUND, 0.0, 1.0) if phase == "round" else (0.0 if phase == "intro" else 1.0)) / whole
	for i in 9:
		var show_ := clampf(hurt * 10.0 - i, 0.0, 1.0)
		if show_ <= 0.0:
			break
		var at := _foot(BREACH + fmod(i * 37.0, 84.0) - 42.0) + Vector2(0, -24.0 - fmod(i * 53.0, 66.0))
		_stage.draw_texture_rect(_blot, Rect2(at - Vector2(13, 11), Vector2(26, 22)), false, Color(0.08, 0.06, 0.05, 0.75 * show_))
		for j in 4:
			var way := Vector2.from_angle(i * 1.7 + j * 1.6) * (12.0 + fmod(i * 5.0 + j * 7.0, 9.0))
			_stage.draw_polyline(PackedVector2Array([at + way * 0.3, at + way * 0.65 + way.orthogonal() * 0.2, at + way]), Color(0.12, 0.09, 0.07, 0.8 * show_), 1.4, true)

func _draw_towers() -> void:
	if _flags[1].is_empty():
		return
	var lost: bool = phase in ["end", "over"] and _report["won"] and not live
	var flag: Dictionary = _flags[0] if lost else _flags[1]
	for u in [-268.0, -150.0, 46.0, 166.0, 270.0]:
		var top := _foot(u) + Vector2(0, -176.0 * 0.8146 * 1.5)
		Sancak.fly(_stage, top + Vector2(0, 3), 40.0, 24.0, _time * 5.0 + u, flag["color"], Sancak.arma(flag.get("emblem", "hilal")))
