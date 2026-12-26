extends RefCounted
## Akın: a raid the player leads himself, on the bandits' camp inside its palisade or on a
## town with its own buildings, wall and harbour (setup's `town`). The
## player sets his men down around it, each kind goes about its own work, and three
## commands help them. Runs in fixed steps with its own dice, so the same camp, army and
## orders always end the same way: `orders` is the whole battle and can be played again
## (later the server checks a result with it). It draws nothing and touches no game state;
## the screen (scripts/ui/akin_page.gd) reads `men`, `houses`, `shots` and `events`.
## Rules and camps: data/akin.json. Unit strength: data/units.json with research and Tophane.

const Battle := preload("res://scripts/core/battle.gd")
const STEP := 0.1
const CAMP_FIELD := Vector2(860, 1436)
## The ground lies slanted: a step into the picture is longer than it looks.
const DEEP := 1.35
## One stretch of palisade on screen, along and into the picture.
const REACH := Vector2(57.0, 33.06)
## Two figures stand at least this far from each other.
const APART := 23.0
## In streets they walk closer.
const APART_IN_TOWN := 13.0
## Goes up when the same orders would end another way: older raids cannot be played again.
const RULES := 8
const POWDER := ["tufekci", "topcu", "sahi", "humbaraci", "lagimci"]
const GUNS := ["topcu", "sahi", "mancinik"]
## Who fights up on the wall, and who can be sent there.
const WALL_MEN := ["azap", "yeniceri", "kemankes", "tufekci", "humbaraci"]
## Farther along the wall than this nobody runs for one enemy (in stretches of it).
const WALL_RUN := 12.0
## Walls a ladder can lean on.
const LADDER_WALLS := ["duvar", "sur"]
const Yol := preload("res://scripts/core/akin_yol.gd")
## So many new ways are looked for in one step; the others wait their turn.
const MOST_WAYS := 6
## Half the width of a building of a town on its plot, and of one on the quay: [across, into the picture].
const YARD := 64.0
const QUAY_YARD := Vector2(56.0, 20.0)
## How flat the squares of the town lie.
const FLAT := 0.58

class Man:
	var n: int
	var side: int          # 0 those who storm, 1 those who hold the place
	var unit: String
	var rule: Dictionary
	var men: int           # soldiers this figure stands for
	var hp: float
	var full: float
	var pos: Vector2
	var from: Vector2      # one step ago
	var round: House       # the building round which `place` is his
	var place: Vector2
	var seen: Vector2      # the same two as the screen shows them
	var seen_from: Vector2
	var post: Vector2
	var target: Object     # Man or House
	var via: Object        # a palisade in the way, or a breach to go through
	var goal: Vector2
	var cool := 0.0
	var think := 0.0
	var struck := -9.0     # when he last struck
	var hurt := -9.0
	var out := -1.0        # when he fell
	var moving := false
	var face := 1.0
	var damage: float
	var reach: float
	var speed: float
	var seat: Object       # the tower he shoots from
	var way := PackedVector2Array()   # the points still to walk to
	var leg := 0
	var bound := Vector2.INF           # where that way leads
	var climb := -1.0      # how far he is over the wall, 0..1
	var foot := Vector2.ZERO           # where he set his foot on the ladder, and where he comes down
	var down := Vector2.ZERO
	var lane := 0.0        # up on the wall: how far out from the middle of its walk
	var top := false       # he stands up there, at the place s along the ring
	var s := 0.0
	var post_s := -1.0
	var rung := 1.0        # which way he goes on the ladder or the stairs
	var stair := -1        # the stone stairs he makes for or is on; -1 none
	var up_since := 0.0
	var tempo := 1.0       # wet powder takes longer
	var folk := false      # a townsman with a pole: he stands in no muster roll

class House:
	var n: int
	var kind: String
	var look := ""         # in a town: the building, its plot and level
	var plot := ""
	var lv := 0
	var rule: Dictionary
	var pos: Vector2
	var hp: float
	var full: float
	var way := 0           # direction of a palisade, 0-7
	var inward := Vector2.ZERO
	var out := -1.0
	var hurt := -9.0
	var cool := 0.0
	var struck := -9.0
	var aim := Vector2.ZERO
	var ends: Array = []   # of a stretch of the wall
	var yard := 0.0        # half the width of a building on its plot; 0: round, "radius"
	var quay := false
	var ladder := 0.0      # how far a ladder against it stands, 0..1
	var side := 0.0        # where along the wall it leans
	var rung := -9.0       # when the last man set his foot on it
	var grip := 0.0        # how long the enemy has had his hands on this tower or gate
	var taken := false     # a tower in the hands of those who storm the place
	var opened := false    # a gate opened from within
	var hold := 0          # men at the foot of the ladder in this step
	var hold_at := -1
	var guards: Array[House] = []      # the posts and batteries that keep this building
	var had := 0.0         # what it suffered within the last second or so
	var had_at := 0.0
	var range := 0.0
	var tempo := 1.0
	func up() -> bool: return out < 0.0
	func shut() -> bool: return out < 0.0 and not opened
	## The chain that closes the harbour: nobody walks on it, nobody gets at it.
	func sea() -> bool: return kind == "zincir"
	func worth_a_bar() -> bool: return float(rule["worth"]) > 0.0

var men: Array[Man] = []
var houses: Array[House] = []      # everything that can be broken, the palisade too
var fence: Array[House] = []
var ring := PackedVector2Array()   # the corners of the palisade
var shots: Array[Dictionary] = []  # {"from", "to", "t", "life", "kind", "side", ...}
var spells: Array[Dictionary] = []
## What happened since the screen last looked: {"k", "at", ...}; the screen empties it.
var events: Array[Dictionary] = []
var hand := {}                     # {unit: figures still to be set down}
var per := {}                      # {unit: men in one figure}
var uses := {}                     # {command: times left}
var orders: Array = []
var level := 1
var field := CAMP_FIELD
var seconds := 0.0
## {} for a camp; else {"name", "plots": {plot: [building, level]}, "look": how the wall looks, 0-3,
## "wall": its level, which brings the posts and batteries in the streets}.
var town := {}
var time := 0.0
var ticks := 0
var over := false
var begun := false
var broken := 0.0                  # share of the camp destroyed, 0..1
var stand := -9.0                  # until when the paşa's shout steels the men
var horn := -9.0                   # until when the charge horn drives the men
var chief_down := false
var _worth := 0.0
var _dice := RandomNumberGenerator.new()
## The player holds the town; those who storm it come by themselves (_waves).
var defend := false
var mine := 0
var night := false
## "", "yagmur" (powder is slow) or "sis" (nobody sees far).
var air := ""
## Where the player's sancak stands: {"at", "until"}.
var flag := {}
## What an army sets up before it strikes: {"at", "way", "parts": [{"k", "at"}], "band"}; {} without one.
var camp := {}
## The same of the enemy before the player's walls; it is only looked at.
var foe_camp := {}
var works: Array[Dictionary] = []  # {"k": "metris" or "tabya", "at", "way" (0-7)}
var tools := {}                    # {kind: how many can still be dug}
var moat := 0                      # 0 none, 1 a dry one with stakes, 2 full of water
var _moat := PackedByteArray()     # by cell of the ways: 1 where one has to wade
var _stair_at := PackedFloat32Array()  # when somebody last set foot on each of the stairs
var _outs := PackedVector2Array()  # at every corner of the ring: one step out of the town
var _waves: Array = []             # [tick, unit, men, place], the first one first
var _army := {}
var _guard := {}
var _up := {}
var _strength := 0.0
var yol: Yol
var _sought := 0
var _apart := APART
## town.walk of this wall and how high its towers stand: asked for every man in every picture.
var _walk_of: Array = [0.0, 0.0, 0.0]
var _high := 0.0

static func rules() -> Dictionary:
	return Battle._gd().akin

static func rule(key: String) -> float:
	return float(rules()[key])

static func far(a: Vector2, b: Vector2) -> float:
	return Vector2(a.x - b.x, (a.y - b.y) * DEEP).length()

## army: {unit: men} of those who storm the place; guard: those who hold it; up: Tophane and
## research of the player. extra: {"defend": true} when he is the one inside, "night", "air".
func setup(army: Dictionary, guard: Dictionary, camp_level: int, up := {}, seed_ := 1, town_ := {}, extra := {}) -> void:
	_dice.seed = seed_
	level = maxi(1, camp_level)
	_up = up
	town = town_
	if not town.is_empty():
		var look := clampi(int(town["look"]), 0, 3)
		_walk_of = rules()["town"]["walk"][look]
		_high = float(rules()["town"]["high"][look])
		moat = moat_of(int(town.get("wall", 0)))
	defend = bool(extra.get("defend", false))
	mine = 1 if defend else 0
	night = bool(extra.get("night", false))
	air = String(extra.get("air", ""))
	seconds = float(rules()["town"]["seconds"]) if not town.is_empty() else rule("seconds")
	_army = _fighters(army)
	_guard = _fighters(guard)
	_share(own(), per, hand)
	for id in own():
		_strength += int(own()[id]) * Battle.attack_of(id, up) * float(_rule_of(id)["power"]) / float(_rule_of(id)["tempo"])
	if not defend:
		for id in ["metris", "tabya"]:
			tools[id] = int(rules()["camp"][id])
	for id in commands():
		uses[id] = int(rules()["commands"][id]["uses"])
	if town.is_empty():
		_build_camp()
	else:
		_build_town()
	_lay_ways()
	_measure_wall()
	_dig_moat()
	if defend:
		_man_towers()
		_plan_storm()
	else:
		_post_guard()
	_look_up()
	show_now()

## Tophane and research as they were when the battle was opened.
func bonus_used() -> Dictionary:
	return _up.duplicate(true)

## The player's men, whole as they came.
func own() -> Dictionary:
	return _guard if defend else _army

## The four orders the player can give in this battle; a fifth when a paşa leads the men.
func commands() -> Array:
	var all: Array = rules()["orders_in" if defend else "orders_out"]
	return all + ["pasa"] if pasha() != "" else all

func pasha() -> String:
	return String(_up.get("_bonus", {}).get("pasha", ""))

## How many men one figure stands for, and how many figures there are.
func _share(all: Dictionary, each: Dictionary, count: Dictionary) -> void:
	var sum := 0
	for id in all:
		each[id] = _share_out(int(all[id]), int(_rule_of(id)["figures"]))
		sum += ceili(float(all[id]) / each[id])
	# A great host stands in fewer figures, each for more men.
	var crowd := maxf(1.0, sum / rule("most_figures"))
	for id in all:
		if crowd > 1.0:
			each[id] = ceili(each[id] * crowd)
		count[id] = ceili(float(all[id]) / each[id])

## Night and weather: how far one sees and how the powder burns.
func _look_up() -> void:
	for m in men:
		_weather(m)
	for h in houses:
		h.range = float(h.rule.get("range", 0.0)) * _sight()
		h.tempo = float(rules()["air"]["powder"]) if air == "yagmur" and not h.rule.has("arrow") else 1.0

func _sight() -> float:
	return (float(rules()["air"]["night"]) if night else 1.0) * (float(rules()["air"]["fog"]) if air == "sis" else 1.0)

func _weather(m: Man) -> void:
	m.reach = float(m.rule["range"]) * (_sight() if float(m.rule["range"]) > 100.0 and m.damage > 0.0 else 1.0)
	m.tempo = float(rules()["air"]["powder"]) if air == "yagmur" and m.unit in POWDER else 1.0
	if m.reach > 100.0 and m.top:
		m.reach *= rule("wall_sight")
	if m.unit in GUNS and _dug_in(m, "tabya"):
		m.reach *= float(rules()["camp"]["tabya_range"])
		m.tempo *= float(rules()["camp"]["tabya_tempo"])

## Only before the first man is down: the raid by day or by night.
func set_night(on: bool) -> void:
	if begun or over or defend or on == night:
		return
	night = on
	_look_up()

# --- Those who storm the player's town ------------------------------------------------------------

## The garrison's archers go up to the towers by themselves; all others wait for a word.
func _man_towers() -> void:
	var towers := houses.filter(func(h): return h.kind in ["burc", "toplu_burc"])
	var seat := 0
	for id in ["kemankes", "tufekci"]:
		while seat < mini(towers.size(), 14) and int(hand.get(id, 0)) > 0:
			var tower: House = towers[seat * 7 % towers.size()]
			seat += 1
			hand[id] = int(hand[id]) - 1
			var top := tower.pos + Vector2(-7 if seat % 2 else 7, -float(rules()["town"]["high"][int(town["look"])]))
			var m := _man(1, id, _next_men(id), top)
			m.seat = tower
			m.pos = tower.pos
			m.from = m.pos

## Men of this kind still to be drawn, at most one figure of them.
func _next_men(id: String) -> int:
	var gone := 0
	for m in men:
		if m.side == mine and m.unit == id and not m.folk:
			gone += m.men
	return mini(int(per[id]), int((_guard if defend else _army)[id]) - gone)

## Guns and shields before one stretch of the wall, then the others; a third of them goes round
## to another side, the riders wait for a way in.
func _plan_storm() -> void:
	var each := {}
	var count := {}
	_share(_army, each, count)
	var first := _dice.randf() * TAU
	var second := first + (1.0 if _dice.randf() < 0.5 else -1.0) * _dice.randf_range(1.5, 2.6)
	var places := [_before_wall(first), _before_wall(second)]
	var plan: Dictionary = rules()["storm"]
	for id in _army:
		var left := int(_army[id])
		for i in int(count[id]):
			var n := mini(int(each[id]), left)
			left -= n
			var when: Array = plan.get(id, plan["_"])
			var late: bool = i % 3 == 2 and count[id] > 2 and not id in GUNS
			var spot: Array = places[1 if late else 0]
			var along: Vector2 = (spot[1] as Vector2).orthogonal()
			var at := Vector2.ZERO
			for go in 12:
				at = (spot[0] as Vector2) + along * _dice.randf_range(-95, 95) + (spot[1] as Vector2) * (float(when[1]) + _dice.randf_range(0, 22) + go * 6.0)
				if can_land(at):
					break
			if not can_land(at):
				at = yol.nearest(spot[0])
			_waves.append([roundi((float(when[0]) + (28.0 if late else 0.0) + i * 0.25) * 10.0), id, n, at.round()])
	# Sorted by hand on whole numbers: the same battle must come out in the same order.
	var order := range(_waves.size())
	order.sort_custom(func(a, b): return _waves[a][0] * 1000 + a < _waves[b][0] * 1000 + b)
	_waves = order.map(func(i): return _waves[i])
	var host: Vector2 = camps()[0][0] if not _waves.is_empty() else places[0][0]
	var best := 0.0
	for i in 12:
		var here := (host - _towards(host) * (60.0 + i * 25.0)).round()
		var tents := _camp_plan(here)
		if tents.is_empty():
			continue
		tents["parts"] = tents["parts"].filter(func(q): return _waves.all(func(w): return far(w[3], q["at"]) > 14.0 + float(q["r"]) * 0.8))
		# Well away from the town, but not without half of its tents.
		var good: float = minf(tents["parts"].size(), 9.0) * 30.0 + _from_ring(here)
		if good > best:
			best = good
			foe_camp = tents

## A place where an army can stand before the wall in this direction, and the way out from there.
func _before_wall(angle: float) -> Array:
	for turn in 24:
		var way := Vector2.from_angle(angle + turn * 0.26)
		var at := from_town(Vector2(0, -170))
		for i in 200:
			at += way * 6.0
			if can_land(at) and can_land(at + way * 40.0):
				return [at, way]
	return [yol.nearest(Vector2(60, field.y / 2.0)), Vector2.LEFT]

func _storm() -> void:
	while not _waves.is_empty() and int(_waves[0][0]) <= ticks:
		var w: Array = _waves.pop_front()
		var m := _man(0, w[1], w[2], w[3])
		_weather(m)
		events.append({"k": "drop", "at": w[3], "m": m, "foe": true})

static func _rule_of(unit_id: String) -> Dictionary:
	return rules()["units"].get(unit_id, {})

static func _share_out(count: int, most: int) -> int:
	return maxi(1, ceili(float(count) / most))

func _fighters(army: Dictionary) -> Dictionary:
	var out := {}
	var ids: Array = army.keys()
	ids.sort()
	for id in ids:
		if int(army[id]) > 0 and not _rule_of(id).is_empty():
			out[id] = int(army[id])
	return out

static func camp_plan(camp_level: int) -> Dictionary:
	var best: Dictionary = rules()["camps"][0]
	for c in rules()["camps"]:
		if camp_level >= int(c["from"]):
			best = c
	return best

func _build_camp() -> void:
	var plan := camp_plan(level)
	var middle := Vector2(rules()["centre"][0], rules()["centre"][1])
	# The palisade: eight directions, walked round twice, close on themselves.
	var steps: Array = []
	for turn in 16:
		var a := turn * PI / 8.0
		for i in int(plan["ring"][turn % 8]):
			steps.append([turn, Vector2(REACH.x * cos(a), REACH.y * sin(a))])
	var half := Vector2.ZERO
	for i in steps.size() / 2:
		half += steps[i][1]
	var at := middle - half / 2.0
	var front := int(plan["ring"][0])
	var done := 0
	var last := -1
	for i in steps.size():
		var turn: int = steps[i][0]
		var step: Vector2 = steps[i][1]
		if turn != last:
			ring.append(at)
			last = turn
			done = 0
		# The gate takes the two middle stretches of the side towards the road.
		if turn == 8 and done == front / 2 - 1:
			_raise("kapi", at + step, 0, Vector2(0, -1))
			houses[-1].ends = [at, at + step * 2.0]
		elif turn != 8 or done != front / 2:
			_raise("cit", at + step / 2.0, turn % 8, Vector2(-step.y / REACH.y, step.x / REACH.x).normalized())
			houses[-1].ends = [at, at + step]
		at += step
		done += 1
	fence = houses.duplicate()
	# Every other level the camp lies the other way round.
	var flip := -1.0 if level % 2 == 0 else 1.0
	for h in plan["houses"]:
		_raise(h[0], middle + Vector2(float(h[1]) * flip, h[2]), 0, Vector2.ZERO)

## A place of the town map (data/city_layout.json, middle at zero) on this field, and back.
static func from_town(at: Vector2) -> Vector2:
	return (at + Battle._gd().town_size / 2.0) * float(rules()["town"]["scale"]) + corner()

## Where the picture of the town itself begins on the field: open country lies round it.
static func corner() -> Vector2:
	var plan: Dictionary = rules()["town"]
	return Vector2(plan["around"][0], plan["around"][1]) * float(plan["scale"])

static func to_town(at: Vector2) -> Vector2:
	return (at - corner()) / float(rules()["town"]["scale"]) - Battle._gd().town_size / 2.0

## What lies before a wall of this level: 0 nothing, 1 a dry moat, 2 one full of water.
static func moat_of(wall: int) -> int:
	return rules()["town"]["moat"]["levels"].filter(func(l): return wall >= int(l)).size()

## How much of this is left to those who come through the moat ("speed", "ladder", "mine").
func _in_moat(what: String) -> float:
	return float(rules()["town"]["moat"][what][moat - 1]) if moat > 0 else 1.0

## Does one who stands here stand in the moat?
func wades(at: Vector2) -> bool:
	return moat > 0 and _moat[clampi(floori(at.y / yol.cell), 0, yol.rows - 1) * yol.columns + clampi(floori(at.x / yol.cell), 0, yol.columns - 1)] == 1

## The moat runs all round before the wall, from the sea to the sea; only the bridges lead over it.
func _dig_moat() -> void:
	if moat == 0:
		return
	var plan: Dictionary = rules()["town"]["moat"]
	_moat.resize(yol.columns * yol.rows)
	for h in fence:
		if h.sea():
			continue
		var j := (h.n + 1) % ring.size()
		var long: float = h.ends[0].distance_to(h.ends[1])
		for step in 41:
			var f := step / 40.0
			if h.kind == "surkapi" and absf(f - 0.5) * long < float(plan["bridge"]):
				continue
			var way := _outs[h.n].lerp(_outs[j], f)
			for deep in range(int(plan["from"]), int(plan["to"]) + 1, 4):
				var c := yol.at(h.ends[0].lerp(h.ends[1], f) + way * deep)
				_moat[c.y * yol.columns + c.x] = 1
	for i in _moat.size():
		if _moat[i] == 1:
			yol.weigh(i, float(plan["weight"]))

## The town as its people see it: the wall in parts, every building on its own plot.
func _build_town() -> void:
	var plan: Dictionary = rules()["town"]
	var r: Array = plan["around"]
	field = (Battle._gd().town_size + Vector2(float(r[0]) + float(r[2]), float(r[1]) + float(r[3]))) * float(plan["scale"])
	for p in plan["ring"]:
		ring.append(from_town(Vector2(p[0], p[1])))
	var kinds: Array = plan["walls"][clampi(int(town["look"]), 0, 3)]
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var in_ := (b - a).orthogonal().normalized()
		var at := (a + b) / 2.0
		if not inside(at + in_ * 12.0):
			in_ = -in_
		var kind: String = "zincir" if i == ring.size() - 1 else kinds[2] if float(i) in plan["gates"] else (kinds[1] if float(i) in plan["towers"] else kinds[0])
		_raise(kind, at, 0, in_)
		houses[-1].ends = [a, b]
	fence = houses.duplicate()
	for p in Battle._gd().plots:
		var here: Array = town["plots"].get(p["id"], ["", 0])
		if here[0] == "" or p["kind"] == "wall" or int(here[1]) <= 0:
			continue
		_raise(plan["kinds"].get(here[0], "bina"), from_town(p.get("art_pos", p["pos"])), 0, Vector2.ZERO)
		houses[-1].look = here[0]
		houses[-1].plot = p["id"]
		houses[-1].lv = int(here[1])
		houses[-1].quay = p["kind"] == "coast"
		houses[-1].yard = YARD * float(p.get("size", 1.0))
	var posts: Array[House] = []
	for w in works_of(int(town.get("wall", 0))):
		_raise(w[0], from_town(Vector2(w[1], w[2])), 0, Vector2.ZERO)
		posts.append(houses[-1])
	for h in houses:
		if h.yard > 0.0:
			for w in posts:
				if far(h.pos, w.pos) < float(w.rule["cover"]):
					h.guards.append(w)

## Their name and what a new one means, for the page of the wall.
const WORK_WORDS := {
	"karakol": ["Yeni karakol", "Sokağa bir karakol daha: okçuları akıncıya atar, çevresindeki binalar yarı zarar görür"],
	"tabya": ["Yeni top tabyası", "Meydana bir top tabyası daha: kalabalığın ortasına gülle atar, çevresini korur"]}

## The guard posts and street batteries that a wall of this level brings: [kind, x, y, from level].
static func works_of(wall: int) -> Array:
	return rules()["town"]["works"].filter(func(w): return wall >= int(w[3]))

## A post or battery nearby still stands: its men keep the building.
func kept(h: House) -> bool:
	for w in h.guards:
		if w.out < 0.0:
			return true
	return false

## He who goes for a building must first deal with those who keep it.
func _first(h: House, at: Vector2) -> House:
	var best := h
	var least := INF
	if h != null:
		for w in h.guards:
			if w.out < 0.0 and far(at, w.pos) < least:
				least = far(at, w.pos)
				best = w
	return best

## Which picture of the ground a town has: 1-3, as many as the raid knows.
static func quarter(town_: Dictionary) -> int:
	var divan := 1
	for id in town_["plots"]:
		if town_["plots"][id][0] == "divan":
			divan = int(town_["plots"][id][1])
	return clampi(Battle._gd().ground_stage(mini(12, divan)) + 1, 1, 3)

func _lay_ways() -> void:
	yol = Yol.new()
	if town.is_empty():
		yol.setup(field)
	else:
		yol.setup(field, Yol.town_plan(), quarter(town) - 1)
		_apart = APART_IN_TOWN
	for h in houses:
		if h.rule.has("fence"):
			yol.fence(h.n, h.ends[0], h.ends[1])
		elif h.yard > 0.0:
			yol.build(h.pos, h.yard, func(p: Vector2) -> float: return _gap(h, p))
		else:
			yol.build(h.pos, float(h.rule["radius"]), func(p: Vector2) -> float: return _gap(h, p) + (5.0 if town.is_empty() else 0.0))
	yol.close_pockets(Vector2(40, field.y / 2.0))

## From this point to the outline of a man or a building.
func _gap(o: Object, p: Vector2) -> float:
	if o is Man:
		return far(p, o.pos)
	if o.yard <= 0.0:
		return far(p, o.pos) - float(o.rule["radius"]) - (_thick() if o.rule.has("fence") else 0.0)
	var d: Vector2 = (p - o.pos).abs()
	if o.quay:
		return maxf(d.x - QUAY_YARD.x, (d.y - QUAY_YARD.y) * DEEP)
	return (d.x + d.y / FLAT - o.yard) * 0.707

## Everything in a greater camp or town is stronger.
func _swell() -> float:
	return 1.0 + (level - 1) * (rule("hp_level") if town.is_empty() else float(rules()["town"]["hp_level"]))

func _raise(kind: String, at: Vector2, way: int, inward: Vector2) -> void:
	var h := House.new()
	h.n = houses.size()
	h.kind = kind
	h.rule = rules()["houses"][kind]
	h.pos = at
	h.way = way
	h.inward = inward
	h.full = float(h.rule["hp"]) * _swell()
	h.hp = h.full
	h.cool = _dice.randf() * 1.5
	_worth += float(h.rule["worth"])
	houses.append(h)

func _post_guard() -> void:
	var towers := houses.filter(func(h): return h.kind in ["kule", "burc", "toplu_burc"])
	var all := 0
	for id in _guard:
		all += int(_guard[id])
	var each := maxi(1, ceili(all / (rule("most_guards") if town.is_empty() else float(rules()["town"]["most_guards"]))))
	var places := houses.filter(func(h): return h.kind in ["otag", "ambar", "cadir", "ates"])
	if not town.is_empty():
		# The palace and the barracks first, then the stores, then the streets.
		places = houses.slice(fence.size())
		places.sort_custom(func(a, b): return _guarded(a) * 100 - a.n > _guarded(b) * 100 - b.n)
	var spot := 0
	var foot := 0
	for id in _guard:
		var left := int(_guard[id])
		var seat := 0
		while left > 0:
			var tower: House = null
			if id in ["kemankes", "tufekci"] and seat < towers.size() * (2 if town.is_empty() else 1):
				# All round the wall, not one side after the other.
				tower = towers[seat * (1 if town.is_empty() else 7) % towers.size()]
				seat += 1
			var n := mini(left, each)
			left -= n
			var at: Vector2
			if tower == null and _walk_high() > 0.0 and id in ["azap", "yeniceri"]:
				foot += 1
				if foot % 2 == 1:
					# Every second of the spearmen walks the wall.
					var w := _man(1, id, n, ring[0])
					w.post_s = fposmod(foot * 0.127322 * ring.size() + 3.5, ring.size() - 1.0)
					_put_on_wall(w, w.post_s, _lane(w))
					w.from = w.pos
					continue
			if tower:
				at = tower.pos + Vector2(-7 if seat % 2 else 7, -92.0 if town.is_empty() else -float(rules()["town"]["high"][int(town["look"])]))
			else:
				var by: House = places[spot % places.size()]
				spot += 1
				at = by.pos + Vector2(_dice.randf_range(-26, 26), float(by.rule["radius"]) * 0.62 + _dice.randf_range(10, 26))
				at = yol.way_out(at, Vector2(at.x - by.pos.x, 30.0))
			var m := _man(1, id, n, at)
			m.seat = tower
			m.post = at
			if tower:
				m.pos = tower.pos
				m.from = m.pos

static func _guarded(h: House) -> int:
	return {"divan": 5, "kisla": 4, "depo": 3, "tophane": 2}.get(h.kind, 0 if h.kind == "liman" else 1)

func _man(side: int, id: String, count: int, at: Vector2) -> Man:
	var m := Man.new()
	m.n = men.size()
	m.side = side
	m.unit = id
	m.rule = _rule_of(id)
	m.men = count
	var up := _up if side == mine else {}
	var scale := float(Battle._rule("armor_scale", 10))
	m.full = count * float(Battle._gd().unit(id)["hp"]) * (scale + Battle.armor_of(id, up)) / scale
	m.hp = m.full
	m.pos = at
	m.from = at
	m.seen = at
	m.seen_from = at
	m.goal = at
	m.post = at
	m.damage = count * Battle.attack_of(id, up) * float(m.rule["power"])
	if defend and side == 0:
		# They have come to storm a town and are picked men.
		# The better the town is guarded, the better the men who are sent against it.
		var more := 1.0 + rule("storm_post") * works_of(int(town.get("wall", 0))).size()
		m.full *= rule("storm_hp") * more
		m.hp = m.full
		m.damage *= rule("storm_hit") * more
	elif side == 1 and not defend and not town.is_empty():
		# A small town is few men, but they stand before their own doors.
		var zeal: Array = rules()["town"]["zeal"]
		var k := float(zeal[mini(level, zeal.size()) - 1])
		m.full *= k
		m.hp = m.full
		m.damage *= k
	m.reach = float(m.rule["range"])
	m.speed = float(m.rule["speed"])
	m.cool = _dice.randf() * 0.6
	m.think = _dice.randf() * 0.4
	m.face = 1.0 if at.x < field.x / 2.0 else -1.0
	men.append(m)
	return m

# --- The player's orders -------------------------------------------------------------------

func inside(at: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(at, ring)

## Outside the wall, or inside it for him who holds the town.
func can_drop(at: Vector2, id := "") -> bool:
	if defend:
		if wall_at(at) >= 0.0 and id in WALL_MEN:
			return true
		return inside(at) and yol.open(at) and _nearest_man(at, 0, 60.0) == null
	return can_land(at) and (camp.is_empty() or camp["parts"].all(func(p): return p["k"] != "mehter" or far(p["at"], at) > float(p["r"]) * 0.9))

## Anywhere round the camp, a little away from the palisade.
func can_land(at: Vector2) -> bool:
	if at.x < 24 or at.x > field.x - 24 or at.y < (90 if town.is_empty() else 40) or at.y > field.y - 24 or inside(at):
		return false
	if not town.is_empty() and at.y > coast(at.x) or not yol.open(at):
		return false
	var gap := rule("drop_gap") if town.is_empty() else float(rules()["town"]["drop_gap"])
	for i in ring.size():
		if far(at, Geometry2D.get_closest_point_to_segment(at, ring[i], ring[(i + 1) % ring.size()])) < gap:
			return false
	return true

## How far down one can stand before the sea, at this x.
static func coast(x: float) -> float:
	var line: Array = rules()["town"]["coast"]
	for i in range(1, line.size()):
		var a := from_town(Vector2(line[i - 1][0], line[i - 1][1]))
		var b := from_town(Vector2(line[i][0], line[i][1]))
		if x <= b.x:
			return lerpf(a.y, b.y, clampf((x - a.x) / maxf(1.0, b.x - a.x), 0.0, 1.0))
	return 0.0

func drop(id: String, at: Vector2) -> bool:
	# Rounded first: when the battle is played again only the round place is known.
	at = at.round()
	settle()
	if over or int(hand.get(id, 0)) <= 0 or not can_drop(at, id):
		return false
	orders.append([ticks, id, int(at.x), int(at.y)])
	var count := _next_men(id)
	hand[id] = int(hand[id]) - 1
	# He who holds the town sets his men first and then opens the battle himself.
	begun = begun or not defend and camp.is_empty()
	var m := _man(mine, id, count, at)
	if defend and id in WALL_MEN and wall_at(at) >= 0.0:
		m.post_s = wall_at(at)
		_put_on_wall(m, m.post_s, _lane(m))
		m.from = m.pos
		at = m.pos
	_weather(m)
	m.seen_from = m.from
	m.seen = m.pos
	events.append({"k": "drop", "at": at, "m": m})
	return true

## The garrison is ready, or the army stands before its camp: it begins.
func start() -> void:
	settle()
	if (defend or not camp.is_empty()) and not begun and not over:
		orders.append([ticks, "!basla", 0, 0])
		begun = true

## The garrison is set behind the walls by itself: before each host as many as that host is strong,
## bows and guns close to the wall, those who strike with the hand behind them, the healers last.
func _muster() -> int:
	var hosts := camps()
	if begun or over or hosts.is_empty():
		return 0
	var heart := from_town(Vector2(0, -60))
	var all := 0
	for h in hosts:
		all += int(h[1])
	var set_ := 0
	for id in ["kemankes", "tufekci", "humbaraci", "yeniceri", "azap", "sipahi", "deli", "lagimci", "topcu", "sahi", "mancinik", "asci", "cerrah"]:
		var left := int(hand.get(id, 0))
		var whole := left
		for i in hosts.size():
			var many := left if i == hosts.size() - 1 else mini(left, roundi(float(whole) * int(hosts[i][1]) / all))
			left -= many
			set_ += _post(id, many, hosts[i][0], heart, 34.0 if id in ["kemankes", "tufekci", "humbaraci"] else 150.0 if id in ["asci", "cerrah"] or id in GUNS else 78.0)
	return set_

## So many men on the streets between the wall and the heart of the town, facing this host.
func _post(id: String, many: int, host: Vector2, heart: Vector2, deep: float) -> int:
	var way := (heart - host).normalized()
	var at := host
	while not inside(at) and far(at, heart) > 20.0:
		at += way * 6.0
	at += way * deep
	var set_ := 0
	for k in 160:
		if set_ >= many or int(hand.get(id, 0)) <= 0:
			break
		var spot := yol.nearest(at + Vector2.from_angle(k * 2.4) * Vector2(1.0, 0.6) * (_apart * 0.9 * sqrt(k + 0.5)))
		if drop(id, spot):
			set_ += 1
	return set_

## The places before the wall where the enemy gathers: [[place, men], ...], the greater host first.
func camps() -> Array:
	var out := []
	for w in _waves:
		var near := out.filter(func(c): return far(c[0], w[3]) < 260.0)
		if near.is_empty():
			out.append([w[3], int(w[2])])
		else:
			near[0][1] += int(w[2])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out

## One of many places round this one, on the same side of the wall.
func _beside(at: Vector2, n: int, r: float) -> Vector2:
	var spot := yol.nearest(at + Vector2.from_angle(n * 2.4) * Vector2(1.0, 0.6) * r)
	return spot if inside(spot) == inside(at) else at

func command(id: String, at := Vector2.ZERO) -> bool:
	at = at.round()
	settle()
	if over or not begun or int(uses.get(id, 0)) <= 0:
		return false
	if defend and id in ["sancak", "halk"] and not (inside(at) and inside(yol.nearest(at))):
		return false
	orders.append([ticks, "!" + id, int(at.x), int(at.y)])
	uses[id] = int(uses[id]) - 1
	var c: Dictionary = rules()["commands"][id]
	events.append({"k": id, "at": at})
	match id:
		"sancak":
			flag = {"at": yol.nearest(at), "until": time + float(c["seconds"])}
			for m in men:
				if m.side == mine and m.out < 0.0 and m.seat == null and not (defend and m.top):
					m.think = 0.0
					if defend:
						m.post = _beside(flag["at"], m.n, 14.0 + m.n % 5 * 12.0)
		"halk":
			for i in int(c["figures"]):
				var spot := _beside(yol.nearest(at), i, 10.0 + i * 5.0)
				var m := _man(mine, "azap", maxi(1, roundi(float(c["men"]) * (1.0 + (level - 1) * float(c["men_level"])))), spot)
				m.folk = true
				_weather(m)
				events.append({"k": "drop", "at": spot, "m": m})
		"boru":
			horn = time + float(c["seconds"])
		"pasa":
			stand = time + float(c["seconds"])
			for m in men:
				if m.side == mine and m.out < 0.0:
					m.hp = minf(m.full, m.hp + m.full * float(c["heal"]))
		"cerrah":
			spells.append({"k": id, "at": at, "t": 0.0, "life": float(c["seconds"]), "r": float(c["radius"])})
		"yagmur":
			var n := int(c["shells"])
			for i in n:
				var a := _dice.randf() * TAU
				var r := float(c["radius"]) * sqrt(_dice.randf())
				var to := at + Vector2(cos(a) * r, sin(a) * r / DEEP)
				var from := to + Vector2(-260, -820)
				var tail := float(c["tail"])
				if defend:
					# The guns on the wall and before the Tophane.
					var guns := houses.filter(func(h): return h.up() and h.kind in ["toplu_burc", "burc", "tophane", "divan"])
					from = (guns[i * 5 % guns.size()].pos if not guns.is_empty() else from_town(Vector2.ZERO)) + Vector2(0, -26)
					tail = float(rules()["town"]["tail"]) * 1.4
				elif not town.is_empty():
					# At a town it is the fleet before the harbour that speaks.
					var ships: Array = rules()["town"]["ships"]
					from = from_town(Vector2(ships[i % ships.size()][0], float(ships[i % ships.size()][1]) - 60.0))
					tail = float(rules()["town"]["tail"])
				var late := 0.7 + float(c["seconds"]) * i / n
				shots.append({"from": from, "to": to, "t": -late, "life": 0.55, "kind": "yagmur", "side": mine,
					"damage": _strength * tail / n * 2.0, "splash": float(c["blast"]), "wall": 0.8, "house": 1.3})
	return true

## The player calls the raid off; those still standing walk home. A town cannot be called off.
func finish() -> void:
	settle()
	if not over and not defend:
		orders.append([ticks, "!bitir", 0, 0])
		_end()

## Whether an old raid ("akin" of its report) can be played again.
static func can_replay(raid: Dictionary) -> bool:
	return raid.has("orders") and int(raid.get("rules", 1)) == RULES

## The whole battle from its orders, as fast as the machine goes.
func replay(all: Array) -> void:
	var i := 0
	while not over:
		while i < all.size() and int(all[i][0]) <= ticks:
			obey(all[i])
			i += 1
		step()

## One order as it stands in "orders".
func obey(o: Array) -> void:
	match String(o[1]):
		"!bitir":
			finish()
		"!basla":
			start()
		"!ordugah":
			pitch(Vector2(o[2], o[3]))
		"!topla":
			take_back()
		"!metris", "!tabya":
			dig(String(o[1]).substr(1), Vector2(o[2], o[3]))
		_ when String(o[1]).begins_with("!"):
			command(String(o[1]).substr(1), Vector2(o[2], o[3]))
		_:
			drop(o[1], Vector2(o[2], o[3]))

# --- One step ----------------------------------------------------------------------------------

func seconds_left() -> float:
	return maxf(0.0, seconds - time)

func step() -> void:
	settle(true)
	show_now()

var _turn := -1        # whose turn it is in the step under way, -1: none
var _ready := false    # a step is done, but the screen has not shown it yet
## What the screen draws: the time and the places as of the last step it was shown.
var shown := 0.0

## A part of the next step: so many men have their turn (-1: all of them and the rest of it). With a great
## host one step is too long for one picture, so the screen has it done bit by bit between two of them.
## The order of things stays the same.
func work(most: int) -> void:
	if over or _ready:
		return
	if _turn < 0:
		ticks += 1
		# Before the first man is down nothing moves and the glass does not run.
		if not begun:
			_ready = true
			return
		time += STEP
		_sought = 0
		_turn = 0
		if defend:
			_storm()
	while _turn < men.size() and most != 0:
		var m := men[_turn]
		_turn += 1
		if m.out < 0.0:
			_live(m)
			most -= 1
	if most < 0:
		_finish_step()

## No step is under way: now is the time for orders.
func idle() -> bool:
	return _turn < 0 and not _ready

## Ends the step under way; full: and does one if there is none. Whatever the player orders comes
## after a whole step, never into the middle of one: only so can the battle be played again.
func settle(full := false) -> void:
	if _turn >= 0 or full and not _ready:
		work(-1)

## The screen has come to this step.
func show_now() -> void:
	_ready = false
	shown = time
	for m in men:
		m.seen_from = m.from
		m.seen = m.pos

func _finish_step() -> void:
	_turn = -1
	_ready = true
	if ticks % 2 == 0:
		_make_room()
	for h in houses:
		if h.rule.has("shot") and h.up():
			_gun_pit(h)
	_fly()
	_check_end()

func _live(m: Man) -> void:
	m.from = m.pos
	m.moving = false
	m.cool -= STEP
	m.think -= STEP
	if m.climb >= 0.0:
		_go_over(m)
		return
	if not camp.is_empty() and m.side == mine and m.hp < m.full and far(m.pos, camp["at"]) < float(rules()["camp"]["heal_radius"]):
		m.hp = minf(m.full, m.hp + m.full * float(rules()["camp"]["heal_pct"]) / 100.0 * STEP)
	if m.top:
		_live_top(m)
		return
	if m.think <= 0.0 or not _stands(m.target) or (m.via and not _useful(m)):
		_look_round(m)
		if m.unit in GUNS and not works.is_empty():
			_weather(m)
		m.think = 0.5 + _dice.randf() * 0.4
	if m.seat:
		if m.target and m.cool <= 0.0:
			_strike(m, m.target)
		return
	match String(m.rule["wants"]) if m.side == mine or m.side == 0 else "any":
		"heal", "follow":
			_tend(m)
			return
	var goal: Object = m.via if m.via else m.target
	if goal == null:
		if _under_flag(m) and m.side == 0:
			if far(m.pos, flag["at"]) > 40.0:
				_walk(m, flag["at"])
		elif far(m.pos, m.post) > 8.0 and m.side == 1:
			_walk(m, m.post)
		return
	# A breach is walked through, not struck at.
	if goal is House and not goal.shut():
		var way: Vector2 = goal.inward * (30.0 if not inside(m.pos) else -30.0)
		_walk(m, goal.pos + way)
		return
	if goal is Man and goal.top and m.reach < 60.0:
		_go_up_to(m, goal)
		return
	if _gap(goal, m.pos) <= m.reach:
		if absf(goal.pos.x - m.pos.x) > 3.0:
			m.face = signf(goal.pos.x - m.pos.x)
		if goal == m.via and _climbs(m, goal):
			_raise_ladder(m, goal)
			return
		if m.cool <= 0.0:
			_strike(m, goal)
		elif m.reach < 60.0 and goal is House and not goal.rule.has("fence") and time - m.struck > 0.45:
			_close_round(m, goal)
	else:
		_walk(m, goal.pos, goal)

## Those who strike with the hand do not crowd at one corner of a building: each has a place of his own
## round it and moves there between two blows.
func _close_round(m: Man, h: House) -> void:
	if m.round != h:
		m.round = h
		var way := m.pos - h.pos
		way.y *= DEEP
		way = way.normalized().rotated((m.n * 5 % 9 - 4) * 0.32)
		way.y /= DEEP
		var out := 4.0
		while _gap(h, h.pos + way * out) < m.reach * 0.5 and out < 160.0:
			out += 3.0
		m.place = yol.nearest(h.pos + way * out)
		if _gap(h, m.place) > m.reach:
			m.place = m.pos
	if far(m.pos, m.place) > 7.0:
		var face := m.face
		_walk(m, m.place)
		if far(m.pos, m.from) < 0.4:
			m.place = m.pos   # no way through: he stays
			m.face = face

static func _stands(o: Object) -> bool:
	return o != null and o.out < 0.0

## Still the right thing in the way: a standing palisade, or a breach not yet passed.
func _useful(m: Man) -> bool:
	var h: House = m.via
	return not (m.target is Man and m.target.top) and inside(m.pos) != inside(m.target.pos)

# --- Over the wall ---------------------------------------------------------------------------------

func _climbs(m: Man, h: House) -> bool:
	return m.side == 0 and m.rule.has("climb") and h.shut() and h.kind in LADDER_WALLS

## Some hold the ladder, one after the other goes up.
func _raise_ladder(m: Man, h: House) -> void:
	if h.ladder < 1.0:
		if h.ladder <= 0.0:
			events.append({"k": "ladder", "at": h.pos, "h": h})
			h.side = float(m.n % 5 - 2) * 5.0
		# However many crowd there, only so many hands get hold of it.
		if h.hold_at != ticks:
			h.hold_at = ticks
			h.hold = 0
		h.hold += 1
		if h.hold > int(rules()["ladder_hands"]):
			return
		h.ladder = minf(1.0, h.ladder + STEP / (rule("ladder_work") * (0.5 + 0.5 * int(town["look"])) * _in_moat("ladder")))
		return
	if time - h.rung < rule("ladder_gap"):
		return
	h.rung = time
	m.stair = -1
	m.climb = 0.0
	m.rung = 1.0
	m.foot = m.pos
	m.lane = _lane(m)
	m.s = h.n + 0.5 + h.side / maxf(1.0, h.ends[0].distance_to(h.ends[1]))
	var in_ := -1.0 if inside(m.pos) else 1.0
	m.down = yol.way_out(h.pos + h.inward * in_ * 14.0, h.inward * in_)

## Up the ladder or the stairs, along the crest, and down again. Where the wall is broad enough to
## stand on, he stays up there first.
func _go_over(m: Man) -> void:
	var before := m.climb
	m.from = m.pos
	m.moving = true
	m.climb += STEP / rule("climb_seconds") * m.rung if m.stair < 0 else STEP * 0.4 / float(_stairs()["seconds"]) * m.rung
	var crest := _on_wall(m.s, m.lane)
	if m.stair >= 0:
		m.pos = _on_stairs(m, crest)
		if absf(m.pos.x - m.from.x) > 0.3:
			m.face = signf(m.pos.x - m.from.x)
	else:
		m.pos = m.foot.lerp(crest, m.climb / 0.5) if m.climb < 0.5 else crest.lerp(m.down, clampf((m.climb - 0.6) / 0.4, 0.0, 1.0))
	if m.rung > 0.0 and m.climb >= 1.0:
		m.climb = -1.0
		m.stair = -1
		m.via = null
		m.bound = Vector2.INF
		m.think = 0.0
	elif _walk_high() > 0.0 and fence[_piece(m.s)].up() and (m.rung > 0.0 and before < 0.5 and m.climb >= 0.5 and not inside(m.foot) or m.rung < 0.0 and m.climb <= 0.6):
		m.climb = -1.0
		m.stair = -1
		m.via = null
		m.target = null
		m.think = 0.0
		m.up_since = time
		_put_on_wall(m, m.s, m.lane)
	elif m.rung < 0.0 and m.climb <= 0.6:
		m.rung = 1.0   # it fell under his feet: down again

# --- Up on the wall ---------------------------------------------------------------------------------
# The town wall of the higher looks is broad: men walk on it, stand on it and fight for it. A place up
# there is s, the number of the stretch and how far along it, and the lane across the walk.

## [how high the walk lies, half its width, how far its middle lies outside the ring] of this wall;
## the first in units of the field, the others in units of the town.
func _walk_rule() -> Array:
	return _walk_of

## The broad walls keep those before them so much farther off than the ditch and the low wall.
func _thick() -> float:
	return float(_walk_of[1]) * 0.4

func _walk_high() -> float:
	return float(_walk_of[0])

func _measure_wall() -> void:
	if town.is_empty():
		return
	var steps := PackedVector2Array()
	for h in fence:
		var d: Vector2 = h.ends[1] - h.ends[0]
		var out := Vector2(d.y / FLAT, -d.x * FLAT) / Vector2(d.x, d.y / FLAT).length()
		steps.append(out if out.dot(h.inward) < 0.0 else -out)
	# The chain across the harbour has no walk: the wall ends square at the water.
	steps[-1] = steps[-2]
	for i in steps.size():
		_outs.append((steps[i] + (steps[i - 1] if i > 0 else steps[0])) / 2.0 * float(rules()["town"]["scale"]))

func _piece(s: float) -> int:
	return posmod(floori(s), ring.size())

func _on_wall(s: float, lane: float) -> Vector2:
	var i := _piece(s)
	var j := (i + 1) % ring.size()
	var f := s - floorf(s)
	return ring[i].lerp(ring[j], f) + _outs[i].lerp(_outs[j], f) * (float(_walk_rule()[2]) + lane)

## They do not walk up there one behind the other.
func _lane(m: Man) -> float:
	return (m.n * 2 % 5 - 2) * 0.32 * float(_walk_rule()[1])

func _put_on_wall(m: Man, s: float, lane: float) -> void:
	m.s = fposmod(s, ring.size())
	m.lane = lane
	m.pos = _on_wall(m.s, lane)
	if not m.top:
		m.top = true
		_weather(m)

## The place on the walk that this spot of the picture shows, -1 when it shows something else.
func wall_at(at: Vector2) -> float:
	if _walk_high() <= 0.0:
		return -1.0
	var ground := at + Vector2(0, _walk_high())
	var best := -1.0
	var least := (float(_walk_rule()[1]) + 6.0) * float(rules()["town"]["scale"])
	for i in ring.size():
		var a := _on_wall(i, 0.0)
		var b := _on_wall(i + 1.0, 0.0)
		var p := Geometry2D.get_closest_point_to_segment(ground, a, b)
		var d := Vector2(p.x - ground.x, (p.y - ground.y) / FLAT).length()
		if d < least and fence[i].up() and not fence[i].kind in ["surkapi", "zincir"]:
			least = d
			best = i + a.distance_to(p) / maxf(1.0, a.distance_to(b))
	return best

## The way along the wall from s to s, the shorter one that no breach cuts; INF when there is none.
func _wall_way(a: float, b: float) -> float:
	var n := float(ring.size())
	var d := fposmod(b - a + n / 2.0, n) - n / 2.0
	for way: float in [d, d - signf(d) * n]:
		if absf(way) > 26.0:
			continue
		var whole := true
		for i in range(floori(minf(a, a + way)), floori(maxf(a, a + way)) + 1):
			whole = whole and fence[posmod(i, ring.size())].up() and not fence[posmod(i, ring.size())].sea()
		if whole:
			return way
	return INF

## Where along the wall he is who stands there, climbs it or keeps a tower.
func _along(m: Man) -> float:
	return m.seat.n + 0.5 if m.seat else m.s

## He can be struck by one who stands on the wall.
func _aloft(m: Man) -> bool:
	return m.top or m.seat != null and m.seat in fence or m.climb > 0.25 and m.climb < 0.75

func _run_along(m: Man, to: float) -> bool:
	var way := _wall_way(m.s, to)
	if way == INF:
		return false
	var i := _piece(m.s)
	var go := m.speed * STEP * _haste(m) / maxf(1.0, far(ring[i], ring[(i + 1) % ring.size()]))
	_put_on_wall(m, m.s + clampf(way, -go, go), m.lane)
	m.moving = absf(way) > 0.02
	if absf(m.pos.x - m.from.x) > 0.6:
		m.face = signf(m.pos.x - m.from.x)
	return true

func _live_top(m: Man) -> void:
	if m.think <= 0.0 or m.target != null and not _stands(m.target):
		_look_along(m)
		m.think = 0.4 + _dice.randf() * 0.3
	if m.climb >= 0.0:
		return
	var goal: Object = m.target
	if goal is Man:
		var near := far(m.pos, goal.pos) <= m.reach + (0.0 if m.reach > 60.0 else 6.0)
		if near and (m.reach > 60.0 or _aloft(goal)):
			if absf(goal.pos.x - m.pos.x) > 3.0:
				m.face = signf(goal.pos.x - m.pos.x)
			if m.cool <= 0.0:
				_strike(m, goal)
		elif m.reach < 60.0 and not _run_along(m, _along(goal)):
			m.target = null
	elif goal is House:
		if absf(_wall_way(m.s, goal.n + 0.5)) > 0.25:
			if not _run_along(m, goal.n + 0.5):
				m.target = null
		else:
			_grip(m, goal)
	elif m.stair >= 0:
		_to_stairs(m)
	elif m.post_s >= 0.0 and absf(m.s - m.post_s) > 0.05:
		if not _run_along(m, m.post_s):
			m.post_s = m.s

## Whom, or what, he goes for up there; when nothing is left to do he comes down into the town.
func _look_along(m: Man) -> void:
	m.target = null
	m.stair = -1
	var foe: Man = null
	if m.reach < 60.0:
		var least := WALL_RUN if m.side == 1 else 8.0
		for f in men:
			if f.side != m.side and f.out < 0.0 and _aloft(f) and absf(fposmod(_along(f) - m.s + ring.size() / 2.0, ring.size()) - ring.size() / 2.0) < least:
				var way := absf(_wall_way(m.s, _along(f)))
				if way < least:
					least = way
					foe = f
	else:
		foe = _nearest_man(m.pos, 1 - m.side, m.reach)
	if foe:
		m.target = foe
		return
	if m.side == 0:
		if not _under_flag(m) and time - m.up_since < rule("wall_stay"):
			var least := 7.0
			for h in fence:
				if h.up() and (h.rule.has("shot") and not h.taken or h.kind == "surkapi" and not h.opened):
					var way := absf(_wall_way(m.s, h.n + 0.5))
					var hands := 0
					for f in men:
						hands += int(f.target == h and f.top and f.out < 0.0)
					if way < least and hands < 3:
						least = way
						m.target = h
		if m.target == null:
			_go_down(m)
		return
	# The defender: a tower to win back, a ladder to wait at, or the enemy already in the streets.
	var near := WALL_RUN
	var ladder: House = null
	for h in fence:
		if h.up() and (h.taken or h.ladder > 0.3):
			var way := absf(_wall_way(m.s, h.n + 0.5))
			if way < near:
				near = way
				if h.taken:
					m.target = h
				else:
					ladder = h
	if m.target != null or m.reach > 60.0:
		return
	if ladder and near > 0.8:
		m.target = ladder
		return
	var in_ := _intruder(m.pos)
	if ladder == null and in_ and not in_.top and far(in_.pos, m.pos) < 330.0:
		_go_down(m)

## Hands on a tower or on the bars of a gate.
func _grip(m: Man, h: House) -> void:
	if h.ladder > 0.0 and not h.taken and m.side == 1:
		return   # he only waits here for those on the ladder
	h.grip += STEP
	if h.grip < rule("grip_seconds"):
		return
	h.grip = 0.0
	m.target = null
	m.think = 0.0
	if h.kind == "surkapi":
		h.opened = true
		yol.breach(h.n)
		events.append({"k": "kapi", "at": h.pos, "h": h})
		for f in men:
			if f.side == 0:
				f.think = minf(f.think, 0.15)
		return
	h.taken = m.side == 0
	events.append({"k": "burc" if h.taken else "burc_geri", "at": h.pos, "h": h})

## Down into the town by the nearest stairs; where a breach cuts him off from them, over the rubble.
func _go_down(m: Man) -> void:
	m.target = null
	m.stair = _stairs_near(m.s)
	if m.stair >= 0:
		return
	var h := fence[_piece(m.s)]
	m.top = false
	_weather(m)
	m.climb = 0.6
	m.rung = 1.0
	m.down = yol.way_out(_on_wall(m.s, 0.0) + h.inward * 24.0, h.inward)
	m.post = m.down

# The stone stairs inside the broad walls run down along the wall, one after every second tower.

func _stairs() -> Dictionary:
	return rules()["town"]["stairs"]

## Head (0) or foot (1) of these stairs, as a place along the ring.
func _stair_end(i: int, end: int) -> float:
	return float(_stairs()["at"][i][0 if end == 0 else int(town["look"]) - 1])

## The stairs one can come to along the wall from here, the nearest first; -1 when there are none.
func _stairs_near(s: float) -> int:
	if _walk_high() <= 0.0:
		return -1
	var best := -1
	var least := WALL_RUN
	for i in _stairs()["at"].size():
		if fence[_piece(_stair_end(i, 1))].up():
			var way := absf(_wall_way(s, _stair_end(i, 0)))
			if way < least:
				least = way
				best = i
	return best

## Only one at a time sets foot on them.
func _stairs_free(i: int) -> bool:
	if _stair_at.is_empty():
		_stair_at.resize(_stairs()["at"].size())
		_stair_at.fill(-9.0)
	if time - _stair_at[i] < float(_stairs()["gap"]):
		return false
	_stair_at[i] = time
	return true

func _to_stairs(m: Man) -> void:
	var head := _stair_end(m.stair, 0)
	var way := absf(_wall_way(m.s, head))
	if way > 0.16:
		if not _run_along(m, head):
			m.stair = -1
			m.think = 0.0
		return
	if not _stairs_free(m.stair):
		return
	m.top = false
	_weather(m)
	m.climb = 0.6
	m.rung = 1.0
	m.down = _stair_foot(m.stair)
	m.post = m.down

func _stair_foot(i: int) -> Vector2:
	var s := _stair_end(i, 1)
	var inward: Vector2 = fence[_piece(s)].inward
	return yol.way_out(_on_wall(s, -float(_stairs()["lane"][int(town["look"])])) + inward * 5.0, inward)

## From the walk over the landing, down the steps along the wall, and off into the street; two go abreast.
func _on_stairs(m: Man, crest: Vector2) -> Vector2:
	var t := clampf((m.climb - 0.6) / 0.4, 0.0, 1.0)
	var lane := -float(_stairs()["lane"][int(town["look"])]) + (3.5 if m.n % 2 else -3.5)
	var head := _stair_end(m.stair, 0)
	if t < 0.2:
		return crest.lerp(_on_wall(head, lane), t / 0.2)
	var foot := _stair_end(m.stair, 1)
	if t < 0.88:
		return _on_wall(lerpf(head, foot, (t - 0.2) / 0.68), lane)
	return _on_wall(foot, lane).lerp(m.down, (t - 0.88) / 0.12)

## From the street up the stairs to the one who stands on the wall.
func _go_up_to(m: Man, goal: Man) -> void:
	var h := fence[_piece(goal.s)]
	if not h.up() or not inside(m.pos):
		m.target = null
		return
	var i := _stairs_near(goal.s)
	var foot := _stair_foot(i) if i >= 0 else yol.way_out(_on_wall(goal.s, 0.0) + h.inward * 24.0, h.inward)
	if far(m.pos, foot) > 16.0:
		_walk(m, foot)
		return
	if i >= 0 and not _stairs_free(i):
		return
	m.stair = i
	m.s = _stair_end(i, 0) if i >= 0 else goal.s
	m.down = m.pos
	m.climb = 1.0
	m.rung = -1.0
	m.lane = _lane(m)

## How far over the ground he stands: on the wall, on a tower, on the ladder.
func rise(m: Man) -> float:
	if town.is_empty() or m.seat or m.out >= 0.0 and not m.top:
		return 0.0
	var high := _walk_high() if _walk_high() > 0.0 else _high
	if m.top:
		return high + _step_up(m.s) if fence[_piece(m.s)].up() else 0.0
	if m.climb < 0.0:
		return 0.0
	if m.stair >= 0:
		var flat := float(_stairs()["flat"][int(town["look"])])
		return high * (1.0 - clampf((((m.climb - 0.6) / 0.4 - 0.2) / 0.68 - flat) / (1.0 - flat), 0.0, 1.0))
	return high * (m.climb / 0.5 if m.climb < 0.5 else (1.0 if m.climb < 0.6 else 1.0 - (m.climb - 0.6) / 0.4))

## The platform of a tower lies higher than the walk beside it.
func _step_up(s: float) -> float:
	var h := fence[_piece(s)]
	if not h.rule.has("shot") or not h.up():
		return 0.0
	return (_high - _walk_high()) * smoothstep(0.5, 0.36, absf(s - floorf(s) - 0.5))

# --- The camp before the battle ----------------------------------------------------------------------

## The way from here to the middle of the place, as a step on the picture.
func _towards(at: Vector2) -> Vector2:
	var middle := from_town(Vector2(0, -170)) if not town.is_empty() else Vector2(rules()["centre"][0], rules()["centre"][1])
	var way := Vector2(middle.x - at.x, (middle.y - at.y) / FLAT).normalized()
	return Vector2(way.x, way.y * FLAT)

## How far this place is from the wall or the palisade.
func _from_ring(at: Vector2) -> float:
	var least := INF
	for i in ring.size():
		least = minf(least, far(at, Geometry2D.get_closest_point_to_segment(at, ring[i], ring[(i + 1) % ring.size()])))
	return least

## One unit of the drawings of the camp on this field.
func camp_scale() -> float:
	return float(rules()["camp"]["scale"][0 if town.is_empty() else 1])

## The tents where they find room round this place; {} when the great one finds none.
func _camp_plan(at: Vector2) -> Dictionary:
	var c: Dictionary = rules()["camp"]
	var k := camp_scale()
	var way := _towards(at)
	var ground := Vector2(way.x, way.y / FLAT)
	var side := ground.orthogonal()
	var put := func(f: float, q: float) -> Vector2:
		var p: Vector2 = (ground * f + side * q) * k
		return (at + Vector2(p.x, p.y * FLAT)).round()
	var parts: Array = []
	for p in c["parts"]:
		var room := float(p[3]) * k
		for shift: float in ([0.0, 34.0, -34.0, 68.0, -68.0, 102.0, -102.0] if p[0] == "ota" else [0.0]):
			for pull: float in ([0.0, 14.0, 28.0, 42.0] if p[0] == "ota" else [0.0, 22.0]):
				var spot: Vector2 = put.call(float(p[1]) + pull, float(p[2]) + shift)
				if spot.x < room + 4.0 or spot.x > field.x - room - 4.0 or spot.y < room * 1.1 or spot.y > field.y - room * 0.6 or not can_land(spot):
					continue
				if _from_ring(spot) < room + 26.0 or not town.is_empty() and spot.y + room * 0.6 > coast(spot.x):
					continue
				if parts.any(func(q): return far(q["at"], spot) < (float(q["r"]) + room) * 0.92):
					continue
				parts.append({"k": p[0], "at": spot, "r": room})
				break
			if not parts.is_empty() and parts[-1]["k"] == p[0] and (p[0] == "ota" or shift == 0.0):
				break
		if parts.is_empty():
			return {}   # no place for the pavilion
	return {"at": at, "way": way, "parts": parts}

func can_pitch(at: Vector2) -> bool:
	return not defend and not begun and camp.is_empty() and men.all(func(m): return m.side != mine) and can_land(at) \
		and _from_ring(at) >= float(rules()["camp"]["gap"][0 if town.is_empty() else 1]) and not _camp_plan(at.round()).is_empty()

## The army pitches its tents here. Until start() nothing moves: men are set down and lines dug at leisure.
func pitch(at: Vector2) -> bool:
	at = at.round()
	if over or not can_pitch(at):
		return false
	orders.append([ticks, "!ordugah", int(at.x), int(at.y)])
	camp = _camp_plan(at)
	for p in camp["parts"]:
		var here: Vector2 = p["at"]
		if p["k"] == "mehter":
			continue   # they make way for whoever goes by
		var r := float(p["r"]) * 0.8
		yol.build(here, r + 6.0, func(q: Vector2) -> float: return far(q, here) - r)
	events.append({"k": "ordugah", "at": at})
	return true

## A good place for the camp when the player does not care: towards the open country.
func best_pitch() -> Vector2:
	var middle := from_town(Vector2(0, -170)) if not town.is_empty() else Vector2(rules()["centre"][0], rules()["centre"][1])
	for room: float in [1.25, 1.12, 1.0]:
		# Rather nearer to the wall than without its tents.
		var tents := 9 if room > 1.0 else 1
		for turn: float in [PI, 0.0, PI * 0.9, PI * 1.1, 0.3, -0.3, PI * 0.5] if not town.is_empty() else [PI * 0.5, PI * 0.35, PI * 0.65, 0.0, PI]:
			var way := Vector2.from_angle(turn)
			for i in 160:
				var at := middle + way * (80.0 + i * 8.0)
				if can_land(at) and _from_ring(at) >= room * float(rules()["camp"]["gap"][0 if town.is_empty() else 1]) and can_pitch(at) and _camp_plan(at.round())["parts"].size() >= tents:
					return at.round()
	return Vector2.INF

func can_dig(kind: String, at: Vector2) -> bool:
	return not begun and not camp.is_empty() and int(tools.get(kind, 0)) > 0 and can_drop(at) \
		and camp["parts"].all(func(p): return far(p["at"], at) > (float(p["r"]) + 26.0 * camp_scale())) \
		and works.all(func(w): return far(w["at"], at) > float(rules()["camp"]["apart"]) * camp_scale())

## A breastwork or a battery, its face to the nearest wall.
func dig(kind: String, at: Vector2) -> bool:
	at = at.round()
	if over or not can_dig(kind, at):
		return false
	orders.append([ticks, "!" + kind, int(at.x), int(at.y)])
	tools[kind] = int(tools[kind]) - 1
	var least := INF
	var to := at
	for i in ring.size():
		var p := Geometry2D.get_closest_point_to_segment(at, ring[i], ring[(i + 1) % ring.size()])
		if far(at, p) < least:
			least = far(at, p)
			to = p
	works.append({"k": kind, "at": at, "way": posmod(roundi(atan2((to.y - at.y) / FLAT, to.x - at.x) / (PI / 4.0)), 8)})
	for m in men:
		_weather(m)
	events.append({"k": kind, "at": at})
	return true

func _dug_in(m: Man, kind: String) -> bool:
	if m.side != mine or works.is_empty():
		return false
	for w in works:
		if w["k"] == kind and far(m.pos, w["at"]) < float(rules()["camp"]["cover_radius"]) * camp_scale():
			return true
	return false

## The orders of battle the player can choose from; the first is the plain one.
const SHAPES := ["saf", "kama", "hilal", "kollar"]
const FOOT := ["yeniceri", "azap", "lagimci", "humbaraci", "tufekci", "kemankes", "asci", "cerrah"]

## The place of the k-th man of the foot (or the k-th gun) in this order: how far to the side and how far
## back, in paces. The first men stand foremost.
static func place(shape: String, k: int, gun := false) -> Vector2:
	var flank := func(n: int) -> int: return ((n + 1) / 2) * (1 if n % 2 else -1)
	match shape:
		"kama":
			# One, three, five ... : the point goes for a single stretch of the wall. The guns keep both sides of it.
			if gun:
				return Vector2(float(flank.call(k % 4 + 1)) * 4.6 + 3.4 * (1.0 if k % 2 == 0 else -1.0), 3.0 + k / 4 * 3.4)
			var row := mini(floori(sqrt(float(k))), 5)
			var at := k - row * row
			if row == 5:
				row += at / 11
				at = at % 11
			return Vector2(flank.call(at) * 1.6, row * 1.05)
		"hilal":
			# Both horns forward, the guns and the bows in the hollow behind the middle.
			if gun:
				return Vector2(flank.call(k % 4) * 3.0, 7.4 + k / 4 * 3.4)
			var x := float(flank.call(k % 15))
			return Vector2(x * 1.75 + (0.8 if k / 15 % 2 else 0.0), 5.0 - x * x * 0.1 + k / 15 * 1.1)
		"kollar":
			# Three columns, far enough from each other for a stretch of the wall each.
			var column := float(flank.call(k % 3)) * 11.0
			k /= 3
			if gun:
				return Vector2(column, 7.0 + k * 3.4)
			return Vector2(column + flank.call(k % 4) * 1.6 - 0.8, k / 4 * 1.05)
	if gun:
		return Vector2(flank.call(k % 4) * 3.0 + (1.5 if k / 4 % 2 else 0.0), k / 4 * 3.4)
	return Vector2(flank.call(k % 9) * 1.75 + (0.87 if k / 9 % 2 else 0.0), k / 9)

## The whole army in battle order before the camp: shields in front, bows behind them, guns in their
## batteries or where the order has them. The riders stay in the saddle until there is a way in. Returns
## the figures set.
func line_up(shape := "saf") -> int:
	if defend:
		return _muster()
	if camp.is_empty() or begun or over:
		return 0
	var way: Vector2 = camp["way"]
	var side := Vector2(way.x, way.y / FLAT).orthogonal()
	side = Vector2(side.x, side.y * FLAT)
	var front: Vector2 = camp["at"]
	for i in 200:
		if not can_land(front + way * 5.0) or _from_ring(front) < float(rules()["camp"]["line_gap"]):
			break
		front += way * 5.0
	var step := _apart * 1.1
	var set_ := 0
	var deep := 0.0
	for gun in [false, true]:
		var k := 0
		# The plain line has its guns behind the last rank.
		var back := deep + 1.7 if gun and shape == "saf" else 0.0
		for id in FOOT if not gun else GUNS:
			var nests := works.filter(func(w): return gun and w["k"] == "tabya")
			var tries := 0
			while int(hand.get(id, 0)) > 0 and tries < 90:
				var at: Vector2
				if not nests.is_empty():
					at = nests.pop_front()["at"]
				else:
					var p := place(shape, k, gun)
					at = (front + side * p.x * step - way * (p.y + back) * step).round()
					k += 1
				tries += 1
				if can_drop(at) and men.all(func(m): return m.side != mine or far(m.pos, at) > step * 0.7) and drop(id, at):
					set_ += 1
					if not gun:
						deep = maxf(deep, place(shape, k - 1).y)
	return set_

## Everyone back into the camp: the army is to stand otherwise.
func take_back() -> bool:
	if defend or camp.is_empty() or begun or over:
		return false
	settle()
	if men.all(func(m): return m.side != mine):
		return false
	orders.append([ticks, "!topla", 0, 0])
	for m in men:
		if m.side == mine:
			hand[m.unit] = int(hand[m.unit]) + 1
	men = men.filter(func(m): return m.side != mine)
	return true

func _under_flag(m: Man) -> bool:
	return not flag.is_empty() and time < float(flag["until"]) and m.side == mine and m.seat == null and m.damage > 0.0 and not m.unit in GUNS

func _walk(m: Man, to: Vector2, goal: Object = null) -> void:
	to = _next_step(m, to, goal)
	var way := to - m.pos
	var d := Vector2(way.x, way.y * DEEP).length()
	if d < 1.0:
		return
	var go := m.speed * STEP * _haste(m) * (_in_moat("speed") if wades(m.pos) else 1.0)
	var on := m.pos + way * minf(1.0, go / d)
	if not yol.open(on) and yol.open(m.pos):
		# Along the house front instead of into it.
		if yol.open(Vector2(on.x, m.pos.y)) and absf(way.x) > 0.5:
			on.y = m.pos.y
		elif yol.open(Vector2(m.pos.x, on.y)) and absf(way.y) > 0.5:
			on.x = m.pos.x
		else:
			m.bound = Vector2.INF
			return
	m.pos = on
	m.moving = true
	if absf(way.x) > 4.0:
		m.face = signf(way.x)

## The horn drives him, and the band behind him.
func _haste(m: Man) -> float:
	if m.side != mine:
		return 1.0
	return (float(rules()["commands"]["boru"]["speed"]) if time < horn else 1.0) * (float(rules()["camp"]["band_speed"]) if not camp.is_empty() else 1.0)

## The next point on the way to `to`, round everything that stands between.
func _next_step(m: Man, to: Vector2, goal: Object) -> Vector2:
	var there := to
	if goal is House and not goal.rule.has("fence"):
		# Not all to the same corner of it.
		there = yol.way_out(to, (m.pos - to).rotated((m.n % 7 - 3) * 0.16))
	elif goal is House:
		var off: Vector2 = goal.inward * (1.0 if inside(m.pos) else -1.0)
		there = yol.way_out(to + off * _thick(), off)
	elif goal is Man and goal.climb >= 0.0:
		# He will be met where he comes down, or waited for at the wall.
		there = goal.down if inside(goal.down) == inside(m.pos) else m.pos
	elif goal is Man and goal.top:
		var out := _outs[_piece(goal.s)] * (-1.0 if inside(m.pos) else 1.0)
		there = yol.way_out(goal.pos + out * 40.0, out)
	elif not yol.open(to):
		there = yol.nearest(to)
	if m.bound == Vector2.INF or far(there, m.bound) > (60.0 if goal is House else 16.0):
		if _sought >= MOST_WAYS:
			if m.bound == Vector2.INF:
				return m.pos
		else:
			_sought += 1
			m.way = yol.find(m.pos, there)
			m.leg = 0
			m.bound = there
	while m.leg < m.way.size():
		var left := far(m.pos, m.way[m.leg])
		# A corner is cut only where nothing stands in it.
		if left < 1.5 or left < 9.0 and (m.leg == m.way.size() - 1 or yol.clear(m.pos, m.way[m.leg + 1])):
			m.leg += 1
		else:
			break
	if m.leg < m.way.size():
		return m.way[m.leg]
	return there

## Men of one side do not stand in each other.
func _make_room() -> void:
	var n := men.size()
	for i in n:
		var a := men[i]
		if a.out >= 0.0 or a.seat or a.climb >= 0.0:
			continue
		for j in range(i + 1, n):
			var b := men[j]
			if b.out >= 0.0 or b.seat or b.climb >= 0.0 or a.top != b.top:
				continue
			var dx := b.pos.x - a.pos.x
			if dx > _apart or dx < -_apart:
				continue
			var dy := (b.pos.y - a.pos.y) * DEEP
			var d := dx * dx + dy * dy
			if d >= _apart * _apart:
				continue
			d = sqrt(d)
			if a.top:
				var by := 0.03 if fposmod(b.s - a.s + ring.size() / 2.0, ring.size()) >= ring.size() / 2.0 else -0.03
				for pair in [[a, -by], [b, by]]:
					if fence[_piece(pair[0].s + pair[1])].up() and not fence[_piece(pair[0].s + pair[1])].sea():
						_put_on_wall(pair[0], pair[0].s + pair[1], pair[0].lane)
				continue
			var push := Vector2(dx, dy / DEEP) * (0.12 * (_apart - d) / maxf(d, 1.0)) if d > 0.5 else Vector2(1.4 if (i + j) % 2 else -1.4, 0.8)
			if not a.moving and b.moving or a.reach > 100.0 and b.reach < 100.0:
				if yol.open(b.pos + push * 1.6):
					b.pos += push * 1.6
			else:
				if yol.open(a.pos - push):
					a.pos -= push
				if yol.open(b.pos + push):
					b.pos += push

# --- Choosing whom to strike ----------------------------------------------------------------

func _intruder(from: Vector2) -> Man:
	var best: Man = null
	var least := INF
	for f in men:
		if f.side == 0 and f.out < 0.0 and f.climb < 0.0 and far(from, f.pos) < least and not f.top and inside(f.pos):
			least = far(from, f.pos)
			best = f
	return best

func _look_round(m: Man) -> void:
	m.via = null
	if m.side == 1:
		# In his own town he knows every street and comes from farther.
		m.target = _nearest_man(m.pos, 0, 215.0 if m.seat else (440.0 if defend else 250.0), m.reach > 60.0 or m.unit in WALL_MEN)
		if m.target and not m.seat and far(m.target.pos, m.post) > (600.0 if defend else 380.0):
			m.target = null
		if defend and m.target == null and not m.seat and not _under_flag(m):
			# Nobody near him, but the enemy is in the streets: he runs to where they are.
			m.target = _intruder(m.pos)
	else:
		var before: Object = m.target
		m.target = _choose(m)
		# The way there may lead past something nearer: he stays with what he set out for.
		if not _under_flag(m) and before is House and m.target is House and before != m.target and before.up() and not before.rule.has("fence") and not m.target.rule.has("fence") and _gap(before, m.pos) < _gap(m.target, m.pos) + 70.0:
			m.target = before
	if m.target == null or m.seat:
		return
	if _gap(m.target, m.pos) <= m.reach or m.target is Man and m.target.top:
		return
	# Somebody on the other side of the palisade: through a breach, or the wood must go.
	var in_: bool = inside(m.pos)
	if (m.target is House and m.target in fence) or in_ == inside(m.target.pos):
		return
	var best: House = null
	var least := far(m.pos, m.target.pos) + (260.0 if m.side == 0 else 1e9)
	# Most of the storming party keep to the ladders though the wall may be open elsewhere.
	var ladders: bool = m.side == 0 and not in_ and m.rule.has("climb") and _walk_high() > 0.0 and m.n % 5 < 3
	for h in fence:
		if not h.shut() and ladders and far(h.pos, m.pos) > 70.0:
			continue
		if not h.shut() or h.ladder >= 1.0 and _climbs(m, h):
			var d := far(m.pos, h.pos) + far(h.pos, m.target.pos) + (90.0 if h.shut() else 0.0)
			if d < least:
				least = d
				best = h
	if best == null and m.side == 0:
		best = _in_the_way(m.pos, m.target.pos, m.rule.has("climb"))
	if best == null and m.side == 1:
		# No way out yet: he waits behind the wood for those who come close.
		var near := _nearest_man(m.pos, 0, 60.0, m.reach > 60.0)
		m.target = near if near and _gap(near, m.pos) <= m.reach else null
		return
	m.via = best

func _in_the_way(a: Vector2, b: Vector2, climbs := false) -> House:
	var best: House = null
	var least := INF
	for h in fence:
		if not h.shut() or h.sea():
			continue
		var d := far(h.pos, Geometry2D.get_closest_point_to_segment(h.pos, a, b)) * 3.0 + far(a, h.pos) + (90.0 if h.rule.has("shot") else 0.0)
		if climbs and h.kind in LADDER_WALLS:
			d -= 60.0 + 120.0 * h.ladder
			d += 150.0 * (1.0 - h.hp / h.full)
		elif h.ladder > 0.0:
			d += 170.0   # nobody blows up his own ladders
		if d < least:
			least = d
			best = h
	return best

func _choose(m: Man) -> Object:
	if _under_flag(m):
		var foe := _nearest_man(m.pos, 1, maxf(60.0, m.reach), m.reach > 60.0)
		if foe and (foe.top or inside(foe.pos) == inside(m.pos)):
			return foe
		var goal: House = null
		var close := 230.0
		for i in range(fence.size() if inside(flag["at"]) == inside(m.pos) or m.reach < 100.0 else 0, houses.size()):
			var h := houses[i]
			if h.up() and h.kind != "ates" and not h.sea():
				var d := far(flag["at"], h.pos)
				if d < close:
					close = d
					goal = h
		return goal if goal else _nearest_man(flag["at"], 1, 200.0, m.reach > 60.0)
	var near := _nearest_man(m.pos, 1, 120.0 if m.reach < 60.0 else m.reach + 60.0, m.reach > 60.0)
	if near and m.reach < 60.0 and inside(near.pos) != inside(m.pos):
		near = null
	match String(m.rule["wants"]):
		"men":
			if near:
				return near
			var tower := _nearest_house(m.pos, ["kule"])
			return tower if tower else _first(_nearest_house(m.pos), m.pos)
		"guard":
			if town.is_empty():
				var g := _nearest_house(m.pos, ["kule", "topyeri"])
				return g if g else _nearest_house(m.pos)
			return _nearest_gun(m.pos)
		"wall":
			var to := _nearest_house(m.pos)
			if to == null:
				return near
			if not inside(m.pos):
				var open := fence.any(func(h): return not h.shut() and far(h.pos, m.pos) < 150.0)
				if not open:
					# Well beside the ladders of the others: the stones fall on whoever is under them.
					var way := _towards(m.post)
					var aside := Vector2(-way.y / FLAT, way.x * FLAT) * rule("mine_aside") if _walk_high() > 0.0 else Vector2.ZERO
					return _in_the_way(m.post + aside, to.pos + aside)
			return to
		"loot":
			if near and far(near.pos, m.pos) < 70.0:
				return near
			var a := _nearest_house(m.pos, ["ambar", "depo"])
			return a if a else _any(m, near)
		"chief":
			var o := _nearest_house(m.pos, ["otag", "divan"])
			return o if o else _any(m, near)
		"house":
			var h := _first(_nearest_house(m.pos), m.pos)
			return h if h else near
	return _any(m, near)

func _any(m: Man, near: Man) -> Object:
	if near:
		return near
	var h := _first(_nearest_house(m.pos), m.pos)
	return h if h else _nearest_man(m.pos, 1, 2000.0, m.reach > 60.0)

## high: those up on the wall count too.
func _nearest_man(at: Vector2, side: int, within: float, high := true) -> Man:
	var best: Man = null
	var least := within
	for m in men:
		if m.side != side or m.out >= 0.0 or m.top and not high:
			continue
		var d := far(at, m.pos)
		if d < least:
			least = d
			best = m
	return best

## For the gunners at a town: a tower that can reach them, then the Tophane, then any house.
func _nearest_gun(at: Vector2) -> House:
	var best: House = null
	var least := 330.0
	for h in fence:
		if h.up() and h.rule.has("shot") and not h.taken:
			var d := far(at, h.pos)
			if d < least:
				least = d
				best = h
	if best:
		return best
	best = _nearest_house(at, ["tophane", "karakol", "tabya"])
	return best if best and far(at, best.pos) < 420.0 else _nearest_house(at)

## The nearest thing worth breaking; powder and palisade are nobody's first choice.
func _nearest_house(at: Vector2, kinds := []) -> House:
	var best: House = null
	var least := INF
	for i in range(fence.size(), houses.size()):
		var h := houses[i]
		if not h.up() or float(h.rule["worth"]) <= 0.0 or (not kinds.is_empty() and not h.kind in kinds):
			continue
		var d := far(at, h.pos) - float(h.rule["radius"])
		if d < least:
			least = d
			best = h
	return best

# --- Blows -------------------------------------------------------------------------------------

func _might(m: Man) -> float:
	# A thinned company strikes weaker, but never below half.
	var k := 0.5 + 0.5 * m.hp / m.full
	if m.side == mine and time < horn:
		k *= float(rules()["commands"]["boru"]["power"])
	if m.side == mine or m.side == 0:
		for c in men:
			if c.side == m.side and c.out < 0.0 and c.rule.has("cheer") and far(c.pos, m.pos) < c.reach:
				k *= 1.0 + float(c.rule["cheer"])
				break
	if m.side == 1 and chief_down:
		k *= 0.65
	if m.side == mine and not camp.is_empty():
		k *= float(rules()["camp"]["band_power"])
	return m.damage * k

func _strike(m: Man, goal: Object) -> void:
	m.cool = float(m.rule["tempo"]) * m.tempo
	m.struck = time
	var might := _might(m)
	if m.rule.has("blast"):
		# The sapper lays his keg and steps back: it goes up a moment later.
		var u: Dictionary = Battle._gd().unit(m.unit)
		shots.append({"from": goal.pos, "to": goal.pos, "t": 0.0, "life": 1.3, "kind": "fici", "side": m.side,
			"damage": m.men * float(u["wall_damage"]) * float(m.rule["blast"]) * (_in_moat("mine") if goal.rule.has("fence") else 1.0) * (1.0 + (float(_up.get("_bonus", {}).get("wall_damage_pct", 0)) if m.side == mine else 0.0) / 100.0),
			"splash": float(m.rule["splash"]), "wall": 1.0, "house": float(m.rule["house"])})
		return
	if m.reach < 60.0:
		events.append({"k": "blow", "at": m.pos, "m": m})
		_hurt(goal, might * _factor(m.rule, goal), m)
		return
	var to: Vector2 = goal.pos
	if goal is House:
		to += Vector2(_dice.randf_range(-0.4, 0.4), _dice.randf_range(-0.5, 0.0)) * float(goal.rule["radius"])
	elif goal.seat:
		to = goal.post
	var ground := to
	if goal is Man:
		to.y -= rise(goal)
	var from := (m.post if m.seat else m.pos) - Vector2(0, rise(m))
	var kind: String = {"kemankes": "ok", "tufekci": "kursun", "humbaraci": "humbara", "mancinik": "tas"}.get(m.unit, "gulle")
	var d := far(m.pos, to)
	var pace: float = {"ok": 420.0, "kursun": 1500.0, "humbara": 230.0, "tas": 260.0}.get(kind, 760.0)
	shots.append({"from": from, "to": to, "ground": ground, "t": 0.0, "life": maxf(0.08, d / pace), "kind": kind, "side": m.side, "goal": goal, "m": m,
		"damage": might, "splash": float(m.rule.get("splash", 0.0)), "wall": float(m.rule.get("wall", 1.0)), "house": float(m.rule.get("house", 1.0))})
	events.append({"k": "fire", "at": from if m.top else m.pos, "to": to, "kind": kind, "m": m})

static func _factor(r: Dictionary, goal: Object) -> float:
	if goal is Man:
		return 1.0
	return float(r.get("wall", 1.0)) if goal.rule.has("fence") else float(r.get("house", 1.0))

func _gun_pit(h: House) -> void:
	h.cool -= STEP
	if h.cool > 0.0 or h.taken:
		return
	var goal: Man = null
	var least := h.range
	for m in men:
		if m.side == 0 and m.out < 0.0:
			var d := far(h.pos, m.pos)
			if d < least and d > float(h.rule["nearest"]):
				least = d
				goal = m
	if goal == null:
		h.cool = 0.2   # nobody near: no need to look every moment
		return
	h.cool = float(h.rule["tempo"]) * h.tempo
	h.struck = time
	h.aim = goal.pos
	if h.rule.has("arrow"):
		var top := h.pos - Vector2(0, float(h.rule["high"]) if h.rule.has("high") else float(rules()["town"]["high"][int(town["look"])]))
		shots.append({"from": top, "to": goal.pos, "t": 0.0, "life": maxf(0.1, least / 420.0), "kind": "ok", "side": 1, "goal": goal,
			"damage": float(h.rule["shot"]) * _swell() * (0.65 if chief_down else 1.0), "splash": 0.0, "wall": 0.0, "house": 0.0})
		events.append({"k": "fire", "at": top, "to": goal.pos, "kind": "ok"})
		return
	shots.append({"from": h.pos + Vector2(0, -16), "to": goal.pos, "t": 0.0, "life": maxf(0.15, least / 520.0), "kind": "gulle", "side": 1,
		"damage": float(h.rule["shot"]) * _swell() * (0.65 if chief_down else 1.0), "splash": float(h.rule["splash"]), "wall": 0.0, "house": 0.0, "h": h})
	events.append({"k": "fire", "at": h.pos + Vector2(0, -16), "to": goal.pos, "kind": "gulle", "h": h})

func _fly() -> void:
	var left: Array[Dictionary] = []
	for s in shots.duplicate():
		s["t"] += STEP
		if float(s["t"]) >= float(s["life"]):
			_land(s)
		else:
			left.append(s)
	# A keg set off by another shot may have added to the list meanwhile.
	for s in shots:
		if not s in left and float(s["t"]) < float(s["life"]):
			left.append(s)
	shots = left
	var c: Dictionary = rules()["commands"]["cerrah"]
	for s in spells:
		s["t"] += STEP
		for m in men:
			if m.side == mine and m.out < 0.0 and far(m.pos, s["at"]) < float(s["r"]):
				m.hp = minf(m.full, m.hp + m.full * float(c["heal_pct"]) / 100.0 * STEP)
	spells = spells.filter(func(s): return s["t"] < s["life"])

func _land(s: Dictionary) -> void:
	var r := float(s["splash"])
	var goal: Object = s.get("goal")
	if r <= 0.0:
		if _stands(goal):
			_hurt(goal, float(s["damage"]) * _factor(s, goal) * (_cover(goal) if goal is Man else 1.0), s.get("m"))
		events.append({"k": "stick", "at": s["to"], "kind": s["kind"]})
		return
	events.append({"k": "boom", "at": s["to"], "kind": s["kind"], "r": r, "side": s["side"]})
	_blast(s.get("ground", s["to"]), r, float(s["damage"]), int(s["side"]), float(s["wall"]), float(s["house"]), goal)

## Behind battlements, a breastwork or a battery not every shot tells.
func _cover(m: Man) -> float:
	if m.top and m.side == 1:
		return rule("wall_cover")
	return float(rules()["camp"]["cover"]) if _dug_in(m, "metris") or _dug_in(m, "tabya") else 1.0

## Whoever stands in the blast shares it; who was aimed at takes it whole.
func _blast(at: Vector2, r: float, damage: float, side: int, wall: float, house: float, goal: Object = null) -> void:
	for m in men:
		if m.side != side and m.out < 0.0 and (m.seat == null or m.seat == goal):
			var d := far(m.pos, at)
			if d < r or m == goal:
				_hurt(m, damage * _cover(m) * (1.0 if m == goal else 0.6 * (1.0 - 0.5 * d / r)), null)
	if side == 1:
		return
	for h in houses:
		if h.up() and h.kind != "ates":
			var d := maxf(0.0, far(h.pos, at) - float(h.rule["radius"]))
			if d < r or h == goal:
				_hurt(h, damage * (wall if h.rule.has("fence") else house) * (1.0 if h == goal or d <= 0.0 else 1.0 - 0.6 * d / r), null)

## What a building of a town really suffers: less while its guards stand, and never all at once,
## however great the host: plundering takes its time.
func _borne(h: House, damage: float) -> float:
	var plan: Dictionary = rules()["town"]
	if kept(h):
		damage *= float(plan["guarded"])
	var most := h.full * float(plan["rush"])
	h.had = maxf(0.0, h.had - most * (time - h.had_at))
	h.had_at = time
	damage = minf(damage, maxf(0.0, most * 1.5 - h.had))
	h.had += damage
	return damage

func _hurt(o: Object, damage: float, by: Man) -> void:
	if o.out >= 0.0 or o is House and o.kind == "ates":
		return
	if o is House and not town.is_empty() and float(o.rule["worth"]) > 0.0:
		damage = _borne(o, damage)
	if o is Man and o.side == mine and time < stand:
		damage *= float(rules()["commands"]["pasa"]["guard"])
	o.hp -= damage
	o.hurt = time
	if o is Man and by and o.side == 1 and o.target == null:
		o.think = 0.0
	if o.hp > 0.0:
		return
	o.hp = 0.0
	o.out = time
	if o is Man:
		events.append({"k": "fall", "at": o.pos, "m": o})
		return
	var h: House = o
	events.append({"k": "ruin", "at": h.pos, "h": h})
	if h.rule.has("fence"):
		yol.breach(h.n)
	if h.rule.has("blast"):
		# Powder does not ask whose man you are.
		var d := float(h.rule["blast"]) * _swell()
		events.append({"k": "boom", "at": h.pos, "kind": "barut", "r": float(h.rule["splash"]), "side": 0})
		_blast(h.pos, float(h.rule["splash"]), d, 0, 1.0, 1.0)
		_blast(h.pos, float(h.rule["splash"]), d * 0.3, 1, 0.0, 0.0)
	if h.rule.has("chief"):
		chief_down = true
		events.append({"k": "chief", "at": h.pos})
	for m in men:
		if m.seat == h and m.out < 0.0:
			m.hp = 0.0
			m.out = time
			m.pos = h.pos + Vector2(m.post.x - h.pos.x, 18)
			events.append({"k": "fall", "at": m.pos, "m": m})
		elif m.top and h in fence and _piece(m.s) == h.n and m.out < 0.0:
			# He comes down with the stones.
			m.top = false
			_weather(m)
			m.pos = h.pos + Vector2(0, 6)
			m.from = m.pos
			m.target = null
			m.bound = Vector2.INF
			m.hp -= m.full * (1.0 if m.side == 1 else 0.5)
			if m.hp <= 0.0:
				m.hp = 0.0
				m.out = time
				events.append({"k": "fall", "at": m.pos, "m": m})
		elif m.side == 0:
			m.think = minf(m.think, 0.15)
	var gone := 0.0
	for x in houses:
		if not x.up():
			gone += float(x.rule["worth"])
	broken = gone / _worth

func _tend(m: Man) -> void:
	var friend: Man = null
	var worst := 1.0 if m.rule.has("heal") else INF
	for f in men:
		if f.side != m.side or f.seat or f.out >= 0.0 or f == m or f.rule["wants"] in ["heal", "follow"]:
			continue
		if m.rule.has("heal"):
			var share := f.hp / f.full + far(f.pos, m.pos) / 2400.0
			if share < worst:
				worst = share
				friend = f
		else:
			var d := far(f.pos, m.pos) + (200.0 if f.reach > 100.0 else 0.0)
			if d < worst:
				worst = d
				friend = f
	if friend == null:
		return
	if far(friend.pos, m.pos) > m.reach * 0.55:
		_walk(m, friend.pos)
	elif m.rule.has("heal") and m.cool <= 0.0 and friend.hp < friend.full:
		m.cool = float(m.rule["tempo"])
		m.struck = time
		friend.hp = minf(friend.full, friend.hp + m.men * float(m.rule["heal"]))
		events.append({"k": "heal", "at": friend.pos, "m": m})

# --- The end -----------------------------------------------------------------------------------

## For him who holds the town: the less has fallen, the more.
func hilals() -> int:
	if defend:
		return rules()["hilal_in"].filter(func(p): return broken * 100.0 < float(p)).size()
	return rules()["hilal"].filter(func(p): return broken * 100.0 >= float(p) - 0.001).size()

func _check_end() -> void:
	if broken >= 0.9999 or time >= seconds - 0.001:
		_end()
		return
	if defend:
		if not _waves.is_empty():
			return
		var all := 0
		var left: Array[Man] = []
		for m in men:
			if m.side == 0:
				all += 1
				if m.out < 0.0:
					left.append(m)
		if left.is_empty() or not left.any(func(m): return m.damage > 0.0 or m.rule.has("blast")):
			if shots.is_empty():
				_end()
		elif left.size() <= all * rule("rout") and not left.any(func(m): return m.climb >= 0.0 or m.top or inside(m.pos)):
			# Few are left and none got in: they turn and run.
			routed = true
			_end()
		return
	for id in hand:
		if int(hand[id]) > 0:
			return
	for m in men:
		if m.side == 0 and m.out < 0.0 and (m.damage > 0.0 or m.rule.has("blast")):
			return
	if shots.is_empty():
		_end()

## In a defence: the last of them ran away.
var routed := false

func _end() -> void:
	over = true
	events.append({"k": "over"})

## Men point at each other; once nobody looks at the battle any more they must let go.
func let_go() -> void:
	for m in men:
		m.target = null
		m.via = null
		m.seat = null
	men.clear()
	houses.clear()
	fence.clear()
	shots.clear()
	events.clear()

## In the shape of a battle report: who came, who is left. A thinned company lost some of its
## men, the rest are only wounded; whoever was never set down goes home whole.
func result() -> Dictionary:
	var ends := [_army.duplicate(), _guard.duplicate()]
	for m in men:
		if m.folk:
			continue
		var lost := m.men if m.out >= 0.0 else floori(m.men * (1.0 - m.hp / m.full) * rule("wounded_share"))
		ends[m.side][m.unit] = int(ends[m.side][m.unit]) - lost
	var extra := {"town": town} if not town.is_empty() else {}
	for key in {"defend": defend, "night": night}:
		if get(key):
			extra[key] = true
	if air != "":
		extra["air"] = air
	return {
		"won": (hilals() > 0) != defend, "rounds": [], "fled": "", "width": 0,
		"attacker": Battle.ledger(_army, ends[0], _up if mine == 0 else {}), "defender": Battle.ledger(_guard, ends[1], _up if mine == 1 else {}),
		"wall_start": 0, "wall_end": 0,
		"akin": {"pct": floori(broken * 100.0 + 0.001), "hilal": hilals(), "seconds": roundi(time), "level": level, "rules": RULES}.merged(extra),
	}
