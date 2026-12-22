extends Node
## Lists move under the finger wherever it lands, also on buttons and cards: a
## slide longer than SLOP takes the list along (and the button under it lets go),
## a quick lift throws it. ScrollContainer's own touch scrolling only works on
## bare ground, so this takes its place. Touch arrives as emulated mouse events.

const SLOP := 12.0
const KEEP := 0.05        # speed left after one second
const NOWHERE := Vector2(-90000, -90000)

var _down := false
var _start := Vector2.ZERO
var _last := Vector2.ZERO
var _tall: ScrollContainer     # the list that moves up and down
var _wide: ScrollContainer     # the one that moves sideways
var _now: ScrollContainer
var _upright := true
var _at := 0.0
var _speed := 0.0
var _trail: Array = []

func _ready() -> void:
	name = "TouchScroll"
	process_priority = 10

func _input(event: InputEvent) -> void:
	if not (event is InputEventMouse) or event.device != InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			if _now:
				event.position = NOWHERE    # the button under the finger must not fire
				_throw()
			_down = false
	elif event is InputEventMouseMotion and _down:
		_move(event)

func _press(p: Vector2) -> void:
	_speed = 0.0
	_now = null
	_trail.clear()
	_tall = null
	_wide = null
	_start = p
	_last = p
	_down = true
	for s: ScrollContainer in _lists(get_tree().root):
		if not s.get_global_rect().has_point(p):
			continue
		# The later one is drawn on top; it also covers what the earlier would do.
		if s.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and _room(s, true) > 0.5:
			_tall = s
		if s.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and _room(s, false) > 0.5:
			_wide = s
	_down = _tall != null or _wide != null

func _lists(node: Node) -> Array:
	var out := []
	for s in node.find_children("*", "ScrollContainer", true, false):
		if s.is_visible_in_tree():
			s.scroll_deadzone = 100000   # its own dragging would double ours
			out.append(s)
	return out

func _room(s: ScrollContainer, up: bool) -> float:
	var bar: ScrollBar = s.get_v_scroll_bar() if up else s.get_h_scroll_bar()
	return bar.max_value - bar.page

func _move(event: InputEventMouseMotion) -> void:
	var p := event.position
	if _now == null:
		var d := p - _start
		if d.length() < SLOP:
			return
		_upright = absf(d.y) >= absf(d.x)
		_now = _tall if _upright else _wide
		if _now == null:
			_down = false      # a slide across the list: sliders and the like
			return
		_at = float(_now.scroll_vertical if _upright else _now.scroll_horizontal)
		_last = p
	if not is_instance_valid(_now):
		_now = null
		_down = false
		return
	var step := (p - _last).y if _upright else (p - _last).x
	_last = p
	_trail.append([Time.get_ticks_msec(), step])
	while _trail.size() > 12:
		_trail.pop_front()
	_put(_at - step)
	event.position = NOWHERE

func _put(to: float) -> void:
	_at = clampf(to, 0.0, maxf(0.0, _room(_now, _upright)))
	if _upright:
		_now.scroll_vertical = roundi(_at)
	else:
		_now.scroll_horizontal = roundi(_at)

func _throw() -> void:
	var now := Time.get_ticks_msec()
	var sum := 0.0
	var first := now
	for t in _trail:
		if now - int(t[0]) <= 110:
			sum += t[1]
			first = mini(first, int(t[0]))
	_trail.clear()
	_speed = clampf(sum / (maxf(now - first, 16.0) / 1000.0), -4500.0, 4500.0) if first < now else 0.0

func _process(delta: float) -> void:
	if _down or absf(_speed) < 20.0:
		return
	if not is_instance_valid(_now) or not _now.is_visible_in_tree():
		_speed = 0.0
		return
	var before := _at
	_put(_at - _speed * delta)
	_speed = 0.0 if is_equal_approx(before, _at) else _speed * pow(KEEP, delta)
