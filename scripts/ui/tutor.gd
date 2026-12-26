extends Control
## The Vezir's first lesson: the screen darkens, one place stays lit, and he says
## what to do there. Steps either wait for "Devam" or for the thing itself to be
## done; only the lit place can be touched. Started by the opening of a new game,
## kept in profile["tutor"] so that it goes on after a break.

signal done

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const DIM := Color(0.02, 0.05, 0.1, 0.62)

var hud: Control
var step := 0
var _hole := Rect2()
var _box: PanelContainer
var _words: Label
var _count: Label
var _next: Button
var _hand: TextureRect
var _time := 0.0
var _lost := 0.0     # how long the place of a step has been gone
var _typing: Tween

## A step that needs a window goes back to the one that opens it ("back") when the window is gone,
## after a break too; no step that waits is ever passed undone.
## Each: {"say", optional "at": () -> Rect2, "until": () -> bool, "free": all of the page can be used}.
var steps: Array = []

func _init(ui: Control) -> void:
	hud = ui
	name = "Tutor"
	steps = [
		{"say": "Geldik %s! Burası senin şehrin. Gel, birlikte ayağa kaldıralım; iki dakika sürmez." % GameState.profile["name"]},
		{"say": "Burası hazinen: kereste, mermer ve öbür mallar; üstünde akçen durur. Hepsi sen yokken de birikir.", "at": func(): return hud.top_bar_rect()},
		{"say": "Önce kereste lazım. Şehrin kalbi olan Divanhane'ye dokun.", "at": func(): return _slot(_plot_of("divan")),
			"until": func(): return hud.dialog.visible or hud.selected_plot() == _plot_of("divan"),
			"do": func(): hud.dialog.open_building(_plot_of("divan"))},
		{"say": "Şimdi parlayan düğmeye bas: yönetim odası orada.", "at": func(): return _rect(hud.manage_btn),
			"until": func(): return hud.dialog.visible, "back": 2},
		{"say": "Koru satırında işçi sayısını 30'a çıkar. İşte olmayan halk vergi verir, çalışan mal üretir.", "at": func(): return _workers(), "free": true, "back": 2,
			"until": _goal},
		{"say": "Aferin! Pencereyi kapat.", "at": func(): return hud.dialog.close_rect(), "until": func(): return not hud.dialog.visible},
		{"say": "Görevlerin burada durur. Ödül hazır: dokun ve al!", "clear": true, "at": func(): return _rect(hud.quest_chip),
			"until": func(): return hud.dialog.visible or GameState.quest_step > 0, "do": func(): hud.dialog.open_quest()},
		{"say": "Ödülü al!", "at": func(): return _button("Claim"), "until": func(): return GameState.quest_step > 0, "back": 6},
		{"say": "Güzel. Pencereyi kapat, ilk binanı kuralım.", "at": func(): return hud.dialog.close_rect(), "until": func(): return not hud.dialog.visible},
		{"say": "Artı işaretli bir arsaya dokun.", "clear": true, "at": func(): return _slot(_free_plot()),
			"until": func(): return hud.build_sheet.visible or _built("ambar"), "do": func(): hud.build_sheet.open(_free_plot())},
		{"say": "Ambar'ı seç. Ambar malını saklar, yağmadan da korur.", "at": func(): return _card(),
			"until": func(): return _built("ambar"), "back": 9},
		{"say": "Ustalar işe koyuldu! Kalan süreyi buradan izlersin. İnşaat mal ister: önce kereste, sonra mermer.", "clear": true, "at": func(): return _rect(hud.queue_chip)},
		{"say": "Korkma, Sultan'ın himayesindesin: Divanhane %d. seviyeye gelene kadar kimse sana saldıramaz. Sen birine saldırır ya da ikinci şehrini kurarsan himaye erken biter." % GameState.shield_divan(), "at": func(): return hud.shield_rect()},
		{"say": "Danışmanların sağda. Biri kırmızı yanarsa ona kulak ver.", "at": func(): return _rect(hud.advisor_bar)},
		{"say": "Bu düğme seni adaya götürür: ocaklar, komşular ve deniz orada.", "at": func(): return _rect(hud.view_btn)},
		{"say": "Bundan sonrası sende %s! Soldaki görevleri sırayla yap, gerisini ben anlatırım. Bu da benden küçük bir hediye." % GameState.profile["name"], "last": true},
	]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_box = PanelContainer.new()
	_box.name = "Box"
	var paper := Paper.card()
	paper.bg_color = Paper.PAPER
	paper.border_color = Paper.GOLD
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(22)
	paper.set_content_margin_all(14)
	_box.add_theme_stylebox_override("panel", paper)
	add_child(_box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_box.add_child(h)
	var face := TextureRect.new()
	face.texture = load(UiTheme.art_path("res://assets/ui/vezir.svg"))
	face.custom_minimum_size = Vector2(96, 104)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(face)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	h.add_child(v)
	_words = UiTheme.label("", 24, Paper.INK, UiTheme.bold_font())
	_words.name = "Words"
	UiTheme.outline(_words, 0)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_words)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var skip := Button.new()
	skip.name = "Skip"
	skip.text = "Öğreticiyi geç"
	skip.flat = true
	skip.alignment = HORIZONTAL_ALIGNMENT_LEFT
	skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip.add_theme_constant_override("outline_size", 0)
	skip.focus_mode = Control.FOCUS_NONE
	skip.custom_minimum_size.y = 50
	skip.add_theme_font_size_override("font_size", 19)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		skip.add_theme_color_override(c, Paper.MUTED)
	skip.pressed.connect(func(): finish(false))
	row.add_child(skip)
	_count = UiTheme.label("", 18, Paper.MUTED)
	UiTheme.outline(_count, 0)
	row.add_child(_count)
	_next = UiTheme.button("Devam", true)
	_next.name = "Next"
	Paper.paint(_next, Paper.GREEN)
	_next.custom_minimum_size = Vector2(150, 56)
	_next.pressed.connect(func():
		if steps[step].get("last", false):
			finish(true)
		elif steps[step].has("until"):
			_help()
		else:
			_show(step + 1))
	row.add_child(_next)
	_hand = TextureRect.new()
	_hand.texture = UiTheme.icon("el")
	_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hand.size = Vector2(92, 92)
	_hand.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hand)
	var from := clampi(int(GameState.profile.get("tutor", 0)), 0, steps.size() - 1)
	if from in range(3, 9) and not _goal():
		from = 2
	_show(int(steps[from].get("back", from)))

## The first advice is done: thirty at the Koru.
func _goal() -> bool:
	return GameState.quest_step > 0 or GameState.quest_done()

## Back to the step that opens the window this one needs.
func _back() -> void:
	hud.close_panel()
	_show(int(steps[step]["back"]))

## The place to touch cannot be seen: he does it for the player.
func _help() -> void:
	var s: Dictionary = steps[step]
	if s.has("back"):
		_back()
	elif s.has("do"):
		s["do"].call()
	else:
		hud.dialog.close()

func _show(i: int) -> void:
	step = i
	GameState.set_tutor(i)
	if steps[i].get("clear", false):
		hud.close_panel()
	_words.text = steps[i]["say"]
	_words.visible_ratio = 0.0
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(_words, "visible_ratio", 1.0, _words.text.length() * 0.014)
	_count.text = "%d / %d" % [i + 1, steps.size()]
	_next.text = "Hediyeyi al" if steps[i].get("last", false) else "Devam"
	_look()

func finish(gift: bool) -> void:
	GameState.finish_tutor(gift)
	hide()
	done.emit()
	queue_free()

func _process(delta: float) -> void:
	_time += delta
	var s: Dictionary = steps[step]
	# Done already, perhaps before he was told to.
	while s.has("until") and s["until"].call():
		_show(step + 1)
		s = steps[step]
	if step in range(5, 9) and not _goal():
		hud.close_panel()
		_show(2)
	_look()
	_lost = _lost + delta if steps[step].has("back") and not _hole.has_area() else 0.0
	if _lost > 0.7:
		_lost = 0.0
		_back()

func _look() -> void:
	var s: Dictionary = steps[step]
	var lit: Rect2 = s["at"].call() if s.has("at") else Rect2()
	var view := get_viewport_rect().size
	_hole = lit.grow(7.0).intersection(Rect2(Vector2.ZERO, view)) if lit.has_area() else Rect2()
	# With nothing to point at, a step that waits must not lock the player in.
	_next.visible = not s.has("until") or not _hole.has_area() and not s.has("back")
	_count.visible = not _next.visible
	_hand.visible = s.has("until") and _hole.has_area() and not s.get("free", false)
	var under := _hole.position.y < 90.0
	_hand.flip_v = under
	_hand.position = Vector2(clampf(_hole.get_center().x - 46.0, 0.0, view.x - 92.0), _hole.end.y - 10.0 if under else _hole.position.y - 80.0) + Vector2(0, 7.0 * sin(_time * 5.0))
	var wide := minf(view.x - 28.0, 640.0)
	_box.custom_minimum_size.x = wide
	_box.reset_size()
	var tall := _box.size.y
	var y := view.y * 0.5 - tall * 0.5
	if _hole.has_area():
		y = _hole.end.y + 96.0 if _hole.get_center().y < view.y * 0.5 else _hole.position.y - tall - 96.0
	y = clampf(y, 14.0, view.y - tall - 14.0)
	_box.position = Vector2((view.x - wide) * 0.5, y)
	queue_redraw()

## Everything but the lit place belongs to the lesson; on a free page only the box does.
func _has_point(p: Vector2) -> bool:
	return not lets(p)

func lets(p: Vector2) -> bool:
	if _box.get_rect().has_point(p):
		return false
	var s: Dictionary = steps[step]
	return s.has("until") and (s.get("free", false) or _hole.has_point(p))

func _draw() -> void:
	if steps[step].get("free", false):
		_ring()
		return
	if not _hole.has_area():
		draw_rect(Rect2(Vector2.ZERO, size), DIM)
		return
	draw_rect(Rect2(0, 0, size.x, _hole.position.y), DIM)
	draw_rect(Rect2(0, _hole.end.y, size.x, size.y - _hole.end.y), DIM)
	draw_rect(Rect2(0, _hole.position.y, _hole.position.x, _hole.size.y), DIM)
	draw_rect(Rect2(_hole.end.x, _hole.position.y, size.x - _hole.end.x, _hole.size.y), DIM)
	_ring()

func _ring() -> void:
	if _hole.has_area():
		var glow := 0.5 + 0.5 * sin(_time * 4.0)
		draw_style_box(UiTheme.box(Color.TRANSPARENT, Color(1.0, 0.86, 0.45, 0.35 + 0.3 * glow), 8, 16), _hole.grow(4.0 + 3.0 * glow))
		draw_style_box(UiTheme.box(Color.TRANSPARENT, Color("ffd86a"), 3, 12), _hole)

# --- Places --------------------------------------------------------------------

func _plot_of(building: String) -> String:
	for id in GameState.plots:
		if GameState.building_of(id) == building:
			return id
	return ""

func _built(building: String) -> bool:
	return _plot_of(building) != "" or GameState.queue.any(func(j): return j["building"] == building)

## The free plot nearest to the middle of the screen that stands clear of the bars.
func _free_plot() -> String:
	var middle := get_viewport_rect().get_center()
	var best := ""
	var near := INF
	for id in GameState.plots:
		if GameState.building_of(id) == "" and GameState.job_for(id).is_empty() and "ambar" in GameState.buildable_on(id):
			var d := _slot(id).get_center().distance_to(middle)
			if d < near:
				near = d
				best = id
	return best

func _slot(id: String) -> Rect2:
	var slot: Node2D = hud.city_map.slot_by_id(id) if hud.city_map and id != "" else null
	if slot == null or not slot.is_visible_in_tree():
		return Rect2()
	var t := slot.get_global_transform_with_canvas()
	var great := GameState.building_of(id) == "divan"
	var half := (Vector2(250, 190) if great else Vector2(74, 58)) * t.get_scale()
	return Rect2(t.origin - half - Vector2(0, 90 if great else 10) * t.get_scale(), half * 2.0)

func _rect(c: Control) -> Rect2:
	return c.get_global_rect() if c.is_visible_in_tree() else Rect2()

func _workers() -> Rect2:
	var row: Control = hud.dialog.body.find_child("WorkerRow_kereste", true, false)
	if row == null or not row.is_visible_in_tree():
		return Rect2()
	hud.dialog.scroll.ensure_control_visible(row)
	return row.get_global_rect()

func _button(id: String) -> Rect2:
	var b: Control = hud.dialog.body.find_child(id, true, false)
	return _rect(b) if b else Rect2()

func _card() -> Rect2:
	var c: Control = hud.build_sheet.cards.find_child("Row_ambar", true, false)
	if c == null or not c.is_visible_in_tree():
		return Rect2()
	hud.build_sheet.scroll.ensure_control_visible(c)
	return c.get_global_rect()
