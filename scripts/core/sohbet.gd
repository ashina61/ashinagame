extends RefCounted
## The talk of the realm: the whole world ("genel"), the island of the shown city ("ada:<id>") and
## the alliance ("ittifak", kept by scripts/net/alliance.gd). Offline the computers' governors speak
## now and then and answer the player; online the lines are the real players' (scripts/net/social.gd,
## supabase/migrations/0004_social.sql). Every line passes the filter: foul words, telephone numbers
## and links are blotted out, both when it is sent and when it comes from the server. The letters
## to players, the squares and the alliance use the same filter. Words: data/sohbet.json.

const WORLD := "genel"
const ALLIANCE := "ittifak"
const MAX := 200
const WAIT := 3.0
const BLOT := "•••"

var gs: Node
var rules: Dictionary = {}
## {"agreed", "strip", "blocked": [names], "seen": {channel: t}, "rooms": {channel: {"lines", "next", "n"}}}
## A line: {"name", "tag", "text", "at", "me", "island", "spot"}; one that lies in the future is not shown yet.
var data: Dictionary = {}
## Online: {channel: [lines]}, as the server last sent.
var _far := {}
var _said_at := -99.0
static var _exact := {}
static var _prefix: Array = []
static var _allow: Array = []
static var _number: RegEx
static var _link: RegEx
static var _digit := RegEx.create_from_string("\\d")

func _init(state: Node) -> void:
	gs = state
	rules = GameData.talk
	data = fresh()

static func fresh() -> Dictionary:
	return {"agreed": false, "strip": true, "blocked": [], "seen": {}, "rooms": {}}

func read(raw: Variant) -> void:
	data = fresh()
	_far.clear()
	if not raw is Dictionary:
		return
	data["agreed"] = bool(raw.get("agreed", false))
	data["strip"] = bool(raw.get("strip", true))
	if raw.get("blocked") is Array:
		for x in raw["blocked"].slice(0, 200):
			data["blocked"].append(String(x))
	if raw.get("seen") is Dictionary:
		for c in raw["seen"]:
			data["seen"][String(c)] = float(raw["seen"][c])
	if raw.get("rooms") is Dictionary:
		for c in raw["rooms"]:
			var r: Variant = raw["rooms"][c]
			if not r is Dictionary or not r.get("lines") is Array:
				continue
			var room := {"lines": [], "next": float(r.get("next", 0.0)), "n": int(r.get("n", 0))}
			for l in r["lines"].slice(-int(rules["keep"])):
				if l is Dictionary and l.has("text") and l.has("name"):
					room["lines"].append({"name": String(l["name"]), "tag": String(l.get("tag", "")), "text": String(l["text"]), "at": float(l.get("at", 0.0)),
						"me": bool(l.get("me", false)), "island": String(l.get("island", "")), "spot": String(l.get("spot", ""))})
			data["rooms"][String(c)] = room

# --- Channels ---------------------------------------------------------------------------

func island_channel() -> String:
	return "ada:" + String(gs.city.get("island", ""))

func channels() -> Array:
	return [WORLD, island_channel(), ALLIANCE]

func live() -> bool:
	return Social.is_open("chat")

## The lines to be shown, oldest first, without those whom the player has silenced.
func lines(channel: String) -> Array:
	var out: Array
	if channel == ALLIANCE:
		out = Alliance.mine().get("chat", [])
	elif live():
		out = _far.get(channel, [])
	else:
		_grow(channel)
		var t: float = gs.now()
		out = _room(channel)["lines"].filter(func(l): return float(l["at"]) <= t)
	return out.filter(func(l): return l.get("me", false) or not blocked(String(l["name"])))

## The newest word anywhere, for the strip on the screen: {} or the line + "channel".
func last() -> Dictionary:
	var best := {}
	for c in channels():
		var l := lines(c)
		if not l.is_empty() and (best.is_empty() or float(l[-1]["at"]) > float(best["at"])):
			best = l[-1].merged({"channel": c})
	return best

func unread(channel: String) -> int:
	var since := float(data["seen"].get(channel, 0.0))
	return lines(channel).filter(func(l): return not l.get("me", false) and float(l["at"]) > since).size()

func seen(channel: String) -> void:
	data["seen"][channel] = gs.now()

func agree() -> void:
	data["agreed"] = true
	gs._dirty = true

func show_strip(yes: bool) -> void:
	data["strip"] = yes
	gs._dirty = true

# --- Silence and complaint ------------------------------------------------------------------

func blocked(who: String) -> bool:
	return who in data["blocked"]

func block(who: String, yes := true) -> String:
	if live():
		var why: String = await Social.block(who, yes)
		if why != "":
			return why
	data["blocked"].erase(who)
	if yes:
		data["blocked"].append(who)
	gs._dirty = true
	return ""

## The moderators read it on the server; whoever is complained of falls silent here at once.
func report(line: Dictionary, reason: String) -> String:
	if live():
		var why: String = await Social.report(String(line["name"]), reason, String(line["text"]), "chat")
		if why != "":
			return why
	return await block(String(line["name"]))

# --- Speaking ----------------------------------------------------------------------------------

func say(channel: String, text: String) -> String:
	text = clean(text.replace("\n", " ").strip_edges().left(MAX))
	if text == "":
		return ""
	if not data["agreed"]:
		return "Önce sohbet kurallarını kabul et."
	if channel == ALLIANCE:
		return await Alliance.post(text)
	if live():
		var why: String = await Social.chat_post(channel, text)
		if why == "":
			await fetch(channel)
		return why
	var t: float = gs.now()
	if t - _said_at < WAIT and t >= _said_at:
		return "Biraz yavaş paşam, az sonra yine yaz."
	_said_at = t
	var room := _room(channel)
	_put(room, {"name": gs.profile.get("name", "Bey"), "tag": String(Alliance.mine().get("tag", "")), "text": text, "at": t, "me": true})
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("%s:%s" % [text, t])
	var pool: Array = rules["answers"][_about(text)]
	var who := _speaker(channel, dice)
	if not who.is_empty():
		_put(room, who.merged({"text": _words(pool[dice.randi() % pool.size()], who), "at": t + dice.randf_range(4.0, 22.0), "me": false}))
	gs._dirty = true
	return ""

func _about(text: String) -> String:
	var low := _low(text)
	for kind in rules["keys"]:
		if rules["keys"][kind].any(func(w): return low.contains(w)):
			return kind
	return "soru" if text.contains("?") else "baska"

## Online: asks for the lines after the last one we have.
func fetch(channel: String) -> void:
	if channel == ALLIANCE or not live():
		return
	var have: Array = _far.get(channel, [])
	var more: Array = await Social.chat_lines(channel, int(have[-1]["id"]) if not have.is_empty() else 0)
	have = _far.get(channel, [])
	var newest := int(have[-1]["id"]) if not have.is_empty() else 0
	for l in more:
		if int(l["id"]) > newest:
			have.append(l)
	_far[channel] = have.slice(-int(rules["keep"]))

# --- The governors ---------------------------------------------------------------------------------

func _room(channel: String) -> Dictionary:
	return data["rooms"].get_or_add(channel, {"lines": [], "next": 0.0, "n": 0})

func _put(room: Dictionary, line: Dictionary) -> void:
	var list: Array = room["lines"]
	var i := list.size()
	while i > 0 and float(list[i - 1]["at"]) > float(line["at"]):
		i -= 1
	list.insert(i, line)
	room["lines"] = list.slice(-int(rules["keep"]))

## One of those who speak here: a governor of this island, or of one of the islands round it.
func _speaker(channel: String, dice: RandomNumberGenerator, but := "") -> Dictionary:
	var island: String = channel.trim_prefix("ada:")
	if channel == WORLD:
		var near: Array = GameData.near_islands(String(gs.city.get("island", "")), 9)
		island = near[dice.randi() % near.size()]
	var people: Array = GameData.island_data(island).get("neighbors", []).filter(func(n): return not n.get("camp", false) and n["owner"] != but)
	if people.is_empty():
		return {}
	var n: Dictionary = people[dice.randi() % people.size()]
	return {"name": n["owner"], "tag": Alliance.tag_of(n["owner"]), "island": island, "spot": n["spot"], "city": n["city"]}

func _words(text: String, who: Dictionary) -> String:
	var isl: Dictionary = GameData.island_brief(who.get("island", ""))
	return text.format({"ada": isl.get("name", ""), "mal": GameData.resource_name(isl.get("resource", "mermer")), "sehir": who.get("city", ""), "ben": gs.profile.get("name", "Bey")})

## New talk up to now. After a long absence only the last of it is made up.
func _grow(channel: String) -> void:
	var room := _room(channel)
	var t: float = gs.now()
	var every: Array = rules["minutes"].map(func(m): return float(m) * 60.0 * (1.0 if channel == WORLD else 4.0))
	room["next"] = clampf(float(room["next"]), t - every[0] * int(rules["most_at_once"]), t + every[1])
	while float(room["next"]) <= t:
		var at: float = room["next"]
		var dice := RandomNumberGenerator.new()
		dice.seed = hash("%s:%s:%d" % [gs.game_id, channel, room["n"]])
		var pool: Array = rules["genel" if channel == WORLD else "ada"]
		# Every talk of the list once before any comes again.
		var spec: Array = pool[(int(room["n"]) * 7 + absi(hash(gs.game_id)) % pool.size()) % pool.size()]
		var who := _speaker(channel, dice)
		if not who.is_empty():
			_put(room, who.merged({"text": _words(spec[0], who), "at": at, "me": false}))
			var other := _speaker(channel, dice, who["name"])
			if not other.is_empty():
				_put(room, other.merged({"text": _words(spec[1 + dice.randi() % (spec.size() - 1)], other), "at": at + dice.randf_range(12.0, 80.0), "me": false}))
		room["n"] = int(room["n"]) + 1
		room["next"] = at + dice.randf_range(every[0], every[1])

# --- The filter ----------------------------------------------------------------------------------------

static func _low(text: String) -> String:
	return text.replace("İ", "i").replace("I", "ı").to_lower()

## A word as the list knows it: small letters, no marks between them, digits read as letters.
static func _plain(word: String) -> String:
	var out := ""
	for ch in _low(word).rstrip("!?.,"):
		var c: String = {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "@": "a", "$": "s", "!": "i", "ö": "o", "ü": "u", "ç": "c", "ğ": "g", "ş": "s", "â": "a", "î": "i", "û": "u"}.get(ch, ch)
		if c == "ı" or (c >= "a" and c <= "z"):
			out += c
	return out

static func _once(word: String) -> String:
	var out := ""
	for ch in word:
		if not out.ends_with(ch):
			out += ch
	return out

static func foul(word: String) -> bool:
	if _exact.is_empty():
		var bad: Dictionary = GameData.talk["bad"]
		for w in bad["exact"]:
			_exact[_plain(w)] = true
		_prefix = bad["prefix"].map(_plain)
		_allow = bad["allow"].map(_plain)
	# "4m" and "5g" are measures, not words.
	if word.length() < 4 and _digit.search(word):
		return false
	# Shouted without the dotted capital: "I" may stand for "i".
	if word.contains("I") and word == word.to_upper():
		var loud := _plain(word.replace("I", "i"))
		if _prefix.any(func(p): return p.length() > 5 and loud.begins_with(p)):
			return true
	var plain := _plain(word)
	for w in [plain, _once(plain)]:
		if w == "" or _allow.any(func(a): return w.begins_with(a)):
			continue
		if _exact.has(w) or _prefix.any(func(p): return w.begins_with(p)):
			return true
	return false

## The line without foul words, telephone numbers and links.
static func clean(text: String) -> String:
	if _number == null:
		_number = RegEx.create_from_string("(?:\\d[\\s\\-.()/]*){10,}")
		_link = RegEx.create_from_string("(?i)(?:https?://|www\\.)\\S+|\\S+\\.(?:com|net|org|xyz|ru|info|gg|me)\\b\\S*")
	if text.contains("\n"):
		return "\n".join(Array(text.split("\n")).map(clean))
	text = _link.sub(text, BLOT, true)
	text = _number.sub(text, BLOT + " ", true)
	var out := []
	var single := []    # letters written one by one: "k ö t ü"
	for word in text.split(" ", false) + PackedStringArray([""]):
		if word.length() == 1 and _plain(word) != "":
			single.append(word)
			continue
		if not single.is_empty():
			out.append_array([BLOT] if single.size() > 2 and foul("".join(single)) else single)
			single = []
		if word != "":
			out.append(BLOT if foul(word) else word)
	return " ".join(out)
