extends RefCounted
## Paşalar: the commanders in the ruler's service. One leads an expedition or sits in a town;
## his battles and his town teach him, every level gives a point for one of ten skills.
## Nobody buys him: the player seeks the heart of one of twelve, does what that one asks (deeds),
## and then welcomes him with a robe of honour (akçe, never tuğra). In service he is loyal or not:
## victories, a seat and gifts warm him, defeats and an empty treasury cool him; a sulking man leads
## nobody and at last leaves. He never dies: a lost battle keeps him in bed for some hours, a rout
## before a governor's town may leave him a prisoner there. Theirs may fall into our hands too.
## Numbers: data/pasalar.json.
##
## Where he is comes from the realm itself: "mission" names the expedition he is on, "post" the
## town he sits in and returns to.

const Battle := preload("res://scripts/core/battle.gd")

var gs: Node
var rules: Dictionary = {}
## [{id, level, xp, points, skills, post, mission, hurt, since, loyal, mood_at, gift_at, sulk, held}]
var list: Array = []
var seeking := ""           # whose heart the player tries to win now
var seen := {}              # id -> [how much of each deed is done]
var friends: Array = []     # those once set free by the player
var gone := {}              # id -> level of one who has left; he comes back no worse
var captive := {}           # {id, town, until, ransom}: a paşa of another in our hands
var near := 0               # towns taken since the last one was caught

func _init(state: Node) -> void:
	gs = state
	rules = GameData.pashas

func to_data() -> Dictionary:
	return {"list": list.duplicate(true), "seeking": seeking, "seen": seen.duplicate(true), "friends": friends.duplicate(), "gone": gone.duplicate(),
		"captive": captive.duplicate(), "near": near}

func read(raw: Variant) -> void:
	list = []
	seeking = ""
	seen = {}
	friends = []
	gone = {}
	captive = {}
	near = 0
	# Up to 0.72 the save held only the list.
	var old := raw is Array
	if raw is Dictionary:
		_read_rest(raw)
		raw = raw.get("list", [])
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
			"post": String(x.get("post", "")), "mission": String(x.get("mission", "")), "hurt": float(x.get("hurt", 0.0)), "since": float(x.get("since", 0.0)),
			"loyal": clampf(float(x.get("loyal", word("old"))), 0.0, 100.0), "mood_at": float(x.get("mood_at", 0.0 if old else x.get("since", 0.0))), "gift_at": float(x.get("gift_at", 0.0)), "sulk": float(x.get("sulk", 0.0)),
			"held": x["held"].duplicate() if x.get("held") is Dictionary and x["held"].has("until") else {}})
	if seeking != "":
		seen[seeking] = done(seeking)
		if not of(seeking).is_empty():
			seeking = ""
	if not captive.is_empty() and not of(captive["id"]).is_empty():
		captive = {}
	var seats := {}
	for p in list:
		if p["post"] != "" and (gs.city_index(p["post"]) < 0 or seats.has(p["post"])):
			p["post"] = ""
		seats[p["post"]] = true

func _read_rest(raw: Dictionary) -> void:
	var known := func(id): return rules["who"].has(String(id))
	seeking = String(raw.get("seeking", "")) if known.call(raw.get("seeking", "")) else ""
	near = maxi(0, int(raw.get("near", 0)))
	if raw.get("friends") is Array:
		friends = raw["friends"].filter(known)
	if raw.get("gone") is Dictionary:
		for id in raw["gone"]:
			if known.call(id):
				gone[id] = clampi(int(raw["gone"][id]), 1, int(rules["max_level"]))
	if raw.get("seen") is Dictionary:
		for id in raw["seen"]:
			if known.call(id) and raw["seen"][id] is Array and raw["seen"][id].size() == deeds(id).size():
				seen[id] = raw["seen"][id].map(func(n): return maxi(0, int(n)))
	if raw.get("captive") is Dictionary and known.call(raw["captive"].get("id", "")):
		captive = {"id": String(raw["captive"]["id"]), "town": String(raw["captive"].get("town", "")), "until": float(raw["captive"].get("until", 0.0)), "ransom": int(raw["captive"].get("ransom", 0))}

func word(key: String) -> float:
	return float(rules["loyalty"][key])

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

func hire_cost() -> int:
	return int(rules["hire"][mini(list.size(), rules["hire"].size() - 1)])

# --- Winning his heart ---------------------------------------------------------------

func deeds(id: String) -> Array:
	return def(id).get("deeds", [])

## How much of his deeds is done, one number each.
func done(id: String) -> Array:
	return seen.get(id, deeds(id).map(func(_x): return 0))

func ready(id: String) -> bool:
	var have := done(id)
	return range(have.size()).all(func(i): return int(have[i]) >= int(deeds(id)[i]["need"]))

## 0..1 over all his deeds.
func progress(id: String) -> float:
	var have := done(id)
	var sum := 0.0
	for i in have.size():
		sum += minf(1.0, float(have[i]) / float(deeds(id)[i]["need"]))
	return sum / maxf(1.0, have.size())

func check_seek(id: String) -> String:
	if def(id).is_empty() or not of(id).is_empty():
		return "Bu paşa zaten yanında."
	var need := int(def(id)["from"])
	return "Divanhane %d. seviyeye gelmeden seninle görüşmez." % need if gs.building_level("divan", 0) < need else ""

## Sends him word. What was done for another before is kept, but only the one sought is watched.
func seek(id: String) -> String:
	gs.advance()
	var why := check_seek(id)
	if why != "":
		return why
	seeking = id
	seen[id] = done(id)
	_stands()
	_changed()
	return ""

## Something the player did (GameState._count, saw).
func did(key: String, n := 1) -> void:
	if seeking == "" or n <= 0:
		return
	var was := ready(seeking)
	for i in deeds(seeking).size():
		if deeds(seeking)[i]["do"] == key:
			seen[seeking][i] = mini(int(deeds(seeking)[i]["need"]), int(seen[seeking][i]) + n)
	_tell_ready(was)

## What is not counted but simply is so: gold in the chest, people, a building's level.
func _stands() -> void:
	if seeking == "":
		return
	var was := ready(seeking)
	for i in deeds(seeking).size():
		var deed: Dictionary = deeds(seeking)[i]
		var have := -1
		match deed["do"]:
			"akce": have = int(gs.cities.map(func(c): return c["resources"]["akce"]).max())
			"people": have = int(gs.cities[0].get("population", 0.0))
			"treaties": have = gs.treaties.size()
			"medrese", "kisla", "tophane": have = gs.building_level(deed["do"], 0)
		if have > int(seen[seeking][i]):
			seen[seeking][i] = mini(have, int(deed["need"]))
	_tell_ready(was)

func _tell_ready(was: bool) -> void:
	if not was and ready(seeking):
		gs.add_news("serasker", "%s adını duymuş, divanına gelmeye razı." % def(seeking)["name"])

## Every report passes here once (GameState._add_report).
func saw(r: Dictionary) -> void:
	var kind := String(r.get("kind", ""))
	if not kind in ["raid", "defense"]:
		return
	var mode := String(r.get("mode", ""))
	var defends := kind == "defense"
	for side in ["land", "sea"]:
		var fight: Dictionary = r.get(side, {})
		if not fight.is_empty():
			did("fallen", _heads(fight["attacker" if defends else "defender"].get("lost", {})))
	if not r.get("won", false):
		return
	var land: Dictionary = r.get("land", {})
	if defends:
		if mode != "rising":
			did("guards")
		if not r.get("sea", {}).is_empty():
			did("seas")
		return
	if not r.get("sea", {}).is_empty() and r["sea"].get("won", false):
		did("seas")
		if mode == "devriye":
			did("patrols")
	if int(land.get("wall_start", 0)) > 0:
		did("walls")
	if mode == "fetih":
		did("fetih")
	did("loot", _heads(r.get("loot", {})))
	if mode in ["raid", "occupy"]:
		did("camps" if r.get("camp", false) else "towns")
	_free_there(r)
	if mode in ["raid", "occupy"] and not r.get("camp", false):
		_catch(r)

static func _heads(what: Dictionary) -> int:
	var n := 0
	for id in what:
		n += int(what[id])
	return n

func check_hire(id: String) -> String:
	var why := check_seek(id)
	if why != "":
		return why
	if not ready(id):
		return "Önce gönlünü kazan."
	return _room()

func _room() -> String:
	if list.size() >= slots():
		return "Yeni bir paşa için Divanhane %d. seviye olmalı." % next_slot() if next_slot() > 0 else "Divanında boş yer yok."
	if gs.amount("akce") < hire_cost():
		return "Karşılama töreni %s akçe." % gs.format_amount(hire_cost())
	return ""

func hire(id: String) -> String:
	gs.advance()
	var why := check_hire(id)
	if why != "":
		return why
	_join(id, word("friend") if id in friends else word("returned") if gone.has(id) else word("join"))
	return ""

func _join(id: String, loyal: float) -> void:
	gs.resources["akce"] -= hire_cost()
	var level := int(gone.get(id, 1))
	list.append({"id": id, "level": level, "xp": 0.0, "points": level, "skills": {}, "post": "", "mission": "", "hurt": 0.0, "since": gs.now(),
		"loyal": loyal, "mood_at": gs.now(), "gift_at": 0.0, "sulk": 0.0, "held": {}})
	seen.erase(id)
	gone.erase(id)
	friends.erase(id)
	if seeking == id:
		seeking = ""
	_changed()

## He leaves; if he is won again he remembers what he learnt here.
func dismiss(id: String) -> String:
	var p := of(id)
	if p.is_empty() or p["mission"] != "":
		return "Paşa seferde; dönmesini bekle."
	if not p["held"].is_empty():
		return "Paşa esir; önce onu kurtar."
	gone[id] = int(p["level"])
	list.erase(p)
	_changed()
	return ""

# --- Loyalty ----------------------------------------------------------------------------

func warm(p: Dictionary, by: float) -> void:
	p["loyal"] = clampf(float(p["loyal"]) + by, 0.0, 100.0)
	if float(p["loyal"]) >= word("sulk"):
		p["sulk"] = 0.0

func sulking(p: Dictionary) -> bool:
	return float(p.get("loyal", 100.0)) < word("sulk")

func mood(p: Dictionary) -> String:
	var v := float(p["loyal"])
	return "Küskün" if v < word("sulk") else "Gönülsüz" if v < 50.0 else "Canını verir" if v >= word("devoted") else "Sadık"

## How much of his worth he gives.
func zeal(p: Dictionary) -> float:
	var v := float(p.get("loyal", 60.0))
	return 0.5 if v < word("sulk") else 0.8 if v < 50.0 else 1.15 if v >= word("devoted") else 1.0

func kaftan_cost(p: Dictionary) -> int:
	return int(rules["kaftan"]["base"]) + int(rules["kaftan"]["per_level"]) * int(p["level"])

func kaftan_wait(p: Dictionary) -> int:
	return maxi(0, ceili(float(p["gift_at"]) + float(rules["kaftan"]["days"]) * 86400.0 - gs.now())) if float(p["gift_at"]) > 0.0 else 0

func check_kaftan(p: Dictionary) -> String:
	if p.is_empty() or not p["held"].is_empty():
		return "Paşa yanında değil."
	if float(p["loyal"]) >= 100.0:
		return "Gönlü zaten senden yana."
	if kaftan_wait(p) > 0:
		return "Yeni kaftanı %s sonra giydirebilirsin." % gs.format_span(kaftan_wait(p))
	return "%s akçe gerekiyor." % gs.format_amount(kaftan_cost(p)) if gs.amount("akce") < kaftan_cost(p) else ""

func kaftan(id: String) -> String:
	gs.advance()
	var p := of(id)
	var why := check_kaftan(p)
	if why != "":
		return why
	gs.resources["akce"] -= kaftan_cost(p)
	p["gift_at"] = gs.now()
	warm(p, float(rules["kaftan"]["loyalty"]))
	_changed()
	return ""

## His pay comes out of the capital's treasury, whichever town the player looks at.
## Hour by hour: a seat warms, idleness and unpaid wages cool; neither drives him out while the
## player is away. Only lost battles make him sulk, and only a man who sulks for days leaves.
func _moods(p: Dictionary, t: float) -> void:
	if float(p["mood_at"]) <= 0.0:
		p["mood_at"] = t
	var days := floorf((t - float(p["mood_at"])) / 3600.0) / 24.0
	if days > 0.0:
		p["mood_at"] = float(p["mood_at"]) + days * 86400.0
		var v := float(p["loyal"])
		if not p["held"].is_empty():
			pass
		elif gs.cities[0]["resources"]["akce"] <= 0.0 and v > word("unpaid_low"):
			p["loyal"] = maxf(word("unpaid_low"), v + word("unpaid_day") * days)
		elif p["post"] != "" and v < word("seat_top") and not sulking(p):
			p["loyal"] = minf(word("seat_top"), v + word("seat_day") * days)
		elif p["post"] == "" and p["mission"] == "" and v > word("idle_low"):
			p["loyal"] = maxf(word("idle_low"), v + word("idle_day") * days)
	if sulking(p) and float(p["sulk"]) <= 0.0:
		p["sulk"] = t
		gs.add_news("serasker", "%s sana küstü. %d gün içinde gönlünü almazsan gidecek." % [def(p["id"])["name"], int(word("sulk_days"))], t)

func leaves_at(p: Dictionary) -> float:
	return float(p["sulk"]) + word("sulk_days") * 86400.0 if float(p["sulk"]) > 0.0 else INF

# --- Prisoners ----------------------------------------------------------------------------

func _dice(r: Dictionary, what: String) -> float:
	var d := RandomNumberGenerator.new()
	d.seed = hash("%s:%s:%s" % [gs.game_id, r.get("id", ""), what])
	d.randf()
	return d.randf()

## A town was taken: its paşa may be in our hands.
func _catch(r: Dictionary) -> void:
	var rule: Dictionary = rules["captive"]
	if not captive.is_empty() or int(r.get("level", 1)) < int(rule["level"]) or slots() == 0:
		return
	near += 1
	if _dice(r, "yakala") > float(rule["chance"]) * near:
		return
	var free: Array = rules["who"].keys().filter(func(id): return of(id).is_empty())
	if free.is_empty():
		return
	near = 0
	var id: String = free[int(_dice(r, "kim") * free.size()) % free.size()]
	captive = {"id": id, "town": String(r.get("target", "")), "until": float(r["time"]) + float(rule["days"]) * 86400.0,
		"ransom": int(rule["ransom"][0]) + int(rule["ransom"][1]) * int(r.get("level", 1))}
	r["caught"] = id
	gs.add_news("serasker", "%s esir düştü! Seferler, Paşalar sayfasında kararını bekliyor." % def(id)["name"], float(r["time"]))

func sell_captive() -> String:
	if captive.is_empty():
		return "Elinde esir yok."
	gs.resources["akce"] += int(captive["ransom"])
	captive = {}
	_changed()
	return ""

## Sent home with honour: he speaks well of the player.
func free_captive() -> String:
	if captive.is_empty():
		return "Elinde esir yok."
	var id: String = captive["id"]
	var have := done(id).duplicate()
	for i in have.size():
		have[i] = maxi(int(have[i]), ceili(float(deeds(id)[i]["need"]) * float(rules["captive"]["friend_share"])))
	seen[id] = have
	if not id in friends:
		friends.append(id)
	captive = {}
	_changed()
	return ""

func check_enlist() -> String:
	if captive.is_empty():
		return "Elinde esir yok."
	var why := check_seek(captive["id"])
	return why if why != "" else _room()

## Into our service at once, with half a heart.
func enlist_captive() -> String:
	gs.advance()
	var why := check_enlist()
	if why != "":
		return why
	var id: String = captive["id"]
	captive = {}
	_join(id, word("enlisted"))
	return ""

func ransom_cost(p: Dictionary) -> int:
	return int(rules["held"]["ransom"][0]) + int(rules["held"]["ransom"][1]) * int(p["level"])

func ransom(id: String) -> String:
	gs.advance()
	var p := of(id)
	if p.is_empty() or p["held"].is_empty():
		return "Paşan esir değil."
	if gs.amount("akce") < ransom_cost(p):
		return "Fidye %s akçe." % gs.format_amount(ransom_cost(p))
	gs.resources["akce"] -= ransom_cost(p)
	_home(p, word("ransomed"))
	_changed()
	return ""

func _home(p: Dictionary, by: float) -> void:
	p["held"] = {}
	p["since"] = gs.clock()
	warm(p, by)
	gs._memo.clear()

## The town where one of ours is held has fallen.
func _free_there(r: Dictionary) -> void:
	for p in list:
		if not p["held"].is_empty() and p["held"].get("island", "") == r.get("island", "") and p["held"].get("spot", "") == r.get("spot", "-"):
			_home(p, word("rescued"))
			gs.add_news("serasker", "%s zindandan kurtarıldı!" % def(p["id"])["name"], float(r["time"]))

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
	if not p["held"].is_empty():
		return "%s zindanında esir." % p["held"].get("town", "Düşman")
	if sulking(p):
		return "Küskün; önce gönlünü al."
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
		if p["post"] == id and p["mission"] == "" and p["held"].is_empty() and not hurt(p):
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
	if not p["held"].is_empty():
		return "%s zindanında esir" % p["held"].get("town", "Düşman")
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
	return total * zeal(p)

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
		warm(p, word("level"))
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
	warm(p, word("won") if report["won"] else word("guard_lost") if defends else word("lost"))
	if not report["won"] and _taken(report, p, defends):
		gs._memo.clear()
		return
	if not report["won"] and fallen + gs._force(_ours(report, defends)) > 0.0:
		p["hurt"] = float(report["time"]) + (float(rules["wound_hours"][0]) + float(rules["wound_hours"][1]) * int(p["level"])) * 3600.0
		report["pasha"]["hurt"] = true
	gs._memo.clear()

## Routed before a governor's town, he may not come back with the army.
func _taken(r: Dictionary, p: Dictionary, defends: bool) -> bool:
	var rule: Dictionary = rules["held"]
	if defends or not r.get("mode", "") in ["raid", "occupy"] or r.get("camp", false) or r.get("land", {}).is_empty():
		return false
	var army: Dictionary = r["land"]["attacker"]
	if gs._force(army.get("lost", {})) < gs._force(army.get("start", {})) * float(rule["share"]) or _dice(r, "esir") > float(rule["chance"]):
		return false
	p["held"] = {"town": String(r.get("target", "")), "island": r.get("island", ""), "spot": r.get("spot", ""), "until": float(r["time"]) + float(rule["days"]) * 86400.0}
	for m in gs.missions:
		if m["id"] == p["mission"]:
			m.erase("pasha")
	p["mission"] = ""
	r["pasha"]["held"] = true
	gs.add_news("serasker", "%s esir düştü! Fidyesini öde ya da %s şehrini alıp onu kurtar." % [def(p["id"])["name"], r.get("target", "")], float(r["time"]))
	return true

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
	_stands()
	if not captive.is_empty() and t >= float(captive["until"]):
		var paid := int(int(captive["ransom"]) * float(rules["captive"]["late_share"]))
		gs.resources["akce"] += paid
		gs.add_news("serasker", "%s için adamları %s akçe bırakıp onu aldı." % [def(captive["id"])["name"], gs.format_amount(paid)], t)
		captive = {}
	for p in list.duplicate():
		if not p["held"].is_empty() and t >= float(p["held"]["until"]):
			_home(p, word("escaped"))
			gs.add_news("serasker", "%s zindandan kaçıp döndü; onu beklettiğin için kırgın." % def(p["id"])["name"], t)
		_moods(p, t)
		if t >= leaves_at(p) and p["mission"] == "" and p["held"].is_empty():
			gone[p["id"]] = int(p["level"])
			list.erase(p)
			gs._memo.clear()
			gs.add_news("serasker", "%s divanını bırakıp gitti. Gönlünü yeniden kazanırsan döner." % def(p["id"])["name"], t)
			continue
		if p["mission"] != "" and not gs.missions.any(func(m): return m["id"] == p["mission"]):
			p["mission"] = ""
			p["since"] = t
			gs._memo.clear()
		if p["post"] != "" and gs.city_index(p["post"]) < 0:
			p["post"] = ""
		var here: bool = p["post"] != "" and p["mission"] == "" and p["held"].is_empty() and not hurt(p, t)
		if not here or float(p["since"]) <= 0.0:
			p["since"] = t
		elif t - float(p["since"]) >= 3600.0:
			# The office teaches too, slowly.
			var hours := floorf((t - float(p["since"])) / 3600.0)
			p["since"] = float(p["since"]) + hours * 3600.0
			learn(p, hours * float(rules["xp"]["post_hour"]), t)

func next_event(t: float) -> float:
	var next := INF
	for p in list:
		for when: float in [float(p["hurt"]), float(p["held"].get("until", 0.0)), leaves_at(p)]:
			if when > t:
				next = minf(next, when)
	if float(captive.get("until", 0.0)) > t:
		next = minf(next, float(captive["until"]))
	return next

## Things on his page that wait for the player's word.
func calls() -> int:
	var n := 0 if captive.is_empty() else 1
	if seeking != "" and ready(seeking) and check_hire(seeking) == "":
		n += 1
	return n + list.filter(func(p): return sulking(p) or not p["held"].is_empty() or int(p["points"]) > 0).size()
