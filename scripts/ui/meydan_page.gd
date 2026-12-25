extends RefCounted
## The square of an island: its topics, one topic with its answers, and the desk for a new
## one. The rules are in scripts/core/meydan.gd; drawn with the parts of tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")

var p: RefCounted   # tall_pages.gd
var island := ""
var _kind := ""        # shown kind of topics, "" for all
var _topic := 0        # the open topic
var _writing := false  # the desk for a new topic
var _new_kind := "genel"
var _title := ""
var _draft := ""
var _sure := false
## Online: what the server last sent.
var _rows: Array = []
var _lines: Array = []
var _shown := 0

func _init(pages: RefCounted) -> void:
	p = pages

func show_island(id: String) -> void:
	island = id
	_kind = ""
	_topic = 0
	_writing = false
	_rows = []
	_fetch()

func _online() -> bool:
	return Social.is_open("square")

func _fetch() -> void:
	if not _online():
		return
	if _topic > 0:
		_lines = await Social.square_posts(_topic)
	else:
		_rows = await Social.square_topics(island)
	if p.d.visible and p.d._mode == "square":
		p.d._rebuild()

func _go(topic: int, writing := false) -> void:
	_topic = topic
	_writing = writing
	_draft = ""
	_sure = false
	_lines = []
	p.d.scroll.scroll_vertical = 0
	p.d._rebuild()
	_fetch()

func fill(body: Control) -> void:
	p.d.title_label.text = "Meydan · %s" % GameData.island_brief(island).get("name", "")
	if _writing:
		_desk(body)
	elif _topic > 0:
		_open_topic(body)
	else:
		_list(body)

# --- The topics -------------------------------------------------------------------

func _list(body: Control) -> void:
	var g := GameState.meydan
	var why := g.check_speak(island)
	if why == "":
		p._add(body, p._btn("NewTopic", "Yeni konu aç", true, func(): _go(0, true)))
	else:
		p._add(body, p._text(why, 19, Paper.MUTED))
	_works(body)
	var chips: HFlowContainer = p._flow(body, 6)
	chips.name = "Kinds"
	chips.set_meta("fitted", true)
	for id in [""] + g.kinds().keys():
		var b: Button = p._btn("Kind_" + (id if id != "" else "hepsi"), "Hepsi" if id == "" else g.kinds()[id]["name"], false, func():
			_kind = id
			p.d._rebuild(), 48)
		b.custom_minimum_size.x = 100
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		if id == _kind:
			Paper.paint(b, Paper.NAVY)
		chips.add_child(b)
	var rows: Array = _rows.filter(func(x): return _kind == "" or x["kind"] == _kind) if _online() else g.topics(island, _kind)
	if rows.is_empty():
		p._card(body, "Quiet").add_child(p._text("Meydan sessiz. İlk sözü sen söyle.", 21, Paper.MUTED))
	for x in rows:
		_row(body, x)

## What the whole island builds together; the talk is about these.
func _works(body: Control) -> void:
	if GameState.city.get("island", "") != island:
		return
	var v: VBoxContainer = p._card(body, "Works", false, 6)
	p._head(v, "Adanın ortak işleri", 23)
	var h: HBoxContainer = p._line(v, 10)
	for res in GameState.island_sites.get(island, {}):
		var b: Button = p._btn("Site_" + res, "%s · Sv. %d" % [GameData.resource_name(res), int(GameState.island_sites[island][res]["level"])], false, func(): p.d.open_site(res), 56)
		b.icon = UiTheme.resource_icon(res)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 32)
		h.add_child(b)

func _row(body: Control, x: Dictionary) -> void:
	var b := Button.new()
	b.name = "Topic_%d" % int(x["id"])
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Paper.card(x["fresh"]))
	p._add(body, b)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	b.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	h.add_child(p._pic(UiTheme.icon(GameState.meydan.kinds()[x["kind"]]["icon"]), 48))
	var c: VBoxContainer = p._column(h, 1)
	c.add_child(p._text(x["title"], 22, Paper.HEAD, true))
	c.add_child(p._text("%s açtı · son söz %s, %s" % ["Sen" if x["me"] else x["by"], x["last_by"], _ago(float(x["last"]))], 18, Paper.MUTED))
	var n := UiTheme.label(str(int(x["answers"])), 21, Color("fffaf0") if x["fresh"] else Paper.INK, UiTheme.bold_font())
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.custom_minimum_size.x = 46
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	n.add_theme_stylebox_override("normal", UiTheme.box(Paper.RED if x["fresh"] else Color("efe0bb"), Color.TRANSPARENT, 0, 12))
	h.add_child(n)
	for part in h.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.custom_minimum_size.y = 84
	h.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(84.0, h.get_combined_minimum_size().y + 24.0))
	b.pressed.connect(func(): _go(int(x["id"])))

func _ago(at: float) -> String:
	var s := maxf(0.0, GameState.now() - at)
	if s < 60.0:
		return "şimdi"
	return "%d dk önce" % (s / 60.0) if s < 3600.0 else "%d saat önce" % (s / 3600.0) if s < 86400.0 else "%d gün önce" % (s / 86400.0)

# --- One topic ----------------------------------------------------------------------

func _back(body: Control) -> void:
	var b: Button = p._btn("Back", "‹  Bütün konular", false, func(): _go(0), 50)
	b.custom_minimum_size.x = 210
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p._add(body, b)

func _open_topic(body: Control) -> void:
	var g := GameState.meydan
	_back(body)
	var x := {}
	if _online():
		for r in _rows:
			if int(r["id"]) == _topic:
				x = r
	else:
		x = g.topic(island, _topic)
	if x.is_empty():
		p._card(body, "Gone").add_child(p._text("Bu konu artık yok.", 21, Paper.MUTED))
		return
	g.seen(island, _topic)
	var lines: Array = _lines if _online() else g.posts(x)
	_shown = lines.size()
	var head: VBoxContainer = p._card(body, "Head")
	var h: HBoxContainer = p._line(head, 12)
	h.add_child(p._pic(UiTheme.icon(g.kinds()[x["kind"]]["icon"]), 50))
	var title: Label = p._text(x["title"], 25, Paper.HEAD, true)
	h.add_child(title)
	for i in lines.size():
		_line(body, lines[i], i == 0)
	if x["me"]:
		var drop: Button = p._btn("Drop", "Emin misin?" if _sure else "Konuyu sil", false, func():
			if not _sure:
				_sure = true
				p.d._rebuild()
				return
			var said: String = await g.drop(island, _topic)
			p.d.notice.emit(said if said != "" else "Konu silindi", said != "")
			_go(0), 50)
		drop.custom_minimum_size.x = 160
		drop.size_flags_horizontal = Control.SIZE_SHRINK_END
		p._add(body, drop)
	if g.check_speak(island) != "":
		return
	var card: VBoxContainer = p._card(body, "Answer")
	var edit := _field("AnswerEdit", _draft, "Sen ne dersin?", 110)
	edit.text_changed.connect(func(): _draft = edit.text)
	card.add_child(edit)
	card.add_child(p._btn("Say", "Cevap yaz", true, func():
		var said: String = await g.say(island, _topic, edit.text)
		if said != "":
			p.d.notice.emit(said, true)
			return
		_draft = ""
		Audio.play("tap")
		if _online():
			await _fetch()
		p.d._rebuild()
		_to_end()))
	# An answer that falls due while the page is open.
	if not _online():
		p._live(func():
			if _draft == "" and not edit.has_focus() and g.posts(x).size() != _shown:
				_shown = g.posts(x).size()
				p.d._rebuild.call_deferred())

func _to_end() -> void:
	await p.d.get_tree().process_frame
	await p.d.get_tree().process_frame
	p.d.scroll.scroll_vertical = int(p.d.scroll.get_v_scroll_bar().max_value)

func _line(body: Control, l: Dictionary, first: bool) -> void:
	var v: VBoxContainer = p._card(body, "Post", first, 4)
	var h: HBoxContainer = p._line(v, 12)
	h.add_child(Hanging.make(GameState.my_banner() if l["me"] else GameState.banner_of(l["name"]), Vector2(38, 52)))
	var c: VBoxContainer = p._column(h, 0)
	c.add_child(p._text("%s%s" % [l["name"], "  (sen)" if l["me"] else ""], 20, Paper.GREEN if l["me"] else Paper.INK, true))
	c.add_child(p._text(_ago(float(l["at"])), 17, Paper.MUTED))
	if _online() and not l["me"]:
		var b: Button = p._btn("Report", "Bildir", false, func():
			var said: String = await Social.report(l["name"], "Ada meydanı", l["text"], "square")
			p.d.notice.emit(said if said != "" else "Bildirimin ulaştı, teşekkürler", said != ""), 44)
		b.custom_minimum_size.x = 90
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		h.add_child(b)
	v.add_child(p._text(l["text"], 21, Paper.INK))

# --- A new topic ----------------------------------------------------------------------

func _field(node_name: String, text: String, hint: String, high: float) -> TextEdit:
	var edit := TextEdit.new()
	edit.name = node_name
	edit.text = text
	edit.placeholder_text = hint
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.custom_minimum_size = Vector2(0, high)
	edit.add_theme_font_size_override("font_size", 23)
	edit.add_theme_color_override("font_color", Paper.INK)
	edit.add_theme_color_override("font_placeholder_color", Paper.MUTED)
	edit.add_theme_color_override("caret_color", Paper.HEAD)
	for state in ["normal", "focus"]:
		var look := UiTheme.box(Color("fbf3dc"), Paper.CARD_EDGE, 1, 10)
		look.set_content_margin_all(12)
		edit.add_theme_stylebox_override(state, look)
	return edit

func _desk(body: Control) -> void:
	var g := GameState.meydan
	_back(body)
	var v: VBoxContainer = p._card(body, "Desk")
	p._head(v, "Yeni konu", 25)
	var chips: HFlowContainer = p._flow(v, 6)
	for id in g.kinds():
		var b: Button = p._btn("Pick_" + id, g.kinds()[id]["name"], false, func():
			_new_kind = id
			p.d._rebuild(), 50)
		b.custom_minimum_size.x = 118
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		if id == _new_kind:
			Paper.paint(b, Paper.NAVY)
		chips.add_child(b)
	var title := LineEdit.new()
	title.name = "TitleEdit"
	title.text = _title
	title.placeholder_text = "Başlık"
	title.max_length = g.TITLE_MAX
	title.custom_minimum_size.y = 56
	title.add_theme_font_size_override("font_size", 23)
	title.text_changed.connect(func(t: String): _title = t)
	v.add_child(title)
	var edit := _field("TextEdit", _draft, "Meydana ne söylemek istersin?", 220)
	edit.text_changed.connect(func(): _draft = edit.text)
	v.add_child(edit)
	v.add_child(p._btn("Post", "Meydana as", true, func():
		var said: String = await g.start(island, _new_kind, title.text, edit.text)
		if said != "":
			p.d.notice.emit(said, true)
			return
		_title = ""
		Audio.play("reward")
		p.d.notice.emit("Konun meydana asıldı", false)
		_go(0)))
	v.add_child(p._text("Kırıcı söz, reklam ve kişisel bilgi yazmayalım. Adanda şehri olan herkes okur.", 18, Paper.MUTED))
