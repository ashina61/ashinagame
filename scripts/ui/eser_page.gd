extends RefCounted
## Two pages: Ulu eserler (the great works: what stands, what rises, the goods it swallows) and
## the story of the day (Şehir olayı) with its choices. Rules: core/eser.gd, core/olay.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Pasa := preload("res://scripts/ui/pasa_page.gd")
const DIR := "res://assets/map/eser/"

var p: RefCounted   # tall_pages.gd
var _share := 1.0

func _init(pages: RefCounted) -> void:
	p = pages

static func words(effects: Dictionary, times := 1) -> String:
	var out := []
	var rest := {}
	for key in effects:
		if key == "housing":
			out.append("Payitaht nüfusu +%d" % (int(effects[key]) * times))
		else:
			rest[key] = effects[key]
	if not rest.is_empty():
		out.append(Pasa.words(rest, times))
	return ", ".join(out)

func _done(why: String, good: String) -> void:
	p.d.notice.emit(good if why == "" else why, why != "")
	if why == "":
		Audio.play("build", -6.0)
	p.d._rebuild()

## The model without the empty ground round it.
static func _near(id: String, look: int) -> Texture2D:
	var a := AtlasTexture.new()
	a.atlas = load(DIR + "%s_%d.webp" % [id, look])
	var s := a.atlas.get_size()
	a.region = Rect2(s.x * 0.09, s.y * (0.12 if look == 3 else 0.36), s.x * 0.86, s.y * (0.74 if look == 3 else 0.46))
	return a

func _picture(id: String, look: int, side: int) -> TextureRect:
	var t: TextureRect = p._pic(_near(id, look), side)
	t.custom_minimum_size = Vector2(side, side * 0.66)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return t

# --- Ulu eserler -----------------------------------------------------------------------

func works(body: Control) -> void:
	var w: RefCounted = GameState.works
	p.d.title_label.text = "Ulu eserler"
	var now: String = w.current()
	if now != "":
		_rising(body, now)
	else:
		var v: VBoxContainer = p._card(body, "About")
		v.add_child(p._text("Bir ulu eser aylar ister: beş aşamanın her biri önce dağ gibi malzeme yutar, sonra ustalar günlerce çalışır. Her aşama bütün şehirlerine kalıcı fayda sağlar. Arsa istemezler: yerleri payitahtta surun dışında, kazıklarla ayrılmıştır.", 20, Paper.INK))
		if not w.open():
			v.add_child(p._text("Payitahtta Divanhane %d. seviye olunca başlayabilirsin." % int(w.rules["divan"]), 20, Paper.RED, true))
	p._section(body, "Eserler · %d / %d tamam" % [w.count(), w.rules["works"].size()])
	for id in w.rules["works"]:
		if id != now:
			_card_of(body, id)

func _card_of(body: Control, id: String) -> void:
	var w: RefCounted = GameState.works
	var def: Dictionary = w.def(id)
	var v: VBoxContainer = p._card(body, "Work_" + id, w.finished(id), 6)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(_near(id, 3), Vector2(168, 150), 2))
	var c: VBoxContainer = p._column(h, 4)
	p._head(c, def["name"], 24)
	c.add_child(p._text(def["text"], 19, Paper.INK))
	if w.finished(id):
		c.add_child(p._text("Tamamlandı · " + words(_all(id)), 19, Paper.GREEN, true))
		return
	c.add_child(p._text("Her aşama: " + words(def["step"]), 19, Paper.GREEN, true))
	c.add_child(p._text("Bitince ayrıca: " + words(def["done"]), 19, Paper.GREEN))
	var row: HBoxContainer = p._line(v, 10)
	if GameState.building_level("divan", 0) >= 5:
		row.add_child(p._btn("Where", "Yerini göster", false, func(): p.d.work_shown.emit(id), 58))
	if w.current() == "" and w.open():
		row.add_child(p._btn("Begin", "Temelini at", true, func(): _done(w.begin(id), "%s başladı" % def["name"]), 58))

## Everything a finished work gives.
func _all(id: String) -> Dictionary:
	var def: Dictionary = GameState.works.def(id)
	var out: Dictionary = def["done"].duplicate()
	for key in def["step"]:
		out[key] = int(out.get(key, 0)) + int(def["step"][key]) * GameState.works.stages()
	return out

func _rising(body: Control, id: String) -> void:
	var w: RefCounted = GameState.works
	var def: Dictionary = w.def(id)
	var v: VBoxContainer = p._card(body, "Rising", true, 8)
	p._head(v, def["name"], 28)
	var pic := _picture(id, w.look(id), 430)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pic)
	var steps: HBoxContainer = p._line(v, 4)
	for i in w.stages():
		var c: VBoxContainer = p._column(steps, 2)
		var b: ProgressBar = p._bar(c, 14)
		b.value = 1.0 if i < w.stage(id) else 0.0
		var l := UiTheme.label(w.rules["stage_names"][i], 17, Paper.HEAD if i == w.stage(id) else Paper.MUTED, UiTheme.bold_font() if i == w.stage(id) else null)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
		if i == w.stage(id):
			p._live(func(): b.value = (1.0 - w.seconds_left(id) / (float(w.rules["days"][w.stage(id)]) * 86400.0)) if w.building(id) else 0.0)
	v.add_child(p._text("Şimdiye dek: " + (words(def["step"], w.stage(id)) if w.stage(id) > 0 else "henüz fayda yok"), 19, Paper.GREEN, true))
	v.add_child(p._text("Bitince ayrıca: " + words(def["done"]), 19, Paper.GREEN))
	if w.building(id):
		var left: Label = p._text("", 22, Paper.INK, true)
		v.add_child(left)
		p._live(func(): left.text = "Ustalar çalışıyor · %s" % GameState.format_span(w.seconds_left(id)))
		var why: Label = p._text("", 18, Paper.MUTED)
		var go: Button = p._btn("Imece", "İmece çağır · %d saat kısalt" % int(w.rules["imece"]["hours"]), true, func(): _done(w.imece(), "Halk taş taşımaya geldi"), 60)
		v.add_child(go)
		v.add_child(why)
		p._live(func():
			why.text = w.check_imece()
			why.visible = why.text != ""
			go.disabled = why.visible)
		return
	p._section(body, "%s için malzeme" % w.rules["stage_names"][w.stage(id)])
	var tabs: HBoxContainer = p._line(body, 8)
	for x in [[0.25, "Çeyreği"], [0.5, "Yarısı"], [1.0, "Hepsi"]]:
		var b: Button = p._btn("Share_%d" % roundi(x[0] * 100), x[1], is_equal_approx(_share, x[0]), func():
			_share = x[0]
			p.d._rebuild(), 52)
		tabs.add_child(b)
	p._add(body, p._text("%s deposundan ne kadarı gitsin?" % GameState.city["name"], 19, Paper.MUTED))
	var need: Dictionary = w.need(id)
	for res in need:
		_pile(body, id, res, int(need[res]))
	p._add(body, p._text("Ustalar bu aşamada %d gün çalışır. Başka şehrine geçip oradan da malzeme yollayabilirsin." % int(w.rules["days"][w.stage(id)]), 19, Paper.MUTED))

func _pile(body: Control, id: String, res: String, all: int) -> void:
	var w: RefCounted = GameState.works
	var v: VBoxContainer = p._card(body, "Pile_" + res, false, 6)
	var h: HBoxContainer = p._line(v, 12)
	h.add_child(p._pic(UiTheme.resource_icon(res), 56))
	var c: VBoxContainer = p._column(h, 4)
	var here: int = w.brought(id, res)
	c.add_child(p._text("%s · %s / %s" % [GameData.resource_name(res), GameState.format_amount(here), GameState.format_amount(all)], 20, Paper.INK, true))
	var bar: ProgressBar = p._bar(c, 16)
	bar.value = float(here) / all
	if here >= all:
		h.add_child(p._pic(UiTheme.icon("onay"), 44))
		return
	var go: Button = p._btn("Give", "", true, func():
		var n: int = w.give(res, _load(id, res, all))
		_done("" if n > 0 else "Bu şehirde gönderilecek %s yok." % GameData.resource_name(res).to_lower(), "%s %s şantiyeye gitti" % [GameState.format_amount(n), GameData.resource_name(res).to_lower()]), 56)
	go.custom_minimum_size.x = 190
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(go)
	p._live(func():
		var n := _load(id, res, all)
		go.text = "Yolla · %s" % GameState.format_amount(n) if n > 0 else "Mal yok"
		go.disabled = n <= 0)

func _load(id: String, res: String, all: int) -> int:
	return mini(floori(GameState.amount(res) * _share), all - GameState.works.brought(id, res))

# --- The story of the day ------------------------------------------------------------------

func tale(body: Control) -> void:
	var t: RefCounted = GameState.tales
	var now: Dictionary = t.waiting()
	p.d.title_label.text = "Şehir olayı"
	if now.is_empty():
		p._card(body, "Quiet").add_child(p._text("Şehirlerin sakin. Bir şey olursa kethüda haber getirir.", 21, Paper.INK))
	else:
		var def: Dictionary = t.def(now["id"])
		var city_i: int = GameState.city_index(now["city"])
		var v: VBoxContainer = p._card(body, "Tale", true, 8)
		var h: HBoxContainer = p._line(v, 14)
		h.add_child(p._pic(UiTheme.icon(def["icon"]), 92))
		var c: VBoxContainer = p._column(h, 2)
		p._head(c, def["name"], 28)
		var left: Label = p._text("", 19, Paper.MUTED)
		c.add_child(left)
		p._live(func(): left.text = "%s · karar için %s" % [GameState.cities[city_i]["name"], GameState.format_span(t.seconds_left())])
		v.add_child(p._text(def["text"], 22, Paper.INK))
		p._section(body, "Ne buyurursun paşam?")
		for i in def["choices"].size():
			_choice(body, def["choices"][i], i, city_i)
	var marks := []
	for city in GameState.cities:
		for m in t.marks_of(city["id"], GameState.now()):
			marks.append([city["name"], m])
	if marks.is_empty():
		return
	p._section(body, "Süren etkiler")
	for x in marks:
		var v: VBoxContainer = p._card(body, "Mark", false, 2)
		v.add_child(p._text("%s · %s" % [x[0], x[1]["name"]], 20, Paper.INK, true))
		v.add_child(p._text(words(x[1]["effects"]), 19, Paper.GREEN, true))
		var l: Label = p._text("", 18, Paper.MUTED)
		v.add_child(l)
		p._live(func(): l.text = "%s kaldı" % GameState.format_span(maxi(0, int(float(x[1]["until"]) - GameState.now()))))

func _choice(body: Control, c: Dictionary, i: int, city_i: int) -> void:
	var t: RefCounted = GameState.tales
	var v: VBoxContainer = p._card(body, "Choice_%d" % i, false, 6)
	var good := []
	var bad := []
	var goods: Dictionary = t.goods(c, city_i)
	for res in goods:
		(good if goods[res] > 0 else bad).append("%s%s %s" % ["+" if goods[res] > 0 else "−", GameState.format_amount(absi(goods[res])), GameData.resource_name(res).to_lower()])
	var folk: int = t.people(c, city_i)
	if folk != 0:
		(good if folk > 0 else bad).append("%s%d kişi" % ["+" if folk > 0 else "−", absi(folk)])
	if c.has("ilim"):
		good.append("+%s ilim" % GameState.format_amount(t.learning(c)))
	if c.has("graft"):
		(good if float(c["graft"]) < 0.0 else bad).append("Yolsuzluk %s%%%d" % ["−" if float(c["graft"]) < 0.0 else "+", roundi(absf(float(c["graft"])) * 100.0)])
	for key in c.get("effects", {}):
		var better: bool = (float(c["effects"][key]) > 0.0) != (key in p.d.state.LOWER)
		(good if better else bad).append("%s (%d saat)" % [words({key: c["effects"][key]}), int(c["hours"])])
	v.add_child(p._text(c["label"], 22, Paper.HEAD, true))
	if not good.is_empty():
		v.add_child(p._text(", ".join(good), 19, Paper.GREEN, true))
	if not bad.is_empty():
		v.add_child(p._text(", ".join(bad), 19, Paper.RED, true))
	if good.is_empty() and bad.is_empty():
		v.add_child(p._text("Hiçbir şey değişmez.", 19, Paper.MUTED))
	var why: Label = p._text("", 18, Paper.RED)
	var go: Button = p._btn("Choose", "Böyle olsun", i == 0, func():
		var id: String = t.waiting().get("id", "")
		var no: String = t.answer(i)
		_done(no, c["after"])
		if no == "" and id != "":
			p.d.close(), 56)
	v.add_child(go)
	v.add_child(why)
	p._live(func():
		if t.waiting().is_empty():
			return
		why.text = t.check(i)
		why.visible = why.text != ""
		go.disabled = why.visible)
