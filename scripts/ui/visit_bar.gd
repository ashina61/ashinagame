extends Control
## The frame around the town of another while we look at it: his name and how it stands
## above, the way to the governor and home below.

signal home
signal govern

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const Town := preload("res://scripts/town_view.gd")

var top := PanelContainer.new()
var low := PanelContainer.new()
var _cloth: Control
var _name := UiTheme.label("", 29, Color("fff1cf"), UiTheme.title_font())
var _about := UiTheme.label("", 19, Color("d9e2f2"))
var _word := UiTheme.label("", 21, Color("ffe3a6"), UiTheme.bold_font())
var _tapped := ""
## Free of notches and rounded corners (ui_hud.gd).
var safe := Rect2()
var _until := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	for bar in [top, low]:
		var look: StyleBox = UiTheme.box(Color("13233ff2"), Color("c9962e"), 2, 18)
		look.set_content_margin_all(12)
		bar.add_theme_stylebox_override("panel", look)
		bar.mouse_filter = Control.MOUSE_FILTER_STOP
		add_child(bar)
	top.name = "Top"
	low.name = "Low"
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	top.add_child(h)
	_cloth = Hanging.make(GameState.my_banner(), Vector2(58, 80))
	h.add_child(_cloth)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	for l in [_name, _about, _word]:
		l.clip_text = true
		v.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	low.add_child(row)
	for k in [["Govern", "Vali'yi yönet", Paper.GREEN, govern], ["Home", "Geri dön", Paper.RED, home]]:
		var b := UiTheme.button(k[1], true)
		b.name = k[0]
		b.custom_minimum_size.y = 64
		b.add_theme_font_override("font", UiTheme.bold_font())
		b.add_theme_font_size_override("font_size", 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Paper.paint(b, k[2])
		b.pressed.connect(func(): k[3].emit())
		row.add_child(b)
	get_viewport().size_changed.connect(_place)

func open() -> void:
	var banner := Town.banner()
	low.find_child("Govern", true, false).text = "Müttefik sayfası" if Town.friendly() else "Vali'yi yönet"
	_cloth.color = banner["color"]
	_cloth.emblem = banner["emblem"]
	_name.text = Town.guest["name"]
	_about.text = "%s · Seviye %d · %s" % [Town.guest["owner"], int(Town.guest["level"]), GameData.island_data(Town.guest["island"]).get("name", "")]
	_tapped = ""
	show()
	_place()

func say(text: String) -> void:
	_tapped = text
	_until = Time.get_ticks_msec() + 4000

func _place() -> void:
	var view := get_viewport_rect().size
	var wide := minf(view.x - 16.0, 900.0)
	top.position = Vector2((view.x - wide) * 0.5, 10.0 + safe.position.y)
	top.size = Vector2(wide, 0)
	low.size = Vector2(wide, 0)
	low.position = Vector2((view.x - wide) * 0.5, (safe.end.y if safe.has_area() else view.y) - low.get_combined_minimum_size().y - 14.0)

func _process(_delta: float) -> void:
	if not visible or not Town.visiting():
		return
	if _tapped != "" and Time.get_ticks_msec() < _until:
		_word.text = _tapped
		return
	if Town.friendly():
		_word.text = "Müttefikin · bağınız %d" % GameState.allies.bond(Town.guest["owner"])
		return
	var rage := roundi(Town.rage() * 100.0)
	var held := GameState.stationed_at(Town.guest["island"], Town.guest["spot"], "occupy")
	_word.text = "Halkın öfkesi %d / 100" % rage if GameState.vali.has(held) else "Vali atanmadı"
