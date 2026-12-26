extends Control
## The admin panel of the trial builds: goods, Tuğra, time, town, army and trouble at a
## touch, to try the game quickly (what it does: scripts/admin/cheats.gd). main.gd adds it
## only to debug builds, and the store package leaves this folder out.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const IconButton := preload("res://scripts/ui/icon_button.gd")
const Cheats := preload("res://scripts/admin/cheats.gd")
const Dialog := preload("res://scripts/ui/city_dialog.gd")
const TABS := [["mal", "Mal"], ["zaman", "Zaman"], ["sehir", "Şehir"], ["ordu", "Ordu"], ["olay", "Olay"]]
const HOUR := 3600.0
const PLUM := Color("6a3a78")

var hud: Control
var button: IconButton
var page := PanelContainer.new()
var _tab := "mal"
var _tabs: HBoxContainer
var _now: Label
var _said: Label
var _lines: VBoxContainer
var _scroll: ScrollContainer
var _counts := {}
var _sure := ""
var _tick := 0.0

func _init() -> void:
	name = "Admin"
	button = IconButton.make("AdminButton", "ayarlar", "Yönetici", Vector2(64, 84))
	button.tone = "dark"
	button.pressed.connect(open)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60
	hud.quick_bar.add_child(button)
	button.visible = Cheats.allowed()
	page.name = "Page"
	page.hide()
	add_child(page)
	_build()
	get_viewport().size_changed.connect(_place)
	page.minimum_size_changed.connect(_place)   # wrapped words find their height late

func _process(delta: float) -> void:
	_tick += delta
	if _tick < 0.5:
		return
	_tick = 0.0
	button.visible = Cheats.allowed()
	if page.visible:
		_show_now()

func open() -> void:
	if not Cheats.allowed():
		return
	Audio.play("open")
	_said.text = "Ne denemek istersen bas; oyun arkada hemen değişir."
	page.show()
	_place()
	_fill()

func go_back() -> bool:
	if not page.visible:
		return false
	Audio.play("close")
	page.hide()
	return true

# --- The sheet --------------------------------------------------------------------------------

func _build() -> void:
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	page.add_theme_stylebox_override("panel", Paper.sheet(true))
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 0)
	page.add_child(all)
	var head := PanelContainer.new()
	var bar: StyleBoxFlat = Paper.bar()
	bar.content_margin_left = 22
	head.add_theme_stylebox_override("panel", bar)
	all.add_child(head)
	var row := HBoxContainer.new()
	head.add_child(row)
	var title := UiTheme.title("Yönetici paneli", 29)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var x := Button.new()
	x.name = "Close"
	x.focus_mode = Control.FOCUS_NONE
	x.icon = UiTheme.icon("kapat")
	x.expand_icon = true
	x.custom_minimum_size = Vector2(60, 60)
	for state in ["normal", "hover", "pressed"]:
		x.add_theme_stylebox_override(state, UiTheme.box(Color("0d1c30"), Paper.GOLD, 1, 14))
	x.pressed.connect(go_back)
	row.add_child(x)
	var top := MarginContainer.new()
	for side in ["left", "right", "top"]:
		top.add_theme_constant_override("margin_" + side, 14)
	top.add_theme_constant_override("margin_bottom", 8)
	all.add_child(top)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	top.add_child(v)
	_now = _words("", 19, Paper.INK)
	_now.name = "Now"
	v.add_child(_now)
	_said = _words("", 18, Paper.GREEN)
	_said.name = "Said"
	v.add_child(_said)
	_tabs = HBoxContainer.new()
	_tabs.name = "Tabs"
	_tabs.add_theme_constant_override("separation", 6)
	v.add_child(_tabs)
	for t in TABS:
		var b := Button.new()
		b.name = "Tab_" + t[0]
		b.text = t[1]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 56)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", UiTheme.title_font())
		b.add_theme_font_size_override("font_size", 21)
		var id: String = t[0]
		b.pressed.connect(func():
			Audio.play("tap")
			_tab = id
			_scroll.scroll_vertical = 0
			_fill())
		_tabs.add_child(b)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	_scroll.add_child(pad)
	_lines = VBoxContainer.new()
	_lines.name = "Lines"
	_lines.add_theme_constant_override("separation", 12)
	pad.add_child(_lines)

## The lower two thirds of the screen: the town stays in sight above it.
func _place() -> void:
	var view := get_viewport_rect().size
	var tall := UiTheme.tall(view)
	var high := view.y * (0.66 if tall else 0.94)
	page.size = Vector2(view.x if tall else minf(view.x, 640.0), high)
	page.position = Vector2((view.x - page.size.x) * 0.5, view.y - high)

func _words(text: String, size_: int, color: Color) -> Label:
	var l := UiTheme.label(text, size_, color, UiTheme.bold_font())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _show_now() -> void:
	var r: Dictionary = GameState.resources
	var parts := []
	for res in r:
		parts.append("%s %s" % [GameData.resource_name(res), GameState.format_amount(int(r[res]))])
	parts.append("Tuğra %s" % GameState.format_amount(GameState.tugra()))
	parts.append("Nüfus %d" % int(GameState.population))
	if GameState.clock_offset >= 60.0:
		parts.append("Saat %s ileri" % GameState.format_span(int(GameState.clock_offset)))
	_now.text = "  ·  ".join(parts)
	for id in _counts:
		_counts[id].text = GameState.format_amount(GameState.unit_count(id))

# --- What it offers -----------------------------------------------------------------------------

func _fill() -> void:
	_counts.clear()
	_sure = ""
	for c in _lines.get_children():
		_lines.remove_child(c)
		c.queue_free()
	for b in _tabs.get_children():
		var on: bool = b.name == "Tab_" + _tab
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, Paper.key(Paper.GREEN if on else Paper.NAVY, state))
		b.add_theme_color_override("font_color", Color("fff6e2"))
	match _tab:
		"mal": _goods()
		"zaman": _time()
		"sehir": _town()
		"ordu": _army()
		"olay": _trouble()
	_show_now()

## A white card with a heading, a line of help and its keys, two in a row.
func _card(title: String, about: String, keys: Array, color := Paper.GREEN) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Paper.card())
	_lines.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)
	v.add_child(UiTheme.label(title, 23, Paper.HEAD, UiTheme.title_font()))
	if about != "":
		v.add_child(_words(about, 17, Paper.MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	for k in keys:
		grid.add_child(_key(k[0], k[1], k[2], k[3] if k.size() > 3 else color, k.size() > 4 and k[4]))
	return v

## does: returns nothing, or the words to say. ask: it wants a second press.
func _key(id: String, text: String, does: Callable, color := Paper.GREEN, ask := false) -> Button:
	var b := UiTheme.button(text, true)
	b.name = id
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 62)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 20)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, Paper.key(color, state))
	b.add_theme_font_override("font", UiTheme.bold_font())
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color("fffaf0"))
	UiTheme.outline(b, 5, Color(0, 0, 0, 0.35))
	b.pressed.connect(func():
		if ask and _sure != id:
			_sure = id
			b.text = "Emin misin?"
			Audio.play("tap")
			return
		_sure = ""
		b.text = text
		if id != "Restore":
			Cheats.keep()
		var words = does.call()
		_said.text = words if words is String and words != "" else "%s: tamam" % text
		Audio.play("collect")
		_show_now())
	return b

func _goods() -> void:
	_card("Kaynaklar", "Depo dolu olsa da eklenir.", [
		["Goods1", "Her maldan 1.000", func(): Cheats.goods(1000)],
		["Goods10", "Her maldan 10.000", func(): Cheats.goods(10000)],
		["Goods100", "Her maldan 100.000", func(): Cheats.goods(100000)],
		["Akce", "50.000 akçe", func(): Cheats.akce(50000)],
		["Empty", "Kasayı boşalt", func(): Cheats.empty_store(), Paper.RED, true]])
	_card("Tuğra ve Berat", "Gerçek para yok; mağazayı ve hızlandırmayı denemek için.", [
		["Tugra100", "100 Tuğra", func(): Cheats.tugra(100)],
		["Tugra1000", "1.000 Tuğra", func(): Cheats.tugra(1000)],
		["Berat", "7 gün Berat", func(): Cheats.berat(7)],
		["NoBerat", "Berat'ı kapat", func(): Cheats.no_berat(), Paper.NAVY],
		["Rank", "Sadakat rütbesi +1", func():
			Cheats.next_rank()
			return "Rütben: " + GameState.vip_rank_name()]])
	var back := [["Restore", "Eski oyunuma dön", func(): return "Eski oyunun geri geldi." if Cheats.give_back() else "Saklanan oyun yok.", Paper.RED, true]]
	_card("Oyunun saklanıyor", "Panelde bir düğmeye ilk bastığında oyunun olduğu gibi saklanır. Denemen bitince buradan geri alırsın.", back)

func _time() -> void:
	_card("Saati ileri al", "Üretim, inşaat, talim, seferler ve saldırılar o süre geçmiş gibi işler.", [
		["Hour1", "1 saat", func(): Cheats.skip(HOUR)],
		["Hour8", "8 saat", func(): Cheats.skip(8 * HOUR)],
		["Day1", "1 gün", func(): Cheats.skip(24 * HOUR)],
		["Day7", "7 gün", func(): Cheats.skip(7 * 24 * HOUR)]], PLUM)
	_card("Hemen bitir", "", [
		["Builds", "İnşaatlar", func(): return "%d inşaat bitti." % Cheats.end_builds()],
		["Training", "Talimler", func(): return "%d talim bitti." % Cheats.end_training()],
		["Trips", "Seferler", func(): return "%d sefer durağına vardı. Dönüş için bir daha bas." % Cheats.end_trips()]])
	_card("Gün ve şenlik", "Şenliğe atlayınca takvim ilerler; oyunu kapatıp açınca bugüne döner.", [
		["NewDay", "Günlük ödülleri yenile", func(): Cheats.new_day()],
		["Feast", "Sıradaki şenlik", func():
			var feast := Cheats.next_feast()
			return "Şenlik: " + feast if feast != "" else "Yakında şenlik yok.", PLUM]])

func _town() -> void:
	var levels := []
	for n in [1, 5, 10, 15, 20, 25]:
		var level: int = n
		levels.append(["Level%d" % level, "Hepsi %d. seviye" % level, func(): Cheats.level_all(level)])
	levels.push_front(["BuildAll", "Boş arsaları doldur", func(): return "%d bina kuruldu." % Cheats.build_all(), PLUM])
	_card("Binalar", "Önce arsaları doldur, sonra seviyeyi seç: şehrin her hâlini görürsün.", levels)
	_card("Halk", "", [["People", "Evleri doldur", func(): Cheats.fill_town()]])
	_card("İlim", "", [
		["Ilim", "10.000 ilim", func(): Cheats.ilim(10000)],
		["Learn", "Bütün araştırmalar", func(): Cheats.learn_all(), PLUM]])

func _army() -> void:
	_card("Hepsi birden", "Askerler ve gemiler bu şehrin garnizonuna katılır. Gemiler beşte biri kadar gelir.", [
		["Army10", "Her birinden 10", func(): Cheats.army(10)],
		["Army100", "Her birinden 100", func(): Cheats.army(100)],
		["Ships", "10 yük gemisi", func(): Cheats.ships(10)],
		["NoArmy", "Garnizonu boşalt", func(): Cheats.no_army(), Paper.RED, true]])
	for part in [["land", "Askerler"], ["sea", "Savaş gemileri"], ["spy", "Hafiyeler"]]:
		var v := _card(part[1], "", [])
		for id in GameData.units:
			if GameData.unit(id).get("kind", "") != part[0]:
				continue
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var pic := TextureRect.new()
			pic.texture = Dialog.unit_picture(id)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.custom_minimum_size = Vector2(54, 54)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(pic)
			var name_ := UiTheme.label(GameData.unit_name(id), 20, Paper.INK, UiTheme.bold_font())
			name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_.clip_text = true
			row.add_child(name_)
			var count := UiTheme.label("0", 20, Paper.HEAD, UiTheme.bold_font())
			row.add_child(count)
			_counts[id] = count
			for n in [10, 100]:
				var unit: String = id
				var more: int = n
				var b := _key("%s_%d" % [id, n], "+%d" % n, func():
					Cheats.units(unit, more)
					return "%d %s katıldı." % [more, GameData.unit_name(unit)])
				b.size_flags_horizontal = Control.SIZE_SHRINK_END
				b.custom_minimum_size = Vector2(84, 58)
				row.add_child(b)
			v.add_child(row)

func _trouble() -> void:
	var come := func(goal: String, level: int) -> String:
		return "Düşman 30 saniye sonra kapıda. Seferler'den ve Ulak'tan izle." if Cheats.attack(goal, level, 30.0) else "Yakında düşman yok."
	_card("Düşman gelsin", "30 saniye sonra varır; himaye kalkar. Savaşı rapordan film gibi izlersin.", [
		["Raid3", "Küçük akın", func(): return come.call("loot", 3)],
		["Raid12", "Büyük ordu", func(): return come.call("loot", 12)],
		["Occupy", "İşgale gelsin", func(): return come.call("occupy", 12)],
		["Blockade", "Donanma gelsin", func(): return come.call("blockade", 8)]], Paper.RED)
	var try_ := func(level: int, town := false) -> String:
		var hud: Node = get_tree().root.find_child("UiHud", true, false)
		if hud == null:
			return "Önce oyuna gir."
		hud.show_akin(Cheats.try_akin(level, town))
		go_back()
		return ""
	var hold := func(times: float, sky := "") -> String:
		var hud: Node = get_tree().root.find_child("UiHud", true, false)
		if hud == null:
			return "Önce oyuna gir."
		hud.show_akin(Cheats.try_defense(times, sky))
		go_back()
		return ""
	_card("Şehrini savun", "Düşman kendi surlarının önünde. Yalnız deneme: kimse ölmez, bir şey yıkılmaz.", [
		["DefendEven", "Denk ordu", func(): return hold.call(1.2)],
		["DefendHard", "Büyük ordu", func(): return hold.call(2.0)],
		["DefendNight", "Gece hücumu", func(): return hold.call(1.2, "gece")],
		["DefendRain", "Fırtınada gece", func(): return hold.call(1.2, "yagmur")]], Paper.RED)
	_card("Şehre akın dene", "Hazır orduyla gerçek bir şehre baskın. Yalnız deneme: asker eksilmez, ganimet gelmez.", [
		["Town2", "Hendekli köy · sv. 1", func(): return try_.call(1, true)],
		["Town5", "Küçük şehir · sv. 5", func(): return try_.call(5, true)],
		["Town9", "Surlu şehir · sv. 9", func(): return try_.call(9, true)],
		["Town16", "Toplu surlar · sv. 16", func(): return try_.call(16, true)]], Paper.RED)
	_card("Oba akını dene", "Hazır orduyla oba baskını. Yalnız deneme: asker eksilmez, ganimet gelmez.", [
		["Akin1", "Küçük oba · sv. 1", func(): return try_.call(1)],
		["Akin5", "Orta oba · sv. 5", func(): return try_.call(5)],
		["Akin8", "Toplu oba · sv. 8", func(): return try_.call(8)],
		["Akin18", "Büyük oba · sv. 18", func(): return try_.call(18)]], Paper.RED)
	_card("İttifak ve hisar", "Önce bir ittifakta ol. Savaş borusu bütün hisarları iki saat açar.", [
		["Horns", "Savaş borusunu çal", func(): return Cheats.horns()],
		["Lead", "Lider ol", func(): return Cheats.lead(), PLUM],
		["Purse", "Kasayı doldur", func(): return Cheats.purse()],
		["Karakol", "Karakol ver", func(): return Cheats.fort("karakol"), PLUM],
		["Hisar", "Büyük Hisar ver", func(): return Cheats.fort("hisar"), PLUM],
		["Taht", "Taht'ı ver", func(): return Cheats.fort("taht"), PLUM],
		["RivalLord", "Taht rakipte", func(): return Cheats.rival_lord(), PLUM],
		["SeasonOver", "Sezonu bitir", func(): return Cheats.season_over()]], Paper.RED)
	_card("Muhtesip masası", "Örnek şikâyetlerle açılır. Sohbette birini şikâyet edersen o da bu kutuya düşer.", [
		["Keeper", "Masaya otur", func():
			var hud: Node = get_tree().root.find_child("UiHud", true, false)
			if hud == null:
				return "Önce oyuna gir."
			Social.keeper.start_trial()
			go_back()
			hud.dialog.open_muhtesip()
			return ""]], PLUM)
	_card("Şehrin hâli", "Savaşsız, hemen olur.", [
		["Held", "Şehir işgal altında", func(): Cheats.seize("held"), PLUM],
		["Port", "Liman ablukada", func(): Cheats.seize("port"), PLUM],
		["Free", "Şehri kurtar", func(): Cheats.free_town()]])
	_card("Yolsuzluk", "Yükselince halk Divanhane önünde toplanır.", [
		["Graft", "Yolsuzluk %50", func(): Cheats.graft(0.5), PLUM],
		["Clean", "Sıfırla", func(): Cheats.graft(0.0)],
		["Fire", "Şehirde yangın", func(): Cheats.burn(), PLUM]])
