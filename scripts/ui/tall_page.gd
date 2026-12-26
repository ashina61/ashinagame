extends RefCounted
## Upright phones: the picture on top of a page and the pass that makes a page
## written for a wide screen fit a narrow one. Rows that are too wide wrap,
## grids lose columns and long words shrink; nothing is cut off.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")

## Clean parts of the painted scenes (x, y, width, height in fractions).
const SCENES := {
	"liman": ["iznik23/01-Iskele", Rect2(0.45, 0.33, 0.55, 0.44)],
	"arz": ["iznik23/03-Hafiyehane", Rect2(0.18, 0.14, 0.76, 0.66)],
	"tayfa": ["iznik23/05-Tayfa", Rect2(0.0, 0.13, 0.77, 0.67)],
	"sandik": ["iznik23/08-Haftanin-Sandigi", Rect2(0.05, 0.13, 0.9, 0.67)],
	"carsi": ["iznik23/Bedesten", Rect2(0.05, 0.14, 0.62, 0.42)],
	"safak": ["iznik_08/safak", Rect2(0.1, 0.12, 0.88, 0.7)],
	"deniz": ["iznik_10/deniz", Rect2(0, 0, 1, 1)],
	"kusatma": ["iznik_10/kusatma", Rect2(0, 0, 1, 1)],
	"meydan": ["iznik_10/meydan", Rect2(0, 0, 1, 1)],
	"medrese": ["kapak/medrese", Rect2(0, 0.27, 1, 0.73)],
	"divan": ["kapak/divan", Rect2(0, 0.2, 1, 0.72)],
	"tophane": ["kapak/tophane", Rect2(0, 0.24, 1, 0.74)],
	"kahvehane": ["kapak/kahvehane", Rect2(0, 0.24, 1, 0.76)],
	"seferler": ["kapak/seferler", Rect2(0, 0.25, 1, 0.72)],
	"raporlar": ["kapak/raporlar", Rect2(0, 0.08, 1, 0.8)],
	"ittifak": ["kapak/ittifak", Rect2(0, 0.14, 1, 0.76)],
	"sehirler": ["kapak/sehirler", Rect2(0, 0.14, 1, 0.76)],
}
const PAGES := {
	"iskele": "liman", "transport": "liman", "colony": "deniz", "places": "sehirler", "missions": "seferler", "market": "carsi", "empire": "sehirler",
	"army": "meydan", "raid": "kusatma", "deploy": "meydan", "reports": "raporlar", "report": "raporlar", "letter": "raporlar", "tophane": "tophane",
	"diplomacy": "arz", "treaties": "arz", "vip": "arz", "pirate": "tayfa", "tasks": "sandik", "alliance": "ittifak",
	"divan": "divan", "state": "divan", "advisor": "divan", "medrese": "medrese", "help": "medrese", "kahvehane": "kahvehane",
	"governor": "divan", "pashas": "divan", "works": "sehirler", "conquest": "kusatma", "patrol": "deniz", "road": "divan", "goc": "deniz", "towers": "kusatma", "yurt": "ittifak", "forts": "kusatma", "tale": "carsi", "ally": "ittifak", "square": "carsi", "cities": "sehirler", "menu": "sehirler",
	"routes": "deniz", "siege": "kusatma", "shield": "arz", "blackmarket": "carsi", "drill": "kusatma",
	"guilds": "carsi", "swap": "carsi", "titles": "divan", "building": "sehirler", "charity": "sehirler", "plan": "sehirler",
}
## Scenes with people in front: no second figure stands before them.
const CROWDED := ["arz", "tayfa", "sandik"]

static func scene_of(mode: String, building := "") -> String:
	if building == "tersane":
		return "deniz"
	if building == "hafiyehane":
		return "arz"
	return PAGES.get(mode, "safak")

static func scene_texture(id: String) -> Texture2D:
	var entry: Array = SCENES[id]
	var tex: Texture2D = load("res://assets/ui/%s.webp" % entry[0])
	var part: Rect2 = entry[1]
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(part.position * tex.get_size(), part.size * tex.get_size())
	return at

## The banner: scene, speaker down to the waist, speech bubble and a soft edge.
class Banner extends Control:
	var scene := TextureRect.new()
	var who := TextureRect.new()
	var bubble := PanelContainer.new()
	var line: Label
	var _scene_id := ""

	func _init() -> void:
		name = "Banner"
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		who.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		who.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var shade := TextureRect.new()
		var ramp := GradientTexture2D.new()
		ramp.gradient = Gradient.new()
		ramp.gradient.colors = PackedColorArray([Color(0.05, 0.1, 0.18, 0.0), Color(0.05, 0.1, 0.18, 0.75)])
		ramp.gradient.offsets = PackedFloat32Array([0.55, 1.0])
		ramp.fill_to = Vector2(0, 1)
		shade.texture = ramp
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var paper := UiTheme.box(Color("f6ecd6"), Color("b6885a"), 2, 14)
		paper.content_margin_left = 14
		paper.content_margin_right = 14
		paper.content_margin_top = 6
		paper.content_margin_bottom = 8
		bubble.add_theme_stylebox_override("panel", paper)
		line = UiTheme.label("", 22, Color("3b2412"), UiTheme.bold_font())
		line.name = "BannerLine"
		UiTheme.outline(line, 0)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bubble.add_child(line)
		for c in [scene, who, shade, bubble]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(c)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(place)
		# Wrapped words know their height a frame later.
		bubble.minimum_size_changed.connect(place, CONNECT_DEFERRED)

	func show_scene(id: String, speaker: Texture2D, text: String) -> void:
		if id != _scene_id:
			_scene_id = id
			scene.texture = load("res://scripts/ui/tall_page.gd").scene_texture(id)
		who.visible = speaker != null and not id in CROWDED
		if who.visible:
			var part := AtlasTexture.new()
			part.atlas = speaker
			part.region = Rect2(Vector2.ZERO, speaker.get_size() * Vector2(1.0, 0.5))
			who.texture = part
		line.text = text
		place.call_deferred()

	func place() -> void:
		var tall := size.y * 0.98
		who.size = Vector2(tall, tall)
		who.position = Vector2(-tall * 0.06, size.y - tall)
		var left := tall * 0.82 if who.visible else size.x * 0.3
		var width := minf(size.x - left - 14.0, 360.0)
		line.custom_minimum_size.x = width - 28.0
		bubble.size = Vector2(width, 0)
		bubble.reset_size()
		bubble.position = Vector2(size.x - bubble.size.x - 14.0, size.y - bubble.size.y - 14.0)

## Makes every child of `node` fit into `room` logical pixels.
static func fit(node: Control, room: float) -> void:
	for c in node.get_children():
		if not c is Control or c.is_queued_for_deletion():
			continue
		var item: Control = c
		if item.has_meta("fitted"):
			continue
		var inner := room
		if item is PanelContainer:
			inner -= item.get_theme_stylebox("panel").get_minimum_size().x
		elif item is MarginContainer:
			inner -= item.get_theme_constant("margin_left") + item.get_theme_constant("margin_right")
		if item.custom_minimum_size.x > room:
			item.custom_minimum_size.x = 0.0 if item is Label else room
		_words(item, room)
		if item is GridContainer:
			_grid(item, room)
		elif item is Container and not item is ScrollContainer:
			if item is HBoxContainer:
				_beside(item, inner)
			fit(item, inner)
			if item is HBoxContainer and not node is BaseButton:
				_row(item, room)
		elif item is BaseButton and item.get_child_count() > 0:
			fit(item, room - 16.0)

static func _words(item: Control, room: float) -> void:
	if item is Label:
		var size: int = item.get_theme_font_size("font_size")
		if size < 19:
			item.add_theme_font_size_override("font_size", 19)
		if item.autowrap_mode == TextServer.AUTOWRAP_OFF and not item.clip_text and item.get_combined_minimum_size().x > room:
			item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif item is Button and item.get_script() == null:
		var size: int = item.get_theme_font_size("font_size")
		while size > 18 and item.get_combined_minimum_size().x > room:
			size -= 1
			item.add_theme_font_size_override("font_size", size)
		if item.get_combined_minimum_size().x > room:
			item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			item.clip_text = true

## A small picture with a text column beside it: the column gets what is left.
static func _beside(row: HBoxContainer, room: float) -> void:
	var gap: int = row.get_theme_constant("separation")
	var fixed := 0.0
	var columns := []
	for c in row.get_children():
		if not c is Control or not c.visible:
			continue
		if c is VBoxContainer and c.size_flags_horizontal & Control.SIZE_EXPAND:
			columns.append(c)
		else:
			fixed += c.get_combined_minimum_size().x + gap
	if columns.size() == 1 and fixed > 0.0 and room - fixed >= 250.0:
		fit(columns[0], room - fixed)

## A row that is too wide becomes a wrapping row. Texts that would be squeezed
## to a sliver count as at least a third of the page.
static func _row(row: HBoxContainer, room: float) -> void:
	if String(row.name).ends_with("Tabs"):
		_tabs(row, room)
		return
	var flexible := []
	var presses := 0
	for c in row.get_children():
		if c is Button:
			presses += 1
		elif c is Control and c.visible and c.size_flags_horizontal & Control.SIZE_EXPAND and _wraps(c):
			flexible.append(c)
	if flexible.size() == 1 and presses > 0:
		flexible[0].custom_minimum_size.x = maxf(flexible[0].custom_minimum_size.x, minf(210.0, room))
	if row.get_combined_minimum_size().x <= room + 0.5:
		return
	var gap: int = row.get_theme_constant("separation")
	var plates := 0
	for c in row.get_children():
		if c.get_class() == "Control" and c.get_script() == null and c.get_child_count() == 0:
			row.remove_child(c)   # a spacer has no use on a wrapped row
			c.queue_free()
		elif c is PanelContainer:
			plates += 1
	if plates == row.get_child_count() and plates > 2:
		var grid := GridContainer.new()
		grid.columns = plates
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		_swap(row, grid)
		_grid(grid, room)
		if grid.columns == 3 and plates == 4:
			grid.columns = 2
		return
	var buttons := []
	var others := 0.0
	var words: Control = null
	for c in row.get_children():
		if not c is Control or not c.visible:
			continue
		if c is Button:
			buttons.append(c)
		elif words == null and c.size_flags_horizontal & Control.SIZE_EXPAND and _wraps(c):
			words = c
		else:
			others += c.get_combined_minimum_size().x + gap
	if buttons.size() == row.get_child_count() and buttons.size() >= 3:
		_tabs(row, room)
		return
	if words == null and buttons.size() >= 4:
		# A stepper (-10, +10, ...): tighter buttons on one line.
		row.add_theme_constant_override("separation", 4)
		for b in buttons:
			b.custom_minimum_size.x = 0
			b.expand_icon = false
			if b.text != "":
				b.icon = null
			b.add_theme_font_size_override("font_size", 19)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if row.get_combined_minimum_size().x <= room + 0.5:
			return
	if words == null and buttons.size() in [2, 3]:
		for c in row.get_children():
			if c is VBoxContainer or c is Label:
				words = c
				others -= c.get_combined_minimum_size().x + gap
				break
	if words != null and buttons.size() >= 2:
		# The text takes the first line, the buttons share the next one.
		words.custom_minimum_size.x = maxf(160.0, room - others)
		for b in buttons:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", maxi(gap, 4))
	flow.add_theme_constant_override("v_separation", 8)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.size_flags_vertical = row.size_flags_vertical
	flow.mouse_filter = row.mouse_filter
	flow.visible = row.visible
	flow.alignment = FlowContainer.ALIGNMENT_CENTER if row.alignment == BoxContainer.ALIGNMENT_CENTER else FlowContainer.ALIGNMENT_BEGIN
	_swap(row, flow)
	# A button alone on the last line takes the whole line: easy to hit.
	var last := flow.get_child(flow.get_child_count() - 1) as Control
	if last is VBoxContainer:
		last.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if last is Button and last.text.length() > 3:
		last.size_flags_horizontal = Control.SIZE_EXPAND_FILL

static func _swap(old: Control, fresh: Control) -> void:
	var parent := old.get_parent()
	var at := old.get_index()
	var title := old.name
	for c in old.get_children():
		old.remove_child(c)
		fresh.add_child(c)
	parent.remove_child(old)
	parent.add_child(fresh)
	parent.move_child(fresh, at)
	fresh.name = title
	fresh.set_meta("fitted", true)
	old.queue_free()

static func _wraps(node: Node) -> bool:
	if node is Label:
		return node.autowrap_mode != TextServer.AUTOWRAP_OFF or node.clip_text
	if node is BoxContainer:
		for c in node.get_children():
			if _wraps(c):
				return true
	return false

## Tabs share the width; more than five go on two lines.
static func _tabs(row: HBoxContainer, room: float) -> void:
	var n := row.get_child_count()
	if n == 0:
		return
	var per_line := n if n <= 5 else ceili(n / 2.0)
	row.add_theme_constant_override("separation", 6)
	var each := floorf((room - 6.0 * (per_line - 1)) / per_line)
	var size := 22
	var icons := n < 5
	for b in row.get_children():
		if b.icon and b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 58.0 > each:
			icons = false
	for b in row.get_children():
		b.custom_minimum_size.x = 0
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not icons:
			b.icon = null
		for state in ["normal", "hover", "pressed"]:
			var look: StyleBox = b.get_theme_stylebox(state)
			var face: StyleBox = look.duplicate()
			if "slice" in look:
				face.texture = look.texture
				face.slice = look.slice
			face.content_margin_left = 6
			face.content_margin_right = 6
			b.add_theme_stylebox_override(state, face)
		while size > 15 and b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + (58.0 if b.icon else 18.0) > each:
			size -= 1
	for b in row.get_children():
		b.add_theme_font_size_override("font_size", size)
	if n > per_line:
		var flow := GridContainer.new()
		flow.columns = per_line
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		_swap(row, flow)

## Card grids lose columns until they fit. A table of plain words keeps its
## columns and scrolls sideways instead: a broken table cannot be read.
static func _grid(grid: GridContainer, room: float) -> void:
	var cells := grid.get_children()
	var plain := cells.size() > 0
	for c in cells:
		if not (c is Label or c is TextureRect):
			plain = false
			break
	if plain and grid.columns >= 2:
		var size := 23
		while grid.get_combined_minimum_size().x > room and size > 17:
			size -= 1
			grid.add_theme_constant_override("h_separation", 8)
			for c in cells:
				if c is Label:
					c.add_theme_font_size_override("font_size", mini(size, c.get_theme_font_size("font_size")))
		if grid.get_combined_minimum_size().x > room:
			var slide := ScrollContainer.new()
			slide.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			slide.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
			slide.name = "Slide"
			slide.set_meta("fitted", true)
			var parent := grid.get_parent()
			var at := grid.get_index()
			parent.remove_child(grid)
			slide.add_child(grid)
			parent.add_child(slide)
			parent.move_child(slide, at)
		return
	var gap: int = grid.get_theme_constant("h_separation")
	var widest := 0.0
	for c in cells:
		if c is Control and c.visible:
			fit_one(c, room)
			widest = maxf(widest, c.get_combined_minimum_size().x)
	while grid.columns > 1 and (widest + gap) * grid.columns - gap > room:
		grid.columns -= 1
	for c in cells:
		if c is Control:
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL

static func fit_one(item: Control, room: float) -> void:
	if item.custom_minimum_size.x > room:
		item.custom_minimum_size.x = room
	_words(item, room)
	var inner := room
	if item is PanelContainer:
		inner -= item.get_theme_stylebox("panel").get_minimum_size().x
	if item is Container or item is BaseButton:
		fit(item, inner)
