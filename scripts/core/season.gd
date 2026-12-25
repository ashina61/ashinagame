extends RefCounted
## The feasts of the year (data/seasons.json): which one it is by the phone's
## calendar, what it brings to the empire and the small present of each day.
## What was taken is kept in GameState.profile["season"]: {"key", "days", "last", "prize"}.

const PATH := "res://data/seasons.json"
const ID_NONE := "yok"

## Pictures and tests choose the feast themselves ("yok" = an ordinary day).
static var fixed := ""
static var _list: Array = []
static var _seen := {}      # {"minute", "season"}: asked many times a second

static func list() -> Array:
	if _list.is_empty():
		_list = JSON.parse_string(FileAccess.get_file_as_string(PATH))["list"]
	return _list

static func def(id: String) -> Dictionary:
	for s in list():
		if s["id"] == id:
			return s
	return {}

## The feast at this moment, or {}: its rule with "key", "starts" and "ends" (Unix times).
static func at(t: float) -> Dictionary:
	if fixed == ID_NONE:
		return {}
	if fixed != "":
		return def(fixed).merged({"key": fixed, "starts": t - 86400.0, "ends": t + 3.0 * 86400.0})
	if fixed == "" and _under_test():
		return {}
	var minute := int(t / 60.0)
	if _seen.get("minute", -1) != minute:
		_seen = {"minute": minute, "season": _find(t)}
	return _seen["season"]

## Tests that do not ask for a feast live on ordinary days, whatever the date.
static func _under_test() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	return tree != null and tree.get_script() != null

static func _find(t: float) -> Dictionary:
	for s in list():
		for span in _spans(s, t):
			if t >= span[0] and t < span[1]:
				return s.merged({"key": "%s_%s" % [s["id"], Time.get_date_string_from_unix_time(int(span[0] + _bias()))], "starts": span[0], "ends": span[1]})
	return {}

static var _edge := {}      # {"from", "at"}

## The next moment a feast begins or ends.
static func edge(t: float) -> float:
	if fixed != "" or _under_test():
		return INF
	if _edge.is_empty() or t < _edge["from"] or t >= _edge["at"]:
		var at_ := INF
		for s in list():
			for span in _spans(s, t):
				for x in span:
					if x > t:
						at_ = minf(at_, x)
		_edge = {"from": t, "at": at_}
	return _edge["at"]

## The next feast to come: [its rule, when it starts], or [].
static func next(t: float) -> Array:
	var best := []
	for s in list():
		for span in _spans(s, t):
			if span[0] > t and (best.is_empty() or span[0] < best[1]):
				best = [s, span[0]]
	return best

## Start and end (the midnight after the last day) in this year and its neighbours.
static func _spans(s: Dictionary, t: float) -> Array:
	var out := []
	for d in s.get("dates", []):
		out.append([_day(d[0]), _day(d[1]) + 86400.0])
	if s.has("every"):
		var year: int = Time.get_datetime_dict_from_unix_time(int(t + _bias()))["year"]
		for y in [year - 1, year, year + 1]:
			var over := 1 if s["every"][1] < s["every"][0] else 0
			out.append([_day("%04d-%s" % [y, s["every"][0]]), _day("%04d-%s" % [y + over, s["every"][1]]) + 86400.0])
	return out

static func _bias() -> float:
	return float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0

static func _day(date: String) -> float:
	return Time.get_unix_time_from_datetime_string(date) - _bias()
