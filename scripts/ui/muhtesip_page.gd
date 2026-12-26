extends "res://scripts/ui/scene_parts.gd"
## The desk of the Muhtesip (scripts/net/muhtesip.gd): the petitions that wait, one of them with the
## words it is about and the verdicts to be given, those who are being punished, the book of all
## that was done, and the helpers. Only a keeper finds the way here (state_page.gd, the menu).

const TABS := [["kutu", "Şikâyetler", "res://assets/ui/icons/raporlar.webp"], ["ceza", "Cezalılar", "res://assets/ui/icons/kilit.webp"],
	["defter", "Defter", "res://assets/ui/iznik_09/defter.webp"], ["gorevli", "Görevliler", "res://assets/ui/emblems/kavuk.webp"]]
const PAST := {"uyari": "uyarı", "ad": "ad değişimi", "sus": "susturma", "yasak": "yasak"}

var tab := "kutu"
var _case := ""        # the one on the desk
var _reason := ""
var _verdict := -1     # which of VERDICTS lies ready to be sealed
var _rows: Array = []
var _asked := ""       # what _rows holds; "": still to be asked for
var _busy := false

func _init(pages: RefCounted) -> void:
	p = pages

func desk() -> RefCounted:
	return Social.keeper

func show_desk() -> void:
	tab = "kutu"
	_back()

func _back() -> void:
	_case = ""
	_verdict = -1
	_asked = ""

func _go(id: String) -> void:
	tab = id
	_back()
	p.d.scroll.scroll_vertical = 0
	p.d._rebuild()

## The rows of the open tab come from the server; the page is drawn again when they are here.
func _need() -> bool:
	if _asked == tab:
		return true
	if not _busy:
		_busy = true
		var for_ := tab
		var got: Array = await {"kutu": desk().box, "ceza": desk().penalties, "defter": desk().book, "gorevli": desk().men}[for_].call()
		_busy = false
		_rows = got
		_asked = for_
		p.d._rebuild.call_deferred()
	return false

func fill(body: Control) -> void:
	var d: Control = p.d
	d.title_label.text = "Muhtesip"
	_office(body)
	d._alliance.art.tabs(body, TABS.map(func(t): return [t[0], t[1], load(t[2]), str(desk().waiting) if t[0] == "kutu" and desk().waiting > 0 else ""]), tab, _go)
	if _asked != tab:
		_need()
		return
	match tab:
		"kutu":
			var one := _rows.filter(func(c): return String(c["id"]) == _case)
			if one.is_empty():
				_box(body)
			else:
				_on_desk(body, one[0])
		"ceza": _punished(body)
		"defter": _book(body)
		"gorevli": _men(body)

func _office(body: Control) -> void:
	var hall := _hall(body, "divan", 250)
	var man := _figure(load("res://assets/ui/vali/kadi.webp"))
	man.position = Vector2(4, 8)
	man.size = Vector2(210, 520)
	hall.add_child(man)
	_breathe(man)
	var v := VBoxContainer.new()
	v.position = Vector2(222, 40)
	v.size = Vector2(330, 180)
	v.add_theme_constant_override("separation", 10)
	hall.add_child(v)
	v.add_child(_plate(desk().RANKS.get(desk().rank, ""), 26))
	var n: int = desk().waiting
	v.add_child(_plate("Kutuda %d şikâyet var" % n if n > 0 else "Kutu boş, çarşı huzurlu", 20))
	if not desk().trial.is_empty():
		v.add_child(_plate("Deneme masası", 18))
	_rim(hall)

# --- The box ------------------------------------------------------------------------------------

func _box(body: Control) -> void:
	var board := _board(body, "Box", "Bekleyen dilekçeler")
	if _rows.is_empty():
		_say_on(board, "Bekleyen şikâyet yok.", 21, DIM)
		return
	var g := _grid(board, "Cases", 2)
	for c in _rows:
		var b := _face(g, "Case", Vector2(0, 214), func():
			_case = String(c["id"])
			_reason = String(c["reasons"][0]) if not c["reasons"].is_empty() else ""
			_verdict = -1
			p.d.scroll.scroll_vertical = 0
			p.d._rebuild())
		b.set_meta("who", c["name"])
		var sheet := Sheet.new()
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(sheet)
		var s := Hanging.make(GameState.banner_of(c["name"]), Vector2(44, 60))
		s.still = true
		s.position = Vector2(24, 26)
		s.size = Vector2(44, 60)
		b.add_child(s)
		var name_ := _words_on(b, "Name", c["name"], 22, Color("7a2e17"), 28, 30, UiTheme.title_font())
		var since := _words_on(b, "Since", GameState.format_ago(maxi(0, int(GameState.now() - float(c["since"])))), 16, Color("8b7350"), 58, 22)
		for l in [name_, since]:
			l.offset_left = 74
			l.offset_right = -24
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var why := _words_on(b, "Why", "\n".join(c["reasons"].slice(0, 2)), 18, Color("3b2412"), 90, 52)
		why.offset_left = 22
		why.offset_right = -22
		_words_on(b, "Count", "%d kişi yazdı" % int(c["count"]), 19, Color("a3281c") if int(c["count"]) > 2 else Color("6d5838"), 146, 26, UiTheme.title_font())

func _on_desk(body: Control, c: Dictionary) -> void:
	_ribbon(body, c["name"], "Kutu", func():
		_case = ""
		p.d._rebuild())
	var words := []
	for w in c["words"]:
		words.append("“%s”\n%s · %s" % [w["text"], desk().PLACES.get(w["where"], ""), GameState.format_ago(maxi(0, int(GameState.now() - float(w["at"]))))])
	var sheet := _scroll(body, "Words", "Yazdıkları", "\n\n".join(words), "Son bir haftada, şikâyet edenin görebildiği bir söz yok.")
	if words.is_empty() and String(c.get("told", "")) != "":
		_say_on(sheet, "Şikâyet edenin gösterdiği söz (sunucuda bulunamadı): “%s”" % c["told"], 18, Color("8b7350"))
	var who := _board(body, "Case", "")
	_say_on(who, "Şikâyet edenler: " + ", ".join(c["by"]), 19, CREAM)
	var past := []
	for k in PAST:
		if int(c["past"].get(k, 0)) > 0:
			past.append("%d %s" % [int(c["past"][k]), PAST[k]])
	_say_on(who, "Geçmişi: " + (", ".join(past) if not past.is_empty() else "temiz"), 19, BAD if not past.is_empty() else GOOD)
	var why := _board(body, "Reasons", "Sebep")
	var g := _grid(why, "Grid", 2)
	for r in GameData.talk["reasons"]:
		var b := _face(g, "Reason", Vector2(0, 46), func():
			_reason = r
			p.d._rebuild())
		var n := Niche.new()
		n.on = r == _reason
		n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(n)
		_words_on(b, "Name", r, 18, Color("ffe6a8") if r == _reason else CREAM, 0, 44)
	var board := _board(body, "Verdicts", "Hükmün")
	g = _grid(board, "Grid", 3)
	for i in desk().VERDICTS.size():
		var v: Array = desk().VERDICTS[i]
		if not v[4] or desk().chief():
			_medal(g, "Verdict_%s_%d" % [v[0], v[1]], load("res://assets/ui/emblems/%s.webp" % v[3]), v[2], false, i == _verdict, func():
				_verdict = i
				p.d._rebuild())
	if _verdict < 0:
		_say_on(board, "Bir hüküm seç.", 19, DIM)
		return
	var v: Array = desk().VERDICTS[_verdict]
	_say_on(board, {"temiz": "Dosya kapanır, kimseye ceza verilmez.", "uyari": "Ona bir uyarı mektubu gider.", "ad": "Adı “Bey …” olur, yeni ad seçmesi istenir.",
		"sus": "Bu süre boyunca hiçbir yere yazamaz, oyunu oynar.", "yasak": "Oyuna giremez, şehirleri yerinde kalır."}[v[0]] + " Şikâyet edenlere bakıldığı yazılır.", 19, CREAM)
	var seal := _face(board, "Seal", Vector2(0, 58), func():
		var said: String = await desk().judge(c, v[0], v[1], _reason)
		_done(said, "%s: %s" % [c["name"], v[2]]))
	_key(seal, "Mühürle · " + v[2], Color("8c2f22") if v[0] in ["sus", "yasak"] else Color("2f8f4e"), 50.0)

func _done(why: String, good: String) -> void:
	p.d.notice.emit(good if why == "" else why, why != "")
	if why == "":
		_back()
	if p.d.visible and p.d._mode == "muhtesip":
		p.d._rebuild()

# --- The punished, the book and the helpers ---------------------------------------------------

## A line of a board: a sancak, two lines of words and a key at the end.
func _row(to: Control, node_name: String, who: String, first: String, second: String, key := "", does := Callable()) -> void:
	var h: HBoxContainer = p._line(to, 12)
	h.name = node_name
	var s := Hanging.make(GameState.banner_of(who), Vector2(42, 58))
	s.still = true
	h.add_child(s)
	var v: VBoxContainer = p._column(h, 0)
	_say_on(v, first, 21, CREAM, true, false)
	_say_on(v, second, 17, DIM, false, false)
	if key != "":
		var b := _face(h, "Do", Vector2(128, 50), does)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_key(b, key, Color("24486b"), 40.0)

func _punished(body: Control) -> void:
	var board := _board(body, "Punished", "Cezası sürenler")
	if _rows.is_empty():
		_say_on(board, "Cezalı kimse yok.", 21, DIM)
	for x in _rows:
		var until: float = desk()._num(x["until"])
		var left := "süresiz" if until <= 0.0 else GameState.format_span(maxi(0, int(until - GameState.now()))) + " kaldı"
		var may: bool = x["kind"] != "yasak" or desk().chief()
		_row(board, "Penalty", x["name"], x["name"], "%s · %s · %s" % ["Yasaklı" if x["kind"] == "yasak" else "Susturuldu", left, x["reason"]], "Affet" if may else "", func():
			var said: String = await desk().lift(x)
			_done(said, "%s affedildi" % x["name"]))

func _book(body: Control) -> void:
	var lines := _rows.map(func(x): return "%s, %s: %s%s\n%s" % [x["keeper"], x["target"], desk().act_text(x["act"]),
		" (%s)" % x["note"] if x["note"] != "" and x["act"] != "af" else "", GameState.format_ago(maxi(0, int(GameState.now() - float(x["at"]))))])
	_scroll(body, "Book", "Muhtesip defteri", "\n\n".join(lines), "Henüz bir şey yazılmadı. Verilen her hüküm buraya geçer ve silinmez.")

func _men(body: Control) -> void:
	var board := _board(body, "Men", "Görevliler")
	for m in _rows:
		var may: bool = desk().chief() and m["rank"] != desk().CHIEF
		_row(board, "Man", m["name"], m["name"], desk().RANKS.get(m["rank"], ""), "Görevden al" if may else "", func():
			var said: String = await desk().appoint(m["name"], false)
			_done(said, "%s görevden alındı" % m["name"]))
	if not desk().chief():
		return
	var more := _board(body, "Appoint", "Yardımcı ata")
	_say_on(more, "Yardımcı şikâyetlere bakar, uyarır, adını alır ve en çok 7 gün susturur. Yasağı yalnız sen verirsin.", 18, DIM)
	var h: HBoxContainer = p._line(more, 10)
	var edit := LineEdit.new()
	edit.name = "HelperName"
	edit.placeholder_text = "Oyuncunun adı"
	edit.max_length = 24
	edit.custom_minimum_size.y = 54
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(edit)
	var b := _face(h, "Do", Vector2(140, 54), func():
		var who := edit.text
		var said: String = await desk().appoint(who, true)
		_done(said, "%s artık yardımcın" % who.strip_edges()))
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	_key(b, "Ata", Color("2f8f4e"), 44.0)
