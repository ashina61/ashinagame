extends RefCounted
## The page of the towers inside the wall: how many stand and how many may, the two kinds with the
## price of the next one, the one under way, and each that stands with what it keeps.
## Rules: core/kule.gd. The site itself is picked in the town (city_works.gd).

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const DIR := "res://assets/map/akin/"
const WORDS := {
	"karakol": "Okçuları akıncıya durmadan atar.",
	"tabya": "Kalabalığın ortasına gülle atar, yanına sokulana atamaz."}

var p: RefCounted   # tall_pages.gd
var _armed := -1    # the tower to be taken down at the second tap

func _init(pages: RefCounted) -> void:
	p = pages

func fresh() -> void:
	_armed = -1

func t() -> RefCounted:
	return p.gs.towers

static func name_of(kind: String) -> String:
	return preload("res://scripts/core/kule.gd").rules()["kinds"][kind]["name"]

static func picture(kind: String) -> Texture2D:
	return load(DIR + ("savun_tabya.webp" if kind == "tabya" else "savun_karakol_%d.webp" % (1 if GameState.building_level("surlar") < 8 else 2)))

func fill(body: Control) -> void:
	p.d.title_label.text = "Savunma kuleleri"
	var top: VBoxContainer = p._card(body, "Room", true)
	p._head(top, "%d / %d kule" % [t().count(), t().room()], 28)
	var bar: ProgressBar = p._bar(top, 14)
	bar.value = t().count() / float(maxi(1, t().room()))
	top.add_child(p._text("Surları aşan düşmana sur içinden ateş ederler. Yakınındaki binalar yarı zarar görür. Her yeni kule öncekinden çok daha pahalıdır.", 20, Paper.INK))
	if t().next_room() > 0:
		top.add_child(p._text("Surlar %d. seviyede bir kule yeri daha açılır" % t().next_room(), 19, Paper.GREEN, true))
	if not t().job().is_empty():
		_rising(body)
	p._section(body, "Yeni kule")
	for kind in ["karakol", "tabya"]:
		_offer(body, kind)
	if not t().list().is_empty():
		p._section(body, "Ayakta duranlar")
		for i in t().list():
			_standing(body, int(i))

func _rising(body: Control) -> void:
	var j: Dictionary = t().job()
	var v: VBoxContainer = p._card(body, "Rising", true)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(picture(j["kind"]), Vector2(96, 96), 4))
	var c: VBoxContainer = p._column(h, 6)
	p._head(c, "%s yükseliyor" % name_of(j["kind"]), 24)
	var bar: ProgressBar = p._bar(c, 16)
	var left: Label = p._text("", 20, Paper.INK, true)
	c.add_child(left)
	p._live(func():
		bar.value = t().share()
		left.text = "%s kaldı" % GameState.format_span(t().seconds_left()))

func _offer(body: Control, kind: String) -> void:
	var rule: Dictionary = GameData.akin["houses"][kind]
	var v: VBoxContainer = p._card(body, "Offer_" + kind)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(picture(kind), Vector2(136, 136), 4))
	var c: VBoxContainer = p._column(h, 5)
	p._head(c, name_of(kind), 26)
	c.add_child(p._text(WORDS[kind], 19, Paper.INK))
	var tags: HFlowContainer = p._flow(c, 6)
	p._chip(tags, "Can %d" % int(rule["hp"]))
	p._chip(tags, "Vuruş %s" % String.num(float(rule["shot"]), 1).trim_suffix(".0"))
	p._chip(tags, "Menzil %d" % int(rule["range"]))
	var why: String = t().check(kind)
	# A tower that cannot be had yet says why; the price stands wherever it matters.
	if t().room() > 0 and t().count() < t().room() and GameState.building_level("surlar") >= int(t().rules()["kinds"][kind]["wall"]):
		var cost: HFlowContainer = p._flow(v, 14)
		p._price(cost, "tower_" + kind, t().cost(kind), t().seconds(kind))
	if why != "":
		v.add_child(p._text(why, 20, Paper.RED, true))
	else:
		v.add_child(p._btn("Build", "Yerini seç", true, func(): p.d.tower_wanted.emit(kind, -1)))

func _standing(body: Control, i: int) -> void:
	var kind: String = t().list()[str(i)]
	var v: VBoxContainer = p._card(body, "Tower_%d" % i, false, 8)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(picture(kind), Vector2(88, 88), 4))
	var c: VBoxContainer = p._column(h, 3)
	p._head(c, name_of(kind), 23)
	var kept: Array = t().keeps(kind, i).map(func(plot): return GameData.building_name(GameState.building_of(plot)))
	c.add_child(p._text("Korudukları: " + ", ".join(kept) if not kept.is_empty() else "Yakınında bina yok", 19, Paper.INK if not kept.is_empty() else Paper.MUTED))
	var row: HBoxContainer = p._line(v, 10)
	row.add_child(p._btn("Show", "Göster", false, func(): p.d.tower_shown.emit(i), 54))
	row.add_child(p._btn("Move", "Taşı · %s akçe" % GameState.format_amount(t().move_price()["akce"]), false, func(): p.d.tower_wanted.emit(kind, i), 54))
	row.add_child(p._btn("Raze", "Emin misin?" if _armed == i else "Yık", false, func():
		if _armed != i:
			_armed = i
			p.d._rebuild()
			return
		_armed = -1
		var no: String = t().raze(i)
		p.d.notice.emit(no if no != "" else "Kule yıkıldı", no != "")
		p.d._rebuild(), 54))
