extends Node
## The player's empire: cities (plots, resources, population, queue), island
## sites, research, ships and sea missions. Everything is plain data with Unix timestamps so the
## same state can later move to a server without being rewritten.

signal ornament_changed
signal plot_changed(plot_id: String)
signal queue_changed
signal resources_changed
signal site_changed(resource: String)
signal research_changed
signal job_finished(job: Dictionary)
signal profile_changed
signal city_changed
signal missions_changed
signal mission_arrived(mission: Dictionary)
signal army_changed
signal report_added(report: Dictionary)
signal reports_changed
signal quest_changed
signal treaties_changed
signal attack_incoming(mission: Dictionary)
## A city or its port was seized, freed, or the holders lost men.
signal siege_changed
## The Sultan's protection ended because the player attacked.
signal shield_changed
## Stands for the player himself where a ruler's name is asked for.
const ME := "*"
signal pirate_changed
signal abide_changed(island_id: String)
signal works_changed
signal towers_changed
signal work_risen(id: String, stage: int)
signal tale_changed
signal conquest_changed
signal forge_finished(job: Dictionary)
signal cruise_finished(cruise: Dictionary)
signal spies_changed
## Player actions, for sounds and effects.
signal upgrade_started(plot_id: String)
signal training_started(unit_id: String)
signal quest_claimed
signal daily_claimed(reward: Dictionary)
signal news_changed
signal gifts_changed
## The people of a city are losing heart: once each time their mood falls low.
signal mood_fell(index: int)
signal tasks_changed
signal city_renamed(index: int)
signal realm_changed
## Every counted deed (builds, trained, donated…) for weekly goals such as alliance tasks.
signal counted(key: String, n: int)

const SAVE_VERSION := 10
## The islands were laid out anew in 3 (data/world.json); towns of older saves may need a new place.
const SEA_VERSION := 3
const Battle := preload("res://scripts/core/battle.gd")
const Realm := preload("res://scripts/core/realm.gd")
const OwnArma := preload("res://scripts/own_arma.gd")
const Season := preload("res://scripts/core/season.gd")
const Siege := preload("res://scripts/core/siege.gd")
const Vali := preload("res://scripts/core/vali.gd")
const Meydan := preload("res://scripts/core/meydan.gd")
const Sohbet := preload("res://scripts/core/sohbet.gd")
const Isim := preload("res://scripts/core/isim.gd")
const DayLight := preload("res://scripts/day_light.gd")
const Akin := preload("res://scripts/core/akin.gd")
const Allies := preload("res://scripts/core/allies.gd")
const Pazar := preload("res://scripts/core/pazar.gd")
const Pasa := preload("res://scripts/core/pasa.gd")
const Eser := preload("res://scripts/core/eser.gd")
const Kule := preload("res://scripts/core/kule.gd")
const Goc := preload("res://scripts/core/goc.gd")
const Yurt := preload("res://scripts/core/yurt.gd")
const Hisar := preload("res://scripts/core/hisar.gd")
const Ferman := preload("res://scripts/core/ferman.gd")
const Olay := preload("res://scripts/core/olay.gd")
const Fetih := preload("res://scripts/core/fetih.gd")
const Devriye := preload("res://scripts/core/devriye.gd")
const Naval := preload("res://scripts/core/naval.gd")
const Settle := preload("res://scripts/core/settle.gd")
const Kesif := preload("res://scripts/core/kesif.gd")
const MAX_REPORTS := 30
const MAX_NEWS := 60
## The four advisors, as in the top right corner of the screen.
const ADVISORS := ["kethuda", "serasker", "muderris", "reisulkuttap"]
const DEFAULT_SAVE_PATH := "user://payitaht_save.json"
const TRAIN_LINE := 4   # batches that may wait behind the one at drill, with the Berat
const QUEUE_SLOTS := 1
const BURN_SECONDS := 3600.0   # a town that was sacked burns this long
## Longest step used when integrating offline time; population growth and
## storage caps stay accurate without simulating every second.
const MAX_STEP := 300.0

enum Result { OK, BUSY, MAX_LEVEL, UNKNOWN_PLOT, NO_BUILDING, WRONG_PLOT, ALREADY_BUILT, NOT_ENOUGH, LOCKED }

enum Mission { OK, NO_SHIPS, NOT_ENOUGH, NO_CARGO, BAD_TARGET, SPOT_TAKEN, NO_PALACE, MAX_CITIES, NO_POPULATION, NO_TROOPS, NO_ACTIONS, OCCUPIED, PORT_SHUT, TOO_MUCH, MOVING, SETTLING, RESERVED }
enum SpyTask { OK, UNKNOWN, NO_SPY, BUSY, NOT_ENOUGH }
enum Army { OK, UNKNOWN, NO_BUILDING, LEVEL_LOW, NEEDS_RESEARCH, BUSY, NOT_ENOUGH, NO_PEOPLE, BAD_COUNT, FULL }
enum Diplo { OK, ALREADY, NO_KERVANSARAY, FULL, GRUDGE }
enum Forge { OK, UNKNOWN, NO_TOPHANE, LEVEL_LOW, MAX, BUSY, NOT_ENOUGH }
enum Abide { OK, NO_CAMI, ACTIVE, RESTING }
enum Pirate { OK, UNKNOWN, NO_FORTRESS, LEVEL_LOW, BUSY, NOT_ENOUGH, BAD_COUNT, FULL, COOLDOWN, NO_CREW, PORT_SHUT }

var save_path := DEFAULT_SAVE_PATH
## Added to the system clock. Tests and debug tools move time with it.
var clock_offset := 0.0

## Each city: {"id", "name", "island", "spot", "plots", "queue", "resources", "population", "workers"}.
## plots: plot_id -> {"building", "level"}; queue: [{"plot", "building", "target_level", "start", "finish", "cost"}];
## workers: site resource or "ilim" -> count; units: unit_id -> count at home;
## training: [{"building", "unit", "count", "start", "finish", "cost", "people"}], in each building one after another.
var cities: Array[Dictionary] = []
## Index of the city the screens show; the city API below works on it.
var current := 0
var ilim := 0.0
var researched: Array[String] = []
## island_id -> resource -> {"level": int, "progress": float donated toward next level}
var island_sites: Dictionary = {}
var ships := 0
## [{"id", "kind": "transport"|"colonize", "from", "to", "island", "spot", "cargo", "ships",
##   "depart", "arrive", "back", "phase": "out"|"back"}]; raids also carry "units", "fleet", "report".
var missions: Array[Dictionary] = []
var _next_id := 1
## "island:spot" -> {"units", "fleet", "stock", "at"}: neighbour towns after a raid.
## Towns never raided are not stored; they sit at full strength.
var ai_cities: Dictionary = {}
## Battle reports, newest first.
var reports: Array[Dictionary] = []
## Index into GameData.quests of the Vezir's current advice.
var quest_step := 0
## Random id of this playthrough; tells a cloud save of the same game from another game.
var game_id := ""
## Counters for quests: "raids_won".
var stats: Dictionary = {}
## Governors (neighbour owners) with a culture treaty.
var treaties: Array[String] = []
## Governor -> Unix time until which they refuse friendship.
var grudges: Dictionary = {}
## Eşkıya yatakları: island id -> level (each win makes the band stronger and richer).
var camps: Dictionary = {}
## Korsanlık, shared by the empire: {"points", "crew", "cruise", "convert", "raid",
## "season", "season_start", "captains": id -> {"stolen", "lost"}, "cooldowns", "next_attack", "attacker"}.
var pirate: Dictionary = {}
## island_id -> {"level", "progress", "active_until", "ready_at"}; islands never touched are level 1.
var abides: Dictionary = {}
## Tophane levels for the whole empire: unit_id -> {"attack": n, "armor": n}.
var upgrades: Dictionary = {}
## The running Tophane job: {"unit", "kind", "level", "city", "start", "finish", "cost"} or {}.
var forge_job: Dictionary = {}
## Spies planted in foreign towns: {"id", "from", "island", "spot", "since", "task", "task_end", "chance"}.
var spies: Array = []
## Daily reward streak: {"last": "YYYY-MM-DD", "streak": n}.
var daily: Dictionary = {}
## Today's three tasks: {"day", "list": [ids], "base": {id: counter at dawn}, "claimed"}.
var tasks: Dictionary = {}
## Achievements whose reward was taken.
var achievements: Array = []
## Advisor news, newest first: {"advisor", "text", "time", "read", "city"}.
var news: Array = []
## The player: {"name", "flag" (colour index), "intro" (story seen), "notify": {"build", "attack", "daily"}}.
var profile: Dictionary = {}
## Offline alliance world (scripts/net/alliance.gd keeps it; saved with the game).
var alliance: Dictionary = {}
## The boards of the islands' squares, kept by meydan.
var square: Dictionary = {}
## Orders, charity, standing routes, build plans, black market, rest (scripts/core/realm.gd).
var realm: Realm = Realm.new(self)
## Cities and ports in enemy hands: scripts/core/siege.gd.
var siege: Siege = Siege.new(self)
## Governors of the towns we occupy, customs of the ports we shut.
var vali: Vali = Vali.new(self)
var meydan: Meydan = Meydan.new(self)
## The talk of the world, the islands and the alliance.
var talk: Sohbet = Sohbet.new(self)
var allies: Allies = Allies.new(self)
var bazaar: Pazar = Pazar.new(self)
var pashas: Pasa = Pasa.new(self)
var works: Eser = Eser.new(self)
## The towers inside the walls of the cities, built by the ruler.
var towers: Kule = Kule.new(self)
var tales: Olay = Olay.new(self)
var campaign: Fetih = Fetih.new(self)
var patrol: Devriye = Devriye.new(self)
## A town on its way to live beside its alliance.
var goc: Goc = Goc.new(self)
## The island of our alliance, its külliye and its purse.
var yurt: Yurt = Yurt.new(self)
## Karakols, Büyük Hisars, the Taht and the toll of the straits (core/hisar.gd).
var forts: Hisar = Hisar.new(self)
## The orders of Cihan Serdarı: who is honoured and who is struck.
var fermans: Ferman = Ferman.new(self)
var naval: Naval = Naval.new(self)
## Our offers on the rulers' market; scripts/core/pazar.gd.
var pazar: Dictionary = bazaar.fresh()
## Founding sancaks and choosing the capital.
var settle: Settle = Settle.new(self)
const FLAG_COLORS := ["b3262b", "2f6b5a", "3b5f9c", "7a3f8c", "b3872a", "3a3a3a", "1f8a94", "1c2f57", "c2571f", "6e1f3a", "6b7a2a", "8a5a3c",
	"e6d8b8", "dba52a", "2c8a3e", "103f34", "4a90c4", "c4496a", "647583", "e07a2c"]
const FLAG_NAMES := ["Al", "Çam yeşili", "Deniz mavisi", "Mor", "Hardal", "Kömür", "Turkuaz", "Gece mavisi", "Kiremit", "Vişne", "Zeytin", "Toprak",
	"Fildişi", "Altın sarısı", "Zümrüt", "Orman", "Gök mavisi", "Gül", "Çelik", "Turuncu"]
## The player's arma (emblem) on the profile medallion: assets/ui/emblems/<id>.webp.
const EMBLEMS := ["hilal", "yildiz", "lale", "nar", "selvi", "gemi", "kule", "pala", "kalkan", "kartal",
	"capa", "gunes", "yay", "tug", "karanfil", "anahtar", "kandil", "migfer", "top", "teber", "kilic", "zeytin", "ruzgar", "kopru", "kavuk", "kitap", "kurt", "aslan",
	"boga", "geyik", "ayi", "at", "baykus", "yilan", "akrep", "yunus", "ari", "koc", "fil", "atnali", "terazi", "kumsaati", "yaba", "oklar", "gurz", "hancer", "dumen", "fener",
	"gul", "simsek", "alev", "dag", "yuzuk", "ibrik", "cinar", "basak", "uzum", "davul", "nazar", "sorguc"]
## As the picker lays them out.
const EMBLEM_GROUPS := {
	"Hayvanlar": ["kurt", "aslan", "kartal", "at", "atnali", "boga", "geyik", "ayi", "koc", "fil", "baykus", "yunus", "yilan", "akrep", "ari"],
	"Cenk": ["kilic", "pala", "hancer", "teber", "gurz", "yay", "oklar", "kalkan", "migfer", "top"],
	"Deniz": ["gemi", "capa", "dumen", "fener", "yaba"],
	"Gök ve toprak": ["hilal", "yildiz", "gunes", "simsek", "alev", "cinar", "selvi", "lale", "gul", "karanfil", "zeytin", "nar", "uzum", "basak", "dag"],
	"Şan ve uğur": ["sorguc", "kavuk", "tug", "davul", "yuzuk", "terazi", "anahtar", "kule", "kopru", "ruzgar", "kitap", "kandil", "ibrik", "kumsaati", "nazar"],
}
const EMBLEM_NAMES := {"hilal": "Hilal", "yildiz": "Sekiz köşeli yıldız", "lale": "Lale", "nar": "Nar",
	"selvi": "Selvi", "gemi": "Kadırga", "kule": "Kule", "pala": "Pala", "kalkan": "Kalkan", "kartal": "Kartal",
	"capa": "Çapa", "gunes": "Güneş", "yay": "Ok ve yay", "tug": "Tuğ", "karanfil": "Karanfil", "anahtar": "Kale anahtarı", "kandil": "Kandil", "migfer": "Miğfer",
	"top": "Top", "teber": "Teber", "kilic": "Çifte kılıç", "zeytin": "Zeytin dalı", "ruzgar": "Rüzgâr gülü", "kopru": "Köprü", "kavuk": "Kavuk", "kitap": "Kitap", "kurt": "Bozkurt", "aslan": "Aslan",
	"boga": "Boğa", "geyik": "Geyik", "ayi": "Ayı", "at": "At", "baykus": "Baykuş", "yilan": "Yılan", "akrep": "Akrep", "yunus": "Yunus", "ari": "Arı", "koc": "Koç", "fil": "Fil",
	"atnali": "Nal ve nazar", "terazi": "Terazi", "kumsaati": "Kum saati", "yaba": "Üç dişli yaba", "oklar": "Üç ok", "gurz": "Çifte gürz", "hancer": "Hançer", "dumen": "Dümen", "fener": "Deniz feneri",
	"gul": "Gül", "simsek": "Şimşek", "alev": "Alev", "dag": "Yüce dağ", "yuzuk": "Yakut yüzük", "ibrik": "İbrik", "cinar": "Ulu çınar", "basak": "Başak", "uzum": "Üzüm", "davul": "Davul", "nazar": "Nazar", "sorguc": "Sorguç", "ozel": "Kendi sancağın"}
const NAME_MIN := 2
const NAME_MAX := 20
## True while advance() integrates a step, so time-limited bonuses use the simulated clock.
var _in_simulation := false
## Bonuses worked out for the stretch being simulated ("city/key" -> value):
## nothing they rest on changes between two events.
var _memo: Dictionary = {}
## Sum of every finished research by effect, and the list it was made for.
var _research_sums: Dictionary = {}
var _research_known := 0

var city: Dictionary:
	get: return cities[current] if current < cities.size() else {}
var plots: Dictionary:
	get: return city.get("plots", {})
var queue: Array:
	get: return city.get("queue", [])
var resources: Dictionary:
	get: return city.get("resources", {})
var population: float:
	get: return float(city.get("population", 0.0))
	set(value): city["population"] = value
var workers: Dictionary:
	get: return city.get("workers", {})
## The current city's island sites, keyed by resource.
var sites: Dictionary:
	get: return island_sites.get(city.get("island", ""), {})
var created_at := 0.0
## A new game nobody has entered yet: its first hours wait for the player (begin_reign).
var unseen := false
var last_tick := 0.0
## How far this game was moved back because the phone's clock was ("skew"), and how much
## of that the town has lived ahead of its time and still has to stand still for ("owed").
var time_debt := {"skew": 0.0, "owed": 0.0}
var _catching := false
var _dirty := false
var _save_timer := 0.0
## The town moves on and the counters are drawn this often, not on every frame.
const PULSE := 0.2

func _ready() -> void:
	open_or_begin()

## Opens the save, or begins anew when there is none or nothing of it can be read.
func open_or_begin() -> void:
	var there := FileAccess.file_exists(save_path)
	if load_game():
		return
	new_game()
	if there:
		add_news("divan", "Kayıt dosyası okunamadı, yedeği de yoktu; yeni bir devlet kuruldu. Eski dosya silinmedi, kenarda duruyor.", now(), 0)
	save_game()

var _tell := false

func _process(delta: float) -> void:
	if absf(now() - last_tick) >= PULSE:
		if time_debt["skew"] > 0.0 and now() - last_tick > CLOCK_SLACK:
			from_dict(to_dict())   # back from an absence: the debt is paid first
		advance()
		_tell = true
	elif _tell:
		# The pages are told in the next picture: both at once cost phones a frame every second.
		_tell = false
		resources_changed.emit()
	_save_timer += delta
	# What the hours bring is reckoned from the last saving; unless something happened it can wait.
	if _dirty or _save_timer >= 45.0:
		save_game()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			save_game()
		# Coming back needs nothing here: the next frame catches up (_process). Android sends
		# the news before the screen is ready again, and a picture loaded then stays black.

func now() -> float:
	return Time.get_unix_time_from_system() + clock_offset

# --- State -----------------------------------------------------------------

func new_game() -> void:
	cities.clear()
	island_sites.clear()
	missions.clear()
	ai_cities.clear()
	reports.clear()
	quest_step = 0
	game_id = "%08x%08x" % [randi(), randi()]
	stats.clear()
	treaties.clear()
	grudges.clear()
	camps.clear()
	news.clear()
	profile = _default_profile()
	alliance = {}
	pazar = bazaar.fresh()
	pashas.read([])
	works.read({})
	tales.read({})
	campaign.read({})
	patrol.read({})
	forts.begin(now())
	fermans.read({})
	goc.read({})
	square = {}
	talk.read({})
	realm.reset()
	pirate = {"points": 0.0, "crew": 0, "season": 1}
	abides.clear()
	upgrades.clear()
	forge_job = {}
	spies.clear()
	daily = {}
	tasks = {}
	achievements = []
	current = 0
	ships = 0
	_next_id = 1
	created_at = now()
	unseen = true
	last_tick = created_at
	time_debt = {"skew": 0.0, "owed": 0.0}
	ilim = 0.0
	researched.clear()
	var start_res: Dictionary = GameData.econ("start", {})
	var capital := _make_city(GameData.world.get("home_city", "Payitaht"), GameData.home_island(), GameData.world.get("home_spot", ""))
	for res in capital["resources"]:
		capital["resources"][res] = float(start_res.get(res, 0))
	capital["population"] = float(start_res.get("nufus", 0))
	var start_workers: Dictionary = start_res.get("workers", {})
	for res in capital["workers"]:
		capital["workers"][res] = int(start_workers.get(res, 0))
	for p in GameData.plots:
		var start: Dictionary = p.get("start", {})
		capital["plots"][p["id"]] = {"building": start.get("building", ""), "level": int(start.get("level", 0))}
	cities.append(capital)
	_dirty = true
	_emit_all()

## The player enters the town for the first time: what is counted from the beginning (the early
## bags, the first chests) begins now, however long the cover stood open. Only once.
func begin_reign() -> void:
	if not unseen:
		return
	unseen = false
	advance()
	created_at = now()
	cities[0]["gifts"] = []
	cities[0]["gift_at"] = created_at + GIFT_FIRST
	stats.erase("chests")
	_dirty = true
	gifts_changed.emit()

## A city with empty plots except the starting Divan, no goods and no people.
func _make_city(city_name: String, island_id: String, spot: String) -> Dictionary:
	var c := {
		"id": "city_%d" % _next_id, "name": city_name, "island": island_id, "spot": spot,
		"plots": {}, "queue": [], "resources": {}, "population": 0.0, "workers": {},
		"units": {}, "training": [], "coffee": 0, "gifts": [], "gift_at": 0.0,
	}
	c.merge(Siege.fresh())
	c["towers"] = Kule.fresh()
	_next_id += 1
	for p in GameData.plots:
		var start: Dictionary = p.get("start", {})
		c["plots"][p["id"]] = {"building": start.get("building", ""), "level": int(start.get("level", 0))}
	for res in GameData.econ("resources", []):
		c["resources"][res] = 0.0
	for res in island_resources(island_id):
		c["workers"][res] = 0
	c["workers"]["ilim"] = 0
	c["workers"]["imam"] = 0
	_ensure_sites(island_id)
	return c

func _ensure_sites(island_id: String) -> void:
	if island_sites.has(island_id):
		return
	island_sites[island_id] = {}
	for res in island_resources(island_id):
		island_sites[island_id][res] = {"level": 1, "progress": 0.0}

## Resources an island's sites produce: the shared Koru and its special site.
func island_resources(island_id: String) -> Array[String]:
	var out: Array[String] = ["kereste"]
	var special: String = GameData.island_data(island_id).get("resource", "")
	if special != "":
		out.append(special)
	return out

## Site resources of the current city's island.
func city_sites() -> Array[String]:
	return island_resources(city.get("island", ""))

func switch_city(index: int) -> void:
	if index < 0 or index >= cities.size() or index == current:
		return
	current = index
	_dirty = true
	_emit_all()
	city_changed.emit()

func city_index(city_id: String) -> int:
	for i in range(cities.size()):
		if cities[i]["id"] == city_id:
			return i
	return -1

## City standing on an island spot, if any.
func city_at(island_id: String, spot: String) -> Dictionary:
	for c in cities:
		if c["island"] == island_id and c["spot"] == spot:
			return c
	return {}

## Moves the capital to the spot the online world gave this player. Buildings and
## goods stay; workers of the old island's special site go home.
func relocate_capital(island_id: String, spot: String) -> void:
	move_city(0, island_id, spot)

func move_city(index: int, island_id: String, spot: String) -> void:
	if index < 0 or index >= cities.size() or GameData.island_data(island_id).is_empty():
		return
	var capital: Dictionary = cities[index]
	if capital["island"] == island_id and capital["spot"] == spot:
		return
	capital["island"] = island_id
	capital["spot"] = spot
	_ensure_sites(island_id)
	var old: Dictionary = capital["workers"]
	var fresh := {}
	for res in island_resources(island_id):
		fresh[res] = int(old.get(res, 0))
	fresh["ilim"] = int(old.get("ilim", 0))
	capital["workers"] = fresh
	_dirty = true
	_emit_all()
	city_changed.emit()

## True when another online player's city stands on this spot.
func _remote_taken(island_id: String, spot: String) -> bool:
	var online := get_node_or_null("/root/Online")
	return online != null and not online.remote_city(island_id, spot).is_empty()

func is_capital() -> bool:
	return current == 0

func building_of(plot_id: String) -> String:
	return plots.get(plot_id, {}).get("building", "")

func level_of(plot_id: String) -> int:
	return int(plots.get(plot_id, {}).get("level", 0))

## Plot of the first building of this type, or "" if the city has none.
func plot_with(building_id: String) -> String:
	for plot_id in plots:
		if plots[plot_id]["building"] == building_id:
			return plot_id
	return ""

## Level of a building in the current city, or in city `index` when given.
func building_level(building_id: String, index := -1) -> int:
	var c: Dictionary = city if index < 0 else cities[index]
	for plot_id in c.get("plots", {}):
		if c["plots"][plot_id]["building"] == building_id:
			return int(c["plots"][plot_id]["level"])
	return 0

func job_for(plot_id: String) -> Dictionary:
	for job in queue:
		if job["plot"] == plot_id:
			return job
	return {}

func seconds_left(job: Dictionary) -> int:
	return maxi(0, ceili(float(job.get("finish", 0.0)) - now()))

func job_progress(job: Dictionary) -> float:
	var total := float(job["finish"]) - float(job["start"])
	return 1.0 if total <= 0.0 else clampf((now() - float(job["start"])) / total, 0.0, 1.0)

# --- Economy ---------------------------------------------------------------

func amount(res: String) -> int:
	if res == "nufus":
		return floori(population)
	if res == "ilim":
		return floori(ilim)
	return floori(resources.get(res, 0.0))

func storage_cap() -> float:
	var cap := float(GameData.econ("base_storage", 1500)) + GameData.effect("ambar", "storage", building_level("ambar")) \
		+ GameData.effect("antrepo", "storage", building_level("antrepo"))
	return cap * (1.0 + bonus("storage_pct") / 100.0)

func housing_cap() -> float:
	return float(GameData.econ("base_housing", 0)) + GameData.effect("divan", "housing", building_level("divan")) + bonus("housing")

func happiness() -> float:
	var total := float(GameData.econ("base_happiness", 150)) + bonus("happiness")
	total += treaties.size() * float(GameData.econ("diplomacy", {}).get("treaty_happiness", 12))
	for building_id in ["kahvehane", "hamam", "cami"]:
		total += GameData.effect(building_id, "happiness", building_level(building_id))
	total += coffee_happiness()
	# The palace only cheers the capital.
	if is_capital():
		total += GameData.effect("palace", "happiness", building_level("palace"))
	return total - population * float(GameData.econ("happiness_per_citizen", 1.0))

## Below this the people start to grumble; the Kethüda speaks up long before they leave.
const MOOD_LOW := 40.0
const MOOD_MENDED := 60.0
const MOOD_HOUSES := ["kahvehane", "hamam", "cami"]

func mood_low() -> bool:
	return happiness() < MOOD_LOW

## The one thing that would please the people of this city most easily now.
func mood_advice() -> String:
	if coffee_step() > 0 and not coffee_serving():
		return "Kahve bitti; kahve al ya da ikramı azalt"
	if coffee_step() < coffee_max() and amount("kahve") > 0:
		return "Kahvehane'den daha çok kahve ikram et"
	var least := ""
	for id in MOOD_HOUSES:
		var level := building_level(id)
		if level <= 0:
			if _built_or_queued(id):
				continue
			var need: String = GameData.building(id).get("requires", "")
			if need == "" or has_research(need):
				return "%s kur" % GameData.building_name(id)
			return "%s kurmak için Medrese'de %s araştırmasını bitir" % [GameData.building_name(id), GameData.research_def(need).get("name", "")]
		if least == "" or level < building_level(least):
			least = id
	return "%s seviyesini yükselt" % GameData.building_name(least) if least != "" else "Komşularla kültür anlaşması yap"

## Tells of a mood that has just sunk, once, and again only after it was mended.
func _watch_mood(t: float) -> void:
	var keep := current
	var fell := []
	for i in range(cities.size()):
		current = i
		var joy := happiness()
		if joy < MOOD_LOW and not city.get("mood_low", false):
			city["mood_low"] = true
			add_news("kethuda", "%s: halkın keyfi kaçıyor (%+d). %s." % [city["name"], roundi(joy), mood_advice()], t, i)
			fell.append(i)
		elif joy > MOOD_MENDED and city.get("mood_low", false):
			city["mood_low"] = false
	current = keep
	for i in fell:
		mood_fell.emit(i)

## Citizens per hour; negative when the city is unhappy.
func growth_per_hour() -> float:
	var g := happiness() * float(GameData.econ("growth_per_happiness_hour", 0.1))
	if g > 0.0:
		g *= 1.0 + (GameData.effect("cami", "growth_pct", building_level("cami")) + bonus("growth_pct")) / 100.0
	if g > 0.0 and population >= housing_cap():
		return 0.0
	return g

func total_workers() -> int:
	var total := 0
	for res in workers:
		total += int(workers[res])
	return total

## Most workers this site can take: its level's limit and the free citizens.
func max_workers(res: String) -> int:
	var free := floori(population) - total_workers() + int(workers.get(res, 0))
	var cap := int(GameData.effect("medrese", "scholars", building_level("medrese"))) if res == "ilim" \
		else int(GameData.effect("cami", "imams", building_level("cami"))) if res == "imam" else site_worker_cap(res) + int(site_worker_cap(res) * bonus("overtime_pct") / 100.0)
	return maxi(0, mini(cap, free))

func citizens() -> int:
	return maxi(0, floori(population) - total_workers())

func rate_per_hour(res: String) -> float:
	match res:
		"akce":
			return citizens() * float(GameData.econ("tax_per_citizen_hour", 3.0)) * (1.0 + bonus("tax_pct") / 100.0) * (1.0 - corruption()) * siege.tax_factor() - upkeep() - scholar_pay()
		"ilim":
			return int(workers.get("ilim", 0)) * float(GameData.econ("science_per_scholar_hour", 2.0)) * (1.0 + bonus("science_pct") / 100.0)
	var made := _site_rate(res)
	if res == "kahve":
		made -= coffee_use_per_hour()
	return made

## What the city's workers make of a resource per hour (before any use).
func _site_rate(res: String) -> float:
	if not res in city_sites():
		return 0.0
	var per_worker: Dictionary = GameData.econ("per_worker_hour", {})
	var pct := bonus("wood_pct") if res == "kereste" else bonus("marble_pct") if res == "mermer" else bonus("lux_pct")
	pct += production_boost(res) + bonus("site_pct")
	return working_hands(res) * float(per_worker.get(res, 0.0)) * site_yield(res) * (1.0 + pct / 100.0) * (1.0 - corruption())

## A deep vein gives more to every hand: 1.0 on the first eight levels of a site, more above.
func site_yield(res: String, island_id := "") -> float:
	var table := _site_table(res)
	if table.is_empty():
		return 1.0
	return 1.0 + float(table[clampi(site_level(res, island_id), 1, table.size()) - 1].get("yield", 0)) / 100.0

## Workers counted by what they do: those above the site's limit are in each
## other's way and give only a share of a full day's work.
func working_hands(res: String) -> float:
	var n := int(workers.get(res, 0))
	var full := mini(n, site_worker_cap(res))
	return full + (n - full) * float(GameData.econ("overtime_yield", 0.25))

## Scholars draw a wage instead of paying tax.
func scholar_pay() -> float:
	return int(workers.get("ilim", 0)) * float(GameData.econ("scholar_pay_hour", 3.0))

## Where a resource's hourly figure comes from, for the top bar's detail window.
## {"workers", "base", "pct", "corruption", "gross", "use", "tax", "upkeep", "net"}
func production_breakdown(res: String) -> Dictionary:
	var out := {"workers": 0, "base": 0.0, "pct": 0.0, "corruption": corruption(), "gross": 0.0, "use": 0.0, "tax": 0.0, "upkeep": 0.0, "scholars": 0.0, "net": rate_per_hour(res)}
	if res == "akce":
		out["workers"] = citizens()
		out["base"] = citizens() * float(GameData.econ("tax_per_citizen_hour", 3.0))
		out["pct"] = bonus("tax_pct")
		out["tax"] = out["base"] * (1.0 + out["pct"] / 100.0) * (1.0 - out["corruption"]) * siege.tax_factor()
		out["upkeep"] = upkeep()
		out["scholars"] = scholar_pay()
		return out
	if res in city_sites():
		var per_worker: Dictionary = GameData.econ("per_worker_hour", {})
		out["workers"] = int(workers.get(res, 0))
		out["base"] = working_hands(res) * float(per_worker.get(res, 0.0)) * site_yield(res)
		out["pct"] = (bonus("wood_pct") if res == "kereste" else bonus("marble_pct") if res == "mermer" else bonus("lux_pct")) + production_boost(res) + bonus("site_pct")
		out["gross"] = _site_rate(res)
	if res == "kahve":
		out["use"] = coffee_use_per_hour()
	return out

## Runs `f` with city `index` as the current one, quietly, and puts it back.
func with_city(index: int, f: Callable) -> Variant:
	var keep := current
	current = index
	var result: Variant = f.call()
	current = keep
	return result

## Percent added to a site's output by its workshop (Baltacı Ocağı, Taşçıbaşı...).
func production_boost(res: String, index := -1) -> float:
	var total := 0.0
	for building_id in GameData.workshops("boosts", res):
		total += GameData.effect(building_id, "prod_pct", building_level(building_id, index))
	return total

## Percent taken off construction costs of a resource (Neccarhane, Mimar Odası).
func cost_discount(res: String, index := -1) -> float:
	var total := 0.0
	for building_id in GameData.workshops("discounts", res):
		total += GameData.effect(building_id, "discount_pct", building_level(building_id, index))
	return minf(total, float(GameData.econ("max_discount_pct", 50)))

## Share of tax and site output lost to bribery, 0..1. The capital is ruled by its
## Saray, a colony by its Sancakbeyi Konağı; each level short of the colony count costs a share.
func corruption(index := -1) -> float:
	var i := current if index < 0 else index
	if i >= cities.size():
		return 0.0
	var colonies := cities.size() - 1
	var level := building_level("palace" if i == 0 else "sancakbeyi_konagi", i)
	var share := (colonies - level) * float(GameData.econ("corruption_per_missing_level", 0.25))
	var bribes := graft(i) - float(_graft_rule("unseen"))
	return clampf((maxf(0.0, share) + maxf(0.0, bribes)) * maxf(0.0, 1.0 + bonus("corruption_pct") / 100.0), 0.0, 1.0)

# --- Haste breeds bribery -------------------------------------------------------
#
# Buildings finished overnight, a town emptied into the barracks at once, sacks
# of akçe spent in one go: officials line their pockets. Each adds a little to
# the town's graft; it is capped, a small amount goes unseen, and it fades by
# the hour. An audit clears part of it for akçe.

func _graft_rule(key: String) -> Variant:
	return GameData.econ("graft", {}).get(key, 0.0)

## 0..cap: bribery this town has gathered by haste.
func graft(index := -1) -> float:
	var i := current if index < 0 else index
	return float(cities[i].get("graft", 0.0)) if i < cities.size() else 0.0

func _add_graft(share: float) -> void:
	if share > 0.0:
		city["graft"] = minf(graft() + share, float(_graft_rule("cap")))

## What skipping this many seconds of building adds.
func graft_of_haste(seconds: float) -> float:
	return clampf(seconds / 3600.0 * float(_graft_rule("per_hour_skipped")), 0.0, float(_graft_rule("most_per_skip")))

## What drafting so many people at once adds: a tenth of the town goes unnoticed.
func graft_of_draft(people: int) -> float:
	var share := people / maxf(population, 1.0) - float(_graft_rule("draft_unseen"))
	return clampf(share * float(_graft_rule("per_draft")), 0.0, float(_graft_rule("most_per_draft")))

## What spending so much akçe in one go adds, against what the town can store.
func graft_of_spending(akce: float) -> float:
	return clampf(akce / maxf(storage_cap(), 1.0) * float(_graft_rule("per_store_spent")), 0.0, float(_graft_rule("most_per_spend")))

func audit_cost() -> int:
	return int(_graft_rule("audit_akce")) * maxi(1, building_level("divan"))

## Why the auditors cannot come now, or "".
func audit_check() -> String:
	if graft() <= 0.0:
		return "Müfettişin bulacağı bir şey yok."
	var left := ceili(float(city.get("audit_at", 0.0)) - now())
	if left > 0:
		return "Müfettiş %s sonra yine gelebilir." % format_duration(left)
	return "Teftiş için %d akçe gerekiyor." % audit_cost() if amount("akce") < audit_cost() else ""

## Auditors go through the books: part of the graft is gone at once.
func send_audit() -> String:
	advance()
	var why := audit_check()
	if why != "":
		return why
	resources["akce"] -= audit_cost()
	city["graft"] = maxf(0.0, graft() - float(_graft_rule("audit_clears")))
	city["audit_at"] = now() + float(_graft_rule("audit_hours")) * 3600.0
	_dirty = true
	resources_changed.emit()
	return ""

## What brings corruption down here, in the player's words.
func corruption_advice() -> String:
	var seat := "Saray'ı" if is_capital() else "Sancakbeyi Konağı'nı"
	if cities.size() - 1 > building_level("palace" if is_capital() else "sancakbeyi_konagi"):
		return seat + " yükselt"
	return "Acele işler rüşveti artırdı; zamanla azalır ya da müfettiş gönder"

## Sum of one research effect, e.g. "tax_pct" -> 10.
func bonus(key: String) -> float:
	if not _in_simulation:
		return _bonus_now(key)
	var memo := "%d/%s" % [current, key]
	if not _memo.has(memo):
		_memo[memo] = _bonus_now(key)
	return _memo[memo]

func _bonus_now(key: String) -> float:
	return _research_bonus(key) + _abide_bonus(key) + vip_bonus(key) + realm.bonus(key) + pashas.bonus(key) + works.bonus(key) + tales.bonus(key) + campaign.bonus(key) + yurt.bonus(key) + forts.bonus(key) + fermans.bonus(key) + float(season().get("effects", {}).get(key, 0.0))

func _research_bonus(key: String) -> float:
	var known := researched.hash()
	if known != _research_known:
		_research_known = known
		_research_sums = {}
		for research_id in researched:
			var effects: Dictionary = GameData.research_def(research_id).get("effects", {})
			for k in effects:
				_research_sums[k] = float(_research_sums.get(k, 0.0)) + float(effects[k])
	return _research_sums.get(key, 0.0)

## Tophane upgrades plus research bonuses, as the battle engine takes them; with the gifts
## of the paşa who leads the army, or (guard) who sits behind the walls it storms.
func battle_bonus(pasha := {}, guard := false) -> Dictionary:
	var up := upgrades.duplicate(true)
	var extra := {}
	for key in ["attack_pct", "armor", "naval_attack_pct", "naval_armor", "morale", "wall_damage_pct", "mercy_pct"]:
		var v := bonus(key)
		if v != 0.0:
			extra[key] = v
	if powder_bonus() > 0.0:
		extra["powder_pct"] = powder_bonus()
	if not extra.is_empty():
		up["_bonus"] = extra
	return pashas.arm(up, pasha, guard)

## Percent the best Fişekhane of the realm adds to every blow of gunpowder.
func powder_bonus() -> float:
	var best := 0.0
	for i in cities.size():
		best = maxf(best, GameData.effect("fisekhane", "powder_pct", building_level("fisekhane", i)))
	return best + bonus("powder_pct")

## Construction time after research bonuses.
func build_time(building_id: String, target_level: int) -> int:
	var base := GameData.build_seconds(building_id, target_level)
	return maxi(1, roundi(base * (1.0 + bonus("build_time_pct") / 100.0)))

# --- Research ----------------------------------------------------------------

enum Research { OK, DONE, NEEDS_PREVIOUS, LOCKED, NOT_ENOUGH, UNKNOWN }

func has_research(research_id: String) -> bool:
	return researched.has(research_id)

func check_research(research_id: String) -> Research:
	var def := GameData.research_def(research_id)
	if def.is_empty():
		return Research.UNKNOWN
	if has_research(research_id):
		return Research.DONE
	for required in def.get("requires", []):
		if not has_research(required):
			return Research.NEEDS_PREVIOUS
	if def.has("locked"):
		return Research.LOCKED
	if ilim < float(def["cost"]):
		return Research.NOT_ENOUGH
	return Research.OK

func do_research(research_id: String) -> Research:
	advance()
	var result := check_research(research_id)
	if result != Research.OK:
		return result
	ilim -= float(GameData.research_def(research_id)["cost"])
	researched.append(research_id)
	_count("researched")
	_dirty = true
	research_changed.emit()
	resources_changed.emit()
	return Research.OK

func set_workers(res: String, count: int) -> void:
	if not workers.has(res):
		return
	advance()
	workers[res] = clampi(count, 0, max_workers(res))
	_dirty = true
	resources_changed.emit()

# --- Island sites ----------------------------------------------------------

func _site_table(res: String) -> Array:
	var tables: Dictionary = GameData.econ("site_levels", {})
	return tables.get(res, tables.get("special", []))

func _site(res: String, island_id := "") -> Dictionary:
	var isl := island_id if island_id != "" else String(city.get("island", ""))
	return island_sites.get(isl, {}).get(res, {})

func site_level(res: String, island_id := "") -> int:
	return int(_site(res, island_id).get("level", 1))

func site_max_level(res: String) -> int:
	return _site_table(res).size()

func site_worker_cap(res: String, island_id := "") -> int:
	var table := _site_table(res)
	if table.is_empty():
		return 0
	return int(table[clampi(site_level(res, island_id), 1, table.size()) - 1]["workers"])

## Kereste still needed for the next site level, 0 at the top level.
func site_next_need(res: String, island_id := "") -> int:
	var table := _site_table(res)
	if site_level(res, island_id) >= table.size():
		return 0
	return int(table[site_level(res, island_id)]["donation"])

func site_progress(res: String, island_id := "") -> float:
	return float(_site(res, island_id).get("progress", 0.0))

## The player gives kereste to a site on the current city's island.
func donate(res: String, amount_wanted: int) -> int:
	advance()
	if not sites.has(res) or site_next_need(res) == 0:
		return 0
	var given := mini(amount_wanted, amount("kereste"))
	if given <= 0:
		return 0
	resources["kereste"] -= given
	_add_site_progress(res, given)
	_count("donated", given)
	_dirty = true
	resources_changed.emit()
	return given

func _add_site_progress(res: String, value: float) -> void:
	_add_site_progress_on(city.get("island", ""), res, value)

func _add_site_progress_on(island_id: String, res: String, value: float) -> void:
	var site: Dictionary = island_sites[island_id][res]
	site["progress"] = float(site["progress"]) + value
	var leveled := false
	while site_next_need(res, island_id) > 0 and float(site["progress"]) >= site_next_need(res, island_id):
		site["progress"] = float(site["progress"]) - site_next_need(res, island_id)
		site["level"] = int(site["level"]) + 1
		leveled = true
	if site_next_need(res, island_id) == 0:
		site["progress"] = 0.0
	if leveled:
		_dirty = true
		site_changed.emit(res)

func can_afford(cost: Dictionary) -> bool:
	for res in cost:
		if amount(res) < int(cost[res]):
			return false
	return true

## The moment being lived: behind the phone's clock while an absence is made up for.
## Whatever runs out (Berat, ferman, feast) has to be asked by this one.
func clock() -> float:
	return last_tick if _in_simulation or _catching else now()

## Moves the simulation to `to` (default: now) for every city, stopping at each
## finished job and sea mission so their effects count from that moment on.
func advance(to := -1.0) -> void:
	var target := now() if to < 0.0 else to
	if target <= last_tick:
		_handle_events(last_tick)
		return
	# After a long absence the steps grow, so a month away opens as fast as a day.
	var longest := clampf((target - last_tick) / 400.0, MAX_STEP, 3600.0)
	while last_tick < target:
		var segment_end := minf(target, _next_event_after(last_tick))
		_memo.clear()
		while last_tick < segment_end:
			var step := minf(longest, segment_end - last_tick)
			_in_simulation = true
			_simulate(step)
			_in_simulation = false
			last_tick += step
		_handle_events(last_tick)

func _next_event_after(t: float) -> float:
	var next := INF
	for c in cities:
		for job in c["queue"]:
			next = minf(next, maxf(float(job["finish"]), t))
		for batch in c.get("training", []):
			next = minf(next, maxf(float(batch["finish"]), t))
	for m in missions:
		match m["phase"]:
			"out":
				next = minf(next, maxf(float(m["arrive"]), t))
			"back":
				next = minf(next, maxf(float(m["back"]), t))
			"siege", "gate", "sea":
				next = minf(next, maxf(float(m["next_round"]), t))
	if not forge_job.is_empty():
		next = minf(next, maxf(float(forge_job["finish"]), t))
	for s in spies:
		if s.get("task", "") != "":
			next = minf(next, maxf(float(s["task_end"]), t))
	for island_id in abides:
		var until := float(abides[island_id].get("active_until", 0.0))
		if until > t:
			next = minf(next, until)
	# Paid and festive bonuses count to their last second and no longer.
	for until in [profile.get("berat_until", 0)] + profile.get("boosts", {}).values():
		if float(until) > t:
			next = minf(next, float(until))
	next = minf(next, Season.edge(t))
	return minf(minf(minf(minf(next, allies.next_event(t)), vali.next_event(t)), siege.next_event(t)), minf(minf(_pirate_next_event(t), bazaar.next_event(t)), minf(minf(realm.next_event(t), pashas.next_event(t)), minf(minf(works.next_event(t), towers.next_event(t)), minf(tales.next_event(t), minf(minf(campaign.next_event(t), patrol.next_event(t)), minf(goc.next_event(t), minf(yurt.next_event(t), minf(forts.next_event(t), fermans.next_event(t))))))))))

func _handle_events(t: float) -> void:
	_ensure_tasks(t)   # what ends after midnight belongs to the new day, seen or not
	var before := _catching
	_catching = t < now() - 1.0
	_events(t)
	_catching = before

func _events(t: float) -> void:
	var keep := current
	var done: Array[Dictionary] = []
	var trained := 0
	for i in range(cities.size()):
		current = i
		for job in _finish_jobs(t):
			job["city"] = cities[i]["name"]
			job["city_index"] = i
			done.append(job)
		var came := _finish_training(t)
		if came > 0:
			trained += came
			add_news("serasker", "%s: talim bitti, yeni birlikler garnizona katıldı." % cities[i]["name"], t, i)
	current = keep
	for job in done:
		add_news("kethuda", "%s: %s seviye %d oldu." % [job["city"], GameData.building_name(job["building"]), int(job["target_level"])], t, job["city_index"])
	# Signals go out only after the current city is restored, so screens
	# never redraw with another city's data.
	if not done.is_empty():
		queue_changed.emit()
	for job in done:
		if job["city_index"] == current:
			plot_changed.emit(job["plot"])
		# Counted when it stands, not when it starts: a job called off is worth nothing.
		_count("builds")
		_count("built_event")
		job_finished.emit(job)
	if trained > 0:
		_count("trained", trained)
		army_changed.emit()
	siege.tick(t)
	_process_missions(t)
	vali.tick(t)
	allies.tick(t)
	bazaar.tick(t)
	pashas.tick(t)
	works.tick(t)
	towers.tick(t)
	tales.tick(t)
	campaign.tick(t)
	patrol.tick(t)
	goc.tick(t)
	yurt.tick(t)
	forts.tick(t)
	fermans.tick(t)
	_process_piracy(t)
	_finish_forge(t)
	_process_spies(t)
	realm.tick(t)
	_watch_mood(t)
	if _grow_gifts(t):
		gifts_changed.emit()

func _simulate(seconds: float) -> void:
	if realm.resting():
		return
	var keep := current
	var hours := seconds / 3600.0
	for i in range(cities.size()):
		current = i
		_simulate_city(hours)
	current = keep
	# Neighbours keep donating to the shared sites while the player is away.
	var neighbour := float(GameData.econ("neighbor_donation_per_hour", 0.0)) * hours
	for island_id in island_sites:
		for res in island_sites[island_id]:
			_add_site_progress_on(island_id, res, neighbour)
		_add_abide_progress(island_id, float(GameData.abides.get("neighbor_donation_per_hour", 0.0)) * hours)

func _simulate_city(hours: float) -> void:
	var cap := storage_cap()
	for res in resources:
		var value: float = resources[res] + rate_per_hour(res) * hours
		# Gold is not stored in the Ambar (and upkeep cannot push it below zero);
		# goods above the cap are lost.
		resources[res] = maxf(value, 0.0) if res == "akce" else clampf(value, 0.0, maxf(cap, resources[res]))
	ilim += rate_per_hour("ilim") * hours
	city["graft"] = maxf(0.0, graft() - float(_graft_rule("fades_per_hour")) * hours)
	if city.has("market"):
		_calm_market(hours)
	_unpaid_army(hours)
	var grown := population + growth_per_hour() * hours
	population = clampf(grown, 0.0, maxf(housing_cap(), population))
	# A shrinking town loses scholars first, then site workers.
	var excess := total_workers() - floori(population)
	var order: Array = ["imam", "ilim"] + city_sites()
	for res in order:
		if excess <= 0:
			break
		var cut := mini(excess, int(workers.get(res, 0)))
		workers[res] = int(workers.get(res, 0)) - cut
		excess -= cut

## An empty treasury that keeps losing money: after a few hours soldiers and
## crews at home start to leave, the dearest first, until the books balance.
func _unpaid_army(hours: float) -> void:
	if resources["akce"] > 0.0 or rate_per_hour("akce") >= 0.0 or upkeep() <= 0.0:
		city["unpaid"] = 0.0
		return
	var rule: Dictionary = GameData.econ("desertion", {})
	city["unpaid"] = float(city.get("unpaid", 0.0)) + hours
	if float(city["unpaid"]) < float(rule.get("after_hours", 4)):
		return
	city["unpaid"] = float(city["unpaid"]) - float(rule.get("every_hours", 2))
	var worst := ""
	for unit_id in units_home():
		if worst == "" or float(GameData.unit(unit_id).get("upkeep", 0)) > float(GameData.unit(worst).get("upkeep", 0)):
			worst = unit_id
	if worst == "":
		return
	var gone := maxi(1, ceili(int(city["units"][worst]) * float(rule.get("share", 0.1))))
	city["units"][worst] = int(city["units"][worst]) - gone
	if int(city["units"][worst]) <= 0:
		city["units"].erase(worst)
	add_news("serasker", "%s: maaş ödenemedi, %d %s firar etti. Akçe geliri artmalı ya da ordu küçülmeli." % [city["name"], gone, GameData.unit(worst).get("name", worst)], last_tick, current)

## Applies the current city's finished jobs and returns them.
func _finish_jobs(t: float) -> Array[Dictionary]:
	var finished: Array[Dictionary] = []
	for job in queue:
		if float(job["finish"]) <= t:
			finished.append(job)
	for job in finished:
		queue.erase(job)
		var safe: bool = job["building"] == "divan" and shielded()
		plots[job["plot"]] = {"building": job["building"], "level": int(job["target_level"])}
		if safe and not shielded():
			stats["shield_off"] = 1
			stats["shield_word"] = 1   # the Vezir still has to say so
		if job["building"] == "divan" and current == 0:
			_tell_opening(int(job["target_level"]), float(job["finish"]))
		_dirty = true
	return finished

## The Serasker tells once what the grown Divanhane opened, with the way to it.
func _tell_opening(level: int, t: float) -> void:
	for o in Kesif.at_level(self, level):
		if o["go"] == "conquest":
			add_news("serasker", "%s yolunda kervanlar yağmalanıyor. Artık fetih seferine çıkabilirsin." % campaign.land(0)["name"], t, -1, o["go"])
		elif o["go"] == "pashas":
			add_news("serasker", "Divanında bir paşaya %syer açıldı. Yer boş durur; gönlünü kazandığın paşa gelip oturur." % ("" if pashas.list.is_empty() else "daha "), t, -1, o["go"])

# --- Construction ----------------------------------------------------------

## Buildings that could go on this empty plot (right plot kind, not built yet).
func buildable_on(plot_id: String) -> Array[String]:
	var result: Array[String] = []
	if building_of(plot_id) != "" or not job_for(plot_id).is_empty():
		return result
	if plot_lock(plot_id) != "":
		return result
	for building_id in GameData.buildings:
		var def := GameData.building(building_id)
		if def.has("requires") and not has_research(def["requires"]):
			continue
		if def.get("boosts", "") != "" and not def["boosts"] in city_sites():
			continue
		if def.get("city", "") == "capital" and not is_capital() or def.get("city", "") == "colony" and is_capital():
			continue
		if GameData.fits_plot(building_id, plot_id) and not _built_or_queued(building_id):
			result.append(building_id)
	return result

func _built_or_queued(building_id: String) -> bool:
	if plot_with(building_id) != "":
		return true
	for job in queue:
		if job["building"] == building_id:
			return true
	return false

func next_level_cost(plot_id: String, building_id := "") -> Dictionary:
	var target := building_of(plot_id)
	if target == "":
		target = building_id
	var cost := discounted(GameData.build_cost(target, level_of(plot_id) + 1))
	var cut := clampf(-bonus("build_cost_pct"), 0.0, 60.0)
	if cut > 0.0:
		for res in cost:
			cost[res] = int(cost[res]) - floori(int(cost[res]) * cut / 100.0)
	return cost

func discounted(cost: Dictionary) -> Dictionary:
	var out := {}
	for res in cost:
		out[res] = int(cost[res]) - floori(int(cost[res]) * cost_discount(res) / 100.0)
	return out

## Why a building cannot go up in this city, or "" when it can: capital-only,
## colony-only, a site the island lacks, or another building's level.
## The study that opens this plot and is still missing, or "".
func plot_lock(plot_id: String) -> String:
	var needs := String(GameData.plot(plot_id).get("research", ""))
	return needs if needs != "" and not has_research(needs) else ""

func lock_reason(building_id: String) -> String:
	var def := GameData.building(building_id)
	match def.get("city", ""):
		"capital":
			if not is_capital():
				return "Yalnız başkentte kurulur"
		"colony":
			if is_capital():
				return "Yalnız sancaklarda kurulur"
	var needs: Dictionary = def.get("needs", {})
	for other in needs:
		if building_level(other) < int(needs[other]):
			return "%s %d. seviye gerekir" % [GameData.building_name(other), int(needs[other])]
	return ""

## Why construction cannot start right now, or Result.OK.
func check_upgrade(plot_id: String, building_id := "") -> Result:
	if not plots.has(plot_id):
		return Result.UNKNOWN_PLOT
	var current := building_of(plot_id)
	var target := current if current != "" else building_id
	if not GameData.has_building(target):
		return Result.NO_BUILDING
	if current == "":
		if plot_lock(plot_id) != "":
			return Result.LOCKED
		if not GameData.fits_plot(target, plot_id):
			return Result.WRONG_PLOT
		if GameData.econ("one_per_city", true) and _built_or_queued(target):
			return Result.ALREADY_BUILT
		var needs: String = GameData.building(target).get("requires", "")
		if needs != "" and not has_research(needs):
			return Result.NO_BUILDING
		if lock_reason(target) != "":
			return Result.LOCKED
	if level_of(plot_id) >= GameData.max_level(target):
		return Result.MAX_LEVEL
	if queue.size() >= queue_slots() or not job_for(plot_id).is_empty():
		return Result.BUSY
	if not can_afford(next_level_cost(plot_id, target)):
		return Result.NOT_ENOUGH
	return Result.OK

## Builds on an empty plot (with building_id) or upgrades the plot's building.
func start_upgrade(plot_id: String, building_id := "") -> Result:
	advance()
	var result := check_upgrade(plot_id, building_id)
	if result != Result.OK:
		return result
	begin_upgrade(plot_id, building_id, now())
	queue_changed.emit()
	plot_changed.emit(plot_id)
	resources_changed.emit()
	upgrade_started.emit(plot_id)
	return Result.OK

## Pays and starts a job that check_upgrade allowed. No signals: the build plan
## also starts jobs in cities that are not on screen.
func begin_upgrade(plot_id: String, building_id: String, start: float) -> void:
	var target := building_of(plot_id)
	if target == "":
		target = building_id
	var target_level := level_of(plot_id) + 1
	var cost := next_level_cost(plot_id, target)
	for res in cost:
		resources[res] -= cost[res]
	queue.append({
		"plot": plot_id, "building": target, "target_level": target_level,
		"start": start, "finish": start + build_time(target, target_level), "cost": cost,
	})
	_dirty = true

## Stops a running job and returns its full cost.
func cancel_job(plot_id: String) -> bool:
	advance()   # a job that has just ended cannot be cashed in
	var job := job_for(plot_id)
	if job.is_empty():
		return false
	queue.erase(job)
	var cost: Dictionary = job.get("cost", {})
	for res in cost:
		resources[res] = resources.get(res, 0.0) + float(cost[res])
	_dirty = true
	queue_changed.emit()
	plot_changed.emit(plot_id)
	resources_changed.emit()
	return true

# --- Saving ----------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "saved_at": now(), "created_at": created_at, "unseen": unseen, "last_tick": last_tick,
		"cities": cities.duplicate(true), "current": current, "island_sites": island_sites.duplicate(true),
		"ilim": ilim, "researched": researched.duplicate(), "ships": ships,
		"missions": missions.duplicate(true), "next_id": _next_id,
		"ai_cities": ai_cities.duplicate(true), "reports": reports.duplicate(true),
		"time_debt": time_debt.duplicate(), "game_id": game_id, "quest_step": quest_step, "quest": String(current_quest().get("id", "")), "stats": stats.duplicate(), "treaties": treaties.duplicate(), "grudges": grudges.duplicate(),
		"pirate": pirate.duplicate(true), "abides": abides.duplicate(true), "upgrades": upgrades.duplicate(true), "forge_job": forge_job.duplicate(true),
		"spies": spies.duplicate(true), "daily": daily.duplicate(), "camps": camps.duplicate(), "news": news.duplicate(true), "profile": profile.duplicate(true),
		"tasks": tasks.duplicate(true), "achievements": achievements.duplicate(), "alliance": alliance.duplicate(true), "square": square.duplicate(true), "talk": talk.data.duplicate(true), "realm": realm.to_dict(), "pazar": pazar.duplicate(true), "pashas": pashas.to_data(), "works": works.data.duplicate(true), "tales": tales.data.duplicate(true), "forts": forts.to_dict(), "fermans": fermans.to_dict(), "campaign": campaign.to_dict(), "patrol": patrol.to_dict(), "goc": goc.data.duplicate(true), "sea": SEA_VERSION,
	}

## A phone whose clock ran ahead and was put right again would leave the town
## standing still until that far day. Every time in the save moves back with it. What the
## town lived too early it owes: it stands still for as long while the player is away, so
## nobody gains by turning the clock on and back (or back and on) again.
const CLOCK_SLACK := 300.0
const CLOCK_LEAP := 7.0 * 86400.0

func _mend_clock(data: Dictionary) -> Dictionary:
	var last := float(data.get("last_tick", data.get("saved_at", 0.0)))
	var ahead := last - now()
	var debt: Dictionary = data.get("time_debt", {}) if data.get("time_debt") is Dictionary else {}
	var skew := maxf(0.0, float(debt.get("skew", 0.0)))
	var owed := clampf(float(debt.get("owed", 0.0)), 0.0, skew)
	if ahead > CLOCK_SLACK:
		# A game begun under a wrong clock owes no more than it has lived.
		owed += minf(ahead, maxf(0.0, last - float(data.get("created_at", last))))
		skew += ahead
		data = _moved_back(data, ahead, last)
		_mend_days(data, owed)
	elif -ahead > CLOCK_SLACK and skew > 0.0:
		var stand := minf(skew if -ahead > CLOCK_LEAP else owed, -ahead)
		data = _moved_back(data, -stand, last)
		skew -= stand
		owed = maxf(0.0, owed - stand)
		if owed <= 0.0 and -ahead <= CLOCK_LEAP:
			skew = 0.0
	data["time_debt"] = {"skew": skew, "owed": owed}
	return data

## Presents taken on days that have not come yet stay taken until those days are over.
func _mend_days(data: Dictionary, owed: float) -> void:
	var latest := day_key(now() + owed)
	var kept: Array = [[data.get("daily"), "last"], [data.get("tasks"), "day"]]
	if data.get("profile") is Dictionary:
		kept.append([data["profile"].get("season"), "last"])
	for pair in kept:
		if pair[0] is Dictionary and String(pair[0].get(pair[1], "")) > latest:
			pair[0][pair[1]] = latest

func _moved_back(v: Variant, by: float, last: float) -> Variant:
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _moved_back(v[k], by, last)
		return out
	if v is Array:
		return v.map(func(x): return _moved_back(x, by, last))
	# Only what is plainly a moment near this game's own time, never an amount.
	if (v is float or v is int) and last > 1.0e9 and absf(float(v) - last) < 400.0 * 86400.0:
		return v - by if v is float else v - int(by)
	return v

## Whether this version can open the save at all.
func readable(data: Dictionary) -> bool:
	var version := int(data.get("version", 0))
	if version < 1 or version > SAVE_VERSION:
		return false
	if version < 5:
		return data.get("plots") is Dictionary
	if not data.get("cities") is Array or not data["cities"].all(_whole_city):
		return false
	# Islands of the old sea are gone; Goc.mend finds their towns a new one.
	return int(data.get("sea", 1)) < SEA_VERSION and not data["cities"].is_empty() \
		or data["cities"].any(func(c): return not GameData.island_data(String(c.get("island", ""))).is_empty())

## A town in a save has its buildings and its stores; without them the file is torn, not old.
func _whole_city(c: Variant) -> bool:
	if not c is Dictionary or not c.get("plots") is Dictionary or not c.get("resources") is Dictionary:
		return false
	if c["plots"].is_empty() or not c["plots"].values().all(func(p): return p is Dictionary):
		return false
	return ["akce", "kereste"].all(func(res): return c["resources"].get(res) is float or c["resources"].get(res) is int)

## Whether nothing is missing from the save: every plot says what stands on it, every town has its
## Divanhane, every building and island is known. What fails here may still be readable(); it is
## then the last resort, after the spares, and never becomes a spare itself.
func whole(data: Dictionary) -> bool:
	if not readable(data):
		return false
	if int(data["version"]) < 5:
		return true
	var here := int(data.get("sea", 1)) >= SEA_VERSION
	return data["cities"].all(func(c): return _sound_town(c) and (not here or not GameData.island_data(String(c.get("island", ""))).is_empty()))

func _sound_town(c: Dictionary) -> bool:
	return c["plots"].values().all(_sound_plot) and c["plots"].values().any(func(p): return p["building"] == "divan" and int(p["level"]) > 0)

func _sound_plot(p: Dictionary) -> bool:
	return p.get("building") is String and (p.get("level") is float or p.get("level") is int) and int(p["level"]) >= 0 \
		and (GameData.has_building(p["building"]) if p["building"] != "" else int(p["level"]) == 0)

func from_dict(data: Dictionary) -> bool:
	if not readable(data):
		return false
	var version := int(data["version"])
	var owed := float(data["time_debt"].get("owed", 0.0)) if data.get("time_debt") is Dictionary else 0.0
	data = _mend_clock(data)
	if version >= 5:
		var moved := 0
		if int(data.get("sea", 1)) < SEA_VERSION:
			data = data.duplicate(true)
			moved = Goc.mend(data, now())
		_load_empire(data)
		if moved > 0:
			add_news("kethuda", "Denizin haritası yeniden çizildi. %s aynı malı veren başka bir adada, her şeyiyle ayakta." % ("Bir şehrin" if moved == 1 else "%d şehrin" % moved), now(), 0)
		_hurry_skirmishes()
	else:
		_load_single_city(data, version)
	if time_debt["owed"] > owed + 3600.0:
		add_news("divan", "Telefonun saati ileri gitmiş. Şehir fazladan yaşadığı süreyi (%s) sen yokken dinlenerek kapatacak." % format_span(int(time_debt["owed"])), now(), 0)
	if not shielded():
		stats["shield_off"] = 1
	_emit_all()
	advance()
	forts.bring_back()
	return true

func _load_empire(data: Dictionary) -> void:
	new_game()
	created_at = float(data.get("created_at", now()))
	unseen = data.get("unseen") == true
	last_tick = float(data.get("last_tick", data.get("saved_at", now())))
	time_debt = data["time_debt"]
	_next_id = int(data.get("next_id", 1))
	ilim = float(data.get("ilim", 0.0))
	for research_id in data.get("researched", []):
		if not GameData.research_def(research_id).is_empty():
			researched.append(research_id)
	ships = int(data.get("ships", 0))
	cities.clear()
	island_sites.clear()
	for raw in data["cities"]:
		var island_id := String(raw.get("island", ""))
		if GameData.island_data(island_id).is_empty():
			continue
		var c := _make_city(String(raw.get("name", "Şehir")), island_id, String(raw.get("spot", "")))
		c["id"] = String(raw.get("id", c["id"]))
		_read_city_into(c, raw)
		cities.append(c)
	if cities.is_empty():
		new_game()
		return
	_mend_names()
	for island_id in data.get("island_sites", {}):
		_ensure_sites(island_id)
		for res in island_sites.get(island_id, {}):
			var site: Dictionary = data["island_sites"][island_id].get(res, {})
			island_sites[island_id][res] = {"level": clampi(int(site.get("level", 1)), 1, maxi(1, site_max_level(res))),
				"progress": float(site.get("progress", 0.0))}
	# Saves from before Sancak Nizamı: who already has a Saray or a sancak knows it.
	if not has_research(Settle.STUDY) and (cities.size() > 1 or building_level("palace", 0) > 0):
		researched.append(Settle.STUDY)
	missions.clear()
	for m in data.get("missions", []):
		if typeof(m) == TYPE_DICTIONARY and m.has("arrive") and m.has("back"):
			missions.append(m.duplicate(true))
			if m.has("vali"):
				missions[-1]["vali"] = vali.read(m["vali"])
	if typeof(data.get("ai_cities")) == TYPE_DICTIONARY:
		ai_cities = data["ai_cities"].duplicate(true)
	for r in data.get("reports", []):
		if typeof(r) == TYPE_DICTIONARY:
			reports.append(r.duplicate(true))
	quest_step = _read_quest(data)
	game_id = String(data.get("game_id", game_id))
	if typeof(data.get("stats")) == TYPE_DICTIONARY:
		stats = data["stats"].duplicate()
	for owner in data.get("treaties", []):
		treaties.append(String(owner))
	if typeof(data.get("grudges")) == TYPE_DICTIONARY:
		grudges = data["grudges"].duplicate()
	if typeof(data.get("alliance")) == TYPE_DICTIONARY:
		alliance = data["alliance"].duplicate(true)
	square = meydan.read(data.get("square"))
	talk.read(data.get("talk"))
	pazar = bazaar.read(data.get("pazar"))
	pashas.read(data.get("pashas"))
	works.read(data.get("works"))
	tales.read(data.get("tales"))
	campaign.read(data.get("campaign"))
	patrol.read(data.get("patrol"))
	goc.read(data.get("goc"))
	forts.read(data.get("forts"), last_tick)
	fermans.read(data.get("fermans"))
	realm.from_dict(data.get("realm"))
	profile = _default_profile()
	if typeof(data.get("profile")) == TYPE_DICTIONARY:
		var p: Dictionary = data["profile"]
		profile["name"] = Isim.mend(String(p.get("name", "")), NAME_MIN, NAME_MAX, profile["name"])
		profile["flag"] = clampi(int(p.get("flag", 0)), 0, FLAG_COLORS.size() - 1)
		profile["emblem"] = String(p.get("emblem", "hilal")) if String(p.get("emblem", "")) in EMBLEMS else "hilal"
		profile["own_arma"] = bool(p.get("own_arma", false))
		if typeof(p.get("season")) == TYPE_DICTIONARY:
			profile["season"] = {"key": String(p["season"].get("key", "")), "days": clampi(int(p["season"].get("days", 0)), 0, 60),
				"last": String(p["season"].get("last", "")), "prize": bool(p["season"].get("prize", false))}
		profile["tutor"] = int(p.get("tutor", -1))
		profile["tugra"] = clampi(int(p.get("tugra", 20)), 0, 1000000)
		profile["reward_level"] = clampi(int(p.get("reward_level", 1)), 1, 99)
		profile["ledger_until"] = maxi(0, int(p.get("ledger_until", 0)))
		profile["berat_until"] = maxi(0, int(p.get("berat_until", 0)))
		profile["vip_points"] = clampi(int(p.get("vip_points", 0)), 0, 100000000)
		if typeof(p.get("boosts")) == TYPE_DICTIONARY:
			for key in p["boosts"]:
				if FERMANS.has(key):
					profile["boosts"][key] = maxi(0, int(p["boosts"][key]))
		if typeof(p.get("ornaments")) == TYPE_ARRAY:
			profile["ornaments"] = _known_ornaments(p["ornaments"])
			profile["ornament"] = String(p.get("ornament", "")) if String(p.get("ornament", "")) in profile["ornaments"] else ""
		if typeof(p.get("tugra_log")) == TYPE_ARRAY:
			for line in p["tugra_log"]:
				if typeof(line) == TYPE_DICTIONARY:
					profile["tugra_log"].append({"at": int(line.get("at", 0)), "amount": int(line.get("amount", 0)), "why": String(line.get("why", "")).left(60)})
		profile["intro"] = bool(p.get("intro", true))
		if typeof(p.get("notify")) == TYPE_DICTIONARY:
			for key in profile["notify"]:
				profile["notify"][key] = bool(p["notify"].get(key, true))
	if typeof(data.get("news")) == TYPE_ARRAY:
		for item in data["news"]:
			if typeof(item) == TYPE_DICTIONARY and String(item.get("advisor", "")) in ADVISORS:
				news.append(item.duplicate())
	if typeof(data.get("camps")) == TYPE_DICTIONARY:
		for island_id in data["camps"]:
			if not GameData.island_data(island_id).is_empty():
				camps[island_id] = clampi(int(data["camps"][island_id]), 1, int(_camp_rule().get("max_level", 30)))
	if typeof(data.get("upgrades")) == TYPE_DICTIONARY:
		for unit_id in data["upgrades"]:
			if GameData.units.has(unit_id) and typeof(data["upgrades"][unit_id]) == TYPE_DICTIONARY:
				var cap := int(GameData.army.get("tophane", {}).get("max_level", 3))
				upgrades[unit_id] = {}
				for kind in ["attack", "armor"]:
					var n := clampi(int(data["upgrades"][unit_id].get(kind, 0)), 0, cap)
					if n > 0:
						upgrades[unit_id][kind] = n
	if typeof(data.get("forge_job")) == TYPE_DICTIONARY and GameData.units.has(String(data["forge_job"].get("unit", ""))) and data["forge_job"].has("finish"):
		forge_job = data["forge_job"].duplicate(true)
	if typeof(data.get("daily")) == TYPE_DICTIONARY:
		daily = {"last": String(data["daily"].get("last", "")), "streak": int(data["daily"].get("streak", 0))}
	if typeof(data.get("tasks")) == TYPE_DICTIONARY and typeof(data["tasks"].get("list")) == TYPE_ARRAY \
			and typeof(data["tasks"].get("base")) == TYPE_DICTIONARY:
		var t: Dictionary = data["tasks"]
		var ids: Array = []
		for id in t["list"]:
			if not _task_def(String(id)).is_empty():
				ids.append(String(id))
		var base := {}
		for id in ids:
			base[id] = int(t["base"].get(id, 0))
		tasks = {"day": String(t.get("day", "")), "list": ids, "base": base, "claimed": bool(t.get("claimed", false))}
	for id in data.get("achievements", []):
		if not _achievement_def(String(id)).is_empty() and not String(id) in achievements:
			achievements.append(String(id))
	if typeof(data.get("spies")) == TYPE_ARRAY:
		for s in data["spies"]:
			if typeof(s) == TYPE_DICTIONARY and s.has("from") and s.has("island") and s.has("spot") and s.has("id"):
				var entry: Dictionary = s.duplicate(true)
				if not GameData.army.get("spy", {}).get("tasks", {}).has(String(entry.get("task", ""))):
					entry["task"] = ""
				spies.append(entry)
	if typeof(data.get("abides")) == TYPE_DICTIONARY:
		for island_id in data["abides"]:
			if not GameData.island_data(island_id).is_empty() and typeof(data["abides"][island_id]) == TYPE_DICTIONARY:
				var raw: Dictionary = data["abides"][island_id]
				abides[island_id] = {"level": clampi(int(raw.get("level", 1)), 1, int(GameData.abides.get("max_level", 5))),
					"progress": float(raw.get("progress", 0.0)), "active_until": float(raw.get("active_until", 0.0)), "ready_at": float(raw.get("ready_at", 0.0))}
	if typeof(data.get("pirate")) == TYPE_DICTIONARY:
		pirate.merge(data["pirate"].duplicate(true), true)
	current = clampi(int(data.get("current", 0)), 0, cities.size() - 1)

func _read_city_into(c: Dictionary, raw: Dictionary) -> void:
	for plot_id in raw.get("plots", {}):
		if c["plots"].has(plot_id):
			var p: Dictionary = raw["plots"][plot_id]
			if not p.has("building") and c["plots"][plot_id]["building"] != "":
				continue   # torn: the Divanhane of a new town rather than an empty square
			var b := String(p.get("building", ""))
			c["plots"][plot_id] = {"building": b if GameData.has_building(b) else "", "level": int(p.get("level", 0)) if GameData.has_building(b) else 0}
	c["queue"].clear()
	for job in raw.get("queue", []):
		if c["plots"].has(job.get("plot", "")) and GameData.has_building(job.get("building", "")):
			c["queue"].append({
				"plot": job["plot"], "building": job["building"], "target_level": int(job["target_level"]),
				"start": float(job["start"]), "finish": float(job["finish"]), "cost": job.get("cost", {}),
			})
	for res in c["resources"]:
		c["resources"][res] = float(raw.get("resources", {}).get(res, c["resources"][res]))
	c["population"] = float(raw.get("population", c["population"]))
	c["coffee"] = maxi(0, int(raw.get("coffee", 0)))
	c["unpaid"] = maxf(0.0, float(raw.get("unpaid", 0.0)))
	c["graft"] = clampf(float(raw.get("graft", 0.0)), 0.0, float(_graft_rule("cap")))
	c["audit_at"] = float(raw.get("audit_at", 0.0))
	c["gift_at"] = float(raw.get("gift_at", 0.0))
	if typeof(raw.get("market")) == TYPE_DICTIONARY:
		c["market"] = {}
		for res in raw["market"]:
			if buy_price(res) > 0 and typeof(raw["market"][res]) in [TYPE_FLOAT, TYPE_INT]:
				c["market"][res] = float(raw["market"][res])
	if raw.has("burnt_at"):
		c["burnt_at"] = float(raw["burnt_at"])
	if typeof(raw.get("sacks")) == TYPE_ARRAY:
		c["sacks"] = raw["sacks"].filter(func(x): return typeof(x) in [TYPE_FLOAT, TYPE_INT]).slice(-9)
	Siege.read(c, raw)
	Kule.read(c, raw)
	for g in raw.get("gifts", []):
		if typeof(g) == TYPE_DICTIONARY and c["plots"].has(String(g.get("plot", ""))) and String(g.get("res", "")) in GIFT_RES_ALL + [CHEST]:
			c["gifts"].append({"plot": String(g["plot"]), "res": String(g["res"]), "amount": maxi(0 if g["res"] == CHEST else 1, int(g.get("amount", 1)))})
	for res in c["workers"]:
		c["workers"][res] = int(raw.get("workers", {}).get(res, 0))
	for unit_id in raw.get("units", {}):
		if GameData.units.has(unit_id) and int(raw["units"][unit_id]) > 0:
			c["units"][unit_id] = int(raw["units"][unit_id])
	for batch in raw.get("training", []):
		if typeof(batch) == TYPE_DICTIONARY and GameData.units.has(batch.get("unit", "")) and batch.has("finish"):
			c["training"].append(batch.duplicate(true))

## Saves before version 5 held one city at the top level.
func _load_single_city(data: Dictionary, version: int) -> void:
	new_game()
	unseen = false
	created_at = float(data.get("created_at", now()))
	last_tick = float(data.get("last_tick", data.get("saved_at", now())))
	var raw := data.duplicate(true)
	if version < 2:
		# Version 1 had no economy: keep the starting goods and people.
		raw["resources"] = resources.duplicate()
		raw["population"] = population
		raw["workers"] = workers.duplicate()
	elif version == 2:
		raw["workers"] = {"kereste": int(data.get("wood_workers", workers.get("kereste", 0)))}
	_read_city_into(city, raw)
	if version >= 4:
		ilim = float(data.get("ilim", 0.0))
		for research_id in data.get("researched", []):
			if not GameData.research_def(research_id).is_empty():
				researched.append(research_id)
	if version >= 3:
		for res in sites:
			var site: Dictionary = data.get("sites", {}).get(res, {})
			sites[res] = {"level": clampi(int(site.get("level", 1)), 1, maxi(1, site_max_level(res))),
				"progress": float(site.get("progress", 0.0))}

# --- Ships and sea missions -------------------------------------------------

## Hamle: how many missions a city may have under way at once (Divan level and research).
func action_points(index := -1) -> int:
	var rule: Dictionary = GameData.econ("actions", {})
	var level := building_level("divan", index)
	return int(rule.get("base", 2)) + floori(level / float(rule.get("divan_levels_per_point", 4))) + int(bonus("action_points"))

## Missions this city has sent that are not home yet (enemy attacks do not count).
func actions_used(index := -1) -> int:
	var c: Dictionary = city if index < 0 else cities[index]
	return missions.filter(func(m): return m.get("from", "") == c["id"] and m["kind"] != "attack_in").size()

func actions_free(index := -1) -> int:
	if realm.resting():
		return 0
	return action_points(index) - actions_used(index)

## The realm's best İskele builds its hulls: the higher it is, the more a şayka carries.
func ship_capacity() -> int:
	var hold := float(GameData.econ("ships", {}).get("capacity", 500))
	for i in cities.size():
		hold = maxf(hold, GameData.effect("iskele", "ship_load", building_level("iskele", i)))
	return roundi(hold * (1.0 + bonus("ship_capacity_pct") / 100.0))

## And the more soldiers it takes aboard.
func ship_places() -> int:
	var men := float(GameData.battle_rule("troops_per_ship", 50))
	for i in cities.size():
		men = maxf(men, GameData.effect("iskele", "troop_load", building_level("iskele", i)))
	return roundi(men * (1.0 + bonus("ship_capacity_pct") / 100.0))

func ships_away() -> int:
	var n := 0
	for m in missions:
		n += int(m["ships"])
	return n

func ships_free() -> int:
	return ships - ships_away()

## Steep for the first ships; past `price_calm_from` of them the yards are used to it.
func ship_price() -> int:
	var rule: Dictionary = GameData.econ("ships", {})
	var steep := mini(ships, int(rule.get("price_calm_from", 10)))
	return ceili(float(rule.get("base_price", 300)) * pow(float(rule.get("price_growth", 1.35)), steep) * pow(float(rule.get("price_calm", 1.12)), ships - steep) / 10.0) * 10

## Ships are bought in a city with an İskele.
func can_buy_ship() -> bool:
	return building_level(GameData.econ("ships", {}).get("needs", "iskele")) > 0 and amount("akce") >= ship_price()

func buy_ship() -> bool:
	advance()
	if not can_buy_ship():
		return false
	resources["akce"] -= ship_price()
	ships += 1
	_dirty = true
	resources_changed.emit()
	missions_changed.emit()
	return true

func ships_for(cargo: Dictionary) -> int:
	var total := 0
	for res in cargo:
		total += int(cargo[res])
	return ceili(float(total) / ship_capacity())

## One-way sailing time between two islands, after research.
func travel_seconds(from_island: String, to_island: String) -> int:
	var rule: Dictionary = GameData.econ("travel", {})
	var t := float(rule.get("same_island_seconds", 300))
	if from_island != to_island:
		t = float(rule.get("base_seconds", 480)) + float(rule.get("per_tile_seconds", 420)) * GameData.island_distance(from_island, to_island)
	return maxi(30, roundi(t * (1.0 + bonus("travel_pct") / 100.0)))

## The way of an army from the current city: a town held on that island is a
## bridgehead, the men gather there and strike sooner.
func march_seconds(to_island: String, spot := "") -> int:
	var t := _to_camp(city["island"], to_island, spot, travel_seconds(city["island"], to_island))
	if missions.any(func(m): return m["phase"] == "station" and m["island"] == to_island):
		t = maxi(30, roundi(t * (1.0 - siege.rule("bridgehead_pct", 40) / 100.0)))
	return t

## The bandits of the own island are a short walk away, a little longer as they grow stronger.
func _to_camp(from_island: String, to_island: String, spot: String, way: int) -> int:
	if not is_camp(spot) or from_island != to_island:
		return way
	var rule := _camp_rule()
	return mini(way, int(rule.get("march_seconds", way)) + int(rule.get("march_per_level", 0)) * camp_level(to_island))

## Saves from when a fight with bandits took hours: armies on that road get today's times.
func _hurry_skirmishes() -> void:
	for m in missions:
		if not is_camp(String(m.get("spot", ""))) or m["phase"] in ["station", "sea"]:
			continue
		var way := _home_trip(m)
		if m["phase"] == "out":
			m["arrive"] = minf(float(m["arrive"]), last_tick + way)
		elif m["phase"] == "siege" and not m.get("akin", false):
			m["next_round"] = minf(float(m["next_round"]), last_tick + round_seconds(m["spot"]))
		else:
			m["back"] = minf(float(m["back"]), last_tick + way)

## Between two rounds of a siege: bandits fight a quick skirmish.
func round_seconds(spot := "") -> int:
	var usual := int(GameData.battle_rule("round_seconds", 600))
	return int(_camp_rule().get("round_seconds", usual)) if is_camp(spot) else usual

## The army of this empire that marches to a place, fights there or comes home from it, or {}.
func army_under_way(island_id := "", spot := "") -> Dictionary:
	for m in missions:
		if m["kind"] in ["raid", "occupy", "blockade", "fort"] and m["phase"] != "station" and (spot == "" or m["island"] == island_id and m["spot"] == spot):
			return m
	return {}

## Where the army waits for its captain.
func akin_word(m: Dictionary) -> String:
	if m["phase"] == "sea":
		return naval.word(m)
	if m["kind"] == "attack_in":
		return "Düşman kapıda"
	if m["kind"] == "fort":
		return "Ordun %s önünde" % GameData.island_brief(m["island"])["name"]
	return "Ordun %s önünde" % ("obanın" if is_camp(m["spot"]) else "surların")

## "Ordu yolda 0:45", "Savaşta · tur 3" or "Ordu dönüyor 1:10".
func army_word(m: Dictionary) -> String:
	if m["phase"] == "sea" or m["phase"] == "siege" and m.get("akin", false):
		return "%s %s" % [akin_word(m), format_duration(maxi(0, ceili(float(m["next_round"]) - now())))]
	if m["phase"] == "siege":
		return "Savaşta · tur %d" % m["battle"]["rounds"].size()
	var out: bool = m["phase"] == "out"
	return ("Ordu yolda " if out else "Ordu dönüyor ") + format_duration(maxi(0, ceili(float(m["arrive"] if out else m["back"]) - now())))

## Time the harbour of the current city needs to load a cargo; each İskele level
## brings more porters.
func loading_seconds(cargo: Dictionary) -> int:
	var total := 0
	for res in cargo:
		total += int(cargo[res])
	var pace := maxf(float(GameData.econ("ships", {}).get("load_per_minute", 100)), GameData.effect("iskele", "loading", building_level("iskele")))
	return ceili(total * 60.0 / maxf(pace, 1.0))

func check_transport(to_index: int, cargo: Dictionary) -> Mission:
	if to_index < 0 or to_index >= cities.size() or to_index == current:
		return Mission.BAD_TARGET
	if siege.port_shut(to_index):
		return Mission.PORT_SHUT
	if siege.gate("transport") != Mission.OK:
		return siege.gate("transport") as Mission
	var total := 0
	for res in cargo:
		if int(cargo[res]) < 0 or amount(res) < int(cargo[res]):
			return Mission.NOT_ENOUGH
		total += int(cargo[res])
	if total <= 0:
		return Mission.NO_CARGO
	if ships_for(cargo) > ships_free():
		return Mission.NO_SHIPS
	if actions_free() <= 0:
		return Mission.NO_ACTIONS
	return Mission.OK

## Loads goods from the current city and sails them to another of the player's cities.
func send_transport(to_index: int, cargo: Dictionary) -> Mission:
	advance()
	var result := check_transport(to_index, cargo)
	if result != Mission.OK:
		return result
	for res in cargo:
		resources[res] -= int(cargo[res])
	var target: Dictionary = cities[to_index]
	_launch("transport", target["island"], target["spot"], cargo, ships_for(cargo), target["id"])
	return Mission.OK

## A gift for a governor who holds a grudge: his ships come home empty, his anger shorter.
func check_gift(island_id: String, spot: String, cargo: Dictionary) -> Mission:
	var n := neighbor_at(island_id, spot)
	if n.is_empty() or is_camp(spot) or (grudge_left(n.get("owner", "")) <= 0 and not allies.is_ally(n["owner"])):
		return Mission.BAD_TARGET
	if siege.gate("gift") != Mission.OK:
		return siege.gate("gift") as Mission
	var total := 0
	for res in cargo:
		if int(cargo[res]) < 0 or amount(res) < int(cargo[res]):
			return Mission.NOT_ENOUGH
		total += int(cargo[res])
	if total <= 0:
		return Mission.NO_CARGO
	if ships_for(cargo) > ships_free():
		return Mission.NO_SHIPS
	return Mission.NO_ACTIONS if actions_free() <= 0 else Mission.OK

func send_gift(island_id: String, spot: String, cargo: Dictionary) -> Mission:
	advance()
	var result := check_gift(island_id, spot, cargo)
	if result != Mission.OK:
		return result
	for res in cargo:
		resources[res] -= int(cargo[res])
	_launch("gift", island_id, spot, cargo, ships_for(cargo), "")
	return Mission.OK

## Seconds of anger that a cargo takes away; a bigger town wants more.
func gift_worth(island_id: String, spot: String, cargo: Dictionary) -> int:
	var total := 0
	for res in cargo:
		total += int(cargo[res])
	var per_hour := float(GameData.econ("diplomacy", {}).get("gift_per_level_hour", 40)) * maxi(1, int(neighbor_at(island_id, spot).get("level", 1)))
	return roundi(total / per_hour * 3600.0)

func _hand_over_gift(m: Dictionary) -> void:
	var n := neighbor_at(m["island"], m["spot"])
	var owner: String = n.get("owner", "")
	if allies.is_ally(owner):
		allies.thank(m, owner)
		return
	if grudges.has(owner):
		grudges[owner] = float(grudges[owner]) - gift_worth(m["island"], m["spot"], m["cargo"])
	m["cargo"] = {}
	var calm := grudge_left(owner) <= 0
	_letter(owner, "Hediyeleriniz ulaştı", "%s halkı gönderdiklerinizi konuşuyor. Eski hesapları kapattık; kapımız size açık." % n.get("city", "") if calm
		else "Gönderdikleriniz gönlümüzü biraz aldı. Yine de olanları unutmak için zaman gerek.")

## Most cities the empire may hold now: the capital plus the sancaks its Payitaht Sarayı can rule.
func max_cities() -> int:
	return 1 + settle.held_by(building_level("palace", 0))

func colony_cost() -> Dictionary:
	return settle.cost()

func check_colony(island_id: String, spot: String, cargo := {}) -> Mission:
	return settle.check(island_id, spot, cargo) as Mission

## A fresh city id, reserved so the server and the save agree on it.
func reserve_city_id() -> String:
	var id := "city_%d" % _next_id
	_next_id += 1
	return id

## Sends settlers and what they take along to found a new city on an empty spot.
func found_colony(island_id: String, spot: String, city_id := "", cargo := {}, city_name := "") -> Mission:
	return settle.sail(island_id, spot, cargo, city_name, city_id) as Mission

func _launch(kind: String, island_id: String, spot: String, cargo: Dictionary, ship_count: int, to_city: String, at := -1.0) -> void:
	var t := now() if at < 0.0 else at
	var one_way := march_seconds(island_id, spot) if kind in ["raid", "occupy", "blockade"] else travel_seconds(city["island"], island_id)
	var load := loading_seconds(cargo)
	missions.append({
		"id": "m_%d" % _next_id, "kind": kind, "from": city["id"], "to": to_city, "island": island_id, "spot": spot,
		"cargo": cargo.duplicate(), "ships": ship_count, "depart": t, "load": load, "arrive": t + load + one_way, "back": t + load + 2 * one_way,
		"phase": "out",
	})
	forts.sail(missions[-1], city["island"], t)
	_next_id += 1
	_dirty = true
	# A standing route sails from a city that may not be on screen; it tells the screens itself.
	if at < 0.0:
		resources_changed.emit()
		missions_changed.emit()

func _process_missions(t: float) -> void:
	var changed := false
	for m in missions.duplicate():
		if m["phase"] == "out" and float(m["arrive"]) <= t:
			_arrive(m)
			if m["phase"] == "out":
				m["phase"] = "back"
			changed = true
			if m["kind"] == "spy":
				# The spy stays in the town (or was caught); nobody sails home.
				missions.erase(m)
				continue
		if m["phase"] == "sea" and float(m["next_round"]) <= t:
			naval.settle(m, float(m["next_round"]))
			changed = true
		if m["phase"] == "gate" and float(m["next_round"]) <= t:
			_resolve_defense(m, float(m["next_round"]))
			m["phase"] = "back"
			m["back"] = m["next_round"]
			changed = true
		while m["phase"] == "siege" and float(m["next_round"]) <= t:
			_siege_round(m, float(m["next_round"]))
			changed = true
		if m["phase"] == "back" and float(m["back"]) <= t:
			_return_home(m)
			missions.erase(m)
			changed = true
	if changed:
		_dirty = true
		missions_changed.emit()

func _arrive(m: Dictionary) -> void:
	if m["kind"] in ["transport", "deploy"] and siege.port_shut(city_index(m["to"])) and city_index(m["to"]) >= 0 and Battle.count(m.get("fleet", {})) == 0:
		siege.turn_back(m, city_index(m["to"]))
		mission_arrived.emit(m)
		return
	if m["kind"] == "transport":
		var i := city_index(m["to"])
		if i >= 0:
			for res in m["cargo"]:
				cities[i]["resources"][res] = float(cities[i]["resources"].get(res, 0.0)) + float(m["cargo"][res])
	elif m["kind"] == "colonize":
		settle.land(m)
	elif m["kind"] in ["raid", "occupy", "blockade"] and allies.is_ally(neighbor_at(m["island"], m["spot"]).get("owner", "")):
		add_news("serasker", "%s artık müttefikin: ordu savaşmadan geri dönüyor." % neighbor_at(m["island"], m["spot"])["owner"], float(m["arrive"]))
	elif m["kind"] == "support":
		allies.arrive(m)
	elif m["kind"] == "fort":
		forts.arrive(m)
	elif m["kind"] == "swap":
		for res in m["cargo"].duplicate():
			m["cargo"] = {m["want"]: int(m.get("want_n", m["cargo"][res]))}
	elif m["kind"] in ["raid", "occupy"]:
		_resolve_raid(m)
	elif m["kind"] == "blockade":
		_resolve_blockade(m)
	elif m["kind"] == "gift":
		_hand_over_gift(m)
	elif m["kind"] == "spy":
		_resolve_spy(m)
	elif m["kind"] == "attack_in":
		if not naval.meet(m) and not _wait_at_gate(m):
			_resolve_defense(m, float(m["arrive"]))
	elif m["kind"] == "deploy":
		var i := city_index(m["to"])
		if i < 0:
			i = city_index(m["from"])
		if i >= 0:
			for key in ["units", "fleet"]:
				for unit_id in m.get(key, {}):
					cities[i]["units"][unit_id] = int(cities[i]["units"].get(unit_id, 0)) + int(m[key][unit_id])
		m["units"] = {}
		m["fleet"] = {}
		army_changed.emit()
	match m["kind"]:
		"transport":
			add_news("kethuda", "Yük %s şehrine teslim edildi." % _city_name(m["to"]), float(m["arrive"]), city_index(m["to"]))
		"deploy":
			add_news("serasker", "Birlikler %s şehrine konuşlandı." % _city_name(m["to"]), float(m["arrive"]), city_index(m["to"]))
	forts.landed(m, float(m["arrive"]))
	mission_arrived.emit(m)
	resources_changed.emit()

# --- Army: Kışla, Tersane, upkeep --------------------------------------------

## Units at home in the current city (or city `index`).
func units_home(index := -1) -> Dictionary:
	var c: Dictionary = city if index < 0 else cities[index]
	return c.get("units", {})

func unit_count(unit_id: String) -> int:
	return int(units_home().get(unit_id, 0))

func training(index := -1) -> Array:
	var c: Dictionary = city if index < 0 else cities[index]
	return c.get("training", [])

func training_in(building_id: String) -> Dictionary:
	var line := training_line(building_id)
	return line[0] if not line.is_empty() else {}

## The batch at drill and those that wait behind it, in their order.
func training_line(building_id: String) -> Array:
	return training().filter(func(b): return b["building"] == building_id)

## Batches a building takes at once: one, and with the Berat more that wait in line.
func training_slots() -> int:
	return 1 + (TRAIN_LINE if berat_active() else 0)

## Akçe per hour the current city pays for its soldiers and ships, wherever they are.
func upkeep() -> float:
	var total := 0.0
	var home := units_home()
	for unit_id in home:
		total += int(home[unit_id]) * float(GameData.unit(unit_id).get("upkeep", 0))
	for m in missions:
		if m.get("from", "") == city.get("id", ""):
			# Bread is dear in an occupied town.
			var dear := siege.rule("upkeep", 2) if m["kind"] == "occupy" and m["phase"] == "station" else 1.0
			for key in ["units", "fleet"]:
				var army: Dictionary = m.get(key, {})
				for unit_id in army:
					total += int(army[unit_id]) * float(GameData.unit(unit_id).get("upkeep", 0)) * dear
	return total * maxf(0.0, 1.0 + bonus("upkeep_pct") / 100.0) + (pashas.pay() if is_capital() else 0.0)

## Whether the current city can train this unit at all (building, level, research).
func unit_available(unit_id: String) -> Army:
	var u := GameData.unit(unit_id)
	if u.is_empty():
		return Army.UNKNOWN
	var level := building_level(u["building"])
	if level < 1:
		return Army.NO_BUILDING
	if level < int(u.get("min_level", 1)):
		return Army.LEVEL_LOW
	if u.has("research") and not has_research(u["research"]):
		return Army.NEEDS_RESEARCH
	return Army.OK

func unit_cost(unit_id: String, n: int) -> Dictionary:
	var cost := {}
	var base: Dictionary = GameData.unit(unit_id).get("cost", {})
	for res in base:
		cost[res] = int(base[res]) * n
	# The Fişekhane saves güherçile on soldiers and ships too.
	if cost.has("guherchile"):
		cost["guherchile"] -= floori(cost["guherchile"] * cost_discount("guherchile") / 100.0)
	var cut := clampf(-bonus("unit_cost_pct"), 0.0, 50.0)
	if cut > 0.0:
		for res in cost:
			cost[res] = int(cost[res]) - floori(int(cost[res]) * cut / 100.0)
	for res in cost:
		cost[res] = int(cost[res]) * siege.drill_factor()
	return cost

## Seconds for a batch; each building level above 1 trains 3 % faster.
func train_seconds(unit_id: String, n: int) -> int:
	var u := GameData.unit(unit_id)
	var speed := maxf(0.4, 1.0 - 0.03 * (building_level(u.get("building", "")) - 1))
	return maxi(1, roundi(float(u.get("seconds", 60)) * n * speed * maxf(0.3, 1.0 + bonus("train_time_pct") / 100.0)))

## Most units of this kind the city can pay for and man right now.
func max_trainable(unit_id: String) -> int:
	var u := GameData.unit(unit_id)
	if u.is_empty():
		return 0
	var most := citizens() / maxi(1, int(u.get("people", 1)))
	# Priced by the hundred, so that a discount counts and rounding does not.
	var hundred := unit_cost(unit_id, 100)
	for res in hundred:
		if int(hundred[res]) > 0:
			most = mini(most, floori(amount(res) * 100.0 / int(hundred[res])))
	while most > 0 and not can_afford(unit_cost(unit_id, most)):
		most -= 1
	if u.get("kind", "") == "spy":
		most = mini(most, spy_cap() - spies_total())
	return clampi(most, 0, 999)

func check_train(unit_id: String, n: int) -> Army:
	var available := unit_available(unit_id)
	if available != Army.OK:
		return available
	if n < 1:
		return Army.BAD_COUNT
	if training_line(GameData.unit(unit_id)["building"]).size() >= training_slots():
		return Army.BUSY
	if GameData.unit(unit_id).get("kind", "") == "spy" and spies_total() + n > spy_cap():
		return Army.FULL
	if citizens() < n * int(GameData.unit(unit_id).get("people", 1)):
		return Army.NO_PEOPLE
	if not can_afford(unit_cost(unit_id, n)):
		return Army.NOT_ENOUGH
	return Army.OK

## Pays and takes citizens now; the whole batch joins the garrison when it finishes.
func train(unit_id: String, n: int) -> Army:
	advance()
	var result := check_train(unit_id, n)
	if result != Army.OK:
		return result
	var cost := unit_cost(unit_id, n)
	for res in cost:
		resources[res] -= float(cost[res])
	var people := n * int(GameData.unit(unit_id).get("people", 1))
	_add_graft(graft_of_draft(people))
	population -= float(people)
	var t := now()
	for waiting in training_line(GameData.unit(unit_id)["building"]):
		t = maxf(t, float(waiting["finish"]))
	training().append({
		"building": GameData.unit(unit_id)["building"], "unit": unit_id, "count": n,
		"start": t, "finish": t + train_seconds(unit_id, n), "cost": cost, "people": people,
	})
	_dirty = true
	resources_changed.emit()
	army_changed.emit()
	training_started.emit(unit_id)
	return Army.OK

## Stops a batch (the one at drill, or one that waits) and gives back its goods and
## people; those behind it move up.
func cancel_training(building_id: String, index := 0) -> bool:
	advance()
	var line := training_line(building_id)
	if index < 0 or index >= line.size():
		return false
	var batch: Dictionary = line[index]
	var spared := float(batch["finish"]) - maxf(now(), float(batch["start"]))
	for later in line.slice(index + 1):
		later["start"] = float(later["start"]) - spared
		later["finish"] = float(later["finish"]) - spared
	training().erase(batch)
	for res in batch.get("cost", {}):
		resources[res] = float(resources.get(res, 0.0)) + float(batch["cost"][res])
	population += float(batch.get("people", 0))
	_dirty = true
	resources_changed.emit()
	army_changed.emit()
	return true

## Moves the current city's finished batches into its garrison; returns how many men and ships.
func _finish_training(t: float) -> int:
	var came := 0
	var done := training().filter(func(b): return float(b["finish"]) <= t)
	for batch in done:
		training().erase(batch)
		var home := units_home()
		home[batch["unit"]] = int(home.get(batch["unit"], 0)) + int(batch["count"])
		came += int(batch["count"])
	if not done.is_empty():
		_dirty = true
	return came

# --- Raids on neighbour towns ------------------------------------------------

func neighbor_at(island_id: String, spot: String) -> Dictionary:
	if spot == CAMP_SPOT:
		if GameData.island_data(island_id).is_empty():
			return {}
		return {"spot": CAMP_SPOT, "city": _camp_rule().get("name", "Eşkıya Yatağı"), "owner": "", "level": camp_level(island_id), "camp": true}
	if spot == Hisar.SPOT:
		return forts.as_town(island_id) if GameData.island_kind(island_id) != "" else {}
	for n in GameData.island_data(island_id).get("neighbors", []):
		if n["spot"] == spot:
			return n
	return {}

const CAMP_SPOT := "eskiya"

func _camp_rule() -> Dictionary:
	return GameData.army.get("ai", {}).get("camp", {})

## The bandits' level on an island: farther islands start stronger, every win adds one.
func camp_level(island_id: String) -> int:
	if camps.has(island_id):
		return int(camps[island_id])
	var rule := _camp_rule()
	var far := GameData.island_distance(GameData.home_island(), island_id)
	return clampi(int(rule.get("start_level", 1)) + floori(far * float(rule.get("levels_per_tile", 0.5))), 1, int(rule.get("max_level", 30)))

func is_camp(spot: String) -> bool:
	return spot == CAMP_SPOT

## A neighbour town (or bandit camp) at full strength, from its level.
func _ai_base(island_id: String, level: int, camp := false) -> Dictionary:
	var rule: Dictionary = _camp_rule() if camp else GameData.army.get("ai", {})
	var garrison := {}
	for unit_id in rule.get("garrison_per_level", {}):
		garrison[unit_id] = int(rule["garrison_per_level"][unit_id]) * level
	for unit_id in rule.get("garrison_from_level", {}):
		var r: Array = rule["garrison_from_level"][unit_id]
		if level >= int(r[0]):
			garrison[unit_id] = int(r[1]) * (level - int(r[0]) + 1)
	var fleet := {}
	for unit_id in rule.get("fleet_from_level", {}):
		var r: Array = rule["fleet_from_level"][unit_id]
		if level >= int(r[0]):
			fleet[unit_id] = int(r[1]) * (level - int(r[0]) + 1)
	var stock := {}
	var per: Dictionary = rule.get("stock_per_level", {})
	for res in ["akce", "kereste", "mermer"]:
		stock[res] = int(per.get(res, 0)) * level
	var special: String = GameData.island_data(island_id).get("resource", "")
	if special != "":
		stock[special] = int(stock.get(special, 0)) + int(per.get("special", 0)) * level
	# Great towns are more than a sum of levels: both the guard and the prize swell.
	var late: Dictionary = rule.get("late", {})
	var over := level - int(late.get("from_level", 99))
	if over > 0:
		for part in [garrison, fleet, stock]:
			var swell := 1.0 + over * float(late["loot_pct_per_level" if part == stock else "pct_per_level"]) / 100.0
			for id in part:
				# Their stores grow with the times as the player's do; their gold does not.
				var hoard := pow(float(late.get("hoard", 1.0)), over) if part == stock and id != "akce" else 1.0
				part[id] = roundi(int(part[id]) * swell * hoard)
	return {"units": garrison, "fleet": fleet, "stock": stock}

## A neighbour town as it stands at time `at`: after a raid it rebuilds over "recover_hours".
func ai_city(island_id: String, spot: String, at := -1.0) -> Dictionary:
	var n := neighbor_at(island_id, spot)
	if n.is_empty():
		return {}
	var level := int(n.get("level", 1))
	var camp: bool = n.get("camp", false)
	var rule: Dictionary = _camp_rule() if camp else GameData.army.get("ai", {})
	var base := _ai_base(island_id, level, camp)
	var state: Dictionary = base.duplicate(true)
	state["level"] = level
	state["camp"] = camp
	state["wall"] = floori(level * float(rule.get("wall_per_level", 0.5)))
	state["protected"] = 0 if camp else int(rule.get("protected_per_level", 40)) * level
	var saved: Dictionary = ai_cities.get("%s:%s" % [island_id, spot], {})
	if saved.is_empty():
		return state
	var t := now() if at < 0.0 else at
	var hours := float(rule.get("recover_hours", 8))
	var frac := clampf((t - float(saved.get("at", t))) / (hours * 3600.0), 0.0, 1.0)
	# An occupied town cannot rebuild at all; a blockaded port rebuilds slowly and has no fleet.
	var taken := not stationed_at(island_id, spot, "occupy").is_empty()
	var shut := not stationed_at(island_id, spot, "blockade").is_empty()
	for key in ["units", "fleet", "stock"]:
		var f := frac
		if taken:
			f = 0.0
		elif shut:
			f = 0.0 if key == "fleet" else frac * float(GameData.army.get("ai", {}).get("station", {}).get("blockade_recover_factor", 0.5))
		for id in base[key]:
			var full := int(base[key][id])
			var now_value := int(saved.get(key, {}).get(id, 0))
			state[key][id] = mini(full, now_value + floori(full * f))
	return state

## What the Serasker expects of an attack on the men he knows of: {"won", "lost_pct"}, or {} when
## nobody has counted the garrison (a camp is watched from the road, a town needs a hafiye).
func forecast(island_id: String, spot: String, army: Dictionary, pasha := "") -> Dictionary:
	var town := ai_city(island_id, spot)
	if town.is_empty() or not Battle.can_fight(army):
		return {}
	var known := town if town["camp"] else intel(island_id, spot)
	if not known.has("units"):
		return {}
	var fight := Battle.fight(army, known["units"], int(known.get("wall", town["wall"])), battle_bonus(pashas.of(pasha)), {}, int(town["level"]))
	return {"won": fight["won"], "lost_pct": roundi(100.0 * Battle.count(fight["attacker"]["lost"]) / Battle.count(army))}

func army_places(army: Dictionary) -> int:
	var size := 0
	for unit_id in army:
		size += int(army[unit_id]) * int(GameData.unit(unit_id).get("size", 1))
	return size

## Land soldiers' ship places ("size") divided by places per şayka.
func ships_for_troops(army: Dictionary) -> int:
	return ceili(float(army_places(army)) / ship_places())

## The şaykas that sail with a raid: those the men need and empty ones for the plunder.
## extra < 0: one for every few men (`loot_places_per_ship`), as far as there are any.
func ships_for_raid(army: Dictionary, extra := -1) -> int:
	var need := ships_for_troops(army)
	if extra < 0:
		extra = ceili(float(army_places(army)) / float(GameData.battle_rule("loot_places_per_ship", 25))) - need
	return need + clampi(extra, 0, maxi(0, ships_free() - need))

## kind: "raid" (plunder and sail home) or "occupy" (plunder, then hold the town).
func check_raid(island_id: String, spot: String, army: Dictionary, fleet := {}, kind := "raid") -> Mission:
	if neighbor_at(island_id, spot).is_empty() or spot == Hisar.SPOT or not kind in ["raid", "occupy"] or allies.is_ally(neighbor_at(island_id, spot)["owner"]):
		return Mission.BAD_TARGET
	if kind == "occupy" and is_camp(spot):
		return Mission.BAD_TARGET
	# Nobody plunders a town that already pays him haraç.
	if not stationed_at(island_id, spot, "occupy").is_empty():
		return Mission.BAD_TARGET
	if siege.gate(kind) != Mission.OK:
		return siege.gate(kind) as Mission
	var land := 0
	for unit_id in army:
		var n := int(army[unit_id])
		if n < 0 or n > unit_count(unit_id) or GameData.unit(unit_id).get("kind", "") != "land":
			return Mission.NOT_ENOUGH
		land += n
	for unit_id in fleet:
		var n := int(fleet[unit_id])
		if n < 0 or n > unit_count(unit_id) or GameData.unit(unit_id).get("kind", "") != "sea":
			return Mission.NOT_ENOUGH
	if land <= 0 or not Battle.can_fight(army):
		return Mission.NO_TROOPS
	if ships_for_troops(army) > ships_free():
		return Mission.NO_SHIPS
	if actions_free() <= 0:
		return Mission.NO_ACTIONS
	return Mission.OK

## A port blockade: warships only. They beat the town's galleys and stay at anchor.
func check_blockade(island_id: String, spot: String, fleet: Dictionary) -> Mission:
	if neighbor_at(island_id, spot).is_empty() or is_camp(spot) or not stationed_at(island_id, spot, "blockade").is_empty() or allies.is_ally(neighbor_at(island_id, spot)["owner"]):
		return Mission.BAD_TARGET
	if siege.gate("blockade") != Mission.OK:
		return siege.gate("blockade") as Mission
	var total := 0
	for unit_id in fleet:
		var n := int(fleet[unit_id])
		if n < 0 or n > unit_count(unit_id) or GameData.unit(unit_id).get("kind", "") != "sea":
			return Mission.NOT_ENOUGH
		total += n
	if total <= 0:
		return Mission.NO_TROOPS
	return Mission.NO_ACTIONS if actions_free() <= 0 else Mission.OK

func send_blockade(island_id: String, spot: String, fleet: Dictionary, lead := false, pasha := "") -> Mission:
	advance()
	var result := check_blockade(island_id, spot, fleet)
	if result != Mission.OK:
		return result
	var escort := _take_home(fleet)
	_launch("blockade", island_id, spot, {}, 0, "")
	missions[-1]["units"] = {}
	missions[-1]["fleet"] = escort
	pashas.lead(pasha, missions[-1])
	if lead:
		missions[-1]["akin"] = true
	_drop_shield()
	army_changed.emit()
	return Mission.OK

## Our garrison ("occupy") or fleet ("blockade") holding this town, or {}. The army on land is
## named first when both are there and no kind is asked for.
func stationed_at(island_id: String, spot: String, kind := "") -> Dictionary:
	var found := {}
	for m in missions:
		if m["phase"] == "station" and m["island"] == island_id and m["spot"] == spot and (m["kind"] == kind or kind == "" and m["kind"] != "support"):
			if m["kind"] == "occupy" or kind != "":
				return m
			found = m
	return found

## Akçe the occupiers or the blockading ships have gathered so far (all goods: vali.gathered).
func tribute_of(m: Dictionary, t := -1.0) -> int:
	return int(vali.gathered(m, now() if t < 0.0 else t).get("akce", 0))

## Brings a blockading fleet or an occupying army home. The haraç sails with it.
func recall_station(mission_id: String) -> bool:
	advance()
	for m in missions:
		if m["id"] == mission_id and m["phase"] == "station":
			_leave_station(m, now())
			_dirty = true
			missions_changed.emit()
			return true
	return false

func _leave_station(m: Dictionary, t: float) -> void:
	if m["kind"] == "support":
		allies.go_home(m, t)
		return
	var gathered: Dictionary = vali.gathered(m, t)
	for res in gathered:
		m["cargo"][res] = int(m["cargo"].get(res, 0)) + int(gathered[res])
	for key in ["paid", "paid_at", "vali"]:
		m.erase(key)
	# The town starts to rebuild from what was left.
	var town := ai_city(m["island"], m["spot"], t)
	m["phase"] = "back"
	ai_cities["%s:%s" % [m["island"], m["spot"]]] = {"units": town["units"], "fleet": town["fleet"], "stock": town["stock"], "at": t}
	m["back"] = t + _home_trip(m)
	# The governor answers in kind once his gates are open again.
	_schedule_revenge(neighbor_at(m["island"], m["spot"]), m["island"], m["spot"], m["from"], t, m["kind"])

## Pulls the army back from a siege. The battle ends as a loss; nobody else dies.
func retreat_battle(mission_id: String) -> bool:
	advance()
	for m in missions:
		if m["id"] == mission_id and m["phase"] == "siege" and m["kind"] == "fort":
			for key in ["battle", "akin", "akin_begun"]:
				m.erase(key)
			m["phase"] = "back"
			m["back"] = now() + _home_trip(m)
			_dirty = true
			missions_changed.emit()
			return true
		if m["id"] == mission_id and m["phase"] == "siege":
			Battle.retreat(m["battle"])
			_finish_raid(m, now())
			_dirty = true
			missions_changed.emit()
			return true
	return false

func _home_trip(m: Dictionary) -> int:
	var i := city_index(m["from"])
	var from: String = cities[i]["island"] if i >= 0 else m["island"]
	var t := _to_camp(from, m["island"], m["spot"], travel_seconds(from, m["island"]))
	return int(pashas.way(t, m["pasha"])) if m.has("pasha") else t

## Takes units out of the current city's garrison; returns what was taken.
func _take_home(army: Dictionary) -> Dictionary:
	var home := units_home()
	var taken := {}
	for unit_id in army:
		var n := int(army[unit_id])
		if n <= 0:
			continue
		taken[unit_id] = n
		home[unit_id] = int(home[unit_id]) - n
		if int(home[unit_id]) <= 0:
			home.erase(unit_id)
	return taken

## Moving soldiers and warships to another city of the empire: they join its garrison.
func check_deploy(to_index: int, army: Dictionary, fleet := {}) -> Mission:
	if to_index < 0 or to_index >= cities.size() or to_index == current:
		return Mission.BAD_TARGET
	if siege.gate("deploy") != Mission.OK:
		return siege.gate("deploy") as Mission
	# Warships may force their way to a shut port; transports alone may not.
	if siege.port_shut(to_index) and Battle.count(fleet) == 0:
		return Mission.PORT_SHUT
	var total := 0
	for group in [[army, "land"], [fleet, "sea"]]:
		for unit_id in group[0]:
			var n := int(group[0][unit_id])
			if n < 0 or n > unit_count(unit_id) or GameData.unit(unit_id).get("kind", "") != group[1]:
				return Mission.NOT_ENOUGH
			total += n
	if total <= 0:
		return Mission.NO_TROOPS
	if ships_for_troops(army) > ships_free():
		return Mission.NO_SHIPS
	if actions_free() <= 0:
		return Mission.NO_ACTIONS
	return Mission.OK

func send_deploy(to_index: int, army: Dictionary, fleet := {}) -> Mission:
	advance()
	var result := check_deploy(to_index, army, fleet)
	if result != Mission.OK:
		return result
	var home := units_home()
	var moved := {"units": {}, "fleet": {}}
	for pair in [[army, "units"], [fleet, "fleet"]]:
		for unit_id in pair[0]:
			var n := int(pair[0][unit_id])
			if n <= 0:
				continue
			moved[pair[1]][unit_id] = n
			home[unit_id] = int(home[unit_id]) - n
			if int(home[unit_id]) <= 0:
				home.erase(unit_id)
	var target: Dictionary = cities[to_index]
	_launch("deploy", target["island"], target["spot"], {}, ships_for_troops(moved["units"]), target["id"])
	missions[-1]["units"] = moved["units"]
	missions[-1]["fleet"] = moved["fleet"]
	army_changed.emit()
	return Mission.OK

## Sends soldiers on şaykas, with warships as escort, to plunder (or occupy) a neighbour town.
## lead: the player means to lead the fight himself (an akın); an occupation stays the Serasker's.
func send_raid(island_id: String, spot: String, army: Dictionary, fleet := {}, kind := "raid", lead := false, pasha := "", extra := -1) -> Mission:
	advance()
	var result := check_raid(island_id, spot, army, fleet, kind)
	if result != Mission.OK:
		return result
	var sent := _take_home(army)
	var escort := _take_home(fleet)
	_launch(kind, island_id, spot, {}, ships_for_raid(sent, extra), "")
	missions[-1]["units"] = sent
	missions[-1]["fleet"] = escort
	pashas.lead(pasha, missions[-1])
	if lead and kind == "raid":
		missions[-1]["akin"] = true
	if not neighbor_at(island_id, spot).get("camp", false):
		_drop_shield()   # bandits have no friends at court
	army_changed.emit()
	return Mission.OK

## Landing: a sea battle against the town's fleet (unless our ships blockade it),
## then the siege starts. The first round is fought at once, the rest one every
## "round_seconds", so the player can watch it and pull back.
func _resolve_raid(m: Dictionary) -> void:
	var t := float(m["arrive"])
	var target := ai_city(m["island"], m["spot"], t)
	if not stationed_at(m["island"], m["spot"], "occupy").is_empty():
		_reinforce(m, t)   # two armies were sent: the second strengthens the first
		return
	m["sea"] = {}
	m["landed"] = true
	# An attack ends any treaty with the governor at once.
	_add_grudge(neighbor_at(m["island"], m["spot"]).get("owner", ""), t)
	var held := stationed_at(m["island"], m["spot"])
	if Battle.count(target["fleet"]) > 0 and held.is_empty():
		if m.get("akin", false) and Battle.can_fight(m.get("fleet", {})) and Battle.can_fight(target["fleet"]):
			naval.wait(m, t, target["fleet"])
			return
		_sea_fought(m, t, Battle.fight(m.get("fleet", {}), target["fleet"], 0, battle_bonus(pashas.leader(m))))
		return
	_land_raid(m, t, target)

## After the sea battle: the town's galleys keep the transports off the beach unless they were beaten.
func _sea_fought(m: Dictionary, t: float, sea: Dictionary) -> void:
	var target := ai_city(m["island"], m["spot"], t)
	m["sea"] = sea
	m["fleet"] = sea["attacker"]["end"]
	target["fleet"] = sea["defender"]["end"]
	m["landed"] = sea["won"]
	ai_cities["%s:%s" % [m["island"], m["spot"]]] = {"units": target["units"], "fleet": target["fleet"], "stock": target["stock"], "at": t}
	if m["landed"]:
		_land_raid(m, t, target)
		return
	m.erase("akin")
	_finish_raid(m, t)

func _land_raid(m: Dictionary, t: float, target: Dictionary) -> void:
	m["battle"] = Battle.start(m["units"], forts.warned(m, target["units"]), int(target["wall"]), int(target["level"]), battle_bonus(pashas.leader(m)))
	m["phase"] = "siege"
	m["next_round"] = t
	if m.get("akin", false):
		# The army waits outside for its captain; if he does not come the Serasker leads it.
		m["next_round"] = t + Akin.rule("wait_seconds")
		add_news("serasker", "Ordun %s önünde. Akını sen yönet: %s bekler, sonra Serasker savaşı başlatır." % ["Eşkıya Yatağı'nın" if is_camp(m["spot"]) else neighbor_at(m["island"], m["spot"]).get("city", "") + " surlarının", format_duration(int(Akin.rule("wait_seconds")))], t, city_index(m["from"]))
		return
	_siege_round(m, t)

# --- Akın: the raid the player leads (core/akin.gd, ui/akin_page.gd) ----------------------------

## The army that stands before a camp or a town and waits for the player, or {}.
## An enemy before the player's own walls comes first.
func akin_waiting() -> Dictionary:
	for m in missions:
		if m["phase"] == "gate" and not m.get("akin_begun", false):
			return m
	for m in missions:
		if (m["phase"] == "siege" and m.get("akin", false) or m["phase"] == "sea") and not m.get("akin_begun", false) and (m["kind"] != "fort" or forts.ready(m)):
			return m
	return {}

func akin_waits(mission_id: String) -> bool:
	return not _akin_mission(mission_id).is_empty()

## How long the army, or the enemy at the gate, still waits for the player.
func akin_left(mission_id: String) -> float:
	var m := _akin_mission(mission_id)
	return 0.0 if m.is_empty() else maxf(0.0, float(m["next_round"]) - now())

func _akin_mission(mission_id: String) -> Dictionary:
	for m in missions:
		if m["id"] == mission_id and (m["phase"] in ["gate", "sea"] or m["phase"] == "siege" and m.get("akin", false) and (m["kind"] != "fort" or m.get("akin_begun", false) or forts.ready(m))):
			return m
	return {}

## The sky a battle is fought under: the hour of the phone's clock and the rain over the town.
static func battle_sky(key: String) -> Dictionary:
	var hour := DayLight.hour()
	var out := {"night": DayLight.dusk(hour) > 0.5, "air": ""}
	if DayLight.wet():
		out["air"] = "yagmur"
	elif hour >= 4.5 and hour < 9.0 and absi(hash(key)) % 3 == 0:
		out["air"] = "sis"
	return out

## The battle ready to be played, nobody set down yet; null when it is too late.
func open_akin(mission_id: String) -> RefCounted:
	advance()
	var m := _akin_mission(mission_id)
	if m.is_empty() or m.get("akin_begun", false):
		return null
	if m["phase"] == "sea":
		return naval.open(m)
	if m["phase"] == "gate":
		return _open_defense(m)
	if m["kind"] == "fort":
		return forts.open(m)
	var a := Akin.new()
	a.setup(m["units"], m["battle"]["def"], int(neighbor_at(m["island"], m["spot"]).get("level", 1)), battle_bonus(pashas.leader(m)), hash(m["id"]) % 100000,
		{} if is_camp(m["spot"]) else load("res://scripts/town_view.gd").for_akin(m["island"], m["spot"]), battle_sky(m["id"]))
	return a

# --- The player's own town under attack ---------------------------------------------------------

## The enemy camps before the walls for a while, so that the player can lead the defence.
func _wait_at_gate(m: Dictionary) -> bool:
	var i := city_index(m["to"])
	if i < 0 or m.get("goal", "loot") == "blockade" or siege.occupied(i) or allies.is_ally(m.get("owner", "")):
		return false
	m["phase"] = "gate"
	m["next_round"] = float(m["arrive"]) + Akin.rule("gate_seconds")
	add_news("serasker", "%s askerleri %s surlarının önünde! Savunmayı sen yönet; %s sonra hücum başlar, gelmezsen garnizona ben komuta ederim." % [
		m.get("owner", ""), cities[i]["name"], format_duration(int(Akin.rule("gate_seconds")))], float(m["arrive"]), i)
	return true

func _garrison_of(i: int) -> Dictionary:
	var out := {}
	for unit_id in cities[i]["units"]:
		if GameData.unit(unit_id).get("kind", "") == "land" and int(cities[i]["units"][unit_id]) > 0:
			out[unit_id] = int(cities[i]["units"][unit_id])
	return out

func _open_defense(m: Dictionary) -> Akin:
	var i := city_index(m["to"])
	if i < 0:
		return null
	m["stood"] = _garrison_of(i)
	m["stood_at"] = now()
	return _defense(m["units"], allies.joined(i, m["stood"], m["stood_at"]), i, m.get("owner", ""), hash(m["id"]) % 100000)

func _defense(foe: Dictionary, garrison: Dictionary, i: int, owner: String, seed_: int) -> Akin:
	var a := Akin.new()
	a.setup(foe, garrison, maxi(1, building_level("divan", i)), battle_bonus(pashas.seated(i), true), seed_,
		load("res://scripts/town_view.gd").for_home(i, owner), battle_sky(str(seed_)).merged({"defend": true}))
	return a

## Only an exercise: the garrison against an enemy so many times as strong; nobody is lost.
## A town without soldiers borrows some for it.
func drill_defense(times: float, index := -1) -> Akin:
	var i := current if index < 0 else index
	var level := maxi(2, building_level("divan", i))
	var foe: Dictionary = _ai_base(cities[i]["island"], level)["units"]
	var garrison := _garrison_of(i)
	if Battle.count(garrison) < 6:
		garrison = foe.duplicate()
	var ratio := times * _force(garrison) / maxf(1.0, _force(foe))
	for unit_id in foe:
		foe[unit_id] = maxi(1, roundi(int(foe[unit_id]) * ratio))
	return _defense(foe, garrison, i, "", randi() % 100000)

## The first raid of all, with men lent by the Serasker against a mock camp: nothing of the player's
## is at stake and the Sultan's protection goes on.
const PRACTICE_ARMY := {"azap": 16, "yeniceri": 6, "kemankes": 8}
const PRACTICE_CAMP := 2
const PRACTICE_GIFT := {"kereste": 200, "akce": 200}
const PRACTICE_AFTER := "q_kese"   # the invitation comes after this advice

func practice_raid() -> Akin:
	var a := Akin.new()
	a.setup(PRACTICE_ARMY.duplicate(), _ai_base(cities[0]["island"], PRACTICE_CAMP, true)["units"], PRACTICE_CAMP, {}, randi() % 100000)
	return a

## Whether the Serasker still has to ask: once only, and never him who has fought already.
func practice_due() -> bool:
	if tutor_step() >= 0 or stats.has("practice_asked") or int(stats.get("raids_won", 0)) > 0 or int(stats.get("practice", 0)) > 0:
		return false
	for i in mini(quest_step, GameData.quests.size()):
		if GameData.quests[i]["id"] == PRACTICE_AFTER:
			return true
	return false

func practice_asked() -> void:
	stats["practice_asked"] = 1
	_dirty = true

## The first practice won has its reward; the others are for the skill alone. Returns what was given.
func finish_practice(a: Akin) -> Dictionary:
	if a.hilals() <= 0:
		return {}
	stats["practice"] = int(stats.get("practice", 0)) + 1
	_dirty = true
	if int(stats["practice"]) > 1:
		return {}
	for res in PRACTICE_GIFT:
		resources[res] = float(resources.get(res, 0.0)) + float(PRACTICE_GIFT[res])
	resources_changed.emit()
	return PRACTICE_GIFT.duplicate()

static func _force(army: Dictionary) -> float:
	var hit := 0.0
	var stand := 0.0
	for id in army:
		hit += int(army[id]) * Battle.attack_of(id, {})
		stand += int(army[id]) * float(Battle._gd().unit(id)["hp"])
	return sqrt(hit * stand)

## The first man is down: from here there is no second try. If the player walks away in the
## middle of it, the Serasker fights the battle when the time is up.
func begin_akin(mission_id: String) -> void:
	var m := _akin_mission(mission_id)
	if m.is_empty():
		return
	m["akin_begun"] = true
	m["next_round"] = now() + Akin.rule("started_seconds")
	_dirty = true
	missions_changed.emit()

## The akın is over: losses, plunder by how much of the camp fell, the report and the way home.
func finish_akin(mission_id: String, a: RefCounted) -> Dictionary:
	var m := _akin_mission(mission_id)
	if m.is_empty():
		return {}
	if m["phase"] == "sea":
		return _finish_sea(m, a.result())
	m["led"] = a.result()
	m["led"]["akin"]["orders"] = a.orders.duplicate(true)
	m["led"]["akin"]["seed"] = hash(m["id"]) % 100000
	m["led"]["akin"]["up"] = a.bonus_used()
	if m["kind"] == "fort":
		forts.finish(m, now(), m["led"])
	elif m["phase"] == "gate":
		_resolve_defense(m, now())
		missions.erase(m)
		missions_changed.emit()
	else:
		_finish_raid(m, now())
	_dirty = true
	army_changed.emit()
	for r in reports:
		if r["id"] == m["report"]:
			return r
	return {}

## The sea battle the player led is over; the army lands, the blockade begins, or the port stays open.
func _finish_sea(m: Dictionary, fight: Dictionary) -> Dictionary:
	naval.settle(m, now(), fight)
	if m["kind"] == "attack_in":
		missions.erase(m)
	_dirty = true
	missions_changed.emit()
	army_changed.emit()
	for r in reports:
		if r["id"] == m.get("report", ""):
			return r
	return {}

## An akın of a report, to be watched again.
static func akin_again(fight: Dictionary) -> Akin:
	var a := Akin.new()
	a.setup(fight["attacker"]["start"], fight["defender"]["start"], int(fight["akin"]["level"]), fight["akin"].get("up", {}), int(fight["akin"]["seed"]), fight["akin"].get("town", {}), fight["akin"])
	return a

func _reinforce(m: Dictionary, t: float) -> void:
	var held := stationed_at(m["island"], m["spot"], "occupy")
	vali.settle(held, t)
	for unit_id in m["units"]:
		held["units"][unit_id] = int(held["units"].get(unit_id, 0)) + int(m["units"][unit_id])
	m["units"] = {}
	m["phase"] = "back"
	m["back"] = t + _home_trip(m)
	add_news("serasker", "%s garnizonuna yeni askerler katıldı." % neighbor_at(m["island"], m["spot"]).get("city", ""), t, city_index(m["from"]))
	missions_changed.emit()

## One round of a siege. When the battle is over the army plunders and sails home.
func _siege_round(m: Dictionary, t: float) -> void:
	if m["kind"] == "fort":
		forts.alone(m, t)
		return
	if m.get("akin", false):
		m.erase("akin")
		m.erase("akin_begun")
		add_news("serasker", "Akın için seni bekledik; vakit dolunca savaşı ben başlattım.", t, city_index(m["from"]))
	Battle.step(m["battle"], battle_bonus(pashas.leader(m)), {})
	if m["battle"]["over"]:
		_finish_raid(m, t)
	else:
		m["next_round"] = t + round_seconds(m["spot"])
	_dirty = true

## Report, plunder and the trip home (or the start of an occupation).
func _finish_raid(m: Dictionary, t: float) -> void:
	var target := ai_city(m["island"], m["spot"], t)
	var n := neighbor_at(m["island"], m["spot"])
	var report := _new_report("raid", t, {
		"island": m["island"], "spot": m["spot"], "mode": m["kind"], "camp": n.get("camp", false),
		"target": n.get("city", "?"), "owner": n.get("owner", ""), "level": target.get("level", 1),
		"from": cities[city_index(m["from"])]["name"] if city_index(m["from"]) >= 0 else "",
		"won": false, "landed": m.get("landed", true), "sea": m.get("sea", {}), "land": {}, "loot": {},
	})
	if m.has("battle"):
		var land: Dictionary = m.get("led", {})
		var share := 1.0
		if land.is_empty():
			land = Battle.result(m["battle"])
		else:
			share = int(land["akin"]["pct"]) / 100.0
		for key in ["led", "akin", "akin_begun"]:
			m.erase(key)
		report["land"] = land
		m["units"] = land["attacker"]["end"]
		target["units"] = land["defender"]["end"]
		report["won"] = land["won"]
		if land["won"]:
			var loot := _plunder(target, roundi(int(m["ships"]) * ship_capacity() * (1.0 + (bonus("loot_pct") + pashas.effect(pashas.leader(m), "loot_pct")) / 100.0)), share)
			report["loot"] = loot
			m["cargo"] = loot
		m.erase("battle")
	m.erase("sea")
	ai_cities["%s:%s" % [m["island"], m["spot"]]] = {
		"units": target["units"], "fleet": target["fleet"], "stock": target["stock"], "at": t,
	}
	m["report"] = report["id"]
	if report["won"]:
		_count("raids_won")
	if report["won"] and m["kind"] == "occupy":
		m["phase"] = "station"
		m["station_at"] = t
		report["occupied"] = true
	else:
		m["phase"] = "back"
		m["back"] = t + _home_trip(m)
	if n.get("camp", false):
		if report["won"]:
			camps[m["island"]] = mini(int(n["level"]) + 1, int(_camp_rule().get("max_level", 30)))
	elif report["won"]:
		report["revenge_at"] = _schedule_revenge(n, m["island"], m["spot"], m["from"], t)
	pashas.fought(report, pashas.leader(m))
	_add_report(report)
	missions_changed.emit()

## A blockade fleet fights the town's galleys; if it wins it stays at anchor.
func _resolve_blockade(m: Dictionary) -> void:
	var t := float(m["arrive"])
	var foe: Dictionary = ai_city(m["island"], m["spot"], t)["fleet"]
	if Battle.count(foe) > 0 and m.get("akin", false) and Battle.can_fight(foe) and Battle.can_fight(m["fleet"]):
		naval.wait(m, t, foe)
		return
	_blockade_fought(m, t, Battle.fight(m["fleet"], foe, 0, battle_bonus(pashas.leader(m))) if Battle.count(foe) > 0 else {})

func _blockade_fought(m: Dictionary, t: float, sea: Dictionary) -> void:
	m.erase("akin")
	var target := ai_city(m["island"], m["spot"], t)
	var n := neighbor_at(m["island"], m["spot"])
	var report := _new_report("raid", t, {
		"island": m["island"], "spot": m["spot"], "mode": "blockade",
		"target": n.get("city", "?"), "owner": n.get("owner", ""), "level": target.get("level", 1),
		"from": cities[city_index(m["from"])]["name"] if city_index(m["from"]) >= 0 else "",
		"won": true, "landed": false, "sea": {}, "land": {}, "loot": {},
	})
	if not sea.is_empty():
		report["sea"] = sea
		report["won"] = sea["won"]
		m["fleet"] = sea["attacker"]["end"]
		target["fleet"] = sea["defender"]["end"]
	ai_cities["%s:%s" % [m["island"], m["spot"]]] = {"units": target["units"], "fleet": target["fleet"], "stock": target["stock"], "at": t}
	if report["won"] and Battle.count(m["fleet"]) > 0:
		m["phase"] = "station"
		m["station_at"] = t
		report["blockade"] = true
	else:
		report["won"] = false
		m["phase"] = "back"
		m["back"] = t + _home_trip(m)
	m["report"] = report["id"]
	_add_grudge(n.get("owner", ""), t, 0.5)
	pashas.fought(report, pashas.leader(m))
	_add_report(report)

## Takes goods above the protected amount, as much as the ships hold, evenly by stock.
## share: only this much of it could be reached (an akın that left part of the camp standing).
func _plunder(target: Dictionary, capacity: int, share := 1.0) -> Dictionary:
	var open := {}
	var total := 0
	for res in target["stock"]:
		var free := maxi(0, floori((int(target["stock"][res]) - int(target["protected"])) * share))
		if free > 0:
			open[res] = free
			total += free
	var loot := {}
	if total <= 0 or capacity <= 0:
		return loot
	var ratio := minf(1.0, float(capacity) / total)
	for res in open:
		var take := floori(open[res] * ratio)
		if take > 0:
			loot[res] = take
			target["stock"][res] = int(target["stock"][res]) - take
	return loot

## Ships home: survivors rejoin the garrison and plunder goes into the stores.
func _return_home(m: Dictionary) -> void:
	if not m["kind"] in ["raid", "occupy", "blockade", "spy", "recall", "support", "swap", "fort"] and not m.get("turned", false):
		return
	var i := city_index(m["from"])
	if i < 0:
		return
	var home: Dictionary = cities[i]["units"]
	for key in ["units", "fleet"]:
		var army: Dictionary = m.get(key, {})
		for unit_id in army:
			home[unit_id] = int(home.get(unit_id, 0)) + int(army[unit_id])
	for res in m.get("cargo", {}):
		cities[i]["resources"][res] = float(cities[i]["resources"].get(res, 0.0)) + float(m["cargo"][res])
	cities[i]["population"] = float(cities[i]["population"]) + float(m.get("people", 0))
	army_changed.emit()
	resources_changed.emit()

func unread_reports() -> int:
	return reports.filter(func(r): return not r.get("read", false)).size()

func mark_report_read(report_id: String) -> void:
	for r in reports:
		if r["id"] == report_id and not r.get("read", false):
			r["read"] = true
			_dirty = true
			reports_changed.emit()

## All of them, or one kind, are read.
func mark_reports_read(filter := "all") -> void:
	for r in reports:
		if filter == "all" or report_group(r) == filter:
			r["read"] = true
	_dirty = true
	reports_changed.emit()

## Throws reports away: all, or one kind ("letter", "spy", "battle"). Returns how many.
func clear_reports(filter := "all") -> int:
	return delete_reports(reports.filter(func(r): return filter == "all" or report_group(r) == filter).map(func(r): return r.get("id", "")))

## Throws away exactly these; what came in the meantime stays.
func delete_reports(ids: Array) -> int:
	var keep := reports.filter(func(r): return not r.get("id", "") in ids)
	var gone := reports.size() - keep.size()
	if gone > 0:
		reports.assign(keep)
		_dirty = true
		reports_changed.emit()
	return gone

func delete_report(report_id: String) -> bool:
	for r in reports:
		if r["id"] == report_id:
			reports.erase(r)
			_dirty = true
			reports_changed.emit()
			return true
	return false

static func report_group(r: Dictionary) -> String:
	var kind := String(r.get("kind", ""))
	return kind if kind in ["letter", "spy"] else "battle"

# --- Vezir advice (quest chain) ----------------------------------------------

## Saves made before the order of the advice changed hold only its place in the old order.
const OLD_QUESTS := ["q_koru", "q_ambar", "q_divan", "q_medrese", "q_alim", "q_arastirma", "q_kahvehane", "q_ikram", "q_kisla",
	"q_azap", "q_iskele", "q_sayka", "q_yagma", "q_kervansaray", "q_anlasma", "q_saray", "q_sancak"]

func _read_quest(data: Dictionary) -> int:
	var at := int(data.get("quest_step", 0))
	var id: String = String(data["quest"]) if data.has("quest") else OLD_QUESTS[at] if at >= 0 and at < OLD_QUESTS.size() else ""
	for i in GameData.quests.size():
		if GameData.quests[i]["id"] == id:
			return i
	return GameData.quests.size()

## The quest the Vezir is asking for now, or {} when the chain is finished.
func current_quest() -> Dictionary:
	return GameData.quests[quest_step] if quest_step < GameData.quests.size() else {}

## [have, need] for a quest goal.
func quest_progress(q: Dictionary) -> Array[int]:
	var goal: Dictionary = q.get("goal", {})
	var need := int(goal.get("count", goal.get("level", 1)))
	var have := 0
	match goal.get("type", ""):
		"building":
			for c in cities:
				for plot_id in c["plots"]:
					if c["plots"][plot_id]["building"] == goal["building"]:
						have = maxi(have, int(c["plots"][plot_id]["level"]))
		"workers":
			have = int(workers.get(goal["resource"], 0))
		"research_count":
			have = researched.size()
		"research":
			have = int(has_research(goal["id"]))
		"units":
			have = _empire_units(goal.get("kind", "land"))
		"ships":
			have = ships
		"raids_won", "gifts", "donated":
			have = int(stats.get(goal["type"], 0))
		"treaties":
			have = treaties.size()
		"cities":
			have = cities.size()
		"coffee":
			for i in range(cities.size()):
				if coffee_serving(i):
					have = maxi(have, coffee_step(i))
	return [mini(have, need), need]

## What the goal waits for when the player can only wait or has to make room first, or "".
## `brief` is for the chip on the screen.
func quest_hint(q: Dictionary, brief := false) -> String:
	var goal: Dictionary = q.get("goal", {})
	var p := quest_progress(q)
	if p[0] >= p[1]:
		return ""
	match goal.get("type", ""):
		"gifts":
			if not gifts().is_empty():
				var bags := _bags(gifts())
				var boxes := gifts().size() - bags
				var what := " ve ".join(([] if bags == 0 else ["%d kese" % bags]) + ([] if boxes == 0 else ["%d sandık" % boxes]))
				return "%s bekliyor" % what if brief else "%s binaların üstünde bekliyor.%s" % [what, " Sandık da sayılır." if boxes > 0 else ""]
			var next := format_duration(Kesif.next_gift(self))
			return "yeni kese · %s" % next if brief else "Şimdi bekleyen kese yok; yenisi %s sonra belirir." % next
		"building":
			for c in cities:
				for job in c["queue"]:
					if job["building"] == goal["building"] and int(job["target_level"]) >= p[1]:
						var left := format_duration(ceili(float(job["finish"]) - now()))
						return "inşaat · %s" % left if brief else "Ustalar işin başında: %s sonra hazır." % left
		"units":
			var coming := p[0]
			var last := 0.0
			for c in cities:
				for batch in c["training"]:
					if coming < p[1] and GameData.unit(batch["unit"]).get("kind", "") == goal.get("kind", "land"):
						coming += int(batch["count"])
						last = maxf(last, float(batch["finish"]))
			if coming >= p[1]:
				var left := format_duration(ceili(last - now()))
				return "talimde · %s" % left if brief else "Askerin talimde: %s sonra hazır. O sırada başka işe bakabilirsin." % left
			if citizens() < p[1] - coming:
				return "boş halk %d / %d" % [citizens(), p[1] - coming] if brief else \
					"%d kişi daha asker olacak, şehirde boş halk %d. Divanhane'de işçiyi ya da Medrese'de âlimi azalt; Divanhane büyüdükçe nüfus da artar." % [p[1] - coming, citizens()]
	return ""

func quest_done() -> bool:
	var q := current_quest()
	if q.is_empty():
		return false
	var p := quest_progress(q)
	return p[0] >= p[1]

## Gives the reward to the current city and moves on to the next piece of advice.
func claim_quest() -> bool:
	advance()
	if not quest_done():
		return false
	var reward: Dictionary = current_quest().get("reward", {})
	for res in reward:
		if res == "ilim":
			ilim += float(reward[res])
			research_changed.emit()
		else:
			resources[res] = float(resources.get(res, 0.0)) + float(reward[res])
	quest_step += 1
	_dirty = true
	resources_changed.emit()
	quest_changed.emit()
	quest_claimed.emit()
	return true

# --- Günlük ödül: 7 günlük seri ------------------------------------------------

## Local calendar day of a Unix time, as "YYYY-MM-DD".
func day_key(t: float) -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d := Time.get_datetime_dict_from_unix_time(int(t) + bias)
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]

func daily_rewards() -> Array:
	return GameData.econ("daily", {}).get("rewards", [])

func can_claim_daily() -> bool:
	return not daily_rewards().is_empty() and String(daily.get("last", "")) < day_key(now())

## The day of the 7-day row that today pays (1-based); a missed day starts over.
func daily_day() -> int:
	var count := maxi(1, daily_rewards().size())
	var streak := int(daily.get("streak", 0))
	var last := String(daily.get("last", ""))
	if last >= day_key(now()):
		return (streak - 1) % count + 1
	if last == day_key(now() - 86400.0):
		return streak % count + 1
	return 1

## Reward of a day, growing with the capital's Divan.
func daily_reward(day: int) -> Dictionary:
	var list := daily_rewards()
	if list.is_empty():
		return {}
	var base: Dictionary = list[clampi(day - 1, 0, list.size() - 1)]
	var divan := 0
	if not cities.is_empty():
		divan = building_level("divan", 0)
	var scale := 1.0 + maxi(0, divan - 1) * float(GameData.econ("daily", {}).get("scale_per_divan_level", 0.2))
	var out := {}
	var swell := pow(float(GameData.econ("daily", {}).get("late", 1.0)), maxi(0, divan - 10))
	for res in base:
		out[res] = roundi(float(base[res]) * scale * (1.0 if res == "akce" else swell))
	return out

## Pays today's reward into the current city; {} when already taken today.
func claim_daily() -> Dictionary:
	advance()
	if not can_claim_daily():
		return {}
	var day := daily_day()
	var reward := daily_reward(day)
	for res in reward:
		resources[res] = float(resources.get(res, 0.0)) + float(reward[res])
	var streak := int(daily.get("streak", 0))
	daily = {"last": day_key(now()), "streak": streak + 1 if day > 1 else 1}
	_dirty = true
	resources_changed.emit()
	daily_claimed.emit(reward)
	return reward

# --- Hediye keseleri: binaların üstünde biriken, dokununca toplanan ödüller ----

## A new bag every GIFT_EVERY seconds (also while away), at most GIFT_MAX waiting.
const GIFT_EVERY := 1200.0
const GIFT_MAX := 3
## The first bag of a new (or older) save comes quickly, so the player learns it.
const GIFT_FIRST := 45.0
## In a new ruler's first half hour the people bring bags much more often: there is
## always something to pick up, and the "3 bags" quest does not stop the story.
const GIFT_EARLY_EVERY := 120.0
const GIFT_EARLY_UNTIL := 1800.0
## Chests for a new ruler: [hours after the first day began, what is inside]. Each
## waits over the Divanhane until it is opened; the next comes only after it.
const CHEST := "sandik"
const CHESTS := [
	[0.25, {"kereste": 450, "akce": 150}],
	[1.0, {"kereste": 700, "akce": 300, "mermer": 100}],
	[3.0, {"kereste": 900, "akce": 450, "mermer": 150}],
	[8.0, {"kereste": 1200, "akce": 700, "mermer": 250}],
	[24.0, {"kereste": 2500, "akce": 1500, "mermer": 500}],
	[48.0, {"kereste": 4000, "akce": 2500, "kahve": 400}],
]
const GIFT_RES_ALL := ["akce", "kereste", "mermer", "kahve", "cini", "guherchile", "ilim"]
## What a building's bag holds; others give gold or timber.
const GIFT_RES := {
	"palace": "akce", "divan": "akce", "bedesten": "akce", "sancakbeyi_konagi": "akce", "kervansaray": "akce",
	"iskele": "akce", "medrese": "ilim", "ambar": "kereste", "antrepo": "kereste", "neccarhane": "kereste",
	"mimar_odasi": "kereste", "kilerhane": "kereste", "tascibasi": "mermer", "kahvehane": "kahve",
	"kahve_degirmeni": "kahve", "cinihane": "cini", "nakkashane": "cini", "baruthane": "guherchile",
	"fisekhane": "guherchile",
}
## A bag holds about this many hours of the city's making (with a floor for new towns).
const GIFT_HOURS := 0.4
const GIFT_FLOOR := {"akce": 120.0, "kereste": 80.0, "ilim": 24.0}

## Bags waiting in a city: [{"plot", "res", "amount"}].
func gifts(index := -1) -> Array:
	if cities.is_empty():
		return []
	var c: Dictionary = cities[current if index < 0 else index]
	if not c.has("gifts"):
		c["gifts"] = []
	return c["gifts"]

func gift_on(plot_id: String) -> Dictionary:
	for g in gifts():
		if g["plot"] == plot_id:
			return g
	return {}

## The next chest on its way: seconds left, 0 when one waits, -1 when all are opened.
func chest_left() -> float:
	if cities.is_empty():
		return -1.0
	if gifts(0).any(func(g): return g["res"] == CHEST):
		return 0.0
	var n := int(stats.get("chests", 0))
	return maxf(1.0, created_at + CHESTS[n][0] * 3600.0 - now()) if n < CHESTS.size() else -1.0

func _bring_chest(t: float) -> bool:
	var n := int(stats.get("chests", 0))
	if n >= CHESTS.size() or t < created_at + CHESTS[n][0] * 3600.0 or gifts(0).any(func(g): return g["res"] == CHEST):
		return false
	for plot_id in cities[0]["plots"]:
		if cities[0]["plots"][plot_id]["building"] == "divan":
			# An ordinary bag there makes room.
			cities[0]["gifts"] = gifts(0).filter(func(g): return g["plot"] != plot_id)
			gifts(0).append({"plot": plot_id, "res": CHEST, "amount": n})
			stats["chests"] = n + 1
			return true
	return false

func _bags(list: Array) -> int:
	return list.filter(func(g): return g["res"] != CHEST).size()

func _grow_gifts(t: float) -> bool:
	if realm.resting():
		return false
	var grew := _bring_chest(t)
	for i in range(cities.size()):
		var c: Dictionary = cities[i]
		var list := gifts(i)
		var at := float(c.get("gift_at", 0.0))
		if at <= 0.0:
			c["gift_at"] = t + GIFT_FIRST
			continue
		# Long absences fill the bags, they do not loop through every missed one.
		at = maxf(at, t - GIFT_EVERY * gift_max())
		while at <= t:
			if _bags(list) < gift_max():
				var g := _make_gift(i, at)
				if not g.is_empty():
					list.append(g)
					grew = true
			at += GIFT_EARLY_EVERY if at < created_at + GIFT_EARLY_UNTIL else GIFT_EVERY
		c["gift_at"] = at
	if grew:
		_dirty = true
	return grew

func _make_gift(index: int, t: float) -> Dictionary:
	var c: Dictionary = cities[index]
	var taken := {}
	for g in c["gifts"]:
		taken[g["plot"]] = true
	for job in c["queue"]:
		taken[job["plot"]] = true
	var places: Array = []
	for plot_id in c["plots"]:
		var p: Dictionary = c["plots"][plot_id]
		if String(p["building"]) != "" and int(p["level"]) > 0 and not taken.has(plot_id):
			places.append(plot_id)
	if places.is_empty():
		return {}
	places.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d" % [c["id"], int(t)])
	var plot_id: String = places[rng.randi() % places.size()]
	var building := String(c["plots"][plot_id]["building"])
	var res := String(GIFT_RES.get(building, "akce" if rng.randf() < 0.5 else "kereste"))
	var keep := current
	current = index
	var rate := maxf(rate_per_hour(res), float(GIFT_FLOOR.get(res, 40.0)))
	current = keep
	var level := int(c["plots"][plot_id]["level"])
	return {"plot": plot_id, "res": res, "amount": maxi(5, roundi(rate * GIFT_HOURS * (1.0 + 0.05 * level)))}

## Opens the bag over a plot; returns it ({} when there is none).
func collect_gift(plot_id: String) -> Dictionary:
	var g := gift_on(plot_id)
	if g.is_empty():
		return {}
	gifts().erase(g)
	if g["res"] == CHEST:
		g = g.duplicate()
		g["goods"] = CHESTS[clampi(int(g["amount"]), 0, CHESTS.size() - 1)][1]
		_pay(g["goods"])
	elif g["res"] == "ilim":
		ilim += float(g["amount"])
		research_changed.emit()
	else:
		resources[g["res"]] = float(resources.get(g["res"], 0.0)) + float(g["amount"])
	_count("gifts")
	_dirty = true
	resources_changed.emit()
	gifts_changed.emit()
	return g

# --- Günlük görevler ve başarılar ---------------------------------------------

## The feast of these days, or {} (scripts/core/season.gd).
func season() -> Dictionary:
	return Season.at(clock())

## {"days": presents taken, "taken": today's is taken, "prize": the last one is taken}
func season_state() -> Dictionary:
	var kept: Dictionary = profile.get("season", {})
	if season().is_empty() or kept.get("key", "") != season()["key"]:
		return {"days": 0, "taken": false, "prize": false}
	return {"days": int(kept.get("days", 0)), "taken": String(kept.get("last", "")) >= day_key(now()), "prize": bool(kept.get("prize", false))}

func _season_scale() -> float:
	return 1.0 + maxi(0, building_level("divan", 0) - 1) * 0.2

func season_gift() -> Dictionary:
	var out := {}
	for res in season().get("daily", {}):
		out[res] = roundi(float(season()["daily"][res]) * _season_scale())
	return out

func season_prize() -> Dictionary:
	var out := {}
	for res in season().get("prize", {}):
		out[res] = roundi(float(season()["prize"][res]) * _season_scale())
	return out

## Today's present of the feast; {} when there is none or it is taken.
func claim_season() -> Dictionary:
	advance()
	var s := season()
	var state := season_state()
	if s.is_empty() or state["taken"]:
		return {}
	var gift := season_gift()
	_pay(gift)
	profile["season"] = {"key": s["key"], "days": state["days"] + 1, "last": day_key(now()), "prize": state["prize"]}
	_dirty = true
	tasks_changed.emit()
	return gift

func can_claim_season_prize() -> bool:
	return not season().is_empty() and season_state()["days"] >= int(season()["days"]) and not season_state()["prize"]

## The present for coming on enough days of the feast.
func claim_season_prize() -> Dictionary:
	if not can_claim_season_prize():
		return {}
	var prize := season_prize()
	_pay(prize)
	profile["season"]["prize"] = true
	_earn(int(season()["tugra"]), season()["name"])
	tasks_changed.emit()
	return prize

## Counters for tasks and achievements (kept in stats, saved with the game).
# Monday 00.00 in Türkiye. A different city festival every week.
const FESTIVALS := [
	["Lale Şenliği", "gifts", "Hediye kesesi topla", "odul", 1],
	["İmar Haftası", "built_event", "İnşaat tamamla", "insa", 3],
	["Hayır Seferberliği", "donated", "Ocaklara kereste bağışla", "kaynaklar", 1],
]
const FESTIVAL_STEPS := [5, 12, 24]

## The game week (Monday 00:00 Istanbul time) shared by festivals and alliance tasks.
func week_number() -> int:
	return floori((now() + 3 * 3600 - 4 * 86400) / 604800)

func week_left() -> int:
	return ceili((week_number() + 1) * 604800 + 4 * 86400 - 3 * 3600 - now())

func festival() -> Dictionary:
	var week := week_number()
	var theme: Array = FESTIVALS[posmod(week, FESTIVALS.size())]
	var current := int(stats.get("festival_week", -1)) == week
	var score_now := int(stats.get("festival_score", 0)) if current else 0
	return {"week":week, "title":theme[0], "key":theme[1], "goal":theme[2], "icon":theme[3], "weight":theme[4],
		"left":ceili((week + 1) * 604800 + 4 * 86400 - 3 * 3600 - now()),
		"points":score_now, "claimed":int(stats.get("festival_claimed", 0)) if current else 0}

func claim_festival(week: int, tier: int) -> bool:
	var event := festival()
	if tier < 0 or tier >= FESTIVAL_STEPS.size() or week != event.week or event.points < FESTIVAL_STEPS[tier] or (event.claimed & (1 << tier)) != 0:
		return false
	stats["festival_claimed"] = event.claimed | (1 << tier)
	_pay({"akce":FESTIVAL_STEPS[tier] * 40})
	realm.earn_favour("festival", tier + 1)
	tasks_changed.emit()
	return true

func _count(key: String, n := 1) -> void:
	var event := festival()
	if int(stats.get("festival_week", -1)) < event.week:
		stats["festival_week"] = event.week
		stats["festival_score"] = 0
		stats["festival_claimed"] = 0
		stats["festival_wood"] = 0
	if int(stats.festival_week) == event.week and key == event.key:
		if key == "donated":
			stats.festival_wood += n
			stats.festival_score = floori(float(stats.festival_wood) / 25.0)
		else:
			stats.festival_score += n * int(event.weight)
		_dirty = true
	stats[key] = int(stats.get(key, 0)) + n
	pashas.did(key, n)
	counted.emit(key, n)
	tasks_changed.emit()

## A day's tasks: the gift task always, two more the town can already do.
const DAY_TASKS := [
	{"id": "gifts", "text": "%d hediye kesesi topla", "need": 3, "icon": "akce"},
	{"id": "builds", "text": "%d inşaat ya da yükseltme bitir", "need": 2, "icon": "insa"},
	{"id": "donated", "text": "Adadaki ocaklara %d kereste bağışla", "need": 150, "icon": "kereste"},
	{"id": "trained", "text": "%d asker ya da gemi yetiştir", "need": 5, "icon": "seferler", "needs": ["kisla", "tersane"]},
	{"id": "trades", "text": "Bedesten'de %d alışveriş yap", "need": 2, "icon": "akce", "needs": ["bedesten"]},
	{"id": "researched", "text": "Medrese'de %d araştırma bitir", "need": 1, "icon": "ilim", "needs": ["medrese"]},
]
const TASK_REWARD := {"akce": 400, "kereste": 250, "mermer": 60}

const ACHIEVEMENTS := [
	{"id": "divan_3", "text": "Divan'ı 3. seviyeye çıkar", "kind": "divan", "need": 3, "reward": {"akce": 500, "kereste": 300}},
	{"id": "divan_6", "text": "Divan'ı 6. seviyeye çıkar", "kind": "divan", "need": 6, "reward": {"akce": 1500, "mermer": 300}},
	{"id": "divan_10", "text": "Divan'ı 10. seviyeye çıkar", "kind": "divan", "need": 10, "title": "Kurucu", "reward": {"akce": 4000, "mermer": 1000}},
	{"id": "divan_15", "text": "Divan'ı 15. seviyeye çıkar", "kind": "divan", "need": 15, "title": "Şehremini", "reward": {"akce": 9000, "mermer": 2500}},
	{"id": "divan_20", "text": "Divan'ı 20. seviyeye çıkar", "kind": "divan", "need": 20, "title": "Devletlü", "reward": {"akce": 20000, "mermer": 6000}},
	{"id": "builds_10", "text": "10 inşaat ya da yükseltme bitir", "kind": "builds", "need": 10, "reward": {"kereste": 800}},
	{"id": "builds_50", "text": "50 inşaat ya da yükseltme bitir", "kind": "builds", "need": 50, "title": "Kalfa", "reward": {"kereste": 3000, "mermer": 600}},
	{"id": "builds_150", "text": "150 inşaat ya da yükseltme bitir", "kind": "builds", "need": 150, "title": "Mimarbaşı", "reward": {"kereste": 9000, "mermer": 3000}},
	{"id": "gifts_25", "text": "25 hediye kesesi topla", "kind": "gifts", "need": 25, "reward": {"akce": 1000}},
	{"id": "gifts_200", "text": "200 hediye kesesi topla", "kind": "gifts", "need": 200, "title": "Bahtı Açık", "reward": {"akce": 5000}},
	{"id": "donated_5000", "text": "Adadaki ocaklara 5.000 kereste bağışla", "kind": "donated", "need": 5000, "title": "Hayırsever", "reward": {"akce": 4000}},
	{"id": "trades_50", "text": "Bedesten'de 50 alışveriş yap", "kind": "trades", "need": 50, "title": "Bezirgân", "reward": {"akce": 4000}},
	{"id": "research_5", "text": "5 araştırma bitir", "kind": "research", "need": 5, "reward": {"kereste": 800, "mermer": 200}},
	{"id": "research_20", "text": "20 araştırma bitir", "kind": "research", "need": 20, "title": "Müderris", "reward": {"kereste": 3000, "mermer": 1000}},
	{"id": "research_50", "text": "50 araştırma bitir", "kind": "research", "need": 50, "title": "Allâme", "reward": {"kereste": 9000, "mermer": 4000}},
	{"id": "colony", "text": "İkinci şehrini kur", "kind": "cities", "need": 2, "reward": {"akce": 2000, "kereste": 1000}},
	{"id": "cities_4", "text": "Dört şehrin olsun", "kind": "cities", "need": 4, "title": "Sancak Beyi", "reward": {"akce": 8000, "kereste": 4000}},
	{"id": "cities_8", "text": "Altı şehrin olsun", "kind": "cities", "need": 6, "title": "Beylerbeyi", "reward": {"akce": 20000, "kereste": 12000}},
	{"id": "victory", "text": "İlk zaferini kazan", "kind": "raids_won", "need": 1, "reward": {"akce": 1000}},
	{"id": "victory_10", "text": "10 zafer kazan", "kind": "raids_won", "need": 10, "title": "Gazi", "reward": {"akce": 5000}},
	{"id": "victory_40", "text": "40 zafer kazan", "kind": "raids_won", "need": 40, "title": "Serdar", "reward": {"akce": 15000}},
	{"id": "trained_500", "text": "500 asker ya da gemi yetiştir", "kind": "trained", "need": 500, "title": "Ocak Ağası", "reward": {"akce": 6000}},
	{"id": "level_5", "text": "5. seviyeye ulaş", "kind": "level", "need": 5, "reward": {"akce": 1000, "kereste": 500}},
	{"id": "level_10", "text": "10. seviyeye ulaş", "kind": "level", "need": 10, "reward": {"akce": 3000, "mermer": 800}},
	{"id": "level_20", "text": "20. seviyeye ulaş", "kind": "level", "need": 20, "title": "Paşa", "reward": {"akce": 12000, "mermer": 4000}},
]

func _task_def(id: String) -> Dictionary:
	for t in DAY_TASKS:
		if t["id"] == id:
			return t
	return {}

func _achievement_def(id: String) -> Dictionary:
	for a in ACHIEVEMENTS:
		if a["id"] == id:
			return a
	return {}

## Draws today's tasks once a day.
func _ensure_tasks(at := -1.0) -> void:
	var key := day_key(now() if at < 0.0 else at)
	if String(tasks.get("day", "")) >= key:
		return
	var pool: Array = []
	for t in DAY_TASKS:
		if t["id"] == "gifts":
			continue
		var ok: bool = not t.has("needs")
		for b in t.get("needs", []):
			ok = ok or building_level(b, 0) > 0
		if ok:
			pool.append(t["id"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var list: Array = ["gifts"]
	while list.size() < 3 and not pool.is_empty():
		list.append(pool.pop_at(rng.randi() % pool.size()))
	var base := {}
	for id in list:
		base[id] = int(stats.get(id, 0))
	tasks = {"day": key, "list": list, "base": base, "claimed": false}
	_dirty = true

## Today's tasks: [{"id", "text", "have", "need", "icon", "done"}].
func day_tasks() -> Array:
	_ensure_tasks()
	var out: Array = []
	for id in tasks["list"]:
		var t := _task_def(id)
		var have := mini(int(t["need"]), int(stats.get(id, 0)) - int(tasks["base"].get(id, 0)))
		out.append({"id": id, "text": String(t["text"]) % int(t["need"]), "have": maxi(0, have), "need": int(t["need"]),
			"icon": t["icon"], "done": have >= int(t["need"])})
	return out

func tasks_done() -> bool:
	for t in day_tasks():
		if not t["done"]:
			return false
	return true

func task_reward() -> Dictionary:
	var scale := 1.0 + maxi(0, building_level("divan", 0) - 1) * 0.2
	var out := {}
	for res in TASK_REWARD:
		out[res] = roundi(float(TASK_REWARD[res]) * scale)
	return out

func can_claim_tasks() -> bool:
	return tasks_done() and not bool(tasks.get("claimed", false))

## Opens the day's chest when all three tasks are done; {} otherwise.
func claim_tasks() -> Dictionary:
	if not can_claim_tasks():
		return {}
	var reward := task_reward()
	_pay(reward)
	tasks["claimed"] = true
	_earn(chest_tugra(), "Günün sandığı")
	realm.earn_favour("chest")
	tasks_changed.emit()
	return reward

func _pay(reward: Dictionary) -> void:
	for res in reward:
		resources[res] = float(resources.get(res, 0.0)) + float(reward[res])
	_dirty = true
	resources_changed.emit()

func achievement_value(kind: String) -> int:
	match kind:
		"divan":
			var best := 0
			for i in range(cities.size()):
				best = maxi(best, building_level("divan", i))
			return best
		"research":
			return researched.size()
		"cities":
			return cities.size()
		"level":
			return int(player_level()["level"])
	return int(stats.get(kind, 0))

## Every achievement: [{"id", "text", "have", "need", "reward", "done", "claimed"}], unclaimed done ones first.
func achievement_list() -> Array:
	var out: Array = []
	for a in ACHIEVEMENTS:
		var have := achievement_value(a["kind"])
		var claimed: bool = a["id"] in achievements
		out.append({"id": a["id"], "text": a["text"], "have": mini(have, int(a["need"])), "need": int(a["need"]),
			"reward": a["reward"], "done": have >= int(a["need"]), "claimed": claimed})
	var order := func(x: Dictionary) -> int:
		return 0 if x["done"] and not x["claimed"] else (2 if x["claimed"] else 1)
	out.sort_custom(func(x, y): return order.call(x) < order.call(y))
	return out

func claim_achievement(id: String) -> Dictionary:
	var a := _achievement_def(id)
	if a.is_empty() or id in achievements or achievement_value(a["kind"]) < int(a["need"]):
		return {}
	achievements.append(id)
	_pay(a["reward"])
	realm.earn_favour("achievement")
	tasks_changed.emit()
	return a["reward"]

## Rewards waiting: the day's chest and finished achievements.
func rewards_waiting() -> int:
	var n := 1 if can_claim_tasks() else 0
	if not season().is_empty() and (not season_state()["taken"] or can_claim_season_prize()):
		n += 1
	for a in ACHIEVEMENTS:
		if not a["id"] in achievements and achievement_value(a["kind"]) >= int(a["need"]):
			n += 1
	return n

# --- Lüks kaynaklar: Kahvehane ikramı, Medrese tecrübesi ------------------------

## Highest serving step the Kahvehane allows (its level).
func coffee_max(index := -1) -> int:
	return building_level("kahvehane", index)

## Serving step chosen for the city, never above what the Kahvehane allows.
func coffee_step(index := -1) -> int:
	var c: Dictionary = city if index < 0 else cities[index]
	return mini(int(c.get("coffee", 0)), coffee_max(index))

## Percent the Kilerhane saves on coffee.
func coffee_save_pct(index := -1) -> float:
	return minf(GameData.effect("kilerhane", "coffee_save_pct", building_level("kilerhane", index)) + bonus("coffee_save_pct"),
		float(GameData.econ("coffee", {}).get("max_save_pct", 50)))

## Coffee per hour a serving step needs.
func coffee_use(step: int, index := -1) -> float:
	if step <= 0:
		return 0.0
	var rule: Dictionary = GameData.econ("coffee", {})
	var raw := float(rule.get("use_base", 2.0)) * pow(step, float(rule.get("use_exp", 1.4)))
	return snappedf(raw * (1.0 - coffee_save_pct(index) / 100.0), 0.1)

func coffee_use_per_hour(index := -1) -> float:
	return coffee_use(coffee_step(index), index)

## True while the cups keep coming: coffee in the stores, or made as fast as it is drunk.
func coffee_serving(index := -1) -> bool:
	var c: Dictionary = city if index < 0 else cities[index]
	if coffee_step(index) <= 0:
		return false
	return float(c["resources"].get("kahve", 0.0)) >= 1.0 or _coffee_made(index) >= coffee_use_per_hour(index)

func coffee_happiness(index := -1) -> float:
	if not coffee_serving(index):
		return 0.0
	return coffee_step(index) * float(GameData.econ("coffee", {}).get("happiness_per_step", 20))

func set_coffee(step: int) -> bool:
	if step < 0 or step > coffee_max():
		return false
	city["coffee"] = step
	_dirty = true
	resources_changed.emit()
	return true

func _coffee_made(index := -1) -> float:
	var keep := current
	if index >= 0:
		current = index
	var made := _site_rate("kahve")
	current = keep
	return made

## Medrese tecrübesi: çini spent on experiments turns into ilim at once.
func experiment_cost() -> Dictionary:
	var rule: Dictionary = GameData.econ("experiment", {})
	var lvl := maxi(1, building_level("medrese"))
	return discounted({"cini": int(rule.get("cini", 300)) + int(rule.get("cini_per_level", 40)) * (lvl - 1)})

func experiment_gain() -> int:
	var rule: Dictionary = GameData.econ("experiment", {})
	var lvl := maxi(1, building_level("medrese"))
	return int(rule.get("ilim", 150)) + int(rule.get("ilim_per_level", 40)) * (lvl - 1)

func can_experiment() -> bool:
	return building_level("medrese") >= 1 and can_afford(experiment_cost())

func run_experiment() -> bool:
	advance()
	if not can_experiment():
		return false
	var cost := experiment_cost()
	for res in cost:
		resources[res] = float(resources.get(res, 0.0)) - float(cost[res])
	ilim += experiment_gain()
	_dirty = true
	resources_changed.emit()
	research_changed.emit()
	return true

func _empire_units(kind: String) -> int:
	var total := 0
	for c in cities:
		for unit_id in c.get("units", {}):
			if GameData.unit(unit_id).get("kind", "") == kind:
				total += int(c["units"][unit_id])
	for m in missions:
		if m["kind"] == "attack_in":
			continue
		for key in ["units", "fleet"]:
			for unit_id in m.get(key, {}):
				if GameData.unit(unit_id).get("kind", "") == kind:
					total += int(m[key][unit_id])
	return total

# --- Hafiye (spies) ------------------------------------------------------------

## Spies the Hafiyehane can keep, at home and abroad together.
func spy_cap() -> int:
	return int(GameData.effect("hafiyehane", "spies", building_level("hafiyehane")))

func spies_total() -> int:
	var total := unit_count("hafiye")
	for m in missions:
		if m.get("from", "") == city.get("id", ""):
			total += int(m.get("units", {}).get("hafiye", 0))
	for s in spies:
		if s["from"] == city.get("id", ""):
			total += 1
	for batch in training_line("hafiyehane"):
		total += int(batch["count"])
	return total

## Odds that a spy gets in and out unseen.
func spy_chance(island_id: String, spot: String) -> float:
	var rule: Dictionary = GameData.army.get("spy", {})
	var level := int(neighbor_at(island_id, spot).get("level", 1))
	var p := float(rule.get("base_success", 0.9)) - level * float(rule.get("per_target_level", 0.05)) \
		+ (building_level("hafiyehane") - 1) * float(rule.get("per_hafiyehane_level", 0.04)) + bonus("spy_pct") / 100.0
	return clampf(p, float(rule.get("min_success", 0.25)), float(rule.get("max_success", 0.95)))

func check_spy(island_id: String, spot: String) -> Mission:
	if neighbor_at(island_id, spot).is_empty() or allies.is_ally(neighbor_at(island_id, spot)["owner"]):
		return Mission.BAD_TARGET
	if unit_count("hafiye") < 1:
		return Mission.NO_TROOPS
	if actions_free() <= 0:
		return Mission.NO_ACTIONS
	return Mission.OK

func send_spy(island_id: String, spot: String) -> Mission:
	advance()
	var result := check_spy(island_id, spot)
	if result != Mission.OK:
		return result
	units_home()["hafiye"] = unit_count("hafiye") - 1
	if unit_count("hafiye") <= 0:
		units_home().erase("hafiye")
	_launch("spy", island_id, spot, {}, 0, "")
	missions[-1]["units"] = {"hafiye": 1}
	missions[-1]["chance"] = spy_chance(island_id, spot)
	army_changed.emit()
	return Mission.OK

func _resolve_spy(m: Dictionary) -> void:
	var t := float(m["arrive"])
	var n := neighbor_at(m["island"], m["spot"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%s" % [m["id"], created_at])
	var ok := rng.randf() < float(m.get("chance", 0.5))
	var report := _new_report("spy", t, {
		"island": m["island"], "spot": m["spot"], "target": n.get("city", "?"), "owner": n.get("owner", ""),
		"level": int(n.get("level", 1)), "won": ok,
	})
	if ok:
		# Planted: from outside he can only see the walls; tasks tell the rest.
		var town := ai_city(m["island"], m["spot"], t)
		report["task"] = "plant"
		report["town"] = {"wall": town["wall"]}
		spies.append({"id": "s_%d" % _next_id, "from": m["from"], "island": m["island"], "spot": m["spot"],
			"since": t, "task": "", "task_end": 0.0, "chance": 0.0})
		_next_id += 1
		m["units"] = {}
		spies_changed.emit()
	else:
		# Caught: the spy is lost and the governor bears a grudge.
		m["units"] = {}
		_add_grudge(n.get("owner", ""), t, 0.5)
	_add_report(report)

## Town details gathered by spies within "fresh_hours", newest first, merged
## into one dictionary; {} when nothing fresh is known.
func intel(island_id: String, spot: String) -> Dictionary:
	var fresh := float(GameData.army.get("spy", {}).get("fresh_hours", 6)) * 3600.0
	var out := {}
	for r in reports:
		if r.get("kind") == "spy" and r.get("won", false) and r["island"] == island_id and r["spot"] == spot \
				and now() - float(r["time"]) <= fresh:
			for key in r.get("town", {}):
				if not out.has(key):
					out[key] = r["town"][key]
	return out

# --- Hafiye missions: a planted spy watches a town from inside --------------------

func spy_tasks() -> Dictionary:
	return GameData.army.get("spy", {}).get("tasks", {})

## The empire's spies planted at a town.
func spies_at(island_id: String, spot: String) -> Array:
	return spies.filter(func(s): return s["island"] == island_id and s["spot"] == spot)

func _idle_spy(island_id: String, spot: String) -> Dictionary:
	for s in spies_at(island_id, spot):
		if s.get("task", "") == "":
			return s
	return {}

## The spy at a town who is on a task, or {}.
func spy_on_task(island_id: String, spot: String) -> Dictionary:
	for s in spies_at(island_id, spot):
		if s.get("task", "") != "":
			return s
	return {}

## Odds of a task: the harder the task, the likelier the spy is seen.
func spy_task_chance(island_id: String, spot: String, task: String) -> float:
	var rule: Dictionary = GameData.army.get("spy", {})
	var p := spy_chance(island_id, spot) - float(spy_tasks().get(task, {}).get("risk", 0.0))
	return clampf(p, float(rule.get("min_success", 0.25)), float(rule.get("max_success", 0.95)))

func check_spy_task(island_id: String, spot: String, task: String) -> SpyTask:
	var rule: Dictionary = spy_tasks().get(task, {})
	if rule.is_empty():
		return SpyTask.UNKNOWN
	if spies_at(island_id, spot).is_empty():
		return SpyTask.NO_SPY
	if _idle_spy(island_id, spot).is_empty():
		return SpyTask.BUSY
	if not can_afford(rule.get("cost", {})):
		return SpyTask.NOT_ENOUGH
	return SpyTask.OK

func start_spy_task(island_id: String, spot: String, task: String) -> SpyTask:
	advance()
	var result := check_spy_task(island_id, spot, task)
	if result != SpyTask.OK:
		return result
	var rule: Dictionary = spy_tasks()[task]
	for res in rule.get("cost", {}):
		resources[res] = float(resources.get(res, 0.0)) - float(rule["cost"][res])
	var s := _idle_spy(island_id, spot)
	s["task"] = task
	s["task_end"] = now() + float(rule.get("seconds", 300))
	s["chance"] = spy_task_chance(island_id, spot, task)
	_dirty = true
	resources_changed.emit()
	spies_changed.emit()
	return SpyTask.OK

func spy_task_left(island_id: String, spot: String) -> int:
	var s := spy_on_task(island_id, spot)
	return 0 if s.is_empty() else maxi(0, ceili(float(s["task_end"]) - now()))

## An idle spy leaves the town and sails home. Returns false when none is idle.
func recall_spy(island_id: String, spot: String) -> bool:
	advance()
	var s := _idle_spy(island_id, spot)
	if s.is_empty():
		return false
	spies.erase(s)
	var i := city_index(s["from"])
	if i < 0:
		i = current
	var t := now()
	missions.append({
		"id": "m_%d" % _next_id, "kind": "recall", "from": cities[i]["id"], "to": "",
		"island": island_id, "spot": spot, "cargo": {}, "ships": 0, "units": {"hafiye": 1},
		"depart": t, "arrive": t, "back": t + travel_seconds(cities[i]["island"], island_id), "phase": "back",
	})
	_next_id += 1
	_dirty = true
	spies_changed.emit()
	missions_changed.emit()
	return true

func _process_spies(t: float) -> void:
	for s in spies.duplicate():
		if s.get("task", "") != "" and float(s["task_end"]) <= t:
			_resolve_spy_task(s)

func _resolve_spy_task(s: Dictionary) -> void:
	var t := float(s["task_end"])
	var task: String = s["task"]
	var n := neighbor_at(s["island"], s["spot"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%s:%s" % [s["id"], t, created_at])
	var ok := rng.randf() < float(s.get("chance", 0.5))
	var owner: String = n.get("owner", "")
	var report := _new_report("spy", t, {
		"island": s["island"], "spot": s["spot"], "target": n.get("city", "?"), "owner": owner,
		"level": int(n.get("level", 1)), "won": ok, "task": task,
	})
	s["task"] = ""
	s["task_end"] = 0.0
	if ok:
		var town := ai_city(s["island"], s["spot"], t)
		match task:
			"ambar":
				report["town"] = {"stock": town["stock"], "protected": town["protected"]}
			"garnizon":
				report["town"] = {"units": town["units"], "wall": town["wall"]}
			"donanma":
				report["town"] = {"fleet": town["fleet"]}
			"niyet":
				var attack := {}
				for m in missions:
					if m["kind"] == "attack_in" and m.get("owner", "") == owner:
						var c := city_index(m["to"])
						attack = {"arrive": m["arrive"], "units": m["units"], "city": cities[c]["name"] if c >= 0 else ""}
				report["town"] = {"intent": {"treaty": has_treaty(owner),
					"grudge_until": float(grudges.get(owner, 0.0)), "attack": attack}}
	else:
		# Caught at work: the spy is lost and the governor is angered.
		spies.erase(s)
		_add_grudge(owner, t, 0.5)
	_dirty = true
	spies_changed.emit()
	_add_report(report)

# --- Diplomacy: Kervansaray and culture treaties ------------------------------

func max_treaties() -> int:
	var total := 0
	for i in range(cities.size()):
		total += int(GameData.effect("kervansaray", "treaties", building_level("kervansaray", i)))
	return total

func has_treaty(owner: String) -> bool:
	return treaties.has(owner)

## Seconds until a governor forgets a raid or a caught spy; 0 when friendly.
func grudge_left(owner: String) -> int:
	return maxi(0, ceili(float(grudges.get(owner, 0.0)) - now()))

func _add_grudge(owner: String, t: float, share := 1.0) -> void:
	if owner == "":
		return
	var hours := float(GameData.econ("diplomacy", {}).get("grudge_hours", 24)) * share
	grudges[owner] = maxf(float(grudges.get(owner, 0.0)), t + hours * 3600.0)
	treaties.erase(owner)

func check_treaty(owner: String) -> Diplo:
	if has_treaty(owner):
		return Diplo.ALREADY
	if max_treaties() < 1:
		return Diplo.NO_KERVANSARAY
	if treaties.size() >= max_treaties():
		return Diplo.FULL
	if grudge_left(owner) > 0:
		return Diplo.GRUDGE
	return Diplo.OK

## Governors answer at once: yes unless they hold a grudge. Either way a letter arrives.
func propose_treaty(owner: String, town := "") -> Diplo:
	advance()
	var result := check_treaty(owner)
	if result == Diplo.GRUDGE:
		_letter(owner, "Teklifiniz reddedildi", "Adamlarımızın kanı kurumadan dostluk mu olur? Bir süre bekleyin.")
	if result != Diplo.OK:
		return result
	treaties.append(owner)
	_letter(owner, "Kültür anlaşması kabul edildi", "%s halkı sizin şairlerinizi, sizinkiler bizim hattatlarımızı ağırlayacak. Dostluğumuz daim olsun." % (town if town != "" else "Şehrimizin"))
	_dirty = true
	treaties_changed.emit()
	resources_changed.emit()
	return Diplo.OK

func cancel_treaty(owner: String) -> bool:
	if not has_treaty(owner):
		return false
	treaties.erase(owner)
	_dirty = true
	treaties_changed.emit()
	resources_changed.emit()
	return true

# --- Tophane: attack and armour upgrades ----------------------------------------

func _forge_rule() -> Dictionary:
	return GameData.army.get("tophane", {})

## Units the Tophane can improve: everything that fights.
func forgeable_units() -> Array[String]:
	var out: Array[String] = []
	for unit_id in GameData.units:
		var u: Dictionary = GameData.unit(unit_id)
		if u.get("kind", "") in ["land", "sea"] and (float(u.get("attack", 0)) > 0.0 or float(u.get("armor", 0)) > 0.0):
			out.append(unit_id)
	return out

func upgrade_level(unit_id: String, kind: String) -> int:
	return int(upgrades.get(unit_id, {}).get(kind, 0))

## Highest step the current city's Tophane allows: 1 at level 1, 2 at 7, 3 at 13.
func forge_cap() -> int:
	var level := building_level("tophane")
	if level < 1:
		return 0
	var rule := _forge_rule()
	return mini(int(rule.get("max_level", 3)), 1 + (level - 1) / int(rule.get("tophane_level_per_step", 6)))

func forge_cost(unit_id: String, kind: String) -> Dictionary:
	var step := upgrade_level(unit_id, kind)
	var rule: Dictionary = _forge_rule().get("cost", {})
	if step >= int(_forge_rule().get("max_level", 3)):
		return {}
	var akce := int(rule.get("akce", [0])[step])
	# Stronger units cost more to improve.
	akce += int(float(GameData.unit(unit_id).get("attack", 0)) * float(_forge_rule().get("attack_cost_per_point", 15)) * (step + 1))
	return discounted({"akce": akce, "guherchile": int(rule.get("guherchile", [0])[step])})

func forge_seconds(unit_id: String, kind: String) -> int:
	var step := upgrade_level(unit_id, kind)
	var times: Array = _forge_rule().get("cost", {}).get("seconds", [1800])
	var faster := clampf(1.0 - 0.03 * maxi(0, building_level("tophane") - 1), 0.4, 1.0)
	return maxi(60, roundi(float(times[mini(step, times.size() - 1)]) * faster))

func check_forge(unit_id: String, kind: String) -> Forge:
	if not unit_id in forgeable_units() or not kind in ["attack", "armor"]:
		return Forge.UNKNOWN
	if building_level("tophane") < 1:
		return Forge.NO_TOPHANE
	if upgrade_level(unit_id, kind) >= int(_forge_rule().get("max_level", 3)):
		return Forge.MAX
	if upgrade_level(unit_id, kind) >= forge_cap():
		return Forge.LEVEL_LOW
	if not forge_job.is_empty():
		return Forge.BUSY
	if not can_afford(forge_cost(unit_id, kind)):
		return Forge.NOT_ENOUGH
	return Forge.OK

## Pays now; the new level counts for every army of the empire when the job ends.
func start_forge(unit_id: String, kind: String) -> Forge:
	advance()
	var result := check_forge(unit_id, kind)
	if result != Forge.OK:
		return result
	var cost := forge_cost(unit_id, kind)
	for res in cost:
		resources[res] = float(resources.get(res, 0.0)) - float(cost[res])
	var t := now()
	forge_job = {"unit": unit_id, "kind": kind, "level": upgrade_level(unit_id, kind) + 1, "city": city["id"],
		"start": t, "finish": t + forge_seconds(unit_id, kind), "cost": cost}
	_dirty = true
	army_changed.emit()
	resources_changed.emit()
	return Forge.OK

func cancel_forge() -> bool:
	advance()
	if forge_job.is_empty():
		return false
	var i := city_index(forge_job["city"])
	if i >= 0:
		for res in forge_job.get("cost", {}):
			cities[i]["resources"][res] = float(cities[i]["resources"].get(res, 0.0)) + float(forge_job["cost"][res])
	forge_job = {}
	_dirty = true
	army_changed.emit()
	resources_changed.emit()
	return true

func forge_seconds_left() -> int:
	return 0 if forge_job.is_empty() else maxi(0, ceili(float(forge_job["finish"]) - now()))

func _finish_forge(t: float) -> void:
	if forge_job.is_empty() or float(forge_job["finish"]) > t:
		return
	var entry: Dictionary = upgrades.get(forge_job["unit"], {})
	entry[forge_job["kind"]] = int(forge_job["level"])
	upgrades[forge_job["unit"]] = entry
	var done := forge_job
	forge_job = {}
	_dirty = true
	forge_finished.emit(done)
	army_changed.emit()

# --- Ada abideleri: donations, blessings, imams --------------------------------

func _abide_state(island_id: String) -> Dictionary:
	if not abides.has(island_id):
		abides[island_id] = {"level": 1, "progress": 0.0, "active_until": 0.0, "ready_at": 0.0}
	return abides[island_id]

func abide_level(island_id := "") -> int:
	var id: String = city.get("island", "") if island_id == "" else island_id
	return int(abides.get(id, {}).get("level", 1))

func abide_progress(island_id := "") -> float:
	var id: String = city.get("island", "") if island_id == "" else island_id
	return float(abides.get(id, {}).get("progress", 0.0))

## Kereste still needed for the next level, 0 at the top.
func abide_next_need(island_id := "") -> int:
	var table: Array = GameData.abides.get("donation", [])
	var level := abide_level(island_id)
	return int(table[level - 1]) if level - 1 < table.size() else 0

## The blessing's strength at the monument's level.
func abide_value(island_id := "") -> float:
	var id: String = city.get("island", "") if island_id == "" else island_id
	var def := GameData.island_abide(id)
	var values: Array = def.get("values", [0])
	return float(values[clampi(abide_level(id) - 1, 0, values.size() - 1)])

func abide_hours(island_id := "") -> float:
	var id: String = city.get("island", "") if island_id == "" else island_id
	var hours: Array = GameData.island_abide(id).get("hours", [4])
	return float(hours[clampi(abide_level(id) - 1, 0, hours.size() - 1)])

func abide_active_left(island_id := "") -> int:
	var id: String = city.get("island", "") if island_id == "" else island_id
	return maxi(0, ceili(float(abides.get(id, {}).get("active_until", 0.0)) - now()))

func abide_ready_left(island_id := "") -> int:
	var id: String = city.get("island", "") if island_id == "" else island_id
	return maxi(0, ceili(float(abides.get(id, {}).get("ready_at", 0.0)) - now()))

func _abide_active_at(island_id: String, t: float) -> bool:
	return t < float(abides.get(island_id, {}).get("active_until", 0.0))

## Percent of the rest time the current city's imams save.
func imam_cut_pct() -> float:
	var rule: Dictionary = GameData.abides.get("imam", {})
	return minf(int(workers.get("imam", 0)) * float(rule.get("cooldown_cut_pct", 1)), float(rule.get("max_cut_pct", 50)))

func abide_cooldown_seconds() -> int:
	var hours := float(GameData.island_abide(city.get("island", "")).get("cooldown_hours", 72))
	return roundi(hours * 3600.0 * (1.0 - imam_cut_pct() / 100.0))

## Gives kereste to the monument on the current city's island.
func donate_abide(amount_wanted: int) -> int:
	advance()
	if abide_next_need() == 0:
		return 0
	var given := mini(amount_wanted, amount("kereste"))
	if given <= 0:
		return 0
	resources["kereste"] -= given
	_add_abide_progress(city.get("island", ""), given)
	_dirty = true
	resources_changed.emit()
	return given

func _add_abide_progress(island_id: String, value: float) -> void:
	var st := _abide_state(island_id)
	st["progress"] = float(st["progress"]) + value
	var leveled := false
	while abide_next_need(island_id) > 0 and float(st["progress"]) >= abide_next_need(island_id):
		st["progress"] = float(st["progress"]) - abide_next_need(island_id)
		st["level"] = int(st["level"]) + 1
		leveled = true
	if abide_next_need(island_id) == 0:
		st["progress"] = 0.0
	if leveled:
		abide_changed.emit(island_id)

func check_abide() -> Abide:
	if building_level("cami") < 1:
		return Abide.NO_CAMI
	var id: String = city.get("island", "")
	if abide_active_left(id) > 0:
		return Abide.ACTIVE
	if abide_ready_left(id) > 0:
		return Abide.RESTING
	return Abide.OK

## The current city's Cami calls the island monument's blessing for every city on the island.
func activate_abide() -> Abide:
	advance()
	var result := check_abide()
	if result != Abide.OK:
		return result
	var st := _abide_state(city.get("island", ""))
	var t := now()
	st["active_until"] = t + abide_hours() * 3600.0
	st["ready_at"] = t + abide_cooldown_seconds()
	_dirty = true
	abide_changed.emit(city.get("island", ""))
	resources_changed.emit()
	return Abide.OK

## Blessing of the current city's island monument for one bonus key.
func _abide_bonus(key: String) -> float:
	var id: String = city.get("island", "")
	if GameData.island_abide(id).get("key", "") != key or not _abide_active_at(id, clock()):
		return 0.0
	return abide_value(id)

# --- Korsan Kalesi: cruises, crew, raids on rival captains, seasons ----------

## Highest Korsan Kalesi level in the empire; crew cap and speed follow it.
func pirate_level() -> int:
	var best := 0
	for i in range(cities.size()):
		best = maxi(best, building_level("korsan_kalesi", i))
	return best

func _pirate_rule(key: String) -> Dictionary:
	return GameData.piracy.get(key, {})

func pirate_points() -> int:
	return floori(float(pirate.get("points", 0.0)))

## Crew at home, counting conversions finished by now.
func pirate_crew() -> int:
	var conv: Dictionary = pirate.get("convert", {})
	return int(pirate.get("crew", 0)) + (_convert_done(conv, now()) if not conv.is_empty() else 0)

func crew_cap() -> int:
	return int(GameData.effect("korsan_kalesi", "crew_cap", pirate_level()))

## Crew at home, at sea and still in training: what the cap counts.
func crew_total() -> int:
	return int(pirate.get("crew", 0)) + int(pirate.get("convert", {}).get("count", 0)) + int(pirate.get("raid", {}).get("crew", 0))

func crew_seconds() -> float:
	var rule := _pirate_rule("crew")
	var faster := float(rule.get("faster_per_level_pct", 2)) / 100.0 * maxi(0, pirate_level() - 1)
	return float(rule.get("seconds", 60)) * maxf(float(rule.get("fastest_pct", 30)) / 100.0, 1.0 - faster)

func season_end() -> float:
	return float(pirate.get("season_start", created_at)) + float(GameData.piracy.get("season_days", 7)) * 86400.0

func _convert_done(conv: Dictionary, t: float) -> int:
	return clampi(floori((t - float(conv["start"])) / float(conv["per"])), 0, int(conv["count"]))

func check_cruise(cruise_id: String) -> Pirate:
	var c := GameData.cruise(cruise_id)
	if c.is_empty():
		return Pirate.UNKNOWN
	if building_level("korsan_kalesi") < 1:
		return Pirate.NO_FORTRESS
	if pirate_level() < int(c.get("level", 1)):
		return Pirate.LEVEL_LOW
	if not pirate.get("cruise", {}).is_empty():
		return Pirate.BUSY
	if siege.port_shut():
		return Pirate.PORT_SHUT
	if not can_afford(c.get("cost", {})):
		return Pirate.NOT_ENOUGH
	return Pirate.OK

func start_cruise(cruise_id: String) -> Pirate:
	advance()
	var result := check_cruise(cruise_id)
	if result != Pirate.OK:
		return result
	var c := GameData.cruise(cruise_id)
	for res in c.get("cost", {}):
		resources[res] = float(resources.get(res, 0.0)) - float(c["cost"][res])
	var t := now()
	pirate["cruise"] = {"id": cruise_id, "city": city["id"], "start": t, "finish": t + float(c["seconds"])}
	_pirate_touch()
	resources_changed.emit()
	return Pirate.OK

func cruise_seconds_left() -> int:
	var cr: Dictionary = pirate.get("cruise", {})
	return 0 if cr.is_empty() else maxi(0, ceili(float(cr["finish"]) - now()))

func check_convert(n: int) -> Pirate:
	if building_level("korsan_kalesi") < 1:
		return Pirate.NO_FORTRESS
	if n < 1:
		return Pirate.BAD_COUNT
	if not pirate.get("convert", {}).is_empty():
		return Pirate.BUSY
	if crew_total() + n > crew_cap():
		return Pirate.FULL
	if pirate_points() < n * int(_pirate_rule("crew").get("point_cost", 6)):
		return Pirate.NOT_ENOUGH
	return Pirate.OK

## Most crew the points and the cap allow right now.
func max_convert() -> int:
	var by_points := pirate_points() / maxi(1, int(_pirate_rule("crew").get("point_cost", 6)))
	return maxi(0, mini(by_points, crew_cap() - crew_total()))

## Turns korsan puanı into crew; one sailor joins every crew_seconds().
func start_convert(n: int) -> Pirate:
	advance()
	var result := check_convert(n)
	if result != Pirate.OK:
		return result
	pirate["points"] = float(pirate.get("points", 0.0)) - n * int(_pirate_rule("crew").get("point_cost", 6))
	pirate["convert"] = {"count": n, "start": now(), "per": crew_seconds()}
	_pirate_touch()
	return Pirate.OK

## Stops the batch: sailors already trained stay, the rest give their points back.
func cancel_convert() -> bool:
	advance()
	if pirate.get("convert", {}).is_empty():
		return false
	_settle_convert(now())
	var conv: Dictionary = pirate.get("convert", {})
	if not conv.is_empty():
		pirate["points"] = float(pirate.get("points", 0.0)) + int(conv["count"]) * int(_pirate_rule("crew").get("point_cost", 6))
		pirate["convert"] = {}
	_pirate_touch()
	return true

func _settle_convert(t: float) -> void:
	var conv: Dictionary = pirate.get("convert", {})
	if conv.is_empty():
		return
	var done := _convert_done(conv, t)
	pirate["crew"] = int(pirate.get("crew", 0)) + done
	conv["count"] = int(conv["count"]) - done
	conv["start"] = float(conv["start"]) + done * float(conv["per"])
	if int(conv["count"]) <= 0:
		pirate["convert"] = {}

## A rival captain as he stands at time t (default now).
func captain_state(captain_id: String, t := -1.0) -> Dictionary:
	var at := now() if t < 0.0 else t
	var def := GameData.captain(captain_id)
	if def.is_empty():
		return {}
	var hours := maxf(0.0, at - float(pirate.get("season_start", created_at))) / 3600.0
	var hurt: Dictionary = pirate.get("captains", {}).get(captain_id, {})
	return {
		"id": captain_id, "name": def["name"],
		"points": maxf(0.0, float(def["points"]) + float(def["per_hour"]) * hours - float(hurt.get("stolen", 0.0))),
		"crew": maxf(3.0, float(def["crew"]) + float(def["crew_per_hour"]) * hours - float(hurt.get("lost", 0.0))),
	}

func _hurt_captain(captain_id: String, key: String, value: float) -> void:
	var all: Dictionary = pirate.get("captains", {})
	var hurt: Dictionary = all.get(captain_id, {})
	hurt[key] = float(hurt.get(key, 0.0)) + value
	all[captain_id] = hurt
	pirate["captains"] = all

## Season table, best first: [{"id", "name", "points", "player"}].
func pirate_ranking(t := -1.0) -> Array:
	var rows: Array = []
	for def in GameData.piracy.get("captains", []):
		var s := captain_state(def["id"], t)
		rows.append({"id": def["id"], "name": def["name"], "points": floori(s["points"]), "player": false})
	rows.append({"id": "", "name": city_name_for_rank(), "points": pirate_points(), "player": true})
	rows.sort_custom(func(a, b): return a["points"] > b["points"] or (a["points"] == b["points"] and a["player"]))
	return rows

func city_name_for_rank() -> String:
	return "%s (sen)" % (cities[0]["name"] if not cities.is_empty() else "Payitaht")

func pirate_rank(t := -1.0) -> int:
	var rows := pirate_ranking(t)
	for i in range(rows.size()):
		if rows[i]["player"]:
			return i + 1
	return rows.size()

func raid_cooldown_left(captain_id: String) -> int:
	return maxi(0, ceili(float(pirate.get("cooldowns", {}).get(captain_id, 0.0)) - now()))

func check_pirate_raid(captain_id: String) -> Pirate:
	if GameData.captain(captain_id).is_empty():
		return Pirate.UNKNOWN
	if building_level("korsan_kalesi") < 1:
		return Pirate.NO_FORTRESS
	if pirate_level() < int(_pirate_rule("raid").get("min_level", 3)):
		return Pirate.LEVEL_LOW
	if not pirate.get("raid", {}).is_empty():
		return Pirate.BUSY
	if siege.port_shut():
		return Pirate.PORT_SHUT
	if raid_cooldown_left(captain_id) > 0:
		return Pirate.COOLDOWN
	if pirate_crew() < 1:
		return Pirate.NO_CREW
	return Pirate.OK

## The whole crew at home sails against a rival captain to take his points.
func send_pirate_raid(captain_id: String) -> Pirate:
	advance()
	var result := check_pirate_raid(captain_id)
	if result != Pirate.OK:
		return result
	_settle_convert(now())
	var t := now()
	pirate["raid"] = {"captain": captain_id, "crew": int(pirate["crew"]), "start": t,
		"arrive": t + float(_pirate_rule("raid").get("seconds", 900))}
	pirate["crew"] = 0
	_drop_shield()
	_pirate_touch()
	return Pirate.OK

func pirate_raid_seconds_left() -> int:
	var r: Dictionary = pirate.get("raid", {})
	return 0 if r.is_empty() else maxi(0, ceili(float(r["arrive"]) - now()))

func _pirate_rng(tag: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%s:%d" % [tag, created_at, _next_id])
	return rng

## Times of the next piracy events, for advance().
func _pirate_next_event(t: float) -> float:
	if realm.resting():
		return INF
	var next := INF
	if not pirate.get("cruise", {}).is_empty():
		next = minf(next, float(pirate["cruise"]["finish"]))
	var conv: Dictionary = pirate.get("convert", {})
	if not conv.is_empty():
		next = minf(next, float(conv["start"]) + int(conv["count"]) * float(conv["per"]))
	if not pirate.get("raid", {}).is_empty():
		next = minf(next, float(pirate["raid"]["arrive"]))
	if pirate_level() > 0:
		if float(pirate.get("next_attack", 0.0)) > 0.0:
			next = minf(next, float(pirate["next_attack"]))
		next = minf(next, season_end())
	return maxf(next, t)

func _process_piracy(t: float) -> void:
	if realm.resting():
		return
	var changed := false
	if pirate_level() > 0 and float(pirate.get("season_start", 0.0)) <= 0.0:
		pirate["season_start"] = t
	while pirate_level() > 0 and t >= season_end():
		_end_season(season_end())
		changed = true
	var cr: Dictionary = pirate.get("cruise", {})
	if not cr.is_empty() and float(cr["finish"]) <= t:
		_finish_cruise(cr)
		changed = true
	var conv: Dictionary = pirate.get("convert", {})
	if not conv.is_empty() and float(conv["start"]) + int(conv["count"]) * float(conv["per"]) <= t:
		_settle_convert(t)
		changed = true
	var raid: Dictionary = pirate.get("raid", {})
	if not raid.is_empty() and float(raid["arrive"]) <= t:
		_resolve_pirate_raid(raid)
		changed = true
	if pirate_level() > 0:
		var at := float(pirate.get("next_attack", 0.0))
		if at <= 0.0:
			_schedule_pirate_attack(t)
			changed = true
		elif at <= t:
			_resolve_pirate_attack(at)
			_schedule_pirate_attack(at)
			changed = true
	if changed:
		_pirate_touch()

func _finish_cruise(cr: Dictionary) -> void:
	var c := GameData.cruise(cr["id"])
	pirate["cruise"] = {}
	pirate["points"] = float(pirate.get("points", 0.0)) + float(c.get("points", 0))
	var i := city_index(cr["city"])
	if i < 0:
		i = 0
	var keep := current
	current = i
	var cap := storage_cap()
	for res in c.get("loot", {}):
		var value: float = float(resources.get(res, 0.0)) + float(c["loot"][res])
		resources[res] = value if res == "akce" else minf(value, maxf(cap, float(resources.get(res, 0.0))))
	current = keep
	cruise_finished.emit(c)
	resources_changed.emit()

func _resolve_pirate_raid(raid: Dictionary) -> void:
	var t := float(raid["arrive"])
	var rule := _pirate_rule("raid")
	var foe := captain_state(raid["captain"], t)
	var rng := _pirate_rng("raid:" + String(raid["captain"]))
	var luck := float(rule.get("luck", 0.2))
	var mine := int(raid["crew"]) * (1.0 + luck * (rng.randf() * 2.0 - 1.0))
	var theirs := float(foe["crew"]) * (1.0 + luck * (rng.randf() * 2.0 - 1.0))
	var won := mine > theirs
	var stolen := 0
	var lost := 0
	if won:
		var pct := clampf(float(rule.get("steal_base", 0.08)) + float(rule.get("steal_per_ratio", 0.04)) * (mine / maxf(theirs, 1.0) - 1.0),
			float(rule.get("steal_min", 0.05)), float(rule.get("steal_max", 0.2)))
		stolen = floori(float(foe["points"]) * pct)
		lost = ceili(int(raid["crew"]) * float(rule.get("win_loss", 0.1)))
		_hurt_captain(raid["captain"], "stolen", stolen)
		_hurt_captain(raid["captain"], "lost", float(foe["crew"]) * float(rule.get("target_loss", 0.2)))
	else:
		lost = ceili(int(raid["crew"]) * float(rule.get("lose_loss", 0.35)))
		_hurt_captain(raid["captain"], "lost", float(foe["crew"]) * 0.05)
	pirate["points"] = float(pirate.get("points", 0.0)) + stolen
	pirate["crew"] = int(pirate.get("crew", 0)) + int(raid["crew"]) - lost
	pirate["raid"] = {}
	var cd: Dictionary = pirate.get("cooldowns", {})
	cd[raid["captain"]] = t + float(rule.get("cooldown_hours", 2)) * 3600.0
	pirate["cooldowns"] = cd
	_add_report(_new_report("pirate_raid", t, {
		"target": foe["name"], "from": "Korsan Kalesi", "won": won, "crew_sent": int(raid["crew"]),
		"crew_lost": lost, "enemy_crew": roundi(float(foe["crew"])), "stolen": stolen,
	}))

func _schedule_pirate_attack(t: float) -> void:
	var rule := _pirate_rule("attacks")
	var rng := _pirate_rng("attack")
	pirate["next_attack"] = t + rng.randf_range(float(rule.get("every_hours_min", 8)), float(rule.get("every_hours_max", 14))) * 3600.0
	pirate["attacker"] = GameData.piracy.get("captains", [])[rng.randi() % maxi(1, GameData.piracy.get("captains", []).size())]["id"]

## A rival captain comes for the player's points; the crew at home defends them.
func _resolve_pirate_attack(t: float) -> void:
	var rule := _pirate_rule("attacks")
	if shielded() or float(pirate.get("points", 0.0)) < float(rule.get("min_points", 30)):
		return
	_settle_convert(t)
	var foe := captain_state(String(pirate.get("attacker", "")), t)
	if foe.is_empty():
		return
	var rng := _pirate_rng("defend")
	var luck := float(_pirate_rule("raid").get("luck", 0.2))
	var crew := int(pirate.get("crew", 0))
	# The attacker sends a part of his crew, so a strong home crew can hold.
	var theirs := float(foe["crew"]) * rng.randf_range(0.3, 0.7)
	var mine := crew * (1.0 + luck * (rng.randf() * 2.0 - 1.0))
	var won := mine >= theirs
	var stolen := 0
	var lost := 0
	if won:
		lost = ceili(crew * float(rule.get("win_loss", 0.08)))
		_hurt_captain(foe["id"], "lost", theirs * 0.5)
	else:
		stolen = floori(float(pirate["points"]) * float(rule.get("steal", 0.1)))
		lost = ceili(crew * float(rule.get("lose_loss", 0.2)))
		_hurt_captain(foe["id"], "stolen", -stolen)
	pirate["points"] = float(pirate["points"]) - stolen
	pirate["crew"] = crew - lost
	_add_report(_new_report("pirate_defense", t, {
		"target": foe["name"], "from": "Korsan Kalesi", "won": won, "crew_home": crew,
		"crew_lost": lost, "enemy_crew": roundi(theirs), "stolen": stolen,
	}))

## Pays the season reward to the capital and starts a new season.
func _end_season(t: float) -> void:
	var rank := pirate_rank(t)
	var points := pirate_points()
	var reward := {}
	if points > 0:
		for r in GameData.piracy.get("rewards", []):
			if rank <= int(r["rank"]):
				reward = r["reward"]
				break
	for res in reward:
		cities[0]["resources"][res] = float(cities[0]["resources"].get(res, 0.0)) + float(reward[res])
	var season := int(pirate.get("season", 1))
	var text := "Korsanlık sezonu %d bitti. %d korsan puanıyla %d. sıradasın." % [season, points, rank]
	text += (" Ödülün %s hazinesine kondu." % cities[0]["name"]) if not reward.is_empty() else " Bu sezon ödül çıkmadı."
	_add_report(_new_report("letter", t, {"from": "Kaptan-ı Derya", "title": "Korsanlık sezonu %d sonucu" % season,
		"text": text, "won": not reward.is_empty(), "reward": reward}))
	pirate["points"] = 0.0
	pirate["captains"] = {}
	pirate["cooldowns"] = {}
	pirate["season"] = season + 1
	pirate["season_start"] = t

func _pirate_touch() -> void:
	_dirty = true
	pirate_changed.emit()

# --- Reports and letters -------------------------------------------------------

func _new_report(kind: String, t: float, fields: Dictionary) -> Dictionary:
	var r := {"id": "r_%d" % _next_id, "time": t, "kind": kind, "read": false}
	_next_id += 1
	r.merge(fields)
	return r

func _add_report(report: Dictionary) -> void:
	pashas.saw(report)
	var advisor := "reisulkuttap" if report.get("kind", "") in ["letter", "spy"] else "serasker"
	add_news(advisor, _report_news(report), float(report.get("time", now())))
	reports.push_front(report)
	while reports.size() > MAX_REPORTS:
		reports.pop_back()
	_dirty = true
	report_added.emit(report)
	reports_changed.emit()

func _report_news(r: Dictionary) -> String:
	match r.get("kind", "raid"):
		"letter":
			return "Mektup geldi: %s" % r.get("title", "")
		"spy":
			return ("Hafiye haberi: %s" if r["won"] else "Hafiyemiz yakalandı: %s") % r.get("target", "")
		"defense":
			if r.get("mode", "") == "rising":
				return ("%s: garnizon isyanı bastırdı." if r["won"] else "%s isyanla elinden çıktı!") % r.get("target", "")
			if r.get("mode", "") == "blockade":
				return ("%s limanı ablukayı kırdı." if r["won"] else "%s limanı abluka altında!") % r.get("target", "")
			return ("%s saldırıyı püskürttü." if r["won"] else "%s işgal edildi!" if r.get("mode", "") == "occupy" else "%s yağmalandı!") % r.get("target", "")
		"pirate_raid":
			return ("Korsan baskını kazanıldı: %s" if r["won"] else "Korsan baskını kaybedildi: %s") % r.get("target", "")
		"pirate_defense":
			return ("Korsan Kalesi savunuldu." if r["won"] else "Korsan Kalesi yağmalandı!")
	if r.get("mode", "") == "revolt":
		return ("%s ayaklandı ve kurtuldu!" if r["won"] else "%s: ayaklanma bastırıldı.") % r.get("target", "")
	if r.get("mode", "") == "harbour":
		return ("%s limanı kurtarıldı!" if r["won"] else "%s: donanma ablukayı yaramadı.") % r.get("target", "")
	if r.get("mode", "") == "hisar":
		return ("%s alındı!" if r.get("taken", false) else "%s: akının surları dövdü." if r["won"] else "%s: akın geri püskürtüldü.") % r.get("target", "")
	if r.get("mode", "") == "devriye":
		return ("Devriye: %s yenildi!" if r["won"] else "Devriye: %s kaçtı.") % r.get("target", "")
	if r.get("mode", "") == "fetih":
		return ("Fetih seferi: %s düştü!" if r["won"] else "Fetih seferi: %s dayandı.") % r.get("target", "")
	if r.get("mode", "") == "blockade":
		return ("Abluka kuruldu: %s" if r["won"] else "Abluka kırıldı: %s") % r.get("target", "")
	return ("Zafer: %s" if r["won"] else "Yenilgi: %s") % r.get("target", "")

func _city_name(city_id: String) -> String:
	var i := city_index(city_id)
	return cities[i]["name"] if i >= 0 else ""

# --- Profile -----------------------------------------------------------------

func _default_profile() -> Dictionary:
	return {"tugra": 20, "reward_level": 1, "ledger_until": 0, "berat_until": 0, "boosts": {}, "vip_points": 0, "tugra_log": [], "ornaments": [], "ornament": "",
		"name": "Bey", "flag": 0, "emblem": "hilal", "intro": false, "notify": {"build": true, "attack": true, "daily": true}}

## The name as it is kept (core/isim.gd), "" when not allowed.
func _clean_name(text: String) -> String:
	return Isim.clean(text, NAME_MIN, NAME_MAX)

const NAME_RULE := "Ad %d–%d işaret olsun: harf, rakam, boşluk, - ' ve . olur; en az bir harf ister." % [NAME_MIN, NAME_MAX]

## Does another town of the player carry this name, or one that looks the same?
func name_taken(text: String, but := -1) -> bool:
	return range(cities.size()).any(func(i): return i != but and Isim.key(cities[i]["name"]) == Isim.key(text))

## Towns of old saves whose name cannot be read, or looks like another's, get one that can.
func _mend_names() -> void:
	for i in cities.size():
		var good := Isim.mend(cities[i]["name"], NAME_MIN, NAME_MAX, GameData.world.get("home_city", "Payitaht") if i == 0 else "Sancak")
		var name_ := good
		var n := 2
		while range(i).any(func(j): return Isim.key(cities[j]["name"]) == Isim.key(name_)):
			name_ = "%s %d" % [good.left(NAME_MAX - 3), n]
			n += 1
		cities[i]["name"] = name_

func set_player_name(text: String) -> bool:
	var t := _clean_name(text)
	if t == "":
		return false
	profile["name"] = t
	_dirty = true
	profile_changed.emit()
	return true

func rename_city(index: int, text: String) -> bool:
	var t := _clean_name(text)
	if t == "" or index < 0 or index >= cities.size():
		return false
	if name_taken(t, index):
		return false
	cities[index]["name"] = t
	_dirty = true
	profile_changed.emit()
	city_renamed.emit(index)
	return true

## The sancak that flies over the player's city: his own, or the occupier's while
## another player holds it.
func city_banner(index := -1) -> Dictionary:
	var holder := holder_of(current if index < 0 else index)
	return banner_of(holder) if holder != "" else my_banner()

## The player's name with the title he wears.
func full_name() -> String:
	var name_ := String(profile.get("name", "Sen"))
	return "%s %s" % [realm.title(), name_] if realm.title() != "" else name_

func my_banner() -> Dictionary:
	return {"color": flag_color(), "emblem": OwnArma.ID if own_arma() else String(profile.get("emblem", "hilal"))}

## The Hünkâr Beratı lets a ruler fly a picture of his own. Without the berat it
## is kept, and the painted arma he chose before flies in its place.
func own_arma() -> bool:
	return bool(profile.get("own_arma", false)) and berat_active() and OwnArma.texture() != null

## "" when the picture is on the sancak, else why not.
func set_own_arma(bytes: PackedByteArray) -> String:
	if not berat_active():
		return "Kendi sancağını yüklemek için Hünkâr Beratı gerekir"
	if not OwnArma.keep(bytes):
		return "Bu resim açılamadı. PNG, JPG ya da WebP seç"
	profile["own_arma"] = true
	_dirty = true
	profile_changed.emit()
	return ""

func drop_own_arma() -> void:
	OwnArma.drop()
	profile["own_arma"] = false
	_dirty = true
	profile_changed.emit()

# --- The Vezir's first lesson (scripts/ui/tutor.gd) ----------------------------

const TUTOR_GIFT := {"akce": 250, "kereste": 200, "mermer": 60}

## The step of the lesson, or -1 when there is none to give.
func tutor_step() -> int:
	return int(profile.get("tutor", -1))

func set_tutor(step: int) -> void:
	profile["tutor"] = step
	_dirty = true

func finish_tutor(gift: bool) -> void:
	if tutor_step() >= 0 and gift and int(stats.get("tutor", 0)) == 0:
		stats["tutor"] = 1
		for res in TUTOR_GIFT:
			resources[res] = float(resources.get(res, 0.0)) + float(TUTOR_GIFT[res])
		resources_changed.emit()
	set_tutor(-1)

# --- The Sultan's protection ---------------------------------------------------

## A young state is under the Sultan's protection: nobody attacks it until its
## Divan has grown, it founds a second city, or it draws the sword itself.
func shielded() -> bool:
	return int(stats.get("shield_off", 0)) == 0 and cities.size() == 1 \
		and building_level("divan", 0) < shield_divan()

func shield_divan() -> int:
	return int(GameData.army.get("ai", {}).get("shield_divan", 8))

## Would the next level ordered for this plot (after those at work and in line) end the protection?
func ends_shield(plot_id: String) -> bool:
	return shielded() and building_of(plot_id) == "divan" \
		and level_of(plot_id) + (0 if job_for(plot_id).is_empty() else 1) + realm.planned_levels(plot_id) + 1 == shield_divan()

## The protection ended with the Divan and nobody has told the player yet.
func shield_word_due() -> bool:
	return int(stats.get("shield_word", 0)) == 1

func shield_word_said() -> void:
	stats.erase("shield_word")
	_dirty = true

## He attacked: the protection is gone for good.
func _drop_shield() -> void:
	if shielded():
		stats["shield_off"] = 1
		_dirty = true
		shield_changed.emit()
	else:
		stats["shield_off"] = 1

## Who occupies this city of the player, or "".
func holder_of(index: int) -> String:
	return siege.holder(Siege.TOWN, index) if index >= 0 else ""

func set_holder(index: int, owner: String, until: float) -> void:
	_server_hold(index, Siege.TOWN, owner, until)

## The same for a port that another player blockades.
func set_port_holder(index: int, owner: String, until: float) -> void:
	_server_hold(index, Siege.PORT, owner, until)

func _server_hold(index: int, side: String, owner: String, until: float) -> void:
	if index < 0 or index >= cities.size() or (cities[index].get(side + "_by", "") == owner and (owner == "" or float(cities[index].get(side + "_until", 0.0)) == until)):
		return
	if owner != "":
		siege.seize(index, side, owner, {}, 1, now(), until)
	elif siege.from_server(side, index):
		siege.release(index, side)

func set_flag(index: int) -> void:
	profile["flag"] = clampi(index, 0, FLAG_COLORS.size() - 1)
	_dirty = true
	profile_changed.emit()

func set_emblem(id: String) -> void:
	if id in EMBLEMS:
		profile["emblem"] = id
		profile["own_arma"] = false
		_dirty = true
		profile_changed.emit()

## Points (score total) a player needs to reach a level; level 1 starts at 0.
static func level_points(level: int) -> int:
	return 0 if level <= 1 else roundi(80.0 * pow(level - 1, 1.6))

## The player's level from the score: {"level", "have", "need", "progress" 0..1}.
func player_level() -> Dictionary:
	var total := int(score()["total"])
	var level := 1
	while total >= level_points(level + 1) and level < 99:
		level += 1
	var lo := level_points(level)
	var hi := level_points(level + 1)
	return {"level": level, "have": total, "need": hi, "progress": clampf(float(total - lo) / maxf(1.0, float(hi - lo)), 0.0, 1.0)}

# Local playtest currency only. Real purchases require server-side entitlements.
const TUGRA_PER_LEVEL := 2
const LEDGER_COST := 20
const LEDGER_SECONDS := 7 * 86400

func pending_tugra() -> int:
	return maxi(0, int(player_level()["level"]) - int(profile["reward_level"])) * TUGRA_PER_LEVEL

## The Divan Defteri is open: bought alone, part of the Berat, or kept for good at the top rank.
func ledger_active() -> bool:
	return int(profile["ledger_until"]) > now() or berat_active() or vip_rank() >= VIP_RANKS.size() - 1

func claim_level_reward() -> bool:
	var reward := pending_tugra()
	if reward == 0:
		return false
	var old := profile.duplicate(true)
	profile["reward_level"] = int(player_level()["level"])
	_earn(reward, "Seviye ödülü")
	return _commit_wallet(old)

func activate_ledger() -> bool:
	if ledger_active() or int(profile["tugra"]) < LEDGER_COST:
		return false
	return buy("ledger_7") == ""

# --- VIP: Tuğra, Hünkâr Beratı, fermanlar, hızlandırma, sadakat rütbesi ---------
#
# Everything sold for Tuğra, with its price. supabase/migrations/0003_wallet.sql holds the
# same prices: the server charges by item, never by a price the phone sends
# (tests/vip_smoke.gd checks the two lists agree).
const SHOP := {
	"berat_7": {"cost": 40, "days": 7, "name": "Hünkâr Beratı · 7 gün"},
	"berat_30": {"cost": 140, "days": 30, "name": "Hünkâr Beratı · 30 gün"},
	"ledger_7": {"cost": 20, "days": 7, "name": "Divan Defteri · 7 gün"},
	"ferman_kereste": {"cost": 10, "days": 7, "name": "Orman Fermanı"},
	"ferman_mermer": {"cost": 10, "days": 7, "name": "Taşçı Fermanı"},
	"ferman_luks": {"cost": 10, "days": 7, "name": "Kervan Fermanı"},
	"ferman_akce": {"cost": 10, "days": 7, "name": "Hazine Fermanı"},
	"fener": {"cost": 40, "days": 14, "name": "Deniz Feneri · 14 gün"},
	"takas": {"cost": 5, "days": 1, "name": "Sarraf takası"},
	# Ornaments of the feasts: sold while the feast lasts, kept for good (data/ornaments.json).
	"sus_kis": {"cost": 80, "days": 0, "name": "Kış Şehri"},
	"sus_fetih": {"cost": 80, "days": 0, "name": "Altın Otağ"},
}
## Production fermans: +25 % of one kind for seven days.
const FERMANS := {
	"kereste": {"bonus": "wood_pct", "pct": 25.0, "icon": "kereste", "text": "Kereste üretimi"},
	"mermer": {"bonus": "marble_pct", "pct": 25.0, "icon": "mermer", "text": "Mermer üretimi"},
	"luks": {"bonus": "lux_pct", "pct": 25.0, "icon": "kahve", "text": "Kahve, çini ve güherçile üretimi"},
	"akce": {"bonus": "tax_pct", "pct": 25.0, "icon": "akce", "text": "Vergi geliri (akçe)"},
}
## While the Berat lasts: one more builder in every city, these bonuses and the Defter.
const BERAT_BONUS := {"site_pct": 10.0, "tax_pct": 10.0, "safe_pct": 25.0, "build_time_pct": -10.0}
## Loyalty: every Tuğra spent is a point; ranks give lasting perks.
const VIP_RANKS := [
	{"name": "Halk", "points": 0, "perk": "Tuğra harcadıkça rütben yükselir."},
	{"name": "Ağa", "points": 20, "perk": "Şehir başına 1 hediye kesesi daha birikir."},
	{"name": "Bey", "points": 80, "perk": "Depo koruması kalıcı olarak %10 artar."},
	{"name": "Paşa", "points": 200, "perk": "5 dakikadan kısa inşaatlar bedava biter."},
	{"name": "Vezir", "points": 450, "perk": "Günün sandığından 2 Tuğra fazla çıkar."},
	{"name": "Sadrazam", "points": 900, "perk": "Divan Defteri kalıcı olarak açık."},
]
const SPEEDUP_FREE_SECONDS := 300
const SPEEDUP_MINUTES_PER_TUGRA := 15
const SPEEDUP_MAX := 500
const CHEST_TUGRA := 2
const TUGRA_LOG_MAX := 30

func tugra() -> int:
	return int(profile.get("tugra", 0))

func berat_active() -> bool:
	return int(profile.get("berat_until", 0)) > clock()

## Long spans read in days: "6 gün 23 sa"; shorter ones as format_duration.
static func format_span(seconds: int) -> String:
	if seconds < 86400:
		return format_duration(seconds)
	var hours := (seconds % 86400) / 3600
	return "%d gün" % (seconds / 86400) + (" %d sa" % hours if hours > 0 else "")

## Seconds the Defter stays open; -1 when it is kept for good.
func ledger_left() -> int:
	if vip_rank() >= VIP_RANKS.size() - 1:
		return -1
	return maxi(0, maxi(int(profile["ledger_until"]), int(profile.get("berat_until", 0))) - int(now()))

func berat_left() -> int:
	return maxi(0, int(profile.get("berat_until", 0)) - int(now()))

func ferman_left(id: String) -> int:
	return maxi(0, int(profile.get("boosts", {}).get(id, 0)) - int(clock()))

func vip_points() -> int:
	return int(profile.get("vip_points", 0))

func vip_rank() -> int:
	var r := 0
	for i in range(VIP_RANKS.size()):
		if vip_points() >= int(VIP_RANKS[i]["points"]):
			r = i
	return r

func vip_rank_name() -> String:
	return VIP_RANKS[vip_rank()]["name"]

## Points still needed for the next rank, or 0 at the top.
func vip_next() -> int:
	var r := vip_rank()
	return 0 if r >= VIP_RANKS.size() - 1 else int(VIP_RANKS[r + 1]["points"]) - vip_points()

## Builders per city: one, two while the Berat lasts.
func queue_slots() -> int:
	return QUEUE_SLOTS + (1 if berat_active() else 0)

func gift_max() -> int:
	return GIFT_MAX + (1 if vip_rank() >= 1 else 0)

## Tuğra from the day's chest: more at the Vezir rank.
func chest_tugra() -> int:
	return CHEST_TUGRA + (2 if vip_rank() >= 4 else 0)

## What the Berat, the fermans and the rank add to one bonus key.
func vip_bonus(key: String) -> float:
	var total := 0.0
	if berat_active():
		total += float(BERAT_BONUS.get(key, 0.0))
	for id in FERMANS:
		if FERMANS[id]["bonus"] == key and ferman_left(id) > 0:
			total += float(FERMANS[id]["pct"])
	if key == "safe_pct" and vip_rank() >= 2:
		total += 10.0
	return total

## Tuğra to finish a job now: one per started quarter hour; 0 when free.
func speedup_cost(job: Dictionary) -> int:
	var left := seconds_left(job)
	if left <= 0:
		return 0
	if left <= SPEEDUP_FREE_SECONDS and (berat_active() or vip_rank() >= 3):
		return 0
	return clampi(ceili(left / (SPEEDUP_MINUTES_PER_TUGRA * 60.0)), 1, SPEEDUP_MAX)

## Why an item cannot be bought now, or "".
func shop_check(item: String) -> String:
	if not SHOP.has(item):
		return "Böyle bir şey satılmıyor."
	if item.begins_with("sus_"):
		var o := ornament_def(item.trim_prefix("sus_"))
		if owns_ornament(o["id"]):
			return "Bu süs zaten senin."
		if season().get("id", "") != o["season"]:
			return "Bu süs yalnız %s sürerken satılır." % Season.def(o["season"])["name"]
	if tugra() < int(SHOP[item]["cost"]):
		return "Yetersiz Tuğra: %d gerekiyor." % int(SHOP[item]["cost"])
	if item == "ledger_7" and ledger_active():
		return "Divan Defteri zaten açık."
	return ""

## Buys an item from SHOP with Tuğra. Time-limited items add to what is left.
## Returns "" or why not. (Online, scripts/net/vip.gd asks the server first.)
func buy(item: String) -> String:
	var err := shop_check(item)
	if err != "":
		return err
	var old := profile.duplicate(true)
	_spend(int(SHOP[item]["cost"]), SHOP[item]["name"])
	apply_item(item)
	return "" if _commit_wallet(old) else "Kayıt yazılamadı."

## What an item does once paid for (by this phone or by the server).
func apply_item(item: String) -> void:
	var seconds := int(SHOP[item]["days"]) * 86400
	var t := int(now())
	if item.begins_with("berat_"):
		profile["berat_until"] = maxi(int(profile["berat_until"]), t) + seconds
	elif item == "ledger_7":
		profile["ledger_until"] = maxi(int(profile["ledger_until"]), t) + seconds
	elif item.begins_with("ferman_"):
		var id := item.trim_prefix("ferman_")
		profile["boosts"][id] = maxi(int(profile["boosts"].get(id, 0)), t) + seconds
		_add_graft(float(_graft_rule("per_ferman")))
	elif item == "fener":
		realm.light(city["island"], seconds)
	elif item.begins_with("sus_"):
		give_ornament(item.trim_prefix("sus_"))
	resources_changed.emit()

## Finishes a building at once for Tuğra (or free, see speedup_cost).
func speed_up(plot_id: String) -> String:
	advance()
	var job := job_for(plot_id)
	if job.is_empty():
		return "Bu arsada süren bir inşaat yok."
	var cost := speedup_cost(job)
	if tugra() < cost:
		return "Yetersiz Tuğra: %d gerekiyor." % cost
	var old := profile.duplicate(true)
	if cost > 0:
		_spend(cost, "Hızlandırma · " + GameData.building_name(job["building"]))
	_add_graft(graft_of_haste(float(job["finish"]) - now()))
	job["finish"] = now()
	if not _commit_wallet(old):
		return "Kayıt yazılamadı."
	advance()
	return ""

# --- Ornaments of the feasts (data/ornaments.json, scripts/city_ornament.gd) -------------------

func ornament_def(id: String) -> Dictionary:
	for o in GameData.ornaments["list"]:
		if o["id"] == id:
			return o
	return {}

func owns_ornament(id: String) -> bool:
	return id in profile.get("ornaments", [])

## Bought or found in a chest: it is put up at once.
func give_ornament(id: String) -> void:
	if ornament_def(id).is_empty() or owns_ornament(id):
		return
	profile["ornaments"] = profile.get("ornaments", []) + [id]
	wear_ornament(id)

## "" takes it down. Only what is owned can be worn.
func wear_ornament(id: String) -> void:
	if id != "" and not owns_ornament(id):
		return
	profile["ornament"] = id
	_tried = ""
	_dirty = true
	profile_changed.emit()
	ornament_changed.emit()

var _tried := ""        # shown for a short while before it is bought; never saved

## The ornament that stands in the town now: the one being looked at, or the one worn.
func ornament() -> String:
	return _tried if _tried != "" else String(profile.get("ornament", ""))

func try_ornament(id: String) -> void:
	_tried = id if id == "" or not ornament_def(id).is_empty() else ""
	ornament_changed.emit()

## Ends a job now without charging (the server already took the Tuğra).
func finish_now(plot_id: String) -> void:
	var job := job_for(plot_id)
	if not job.is_empty():
		_add_graft(graft_of_haste(float(job["finish"]) - now()))
		job["finish"] = now()
		advance()

## Online: the server's wallet replaces the one on the phone.
func set_wallet(w: Dictionary) -> void:
	profile["tugra"] = maxi(0, int(w.get("tugra", tugra())))
	profile["vip_points"] = maxi(0, int(w.get("vip_points", vip_points())))
	profile["reward_level"] = clampi(int(w.get("reward_level", profile["reward_level"])), 1, 99)
	profile["berat_until"] = maxi(0, int(w.get("berat_until", 0)))
	profile["ledger_until"] = maxi(0, int(w.get("ledger_until", 0)))
	if typeof(w.get("boosts")) == TYPE_DICTIONARY:
		var b := {}
		for key in w["boosts"]:
			if FERMANS.has(key):
				b[key] = int(w["boosts"][key])
		profile["boosts"] = b
	if typeof(w.get("ornaments")) == TYPE_ARRAY:
		profile["ornaments"] = _known_ornaments(w["ornaments"])
		if not owns_ornament(String(profile.get("ornament", ""))):
			profile["ornament"] = ""
		ornament_changed.emit()
	_dirty = true
	profile_changed.emit()
	resources_changed.emit()

func _known_ornaments(list: Array) -> Array:
	return GameData.ornaments["list"].map(func(o): return o["id"]).filter(func(id): return id in list)

func _spend(amount: int, why: String) -> void:
	profile["tugra"] = tugra() - amount
	profile["vip_points"] = vip_points() + amount
	_log_tugra(-amount, why)

func _earn(amount: int, why: String) -> void:
	if amount <= 0:
		return
	profile["tugra"] = tugra() + amount
	_log_tugra(amount, why)
	_dirty = true
	profile_changed.emit()

func _log_tugra(amount: int, why: String) -> void:
	var lines: Array = profile["tugra_log"]
	lines.push_front({"at": int(now()), "amount": amount, "why": why})
	while lines.size() > TUGRA_LOG_MAX:
		lines.pop_back()

func _commit_wallet(old: Dictionary) -> bool:
	if not save_game():
		profile = old
		return false
	profile_changed.emit()
	return true

func flag_color() -> Color:
	return Color(FLAG_COLORS[int(profile.get("flag", 0))])

## Someone else's sancak: {"color", "emblem"}. Players pick theirs; every governor
## has a fixed one of his own, never the colour of this player.
func banner_of(owner: String) -> Dictionary:
	if owner == ME:
		return my_banner()
	var online := get_node_or_null("/root/Online")
	var set_by_player: Array = online.banner_of(owner) if online else []
	if not set_by_player.is_empty():
		return {"color": Color(FLAG_COLORS[clampi(set_by_player[0], 0, FLAG_COLORS.size() - 1)]),
			"emblem": set_by_player[1] if set_by_player[1] in EMBLEMS or String(set_by_player[1]).begins_with(OwnArma.PREFIX) else "hilal"}
	var h := absi(hash(owner))
	# Roof red and brown would be lost over the town; those are for players to choose.
	var pool := range(FLAG_COLORS.size()).filter(func(i): return i != int(profile.get("flag", 0)) and not i in [8, 11])
	return {"color": Color(FLAG_COLORS[pool[h % pool.size()]]), "emblem": EMBLEMS[(h / 7) % EMBLEMS.size()]}

func set_notify(key: String, on: bool) -> void:
	if profile.get("notify", {}).has(key):
		profile["notify"][key] = on
		_dirty = true

## Points like a ranking would count them: building levels, research and army size.
func score() -> Dictionary:
	var buildings := 0
	for c in cities:
		for plot_id in c["plots"]:
			buildings += int(c["plots"][plot_id]["level"])
	var research_points := 0
	for research_id in researched:
		research_points += int(GameData.research_def(research_id).get("cost", 0))
	var army := 0
	for c in cities:
		for unit_id in c.get("units", {}):
			army += int(c["units"][unit_id]) * int(GameData.unit(unit_id).get("people", 1))
	var out := {"buildings": buildings * 10, "research": research_points / 10, "army": army * 2, "cities": cities.size() * 100}
	out["total"] = out["buildings"] + out["research"] + out["army"] + out["cities"]
	return out

# --- Advisors --------------------------------------------------------------

## A line in an advisor's news, newest first. city: the city it is about, or -1.
## go = the page it is about (city_dialog.gd _advisor_go), or "".
func add_news(advisor: String, text: String, t := -1.0, city_i := -1, go := "") -> void:
	news.push_front({"advisor": advisor, "text": text, "time": now() if t < 0.0 else t, "read": false, "city": city_i})
	if go != "":
		news[0]["go"] = go
	while news.size() > MAX_NEWS:
		news.pop_back()
	_dirty = true
	news_changed.emit()

func news_of(advisor: String) -> Array:
	return news.filter(func(n): return n["advisor"] == advisor)

func unread_news(advisor: String) -> int:
	return news.filter(func(n): return n["advisor"] == advisor and not n.get("read", false)).size()

func mark_news_read(advisor: String) -> void:
	var changed := false
	for n in news:
		if n["advisor"] == advisor and not n.get("read", false):
			n["read"] = true
			changed = true
	if changed:
		_dirty = true
		news_changed.emit()

func _letter(sender: String, title: String, text: String, answers := "") -> void:
	var letter := {"from": sender, "title": title, "text": text, "won": true}
	if answers != "":
		letter["answers"] = answers
	_add_report(_new_report("letter", now(), letter))

const LETTER_MAX := 600
const LETTER_WAIT := 20.0   # a governor reads one letter at a time
const HARSH := ["savaş", "yağma", "teslim", "haraç", "yıkar", "yakar", "ordu", "boyun eğ", "kılıç", "saldır"]
const WARM := ["barış", "dost", "özür", "affet", "anlaşma", "kardeş", "sulh", "hediye"]
const TRADE := ["mal", "ticaret", "kereste", "mermer", "kahve", "çini", "güherçile", "pazar"]

## Writes to a governor of the game; he answers by his mood and the words used. Both letters
## stand in the private talks (core/sohbet.gd).
## Returns "" or why it could not be sent. Players get theirs through Social.mail_send.
func write_letter(owner: String, town: String, text: String, to := {}) -> String:
	text = Sohbet.clean(text.strip_edges().left(LETTER_MAX))
	if text == "":
		return "Mektup boş; önce iki satır yaz."
	for l in talk.data["letters"].get(owner, {}).get("lines", []):
		if l["me"] and absf(now() - float(l["at"])) < LETTER_WAIT:
			return "%s önceki mektubunu okuyor; az sonra yaz." % owner
	var low := text.to_lower()
	var said := func(words: Array) -> int: return words.filter(func(w): return low.contains(w)).size()
	var angry := grudge_left(owner) > 0
	var nameless := town == "" or town == owner      # met in the talk: his town is not known here
	var answer := "Selamınız baş üstüne. %s kapıları size kapalı değildir; bir ihtiyaç olursa yazınız." % ("Şehrimizin" if nameless else town)
	if said.call(HARSH) > said.call(WARM):
		answer = "Kılıç gölgesiyle korkan %s'de vali olmaz. Geleceğiniz varsa göreceğiniz de var." % ("bu şehir" if nameless else town) if not has_treaty(owner) \
			else "Dost bildiğimiz ağızdan bu sözler yakışmadı. Anlaşmamızın hatırına duymamış sayıyoruz."
	elif angry:
		answer = "Sözünüz tatlı, lakin yaramız taze. Bir hediyeniz gönlümüzü mürekkepten çabuk alır."
	elif has_treaty(owner):
		answer = "Dostluğunuz bize kale kadar kıymetli. Hattatlarımız size selam eder, soframızda yeriniz hazırdır."
	elif said.call(WARM) > 0:
		answer = "Sulh isteyene kapımız açık. Elçiniz kültür anlaşması getirirse mührümüzü basarız."
	elif said.call(TRADE) > 0:
		answer = "Tüccarlarımız Bedesten'de sizinkilerle buluşsun; iyi mala iyi akçe veririz."
	if to.is_empty():
		to = {"name": town, "owner": owner, "island": "", "id": "", "kind": "neighbor"}
	talk.keep(to, text, true, now())
	talk.keep(to, answer, false, now() + randf_range(3.0, 9.0))
	return ""

# --- Neighbours strike back ----------------------------------------------------

## Goods per kind that raiders cannot carry off from city `index`.
func safe_amount(index := -1) -> int:
	var i := current if index < 0 else index
	var safe := int(GameData.econ("safe_storage", 100)) + int(GameData.effect("ambar", "safe", building_level("ambar", i)))
	return roundi(safe * (1.0 + bonus("safe_pct") / 100.0))

func incoming_attacks() -> Array:
	return missions.filter(func(m): return m["kind"] == "attack_in")

## After a lost raid the governor gathers men and sails on the city that raided him.
## Returns the arrival time, or 0 when no attack was planned.
func _schedule_revenge(n: Dictionary, island_id: String, spot: String, city_id: String, t: float, answer_to := "raid") -> float:
	var owner: String = n.get("owner", "")
	var i := city_index(city_id)
	if owner == "" or i < 0 or allies.is_ally(owner) or incoming_attacks().any(func(m): return m["owner"] == owner):
		return 0.0
	if shielded():
		return 0.0
	if not stationed_at(island_id, spot).is_empty():
		# A blockaded or occupied town cannot send an army out.
		return 0.0
	var rule: Dictionary = GameData.army.get("ai", {}).get("revenge", {})
	var level := int(n.get("level", 1))
	var army := {}
	var galleys := {}
	var strength := _ai_base(island_id, level)
	for unit_id in strength["fleet"]:
		galleys[unit_id] = ceili(int(strength["fleet"][unit_id]) * float(rule.get("army_share", 0.6)))
	var goal := siege.goal_of(i, level, galleys, answer_to)
	# After a hold he comes only to hold; a young city is left in peace.
	if answer_to != "raid" and goal != answer_to:
		return 0.0
	var base: Dictionary = strength["units"]
	for unit_id in base:
		var count := ceili(int(base[unit_id]) * float(rule.get("army_share", 0.6)))
		if count > 0:
			army[unit_id] = count
	if army.is_empty():
		army["azap"] = 1
	var target: Dictionary = cities[i]
	var arrive := t + float(rule.get("delay_hours", 3)) * 3600.0 + travel_seconds(island_id, target["island"])
	missions.append({
		"id": "m_%d" % _next_id, "kind": "attack_in", "from": "", "owner": owner, "town": n.get("city", ""),
		"origin": island_id, "origin_spot": spot, "to": city_id, "island": target["island"], "spot": target["spot"],
		"goal": goal, "level": level, "fleet": galleys if goal == "blockade" else {},
		"units": army if goal != "blockade" else {}, "cargo": {}, "ships": 0, "depart": t, "arrive": arrive, "back": arrive, "phase": "out",
	})
	_next_id += 1
	forts.watch(missions[-1])
	arrive = float(missions[-1]["arrive"])
	_dirty = true
	missions_changed.emit()
	add_news("serasker", {"loot": "%s öç almak için %s şehrine asker topluyor.", "occupy": "%s, %s şehrini işgal etmek için ordu topluyor.",
		"blockade": "%s, %s limanını kapatmak için donanma hazırlıyor."}[goal] % [owner, target["name"]], t, i)
	attack_incoming.emit(missions[-1])
	return arrive

## The governor's men meet the garrison and walls of the city they came for, or the player has
## led the defence himself ("led").
func _resolve_defense(m: Dictionary, t: float) -> void:
	if allies.is_ally(m.get("owner", "")):
		add_news("serasker", "%s artık müttefikin; askerlerini geri çevirdi." % m["owner"], t, city_index(m["to"]))
		return
	if m.get("goal", "loot") == "blockade":
		siege.resolve_blockade(m)
		return
	var i := city_index(m["to"])
	if i < 0:
		return
	var c: Dictionary = cities[i]
	var home: Dictionary = c["units"]
	var fight: Dictionary = m.get("led", {})
	var defenders: Dictionary = m["stood"] if not fight.is_empty() else _garrison_of(i)
	if fight.is_empty():
		var wall := int(GameData.effect("surlar", "wall", building_level("surlar", i)))
		fight = Battle.fight(m["units"], allies.joined(i, defenders, t), wall, {}, battle_bonus(pashas.seated(i), true))
	# The friends who were there when the men were set out, not those who came since.
	var rest := allies.shared(i, defenders, fight["defender"]["end"], float(m["stood_at"]) if m.has("led") else t)
	for unit_id in defenders:
		# Who left the drill ground while the battle went on is not among the fallen.
		var left := int(home.get(unit_id, 0)) - (int(defenders[unit_id]) - int(rest.get(unit_id, 0)))
		if left > 0:
			home[unit_id] = left
		else:
			home.erase(unit_id)
	var report := _new_report("defense", t, {
		"island": m["island"], "spot": m["spot"], "target": c["name"], "owner": m.get("owner", ""),
		"from": m.get("town", ""), "won": not fight["won"], "land": fight, "loot": {},
	})
	if m.has("led") and not fight["won"]:
		# The field before the walls is gleaned: mail, blades, powder.
		var gleaned := roundi(Battle.count(fight["attacker"]["lost"]) * Akin.rule("spoils") * int(fight["akin"]["hilal"]) / 3.0)
		if gleaned > 0:
			report["spoils"] = gleaned
			c["resources"]["akce"] = float(c["resources"].get("akce", 0.0)) + gleaned
	if fight["won"]:
		c["burnt_at"] = t
		siege.count_sack(i, t)
		yurt.mend(i, t)
	if fight["won"] and m.get("goal", "loot") == "occupy" and not siege.occupied(i) and Battle.count(fight["attacker"]["end"]) > 0:
		siege.seize(i, Siege.TOWN, m.get("owner", ""), fight["attacker"]["end"], int(m.get("level", 1)), t)
		report["mode"] = "occupy"
	elif fight["won"]:
		var capacity := Battle.count(fight["attacker"]["end"]) * int(GameData.army.get("ai", {}).get("revenge", {}).get("loot_per_soldier", 15))
		capacity = roundi(capacity * pow(float(GameData.army["ai"]["late"].get("hoard", 1.0)), maxi(0, int(m.get("level", 1)) - int(GameData.army["ai"]["late"]["from_level"]))))
		if m.has("led"):
			# They carry off what lay in the part of the town they took.
			capacity = roundi(capacity * int(fight["akin"]["pct"]) / 100.0)
		var safe := safe_amount(i)
		var open := {}
		var total := 0
		for res in c["resources"]:
			var free := maxi(0, floori(c["resources"][res]) - safe)
			if free > 0:
				open[res] = free
				total += free
		if total > 0 and capacity > 0:
			var ratio := minf(1.0, float(capacity) / total)
			for res in open:
				var take := floori(open[res] * ratio)
				if take > 0:
					report["loot"][res] = take
					c["resources"][res] -= float(take)
	m["report"] = report["id"]
	pashas.fought(report, pashas.seated(i))
	_add_report(report)
	army_changed.emit()
	resources_changed.emit()

## How much of the town still burns after the enemy came in: 1 at once, 0 an hour later.
func burning(index := -1) -> float:
	var c: Dictionary = cities[index if index >= 0 else current]
	return clampf(1.0 - (now() - float(c.get("burnt_at", 0.0))) / BURN_SECONDS, 0.0, 1.0) if c.has("burnt_at") else 0.0

# --- Bedesten (merchant) ----------------------------------------------------

func market_limit(at := -1) -> int:
	var level := at if at >= 0 else building_level("bedesten")
	var rule: Dictionary = GameData.econ("market", {})
	return roundi(level * int(rule.get("units_per_level", 250)) * pow(float(rule.get("late", 1.0)), maxi(0, level - 8)))

## The listed price of one unit, before the crowd moves it.
func buy_price(res: String) -> int:
	return int(GameData.econ("market", {}).get("buy_price", {}).get(res, 0))

func sell_price(res: String) -> float:
	return buy_price(res) * float(GameData.econ("market", {}).get("sell_ratio", 0.6))

## What has been bought (+) or sold (-) of a good here lately; the merchant forgets it by the hour.
func market_heat(res: String) -> float:
	return float(city.get("market", {}).get(res, 0.0))

## The merchant's price moves with the crowd: the first full load of a good goes at the
## listed price, then each load more makes it dearer to buy or cheaper to sell.
## `units` > 0 is the price to buy them all, `units` < 0 what selling them all brings.
func trade_price(res: String, units: int) -> int:
	if units == 0:
		return 0
	var rule: Dictionary = GameData.econ("market", {})
	var load := float(maxi(1, market_limit()))
	var from := maxf(0.0, market_heat(res) * signf(units))
	var total := 0.0
	const PARTS := 24
	for i in PARTS:
		var over := maxf(0.0, (from + absi(units) * (i + 0.5) / PARTS) / load - 1.0)
		total += minf(1.0 + over * float(rule.get("climb", 0.0)), float(rule.get("climb_max", 4.0))) if units > 0 \
			else maxf(1.0 - over * float(rule.get("sag", 0.0)), float(rule.get("sag_min", 0.4)))
	total = total / PARTS * absi(units)
	return ceili(total * buy_price(res) - 0.001) if units > 0 else floori(total * sell_price(res) + 0.001)

## How the next unit's price stands against the listed one: 1 calm, 1.5 half dearer.
func market_mood(res: String, buying := true) -> float:
	var rule: Dictionary = GameData.econ("market", {})
	var over := maxf(0.0, maxf(0.0, market_heat(res) * (1.0 if buying else -1.0)) / maxf(1.0, market_limit()) - 1.0)
	return minf(1.0 + over * float(rule.get("climb", 0.0)), float(rule.get("climb_max", 4.0))) if buying \
		else maxf(1.0 - over * float(rule.get("sag", 0.0)), float(rule.get("sag_min", 0.4)))

## Seconds until the price of a good is back to the listed one.
func market_calm_seconds(res: String) -> int:
	var over := absf(market_heat(res)) / maxf(1.0, market_limit()) - 1.0
	return ceili(maxf(0.0, over) * float(GameData.econ("market", {}).get("calm_hours_per_limit", 8)) * 3600.0)

func _calm_market(hours: float) -> void:
	var market: Dictionary = city.get("market", {})
	var back := hours * market_limit() / maxf(0.1, float(GameData.econ("market", {}).get("calm_hours_per_limit", 8)))
	for res in market.keys():
		market[res] = move_toward(float(market[res]), 0.0, back)
		if market[res] == 0.0:
			market.erase(res)

## Buys (units > 0) or sells (units < 0) goods for akçe at the Bedesten.
func trade(res: String, units: int) -> bool:
	advance()
	if buy_price(res) <= 0 or units == 0 or absi(units) > market_limit() or siege.port_shut():
		return false
	var price := trade_price(res, units)
	if units > 0:
		if amount("akce") < price:
			return false
		_add_graft(graft_of_spending(price))
		resources["akce"] -= price
		resources[res] = resources.get(res, 0.0) + units
	else:
		if amount(res) < -units:
			return false
		resources[res] += units
		resources["akce"] += price
	if not city.has("market"):
		city["market"] = {}
	city["market"][res] = market_heat(res) + units
	_count("trades")
	_dirty = true
	resources_changed.emit()
	return true

## Writes to a temporary file first so a crash mid-write never corrupts the save.
func save_game() -> bool:
	_save_timer = 0.0
	var tmp := save_path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("Kayıt yazılamadı: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(sealed(to_dict()))
	file.close()
	var dir := DirAccess.open(save_path.get_base_dir())
	if dir == null or dir.rename(tmp.get_file(), save_path.get_file()) != OK:
		push_error("Kayıt dosyası değiştirilemedi")
		return false
	_dirty = false
	_keep_spare()
	return true

## The save, else its spares; a damaged one is read for what is left of it only when no whole one
## is found. The damaged file itself is kept aside, never written over: it may hold weeks of play.
func load_game() -> bool:
	if _read_save(save_path):
		_keep_spare(true)
		return true
	var torn := save_path + ".bozuk"
	var had := FileAccess.file_exists(save_path)
	if had:
		push_warning("Kayıt okunamadı, yedeğine bakılıyor")
		DirAccess.rename_absolute(save_path, torn)
	for path in [save_path + SPARE, save_path + SPARE_OLD]:
		if _read_save(path):
			var old := Time.get_unix_time_from_system() - FileAccess.get_modified_time(path)
			add_news("divan", "Kayıt dosyası bozulmuştu, yedeğinden açıldı (%s)." % format_ago(maxi(0, int(old))), now(), 0)
			return true
	for path in ([torn] if had else []) + [save_path + SPARE, save_path + SPARE_OLD]:
		if _read_save(path, false):
			add_news("divan", "Kayıt dosyası hasar görmüştü; okunabilen kısmı açıldı.", now(), 0)
			return true
	return false

const SEAL := ',"muhur":"'

## The text of a save with its own fingerprint at the end, so that a file changed by a failing disk
## is told from a good one even when it can still be read.
static func sealed(data: Dictionary) -> String:
	var text := JSON.stringify(data)
	return text.left(-1) + SEAL + text.md5_text() + '"}'

## False when the fingerprint does not fit. Saves from before 0.77 have none.
static func seal_fits(text: String) -> bool:
	var at := text.length() - SEAL.length() - 34
	if at > 0 and text.substr(at, SEAL.length()) == SEAL:
		return (text.left(at) + "}").md5_text() == text.substr(at + SEAL.length(), 32)
	return not text.contains('"muhur":"')

## Two spares of the save: the newest good one and one at least SPARE_EVERY older.
const SPARE := ".yedek"
const SPARE_OLD := ".yedek2"
const SPARE_EVERY := 600.0

## Copies the save aside when the last copy is old enough (or `fresh`: it was just
## opened and is known to be good). A save that cannot be read back is never copied.
func _keep_spare(fresh := false) -> void:
	var spare := save_path + SPARE
	var there := FileAccess.file_exists(spare)
	var due := not there or absf(Time.get_unix_time_from_system() - FileAccess.get_modified_time(spare)) >= SPARE_EVERY
	if not due and not fresh:
		return
	if not fresh:
		var text := FileAccess.get_file_as_string(save_path)
		var back: Variant = JSON.parse_string(text)
		if not seal_fits(text) or not back is Dictionary or not whole(back):
			return
	if due and there:
		DirAccess.rename_absolute(spare, save_path + SPARE_OLD)
	DirAccess.copy_absolute(save_path, spare)

func _read_save(path: String, strict := true) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY or strict and not (seal_fits(text) and whole(parsed)) or not from_dict(parsed):
		return false
	_dirty = false
	return true

## Keeps a save that is about to give way to another one, just in case.
func keep_aside(data: Dictionary) -> void:
	var file := FileAccess.open(save_path + ".eski", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

## How far a save has come, to tell which of two is worth keeping: levels built, studies, quests.
static func worth(data: Dictionary) -> int:
	var sum: int = int(data.get("quest_step", 0)) + (data["researched"].size() * 2 if data.get("researched") is Array else 0)
	for c in data.get("cities", []):
		if c is Dictionary and c.get("plots") is Dictionary:
			for p in c["plots"].values():
				sum += int(p.get("level", 0)) if p is Dictionary else 0
	return sum

func delete_save() -> void:
	for path in [save_path, save_path + SPARE, save_path + SPARE_OLD, save_path + ".bozuk", save_path + ".eski"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _emit_all() -> void:
	pirate_changed.emit()
	queue_changed.emit()
	resources_changed.emit()
	for plot_id in plots:
		plot_changed.emit(plot_id)

## "1 sa 05 dk", "4:07" style countdown text.
static func format_duration(seconds: int) -> String:
	seconds = maxi(seconds, 0)
	var h := seconds / 3600
	var m := (seconds % 3600) / 60
	var s := seconds % 60
	if h >= 48:   # great works and high levels take days
		return format_span(seconds)
	if h > 0:
		return "%d sa %02d dk" % [h, m] if m > 0 else "%d sa" % h
	return "%d:%02d" % [m, s]

## "az önce" or "12 dk önce".
static func format_ago(seconds: int) -> String:
	return "az önce" if seconds < 60 else format_span(seconds) + " önce"

## 1234 -> "+1.234", -20 -> "-20".
static func format_change(value: float) -> String:
	return ("+" if roundi(value) >= 0 else "") + format_amount(roundi(value))

## 10 -> "+%10", -20 -> "-%20": the Turkish order.
static func format_percent(value: float) -> String:
	return "%s%%%d" % ["-" if roundi(value) < 0 else "+", absi(roundi(value))]

## 12345 -> "12,3B" (bin), 1234567 -> "1,2M".
static func format_short(value: float) -> String:
	if value >= 1000000:
		return ("%.1fM" % (floorf(value / 100000) / 10.0)).replace(".", ",")
	if value >= 10000:
		return ("%.1fB" % (floorf(value / 100) / 10.0)).replace(".", ",")
	return format_amount(int(value))

## 1234 -> "1.234", Turkish thousands separator.
static func format_amount(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out
