extends RefCounted
## The shelf under the feast of the day (city_dialog.gd, Görevler › Şenlik): the ornament the feast
## sells for Tuğra (the one the winners of the season get is never sold), and its chest with everything in it written on the lid. An ornament can be seen
## standing in the player's own town before it is bought. Outside its feast it is not sold, but what
## is owned can always be put up or taken down. Data: data/ornaments.json; prices: GameState.SHOP.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const C_TEXT := Color("f7e6c9")
const C_MUTED := Color("cfb995")
const C_GOLD := Color("f0c060")
const PICTURE := "res://assets/ui/etkinlik/%s.webp"

var d: Control
var armed := ""      # waits for its second tap

func _init(dialog: Control) -> void:
	d = dialog

func fill(body: VBoxContainer) -> void:
	var now_: String = GameState.season().get("id", "")
	var shelf: Array = GameData.ornaments["list"]
	for o in shelf:
		if o.get("season", "-") == now_:
			body.add_child(_ornament(o, true))
			body.add_child(_chest(o))

## The ornaments of the other feasts, at the foot of the page.
func fill_rest(body: VBoxContainer) -> void:
	var now_: String = GameState.season().get("id", "")
	var rest: Array = GameData.ornaments["list"].filter(func(o): return o.get("season", "-") != now_)
	if rest.is_empty():
		return
	body.add_child(UiTheme.label("Şehir süsleri", 24, C_GOLD, UiTheme.title_font()))
	for o in rest:
		body.add_child(_ornament(o, false))

func _panel(id: String) -> Array:
	var panel := PanelContainer.new()
	panel.name = id
	panel.add_theme_stylebox_override("panel", UiTheme.frame("row"))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	return [panel, v]

func _ornament(o: Dictionary, on_sale: bool) -> Control:
	var made := _panel("Ornament_" + o["id"])
	var v: VBoxContainer = made[1]
	var owned: bool = GameState.owns_ornament(o["id"])
	var pic := TextureRect.new()
	pic.name = "Picture"
	pic.texture = load(PICTURE % o["id"])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size.y = 250 if on_sale else 190
	pic.clip_contents = true
	v.add_child(pic)
	v.add_child(UiTheme.label(o["name"] + (" · senin" if owned else ""), 26, C_GOLD, UiTheme.title_font()))
	if on_sale:
		for line in o["gives"]:
			v.add_child(_line(UiTheme.icon("onay"), line))
		if not owned:
			v.add_child(_small("Bir kez alınır, hep senin kalır. Yalnız görünüştür; savaşta güç vermez. Etkinlik her yıl gelir, o zaman yine satılır."))
	else:
		v.add_child(_small(o["text"] + ("" if owned else " " + o["won"] if o.has("won") else " %s sürerken satılır." % GameState.Season.def(o["season"])["name"])))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(h)
	if owned:
		var worn: bool = String(GameState.profile.get("ornament", "")) == o["id"]
		h.add_child(_button("Wear_" + o["id"], "Süsü kaldır" if worn else "Şehre koy", not worn, func():
			GameState.wear_ornament("" if worn else o["id"])
			d.get_node("/root/Audio").play("place")
			d._rebuild()))
		return made[0]
	h.add_child(_button("Try_" + o["id"], "Şehrimde göster", false, func(): d.ornament_tried.emit(o["id"])))
	if on_sale:
		h.add_child(_buy(o["item"]))
	return made[0]

func _buy(item: String) -> Button:
	var cost := int(GameState.SHOP[item]["cost"])
	var short: int = cost - GameState.tugra()
	var b := _button("Buy_" + item, "Al · %d Tuğra" % cost, true, func(): pass)
	if short > 0:
		b.disabled = true
		b.text = "%d Tuğra eksik" % short
	elif armed == item:
		b.text = "Onayla · %d Tuğra" % cost
	b.pressed.connect(func():
		if armed != item:
			armed = item
			d._rebuild()
			return
		armed = ""
		b.disabled = true
		var err: String = await d.get_node("/root/Vip").buy(item)
		if err != "":
			d.notice.emit(err, true)
		else:
			d.get_node("/root/Audio").play("reward")
			d.notice.emit("%s şehrine kuruldu. Hayırlı olsun!" % GameState.SHOP[item]["name"], false)
		d._rebuild())
	return b

## Sold for money once the store and the server are ready (features.json "billing"); until then the
## lid is open for reading only.
func _chest(o: Dictionary) -> Control:
	var c: Dictionary = GameData.ornaments["chest"]
	var made := _panel("FeastChest")
	var v: VBoxContainer = made[1]
	v.add_child(_line(preload("res://assets/ui/iznik_07/hazine.webp"), c["name"], 60, 26, C_GOLD))
	var owned: bool = GameState.owns_ornament(o["id"])
	v.add_child(_line(preload("res://assets/ui/iznik_07/muhur.webp"), "%d Tuğra" % (int(c["tugra"]) + (int(c["instead"]) if owned else 0))))
	v.add_child(_line(preload("res://assets/ui/iznik_09/damga.webp"), "%d gün Hünkâr Beratı" % int(c["berat_days"])))
	if not owned:
		v.add_child(_line(UiTheme.icon("onay"), "%s süsü" % o["name"]))
	v.add_child(_small("İçindekiler bunlardır; şansa bağlı bir şey yoktur. Her etkinlikte bir kez alınır."))
	var b := _button("BuyChest", "Yakında", false, func(): pass)
	b.disabled = true
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(b)
	return made[0]

func _button(id: String, text: String, main: bool, press: Callable) -> Button:
	var b: Button = d._button(text, main)
	b.name = id
	b.custom_minimum_size = Vector2(210, 58)
	b.pressed.connect(press)
	return b

func _line(tex: Texture2D, text: String, side := 30, size := 21, color := C_TEXT) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var p := TextureRect.new()
	p.texture = tex
	p.custom_minimum_size = Vector2(side, side)
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(p)
	var l := UiTheme.label(text, size, color, UiTheme.title_font() if size > 24 else UiTheme.bold_font())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h

func _small(text: String) -> Label:
	var l := UiTheme.label(text, 19, C_MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
