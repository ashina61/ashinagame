extends RefCounted
## The square of an island, where its people talk: topics with their answers. Offline the
## governors of the island open topics, answer the player and each other, and talk about what
## happened here (a town taken, a site grown). Online it is the real players' board
## (scripts/net/social.gd, supabase/migrations/0014_island_square.sql).
##
## State is GameState.square: {island: {"topics": [...], "seen": t, "next": t, "count": n, "told": [...]}}
## A topic: {"id", "kind", "title", "by", "me", "at", "posts": [{"name", "text", "at", "me"}]}.
## Lines may lie in the future; they are shown when their time comes. Words: data/meydan.json.

const Sohbet := preload("res://scripts/core/sohbet.gd")
const TITLE_MAX := 60
const TEXT_MAX := 400
const POST_WAIT := 5.0

var gs: Node
var rules: Dictionary = {}

func _init(state: Node) -> void:
	gs = state
	rules = GameData.square

func kinds() -> Dictionary:
	return rules["kinds"]

func _board(island: String) -> Dictionary:
	if typeof(gs.square.get(island)) != TYPE_DICTIONARY:
		gs.square[island] = {}
	var b: Dictionary = gs.square[island]
	for part in [["topics", []], ["told", []], ["seen", 0.0], ["count", 0.0]]:
		if not b.has(part[0]):
			b[part[0]] = part[1]
	return b

func _people(island: String) -> Array:
	return GameData.island_data(island).get("neighbors", []).filter(func(n): return not n.get("camp", false))

func _dice(island: String, salt: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s:%s:%s" % [gs.game_id, island, salt])
	return r

func _words(text: String, island: String, more := {}) -> String:
	var res: String = GameData.island_brief(island).get("resource", "mermer")
	var put := {"ada": GameData.island_brief(island).get("name", ""), "mal": GameData.resource_name(res), "ben": gs.profile.get("name", "Bey"), "sehir": gs.city.get("name", "")}
	put.merge(more, true)
	return text.format(put)

## Brings the board up to now: new talk every few hours, and the news of the island.
func refresh(island: String) -> void:
	if Social.is_open("square") or gs.cities.is_empty():
		return
	var b := _board(island)
	var t: float = gs.now()
	var step := float(rules["every_hours"]) * 3600.0
	if not b.has("next"):
		b["next"] = t - step * 3.6
	# Away for long: only the last days are talked over.
	b["next"] = maxf(float(b["next"]), t - step * 5.0)
	while float(b["next"]) <= t:
		_talk(island, b, float(b["next"]))
		b["next"] = float(b["next"]) + step
	_news(island, b, t)
	b["topics"].sort_custom(func(x, y): return _last(x) > _last(y))
	b["topics"] = b["topics"].slice(0, int(rules["keep"]))

func _talk(island: String, b: Dictionary, at: float) -> void:
	var people := _people(island)
	if people.is_empty():
		return
	var n := int(b["count"])
	b["count"] = n + 1
	var r := _dice(island, "talk%d" % n)
	# The welcome comes first and only once; the others take turns.
	var spec: Array = rules["topics"][0 if n == 0 else 1 + (n + absi(hash(island)) % 5) % (rules["topics"].size() - 1)]
	var who: Dictionary = people[r.randi() % people.size()]
	var topic := _open(b, spec[0], _words(spec[1], island, {"sehir": who["city"]}), _words(spec[2], island, {"sehir": who["city"]}), who["owner"], at)
	for i in r.randi_range(1, 4):
		_answer(topic, people, r, at + (i + 1) * r.randf_range(600.0, 5400.0))

func _open(b: Dictionary, kind: String, title: String, text: String, by: String, at: float, me := false) -> Dictionary:
	b["id"] = int(b.get("id", 0)) + 1
	var topic := {"id": int(b["id"]), "kind": kind, "title": title, "by": by, "me": me, "at": at,
		"posts": [{"name": by, "text": text, "at": at, "me": me}]}
	b["topics"].append(topic)
	gs._dirty = true
	return topic

func _answer(topic: Dictionary, people: Array, r: RandomNumberGenerator, at: float, to_player := false) -> void:
	var last: Dictionary = topic["posts"][-1]
	var others := people.filter(func(n): return n["owner"] != last["name"])
	if others.is_empty():
		return
	var pool: Array = rules["to_player" if to_player else "answers"][topic["kind"]]
	var said: Array = topic["posts"].map(func(x): return x["text"])
	var fresh := pool.map(func(x): return x.format({"ben": gs.profile.get("name", "Bey")})).filter(func(x): return not x in said)
	if fresh.is_empty():
		return
	topic["posts"].append({"name": others[r.randi() % others.size()]["owner"], "text": fresh[r.randi() % fresh.size()], "at": at, "me": false})

## What the whole island speaks of. Each is told once.
func _news(island: String, b: Dictionary, t: float) -> void:
	var people := _people(island)
	if people.is_empty():
		return
	for m in gs.missions:
		if m["phase"] == "station" and m["island"] == island and rules["news"].has(m["kind"]):
			_tell(island, b, people, m["kind"], "%s:%s" % [m["kind"], m["id"]], {"sehir": gs.neighbor_at(island, m["spot"]).get("city", "")}, t)
	for i in gs.cities.size():
		if gs.cities[i]["island"] == island and gs.siege.occupied(i):
			_tell(island, b, people, "held", "held:%s:%d" % [gs.cities[i]["id"], int(gs.cities[i].get("held_until", 0.0))], {"sehir": gs.cities[i]["name"]}, t)
	for res in gs.island_sites.get(island, {}):
		var level := int(gs.island_sites[island][res]["level"])
		if level > 1:
			_tell(island, b, people, "site", "site:%s:%d" % [res, level], {"mal": GameData.resource_name(res), "n": level}, t)

func _tell(island: String, b: Dictionary, people: Array, what: String, key: String, words: Dictionary, t: float) -> void:
	if key in b["told"]:
		return
	b["told"].append(key)
	b["told"] = b["told"].slice(-40)
	var r := _dice(island, key)
	var spec: Array = rules["news"][what]
	var topic := _open(b, spec[0], _words(spec[1], island, words), _words(spec[2], island, words), people[r.randi() % people.size()]["owner"], t)
	for i in 2:
		_answer(topic, people, r, t + (i + 1) * r.randf_range(120.0, 900.0))

# --- What the page shows ------------------------------------------------------------

func _last(topic: Dictionary) -> float:
	var t: float = gs.now()
	var last := 0.0
	for p in topic["posts"]:
		if float(p["at"]) <= t:
			last = maxf(last, float(p["at"]))
	return last

## Topics of an island, the one with the newest word first: + "answers", "last", "last_by", "fresh".
func topics(island: String, kind := "") -> Array:
	refresh(island)
	var b := _board(island)
	var out: Array = []
	for topic in b["topics"]:
		if kind != "" and topic["kind"] != kind:
			continue
		var said := posts(topic)
		var row: Dictionary = topic.duplicate()
		row["answers"] = said.size() - 1
		row["last"] = _last(topic)
		row["last_by"] = said[-1]["name"]
		row["fresh"] = float(row["last"]) > float(topic.get("seen", b["seen"])) and not said[-1]["me"]
		out.append(row)
	return out

func topic(island: String, id: int) -> Dictionary:
	for x in _board(island)["topics"]:
		if int(x["id"]) == id:
			return x
	return {}

## The lines said so far.
func posts(of: Dictionary) -> Array:
	var t: float = gs.now()
	var out: Array = of["posts"].filter(func(p): return float(p["at"]) <= t)
	out.sort_custom(func(x, y): return float(x["at"]) < float(y["at"]))
	return out

func unread(island: String) -> int:
	return topics(island).filter(func(x): return x["fresh"]).size()

func seen(island: String, id: int) -> void:
	var x := topic(island, id)
	if not x.is_empty():
		x["seen"] = gs.now()
		gs._dirty = true

## Only who has a city on the island speaks in its square.
func check_speak(island: String) -> String:
	return "" if gs.cities.any(func(c): return c["island"] == island) else "Bu adada şehrin yok; meydanı yalnız dinleyebilirsin."

func start(island: String, kind: String, title: String, text: String) -> String:
	title = Sohbet.clean(title.strip_edges().left(TITLE_MAX))
	text = Sohbet.clean(text.strip_edges().left(TEXT_MAX))
	var why := check_speak(island)
	if why != "":
		return why
	if title.length() < 3 or text.length() < 3:
		return "Başlık ve yazı en az üç harf olsun."
	if Social.is_open("square"):
		return await Social.square_open(island, kind, title, text)
	var b := _board(island)
	if b["topics"].filter(func(x): return x["me"] and gs.now() - float(x["at"]) < 3600.0).size() >= 3:
		return "Bir saatte en çok üç konu açabilirsin."
	_reply(island, _open(b, kind if kinds().has(kind) else "genel", title, text, gs.profile.get("name", "Bey"), gs.now(), true))
	return ""

func say(island: String, id: int, text: String) -> String:
	text = Sohbet.clean(text.strip_edges().left(TEXT_MAX))
	var why := check_speak(island)
	if why != "":
		return why
	if text == "":
		return "Boş mesaj gönderilmez."
	if Social.is_open("square"):
		return await Social.square_say(id, text)
	var x := topic(island, id)
	if x.is_empty():
		return "Bu konu artık yok."
	if x["posts"].any(func(p): return p["me"] and gs.now() - float(p["at"]) < POST_WAIT):
		return "Biraz yavaş yaz paşam."
	x["posts"].append({"name": gs.profile.get("name", "Bey"), "text": text, "at": gs.now(), "me": true})
	gs._dirty = true
	_reply(island, x)
	return ""

## One or two neighbours answer within minutes, the first of them the player himself.
func _reply(island: String, x: Dictionary) -> void:
	var people := _people(island)
	var r := _dice(island, "reply%d:%d" % [int(x["id"]), x["posts"].size()])
	var at: float = gs.now() + r.randf_range(8.0, 40.0)
	_answer(x, people, r, at, true)
	if r.randf() < 0.6:
		_answer(x, people, r, at + r.randf_range(60.0, 400.0))

## The player takes down a topic of his own.
func drop(island: String, id: int) -> String:
	if Social.is_open("square"):
		return await Social.square_drop(id)
	var x := topic(island, id)
	if x.is_empty() or not x["me"]:
		return "Yalnız kendi konunu silebilirsin."
	_board(island)["topics"].erase(x)
	gs._dirty = true
	return ""

## From a save: boards whose topics are whole.
func read(raw: Variant) -> Dictionary:
	var out := {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for island in raw:
		if typeof(raw[island]) != TYPE_DICTIONARY or GameData.island_data(String(island)).is_empty():
			continue
		var b: Dictionary = raw[island].duplicate(true)
		var list: Variant = b.get("topics", [])
		b["topics"] = (list if list is Array else []).filter(func(x): return x is Dictionary and x.has_all(["id", "kind", "title", "by", "me", "at", "posts"]) \
			and kinds().has(x["kind"]) and x["posts"] is Array and not x["posts"].is_empty() and x["posts"].all(func(l): return l is Dictionary and l.has_all(["name", "text", "at", "me"])))
		if not b.get("told") is Array:
			b["told"] = []
		out[island] = b
	return out
