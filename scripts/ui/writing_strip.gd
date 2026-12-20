extends CanvasLayer
## Show the focused field above a landscape keyboard, including the welcome screen.
const UI := preload("res://scripts/ui/ui_theme.gd")
var strip := PanelContainer.new()
var preview: Label
var field: Control

func _ready() -> void:
	layer = 85
	name = "WritingStrip"
	add_child(strip)
	strip.add_theme_stylebox_override("panel", UI.frame("plaque"))
	strip.hide()
	var row := HBoxContainer.new()
	strip.add_child(row)
	var pen := TextureRect.new()
	pen.texture = UI.icon("kalem")
	pen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pen.custom_minimum_size = Vector2(44,44)
	row.add_child(pen)
	preview = UI.label("", 25, Color("fff5d9"), UI.bold_font())
	preview.clip_text = true
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(preview)
	var done := UI.button("Bitti", true)
	done.custom_minimum_size = Vector2(142,54)
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(func():
		if is_instance_valid(field):
			field.release_focus()
		DisplayServer.virtual_keyboard_hide()
		strip.hide())
	row.add_child(done)

func _process(_delta: float) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if not (focused is LineEdit or focused is TextEdit) or not focused.is_visible_in_tree():
		strip.hide()
		field = null
		return
	if focused is LineEdit and focused.secret:
		strip.hide()
		return
	field = focused
	var view := get_viewport().get_visible_rect().size
	var screen := DisplayServer.screen_get_size()
	var inset := 14.0
	if OS.has_feature("mobile") and screen.x > 0:
		var safe := DisplayServer.get_display_safe_area()
		inset += maxf(safe.position.x, screen.x - safe.end.x) * view.x / screen.x
	strip.position = Vector2(inset, 6)
	strip.size = Vector2(view.x - inset * 2, 72)
	strip.show()
	var value: String = focused.text
	var caret: int
	if focused is LineEdit:
		caret = focused.caret_column
	else:
		caret = focused.get_caret_column()
		for i in focused.get_caret_line():
			caret += focused.get_line(i).length() + 1
	var before := value.left(caret).replace("\n", "  ")
	var after := value.substr(caret).replace("\n", "  ")
	var font := preview.get_theme_font("font")
	before = before.right(120)
	while before.length() > 0 and font.get_string_size(before, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x > preview.size.x - 48:
		before = before.substr(1)
	preview.text = before + "│" + after.left(120)
