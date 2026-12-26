extends RefCounted
## What the trial builds' admin panel can do to the game (scripts/admin/panel.gd).
## Everything works on this phone's own game. The store package has no scripts/admin.

const BACKUP := "user://yonetici_oncesi.json"

## Only in trial (debug) builds, and never on a game that a server keeps.
static func allowed() -> bool:
	return OS.is_debug_build() and not Online.enabled()

# --- The player's own game ------------------------------------------------------------------

## The town as it was before the first trick, kept until it is asked back.
static func keep() -> void:
	if FileAccess.file_exists(BACKUP):
		return
	var file := FileAccess.open(BACKUP, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(GameState.to_dict()))

static func kept() -> bool:
	return FileAccess.file_exists(BACKUP)

static func give_back() -> bool:
	var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(BACKUP)) if kept() else null
	if typeof(old) != TYPE_DICTIONARY:
		return false
	GameState.clock_offset = 0.0
	if not GameState.from_dict(old) or not GameState.save_game():
		return false
	DirAccess.remove_absolute(BACKUP)
	tell()
	GameState.city_changed.emit()
	return true

## Every screen looks again.
static func tell() -> void:
	GameState._dirty = true
	GameState._memo.clear()
	GameState._emit_all()
	for s: Signal in [GameState.profile_changed, GameState.army_changed, GameState.missions_changed, GameState.research_changed,
			GameState.siege_changed, GameState.tasks_changed, GameState.gifts_changed, GameState.quest_changed, GameState.spies_changed, GameState.shield_changed]:
		s.emit()

# --- Goods and Tuğra --------------------------------------------------------------------------

static func goods(n: int) -> void:
	for res in GameState.resources:
		GameState.resources[res] = float(GameState.resources[res]) + n
	tell()

static func akce(n: int) -> void:
	GameState.resources["akce"] = float(GameState.resources["akce"]) + n
	tell()

static func empty_store() -> void:
	for res in GameState.resources:
		GameState.resources[res] = 0.0
	tell()

static func tugra(n: int) -> void:
	GameState._earn(n, "Yönetici paneli")
	tell()

static func berat(days: int) -> void:
	GameState.profile["berat_until"] = maxi(int(GameState.profile["berat_until"]), int(GameState.now())) + days * 86400
	tell()

static func no_berat() -> void:
	GameState.profile["berat_until"] = 0
	GameState.profile["ledger_until"] = 0
	GameState.profile["boosts"] = {}
	tell()

## The next loyalty rank; after the last one it starts over.
static func next_rank() -> void:
	GameState.profile["vip_points"] = GameState.vip_points() + GameState.vip_next() if GameState.vip_next() > 0 else 0
	tell()

static func fill_town() -> void:
	GameState.population = maxf(GameState.population, GameState.housing_cap())
	tell()

# --- Time -------------------------------------------------------------------------------------

## The game's clock runs ahead; all that would have happened happens. When the game
## is opened again, GameState._mend_clock brings every date back to the phone's day.
static func skip(seconds: float) -> void:
	GameState.clock_offset += seconds
	GameState.advance()
	tell()

static func end_builds() -> int:
	var n := 0
	for c in GameState.cities:
		for job in c["queue"]:
			job["finish"] = GameState.now()
			n += 1
		if not c["towers"]["job"].is_empty():
			c["towers"]["job"]["finish"] = GameState.now()
			n += 1
	GameState.advance()
	tell()
	return n

static func end_training() -> int:
	var n := 0
	for c in GameState.cities:
		for batch in c.get("training", []):
			batch["finish"] = GameState.now()
			n += 1
	if not GameState.forge_job.is_empty():
		GameState.forge_job["finish"] = GameState.now()
		n += 1
	GameState.advance()
	tell()
	return n

## Every fleet and army reaches the end of the leg it is on; a siege fights its next round.
static func end_trips() -> int:
	var n := 0
	for m in GameState.missions:
		var key: String = {"out": "arrive", "back": "back", "siege": "next_round", "gate": "next_round", "sea": "next_round"}.get(m["phase"], "")
		if key != "" and (m["phase"] in ["gate", "sea"] or not GameState.akin_waits(m["id"])):
			m[key] = minf(float(m[key]), GameState.now())
			if m["kind"] == "attack_in":
				m["back"] = m[key]
			n += 1
	GameState.advance()
	tell()
	return n

## The war horns at once, for two hours; goods for the purse; the nearest hisar or karakol for us.
static func horns() -> String:
	GameState.forts.drill()
	tell()
	return "Bütün hisarlarda savaş iki saat sürecek. İttifak › Hisarlar'dan ordu gönder."

static func purse() -> String:
	if GameState.forts.mine() == "":
		return "Önce bir ittifaka katıl."
	for res in GameState.yurt.GOODS:
		GameState.yurt._put(GameState.yurt.ours(), "Yönetici", "koydu", res, 200000, GameState.now())
	GameState.yurt._changed()
	tell()
	return "Ortak kasaya her maldan 200.000 kondu."

static func fort(of: String) -> String:
	var f: RefCounted = GameState.forts
	if f.mine() == "":
		return "Önce bir ittifaka katıl."
	if f.held(f.mine(), of).size() >= int(f.rules["kinds"][of]["most"]):
		return "İttifakınız bundan fazlasını tutamaz."
	var ids: Array = GameData.strongholds(of).filter(func(id): return not f.ours(id))
	ids.sort_custom(func(a, b): return GameData.island_distance(GameState.city["island"], a) < GameData.island_distance(GameState.city["island"], b))
	f._take(ids[0], f.mine(), GameState.now())
	tell()
	return "%s artık sizin." % GameData.island_brief(ids[0])["name"]

## Another alliance takes the Taht, and its Serdar has an honour and a blow for us.
static func rival_lord() -> String:
	var f: RefCounted = GameState.forts
	var others: Array = GameState.alliance.get("alliances", []).filter(func(a): return a["id"] != f.mine())
	if others.is_empty() or Alliance.remote():
		return "Başka ittifak yok."
	var now := GameState.now()
	f._take("taht", others[0]["id"], now)
	GameState.advance()
	var me := {"id": "me", "name": GameState.profile["name"], "tag": f.alliance(f.mine()).get("tag", ""), "of": f.mine()}
	GameState.fermans._write("harac", me, now)
	GameState.fermans._write("mimar", me, now)
	tell()
	return "Taht %s ittifakında. Serdar sana bir rütbe, bir ceza verdi: İttifak › Hisarlar." % others[0]["name"]

## The season ends now, whoever is ahead.
static func season_over() -> String:
	var f: RefCounted = GameState.forts
	if f.table().is_empty() and f.mine() != "":
		f.fame_for(f.mine(), 10)
	f.drill_end()
	tell()
	return "Sezon bitti, yenisi başladı. İttifak › Hisarlar › Sezon'a bak."

static func lead() -> String:
	var a: Dictionary = GameState.yurt._record()
	if a.is_empty() or Alliance.remote():
		return "Önce bir ittifaka katıl."
	for m in a["members"]:
		m["rank"] = "lider" if m["id"] == "me" else "uye" if m["rank"] == "lider" else m["rank"]
	GameState.yurt._changed()
	tell()
	return "Artık ittifakının liderisin."

static func new_day() -> void:
	GameState.daily["last"] = GameState.day_key(GameState.now() - 86400.0)
	GameState.daily["streak"] = maxi(1, int(GameState.daily.get("streak", 0)))
	GameState.tasks = {}
	GameState._ensure_tasks()
	var feast: Dictionary = GameState.profile.get("season", {})
	if not feast.is_empty():
		feast["last"] = ""
	tell()

## Name of the feast it jumped to, or "".
static func next_feast() -> String:
	var found: Array = preload("res://scripts/core/season.gd").next(GameState.now())
	if found.is_empty():
		return ""
	skip(float(found[1]) - GameState.now() + 3600.0)
	return found[0]["name"]

# --- Town and learning ------------------------------------------------------------------------

static func level_all(level: int) -> void:
	GameState.queue.clear()
	for id in GameState.plots:
		var plot: Dictionary = GameState.plots[id]
		if String(plot["building"]) != "":
			plot["level"] = clampi(level, 1, GameData.max_level(plot["building"]))
	_settle_down()

## Something on every empty plot, at the lowest level.
static func build_all() -> int:
	var n := 0
	for id in GameState.plots:
		var fits := GameState.buildable_on(id)
		if not fits.is_empty():
			GameState.plots[id] = {"building": fits[0], "level": 1}
			n += 1
	_settle_down()
	return n

static func _settle_down() -> void:
	GameState._memo.clear()
	GameState.population = maxf(GameState.population, GameState.housing_cap() * 0.8)
	tell()

static func learn_all() -> void:
	for r in GameData.research:
		if not r.has("locked") and not GameState.has_research(r["id"]):
			GameState.researched.append(r["id"])
	tell()

static func ilim(n: int) -> void:
	GameState.ilim += n
	tell()

static func ships(n: int) -> void:
	GameState.ships += n
	tell()

# --- Army ----------------------------------------------------------------------------------------

static func units(unit_id: String, n: int) -> void:
	var home := GameState.units_home()
	home[unit_id] = maxi(0, int(home.get(unit_id, 0)) + n)
	if home[unit_id] == 0:
		home.erase(unit_id)
	tell()

static func army(n: int) -> void:
	for id in GameData.units:
		var home := GameState.units_home()
		home[id] = int(home.get(id, 0)) + (n if GameData.unit(id).get("kind", "") == "land" else maxi(1, n / 5))
	tell()

static func no_army() -> void:
	GameState.units_home().clear()
	tell()

## A raid only to try it out: a camp of this level and an army that suits it. Nothing is won or lost.
## town: against a governor's town of about that level instead of a camp.
static func try_akin(level: int, town := false) -> RefCounted:
	var place := {}
	if town:
		var best := 99
		for island in GameData.island_ids():
			for n in GameData.island_data(island).get("neighbors", []):
				if not n.get("camp", false) and String(n.get("owner", "")) != "" and absi(int(n["level"]) - level) < best:
					best = absi(int(n["level"]) - level)
					place = preload("res://scripts/town_view.gd").for_akin(island, n["spot"])
			if best == 0:
				break
	var guard: Dictionary = GameState._ai_base(GameState.city["island"], level, not town)["units"]
	var men := GameState.Battle.count(guard)
	var army := {}
	for one in [["yeniceri", 0.45, 1], ["azap", 0.3, 1], ["kemankes", 0.35, 1], ["lagimci", 0.12, 1], ["tufekci", 0.15, 5], ["sipahi", 0.1, 5], ["humbaraci", 0.08, 8], ["topcu", 0.04, 8], ["cerrah", 0.04, 8], ["deli", 0.05, 12]]:
		if level >= int(one[2]):
			army[one[0]] = maxi(3 if one[0] != "topcu" else 1, roundi(men * float(one[1])))
	var a := GameState.Akin.new()
	a.setup(army, guard, level, GameState.battle_bonus(), randi() % 100000, place)
	return a

## The player's own town under a storm; sky: "gece", or "yagmur" for a night of rain and thunder.
static func try_defense(times: float, sky := "") -> RefCounted:
	var a: RefCounted = GameState.drill_defense(times)
	if sky != "":
		a.night = true
		a.air = sky if sky != "gece" else ""
		a._look_up()
	return a

# --- Trouble -------------------------------------------------------------------------------------

## The first governor of the city's island, or of the home island.
static func rival() -> Dictionary:
	for island in [GameState.city["island"], GameData.home_island()]:
		for n in GameData.island_data(island).get("neighbors", []):
			if String(n.get("owner", "")) != "":
				return n.merged({"island": island})
	return {}

## An army, or a fleet, that arrives in so many seconds. goal: "loot", "occupy" or "blockade".
static func attack(goal: String, level: int, seconds: float) -> bool:
	var foe := rival()
	if foe.is_empty():
		return false
	GameState._drop_shield()
	var strength: Dictionary = GameState._ai_base(foe["island"], level)
	var fleet: Dictionary = strength["fleet"] if not strength["fleet"].is_empty() else {"kadirga": level}
	var t := GameState.now()
	GameState.missions.append({
		"id": "m_%d" % GameState._next_id, "kind": "attack_in", "from": "", "owner": foe["owner"], "town": foe.get("city", ""),
		"origin": foe["island"], "origin_spot": foe["spot"], "to": GameState.city["id"], "island": GameState.city["island"], "spot": GameState.city["spot"],
		"goal": goal, "level": level, "fleet": fleet if goal == "blockade" else {}, "units": strength["units"] if goal != "blockade" else {},
		"cargo": {}, "ships": 0, "depart": t, "arrive": t + seconds, "back": t + seconds, "phase": "out",
	})
	GameState._next_id += 1
	tell()
	GameState.attack_incoming.emit(GameState.missions[-1])
	return true

## The enemy is in the town (or before the port) at once, without a fight.
static func seize(side: String) -> bool:
	var foe := rival()
	if foe.is_empty():
		return false
	var strength: Dictionary = GameState._ai_base(foe["island"], 6)
	var force: Dictionary = strength["units"] if side == GameState.siege.TOWN else (strength["fleet"] if not strength["fleet"].is_empty() else {"kadirga": 4})
	GameState.siege.seize(GameState.current, side, foe["owner"], force, 6, GameState.now())
	tell()
	return true

static func free_town() -> void:
	for side in [GameState.siege.TOWN, GameState.siege.PORT]:
		if GameState.siege.holder(side) != "":
			GameState.siege.release(GameState.current, side)
	tell()

## The town's bribery, straight to this share (it fades by itself as always).
static func graft(share: float) -> void:
	GameState.city["graft"] = share
	tell()

## The town burns as after a sack.
static func burn() -> void:
	GameState.city["burnt_at"] = GameState.now()
	tell()
