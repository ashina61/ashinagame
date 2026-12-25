extends PanelContainer
## While an ornament is looked at in the player's own town (feast_shop.gd): what it is, and the way back.

signal done
signal left        # the player went somewhere else

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")

var watch: Callable
var _age := 0.0

func _process(delta: float) -> void:
	_age += delta
	if _age > 0.5 and watch.is_valid() and not watch.call():
		set_process(false)
		left.emit()

func setup(title: String) -> void:
	name = "TryBar"
	var paper := Paper.card(true)
	paper.set_content_margin_all(16)
	add_theme_stylebox_override("panel", paper)
	theme = Paper.theme()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	add_child(h)
	var l := UiTheme.label("%s\nBu bir deneme, daha senin değil." % title, 21, Paper.INK, UiTheme.bold_font())
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(l)
	var b := Button.new()
	b.name = "Back"
	b.text = "Geri dön"
	b.custom_minimum_size = Vector2(170, 60)
	Paper.paint(b, Paper.NAVY)
	b.pressed.connect(func(): done.emit())
	h.add_child(b)
	set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	grow_vertical = GROW_DIRECTION_BEGIN
	offset_left = 16
	offset_right = -16
	offset_top = -222
	offset_bottom = -222
