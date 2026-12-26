extends RefCounted
## Ulu eserler: five works that take a ruler months. One rises at a time, in five stages; each
## stage first swallows goods, brought from any town, then the masons need days for it. Every
## stage helps the whole realm a little, the finished work a good deal more. Nothing here is
## hurried with tuğra; once a day the people lend a hand (imece). Numbers: data/eserler.json.

var gs: Node
var rules: Dictionary = {}
## {"now": id, "imece": when it was called last, "list": {id: {"stage", "stock", "until", "nth"}}}
var data: Dictionary = {}
## Taken out of the game for now (data/eserler.json): nobody sees them, they help nobody and
## nothing rises. What a save holds of them is kept for the day they come back.
var shelved := false

func _init(state: Node) -> void:
	gs = state
	rules = GameData.works
	shelved = bool(rules.get("shelved", false))
	data = fresh()

static func fresh() -> Dictionary:
	return {"now": "", "imece": 0.0, "list": {}}

func read(raw: Variant) -> void:
	data = fresh()
	if not raw is Dictionary:
		return
	data["imece"] = float(raw.get("imece", 0.0))
	if raw.get("list") is Dictionary:
		for id in raw["list"]:
			var x: Variant = raw["list"][id]
			if not rules["works"].has(id) or not x is Dictionary:
				continue
			var stage := clampi(int(x.get("stage", 0)), 0, stages())
			var stock := {}
			if x.get("stock") is Dictionary:
				for res in x["stock"]:
					if res in ["kereste", "mermer", "akce", def(id)["own"]]:
						stock[res] = maxi(0, int(x["stock"][res]))
			data["list"][id] = {"stage": stage, "stock": stock, "until": maxf(0.0, float(x.get("until", 0.0))), "nth": clampi(int(x.get("nth", 0)), 0, rules["dearer"].size() - 1)}
	var now_: String = String(raw.get("now", ""))
	if data["list"].has(now_) and int(data["list"][now_]["stage"]) < stages():
		data["now"] = now_

# --- What stands ------------------------------------------------------------------------

func stages() -> int:
	return int(rules["stages"])

func def(id: String) -> Dictionary:
	return rules["works"].get(id, {})

func stage(id: String) -> int:
	return int(data["list"].get(id, {}).get("stage", 0))

func finished(id: String) -> bool:
	return stage(id) >= stages()

## Works that stand complete.
func count() -> int:
	return rules["works"].keys().filter(finished).size()

func current() -> String:
	return data["now"]

## Which picture shows it: 0 nothing yet, 1 foundations, 2 half built, 3 finished.
func look(id: String) -> int:
	if finished(id):
		return 3
	if not data["list"].has(id):
		return 0
	return 1 if stage(id) < 2 else 2

func open() -> bool:
	return not shelved and gs.building_level("divan", 0) >= int(rules["divan"])

func bonus(key: String) -> float:
	var total := 0.0
	if shelved:
		return total
	for id in data["list"]:
		var d := def(id)
		total += float(d["step"].get(key, 0.0)) * stage(id)
		if finished(id):
			total += float(d["done"].get(key, 0.0))
	return total

# --- Building -------------------------------------------------------------------------------

func check_begin(id: String) -> String:
	if def(id).is_empty() or data["list"].has(id):
		return "Bu eser zaten başladı."
	if not open():
		return "Ulu eser için Divanhane %d. seviye olmalı." % int(rules["divan"])
	return "Önce %s bitmeli." % def(current())["name"] if current() != "" else ""

func begin(id: String) -> String:
	gs.advance()
	var why := check_begin(id)
	if why != "":
		return why
	data["list"][id] = {"stage": 0, "stock": {}, "until": 0.0, "nth": data["list"].size()}
	data["now"] = id
	gs.add_news("kethuda", "%s için ilk kazma vuruldu." % def(id)["name"], gs.now())
	_changed()
	return ""

## What the stage under way swallows in all: {res: amount}.
func need(id: String) -> Dictionary:
	if finished(id):
		return {}
	var x: Dictionary = data["list"].get(id, {})
	var dear := float(rules["dearer"][int(x.get("nth", mini(data["list"].size(), rules["dearer"].size() - 1)))])
	var out := {}
	var list: Dictionary = rules["goods"][stage(id)]
	for res in list:
		out[def(id)["own"] if res == "own" else res] = int(snappedf(float(list[res]) * dear, 500.0))
	return out

func brought(id: String, res: String) -> int:
	return int(data["list"].get(id, {}).get("stock", {}).get(res, 0))

## Share of the goods of this stage that lie at the site, 0..1.
func filled(id: String) -> float:
	var all := 0.0
	var here := 0.0
	var n := need(id)
	for res in n:
		all += 1.0
		here += minf(1.0, brought(id, res) / float(n[res]))
	return here / all if all > 0.0 else 1.0

func building(id: String) -> bool:
	return float(data["list"].get(id, {}).get("until", 0.0)) > 0.0

func seconds_left(id: String) -> int:
	return maxi(0, ceili(float(data["list"].get(id, {}).get("until", 0.0)) - gs.now()))

func check_give(res: String, n: int) -> String:
	var id := current()
	if id == "":
		return "Yükselen bir eser yok."
	if building(id):
		return "Malzeme tamam, ustalar çalışıyor."
	if not need(id).has(res) or n <= 0 or brought(id, res) >= int(need(id)[res]):
		return "Bu maldan yeteri kadar var."
	return "Bu şehirde o kadar mal yok." if gs.amount(res) < n else ""

## Carries goods of the current town to the site; never more than the stage needs. Returns how much.
func give(res: String, n: int) -> int:
	gs.advance()
	var id := current()
	if id != "" and need(id).has(res):
		n = mini(n, int(need(id)[res]) - brought(id, res))
	n = mini(n, floori(gs.amount(res)))
	if check_give(res, n) != "":
		return 0
	gs.resources[res] -= n
	var x: Dictionary = data["list"][id]
	x["stock"][res] = brought(id, res) + n
	var wants := need(id)
	if wants.keys().all(func(r): return brought(id, r) >= int(wants[r])):
		x["until"] = gs.now() + float(rules["days"][stage(id)]) * 86400.0
		gs.add_news("kethuda", "%s: %s için malzeme tamam, ustalar işe koyuldu." % [def(id)["name"], rules["stage_names"][stage(id)].to_lower()], gs.now())
	_changed()
	return n

func imece_left() -> int:
	return maxi(0, ceili(float(data["imece"]) + float(rules["imece"]["every_hours"]) * 3600.0 - gs.now()))

func check_imece() -> String:
	var id := current()
	if id == "" or not building(id):
		return "Ustalar çalışırken halk yardıma gelir."
	return "Halk yoruldu; %s sonra yine gelir." % gs.format_span(imece_left()) if imece_left() > 0 else ""

## The people lend a hand for a day's work: some hours less.
func imece() -> String:
	gs.advance()
	var why := check_imece()
	if why != "":
		return why
	data["imece"] = gs.now()
	var x: Dictionary = data["list"][current()]
	x["until"] = maxf(gs.now() + 1.0, float(x["until"]) - float(rules["imece"]["hours"]) * 3600.0)
	_changed()
	return ""

func _changed() -> void:
	gs._dirty = true
	gs._memo.clear()
	gs.resources_changed.emit()
	gs.works_changed.emit()

# --- Time ---------------------------------------------------------------------------------------

func next_event(t: float) -> float:
	var id := current()
	return maxf(t, float(data["list"][id]["until"])) if not shelved and id != "" and building(id) else INF

func tick(t: float) -> void:
	var id := current()
	if shelved or id == "" or not building(id) or float(data["list"][id]["until"]) > t:
		return
	var x: Dictionary = data["list"][id]
	x["stage"] = int(x["stage"]) + 1
	x["stock"] = {}
	x["until"] = 0.0
	if finished(id):
		data["now"] = ""
		gs.add_news("kethuda", "%s tamamlandı! Adın taşına kazındı." % def(id)["name"], t)
	else:
		gs.add_news("kethuda", "%s: %s bitti. Sıradaki aşama malzeme bekliyor." % [def(id)["name"], rules["stage_names"][int(x["stage"]) - 1].to_lower()], t)
	_changed()
	gs.work_risen.emit(id, int(x["stage"]))
