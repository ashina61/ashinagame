extends RefCounted
## State affairs that belong to the whole empire: yönetim biçimi (order), hayır
## işleri, kemal (endless research), düzenli seferler, inşaat sırası, karaborsa,
## inziva (rest), rivals' ranking, and changing a city: demolish, move, abandon.
## GameState owns one Realm, saves `data` and calls tick() at every event.
## Every action returns "" when done, or the reason in Turkish.

var gs: Node
var rules: Dictionary = {}
var data: Dictionary = {}

func _init(state: Node) -> void:
	gs = state
	rules = GameData.realm
	reset()

func reset() -> void:
	data = {"order": "kadim", "order_until": 0.0, "mastery": {}, "charity": {}, "routes": [], "plans": {},
		"rest_since": 0.0, "lots_day": "", "lots_taken": [], "notes": "", "next_route": 1,
		"favour": 0, "guilds": {}, "lights": {}, "title": ""}

func to_dict() -> Dictionary:
	return data.duplicate(true)

func from_dict(raw: Variant) -> void:
	reset()
	if typeof(raw) != TYPE_DICTIONARY:
		return
	if not order_def(String(raw.get("order", ""))).is_empty():
		data["order"] = String(raw["order"])
	data["order_until"] = float(raw.get("order_until", 0.0))
	data["rest_since"] = maxf(0.0, float(raw.get("rest_since", 0.0)))
	data["notes"] = String(raw.get("notes", "")).left(2000)
	data["lots_day"] = String(raw.get("lots_day", ""))
	for n in _list(raw.get("lots_taken")):
		data["lots_taken"].append(int(n))
	data["favour"] = maxi(0, int(raw.get("favour", 0)))
	data["title"] = String(raw.get("title", ""))
	var guilds := _dict(raw.get("guilds"))
	for id in guilds:
		if not guild_def(id).is_empty() and typeof(guilds[id]) == TYPE_DICTIONARY:
			data["guilds"][id] = {"gift": maxi(0, int(guilds[id].get("gift", 0))), "until": float(guilds[id].get("until", 0.0))}
	var lights := _dict(raw.get("lights"))
	for id in lights:
		if not GameData.island_data(id).is_empty():
			data["lights"][id] = float(lights[id])
	var mastery := _dict(raw.get("mastery"))
	for branch in mastery:
		if rules["mastery"]["branches"].has(branch):
			data["mastery"][branch] = maxi(0, int(mastery[branch]))
	var charity := _dict(raw.get("charity"))
	for id in charity:
		if not charity_def(id).is_empty():
			data["charity"][id] = float(charity[id])
	for r in _list(raw.get("routes")):
		if typeof(r) == TYPE_DICTIONARY and r.has("from") and r.has("to") and r.has("res") and float(r.get("next", 0)) > 0.0:
			data["routes"].append({"id": int(r.get("id", 0)), "from": String(r["from"]), "to": String(r["to"]), "res": String(r["res"]),
				"amount": maxi(1, int(r.get("amount", 1))), "hours": maxi(1, int(r.get("hours", 24))), "next": float(r["next"]), "note": String(r.get("note", ""))})
	data["next_route"] = maxi(1, int(raw.get("next_route", 1)))
	var plans := _dict(raw.get("plans"))
	for city_id in plans:
		var list: Array = []
		for p in _list(plans[city_id]):
			if typeof(p) == TYPE_DICTIONARY and GameData.has_building(String(p.get("building", ""))) and not GameData.plot(String(p.get("plot", ""))).is_empty():
				list.append({"plot": String(p["plot"]), "building": String(p["building"])})
		if not list.is_empty():
			data["plans"][city_id] = list

func _dict(v: Variant) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}

func _list(v: Variant) -> Array:
	return v if typeof(v) == TYPE_ARRAY else []

# --- Shared hooks ---------------------------------------------------------------

func bonus(key: String) -> float:
	var total := 0.0
	var t: float = clock()
	if t < float(data["order_until"]):
		total += float(rules["orders"]["unrest"].get(key, 0.0))
	else:
		total += float(order_def(data["order"]).get("effects", {}).get(key, 0.0))
	for branch in data["mastery"]:
		total += int(data["mastery"][branch]) * float(rules["mastery"]["branches"][branch]["effects"].get(key, 0.0))
	for id in data["charity"]:
		if t < float(data["charity"][id]):
			total += float(charity_def(id).get("effects", {}).get(key, 0.0))
	for id in data["guilds"]:
		total += guild_level(id) * float(guild_def(id).get("effects", {}).get(key, 0.0))
	if key == "site_pct" and t < float(data["lights"].get(gs.city.get("island", ""), 0.0)):
		total += float(rules["lighthouse"]["site_pct"])
	if key == "travel_pct":
		var best := 0
		for i in range(gs.cities.size()):
			best = maxi(best, gs.building_level("haritahane", i))
		total -= GameData.effect("haritahane", "travel_cut", best)
	return total

## While the simulation catches up, bonuses follow its clock.
func clock() -> float:
	return gs.last_tick if gs._in_simulation else gs.now()

func next_event(t: float) -> float:
	if resting():
		return INF
	var next := INF
	if float(data["order_until"]) > t:
		next = minf(next, float(data["order_until"]))
	for id in data["charity"]:
		if float(data["charity"][id]) > t:
			next = minf(next, float(data["charity"][id]))
	for id in data["guilds"]:
		if int(data["guilds"][id]["gift"]) > 0:
			next = minf(next, maxf(float(data["guilds"][id]["until"]), t))
	for id in data["lights"]:
		if float(data["lights"][id]) > t:
			next = minf(next, float(data["lights"][id]))
	for r in data["routes"]:
		next = minf(next, maxf(float(r["next"]), t))
	# A waiting plan starts as soon as the goods are there: look often enough.
	for c in gs.cities:
		if not plan(c["id"]).is_empty() and c["queue"].size() < gs.queue_slots():
			next = minf(next, t + 300.0)
	return next

func tick(t: float) -> void:
	if resting():
		return
	for id in data["charity"].keys():
		if float(data["charity"][id]) <= t:
			data["charity"].erase(id)
			gs._dirty = true
	for id in data["lights"].keys():
		if float(data["lights"][id]) <= t:
			data["lights"].erase(id)
			gs._dirty = true
	_cool_guilds(t)
	_run_routes(t)
	_run_plans(t)

func _changed() -> void:
	gs._dirty = true
	gs.realm_changed.emit()
	gs.resources_changed.emit()

func _pay(cost: Dictionary) -> void:
	for res in cost:
		gs.resources[res] -= float(cost[res])

# --- Yönetim biçimi ---------------------------------------------------------------

func order_def(id: String) -> Dictionary:
	for o in rules["orders"]["list"]:
		if o["id"] == id:
			return o
	return {}

func order_open(id: String) -> bool:
	var needs := String(order_def(id).get("research", ""))
	return needs == "" or gs.has_research(needs)

func order_cost() -> int:
	return int(rules["orders"]["change_akce_per_city"]) * gs.cities.size()

func order_seconds() -> int:
	return (int(rules["orders"]["change_hours"]) + int(rules["orders"]["change_hours_per_city"]) * gs.cities.size()) * 3600

func order_left() -> int:
	return maxi(0, ceili(float(data["order_until"]) - gs.now()))

func check_order(id: String) -> String:
	var def := order_def(id)
	if def.is_empty():
		return "Böyle bir nizam yok."
	if id == data["order"]:
		return "Bu nizam zaten yürürlükte."
	if order_left() > 0:
		return "Önce süren geçiş bitmeli."
	if not order_open(id):
		return "%s ilmi gerekir." % GameData.research_def(def["research"]).get("name", "")
	if gs.amount("akce") < order_cost():
		return "%s akçe gerekir." % gs.format_amount(order_cost())
	return ""

func set_order(id: String) -> String:
	gs.advance()
	var why := check_order(id)
	if why != "":
		return why
	_pay({"akce": order_cost()})
	data["order"] = id
	data["order_until"] = gs.now() + order_seconds()
	gs.add_news("reisulkuttap", "%s ilan edildi. Geçiş sürerken üretim ve vergi düşük." % order_def(id)["name"])
	_changed()
	return ""

# --- Kemal: endless research ----------------------------------------------------------

func mastery_level(branch: String) -> int:
	return int(data["mastery"].get(branch, 0))

func mastery_cost(branch: String) -> int:
	return roundi(float(rules["mastery"]["cost"]) * pow(float(rules["mastery"]["growth"]), mastery_level(branch)))

func branch_done(branch: String) -> bool:
	for r in GameData.research_in_branch(branch):
		if not r.has("locked") and not gs.has_research(r["id"]):
			return false
	return true

func check_mastery(branch: String) -> String:
	if not rules["mastery"]["branches"].has(branch):
		return "Böyle bir dal yok."
	if not branch_done(branch):
		return "Önce bu daldaki bütün ilimleri bitir."
	if gs.ilim < mastery_cost(branch):
		return "%s ilim gerekir." % gs.format_amount(mastery_cost(branch))
	return ""

func master(branch: String) -> String:
	gs.advance()
	var why := check_mastery(branch)
	if why != "":
		return why
	gs.ilim -= mastery_cost(branch)
	data["mastery"][branch] = mastery_level(branch) + 1
	gs._count("researched")
	_changed()
	gs.research_changed.emit()
	return ""

# --- Vakıf Dairesi: hayır işleri -------------------------------------------------------

func charity_def(id: String) -> Dictionary:
	for c in rules["charity"]["list"]:
		if c["id"] == id:
			return c
	return {}

func charity_level() -> int:
	return gs.building_level(rules["charity"]["building"])

func charity_slots() -> int:
	return 2 if charity_level() >= int(rules["charity"]["second_at_level"]) else 1

func charity_hours() -> int:
	return int(rules["charity"]["hours"]) + int(rules["charity"]["hours_per_level"]) * charity_level()

func charity_left(id: String) -> int:
	return maxi(0, ceili(float(data["charity"].get(id, 0.0)) - gs.now()))

func charity_cost(id: String) -> Dictionary:
	var out := {}
	var cost: Dictionary = charity_def(id).get("cost", {})
	for res in cost:
		out[res] = int(cost[res]) * gs.cities.size()
	return out

func check_charity(id: String) -> String:
	if charity_def(id).is_empty():
		return "Böyle bir hayır yok."
	if charity_level() < 1:
		return "Bu şehirde Vakıf Dairesi yok."
	if charity_left(id) > 0:
		return "Bu hayır zaten sürüyor."
	var running := 0
	for other in data["charity"]:
		running += 1 if charity_left(other) > 0 else 0
	if running >= charity_slots():
		return "Aynı anda en çok %d hayır yürür." % charity_slots()
	if not gs.can_afford(charity_cost(id)):
		return "Kaynak yetmiyor."
	return ""

func start_charity(id: String) -> String:
	gs.advance()
	var why := check_charity(id)
	if why != "":
		return why
	_pay(charity_cost(id))
	data["charity"][id] = gs.now() + charity_hours() * 3600.0
	_changed()
	return ""

# --- Loncalar: the guilds of the town -----------------------------------------------------
# Himmet (favour) is earned with daily tasks, festivals and achievements. Given to a
# guild it raises the bond; a guild that sees no gift for a week cools by one level.

func guild_def(id: String) -> Dictionary:
	for g in rules["guilds"]["list"]:
		if g["id"] == id:
			return g
	return {}

func favour() -> int:
	return int(data["favour"])

func earn_favour(kind: String, times := 1) -> int:
	var n := int(rules["guilds"]["earn"].get(kind, 0)) * times
	data["favour"] = favour() + n
	gs._dirty = true
	return n

func guild_open(id: String) -> bool:
	return gs.building_level("divan", 0) >= int(guild_def(id).get("divan", 1))

func guild_gift(id: String) -> int:
	return int(data["guilds"].get(id, {}).get("gift", 0))

func guild_level(id: String) -> int:
	var have := guild_gift(id)
	var level := 0
	for need in rules["guilds"]["levels"]:
		if have < int(need):
			break
		level += 1
	return level

## Himmet still missing for the next level; 0 at the top.
func guild_missing(id: String) -> int:
	var level := guild_level(id)
	var steps: Array = rules["guilds"]["levels"]
	return int(steps[level]) - guild_gift(id) if level < steps.size() else 0

## Seconds until the bond cools by one level.
func guild_calm(id: String) -> int:
	return maxi(0, ceili(float(data["guilds"].get(id, {}).get("until", 0.0)) - gs.now()))

func check_guild(id: String) -> String:
	if guild_def(id).is_empty():
		return "Böyle bir lonca yok."
	if not guild_open(id):
		return "Divan %d. seviyede açılır." % int(guild_def(id)["divan"])
	if favour() < int(rules["guilds"]["gift"]):
		return "Himmet yetmiyor. Günlük görevleri bitir."
	return ""

## Gives `n` himmet (at least one gift's worth). At the top level a gift only keeps the bond warm.
func give_guild(id: String, n: int) -> String:
	gs.advance()
	var why := check_guild(id)
	if why != "":
		return why
	var least := int(rules["guilds"]["gift"])
	n = clampi(n, least, favour())
	var missing := guild_missing(id)
	var top := int(rules["guilds"]["levels"][-1])
	if missing == 0:
		n = least
	data["favour"] = favour() - n
	data["guilds"][id] = {"gift": mini(top, guild_gift(id) + n), "until": gs.now() + int(rules["guilds"]["calm_days"]) * 86400.0}
	_changed()
	return ""

func _cool_guilds(t: float) -> void:
	for id in data["guilds"].keys():
		var g: Dictionary = data["guilds"][id]
		while int(g["gift"]) > 0 and float(g["until"]) <= t:
			var level := guild_level(id)
			g["gift"] = int(rules["guilds"]["levels"][level - 2]) if level >= 2 else 0
			g["until"] = float(g["until"]) + int(rules["guilds"]["calm_days"]) * 86400.0
			gs._dirty = true

# --- Deniz feneri: the whole island's sites work better while it burns ------------------------

func light_left(island: String) -> int:
	return maxi(0, ceili(float(data["lights"].get(island, 0.0)) - gs.now()))

func light(island: String, seconds: int) -> void:
	data["lights"][island] = maxf(gs.now(), float(data["lights"].get(island, 0.0))) + seconds
	_changed()

# --- Sarraf: one good for another, sack for sack ------------------------------------------------

func check_swap(from: String, to: String, n: int) -> String:
	if from == to or from == "akce" or to == "akce" or not gs.resources.has(from) or not gs.resources.has(to):
		return "Başka bir mal seç."
	if n <= 0:
		return "Miktar seç."
	if gs.amount(from) < n:
		return "Depoda bu kadar %s yok." % GameData.resource_name(from).to_lower()
	if gs.amount(to) + n > gs.storage_cap():
		return "Ambar bu kadar %s almaz." % GameData.resource_name(to).to_lower()
	return ""

## The exchange itself, once Vip has taken the fee.
func swap(from: String, to: String, n: int) -> String:
	gs.advance()
	var why := check_swap(from, to, n)
	if why != "":
		return why
	gs.resources[from] -= n
	gs.resources[to] += n
	_changed()
	return ""

# --- Unvan: a title earned with an achievement ----------------------------------------------------

func title() -> String:
	return String(gs._achievement_def(data["title"]).get("title", "")) if data["title"] in gs.achievements else ""

func titles() -> Array:
	return gs.ACHIEVEMENTS.filter(func(a): return a.has("title"))

func set_title(id: String) -> String:
	if id != "" and (not id in gs.achievements or not gs._achievement_def(id).has("title")):
		return "Bu unvanı henüz kazanmadın."
	data["title"] = id
	_changed()
	return ""

# --- Karaborsa: paralı asker ve asker satışı ---------------------------------------------

func _unit_worth(unit_id: String) -> float:
	var cost: Dictionary = GameData.unit(unit_id).get("cost", {})
	var total := 0.0
	for res in cost:
		total += float(cost[res]) * (1.0 if res == "akce" else float(rules["black_market"]["goods_worth"]))
	return total

## Today's lots: [{"unit", "count", "price", "taken"}]. The same all day, new at midnight.
func lots() -> Array:
	var level: int = gs.building_level(rules["black_market"]["building"])
	if level < 1:
		return []
	var day: String = gs.day_key(gs.now())
	if data["lots_day"] != day:
		data["lots_day"] = day
		data["lots_taken"] = []
	var pool: Array = []
	for unit_id in GameData.units:
		var u := GameData.unit(unit_id)
		if u.get("kind", "") == "land" and u.get("building", "") == "kisla" and int(u.get("min_level", 1)) <= level * 2 + 1:
			pool.append(unit_id)
	pool.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%s" % [gs.game_id, day])
	var out: Array = []
	for i in range(int(rules["black_market"]["lots"])):
		var unit_id: String = pool[rng.randi() % pool.size()]
		pool.erase(unit_id)
		var people := int(rules["black_market"]["people_per_level"]) * level
		var count := maxi(1, floori(people / float(maxi(1, int(GameData.unit(unit_id).get("people", 1))))))
		var price := roundi(_unit_worth(unit_id) * count * float(rules["black_market"]["price_factor"]) / 10.0) * 10
		out.append({"unit": unit_id, "count": count, "price": price, "taken": i in data["lots_taken"]})
		if pool.is_empty():
			break
	return out

func buy_lot(index: int) -> String:
	gs.advance()
	var list := lots()
	if index < 0 or index >= list.size():
		return "Böyle bir teklif yok."
	var lot: Dictionary = list[index]
	if lot["taken"]:
		return "Bu birlik tutuldu, yarın yenisi gelir."
	if gs.amount("akce") < int(lot["price"]):
		return "%s akçe gerekir." % gs.format_amount(int(lot["price"]))
	_pay({"akce": int(lot["price"])})
	data["lots_taken"].append(index)
	var home: Dictionary = gs.units_home()
	home[lot["unit"]] = int(home.get(lot["unit"], 0)) + int(lot["count"])
	_changed()
	gs.army_changed.emit()
	return ""

func sale_price(unit_id: String, n: int) -> int:
	return floori(_unit_worth(unit_id) * n * float(rules["black_market"]["sell_share"]))

func sell_units(unit_id: String, n: int) -> String:
	gs.advance()
	if gs.building_level(rules["black_market"]["building"]) < 1:
		return "Bu şehirde Karaborsa yok."
	var why := _take_units(unit_id, n)
	if why == "":
		gs.resources["akce"] += float(sale_price(unit_id, n))
		_changed()
		gs.army_changed.emit()
	return why

## Terhis: soldiers go back to the people, as far as the city has room.
func dismiss_units(unit_id: String, n: int) -> String:
	gs.advance()
	var why := _take_units(unit_id, n)
	if why == "":
		var people := n * int(GameData.unit(unit_id).get("people", 1))
		gs.population = maxf(gs.population, minf(gs.population + people, gs.housing_cap()))
		_changed()
		gs.army_changed.emit()
	return why

func _take_units(unit_id: String, n: int) -> String:
	var home: Dictionary = gs.units_home()
	if n <= 0 or int(home.get(unit_id, 0)) < n:
		return "Garnizonda bu kadar birlik yok."
	home[unit_id] = int(home[unit_id]) - n
	if int(home[unit_id]) <= 0:
		home.erase(unit_id)
	return ""

# --- Düzenli seferler --------------------------------------------------------------------

func max_routes() -> int:
	var best := 0
	for i in range(gs.cities.size()):
		best = maxi(best, gs.building_level("iskele", i))
	if best < 1:
		return 0
	return mini(int(rules["routes"]["max"]), int(rules["routes"]["base"]) + floori(best / float(rules["routes"]["iskele_levels_per_route"])))

func check_route(to_index: int, res: String, amount: int, hours: int) -> String:
	if gs.cities.size() < 2:
		return "Düzenli sefer için ikinci bir şehir gerekir."
	if to_index < 0 or to_index >= gs.cities.size() or to_index == gs.current:
		return "Başka bir şehrini seç."
	if not gs.resources.has(res) or amount <= 0:
		return "Mal ve miktar seç."
	if not hours in rules["routes"]["hours"].map(func(h): return int(h)):
		return "Bu aralık yok."
	if data["routes"].size() >= max_routes():
		return "En çok %d düzenli sefer. İskele büyüdükçe artar." % max_routes()
	return ""

## The first ship sails at once, then every `hours`.
func add_route(to_index: int, res: String, amount: int, hours: int) -> String:
	gs.advance()
	var why := check_route(to_index, res, amount, hours)
	if why != "":
		return why
	data["routes"].append({"id": data["next_route"], "from": gs.city["id"], "to": gs.cities[to_index]["id"], "res": res,
		"amount": amount, "hours": hours, "next": gs.last_tick, "note": ""})
	data["next_route"] += 1
	_run_routes(gs.last_tick)
	_changed()
	return ""

func remove_route(id: int) -> bool:
	for r in data["routes"]:
		if int(r["id"]) == id:
			data["routes"].erase(r)
			_changed()
			return true
	return false

func _run_routes(t: float) -> void:
	var sailed := false
	for r in data["routes"].duplicate():
		if float(r["next"]) > t:
			continue
		var from: int = gs.city_index(r["from"])
		var to: int = gs.city_index(r["to"])
		if from < 0 or to < 0:
			data["routes"].erase(r)
			continue
		r["note"] = gs.with_city(from, _sail.bind(r, to, t))
		sailed = sailed or r["note"] == ""
		while float(r["next"]) <= t:
			r["next"] = float(r["next"]) + int(r["hours"]) * 3600.0
		gs._dirty = true
	if sailed:
		gs.resources_changed.emit()
		gs.missions_changed.emit()

## Sends what the store holds, up to the route's amount.
func _sail(r: Dictionary, to: int, t: float) -> String:
	var cargo := {r["res"]: mini(int(r["amount"]), gs.amount(r["res"]))}
	match gs.check_transport(to, cargo):
		gs.Mission.OK:
			gs.resources[r["res"]] -= float(cargo[r["res"]])
			var target: Dictionary = gs.cities[to]
			gs._launch("transport", target["island"], target["spot"], cargo, gs.ships_for(cargo), target["id"], t)
			return ""
		gs.Mission.NO_SHIPS:
			return "Boşta şayka yoktu"
		gs.Mission.NO_ACTIONS:
			return "Hamle kalmamıştı"
		gs.Mission.PORT_SHUT:
			return "Liman ablukadaydı"
	return "Depoda mal yoktu"

# --- İnşaat sırası -----------------------------------------------------------------------

func plan(city_id := "") -> Array:
	return data["plans"].get(gs.city.get("id", "") if city_id == "" else city_id, [])

func plan_max() -> int:
	return int(rules["plans"]["berat" if gs.berat_active() else "free"])

## Levels of this plot already waiting in the list.
func planned_levels(plot_id: String) -> int:
	return plan().filter(func(p): return p["plot"] == plot_id).size()

func check_plan(plot_id: String, building_id := "") -> String:
	var here: String = gs.building_of(plot_id)
	if here == "" and not gs.job_for(plot_id).is_empty():
		here = gs.job_for(plot_id)["building"]
	if here == "":
		for p in plan():
			if p["plot"] == plot_id:
				here = p["building"]
	var target := here if here != "" else building_id
	if not GameData.has_building(target) or GameData.plot(plot_id).is_empty():
		return "Buraya sıra eklenemez."
	if here == "":
		if gs.lock_reason(target) != "":
			return gs.lock_reason(target)
		if gs._built_or_queued(target) or plan().any(func(p): return p["building"] == target):
			return "Bu bina zaten var ya da sırada."
	if plan().size() >= plan_max():
		return "Sırada en çok %d iş durur.%s" % [plan_max(), "" if gs.berat_active() else " Hünkâr Beratı ile %d olur." % int(rules["plans"]["berat"])]
	var level: int = gs.level_of(plot_id) + planned_levels(plot_id) + (0 if gs.job_for(plot_id).is_empty() else 1)
	if level >= GameData.max_level(target):
		return "Bina en üst seviyeye çıkacak."
	return ""

func add_plan(plot_id: String, building_id := "") -> String:
	gs.advance()
	var why := check_plan(plot_id, building_id)
	if why != "":
		return why
	var target: String = gs.building_of(plot_id)
	if target == "" and not gs.job_for(plot_id).is_empty():
		target = gs.job_for(plot_id)["building"]
	if target == "":
		for p in plan():
			if p["plot"] == plot_id:
				target = p["building"]
	if target == "":
		target = building_id
	var id: String = gs.city["id"]
	if not data["plans"].has(id):
		data["plans"][id] = []
	data["plans"][id].append({"plot": plot_id, "building": target})
	_run_plans(gs.last_tick)
	_changed()
	return ""

func remove_plan(index: int) -> bool:
	var list := plan()
	if index < 0 or index >= list.size():
		return false
	list.remove_at(index)
	_changed()
	return true

func _run_plans(t: float) -> void:
	var started: Array = []
	for i in range(gs.cities.size()):
		var c: Dictionary = gs.cities[i]
		var list: Array = data["plans"].get(c["id"], [])
		while not list.is_empty() and c["queue"].size() < gs.queue_slots():
			var p: Dictionary = list[0]
			var result: int = gs.with_city(i, gs.check_upgrade.bind(p["plot"], p["building"]))
			if result in [gs.Result.NOT_ENOUGH, gs.Result.BUSY]:
				break
			list.pop_front()
			if result == gs.Result.OK:
				gs.with_city(i, gs.begin_upgrade.bind(p["plot"], p["building"], t))
				if i == gs.current:
					started.append(p["plot"])
			else:
				gs.add_news("kethuda", "%s: sıradaki %s yapılamadı, listeden çıkarıldı." % [c["name"], GameData.building_name(p["building"])], t, i)
			gs._dirty = true
	if not started.is_empty():
		gs.queue_changed.emit()
		for plot_id in started:
			gs.plot_changed.emit(plot_id)
			gs.upgrade_started.emit(plot_id)

# --- Changing a city -----------------------------------------------------------------------

func demolish_refund(plot_id: String) -> Dictionary:
	var out := {}
	var cost := GameData.build_cost(gs.building_of(plot_id), gs.level_of(plot_id))
	for res in cost:
		out[res] = floori(int(cost[res]) * float(rules["demolish_refund"]))
	return out

func check_demolish(plot_id: String) -> String:
	var id: String = gs.building_of(plot_id)
	if id == "" or gs.level_of(plot_id) < 1:
		return "Burada bina yok."
	if id == "divan":
		return "Divan yıkılamaz, şehrin kalbidir."
	if not gs.job_for(plot_id).is_empty():
		return "Önce süren inşaat bitmeli."
	if not gs.training_in(id).is_empty():
		return "Önce süren talim bitmeli."
	if id == "palace" and gs.cities.size() + gs.missions.filter(func(m): return m["kind"] == "colonize").size() >= gs.max_cities():
		return "Saray küçülürse sancakların sahipsiz kalır."
	return ""

## Takes one level off (the last one empties the plot) and gives part of its cost back.
func demolish(plot_id: String) -> String:
	gs.advance()
	var why := check_demolish(plot_id)
	if why != "":
		return why
	var back := demolish_refund(plot_id)
	for res in back:
		gs.resources[res] = gs.resources.get(res, 0.0) + float(back[res])
	var level: int = gs.level_of(plot_id) - 1
	gs.plots[plot_id] = {"building": gs.building_of(plot_id) if level > 0 else "", "level": level}
	if level == 0:
		_drop_plot(plot_id)
	# Fewer desks: scholars and imams above the new limit go back to the people.
	for key in ["ilim", "imam"]:
		gs.workers[key] = mini(int(gs.workers.get(key, 0)), gs.max_workers(key))
	_changed()
	gs.plot_changed.emit(plot_id)
	return ""

func _drop_plot(plot_id: String) -> void:
	data["plans"][gs.city["id"]] = plan().filter(func(p): return p["plot"] != plot_id)
	gs.city["gifts"] = gs.gifts().filter(func(g): return g["plot"] != plot_id)

func move_cost(plot_id: String) -> int:
	return int(rules["move_akce_per_level"]) * gs.level_of(plot_id)

## Empty plots this building could move to.
func move_targets(plot_id: String) -> Array:
	var building: String = gs.building_of(plot_id)
	var out: Array = []
	for p in GameData.plots:
		if p["id"] != plot_id and GameData.fits_plot(building, p["id"]) and gs.building_of(p["id"]) == "" and gs.job_for(p["id"]).is_empty():
			out.append(p["id"])
	return out

func check_move(plot_id: String) -> String:
	if gs.building_of(plot_id) == "":
		return "Burada bina yok."
	if not gs.job_for(plot_id).is_empty():
		return "Önce süren inşaat bitmeli."
	if move_targets(plot_id).is_empty():
		return "Taşınacak boş arsa yok."
	if gs.amount("akce") < move_cost(plot_id):
		return "%s akçe gerekir." % gs.format_amount(move_cost(plot_id))
	return ""

func move_building(plot_id: String, to: String) -> String:
	gs.advance()
	var why := check_move(plot_id)
	if why == "" and not to in move_targets(plot_id):
		why = "Bu arsaya taşınamaz."
	if why != "":
		return why
	_pay({"akce": move_cost(plot_id)})
	gs.plots[to] = gs.plots[plot_id]
	gs.plots[plot_id] = {"building": "", "level": 0}
	for g in gs.gifts():
		if g["plot"] == plot_id:
			g["plot"] = to
	for p in plan():
		if p["plot"] == plot_id:
			p["plot"] = to
	_changed()
	gs.plot_changed.emit(plot_id)
	gs.plot_changed.emit(to)
	gs.gifts_changed.emit()
	return ""

func check_abandon(index: int) -> String:
	if index < 1 or index >= gs.cities.size():
		return "Başkent terk edilemez."
	var id: String = gs.cities[index]["id"]
	if gs.missions.any(func(m): return m.get("from", "") == id or m.get("to", "") == id):
		return "Bu şehrin denizdeki seferleri bitmeli."
	if gs.spies.any(func(s): return s.get("from", "") == id):
		return "Önce bu şehrin hafiyelerini geri çağır."
	if String(gs.forge_job.get("city", "")) == id:
		return "Tophane'deki iş bitmeli."
	var online: Node = gs.get_node_or_null("/root/Online")
	if online and online.is_online():
		return "Sunucuya bağlıyken şehir terk edilemez."
	return ""

func abandon(index: int) -> String:
	gs.advance()
	var why := check_abandon(index)
	if why != "":
		return why
	var gone: Dictionary = gs.cities[index]
	gs.cities.remove_at(index)
	gs.current = 0
	data["plans"].erase(gone["id"])
	data["routes"] = data["routes"].filter(func(r): return r["from"] != gone["id"] and r["to"] != gone["id"])
	# News lines point at cities by number.
	for n in gs.news:
		if int(n.get("city", -1)) == index:
			n["city"] = -1
		elif int(n.get("city", -1)) > index:
			n["city"] = int(n["city"]) - 1
	gs.add_news("kethuda", "%s terk edildi." % gone["name"])
	_changed()
	gs.city_changed.emit()
	return ""

# --- İnziva ---------------------------------------------------------------------------------

func resting() -> bool:
	return float(data["rest_since"]) > 0.0

func rest_left() -> int:
	return maxi(0, ceili(float(data["rest_since"]) + float(rules["rest"]["min_hours"]) * 3600.0 - gs.now()))

func check_rest() -> String:
	if resting():
		return "Zaten inzivadasın."
	if not gs.incoming_attacks().is_empty():
		return "Şehrine saldırı geliyor, şimdi olmaz."
	if range(gs.cities.size()).any(func(i): return gs.siege.occupied(i) or gs.siege.port_shut(i)):
		return "Önce şehrini ve limanını düşmandan kurtar."
	if not gs.missions.is_empty():
		return "Önce bütün gemilerin ve askerlerin dönmeli."
	for key in ["cruise", "convert", "raid"]:
		if not gs.pirate.get(key, {}).is_empty():
			return "Önce korsan işlerin bitmeli."
	return ""

func start_rest() -> String:
	gs.advance()
	var why := check_rest()
	if why != "":
		return why
	data["rest_since"] = gs.now()
	_changed()
	return ""

func end_rest() -> String:
	if not resting():
		return "İnzivada değilsin."
	if rest_left() > 0:
		return "İnziva en az %d saat sürer." % int(rules["rest"]["min_hours"])
	gs.advance()
	var slept: float = gs.now() - float(data["rest_since"])
	data["rest_since"] = 0.0
	# Everything that waits on a clock moves on by the time spent away.
	for r in data["routes"]:
		r["next"] = float(r["next"]) + slept
	for id in data["charity"]:
		data["charity"][id] = float(data["charity"][id]) + slept
	if float(data["order_until"]) > 0.0:
		data["order_until"] = float(data["order_until"]) + slept
	if float(gs.pirate.get("next_attack", 0.0)) > 0.0:
		gs.pirate["next_attack"] = float(gs.pirate["next_attack"]) + slept
	if float(gs.pirate.get("season_start", 0.0)) > 0.0:
		gs.pirate["season_start"] = float(gs.pirate["season_start"]) + slept
	for c in gs.cities:
		if float(c.get("gift_at", 0.0)) > 0.0:
			c["gift_at"] = float(c["gift_at"]) + slept
	_changed()
	return ""

# --- Sıralama: the governors of the world ------------------------------------------------------

## Governors and the player by points: [{"rank", "name", "towns", "points", "me"}].
func ranking() -> Array:
	var by_owner := {}
	var days := maxf(0.0, (gs.now() - gs.created_at) / 86400.0)
	for island_id in GameData.first_island_ids():
		for n in GameData.island_brief(island_id).get("neighbors", []):
			var row: Dictionary = by_owner.get(n["owner"], {"name": n["owner"], "towns": 0, "points": 0, "me": false})
			row["towns"] += 1
			row["points"] += int(n["level"]) * int(rules["rivals"]["points_per_level"]) + floori(int(n["level"]) * float(rules["rivals"]["points_per_level_day"]) * days)
			by_owner[n["owner"]] = row
	var out: Array = by_owner.values()
	out.append({"name": gs.full_name(), "towns": gs.cities.size(), "points": int(gs.score()["total"]), "me": true})
	out.sort_custom(func(a, b): return a["points"] > b["points"] if a["points"] != b["points"] else a["name"] < b["name"])
	for i in range(out.size()):
		out[i]["rank"] = i + 1
	return out
