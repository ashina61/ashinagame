extends RefCounted
## What the members of one alliance do for each other: none of them attacks another, they
## send goods and soldiers to each other's towns, swap their islands' goods one for one and
## come to the walls when they are asked. All of it makes the bond (0..100) between two
## rulers stronger, and a strong bond brings more men and a larger swap.
##
## Offline the members are governors of the islands (scripts/net/alliance.gd). State lives in
## GameState.alliance["aid"]; soldiers of ours in an ally's town are a "support" mission at its
## station. Numbers: data/yardim.json.

const Battle := preload("res://scripts/core/battle.gd")

var gs: Node
var rules: Dictionary = {}
var _towns := {}   # owner -> {"island", "spot", "city", "level", "owner"}

func _init(state: Node) -> void:
	gs = state
	rules = GameData.allies

func _rule(part: String, key: String) -> float:
	return float(rules[part][key])

## {"bond": {owner: n}, "swap": {"day", "used": {owner: n}}, "guests": [...], "call": {...}, "next_call", "count"}
func state() -> Dictionary:
	if typeof(gs.alliance.get("aid")) != TYPE_DICTIONARY:
		gs.alliance["aid"] = {}
	var s: Dictionary = gs.alliance["aid"]
	for part in [["bond", {}], ["swap", {}], ["guests", []], ["call", {}]]:
		if typeof(s.get(part[0])) != typeof(part[1]):
			s[part[0]] = part[1]
	if not s.has("next_call"):
		s["next_call"] = gs.now() + _rule("call", "first_hours") * 3600.0
	return s

# --- Who -------------------------------------------------------------------------

func _group() -> Dictionary:
	var id := String(gs.alliance.get("mine", ""))
	if id == "" or Alliance.remote():
		return {}
	for a in gs.alliance.get("alliances", []):
		if a["id"] == id:
			return a
	return {}

func is_ally(owner: String) -> bool:
	return owner != "" and _group().get("members", []).any(func(m): return m["id"] == "ai:" + owner)

## The town of a governor, or {} for a newcomer who has none on the map.
func town_of(owner: String) -> Dictionary:
	if _towns.is_empty():
		for island in GameData.world.get("islands", []):
			for n in island.get("neighbors", []):
				if not _towns.has(n["owner"]):
					_towns[n["owner"]] = {"island": island["id"], "spot": n["spot"], "city": n["city"], "level": int(n["level"]), "owner": n["owner"]}
	return _towns.get(owner, {})

## Allies with a town, the nearest first.
func towns() -> Array:
	var out: Array = []
	for m in _group().get("members", []):
		var t := town_of(String(m["id"]).trim_prefix("ai:")) if m["id"] != "me" else {}
		if not t.is_empty():
			out.append(t)
	var here: String = gs.city.get("island", "")
	out.sort_custom(func(a, b): return GameData.island_distance(here, a["island"]) < GameData.island_distance(here, b["island"]))
	return out

func bond(owner: String) -> int:
	return clampi(int(state()["bond"].get(owner, rules["bond_start"])), 0, 100)

func warm(owner: String, by: int) -> void:
	if by > 0:
		by = roundi(by * Alliance.office_gain("kethuda"))
	state()["bond"][owner] = clampi(bond(owner) + by, 0, 100)
	gs._dirty = true

# --- Goods -----------------------------------------------------------------------

## How much a cargo strengthens the bond.
func worth(owner: String, cargo: Dictionary) -> int:
	var total := 0
	for res in cargo:
		total += int(cargo[res])
	return mini(int(_rule("goods", "most")), floori(total / (_rule("goods", "per_level") * maxi(1, int(town_of(owner).get("level", 1))))))

func thank(m: Dictionary, owner: String) -> void:
	warm(owner, worth(owner, m["cargo"]))
	m["cargo"] = {}
	gs._letter(owner, "Yükün ulaştı, sağ ol", "Gönderdiklerin ambara girdi. Bu iyiliği unutmayız; dara düşersen haber sal.")

## What an ally has to swap: the good of his island, and kereste.
func wares(owner: String) -> Array:
	var special: String = GameData.island_brief(town_of(owner).get("island", "")).get("resource", "")
	return ["kereste"] if special == "" else [special, "kereste"]

func swap_most(owner: String) -> int:
	return roundi((int(_rule("swap", "per_level")) * int(town_of(owner).get("level", 1)) + int(_rule("swap", "per_bond")) * bond(owner)) * Alliance.office_gain("reis"))

func swap_left(owner: String) -> int:
	var s: Dictionary = state()["swap"]
	var used := int(s["used"].get(owner, 0)) if s.get("day", "") == gs.day_key(gs.now()) else 0
	return maxi(0, swap_most(owner) - used)

func check_swap(owner: String, give: String, want: String, n: int) -> String:
	if not is_ally(owner):
		return "Bu vali müttefikin değil."
	if give == want or not want in wares(owner) or give == "akce":
		return "İki ayrı mal seç."
	if n <= 0:
		return "Kaç birim değişeceğini seç."
	if n > swap_left(owner):
		return "Bugün en çok %s birim değişebilir." % gs.format_amount(swap_left(owner))
	if gs.amount(give) < n:
		return "Elinde o kadar %s yok." % GameData.resource_name(give)
	var gate: int = gs.siege.gate("gift")
	if gate != gs.Mission.OK:
		return "Limanın ya da şehrin düşman elinde."
	if gs.ships_for({give: n}) > gs.ships_free():
		return "Boşta yeterli şayka yok."
	return "" if gs.actions_free() > 0 else "Hamlen kalmadı."

## Our ships carry one good there and bring the other home.
func swap(owner: String, give: String, want: String, n: int) -> String:
	gs.advance()
	var why := check_swap(owner, give, want, n)
	if why != "":
		return why
	var s: Dictionary = state()["swap"]
	if s.get("day", "") != gs.day_key(gs.now()):
		s["day"] = gs.day_key(gs.now())
		s["used"] = {}
	s["used"][owner] = int(s["used"].get(owner, 0)) + n
	gs.resources[give] -= float(n)
	var t := town_of(owner)
	gs._launch("swap", t["island"], t["spot"], {give: n}, gs.ships_for({give: n}), "")
	gs.missions[-1]["want"] = want
	warm(owner, int(_rule("swap", "bond")))
	gs._count("trades")
	return ""

# --- Our soldiers in their towns ----------------------------------------------------

func check_support(island: String, spot: String, army: Dictionary) -> int:
	if not is_ally(gs.neighbor_at(island, spot).get("owner", "")) or gs.is_camp(spot):
		return gs.Mission.BAD_TARGET
	if gs.siege.gate("deploy") != gs.Mission.OK:
		return gs.siege.gate("deploy")
	for id in army:
		if int(army[id]) < 0 or int(army[id]) > gs.unit_count(id) or GameData.unit(id).get("kind", "") != "land":
			return gs.Mission.NOT_ENOUGH
	if not Battle.can_fight(army):
		return gs.Mission.NO_TROOPS
	if gs.ships_for_troops(army) > gs.ships_free():
		return gs.Mission.NO_SHIPS
	return gs.Mission.OK if gs.actions_free() > 0 else gs.Mission.NO_ACTIONS

func send_support(island: String, spot: String, army: Dictionary) -> int:
	gs.advance()
	var result := check_support(island, spot, army)
	if result == gs.Mission.OK:
		var sent: Dictionary = gs._take_home(army)
		gs._launch("support", island, spot, {}, gs.ships_for_troops(sent), "")
		gs.missions[-1]["units"] = sent
		gs.army_changed.emit()
	return result

func arrive(m: Dictionary) -> void:
	var n: Dictionary = gs.neighbor_at(m["island"], m["spot"])
	if not is_ally(n.get("owner", "")):
		return   # no longer friends: they sail home at once
	m["phase"] = "station"
	m["station_at"] = float(m["arrive"])
	gs.add_news("serasker", "Askerlerin %s kapısında: %s seni karşıladı." % [n["city"], n["owner"]], float(m["arrive"]), gs.city_index(m["from"]))

## Our missions that stand at an ally's town.
func ours_at(town: Dictionary) -> Array:
	return gs.missions.filter(func(m): return m["kind"] == "support" and m["phase"] == "station" and m["island"] == town["island"] and m["spot"] == town["spot"])

func men_at(town: Dictionary) -> int:
	return ours_at(town).reduce(func(sum, m): return sum + Battle.count(m["units"]), 0)

# --- Their soldiers in ours ----------------------------------------------------------

func guests(index := -1) -> Array:
	var id: String = gs.cities[gs.current if index < 0 else index]["id"]
	return state()["guests"].filter(func(g): return g["city"] == id)

## How many men an ally would send now.
func would_send(owner: String) -> Dictionary:
	var t := town_of(owner)
	if t.is_empty():
		return {}
	var share := (_rule("guests", "share") + _rule("guests", "bond_share") * bond(owner) / 100.0) * Alliance.office_gain("serasker")
	var out := {}
	var base: Dictionary = gs._ai_base(t["island"], t["level"])["units"]
	for id in base:
		var n := floori(int(base[id]) * share)
		if n > 0:
			out[id] = n
	return out

func check_ask(owner: String) -> String:
	if not is_ally(owner) or town_of(owner).is_empty():
		return "Bu vali müttefikin değil."
	if state()["guests"].any(func(g): return g["owner"] == owner):
		return "Askerleri zaten sende."
	if state()["guests"].size() >= int(_rule("guests", "at_once")):
		return "Aynı anda en çok %d müttefikten asker gelir." % int(_rule("guests", "at_once"))
	if bond(owner) < int(_rule("guests", "cost")):
		return "Bağınız zayıf: önce ona mal ya da asker gönder."
	return "" if not would_send(owner).is_empty() else "Gönderecek askeri yok."

## An ally's men set out for the current city and guard it for half a day.
func ask(owner: String) -> String:
	gs.advance()
	var why := check_ask(owner)
	if why != "":
		return why
	var at: float = gs.now() + gs.travel_seconds(town_of(owner)["island"], gs.city["island"])
	state()["guests"].append({"owner": owner, "units": would_send(owner), "city": gs.city["id"], "at": at, "until": at + _rule("guests", "hours") * 3600.0})
	warm(owner, -int(_rule("guests", "cost")))
	gs.missions_changed.emit()
	return ""

func _present(index: int, t: float) -> Array:
	return guests(index).filter(func(g): return float(g["at"]) <= t and t < float(g["until"]))

## The garrison of a city with the guests who are there.
func joined(index: int, home: Dictionary, t: float) -> Dictionary:
	var out := home.duplicate()
	for g in _present(index, t):
		for id in g["units"]:
			out[id] = int(out.get(id, 0)) + int(g["units"][id])
	return out

## After a fight side by side: who is left of our own; the guests keep their part.
func shared(index: int, home: Dictionary, end: Dictionary, t: float) -> Dictionary:
	var all := joined(index, home, t)
	for g in _present(index, t):
		for id in g["units"].keys():
			g["units"][id] = floori(int(g["units"][id]) * float(end.get(id, 0)) / float(all[id]))
			if g["units"][id] <= 0:
				g["units"].erase(id)
	var out := {}
	for id in home:
		if int(all.get(id, 0)) > 0:
			out[id] = mini(int(home[id]), ceili(int(home[id]) * float(end.get(id, 0)) / float(all[id])))
	return out

# --- A call for help ----------------------------------------------------------------

func call_() -> Dictionary:
	return state()["call"]

func next_event(t: float) -> float:
	var next := INF
	if gs.alliance.is_empty():
		return next
	var s := state()
	for g in s["guests"]:
		next = minf(next, float(g["at"]) if float(g["at"]) > t else maxf(t, float(g["until"])))
	if not s["call"].is_empty():
		return minf(next, maxf(t, float(s["call"]["at"])))
	return minf(next, maxf(t, float(s["next_call"]))) if not _group().is_empty() else next

func tick(t: float) -> void:
	if gs.alliance.is_empty():
		return
	var s := state()
	for g in s["guests"].duplicate():
		var i: int = gs.city_index(g["city"])
		if i < 0 or float(g["until"]) <= t or g["units"].is_empty() and float(g["at"]) <= t:
			s["guests"].erase(g)
			if i >= 0:
				gs.add_news("serasker", "%s askerlerini geri çağırdı." % g["owner"], t, i)
		elif float(g["at"]) <= t and not g.get("in", false):
			g["in"] = true
			gs.add_news("serasker", "%s müttefikin %d askeri şehre girdi." % [g["owner"], Battle.count(g["units"])], t, i)
	if _group().is_empty():
		s["call"] = {}
		return
	if not s["call"].is_empty() and float(s["call"]["at"]) <= t:
		_fight(s["call"], t)
		s["call"] = {}
		s["next_call"] = t + _rule("call", "every_hours") * 3600.0
	elif s["call"].is_empty() and float(s["next_call"]) <= t:
		_cry(s, t)

## Another alliance marches on the town of one of ours.
func _cry(s: Dictionary, t: float) -> void:
	var list := towns()
	s["next_call"] = t + _rule("call", "every_hours") * 3600.0
	if list.is_empty():
		return
	var k := int(s.get("count", 0))
	s["count"] = k + 1
	# One of the four nearest, so that help can be in time.
	var town: Dictionary = list[posmod(hash("%s:%d" % [gs.game_id, k]), mini(4, list.size()))]
	var foe := {}
	var base: Dictionary = gs._ai_base(town["island"], town["level"])["units"]
	for id in base:
		foe[id] = ceili(int(base[id]) * (_rule("call", "foe") + _rule("call", "foe_step") * (k % 5)))
	var rivals: Array = gs.alliance["alliances"].filter(func(a): return a["id"] != gs.alliance["mine"] and a["members"].any(func(m): return m["id"] != "me"))
	var by := "Eşkıya beyi"
	if not rivals.is_empty():
		var a: Dictionary = rivals[posmod(hash("%s:%d" % [gs.game_id, k + 77]), rivals.size())]
		by = "%s [%s]" % [a["members"][0].get("name", "?"), a["tag"]]
	s["call"] = {"owner": town["owner"], "foe": foe, "by": by, "at": t + _rule("call", "hours") * 3600.0}
	gs.add_news("serasker", "%s yardım istiyor: %s, %s üstüne yürüyor." % [town["owner"], by, town["city"]], t)
	Alliance.say_as(town["owner"], "%s üstüme geliyor! %d saat içinde asker gönderebilen var mı?" % [by, int(_rule("call", "hours"))], t)

## The men at the ally's walls: his own and those we sent.
func _fight(c: Dictionary, t: float) -> void:
	var town := town_of(c["owner"])
	if town.is_empty():
		return
	var base: Dictionary = gs._ai_base(town["island"], town["level"])["units"]
	var all := base.duplicate()
	var here := ours_at(town)
	for m in here:
		for id in m["units"]:
			all[id] = int(all.get(id, 0)) + int(m["units"][id])
	var helped := not here.is_empty()
	var wall := floori(int(town["level"]) * float(GameData.army.get("ai", {}).get("wall_per_level", 0.5)))
	var fight := Battle.fight(c["foe"], all, wall, {}, gs.battle_bonus() if helped else {}, int(town["level"]))
	if not helped:
		Alliance.say_as(town["owner"], "Kimse yetişemedi ama surlar dayandı." if not fight["won"] else "Kimse yetişemedi, şehri yağmaladılar…", t)
		return
	var end: Dictionary = fight["defender"]["end"]
	for m in here:
		for id in m["units"].keys():
			m["units"][id] = mini(int(m["units"][id]), ceili(int(m["units"][id]) * float(end.get(id, 0)) / float(all[id])))
			if m["units"][id] <= 0:
				m["units"].erase(id)
		if m["units"].is_empty():
			go_home(m, t)
	gs._add_report(gs._new_report("defense", t, {"island": town["island"], "spot": town["spot"], "target": town["city"], "owner": c["by"],
		"from": "", "mode": "support", "won": not fight["won"], "land": fight, "loot": {}}))
	if fight["won"]:
		warm(town["owner"], int(_rule("call", "bond")) / 2)
		gs._letter(town["owner"], "Yine de sağ ol", "Şehri tutamadık ama yanımızda durdun. Bunu unutmam.")
		return
	warm(town["owner"], int(_rule("call", "bond")))
	var pay := int(_rule("call", "akce_per_level")) * int(town["level"])
	var i: int = maxi(0, gs.city_index(here[0]["from"]))
	gs.cities[i]["resources"]["akce"] = float(gs.cities[i]["resources"].get("akce", 0.0)) + pay
	gs._count("raids_won")
	gs._letter(town["owner"], "Şehrimi kurtardın", "Askerlerin olmasa surlar düşerdi. %s akçe yolladım, helal olsun. Bağımız artık daha güçlü." % gs.format_amount(pay))
	Alliance.say_as(town["owner"], "%s yetişti, şehir kurtuldu! Allah razı olsun." % gs.profile.get("name", "Bey"), t)

func go_home(m: Dictionary, t: float) -> void:
	m["phase"] = "back"
	m["back"] = t + gs._home_trip(m)

## The bonds have changed: a friend's town is not held, a stranger's is not guarded.
func settle_up() -> void:
	var t: float = gs.now()
	for m in gs.missions.duplicate():
		if m["phase"] != "station":
			continue
		var friend := is_ally(gs.neighbor_at(m["island"], m["spot"]).get("owner", ""))
		if m["kind"] == "support" and not friend:
			go_home(m, t)
		elif m["kind"] != "support" and friend:
			gs._leave_station(m, t)
	for i in gs.cities.size():
		for side in ["held", "port"]:
			if is_ally(gs.siege.holder(side, i)):
				gs.siege.release(i, side)
	gs.forts.bring_back()
	state()["guests"] = state()["guests"].filter(func(g): return is_ally(g["owner"]))
	var c := call_()
	if not c.is_empty() and not is_ally(c["owner"]):
		state()["call"] = {}
	for owner in gs.grudges.keys():
		if is_ally(owner):
			gs.grudges.erase(owner)
	gs._dirty = true
	gs.missions_changed.emit()
