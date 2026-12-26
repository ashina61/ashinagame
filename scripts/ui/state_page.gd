extends RefCounted
## Pages for the empire's affairs inside the city dialog: the menu of every page,
## Devlet (order, mastery, ranking, notes, rest), the build plan, standing routes,
## Karaborsa, hayır işleri and the battle rehearsal. Rules: scripts/core/realm.gd.
## Rows are laid out for an upright phone and stretch on a wide one.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Battle := preload("res://scripts/core/battle.gd")
const C_TEXT := Color("f7e6c9")
const C_MUTED := Color("cfb995")
const C_GOLD := Color("f0c060")
const C_GOOD := Color("8fe0b8")
const C_BAD := Color("f0a08a")
const TITLES := {"menu": "Menü", "state": "Devlet", "plan": "İnşaat sırası", "routes": "Düzenli seferler",
	"blackmarket": "Karaborsa", "charity": "Vakıf Dairesi · Hayır", "drill": "Savaş provası",
	"guilds": "Esnaf loncaları", "swap": "Sarraf", "titles": "Unvanlar"}
const EFFECTS := {"site_pct": "Ocak üretimi", "tax_pct": "Vergi", "science_pct": "İlim", "build_time_pct": "İnşaat süresi",
	"build_cost_pct": "İnşaat bedeli", "upkeep_pct": "Ordu bakımı", "train_time_pct": "Talim süresi", "attack_pct": "Kara saldırısı",
	"naval_attack_pct": "Deniz saldırısı", "travel_pct": "Yol süresi", "ship_capacity_pct": "Şayka yükü", "happiness": "Memnuniyet",
	"growth_pct": "Nüfus artışı", "corruption_pct": "Yolsuzluk", "loot_pct": "Ganimet", "safe_pct": "Depo koruması"}
## Effects where less is better.
const LOWER := ["build_time_pct", "build_cost_pct", "upkeep_pct", "train_time_pct", "travel_pct", "corruption_pct"]

var d: Control
var tab := "nizam"
var _armed := ""
var _route := {"to": -1, "res": "kereste", "amount": 500, "hours": 24}
var _troops: Dictionary = {}
var _foe_level := 5
var _sale: Dictionary = {}

func _init(dialog: Control) -> void:
	d = dialog

func gs() -> Node:
	return d.get_node("/root/GameState")

func realm() -> RefCounted:
	return gs().realm

func has(mode: String) -> bool:
	return TITLES.has(mode)

func open(mode: String, tab_id := "") -> void:
	_armed = ""
	if tab_id != "":
		tab = tab_id
	if mode == "drill" and _troops.is_empty():
		_troops = _garrison()
	d._open(mode)

func fill(body: VBoxContainer, mode: String) -> void:
	d.title_label.text = TITLES[mode]
	match mode:
		"menu": _menu(body)
		"state": _state(body)
		"plan": _plan(body)
		"routes": _routes(body)
		"blackmarket": _blackmarket(body)
		"charity": _charity(body)
		"drill": _drill(body)
		"guilds": _guilds(body)
		"swap": _swap(body)
		"titles": _titles(body)

# --- Parts -------------------------------------------------------------------------

func _done(why: String, good: String) -> void:
	d.notice.emit(good if why == "" else why, why != "")
	d._rebuild()

func _pic(tex: Texture2D, side: int) -> TextureRect:
	return d._thumb(tex, side)

func _note(text: String, color := C_MUTED) -> Label:
	var l := UiTheme.label(text, 20, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _head(text: String) -> Label:
	return UiTheme.label(text, 26, C_GOLD, UiTheme.title_font())

## Picture, title, words and whatever `more` holds; the button sits on the right.
func _row(body: Control, node_name: String, tex: Texture2D, title: String, text: String, button: Button = null, more: Control = null, lit := false) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = node_name
	card.add_theme_stylebox_override("panel", UiTheme.box(Color("1b4550") if lit else Color("14263c"), C_GOLD if lit else Color("4b5f78"), 2, 14))
	body.add_child(card)
	var m := MarginContainer.new()
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 6)
	card.add_child(m)
	var h := HBoxContainer.new()
	h.set_meta("fitted", true)
	h.add_theme_constant_override("separation", 12)
	m.add_child(h)
	if tex:
		h.add_child(_pic(tex, 72))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	var t := UiTheme.label(title, 24, C_GOLD, UiTheme.title_font())
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if text != "":
		v.add_child(_note(text, C_TEXT))
	if more:
		v.add_child(more)
	if button:
		button.custom_minimum_size = Vector2(156, 62)
		button.add_theme_font_size_override("font_size", 21)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(button)
	return card

func _press(node_name: String, text: String, primary: bool, does: Callable) -> Button:
	var b: Button = d._button(text, primary)
	b.name = node_name
	b.pressed.connect(does)
	return b

## A button that asks once more before it does something that hurts.
func _sure(node_name: String, text: String, does: Callable) -> Button:
	return _press(node_name, "Emin misin?" if _armed == node_name else text, _armed == node_name, func():
		if _armed == node_name:
			_armed = ""
			does.call()
		else:
			_armed = node_name
			d._rebuild())

func _effects(effects: Dictionary) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 12)
	for key in effects:
		var v := float(effects[key])
		var good: bool = (v < 0.0) == (key in LOWER)
		var l := UiTheme.label("%s %s%s" % [EFFECTS.get(key, key), "+" if v > 0 else "−", ("%%%d" % absi(int(v))) if key != "happiness" else str(absi(int(v)))], 20, C_GOOD if good else C_BAD, UiTheme.bold_font())
		flow.add_child(l)
	return flow

func _stepper(node_name: String, text: String, steps: Array, change: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.name = node_name
	h.set_meta("fitted", true)
	h.add_theme_constant_override("separation", 6)
	var half := steps.size() / 2
	for i in range(steps.size()):
		if i == half:
			var l := UiTheme.label(text, 24, C_GOLD, UiTheme.bold_font())
			l.name = "Value"
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(l)
		var step := int(steps[i])
		var b := _press("Step%d" % i, "%+d" % step, false, func(): change.call(step))
		b.custom_minimum_size = Vector2(74, 58)
		b.add_theme_font_size_override("font_size", 21)
		h.add_child(b)
	return h

func _city_name(id: String) -> String:
	var i: int = gs().city_index(id)
	return gs().cities[i]["name"] if i >= 0 else "?"

# --- Menü ----------------------------------------------------------------------------

## The Divanhane level that opens each entry of the menu; those not named are open
## from the first day. A new ruler is not met by twenty doors at once.
const OPENS := {"Sıralama": 2, "Savaş provası": 2, "İnşaat sırası": 2, "Berat": 2, "Notlarım": 3, "Sohbet": 2, "Şehirlerim": 3, "Unvanlar": 3,
	"Fetih seferi": 4, "Nizam": 4, "Anlaşmalar": 4, "Deniz devriyesi": 5, "Paşalar": 5, "Abide": 5, "Loncalar": 5, "Sarraf": 6, "Düzenli sefer": 6, "İnziva": 7, "Ulu eserler": 8}

## What the menu gains when the Divanhane reaches this level.
static func opened_at(level: int) -> Array:
	return OPENS.keys().filter(func(k): return OPENS[k] == level and not (k == "Ulu eserler" and GameState.works.shelved))

## Pages that belong together, with a row of picture tabs over them: what goes out, the bazaar
## and the state. [page, tab, picture, name in OPENS].
const DOORS := {
	"sefer": [["missions", "Yolda", "seferler", ""], ["conquest", "Fetih", "sancak", "Fetih seferi"], ["patrol", "Devriye", "denizcilik", "Deniz devriyesi"], ["pashas", "Paşalar", "harp", "Paşalar"],
		["routes", "Düzenli", "gemi", "Düzenli sefer"], ["drill", "Talim", "kupa", "Savaş provası"]],
	"carsi": [["market", "Bedesten", "iktisat", ""], ["guilds", "Loncalar", "artis", "Loncalar"], ["swap", "Sarraf", "kaynaklar", "Sarraf"]],
	"devlet": [["divan", "Halk", "piyade", ""], ["plan", "İnşaat", "insa", "İnşaat sırası"], ["state", "Nizam", "divan", "Nizam"],
		["treaties", "Anlaşma", "anlasma", "Anlaşmalar"], ["works", "Ulu eser", "eser", "Ulu eserler"]],
}

## The Divanhane of the capital; who has colonies has seen the first doors long ago.
func _divan() -> int:
	return maxi(gs().building_level("divan", 0), 5 if gs().cities.size() > 1 else 0)

## here = the page that is open; its own tab is shown even if a building led to it before its time.
func _rooms(door: String, here := "") -> Array:
	return DOORS[door].filter(func(x): return (x[0] != "works" or not gs().works.shelved) and (x[0] == here or (_divan() >= int(OPENS.get(x[3], 0)) and (x[0] != "market" or gs().building_level("bedesten") > 0))))

func enter(page: String) -> void:
	match page:
		"missions": d.open_missions()
		"conquest": d.open_conquest()
		"patrol": d.open_patrol()
		"pashas": d.open_pashas()
		"market": d.open_market()
		"divan": d.open_divan()
		"treaties": d.open_treaties()
		"works": d.open_works()
		"state": open("state", "nizam")
		_: open(page)

## The tabs of the door this page stands behind.
func doors(body: Control, mode: String) -> void:
	if (mode == "state" and not tab in ["nizam", "kemal"]) or (mode == "conquest" and d._upright.conquest._stop >= 0) or (mode == "patrol" and d._upright.patrol._foe >= 0) or (mode == "pashas" and d._upright.pasha._who != ""):
		return
	for door in DOORS:
		if DOORS[door].any(func(x): return x[0] == mode):
			var rooms := _rooms(door, mode)
			if rooms.size() > 1:
				d._alliance.art.tabs(body, rooms.map(func(x): return [x[0], x[1], UiTheme.icon(x[2]), _count(x[0])]), mode, enter)
				body.get_child(-1).name = "Doors"
			return

## A number that calls for the eye, or "".
func _count(page: String) -> String:
	var n := 0
	match page:
		"missions": n = gs().missions.filter(func(m): return m["kind"] == "attack_in").size()
		"patrol": n = gs().patrol.foes().size() if gs().patrol.open() and gs().patrol.wait_left() == 0 else 0
		"pashas": n = gs().pashas.calls()
		"plan": n = realm().plan().size()
	return str(n) if n > 0 else ""

func _menu(body: VBoxContainer) -> void:
	var g := gs()
	var divan := _divan()
	# What has its own button on the town screen (reports, daily gift, the people's page)
	# is not repeated here, and what belongs together stands behind one door.
	for x in [["sefer", "Seferler", "seferler"], ["carsi", "Çarşı", "iktisat"], ["devlet", "Devlet", "divan"]]:
		var rooms := _rooms(x[0])
		if not rooms.is_empty():
			d._upright._link(body, "Door_" + x[0], UiTheme.icon(x[2]), x[1], ", ".join(rooms.map(func(r): return r[1])), enter.bind(rooms[0][0]))
	var groups := [
		["Şehirlerin ve şanın", [
			["Şehirlerim", "sehir", d.open_cities], ["Genel bakış", "kaynaklar", func(): d.open_empire()], ["Abide", "destek", d.open_abide],
			["Sıralama", "kupa", func(): open("state", "sira")], ["Unvanlar", "sancak", func(): open("titles")], ["Berat", "odul", func(): d.open_vip()],
		]],
		["Yardım ve ayarlar", [
			["Sohbet", "mektup", func(): d.talk_wanted.emit("")], ["Ansiklopedi", "bilgi", func(): d.open_help()], ["Notlarım", "kalem", func(): open("state", "not")],
			["İnziva", "sure", func(): open("state", "inziva")], ["Ayarlar", "ayarlar", func(): d.open_settings("options")],
		]],
	]
	var coming := {}
	for what in OPENS:
		if OPENS[what] > divan:
			coming.get_or_add(int(OPENS[what]), []).append(what)
	for group in groups:
		var items: Array = group[1].filter(func(item): return divan >= int(OPENS.get(item[0], 0)))
		if items.is_empty():
			continue
		body.add_child(_head(group[0]))
		# Rows of three; what is left over shares its row, so no hole stays in the page.
		var across := 3 if d._tall() else 6
		if items.size() == 4:
			across = 2 if d._tall() else 4
		var grid: HBoxContainer
		for k in items.size():
			var item: Array = items[k]
			if k % across == 0:
				grid = HBoxContainer.new()
				grid.set_meta("fitted", true)
				grid.add_theme_constant_override("separation", 10)
				body.add_child(grid)
			var b := Button.new()
			b.name = "Menu_" + String(item[0]).replace(" ", "_")
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(0, 114)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_stylebox_override("normal", UiTheme.box(Color("17405a"), Color("d8ab55"), 2, 18))
			b.add_theme_stylebox_override("hover", UiTheme.box(Color("1d4d6b"), Color("d8ab55"), 2, 18))
			b.add_theme_stylebox_override("pressed", UiTheme.box(Color("0f2c40"), Color("ffe0a0"), 3, 18))
			var v := VBoxContainer.new()
			v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			v.alignment = BoxContainer.ALIGNMENT_CENTER
			v.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(v)
			var p := _pic(UiTheme.icon(item[1]), 64)
			p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(p)
			var l := UiTheme.label(item[0], 21, C_TEXT, UiTheme.bold_font())
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
			b.set_meta("fitted", true)
			b.pressed.connect(item[2])
			grid.add_child(b)
	if not coming.is_empty():
		var next: int = coming.keys().min()
		var note := _note("Divanhane %d. seviyede açılır: %s." % [next, ", ".join(coming[next])])
		note.name = "NextDoors"
		body.add_child(note)
	if g.incoming_attacks().size() > 0:
		body.add_child(_note("Şehrine saldırı geliyor!", C_BAD))

# --- Devlet ----------------------------------------------------------------------------

func _state(body: VBoxContainer) -> void:
	if tab in ["nizam", "kemal"]:
		body.add_child(d._tab_row([["nizam", "Nizam"], ["kemal", "Kemal"]], tab, func(id: String):
			tab = id
			_armed = ""
			d._rebuild()))
	else:
		d.title_label.text = {"sira": "Sıralama", "not": "Notlarım", "inziva": "İnziva"}[tab]
	match tab:
		"nizam": _orders(body)
		"kemal": _mastery(body)
		"sira": _ranking(body)
		"not": _notes(body)
		"inziva": _rest(body)

func _orders(body: VBoxContainer) -> void:
	var r := realm()
	var left: int = r.order_left()
	if left > 0:
		body.add_child(_note("%s yerleşiyor · %s kaldı. O zamana kadar üretim ve vergi %%20 düşük." % [r.order_def(r.data["order"])["name"], gs().format_span(left)], C_BAD))
	else:
		body.add_child(_note("Devletini nasıl yöneteceğini seç. Değiştirmek %s akçe tutar; geçiş %s sürer ve o sırada üretim düşer." % [gs().format_amount(r.order_cost()), gs().format_span(r.order_seconds())]))
	for o in r.rules["orders"]["list"]:
		var id: String = o["id"]
		var mine: bool = r.data["order"] == id
		var b: Button = null
		if mine:
			b = _press("Order_" + id, "Yürürlükte", false, func(): pass)
			b.disabled = true
		elif not r.order_open(id):
			b = _press("Order_" + id, "Kilitli", false, func(): pass)
			b.disabled = true
		else:
			b = _sure("Order_" + id, "İlan et", func(): _done(r.set_order(id), "%s ilan edildi" % o["name"]))
		var text: String = o["text"]
		if not r.order_open(id):
			text += " %s ilmiyle açılır." % GameData.research_def(o["research"]).get("name", "")
		_row(body, "Card_" + id, UiTheme.icon(o["icon"]), o["name"], text, b, _effects(o["effects"]), mine)

func _mastery(body: VBoxContainer) -> void:
	var r := realm()
	body.add_child(_note("Bir daldaki bütün ilimleri bitirince o dalda kemale ermeye devam edersin; sonu yoktur. İlmin: %s" % gs().format_amount(int(gs().ilim))))
	for branch in r.rules["mastery"]["branches"]:
		mastery_row(body, branch)

## Kemal of one branch: also shown in the Medrese once the branch is done.
func mastery_row(body: VBoxContainer, branch: String) -> void:
	var r := realm()
	var def: Dictionary = r.rules["mastery"]["branches"][branch]
	var list := GameData.research_in_branch(branch)
	var done := list.filter(func(x): return gs().has_research(x["id"])).size()
	var level: int = r.mastery_level(branch)
	var b := _press("Master_" + branch, gs().format_amount(r.mastery_cost(branch)) + " ilim", true, func(): _done(r.master(branch), "%s yükseldi" % def["name"]))
	b.disabled = r.check_mastery(branch) != ""
	var text := "Seviye %d · her seviyede:" % level if r.branch_done(branch) else "Önce dalı bitir: %d / %d ilim. Her seviyede:" % [done, list.size()]
	_row(body, "Card_" + branch, UiTheme.icon(branch), def["name"], text, b, _effects(def["effects"]), level > 0)

func _ranking(body: VBoxContainer) -> void:
	var list: Array = realm().ranking()
	var me := 0
	for i in range(list.size()):
		if list[i]["me"]:
			me = i
	body.add_child(_note("Bütün adaların valileri arasında %d. sıradasın (%d vali). Sunucu açılınca gerçek oyuncular da burada olacak." % [me + 1, list.size()]))
	var shown: Array = list.slice(0, 10)
	if me >= 10:
		shown.append_array(list.slice(maxi(10, me - 3), me + 4))
	var last := 0
	for x in shown:
		if int(x["rank"]) > last + 1:
			body.add_child(_note("⋯"))
		last = int(x["rank"])
		var card := PanelContainer.new()
		card.name = "Rank_%d" % x["rank"]
		card.add_theme_stylebox_override("panel", UiTheme.box(Color("1b4550") if x["me"] else Color("14263c"), C_GOLD if x["me"] else Color("33485f"), 2 if x["me"] else 1, 12))
		body.add_child(card)
		var h := HBoxContainer.new()
		h.set_meta("fitted", true)
		h.add_theme_constant_override("separation", 12)
		card.add_child(h)
		var n := UiTheme.label("%d." % x["rank"], 25, C_GOLD if x["rank"] <= 3 else C_MUTED, UiTheme.title_font())
		n.custom_minimum_size.x = 58
		h.add_child(n)
		var who := UiTheme.label(x["name"], 23, C_TEXT, UiTheme.bold_font())
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.clip_text = true
		h.add_child(who)
		h.add_child(UiTheme.label("%d şehir" % x["towns"], 19, C_MUTED))
		h.add_child(UiTheme.label(gs().format_amount(x["points"]), 23, C_GOLD, UiTheme.bold_font()))

func _notes(body: VBoxContainer) -> void:
	body.add_child(_note("Kendine not bırak: hedef şehirler, planlar, anlaşmalar. Yalnız sen görürsün, kendiliğinden kaydedilir."))
	var edit := TextEdit.new()
	edit.name = "Notes"
	edit.text = realm().data["notes"]
	edit.placeholder_text = "Örnek: Çamlıca'ya cuma günü sefer."
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.custom_minimum_size = Vector2(0, 360)
	edit.add_theme_font_size_override("font_size", 24)
	edit.text_changed.connect(func():
		realm().data["notes"] = edit.text.left(2000)
		gs()._dirty = true)
	body.add_child(edit)

func _rest(body: VBoxContainer) -> void:
	var hours := int(realm().rules["rest"]["min_hours"])
	_row(body, "RestCard", UiTheme.icon("sure"), "İnzivaya çekil", "Bir süre oynayamayacaksan şehirlerini koruma altına al: kimse saldıramaz, halk ve depolar olduğu gibi bekler. Üretim de durur. Süren inşaat ve talim devam eder.")
	body.add_child(_note("En az %d saat sürer, sonra istediğin an dönersin. Başlamak için denizde gemin ve korsan işin kalmamalı." % hours))
	var why: String = realm().check_rest()
	if why != "":
		body.add_child(_note(why, C_BAD))
	var b := _sure("StartRest", "İnzivaya çekil", func():
		var err: String = realm().start_rest()
		d.notice.emit(err if err != "" else "İnzivadasın. Şehirlerin emniyette.", err != "")
		if err == "":
			d.close())
	b.disabled = why != ""
	b.custom_minimum_size.y = 68
	body.add_child(b)

# --- İnşaat sırası -------------------------------------------------------------------------

func _plan(body: VBoxContainer) -> void:
	var r := realm()
	for job in gs().queue:
		var plot: String = job["plot"]
		var id: String = job["building"]
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		bar.max_value = 1.0
		bar.value = gs().job_progress(job)
		var b := _press("Show_" + plot, "Göster", false, func():
			d.close()
			d.plot_wanted.emit(plot))
		_row(body, "Job_" + plot, GameData.building_texture(id, int(job["target_level"])), "%s · Sv. %d" % [GameData.building_name(id), job["target_level"]],
			"Ustalar çalışıyor · %s" % gs().format_duration(gs().seconds_left(job)), b, bar, true)
	var list: Array = r.plan()
	for i in range(list.size()):
		var p: Dictionary = list[i]
		var ahead := list.slice(0, i).filter(func(x): return x["plot"] == p["plot"]).size()
		var level: int = gs().level_of(p["plot"]) + ahead + 1 + (0 if gs().job_for(p["plot"]).is_empty() else 1)
		var at := i
		var b := _press("Drop_%d" % i, "Çıkar", false, func():
			r.remove_plan(at)
			d._rebuild())
		var cost := UiTheme.cost_row(gs().discounted(GameData.build_cost(p["building"], level)), 20)
		_row(body, "Plan_%d" % i, GameData.building_texture(p["building"], level), "%d. %s · Sv. %d" % [i + 1, GameData.building_name(p["building"]), level],
			"Sırada. Bedeli başlarken ödenir:", b, cost)
	if list.is_empty() and gs().queue.is_empty():
		d._empty_state("res://assets/ui/iznik_08/rota.webp", "Ustalar boşta", "Bir binaya dokunup yükselt. Usta meşgulken seçtiğin işler burada sıraya girer ve sen yokken bile başlar.", [["Şehre dön", func(): d.close()]])
		return
	body.add_child(_note("Sıra: %d / %d. Usta boşalınca ve kaynak yetince sıradaki iş kendiliğinden başlar, oyun kapalıyken de." % [list.size(), r.plan_max()]))
	if not gs().berat_active():
		body.add_child(_press("PlanBerat", "Hünkâr Beratı: 5 sıra ve ikinci usta", true, func(): d.open_vip("berat")))

# --- Düzenli seferler ------------------------------------------------------------------------

func _routes(body: VBoxContainer) -> void:
	var r := realm()
	var g := gs()
	for x in r.data["routes"]:
		var id := int(x["id"])
		var text := "%s → %s · %d saatte bir. Sonraki: %s" % [_city_name(x["from"]), _city_name(x["to"]), x["hours"], g.format_span(maxi(0, ceili(float(x["next"]) - g.now())))]
		if x["note"] != "":
			text += ". Son sefer çıkamadı: %s." % String(x["note"]).to_lower()
		_row(body, "Route_%d" % id, UiTheme.resource_icon(x["res"]), "%s %s" % [g.format_amount(x["amount"]), GameData.resource_name(x["res"])], text,
			_sure("StopRoute_%d" % id, "Bitir", func():
				r.remove_route(id)
				_done("", "Düzenli sefer bitti")))
	if g.cities.size() < 2:
		d._empty_state("res://assets/ui/iznik_08/rota.webp", "İkinci şehir gerekir", "Düzenli sefer, seçtiğin malı şehirlerin arasında sen oyunda yokken de taşır. Önce adada boş bir yere sancak kur.", [["Adaya git", func(): d.view_wanted.emit("island"); d.close()]])
		return
	body.add_child(_note("Düzenli sefer: %d / %d. İskele büyüdükçe artar. Boşta şayka: %d" % [r.data["routes"].size(), r.max_routes(), g.ships_free()]))
	if r.max_routes() == 0:
		body.add_child(_note("Önce bir şehrine İskele kur.", C_BAD))
		return
	if r.data["routes"].size() >= r.max_routes():
		return
	body.add_child(_head("%s şehrinden yeni sefer" % g.city["name"]))
	if _route["to"] == g.current or _route["to"] < 0 or _route["to"] >= g.cities.size():
		_route["to"] = 1 if g.current == 0 else 0
	_choices(body, "RouteTo", range(g.cities.size()).filter(func(i): return i != g.current).map(func(i): return [i, g.cities[i]["name"]]), "to")
	_choices(body, "RouteRes", GameData.econ("resources", []).map(func(x): return [x, GameData.resource_name(x)]), "res")
	body.add_child(_stepper("RouteAmount", g.format_amount(_route["amount"]), [-500, -100, 100, 500], func(step: int):
		_route["amount"] = clampi(int(_route["amount"]) + step, 100, 20000)
		d._rebuild()))
	_choices(body, "RouteHours", r.rules["routes"]["hours"].map(func(h): return [int(h), "%d saatte bir" % int(h)]), "hours")
	var ok := _press("AddRoute", "Seferi başlat", true, func():
		_done(r.add_route(_route["to"], _route["res"], _route["amount"], _route["hours"]), "Düzenli sefer başladı"))
	ok.custom_minimum_size.y = 68
	body.add_child(ok)

func _choices(body: VBoxContainer, node_name: String, pairs: Array, key: String) -> void:
	var grid := GridContainer.new()
	grid.name = node_name
	grid.set_meta("fitted", true)
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	body.add_child(grid)
	for pair in pairs:
		var value: Variant = pair[0]
		var b := _press("Pick_%s" % str(value), pair[1], _route[key] == value, func():
			_route[key] = value
			d._rebuild())
		b.custom_minimum_size = Vector2(0, 56)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)

# --- Karaborsa ---------------------------------------------------------------------------------

func _blackmarket(body: VBoxContainer) -> void:
	var r := realm()
	var lots: Array = r.lots()
	body.add_child(_head("Bugünün paralı askerleri"))
	for i in range(lots.size()):
		var lot: Dictionary = lots[i]
		var at := i
		var b := _press("Lot_%d" % i, "Tutuldu" if lot["taken"] else gs().format_amount(lot["price"]) + " akçe", true, func():
			_done(r.buy_lot(at), "%d %s garnizona katıldı" % [lot["count"], GameData.unit_name(lot["unit"])]))
		b.disabled = lot["taken"] or gs().amount("akce") < int(lot["price"])
		_row(body, "LotCard_%d" % i, d.unit_picture(lot["unit"]), "%d %s" % [lot["count"], GameData.unit_name(lot["unit"])], "Talim beklemez, hemen katılır.", b)
	body.add_child(_note("Teklifler her gece değişir. Karaborsa büyüdükçe daha kalabalık ve daha güçlü birlikler gelir."))
	body.add_child(_head("Asker sat ya da terhis et"))
	discharge(body, true)

## Lines for the units at home: sell (Karaborsa) or send home (Kışla).
func discharge(body: VBoxContainer, selling: bool, only := "") -> void:
	var home: Dictionary = gs().units_home()
	var any := false
	for unit_id in home:
		if only != "" and unit_id != only:
			continue
		any = true
		var id: String = unit_id
		var have := int(home[id])
		var n := clampi(int(_sale.get(id, mini(10, have))), 1, have)
		var box := VBoxContainer.new()
		box.add_child(_stepper("Count_" + id, "%d / %d" % [n, have], [-10, -1, 1, 10], func(step: int):
			_sale[id] = clampi(n + step, 1, have)
			d._rebuild()))
		var h := HBoxContainer.new()
		h.set_meta("fitted", true)
		h.add_theme_constant_override("separation", 8)
		box.add_child(h)
		if selling:
			h.add_child(_press("Sell_" + id, "Sat · %s akçe" % gs().format_amount(realm().sale_price(id, n)), true, func(): _done(realm().sell_units(id, n), "%d %s satıldı" % [n, GameData.unit_name(id)])))
		h.add_child(_sure("Dismiss_" + id, "Terhis et · halka döner", func(): _done(realm().dismiss_units(id, n), "%d %s halka karıştı" % [n, GameData.unit_name(id)])))
		for b in h.get_children():
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.clip_text = true
			b.custom_minimum_size = Vector2(0, 56)
			b.add_theme_font_size_override("font_size", 20)
		_row(body, "Home_" + id, d.unit_picture(id), GameData.unit_name(id), "", null, box)
	if not any and only == "":
		body.add_child(_note("Garnizonda asker yok."))

# --- Hayır ----------------------------------------------------------------------------------------

func _charity(body: VBoxContainer) -> void:
	var r := realm()
	body.add_child(_note("Bir hayır işi %d saat sürer ve bütün şehirlerine işler. Aynı anda en çok %d hayır yürür; Vakıf Dairesi %d. seviyede ikincisini açar." % [r.charity_hours(), r.charity_slots(), int(r.rules["charity"]["second_at_level"])]))
	for c in r.rules["charity"]["list"]:
		var id: String = c["id"]
		var left: int = r.charity_left(id)
		var b := _press("Give_" + id, "Sürüyor" if left > 0 else "Hayır yap", true, func(): _done(r.start_charity(id), "%s açıldı, halk duacı" % c["name"]))
		b.disabled = left > 0
		var v := VBoxContainer.new()
		v.add_child(_effects(c["effects"]))
		if left == 0:
			v.add_child(UiTheme.cost_row(r.charity_cost(id), 20))
		_row(body, "Charity_" + id, UiTheme.icon({"imaret": "destek", "sebil": "memnuniyet", "burs": "ilim", "ocak": "kaynaklar", "gazi": "harp", "imar": "insa"}[id]),
			c["name"], c["text"] + (" %s kaldı." % gs().format_span(left) if left > 0 else ""), b, v, left > 0)

# --- Esnaf loncaları -----------------------------------------------------------------------------

func _guilds(body: VBoxContainer) -> void:
	var r := realm()
	var least := int(r.rules["guilds"]["gift"])
	var earn: Dictionary = r.rules["guilds"]["earn"]
	_how(body, [["gorev", "Görev bitir,\nhimmet kazan"], ["el", "Himmeti\nloncaya ver"], ["artis", "Bütün şehirlerin\ngüçlensin"]])
	_row(body, "Favour", UiTheme.icon("el"), "%s himmet" % gs().format_amount(r.favour()),
		"Günün sandığı %d, başarılar %d, şenlik basamakları %d himmet kazandırır." % [int(earn["chest"]), int(earn["achievement"]), int(earn["festival"])],
		_press("GoTasks", "Görevler", true, d.open_tasks), null, true)
	body.add_child(_note("Lonca, zanaatkârların birliğidir. Bağ on basamaktır; %d gün himmet vermezsen bir basamak soğur." % int(r.rules["guilds"]["calm_days"])))
	for g in r.rules["guilds"]["list"]:
		var id: String = g["id"]
		var open_: bool = r.guild_open(id)
		var level: int = r.guild_level(id)
		var missing: int = r.guild_missing(id)
		var gift: int = clampi(missing, least, maxi(least, r.favour())) if missing > 0 else least
		var b := _press("Guild_" + id, "%d ver" % gift if open_ else "Divan %d" % int(g["divan"]), true, func(): _done(r.give_guild(id, gift), "%s sana minnettar" % g["name"]))
		b.disabled = r.check_guild(id) != ""
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		var now := {}
		for key in g["effects"]:
			now[key] = float(g["effects"][key]) * maxi(level, 1)
		v.add_child(_effects(now))
		if level == 0:
			v.add_child(_note("Her basamakta bu kadar artar, 10 basamağa kadar."))
		if open_:
			v.add_child(_pips(level, r.rules["guilds"]["levels"].size()))
			var words := "En üst bağ" if missing == 0 else "Sonraki basamağa %d himmet" % missing
			if level > 0:
				words += " · %s sonra soğur" % gs().format_span(r.guild_calm(id))
			v.add_child(_note(words))
		_row(body, "GuildRow_" + id, UiTheme.icon(g["icon"]), g["name"], g["text"] if level == 0 else "", b, v, level > 0)

## Three pictures with an arrow between them: how a thing works, at a glance.
func _how(body: VBoxContainer, steps: Array) -> void:
	var v: VBoxContainer = d._upright._card(body, "How", true, 4)
	var h: HBoxContainer = d._upright._line(v, 4)
	for i in steps.size():
		if i > 0:
			h.add_child(UiTheme.label("›", 40, Color("8a5f24"), UiTheme.bold_font()))
		var c: VBoxContainer = d._upright._column(h, 2)
		var pic: TextureRect = d._upright._pic(UiTheme.icon(steps[i][0]), 58)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(pic)
		var l := UiTheme.label(steps[i][1], 18, preload("res://scripts/ui/tall_skin.gd").HEAD, UiTheme.bold_font())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)

## Ten small lamps; the lit ones are the levels reached.
func _pips(have: int, of: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.set_meta("fitted", true)
	h.set_meta("skinned", true)
	h.add_theme_constant_override("separation", 4)
	for i in of:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(0, 10)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.set_meta("skinned", true)
		p.add_theme_stylebox_override("panel", UiTheme.box(Color("d9a441") if i < have else Color("d8c6a0"), Color("a97a2a") if i < have else Color("bfa878"), 1, 5))
		h.add_child(p)
	return h

# --- Sarraf: one good for another -----------------------------------------------------------------

var _trade := {"from": "kereste", "to": "mermer", "amount": 500}

func _swap(body: VBoxContainer) -> void:
	var r := realm()
	var fee := int(gs().SHOP["takas"]["cost"])
	body.add_child(_note("Sarraf bir malı başka mala bire bir çevirir. Miktarı ne olursa olsun her takasın ücreti %d Tuğra. Alım satım için ucuz yol hâlâ Bedesten'dir." % fee))
	for side in [["from", "Vereceğin"], ["to", "Alacağın"]]:
		body.add_child(_head(side[1]))
		var grid := GridContainer.new()
		grid.set_meta("fitted", true)
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 8)
		body.add_child(grid)
		for res in GameData.econ("resources", []):
			if res == "akce":
				continue
			var b: Button = d._upright._tile("%s_%s" % [side[0], res], UiTheme.resource_icon(res), gs().format_amount(gs().amount(res)), _trade[side[0]] == res, 116)
			b.set_meta("plain", true)
			b.set_meta("skinned", true)
			var key: String = side[0]
			b.pressed.connect(func():
				_armed = ""
				_trade[key] = res
				d._rebuild())
			grid.add_child(b)
	var most := maxi(0, mini(gs().amount(_trade["from"]), int(gs().storage_cap()) - gs().amount(_trade["to"])))
	_trade["amount"] = clampi(int(_trade["amount"]), 0, most)
	var n: int = _trade["amount"]
	body.add_child(_stepper("Amount", gs().format_amount(n), [-1000, -100, 100, 1000], func(step: int):
		_armed = ""
		_trade["amount"] = clampi(n + step, 0, most)
		d._rebuild()))
	var why: String = r.check_swap(_trade["from"], _trade["to"], n)
	if why == "":
		why = gs().shop_check("takas")
	if why != "":
		body.add_child(_note(why, C_BAD))
	var go := _press("Swap", "Onayla · %d Tuğra" % fee if _armed == "swap" else "%s %s al · %d Tuğra" % [gs().format_amount(n), GameData.resource_name(_trade["to"]).to_lower(), fee], true, func():
		if _armed != "swap":
			_armed = "swap"
			d._rebuild()
			return
		_armed = ""
		var bad: String = r.check_swap(_trade["from"], _trade["to"], n)
		if bad == "":
			bad = await d.get_node("/root/Vip").buy("takas")
		if bad == "":
			bad = r.swap(_trade["from"], _trade["to"], n)
		_done(bad, "Takas tamam: %s %s" % [gs().format_amount(n), GameData.resource_name(_trade["to"]).to_lower()]))
	go.custom_minimum_size.y = 64
	go.disabled = why != ""
	body.add_child(go)

# --- Unvanlar -----------------------------------------------------------------------------------------

func _titles(body: VBoxContainer) -> void:
	var r := realm()
	var worn: String = r.data["title"]
	body.add_child(_note("Başarı kazandıkça unvan alırsın. Seçtiğin unvan adının yanında, sıralamada ve mektuplarında görünür."))
	if worn != "":
		body.add_child(_press("NoTitle", "Unvansız gez", false, func(): _done(r.set_title(""), "Unvan kaldırıldı")))
	var list: Array = r.titles()
	list.sort_custom(func(a, b): return (a["id"] in gs().achievements) and not (b["id"] in gs().achievements))
	for a in list:
		var id: String = a["id"]
		var mine: bool = id in gs().achievements
		var ready: bool = not mine and gs().achievement_value(a["kind"]) >= int(a["need"])
		var b := _press("Title_" + id, "Takılı" if worn == id else "Tak" if mine else "Ödülü al" if ready else "%d / %d" % [mini(gs().achievement_value(a["kind"]), a["need"]), a["need"]], true, func():
			if ready:
				d.open_tasks("basari")
			else:
				_done(r.set_title(id), "Artık %s diye anılıyorsun" % a["title"]))
		b.disabled = worn == id or not (mine or ready)
		_row(body, "TitleRow_" + id, d._medal(id), a["title"], a["text"], b, null, worn == id)

# --- Savaş provası -----------------------------------------------------------------------------------

func _garrison() -> Dictionary:
	var out := {}
	for unit_id in gs().units_home():
		if GameData.unit(unit_id).get("kind", "") == "land":
			out[unit_id] = int(gs().units_home()[unit_id])
	return out

## The enemy: a governor's town of the chosen level, as it would stand at full strength.
func _drill(body: VBoxContainer) -> void:
	var g := gs()
	var foe: Dictionary = g._ai_base(g.city["island"], _foe_level)
	var wall := floori(_foe_level * float(GameData.army.get("ai", {}).get("wall_per_level", 0.5)))
	body.add_child(_note("Ordunu göndermeden dene: kimse ölmez, bir şey harcanmaz. Tophane ve ilim artıların hesaba katılır. Yalnız kara savaşı denenir."))
	_row(body, "Practice", UiTheme.icon("harp"), "Talim akını", "Serasker'in askerleriyle bir eşkıya obası. Her adımı o söyler.", _press("PracticeGo", "Başla", true, func(): d.practice_wanted.emit()))
	_row(body, "SeaPractice", UiTheme.icon("gemi"), "Deniz talimi", "Ödünç gemilerle deniz cengi: rüzgâr, borda ateşi, ateş kayığı. Kimse batmaz.", _press("SeaPracticeGo", "Başla", true, func(): d.sea_practice_wanted.emit()))
	_row(body, "Defend", UiTheme.icon("sancak"), "Şehrini savun", "Kendi şehrinde, kendi garnizonunla canlı savunma tatbikatı.", _press("DrillEven", "Başla", true, func(): d.drill_wanted.emit(1.2)))
	body.add_child(_head("Düşman: %d. seviye vali" % _foe_level))
	body.add_child(_stepper("FoeLevel", "Sv. %d · Sur %d" % [_foe_level, wall], [-5, -1, 1, 5], func(step: int):
		_foe_level = clampi(_foe_level + step, 1, 40)
		d._rebuild()))
	body.add_child(_note(d._army_text(foe["units"]), C_TEXT))
	if Battle.can_fight(_troops):
		var fight := Battle.fight(_troops, foe["units"], wall, g.battle_bonus(), {}, _foe_level)
		var lost := Battle.count(fight["attacker"]["lost"])
		_row(body, "Result", UiTheme.icon("kupa" if fight["won"] else "uyari"), "Zafer" if fight["won"] else "Mağlubiyet",
			"%d tur sürdü. Kaybın %d / %d asker, düşmanın kaybı %d." % [fight["rounds"].size(), lost, Battle.count(_troops), Battle.count(fight["defender"]["lost"])], null, null, fight["won"])
		if not fight["rounds"].is_empty():
			body.add_child(_press("LandReplay", "Savaşı izle", true, func(): d.watch(fight)))
	else:
		body.add_child(_note("Aşağıdan savaşacak asker seç.", C_BAD))
	body.add_child(_head("Senin ordun · %d asker" % Battle.count(_troops)))
	var quick := HBoxContainer.new()
	quick.set_meta("fitted", true)
	quick.add_theme_constant_override("separation", 8)
	quick.add_child(_press("UseGarrison", "Garnizonumu kullan", false, func():
		_troops = _garrison()
		d._rebuild()))
	quick.add_child(_press("ClearTroops", "Sıfırla", false, func():
		_troops = {}
		d._rebuild()))
	for b in quick.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(quick)
	for unit_id in GameData.units_of("kisla"):
		var id: String = unit_id
		var n := int(_troops.get(id, 0))
		_row(body, "Troop_" + id, d.unit_picture(id), GameData.unit_name(id), "", null, _stepper("Count", str(n), [-50, -10, 10, 50], func(step: int):
			_troops[id] = clampi(n + step, 0, 2000)
			d._rebuild()), n > 0)
