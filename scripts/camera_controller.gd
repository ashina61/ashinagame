extends Camera2D
## The map under the finger: one finger slides it (with a throw and a soft edge),
## two fingers pinch around the point between them, a short touch selects.

signal map_tapped(viewport_point: Vector2)

@export var min_zoom: float = 0.65
@export var max_zoom: float = 1.65
@export var zoom_step: float = 0.12
@export var map_bounds: Rect2 = Rect2(-850, -500, 1700, 1000)

const DRAG_THRESHOLD := 10.0
## How much of the speed is left after one second of gliding.
const GLIDE_KEEP := 0.03
const GLIDE_MIN := 25.0
const GLIDE_MAX := 3200.0
## Screen pixels the map gives way past its edge before it springs back. The
## town's ground is painted a little wider than its bounds, so nothing bare shows.
var edge_give := 36.0
var blocking_controls: Array[Control] = []
## Small round buttons and chips over the map: a touch on them is theirs, but a
## slide that starts on them moves the map.
var soft_controls: Array[Control] = []
## Screen pixels on the right covered by a card: the map may slide that much further.
var pad_right := 0.0
## The same at the bottom, for the sheets of the upright layout.
var pad_bottom := 0.0
## Height of the bars that cover the map: the map may slide out from under them.
var inset_top := 0.0
var inset_bottom := 0.0
var _touches: Dictionary = {}
var _touch_origin := Vector2.ZERO
var _touch_moved := false
## The touch began on a small button: it may slide the map but never selects.
var _touch_soft := false
var _mouse_down := false
var _mouse_moved := false
var _mouse_origin := Vector2.ZERO
## Glide after the finger lifts, in screen pixels per second.
var _speed := Vector2.ZERO
## The last few finger steps: [time, step].
var _trail: Array = []
var _over := Vector2.ZERO

func _ready() -> void:
	zoom = Vector2.ONE
	_clamp_position()

func _process(delta: float) -> void:
	if _held():
		return
	if _speed.length() > GLIDE_MIN:
		var before := position
		position -= _speed * delta / zoom
		_clamp_position()
		_speed *= pow(GLIDE_KEEP, delta)
		# A wall stops the glide on that axis.
		if is_equal_approx(before.x, position.x):
			_speed.x = 0.0
		if is_equal_approx(before.y, position.y):
			_speed.y = 0.0
	else:
		_speed = Vector2.ZERO
	if _over != Vector2.ZERO:
		_over = _over.lerp(Vector2.ZERO, 1.0 - pow(0.0005, delta))
		if _over.length() < 0.5:
			_over = Vector2.ZERO
		offset = _give(_over)

func _held() -> bool:
	return not _touches.is_empty() or (_mouse_down and _mouse_moved)

func stop() -> void:
	_speed = Vector2.ZERO
	_trail.clear()

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		# Touch still produces emulated mouse input for GUI buttons, not the map.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if event is InputEventMouseButton:
			_mouse_button(event)
		elif event is InputEventMouseMotion and _mouse_down:
			if _mouse_moved or event.position.distance_to(_mouse_origin) >= DRAG_THRESHOLD:
				_slide(event.relative if _mouse_moved else event.position - _mouse_origin)
				_mouse_moved = true
	elif event is InputEventScreenTouch:
		_screen_touch(event)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		_screen_drag(event)

## The first lesson lets the map be touched only where it points: gate(p) -> bool.
var gate := Callable()

func _shut(p: Vector2) -> bool:
	return gate.is_valid() and not gate.call(p)

func _blocked(p: Vector2) -> bool:
	return _shut(p) or _under(blocking_controls, p)

func _under(list: Array[Control], p: Vector2) -> bool:
	for control in list:
		if control.is_visible_in_tree() and (control.get_global_rect().has_point(p) or (control.has_method("covers") and control.covers(p))):
			return true
	return false

func _mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			stop()
			_mouse_down = not _blocked(event.position)
			_mouse_origin = event.position
			_mouse_moved = false
		else:
			var tapped := _mouse_down and not _mouse_moved and not _blocked(event.position)
			if _mouse_down and _mouse_moved:
				_throw()
			_mouse_down = false
			if tapped:
				map_tapped.emit(event.position)
	elif event.pressed and not _blocked(event.position):
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_apply_zoom(zoom.x + zoom_step, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_apply_zoom(zoom.x - zoom_step, event.position)

func _screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		# The first finger is always number 0: any finger still on the list was
		# lifted without a word (a system gesture), and would turn every slide into a pinch.
		if event.index == 0:
			_touches.clear()
		stop()
		var soft := _under(soft_controls, event.position)
		if _shut(event.position) or _under(blocking_controls.filter(func(c): return not c in soft_controls), event.position) or (_blocked(event.position) and not soft):
			return
		if _touches.is_empty():
			_touch_origin = event.position
			_touch_moved = false
			_touch_soft = soft
		else:
			_touch_moved = true
		_touches[event.index] = event.position
	elif _touches.has(event.index):
		var tapped := not event.canceled and not _touch_moved and not _touch_soft and not _blocked(event.position)
		_touches.erase(event.index)
		if _touch_moved and _touches.is_empty() and not event.canceled:
			_throw()
		else:
			_trail.clear()
		if tapped:
			map_tapped.emit(event.position)

func _screen_drag(event: InputEventScreenDrag) -> void:
	var last: Vector2 = _touches[event.index]
	var before := _touches.values()
	_touches[event.index] = event.position
	if _touches.size() == 1:
		if _touch_moved or event.position.distance_to(_touch_origin) >= DRAG_THRESHOLD:
			_slide(event.position - (last if _touch_moved else _touch_origin))
			_touch_moved = true
	elif _touches.size() == 2:
		var after := _touches.values()
		var old_mid: Vector2 = (before[0] + before[1]) * 0.5
		var mid: Vector2 = (after[0] + after[1]) * 0.5
		var old_distance: float = before[0].distance_to(before[1])
		if old_distance > 1.0:
			_apply_zoom(zoom.x * after[0].distance_to(after[1]) / old_distance, old_mid)
		position -= (mid - old_mid) / zoom
		_clamp_position()

## Moves the map with the finger; past the edge it gives way a little.
func _slide(step: Vector2) -> void:
	_trail.append([Time.get_ticks_msec(), step])
	while _trail.size() > 12:
		_trail.pop_front()
	# First take back what the edge had given.
	for axis in 2:
		if _over[axis] != 0.0:
			var left := _over[axis] - step[axis]
			if signf(left) != signf(_over[axis]):
				step[axis] = -left
				_over[axis] = 0.0
			else:
				_over[axis] = left
				step[axis] = 0.0
	var want := position - step / zoom
	position = want
	_clamp_position()
	_over += (want - position) * zoom
	offset = _give(_over)

## A finger that lifts while moving throws the map; one that rested first does not.
func _throw() -> void:
	var now := Time.get_ticks_msec()
	var sum := Vector2.ZERO
	var first := now
	for t in _trail:
		if now - int(t[0]) <= 110:
			sum += t[1]
			first = mini(first, int(t[0]))
	_trail.clear()
	if first < now:
		_speed = (sum / (maxf(now - first, 16.0) / 1000.0)).limit_length(GLIDE_MAX)

func _give(over: Vector2) -> Vector2:
	var out := Vector2.ZERO
	for axis in 2:
		out[axis] = signf(over[axis]) * edge_give * (1.0 - 1.0 / (absf(over[axis]) / edge_give * 0.55 + 1.0))
	return out / zoom

## Smallest zoom at which the open part of the view (between the bars) still stays inside the map art.
func fitting_min_zoom() -> float:
	var view := get_viewport_rect().size
	if map_bounds.size.x <= 0.0 or map_bounds.size.y <= 0.0:
		return min_zoom
	return maxf(min_zoom, maxf(view.x / map_bounds.size.x, (view.y - inset_top - inset_bottom) / map_bounds.size.y))

## Zooms and keeps the ground under `anchor` (a screen point) where it is.
func _apply_zoom(target_zoom: float, anchor := Vector2.INF) -> void:
	var z := clampf(target_zoom, fitting_min_zoom(), maxf(max_zoom, fitting_min_zoom()))
	if anchor != Vector2.INF:
		var from_middle := anchor - get_viewport_rect().size * 0.5
		position += from_middle / zoom.x - from_middle / z
	zoom = Vector2(z, z)
	_clamp_position()

## Keeps the whole view over the map art, not only its centre.
func _clamp_position() -> void:
	var half := get_viewport_rect().size / zoom * 0.5
	var lo := map_bounds.position + half
	var hi := map_bounds.end - half
	var extra := pad_right / zoom.x
	hi.x += extra
	hi.y += maxf(pad_bottom, inset_bottom) / zoom.y
	lo.y -= inset_top / zoom.y
	position = Vector2(
		map_bounds.get_center().x + extra * 0.5 if lo.x > hi.x else clampf(position.x, lo.x, hi.x),
		(lo.y + hi.y) * 0.5 if lo.y > hi.y else clampf(position.y, lo.y, hi.y))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_down = false
		_touches.clear()
		stop()
