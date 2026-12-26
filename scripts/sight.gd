extends RefCounted
## What the camera sees, worked out once in a frame for everyone who asks. Whoever stands outside it
## need not move or be drawn; whoever is seen moves STEP by STEP, thirty times a second: a flag, a
## walker or smoke looks no better at sixty, and a phone has the time for something else.

const STEP := 0.031

## The render layer of the maps: a page over the whole screen switches it off, and nobody there moves.
const MAPS := 2
static var covered := false

static func cover(on: Viewport, yes: bool) -> void:
	if yes == covered:
		return
	covered = yes
	_frame = -1
	on.set_canvas_cull_mask_bit(MAPS - 1, not yes)

static var _frame := -1
static var _view := Rect2()

## The part of the map on the screen, in the map's own units.
static func view(on: CanvasItem) -> Rect2:
	var now := Engine.get_process_frames()
	if now != _frame:
		_frame = now
		_view = Rect2(Vector2(1e8, 1e8), Vector2.ZERO) if covered else on.get_canvas_transform().affine_inverse() * on.get_viewport_rect()
	return _view

static func sees(on: CanvasItem, at: Vector2, more := 160.0) -> bool:
	return view(on).grow(more).has_point(at)
