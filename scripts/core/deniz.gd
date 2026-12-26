extends RefCounted
## Deniz cengi: a sea battle the player leads himself, before a harbour (the town's own sea wall
## with its guns, the islet in the bay) or out on the open water among islets. He tells his ships
## where to sail and whom to fire on; four commands help them. Guns want range and the side of the
## ship, oars want to lie alongside: every enemy has room for one boarder on each side, the others
## look for another or keep their distance. Ships steer round each other, round rocks and shores
## (_steer). Runs in fixed steps with its own dice. Draws nothing, touches no game state: the screen
## (scripts/ui/deniz_page.gd) reads `ships`, `shots` and `events`. Rules: data/deniz.json; strength:
## units.json, research, Tophane.

const Battle := preload("res://scripts/core/battle.gd")
const STEP := 0.1
const FIELD := Vector2(1600, 1760)
## The sea lies slanted: a yard into the picture is longer than it looks.
const DEEP := 1.4
## A town before the field: its units on the field, and which of its lines is the field's upper edge.
const TOWN := 0.8
const TOWN_TOP := 700.0
## The islet in the bay of every town (in the units of the town), and how far its shallows reach.
const ISLET := Vector2(652, 1306)
const SHALLOW := Vector2(176, 100)
## The guns of the two sea towers that hold the chain (in the units of the town).
const GUNS := [Vector2(-1070, 985), Vector2(1070, 985)]
const SHAPES := ["saf", "kama", "hilal"]
## Half the length and half the breadth of a hull on the water.
const HULL := {"cektiri": Vector2(46, 12), "kadirga": Vector2(62, 15), "bastarda": Vector2(72, 18), "mavna": Vector2(60, 19), "kalyon": Vector2(70, 20), "ates_kayigi": Vector2(35, 9), "levazim": Vector2(55, 17)}
## Headings a helmsman weighs against each other, off the way he wants to go.
const HELM := [0.0, 0.3, -0.3, 0.6, -0.6, 0.95, -0.95, 1.35, -1.35, 1.8, -1.8, 2.4, -2.4]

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
	var hull := Vector2(60, 15)
	var pace := 0.0          # how fast she runs now
	var round := 0.0         # which way she sails about her enemy: 1 or -1
	var luck := 0.0              # of two who seek each other the one with less goes alongside
	var aside: Ship          # whom she lies alongside
	var hand := 0            # on which side of her: 1 or -1
	var flag := false        # the admiral is aboard
	func left() -> int:
		return ceili(hp / each - 0.0001) if hp > 0.0 else 0

var field := FIELD
var town := {}              # the town before whose harbour they fight (scripts/town_view.gd for_akin, for_home); {}: open sea
var rocks: Array = []       # [{"at", "r"}]: islets with their shallows
var forts: Array = []       # [{"at", "cool"}]: the guns of the sea towers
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
var _shaken := [-9.0, -9.0] # until when a side misses its admiral

static func rules() -> Dictionary:
	return Battle._gd().deniz

static func rule(key: String) -> float:
	return float(rules()[key])

static func far(a: Vector2, b: Vector2) -> float:
	return Vector2(a.x - b.x, (a.y - b.y) * DEEP).length()

## The heading from one place to another.
static func heading(a: Vector2, b: Vector2) -> float:
	return Vector2(b.x - a.x, (b.y - a.y) * DEEP).angle()

## Where the water begins: below the quay, or outside the chain where one closes the harbour.
func shore(x: float) -> float:
	if town.is_empty():
		return 70.0
	var u := absf(x - field.x / 2.0) / (field.x / 2.0)
	return (396.0 - 34.0 * u * u) if int(town.get("look", 0)) >= 2 else 290.0 + 34.0 * smoothstep(0.86, 1.0, u)

## A spot of the town on the field.
static func on_field(p: Vector2) -> Vector2:
	return Vector2(FIELD.x / 2.0 + p.x * TOWN, (p.y - TOWN_TOP) * TOWN)

func setup(attacker: Dictionary, defender: Dictionary, up := {}, seed_ := 1, extra := {}) -> void:
	_dice.seed = seed_
	mine = int(extra.get("mine", 0))
	top = int(extra.get("top", 1))
	foe_name = String(extra.get("foe", ""))
	town = extra.get("town", {})
	_bonus[mine] = up
	wind = Vector2.from_angle(_dice.randf() * TAU)
	_lay_out()
	for id in rules()["commands"]:
		uses[id] = 1
		until[id] = [0.0, 0.0]
	for side in 2:
		_start[side] = Battle._clean(attacker if side == 0 else defender)
		_launch(side)
		_might[side] = maxf(1.0, might(side))
	line_up("saf", 1 - mine)
	line_up("saf", mine)

## Rocks and guns.
func _lay_out() -> void:
	if not town.is_empty():
		rocks = [{"at": on_field(ISLET), "r": SHALLOW * TOWN, "size": 1.0, "turned": false}]
		if int(town.get("look", 0)) >= 1:
			for g in GUNS:
				forts.append({"at": on_field(g), "cool": 2.0 + _dice.randf() * float(rules()["fort"]["tempo"])})
		return
	# The open sea: two or three islets off the middle of the line, never one upon the other.
	var spots := [Vector2(250, 820), Vector2(1330, 960), Vector2(800, 330), Vector2(1240, 420), Vector2(330, 1240)]
	for i in range(spots.size() - 1, 0, -1):
		var j := _dice.randi_range(0, i)
		var swap: Vector2 = spots[i]
		spots[i] = spots[j]
		spots[j] = swap
	for i in _dice.randi_range(2, 3):
		var k := _dice.randf_range(0.7, 1.15)
		rocks.append({"at": spots[i] + Vector2(_dice.randf_range(-50, 50), _dice.randf_range(-40, 40)), "r": SHALLOW * TOWN * k, "size": k, "turned": _dice.randf() < 0.5})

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
			s.hull = HULL.get(id, Vector2(60, 15))
			s.luck = _dice.randf()
			s.round = 1.0 if _dice.randf() < 0.5 else -1.0
			ships.append(s)
	var strong := ships.filter(func(x): return x.side == side and x.hit > 0.0 and not x.rule.has("splash"))
	if strong.size() > 1:
		strong.sort_custom(func(a, b): return a.full * a.hit > b.full * b.hit)
		strong[0].flag = true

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

## Where the two lines lie before the first shot.
const TOP_LINE := 640.0
const LOW_LINE := 420.0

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
		var back := 118.0 if second else 0.0
		if kind == "kama":
			back += absf(place) * 44.0 - 44.0
		elif kind == "hilal":
			back -= absf(place) * 42.0 - 34.0
		var x := field.x / 2.0 + place * 176.0
		var y := TOP_LINE - back if side == top else field.y - LOW_LINE + back
		s.pos = _clear(Vector2(x, y), s)
		s.from = s.pos
		# Under way at a slant: a line of hulls seen from the bow is a line of sticks.
		s.way = PI / 2.0 * _forward(side) + deg_to_rad(28.0)
		s.way_from = s.way
		s.goal = Vector2.INF

func can_place(at: Vector2) -> bool:
	return (at.y > field.y - LOW_LINE - 110.0 if mine != top else at.y < TOP_LINE + 90.0 and at.y > shore(at.x) + 20.0) and not _aground(at, 6.0)

func _in_water(at: Vector2) -> Vector2:
	at.x = clampf(at.x, 60.0, field.x - 60.0)
	at.y = clampf(at.y, shore(at.x) + 34.0, field.y - 40.0)
	return at

## In the shallows of an islet, or within so many units of them.
func _aground(at: Vector2, off := 0.0) -> bool:
	for r in rocks:
		var d: Vector2 = (at - r["at"]) / (r["r"] + Vector2(off, off / DEEP))
		if d.length_squared() < 1.0:
			return true
	return false

## The nearest place to this one where a ship can lie: in deep water and clear of the others.
func _clear(at: Vector2, s: Ship = null) -> Vector2:
	at = _in_water(at)
	for ring in 12:
		for k in (1 if ring == 0 else 12):
			var to := at + Vector2.from_angle(k * TAU / 12.0) * ring * 30.0
			if to != _in_water(to) or _aground(to, 24.0):
				continue
			if s == null or not ships.any(func(o): return o != s and o.side == s.side and o.out < 0.0 and o.pos != Vector2.ZERO and far(o.pos, to) < 92.0):
				return to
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
		who[0].pos = _clear(spot, who[0])
		who[0].from = who[0].pos
		return "place"
	var foe := at(spot, 1 - mine)
	if foe:
		for s in who:
			if s.target != foe:
				s.aside = null
			s.target = foe
			s.chosen = true
			s.goal = Vector2.INF
		return "attack"
	var heart := Vector2.ZERO
	for s in who:
		heart += s.pos / who.size()
	for s in who:
		var off: Vector2 = (s.pos - heart).limit_length(170.0)
		s.goal = _clear(spot + off)
		s.aside = null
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
	_guns()
	_fly()
	_make_room()
	# The enemy admiral has his moments too.
	if ticks == 260:
		command("borda", 1 - mine)
	elif ticks > 300 and ticks % 50 == 0 and until["duman"][1 - mine] == 0.0 and might(1 - mine) < _might[1 - mine] * 0.55:
		command("duman", 1 - mine)
	if ticks % 150 == 0:
		_write_round()
	_check_end()

func finish() -> void:
	while not over:
		step()

func _live(s: Ship) -> void:
	s.cool -= STEP * (0.75 if ticks * STEP < _shaken[s.side] else 1.0)
	if s.burning > 0.0:
		s.burning -= STEP
		_hurt(s, s.full * 0.006, null)
		if s.out >= 0.0:
			return
	if s.fled:
		_steer(s, -PI / 2.0 * _forward(s.side), 1.25)
		if s.side != top and s.pos.y > field.y - 46.0 or s.side == top and s.pos.y < shore(s.pos.x) + 50.0:
			s.out = ticks * STEP
		return
	if s.target and (s.target.out >= 0.0 or s.target.fled):
		s.target = null
		s.aside = null
		s.chosen = false
	if s.hit <= 0.0:
		_tend(s)
		return
	if s.target == null or not s.chosen and s.aside == null and (ticks + s.n) % 8 == 0:
		s.target = _choose(s)
	if s.target == null:
		return
	if s.goal != Vector2.INF:
		if far(s.pos, s.goal) < 40.0:
			s.goal = Vector2.INF
		else:
			_sail(s, s.goal)
			# On the way she fires at whoever is near.
			if not s.chosen:
				s.target = _choose(s)
			_fire(s)
			return
	var d := far(s.pos, s.target.pos)
	if s.side == top and s.side != mine and not town.is_empty() and ticks < 220 and d > 560.0 and s.hurt_at < 0.0:
		# Under the guns of their own harbour they let him come.
		_turn(s, PI / 2.0 - 0.9 * s.round)
		_slow(s, 0.0)
		return
	var reach := float(s.rule["range"])
	if s.rule.has("splash"):
		_steer(s, heading(s.pos, s.target.pos), 1.0, s.target)
		if d < rule("grapple"):
			_blow_up(s)
		return
	if reach < 100.0:
		if not _board(s):
			_keep_off(s, d, float(s.rule.get("far", 200.0)))
	elif d > reach * 0.95:
		_steer(s, heading(s.pos, s.target.pos), _in_line(s, d))
	elif s.rule.get("bow", false):
		# Her guns look forward.
		if d < reach * 0.45:
			_steer(s, heading(s.pos, s.target.pos) + PI * 0.72 * s.round, 0.9)
		else:
			_steer(s, heading(s.pos, s.target.pos), 0.14 if d < reach * 0.8 else 0.6)
	else:
		_keep_off(s, d, reach)
	_fire(s)

## The fleet comes on together until the first ones are in range of each other.
func _in_line(s: Ship, d: float) -> float:
	if d < 480.0 or s.chosen:
		return 1.0
	var least := INF
	for o in ships:
		if o.side == s.side and o.out < 0.0 and o.hit > 0.0:
			least = minf(least, float(o.rule["speed"]))
	return clampf(least * 1.25 / float(s.rule["speed"]), 0.4, 1.0)

## Side on, round the enemy at her best range: guns bear and nobody runs into anybody.
func _keep_off(s: Ship, d: float, reach: float) -> void:
	var off := clampf((d - reach * 0.66) / (reach * 0.30), -1.0, 1.0)
	var danger := _steer(s, heading(s.pos, s.target.pos) + s.round * (PI / 2.0 - off * 0.95), 0.75)
	if danger > 0.75 and (ticks + s.n) % 24 == 0:
		s.round = -s.round

## Oars: up to her side, never bow against bow, then board to board. False when both her sides are taken.
func _board(s: Ship) -> bool:
	var o := s.target
	if o.aside == s and o.luck > s.luck and far(s.pos, o.pos) < 110.0:
		# He comes alongside us: wait for him.
		_turn(s, o.way if absf(angle_difference(s.way, o.way)) < PI / 2.0 else o.way + PI)
		_slow(s, 0.0)
		return true
	if s.aside != o:
		if far(s.pos, o.pos) > 300.0:
			# Too early to say which side of her will be free.
			_steer(s, heading(s.pos, o.pos), _in_line(s, far(s.pos, o.pos)))
			return true
		var hand := _free_side(s, o)
		if hand == 0:
			return false
		s.aside = o
		s.hand = hand
		s.rammed = false
	var berth := _berth(s, o, s.hand)
	var d := far(s.pos, berth)
	if d > 84.0:
		# First to a place off her side, so that she is not run down on the way.
		var wide := _berth(s, o, s.hand, 52.0) if d < 260.0 and far(s.pos, o.pos) < d + 6.0 else berth
		_steer(s, heading(s.pos, wide), _in_line(s, d), o if d < 150.0 else null)
		return true
	if berth != _in_water(berth) or _aground(berth):
		s.aside = null
		return false
	_turn(s, o.way if absf(angle_difference(s.way, o.way)) < PI / 2.0 else o.way + PI)
	s.pace = move_toward(s.pace, maxf(26.0, speed(s) * 0.7) if d > 5.0 else 0.0, 8.0)
	s.pos = s.pos.move_toward(berth, maxf(s.pace, 26.0) * STEP)
	s.moving = d > 5.0
	if not s.rammed and d < 26.0:
		s.rammed = true
		shots.append({"s": s, "to": o, "from": s.pos, "much": s.hit * s.left() * float(s.rule["ram"]), "t": 0.0, "life": 0.1, "near": true, "rake": false, "miss": false})
		events.append({"k": "ram", "at": (s.pos + o.pos) / 2.0, "s": s, "to": o})
		if o.target == s and float(o.rule["range"]) < 100.0 and not o.rule.has("splash") and not o.rammed:
			# Two who seek each other strike each other.
			o.rammed = true
			shots.append({"s": o, "to": s, "from": o.pos, "much": o.hit * o.left() * float(o.rule["ram"]), "t": 0.0, "life": 0.1, "near": true, "rake": false, "miss": false})
	return true

## Where she lies when she is made fast to that side of the enemy.
func _berth(s: Ship, o: Ship, hand: int, off := 0.0) -> Vector2:
	var n := Vector2.from_angle(o.way + PI / 2.0 * hand) * (o.hull.y + s.hull.y + 7.0 + off)
	return o.pos + Vector2(n.x, n.y / DEEP)

func _free_side(s: Ship, o: Ship) -> int:
	var best := 0
	var least := INF
	for hand in [1, -1]:
		var berth := _berth(s, o, hand)
		if berth != _in_water(berth) or _aground(berth):
			continue
		var taken := ships.any(func(x): return x != s and x != o and x.out < 0.0 and (x.aside == o and x.hand == hand or o.aside == x or far(x.pos, berth) < 40.0))
		var d := far(s.pos, berth)
		if not taken and d < least:
			least = d
			best = hand
	return best

func _choose(s: Ship) -> Ship:
	var best: Ship = null
	var least := INF
	var oars := float(s.rule["range"]) < 100.0 and not s.rule.has("splash")
	for o in ships:
		if o.side == s.side or o.out >= 0.0 or o.fled:
			continue
		var d: float = far(s.pos, o.pos) + 60.0 * o.hp / o.full - (50.0 if o == s.target else 0.0)
		if o.hit <= 0.0:
			d += 220.0
		if s.rule.has("splash"):
			d -= minf(o.hp, 900.0) * 0.12
		elif d < least:
			# Not all of them upon one.
			for x in ships:
				if x != s and x.side == s.side and x.out < 0.0 and x.target == o:
					d += 34.0
			if oars and s.aside != o and _free_side(s, o) == 0:
				d += 190.0
		if d < least:
			least = d
			best = o
	return best

func _turn(s: Ship, to: float) -> float:
	var off := angle_difference(s.way, to)
	var most := float(s.rule["turn"]) * STEP * _times("kurek", s.side) * (0.8 if s.hp < s.full * 0.35 else 1.0)
	s.way = wrapf(s.way + clampf(off, -most, most), -PI, PI)
	return absf(off)

func speed(s: Ship) -> float:
	return float(s.rule["speed"]) * (1.0 + rule("wind") * float(s.rule["sail"]) * Vector2.from_angle(s.way).dot(wind)) * _times("kurek", s.side) * (0.65 if s.hp < s.full * 0.35 else 1.0)

## Held by those who lie alongside her.
func _held(s: Ship) -> bool:
	return ships.any(func(x): return x.aside == s and x.rammed and x.out < 0.0 and not x.fled)

func _slow(s: Ship, to: float) -> void:
	s.pace = move_toward(s.pace, to, 34.0 * STEP)
	s.pos += Vector2(cos(s.way), sin(s.way) / DEEP) * s.pace * STEP
	s.moving = s.pace > 4.0

func _sail(s: Ship, to: Vector2, share := 1.0) -> void:
	_steer(s, heading(s.pos, to), share)

## Turns towards the wished heading as far as other ships, rocks and shores allow, and sails on.
## Gives back how much was in the way (0: nothing).
func _steer(s: Ship, want: float, share: float, meets: Ship = null) -> float:
	var v := maxf(speed(s) * share, 18.0)
	var ahead := s.hull.x * 0.7 + v * 1.5
	var best := want
	var least := INF
	var trouble := 0.0
	for h in HELM:
		var way: float = want + h
		var danger := _danger(s, way, ahead, meets)
		# Better a little off her course than about at once.
		var price := absf(h) * 0.55 + danger + absf(angle_difference(s.way, way)) * 0.10
		if price < least:
			least = price
			best = way
			trouble = danger
		if h == 0.0 and danger <= 0.0:
			break
	var off := _turn(s, best)
	var go := speed(s) * share * (1.0 if off < 0.9 else 0.5) * (0.3 if trouble > 1.2 else 1.0)
	if _held(s):
		go *= 0.2
	s.pace = move_toward(s.pace, go, (34.0 if go > s.pace else 60.0) * STEP)
	s.pos += Vector2(cos(s.way), sin(s.way) / DEEP) * s.pace * STEP
	if not s.fled:
		s.pos = _in_water(s.pos)
	s.moving = s.pace > 4.0
	return absf(angle_difference(best, want)) + trouble

## What lies on this heading within a stretch: 0 nothing.
func _danger(s: Ship, way: float, ahead: float, meets: Ship) -> float:
	var out := 0.0
	var dir := Vector2(cos(way), sin(way) / DEEP)
	for part in [0.5, 1.0]:
		var p: Vector2 = s.pos + dir * ahead * part
		if not s.fled and p != _in_water(p):
			out += 1.6 * (1.5 - part)
		if _aground(p, 30.0):
			out += 2.4 * (1.5 - part)
		for o in ships:
			if o == s or o == meets or o.out >= 0.0:
				continue
			var on: Vector2 = o.pos + Vector2(cos(o.way), sin(o.way) / DEEP) * o.pace * 1.3 * part
			var d := far(p, on)
			if d > 190.0:
				continue
			var need := _girth(o, heading(on, p)) + _girth(s, way) * 0.6 + 26.0
			if d < need:
				out += (need - d) / need * 2.2 * (1.5 - part)
	return out

## How far a hull reaches from her middle towards that side.
static func _girth(s: Ship, to: float) -> float:
	var c := cos(angle_difference(s.way, to))
	return lerpf(s.hull.y, s.hull.x, c * c)

## Hulls never lie in one another.
func _make_room() -> void:
	for i in ships.size():
		var a: Ship = ships[i]
		if a.out >= 0.0:
			continue
		for j in range(i + 1, ships.size()):
			var b: Ship = ships[j]
			if b.out >= 0.0 or a.aside == b or b.aside == a:
				continue
			var d := far(a.pos, b.pos)
			if d > 160.0:
				continue
			var to := heading(a.pos, b.pos) if d > 0.5 else a.n * 2.4
			var room := _girth(a, to) + _girth(b, to) + 8.0
			if d < room:
				var push := Vector2(cos(to), sin(to) / DEEP) * (room - d) * 0.3
				# Who is made fast to another stays where he lies.
				a.pos -= push * (0.3 if a.aside and a.rammed else 1.0)
				b.pos += push * (0.3 if b.aside and b.rammed else 1.0)
		for r in rocks:
			var off: Vector2 = (a.pos - r["at"]) / r["r"]
			if off.length() < 1.0:
				a.pos = r["at"] + (off.normalized() if off.length() > 0.01 else Vector2.DOWN) * r["r"] * 1.0
		if not a.fled:
			a.pos = _in_water(a.pos)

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
	if to != Vector2.INF and far(s.pos, _in_water(to)) > 60.0:
		_sail(s, _in_water(to))
	else:
		_slow(s, 0.0)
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
	var near := float(s.rule["range"]) < 100.0
	var to := heading(s.pos, s.target.pos)
	var bear := bearing(s, to)
	if near and d > float(s.rule["range"]):
		# Not yet alongside: the gun in her bow and the bows of the leventler.
		if not s.rule.has("far") or d > float(s.rule["far"]):
			return
		near = false
		bear = rule("far_share")
	elif d > float(s.rule["range"]):
		return
	elif not near and bear < 0.6 and s.cool > -1.4:
		return   # wait until she has come round
	s.cool = float(s.rule["tempo"]) * _dice.randf_range(0.92, 1.08) * (1.0 if near or float(s.rule["range"]) > 100.0 else 1.6)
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

## The guns of the sea towers fire at whoever comes too near the harbour.
func _guns() -> void:
	var f := rules()["fort"] as Dictionary
	for g in forts:
		g["cool"] -= STEP
		if g["cool"] > 0.0:
			continue
		var best: Ship = null
		var least := float(f["reach"])
		for o in ships:
			if o.side != top and o.out < 0.0 and not o.fled:
				var d := far(g["at"], o.pos)
				if d < least:
					least = d
					best = o
		if best == null:
			continue
		g["cool"] = float(f["tempo"]) * _dice.randf_range(0.9, 1.1)
		var much := float(f["share"]) * int(town.get("look", 0)) * Battle.count(_start[1 - top]) * 200.0
		shots.append({"s": null, "to": best, "from": g["at"], "much": much * _times("duman", 1 - top), "t": 0.0, "life": 0.3 + least / 480.0, "near": false, "rake": false, "miss": on("duman", 1 - top)})
		events.append({"k": "fort", "at": g["at"], "to": best, "shot": shots[-1]})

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
	if near and s and s.side == mine and o.side != mine and o.hit > 0.0 and not o.rule.has("splash"):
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
		if o.flag:
			_shaken[o.side] = ticks * STEP + rule("shaken")
			events.append({"k": "flag", "side": o.side})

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
		var gone := int(_start[side][id]) - left
		if gone > 0:
			out[id] = gone - towed(side, id, gone)
	return out

## Who holds the sea when it is over takes part of his shattered ships in tow and saves them.
func towed(side: int, id: String, gone: int) -> int:
	return floori(gone * rule("salvage")) if over and won == (side == 0) and not rules()["ships"].get(id, {}).has("splash") else 0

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
	if victory():
		var saved := 0
		for id in _start[mine]:
			var left := 0
			for s in ships:
				if s.side == mine and s.unit == id:
					left += s.left()
			saved += towed(mine, id, maxi(0, int(_start[mine][id]) - left))
		if saved > 0:
			out["towed"] = saved
	if victory() and not captured.is_empty():
		var own: Dictionary = out["attacker" if mine == 0 else "defender"]
		for id in captured:
			own["end"][id] = int(own["end"].get(id, 0)) + int(captured[id])
		out["captured"] = captured.duplicate()
	return out
