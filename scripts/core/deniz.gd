extends RefCounted
## Deniz cengi: a sea battle the player leads himself. Two lines of ships before a quay; the player
## tells his ships where to sail and whom to fire on, four commands help them, and the wind, the
## side a ship shows and the end she is hit from decide how hard a broadside tells. Runs in fixed
## steps with its own dice. Draws nothing, touches no game state: the screen (scripts/ui/deniz_page.gd)
## reads `ships`, `shots` and `events`. Rules: data/deniz.json; strength: units.json, research, Tophane.

const Battle := preload("res://scripts/core/battle.gd")
const STEP := 0.1
const FIELD := Vector2(900, 1230)
## The sea lies slanted: a yard into the picture is longer than it looks.
const DEEP := 1.4
## Two hulls stand at least this far from each other.
const APART := 86.0
const SHAPES := ["saf", "kama", "hilal"]

class Ship:
	var n: int
	var side: int            # 0 those who came, 1 those whose harbour or fleet it is
	var unit: String
	var rule: Dictionary
	var many: int            # ships this one stands for
	var each: float          # hull of one of them
	var hp: float
	var full: float
	var hit: float           # what one of them does in a volley
	var armor: float
	var pos: Vector2
	var from: Vector2
	var way: float           # heading, on the water itself (0 right, PI/2 towards us)
	var way_from: float
	var goal := Vector2.INF  # where the player sent her
	var target: Ship
	var chosen := false      # the target was the player's word
	var cool := 0.0
	var shot := -9.0
	var hurt_at := -9.0
	var rammed := false
	var loaded := 1.0        # the next volley tells so many times more
	var out := -1.0          # when she sank or left
	var fled := false
	var burning := 0.0
	var moving := false
	func left() -> int:
		return ceili(hp / each - 0.0001) if hp > 0.0 else 0

var field := FIELD          # deeper on a tall screen, before the first shot
var ships: Array = []
var shots: Array = []
var events: Array = []
var mine := 0
var top := 1                # the side that lies before the quay
var foe_name := ""
var wind := Vector2.RIGHT
var ticks := 0
var begun := false
var over := false
var won := false            # those who came
var uses := {}
var until := {}             # command -> [until for side 0, side 1]
var captured := {}
var shape := "saf"
var _start := [{}, {}]
var _might := [1.0, 1.0]
var _rounds: Array = []
var _last := [{}, {}]
var _dice := RandomNumberGenerator.new()
var _bonus := [{}, {}]
var _prize := 0.0

static func rules() -> Dictionary:
	return Battle._gd().deniz

static func rule(key: String) -> float:
	return float(rules()[key])

static func far(a: Vector2, b: Vector2) -> float:
	return Vector2(a.x - b.x, (a.y - b.y) * DEEP).length()

## The heading from one place to another.
static func heading(a: Vector2, b: Vector2) -> float:
	return Vector2(b.x - a.x, (b.y - a.y) * DEEP).angle()

## The water begins below the quay and the lighthouse mole.
static func shore(x: float) -> float:
	var u := x / 1.5
	return 1.5 * (318.0 + maxf(0.0, (u - 300.0) * 0.58) + maxf(0.0, (210.0 - u) * 0.5))

func setup(attacker: Dictionary, defender: Dictionary, up := {}, seed_ := 1, extra := {}) -> void:
	_dice.seed = seed_
	mine = int(extra.get("mine", 0))
	top = int(extra.get("top", 1))
	foe_name = String(extra.get("foe", ""))
	_bonus[mine] = up
	wind = Vector2.from_angle(_dice.randf() * TAU)
	for id in rules()["commands"]:
		uses[id] = 1
		until[id] = [0.0, 0.0]
	for side in 2:
		_start[side] = Battle._clean(attacker if side == 0 else defender)
		_launch(side)
		_might[side] = maxf(1.0, might(side))
	line_up("saf", 1 - mine)
	line_up("saf", mine)

## Ships of one kind sail in so many hulls on the screen; big fleets stand closer to the flag.
func _launch(side: int) -> void:
	var fleet: Dictionary = _start[side]
	var all := Battle.count(fleet)
	var most := int(rule("most_ships"))
	var share := {}
	var used := 0
	for id in fleet:
		share[id] = clampi(roundi(float(fleet[id]) / all * most), 1, int(fleet[id]))
		used += share[id]
	while used > most:
		var fat: String = share.keys().reduce(func(a, b): return a if share[a] >= share[b] else b)
		if share[fat] <= 1:
			break
		share[fat] -= 1
		used -= 1
	for id in fleet:
		var left := int(fleet[id])
		for i in int(share[id]):
			var s := Ship.new()
			s.n = ships.size()
			s.side = side
			s.unit = id
			s.rule = rules()["ships"].get(id, rules()["ships"]["kadirga"])
			s.many = ceili(left / float(share[id] - i))
			left -= s.many
			s.each = float(Battle._gd().unit(id)["hp"])
			s.full = s.each * s.many
			s.hp = s.full
			s.hit = Battle.attack_of(id, _bonus[side]) * float(s.rule["power"]) * (1.0 if s.rule.has("splash") else rule("pace"))
			s.armor = Battle.armor_of(id, _bonus[side])
			s.cool = _dice.randf() * float(s.rule["tempo"])
			ships.append(s)

## Fighting strength still afloat on one side.
func might(side: int) -> float:
	var sum := 0.0
	for s in ships:
		if s.side == side and s.out < 0.0:
			sum += s.hp * maxf(1.0, s.hit)
	return sum

func fleet(side: int) -> Array:
	return ships.filter(func(s): return s.side == side and s.out < 0.0)

func afloat(side: int) -> int:
	return fleet(side).reduce(func(a, s): return a + s.left(), 0)

func _fights(side: int) -> bool:
	return ships.any(func(s): return s.side == side and s.out < 0.0 and s.hit > 0.0)

# --- Before the first shot ----------------------------------------------------------------------

func _forward(side: int) -> float:
	return 1.0 if side == top else -1.0

## The ships of a side in their order: strong hulls in the middle of the first row, tenders behind.
func line_up(kind := "saf", side := -1) -> void:
	side = mine if side < 0 else side
	if side == mine:
		shape = kind
	var row := fleet(side)
	var rank := {"kalyon": 0, "mavna": 1, "bastarda": 2, "kadirga": 3, "cektiri": 4, "ates_kayigi": 5, "levazim": 9}
	row.sort_custom(func(a, b): return rank.get(a.unit, 3) * 100 + a.n < rank.get(b.unit, 3) * 100 + b.n)
	var front := mini(5, row.size())
	for i in row.size():
		var s: Ship = row[i]
		var second := i >= front
		var k := i - front if second else i
		var in_row := row.size() - front if second else front
		# 0, -1, 1, -2, 2: from the middle outwards.
		var place := ceilf(k / 2.0) * (-1.0 if k % 2 else 1.0) + (0.5 if in_row % 2 == 0 else 0.0)
		var back := 104.0 if second else 0.0
		if kind == "kama":
			back += absf(place) * 40.0 - 40.0
		elif kind == "hilal":
			back -= absf(place) * 38.0 - 30.0
		var x := 450.0 + place * 156.0
		var y := 0.0
		if side == top:
			y = maxf(shore(x) + 60.0, 640.0) - back * 0.55 + (absf(place) * 0.0)
		else:
			y = field.y - 168.0 + back * 0.95
		s.pos = _in_water(Vector2(x, y))
		s.from = s.pos
		s.way = PI / 2.0 * _forward(side)
		s.way_from = s.way
		s.goal = Vector2.INF

## A tall screen shows more of the open sea: the fleet below stands farther off.
func deepen(to: float) -> void:
	if not begun:
		field.y = clampf(to, FIELD.y, FIELD.y + 150.0)
		line_up(shape, 1 - top)

func can_place(at: Vector2) -> bool:
	return at.y > field.y * 0.76 if mine != top else at.y < 830.0 and at.y > shore(at.x) + 20.0

func _in_water(at: Vector2) -> Vector2:
	at.x = clampf(at.x, 56.0, field.x - 56.0)
	at.y = clampf(at.y, shore(at.x) + 34.0, field.y - 34.0)
	return at

func start() -> void:
	begun = true

# --- The player's word --------------------------------------------------------------------------

## Which ship lies under the finger: side -1 for either.
func at(spot: Vector2, side := -1, within := 74.0) -> Ship:
	var best: Ship = null
	for s in ships:
		if s.out < 0.0 and (side < 0 or s.side == side):
			var d: float = (s.pos - Vector2(0, 18)).distance_to(spot)
			if d < within:
				within = d
				best = s
	return best

## Sends these ships to a place, or against one enemy. Before the battle they are simply set there.
func order(who: Array, spot: Vector2) -> String:
	who = who.filter(func(s): return s.side == mine and s.out < 0.0 and not s.fled)
	if who.is_empty() or over:
		return ""
	if not begun:
		if who.size() > 1 or not can_place(spot):
			return ""
		who[0].pos = _in_water(spot)
		who[0].from = who[0].pos
		return "place"
	var foe := at(spot, 1 - mine)
	if foe:
		for s in who:
			s.target = foe
			s.chosen = true
			s.goal = Vector2.INF
		return "attack"
	var heart := Vector2.ZERO
	for s in who:
		heart += s.pos / who.size()
	for s in who:
		var off: Vector2 = (s.pos - heart).limit_length(170.0)
		s.goal = _in_water(spot + off)
		s.chosen = false
	return "sail"

func command(id: String, side := -1) -> bool:
	side = mine if side < 0 else side
	if over or not begun or side == mine and int(uses.get(id, 0)) <= 0:
		return false
	if side == mine:
		uses[id] = int(uses[id]) - 1
	var c: Dictionary = rules()["commands"][id]
	until[id][side] = ticks * STEP + float(c["seconds"])
	if id == "borda":
		for s in fleet(side):
			s.cool = _dice.randf() * 0.7
			s.loaded = float(c["times"])
	events.append({"k": "command", "id": id, "side": side})
	return true

func on(id: String, side: int) -> bool:
	return ticks * STEP < float(until[id][side])

func _times(id: String, side: int) -> float:
	return float(rules()["commands"][id]["times"]) if on(id, side) else 1.0

# --- The course of the battle ---------------------------------------------------------------------

func seconds_left() -> float:
	return maxf(0.0, rule("seconds") - ticks * STEP)

func step() -> void:
	events.clear()
	if not begun or over:
		return
	ticks += 1
	for s in ships:
		s.from = s.pos
		s.way_from = s.way
	# Now the one side first, now the other: at even strength nobody has the first blow for good.
	for i in ships.size():
		var s: Ship = ships[i if ticks % 2 else ships.size() - 1 - i]
		if s.out < 0.0:
			_live(s)
	_fly()
	_make_room()
	# The enemy admiral has his moments too.
	if ticks == 260:
		command("borda", 1 - mine)
	if ticks % 150 == 0:
		_write_round()
	_check_end()

func finish() -> void:
	while not over:
		step()

func _live(s: Ship) -> void:
	s.cool -= STEP
	if s.burning > 0.0:
		s.burning -= STEP
		_hurt(s, s.full * 0.006, null)
		if s.out >= 0.0:
			return
	if s.fled:
		_sail(s, s.pos + Vector2(0, -_forward(s.side) * 300.0), 1.25)
		if s.side != top and s.pos.y > field.y - 40.0 or s.side == top and s.pos.y < shore(s.pos.x) + 44.0:
			s.out = ticks * STEP
		return
	if s.target and (s.target.out >= 0.0 or s.target.fled):
		s.target = null
		s.chosen = false
	if s.hit <= 0.0:
		_tend(s)
		return
	if s.target == null or not s.chosen and (ticks + s.n) % 8 == 0:
		s.target = _choose(s)
	if s.target == null:
		return
	var reach := float(s.rule["range"])
	if s.goal != Vector2.INF:
		if far(s.pos, s.goal) < 26.0:
			s.goal = Vector2.INF
		else:
			_sail(s, s.goal)
			# On the way she fires at whoever is near.
			if not s.chosen:
				s.target = _choose(s)
			_fire(s)
			return
	var d := far(s.pos, s.target.pos)
	if s.rule.has("splash"):
		_sail(s, s.target.pos)
		if d < rule("grapple"):
			_blow_up(s)
		return
	if reach < 100.0:
		# Oars: straight at her, then board to board.
		if d > rule("grapple") + 8.0:
			_sail(s, s.target.pos, 1.0)
		else:
			_turn(s, s.target.way if absf(angle_difference(s.way, s.target.way)) < PI / 2.0 else s.target.way + PI)
			s.moving = false
			if not s.rammed:
				s.rammed = true
				shots.append({"s": s, "to": s.target, "from": s.pos, "much": s.hit * s.left() * float(s.rule["ram"]), "t": 0.0, "life": 0.1, "near": true, "rake": false, "miss": false})
				events.append({"k": "ram", "at": (s.pos + s.target.pos) / 2.0, "s": s, "to": s.target})
	elif d > reach * 0.86:
		_sail(s, s.target.pos)
	elif s.rule.get("bow", false):
		# Her guns look forward.
		if d < reach * 0.5:
			_sail(s, s.pos + (s.pos - s.target.pos), 0.6)
		else:
			_turn(s, heading(s.pos, s.target.pos))
			s.moving = false
	else:
		# Side on, sailing slowly past.
		var to := heading(s.pos, s.target.pos)
		var a := to + PI / 2.0
		if absf(angle_difference(s.way, a)) > PI / 2.0:
			a = to - PI / 2.0
		var on_ := s.pos + Vector2(cos(a), sin(a) / DEEP) * 90.0
		if _in_water(on_) != on_:
			_turn(s, a)
			s.moving = false
		else:
			_sail(s, on_, 0.4)
	_fire(s)

func _choose(s: Ship) -> Ship:
	var best: Ship = null
	var least := INF
	for o in ships:
		if o.side == s.side or o.out >= 0.0 or o.fled:
			continue
		var d: float = far(s.pos, o.pos) + 60.0 * o.hp / o.full
		if o.hit <= 0.0:
			d += 220.0
		if s.rule.has("splash"):
			d -= minf(o.hp, 900.0) * 0.12
		if d < least:
			least = d
			best = o
	return best

func _turn(s: Ship, to: float) -> float:
	var off := angle_difference(s.way, to)
	var most := float(s.rule["turn"]) * STEP * _times("kurek", s.side)
	s.way = wrapf(s.way + clampf(off, -most, most), -PI, PI)
	return absf(off)

func speed(s: Ship) -> float:
	return float(s.rule["speed"]) * (1.0 + rule("wind") * float(s.rule["sail"]) * Vector2.from_angle(s.way).dot(wind)) * _times("kurek", s.side)

func _sail(s: Ship, to: Vector2, share := 1.0) -> void:
	var off := _turn(s, heading(s.pos, to))
	var v := speed(s) * share * (1.0 if off < 0.9 else 0.45)
	s.pos += Vector2(cos(s.way), sin(s.way) / DEEP) * v * STEP
	if not s.fled:
		s.pos = _in_water(s.pos)
	s.moving = true

func _make_room() -> void:
	for i in ships.size():
		var a: Ship = ships[i]
		if a.out >= 0.0:
			continue
		for j in range(i + 1, ships.size()):
			var b: Ship = ships[j]
			if b.out >= 0.0:
				continue
			var d := far(a.pos, b.pos)
			var room := APART if a.side == b.side else rule("grapple") - 6.0
			if d < room:
				var push := (a.pos - b.pos).normalized() if d > 0.5 else Vector2.from_angle(a.n * 2.4)
				push *= (room - d) * 0.22
				a.pos = _in_water(a.pos + push)
				b.pos = _in_water(b.pos - push)

## A levazım ship keeps behind the line and mends who is hurt beside her.
func _tend(s: Ship) -> void:
	var worst: Ship = null
	for o in ships:
		if o.side == s.side and o != s and o.out < 0.0 and o.hp < o.full * 0.97 and (worst == null or o.hp / o.full < worst.hp / worst.full):
			worst = o
	var to := s.goal
	if to == Vector2.INF and worst:
		to = worst.pos - Vector2(0, _forward(s.side) * 80.0)
	elif to != Vector2.INF and far(s.pos, to) < 26.0:
		s.goal = Vector2.INF
	if to != Vector2.INF and far(s.pos, _in_water(to)) > 26.0:
		_sail(s, _in_water(to))
	else:
		s.moving = false
	if worst and far(s.pos, worst.pos) < float(s.rule["range"]):
		# Only what still floats is mended: a sunken ship does not come back here.
		worst.hp = minf(worst.each * worst.left(), worst.hp + s.each * s.left() * 5.0 * float(s.rule["mend"]) * STEP * 10.0)
		if ticks % 12 == s.n % 12:
			events.append({"k": "mend", "at": worst.pos})

# --- Fire ---------------------------------------------------------------------------------------

## How much of her guns a ship brings to bear on a bearing, 0.35 to 1.
static func bearing(s: Ship, to: float) -> float:
	if float(s.rule["range"]) < 100.0:
		return 1.0
	var off := absf(angle_difference(s.way, to))
	return 0.45 + 0.55 * maxf(0.0, cos(off)) if s.rule.get("bow", false) else 0.35 + 0.65 * absf(sin(off))

func _fire(s: Ship) -> void:
	if s.cool > 0.0 or s.target == null:
		return
	var d := far(s.pos, s.target.pos)
	if d > float(s.rule["range"]):
		return
	var to := heading(s.pos, s.target.pos)
	var bear := bearing(s, to)
	var near := float(s.rule["range"]) < 100.0
	if not near and bear < 0.6 and s.cool > -1.4:
		return   # wait until she has come round
	s.cool = float(s.rule["tempo"]) * _dice.randf_range(0.92, 1.08)
	s.shot = ticks * STEP
	var much := s.hit * s.left() * bear * s.loaded * _dice.randf_range(0.8, 1.2) * (_times("rampa", s.side) if near else 1.0)
	s.loaded = 1.0
	# Along her whole length: from the bow or the stern every ball tells.
	var raked := not near and absf(cos(angle_difference(s.target.way, to))) > 0.86
	if raked:
		much *= rule("rake")
	if not near:
		much *= _times("duman", 1 - s.side)
	shots.append({"s": s, "to": s.target, "from": s.pos, "much": much, "t": 0.0, "life": 0.25 if near else 0.25 + d / 520.0, "near": near, "rake": raked, "miss": not near and on("duman", 1 - s.side)})
	events.append({"k": "blow" if near else "fire", "s": s, "to": s.target, "shot": shots[-1]})

func _fly() -> void:
	for f in shots:
		f["t"] += STEP
		if f["t"] >= f["life"] and f["to"].out < 0.0:
			_strike(f["s"], f["to"], f["much"], f["near"])
			events.append({"k": "hit", "s": f["s"], "to": f["to"], "near": f["near"], "rake": f["rake"], "miss": f["miss"]})
	shots = shots.filter(func(f): return f["t"] < f["life"])

func _strike(s: Ship, o: Ship, much: float, near: bool) -> void:
	var before := o.left()
	_hurt(o, much * 10.0 / (10.0 + o.armor), s)
	if near and s.side == mine and o.side != mine and o.hit > 0.0 and not o.rule.has("splash"):
		# Taken sword in hand: some of them are not sunk but brought home.
		var share := rule("capture_share") * (2.0 if on("rampa", s.side) else 1.0)
		var room := floori(Battle.count(_start[1 - mine]) * rule("capture_most"))
		_prize += (before - o.left()) * share
		if _prize >= 1.0 and Battle.count(captured) < maxi(1, room):
			_prize -= 1.0
			captured[o.unit] = int(captured.get(o.unit, 0)) + 1
			events.append({"k": "prize", "at": o.pos, "unit": o.unit})

func _hurt(o: Ship, much: float, by: Ship) -> void:
	if o.out >= 0.0:
		return
	o.hp -= much
	o.hurt_at = ticks * STEP
	if o.hp <= o.each * 0.02:
		o.hp = 0.0
		o.out = ticks * STEP
		events.append({"k": "sink", "s": o, "by": by})

## A fire ship is gone with what she takes along.
func _blow_up(s: Ship) -> void:
	var much := s.hit * s.left()
	for o in ships:
		if o.side != s.side and o.out < 0.0:
			var d := far(o.pos, s.pos)
			if d < float(s.rule["splash"]) * 1.35:
				_hurt(o, much * (1.0 if d < float(s.rule["splash"]) * 0.8 else 0.5) * 10.0 / (10.0 + o.armor), s)
				o.burning = 6.0
	s.hp = 0.0
	s.out = ticks * STEP
	events.append({"k": "blast", "at": s.pos, "s": s})

# --- The end ------------------------------------------------------------------------------------

func _lost(side: int) -> Dictionary:
	var out := {}
	for id in _start[side]:
		var left := 0
		for s in ships:
			if s.side == side and s.unit == id:
				# Of a beaten fleet the shattered hulls founder on the way home.
				left += s.left() if not over or side != (1 if won else 0) else floori(s.hp / s.each + 0.35)
		if int(_start[side][id]) > left:
			out[id] = int(_start[side][id]) - left
	return out

func _write_round() -> void:
	var now := [_lost(0), _lost(1)]
	var fell := [{}, {}]
	for side in 2:
		for id in now[side]:
			var n := int(now[side][id]) - int(_last[side].get(id, 0))
			if n > 0:
				fell[side][id] = n
	_last = now
	_rounds.append({"attacker_lost": fell[0], "defender_lost": fell[1], "wall": 0,
		"morale": [roundi(100.0 * minf(1.0, might(0) / _might[0])), roundi(100.0 * minf(1.0, might(1) / _might[1]))],
		"field": [afloat(0), afloat(1)]})

func _check_end() -> void:
	for side in 2:
		if not _fights(side):
			_end(side)
			return
	for side in 2:
		if might(side) < _might[side] * rule("rout") and might(1 - side) > might(side) * 2.0:
			_run(side)
	if ticks * STEP >= rule("seconds"):
		# Nobody gave way: those who came turn back.
		_run(0)
		_end(0)

func _run(side: int) -> void:
	var any := false
	for s in fleet(side):
		if not s.fled:
			s.fled = true
			any = true
	if any:
		events.append({"k": "rout", "side": side})

func _end(loser: int) -> void:
	if over:
		return
	over = true
	won = loser == 1
	_write_round()
	events.append({"k": "over"})

func victory() -> bool:
	return over and won == (mine == 0)

## The player turns back: what floats is saved.
func give_up() -> void:
	if not over and begun:
		_run(mine)
		_end(mine)

## In the shape Battle.fight returns, with the prizes added to the winner's fleet.
func result() -> Dictionary:
	var ends := [{}, {}]
	for side in 2:
		var lost := _lost(side)
		for id in _start[side]:
			ends[side][id] = int(_start[side][id]) - int(lost.get(id, 0))
	var out := {"won": won, "rounds": _rounds, "fled": "" if not over else "defender" if won else "attacker", "width": 0,
		"attacker": Battle.ledger(_start[0], ends[0], _bonus[0]), "defender": Battle.ledger(_start[1], ends[1], _bonus[1]), "wall_start": 0, "wall_end": 0, "led": true}
	if victory() and not captured.is_empty():
		var own: Dictionary = out["attacker" if mine == 0 else "defender"]
		for id in captured:
			own["end"][id] = int(own["end"].get(id, 0)) + int(captured[id])
		out["captured"] = captured.duplicate()
	return out
