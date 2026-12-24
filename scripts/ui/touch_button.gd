extends Button
## A small button that takes touches a little outside its picture: a finger needs about
## 40 dp, the chips of the top bar are drawn lower than that.

var reach := Vector4.ZERO   # extra left, top, right, bottom

func _has_point(point: Vector2) -> bool:
	return Rect2(-reach.x, -reach.y, size.x + reach.x + reach.z, size.y + reach.y + reach.w).has_point(point)

func _ready() -> void:
	button_down.connect(_spring.bind(0.92, 0.06))
	button_up.connect(_spring.bind(1.0, 0.25))

func _spring(to: float, time: float) -> void:
	pivot_offset = size * 0.5
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(self, "scale", Vector2.ONE * to, time)
