extends Control
## The first thing on screen: the grown town in the evening sun, seen from the
## sea (tools/gorsel/sehir3d/kapak_yap.py). The eye glides in, the golden name
## falls into place, the bar fills; then the big OYNA button and the store
## sign-in. On a new game the Vezir greets the player, tells the story in three
## lines and asks for a name.

signal finished

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const COVER := "res://assets/ui/kapak/acilis.webp"
const NAME := "res://assets/ui/kapak/payitaht.webp"
const CityAir := preload("res://scripts/city_air.gd")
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
var _entry: Control
var _drift: Tween
var _on_cover := false
var _birds: Control
var _tagline: Control
var _time := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = TextureRect.new()
	_on_cover = UiTheme.tall(get_viewport_rect().size) and ResourceLoader.exists(COVER)
	_bg.texture = load(COVER) if _on_cover else preload("res://assets/ui/iznik_08/safak.webp")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	if _on_cover:
		var alive := ShaderMaterial.new()
		alive.shader = preload("res://scripts/ui/kapak.gdshader")
		_bg.material = alive
	# The eye glides back from the town, then the picture breathes.
	_bg.scale = Vector2.ONE * 1.22
	_drift = _bg.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_drift.tween_property(_bg, "scale", Vector2.ONE, 3.4)
	_drift.finished.connect(func():
		_drift = _bg.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		_drift.tween_property(_bg, "scale", Vector2.ONE * 1.045, 10.0)
		_drift.tween_property(_bg, "scale", Vector2.ONE, 10.0))
	_birds = Control.new()
	_birds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_birds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_birds.draw.connect(_draw_birds)
	add_child(_birds)
	add_child(_dust())
	_shade = ColorRect.new()
	_shade.color = Color(0.04, 0.06, 0.12, 0.0)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	# The painting sinks into night blue where the bar and the button stand.
	_foot = TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.colors = PackedColorArray([Color("06182a00"), Color("06182a96"), Color("06182af0")])
	ramp.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ramp.fill_to = Vector2(0, 1)
	_foot.texture = ramp
	_foot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot)
	_title = TextureRect.new()
	_title.texture = load(NAME)
	_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_tagline = _make_tagline()
	add_child(_tagline)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	var rail := UiTheme.box(Color("06142488"), Color("e2b869"), 1, 11)
	var fill := UiTheme.box(Color("f0b440"), Color("fff0c4"), 0, 8)
	fill.border_width_top = 2
	fill.set_expand_margin_all(-3)
	_bar.add_theme_stylebox_override("background", rail)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	_count = UiTheme.label("", 19, Color("fff3df"), UiTheme.bold_font())
	UiTheme.outline(_count, 6)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_count.position.y = -36.0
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
	_title.scale = Vector2.ONE * 1.7
	_tagline.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 0.35)
	tw.parallel().tween_property(_title, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_tagline, "modulate:a", 1.0, 0.5).set_delay(0.7)
	tw.parallel().tween_property(_bar, "value", 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_after_loading)

## Thin gold rules on both sides of the line under the name.
func _make_tagline() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for i in 3:
		if i == 1:
			var words := UiTheme.label("KUR  ·  YÖNET  ·  FETHET", 23, Color("fff1cf"), UiTheme.title_font())
			UiTheme.outline(words, 5, Color("2a1408"))
			row.add_child(words)
			continue
		var rule := TextureRect.new()
		var fade := GradientTexture2D.new()
		fade.gradient = Gradient.new()
		fade.gradient.colors = PackedColorArray([Color("ffd98a00"), Color("ffd98a")] if i == 0 else [Color("ffd98a"), Color("ffd98a00")])
		fade.width = 90
		fade.height = 3
		rule.texture = fade
		rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(rule)
	return row

func _process(delta: float) -> void:
	_time += delta
	_birds.queue_redraw()

## Gulls that cross the evening sky and the harbour.
func _draw_birds() -> void:
	var view := _birds.size
	for i in 6:
		var a := _time * (0.05 + 0.012 * (i % 3)) + i * 1.9
		var high := i < 3
		var at := Vector2(view.x * (0.5 + 0.62 * cos(a)), view.y * ((0.27 if high else 0.70) + 0.035 * sin(a * 2.3 + i)))
		var beat := sin(_time * 6.0 + i * 2.1) * (0.35 + 0.65 * maxf(0.0, sin(_time * 0.8 + i)))
		CityAir.gull(_birds, at, sin(a) * 0.2, 0.55 if high else 1.05, beat)

static func _load_first(paths: Array) -> Texture2D:
	for p in paths:
		if ResourceLoader.exists(p):
			return load(p)
	return null

## Golden dust in the light, rising slowly.
func _dust() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Dust"
	var view := get_viewport_rect().size
	p.position = view * 0.5
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = view * 0.5
	p.amount = 34
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.direction = Vector2(0.3, -1)
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 22.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 4.0
	var glow := Gradient.new()
	glow.colors = PackedColorArray([Color("ffe9a800"), Color("ffe9a8b0"), Color("ffe9a800")])
	glow.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_ramp = glow
	return p

func _layout() -> void:
	var view := get_viewport_rect().size
	_bg.pivot_offset = view * Vector2(0.5, 0.6)
	_title.size = Vector2(view.x, minf(view.y * 0.24, 158))
	_title.position = Vector2(0, view.y * 0.12)
	_title.pivot_offset = _title.size * 0.5
	_foot.size = Vector2(view.x, view.y * 0.36)
	_foot.position = Vector2(0, view.y * 0.64)
	_place_entry()
	_bar.size = Vector2(minf(view.x * 0.5, 640.0), 22)
	_tagline.size = Vector2(view.x, 36)
	_tagline.position = Vector2(0, _title.position.y + _title.size.y - 2.0)
	_bar.position = Vector2((view.x - _bar.size.x) * 0.5, view.y * 0.8)
	_tip.size = Vector2(view.x, 40)
	_tip.position = Vector2(0, _bar.position.y + 34)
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
	_title.size = Vector2(view.x * 0.94, view.x * 0.94 * _title.texture.get_height() / _title.texture.get_width())
	_title.position = Vector2(view.x * 0.03, view.y * 0.075)
	_tagline.position.y = _title.position.y + _title.size.y + 2.0
	_title.pivot_offset = _title.size * 0.5
	_bar.size.x = view.x * 0.72
	_bar.position = Vector2(view.x * 0.14, view.y * 0.885)
	_foot.size.y = view.y * 0.30
	_foot.position.y = view.y * 0.70
	_tip.position.y = _bar.position.y + 32.0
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
	UiTheme.outline(who, 0)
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
	menu.add_theme_constant_override("separation", 14)
	add_child(menu)
	_entry = menu
	menu.sort_children.connect(_place_entry)
	var returning := bool(GameState.profile.get("intro", false))
	if returning:
		# Who is playing, so a returning player knows the save is there.
		var who := UiTheme.label("%s  ·  Seviye %d  ·  %s" % [GameState.profile["name"], int(GameState.player_level()["level"]), GameState.city["name"]], 22, Color("fff3df"), UiTheme.bold_font())
		who.name = "Who"
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		who.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var pill := UiTheme.box(Color("0d2745e6"), Color("e2b869"), 1, 20)
		pill.content_margin_left = 22
		pill.content_margin_right = 22
		pill.content_margin_top = 5
		pill.content_margin_bottom = 8
		who.add_theme_stylebox_override("normal", pill)
		menu.add_child(who)
	var enter := Button.new()
	enter.name = "Enter"
	enter.focus_mode = Control.FOCUS_NONE
	enter.text = "DEVAM ET" if returning else "OYNA"
	enter.custom_minimum_size = Vector2(430, 118)
	enter.add_theme_font_override("font", UiTheme.title_font())
	enter.add_theme_font_size_override("font_size", 50)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		enter.add_theme_color_override(state, Color("fffaf0"))
	UiTheme.outline(enter, 10, Color("0c3a1c"))
	_face(enter, "yesil")
	menu.add_child(enter)
	enter.pivot_offset = enter.custom_minimum_size * 0.5
	var beat := enter.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	beat.tween_property(enter, "scale", Vector2.ONE * 1.04, 0.8)
	beat.tween_property(enter, "scale", Vector2.ONE, 0.8)
	_shine(enter)
	# A button that does nothing yet has no place in a store build (data/features.json, "accounts").
	var sign_in: bool = get_node("/root/Social").built("accounts")
	if sign_in:
		menu.add_child(_store_button())
	var info := UiTheme.label(("Misafir olarak oynayabilirsin  ·  " if sign_in else "") + "Sürüm " + str(ProjectSettings.get_setting("application/config/version")), 17, Color("dbe6f2"))
	info.name = "Info"
	UiTheme.outline(info, 5)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(info)
	menu.modulate.a = 0.0
	menu.create_tween().tween_property(menu, "modulate:a", 1.0, 0.35)
	enter.pressed.connect(func():
		enter.disabled = true
		menu.hide()
		_begin_game())

## The buttons stand well above the lower edge, under the thumb and in the light.
func _place_entry() -> void:
	if not is_instance_valid(_entry):
		return
	var view := get_viewport_rect().size
	_entry.reset_size()
	var centre := 0.86 if UiTheme.tall(view) else 0.68
	_entry.position = Vector2((view.x - _entry.size.x) * 0.5, minf(view.y * centre - _entry.size.y * 0.5, view.y - _entry.size.y - 20.0))

## Painted button face (assets/ui/premium), or the plain key while it is missing.
func _face(b: Button, color: String) -> void:
	var path := "res://assets/ui/premium/dugme_%s.webp" % color
	for state in ["normal", "hover", "pressed"]:
		if ResourceLoader.exists(path):
			var t := StyleBoxTexture.new()
			t.texture = load(path)
			t.modulate_color = Color(0.82, 0.82, 0.82) if state == "pressed" else Color.WHITE
			t.set_texture_margin_all(0)
			b.add_theme_stylebox_override(state, t)
		else:
			b.add_theme_stylebox_override(state, Paper.key(Paper.GREEN if color == "yesil" else Paper.NAVY, "pressed" if state == "pressed" else "normal"))

## A glint that runs over the button every few seconds.
func _shine(b: Button) -> void:
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	b.add_child(clip)
	var ray := Polygon2D.new()
	ray.polygon = PackedVector2Array([Vector2(30, 0), Vector2(74, 0), Vector2(44, 120), Vector2(0, 120)])
	ray.color = Color(1, 1, 1, 0.22)
	ray.position.x = -90
	clip.add_child(ray)
	var run := ray.create_tween().set_loops()
	run.tween_interval(1.8)
	run.tween_property(ray, "position:x", 460.0, 0.7).from(-90.0).set_trans(Tween.TRANS_SINE)

## The store's sign-in. The game is not in the store yet, so the button says
## when it will work instead of pretending to sign in.
func _store_button() -> Button:
	var ios := OS.get_name() in ["iOS", "macOS"]
	var b := Button.new()
	b.name = "Store"
	b.focus_mode = Control.FOCUS_NONE
	b.text = "Apple ile giriş yap" if ios else "Google Play ile giriş yap"
	b.icon = UiTheme.icon("oyuncu") if ios else preload("res://assets/ui/premium/oynat.svg")
	b.expand_icon = false
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(360, 66)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_constant_override("h_separation", 12)
	b.add_theme_constant_override("icon_max_width", 32)
	b.add_theme_font_override("font", UiTheme.bold_font())
	b.add_theme_font_size_override("font_size", 24)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color("23303f"))
	for state in ["normal", "hover", "pressed"]:
		var face := UiTheme.box(Color("ffffff") if state != "pressed" else Color("dfe5ec"), Color("c9d2dc"), 1, 33)
		face.border_width_bottom = 2 if state == "pressed" else 5
		face.shadow_color = Color(0, 0, 0, 0.35)
		face.shadow_size = 8
		face.content_margin_left = 24
		face.content_margin_right = 28
		b.add_theme_stylebox_override(state, face)
	b.pressed.connect(func():
		b.text = "Mağazada yayınlanınca açılacak"
		b.icon = null
		get_tree().create_timer(2.4).timeout.connect(func():
			if is_instance_valid(b):
				b.text = "Apple ile giriş yap" if ios else "Google Play ile giriş yap"
				b.icon = UiTheme.icon("oyuncu") if ios else preload("res://assets/ui/premium/oynat.svg")))
	return b

func _begin_game() -> void:
	if bool(GameState.profile.get("intro", false)):
		_finish()
		return
	var tw := create_tween().set_parallel()
	# A new game: the Vezir tells why we are here.
	tw.tween_property(_title, "modulate:a", 0.0, 0.3)
	tw.tween_property(_tagline, "modulate:a", 0.0, 0.3)
	tw.tween_property(_shade, "color:a", 0.38, 0.4)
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
		GameState.set_tutor(0)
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
