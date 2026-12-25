extends Control
## "Bir talim yapalım mı?": once, some advices into the game, the Serasker invites the player to a
## raid that costs nothing. Later is a full answer: the way stays open in Menü › Savaş provası.

signal chosen(go: bool)

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")

func _ready() -> void:
	name = "PracticeCard"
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
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	var face := TextureRect.new()
	face.texture = load(UiTheme.art_path("res://assets/ui/advisor_serasker.svg"))
	face.custom_minimum_size = Vector2(116, 128)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(face)
	var c := VBoxContainer.new()
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(c)
	_line(c, "Talim akını", 34, Paper.INK, UiTheme.title_font())
	_line(c, "Serasker seni talim meydanına çağırıyor.", 21, Paper.MUTED, UiTheme.bold_font())
	_line(v, "Bir akını baştan sona sen yönet: otağını kur, orduyu diz, hücum emrini ver. Askerler ödünç; kimse ölmez, şehrin himayesi sürer.", 22, Paper.INK, UiTheme.bold_font())
	var gift := HBoxContainer.new()
	gift.alignment = BoxContainer.ALIGNMENT_CENTER
	gift.add_theme_constant_override("separation", 8)
	v.add_child(gift)
	_line(gift, "Kazanırsan", 21, Paper.MUTED, UiTheme.bold_font(), false)
	for res in GameState.PRACTICE_GIFT:
		var pic := TextureRect.new()
		pic.texture = UiTheme.resource_icon(res)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(36, 36)
		gift.add_child(pic)
		_line(gift, str(GameState.PRACTICE_GIFT[res]), 23, Paper.INK, UiTheme.bold_font(), false)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for one in [["Later", "Sonra", false], ["Go", "Talime çık", true]]:
		var b := UiTheme.button(one[1], one[2])
		b.name = one[0]
		Paper.paint(b, Paper.GREEN if one[2] else Paper.NAVY)
		b.custom_minimum_size.y = 66
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 1.6 if one[2] else 1.0
		b.pressed.connect(answer.bind(one[2]))
		row.add_child(b)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)

func answer(go: bool) -> void:
	if is_queued_for_deletion():
		return
	hide()
	queue_free()
	chosen.emit(go)

func _line(to: Control, text: String, size_: int, color: Color, font: Font, wrap := true) -> void:
	var l := UiTheme.label(text, size_, color, font)
	UiTheme.outline(l, 0)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	to.add_child(l)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.05, 0.1, 0.62))
