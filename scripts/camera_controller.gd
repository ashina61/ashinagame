extends Camera2D

signal map_tapped(viewport_point: Vector2)

@export var min_zoom: float = 0.65
@export var max_zoom: float = 1.65
@export var zoom_step: float = 0.12
@export var map_bounds: Rect2 = Rect2(-850, -500, 1700, 1000)

const DRAG_THRESHOLD := 10.0
var blocking_controls: Array[Control] = []
## Screen pixels on the right covered by a card: the map may slide that much further.
var pad_right := 0.0
## The same at the bottom, for the sheets of the upright layout.
var pad_bottom := 0.0
var _touches: Dictionary = {}
var _touch_origin := Vector2.ZERO
var _touch_moved := false
var _mouse_down := false
var _mouse_moved := false
var _mouse_origin := Vector2.ZERO

func _ready() -> void:
	zoom = Vector2.ONE
	_clamp_position()

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		# Touch still produces emulated mouse input for GUI buttons, not the map.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if event is InputEventMouseButton:
			_mouse_button(event)
		elif event is InputEventMouseMotion and _mouse_down:
			if _mouse_moved or event.position.distance_to(_mouse_origin) >= DRAG_THRESHOLD:
				position -= (event.relative if _mouse_moved else event.position - _mouse_origin) / zoom
				_mouse_moved = true
				_clamp_position()
	elif event is InputEventScreenTouch:
		_screen_touch(event)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		_screen_drag(event)

func _blocked(p: Vector2) -> bool:
	for control in blocking_controls:
		if control.is_visible_in_tree() and control.get_global_rect().has_point(p):
			return true
	return false

func _mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_mouse_down = not _blocked(event.position)
			_mouse_origin = event.position
			_mouse_moved = false
		else:
			var tapped := _mouse_down and not _mouse_moved and not _blocked(event.position)
			_mouse_down = false
			if tapped:
				map_tapped.emit(event.position)
	elif event.pressed and not _blocked(event.position):
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_apply_zoom(zoom.x + zoom_step)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_apply_zoom(zoom.x - zoom_step)

func _screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _blocked(event.position):
			return
		if _touches.is_empty():
			_touch_origin = event.position
			_touch_moved = false
		else:
			_touch_moved = true
		_touches[event.index] = event.position
	elif _touches.has(event.index):
		var tapped := not event.canceled and not _touch_moved and not _blocked(event.position)
		_touches.erase(event.index)
		if tapped:
			map_tapped.emit(event.position)

func _screen_drag(event: InputEventScreenDrag) -> void:
	var before := _touches.values()
	_touches[event.index] = event.position
	if _touches.size() == 1:
		if _touch_moved or event.position.distance_to(_touch_origin) >= DRAG_THRESHOLD:
			position -= (event.relative if _touch_moved else event.position - _touch_origin) / zoom
			_touch_moved = true
			_clamp_position()
	elif _touches.size() == 2:
		var after := _touches.values()
		var a0: Vector2 = before[0]
		var a1: Vector2 = before[1]
		var b0: Vector2 = after[0]
		var b1: Vector2 = after[1]
		var old_distance := a0.distance_to(a1)
		if old_distance > 0:
			_apply_zoom(zoom.x * b0.distance_to(b1) / old_distance)

## Smallest zoom at which the view still stays inside the map art.
func fitting_min_zoom() -> float:
	var view := get_viewport_rect().size
	if map_bounds.size.x <= 0.0 or map_bounds.size.y <= 0.0:
		return min_zoom
	return maxf(min_zoom, maxf(view.x / map_bounds.size.x, view.y / map_bounds.size.y))

func _apply_zoom(target_zoom: float) -> void:
	var z := clampf(target_zoom, fitting_min_zoom(), maxf(max_zoom, fitting_min_zoom()))
	zoom = Vector2(z, z)
	_clamp_position()

## Keeps the whole view over the map art, not only its centre.
func _clamp_position() -> void:
	var half := get_viewport_rect().size / zoom * 0.5
	var lo := map_bounds.position + half
	var hi := map_bounds.end - half
	var extra := pad_right / zoom.x
	hi.x += extra
	hi.y += pad_bottom / zoom.y
	position = Vector2(
		map_bounds.get_center().x + extra * 0.5 if lo.x > hi.x else clampf(position.x, lo.x, hi.x),
		map_bounds.get_center().y if lo.y > hi.y else clampf(position.y, lo.y, hi.y))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_down = false
		_touches.clear()
