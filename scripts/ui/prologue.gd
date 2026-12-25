extends Control
## How a new player's story begins: the last fort of the coast holds out against a
## siege (the battle film, with black bars and a few words), then the Vezir hands over
## the coast, and the player picks a name, a colour and an arma. Skippable to the names.

signal done

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Film := preload("res://scripts/ui/battle_film.gd")
const Sancak := preload("res://scripts/sancak.gd")
## [second, words]
const TALE := [
	[0.3, "Kıyının son kalesi kuşatma altında."],
	[4.0, "Surlarda bir avuç asker var. Kimse geri adım atmıyor."],
	[9.0, "Şafak sökerken düşman çözülüyor…"],
	[12.0, "Kale ayakta kaldı!"],
]
const SPEECH := [
	"Hoş geldin! Kale kurtuldu, şimdi bu kıyının bir sahibi olsun istiyoruz. Sultanımız seni sancakbeyi seçti.",
	"Birkaç ev, bir Divan ve umutlu bir halk var. Burayı denizlere hükmeden bir Payitaht yapacağız. Ben vezirinim, hep yanındayım.",
]
## Made-up names; none of a known person.
const EPITHETS := ["Yaman", "Demir", "Tunç", "Şahin", "Poyraz", "Çelik", "Kuzgun", "Fırtına", "Alaca", "Yıldırım"]
const NAMES := ["Yakup", "Salih", "Hamza", "Nuri", "Tahir", "Elif", "Zeynep", "Nergis", "Defne", "Asude", "İdris", "Meryem"]

var _film: Control
var _bars: Control
var _words: Label
var _time := 0.0
var _line := -1
var _talk: Control
var _speech: Label
var _next: Button
var _said := -1
var _typing: Tween
var _pick: Control
var _cloth: Control
var _name_edit: LineEdit
var _wind := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var night := ColorRect.new()
	night.name = "Night"
	night.color = Color("060c16")
	night.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(night)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
	_play_film()

# --- The siege --------------------------------------------------------------------------------

func _play_film() -> void:
	var fight: Dictionary = GameState.Battle.fight({"azap": 60, "kemankes": 30, "mancinik": 14}, {"azap": 60, "yeniceri": 40, "kemankes": 50, "topcu": 2}, 5)
	_film = Film.new()
	_film.name = "Film"
	_film.setup(fight, false, true, {"color": Color("2b2f3a"), "emblem": "ruzgar"})
	_film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_film)
	_film.quiet = true
	_film.start()
	_film.finished.connect(_end_film)
	_bars = Control.new()
	_bars.name = "Bars"
	_bars.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(func():
		var high := _bars.size.y * 0.13
		var ink := Color("060c16")
		var none := Color(ink, 0.0)
		_bars.draw_rect(Rect2(0, 0, _bars.size.x, high * 0.8), ink)
		_bars.draw_polygon(PackedVector2Array([Vector2(0, high * 0.8), Vector2(_bars.size.x, high * 0.8), Vector2(_bars.size.x, high * 1.25), Vector2(0, high * 1.25)]), PackedColorArray([ink, ink, none, none]))
		var y := _bars.size.y - high * 1.35
		_bars.draw_rect(Rect2(0, y, _bars.size.x, high * 1.4), ink)
		_bars.draw_polygon(PackedVector2Array([Vector2(0, y - high * 0.45), Vector2(_bars.size.x, y - high * 0.45), Vector2(_bars.size.x, y), Vector2(0, y)]), PackedColorArray([none, none, ink, ink])))
	add_child(_bars)
	_words = UiTheme.label("", 27, Color("fff1cf"), UiTheme.title_font())
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.anchor_left = 0.06
	_words.anchor_right = 0.94
	_words.anchor_top = 0.83
	_words.anchor_bottom = 0.95
	_words.offset_left = 0
	_words.offset_right = 0
	_bars.add_child(_words)
	var skip := Button.new()
	skip.name = "Skip"
	skip.text = "Geç  ›"
	skip.focus_mode = Control.FOCUS_NONE
	skip.custom_minimum_size = Vector2(110, 54)
	skip.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed"]:
		skip.add_theme_stylebox_override(state, UiTheme.box(Color("13233fb0"), Color("d9b26a"), 1, 27))
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.position += Vector2(-130, 34)
	skip.pressed.connect(_end_film)
	_bars.add_child(skip)

func _process(delta: float) -> void:
	_wind += delta
	if _cloth:
		_cloth.queue_redraw()
	if not _film:
		return
	_film.advance(delta * 1.15)
	if not _film:
		return
	_time += delta
	if _line + 1 < TALE.size() and _time >= TALE[_line + 1][0]:
		_line += 1
		_words.modulate.a = 0.0
		_words.text = TALE[_line][1]
		_words.create_tween().tween_property(_words, "modulate:a", 1.0, 0.5)

func _end_film() -> void:
	if not _film:
		return
	var film := _film
	_film = null
	var tw := create_tween()
	tw.tween_property(film, "modulate:a", 0.0, 0.35)
	tw.parallel().tween_property(_bars, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func():
		film.queue_free()
		_bars.queue_free()
		_meet_vezir())

# --- The Vezir --------------------------------------------------------------------------------

func _cover(dark: float) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/kapak/sehir.webp")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate = Color(dark, dark, dark * 1.08)
	return pic

func _meet_vezir() -> void:
	_talk = Control.new()
	_talk.name = "Talk"
	_talk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_talk.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_say())
	add_child(_talk)
	_talk.add_child(_cover(0.62))
	var tall := UiTheme.tall(size)
	var hero := TextureRect.new()
	hero.texture = load("res://assets/ui/characters/vezir_boy.webp")
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var high := size.y * (0.80 if tall else 0.95)
	hero.size = Vector2(high * 0.5, high)
	hero.position = Vector2((size.x - hero.size.x) * (0.5 if tall else 0.08), size.y * (0.12 if tall else 0.05))
	_talk.add_child(hero)
	var goal := hero.position.x
	hero.position.x -= 380.0
	hero.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(hero, "position:x", goal, 0.5)
	var box := PanelContainer.new()
	box.name = "Box"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := Paper.card()
	paper.bg_color = Paper.PAPER
	paper.border_color = Paper.GOLD
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(24)
	for side in ["left", "right"]:
		paper.set("content_margin_" + side, 28.0)
	paper.content_margin_top = 18
	paper.content_margin_bottom = 20
	box.add_theme_stylebox_override("panel", paper)
	_talk.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	box.add_child(v)
	v.add_child(UiTheme.label("Vezir", 28, Paper.HEAD, UiTheme.title_font()))
	_speech = UiTheme.label("", 25, Paper.INK, UiTheme.bold_font())
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_speech)
	_next = _key("Devam")
	_next.name = "Next"
	_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next.custom_minimum_size = Vector2(230, 64)
	_next.pressed.connect(_say)
	v.add_child(_next)
	var wide := size.x - 36.0 if tall else size.x * 0.5
	_speech.custom_minimum_size.x = wide - 62.0
	# As high as its longest speech, so it does not jump.
	_speech.text = SPEECH[1]
	box.size = Vector2(wide, 0)
	_say()
	await get_tree().process_frame
	if is_instance_valid(box):
		_speech.custom_minimum_size.y = _speech.get_line_height() * 5.0
		box.reset_size()
		box.position = Vector2(18.0 if tall else size.x * 0.46, size.y - box.size.y - 34.0)

## Next line; a tap while the words still appear shows the whole line.
func _say() -> void:
	if _typing and _typing.is_running():
		_typing.kill()
		_speech.visible_ratio = 1.0
		return
	if _said == SPEECH.size() - 1:
		_choose()
		return
	_said += 1
	Audio.play("tap")
	_speech.text = SPEECH[_said]
	_speech.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(_speech, "visible_ratio", 1.0, SPEECH[_said].length() * 0.02)

# --- Name and sancak --------------------------------------------------------------------------

func _choose() -> void:
	if _pick:
		return
	_pick = Control.new()
	_pick.name = "Pick"
	_pick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_pick)
	_pick.add_child(_cover(0.5))
	_talk.create_tween().tween_property(_talk, "modulate:a", 0.0, 0.2).finished.connect(_talk.queue_free)
	_pick.modulate.a = 0.0
	_pick.create_tween().tween_property(_pick, "modulate:a", 1.0, 0.3)
	var tall := UiTheme.tall(size)
	var card := PanelContainer.new()
	card.name = "Card"
	var paper := Paper.card()
	paper.bg_color = Paper.PAPER
	paper.border_color = Paper.GOLD
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(24)
	paper.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel", paper)
	_pick.add_child(card)
	_cloth = Control.new()
	_cloth.name = "Cloth"
	_cloth.clip_contents = true
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloth.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cloth.draw.connect(_draw_cloth)
	_pick.add_child(_cloth)
	var head := UiTheme.label("Sancağını kaldır", 36, Color("fff1cf"), UiTheme.title_font())
	UiTheme.outline(head, 8, Color("1a0f08"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pick.add_child(head)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	card.add_child(v)
	v.add_child(_small("Halk seni nasıl ansın?"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_name_edit = LineEdit.new()
	_name_edit.name = "NameEdit"
	_name_edit.max_length = 20
	_name_edit.text = _any_name()
	_name_edit.placeholder_text = "Adın"
	_name_edit.custom_minimum_size = Vector2(0, 60)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.add_theme_font_size_override("font_size", 27)
	_name_edit.add_theme_color_override("font_color", Paper.INK)
	_name_edit.add_theme_color_override("caret_color", Paper.INK)
	_name_edit.add_theme_color_override("font_placeholder_color", Color(Paper.MUTED, 0.7))
	_name_edit.add_theme_stylebox_override("normal", UiTheme.box(Color("fffaf0"), Color("b88a3a"), 2, 12))
	_name_edit.add_theme_stylebox_override("focus", UiTheme.box(Color("fffaf0"), Color("2a9d9f"), 3, 12))
	_name_edit.text_changed.connect(func(_t): _name_edit.modulate = Color.WHITE)
	row.add_child(_name_edit)
	var dice := _key("Değiştir", Paper.NAVY)
	dice.name = "Dice"
	dice.custom_minimum_size = Vector2(128, 60)
	dice.add_theme_font_size_override("font_size", 21)
	dice.pressed.connect(func():
		Audio.play("tap")
		_name_edit.modulate = Color.WHITE
		_name_edit.text = _any_name())
	row.add_child(dice)
	v.add_child(_small("Sancağının rengi"))
	var colours := HFlowContainer.new()
	colours.name = "Colours"
	colours.alignment = FlowContainer.ALIGNMENT_CENTER
	colours.add_theme_constant_override("h_separation", 14)
	colours.add_theme_constant_override("v_separation", 10)
	v.add_child(colours)
	for i in GameState.FLAG_COLORS.size():
		var b := Button.new()
		b.name = "Flag_%d" % i
		b.custom_minimum_size = Vector2(54, 54)
		b.focus_mode = Control.FOCUS_NONE
		var index: int = i
		b.pressed.connect(func():
			Audio.play("tap")
			GameState.set_flag(index)
			_mark())
		colours.add_child(b)
	v.add_child(_small("Arman"))
	var roll := ScrollContainer.new()
	roll.name = "Roll"
	roll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	roll.custom_minimum_size = Vector2(0, 160)
	v.add_child(roll)
	var emblems := GridContainer.new()
	emblems.name = "Emblems"
	emblems.columns = ceili(GameState.EMBLEMS.size() / 2.0)
	emblems.add_theme_constant_override("h_separation", 8)
	emblems.add_theme_constant_override("v_separation", 8)
	roll.add_child(emblems)
	for id in GameState.EMBLEMS:
		var b := Button.new()
		b.name = "Emblem_" + id
		b.custom_minimum_size = Vector2(74, 74)
		b.focus_mode = Control.FOCUS_NONE
		b.icon = Sancak.arma(id)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var chosen: String = id
		b.pressed.connect(func():
			Audio.play("tap")
			GameState.set_emblem(chosen)
			_mark())
		emblems.add_child(b)
	var go := _key("Şehrime götür")
	go.name = "Go"
	go.custom_minimum_size = Vector2(0, 76)
	go.add_theme_font_size_override("font_size", 31)
	go.pressed.connect(_begin)
	v.add_child(go)
	_mark()
	card.size = Vector2(size.x - 28.0 if tall else size.x * 0.56, 0)
	var place := func():
		if not is_instance_valid(card):
			return
		card.reset_size()
		card.size.x = size.x - 28.0 if tall else size.x * 0.56
		card.position = Vector2(14.0 if tall else size.x * 0.42, size.y - card.size.y - (22.0 if tall else 10.0))
		head.position = Vector2(0, size.y * 0.05) if tall else Vector2(0, 14)
		head.size = Vector2(size.x if tall else size.x * 0.42, 50)
		_cloth.position = Vector2(0, head.position.y + 60.0)
		_cloth.size = Vector2(head.size.x, (card.position.y if tall else size.y - 20.0) - _cloth.position.y)
	place.call_deferred()
	card.minimum_size_changed.connect(place)

func _small(text: String) -> Label:
	return UiTheme.label(text, 21, Paper.HEAD, UiTheme.title_font())

func _key(text: String, color := Paper.GREEN) -> Button:
	var b := UiTheme.button(text, true)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Paper.key(color, "pressed" if state == "pressed" else "normal"))
	b.add_theme_font_size_override("font_size", 27)
	b.add_theme_font_override("font", UiTheme.title_font())
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color("fffaf0"))
	UiTheme.outline(b, 5, Color(0, 0, 0, 0.35))
	return b

func _any_name() -> String:
	return "%s %s" % [EPITHETS.pick_random(), NAMES.pick_random()]

## Rings the chosen colour and arma.
func _mark() -> void:
	for i in GameState.FLAG_COLORS.size():
		var b: Button = _pick.find_child("Flag_%d" % i, true, false)
		var on: bool = i == int(GameState.profile["flag"])
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiTheme.box(Color(GameState.FLAG_COLORS[i]), Color("ffd45e") if on else Color("6b5230"), 5 if on else 2, 27))
	for id in GameState.EMBLEMS:
		var b: Button = _pick.find_child("Emblem_" + id, true, false)
		var on: bool = id == String(GameState.profile["emblem"])
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, UiTheme.box(GameState.flag_color(), Color("ffd45e") if on else Color("6b5230"), 5 if on else 1, 14))

## The banner on its pole, in the wind.
func _draw_cloth() -> void:
	var high := _cloth.size.y
	if high < 40.0:
		return
	var tall := minf(high * 0.62, 230.0)
	var wide := tall * 1.55
	var foot := Vector2((_cloth.size.x - wide) * 0.5, high + 30.0)
	var top: Vector2 = Sancak.pole(_cloth, foot, high + 10.0, 9.0)
	Sancak.fly(_cloth, top + Vector2(3, 14), wide, tall, _wind * 3.4, GameState.flag_color(), Sancak.arma(String(GameState.profile["emblem"])))

func _begin() -> void:
	if not GameState.set_player_name(_name_edit.text):
		_name_edit.modulate = Color(1, 0.6, 0.5)
		Audio.play("error")
		return
	GameState.profile["intro"] = true
	GameState.set_tutor(0)
	GameState.save_game()
	Audio.play("victory", -4.0)
	done.emit()
