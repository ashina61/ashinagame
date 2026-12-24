extends Control
## Moments worth a cheer: a banner that slides down when a building or a
## research is done, and a full-screen burst when the player reaches a new level.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

var _banners: Array = []
## Where the first ribbon lands, under the counters.
var top_y := 74.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	town_card = PanelContainer.new()
	town_card.name = "NewTown"
	town_card.add_theme_stylebox_override("panel", UiTheme.frame("plaque"))
	town_card.hide()
	add_child(town_card)

## The card of a new sancak: it waits for a tap, and leaves by itself after a while.
var town_card: PanelContainer
var _town_tween: Tween

func founded(city: String, isle: String, go: Callable) -> void:
	for c in town_card.get_children():
		town_card.remove_child(c)
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	pad.add_child(v)
	town_card.add_child(pad)
	for line in [["YENİ SANCAK", 21, Color("f6ecd6"), UiTheme.bold_font()], [city, 33, Color("ffe08a"), UiTheme.title_font()]]:
		var l := UiTheme.label(line[0], line[1], line[2], line[3])
		UiTheme.outline(l, 6, Color("2a1206"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	# The first houses, without the room for long shadows around them.
	var houses := AtlasTexture.new()
	houses.atlas = load("res://assets/map/town_1.webp")
	houses.region = Rect2(96, 236, 320, 204)
	var pic := TextureRect.new()
	pic.texture = houses
	pic.custom_minimum_size = Vector2(300, 190)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(pic)
	v.add_child(h)
	var s := UiTheme.label("%s: sancağımız dikildi.\nİlk iş Sancakbeyi Konağı, İskele ve Ambar." % isle, 20, Color("f6ecd6"), UiTheme.bold_font())
	UiTheme.outline(s, 4)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	for b in [["Later", "Sonra", false], ["GoTown", "Şehre git", true]]:
		var key := UiTheme.button(b[1], b[2])
		key.name = b[0]
		key.custom_minimum_size = Vector2(190, 62)
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(key)
		key.pressed.connect(func():
			_town_tween.kill()
			town_card.hide()
			if b[2]:
				go.call())
	town_card.modulate = Color.WHITE
	town_card.show()
	town_card.reset_size()
	var view := get_viewport_rect().size
	town_card.position = Vector2((view.x - town_card.size.x) * 0.5, -town_card.size.y - 10.0)
	if _town_tween:
		_town_tween.kill()
	_town_tween = town_card.create_tween()
	_town_tween.tween_property(town_card, "position:y", top_y + 60.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_town_tween.tween_interval(12.0)
	_town_tween.tween_property(town_card, "modulate:a", 0.0, 0.4)
	_town_tween.tween_callback(town_card.hide)

## A ribbon with a picture under the top bar for a few seconds.
func banner(text: String, tex: Texture2D = null, sub := "") -> void:
	var view := get_viewport_rect().size
	var panel := PanelContainer.new()
	panel.name = "Banner"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UiTheme.frame("plaque"))
	add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(h)
	if tex:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.custom_minimum_size = Vector2(76, 64)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(pic)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var t := UiTheme.label(text, 28, Color("ffe08a"), UiTheme.title_font())
	UiTheme.outline(t, 6, Color("2a1206"))
	v.add_child(t)
	if sub != "":
		var s := UiTheme.label(sub, 19, Color("f6ecd6"), UiTheme.bold_font())
		UiTheme.outline(s, 4)
		v.add_child(s)
	panel.reset_size()
	var y := _free_y()
	_banners.append(panel)
	panel.position = Vector2((view.x - panel.size.x) * 0.5, -panel.size.y - 10.0)
	var tw := panel.create_tween()
	tw.tween_property(panel, "position:y", y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.6)
	tw.tween_property(panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func():
		_banners.erase(panel)
		panel.queue_free())

## Under the ribbons that still hang.
func _free_y() -> float:
	var y := top_y
	for b in _banners:
		y += b.size.y + 6.0
	return y

## A building has put on a new look: the old one, an arrow, and the new one in the light.
func new_look(text: String, before: Texture2D, after: Texture2D, sub: String) -> void:
	var view := get_viewport_rect().size
	var panel := PanelContainer.new()
	panel.name = "NewLook"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UiTheme.frame("plaque"))
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	panel.add_child(v)
	for line in [["YENİ GÖRÜNÜM", 20, Color("f6ecd6"), UiTheme.bold_font()], [text, 32, Color("ffe08a"), UiTheme.title_font()]]:
		var l := UiTheme.label(line[0], line[1], line[2], line[3])
		UiTheme.outline(l, 6, Color("2a1206"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	v.add_child(h)
	var old := _look(before, 128)
	old.modulate = Color(0.72, 0.68, 0.62)
	h.add_child(old)
	h.add_child(_arrow())
	var fresh := _look(after, 212)
	h.add_child(fresh)
	var s := UiTheme.label(sub, 20, Color("f6ecd6"), UiTheme.bold_font())
	UiTheme.outline(s, 4)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	panel.reset_size()
	var y := _free_y()
	_banners.append(panel)
	panel.position = Vector2((view.x - panel.size.x) * 0.5, -panel.size.y - 10.0)
	fresh.pivot_offset = fresh.custom_minimum_size * 0.5
	fresh.scale = Vector2.ONE * 0.6
	fresh.modulate = Color(1.6, 1.5, 1.2, 0.0)
	var tw := panel.create_tween()
	tw.tween_property(panel, "position:y", y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(fresh, "modulate", Color.WHITE, 0.5)
	tw.parallel().tween_property(fresh, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.0)
	tw.tween_property(panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func():
		_banners.erase(panel)
		panel.queue_free())

func _look(tex: Texture2D, side: int) -> TextureRect:
	var pic := TextureRect.new()
	if tex:
		var crop := AtlasTexture.new()
		crop.atlas = tex
		crop.region = load("res://scripts/ui/tall_pages.gd")._painted(tex)
		pic.texture = crop
	pic.custom_minimum_size = Vector2(side, side * 0.82)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_END
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic

func _arrow() -> Control:
	var a := Control.new()
	a.custom_minimum_size = Vector2(40, 40)
	a.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.draw.connect(func():
		a.draw_colored_polygon(PackedVector2Array([Vector2(2, 14), Vector2(20, 14), Vector2(20, 4), Vector2(38, 20), Vector2(20, 36), Vector2(20, 26), Vector2(2, 26)]), Color("e2b456")))
	return a

## The big one: rays, a medallion with the new level and a line from the Vezir.
func level_up(level: int) -> void:
	Audio.play("victory")
	var layer := Control.new()
	layer.name = "LevelUp"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.1, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var view := get_viewport_rect().size
	var center := view * Vector2(0.5, 0.45)
	var rays := Rays.new()
	rays.position = center
	layer.add_child(rays)
	var medal := Control.new()
	medal.size = Vector2(190, 190)
	medal.position = center - medal.size * 0.5
	medal.pivot_offset = medal.size * 0.5
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(medal)
	var disc := Panel.new()
	disc.add_theme_stylebox_override("panel", UiTheme.frame("medallion_dark", true))
	disc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal.add_child(disc)
	var num := UiTheme.label(str(level), 92, Color("ffe08a"), UiTheme.title_font())
	UiTheme.outline(num, 12, Color("2a1206"))
	num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	medal.add_child(num)
	var head := UiTheme.label("SEVİYE ATLADIN!", 46, Color("ffe08a"), UiTheme.title_font())
	UiTheme.outline(head, 10, Color("2a1206"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_stylebox_override("normal", UiTheme.frame("ribbon"))
	if UiTheme.tall(view):
		head.add_theme_font_size_override("font_size", 40)
	layer.add_child(head)
	head.reset_size()
	head.position = Vector2((view.x - head.size.x) * 0.5, center.y + 100.0)
	var sub := UiTheme.label("Şanın yayılıyor paşam! Devam etmek için dokun.", 22, Color("f6ecd6"), UiTheme.bold_font())
	UiTheme.outline(sub, 5)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(view.x, 30)
	sub.position = Vector2(0, head.position.y + head.size.y + 6.0)
	layer.add_child(sub)
	medal.scale = Vector2.ZERO
	layer.modulate.a = 0.0
	var tw := layer.create_tween()
	tw.tween_property(layer, "modulate:a", 1.0, 0.2)
	tw.tween_property(medal, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_confetti(layer, center)
	var done := func():
		if not is_instance_valid(layer) or layer.has_meta("closing"):
			return
		layer.set_meta("closing", true)
		var out := layer.create_tween()
		out.tween_property(layer, "modulate:a", 0.0, 0.3)
		out.tween_callback(layer.queue_free)
	layer.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			done.call())
	get_tree().create_timer(4.5).timeout.connect(done)

func _confetti(parent: Control, at: Vector2) -> void:
	var colors := [Color("e2b456"), Color("c8442c"), Color("2a9d9f"), Color("f6ecd6")]
	for i in 36:
		var bit := ColorRect.new()
		bit.color = colors[i % colors.size()]
		bit.size = Vector2(10, 16)
		bit.pivot_offset = bit.size * 0.5
		bit.position = at
		bit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(bit)
		var dir := Vector2.from_angle(randf() * TAU) * randf_range(180, 420)
		var tw := bit.create_tween().set_parallel()
		tw.tween_property(bit, "position", at + dir + Vector2(0, 160), 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(bit, "rotation", randf_range(-8, 8), 1.4)
		tw.tween_property(bit, "modulate:a", 0.0, 0.5).set_delay(0.9)

## Slowly turning golden rays behind the medallion.
class Rays extends Node2D:
	var turn := 0.0
	func _process(delta: float) -> void:
		turn += delta * 0.35
		queue_redraw()
	func _draw() -> void:
		for i in 16:
			var a := turn + i * TAU / 16.0
			var w := 0.09
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - w) * 420.0, Vector2.from_angle(a + w) * 420.0]),
				Color(1.0, 0.85, 0.45, 0.16))
		draw_circle(Vector2.ZERO, 150, Color(1.0, 0.85, 0.45, 0.12))
