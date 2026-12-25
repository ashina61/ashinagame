extends RefCounted
## The city in enemy hands: who holds it, how long, what it costs, and the ways out
## (rise or sail out, pay, write to him, wait). Drawn with the parts of tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Hanging := preload("res://scripts/ui/hanging_sancak.gd")
const TEXTS := {
	"held": {"title": "Şehir işgal altında", "icon": "harp", "men": "asker", "strike": "Ayaklan", "army": "Şehirdeki askerin",
		"rules": [["piyade", "Askerin kapılardan çıkamaz: yağma, işgal ve konuşlandırma durdu."], ["akce", "Verginin beşte biri işgalciye haraç gidiyor."],
			["kisla", "Asker yetiştirmek iki kat pahalı."], ["onay", "Üretim, inşaat ve mal taşıma sürüyor."]]},
	"port": {"title": "Liman ablukada", "icon": "gemi", "men": "gemi", "strike": "Donanmayla yar", "army": "Limandaki savaş gemin",
		"rules": [["gemi", "Limana gemi girip çıkamaz: taşıma ve sefer durdu."], ["iktisat", "Bedesten'de alışveriş kapalı."],
			["kaynaklar", "Limana gelen gemiler geri çevrilir, yükün beşte birini kaptırır."], ["onay", "Şehrin içi güvende: üretim ve inşaat sürüyor."]]},
}

var p: RefCounted   # tall_pages.gd
## The last tap: a costly step asks twice.
var _sure := ""

func _init(pages: RefCounted) -> void:
	p = pages

func fill(body: Control) -> void:
	var d: Control = p.d
	d.title_label.text = "Kuşatma · %s" % GameState.city.get("name", "")
	var any := false
	for side in ["held", "port"]:
		if GameState.siege.holder(side) != "":
			_side(body, side)
			any = true
	if not any:
		_free(body)

## Nobody at the gates: what guards the city, and where to strengthen it.
func _free(body: Control) -> void:
	var d: Control = p.d
	var h: HBoxContainer = p._line(p._card(body, "Free"), 14)
	h.add_child(Hanging.make(GameState.my_banner(), Vector2(104, 146)))
	var c: VBoxContainer = p._column(h, 4)
	c.add_child(p._text("Şehir senin elinde", 26, Paper.GREEN, true))
	c.add_child(p._text("Kapılar açık, liman işliyor. Sancağın surda dalgalanıyor.", 20, Paper.INK))
	p._stats(body, "Guard", [
		[UiTheme.icon("sancak"), "Sur seviyesi", func(): return str(GameState.building_level("surlar"))],
		[UiTheme.icon("harp"), "Asker", func(): return GameState.format_amount(GameState.Battle.count(GameState.siege._home(GameState.current, "land")))],
		[UiTheme.icon("gemi"), "Savaş gemisi", func(): return GameState.format_amount(GameState.Battle.count(GameState.siege._home(GameState.current, "sea")))],
	])
	_exercise(body)
	p._link(body, "Train_held", UiTheme.icon("harp"), "Kışla'da asker yetiştir", "Şehri karadan koru", func(): d.open_army("kisla"))
	p._link(body, "Train_port", UiTheme.icon("gemi"), "Tersane'de gemi yap", "Limanı denizden koru", func(): d.open_army("tersane"))
	_flight(body)
	p._card(body, "Hint").add_child(p._text("Şehrin işgal edilirse askerin çıkamaz ve haraç verirsin; liman ablukaya girerse gemi ve ticaret durur. İkisinde de üretim sürer.", 20, Paper.MUTED))

## The defence tried out on the town's own streets; nobody is lost.
func _exercise(body: Control) -> void:
	var v: VBoxContainer = p._card(body, "Exercise")
	var h: HBoxContainer = p._line(v, 12)
	h.add_child(p._pic(UiTheme.icon("harp"), 60))
	var c: VBoxContainer = p._column(h, 2)
	p._head(c, "Şehrini savun: tatbikat", 24)
	c.add_child(p._text("Düşman surlarının önüne gelmiş gibi, kendi şehrinde. Garnizonunu diz, savaşı yönet; kimse ölmez, bir şey yıkılmaz.", 19, Paper.INK))
	var row: HBoxContainer = p._line(v, 8)
	for one in [["Easy", "Akıncı", 0.7], ["Even", "Denk ordu", 1.2], ["Hard", "Büyük ordu", 2.0]]:
		var b: Button = p._btn("Drill" + one[0], one[1], one[0] == "Even", func(): p.d.drill_wanted.emit(one[2]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)

## Sacked again and again: the people may leave for a far island with all they have.
func _flight(body: Control) -> void:
	var g := GameState.siege
	if g.sacks() == 0:
		return
	var v: VBoxContainer = p._card(body, "Flight")
	var h: HBoxContainer = p._line(v, 12)
	h.add_child(p._pic(UiTheme.icon("gemi"), 60))
	var c: VBoxContainer = p._column(h, 2)
	p._head(c, "Uzak bir adaya göç", 24)
	c.add_child(p._text("Son iki günde %d kez yağmalandın. Üç yağmadan sonra halk şehri toplayıp uzak, sakin bir adada yeniden kurabilir." % g.sacks(), 19, Paper.INK))
	c.add_child(p._text("Binaların, malların ve askerin seninle gelir. Ada değişince lüks mal ocağın da değişir.", 19, Paper.MUTED))
	var why := g.check_flee()
	if why != "":
		v.add_child(p._text(why, 19, Paper.RED))
		return
	v.add_child(p._btn("Flee", "Emin misin? Geri dönüşü yok" if _sure == "flee" else "Göç et", true, func():
		if _sure != "flee":
			_sure = "flee"
			p.d._rebuild()
			return
		_sure = ""
		var said: String = g.flee()
		p.d.notice.emit(said if said != "" else "Yeni yurdun: %s" % GameData.island_data(GameState.city["island"]).get("name", ""), said != "")
		if said == "":
			p.d.close()))

func _side(body: Control, side: String) -> void:
	var d: Control = p.d
	var g := GameState.siege
	var words: Dictionary = TEXTS[side]
	var owner: String = g.holder(side)
	var v: VBoxContainer = p._card(body, "Holder_" + side)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(Hanging.make(GameState.banner_of(owner), Vector2(104, 146)))
	var c: VBoxContainer = p._column(h, 3)
	c.add_child(p._text(words["title"], 26, Paper.RED, true))
	c.add_child(p._text(owner, 23, Paper.INK, true))
	var men: Dictionary = g.force(side)
	c.add_child(p._text("%s %s" % [GameState.format_amount(GameState.Battle.count(men)), words["men"]] if not men.is_empty() else "Gücü bilinmiyor", 20, Paper.MUTED))
	var left: Label = p._text("", 20, Paper.MUTED)
	c.add_child(left)
	p._live(func(): left.text = "%s sonra çekilecek" % GameState.format_duration(g.seconds_left(side)))
	var list: VBoxContainer = p._card(body, "Rules_" + side)
	for r in words["rules"]:
		var row: HBoxContainer = p._line(list, 10)
		row.add_child(p._pic(UiTheme.resource_icon(r[0]) if r[0] == "akce" else UiTheme.icon(r[0]) if r[0] != "kisla" else UiTheme.icon("harp"), 34))
		row.add_child(p._text(r[1], 19, Paper.INK))
	if not men.is_empty():
		var row: HFlowContainer = p._flow(p._card(body, "Force_" + side), 6)
		for id in men:
			var one: HBoxContainer = p._line(row, 4)
			one.add_child(p._pic(d.unit_picture(id), 50))
			var n: Label = UiTheme.label(str(int(men[id])), 21, Paper.INK, UiTheme.bold_font())
			one.add_child(n)
	# The ways out.
	var ways: VBoxContainer = p._card(body, "Ways_" + side)
	var mine: Label = p._text("", 19, Paper.MUTED)
	ways.add_child(mine)
	var strike: Button = p._btn("Strike_" + side, words["strike"], true, func():
		var report: Dictionary = g.strike(side)
		if report.is_empty():
			d.notice.emit(g.check_strike(side), true)
		else:
			d.open_report(report["id"]))
	Paper.paint(strike, Paper.RED)
	var led: Button = null
	if side == "port":
		led = p._btn("Lead_port", "Donanmayı kendin yönet", true, func(): d.sea_strike_wanted.emit())
		Paper.paint(led, Paper.RED)
		ways.add_child(led)
	ways.add_child(strike)
	var pay: Button = p._btn("Pay_" + side, "", true, func():
		if _sure != side:
			_sure = side
			return
		_sure = ""
		if g.pay(side):
			d.notice.emit("Fidye ödendi, düşman çekiliyor", false)
			d._rebuild()
		else:
			d.notice.emit("Hazinede bu kadar akçe yok", true))
	ways.add_child(pay)
	p._live(func():
		var why: String = g.check_strike(side)
		strike.disabled = why != ""
		if led:
			led.disabled = strike.disabled
		mine.text = why if why != "" else "%s: %d" % [words["army"], GameState.Battle.count(g._home(GameState.current, "land" if side == "held" else "sea"))]
		var ask: int = g.ransom(side)
		pay.text = ("Emin misin? %s akçe öde" if _sure == side else "Fidye öde · %s akçe") % GameState.format_amount(ask)
		pay.disabled = g.from_server(side) or GameState.amount("akce") < ask)
	p._link(body, "Train_" + side, UiTheme.icon("harp" if side == "held" else "gemi"), "Kışla'da asker yetiştir" if side == "held" else "Tersane'de gemi yap", "Güç toplayıp düşmanı kov",
		func(): d.open_army("kisla" if side == "held" else "tersane"))

## The Sultan's protection over a young state.
func shield(body: Control) -> void:
	p.d.title_label.text = "Sultan'ın himayesi"
	var on: bool = GameState.shielded()
	var v: VBoxContainer = p._card(body, "Shield")
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._pic(load("res://assets/ui/emblems/kalkan.webp"), 110))
	var c: VBoxContainer = p._column(h, 4)
	c.add_child(p._text("Himaye altındasın" if on else "Himaye sona erdi", 26, Paper.GREEN if on else Paper.RED, true))
	c.add_child(p._text("Sultan'ın sancağı şehrinin üstünde. Hiçbir ordu sana saldıramaz; rahat rahat büyü." if on else "Artık kendi kılıcınla ayaktasın. Surunu ve garnizonunu hazır tut.", 20))
	if not on:
		return
	var level: int = GameState.building_level("divan", 0)
	var row: HBoxContainer = p._line(v, 12)
	var bar: ProgressBar = p._bar(row, 20)
	bar.max_value = GameState.shield_divan()
	bar.value = level
	row.add_child(UiTheme.label("Divan %d / %d" % [level, GameState.shield_divan()], 21, Paper.INK, UiTheme.bold_font()))
	p._section(body, "Ne zaman kalkar?")
	var list: VBoxContainer = p._card(body, "Ends")
	for r in [["divan", "Divanhane %d. seviyeye ulaşınca" % GameState.shield_divan()], ["sancak", "İkinci şehrini kurunca"], ["saldir", "Sen bir şehre ya da korsan reisine saldırınca"]]:
		var one: HBoxContainer = p._line(list, 10)
		one.add_child(p._pic(UiTheme.icon(r[0]), 36))
		one.add_child(p._text(r[1], 20))
	p._add(body, p._text("Eşkıya Yatağı'na baskın himayeyi bozmaz. O güne kadar sur çek ve asker yetiştir.", 20, Paper.MUTED))

func forget() -> void:
	_sure = ""
