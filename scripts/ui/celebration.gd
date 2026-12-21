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
	var y := top_y + 84.0 * _banners.size()
	_banners.append(panel)
	panel.position = Vector2((view.x - panel.size.x) * 0.5, -panel.size.y - 10.0)
	var tw := panel.create_tween()
	tw.tween_property(panel, "position:y", y, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.6)
	tw.tween_property(panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func():
		_banners.erase(panel)
		panel.queue_free())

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
