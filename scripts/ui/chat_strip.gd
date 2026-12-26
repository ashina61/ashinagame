extends "res://scripts/ui/icon_button.gd"
## The way into the talk: a round button that floats over the menu bar. When something new is
## said, the words stand beside it for a while; a tap on either opens the talk (chat_panel.gd).

const STAYS := 7.0

var pill: Button
var _words: Label
var _was := ""
var _left := 0.0

func _init() -> void:
	super()
	name = "ChatStrip"
	text = "Sohbet"
	look = "coin"
	set_icon_name("bar:sohbet")
	custom_minimum_size = Vector2(66, 66)
	size = custom_minimum_size
	pill = Button.new()
	pill.name = "Words"
	pill.focus_mode = Control.FOCUS_NONE
	pill.show_behind_parent = true
	for state in ["normal", "hover", "pressed"]:
		var b := UiTheme.box(Color("081a2ad9") if state != "pressed" else Color("17405af0"), Color("d8ab5599"), 1, 21)
		pill.add_theme_stylebox_override(state, b)
	pill.pressed.connect(func(): pressed.emit())
	pill.hide()
	add_child(pill)
	_words = UiTheme.label("", 19, Color("f6ecd6"))
	_words.clip_text = true
	_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(_words)

static func _called(who: String) -> String:
	var rank: Dictionary = GameState.fermans.rank_of(who)
	return "%s %s" % [rank["name"], who] if not rank.is_empty() else who

## Once a second or so. `room`: how far the words may reach to the right.
func refresh(room: float, since := 1.0) -> void:
	var talk: RefCounted = GameState.talk
	# The red mark is for those who speak to us: the alliance and the island, not the whole world.
	var n: int = talk.unread(talk.ALLIANCE) + talk.unread(talk.island_channel())
	badge = str(mini(n, 99)) if n > 0 else ""
	_left -= since
	var l: Dictionary = talk.last()
	var now := "%s|%s" % [l.get("name", ""), l.get("text", "")]
	if now != _was and not l.is_empty():
		# What stood there when the game opened is no news.
		if _was != "" and not l.get("me", false):
			_left = STAYS
			_words.text = String(l["text"]) if String(l["name"]) == "" else "%s: %s" % [_called(l["name"]), l["text"]]
		_was = now
	elif _was == "":
		_was = "|"
	var says: bool = _left > 0.0 and talk.data["strip"]
	if says:
		var wide := minf(room - 34.0, _words.get_theme_font("font").get_string_size(_words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 64.0)
		pill.position = Vector2(34, 12)
		pill.size = Vector2(wide, 42)
		_words.position = Vector2(42, 0)
		_words.size = Vector2(wide - 56.0, 42)
	if says and not pill.visible:
		pill.modulate.a = 0.0
		pill.show()
		create_tween().tween_property(pill, "modulate:a", 1.0, 0.25)
	elif not says and pill.visible:
		var t := create_tween()
		t.tween_property(pill, "modulate:a", 0.0, 0.25)
		t.tween_callback(pill.hide)
