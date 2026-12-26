extends Button
## The last word of the talk, in a slim strip over the bottom bar: a tap opens the talk (chat_panel.gd).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

var _words: Label
var _dot: Label
var _was := ""

func _init() -> void:
	name = "ChatStrip"
	focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, UiTheme.box(Color("081a2acc") if state != "pressed" else Color("17405af0"), Color("d8ab5577"), 1, 12))
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	var pic := TextureRect.new()
	pic.texture = UiTheme.icon("mektup")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(26, 26)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(pic)
	_words = UiTheme.label("Sohbet", 19, Color("f6ecd6"))
	_words.clip_text = true
	_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_words)
	_dot = UiTheme.label("", 15, Color.WHITE, UiTheme.bold_font())
	_dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dot.add_theme_stylebox_override("normal", UiTheme.box(Color("b23a26"), Color.TRANSPARENT, 0, 10))
	_dot.custom_minimum_size = Vector2(22, 0)
	_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_dot)

static func _called(who: String) -> String:
	var rank: Dictionary = GameState.fermans.rank_of(who)
	return "%s %s" % [rank["name"], who] if not rank.is_empty() else who

## Once a second or so.
func refresh() -> void:
	var talk: RefCounted = GameState.talk
	var l: Dictionary = talk.last()
	# The red mark is for those who speak to us: the alliance, the island and private words, not the whole world.
	var n: int = talk.unread(talk.ALLIANCE) + talk.unread(talk.island_channel()) + talk.unread(talk.PRIVATE)
	var now := "%s %d" % [l.get("text", ""), n]
	if now == _was:
		return
	_was = now
	_words.text = "Sohbet" if l.is_empty() else String(l["text"]) if String(l["name"]) == "" else "%s: %s" % ["Sen" if l.get("me", false) else _called(l["name"]), l["text"]]
	_dot.text = str(mini(n, 99))
	_dot.visible = n > 0
