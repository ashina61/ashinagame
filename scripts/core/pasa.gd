extends RefCounted
## Paşalar: the commanders in the ruler's service. One leads an expedition or sits in a town;
## his battles and his town teach him, every level gives a point for one of ten skills. He is
## hired with akçe among three who offer themselves each week, never sold for tuğra, and never
## dies: a lost battle keeps him in bed for some hours. Numbers: data/pasalar.json.
##
## Where he is comes from the realm itself: "mission" names the expedition he is on, "post" the
## town he sits in and returns to.

const Battle := preload("res://scripts/core/battle.gd")
const WEEK_ZERO := 345600.0   # the first Monday after the epoch

var gs: Node
var rules: Dictionary = {}
## [{id, level, xp, points, skills, post, mission, hurt, since}]
var list: Array = []

func _init(state: Node) -> void:
	gs = state
	rules = GameData.pashas

func to_list() -> Array:
	return list.duplicate(true)

func read(raw: Variant) -> void:
	list = []
	if not raw is Array:
		return
	for x in raw:
		if not x is Dictionary or not rules["who"].has(String(x.get("id", ""))) or not of(String(x["id"])).is_empty() or list.size() >= rules["slots"].size():
			continue
		var level := clampi(int(x.get("level", 1)), 1, int(rules["max_level"]))
		var skills := {}
		var spent := 0
		if x.get("skills") is Dictionary:
			for id in x["skills"]:
				var rank := clampi(int(x["skills"][id]), 0, int(rules["max_rank"]))
				if rules["skills"].has(id) and rank > 0 and spent + rank <= level:
					skills[id] = rank
					spent += rank
		list.append({"id": String(x["id"]), "level": level, "xp": maxf(0.0, float(x.get("xp", 0.0))), "points": level - spent, "skills": skills,
			"post": String(x.get("post", "")), "mission": String(x.get("mission", "")), "hurt": float(x.get("hurt", 0.0)), "since": float(x.get("since", 0.0))})
	var seats := {}
	for p in list:
		if p["post"] != "" and (gs.city_index(p["post"]) < 0 or seats.has(p["post"])):
			p["post"] = ""
		seats[p["post"]] = true

# --- Who they are ------------------------------------------------------------------

func def(id: String) -> Dictionary:
	return rules["who"].get(id, {})

func of(id: String) -> Dictionary:
	for p in list:
		if p["id"] == id:
			return p
	return {}

static func face(id: String) -> Texture2D:
	return load("res://assets/ui/pasalar/%s.webp" % id)

## Places at court: one more with the Divanhane's 5th, 10th, 15th, 20th and 25th level.
func slots() -> int:
	var divan: int = gs.building_level("divan", 0)
	return rules["slots"].filter(func(need): return divan >= int(need)).size()

## The Divanhane level that opens the next place, or 0.
func next_slot() -> int:
	var n := slots()
	return int(rules["slots"][n]) if n < rules["slots"].size() else 0

func week() -> int:
	return floori((gs.now() - WEEK_ZERO) / (float(rules["refresh_days"]) * 86400.0))

func week_ends() -> float:
	return WEEK_ZERO + (week() + 1) * float(rules["refresh_days"]) * 86400.0

## Those who offer themselves this week: the same three until Monday.
func candidates() -> Array:
	var all: Array = rules["who"].keys()
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("%s:%d" % [gs.game_id, week()])
	for i in range(all.size() - 1, 0, -1):
		var j := dice.randi_range(0, i)
		var keep: String = all[i]
		all[i] = all[j]
		all[j] = keep
	return all.filter(func(id): return of(id).is_empty()).slice(0, int(rules["candidates"]))

func hire_cost() -> int:
	return int(rules["hire"][mini(list.size(), rules["hire"].size() - 1)])

func check_hire(id: String) -> String:
	if not id in candidates():
		return "Bu paşa artık hizmet aramıyor."
	if list.size() >= slots():
		return "Yeni bir paşa için Divanhane %d. seviye olmalı." % next_slot() if next_slot() > 0 else "Divanında boş yer yok."
	if gs.amount("akce") < hire_cost():
		return "Hizmet bedeli %s akçe." % gs.format_amount(hire_cost())
	return ""

func hire(id: String) -> String:
	gs.advance()
	var why := check_hire(id)
	if why != "":
		return why
	gs.resources["akce"] -= hire_cost()
	list.append({"id": id, "level": 1, "xp": 0.0, "points": 1, "skills": {}, "post": "", "mission": "", "hurt": 0.0, "since": gs.now()})
	_changed()
	return ""

## He leaves for good; what he learnt goes with him.
func dismiss(id: String) -> String:
	var p := of(id)
	if p.is_empty() or p["mission"] != "":
		return "Paşa seferde; dönmesini bekle."
	list.erase(p)
	_changed()
	return ""

func _changed() -> void:
	gs._dirty = true
	gs._memo.clear()
	gs.resources_changed.emit()

## Akçe per hour of all of them, paid by the capital.
func pay() -> float:
	var total := 0.0
	for p in list:
		total += float(rules["pay_hour"][0]) + float(rules["pay_hour"][1]) * int(p["level"])
	return total

# --- Where they are ----------------------------------------------------------------

func hurt(p: Dictionary, t := -1.0) -> bool:
	return float(p.get("hurt", 0.0)) > (gs.clock() if t < 0.0 else t)

## "": he can lead; else why not.
func check_lead(id: String) -> String:
	var p := of(id)
	if p.is_empty():
		return "Böyle bir paşan yok."
	if p["mission"] != "":
		return "Başka bir seferde."
	return "Yarası iyileşiyor." if hurt(p) else ""

## Puts him at the head of an expedition that has just left; the way gets shorter with him.
func lead(id: String, m: Dictionary) -> void:
	if id == "" or check_lead(id) != "":
		return
	of(id)["mission"] = m["id"]
	m["pasha"] = id
	m["arrive"] = float(m["depart"]) + float(m["load"]) + way(float(m["arrive"]) - float(m["depart"]) - float(m["load"]), id)
	m["back"] = 2.0 * float(m["arrive"]) - float(m["depart"]) - float(m["load"])
	gs._memo.clear()

func way(seconds: float, id: String) -> float:
	return maxf(30.0, roundf(seconds * maxf(0.5, 1.0 + effect(of(id), "travel_pct") / 100.0)))

func leader(m: Dictionary) -> Dictionary:
	return of(String(m.get("pasha", "")))

## Who sits in this town now; nobody while he is away or in bed.
func seated(index: int) -> Dictionary:
	if index < 0 or index >= gs.cities.size():
		return {}
	var id: String = gs.cities[index]["id"]
	for p in list:
		if p["post"] == id and p["mission"] == "" and not hurt(p):
			return p
	return {}

func check_post(id: String, city_id: String) -> String:
	if of(id).is_empty() or city_id != "" and gs.city_index(city_id) < 0:
		return "Böyle bir şehir yok."
	return ""

## Gives him a town ("" takes it back); another paşa who sat there makes room.
func post(id: String, city_id: String) -> String:
	gs.advance()
	var why := check_post(id, city_id)
	if why != "":
		return why
	for p in list:
		if p["post"] == city_id and city_id != "":
			p["post"] = ""
	of(id)["post"] = city_id
	of(id)["since"] = gs.now()
	_changed()
	return ""

## In the player's words: where he is.
func whereabouts(p: Dictionary) -> String:
	if p["mission"] != "":
		for m in gs.missions:
			if m["id"] == p["mission"]:
				return "%s seferinde" % gs.neighbor_at(m["island"], m["spot"]).get("city", "Uzak bir")
	if hurt(p):
		return "Yaralı, %s sonra ayakta" % gs.format_span(int(float(p["hurt"]) - gs.now()))
	var i: int = gs.city_index(p["post"]) if p["post"] != "" else -1
	return "%s şehrinde oturuyor" % gs.cities[i]["name"] if i >= 0 else "Boşta, emrini bekliyor"

# --- What they are worth --------------------------------------------------------------

## His own gift and his skills; `guard` counts what only helps behind his walls.
func effect(p: Dictionary, key: String, guard := false) -> float:
	if p.is_empty():
		return 0.0
	var total := float(def(p["id"])["effects"].get(key, 0.0))
	for id in p["skills"]:
		var s: Dictionary = rules["skills"][id]
		total += int(p["skills"][id]) * (float(s.get("effects", {}).get(key, 0.0)) + (float(s.get("guard", {}).get(key, 0.0)) if guard else 0.0))
	return total

## What the paşa of the current town adds to it (GameState.bonus).
func bonus(key: String) -> float:
	if list.is_empty() or not key in rules["city_keys"]:
		return 0.0
	return effect(seated(gs.current), key)

## Adds a paşa's gifts to what the battle engines take (GameState.battle_bonus).
func arm(up: Dictionary, p: Dictionary, guard := false) -> Dictionary:
	if p.is_empty() or hurt(p):
		return up
	var extra: Dictionary = up.get("_bonus", {})
	for key in rules["war_keys"]:
		var v := effect(p, key, guard)
		if v != 0.0:
			extra[key] = float(extra.get(key, 0.0)) + v
	extra["pasha"] = p["id"]
	up["_bonus"] = extra
	return up

# --- What they learn ------------------------------------------------------------------

func need(level: int) -> float:
	return roundf(float(rules["xp"]["first"]) * pow(level, float(rules["xp"]["power"])))

func learn(p: Dictionary, xp: float, t: float) -> void:
	var top := int(rules["max_level"])
	var before: int = p["level"]
	p["xp"] = float(p["xp"]) + xp
	while int(p["level"]) < top and float(p["xp"]) >= need(p["level"]):
		p["xp"] = float(p["xp"]) - need(p["level"])
		p["level"] = int(p["level"]) + 1
		p["points"] = int(p["points"]) + 1
	if int(p["level"]) >= top:
		p["xp"] = 0.0
	if int(p["level"]) > before:
		gs.add_news("serasker", "%s %d. seviyeye çıktı; yeni bir hüner öğretebilirsin." % [def(p["id"])["name"], p["level"]], t)

## A battle is over: he learns from the enemy that fell, and lies wounded after a defeat.
func fought(report: Dictionary, p: Dictionary) -> void:
	if p.is_empty() or hurt(p, float(report["time"])):
		return
	var defends: bool = report.get("kind") == "defense"
	var fallen := 0.0
	for side in ["land", "sea"]:
		var fight: Dictionary = report.get(side, {})
		if not fight.is_empty():
			fallen += gs._force(fight["attacker" if defends else "defender"].get("lost", {}))
	var xp := fallen * float(rules["xp"]["per_force"]) * (1.0 if report["won"] else float(rules["xp"]["lost_share"]))
	# One great day is worth a level and a half at most.
	xp = roundf(minf(xp, need(p["level"]) * float(rules["xp"]["most_per_battle"])))
	report["pasha"] = {"id": p["id"], "xp": int(xp), "level": int(p["level"])}
	learn(p, xp, float(report["time"]))
	if not report["won"] and fallen + gs._force(_ours(report, defends)) > 0.0:
		p["hurt"] = float(report["time"]) + (float(rules["wound_hours"][0]) + float(rules["wound_hours"][1]) * int(p["level"])) * 3600.0
		report["pasha"]["hurt"] = true
	gs._memo.clear()

func _ours(report: Dictionary, defends: bool) -> Dictionary:
	for side in ["land", "sea"]:
		if not report.get(side, {}).is_empty():
			return report[side]["defender" if defends else "attacker"].get("start", {})
	return {}

func check_teach(p: Dictionary, skill: String) -> String:
	if p.is_empty() or not rules["skills"].has(skill):
		return "Böyle bir hüner yok."
	if int(p["points"]) <= 0:
		return "Hüner puanı yok; paşa seviye atladıkça bir puan kazanır."
	return "Bu hünerde daha ilerisi yok." if int(p["skills"].get(skill, 0)) >= int(rules["max_rank"]) else ""

func teach(id: String, skill: String) -> String:
	gs.advance()
	var p := of(id)
	var why := check_teach(p, skill)
	if why != "":
		return why
	p["points"] = int(p["points"]) - 1
	p["skills"][skill] = int(p["skills"].get(skill, 0)) + 1
	_changed()
	return ""

func reset_cost(p: Dictionary) -> int:
	return int(rules["reset_akce"]) * int(p["level"])

## All points back into the player's hand, for akçe.
func forget(id: String) -> String:
	gs.advance()
	var p := of(id)
	if p.is_empty() or p["skills"].is_empty():
		return "Unutacağı bir hüner yok."
	if p["mission"] != "":
		return "Paşa seferde; dönmesini bekle."
	if gs.amount("akce") < reset_cost(p):
		return "%s akçe gerekiyor." % gs.format_amount(reset_cost(p))
	gs.resources["akce"] -= reset_cost(p)
	p["skills"] = {}
	p["points"] = int(p["level"])
	_changed()
	return ""

# --- Time --------------------------------------------------------------------------------

func tick(t: float) -> void:
	for p in list:
		if p["mission"] != "" and not gs.missions.any(func(m): return m["id"] == p["mission"]):
			p["mission"] = ""
			p["since"] = t
			gs._memo.clear()
		if p["post"] != "" and gs.city_index(p["post"]) < 0:
			p["post"] = ""
		var here: bool = p["post"] != "" and p["mission"] == "" and not hurt(p, t)
		if not here:
			p["since"] = t
		elif t - float(p["since"]) >= 3600.0:
			# The office teaches too, slowly.
			var hours := floorf((t - float(p["since"])) / 3600.0)
			p["since"] = float(p["since"]) + hours * 3600.0
			learn(p, hours * float(rules["xp"]["post_hour"]), t)

func next_event(t: float) -> float:
	var next := INF
	for p in list:
		if float(p["hurt"]) > t:
			next = minf(next, float(p["hurt"]))
	return next
