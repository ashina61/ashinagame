extends RefCounted
## The rulers' market in the Bedesten: everyone puts his goods up at his own price and takes
## what others put up. With the server on the sellers are real players (scripts/net/social.gd,
## supabase market_offers); without it they are the governors of the islands. One set of calls
## for the page: offers, mine, post, take, cancel. Numbers: data/pazar.json.
##
## Offline a taken offer sails like a swap between allies: our ships carry the price there and
## bring the goods home. Our own offer leaves the stores at once; a governor takes it sooner the
## better its price is, and what nobody wants comes back after three days.

const GOODS := ["kereste", "mermer", "kahve", "cini", "guherchile"]

var gs: Node
var rules: Dictionary = {}

func _init(state: Node) -> void:
	gs = state
	rules = GameData.pazar

func remote() -> bool:
	return Social.is_open("market")

## {"mine": [...], "taken": {offer id: until}, "next": id}; kept in the save.
func fresh() -> Dictionary:
	return {"mine": [], "taken": {}, "next": 1}

func read(raw: Variant) -> Dictionary:
	var out := fresh()
	if not raw is Dictionary:
		return out
	out["next"] = maxi(1, int(raw.get("next", 1)))
	if raw.get("taken") is Dictionary:
		out["taken"] = raw["taken"].duplicate()
	if raw.get("mine") is Array:
		for o in raw["mine"]:
			if o is Dictionary and _known(o) and out["mine"].size() < int(rules["mine_max"]):
				out["mine"].append({"id": int(o.get("id", 0)), "give_res": o["give_res"], "give_amount": int(o["give_amount"]), "want_res": o["want_res"],
					"want_amount": int(o["want_amount"]), "city": String(o.get("city", "")), "at": float(o.get("at", 0.0)),
					"sold_at": float(o.get("sold_at", 0.0)), "until": float(o.get("until", 0.0)), "by": String(o.get("by", ""))})
	return out

static func _known(o: Dictionary) -> bool:
	return (o.get("give_res") in GOODS or o.get("give_res") == "akce") and (o.get("want_res") in GOODS or o.get("want_res") == "akce") \
		and o["give_res"] != o["want_res"] and int(o.get("give_amount", 0)) > 0 and int(o.get("want_amount", 0)) > 0

## What an amount is worth in akçe by the merchant's list.
func value(res: String, n: int) -> float:
	return float(n) * (1.0 if res == "akce" else float(gs.buy_price(res)))

## The price asked against what is given: 0.5 is a gift to the buyer, 1 even.
func ratio(give: String, give_n: int, want: String, want_n: int) -> float:
	return value(want, want_n) / maxf(1.0, value(give, give_n))

# --- Others' offers ----------------------------------------------------------------

## Open offers, the best bargain first: [{id, owner, island, give_res, give_amount, want_res, want_amount, until}].
## `want` keeps those that give one good.
func offers(want := "") -> Array:
	var out: Array = []
	if remote():
		out = (await Social.market_list()).filter(func(o): return not o["mine"])
	else:
		out = stalls()
	if want != "":
		out = out.filter(func(o): return o["give_res"] == want)
	out.sort_custom(func(a, b): return ratio(a["give_res"], a["give_amount"], a["want_res"], a["want_amount"]) < ratio(b["give_res"], b["give_amount"], b["want_res"], b["want_amount"]))
	return out

## The governors' offers of the hour: each stall of the market has a tenant for a while, always the
## same for the same game and time, so nothing has to be kept but what was taken.
func stalls() -> Array:
	var out: Array = []
	var near := _sellers()
	if near.is_empty():
		return out
	var t: float = gs.now()
	var hours: Array = rules["stall_hours"]
	for id in gs.pazar["taken"].keys():
		if float(gs.pazar["taken"][id]) < t:
			gs.pazar["taken"].erase(id)
	for k in int(rules["stalls"]):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s:tezgah:%d" % [gs.game_id, k])
		var stay := roundf(rng.randf_range(float(hours[0]), float(hours[1]))) * 3600.0
		var turn := floori((t + rng.randf() * stay) / stay)
		rng.seed = hash("%s:tezgah:%d:%d" % [gs.game_id, k, turn])
		var who: Dictionary = near[rng.randi() % near.size()]
		var id := "%d:%d" % [k, turn]
		if gs.pazar["taken"].has(id):
			continue
		var own: String = GameData.island_brief(who["island"]).get("resource", "mermer")
		var good: String = own if rng.randf() < 0.55 else "kereste" if rng.randf() < 0.5 else GOODS[rng.randi() % GOODS.size()]
		var other: String = GOODS[rng.randi() % GOODS.size()]
		var size: Array = rules["town_units"]
		var n := maxi(50, roundi(who["level"] * rng.randf_range(float(size[0]), float(size[1])) / 50.0) * 50)
		var o := {"id": id, "owner": who["owner"], "island": who["island"], "spot": who["spot"], "city": who["city"], "mine": false,
			"until": (turn + 1) * stay - _part(k, stay)}
		var kind := rng.randf()
		if kind < 0.55 or other == good:
			o.merge({"give_res": good, "give_amount": n, "want_res": "akce", "want_amount": ceili(value(good, n) * _between(rng, "ask"))})
		elif kind < 0.8:
			o.merge({"give_res": "akce", "give_amount": ceili(value(other, n) * _between(rng, "bid")), "want_res": other, "want_amount": n})
		else:
			o.merge({"give_res": good, "give_amount": n, "want_res": other, "want_amount": maxi(1, roundi(value(good, n) * _between(rng, "barter") / gs.buy_price(other)))})
		out.append(o)
	return out

func _part(k: int, stay: float) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:tezgah:%d" % [gs.game_id, k])
	rng.randf_range(0.0, 1.0)
	return rng.randf() * stay

func _between(rng: RandomNumberGenerator, key: String) -> float:
	return rng.randf_range(float(rules[key][0]), float(rules[key][1]))

## Governors within a day's reach, no enemies.
func _sellers() -> Array:
	var out: Array = []
	var here: String = gs.city.get("island", "")
	for isl in GameData.world.get("islands", []):
		if GameData.island_distance(here, isl["id"]) > 7.0:
			continue
		for n in isl.get("neighbors", []):
			if gs.grudge_left(n["owner"]) <= 0:
				out.append({"owner": n["owner"], "island": isl["id"], "spot": n["spot"], "city": n["city"], "level": int(n["level"])})
	return out

## Ships that carry the goods of an offer there and back; akçe takes no room beside them.
func ships_of(o: Dictionary) -> int:
	var most := 1
	for side in ["give", "want"]:
		if o[side + "_res"] != "akce":
			most = maxi(most, gs.ships_for({o[side + "_res"]: o[side + "_amount"]}))
	return most

func check_take(o: Dictionary) -> String:
	if gs.market_limit() < 1:
		return "Pazar için Bedesten kur."
	if gs.amount(o["want_res"]) < int(o["want_amount"]):
		return "Elinde o kadar %s yok." % GameData.resource_name(o["want_res"]).to_lower()
	if gs.siege.port_shut():
		return "Limanın düşman elinde."
	if remote():
		return ""
	if ships_of(o) > gs.ships_free():
		return "%d boş şayka gerekir." % ships_of(o)
	return "" if gs.actions_free() > 0 else "Hamlen kalmadı."

func take(o: Dictionary) -> String:
	gs.advance()
	var why := check_take(o)
	if why != "":
		return why
	if remote():
		return await Social.market_take(o)
	if not stalls().any(func(x): return x["id"] == o["id"]):
		return "Bu teklifi başkası aldı."
	gs.resources[o["want_res"]] = float(gs.resources[o["want_res"]]) - int(o["want_amount"])
	gs._launch("swap", o["island"], o["spot"], {o["want_res"]: int(o["want_amount"])}, ships_of(o), "")
	gs.missions[-1]["want"] = o["give_res"]
	gs.missions[-1]["want_n"] = int(o["give_amount"])
	gs.pazar["taken"][o["id"]] = float(o["until"])
	gs._count("trades")
	return ""

# --- Our offers ---------------------------------------------------------------------

func mine() -> Array:
	if remote():
		return (await Social.market_list()).filter(func(o): return o["mine"])
	return gs.pazar["mine"]

## The largest amount one offer may give, by the Bedesten; akçe by its worth.
func most(give: String) -> int:
	return gs.market_limit() * int(rules["per_limit"]) * (4 if give == "akce" else 1)

func check_post(give: String, give_n: int, want: String, want_n: int, open: int) -> String:
	if gs.market_limit() < 1:
		return "Pazar için Bedesten kur."
	if give == want or not _known({"give_res": give, "give_amount": give_n, "want_res": want, "want_amount": want_n}):
		return "İki ayrı mal ve miktar seç."
	if open >= int(rules["mine_max"]):
		return "Aynı anda en fazla %d teklif verebilirsin." % int(rules["mine_max"])
	if gs.amount(give) < give_n:
		return "Elinde o kadar %s yok." % GameData.resource_name(give).to_lower()
	if give_n > most(give):
		return "Bedesten'in bir teklifte en çok %s birim kaldırır." % gs.format_amount(most(give))
	var r := ratio(give, give_n, want, want_n)
	if r > float(rules["price_most"]) or r < 1.0 / float(rules["price_most"]):
		return "Bu fiyat pazar ederinden çok uzak."
	return "Limanın düşman elinde." if gs.siege.port_shut() else ""

## Hours until a governor takes an offer at this price, 0 when none would.
func hours_to_sell(give: String, give_n: int, want: String, want_n: int) -> float:
	var cap := float(rules["cap"]["buy" if give == "akce" else "sell" if want == "akce" else "barter"])
	var r := ratio(give, give_n, want, want_n) / cap
	return 0.0 if r > 1.0 else lerpf(float(rules["sell_hours"][0]), float(rules["sell_hours"][1]), pow(r, 4.0))

func post(give: String, give_n: int, want: String, want_n: int) -> String:
	gs.advance()
	var why := check_post(give, give_n, want, want_n, (await mine()).size())
	if why != "":
		return why
	if remote():
		return await Social.market_post(give, give_n, want, want_n)
	var t: float = gs.now()
	var id := int(gs.pazar["next"])
	gs.pazar["next"] = id + 1
	var hours := hours_to_sell(give, give_n, want, want_n)
	var near := _sellers()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:satis:%d" % [gs.game_id, id])
	var by := "" if near.is_empty() else String(near[rng.randi() % near.size()]["owner"])
	gs.resources[give] = float(gs.resources[give]) - give_n
	gs.pazar["mine"].append({"id": id, "give_res": give, "give_amount": give_n, "want_res": want, "want_amount": want_n, "city": gs.city["id"], "at": t,
		"sold_at": t + hours * rng.randf_range(0.7, 1.3) * 3600.0 if hours > 0.0 and by != "" else 0.0, "until": t + float(rules["days"]) * 86400.0, "by": by})
	gs._dirty = true
	gs.resources_changed.emit()
	return ""

func cancel(id: int) -> String:
	if remote():
		return await Social.market_cancel(id)
	for o in gs.pazar["mine"]:
		if o["id"] == id:
			gs.pazar["mine"].erase(o)
			_store(o, o["give_res"], o["give_amount"])
			gs.resources_changed.emit()
			return ""
	return "Bu teklif artık yok."

func _store(o: Dictionary, res: String, n: int) -> int:
	var i: int = maxi(0, gs.city_index(o["city"]))
	gs.cities[i]["resources"][res] = float(gs.cities[i]["resources"].get(res, 0.0)) + n
	gs._dirty = true
	return i

func next_event(t: float) -> float:
	var next := INF
	for o in gs.pazar["mine"]:
		next = minf(next, maxf(t, float(o["sold_at"]) if float(o["sold_at"]) > 0.0 else float(o["until"])))
	return next

func tick(t: float) -> void:
	for o in gs.pazar["mine"].duplicate():
		if float(o["sold_at"]) > 0.0 and float(o["sold_at"]) <= t:
			gs.pazar["mine"].erase(o)
			var i := _store(o, o["want_res"], o["want_amount"])
			gs._count("trades")
			gs.add_news("kethuda", "Pazarda satıldı: %s, %s %s karşılığında %s %s verdi." % [o["by"], gs.format_amount(o["give_amount"]), GameData.resource_name(o["give_res"]).to_lower(),
				gs.format_amount(o["want_amount"]), GameData.resource_name(o["want_res"]).to_lower()], t, i)
		elif float(o["until"]) <= t:
			gs.pazar["mine"].erase(o)
			var i := _store(o, o["give_res"], o["give_amount"])
			gs.add_news("kethuda", "Pazar teklifine alıcı çıkmadı: %s %s ambara döndü." % [gs.format_amount(o["give_amount"]), GameData.resource_name(o["give_res"]).to_lower()], t, i)
