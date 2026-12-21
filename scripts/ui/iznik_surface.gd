extends Control
## Art coordinates are 1280 x 576. The surrounding dialog catches taps outside the safe area.
var dialog
var elapsed := 0.0
var origin := Vector2.ZERO
var down := false
var dragging := false


func setup(owner_dialog):
	dialog = owner_dialog
	dialog.add_child(self)
	dialog.resized.connect(fit)
	size = Vector2(1280, 576)
	clip_contents = true
	fit()


func fit():
	var area = Rect2(Vector2.ZERO, dialog.size)
	if OS.has_feature("mobile"):
		var screen = Vector2(DisplayServer.screen_get_size())
		var safe = DisplayServer.get_display_safe_area()
		if screen.x > 0 and safe.has_area():
			var ratio = get_viewport_rect().size / screen
			area = area.intersection(
				Rect2(Vector2(safe.position) * ratio - dialog.global_position, Vector2(safe.size) * ratio)
			)
	var factor = minf(area.size.x / size.x, area.size.y / size.y)
	scale = Vector2.ONE * maxf(factor, 0.01)
	position = area.get_center() - size * scale * 0.5


func _process(delta):
	elapsed += delta
	if elapsed >= 0.5:
		elapsed = 0
		queue_redraw()


func _gui_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			origin = event.position
			down = true
			dragging = false
		elif down:
			down = false
			if dragging or origin.distance_to(event.position) > 12:
				drag(event.position - origin, true)
			elif Rect2(Vector2.ZERO, size).has_point(event.position):
				if event.position.x > 1180 and event.position.y < 84:
					dialog.close()
				else:
					tap(event.position)
					queue_redraw()
	elif event is InputEventMouseMotion and down:
		var diff = event.position - origin
		if dragging or diff.length() > 10:
			dragging = true
			drag(diff, false)
			queue_redraw()


func drag(_diff, _ending):
	pass


func tap(_point):
	pass


var tex = {}
const UI = preload("res://scripts/ui/ui_theme.gd")
const gold = Color("ebbe70")
const white = Color("fff0cf")
const jade = Color("77ede0")
const navy = Color("081929")


func art(k):
	if not tex.has(k):
		tex[k] = load("res://assets/ui/" + k + ".webp")
	return tex[k]


func icon(k, p, d, shade = Color.WHITE):
	draw_texture_rect(art(k), Rect2(p - Vector2.ONE * d / 2, Vector2.ONE * d), false, shade)


func label(s, p, fs, col = white, title = false):
	var f = UI.title_font() if title else UI.bold_font()
	var at = (
		(p + Vector2(-f.get_string_size(s, 0, -1, fs).x / 2, (f.get_ascent(fs) - f.get_descent(fs)) / 2))
		. round()
	)
	draw_string_outline(f, at, s, 0, -1, fs, 5, Color("081522"))
	draw_string(f, at, s, 0, -1, fs, col)


func jewel(p, r, col):
	var a = PackedVector2Array()
	for i in 4:
		a.append(p + Vector2.RIGHT.rotated(i * PI / 2) * r)
	draw_colored_polygon(a, col)


func fitted(text, point, width, fs = 25, color = white, title = false):
	var f = UI.title_font() if title else UI.bold_font()
	while fs > 19 and f.get_string_size(text, 0, -1, fs).x > width:
		fs -= 1
	if f.get_string_size(text, 0, -1, fs).x > width:
		while f.get_string_size(text + "…", 0, -1, fs).x > width:
			text = text.left(-1)
		text += "…"
	label(text, point, fs, color, title)
