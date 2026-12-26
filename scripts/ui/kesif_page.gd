extends RefCounted
## What waits on the road: what the Divanhane opens next (a line on its own page), the whole road
## with its medals, and the one thing to do while the player waits.
## Rules: scripts/core/kesif.gd; parts: tall_pages.gd.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const Paper := preload("res://scripts/ui/tall_skin.gd")
const Kesif := preload("res://scripts/core/kesif.gd")

var p: RefCounted   # tall_pages.gd

func _init(pages: RefCounted) -> void:
	p = pages

## What opens after the coming level, with the way to the whole road (on the page of the Divanhane).
func after(v: VBoxContainer, coming: int) -> void:
	var h: HBoxContainer = p._line(v, 10)
	h.name = "Ahead"
	var next: Array = Kesif.openings(p.gs).filter(func(o): return o["level"] > coming)
	if next.is_empty():
		h.add_child(p._text("Bundan sonra açılacak kapı kalmadı.", 20, Paper.MUTED))
	else:
		h.add_child(p._pic(UiTheme.icon(next[0]["icon"]), 34))
		h.add_child(p._text("Ardından %d. seviyede: %s" % [next[0]["level"], next[0]["name"]], 20, Paper.INK, true))
	var all: Button = p._btn("Road", "Yolu gör", false, func(): p.d.open_road(), 54)
	all.custom_minimum_size.x = 140
	all.size_flags_horizontal = Control.SIZE_SHRINK_END
	h.add_child(all)

## The whole road, what is behind and what is ahead.
func road(body: Control) -> void:
	var gs: Node = p.gs
	p.d.title_label.text = "Divanhane'nin yolu"
	var now: int = gs.building_level("divan", 0)
	var groups := {}
	for o in Kesif.openings(gs):
		groups.get_or_add(o["level"], []).append(o)
	var next := 0
	for level in groups:
		if level > now and next == 0:
			next = level
	var top: VBoxContainer = p._card(body, "Now", true)
	p._head(top, "Divanhane %d. seviyede" % now, 28)
	top.add_child(p._text("Sıradaki açılım %d. seviyede." % next if next > 0 else "Yolun sonuna geldin; bütün kapılar açık.", 21, Paper.INK, true))
	var v: VBoxContainer = p._card(body, "Steps", false, 0)
	for level in groups:
		_step(v, groups[level], level == next, level <= now)

## A medal with the level on the road and, beside it, what it opens.
func _step(to: Control, list: Array, near: bool, done: bool) -> void:
	var h: HBoxContainer = p._line(to, 14)
	h.name = "Step_%d" % list[0]["level"]
	h.add_child(Medal.new(int(list[0]["level"]), near, done))
	var c: VBoxContainer = p._column(h, 2)
	c.add_child(_gap(10))
	for i in list.size():
		var o: Dictionary = list[i]
		var row: HBoxContainer = p._line(c, 8)
		row.add_child(p._pic(UiTheme.icon(o["icon"]), 34 if i == 0 else 26))
		row.add_child(p._text(o["name"], 23 if i == 0 else 20, Paper.GREEN if done else Paper.HEAD if near else Paper.INK, true))
		if i == 0:
			c.add_child(p._text(o["text"], 20, Paper.MUTED))
	c.add_child(_gap(10))

func _gap(high: float) -> Control:
	var g := Control.new()
	g.custom_minimum_size.y = high
	return g

## "Beklerken": one thing to do now, with "Sonra" that puts it by.
func idle(body: Control, who := "") -> void:
	var t: Dictionary = Kesif.tip(p.gs)
	if t.is_empty() or (who != "" and t["who"] != who):
		return
	var v: VBoxContainer = p._card(body, "Tip", false, 10)
	var h: HBoxContainer = p._line(v, 14)
	h.add_child(p._framed(load(UiTheme.art_path("res://assets/ui/advisor_%s.svg" % t["who"])), Vector2(88, 96)))
	var c: VBoxContainer = p._column(h, 3)
	p._head(c, "Beklerken" if who == "" else t["name"], 24)
	c.add_child(p._text("“%s”" % t["text"], 21))
	var row: HBoxContainer = p._line(v, 10)
	var later: Button = p._btn("TipLater", "Sonra", false, func():
		Kesif.put_by(p.gs, t)
		if t["go"] == "practice":
			p.d.notice.emit("Talim akını Seferler › Talim'de bekliyor", false)
		p.d._rebuild(), 58)
	var go: Button = p._btn("TipGo", "Bakalım", true, func(): p.d.tip_wanted.emit(t), 58)
	go.size_flags_stretch_ratio = 1.6
	row.add_child(later)
	row.add_child(go)

class Medal extends Control:
	const High := 76.0
	var level := 0
	var near := false
	var done := false

	func _init(level_: int, near_: bool, done_: bool) -> void:
		level = level_
		near = near_
		done = done_
		custom_minimum_size = Vector2(72, High)
		size_flags_vertical = Control.SIZE_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var at := size * 0.5
		draw_line(Vector2(at.x, 0), Vector2(at.x, size.y), Color("b08a45"), 10.0)
		draw_line(Vector2(at.x, 0), Vector2(at.x, size.y), Paper.GREEN if done else Color("e6d09a"), 5.0)
		var r := 33.0 if near else 28.0
		draw_circle(at + Vector2(0, 2), r + 1.0, Color(0.2, 0.12, 0.02, 0.3), true, -1.0, true)
		draw_circle(at, r, Color("8a6526"), true, -1.0, true)
		draw_circle(at, r - 2.0, Color("f0cd78"), true, -1.0, true)
		draw_circle(at, r - 5.0, Paper.GREEN if done else Color("a8431f") if near else Paper.NAVY, true, -1.0, true)
		var font := UiTheme.title_font()
		var text := str(level)
		var fs := 27 if near else 24
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, at + Vector2(-wide * 0.5, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("fff3d2"))
