extends ColorRect
## Lies over the whole game while the account is closed by the Muhtesip (scripts/net/muhtesip.gd).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Parts := preload("res://scripts/ui/scene_parts.gd")

var _words: Label

## Puts it over `hud` when the account is closed and takes it away when it is open again.
static func watch(hud: Control) -> void:
	var look := func():
		var door: Node = hud.get_node_or_null("ClosedDoor")
		if Social.keeper.banned.is_empty():
			if door:
				door.queue_free()
		elif door == null:
			door = load("res://scripts/ui/closed_door.gd").new()
			hud.add_child(door)
	Social.keeper.changed.connect(look)
	hud.tree_exiting.connect(func(): Social.keeper.changed.disconnect(look))
	look.call()

func _init() -> void:
	name = "ClosedDoor"
	color = Color(0.03, 0.07, 0.12, 0.94)
	z_index = 100
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _ready() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	add_child(v)
	var man := TextureRect.new()
	man.texture = load("res://assets/ui/vali/kadi.webp")
	man.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	man.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	man.custom_minimum_size.y = 380
	v.add_child(man)
	var plate: Label = Parts._plate("Kapı sana kapalı", 34)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(plate)
	_words = UiTheme.label("", 23, Parts.CREAM)
	_words.name = "Words"
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_words)
	var x: Dictionary = Social.keeper.banned
	var until := float(x.get("until", 0.0))
	_words.text = "Muhtesip hesabını kapattı.\nSebep: %s\n%s\n\nŞehirlerin yerinde duruyor. Haksızlık olduğunu düşünüyorsan mağaza sayfamızdaki adrese yazabilirsin." % [
		x.get("reason", ""), "Süresiz" if until <= 0.0 else "%s sonra açılır" % GameState.format_span(maxi(60, int(until - GameState.now())))]
