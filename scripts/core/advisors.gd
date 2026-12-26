extends RefCounted
## The four advisors read the empire and say what needs the player now.
## Each warning: {"text", "urgent": bool, "city": index or -1, "go": a screen to open}.
## Pure reads of GameState; the city is switched quietly and put back, as
## GameState._handle_events does, so no signal goes out.

const NAMES := {
	"kethuda": "Kethüda", "serasker": "Serasker", "muderris": "Müderris", "reisulkuttap": "Reisülküttap",
}
const ROLES := {
	"kethuda": "Şehirler, inşaat ve halk", "serasker": "Ordu, donanma ve seferler",
	"muderris": "İlim ve araştırma", "reisulkuttap": "Diplomasi, mektuplar ve hafiyeler",
}

static func warnings(advisor: String) -> Array:
	var gs := _gs()
	match advisor:
		"kethuda":
			return _kethuda(gs)
		"serasker":
			return _serasker(gs)
		"muderris":
			return _muderris(gs)
		"reisulkuttap":
			return _reisulkuttap(gs)
	return []

## 0 quiet, 1 something new or worth a look, 2 urgent.
static func alert(advisor: String) -> int:
	var w := warnings(advisor)
	if w.any(func(x): return x["urgent"]):
		return 2
	return 1 if _gs().unread_news(advisor) > 0 else 0

## How many things the advisor has to say (unread news and warnings), for the badge.
static func count(advisor: String) -> int:
	return _gs().unread_news(advisor) + warnings(advisor).size()

static func _kethuda(gs: Node) -> Array:
	var out := []
	var keep: int = gs.current
	for i in range(gs.cities.size()):
		gs.current = i
		var name: String = gs.city["name"]
		if gs.happiness() < 0.0:
			out.append(_w("%s: halk huzursuz, nüfus azalıyor. %s." % [name, gs.mood_advice()], true, i, "divan"))
		elif gs.mood_low():
			out.append(_w("%s: halkın keyfi %+d, nüfus yavaş artıyor. %s." % [name, roundi(gs.happiness()), gs.mood_advice()], false, i, "divan"))
		if gs.queue.is_empty():
			out.append(_w("%s: inşaat ustaları boşta." % name, false, i, "city"))
		var cap: float = gs.storage_cap()
		var full := []
		for res in GameData.econ("resources", []):
			if res != "akce" and float(gs.resources.get(res, 0.0)) >= cap * 0.98 and gs.rate_per_hour(res) > 0.0:
				full.append(GameData.resource_name(res).to_lower())
		if not full.is_empty():
			out.append(_w("%s: depo dolu (%s); üretim boşa gidiyor. Ambar'ı yükselt ya da mal gönder." % [name, ", ".join(full)], true, i, "city"))
		if gs.coffee_step() > 0 and not gs.coffee_serving():
			out.append(_w("%s: kahve bitti, ikram durdu." % name, true, i, "kahvehane"))
		var c: float = gs.corruption()
		if c > 0.0:
			out.append(_w("%s: yolsuzluk %%%d. %s." % [name, roundi(c * 100.0), gs.corruption_advice()], c >= 0.25, i, "divan"))
	gs.current = keep
	var r: RefCounted = gs.realm
	if r.favour() >= 50 and gs.realm.rules["guilds"]["list"].any(func(g): return r.guild_open(g["id"]) and r.guild_missing(g["id"]) > 0):
		out.append(_w("%d himmetin birikti. Bir loncaya verirsen bütün şehirlerine yarar." % r.favour(), false, -1, "guilds"))
	return out

static func _serasker(gs: Node) -> Array:
	var out := []
	for i in gs.cities.size():
		if gs.siege.occupied(i):
			out.append(_w("%s, %s işgalinde! Asker topla ve ayaklan." % [gs.cities[i]["name"], gs.holder_of(i)], true, i, "siege"))
		if gs.siege.port_shut(i):
			out.append(_w("%s limanı ablukada: %s." % [gs.cities[i]["name"], gs.siege.holder("port", i)], true, i, "siege"))
	for m in gs.incoming_attacks():
		var i: int = gs.city_index(m["to"])
		if m["phase"] == "gate":
			out.append(_w("%s askeri %s surlarının önünde: savunmayı sen yönet!" % [m.get("owner", ""), gs.cities[i]["name"] if i >= 0 else ""], true, i, "missions"))
			continue
		if m["phase"] == "sea":
			out.append(_w("%s donanması %s limanının ağzında: gemilerini sen yönet!" % [m.get("owner", ""), gs.cities[i]["name"] if i >= 0 else ""], true, i, "missions"))
			continue
		out.append(_w("%s, %s şehrine saldırıyor: %s sonra varacak." % [m.get("owner", ""), gs.cities[i]["name"] if i >= 0 else "",
			gs.format_duration(maxi(0, int(float(m["arrive"]) - gs.now())))], true, i, "missions"))
	for m in gs.missions:
		if m["phase"] == "sea" and m["kind"] != "attack_in":
			out.append(_w("%s, %s: deniz cengini sen yönet." % [gs.akin_word(m), gs.neighbor_at(m["island"], m["spot"]).get("city", "")], true, -1, "missions"))
		elif m["phase"] == "siege" and m.get("akin", false):
			out.append(_w("%s, %s: akını sen yönet." % [gs.akin_word(m), gs.neighbor_at(m["island"], m["spot"]).get("city", "")], true, -1, "missions"))
		elif m["phase"] == "siege":
			var morale: Array = m["battle"]["morale"]
			out.append(_w("Kuşatma sürüyor: %s, moral %d–%d." % [gs.neighbor_at(m["island"], m["spot"]).get("city", ""), roundi(morale[0]), roundi(morale[1])], false, -1, "missions"))
	if gs.rate_per_hour("akce") < 0.0:
		out.append(_w("Asker bakımı vergiyi aşıyor: hazine eriyor.", true, gs.current, "divan"))
	if gs.towers.check("karakol") == "":
		out.append(_w("Sur içinde %d kule yeri boş. Kule kur, şehri koru." % (gs.towers.room() - gs.towers.count()), false, gs.current, "towers"))
	if gs.unread_reports() > 0:
		out.append(_w("%d okunmamış rapor var." % gs.unread_reports(), false, -1, "reports"))
	return out

static func _muderris(gs: Node) -> Array:
	var out := []
	if gs.building_level("medrese") <= 0:
		out.append(_w("Şehirde Medrese yok; ilim üretilmiyor.", false, gs.current, "city"))
		return out
	if int(gs.workers.get("ilim", 0)) <= 0:
		out.append(_w("Medrese'de hiç âlim çalışmıyor.", true, gs.current, "medrese"))
	elif int(gs.workers.get("ilim", 0)) < int(GameData.effect("medrese", "scholars", gs.building_level("medrese"))) and gs.citizens() >= 20:
		out.append(_w("Medrese'de boş yer var: %d âlim daha çalışabilir." % (int(GameData.effect("medrese", "scholars", gs.building_level("medrese"))) - int(gs.workers.get("ilim", 0))), false, gs.current, "medrese"))
	# A school far behind the Divanhane holds the whole state back.
	if gs.building_level("medrese") * 2 < gs.building_level("divan") and gs.building_level("divan") >= 4:
		out.append(_w("Medrese %d. seviyede, Divanhane %d. İlim geride kalıyor; Medrese'yi yükselt%s." % [gs.building_level("medrese"), gs.building_level("divan"),
			" (çini Bedesten'de)" if gs.building_level("medrese") >= 3 and gs.amount("cini") < 100 else ""], false, gs.current, "city"))
	var ready := []
	for r in GameData.research:
		if gs.check_research(r["id"]) == gs.Research.OK:
			ready.append(r["name"])
	if not ready.is_empty():
		var shown := ", ".join(ready.slice(0, 3))
		out.append(_w("%d araştırma yapılabilir: %s%s." % [ready.size(), shown, "…" if ready.size() > 3 else ""], false, -1, "medrese"))
	return out

static func _reisulkuttap(gs: Node) -> Array:
	var out := []
	for owner in gs.grudges:
		var left: int = gs.grudge_left(owner)
		if left > 0:
			out.append(_w("%s bize kırgın: %s daha anlaşma yapmaz." % [owner, gs.format_duration(left)], false, -1, "treaties"))
	var free: int = gs.max_treaties() - gs.treaties.size()
	if gs.max_treaties() > 0 and free > 0:
		out.append(_w("%d anlaşma yeri boş. Kervansaray'dan komşulara teklif götür." % free, false, -1, "treaties"))
	var idle: int = gs.spies.filter(func(s): return s.get("task", "") == "").size()
	if idle > 0:
		out.append(_w("%d hafiye görev bekliyor." % idle, false, -1, "island"))
	return out

static func _w(text: String, urgent: bool, city: int, go: String) -> Dictionary:
	return {"text": text, "urgent": urgent, "city": city, "go": go}

static func _gs() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("GameState")
