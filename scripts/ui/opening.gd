extends Control
## The first thing on screen: the cover painting, the title and a loading bar
## with its percentage, then one big button; on a new game the Vezir then greets the player, tells the story in three
## lines and asks for a name. Art: assets/ui/acilis.png (else the SVG) and
## assets/ui/characters/vezir_boy.png (else the round portrait).

signal finished

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const COVER := "res://assets/ui/kapak/acilis.webp"
const TIPS := [
	"Kaynaklar sen yokken de birikir.",
	"Divan büyüdükçe şehrin nüfusu artar.",
	"Medrese'de âlimler ilim üretir; ilimle yeni binalar açılır.",
	"Kahve ikramı halkı memnun eder.",
	"Binaların üstündeki keselere dokun: hediyeyi topla!",
]
const STORY := [
	"Hoş geldin Beyim! Sultanımız seni bu kıyıya sancakbeyi atadı.",
	"Şimdilik birkaç ev, bir Divan ve umut dolu bir halk var. Burayı denizlere hükmeden bir Payitaht yapacağız.",
	"Ben vezirin olacağım; her adımda yanındayım. Önce adını öğreneyim: halk seni nasıl ansın?",
]

var _bg: TextureRect
var _shade: ColorRect
var _title: TextureRect
var _bar: ProgressBar
var _tip: Label
var _count: Label
var _foot: TextureRect
var _story: Control
var _speech: Label
var _next: Button
var _name_row: HBoxContainer
var _name_edit: LineEdit
var _hero: TextureRect
var _step := -1
var _typing: Tween

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = TextureRect.new()
	_bg.texture = load(COVER) if UiTheme.tall(get_viewport_rect().size) and ResourceLoader.exists(COVER) else preload("res://assets/ui/iznik_08/safak.webp")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_shade = ColorRect.new()
	_shade.color = Color(0.04, 0.06, 0.12, 0.0)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	# The painting sinks into night blue where the bar and the button stand.
	_foot = TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.colors = PackedColorArray([Color("071a3000"), Color("071a30d8"), Color("071a30")])
	ramp.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	ramp.fill_to = Vector2(0, 1)
	_foot.texture = ramp
	_foot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot)
	_title = TextureRect.new()
	_title.texture = preload("res://assets/ui/iznik_08/payitaht.webp")
	_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	var rail := UiTheme.box(Color("0a2038"), Color("e2b869"), 2, 15)
	var fill := UiTheme.box(Color("e9a93a"), Color("ffe3a0"), 0, 12)
	fill.border_width_top = 3
	fill.set_expand_margin_all(-4)
	_bar.add_theme_stylebox_override("background", rail)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	_count = UiTheme.label("", 19, Color("fff3df"), UiTheme.bold_font())
	UiTheme.outline(_count, 6)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar.add_child(_count)
	_bar.value_changed.connect(func(v: float): _count.text = "Şehir hazırlanıyor  %%%d" % roundi(v * 100.0))
	_tip = UiTheme.label(TIPS[randi() % TIPS.size()], 22, Color("f6ecd6"), UiTheme.bold_font())
	UiTheme.outline(_tip, 6)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tip)
	_build_story()
	_layout()
	get_viewport().size_changed.connect(_layout)
	_title.modulate.a = 0.0
	_title.scale = Vector2.ONE * 0.8
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(_title, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_bar, "value", 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_after_loading)

static func _load_first(paths: Array) -> Texture2D:
	for p in paths:
		if ResourceLoader.exists(p):
			return load(p)
	return null

func _layout() -> void:
	var view := get_viewport_rect().size
	_title.size = Vector2(view.x, minf(view.y * 0.24, 158))
	_title.position = Vector2(0, view.y * 0.12)
	_title.pivot_offset = _title.size * 0.5
	_foot.size = Vector2(view.x, view.y * 0.36)
	_foot.position = Vector2(0, view.y * 0.64)
	_bar.size = Vector2(minf(view.x * 0.5, 640.0), 32)
	_bar.position = Vector2((view.x - _bar.size.x) * 0.5, view.y * 0.8)
	_tip.size = Vector2(view.x, 40)
	_tip.position = Vector2(0, _bar.position.y + 40)
	if _story and UiTheme.tall(view):
		_layout_tall(view)
	elif _story:
		var hw := clampf(view.x * 0.3, 300.0, 440.0)
		_story.size = view
		_hero.size = Vector2(hw, minf(view.y * 0.92, hw * 1.33))
		_hero.position = Vector2(view.x * 0.04, view.y - _hero.size.y)
		var box: Control = _story.get_node("Box")
		box.position.x = _hero.position.x + hw + 10.0
		box.size = Vector2(view.x - box.position.x - view.x * 0.05, 0)
		_speech.custom_minimum_size.x = box.size.x - 64.0
		_place_box.call_deferred()

## Upright: the Vezir stands large at the bottom, his words above the button.
func _layout_tall(view: Vector2) -> void:
	_title.size = Vector2(view.x * 0.94, view.y * 0.17)
	_title.position = Vector2(view.x * 0.03, view.y * 0.035)
	_title.pivot_offset = _title.size * 0.5
	_bar.size.x = view.x * 0.8
	_bar.position = Vector2(view.x * 0.1, view.y * 0.87)
	_tip.position.y = _bar.position.y + 42.0
	_tip.position.x = view.x * 0.06
	_tip.size.x = view.x * 0.88
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.size = view
	var hh := view.y * 0.62
	_hero.size = Vector2(hh * 0.5, hh)
	_hero.position = Vector2((view.x - _hero.size.x) * 0.5, view.y * 0.1)
	var box: Control = _story.get_node("Box")
	box.position.x = 18.0
	box.size = Vector2(view.x - 36.0, 0)
	_speech.custom_minimum_size.x = box.size.x - 64.0
	_place_box.call_deferred()

## Keep the speech centred on the screen as its lines grow.
func _place_box() -> void:
	var box: Control = _story.get_node("Box")
	box.size.y = 0
	if UiTheme.tall(get_viewport_rect().size):
		box.position.y = get_viewport_rect().size.y - box.get_combined_minimum_size().y - 40.0
		return
	box.position.y = maxf(8.0, (get_viewport_rect().size.y - box.get_combined_minimum_size().y) * 0.5)

func _build_story() -> void:
	_story = Control.new()
	_story.name = "Story"
	_story.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story.hide()
	add_child(_story)
	_hero = TextureRect.new()
	_hero.texture = _load_first(["res://assets/ui/characters/vezir_boy.png", "res://assets/ui/characters/vezir_boy.webp", "res://assets/ui/vezir.svg"])
	_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_story.add_child(_hero)
	var box := PanelContainer.new()
	box.name = "Box"
	var paper := Paper.card()
	paper.bg_color = Paper.PAPER
	paper.border_color = Paper.GOLD
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(24)
	paper.content_margin_left = 30
	paper.content_margin_right = 30
	paper.content_margin_top = 22
	paper.content_margin_bottom = 22
	box.add_theme_stylebox_override("panel", paper)
	_story.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	box.add_child(v)
	var who := UiTheme.title("Vezir", 30)
	who.add_theme_color_override("font_color", Paper.HEAD)
	v.add_child(who)
	_speech = UiTheme.label("", 30, Color("3b2412"), UiTheme.bold_font())
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_speech)
	_name_row = HBoxContainer.new()
	_name_row.add_theme_constant_override("separation", 12)
	_name_row.hide()
	v.add_child(_name_row)
	_name_edit = LineEdit.new()
	_name_edit.name = "NameEdit"
	_name_edit.text = String(GameState.profile.get("name", "Bey"))
	_name_edit.max_length = 20
	_name_edit.custom_minimum_size = Vector2(320, 64)
	_name_edit.add_theme_font_size_override("font_size", 28)
	_name_edit.add_theme_color_override("font_color", Color("3b2412"))
	_name_edit.add_theme_stylebox_override("normal", UiTheme.box(Color("fffaf0"), Color("b88a3a"), 3, 12))
	_name_edit.add_theme_stylebox_override("focus", UiTheme.box(Color("fffaf0"), Color("2a9d9f"), 3, 12))
	_name_edit.placeholder_text = "Adın"
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_row.add_child(_name_edit)
	_next = UiTheme.button("Devam", true)
	for state in ["normal", "hover", "pressed"]:
		_next.add_theme_stylebox_override(state, Paper.key(Paper.GREEN, "pressed" if state == "pressed" else "normal"))
	_next.name = "Next"
	_next.custom_minimum_size = Vector2(240, 64)
	_next.add_theme_font_size_override("font_size", 28)
	_next.add_theme_font_override("font", UiTheme.title_font())
	_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next.pressed.connect(_advance)
	v.add_child(_next)

func _after_loading() -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(_bar, "modulate:a", 0.0, 0.25)
	tw.tween_property(_tip, "modulate:a", 0.0, 0.25)
	var menu := VBoxContainer.new()
	menu.name = "Entry"
	menu.add_theme_constant_override("separation", 12)
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	menu.offset_bottom = -26
	var returning := bool(GameState.profile.get("intro", false))
	if returning:
		# Who is playing, so a returning player knows the save is there.
		var who := UiTheme.label("%s  ·  Seviye %d  ·  %s" % [GameState.profile["name"], int(GameState.player_level()["level"]), GameState.city["name"]], 22, Color("fff3df"), UiTheme.bold_font())
		who.name = "Who"
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var pill := UiTheme.box(Color("0d2745e6"), Color("e2b869"), 1, 20)
		pill.content_margin_top = 6
		pill.content_margin_bottom = 8
		who.add_theme_stylebox_override("normal", pill)
		menu.add_child(who)
	var enter := Button.new()
	enter.name = "Enter"
	enter.focus_mode = Control.FOCUS_NONE
	enter.text = "DEVAM ET" if returning else "OYNA"
	enter.custom_minimum_size = Vector2(360, 92)
	enter.add_theme_font_override("font", UiTheme.title_font())
	enter.add_theme_font_size_override("font_size", 40)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		enter.add_theme_color_override(state, Color("fffaf0"))
	UiTheme.outline(enter, 8, Color("124a26"))
	for state in ["normal", "hover", "pressed"]:
		var face: StyleBoxFlat = Paper.key(Paper.GREEN, "pressed" if state == "pressed" else "normal").duplicate()
		face.set_corner_radius_all(26)
		face.border_color = Color("e9b44c")
		face.set_border_width_all(3)
		face.border_width_bottom = 4 if state == "pressed" else 9
		face.shadow_color = Color(0, 0, 0, 0.45)
		face.shadow_size = 10
		enter.add_theme_stylebox_override(state, face)
	menu.add_child(enter)
	enter.pivot_offset = enter.custom_minimum_size * 0.5
	var beat := enter.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	beat.tween_property(enter, "scale", Vector2.ONE * 1.045, 0.7)
	beat.tween_property(enter, "scale", Vector2.ONE, 0.7)
	var info := UiTheme.label("Sürüm " + str(ProjectSettings.get_setting("application/config/version")), 17, Color("cfdceb"))
	UiTheme.outline(info, 4)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(info)
	menu.modulate.a = 0.0
	menu.create_tween().tween_property(menu, "modulate:a", 1.0, 0.35)
	enter.pressed.connect(func():
		enter.disabled = true
		menu.hide()
		_begin_game())

func _begin_game() -> void:
	if bool(GameState.profile.get("intro", false)):
		_finish()
		return
	var tw := create_tween().set_parallel()
	# A new game: the Vezir tells why we are here.
	tw.tween_property(_title, "modulate:a", 0.0, 0.3)
	tw.tween_property(_shade, "color:a", 0.45, 0.4)
	tw.chain().tween_callback(func():
		_story.show()
		_hero.position.x -= 400.0
		var slide := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		slide.tween_property(_hero, "position:x", _hero.position.x + 400.0, 0.5)
		_advance())

## Next line; a tap while the words still appear shows the whole line.
func _advance() -> void:
	if _typing and _typing.is_running():
		_typing.kill()
		_speech.visible_ratio = 1.0
		return
	if _step == STORY.size() - 1:
		if not GameState.set_player_name(_name_edit.text):
			_name_edit.modulate = Color(1, 0.6, 0.5)
			return
		GameState.profile["intro"] = true
		GameState.save_game()
		_finish()
		return
	_step += 1
	_speech.text = STORY[_step]
	_speech.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(_speech, "visible_ratio", 1.0, STORY[_step].length() * 0.025)
	var last := _step == STORY.size() - 1
	_name_row.visible = last
	_place_box.call_deferred()
	_next.text = "Başlayalım!" if last else "Devam"
	Audio.play("tap")

func _gui_input(event: InputEvent) -> void:
	if _story.visible and event is InputEventMouseButton and event.pressed and _step < STORY.size() - 1:
		_advance()

func _finish() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func():
		finished.emit()
		queue_free())
