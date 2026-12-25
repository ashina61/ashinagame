extends Control
## The Serasker beside a new player in his first raid (GameState.practice_raid): one word at a time,
## a ring and a hand where to touch. Nothing is locked: he who knows better simply goes on, and
## what is done already is not said.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")

var page: Control
var sim: RefCounted
var step := -1
var steps: Array = []
var _box: PanelContainer
var _words: Label
var _hand: TextureRect
var _hole := Rect2()
var _time := 0.0
var _since := 0.0

## Each: {"say", optional "at": () -> Rect2 on the page, "until": () -> bool, optional "back": () -> bool,
## which returns to the step before}.
func _init(of: Control) -> void:
	page = of
	sim = of.sim
	name = "Coach"
	mouse_filter = MOUSE_FILTER_IGNORE
	var shells := int(sim.uses["yagmur"])
	steps = [
		{"say": "Askerler benden: kimse ölmez, bir şey harcanmaz. Önce otağını kuralım.", "at": func(): return _rect(page._line),
			"until": func(): return not sim.camp.is_empty() or sim.begun},
		{"say": "Şimdi Orduyu diz: kalkanlılar öne, okçular arkaya geçer.", "at": func(): return _rect(page._line),
			"until": func(): return page._left_to_set() == 0 or sim.begun},
		{"say": "Herkes yerinde. Hücum emri senin!", "at": func(): return _rect(page._start), "until": func(): return sim.begun},
		{"say": "Bak, çite yüklendiler! Kuleyi toplarla susturalım: Top yağmuru'nu seç.", "at": func(): return _rect(page._spells["yagmur"][0]),
			"until": func(): return page.armed == "yagmur" or int(sim.uses["yagmur"]) < shells},
		{"say": "Şimdi parlayan yere dokun.", "at": _target, "until": func(): return int(sim.uses["yagmur"]) < shells,
			"back": func(): return page.armed != "yagmur"},
		{"say": "Gülleler yolda! Hücum borusu askeri coşturur, daha hızlı ve sert vururlar. Çal!", "at": func(): return _rect(page._spells["boru"][0]),
			"until": func(): return int(sim.uses["boru"]) <= 0},
		{"say": "Obanın yüzde %d kadarı yıkılınca bir hilal kazanırsın, hepsi yıkılınca üç. Gerisi onlarda, sen izle!" % sim.rules()["hilal"][0],
			"until": func(): return _since > 9.0},
	]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_box = PanelContainer.new()
	_box.name = "Box"
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	var paper := Paper.card()
	paper.bg_color = Paper.PAPER
	paper.border_color = Paper.GOLD
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(20)
	paper.set_content_margin_all(10)
	_box.add_theme_stylebox_override("panel", paper)
	add_child(_box)
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	_box.add_child(h)
	var face := TextureRect.new()
	face.texture = load(UiTheme.art_path("res://assets/ui/advisor_serasker.svg"))
	face.custom_minimum_size = Vector2(76, 82)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(face)
	_words = UiTheme.label("", 23, Paper.INK, UiTheme.bold_font())
	_words.name = "Words"
	UiTheme.outline(_words, 0)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.size_flags_horizontal = SIZE_EXPAND_FILL
	_words.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(_words)
	_hand = TextureRect.new()
	_hand.texture = UiTheme.icon("el")
	_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hand.size = Vector2(84, 84)
	_hand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hand.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_hand)
	_go(0)

func _go(to: int) -> void:
	step = to
	_since = 0.0
	if step >= steps.size() or sim.over:
		hide()
		set_process(false)
		return
	_words.text = steps[step]["say"]

func _process(delta: float) -> void:
	_time += delta
	_since += delta
	while step < steps.size() and not sim.over and steps[step]["until"].call():
		_go(step + 1)
	if step >= steps.size() or sim.over:
		_go(steps.size())
		return
	if steps[step].has("back") and steps[step]["back"].call():
		_go(step - 1)
	_hole = steps[step]["at"].call() if steps[step].has("at") else Rect2()
	var k := size.x / 600.0
	_box.scale = Vector2(k, k)
	_box.position = Vector2(12, 98) * k
	_box.size = Vector2(576, 0)
	_hand.visible = _hole.has_area()
	_hand.scale = Vector2(k, k)
	_hand.position = Vector2(_hole.get_center().x - 34.0 * k, _hole.position.y - (76.0 + 9.0 * sin(_time * 5.0)) * k)
	queue_redraw()

func _draw() -> void:
	if not _hole.has_area():
		return
	var glow := 0.5 + 0.5 * sin(_time * 4.0)
	draw_style_box(UiTheme.box(Color.TRANSPARENT, Color(1.0, 0.86, 0.45, 0.35 + 0.3 * glow), 8, 16), _hole.grow(4.0 + 3.0 * glow))
	draw_style_box(UiTheme.box(Color.TRANSPARENT, Color("ffd86a"), 3, 12), _hole)

func _rect(c: Control) -> Rect2:
	return get_global_transform().affine_inverse() * c.get_global_rect() if c and c.is_visible_in_tree() else Rect2()

## The watch tower that still stands nearest to the player's men, or whatever else does.
func _target() -> Rect2:
	var from := Vector2.ZERO
	var n := 0
	for m in sim.men:
		if m.side == sim.mine and m.out < 0.0:
			from += m.pos
			n += 1
	from = from / n if n else sim.field / 2.0
	var h: Object = sim._nearest_house(from, ["kule"])
	if h == null:
		h = sim._nearest_house(from)
	if h == null:
		return Rect2()
	var at: Vector2 = page._world.position + h.pos * page._world.scale
	var r: Vector2 = Vector2(62, 62) * page._world.scale
	return Rect2(at - r - Vector2(0, r.y * 0.5), r * 2.0)
