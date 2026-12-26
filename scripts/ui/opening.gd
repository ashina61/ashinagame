extends Control
## The cover of the game, as the big mobile games have it: heroes and army on the
## painting, a bar that shows the real loading (scripts/boot.gd), then the way in:
## who plays, on which server, news, account and sound. A new player goes through
## the prologue (scripts/ui/prologue.gd) first.

signal leaving     # the town must stand behind the cover now
signal finished

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Bars := preload("res://scripts/ui/bars.gd")
const Avatar := preload("res://scripts/ui/avatar.gd")
const CityAir := preload("res://scripts/city_air.gd")
const CloudVeil := preload("res://scripts/ui/cloud_veil.gd")
const COVER := "res://assets/ui/kapak/acilis.webp"
const NAME := "res://assets/ui/kapak/payitaht.webp"
const SEEN := "user://giris.cfg"
const WAIT := 12.0
const GOLD := Color("e2b869")
const TIPS := [
	"Kaynaklar sen yokken de birikir.",
	"Divan büyüdükçe şehrin nüfusu artar.",
	"Medrese'de âlimler ilim üretir; ilimle yeni binalar açılır.",
	"Kahve ikramı halkı memnun eder.",
	"Binaların üstündeki keselere dokun: hediyeyi topla!",
	"Surun yüksekse düşman topçusuz gelemez.",
	"Sefere çıkmadan önce Serasker'in tahminine bak.",
	"Savaş raporundaki “Savaşı izle” ile muharebeyi seyret.",
]

## True when boot.gd reports the loading; otherwise the bar fills by itself.
var driven := false
var _bg: TextureRect
var _air: Control
var _foot: TextureRect
var _title: TextureRect
var _tagline: Control
var _load: Control
var _stage: Label
var _count: Label
var _bar: ProgressBar
var _tip: Label
var _side: VBoxContainer
var _entry: VBoxContainer
var _sheet: Control
var _wait_box: Control
var _pill: Button
var _dot: Panel
var _goal := 0.0
var _shown := 0.0
var _tip_left := 4.0
var _time := 0.0
var _smoke: Array = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_bg = TextureRect.new()
	_bg.texture = load(COVER)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var alive := ShaderMaterial.new()
	alive.shader = preload("res://scripts/ui/kapak.gdshader")
	alive.set_shader_parameter("mask", load("res://assets/ui/kapak/acilis_maske.webp"))
	_bg.material = alive
	add_child(_bg)
	# The eye glides back from the heroes, then the picture breathes.
	_bg.scale = Vector2.ONE * 1.16
	var drift := _bg.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	drift.tween_property(_bg, "scale", Vector2.ONE * 1.015, 3.6)
	drift.finished.connect(func():
		var breath := _bg.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		breath.tween_property(_bg, "scale", Vector2.ONE * 1.05, 9.0)
		breath.tween_property(_bg, "scale", Vector2.ONE * 1.015, 9.0))
	_air = Control.new()
	_air.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air.draw.connect(_draw_air)
	add_child(_air)
	add_child(_embers())
	_foot = TextureRect.new()
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.colors = PackedColorArray([Color("07101c00"), Color("07101cb0"), Color("07101cf4")])
	ramp.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ramp.fill_to = Vector2(0, 1)
	_foot.texture = ramp
	_foot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foot)
	_title = TextureRect.new()
	_title.name = "Logo"
	_title.texture = load(NAME)
	_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_tagline = _make_tagline()
	add_child(_tagline)
	_make_loading()
	_layout()
	get_viewport().size_changed.connect(_layout)
	_title.modulate.a = 0.0
	_title.scale = Vector2.ONE * 1.5
	_tagline.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 0.35)
	tw.parallel().tween_property(_title, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_tagline, "modulate:a", 1.0, 0.5).set_delay(0.6)
	if not driven:
		load_to("Şehir kuruluyor", 1.0)

func _process(delta: float) -> void:
	_time += delta
	_air.queue_redraw()
	if _load:
		# A long frame (the town being set up) must not make the bar jump.
		_shown = move_toward(_shown, _goal, minf(delta, 0.05) * (0.9 + 2.0 * (_goal - _shown)))
		_bar.value = _shown
		_count.text = "%%%d" % roundi(_shown * 100.0)
		_tip_left -= delta
		if _tip_left <= 0.0:
			_tip_left = 4.0
			_tip.text = TIPS[(TIPS.find(_tip.text) + 1) % TIPS.size()]
		if _goal >= 1.0 and _shown >= 1.0:
			_open_door()

# --- Loading ----------------------------------------------------------------------------------

## How far the loading is (0..1) and what is being done.
func load_to(what: String, share: float) -> void:
	_goal = maxf(_goal, share)
	if _stage:
		_stage.text = what

## Waits until the bar shows what was reported, so that a heavy step does not freeze it halfway.
func caught_up() -> void:
	while _load and _shown < _goal - 0.001:
		await get_tree().process_frame

func _make_loading() -> void:
	_load = Control.new()
	_load.name = "Loading"
	_load.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_load)
	_stage = _words("Oyun açılıyor", 20, Color("fff3df"))
	_load.add_child(_stage)
	_count = _words("%0", 20, Color("ffd98a"))
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_load.add_child(_count)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.0
	var fill := UiTheme.box(Color("f0b440"), Color("fff0c4"), 0, 7)
	fill.border_width_top = 2
	fill.set_expand_margin_all(-3)
	_bar.add_theme_stylebox_override("background", UiTheme.box(Color("060e1acc"), GOLD, 2, 10))
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_load.add_child(_bar)
	_tip = _words(TIPS[randi() % TIPS.size()], 20, Color("e9dfca"))
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_load.add_child(_tip)

func _words(text: String, size_: int, color: Color, font: Font = null) -> Label:
	var l := UiTheme.label(text, size_, color, font if font else UiTheme.bold_font())
	UiTheme.outline(l, 5, Color("0b1420"))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# --- The way in -------------------------------------------------------------------------------

func _open_door() -> void:
	var old := _load
	_load = null
	old.create_tween().tween_property(old, "modulate:a", 0.0, 0.25).finished.connect(old.queue_free)
	_make_side()
	_make_entry()
	Online.status_changed.connect(_show_server)
	if not _news().is_empty() and returning() and _unread():
		get_tree().create_timer(0.5).timeout.connect(func():
			if is_instance_valid(self) and _entry and _entry.visible and _sheet == null:
				open_news())

## A player who already has a town.
func returning() -> bool:
	return bool(GameState.profile.get("intro", false))

func _make_entry() -> void:
	_entry = VBoxContainer.new()
	_entry.name = "Entry"
	_entry.alignment = BoxContainer.ALIGNMENT_CENTER
	_entry.add_theme_constant_override("separation", 12)
	add_child(_entry)
	_entry.sort_children.connect(_place_entry)
	if returning():
		_entry.add_child(_who_card())
	_pill = _server_pill()
	_entry.add_child(_pill)
	var enter := Button.new()
	enter.name = "Enter"
	enter.focus_mode = Control.FOCUS_NONE
	enter.text = "OYNA"
	enter.custom_minimum_size = Vector2(400, 108)
	enter.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	enter.add_theme_font_override("font", UiTheme.title_font())
	enter.add_theme_font_size_override("font_size", 50)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		enter.add_theme_color_override(state, Color("fffaf0"))
	UiTheme.outline(enter, 10, Color("0c3a1c"))
	_face(enter, "yesil")
	_entry.add_child(enter)
	enter.pivot_offset = enter.custom_minimum_size * 0.5
	var beat := enter.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	beat.tween_property(enter, "scale", Vector2.ONE * 1.035, 0.8)
	beat.tween_property(enter, "scale", Vector2.ONE, 0.8)
	_shine(enter)
	enter.pressed.connect(_enter)
	# A button that does nothing yet has no place in a store build (data/features.json, "accounts").
	if Social.built("accounts") and not returning():
		_entry.add_child(_store_button())
	if not returning():
		var law := Button.new()
		law.name = "Law"
		law.flat = true
		law.focus_mode = Control.FOCUS_NONE
		law.custom_minimum_size = Vector2(0, 44)
		law.text = "Oynayarak Gizlilik Politikası'nı kabul edersin"
		law.add_theme_font_size_override("font_size", 17)
		law.add_theme_font_override("font", UiTheme.bold_font())
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			law.add_theme_color_override(state, Color("f2dfae"))
		UiTheme.outline(law, 5, Color("0b1420"))
		law.pressed.connect(open_law)
		_entry.add_child(law)
	var info := _words("Sürüm " + str(ProjectSettings.get_setting("application/config/version")), 16, Color("b9c6d6"))
	if Online.user_id != "":
		info.text += "  ·  Oyuncu no " + Online.user_id.left(8).to_upper()
	info.name = "Info"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_entry.add_child(info)
	_entry.modulate.a = 0.0
	_entry.create_tween().tween_property(_entry, "modulate:a", 1.0, 0.35)

## Who is playing: medallion, name, level and town, so a returning player knows the save is there.
func _who_card() -> Control:
	var card := PanelContainer.new()
	card.name = "Who"
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var face := UiTheme.box(Color("0d1c30e0"), Color("d9b26a"), 1, 18)
	face.content_margin_left = 10
	face.content_margin_right = 24
	face.content_margin_top = 8
	face.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", face)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	row.add_child(_medal(64))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	row.add_child(v)
	v.add_child(UiTheme.label(GameState.profile["name"], 25, Color("fff3df"), UiTheme.title_font()))
	v.add_child(UiTheme.label("%s  ·  %d şehir" % [GameState.cities[0]["name"], GameState.cities.size()], 18, Color("d9c79d"), UiTheme.bold_font()))
	return card

func _medal(side: float) -> Control:
	var badge := Avatar.new()
	var mine: Dictionary = GameState.my_banner()
	badge.custom_minimum_size = Vector2(side, side)
	badge.emblem = mine["emblem"]
	badge.color = mine["color"]
	badge.level = int(GameState.player_level()["level"])
	return badge

func _place_entry() -> void:
	if not is_instance_valid(_entry):
		return
	var view := size
	_entry.reset_size()
	_entry.position = Vector2((view.x - _entry.size.x) * 0.5, view.y - _entry.size.y - (34.0 if UiTheme.tall(view) else 16.0))

func _enter() -> void:
	if _wait_box:
		return
	Audio.play("tap")
	if Online.enabled() and not Online.is_online() and not await _reach_server():
		return
	_entry.hide()
	_side.hide()
	if returning():
		_leave()
		return
	var story: Control = load("res://scripts/ui/prologue.gd").new()
	story.name = "Prologue"
	add_child(story)
	story.done.connect(_leave)

func _leave() -> void:
	GameState.begin_reign()
	leaving.emit()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var veil: Control = CloudVeil.new()
	get_parent().add_child(veil)
	veil.part()
	Audio.play("open")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_interval(0.05)
	tw.tween_callback(func():
		finished.emit()
		if veil.get_parent() is CanvasLayer:
			veil.queue_free.call_deferred()
		else:
			veil.queue_free()
		queue_free())

# --- The server -------------------------------------------------------------------------------

static func servers() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/servers.json"))["servers"]

## [words, colour] of what the server really answers.
static func server_state() -> Array:
	if not Online.enabled():
		return ["Hazırlanıyor", Color("f0b440")]
	match Online.status:
		Online.Status.ONLINE:
			return ["Açık", Color("5fd07a")]
		Online.Status.CONNECTING:
			return ["Bağlanıyor", Color("f0b440")]
		Online.Status.ERROR:
			return ["Ulaşılamıyor", Color("e8684a")]
	return ["Bekliyor", Color("9fb0c4")]

func _server_pill() -> Button:
	var here: Dictionary = servers()[0]
	var b := Button.new()
	b.name = "Server"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(400, 58)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiTheme.box(Color("0d1c30e0") if state != "pressed" else Color("1a3352f0"), Color("d9b26a"), 1, 29))
	var row := HBoxContainer.new()
	row.name = "Row"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 0)
	row.offset_left = 20
	row.offset_right = -18
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	b.add_child(row)
	row.add_child(_lamp())
	var name_ := UiTheme.label("S%d  %s" % [here["no"], here["name"]], 21, Color("fff3df"), UiTheme.bold_font())
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_)
	var state_ := UiTheme.label("", 18, Color.WHITE, UiTheme.bold_font())
	state_.name = "State"
	row.add_child(state_)
	row.add_child(UiTheme.label("›", 28, Color("d9b26a"), UiTheme.bold_font()))
	for l in row.get_children():
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(open_servers)
	_pill = b
	_show_server()
	return b

func _lamp() -> Panel:
	var dot := Panel.new()
	dot.name = "Lamp"
	dot.custom_minimum_size = Vector2(14, 14)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return dot

func _show_server(_status := 0) -> void:
	if not is_instance_valid(_pill):
		return
	var now := server_state()
	_pill.get_node("Row/State").text = now[0]
	_pill.get_node("Row/State").add_theme_color_override("font_color", now[1])
	_pill.get_node("Row/Lamp").add_theme_stylebox_override("panel", _light(now[1]))

func _light(color: Color) -> StyleBoxFlat:
	var lit := UiTheme.box(color, color.lightened(0.4), 1, 7)
	lit.shadow_color = Color(color, 0.5)
	lit.shadow_size = 5
	return lit

## Waits for the server; false when the player should stay on the cover.
func _reach_server() -> bool:
	while true:
		_wait_box = _waiting("Sunucuya bağlanılıyor…")
		if Online.status != Online.Status.CONNECTING:
			Online.connect_and_sync()
		var left := WAIT
		while left > 0.0 and not Online.is_online() and Online.status != Online.Status.ERROR:
			await get_tree().process_frame
			left -= get_process_delta_time()
		_wait_box.queue_free()
		_wait_box = null
		if Online.is_online():
			return true
		var answer: String = await _ask_offline()
		if answer != "again":
			return answer == "offline"
	return false

func _waiting(text: String) -> Control:
	var veil := ColorRect.new()
	veil.name = "Wait"
	veil.color = Color(0.02, 0.05, 0.1, 0.6)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var wheel := Control.new()
	wheel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	wheel.draw.connect(func():
		for i in 10:
			wheel.draw_circle(Vector2.from_angle(TAU * i / 10.0) * 32.0, 5.0, Color(GOLD, 0.15 + 0.85 * fposmod(i / 10.0 - _time * 0.9, 1.0)), true, -1.0, true))
	veil.add_child(wheel)
	var turn := wheel.create_tween().set_loops()
	turn.tween_interval(0.05)
	turn.tween_callback(wheel.queue_redraw)
	var l := _words(text, 23, Color("fff3df"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.position.y += 60.0
	veil.add_child(l)
	return veil

signal _answered(what: String)

func _ask_offline() -> String:
	var v := _open_sheet("Bağlantı yok", func(): _answered.emit("stay"))
	v.add_child(_line("Sunucuya ulaşılamadı. İnternetini denetleyip yeniden dene, ya da şimdilik bu telefondaki oyununa devam et; bağlantı gelince kaydın sunucuya gider."))
	for entry in [["Again", "Yeniden dene", Paper.GREEN, "again"], ["Offline", "Bağlantısız devam et", Paper.NAVY, "offline"]]:
		var b := _key(entry[1], entry[2])
		b.name = entry[0]
		var what: String = entry[3]
		b.pressed.connect(func():
			_close_sheet()
			_answered.emit(what))
		v.add_child(b)
	return await _answered

func open_servers() -> void:
	var v := _open_sheet("Sunucu seç")
	var first := true
	for one in servers():
		var card := PanelContainer.new()
		card.name = "Card_" + one["id"]
		card.add_theme_stylebox_override("panel", Paper.card(first))
		v.add_child(card)
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 6)
		card.add_child(inner)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		inner.add_child(row)
		var now := server_state()
		var lamp := _lamp()
		lamp.add_theme_stylebox_override("panel", _light(now[1]))
		row.add_child(lamp)
		var who := UiTheme.label("S%d  %s" % [one["no"], one["name"]], 26, Paper.HEAD, UiTheme.title_font())
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		row.add_child(UiTheme.label(now[0], 20, Paper.MUTED, UiTheme.bold_font()))
		inner.add_child(_line(one["about"], 18, Paper.MUTED))
		if returning():
			inner.add_child(HSeparator.new())
			var me := HBoxContainer.new()
			me.add_theme_constant_override("separation", 12)
			me.add_child(_medal(54))
			var words := UiTheme.label("%s\n%s" % [GameState.profile["name"], GameState.cities[0]["name"]], 19, Paper.INK, UiTheme.bold_font())
			words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			me.add_child(words)
			inner.add_child(me)
		first = false
	if not Online.enabled():
		v.add_child(_line("Ortak dünya açılana kadar oyunun bu telefonda sürer. Açıldığında buradan bağlanırsın.", 18))
	v.add_child(_line("Yeni sunucular açıldıkça bu listeye eklenir.", 17, Paper.MUTED))

# --- News, account, law, sound ----------------------------------------------------------------

func _make_side() -> void:
	_side = VBoxContainer.new()
	_side.name = "Side"
	_side.add_theme_constant_override("separation", 10)
	add_child(_side)
	_side_key("News", "mektup", "Duyuru", open_news)
	_side_key("Account", "", "Hesap", open_account)
	var sound := _side_key("Sound", "ses", "Ses", Callable())
	var show_sound := func(): sound.get_node("Pic").modulate = Color.WHITE if Audio.music_on or Audio.sfx_on else Color(1, 1, 1, 0.35)
	show_sound.call()
	sound.pressed.connect(func():
		var on := not (Audio.music_on or Audio.sfx_on)
		Audio.set_music(on)
		Audio.set_sfx(on)
		show_sound.call())
	_mark_news()
	_side.modulate.a = 0.0
	_side.create_tween().tween_property(_side, "modulate:a", 1.0, 0.35)
	_place_side()

func _side_key(id: String, picture: String, word: String, does: Callable) -> Button:
	var b := Button.new()
	b.name = id
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(70, 78)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiTheme.box(Color("0d1c30d0") if state != "pressed" else Color("1a3352f0"), Color("d9b26a"), 1, 16))
	var pic: Control
	if picture == "":
		pic = Avatar.new()
		pic.emblem = GameState.my_banner()["emblem"]
		pic.color = GameState.my_banner()["color"]
	else:
		pic = TextureRect.new()
		pic.texture = UiTheme.icon(picture)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.name = "Pic"
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.position = Vector2(14, 8)
	pic.size = Vector2(42, 42)
	b.add_child(pic)
	var l := UiTheme.label(word, 15, Color("fff3df"), UiTheme.bold_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(0, 52)
	l.size = Vector2(70, 20)
	b.add_child(l)
	if does.is_valid():
		b.pressed.connect(does)
	_side.add_child(b)
	return b

static func _news() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/news.json"))["news"]

func _unread() -> bool:
	var file := ConfigFile.new()
	file.load(SEEN)
	return not _news().is_empty() and String(file.get_value("news", "seen", "")) != _news()[0]["id"]

func _mark_news() -> void:
	var b: Button = _side.get_node("News")
	var dot := b.get_node_or_null("New")
	if _unread() and dot == null:
		var red := Panel.new()
		red.name = "New"
		red.mouse_filter = Control.MOUSE_FILTER_IGNORE
		red.add_theme_stylebox_override("panel", UiTheme.box(Color("d8412c"), Color("fff3df"), 2, 9))
		red.position = Vector2(56, -5)
		red.size = Vector2(18, 18)
		b.add_child(red)
	elif dot and not _unread():
		dot.queue_free()

func open_news() -> void:
	var v := _open_sheet("Duyurular")
	for one in _news():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Paper.card())
		v.add_child(card)
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 5)
		card.add_child(inner)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		inner.add_child(row)
		var tag := UiTheme.label(one["tag"], 16, Color("fff6e2"), UiTheme.bold_font())
		var pill := UiTheme.box(Paper.RED if one["tag"] == "Savaş" else Paper.NAVY, Color.TRANSPARENT, 0, 10)
		pill.content_margin_left = 10
		pill.content_margin_right = 10
		pill.content_margin_bottom = 2
		tag.add_theme_stylebox_override("normal", pill)
		row.add_child(tag)
		row.add_child(UiTheme.label(one["date"], 17, Paper.MUTED, UiTheme.bold_font()))
		inner.add_child(UiTheme.label(one["title"], 24, Paper.HEAD, UiTheme.title_font()))
		inner.add_child(_line(one["text"], 19))
	var file := ConfigFile.new()
	file.load(SEEN)
	file.set_value("news", "seen", _news()[0]["id"])
	file.save(SEEN)
	_mark_news()

func open_account() -> void:
	var v := _open_sheet("Hesap")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.add_child(_medal(86))
	var who := VBoxContainer.new()
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_child(UiTheme.label(GameState.profile["name"] if returning() else "Yeni oyuncu", 28, Paper.HEAD, UiTheme.title_font()))
	who.add_child(UiTheme.label("Misafir hesabı", 19, Paper.MUTED, UiTheme.bold_font()))
	row.add_child(who)
	v.add_child(row)
	if Online.user_id != "":
		v.add_child(_line("Oyuncu no: " + Online.user_id.left(8).to_upper()))
	v.add_child(_line("Oyunun sunucuya kaydediliyor." if Online.is_online() else "Oyununun kaydı bu telefonda durur. Uygulamayı silersen ilerlemen de gider."))
	if Social.built("accounts"):
		v.add_child(_store_button())
	var law := _key("Gizlilik politikası", Paper.NAVY)
	law.name = "LawKey"
	law.pressed.connect(open_law)
	v.add_child(law)

func open_law() -> void:
	var v := _open_sheet("Gizlilik politikası")
	for part in JSON.parse_string(FileAccess.get_file_as_string("res://data/privacy.json"))["sections"]:
		v.add_child(UiTheme.label(part[0], 23, Paper.HEAD, UiTheme.title_font()))
		v.add_child(_line(part[1], 18))

func _line(text: String, size_ := 20, color := Paper.INK) -> Label:
	var l := UiTheme.label(text, size_, color, UiTheme.bold_font())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _key(text: String, color: Color) -> Button:
	var b := UiTheme.button(text, true)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Paper.key(color, "pressed" if state == "pressed" else "normal"))
	b.custom_minimum_size = Vector2(0, 66)
	b.add_theme_font_size_override("font_size", 25)
	b.add_theme_font_override("font", UiTheme.title_font())
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color("fffaf0"))
	UiTheme.outline(b, 5, Color(0, 0, 0, 0.35))
	return b

## A page over the cover; returns the box its lines go into.
func _open_sheet(title: String, closed := Callable()) -> VBoxContainer:
	_close_sheet()
	Audio.play("open")
	_sheet = ColorRect.new()
	_sheet.name = "Sheet"
	_sheet.color = Color(0.02, 0.05, 0.1, 0.66)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_sheet)
	var page := PanelContainer.new()
	page.name = "Page"
	var face := UiTheme.box(Paper.PAPER, Paper.GOLD, 3, 24)
	face.set_content_margin_all(3)
	page.add_theme_stylebox_override("panel", face)
	_sheet.add_child(page)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 0)
	page.add_child(all)
	var head := PanelContainer.new()
	var bar: StyleBoxFlat = Paper.bar()
	bar.content_margin_left = 24
	head.add_theme_stylebox_override("panel", bar)
	all.add_child(head)
	var row := HBoxContainer.new()
	head.add_child(row)
	var t := UiTheme.title(title, 29)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	var x := Button.new()
	x.name = "Close"
	x.focus_mode = Control.FOCUS_NONE
	x.icon = UiTheme.icon("kapat")
	x.expand_icon = true
	x.custom_minimum_size = Vector2(60, 60)
	for state in ["normal", "hover", "pressed"]:
		x.add_theme_stylebox_override(state, UiTheme.box(Color("0d1c30"), Paper.GOLD, 1, 14))
	row.add_child(x)
	var shut := func():
		Audio.play("close")
		_close_sheet()
		if closed.is_valid():
			closed.call()
	x.pressed.connect(shut)
	_sheet.set_meta("shut", shut)
	_sheet.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			shut.call())
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	all.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 18)
	scroll.add_child(pad)
	var v := VBoxContainer.new()
	v.name = "Lines"
	v.add_theme_constant_override("separation", 12)
	pad.add_child(v)
	# As tall as its lines, up to most of the screen; then it scrolls.
	var place := func():
		if not is_instance_valid(page):
			return
		var wide := minf(size.x - 36.0, 640.0)
		page.size.x = wide
		scroll.custom_minimum_size.y = minf(pad.get_combined_minimum_size().y, size.y * 0.7)
		page.size = Vector2(wide, 0)
		page.position = (size - page.size) * 0.5
	pad.minimum_size_changed.connect(place)
	place.call_deferred()
	page.modulate.a = 0.0
	page.create_tween().tween_property(page, "modulate:a", 1.0, 0.15)
	return v

func _close_sheet() -> void:
	if _sheet:
		_sheet.queue_free()
		_sheet = null

## The back button: closes a page. False when there is nothing to close.
func go_back() -> bool:
	var win := find_child("SancakPicker", true, false)
	if win:
		win.close()
		return true
	if _sheet:
		_sheet.get_meta("shut").call()
		return true
	return _wait_box != null

# --- Looks ------------------------------------------------------------------------------------

## Thin gold rules on both sides of the line under the name.
func _make_tagline() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for i in 3:
		if i == 1:
			row.add_child(_words("KUR  ·  YÖNET  ·  FETHET", 22, Color("fff1cf"), UiTheme.title_font()))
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

## Gulls in the evening sky.
func _draw_air() -> void:
	var view := _air.size
	for i in 4:
		var a := _time * (0.05 + 0.012 * (i % 3)) + i * 1.9
		var at := Vector2(view.x * (0.5 + 0.62 * cos(a)), view.y * (0.30 + 0.035 * sin(a * 2.3 + i)))
		var beat := sin(_time * 6.0 + i * 2.1) * (0.35 + 0.65 * maxf(0.0, sin(_time * 0.8 + i)))
		CityAir.gull(_air, at, sin(a) * 0.2, 0.5, beat)

## Sparks that rise from the battlefield.
func _embers() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "Embers"
	var view := get_viewport_rect().size
	p.position = view * Vector2(0.5, 0.75)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = view * Vector2(0.55, 0.3)
	p.amount = 46
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.direction = Vector2(0.4, -1)
	p.spread = 25.0
	p.gravity = Vector2(6, -14)
	p.initial_velocity_min = 14.0
	p.initial_velocity_max = 60.0
	p.scale_amount_min = 1.2
	p.scale_amount_max = 3.6
	var glow := Gradient.new()
	glow.colors = PackedColorArray([Color("ffb04a00"), Color("ffd27acc"), Color("ff7a2a00")])
	glow.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	p.color_ramp = glow
	return p

func _layout() -> void:
	var view := get_viewport_rect().size
	size = view
	var tall := UiTheme.tall(view)
	_bg.pivot_offset = view * Vector2(0.5, 0.55)
	var wide := view.x * 0.86 if tall else minf(view.x * 0.4, 520.0)
	_title.size = Vector2(wide, wide * _title.texture.get_height() / _title.texture.get_width())
	_title.position = Vector2((view.x - wide) * 0.5, view.y * (0.032 if tall else 0.04))
	_title.pivot_offset = _title.size * 0.5
	_tagline.size = Vector2(view.x, 36)
	_tagline.position = Vector2(0, _title.position.y + _title.size.y)
	_foot.size = Vector2(view.x, view.y * 0.36)
	_foot.position = Vector2(0, view.y * 0.64)
	if _load:
		var w := view.x * 0.8 if tall else minf(view.x * 0.5, 640.0)
		_load.position = Vector2((view.x - w) * 0.5, view.y * 0.86)
		_load.size = Vector2(w, 110)
		_stage.position = Vector2(4, 0)
		_count.position = Vector2(w - 124.0, 0)
		_count.size = Vector2(120, 28)
		_bar.position = Vector2(0, 32)
		_bar.size = Vector2(w, 22)
		_tip.position = Vector2(-20, 64)
		_tip.size = Vector2(w + 40.0, 56)
	_place_side()
	_place_entry()

func _place_side() -> void:
	if is_instance_valid(_side):
		_side.position = Vector2(size.x - 86.0, _title.position.y + _title.size.y + 46.0 if UiTheme.tall(size) else 20.0)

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
	run.tween_property(ray, "position:x", 440.0, 0.7).from(-90.0).set_trans(Tween.TRANS_SINE)

## The store's sign-in. The game is not in the store yet, so the button says
## when it will work instead of pretending to sign in.
func _store_button() -> Button:
	var ios := OS.get_name() in ["iOS", "macOS"]
	var b := Button.new()
	b.name = "Store"
	b.focus_mode = Control.FOCUS_NONE
	b.text = "Apple ile giriş yap" if ios else "Google Play ile giriş yap"
	b.icon = UiTheme.icon("oyuncu") if ios else preload("res://assets/ui/premium/oynat.svg")
	b.custom_minimum_size = Vector2(360, 62)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_constant_override("h_separation", 12)
	b.add_theme_constant_override("icon_max_width", 32)
	b.add_theme_font_override("font", UiTheme.bold_font())
	b.add_theme_font_size_override("font_size", 23)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color("23303f"))
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiTheme.box(Color("ffffff") if state != "pressed" else Color("dfe5ec"), Color("c9d2dc"), 1, 31))
	b.pressed.connect(func():
		b.text = "Mağazada yayınlanınca açılacak"
		b.icon = null)
	return b
