extends Button
## A picture button: a big icon with a short caption under it, a count badge
## in the corner, a springy press and a soft pulse when it wants attention.
## The icon comes from assets/ui/icons/<name>.png if one has been delivered,
## else the SVG placeholder of the same name (UiTheme.icon).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

## Small text in a red (or gold) bubble on the top-right corner; "" hides it.
var badge := "":
	set(v):
		if badge != v:
			badge = v
			queue_redraw()
var badge_gold := false
## Pulses the glow ring (unread reports, an attack coming).
var attention := false:
	set(v):
		attention = v
		set_process(v)
		if not v:
			_glow = 0.0
			queue_redraw()
var icon_name := ""
var _glow := 0.0
var _time := 0.0
var _tween: Tween

static func make(node_name: String, icon_id: String, caption: String, tile := Vector2(66, 70)) -> Button:
	var b: Button = new()
	b.name = node_name
	b.text = caption
	b.set_icon_name(icon_id)
	b.custom_minimum_size = tile
	return b

func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	expand_icon = true
	clip_text = false
	add_theme_font_size_override("font_size", 17)
	add_theme_constant_override("icon_max_width", 46)
	add_theme_constant_override("h_separation", 0)
	set_process(false)
	# Tight padding: the tile is mostly picture.
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = (UiTheme.raised(UiTheme.C_SECONDARY, Color("956b48"), state == "pressed") if state != "disabled"
			else UiTheme.box(Color("382d25"), Color("6b543d"), 1, 8))
		if state == "hover":
			sb.bg_color = UiTheme.C_SECONDARY.lightened(0.08)
		sb.content_margin_left = 3
		sb.content_margin_right = 3
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		add_theme_stylebox_override(state, sb)

func _ready() -> void:
	add_theme_font_override("font", UiTheme.bold_font())
	resized.connect(func(): pivot_offset = size * 0.5)
	pivot_offset = size * 0.5
	button_down.connect(func(): _spring(0.88, 0.07))
	button_up.connect(func(): _spring(1.0, 0.28))
	mouse_entered.connect(func(): if not disabled: _spring(1.05, 0.12))
	mouse_exited.connect(func(): _spring(1.0, 0.15))

func set_icon_name(id: String) -> void:
	icon_name = id
	icon = UiTheme.icon(id)

func _spring(to: float, time: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE * to, time)

func _process(delta: float) -> void:
	_time += delta
	_glow = 0.5 + 0.5 * sin(_time * 4.0)
	queue_redraw()

func _draw() -> void:
	if attention:
		var r := Rect2(Vector2.ZERO, size).grow(2.0)
		draw_rect(r, Color(1.0, 0.55, 0.3, 0.35 + 0.45 * _glow), false, 3.0)
	if badge == "":
		return
	var font := UiTheme.bold_font()
	var fs := 17
	var w := maxf(font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12.0, 24.0)
	var box := Rect2(Vector2(size.x - w + 6.0, -6.0), Vector2(w, 24.0))
	var fill := Color("d9a441") if badge_gold else Color("b8362b")
	var sb := UiTheme.box(fill, Color("2b1d12"), 2, 12)
	draw_style_box(sb, box)
	draw_string(font, box.position + Vector2(0, 17), badge, HORIZONTAL_ALIGNMENT_CENTER, w, fs,
		Color("2b1d12") if badge_gold else Color("fff3df"))
