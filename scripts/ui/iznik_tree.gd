extends "res://scripts/ui/iznik_surface.gd"
var offset = Vector2.ZERO
var selected = ""
var nodes = {}
var picker = false
var branch = "iktisat"
var pan_start = Vector2.ZERO
var extent = Vector2.ZERO
var page = "medrese"
var panel = 0.0

# The approved branch has hand placed forks. Other branches follow the prerequisites.
const TABLE = [
	["olcu_tarti", 140, 287, "iznik_08/terazi"],
	["kahve_ticareti", 465, 192, "kahve"],
	["lonca_nizami", 465, 405, "iznik_09/damga"],
	["ambar_nizami", 465, 670, "iznik_08/yuk"],
	["sarraflik", 465, 855, "iznik_07/hazine"],
	["vakif_usulu", 810, 145, "icons/divan"],
	["kahve_kulturu", 810, 311, "iznik_10/kese"],
	["usta_cirak", 810, 481, "divan/makara"],
	["iltizam", 810, 855, "gold"],
	["timar_defteri", 1165, 145, "iznik_09/defter"],
	["evkaf_nezareti", 1165, 311, "icons/yonet"],
	["kervan_yollari", 1165, -35, "iznik_08/rota"],
	["hazine_i_amire", 1165, 855, "iznik_07/sandik"],
	["menzil_teskilati", 1510, -35, "icons/suvari"],
	["kantar_usulu", 1510, 154, "icons/iktisat"],
	["tahrir_defteri", 1510, 360, "divan/kitap"],
	["esnaf_loncalari", 1510, 630, "icons/insa"],
	["miri_arazi", 1855, 154, "icons/ada"],
	["nufus_sayimi", 1855, 360, "population"],
	["darphane", 1855, 630, "iznik_07/muhur"],
	["bayindirlik", 2200, 154, "iznik_08/nisan_insaat"],
	["ahilik", 2545, 154, "iznik_08/nisan_ilim"],
	["ilm_i_iktisat", 2890, 396, "divan/usturlap"]
]


func line(a, b, tone):
	var pts = PackedVector2Array()
	for i in 35:
		var t = i / 34.0
		pts.append(
			a.bezier_interpolate(a + Vector2((b.x - a.x) * 0.57, 0), b - Vector2((b.x - a.x) * 0.57, 0), b, t)
		)
	draw_polyline(pts, Color("081727"), 8, true)
	draw_polyline(pts, tone, 3, true)
	jewel(pts[17], 7, tone)
	jewel(pts[17], 3, navy)


func open(owner_dialog, _page):
	setup(owner_dialog)
	select_branch(dialog._branch if dialog._branch != "" else "iktisat")


func select_branch(id):
	branch = id
	dialog._branch = id
	picker = false
	nodes.clear()
	pick("")
	offset = Vector2.ZERO
	pan_start = offset
	var rows = GameData.research_in_branch(id)
	var manual = {}
	for t in TABLE:
		manual[t[0]] = t
	var depth = {}
	var columns = {}
	# Repeated relaxation also handles prerequisites later in the data file.
	for r in rows:
		depth[r.id] = 0
	for step in rows.size():
		var changed = false
		for r in rows:
			for req in r.get("requires", []):
				if depth.has(req) and depth[req] >= depth[r.id]:
					depth[r.id] = depth[req] + 1
					changed = true
		if not changed:
			break
	extent = Vector2(1280, 576)
	for r in rows:
		var d = depth[r.id]
		var slot = columns.get(d, 0)
		columns[d] = slot + 1
		var point = Vector2(150 + d * 340, 290 if d == 0 else 183 + slot * 225)
		var picture = dialog._research_picture(r)
		if manual.has(r.id):
			var t = manual[r.id]
			point = Vector2(t[1], t[2])
			picture = art(t[3])
		nodes[r.id] = [point, picture, r]
		extent = extent.max(point + Vector2(220, 165))
	queue_redraw()


func drag(diff, ending):
	if picker or selected != "" or origin.y < 82:
		return
	offset = (pan_start + diff).clamp(size - extent, Vector2(0, 220))
	if ending:
		pan_start = offset
	queue_redraw()


func pick(id):
	selected = id
	if id!="" and nodes.has(id):
		var at = nodes[id][0]+offset
		offset+=at.clamp(Vector2(140,166),Vector2(1140,312))-at
		pan_start=offset
	panel = 0.0
	if id != "":
		(
			create_tween()
			. tween_method(
				func(v):
					panel = v
					queue_redraw(),
				0.0,
				1.0,
				0.18
			)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_OUT)
		)
	queue_redraw()


func tap(p):
	if picker:
		picker = false
		if p.x >= 282 and p.x <= 614 and p.y >= 85 and p.y < 401:
			select_branch(GameData.branches[int((p.y - 85) / 79)].id)
		return
	if selected != "":
		if p.x >= 813 and p.x < 1196 and p.y >= 456 and p.y < 543 and panel > 0.95:
			var status = GameState.check_research(selected)
			if status == GameState.Research.OK:
				if GameState.do_research(selected) == GameState.Research.OK:
					Audio.play("study")
					pick("")
			elif status == GameState.Research.NOT_ENOUGH:
				dialog._scholars = true
				dialog.show_details()
			elif status == GameState.Research.NEEDS_PREVIOUS:
				var target = missing()
				select_branch(GameData.research_def(target).branch)
				offset = (Vector2(438, 290) - nodes[target][0]).clamp(size - extent, Vector2(0, 220))
				pan_start = offset
				pick(target)
			else:
				pick("")
		else:
			pick("")
		return
	if p.y < 82:
		if p.x >= 276 and p.x <= 562:
			picker = true
		elif p.x > 590:
			dialog._scholars = p.x > 784
			dialog.show_details()
		return
	for id in nodes:
		var delta = p - offset - nodes[id][0]
		if delta.length() < 63 or (absf(delta.x) < 130 and delta.y > 50 and delta.y < 93):
			pick(id)
			return


func missing():
	for id in nodes[selected][2].get("requires", []):
		if not GameState.has_research(id):
			return id
	return ""


func _draw():
	var screen = Rect2(0, 0, 1280, 576)
	draw_rect(screen, Color("03152a38"))
	draw_texture_rect_region(art("iznik/zemin"), screen, Rect2(55, 115, 1160, 625), Color("ffffff24"))
	for j in 3:
		icon("divan/usturlap", Vector2(170 + j * 1150, 327) + offset * 0.16, 550, Color("ffcf8a0e"))
	for id in nodes:
		var n = nodes[id]
		for req in n[2].get("requires", []):
			if not nodes.has(req):
				continue
			line(
				nodes[req][0] + offset,
				n[0] + offset,
				(
					(jade if GameState.has_research(id) else gold)
					if GameState.has_research(req)
					else Color("536778")
				)
			)
	for id in nodes:
		var n = nodes[id]
		var p = n[0] + offset
		if not screen.grow(140).has_point(p):
			continue
		var done = GameState.has_research(id)
		var locked = GameState.check_research(id) == GameState.Research.NEEDS_PREVIOUS
		var col = jade if done else (Color("8197a5") if locked else gold)
		if selected==id:
			col=jade
		var radius = 46 if locked or n[0].x == 810 else 57
		if selected==id:
			for i in 16:
				draw_circle(p,radius+4+i*2,Color(0.14,1,0.87,0.045))
		if not locked:
			for i in 8:
				draw_circle(p, radius + 3 + i * 3, Color(col, 0.028))
		draw_circle(p + Vector2(0, 4), radius + 4, Color("04101b"))
		icon(
			"frames/medallion_teal" if done else "frames/medallion_dark",
			p,
			radius * 2.27,
			Color("a8afbf") if locked else Color.WHITE
		)
		draw_arc(p, radius + 1, 0, TAU, 80, col, 1.8, true)
		for i in 4:
			jewel(p + Vector2.RIGHT.rotated(i * PI / 2) * (radius + 1), 4, col)
		draw_texture_rect(
			n[1],
			Rect2(p - Vector2.ONE * radius * 0.74, Vector2.ONE * radius * 1.48),
			false,
			Color("acbdcc") if locked else Color.WHITE
		)
		var stamp = p + Vector2(.73, .64) * radius
		if done or locked:
			draw_circle(stamp, 19, navy)
			draw_arc(stamp, 18, 0, TAU, 40, col, 2, true)
			icon("icons/onay" if done else "icons/kilit", stamp, 30)
		fitted(
			n[2].name,
			p + Vector2(0, radius + 24),
			295,
			25 if locked else 28,
			Color("b5c6d2") if locked else white,
			true
		)
		if not done and not locked:
			label(
				"%d İlim" % n[2].cost,
				p + Vector2(0, radius + 49),
				23,
				Color("ffad87") if n[2].cost > GameState.ilim else gold
			)
	draw_rect(Rect2(0, 0, 1280, 82), Color("091c30"))
	draw_texture_rect_region(
		art("iznik/lale"), Rect2(0, 0, 1280, 6), Rect2(0, 320, 1500, 14), Color("ffffff90")
	)
	draw_line(Vector2(0, 81), Vector2(1280, 81), Color("b7894a"), 1.6)
	icon("frames/medallion_dark", Vector2(59, 43), 72)
	icon("advisor_muderris", Vector2(59, 43), 63)
	label("Medrese", Vector2(179, 40), 34, white, true)
	UI.frame("ribbon").draw(get_canvas_item(), Rect2(286, 13, 250, 59))
	icon("icons/" + branch, Vector2(334, 43), 39)
	for item in GameData.branches:
		if item.id == branch:
			fitted(item.name, Vector2(412, 41), 115, 25, gold)
	label("Liste", Vector2(682, 42), 25, white)
	label("Âlimler", Vector2(861, 42), 25, jade)
	draw_colored_polygon(PackedVector2Array([Vector2(467, 39), Vector2(484, 39), Vector2(475, 49)]), gold)
	icon("icons/ilim", Vector2(1005, 42), 52)
	fitted("%s İlim" % GameState.format_amount(GameState.ilim), Vector2(1100, 43), 130, 26, gold)
	icon("iznik/kapat_iznik", Vector2(1225, 42), 63)
	draw_line(Vector2(0, 574), Vector2(1280, 574), gold, 2)
	if picker:
		draw_rect(Rect2(0, 82, 1280, 494), Color("040d1aad"))
		for i in GameData.branches.size():
			var item = GameData.branches[i]
			var y = 85 + 79 * i
			draw_texture_rect(
				art("iznik/eylem" if item.id == branch else "iznik/unvan"), Rect2(282, y, 332, 79), false
			)
			icon("icons/" + item.id, Vector2(347, y + 39), 44)
			label(item.name, Vector2(477, y + 39), 26)
	if selected != "":
		var r = nodes[selected][2]
		var y=576-151*panel
		draw_texture_rect(art("iznik/unvan"),Rect2(5,y,1270,151),false)
		icon("frames/medallion_dark", Vector2(119,y+74),133)
		draw_texture_rect(nodes[selected][1], Rect2(71,y+26,96,96),false)
		fitted(r.name, Vector2(490,y+33),580,31,white,true)
		var font=UI.bold_font()
		var fs=23
		while fs>16 and font.get_multiline_string_size(r.text,HORIZONTAL_ALIGNMENT_CENTER,570,fs).y>55:
			fs-=1
		draw_multiline_string(font,Vector2(205,y+72),r.text,HORIZONTAL_ALIGNMENT_CENTER,570,fs,-1,white)
		var status = GameState.check_research(selected)
		var info = "Araştırma sonrası %d İlim kalır." % (GameState.ilim - r.cost)
		var action = "Araştır   ·   %d İlim" % r.cost
		match status:
			GameState.Research.DONE:
				info = "Tamamlandı"
				action = "Ağaca dön"
			GameState.Research.LOCKED:
				info = "Henüz açılamıyor"
				action = "Ağaca dön"
			GameState.Research.NOT_ENOUGH:
				info = "%d İlim daha gerekli." % ceili(r.cost - GameState.ilim)
				action = "Âlim Görevlendir"
			GameState.Research.NEEDS_PREVIOUS:
				info = "Önce " + GameData.research_def(missing()).name
				action = "Ön koşula git"
		fitted(info, Vector2(490,y+122),580,21,jade)
		draw_texture_rect(art("iznik/eylem"), Rect2(813,y+31,383,87),false)
		fitted(action,Vector2(1004,y+74),320,26,white)
