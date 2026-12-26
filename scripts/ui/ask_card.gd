extends Control
## A question over the town: an advisor's face, a few lines and two buttons. The children write
## what it says in _fill; answer(false) is always safe (the phone's back key gives it).

signal chosen(go: bool)

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(middle)
	var card := PanelContainer.new()
	card.name = "Card"
	var paper := Paper.card()
	paper.bg_color = Paper.PAPER
	paper.border_color = Paper.GOLD
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(22)
	paper.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel", paper)
	card.custom_minimum_size.x = 530
	middle.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	_fill(v)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)

func _fill(_v: VBoxContainer) -> void:
	pass

func answer(go: bool) -> void:
	if is_queued_for_deletion():
		return
	hide()
	queue_free()
	chosen.emit(go)

## The face beside the title and one line under it.
func _head(v: VBoxContainer, face_path: String, title: String, under: String, color := Paper.INK) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	h.add_child(_pic(load(UiTheme.art_path(face_path)), Vector2(116, 128)))
	var c := VBoxContainer.new()
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(c)
	_line(c, title, 34, color, UiTheme.title_font())
	_line(c, under, 21, Paper.MUTED, UiTheme.bold_font())

func _pic(texture: Texture2D, size_: Vector2) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = texture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = size_
	return pic

## The two answers, the safe one first; the second is the wide one.
func _answers(v: VBoxContainer, later: String, go: String, color := Paper.GREEN) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for one in [["Later", later, false], ["Go", go, true]]:
		var b := UiTheme.button(one[1], one[2])
		b.name = one[0]
		Paper.paint(b, color if one[2] else Paper.NAVY)
		b.custom_minimum_size.y = 66
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.6 if one[2] else 1.0
		b.pressed.connect(answer.bind(one[2]))
		row.add_child(b)

func _line(to: Control, text: String, size_: int, color: Color, font: Font, wrap := true) -> Label:
	var l := UiTheme.label(text, size_, color, font)
	UiTheme.outline(l, 0)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	to.add_child(l)
	return l

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.1, 0.62))
