extends Node
## The player's city: plots, levels, resources, population and the
## construction queue. Everything is plain data with Unix timestamps so the
## same state can later move to a server without being rewritten.

signal plot_changed(plot_id: String)
signal queue_changed
signal resources_changed
signal site_changed(resource: String)
signal research_changed
signal job_finished(job: Dictionary)

const SAVE_VERSION := 4
const DEFAULT_SAVE_PATH := "user://payitaht_save.json"
const QUEUE_SLOTS := 1
## Longest step used when integrating offline time; population growth and
## storage caps stay accurate without simulating every second.
const MAX_STEP := 300.0

enum Result { OK, BUSY, MAX_LEVEL, UNKNOWN_PLOT, NO_BUILDING, WRONG_PLOT, ALREADY_BUILT, NOT_ENOUGH }

## Island sites the city can work, keyed by the resource they produce.
const SITE_RESOURCES := ["kereste", "mermer"]
## Everything citizens can be assigned to; "ilim" are the Medrese scholars.
const WORKER_KEYS := ["kereste", "mermer", "ilim"]

var save_path := DEFAULT_SAVE_PATH
## Added to the system clock. Tests and debug tools move time with it.
var clock_offset := 0.0

var plots: Dictionary = {}   # plot_id -> {"building": String, "level": int}
var queue: Array[Dictionary] = []   # {"plot", "building", "target_level", "start", "finish", "cost"}
var resources: Dictionary = {}   # "akce" | "kereste" | "mermer" -> float
var population := 0.0
var workers: Dictionary = {}   # resource -> workers at that island site
var ilim := 0.0
var researched: Array[String] = []
var sites: Dictionary = {}   # resource -> {"level": int, "progress": float donated toward next level}
var created_at := 0.0
var last_tick := 0.0
var _dirty := false
var _save_timer := 0.0

func _ready() -> void:
	if not load_game():
		new_game()
		save_game()

func _process(delta: float) -> void:
	advance()
	resources_changed.emit()
	_save_timer += delta
	# Resources change every frame; write at most every 10 s unless something happened.
	if _dirty or _save_timer >= 10.0:
		save_game()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			save_game()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			advance()

func now() -> float:
	return Time.get_unix_time_from_system() + clock_offset

# --- State -----------------------------------------------------------------

func new_game() -> void:
	plots.clear()
	queue.clear()
	created_at = now()
	last_tick = created_at
	for p in GameData.plots:
		var start: Dictionary = p.get("start", {})
		plots[p["id"]] = {"building": start.get("building", ""), "level": int(start.get("level", 0))}
	var start_res: Dictionary = GameData.econ("start", {})
	resources.clear()
	for res in GameData.econ("resources", []):
		resources[res] = float(start_res.get(res, 0))
	population = float(start_res.get("nufus", 0))
	var start_workers: Dictionary = start_res.get("workers", {})
	workers.clear()
	sites.clear()
	for res in WORKER_KEYS:
		workers[res] = int(start_workers.get(res, 0))
	for res in SITE_RESOURCES:
		sites[res] = {"level": 1, "progress": 0.0}
	ilim = 0.0
	researched.clear()
	_dirty = true
	_emit_all()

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

func building_level(building_id: String) -> int:
	var plot_id := plot_with(building_id)
	return 0 if plot_id == "" else level_of(plot_id)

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
	var cap := float(GameData.econ("base_storage", 1500)) + GameData.effect("ambar", "storage", building_level("ambar"))
	return cap * (1.0 + bonus("storage_pct") / 100.0)

func housing_cap() -> float:
	return float(GameData.econ("base_housing", 0)) + GameData.effect("divan", "housing", building_level("divan"))

func happiness() -> float:
	var total := float(GameData.econ("base_happiness", 150)) + bonus("happiness")
	for building_id in ["palace", "kahvehane", "hamam"]:
		total += GameData.effect(building_id, "happiness", building_level(building_id))
	return total - population * float(GameData.econ("happiness_per_citizen", 1.0))

## Citizens per hour; negative when the city is unhappy.
func growth_per_hour() -> float:
	var g := happiness() * float(GameData.econ("growth_per_happiness_hour", 0.1))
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
	var cap := int(GameData.effect("medrese", "scholars", building_level("medrese"))) if res == "ilim" else site_worker_cap(res)
	return maxi(0, mini(cap, free))

func citizens() -> int:
	return maxi(0, floori(population) - total_workers())

func rate_per_hour(res: String) -> float:
	match res:
		"akce":
			return citizens() * float(GameData.econ("tax_per_citizen_hour", 3.0)) * (1.0 + bonus("tax_pct") / 100.0)
		"ilim":
			return int(workers.get("ilim", 0)) * float(GameData.econ("science_per_scholar_hour", 2.0)) * (1.0 + bonus("science_pct") / 100.0)
	var per_worker: Dictionary = GameData.econ("per_worker_hour", {})
	var pct := bonus("wood_pct") if res == "kereste" else bonus("marble_pct") if res == "mermer" else 0.0
	return int(workers.get(res, 0)) * float(per_worker.get(res, 0.0)) * (1.0 + pct / 100.0)

## Sum of one research effect, e.g. "tax_pct" -> 10.
func bonus(key: String) -> float:
	var total := 0.0
	for research_id in researched:
		total += float(GameData.research_def(research_id).get("effects", {}).get(key, 0.0))
	return total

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
	return GameData.econ("site_levels", {}).get(res, [])

func site_level(res: String) -> int:
	return int(sites.get(res, {}).get("level", 1))

func site_max_level(res: String) -> int:
	return _site_table(res).size()

func site_worker_cap(res: String) -> int:
	var table := _site_table(res)
	if table.is_empty():
		return 0
	return int(table[clampi(site_level(res), 1, table.size()) - 1]["workers"])

## Kereste still needed for the next site level, 0 at the top level.
func site_next_need(res: String) -> int:
	var table := _site_table(res)
	if site_level(res) >= table.size():
		return 0
	return int(table[site_level(res)]["donation"])

func site_progress(res: String) -> float:
	return float(sites.get(res, {}).get("progress", 0.0))

## The player gives kereste to an island site; returns the amount given.
func donate(res: String, amount_wanted: int) -> int:
	advance()
	if not sites.has(res) or site_next_need(res) == 0:
		return 0
	var given := mini(amount_wanted, amount("kereste"))
	if given <= 0:
		return 0
	resources["kereste"] -= given
	_add_site_progress(res, given)
	_dirty = true
	resources_changed.emit()
	return given

func _add_site_progress(res: String, value: float) -> void:
	var site: Dictionary = sites[res]
	site["progress"] = float(site["progress"]) + value
	var leveled := false
	while site_next_need(res) > 0 and float(site["progress"]) >= site_next_need(res):
		site["progress"] = float(site["progress"]) - site_next_need(res)
		site["level"] = int(site["level"]) + 1
		leveled = true
	if site_next_need(res) == 0:
		site["progress"] = 0.0
	if leveled:
		_dirty = true
		site_changed.emit(res)

func can_afford(cost: Dictionary) -> bool:
	for res in cost:
		if amount(res) < int(cost[res]):
			return false
	return true

## Moves the simulation to `to` (default: now), finishing jobs on the way so
## that a level reached while the game was closed affects caps afterwards.
func advance(to := -1.0) -> void:
	var target := now() if to < 0.0 else to
	if target <= last_tick:
		_finish_jobs(last_tick)
		return
	while last_tick < target:
		var segment_end := target
		for job in queue:
			segment_end = minf(segment_end, maxf(float(job["finish"]), last_tick))
		while last_tick < segment_end:
			var step := minf(MAX_STEP, segment_end - last_tick)
			_simulate(step)
			last_tick += step
		_finish_jobs(last_tick)

func _simulate(seconds: float) -> void:
	var hours := seconds / 3600.0
	var cap := storage_cap()
	for res in resources:
		var value: float = resources[res] + rate_per_hour(res) * hours
		# Gold is not stored in the Ambar; goods above the cap are lost.
		resources[res] = value if res == "akce" else minf(value, maxf(cap, resources[res]))
	ilim += rate_per_hour("ilim") * hours
	var grown := population + growth_per_hour() * hours
	population = clampf(grown, 0.0, maxf(housing_cap(), population))
	# Neighbours keep donating to the shared sites while the player is away.
	var neighbour := float(GameData.econ("neighbor_donation_per_hour", 0.0)) * hours
	for res in sites:
		_add_site_progress(res, neighbour)
	# A shrinking town loses workers first from the last site in the list.
	var excess := total_workers() - floori(population)
	for i in range(WORKER_KEYS.size() - 1, -1, -1):
		if excess <= 0:
			break
		var res: String = WORKER_KEYS[i]
		var cut := mini(excess, int(workers[res]))
		workers[res] = int(workers[res]) - cut
		excess -= cut

func _finish_jobs(t: float) -> void:
	var finished: Array[Dictionary] = []
	for job in queue:
		if float(job["finish"]) <= t:
			finished.append(job)
	if finished.is_empty():
		return
	for job in finished:
		queue.erase(job)
		plots[job["plot"]] = {"building": job["building"], "level": int(job["target_level"])}
	_dirty = true
	queue_changed.emit()
	for job in finished:
		plot_changed.emit(job["plot"])
		job_finished.emit(job)

## Kept for callers that only care about construction.
func process_queue() -> void:
	advance()

# --- Construction ----------------------------------------------------------

## Buildings that could go on this empty plot (right plot kind, not built yet).
func buildable_on(plot_id: String) -> Array[String]:
	var result: Array[String] = []
	if building_of(plot_id) != "" or not job_for(plot_id).is_empty():
		return result
	var kind: String = GameData.plot(plot_id).get("kind", "land")
	for building_id in GameData.buildings:
		var def := GameData.building(building_id)
		if def.has("requires") and not has_research(def["requires"]):
			continue
		if def.get("plot", "land") == kind and not _built_or_queued(building_id):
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
	return GameData.build_cost(target, level_of(plot_id) + 1)

## Why construction cannot start right now, or Result.OK.
func check_upgrade(plot_id: String, building_id := "") -> Result:
	if not plots.has(plot_id):
		return Result.UNKNOWN_PLOT
	var current := building_of(plot_id)
	var target := current if current != "" else building_id
	if not GameData.has_building(target):
		return Result.NO_BUILDING
	if current == "":
		if GameData.building(target).get("plot", "land") != GameData.plot(plot_id).get("kind", "land"):
			return Result.WRONG_PLOT
		if GameData.econ("one_per_city", true) and _built_or_queued(target):
			return Result.ALREADY_BUILT
		var needs: String = GameData.building(target).get("requires", "")
		if needs != "" and not has_research(needs):
			return Result.NO_BUILDING
	if level_of(plot_id) >= GameData.max_level(target):
		return Result.MAX_LEVEL
	if queue.size() >= QUEUE_SLOTS:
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
	var target := building_of(plot_id)
	if target == "":
		target = building_id
	var target_level := level_of(plot_id) + 1
	var cost := GameData.build_cost(target, target_level)
	for res in cost:
		resources[res] -= cost[res]
	var start := now()
	queue.append({
		"plot": plot_id, "building": target, "target_level": target_level,
		"start": start, "finish": start + build_time(target, target_level), "cost": cost,
	})
	_dirty = true
	queue_changed.emit()
	plot_changed.emit(plot_id)
	resources_changed.emit()
	return Result.OK

## Stops a running job and returns its full cost.
func cancel_job(plot_id: String) -> bool:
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
		"version": SAVE_VERSION, "saved_at": now(), "created_at": created_at, "last_tick": last_tick,
		"plots": plots.duplicate(true), "queue": queue.duplicate(true),
		"resources": resources.duplicate(), "population": population,
		"workers": workers.duplicate(), "sites": sites.duplicate(true),
		"ilim": ilim, "researched": researched.duplicate(),
	}

func from_dict(data: Dictionary) -> bool:
	var version := int(data.get("version", 0))
	if version < 1 or version > SAVE_VERSION or typeof(data.get("plots")) != TYPE_DICTIONARY:
		return false
	new_game()
	created_at = float(data.get("created_at", now()))
	last_tick = float(data.get("last_tick", data.get("saved_at", now())))
	for plot_id in data["plots"]:
		if plots.has(plot_id):
			var p: Dictionary = data["plots"][plot_id]
			var b := String(p.get("building", ""))
			plots[plot_id] = {"building": b if GameData.has_building(b) else "", "level": int(p.get("level", 0)) if GameData.has_building(b) else 0}
	queue.clear()
	for job in data.get("queue", []):
		if plots.has(job.get("plot", "")) and GameData.has_building(job.get("building", "")):
			queue.append({
				"plot": job["plot"], "building": job["building"], "target_level": int(job["target_level"]),
				"start": float(job["start"]), "finish": float(job["finish"]), "cost": job.get("cost", {}),
			})
	# Version 1 saves had no economy; they keep the starting values above.
	if version >= 2:
		for res in resources:
			resources[res] = float(data.get("resources", {}).get(res, resources[res]))
		population = float(data.get("population", population))
	if version == 2:
		workers["kereste"] = int(data.get("wood_workers", workers["kereste"]))
	if version >= 4:
		ilim = float(data.get("ilim", 0.0))
		for research_id in data.get("researched", []):
			if not GameData.research_def(research_id).is_empty():
				researched.append(research_id)
	if version >= 3:
		for res in WORKER_KEYS:
			workers[res] = int(data.get("workers", {}).get(res, workers[res]))
		for res in SITE_RESOURCES:
			var site: Dictionary = data.get("sites", {}).get(res, {})
			sites[res] = {"level": clampi(int(site.get("level", 1)), 1, maxi(1, site_max_level(res))),
				"progress": float(site.get("progress", 0.0))}
	_emit_all()
	advance()
	return true

## Writes to a temporary file first so a crash mid-write never corrupts the save.
func save_game() -> bool:
	_save_timer = 0.0
	var tmp := save_path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		push_error("Kayıt yazılamadı: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	var dir := DirAccess.open(save_path.get_base_dir())
	if dir == null or dir.rename(tmp.get_file(), save_path.get_file()) != OK:
		push_error("Kayıt dosyası değiştirilemedi")
		return false
	_dirty = false
	return true

func load_game() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(parsed) != TYPE_DICTIONARY or not from_dict(parsed):
		push_warning("Kayıt okunamadı, yeni oyun başlıyor")
		return false
	_dirty = false
	return true

func delete_save() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

func _emit_all() -> void:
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
	if h > 0:
		return "%d sa %02d dk" % [h, m]
	return "%d:%02d" % [m, s]

## 1234 -> "1.234", Turkish thousands separator.
static func format_amount(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out
