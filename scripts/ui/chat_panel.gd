extends Control
## The talk of the realm on a sheet over the map: tabs for the world, the island, the alliance and
## the private talks, the lines in bubbles, the writing row under them. A tap on somebody's words
## opens what can be done with him: a private word, his island, silence, a complaint. Rules and filter: core/sohbet.gd.

signal notice(text: String, warn: bool)
signal closed
signal island_wanted(id: String)
signal alliance_wanted

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const Sohbet := preload("res://scripts/core/sohbet.gd")
const SHOWN := 60
const EVERY := 5.0     # seconds between two questions to the server

var channel := Sohbet.WORLD
var sheet: PanelContainer
var _holder: Control     # slides in with the sheet
var tabs: HBoxContainer
var scroll: ScrollContainer
var list: VBoxContainer
var _with: VBoxContainer      # over a private talk: with whom, and the way back
var row: HBoxContainer
var edit: LineEdit
var _oath: PanelContainer
var _who: PanelContainer
var _shown := ""
var _time := 0.0
var _asked := 0.0
var _drafts := {}
var _top := 0.0
var _lift := 0.0

func talk() -> RefCounted:
	return GameState.talk

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.05, 0.09, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(dim)
	sheet = PanelContainer.new()
	sheet.name = "Sheet"
	sheet.add_theme_stylebox_override("panel", Paper.sheet(true))
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_holder = Control.new()
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_holder.add_child(sheet)
	# Held by its edges, so that it comes back to size after a long line was measured.
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	sheet.add_child(v)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Paper.bar())
	v.add_child(bar)
	var head := HBoxContainer.new()
	bar.add_child(head)
	var title := UiTheme.title("Sohbet", 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", UiTheme.C_CREAM)
	head.add_child(title)
	var shut := Button.new()
	shut.name = "CloseButton"
	shut.focus_mode = Control.FOCUS_NONE
	shut.icon = UiTheme.icon("kapat")
	shut.expand_icon = true
	shut.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shut.add_theme_constant_override("icon_max_width", 28)
	shut.custom_minimum_size = Vector2(58, 58)
	for state in ["normal", "hover", "pressed"]:
		shut.add_theme_stylebox_override(state, UiTheme.box(Color("1d3e60"), Color("d8ab55"), 2, 14))
	shut.pressed.connect(close)
	head.add_child(shut)
	tabs = _padded(v, HBoxContainer.new())
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 8)
	_with = _padded(v, VBoxContainer.new())
	scroll = _padded(v, ScrollContainer.new())
	scroll.name = "Scroll"
	scroll.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 9
	list = VBoxContainer.new()
	list.name = "Lines"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.alignment = BoxContainer.ALIGNMENT_END
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	_make_oath(v)
	_make_row(v)
	get_viewport().size_changed.connect(_place)

## Room left and right of a part.
func _padded(to: Control, what: Control) -> Control:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_child(what)
	to.add_child(m)
	return what

func _make_row(to: Control) -> void:
	row = _padded(to, HBoxContainer.new())
	row.get_parent().add_theme_constant_override("margin_bottom", 12)
	row.add_theme_constant_override("separation", 10)
	edit = LineEdit.new()
	edit.name = "ChatEdit"
	edit.max_length = Sohbet.MAX
	edit.custom_minimum_size = Vector2(0, 60)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.add_theme_font_size_override("font_size", 22)
	edit.add_theme_color_override("font_color", Paper.INK)
	edit.add_theme_color_override("font_placeholder_color", Paper.MUTED)
	edit.add_theme_color_override("caret_color", Paper.HEAD)
	for state in ["normal", "focus"]:
		var look := UiTheme.box(Color("fffaf0"), Paper.CARD_EDGE, 2, 16)
		look.content_margin_left = 14
		look.content_margin_right = 14
		edit.add_theme_stylebox_override(state, look)
	edit.text_submitted.connect(func(_t: String): send())
	row.add_child(edit)
	var go := UiTheme.button("Gönder", true)
	go.name = "ChatSend"
	Paper.paint(go, Paper.GREEN)
	go.custom_minimum_size = Vector2(132, 60)
	go.focus_mode = Control.FOCUS_NONE
	go.pressed.connect(send)
	row.add_child(go)

## Asked once: the rules of the talk.
func _make_oath(to: Control) -> void:
	_oath = _padded(to, PanelContainer.new())
	_oath.name = "Oath"
	_oath.get_parent().add_theme_constant_override("margin_bottom", 12)
	_oath.add_theme_stylebox_override("panel", Paper.card(true))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_oath.add_child(v)
	v.add_child(_label("Sohbetin adabı", 25, Paper.HEAD, true))
	for rule in GameData.talk["rules"]:
		v.add_child(_label("•  " + rule, 20, Paper.INK))
	var yes := UiTheme.button("Kabul ediyorum", true)
	yes.name = "Agree"
	Paper.paint(yes, Paper.GREEN)
	yes.custom_minimum_size.y = 60
	yes.pressed.connect(func():
		talk().agree()
		_show_row())
	v.add_child(yes)

func _label(text: String, size_: int, color: Color, bold := false) -> Label:
	var l := UiTheme.label(text, size_, color, UiTheme.bold_font() if bold else null)
	l.add_theme_constant_override("outline_size", 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# --- Open and shut -------------------------------------------------------------------------

func open(where := "", top := 120.0) -> void:
	_top = top
	if where != "":
		_turn(where)
	elif not channel in talk().channels() and talk().partner(channel) == "":
		_turn(talk().island_channel() if channel.begins_with("ada:") else Sohbet.WORLD)
	show()
	_place()
	_shown = ""
	_asked = 0.0
	_show_row()
	_refresh()
	_holder.position.y = 90.0
	modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(_holder, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 1.0, 0.12)

func close() -> void:
	if not visible:
		return
	_drop_who()
	edit.release_focus()
	hide()
	closed.emit()

## Back: first the little card, then the sheet.
func go_back() -> void:
	if is_instance_valid(_who):
		_drop_who()
	else:
		close()

func _place() -> void:
	if not visible:
		return
	sheet.offset_top = _top
	sheet.offset_bottom = -_lift

func _show_row() -> void:
	var may: bool = talk().data["agreed"]
	_oath.get_parent().visible = not may
	var homeless: bool = channel == Sohbet.ALLIANCE and Alliance.mine().is_empty()
	row.get_parent().visible = may and not homeless and channel != Sohbet.PRIVATE
	var who: String = talk().partner(channel)
	edit.placeholder_text = "%s için yaz…" % who if who != "" else {Sohbet.WORLD: "Bütün dünyaya yaz…", Sohbet.ALLIANCE: "İttifakına yaz…"}.get(channel, "Komşularına yaz…")

func _turn(where: String) -> void:
	_drafts[channel] = edit.text
	channel = where
	edit.text = _drafts.get(where, "")
	_shown = ""
	_asked = 0.0
	_drop_who()
	_show_row()

func _process(delta: float) -> void:
	if not visible:
		return
	# The writing row stands on the phone's keyboard, not under it.
	var up := 0.0
	if OS.has_feature("mobile"):
		up = DisplayServer.virtual_keyboard_get_height() * get_viewport_rect().size.y / maxf(1.0, DisplayServer.screen_get_size().y)
	if absf(up - _lift) > 1.0:
		_lift = up
		_place()
		_to_end()
	_time += delta
	if _time < 0.5:
		return
	_time = 0.0
	_refresh()
	var mail: bool = channel.begins_with(Sohbet.PRIVATE)
	if (Social.is_open("mail") if mail else talk().live()) and Time.get_ticks_msec() / 1000.0 - _asked > EVERY:
		_asked = Time.get_ticks_msec() / 1000.0
		talk().fetch(channel)

# --- The lines -------------------------------------------------------------------------------

func _refresh() -> void:
	if channel == Sohbet.PRIVATE:
		_letters()
		return
	var all: Array = talk().lines(channel)
	talk().seen(channel)
	var now := "%s %d %s %s" % [channel, all.size(), all[-1]["at"] if not all.is_empty() else 0, talk().channels().map(func(c): return talk().unread(c))]
	if now == _shown:
		return
	var low := _shown == "" or scroll.scroll_vertical >= scroll.get_v_scroll_bar().max_value - scroll.size.y - 60.0
	_shown = now
	_fill_tabs()
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	list.alignment = BoxContainer.ALIGNMENT_END
	var who: String = talk().partner(channel)
	if who != "":
		_private_head(who)
	if channel == Sohbet.ALLIANCE and Alliance.mine().is_empty():
		list.add_child(_label("Bir ittifakta değilsin. Katılınca burası sizin odanız olur.", 21, Paper.MUTED))
		var go := UiTheme.button("İttifaklara bak", true)
		go.name = "Alliances"
		Paper.paint(go, Paper.GREEN)
		go.custom_minimum_size.y = 60
		go.pressed.connect(func():
			close()
			alliance_wanted.emit())
		list.add_child(go)
		return
	if all.is_empty():
		list.add_child(_label("Henüz yazışmadınız. İlk selamı sen ver!" if who != "" else "Ortalık sessiz. İlk selamı sen ver!", 21, Paper.MUTED))
	var silent: Array = talk().data["blocked"]
	if not silent.is_empty() and who == "":
		var b := _act("Blocked", "Engellenenler (%d)" % silent.size(), show_blocked)
		b.custom_minimum_size = Vector2(250, 48)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		list.add_child(b)
	if not all.is_empty() and channel != Sohbet.ALLIANCE and not (talk().posted(who) if who != "" else talk().live()):
		var note := _label("Sunucu açılana dek seninle bilgisayar valileri konuşur.", 17, Paper.MUTED)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(note)
	var before := {}
	for l in all.slice(-SHOWN):
		list.add_child(_line(l, before))
		before = l
	if low:
		_to_end()

func _to_end() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

func _fill_tabs() -> void:
	_with.get_parent().visible = false
	for c in _with.get_children():
		_with.remove_child(c)
		c.queue_free()
	for c in tabs.get_children():
		tabs.remove_child(c)
		c.queue_free()
	for c in talk().channels():
		var name_: String = {Sohbet.WORLD: "Dünya", Sohbet.ALLIANCE: "İttifak", Sohbet.PRIVATE: "Özel"}.get(c, "Ada")
		var b := UiTheme.button(name_, false)
		b.name = "Room_" + (c if not c.begins_with("ada:") else "ada")
		b.focus_mode = Control.FOCUS_NONE
		b.clip_text = true
		b.custom_minimum_size.y = 54
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if c == channel or (c == Sohbet.PRIVATE and talk().partner(channel) != ""):
			Paper.paint(b, Paper.NAVY)
		b.pressed.connect(func():
			_turn(c)
			_show_row()
			_refresh())
		tabs.add_child(b)
		var n: int = talk().unread(c) if c != channel else 0
		if n > 0:
			var dot := UiTheme.label(str(mini(n, 99)), 17, Color.WHITE, UiTheme.bold_font())
			dot.name = "Dot"
			dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dot.add_theme_stylebox_override("normal", UiTheme.box(Paper.RED, Color.WHITE, 1, 12))
			dot.custom_minimum_size = Vector2(26, 24)
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(dot)
			dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, -5)

# --- The private talks ----------------------------------------------------------------------------

## The list of those written with, and the neighbours one could write to.
func _letters() -> void:
	var people: Array = talk().partners()
	var now := "%s %s %s" % [channel, people.map(func(x): return [x["name"], x["last"]["at"], x["unread"]]), talk().channels().map(func(c): return talk().unread(c))]
	if now == _shown:
		return
	_shown = now
	_fill_tabs()
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	list.alignment = BoxContainer.ALIGNMENT_BEGIN
	if people.is_empty():
		list.add_child(_label("Özel mesajların burada durur; ikinizden başkası okuyamaz. Sohbette birinin sözüne dokunup “Özel mesaj yaz” diyebilir ya da aşağıdan komşunu seçebilirsin.", 21, Paper.MUTED))
	for x in people:
		var last: Dictionary = x["last"]
		_person(x["name"], x["to"], ("Sen: " if last["me"] else "") + String(last["text"]), clock(float(last["at"])), x["unread"])
	var isl: String = GameState.city.get("island", "")
	var near: Array = GameData.island_data(isl).get("neighbors", []).filter(func(n): return not n.get("camp", false) and String(n.get("owner", "")) != "" \
		and not talk().blocked(n["owner"]) and not people.any(func(x): return x["name"] == n["owner"]))
	if near.is_empty():
		return
	list.add_child(_label("Komşuların", 23, Paper.HEAD, true))
	for n in near.slice(0, 8):
		_person(n["owner"], {"name": n["city"], "owner": n["owner"], "island": isl, "id": n["spot"], "kind": "neighbor"}, "%s · yazmak için dokun" % n["city"], "", 0)

func _person(who: String, to: Dictionary, words: String, when: String, fresh: int) -> void:
	var b := Button.new()
	b.name = "Person"
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size.y = 78
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiTheme.box(Color("fffdf6") if state != "pressed" else Color("f3e3bb"), Paper.CARD_EDGE if fresh == 0 else Paper.GREEN, 1 if fresh == 0 else 2, 14))
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var flag: Control = Hanging.make(GameState.banner_of(who), Vector2(42, 56))
	flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(flag)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	for part in [[who, 22, Paper.HEAD, true], [words, 19, Paper.INK if fresh > 0 else Paper.MUTED, false]]:
		var l := _label(part[0], part[1], part[2], part[3])
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(l)
	var side := VBoxContainer.new()
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(side)
	if when != "":
		var t := _label(when, 17, Paper.MUTED)
		t.autowrap_mode = TextServer.AUTOWRAP_OFF
		side.add_child(t)
	if fresh > 0:
		var dot := UiTheme.label(str(mini(fresh, 99)), 17, Color.WHITE, UiTheme.bold_font())
		dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dot.add_theme_stylebox_override("normal", UiTheme.box(Paper.RED, Color.WHITE, 1, 12))
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_child(dot)
	b.pressed.connect(func(): talk_with(to))
	list.add_child(b)

## Turns to the private talk with one person.
func talk_with(to: Dictionary) -> void:
	_drop_who()
	_turn(talk().meet(to))
	_show_row()
	_refresh()

## Over the lines: the way back to the list, whom we talk with, and his town.
func _private_head(who: String) -> void:
	var to: Dictionary = talk().address(who)
	var h := HBoxContainer.new()
	h.name = "With"
	h.add_theme_constant_override("separation", 8)
	var back := _act("BackToLetters", "‹ Mesajlar", func():
		_turn(Sohbet.PRIVATE)
		_show_row()
		_refresh())
	back.custom_minimum_size = Vector2(150, 50)
	h.add_child(back)
	var name_ := _label(who if String(to.get("name", who)) == who else "%s · %s" % [who, to.get("name", "")], 21, Paper.HEAD, true)
	name_.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_.clip_text = true
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(name_)
	if String(to.get("island", "")) != "":
		var go := _act("Island", "Adası", func():
			close()
			island_wanted.emit(to["island"]))
		go.custom_minimum_size = Vector2(100, 50)
		h.add_child(go)
	var out := _act("Forget", "Sil", func():
		talk().forget(who)
		_turn(Sohbet.PRIVATE)
		_show_row()
		_refresh())
	out.custom_minimum_size = Vector2(76, 50)
	h.add_child(out)
	_with.add_child(h)
	_with.get_parent().visible = true

static func clock(t: float) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(t + Time.get_time_zone_from_system()["bias"] * 60))
	return "%02d:%02d" % [d["hour"], d["minute"]]

func _line(l: Dictionary, before: Dictionary) -> Control:
	if l.get("kind", "chat") == "notice":
		var n := _label("— %s —" % l["text"], 18, Paper.MUTED)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return n
	var mine: bool = l.get("me", false)
	var same: bool = not before.is_empty() and before["name"] == l["name"] and before.get("me", false) == mine
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_END if mine else BoxContainer.ALIGNMENT_BEGIN
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	if not mine:
		var flag: Control = Hanging.make(GameState.banner_of(l["name"]), Vector2(36, 48)) if not same else Control.new()
		flag.custom_minimum_size.x = 36
		flag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(flag)
	var bubble := PanelContainer.new()
	bubble.name = "Bubble"
	bubble.mouse_filter = Control.MOUSE_FILTER_PASS
	var look := UiTheme.box(Color("d5ecd2") if mine else Color("fffdf6"), Color("8dbb8c") if mine else Paper.CARD_EDGE, 1, 14)
	look.content_margin_left = 12
	look.content_margin_right = 12
	look.content_margin_top = 5
	look.content_margin_bottom = 7
	bubble.add_theme_stylebox_override("panel", look)
	h.add_child(bubble)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(v)
	var tag: String = l.get("tag", "")
	var called := "Sen" if mine else ("[%s] %s" % [tag, l["name"]] if tag != "" else String(l["name"]))
	var top := _label("%s  ·  %s" % [called, clock(float(l["at"]))], 17, Color("23713c") if mine else Paper.HEAD, true)
	top.autowrap_mode = TextServer.AUTOWRAP_OFF
	var rank: Dictionary = GameState.fermans.rank_of(l["name"], mine)
	if rank.is_empty():
		v.add_child(top)
	else:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(line)
		line.add_child(_rank(rank))
		line.add_child(top)
		if rank["lord"]:
			look.bg_color = Color("fff1c9") if not mine else look.bg_color
			look.border_color = Color("c8942f")
			look.set_border_width_all(2)
	var words := _label(l["text"], 21, Paper.INK)
	var wide := UiTheme.bold_font().get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 8.0
	words.custom_minimum_size.x = clampf(wide, 60.0, get_viewport_rect().size.x * 0.72)
	v.add_child(words)
	if not mine:
		var from := [Vector2.INF]
		bubble.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:
					from[0] = e.global_position
				elif from[0].distance_to(e.global_position) < 14.0:
					show_who(l))
	return h

## The title of the Serdar, or of one he raised, on a small enamel plate.
func _rank(rank: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.name = "Rank"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var look := UiTheme.box(Color("9c2f22") if rank["lord"] else Color("17405a"), Color("f0c060"), 2 if rank["lord"] else 1, 9)
	look.content_margin_left = 6
	look.content_margin_right = 8
	look.content_margin_top = 1
	look.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", look)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var pic := TextureRect.new()
	pic.texture = UiTheme.icon(rank["icon"])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(20, 20)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(pic)
	var l := UiTheme.label(rank["name"], 15, Color("ffe9b0"), UiTheme.bold_font())
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	return p

func send() -> void:
	var text := edit.text
	if text.strip_edges() == "":
		return
	var why: String = await talk().say(channel, text)
	if why != "":
		notice.emit(why, true)
		return
	edit.text = ""
	Audio.play("tap")
	_shown = ""
	_refresh()

# --- What can be done with one who spoke -------------------------------------------------------

func _drop_who() -> void:
	if is_instance_valid(_who):
		_who.get_parent().queue_free()
	_who = null

## Those silenced, each with the way back.
func show_blocked() -> void:
	var v := _card()
	v.add_child(_label("Engellediklerin", 27, Paper.HEAD, true))
	v.add_child(_label("Yazdıkları sana görünmez. Dokununca engel kalkar.", 19, Paper.MUTED))
	for who in talk().data["blocked"].slice(-7):
		v.add_child(_act("Free", "%s · engeli kaldır" % who, func():
			var why: String = await talk().block(who, false)
			_drop_who()
			_shown = ""
			_refresh()
			notice.emit(why if why != "" else "%s yine görünür" % who, why != "")))
	v.add_child(_act("Never", "Vazgeç", _drop_who))

## A small card in the middle over everything; returns the column to fill.
func _card() -> VBoxContainer:
	_drop_who()
	edit.release_focus()
	var over := ColorRect.new()
	over.color = Color(0.02, 0.05, 0.09, 0.45)
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_drop_who())
	add_child(over)
	_who = PanelContainer.new()
	_who.name = "Who"
	_who.add_theme_stylebox_override("panel", Paper.card(true))
	over.add_child(_who)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_who.add_child(v)
	_who.custom_minimum_size.x = get_viewport_rect().size.x - 72.0
	_settle(over, _who)
	return v

## Its height is known only after the words have been broken into lines.
func _settle(over: Control, card: Control) -> void:
	over.modulate.a = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(card):
		card.reset_size()
		card.position = ((get_viewport_rect().size - card.size) * 0.5).round()
		over.modulate.a = 1.0

func show_who(l: Dictionary, complain := false) -> void:
	var v := _card()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	h.add_child(Hanging.make(GameState.banner_of(l["name"]), Vector2(56, 76)))
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(c)
	c.add_child(_label(l["name"], 27, Paper.HEAD, true))
	var rank: Dictionary = GameState.fermans.rank_of(l["name"])
	if not rank.is_empty():
		var plate := _rank(rank)
		plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		c.add_child(plate)
	c.add_child(_label("“%s”" % l["text"], 19, Paper.MUTED))
	if complain:
		v.add_child(_label("Neden şikâyet ediyorsun?", 21, Paper.INK, true))
		v.add_child(_label("Şikâyetin, yazdığı sözle birlikte oyun yönetimine gider. Kimin şikâyet ettiği ona söylenmez; sen de onu artık görmezsin.", 18, Paper.MUTED))
		for reason in GameData.talk["reasons"]:
			v.add_child(_act("Reason", reason, func(): _silence(l, reason)))
	else:
		var to: Dictionary = _address(l)
		if not to.is_empty():
			v.add_child(_act("Letter", "Özel mesaj yaz", func(): talk_with(to)))
		if to.get("island", "") != "":
			v.add_child(_act("Island", "Adasına git · %s" % GameData.island_brief(to["island"]).get("name", ""), func():
				close()
				island_wanted.emit(to["island"])))
		v.add_child(_act("Block", "Engelle", func(): _silence(l, "")))
		v.add_child(_act("Report", "Şikâyet et", func(): show_who(l, true), Paper.RED))
	v.add_child(_act("Never", "Vazgeç", _drop_who))

func _act(node_name: String, text: String, does: Callable, face := Color.TRANSPARENT) -> Button:
	var b := UiTheme.button(text, false)
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 58
	if face.a > 0.0:
		Paper.paint(b, face)
	b.pressed.connect(does)
	return b

## Where a letter to him goes: {} when he cannot be written to.
func _address(l: Dictionary) -> Dictionary:
	if talk().partner(channel) != "":
		return {}
	if talk().live() or (channel == Sohbet.ALLIANCE and Alliance.remote()):
		return {"name": l["name"], "owner": l["name"], "island": "", "id": "", "kind": "remote"}
	if String(l.get("island", "")) != "":
		return {"name": GameState.neighbor_at(l["island"], l["spot"]).get("city", l["name"]), "owner": l["name"], "island": l["island"], "id": l["spot"], "kind": "neighbor"}
	for m in Alliance.mine().get("members", []):
		if m["name"] == l["name"] and String(m.get("island", "")) != "":
			return {"name": m.get("city", l["name"]), "owner": l["name"], "island": m["island"], "id": m.get("spot", ""), "kind": "neighbor"}
	return {"name": l["name"], "owner": l["name"], "island": "", "id": "", "kind": "neighbor"}

func _silence(l: Dictionary, reason: String) -> void:
	var why: String = await (talk().block(l["name"]) if reason == "" else talk().report(l, reason))
	_drop_who()
	_shown = ""
	_refresh()
	notice.emit(why if why != "" else ("%s artık sana görünmez" % l["name"] if reason == "" else ("Şikâyetin oyun yönetimine iletildi; %s sana görünmez" if talk().live() else "%s artık sana görünmez. Sunucu açılınca şikâyetler oyun yönetimine gidecek") % l["name"]), why != "")
