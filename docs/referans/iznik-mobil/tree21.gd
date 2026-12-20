extends Control
const UI=preload("res://scripts/ui/ui_theme.gd")
const gold=Color("ebbe70")
const white=Color("fff0cf")
const jade=Color("77ede0")
const navy=Color("081929")
var offset=Vector2.ZERO
var selected=""
var panel=0.0
var origin=Vector2.ZERO
var start=Vector2.ZERO
var dragging=false
var down=false
var tex={}
var nodes={}
var table=[
[0,140,287,"iznik_08/terazi"],
[1,465,192,"kahve"],
[4,465,405,"iznik_09/damga"],
[6,465,670,"iznik_08/yuk"],
[7,465,855,"iznik_07/hazine"],
[2,810,145,"icons/divan"],
[8,810,311,"iznik_10/kese"],
[13,810,481,"divan/makara"],
[12,810,855,"gold"],
[3,1165,145,"iznik_09/defter"],
[5,1165,311,"icons/yonet"],
[9,1165,-35,"iznik_08/rota"],
[15,1165,855,"iznik_07/sandik"],
[16,1510,-35,"icons/suvari"],
[10,1510,154,"icons/iktisat"],
[11,1510,360,"divan/kitap"],
[18,1510,630,"icons/insa"],
[17,1855,154,"icons/ada"],
[14,1855,360,"population"],
[20,1855,630,"iznik_07/muhur"],
[19,2200,154,"iznik_08/nisan_insaat"],
[21,2545,154,"iznik_08/nisan_ilim"],
[22,2890,396,"divan/usturlap"]]
func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for t in table:
		var r=GameData.research_in_branch("iktisat")[t[0]]
		nodes[r.id]=[Vector2(t[1],t[2]),t[3],r]
func art(k):
	if not tex.has(k):tex[k]=load("res://assets/ui/"+k+".webp")
	return tex[k]
func icon(k,p,d,shade=Color.WHITE):
	draw_texture_rect(art(k),Rect2(p-Vector2.ONE*d/2,Vector2.ONE*d),false,shade)
func label(s,p,fs,col=white,title=false):
	var f=UI.title_font() if title else UI.bold_font()
	var at=(p+Vector2(-f.get_string_size(s,0,-1,fs).x/2,(f.get_ascent(fs)-f.get_descent(fs))/2)).round()
	draw_string_outline(f,at,s,0,-1,fs,5,Color("081522"))
	draw_string(f,at,s,0,-1,fs,col)
func jewel(p,r,col):
	var a=PackedVector2Array()
	for i in 4:a.append(p+Vector2.RIGHT.rotated(i*PI/2)*r)
	draw_colored_polygon(a,col)
func line(a,b,tone):
	var pts=PackedVector2Array()
	for i in 35:
		var t=i/34.0
		pts.append(a.bezier_interpolate(a+Vector2((b.x-a.x)*0.57,0),b-Vector2((b.x-a.x)*0.57,0),b,t))
	draw_polyline(pts,Color("081727"),8,true)
	draw_polyline(pts,tone,3,true)
	jewel(pts[17],7,tone)
	jewel(pts[17],3,navy)
func move_to(v):
	offset=v.clamp(Vector2(-1850,-485),Vector2(0,220))
	queue_redraw()
func pick(id):
	selected=id
	panel=1.0 if id!="" else 0.0
	queue_redraw()
func buy():
	if selected!="" and GameState.do_research(selected)==GameState.Research.OK:pick("")
func _gui_input(e):
	if e is InputEventMouseButton and e.button_index==1:
		if e.pressed:
			down=true
			dragging=false
			origin=e.position
			start=offset
		else:
			down=false
			if dragging:return
			var p=e.position
			if selected!="":
				if p.x>870 and p.y>448:buy()
				else:pick("")
				return
			if p.y<84:
				if p.x>1180:queue_free()
				return
			for id in nodes:
				if p.distance_to(nodes[id][0]+offset)<76:
					pick(id)
					return
	if e is InputEventMouseMotion and down and selected=="":
		if origin.distance_to(e.position)>9:dragging=true
		if dragging:move_to(start+e.position-origin)
func _draw():
	var screen=Rect2(0,0,1280,576)
	draw_rect(screen,navy)
	draw_texture_rect_region(art("iznik/zemin"),screen,Rect2(55,115,1160,625),Color("ffffffce"))
	for j in 3:
		icon("divan/usturlap",Vector2(170+j*1150,327)+offset*0.16,550,Color("ffcf8a0e"))
	for id in nodes:
		var n=nodes[id]
		for req in n[2].get("requires",[]):
			line(nodes[req][0]+offset,n[0]+offset,(jade if GameState.has_research(id) else gold) if GameState.has_research(req) else Color("536778"))
	for id in nodes:
		var n=nodes[id]
		var p=n[0]+offset
		if not screen.grow(140).has_point(p):continue
		var done=GameState.has_research(id)
		var locked=GameState.check_research(id)==GameState.Research.NEEDS_PREVIOUS
		var col=jade if done else (Color("8197a5") if locked else gold)
		var radius=44 if locked or n[0].x==810 else 55
		if not locked:
			for i in 8:draw_circle(p,radius+3+i*3,Color(col,0.028))
		draw_circle(p+Vector2(0,4),radius+4,Color("04101b"))
		icon("frames/medallion_teal" if done else "frames/medallion_dark",p,radius*2.27,Color("a8afbf") if locked else Color.WHITE)
		draw_arc(p,radius+1,0,TAU,80,col,1.8,true)
		for i in 4:jewel(p+Vector2.RIGHT.rotated(i*PI/2)*(radius+1),4,col)
		icon(n[1],p,radius*1.48,Color("acbdcc") if locked else Color.WHITE)
		var stamp=p+Vector2(.73,.64)*radius
		if done or locked:
			draw_circle(stamp,19,navy)
			draw_arc(stamp,18,0,TAU,40,col,2,true)
			icon("icons/onay" if done else "icons/kilit",stamp,30)
		label(n[2].name,p+Vector2(0,radius+24),25 if locked else 28,Color("b5c6d2") if locked else white,true)
		if not done and not locked:label("%d İlim"%n[2].cost,p+Vector2(0,radius+49),23,Color("ffad87") if n[2].cost>GameState.ilim else gold)
	draw_rect(Rect2(0,0,1280,82),Color("091c30"))
	draw_texture_rect_region(art("iznik/lale"),Rect2(0,0,1280,6),Rect2(0,320,1500,14),Color("ffffff90"))
	draw_line(Vector2(0,81),Vector2(1280,81),Color("b7894a"),1.6)
	icon("frames/medallion_dark",Vector2(59,43),72)
	icon("advisor_muderris",Vector2(59,43),63)
	label("Medrese",Vector2(179,40),34,white,true)
	UI.frame("ribbon").draw(get_canvas_item(),Rect2(286,13,250,59))
	icon("icons/iktisat",Vector2(341,43),41)
	label("İktisat",Vector2(419,41),28,gold)
	draw_colored_polygon(PackedVector2Array([Vector2(467,39),Vector2(484,39),Vector2(475,49)]),gold)
	icon("icons/ilim",Vector2(1005,42),52)
	label("%d İlim"%GameState.ilim,Vector2(1100,43),28,gold)
	icon("iznik/kapat_iznik",Vector2(1225,42),63)
	draw_line(Vector2(0,574),Vector2(1280,574),gold,2)
	if selected!="":
		var n=nodes[selected]
		var x=1280-458*panel
		draw_rect(Rect2(0,82,x,494),Color(0,0.03,0.08,.48*panel))
		draw_rect(Rect2(x,82,458,494),navy)
		draw_texture_rect_region(art("iznik/zemin"),Rect2(x,82,458,494),Rect2(55,115,1160,625))
		draw_line(Vector2(x,82),Vector2(x,576),gold,3)
		var mid=x+229
		icon("frames/medallion_dark",Vector2(mid,171),136)
		icon(n[1],Vector2(mid,171),94)
		label(n[2].name,Vector2(mid,264),35,white,true)
		var copy=n[2].text if selected!="kahve_ticareti" else "Kahvehane, Kahve Değirmeni\nve Kilerhane açılır."
		var i=0
		for t in copy.split("\n"):
			label(t,Vector2(mid,325+i*35),25,white)
			i+=1
		label("Araştırma sonrası %d İlim kalır."%(GameState.ilim-n[2].cost),Vector2(mid,415),22,jade)
		draw_texture_rect(art("iznik/eylem"),Rect2(x+39,453,380,82),false)
		label("Araştır   ·   %d İlim"%n[2].cost,Vector2(mid,493),28,white)
	if touch>0:
		draw_circle(touch_at,16,Color(1,1,1,0.35*touch))
		draw_arc(touch_at,20+(1-touch)*40,0,TAU,64,Color(1,1,1,touch),3,true)
var touch=0.0
var touch_at=Vector2.ZERO
