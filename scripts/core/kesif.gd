extends RefCounted
## What a player can look forward to and what he can do while he waits. Pure reads of GameState:
## openings() is the road of the Divanhane, with the levels taken from the data of each part;
## tip() is one thing to do now that he has not tried yet, never more than one.

const ORDER := ["", "İlk", "İkinci", "Üçüncü", "Dördüncü", "Beşinci"]

# --- The road of the Divanhane ------------------------------------------------------------

## All that the Divanhane of the capital opens, lowest level first:
## [{"level", "icon", "name", "text", "go"}]. The first of a level is its greatest.
static func openings(gs: Node) -> Array:
	var out: Array = []
	var land: Dictionary = gs.campaign.land(0)
	out.append({"level": int(gs.campaign.rules["divan"]), "icon": "sancak", "name": "Fetih seferleri", "text": "%s yolunda hedef hedef ilerle, diyarı al." % land["name"], "go": "conquest"})
	var slots: Array = gs.pashas.rules["slots"]
	for i in slots.size():
		out.append({"level": int(slots[i]), "icon": "harp", "name": "%s paşa yeri" % ORDER[mini(i + 1, ORDER.size() - 1)],
			"text": "Yer açılır; paşa, istediği işler yapılınca gelir." if i == 0 else "Divanında bir paşaya daha yer olur.", "go": "pashas"})
	var per := int(GameData.econ("actions", {}).get("divan_levels_per_point", 4))
	for level in range(per, GameData.max_level("divan") + 1, per):
		out.append({"level": level, "icon": "seferler", "name": "Bir hamle daha", "text": "Aynı anda bir sefer daha gönderirsin.", "go": "missions"})
	for g in gs.realm.rules.get("guilds", {}).get("list", []):
		out.append({"level": int(g.get("divan", 1)), "icon": "artis", "name": "%s loncası" % g["name"], "text": "Himmet verirsen bütün şehirlerine yarar.", "go": "guilds"})
	var n := 0
	for o in out:   # keeps the order of those that share a level
		o["nth"] = n
		n += 1
	out.sort_custom(func(a, b): return a["level"] < b["level"] or a["level"] == b["level"] and a["nth"] < b["nth"])
	return out

static func at_level(gs: Node, level: int) -> Array:
	return openings(gs).filter(func(o): return o["level"] == level)

## The next levels that open something: [[opening, ...], ...], empty at the end of the road.
static func ahead(gs: Node, most := 2) -> Array:
	var out: Array = []
	for o in openings(gs):
		if o["level"] <= gs.building_level("divan", 0):
			continue
		if not out.is_empty() and out[-1][0]["level"] == o["level"]:
			out[-1].append(o)
		elif out.size() < most:
			out.append([o])
		else:
			break
	return out

# --- The bags of the people ---------------------------------------------------------------------

## Seconds until the next bag of this town, 0 when it can carry no more.
static func next_gift(gs: Node) -> int:
	if gs._bags(gs.gifts()) >= gs.gift_max():
		return 0
	return maxi(1, ceili(float(gs.city.get("gift_at", 0.0)) - gs.now()))

## The plot of a bag that waits here, or "".
static func gift_plot(gs: Node) -> String:
	var bags: Array = gs.gifts().filter(func(g): return g["res"] != gs.CHEST) + gs.gifts()
	return "" if bags.is_empty() else String(bags[0]["plot"])

# --- While he waits -----------------------------------------------------------------------------

## Whether the Vezir's advice is on its way and asks nothing more of the player now.
static func waits(gs: Node) -> bool:
	var q: Dictionary = gs.current_quest()
	if q.is_empty() or gs.quest_done():
		return false
	var goal: Dictionary = q.get("goal", {})
	match goal.get("type", ""):
		"gifts":
			return gs.gifts().is_empty()
		"units":
			return gs.cities.any(func(c): return c["training"].any(func(b): return GameData.unit(b["unit"]).get("kind", "") == goal.get("kind", "land")))
		"building":
			if gs.cities.any(func(c): return c["queue"].any(func(j): return j["building"] == goal["building"])):
				return true
			var plot: String = gs.plot_with(goal["building"])
			return plot != "" and gs.check_upgrade(plot) in [gs.Result.BUSY, gs.Result.NOT_ENOUGH]
	return false

## One thing worth a look, or {}: {"id", "stamp", "who", "name", "text", "go"}. What he has done or
## put off is not said again; a stamp that changes (another free place, a new week) may be.
static func tip(gs: Node) -> Dictionary:
	if gs.tutor_step() >= 0:
		return {}
	for t in _tips(gs):
		if int(gs.stats.get("tip_" + t["id"], 0)) != int(t["stamp"]):
			return t
	return {}

static func put_by(gs: Node, t: Dictionary) -> void:
	gs.stats["tip_" + t["id"]] = int(t["stamp"])
	gs._dirty = true

static func _tips(gs: Node) -> Array:
	var out: Array = []
	var say := func(id: String, stamp: int, who: String, name: String, text: String, go: String, town := -1) -> void:
		out.append({"id": id, "stamp": stamp, "who": who, "name": name, "text": text, "go": go, "city": town})
	if gs.stats.has("practice_asked") and int(gs.stats.get("practice", 0)) == 0 and int(gs.stats.get("raids_won", 0)) == 0:
		say.call("talim", 1, "serasker", "Kayıpsız talim akını", "Dilersen ödünç birliklerle bir talim yapalım. Ordundan kimse eksilmez.", "practice")
	if gs.building_level("medrese") > 0 and GameData.research.any(func(r): return gs.check_research(r["id"]) == gs.Research.OK):
		say.call("ilim", gs.researched.size() + 1, "muderris", "Yeni araştırma", "Yeterli ilmimiz var. Hangi alanda ilerleyelim?", "medrese")
	var war: RefCounted = gs.campaign
	var free: bool = not gs.realm.resting()
	if free and war.open() and war.front() == 0 and war.wait_left() == 0 and not gs.siege.occupied(gs.current):
		say.call("fetih", 1, "serasker", "%s yolu" % war.land(0)["name"], "%s yolunda kervanlar yağmalanıyor. İlk seferin güzergâhına bakalım." % war.land(0)["name"], "conquest")
	var court: RefCounted = gs.pashas
	if court.slots() > court.list.size() and court.seeking == "" and court.rules["who"].keys().any(func(id): return court.check_seek(id) == ""):
		say.call("pasa", court.list.size() + 1, "serasker", "Paşa adayları", "Divanında bir paşaya yer var. Önce kimin gönlünü kazanacağımıza bakalım.", "pashas")
	if gs.building_level("tersane") > 0 and not _has_warship(gs):
		say.call("gemi", 1, "serasker", "İlk savaş gemisi", "Tersanemiz hazır. İlk savaş gemisi için gerekenlere bakalım.", "tersane")
	var port := _fleet_town(gs)
	if free and port >= 0 and gs.patrol.open() and gs.patrol.wait_left() == 0 and int(gs.patrol.data["won"]) == 0:
		var where: String = "" if port == gs.current else "%s limanındaki filo hazır. " % gs.cities[port]["name"]
		say.call("devriye", 2, "serasker", "Ufuktaki yelkenler", where + "Ufukta üç filo göründü. Birine yönelirsek ötekiler kaçar.", "patrol", port)
	if gs.cities.size() + gs.settle.on_the_way() < gs.max_cities() and gs.settle.needs().all(func(n): return n["ok"]):
		say.call("sancak", gs.cities.size(), "kethuda", "Yeni sancak", "Yeni bir şehir kurabilecek durumdayız. Uygun adalara bakalım.", "places")
	var al: Node = gs.get_node_or_null("/root/Alliance")
	if al != null and not al.mine().is_empty() and not al.did_share(gs.week_number()):
		say.call("ittifak", gs.week_number(), "reisulkuttap", "İttifakın bu haftaki işleri", "Bu hafta ittifakına henüz el vermedin. Görevlere bakalım mı?", "deeds")
	return out

## The town whose fleet could sail to battle this minute, this one first; -1: none.
static func _fleet_town(gs: Node) -> int:
	for i in [gs.current] + range(gs.cities.size()):
		var fleet := {}
		for id in gs.cities[i]["units"]:
			if GameData.unit(id).get("kind", "") == "sea" and int(gs.cities[i]["units"][id]) > 0:
				fleet[id] = int(gs.cities[i]["units"][id])
		if not fleet.is_empty() and gs.Battle.can_fight(fleet) and not gs.siege.occupied(i) and not gs.siege.port_shut(i):
			return i
	return -1

## Any warship at all: at home, away or still on the slips.
static func _has_warship(gs: Node) -> bool:
	var ship := func(id: String) -> bool: return GameData.unit(id).get("kind", "") == "sea"
	return gs.missions.any(func(m): return not m.get("fleet", {}).is_empty()) or gs.cities.any(func(c):
		return c["units"].keys().any(func(id): return ship.call(id) and int(c["units"][id]) > 0) or c["training"].any(func(b): return ship.call(b["unit"])))
