extends RefCounted
## Founding a sancak and ruling several cities, after the classic island games:
##  - Sancak Nizamı (research) opens the Saray; five sancaks at most, each asking for a
##    greater Saray than the last ("palace_levels") and many times its price ("cost"); the fifth is the work of months;
##  - settlers, timber, akçe and a few şayka leave from the city on screen, and goods for
##    the new town may sail along, as much as its bare store can take, in ships of their own;
##  - the spot is kept from the moment the ships load; the town starts with a Divanhane;
##  - a sancak whose Konağı is great enough can become the capital: the Konağı turns
##    into the Saray and the old Saray is pulled down;
##  - a sancak can be left for good (realm.gd, abandon).
## Numbers: economy.json, "colony".

const STUDY := "sancak_nizami"

var gs: Node

func _init(state: Node) -> void:
	gs = state

func rule(key: String, fallback: Variant = 0) -> Variant:
	return GameData.econ("colony", {}).get(key, fallback)

func people() -> int:
	return int(rule("population", 50))

## The Saray level each sancak asks for, in the order they are founded.
func palace_levels() -> Array:
	return rule("palace_levels", [1])

func most_colonies() -> int:
	return palace_levels().size()

## Sancaks a Saray of this level can hold.
func held_by(palace_level: int) -> int:
	return palace_levels().filter(func(need): return palace_level >= int(need)).size()

## Sancaks founded or on their way.
func colonies() -> int:
	return maxi(0, gs.cities.size() - 1) + on_the_way()

## The Saray level the next sancak asks for, 0 when no more can be founded.
func next_palace() -> int:
	return int(palace_levels()[colonies()]) if colonies() < most_colonies() else 0

## Price of the next sancak: every one costs many times the one before (`cost`: a price per sancak).
func cost(nth := -1) -> Dictionary:
	var out := {}
	var step := mini(colonies() if nth < 0 else nth, most_colonies() - 1)
	for res in rule("cost", {}):
		out[res] = int(rule("cost", {})[res][step])
	return out

## Ships that settlers and their goods need.
func ships_needed(cargo := {}) -> int:
	return int(rule("ships", 1)) + gs.ships_for(cargo)

## How much of each good the bare store of a new town holds.
func store_room() -> int:
	return int(float(GameData.econ("base_storage", 1500)) * (1.0 + gs.bonus("storage_pct") / 100.0))

## The most of a good that can sail along: what is left after the price, what the new store takes.
func most_cargo(res: String) -> int:
	return maxi(0, mini(gs.amount(res) - int(cost().get(res, 0)), store_room() - int(rule("stock", {}).get(res, 0))))

func on_the_way() -> int:
	return gs.missions.filter(func(m): return m["kind"] == "colonize" and m["phase"] == "out").size()

func idle_people() -> int:
	return maxi(0, floori(gs.population) - gs.total_workers())

func free_spots(island_id: String) -> Array:
	return GameData.island_data(island_id).get("spots", []).filter(func(s): return not taken(island_id, s["id"])).map(func(s): return s["id"])

func taken(island_id: String, spot: String) -> bool:
	if not gs.city_at(island_id, spot).is_empty() or gs._remote_taken(island_id, spot) or gs.goc.holds(island_id, spot):
		return true
	if GameData.island_data(island_id).get("neighbors", []).any(func(n): return n["spot"] == spot):
		return true
	return gs.missions.any(func(m): return m["kind"] == "colonize" and m["phase"] == "out" and m["island"] == island_id and m["spot"] == spot)

## Everything a new sancak needs, for the list on the page:
## [{"id", "name", "have", "need", "ok"}], in the order a player gets to them.
func needs(cargo := {}) -> Array:
	var out: Array = []
	var add := func(id: String, name: String, have: int, need: int) -> void:
		out.append({"id": id, "name": name, "have": have, "need": need, "ok": have >= need})
	add.call("study", "%s araştırması" % GameData.research_def(STUDY).get("name", ""), int(gs.has_research(STUDY)), 1)
	add.call("palace", "Payitaht Sarayı seviyesi", gs.building_level("palace", 0), next_palace() if next_palace() > 0 else 99)
	add.call("ships", "Boşta şayka", gs.ships_free(), ships_needed(cargo))
	add.call("people", "İşsiz halk", idle_people(), people())
	for res in cost():
		add.call(res, GameData.resource_name(res), gs.amount(res), int(cost()[res]) + int(cargo.get(res, 0)))
	add.call("actions", "Hamle", gs.actions_free(), 1)
	return out

func check(island_id: String, spot: String, cargo := {}) -> int:
	var isl := GameData.island_data(island_id)
	if isl.is_empty() or not isl["spots"].any(func(s): return s["id"] == spot):
		return gs.Mission.BAD_TARGET
	if taken(island_id, spot):
		return gs.Mission.SPOT_TAKEN
	if gs.yurt.reserved(island_id):
		return gs.Mission.RESERVED
	if gs.siege.gate("colonize") != gs.Mission.OK:
		return gs.siege.gate("colonize")
	if gs.building_level("palace", 0) < 1:
		return gs.Mission.NO_PALACE
	if gs.cities.size() + on_the_way() >= gs.max_cities():
		return gs.Mission.MAX_CITIES
	if idle_people() < people():
		return gs.Mission.NO_POPULATION
	var bill := cost().duplicate()
	for res in cargo:
		if int(cargo[res]) < 0 or not res in GameData.econ("resources", []) or res == "akce":
			return gs.Mission.BAD_TARGET
		bill[res] = int(bill.get(res, 0)) + int(cargo[res])
		if int(cargo[res]) > store_room() - int(rule("stock", {}).get(res, 0)):
			return gs.Mission.TOO_MUCH
	if not gs.can_afford(bill):
		return gs.Mission.NOT_ENOUGH
	if gs.ships_free() < ships_needed(cargo):
		return gs.Mission.NO_SHIPS
	if gs.actions_free() <= 0:
		return gs.Mission.NO_ACTIONS
	return gs.Mission.OK

## A name no other city of the player carries.
func default_name(island_id: String) -> String:
	var isle := String(GameData.island_data(island_id).get("name", "Yeni")).replace(" Adası", "").replace(" Ada", "")
	var base := "%s Sancağı" % isle.left(gs.NAME_MAX - 11)
	var name := base
	var n := 2
	while gs.cities.any(func(c): return c["name"] == name):
		name = "%s %d" % [base, n]
		n += 1
	return name

## The settlers leave. city_id: an id from reserve_city_id() when the spot was claimed online first.
func sail(island_id: String, spot: String, cargo := {}, city_name := "", city_id := "") -> int:
	gs.advance()
	var goods := {}
	for res in cargo:
		if int(cargo[res]) != 0:
			goods[res] = int(cargo[res])
	var result := check(island_id, spot, goods)
	if result != gs.Mission.OK:
		return result
	var price := cost()
	for bill in [price, goods]:
		for res in bill:
			gs.resources[res] -= float(bill[res])
	gs.population -= float(people())
	gs._launch("colonize", island_id, spot, goods, ships_needed(goods), "")
	var m: Dictionary = gs.missions[-1]
	m["bill"] = price
	m["city_id"] = city_id if city_id != "" else gs.reserve_city_id()
	m["name"] = gs._clean_name(city_name)
	return gs.Mission.OK

## The ships are there. If the spot is no longer free everything sails home again.
func land(m: Dictionary) -> void:
	if not gs.city_at(m["island"], m["spot"]).is_empty():
		m["turned"] = true
		m["people"] = people()
		var paid: Dictionary = m.get("bill", cost(0))
		for res in paid:
			m["cargo"][res] = int(m["cargo"].get(res, 0)) + int(paid[res])
		gs.add_news("kethuda", "Yerleşim yeri doluydu, yerleşimciler dönüyor.", float(m["arrive"]))
		return
	var name := String(m.get("name", ""))
	if name == "" or gs.cities.any(func(c): return c["name"] == name):
		name = default_name(m["island"])
	var c: Dictionary = gs._make_city(name, m["island"], m["spot"])
	if String(m.get("city_id", "")) != "":
		c["id"] = m["city_id"]
	c["population"] = float(people())
	for goods in [rule("stock", {}), m["cargo"]]:
		for res in goods:
			c["resources"][res] = float(c["resources"].get(res, 0.0)) + float(goods[res])
	m["cargo"] = {}
	gs.cities.append(c)
	gs.add_news("kethuda", "%s kuruldu. İlk iş: Sancakbeyi Konağı, İskele ve Ambar." % name, float(m["arrive"]), gs.cities.size() - 1)

# --- Where to settle ------------------------------------------------------------------------

## Luxury goods some city of the player already digs.
func own_goods() -> Array:
	var out: Array = []
	for c in gs.cities:
		for res in gs.island_resources(c["island"]):
			if res != "kereste" and not res in out:
				out.append(res)
	return out

## The nearest islands with room, `each` for every luxury good, goods the player lacks first:
## [{"island", "resource", "spots", "seconds", "new"}]
func places(each := 1) -> Array:
	var here: String = gs.city["island"]
	var ids: Array = GameData.island_ids().duplicate()
	var far := {}
	for id in ids:
		far[id] = GameData.island_distance(here, id)
	ids.sort_custom(func(a, b): return far[a] < far[b] if far[a] != far[b] else a < b)
	var mine := own_goods()
	var want: Array = GameData.econ("resources", []).filter(func(r): return not r in ["akce", "kereste"])
	var found := {}
	for id in ids:
		var res: String = GameData.island_brief(id).get("resource", "")
		if not res in want or found.get(res, []).size() >= each or gs.yurt.reserved(id):
			continue
		var spots := free_spots(id)
		if spots.is_empty():
			continue
		if not found.has(res):
			found[res] = []
		found[res].append({"island": id, "resource": res, "spots": spots, "seconds": gs.travel_seconds(here, id), "new": not res in mine})
		if want.all(func(r): return found.get(r, []).size() >= each):
			break
	var out: Array = []
	for fresh in [true, false]:
		for res in want:
			out.append_array(found.get(res, []).filter(func(p): return p["new"] == fresh))
	return out

# --- A new capital --------------------------------------------------------------------------

func seat_cost() -> Dictionary:
	return rule("capital_cost", {})

## Why the city on screen cannot become the capital, or "".
func check_seat() -> String:
	if gs.is_capital():
		return "Burası zaten başkent."
	var seat: String = gs.plot_with("sancakbeyi_konagi")
	var level: int = gs.building_level("sancakbeyi_konagi")
	if level < 1:
		return "Önce burada Sancakbeyi Konağı kur."
	if not gs.job_for(seat).is_empty():
		return "Önce konağın inşaatı bitmeli."
	var needed: int = gs.cities.size() - 1 + on_the_way()
	if level < needed:
		return "Konak en az %d. seviye olmalı: başkent konağı sancak sayından küçük kalamaz." % needed
	if gs.with_city(0, func(): return gs.plot_with("palace") != "" and not gs.job_for(gs.plot_with("palace")).is_empty()):
		return "Önce eski Saray'ın inşaatı bitmeli."
	if gs.siege.occupied() or gs.siege.occupied(0):
		return "İşgal altındayken başkent taşınamaz."
	if not gs.can_afford(seat_cost()):
		return "%s akçe gerekir." % gs.format_amount(int(seat_cost().get("akce", 0)))
	return ""

## The city on screen becomes the capital: its Konağı turns into the Saray, the old Saray is gone.
func take_seat() -> String:
	gs.advance()
	var why := check_seat()
	if why != "":
		return why
	for res in seat_cost():
		gs.resources[res] -= float(seat_cost()[res])
	var at: int = gs.current
	var plot: String = gs.plot_with("sancakbeyi_konagi")
	gs.plots[plot]["building"] = "palace"
	var old: Dictionary = gs.cities[0]
	for p in old["plots"]:
		if old["plots"][p]["building"] == "palace":
			old["plots"][p] = {"building": "", "level": 0}
			old["gifts"] = old["gifts"].filter(func(g): return g["plot"] != p)
	# Lists that would raise the lost Saray or the Konağı that is one no more.
	var plans: Dictionary = gs.realm.data["plans"]
	for pair in [[old["id"], "palace"], [gs.city["id"], "sancakbeyi_konagi"]]:
		if plans.has(pair[0]):
			plans[pair[0]] = plans[pair[0]].filter(func(p): return p["building"] != pair[1])
	# The capital always stands first.
	var town: Dictionary = gs.cities[at]
	gs.cities.remove_at(at)
	gs.cities.insert(0, town)
	gs.current = 0
	renumber_news(func(i: int): return 0 if i == at else i + 1 if i < at else i)
	gs.add_news("kethuda", "Payitaht %s oldu. %s artık bir sancak; oraya Sancakbeyi Konağı kur." % [town["name"], old["name"]])
	gs._emit_all()
	gs.city_changed.emit()
	gs.realm._changed()
	return ""

## News lines point at cities by number.
func renumber_news(to: Callable) -> void:
	for n in gs.news:
		if int(n.get("city", -1)) >= 0:
			n["city"] = to.call(int(n["city"]))
