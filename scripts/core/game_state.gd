extends Node
## The player's city: plots, levels and the construction queue.
## Everything is stored as plain data with Unix timestamps so that the same
## state can later move to a server without being rewritten.

signal plot_changed(plot_id: String)
signal queue_changed

const SAVE_VERSION := 1
const DEFAULT_SAVE_PATH := "user://payitaht_save.json"
const QUEUE_SLOTS := 1

enum Result { OK, BUSY, MAX_LEVEL, UNKNOWN_PLOT, NO_BUILDING, WRONG_PLOT }

var save_path := DEFAULT_SAVE_PATH
## Added to the system clock. Tests and debug tools move time with it.
var clock_offset := 0.0

var plots: Dictionary = {}   # plot_id -> {"building": String, "level": int}
var queue: Array[Dictionary] = []   # {"plot", "building", "target_level", "start", "finish"}
var created_at := 0.0
var _dirty := false

func _ready() -> void:
	if not load_game():
		new_game()
		save_game()

func _process(_delta: float) -> void:
	process_queue()
	if _dirty:
		save_game()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST:
			save_game()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			process_queue()

func now() -> float:
	return Time.get_unix_time_from_system() + clock_offset

# --- State -----------------------------------------------------------------

func new_game() -> void:
	plots.clear()
	queue.clear()
	created_at = now()
	for p in GameData.plots:
		var start: Dictionary = p.get("start", {})
		plots[p["id"]] = {"building": start.get("building", ""), "level": int(start.get("level", 0))}
	_dirty = true
	_emit_all()

func building_of(plot_id: String) -> String:
	return plots.get(plot_id, {}).get("building", "")

func level_of(plot_id: String) -> int:
	return int(plots.get(plot_id, {}).get("level", 0))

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

## Why an upgrade cannot start right now, or Result.OK.
func check_upgrade(plot_id: String, building_id := "") -> Result:
	if not plots.has(plot_id):
		return Result.UNKNOWN_PLOT
	var current := building_of(plot_id)
	var target := current if current != "" else building_id
	if not GameData.has_building(target):
		return Result.NO_BUILDING
	if current == "" and GameData.building(target).get("plot", "land") != GameData.plot(plot_id).get("kind", "land"):
		return Result.WRONG_PLOT
	if level_of(plot_id) >= GameData.max_level(target):
		return Result.MAX_LEVEL
	if queue.size() >= QUEUE_SLOTS:
		return Result.BUSY
	return Result.OK

## Starts building (empty plot + building_id) or upgrading the plot's building.
func start_upgrade(plot_id: String, building_id := "") -> Result:
	var result := check_upgrade(plot_id, building_id)
	if result != Result.OK:
		return result
	var target := building_of(plot_id)
	if target == "":
		target = building_id
	var target_level := level_of(plot_id) + 1
	var start := now()
	queue.append({
		"plot": plot_id, "building": target, "target_level": target_level,
		"start": start, "finish": start + GameData.build_seconds(target, target_level),
	})
	_dirty = true
	queue_changed.emit()
	plot_changed.emit(plot_id)
	return Result.OK

## Completes every job whose time has passed, including time spent closed.
func process_queue() -> void:
	var t := now()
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

# --- Saving ----------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "saved_at": now(), "created_at": created_at,
		"plots": plots.duplicate(true), "queue": queue.duplicate(true),
	}

func from_dict(data: Dictionary) -> bool:
	if int(data.get("version", 0)) != SAVE_VERSION or typeof(data.get("plots")) != TYPE_DICTIONARY:
		return false
	new_game()
	created_at = float(data.get("created_at", now()))
	for plot_id in data["plots"]:
		if plots.has(plot_id):
			var p: Dictionary = data["plots"][plot_id]
			var b := String(p.get("building", ""))
			plots[plot_id] = {"building": b if GameData.has_building(b) else "", "level": int(p.get("level", 0))}
	queue.clear()
	for job in data.get("queue", []):
		if plots.has(job.get("plot", "")) and GameData.has_building(job.get("building", "")):
			queue.append({
				"plot": job["plot"], "building": job["building"], "target_level": int(job["target_level"]),
				"start": float(job["start"]), "finish": float(job["finish"]),
			})
	_emit_all()
	process_queue()
	return true

## Writes to a temporary file first so a crash mid-write never corrupts the save.
func save_game() -> bool:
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
