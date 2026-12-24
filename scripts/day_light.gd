extends CanvasModulate
## The light over the town, the island and the sea follows the clock of the phone:
## rosy mornings, clear days, amber evenings and a mild blue night. Now and then a
## light rain passes. The bars and pages keep their own colours (another layer).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
## [hour, colour]
const KEYS := [[0.0, Color(0.56, 0.62, 0.86)], [5.0, Color(0.58, 0.64, 0.87)], [6.5, Color(0.98, 0.84, 0.80)], [8.5, Color.WHITE],
	[16.0, Color.WHITE], [18.0, Color(1.0, 0.94, 0.84)], [19.5, Color(0.93, 0.80, 0.74)], [21.0, Color(0.62, 0.65, 0.86)], [24.0, Color(0.56, 0.62, 0.86)]]
## One spell of rain in so many, each so many seconds long.
const RAIN_ONE_IN := 9
const RAIN_SPELL := 1200
const WET := Color(0.78, 0.83, 0.90)
const SETTINGS := "user://settings.cfg"

## Pictures and tests set the hour themselves; below zero the phone's clock rules.
static var fixed_hour := -1.0
static var fixed_rain := -1.0
static var on := true
## Half as many pictures a second: the phone stays cooler and lasts longer.
static var saver := false
## What undoes most of the darkness, for writing on the maps (in steps, so that styles repeat).
static var lamp := Color.WHITE
static var _read := false

signal relit

var rain := 0.0
var _look := 0.0

static func read() -> void:
	if _read:
		return
	_read = true
	var file := ConfigFile.new()
	if file.load(SETTINGS) == OK:
		on = bool(file.get_value("view", "day_and_night", true))
		saver = bool(file.get_value("view", "saver", false))
	_pace()

## A town does not need the 120 pictures a second some phones would draw.
static func _pace() -> void:
	if OS.has_feature("mobile"):
		Engine.max_fps = 30 if saver else 60

static func set_saver(yes: bool) -> void:
	saver = yes
	_store("saver", yes)
	_pace()

static func set_on(yes: bool) -> void:
	on = yes
	_store("day_and_night", yes)

static func _store(key: String, value: Variant) -> void:
	var file := ConfigFile.new()
	file.load(SETTINGS)
	file.set_value("view", key, value)
	file.save(SETTINGS)

static func hour() -> float:
	if fixed_hour >= 0.0:
		return fixed_hour
	if not on:
		return 12.0
	var t := Time.get_time_dict_from_system()
	return t["hour"] + t["minute"] / 60.0

static func light_at(h: float) -> Color:
	for i in range(1, KEYS.size()):
		if h <= KEYS[i][0]:
			var a: Array = KEYS[i - 1]
			return a[1].lerp(KEYS[i][1], smoothstep(0.0, 1.0, (h - a[0]) / (KEYS[i][0] - a[0])))
	return KEYS[0][1]

## 0 by day, 1 in the dark: how brightly the lamps burn.
static func dusk(h := hour()) -> float:
	if h < 12.0:
		return 1.0 - smoothstep(5.2, 6.8, h)
	return smoothstep(18.3, 20.3, h)

## Whether it rains now, the same for the whole spell.
static func wet() -> bool:
	if fixed_rain >= 0.0:
		return fixed_rain > 0.0
	return on and absi(hash(int(Time.get_unix_time_from_system()) / RAIN_SPELL)) % RAIN_ONE_IN == 0

func _ready() -> void:
	read()
	_apply(1.0)

func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_apply(0.25)

func _apply(step: float) -> void:
	rain = move_toward(rain, 1.0 if wet() else 0.0, step)
	color = light_at(hour()) * Color.WHITE.lerp(WET, rain)
	var was := lamp
	lamp = Color(snappedf(1.0 / color.r, 0.1), snappedf(1.0 / color.g, 0.1), snappedf(1.0 / color.b, 0.1))
	if lamp != was:
		relit.emit()
